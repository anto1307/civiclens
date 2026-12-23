-- 0006_rls_and_grants.sql
-- CivicLens Phase 3: Deny-by-default RLS policies and least-privilege grants.

-- Enable RLS on all 10 tables
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.issue_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.issues ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.issue_images ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.issue_confirmations ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.issue_comments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.issue_status_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.issue_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_audit_logs ENABLE ROW LEVEL SECURITY;

-- Restrict base grants and apply explicit least-privilege column grants
REVOKE ALL ON public.profiles FROM anon, authenticated;
GRANT SELECT ON public.profiles TO authenticated;
GRANT UPDATE (display_name, avatar_path, preferred_language, phone_e164, city, state, ward)
  ON public.profiles TO authenticated;

GRANT SELECT ON public.public_profiles TO anon, authenticated;

REVOKE ALL ON public.issue_categories FROM anon, authenticated;
GRANT SELECT ON public.issue_categories TO anon, authenticated;
GRANT INSERT, UPDATE ON public.issue_categories TO authenticated;

REVOKE ALL ON public.issues FROM anon, authenticated;
GRANT SELECT ON public.issues TO anon, authenticated;
GRANT INSERT (
  reporter_id, category_id, title, description, severity, location,
  address_line, landmark, ward, city, state, pincode, is_public
) ON public.issues TO authenticated;
GRANT UPDATE (
  category_id, title, description, severity, location,
  address_line, landmark, ward, city, state, pincode
) ON public.issues TO authenticated;

REVOKE ALL ON public.issue_images FROM anon, authenticated;
GRANT SELECT ON public.issue_images TO anon, authenticated;
GRANT INSERT (
  issue_id, uploaded_by, image_type, storage_bucket, storage_path,
  mime_type, file_size_bytes, width_px, height_px, sha256_checksum, exif_stripped
) ON public.issue_images TO authenticated;
GRANT DELETE ON public.issue_images TO authenticated;

REVOKE ALL ON public.issue_confirmations FROM anon, authenticated;
GRANT SELECT, INSERT, DELETE ON public.issue_confirmations TO authenticated;

REVOKE ALL ON public.issue_comments FROM anon, authenticated;
GRANT SELECT ON public.issue_comments TO anon, authenticated;
GRANT INSERT (issue_id, author_id, parent_comment_id, body, is_internal)
  ON public.issue_comments TO authenticated;
GRANT UPDATE (body, moderation_status, deleted_at)
  ON public.issue_comments TO authenticated;

REVOKE ALL ON public.issue_status_history FROM anon, authenticated;
GRANT SELECT ON public.issue_status_history TO anon, authenticated;

REVOKE ALL ON public.admin_audit_logs FROM anon, authenticated;
GRANT SELECT ON public.admin_audit_logs TO authenticated;

REVOKE ALL ON public.issue_assignments FROM anon, authenticated;
GRANT SELECT ON public.issue_assignments TO authenticated;

REVOKE ALL ON public.notifications FROM anon, authenticated;
GRANT SELECT, DELETE ON public.notifications TO authenticated;
GRANT UPDATE (is_read, read_at) ON public.notifications TO authenticated;

-- Restrict helper function EXECUTE privileges (grant only where RLS policies require)
REVOKE ALL ON FUNCTION public.current_user_role() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.current_user_role() TO anon, authenticated;

REVOKE ALL ON FUNCTION public.is_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin() TO anon, authenticated;

REVOKE ALL ON FUNCTION public.is_moderator_or_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_moderator_or_admin() TO anon, authenticated;

REVOKE ALL ON FUNCTION public.is_staff_member() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_staff_member() TO authenticated;

REVOKE ALL ON FUNCTION public.is_assigned_to_issue(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_assigned_to_issue(uuid) TO anon, authenticated;

REVOKE ALL ON FUNCTION public.can_view_issue(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.can_view_issue(uuid) TO anon, authenticated;

-- Restrict RPC execute privileges explicitly
REVOKE ALL ON FUNCTION public.get_nearby_issues FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_nearby_issues TO anon, authenticated;

REVOKE ALL ON FUNCTION public.transition_issue_status FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.transition_issue_status TO authenticated;

REVOKE ALL ON FUNCTION public.assign_issue FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.assign_issue TO authenticated;

REVOKE ALL ON FUNCTION public.moderate_issue_image FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.moderate_issue_image TO authenticated;

-- === 1. profiles ===
CREATE POLICY profiles_select_own_or_admin
  ON public.profiles FOR SELECT TO authenticated
  USING (id = auth.uid() OR public.is_admin());

CREATE POLICY profiles_update_own
  ON public.profiles FOR UPDATE TO authenticated
  USING (id = auth.uid() AND is_active = true AND deleted_at IS NULL)
  WITH CHECK (id = auth.uid());

-- === 2. issue_categories ===
CREATE POLICY categories_select_active_or_admin
  ON public.issue_categories FOR SELECT TO anon, authenticated
  USING (is_active = true OR public.is_admin());

CREATE POLICY categories_insert_admin
  ON public.issue_categories FOR INSERT TO authenticated
  WITH CHECK (public.is_admin());

CREATE POLICY categories_update_admin
  ON public.issue_categories FOR UPDATE TO authenticated
  USING (public.is_admin())
  WITH CHECK (public.is_admin());

-- === 3. issues ===
CREATE POLICY issues_select_policy
  ON public.issues FOR SELECT TO anon, authenticated
  USING (
    (is_public = true AND deleted_at IS NULL)
    OR reporter_id = auth.uid()
    OR assigned_to = auth.uid()
    OR public.is_moderator_or_admin()
  );

CREATE POLICY issues_insert_citizen
  ON public.issues FOR INSERT TO authenticated
  WITH CHECK (
    public.current_user_role() IS NOT NULL
    AND reporter_id = auth.uid()
    AND status = 'submitted'
    AND assigned_to IS NULL
    AND verified_at IS NULL
    AND resolved_at IS NULL
    AND duplicate_of_issue_id IS NULL
    AND deleted_at IS NULL
    AND confirmation_count = 0
    AND comment_count = 0
  );

CREATE POLICY issues_update_owner_before_review
  ON public.issues FOR UPDATE TO authenticated
  USING (
    reporter_id = auth.uid()
    AND status = 'submitted'
    AND deleted_at IS NULL
  )
  WITH CHECK (
    reporter_id = auth.uid()
    AND status = 'submitted'
  );

-- === 4. issue_images ===
CREATE POLICY issue_images_select_policy
  ON public.issue_images FOR SELECT TO anon, authenticated
  USING (
    public.can_view_issue(issue_id)
    AND (
      moderation_status = 'approved'
      OR uploaded_by = auth.uid()
      OR public.is_assigned_to_issue(issue_id)
      OR public.is_moderator_or_admin()
    )
  );

CREATE POLICY issue_images_insert_policy
  ON public.issue_images FOR INSERT TO authenticated
  WITH CHECK (
    public.current_user_role() IS NOT NULL
    AND uploaded_by = auth.uid()
    AND moderation_status = 'pending'
    AND storage_path LIKE issue_id::text || '/' || image_type::text || '/%'
    AND (
      (
        image_type IN ('before', 'additional')
        AND EXISTS (
          SELECT 1 FROM public.issues i
          WHERE i.id = issue_id
            AND i.reporter_id = auth.uid()
            AND i.status IN ('submitted', 'under_review')
            AND i.deleted_at IS NULL
        )
      )
      OR (
        image_type IN ('progress', 'after')
        AND public.is_assigned_to_issue(issue_id)
      )
      OR public.is_moderator_or_admin()
    )
  );

CREATE POLICY issue_images_delete_own_pending_or_admin
  ON public.issue_images FOR DELETE TO authenticated
  USING (
    (uploaded_by = auth.uid() AND moderation_status = 'pending')
    OR public.is_admin()
  );

-- === 5. issue_confirmations ===
CREATE POLICY confirmations_select_own_or_mod
  ON public.issue_confirmations FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR public.is_moderator_or_admin()
  );

CREATE POLICY confirmations_insert_policy
  ON public.issue_confirmations FOR INSERT TO authenticated
  WITH CHECK (
    public.current_user_role() IS NOT NULL
    AND user_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.issues i
      WHERE i.id = issue_id
        AND i.is_public = true
        AND i.deleted_at IS NULL
        AND i.status NOT IN ('rejected', 'duplicate')
        AND (i.reporter_id IS NULL OR i.reporter_id <> auth.uid())
    )
  );

CREATE POLICY confirmations_delete_own
  ON public.issue_confirmations FOR DELETE TO authenticated
  USING (user_id = auth.uid());

-- === 6. issue_comments ===
CREATE POLICY comments_select_policy
  ON public.issue_comments FOR SELECT TO anon, authenticated
  USING (
    public.can_view_issue(issue_id)
    AND deleted_at IS NULL
    AND (
      (is_internal = false AND moderation_status = 'approved')
      OR author_id = auth.uid()
      OR (is_internal = true AND (public.is_assigned_to_issue(issue_id) OR public.is_moderator_or_admin()))
    )
  );

CREATE POLICY comments_insert_policy
  ON public.issue_comments FOR INSERT TO authenticated
  WITH CHECK (
    public.current_user_role() IS NOT NULL
    AND author_id = auth.uid()
    AND public.can_view_issue(issue_id)
    AND deleted_at IS NULL
    AND (
      is_internal = false
      OR public.is_assigned_to_issue(issue_id)
      OR public.is_moderator_or_admin()
    )
  );

CREATE POLICY comments_update_own_or_mod
  ON public.issue_comments FOR UPDATE TO authenticated
  USING (
    (author_id = auth.uid() AND deleted_at IS NULL AND moderation_status = 'approved')
    OR public.is_moderator_or_admin()
  )
  WITH CHECK (
    (
      author_id = auth.uid()
      AND public.can_view_issue(issue_id)
      AND is_internal = false
      AND moderation_status = 'approved'
    )
    OR public.is_moderator_or_admin()
  );

-- === 7. issue_status_history (append-only via trigger/RPC) ===
CREATE POLICY status_history_select_policy
  ON public.issue_status_history FOR SELECT TO anon, authenticated
  USING (public.can_view_issue(issue_id));

-- === 8. issue_assignments ===
CREATE POLICY assignments_select_own_or_mod
  ON public.issue_assignments FOR SELECT TO authenticated
  USING (
    assigned_to = auth.uid()
    OR public.is_moderator_or_admin()
  );

-- === 9. notifications ===
CREATE POLICY notifications_select_own
  ON public.notifications FOR SELECT TO authenticated
  USING (recipient_id = auth.uid());

CREATE POLICY notifications_update_own
  ON public.notifications FOR UPDATE TO authenticated
  USING (recipient_id = auth.uid())
  WITH CHECK (recipient_id = auth.uid());

CREATE POLICY notifications_delete_own
  ON public.notifications FOR DELETE TO authenticated
  USING (recipient_id = auth.uid());

-- === 10. admin_audit_logs (read-only for admins) ===
CREATE POLICY audit_logs_select_admin
  ON public.admin_audit_logs FOR SELECT TO authenticated
  USING (public.is_admin());
