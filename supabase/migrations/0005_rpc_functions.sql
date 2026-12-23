-- 0005_rpc_functions.sql
-- CivicLens Phase 3: Atomic PostGIS search and workflow RPCs.

-- 1. PostGIS nearby issue discovery (ST_MakePoint takes lng, lat!)
CREATE OR REPLACE FUNCTION public.get_nearby_issues(
  p_lat double precision,
  p_lng double precision,
  p_radius_meters integer DEFAULT 5000,
  p_category_id uuid DEFAULT NULL,
  p_statuses public.issue_status[] DEFAULT NULL,
  p_sort text DEFAULT 'distance',
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE (
  id uuid,
  reference_code text,
  title text,
  description text,
  status public.issue_status,
  severity public.issue_severity,
  category_id uuid,
  category_slug text,
  category_name_en text,
  category_name_ta text,
  category_color_hex text,
  lat double precision,
  lng double precision,
  distance_meters double precision,
  address_line text,
  landmark text,
  ward text,
  city text,
  state text,
  confirmation_count integer,
  comment_count integer,
  has_confirmed boolean,
  cover_image_path text,
  reporter_display_name text,
  created_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = public, extensions
AS $$
DECLARE
  v_radius integer := LEAST(GREATEST(coalesce(p_radius_meters, 5000), 100), 50000);
  v_limit integer := LEAST(GREATEST(coalesce(p_limit, 20), 1), 50);
  v_offset integer := GREATEST(coalesce(p_offset, 0), 0);
  v_origin extensions.geography :=
    extensions.ST_SetSRID(extensions.ST_MakePoint(p_lng, p_lat), 4326)::extensions.geography;
BEGIN
  IF p_lat < -90 OR p_lat > 90 THEN
    RAISE EXCEPTION 'Latitude must be between -90 and 90';
  END IF;
  IF p_lng < -180 OR p_lng > 180 THEN
    RAISE EXCEPTION 'Longitude must be between -180 and 180';
  END IF;
  IF p_sort NOT IN ('distance', 'newest', 'confirmations') THEN
    RAISE EXCEPTION 'Invalid sort option: %', p_sort;
  END IF;

  RETURN QUERY
  WITH ranked AS (
    SELECT
      i.id,
      i.reference_code,
      i.title,
      i.description,
      i.status,
      i.severity,
      i.category_id,
      c.slug AS category_slug,
      c.name_en AS category_name_en,
      c.name_ta AS category_name_ta,
      c.color_hex AS category_color_hex,
      extensions.ST_Y(i.location::extensions.geometry) AS lat,
      extensions.ST_X(i.location::extensions.geometry) AS lng,
      extensions.ST_Distance(i.location, v_origin) AS distance_meters,
      i.address_line,
      i.landmark,
      i.ward,
      i.city,
      i.state,
      i.confirmation_count,
      i.comment_count,
      EXISTS (
        SELECT 1
        FROM public.issue_confirmations ic
        WHERE ic.issue_id = i.id
          AND ic.user_id = auth.uid()
      ) AS has_confirmed,
      (
        SELECT img.storage_path
        FROM public.issue_images img
        WHERE img.issue_id = i.id
          AND img.image_type = 'before'
          AND img.moderation_status = 'approved'
        ORDER BY img.created_at ASC
        LIMIT 1
      ) AS cover_image_path,
      coalesce(pp.display_name, '') AS reporter_display_name,
      i.created_at
    FROM public.issues i
    JOIN public.issue_categories c ON c.id = i.category_id
    LEFT JOIN public.public_profiles pp ON pp.id = i.reporter_id
    WHERE i.is_public = true
      AND i.deleted_at IS NULL
      AND extensions.ST_DWithin(i.location, v_origin, v_radius)
      AND (p_category_id IS NULL OR i.category_id = p_category_id)
      AND (p_statuses IS NULL OR i.status = ANY(p_statuses))
  )
  SELECT *
  FROM ranked r
  ORDER BY
    CASE WHEN p_sort = 'newest' THEN r.created_at END DESC NULLS LAST,
    CASE WHEN p_sort = 'confirmations' THEN r.confirmation_count END DESC NULLS LAST,
    CASE WHEN p_sort = 'distance' THEN r.distance_meters END ASC NULLS LAST,
    r.created_at DESC
  LIMIT v_limit
  OFFSET v_offset;
END;
$$;

-- 2. Atomic, role-enforced issue status transition RPC
CREATE OR REPLACE FUNCTION public.transition_issue_status(
  p_issue_id uuid,
  p_to_status public.issue_status,
  p_reason text DEFAULT NULL,
  p_evidence_image_id uuid DEFAULT NULL,
  p_duplicate_of_issue_id uuid DEFAULT NULL
)
RETURNS public.issues
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_actor_id uuid := auth.uid();
  v_role public.user_role := public.current_user_role();
  v_issue public.issues;
  v_updated public.issues;
  v_allowed boolean := false;
  v_resolved_evidence_id uuid := p_evidence_image_id;
  v_notif_type public.notification_type := 'issue_status_changed';
  v_allow_assign boolean := coalesce(current_setting('civiclens.allow_assign_transition', true), '') = 'true';
BEGIN
  IF v_actor_id IS NULL OR v_role IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT * INTO v_issue
  FROM public.issues
  WHERE id = p_issue_id AND deleted_at IS NULL
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Issue not found';
  END IF;

  IF v_issue.status = p_to_status THEN
    RAISE EXCEPTION 'Issue is already in status %', p_to_status;
  END IF;

  -- Prevent bypassing assign_issue() to enter 'assigned' with NULL assignee
  IF p_to_status = 'assigned' AND NOT v_allow_assign THEN
    RAISE EXCEPTION 'Use assign_issue() RPC to assign an issue';
  END IF;

  -- Check role-based transition rules
  IF v_role = 'admin' THEN
    v_allowed := true;
    IF char_length(btrim(coalesce(p_reason, ''))) = 0
       AND p_to_status IN ('rejected', 'duplicate', 'reopened', 'resolution_submitted') THEN
      RAISE EXCEPTION 'Reason is required for status %', p_to_status;
    END IF;
  ELSIF v_role = 'moderator' THEN
    IF v_issue.status IN ('submitted', 'under_review')
       AND p_to_status IN ('under_review', 'verified', 'rejected', 'duplicate') THEN
      v_allowed := true;
    ELSIF v_issue.status = 'resolution_submitted'
       AND p_to_status IN ('resolved', 'in_progress') THEN
      v_allowed := true;
    ELSIF v_issue.status = 'resolved' AND p_to_status = 'reopened' THEN
      v_allowed := true;
    ELSIF v_issue.status = 'rejected' AND p_to_status = 'under_review' THEN
      v_allowed := true;
    END IF;
  ELSIF v_role = 'staff' AND v_issue.assigned_to = v_actor_id THEN
    IF v_issue.status = 'assigned' AND p_to_status IN ('in_progress', 'resolution_submitted') THEN
      v_allowed := true;
    ELSIF v_issue.status = 'in_progress' AND p_to_status = 'resolution_submitted' THEN
      v_allowed := true;
    ELSIF v_issue.status = 'reopened' AND p_to_status = 'in_progress' THEN
      v_allowed := true;
    END IF;
  END IF;

  IF NOT v_allowed THEN
    RAISE EXCEPTION 'Role % cannot transition issue from % to %', v_role, v_issue.status, p_to_status;
  END IF;

  -- Mandatory reason for negative/rework transitions
  IF p_to_status IN ('rejected', 'duplicate', 'reopened')
     AND char_length(btrim(coalesce(p_reason, ''))) = 0 THEN
    RAISE EXCEPTION 'A reason is required when transitioning to %', p_to_status;
  END IF;

  IF p_to_status = 'duplicate' AND p_duplicate_of_issue_id IS NULL THEN
    RAISE EXCEPTION 'duplicate_of_issue_id is required when marking duplicate';
  END IF;

  -- Enforce after-evidence before resolution_submitted (and capture image ID)
  IF p_to_status = 'resolution_submitted' THEN
    SELECT img.id INTO v_resolved_evidence_id
    FROM public.issue_images img
    WHERE img.issue_id = p_issue_id
      AND img.image_type = 'after'
      AND img.moderation_status <> 'rejected'
      AND (p_evidence_image_id IS NULL OR img.id = p_evidence_image_id)
    ORDER BY img.created_at DESC
    LIMIT 1;

    IF v_resolved_evidence_id IS NULL THEN
      RAISE EXCEPTION 'Submitting resolution requires at least one after-evidence photo';
    END IF;
  END IF;

  -- Enforce approved after-evidence + authorized review before resolved (and capture image ID)
  IF p_to_status = 'resolved' THEN
    IF v_role NOT IN ('moderator', 'admin') THEN
      RAISE EXCEPTION 'Only moderators or admins can mark an issue resolved';
    END IF;

    SELECT img.id INTO v_resolved_evidence_id
    FROM public.issue_images img
    WHERE img.issue_id = p_issue_id
      AND img.image_type = 'after'
      AND img.moderation_status = 'approved'
      AND (p_evidence_image_id IS NULL OR img.id = p_evidence_image_id)
    ORDER BY img.created_at DESC
    LIMIT 1;

    IF v_resolved_evidence_id IS NULL THEN
      RAISE EXCEPTION 'Resolving an issue requires an approved after-evidence photo';
    END IF;
  END IF;

  -- Perform status update under transaction-local guard flag
  PERFORM set_config('civiclens.allow_status_change', 'true', true);
  UPDATE public.issues
  SET
    status = p_to_status,
    verified_at = CASE WHEN p_to_status = 'verified' AND verified_at IS NULL THEN now() ELSE verified_at END,
    resolved_at = CASE
      WHEN p_to_status = 'resolved' THEN now()
      WHEN p_to_status = 'reopened' THEN NULL
      ELSE resolved_at
    END,
    duplicate_of_issue_id = CASE WHEN p_to_status = 'duplicate' THEN p_duplicate_of_issue_id ELSE duplicate_of_issue_id END
  WHERE id = p_issue_id
  RETURNING * INTO v_updated;
  PERFORM set_config('civiclens.allow_status_change', 'false', true);

  -- Append immutable status history record
  INSERT INTO public.issue_status_history (
    issue_id,
    from_status,
    to_status,
    changed_by,
    evidence_image_id,
    reason,
    metadata
  ) VALUES (
    p_issue_id,
    v_issue.status,
    p_to_status,
    v_actor_id,
    v_resolved_evidence_id,
    p_reason,
    CASE
      WHEN p_to_status = 'duplicate'
        THEN jsonb_build_object('duplicate_of_issue_id', p_duplicate_of_issue_id)
      ELSE '{}'::jsonb
    END
  );

  -- Audit log for admin/moderator workflow actions
  IF v_role IN ('admin', 'moderator') THEN
    INSERT INTO public.admin_audit_logs (
      actor_id,
      actor_role,
      action,
      target_table,
      target_id,
      before_data,
      after_data,
      reason
    ) VALUES (
      v_actor_id,
      v_role,
      'issue_status_changed',
      'issues',
      p_issue_id,
      jsonb_build_object('status', v_issue.status),
      jsonb_build_object('status', p_to_status, 'evidence_image_id', v_resolved_evidence_id),
      p_reason
    );
  END IF;

  -- Notify reporter (when actor != reporter)
  IF v_issue.reporter_id IS NOT NULL AND v_issue.reporter_id <> v_actor_id THEN
    v_notif_type := CASE p_to_status
      WHEN 'verified' THEN 'issue_verified'::public.notification_type
      WHEN 'rejected' THEN 'issue_rejected'::public.notification_type
      WHEN 'duplicate' THEN 'issue_duplicate'::public.notification_type
      WHEN 'assigned' THEN 'issue_assigned'::public.notification_type
      WHEN 'resolution_submitted' THEN 'resolution_submitted'::public.notification_type
      WHEN 'resolved' THEN 'issue_resolved'::public.notification_type
      WHEN 'reopened' THEN 'issue_reopened'::public.notification_type
      ELSE 'issue_status_changed'::public.notification_type
    END;

    INSERT INTO public.notifications (
      recipient_id,
      issue_id,
      type,
      title_key,
      body_key,
      payload
    ) VALUES (
      v_issue.reporter_id,
      p_issue_id,
      v_notif_type,
      'notifStatusChangedTitle',
      'notifStatusChangedBody',
      jsonb_build_object(
        'reference_code', v_issue.reference_code,
        'from_status', v_issue.status,
        'to_status', p_to_status
      )
    );
  END IF;

  RETURN v_updated;
END;
$$;

-- 3. Admin-only atomic issue assignment RPC
CREATE OR REPLACE FUNCTION public.assign_issue(
  p_issue_id uuid,
  p_staff_id uuid,
  p_team_label text DEFAULT NULL,
  p_notes text DEFAULT NULL,
  p_due_at timestamptz DEFAULT NULL
)
RETURNS public.issue_assignments
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_actor_id uuid := auth.uid();
  v_issue public.issues;
  v_assignment public.issue_assignments;
BEGIN
  IF NOT public.is_admin() THEN
    RAISE EXCEPTION 'Only administrators can assign issues';
  END IF;

  SELECT * INTO v_issue
  FROM public.issues
  WHERE id = p_issue_id AND deleted_at IS NULL
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Issue not found';
  END IF;

  IF v_issue.status NOT IN ('verified', 'assigned', 'reopened', 'in_progress') THEN
    RAISE EXCEPTION 'Issue must be verified or reopened before assignment (current: %)', v_issue.status;
  END IF;

  -- Close any existing active assignment cleanly
  UPDATE public.issue_assignments
  SET status = 'reassigned', unassigned_at = now()
  WHERE issue_id = p_issue_id AND status = 'active';

  INSERT INTO public.issue_assignments (
    issue_id,
    assigned_to,
    assigned_by,
    team_label,
    status,
    notes,
    due_at
  ) VALUES (
    p_issue_id,
    p_staff_id,
    v_actor_id,
    p_team_label,
    'active',
    p_notes,
    p_due_at
  )
  RETURNING * INTO v_assignment;

  -- Transition status to 'assigned' if coming from verified/reopened
  IF v_issue.status IN ('verified', 'reopened') THEN
    PERFORM set_config('civiclens.allow_assign_transition', 'true', true);
    PERFORM public.transition_issue_status(
      p_issue_id,
      'assigned',
      coalesce(p_notes, 'Assigned to CivicLens field staff')
    );
    PERFORM set_config('civiclens.allow_assign_transition', 'false', true);
  END IF;

  INSERT INTO public.admin_audit_logs (
    actor_id,
    actor_role,
    action,
    target_table,
    target_id,
    after_data,
    reason
  ) VALUES (
    v_actor_id,
    'admin',
    'issue_assigned',
    'issue_assignments',
    v_assignment.id,
    jsonb_build_object(
      'issue_id', p_issue_id,
      'assigned_to', p_staff_id,
      'team_label', p_team_label
    ),
    p_notes
  );

  INSERT INTO public.notifications (
    recipient_id,
    issue_id,
    type,
    title_key,
    body_key,
    payload
  ) VALUES (
    p_staff_id,
    p_issue_id,
    'issue_assigned',
    'notifIssueAssignedTitle',
    'notifIssueAssignedBody',
    jsonb_build_object('reference_code', v_issue.reference_code)
  );

  RETURN v_assignment;
END;
$$;

-- 4. Moderator/Admin image moderation RPC (audited)
CREATE OR REPLACE FUNCTION public.moderate_issue_image(
  p_image_id uuid,
  p_status public.moderation_status,
  p_rejection_reason text DEFAULT NULL
)
RETURNS public.issue_images
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_actor_id uuid := auth.uid();
  v_role public.user_role := public.current_user_role();
  v_old public.issue_images;
  v_updated public.issue_images;
BEGIN
  IF NOT public.is_moderator_or_admin() THEN
    RAISE EXCEPTION 'Only moderators or admins can moderate images';
  END IF;

  SELECT * INTO v_old FROM public.issue_images WHERE id = p_image_id FOR UPDATE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Image not found';
  END IF;

  UPDATE public.issue_images
  SET
    moderation_status = p_status,
    moderated_by = v_actor_id,
    rejection_reason = CASE WHEN p_status = 'rejected' THEN p_rejection_reason ELSE NULL END
  WHERE id = p_image_id
  RETURNING * INTO v_updated;

  INSERT INTO public.admin_audit_logs (
    actor_id,
    actor_role,
    action,
    target_table,
    target_id,
    before_data,
    after_data,
    reason
  ) VALUES (
    v_actor_id,
    v_role,
    'image_moderated',
    'issue_images',
    p_image_id,
    jsonb_build_object('moderation_status', v_old.moderation_status),
    jsonb_build_object('moderation_status', p_status),
    p_rejection_reason
  );

  RETURN v_updated;
END;
$$;
