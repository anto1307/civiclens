// Edge Function: get-evidence-signed-urls
// Generates short-lived (15 min) signed URLs strictly for authorized paths.
// Defends against C1 (verifies issue_images.storage_path prefix matches issue_id/image_type)
// and supports CORS preflight (M1) plus optional avatars bucket signing.

import { createClient } from 'jsr:@supabase/supabase-js@2';

const SIGNED_URL_EXPIRES_SECONDS = 900;
const MAX_BATCH_SIZE = 50;
const ALLOWED_BUCKETS = new Set(['issue-evidence', 'avatars']);

const CORS_HEADERS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

function jsonResponse(body: unknown, status = 200): Response {
  return Response.json(body, { status, headers: CORS_HEADERS });
}

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response(null, { status: 204, headers: CORS_HEADERS });
  }
  if (req.method !== 'POST') {
    return jsonResponse({ error: 'Method not allowed' }, 405);
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!supabaseUrl || !anonKey || !serviceRoleKey) {
    return jsonResponse({ error: 'Server misconfigured' }, 500);
  }

  const body = await req.json().catch(() => null);
  const bucket = typeof body?.bucket === 'string' ? body.bucket : 'issue-evidence';
  if (!ALLOWED_BUCKETS.has(bucket)) {
    return jsonResponse({ error: 'Invalid bucket' }, 400);
  }

  const paths: unknown = body?.storage_paths;
  if (!Array.isArray(paths) || paths.length === 0 || paths.length > MAX_BATCH_SIZE) {
    return jsonResponse(
      { error: `storage_paths must be an array of 1 to ${MAX_BATCH_SIZE} items` },
      400,
    );
  }

  const requestedPaths = Array.from(
    new Set(paths.filter((p): p is string => typeof p === 'string' && p.trim().length > 0)),
  );
  if (requestedPaths.length === 0) {
    return jsonResponse({ error: 'No valid storage paths provided' }, 400);
  }

  // Only forward Authorization header when present so anonymous calls run cleanly as `anon`
  const authHeader = req.headers.get('Authorization')?.trim();
  const userClient = createClient(
    supabaseUrl,
    anonKey,
    authHeader ? { global: { headers: { Authorization: authHeader } } } : undefined,
  );

  let allowedPaths: string[] = [];

  if (bucket === 'issue-evidence') {
    const { data: visibleRows, error: queryError } = await userClient
      .from('issue_images')
      .select('issue_id, image_type, storage_path')
      .in('storage_path', requestedPaths);

    if (queryError) {
      return jsonResponse({ error: 'Failed to verify image access' }, 403);
    }

    // Defense-in-depth (C1): verify storage_path prefix matches DB row's issue_id/image_type
    allowedPaths = (visibleRows ?? [])
      .filter(
        (row) =>
          typeof row.storage_path === 'string' &&
          row.storage_path.startsWith(`${row.issue_id}/${row.image_type}/`),
      )
      .map((row) => row.storage_path as string);
  } else {
    // Public-safe avatar paths only (from active, non-deleted public_profiles)
    const { data: profileRows, error: profileError } = await userClient
      .from('public_profiles')
      .select('id, avatar_path')
      .in('avatar_path', requestedPaths);

    if (profileError) {
      return jsonResponse({ error: 'Failed to verify avatar access' }, 403);
    }

    allowedPaths = (profileRows ?? [])
      .filter(
        (row) =>
          typeof row.avatar_path === 'string' &&
          row.avatar_path.startsWith(`${row.id}/`),
      )
      .map((row) => row.avatar_path as string);
  }

  if (allowedPaths.length === 0) {
    return jsonResponse({ urls: {}, expires_in: SIGNED_URL_EXPIRES_SECONDS });
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey);
  const { data: signed, error: signError } = await adminClient.storage
    .from(bucket)
    .createSignedUrls(allowedPaths, SIGNED_URL_EXPIRES_SECONDS);

  if (signError) {
    return jsonResponse({ error: 'Failed to sign URLs' }, 500);
  }

  const urls: Record<string, string> = {};
  for (const item of signed ?? []) {
    if (item.path && item.signedUrl && !item.error) {
      urls[item.path] = item.signedUrl;
    }
  }

  return jsonResponse({ urls, expires_in: SIGNED_URL_EXPIRES_SECONDS });
});
