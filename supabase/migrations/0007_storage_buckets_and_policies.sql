-- 0007_storage_buckets_and_policies.sql
-- CivicLens Phase 3: Private Storage buckets and strict path-based RLS.

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES
  (
    'issue-evidence',
    'issue-evidence',
    false,
    5242880, -- 5 MB
    ARRAY['image/jpeg', 'image/png', 'image/webp']
  ),
  (
    'avatars',
    'avatars',
    false,
    2097152, -- 2 MB
    ARRAY['image/jpeg', 'image/png', 'image/webp']
  )
ON CONFLICT (id) DO NOTHING;

-- issue-evidence path convention: <issue_id>/<image_type>/<filename>.(jpg|jpeg|png|webp)
CREATE POLICY evidence_upload_policy
  ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'issue-evidence'
    AND array_length(storage.foldername(name), 1) = 2
    AND (storage.foldername(name))[1] ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
    AND (storage.foldername(name))[2] IN ('before', 'progress', 'after', 'additional')
    AND name ~* '\.(jpe?g|png|webp)$'
    AND (
      (
        (storage.foldername(name))[2] IN ('before', 'additional')
        AND EXISTS (
          SELECT 1 FROM public.issues i
          WHERE i.id = ((storage.foldername(name))[1])::uuid
            AND i.reporter_id = auth.uid()
            AND i.status IN ('submitted', 'under_review')
            AND i.deleted_at IS NULL
        )
      )
      OR (
        (storage.foldername(name))[2] IN ('progress', 'after')
        AND public.is_assigned_to_issue(((storage.foldername(name))[1])::uuid)
      )
      OR public.is_moderator_or_admin()
    )
  );

-- Reads go primarily through signed URLs; direct SELECT mirrors issue_images visibility.
CREATE POLICY evidence_read_policy
  ON storage.objects FOR SELECT TO authenticated
  USING (
    bucket_id = 'issue-evidence'
    AND EXISTS (
      SELECT 1 FROM public.issue_images img
      WHERE img.storage_bucket = 'issue-evidence'
        AND img.storage_path = name
        AND public.can_view_issue(img.issue_id)
        AND (
          img.moderation_status = 'approved'
          OR img.uploaded_by = auth.uid()
          OR public.is_assigned_to_issue(img.issue_id)
          OR public.is_moderator_or_admin()
        )
    )
  );

CREATE POLICY evidence_delete_policy
  ON storage.objects FOR DELETE TO authenticated
  USING (
    bucket_id = 'issue-evidence'
    AND (
      public.is_admin()
      OR EXISTS (
        SELECT 1 FROM public.issue_images img
        WHERE img.storage_bucket = 'issue-evidence'
          AND img.storage_path = name
          AND img.uploaded_by = auth.uid()
          AND img.moderation_status = 'pending'
      )
    )
  );

-- avatars path convention: <user_id>/<filename>.(jpg|jpeg|png|webp)
CREATE POLICY avatars_upload_own
  ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'avatars'
    AND array_length(storage.foldername(name), 1) = 1
    AND (storage.foldername(name))[1] = auth.uid()::text
    AND name ~* '\.(jpe?g|png|webp)$'
  );

-- Private avatars: owner or moderator/admin directly; other users via signed URL Edge Function.
CREATE POLICY avatars_read_own_or_mod
  ON storage.objects FOR SELECT TO authenticated
  USING (
    bucket_id = 'avatars'
    AND (
      (storage.foldername(name))[1] = auth.uid()::text
      OR public.is_moderator_or_admin()
    )
  );

CREATE POLICY avatars_delete_own
  ON storage.objects FOR DELETE TO authenticated
  USING (
    bucket_id = 'avatars'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );
