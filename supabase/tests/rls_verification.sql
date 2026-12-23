-- tests/rls_verification.sql
-- Comprehensive pgTAP suite for CivicLens schema, RLS, PostGIS, immutability,
-- role-based access control, and security invariants.
-- Runs strictly inside a rolled-back transaction (no persistent data modified).
-- Run with: supabase test db

BEGIN;

SELECT plan(74);

-- ============================================================================
-- 1. Schema, RLS enablement, constraints, indexes, and triggers
-- ============================================================================
SELECT has_table('public', 'profiles', 'profiles table exists');
SELECT has_table('public', 'issue_categories', 'issue_categories table exists');
SELECT has_table('public', 'issues', 'issues table exists');
SELECT has_table('public', 'issue_images', 'issue_images table exists');
SELECT has_table('public', 'issue_confirmations', 'issue_confirmations table exists');
SELECT has_table('public', 'issue_comments', 'issue_comments table exists');
SELECT has_table('public', 'issue_status_history', 'issue_status_history table exists');
SELECT has_table('public', 'issue_assignments', 'issue_assignments table exists');
SELECT has_table('public', 'notifications', 'notifications table exists');
SELECT has_table('public', 'admin_audit_logs', 'admin_audit_logs table exists');

SELECT results_eq(
  $$
  SELECT count(*)::int
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  WHERE n.nspname = 'public'
    AND c.relname IN (
      'profiles', 'issue_categories', 'issues', 'issue_images',
      'issue_confirmations', 'issue_comments', 'issue_status_history',
      'issue_assignments', 'notifications', 'admin_audit_logs'
    )
    AND c.relrowsecurity = true
  $$,
  ARRAY[10],
  'RLS is enabled on all 10 public tables'
);

SELECT hasnt_column('public', 'public_profiles', 'phone_e164', 'public_profiles hides phone_e164');
SELECT hasnt_column('public', 'public_profiles', 'ward', 'public_profiles hides ward');
SELECT hasnt_column('public', 'public_profiles', 'role', 'public_profiles hides role (M3)');

SELECT has_index('public', 'issues', 'idx_issues_location_gist', 'PostGIS GIST index exists');
SELECT has_index('public', 'issue_assignments', 'uq_active_assignment_per_issue', 'Partial unique active assignment index exists');
SELECT has_unique('public', 'issue_confirmations', 'One confirmation per user per issue unique constraint exists');
SELECT ok(EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_issue_images_storage_path_prefix'), 'C1 storage_path prefix constraint exists');
SELECT ok(EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'chk_issues_not_null_island'), 'M5 Null Island constraint exists');

SELECT has_trigger('public', 'profiles', 'trg_profiles_prevent_escalation', 'Profile escalation guard trigger exists');
SELECT has_trigger('public', 'issues', 'trg_issues_guard_updates', 'Issue column guard trigger exists');
SELECT has_trigger('public', 'issue_comments', 'trg_issue_comments_guard', 'H1 comment hierarchy/immutability trigger exists');
SELECT has_trigger('public', 'issue_confirmations', 'trg_issue_confirmations_no_self', 'Self-confirmation guard trigger exists');
SELECT has_trigger('public', 'issue_status_history', 'trg_issue_status_history_immutable', 'Status history immutability trigger exists');
SELECT has_trigger('public', 'admin_audit_logs', 'trg_admin_audit_logs_immutable', 'Audit log immutability trigger exists');

-- ============================================================================
-- 2. Seed disposable test identities (rolled back at end)
-- ============================================================================
-- Fixed UUIDs for deterministic assertions:
--   citizen_a: 11111111-1111-1111-1111-111111111111 (attempts role:'admin' in metadata!)
--   citizen_b: 22222222-2222-2222-2222-222222222222
--   mod:       33333333-3333-3333-3333-333333333333
--   staff1:    44444444-4444-4444-4444-444444444444 (assigned first, then deactivated for H2)
--   staff2:    55555555-5555-5555-5555-555555555555 (reassigned active staff)
--   admin:     66666666-6666-6666-6666-666666666666

INSERT INTO auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
VALUES
  ('11111111-1111-1111-1111-111111111111', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'citizena@test.local', 'x', now(), '{"provider":"email"}', '{"display_name":"Citizen A","role":"admin","preferred_language":"ta"}', now(), now()),
  ('22222222-2222-2222-2222-222222222222', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'citizenb@test.local', 'x', now(), '{"provider":"email"}', '{"display_name":"Citizen B"}', now(), now()),
  ('33333333-3333-3333-3333-333333333333', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'mod@test.local', 'x', now(), '{"provider":"email"}', '{"display_name":"Mod"}', now(), now()),
  ('44444444-4444-4444-4444-444444444444', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'staff1@test.local', 'x', now(), '{"provider":"email"}', '{"display_name":"Staff 1"}', now(), now()),
  ('55555555-5555-5555-5555-555555555555', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'staff2@test.local', 'x', now(), '{"provider":"email"}', '{"display_name":"Staff 2"}', now(), now()),
  ('66666666-6666-6666-6666-666666666666', '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated', 'admin@test.local', 'x', now(), '{"provider":"email"}', '{"display_name":"Admin"}', now(), now());

-- Verify signup trigger ignored client-supplied role='admin'
SELECT is(
  (SELECT role FROM public.profiles WHERE id = '11111111-1111-1111-1111-111111111111'),
  'citizen'::public.user_role,
  'on_auth_user_created ignores client-supplied role metadata and assigns citizen'
);

-- Elevate test accounts as postgres (migration owner)
SELECT set_config('civiclens.allow_profile_admin_update', 'true', true);
UPDATE public.profiles SET role = 'moderator' WHERE id = '33333333-3333-3333-3333-333333333333';
UPDATE public.profiles SET role = 'staff'     WHERE id IN ('44444444-4444-4444-4444-444444444444', '55555555-5555-5555-5555-555555555555');
UPDATE public.profiles SET role = 'admin'     WHERE id = '66666666-6666-6666-6666-666666666666';
SELECT set_config('civiclens.allow_profile_admin_update', 'false', true);

-- ============================================================================
-- 3. Anonymous access checks
-- ============================================================================
SET LOCAL ROLE anon;
SELECT throws_ok('SELECT id FROM public.admin_audit_logs LIMIT 1', '42501', NULL, 'anon denied SELECT on admin_audit_logs');
SELECT throws_ok('SELECT id FROM public.profiles LIMIT 1', '42501', NULL, 'anon denied SELECT on profiles');
SELECT throws_ok('SELECT id FROM public.notifications LIMIT 1', '42501', NULL, 'anon denied SELECT on notifications');
SELECT is((SELECT count(*)::int FROM public.issue_categories), 8, 'anon can read 8 seeded bilingual categories');
SELECT throws_ok(
  $$ SELECT * FROM public.get_nearby_issues(13.0827, 80.2707, 5000, NULL, NULL, 'evil_sort') $$,
  'P0001',
  NULL,
  'M5: invalid p_sort raises exception'
);
RESET ROLE;

-- ============================================================================
-- 4. Citizen A creates Chennai issue, Citizen B creates Mumbai issue
-- ============================================================================
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}', true);

-- Cannot self-escalate role
SELECT throws_ok(
  $$ UPDATE public.profiles SET role = 'admin' WHERE id = '11111111-1111-1111-1111-111111111111' $$,
  '42501',
  NULL,
  'citizen cannot UPDATE profiles.role (column grant denied)'
);

-- Cannot read another user private profile
SELECT is(
  (SELECT count(*)::int FROM public.profiles WHERE id = '22222222-2222-2222-2222-222222222222'),
  0,
  'citizen cannot read another user private profile'
);

-- Cannot insert at Null Island (0, 0)
SELECT throws_ok(
  $$
  INSERT INTO public.issues (reporter_id, category_id, title, description, location)
  VALUES (
    '11111111-1111-1111-1111-111111111111',
    (SELECT id FROM public.issue_categories WHERE slug = 'pothole_road_damage'),
    'Null island bug',
    'Uninitialized GPS coordinates must be rejected.',
    extensions.ST_SetSRID(extensions.ST_MakePoint(0, 0), 4326)::extensions.geography
  )
  $$,
  '23514',
  NULL,
  'M5: Null Island (0,0) coordinates rejected'
);

-- Valid Chennai issue insert (13.0827 N, 80.2707 E -> lng=80.2707, lat=13.0827)
INSERT INTO public.issues (reporter_id, category_id, title, description, location, city, state)
VALUES (
  '11111111-1111-1111-1111-111111111111',
  (SELECT id FROM public.issue_categories WHERE slug = 'pothole_road_damage'),
  'Deep pothole on Anna Salai',
  'Large pothole causing two-wheeler danger near signal.',
  extensions.ST_SetSRID(extensions.ST_MakePoint(80.2707, 13.0827), 4326)::extensions.geography,
  'Chennai',
  'Tamil Nadu'
);

SELECT ok(
  (SELECT reference_code ~ '^CL-[0-9]{4}-[0-9]{6}$' FROM public.issues WHERE title = 'Deep pothole on Anna Salai'),
  'reference_code generated as CL-YYYY-XXXXXX'
);

SELECT is(
  (SELECT count(*)::int FROM public.issue_status_history WHERE issue_id = (SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai')),
  1,
  'Initial status history record created automatically'
);

-- Citizen cannot directly update status (column grant denied)
SELECT throws_ok(
  $$ UPDATE public.issues SET status = 'verified' WHERE title = 'Deep pothole on Anna Salai' $$,
  '42501',
  NULL,
  'citizen cannot UPDATE issues.status directly'
);

-- Citizen cannot verify via RPC
SELECT throws_ok(
  $$ SELECT public.transition_issue_status((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'verified') $$,
  'P0001',
  NULL,
  'citizen cannot verify issue via transition_issue_status RPC'
);

-- Citizen cannot self-confirm own issue
SELECT throws_ok(
  $$ INSERT INTO public.issue_confirmations (issue_id, user_id) VALUES ((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), '11111111-1111-1111-1111-111111111111') $$,
  'P0001',
  NULL,
  'citizen cannot self-confirm own issue'
);

-- Citizen cannot forge storage_path for another issue (C1)
SELECT throws_ok(
  $$
  INSERT INTO public.issue_images (issue_id, uploaded_by, image_type, storage_path, mime_type, file_size_bytes)
  VALUES (
    (SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'),
    '11111111-1111-1111-1111-111111111111',
    'before',
    '99999999-9999-9999-9999-999999999999/before/stolen.webp',
    'image/webp',
    12345
  )
  $$,
  '42501',
  NULL,
  'C1: citizen cannot insert issue_images row with mismatched issue_id storage_path'
);

-- Citizen cannot post internal comment
SELECT throws_ok(
  $$
  INSERT INTO public.issue_comments (issue_id, author_id, body, is_internal)
  VALUES ((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), '11111111-1111-1111-1111-111111111111', 'Sneaky internal', true)
  $$,
  '42501',
  NULL,
  'citizen cannot post internal comment'
);

-- Valid public comment by Citizen A
INSERT INTO public.issue_comments (issue_id, author_id, body, is_internal)
VALUES ((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), '11111111-1111-1111-1111-111111111111', 'Reported this morning.', false);

-- H1: Citizen cannot rewrite issue_id on existing comment (column grant denied)
SELECT throws_ok(
  $$ UPDATE public.issue_comments SET issue_id = '99999999-9999-9999-9999-999999999999' WHERE author_id = '11111111-1111-1111-1111-111111111111' $$,
  '42501',
  NULL,
  'H1: citizen cannot rewrite comment issue_id'
);

-- ============================================================================
-- 5. Citizen B: confirmations, Mumbai issue, PostGIS distance filter
-- ============================================================================
SELECT set_config('request.jwt.claims', '{"sub":"22222222-2222-2222-2222-222222222222","role":"authenticated"}', true);

INSERT INTO public.issues (reporter_id, category_id, title, description, location, city, state)
VALUES (
  '22222222-2222-2222-2222-222222222222',
  (SELECT id FROM public.issue_categories WHERE slug = 'water_leakage'),
  'Burst pipe in Bandra West',
  'Water leaking continuously on the street corner.',
  extensions.ST_SetSRID(extensions.ST_MakePoint(72.8295, 19.0596), 4326)::extensions.geography,
  'Mumbai',
  'Maharashtra'
);

-- Confirm Chennai issue once -> count = 1
INSERT INTO public.issue_confirmations (issue_id, user_id)
VALUES ((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), '22222222-2222-2222-2222-222222222222');

SELECT is(
  (SELECT confirmation_count FROM public.issues WHERE title = 'Deep pothole on Anna Salai'),
  1,
  'Confirmation trigger increments confirmation_count to 1'
);

-- Duplicate confirmation rejected
SELECT throws_ok(
  $$ INSERT INTO public.issue_confirmations (issue_id, user_id) VALUES ((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), '22222222-2222-2222-2222-222222222222') $$,
  '23505',
  NULL,
  'Duplicate confirmation rejected by unique constraint'
);

-- PostGIS: searching near Chennai (5km) returns Chennai issue ONLY (not Mumbai)
SELECT is(
  (SELECT array_agg(title) FROM public.get_nearby_issues(13.0827, 80.2707, 5000)),
  ARRAY['Deep pothole on Anna Salai'],
  'PostGIS get_nearby_issues returns Chennai issue and excludes Mumbai issue'
);

-- ============================================================================
-- 6. Moderator verifies issue; cannot assign
-- ============================================================================
SELECT set_config('request.jwt.claims', '{"sub":"33333333-3333-3333-3333-333333333333","role":"authenticated"}', true);

SELECT is(
  (public.transition_issue_status((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'verified', 'Checked field photos')).status,
  'verified'::public.issue_status,
  'Moderator can verify submitted issue'
);

SELECT throws_ok(
  $$ SELECT public.assign_issue((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), '44444444-4444-4444-4444-444444444444') $$,
  'P0001',
  NULL,
  'Moderator cannot assign issues (admin-only)'
);

-- ============================================================================
-- 7. Admin: H3 blocked, assign_issue works, H2 reassign deactivated staff works
-- ============================================================================
SELECT set_config('request.jwt.claims', '{"sub":"66666666-6666-6666-6666-666666666666","role":"authenticated"}', true);

SELECT throws_ok(
  $$ SELECT public.transition_issue_status((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'assigned', 'Direct bypass') $$,
  'P0001',
  NULL,
  'H3: admin cannot enter assigned status bypassing assign_issue()'
);

SELECT is(
  (public.assign_issue((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), '44444444-4444-4444-4444-444444444444', 'Civic Team A', 'Please inspect')).status,
  'active'::public.assignment_status,
  'Admin can assign verified issue to active staff1'
);

SELECT is(
  (SELECT assigned_to FROM public.issues WHERE title = 'Deep pothole on Anna Salai'),
  '44444444-4444-4444-4444-444444444444'::uuid,
  'assign_issue syncs issues.assigned_to to staff1'
);

-- Deactivate staff1 as postgres, then reassign as admin (tests H2!)
RESET ROLE;
SELECT set_config('civiclens.allow_profile_admin_update', 'true', true);
UPDATE public.profiles SET is_active = false WHERE id = '44444444-4444-4444-4444-444444444444';
SELECT set_config('civiclens.allow_profile_admin_update', 'false', true);

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', '{"sub":"66666666-6666-6666-6666-666666666666","role":"authenticated"}', true);

SELECT is(
  (public.assign_issue((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), '55555555-5555-5555-5555-555555555555', 'Civic Team B', 'Reassigned after staff1 deactivated')).assigned_to,
  '55555555-5555-5555-5555-555555555555'::uuid,
  'H2: admin can reassign away from deactivated staff1 to active staff2'
);

-- ============================================================================
-- 8. Staff 1 (unassigned) blocked; Staff 2 (assigned) progresses + after-evidence
-- ============================================================================
SELECT set_config('request.jwt.claims', '{"sub":"44444444-4444-4444-4444-444444444444","role":"authenticated"}', true);
SELECT throws_ok(
  $$ SELECT public.transition_issue_status((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'in_progress') $$,
  'P0001',
  NULL,
  'Deactivated/unassigned staff1 cannot update staff2 issue'
);

SELECT set_config('request.jwt.claims', '{"sub":"55555555-5555-5555-5555-555555555555","role":"authenticated"}', true);
SELECT is(
  (public.transition_issue_status((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'in_progress')).status,
  'in_progress'::public.issue_status,
  'Assigned staff2 can move issue to in_progress'
);

-- Cannot submit resolution without after-evidence photo
SELECT throws_ok(
  $$ SELECT public.transition_issue_status((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'resolution_submitted', 'Done') $$,
  'P0001',
  NULL,
  'Staff2 cannot submit resolution without after-evidence photo'
);

-- Upload valid after-evidence photo metadata matching <issue_id>/after/<file>.webp
INSERT INTO public.issue_images (issue_id, uploaded_by, image_type, storage_path, mime_type, file_size_bytes, exif_stripped)
VALUES (
  (SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'),
  '55555555-5555-5555-5555-555555555555',
  'after',
  (SELECT id::text FROM public.issues WHERE title = 'Deep pothole on Anna Salai') || '/after/fixed-road.webp',
  'image/webp',
  204800,
  true
);

SELECT is(
  (public.transition_issue_status((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'resolution_submitted', 'Patched pothole')).status,
  'resolution_submitted'::public.issue_status,
  'Staff2 can submit resolution after uploading after-evidence photo'
);

-- Staff2 cannot mark issue resolved directly
SELECT throws_ok(
  $$ SELECT public.transition_issue_status((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'resolved') $$,
  'P0001',
  NULL,
  'Staff2 cannot self-approve resolution'
);

-- Staff2 can post internal note on assigned issue
INSERT INTO public.issue_comments (issue_id, author_id, body, is_internal)
VALUES ((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), '55555555-5555-5555-5555-555555555555', 'Internal patch check note.', true);

-- Citizen B cannot see internal note
SELECT set_config('request.jwt.claims', '{"sub":"22222222-2222-2222-2222-222222222222","role":"authenticated"}', true);
SELECT is(
  (SELECT count(*)::int FROM public.issue_comments WHERE is_internal = true),
  0,
  'Citizen B cannot read internal staff comments'
);

-- ============================================================================
-- 9. Moderator approves after-evidence, resolves, and reopens (M4)
-- ============================================================================
SELECT set_config('request.jwt.claims', '{"sub":"33333333-3333-3333-3333-333333333333","role":"authenticated"}', true);

-- Cannot resolve while after-evidence is still pending moderation
SELECT throws_ok(
  $$ SELECT public.transition_issue_status((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'resolved') $$,
  'P0001',
  NULL,
  'Cannot resolve while after-evidence image is still pending approval'
);

SELECT is(
  (public.moderate_issue_image((SELECT id FROM public.issue_images WHERE image_type = 'after'), 'approved')).moderation_status,
  'approved'::public.moderation_status,
  'Moderator can approve after-evidence image'
);

SELECT is(
  (public.transition_issue_status((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'resolved', 'Verified fix')).status,
  'resolved'::public.issue_status,
  'Moderator can resolve after approving after-evidence'
);

-- M4: evidence_image_id automatically recorded even when omitted
SELECT is(
  (SELECT evidence_image_id FROM public.issue_status_history WHERE issue_id = (SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai') AND to_status = 'resolved' ORDER BY created_at DESC LIMIT 1),
  (SELECT id FROM public.issue_images WHERE image_type = 'after'),
  'M4: resolved history row stores actual approved evidence_image_id'
);

-- M4: reopening clears resolved_at
SELECT is(
  (public.transition_issue_status((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'reopened', 'Pothole reopened after rain')).resolved_at,
  NULL,
  'M4: reopening clears resolved_at to NULL'
);

-- ============================================================================
-- 10. Immutability of history and audit logs (even as postgres!)
-- ============================================================================
RESET ROLE;
SELECT throws_ok(
  $$ DELETE FROM public.issue_status_history $$,
  'P0001',
  NULL,
  'issue_status_history rejects DELETE even as postgres'
);
SELECT throws_ok(
  $$ UPDATE public.admin_audit_logs SET reason = 'tampered' $$,
  'P0001',
  NULL,
  'admin_audit_logs rejects UPDATE even as postgres'
);

-- ============================================================================
-- 11. Migration 0009: get_issues_in_bounds and soft_delete_issue RPCs
-- ============================================================================
SET LOCAL ROLE anon;
SELECT is(
  (SELECT array_agg(title) FROM public.get_issues_in_bounds(13.0, 80.2, 13.2, 80.35)),
  ARRAY['Deep pothole on Anna Salai'],
  '0009: anon get_issues_in_bounds returns Chennai issue and excludes Mumbai'
);

SELECT throws_ok(
  $$ SELECT * FROM public.get_issues_in_bounds(13.5, 80.2, 13.0, 80.35) $$,
  'P0001',
  NULL,
  '0009: get_issues_in_bounds rejects inverted bounding box'
);

-- Citizen cannot soft-delete issues
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', '{"sub":"11111111-1111-1111-1111-111111111111","role":"authenticated"}', true);
SELECT throws_ok(
  $$ SELECT public.soft_delete_issue((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'Trying to delete') $$,
  'P0001',
  NULL,
  '0009: citizen cannot call soft_delete_issue'
);

-- Moderator requires non-blank reason
SELECT set_config('request.jwt.claims', '{"sub":"33333333-3333-3333-3333-333333333333","role":"authenticated"}', true);
SELECT throws_ok(
  $$ SELECT public.soft_delete_issue((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), '   ') $$,
  'P0001',
  NULL,
  '0009: soft_delete_issue requires a non-blank reason'
);

-- Moderator soft-deletes issue cleanly
SELECT ok(
  (public.soft_delete_issue((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'Duplicate spam report')).deleted_at IS NOT NULL,
  '0009: moderator can soft-delete issue with reason'
);

-- Soft-deleting an already deleted issue raises error
SELECT throws_ok(
  $$ SELECT public.soft_delete_issue((SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai'), 'Again') $$,
  'P0001',
  NULL,
  '0009: soft_delete_issue rejects already-deleted issue'
);

-- Audit log recorded and active assignment cancelled
RESET ROLE;
SELECT is(
  (SELECT count(*)::int FROM public.admin_audit_logs WHERE action = 'issue_soft_deleted'),
  1,
  '0009: soft_delete_issue writes admin_audit_logs entry'
);
SELECT is(
  (SELECT count(*)::int FROM public.issue_assignments WHERE issue_id = (SELECT id FROM public.issues WHERE title = 'Deep pothole on Anna Salai') AND status = 'active'),
  0,
  '0009: soft_delete_issue cancels active assignment'
);
SELECT is(
  (SELECT assigned_to FROM public.issues WHERE title = 'Deep pothole on Anna Salai'),
  NULL,
  '0009: soft_delete_issue clears issues.assigned_to'
);

-- Public bounding-box query no longer returns soft-deleted issue
SET LOCAL ROLE anon;
SELECT is(
  (SELECT count(*)::int FROM public.get_issues_in_bounds(13.0, 80.2, 13.2, 80.35)),
  0,
  '0009: soft-deleted issue is excluded from public get_issues_in_bounds'
);
RESET ROLE;

SELECT * FROM finish();
ROLLBACK;
