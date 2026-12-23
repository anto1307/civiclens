-- 0004_functions_and_triggers.sql
-- CivicLens Phase 3: Shared helpers, triggers, immutability guards, and RLS helper functions.

-- === Anti-recursion role/access helpers (SECURITY DEFINER, fixed search_path) ===

CREATE OR REPLACE FUNCTION public.current_user_role()
RETURNS public.user_role
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT p.role
  FROM public.profiles p
  WHERE p.id = auth.uid()
    AND p.is_active = true
    AND p.deleted_at IS NULL;
$$;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT coalesce(public.current_user_role() = 'admin', false);
$$;

CREATE OR REPLACE FUNCTION public.is_moderator_or_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT coalesce(public.current_user_role() IN ('moderator', 'admin'), false);
$$;

CREATE OR REPLACE FUNCTION public.is_staff_member()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT coalesce(public.current_user_role() = 'staff', false);
$$;

CREATE OR REPLACE FUNCTION public.is_assigned_to_issue(p_issue_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.issues i
    WHERE i.id = p_issue_id
      AND i.assigned_to = auth.uid()
      AND i.deleted_at IS NULL
  );
$$;

CREATE OR REPLACE FUNCTION public.can_view_issue(p_issue_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public, extensions
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.issues i
    WHERE i.id = p_issue_id
      AND (
        (i.is_public = true AND i.deleted_at IS NULL)
        OR i.reporter_id = auth.uid()
        OR i.assigned_to = auth.uid()
        OR public.is_moderator_or_admin()
      )
  );
$$;

-- === updated_at trigger ===

CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trg_issue_categories_updated_at
  BEFORE UPDATE ON public.issue_categories
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trg_issues_updated_at
  BEFORE UPDATE ON public.issues
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trg_issue_comments_updated_at
  BEFORE UPDATE ON public.issue_comments
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER trg_issue_assignments_updated_at
  BEFORE UPDATE ON public.issue_assignments
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

-- === Auto-create citizen profile on auth.users signup (never trusts client role) ===

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_display_name text;
  v_lang text;
BEGIN
  v_display_name := left(
    btrim(coalesce(NEW.raw_user_meta_data ->> 'display_name', '')),
    80
  );
  v_lang := coalesce(NEW.raw_user_meta_data ->> 'preferred_language', 'en');
  IF v_lang NOT IN ('en', 'ta') THEN
    v_lang := 'en';
  END IF;

  INSERT INTO public.profiles (id, role, display_name, preferred_language)
  VALUES (NEW.id, 'citizen', v_display_name, v_lang)
  ON CONFLICT (id) DO NOTHING;

  RETURN NEW;
END;
$$;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- === Prevent privilege escalation on profiles ===

CREATE OR REPLACE FUNCTION public.prevent_profile_privilege_escalation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_trusted boolean := coalesce(current_setting('civiclens.allow_profile_admin_update', true), '') = 'true';
BEGIN
  IF NOT v_trusted AND coalesce(auth.role(), '') <> 'service_role' THEN
    IF NEW.role IS DISTINCT FROM OLD.role THEN
      RAISE EXCEPTION 'Only administrators may change user roles';
    END IF;
    IF NEW.is_active IS DISTINCT FROM OLD.is_active THEN
      RAISE EXCEPTION 'Only administrators may change account active status';
    END IF;
    IF NEW.deleted_at IS DISTINCT FROM OLD.deleted_at THEN
      RAISE EXCEPTION 'Use account deletion workflow to remove a profile';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_profiles_prevent_escalation
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.prevent_profile_privilege_escalation();

-- === Issue reference code generation (CL-YYYY-XXXXXX) ===

CREATE OR REPLACE FUNCTION public.set_issue_reference_code()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  IF NEW.reference_code IS NULL OR btrim(NEW.reference_code) = '' THEN
    NEW.reference_code :=
      'CL-' ||
      to_char(now() AT TIME ZONE 'UTC', 'YYYY') ||
      '-' ||
      lpad(nextval('public.issue_reference_seq')::text, 6, '0');
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_issues_reference_code
  BEFORE INSERT ON public.issues
  FOR EACH ROW EXECUTE FUNCTION public.set_issue_reference_code();

-- === Initial status history record on issue insert ===

CREATE OR REPLACE FUNCTION public.log_initial_issue_status()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  INSERT INTO public.issue_status_history (
    issue_id,
    from_status,
    to_status,
    changed_by,
    reason
  ) VALUES (
    NEW.id,
    NULL,
    NEW.status,
    NEW.reporter_id,
    NULL
  );
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_issues_initial_history
  AFTER INSERT ON public.issues
  FOR EACH ROW EXECUTE FUNCTION public.log_initial_issue_status();

-- === Guard protected columns on direct issues UPDATE ===

CREATE OR REPLACE FUNCTION public.guard_issue_updates()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
  v_allow_status boolean := coalesce(current_setting('civiclens.allow_status_change', true), '') = 'true';
  v_allow_counters boolean := coalesce(current_setting('civiclens.allow_counter_update', true), '') = 'true';
  v_allow_assignment boolean := coalesce(current_setting('civiclens.allow_assignment_sync', true), '') = 'true';
BEGIN
  IF NEW.id IS DISTINCT FROM OLD.id
     OR NEW.reference_code IS DISTINCT FROM OLD.reference_code
     OR NEW.reporter_id IS DISTINCT FROM OLD.reporter_id THEN
    RAISE EXCEPTION 'Immutable issue identity fields cannot be modified';
  END IF;

  IF NOT v_allow_status AND coalesce(auth.role(), '') <> 'service_role' THEN
    IF NEW.status IS DISTINCT FROM OLD.status
       OR NEW.verified_at IS DISTINCT FROM OLD.verified_at
       OR NEW.resolved_at IS DISTINCT FROM OLD.resolved_at
       OR NEW.duplicate_of_issue_id IS DISTINCT FROM OLD.duplicate_of_issue_id
       OR NEW.deleted_at IS DISTINCT FROM OLD.deleted_at THEN
      RAISE EXCEPTION 'Issue status must be changed via transition_issue_status() RPC';
    END IF;
  END IF;

  IF NOT v_allow_counters AND coalesce(auth.role(), '') <> 'service_role' THEN
    IF NEW.confirmation_count IS DISTINCT FROM OLD.confirmation_count
       OR NEW.comment_count IS DISTINCT FROM OLD.comment_count THEN
      RAISE EXCEPTION 'Issue counters are maintained automatically';
    END IF;
  END IF;

  IF NOT v_allow_assignment AND coalesce(auth.role(), '') <> 'service_role' THEN
    IF NEW.assigned_to IS DISTINCT FROM OLD.assigned_to THEN
      RAISE EXCEPTION 'Issue assignment must be changed via assign_issue() RPC';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_issues_guard_updates
  BEFORE UPDATE ON public.issues
  FOR EACH ROW EXECUTE FUNCTION public.guard_issue_updates();

-- === Immutability guard for append-only audit/history tables ===

CREATE OR REPLACE FUNCTION public.prevent_immutable_table_mutation()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  RAISE EXCEPTION 'Table % is append-only and immutable', TG_TABLE_NAME;
END;
$$;

CREATE TRIGGER trg_issue_status_history_immutable
  BEFORE UPDATE OR DELETE ON public.issue_status_history
  FOR EACH ROW EXECUTE FUNCTION public.prevent_immutable_table_mutation();

CREATE TRIGGER trg_admin_audit_logs_immutable
  BEFORE UPDATE OR DELETE ON public.admin_audit_logs
  FOR EACH ROW EXECUTE FUNCTION public.prevent_immutable_table_mutation();

-- === Prevent self-confirmation & keep confirmation_count synced ===

CREATE OR REPLACE FUNCTION public.prevent_self_confirmation()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_reporter_id uuid;
BEGIN
  SELECT reporter_id INTO v_reporter_id
  FROM public.issues
  WHERE id = NEW.issue_id;

  IF v_reporter_id IS NOT NULL AND v_reporter_id = NEW.user_id THEN
    RAISE EXCEPTION 'Reporters cannot confirm their own issue';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_issue_confirmations_no_self
  BEFORE INSERT ON public.issue_confirmations
  FOR EACH ROW EXECUTE FUNCTION public.prevent_self_confirmation();

CREATE OR REPLACE FUNCTION public.sync_issue_confirmation_count()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
BEGIN
  PERFORM set_config('civiclens.allow_counter_update', 'true', true);
  IF TG_OP = 'INSERT' THEN
    UPDATE public.issues
    SET confirmation_count = confirmation_count + 1
    WHERE id = NEW.issue_id;
  ELSIF TG_OP = 'DELETE' THEN
    UPDATE public.issues
    SET confirmation_count = GREATEST(confirmation_count - 1, 0)
    WHERE id = OLD.issue_id;
  END IF;
  PERFORM set_config('civiclens.allow_counter_update', 'false', true);
  RETURN coalesce(NEW, OLD);
END;
$$;

CREATE TRIGGER trg_issue_confirmations_count
  AFTER INSERT OR DELETE ON public.issue_confirmations
  FOR EACH ROW EXECUTE FUNCTION public.sync_issue_confirmation_count();

-- === Guard comment hierarchy and immutable identity columns (H1) ===

CREATE OR REPLACE FUNCTION public.validate_comment_hierarchy_and_immutability()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_parent_issue_id uuid;
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF NEW.parent_comment_id IS NOT NULL THEN
      SELECT issue_id INTO v_parent_issue_id
      FROM public.issue_comments
      WHERE id = NEW.parent_comment_id AND deleted_at IS NULL;

      IF v_parent_issue_id IS NULL OR v_parent_issue_id <> NEW.issue_id THEN
        RAISE EXCEPTION 'Parent comment must belong to the same issue';
      END IF;
    END IF;
    RETURN NEW;
  END IF;

  -- TG_OP = 'UPDATE'
  IF NEW.id IS DISTINCT FROM OLD.id
     OR NEW.issue_id IS DISTINCT FROM OLD.issue_id
     OR NEW.author_id IS DISTINCT FROM OLD.author_id
     OR NEW.parent_comment_id IS DISTINCT FROM OLD.parent_comment_id
     OR NEW.created_at IS DISTINCT FROM OLD.created_at THEN
    RAISE EXCEPTION 'Comment identity and parent issue cannot be modified';
  END IF;

  IF NOT public.is_moderator_or_admin() AND coalesce(auth.role(), '') <> 'service_role' THEN
    IF NEW.is_internal IS DISTINCT FROM OLD.is_internal
       OR NEW.moderation_status IS DISTINCT FROM OLD.moderation_status
       OR NEW.deleted_at IS DISTINCT FROM OLD.deleted_at THEN
      RAISE EXCEPTION 'Only moderators or admins may alter comment moderation or visibility';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_issue_comments_guard
  BEFORE INSERT OR UPDATE ON public.issue_comments
  FOR EACH ROW EXECUTE FUNCTION public.validate_comment_hierarchy_and_immutability();

-- === Keep public comment_count synced ===

CREATE OR REPLACE FUNCTION public.sync_issue_comment_count()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_issue_id uuid := coalesce(NEW.issue_id, OLD.issue_id);
BEGIN
  PERFORM set_config('civiclens.allow_counter_update', 'true', true);
  UPDATE public.issues
  SET comment_count = (
    SELECT count(*)::integer
    FROM public.issue_comments c
    WHERE c.issue_id = v_issue_id
      AND c.is_internal = false
      AND c.moderation_status = 'approved'
      AND c.deleted_at IS NULL
  )
  WHERE id = v_issue_id;
  PERFORM set_config('civiclens.allow_counter_update', 'false', true);
  RETURN coalesce(NEW, OLD);
END;
$$;

CREATE TRIGGER trg_issue_comments_count
  AFTER INSERT OR DELETE OR UPDATE OF is_internal, moderation_status, deleted_at
  ON public.issue_comments
  FOR EACH ROW EXECUTE FUNCTION public.sync_issue_comment_count();

-- === Validate staff role (only when active) & sync issues.assigned_to (H2) ===

CREATE OR REPLACE FUNCTION public.validate_and_sync_assignment()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, extensions
AS $$
DECLARE
  v_assignee_role public.user_role;
BEGIN
  IF NEW.status = 'active' AND (
    TG_OP = 'INSERT'
    OR OLD.status <> 'active'
    OR NEW.assigned_to IS DISTINCT FROM OLD.assigned_to
  ) THEN
    SELECT role INTO v_assignee_role
    FROM public.profiles
    WHERE id = NEW.assigned_to
      AND is_active = true
      AND deleted_at IS NULL;

    IF v_assignee_role IS NULL OR v_assignee_role <> 'staff' THEN
      RAISE EXCEPTION 'Assignee must be an active staff account';
    END IF;
  END IF;

  PERFORM set_config('civiclens.allow_assignment_sync', 'true', true);
  IF NEW.status = 'active' THEN
    UPDATE public.issues
    SET assigned_to = NEW.assigned_to
    WHERE id = NEW.issue_id;
  ELSIF NEW.status IN ('reassigned', 'cancelled', 'completed') THEN
    UPDATE public.issues
    SET assigned_to = (
      SELECT a.assigned_to
      FROM public.issue_assignments a
      WHERE a.issue_id = NEW.issue_id
        AND a.status = 'active'
      LIMIT 1
    )
    WHERE id = NEW.issue_id;
  END IF;
  PERFORM set_config('civiclens.allow_assignment_sync', 'false', true);

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_issue_assignments_sync
  AFTER INSERT OR UPDATE ON public.issue_assignments
  FOR EACH ROW EXECUTE FUNCTION public.validate_and_sync_assignment();
