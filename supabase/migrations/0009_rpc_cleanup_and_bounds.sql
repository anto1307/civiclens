-- 0009_rpc_cleanup_and_bounds.sql
-- CivicLens Phase 3B:
--   1. Fix explicit notification_type cast warning in transition_issue_status (db lint 42804).
--   2. Add PostGIS bounding-box RPC get_issues_in_bounds for future map viewport queries.
--   3. Add audited soft_delete_issue RPC for moderators and admins.
-- Note: Does not modify previously applied migrations 0001-0008.

-- 1. Fix explicit enum cast in transition_issue_status()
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
  v_notif_type public.notification_type := 'issue_status_changed'::public.notification_type;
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

REVOKE ALL ON FUNCTION public.transition_issue_status FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.transition_issue_status TO authenticated;

-- 2. PostGIS bounding-box RPC for map viewport queries (uses geography GIST index)
CREATE OR REPLACE FUNCTION public.get_issues_in_bounds(
  p_min_lat double precision,
  p_min_lng double precision,
  p_max_lat double precision,
  p_max_lng double precision,
  p_category_id uuid DEFAULT NULL,
  p_statuses public.issue_status[] DEFAULT NULL,
  p_limit integer DEFAULT 100
)
RETURNS TABLE (
  id uuid,
  reference_code text,
  title text,
  status public.issue_status,
  severity public.issue_severity,
  category_id uuid,
  category_slug text,
  category_name_en text,
  category_name_ta text,
  category_color_hex text,
  lat double precision,
  lng double precision,
  confirmation_count integer,
  created_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY INVOKER
SET search_path = public, extensions
AS $$
DECLARE
  v_limit integer := LEAST(GREATEST(coalesce(p_limit, 100), 1), 200);
  v_bounds extensions.geography;
BEGIN
  IF p_min_lat < -90 OR p_min_lat > 90 OR p_max_lat < -90 OR p_max_lat > 90 THEN
    RAISE EXCEPTION 'Latitudes must be between -90 and 90';
  END IF;
  IF p_min_lng < -180 OR p_min_lng > 180 OR p_max_lng < -180 OR p_max_lng > 180 THEN
    RAISE EXCEPTION 'Longitudes must be between -180 and 180';
  END IF;
  IF p_min_lat >= p_max_lat OR p_min_lng >= p_max_lng THEN
    RAISE EXCEPTION 'Invalid bounding box: min must be less than max';
  END IF;

  v_bounds := extensions.ST_MakeEnvelope(
    p_min_lng,
    p_min_lat,
    p_max_lng,
    p_max_lat,
    4326
  )::extensions.geography;

  RETURN QUERY
  SELECT
    i.id,
    i.reference_code,
    i.title,
    i.status,
    i.severity,
    i.category_id,
    c.slug AS category_slug,
    c.name_en AS category_name_en,
    c.name_ta AS category_name_ta,
    c.color_hex AS category_color_hex,
    extensions.ST_Y(i.location::extensions.geometry) AS lat,
    extensions.ST_X(i.location::extensions.geometry) AS lng,
    i.confirmation_count,
    i.created_at
  FROM public.issues i
  JOIN public.issue_categories c ON c.id = i.category_id
  WHERE i.is_public = true
    AND i.deleted_at IS NULL
    AND extensions.ST_Intersects(i.location, v_bounds)
    AND (p_category_id IS NULL OR i.category_id = p_category_id)
    AND (p_statuses IS NULL OR i.status = ANY(p_statuses))
  ORDER BY i.created_at DESC
  LIMIT v_limit;
END;
$$;

REVOKE ALL ON FUNCTION public.get_issues_in_bounds FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_issues_in_bounds TO anon, authenticated;

-- 3. Audited soft-delete issue RPC (moderators and admins only)
CREATE OR REPLACE FUNCTION public.soft_delete_issue(
  p_issue_id uuid,
  p_reason text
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
  v_reason text := btrim(coalesce(p_reason, ''));
BEGIN
  IF v_actor_id IS NULL OR NOT public.is_moderator_or_admin() THEN
    RAISE EXCEPTION 'Only moderators or admins can soft-delete issues';
  END IF;

  IF char_length(v_reason) = 0 THEN
    RAISE EXCEPTION 'A reason is required to soft-delete an issue';
  END IF;

  SELECT * INTO v_issue
  FROM public.issues
  WHERE id = p_issue_id AND deleted_at IS NULL
  FOR UPDATE;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Issue not found or already deleted';
  END IF;

  -- Cancel any active assignment so staff queues stay consistent
  UPDATE public.issue_assignments
  SET
    status = 'cancelled',
    unassigned_at = now(),
    notes = coalesce(notes || ' | ', '') || 'Cancelled due to issue removal: ' || v_reason
  WHERE issue_id = p_issue_id AND status = 'active';

  PERFORM set_config('civiclens.allow_status_change', 'true', true);
  UPDATE public.issues
  SET deleted_at = now()
  WHERE id = p_issue_id
  RETURNING * INTO v_updated;
  PERFORM set_config('civiclens.allow_status_change', 'false', true);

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
    'issue_soft_deleted',
    'issues',
    p_issue_id,
    jsonb_build_object('status', v_issue.status, 'deleted_at', NULL),
    jsonb_build_object('status', v_updated.status, 'deleted_at', v_updated.deleted_at),
    v_reason
  );

  IF v_issue.reporter_id IS NOT NULL AND v_issue.reporter_id <> v_actor_id THEN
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
      'system'::public.notification_type,
      'notifIssueRemovedTitle',
      'notifIssueRemovedBody',
      jsonb_build_object('reference_code', v_issue.reference_code)
    );
  END IF;

  RETURN v_updated;
END;
$$;

REVOKE ALL ON FUNCTION public.soft_delete_issue FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.soft_delete_issue TO authenticated;
