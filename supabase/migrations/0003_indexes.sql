-- 0003_indexes.sql
-- CivicLens Phase 3: Spatial (GIST), partial unique, and query performance indexes.

-- profiles
CREATE UNIQUE INDEX uq_profiles_phone_active
  ON public.profiles (phone_e164)
  WHERE phone_e164 IS NOT NULL AND deleted_at IS NULL;

CREATE INDEX idx_profiles_role_active
  ON public.profiles (role)
  WHERE is_active = true AND deleted_at IS NULL;

CREATE INDEX idx_profiles_state_city
  ON public.profiles (state, city);

-- issue_categories
CREATE INDEX idx_issue_categories_active_sort
  ON public.issue_categories (is_active, sort_order);

-- issues (PostGIS spatial index + feed/filter indexes)
CREATE INDEX idx_issues_location_gist
  ON public.issues USING GIST (location);

CREATE INDEX idx_issues_public_feed
  ON public.issues (status, created_at DESC)
  WHERE is_public = true AND deleted_at IS NULL;

CREATE INDEX idx_issues_category_status
  ON public.issues (category_id, status, created_at DESC)
  WHERE deleted_at IS NULL;

CREATE INDEX idx_issues_reporter
  ON public.issues (reporter_id, created_at DESC);

CREATE INDEX idx_issues_assigned_to
  ON public.issues (assigned_to, status)
  WHERE assigned_to IS NOT NULL AND deleted_at IS NULL;

CREATE INDEX idx_issues_state_city_ward
  ON public.issues (state, city, ward)
  WHERE deleted_at IS NULL;

-- issue_images
CREATE INDEX idx_issue_images_issue_type_mod
  ON public.issue_images (issue_id, image_type, moderation_status);

CREATE INDEX idx_issue_images_pending_mod
  ON public.issue_images (created_at ASC)
  WHERE moderation_status = 'pending';

CREATE INDEX idx_issue_images_uploader
  ON public.issue_images (uploaded_by);

-- issue_confirmations
CREATE INDEX idx_issue_confirmations_user
  ON public.issue_confirmations (user_id, created_at DESC);

-- issue_comments
CREATE INDEX idx_issue_comments_issue_created
  ON public.issue_comments (issue_id, created_at ASC)
  WHERE deleted_at IS NULL;

CREATE INDEX idx_issue_comments_author
  ON public.issue_comments (author_id, created_at DESC);

CREATE INDEX idx_issue_comments_internal
  ON public.issue_comments (issue_id, is_internal)
  WHERE is_internal = true AND deleted_at IS NULL;

-- issue_status_history
CREATE INDEX idx_issue_status_history_issue_created
  ON public.issue_status_history (issue_id, created_at ASC);

CREATE INDEX idx_issue_status_history_actor
  ON public.issue_status_history (changed_by, created_at DESC);

-- issue_assignments
CREATE UNIQUE INDEX uq_active_assignment_per_issue
  ON public.issue_assignments (issue_id)
  WHERE status = 'active';

CREATE INDEX idx_issue_assignments_staff_active
  ON public.issue_assignments (assigned_to, status)
  WHERE status = 'active';

CREATE INDEX idx_issue_assignments_issue_history
  ON public.issue_assignments (issue_id, created_at DESC);

-- notifications
CREATE INDEX idx_notifications_recipient_unread
  ON public.notifications (recipient_id, created_at DESC)
  WHERE is_read = false;

CREATE INDEX idx_notifications_recipient_all
  ON public.notifications (recipient_id, created_at DESC);

CREATE INDEX idx_notifications_issue
  ON public.notifications (issue_id)
  WHERE issue_id IS NOT NULL;

-- admin_audit_logs
CREATE INDEX idx_admin_audit_logs_created
  ON public.admin_audit_logs (created_at DESC);

CREATE INDEX idx_admin_audit_logs_actor
  ON public.admin_audit_logs (actor_id, created_at DESC);

CREATE INDEX idx_admin_audit_logs_target
  ON public.admin_audit_logs (target_table, target_id, created_at DESC);
