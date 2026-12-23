// Edge Function: delete-my-account
// DPDP-aligned self-service account anonymization preserving public infrastructure history.
// Hardened for H4 (remove avatar objects, delete Auth account BEFORE anonymizing profile) and CORS (M1).

import { createClient } from 'jsr:@supabase/supabase-js@2';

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

  const authHeader = req.headers.get('Authorization')?.trim();
  if (!authHeader) {
    return jsonResponse({ error: 'Unauthorized' }, 401);
  }

  const userClient = createClient(supabaseUrl, anonKey, {
    global: { headers: { Authorization: authHeader } },
  });

  const { data: { user }, error: authError } = await userClient.auth.getUser();
  if (authError || !user) {
    return jsonResponse({ error: 'Unauthorized' }, 401);
  }

  const adminClient = createClient(supabaseUrl, serviceRoleKey);

  // 1. Delete Auth user first (soft delete) so profile stays intact if Auth deletion fails.
  const { error: deleteError } = await adminClient.auth.admin.deleteUser(user.id, true);
  if (deleteError) {
    return jsonResponse({ error: 'Failed to delete auth account' }, 500);
  }

  // 2. Anonymize PII fields in profile (preserve public infrastructure issue history).
  const { error: profileError } = await adminClient
    .from('profiles')
    .update({
      display_name: 'Deleted User',
      avatar_path: null,
      phone_e164: null,
      city: null,
      state: null,
      ward: null,
      is_active: false,
      deleted_at: new Date().toISOString(),
    })
    .eq('id', user.id);

  if (profileError) {
    return jsonResponse(
      { error: 'Auth account deleted, but profile anonymization requires manual retry' },
      500,
    );
  }

  // 3. Remove avatar files owned by the user (best-effort cleanup).
  const { data: avatarFiles } = await adminClient.storage
    .from('avatars')
    .list(user.id, { limit: 100 });

  if (avatarFiles && avatarFiles.length > 0) {
    const objectPaths = avatarFiles.map((file) => `${user.id}/${file.name}`);
    await adminClient.storage.from('avatars').remove(objectPaths);
  }

  return jsonResponse({ deleted: true });
});
