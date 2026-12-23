-- 0001_extensions_and_enums.sql
-- CivicLens Phase 3: Core extensions and PostgreSQL enums.
-- Note: CivicLens is an independent community platform (not an official govt app).

CREATE SCHEMA IF NOT EXISTS extensions;

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;
CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA extensions;

-- Authorization roles for CivicLens workflow
CREATE TYPE public.user_role AS ENUM (
  'citizen',
  'moderator',
  'staff',
  'admin'
);

-- Issue tracking lifecycle (resolution requires after-evidence + review)
CREATE TYPE public.issue_status AS ENUM (
  'submitted',
  'under_review',
  'verified',
  'rejected',
  'duplicate',
  'assigned',
  'in_progress',
  'resolution_submitted',
  'resolved',
  'reopened'
);

CREATE TYPE public.issue_severity AS ENUM (
  'low',
  'medium',
  'high',
  'critical'
);

CREATE TYPE public.issue_image_type AS ENUM (
  'before',
  'progress',
  'after',
  'additional'
);

CREATE TYPE public.moderation_status AS ENUM (
  'pending',
  'approved',
  'hidden',
  'rejected'
);

CREATE TYPE public.assignment_status AS ENUM (
  'active',
  'completed',
  'reassigned',
  'cancelled'
);

CREATE TYPE public.notification_type AS ENUM (
  'issue_verified',
  'issue_rejected',
  'issue_duplicate',
  'issue_assigned',
  'issue_status_changed',
  'issue_confirmed',
  'issue_commented',
  'resolution_submitted',
  'issue_resolved',
  'issue_reopened',
  'system'
);
