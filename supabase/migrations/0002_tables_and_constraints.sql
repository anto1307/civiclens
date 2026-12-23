-- 0002_tables_and_constraints.sql
-- CivicLens Phase 3: All 10 relational + PostGIS tables and public_profiles view.

CREATE SEQUENCE IF NOT EXISTS public.issue_reference_seq START 1 INCREMENT 1;

-- 1. profiles (1:1 with auth.users)
CREATE TABLE public.profiles (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role public.user_role NOT NULL DEFAULT 'citizen',
  display_name text NOT NULL DEFAULT '' CHECK (char_length(display_name) <= 80),
  avatar_path text,
  preferred_language text NOT NULL DEFAULT 'en' CHECK (preferred_language IN ('en', 'ta')),
  phone_e164 text,
  city text,
  state text,
  ward text,
  is_active boolean NOT NULL DEFAULT true,
  deleted_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- Public-safe projection preventing private PII (phone, ward) and role enumeration
CREATE VIEW public.public_profiles
WITH (security_invoker = false) AS
SELECT
  id,
  display_name,
  avatar_path
FROM public.profiles
WHERE is_active = true
  AND deleted_at IS NULL;

-- 2. issue_categories (bilingual en/ta)
CREATE TABLE public.issue_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slug text NOT NULL UNIQUE CHECK (slug ~ '^[a-z0-9_]+$'),
  name_en text NOT NULL,
  name_ta text NOT NULL,
  description_en text,
  description_ta text,
  icon_name text NOT NULL DEFAULT 'report_problem',
  color_hex text NOT NULL DEFAULT '#2563EB' CHECK (color_hex ~ '^#[0-9A-Fa-f]{6}$'),
  sort_order integer NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- 3. issues (PostGIS geography(Point, 4326))
CREATE TABLE public.issues (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  reference_code text NOT NULL UNIQUE,
  reporter_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  category_id uuid NOT NULL REFERENCES public.issue_categories(id) ON DELETE RESTRICT,
  assigned_to uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  duplicate_of_issue_id uuid REFERENCES public.issues(id) ON DELETE SET NULL,
  title text NOT NULL CHECK (char_length(btrim(title)) BETWEEN 5 AND 120),
  description text NOT NULL CHECK (char_length(btrim(description)) BETWEEN 10 AND 2000),
  status public.issue_status NOT NULL DEFAULT 'submitted',
  severity public.issue_severity NOT NULL DEFAULT 'medium',
  location extensions.geography(Point, 4326) NOT NULL,
  address_line text,
  landmark text,
  ward text,
  city text,
  state text,
  pincode text CHECK (pincode IS NULL OR pincode ~ '^[1-9][0-9]{5}$'),
  confirmation_count integer NOT NULL DEFAULT 0 CHECK (confirmation_count >= 0),
  comment_count integer NOT NULL DEFAULT 0 CHECK (comment_count >= 0),
  is_public boolean NOT NULL DEFAULT true,
  verified_at timestamptz,
  resolved_at timestamptz,
  deleted_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_issues_no_self_duplicate
    CHECK (duplicate_of_issue_id IS NULL OR duplicate_of_issue_id <> id),
  CONSTRAINT chk_issues_not_null_island
    CHECK (
      NOT (
        extensions.ST_X(location::extensions.geometry) = 0
        AND extensions.ST_Y(location::extensions.geometry) = 0
      )
    )
);

-- 4. issue_images (private Storage metadata)
CREATE TABLE public.issue_images (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  issue_id uuid NOT NULL REFERENCES public.issues(id) ON DELETE CASCADE,
  uploaded_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  moderated_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  image_type public.issue_image_type NOT NULL DEFAULT 'before',
  storage_bucket text NOT NULL DEFAULT 'issue-evidence'
    CHECK (storage_bucket = 'issue-evidence'),
  storage_path text NOT NULL UNIQUE,
  mime_type text NOT NULL CHECK (mime_type IN ('image/jpeg', 'image/png', 'image/webp')),
  file_size_bytes integer NOT NULL CHECK (file_size_bytes > 0 AND file_size_bytes <= 5242880),
  width_px integer CHECK (width_px IS NULL OR width_px > 0),
  height_px integer CHECK (height_px IS NULL OR height_px > 0),
  sha256_checksum text,
  moderation_status public.moderation_status NOT NULL DEFAULT 'pending',
  rejection_reason text,
  exif_stripped boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT chk_issue_images_rejection_reason
    CHECK (moderation_status <> 'rejected' OR char_length(btrim(coalesce(rejection_reason, ''))) > 0),
  CONSTRAINT chk_issue_images_storage_path_prefix
    CHECK (
      storage_path LIKE issue_id::text || '/' || image_type::text || '/%'
      AND storage_path ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}/(before|progress|after|additional)/[^/]+\.(jpe?g|png|webp)$'
    )
);

-- 5. issue_confirmations (one per user per issue)
CREATE TABLE public.issue_confirmations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  issue_id uuid NOT NULL REFERENCES public.issues(id) ON DELETE CASCADE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT uq_issue_confirmations_issue_user UNIQUE (issue_id, user_id)
);

-- 6. issue_comments (public discussion + internal staff/mod notes)
CREATE TABLE public.issue_comments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  issue_id uuid NOT NULL REFERENCES public.issues(id) ON DELETE CASCADE,
  author_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  parent_comment_id uuid REFERENCES public.issue_comments(id) ON DELETE CASCADE,
  body text NOT NULL CHECK (char_length(btrim(body)) BETWEEN 1 AND 1000),
  is_internal boolean NOT NULL DEFAULT false,
  moderation_status public.moderation_status NOT NULL DEFAULT 'approved',
  deleted_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- 7. issue_status_history (immutable append-only)
CREATE TABLE public.issue_status_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  issue_id uuid NOT NULL REFERENCES public.issues(id) ON DELETE CASCADE,
  from_status public.issue_status,
  to_status public.issue_status NOT NULL,
  changed_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  evidence_image_id uuid REFERENCES public.issue_images(id) ON DELETE SET NULL,
  reason text,
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 8. issue_assignments (admin -> staff CivicLens workflow)
CREATE TABLE public.issue_assignments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  issue_id uuid NOT NULL REFERENCES public.issues(id) ON DELETE CASCADE,
  assigned_to uuid NOT NULL REFERENCES public.profiles(id) ON DELETE RESTRICT,
  assigned_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  team_label text,
  status public.assignment_status NOT NULL DEFAULT 'active',
  notes text,
  due_at timestamptz,
  unassigned_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- 9. notifications (localization-key based for en/ta clients)
CREATE TABLE public.notifications (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  recipient_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  issue_id uuid REFERENCES public.issues(id) ON DELETE CASCADE,
  type public.notification_type NOT NULL,
  title_key text NOT NULL,
  body_key text NOT NULL,
  payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  is_read boolean NOT NULL DEFAULT false,
  read_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- 10. admin_audit_logs (immutable append-only)
CREATE TABLE public.admin_audit_logs (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  actor_role public.user_role NOT NULL,
  action text NOT NULL,
  target_table text NOT NULL,
  target_id uuid,
  before_data jsonb,
  after_data jsonb,
  reason text,
  request_id uuid,
  created_at timestamptz NOT NULL DEFAULT now()
);
