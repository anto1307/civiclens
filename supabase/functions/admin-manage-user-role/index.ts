// Edge Function: admin-manage-user-role
// Privileged endpoint (service_role isolated server-side) for admin role/active updates.
// Hardened for H4 (UUID check, block deleted profiles, verify audit-log write) and CORS (M1).

import { createClient } from 'jsr:@supabase/supabase-js@2';

const ALLOWED_ROLES = new Set(['citizen', 'moderator', 'staff', 'admin']);
const UUID_REGEX = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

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
  const { data: actorProfile } = await adminClient
    .from('profiles')
    .select('role, is_active, deleted_at')
    .eq('id', user.id)
    .single();

  if (!actorProfile || actorProfile.role !== 'admin' || !actorProfile.is_active || actorProfile.deleted_at) {
    return jsonResponse({ error: 'Forbidden: admin role required' }, 403);
  }

  const body = await req.json().catch(() => null);
  const targetUserId = body?.target_user_id;
  const newRole = body?.role;
  const isActive = body?.is_active;
  const reason = typeof body?.reason === 'string' ? body.reason.trim() : '';

  if (typeof targetUserId !== 'string' || !UUID_REGEX.test(targetUserId) || !reason) {
    return jsonResponse({ error: 'Valid target_user_id UUID and reason are required' }, 400);
  }
  if (newRole !== undefined && !ALLOWED_ROLES.has(newRole)) {
    return jsonResponse({ error: 'Invalid role' }, 400);
  }
  if (targetUserId === user.id && (newRole !== undefined || isActive === false)) {
    return jsonResponse({ error: 'Admins cannot demote or deactivate themselves' }, 400);
  }

  const { data: before } = await adminClient
    .from('profiles')
    .select('role, is_active, deleted_at')
    .eq('id', targetUserId)
    .single();

  if (!before) {
    return jsonResponse({ error: 'Target user not found' }, 404);
  }
  if (before.deleted_at !== null) {
    return jsonResponse({ error: 'Cannot modify a deleted user profile' }, 409);
  }

  const patch: Record<string, unknown> = {};
  if (newRole !== undefined) patch.role = newRole;
  if (typeof isActive === 'boolean') patch.is_active = isActive;

  if (Object.keys(patch).length === 0) {
    return jsonResponse({ error: 'No changes requested' }, 400);
  }

  const { data: after, error: updateError } = await adminClient
    .from('profiles')
    .update(patch)
    .eq('id', targetUserId)
    .is('deleted_at', null)
    .select('id, role, is_active')
    .single();

  if (updateError) {
    return jsonResponse({ error: 'Failed to update profile' }, 500);
  }

  const requestId = crypto.randomUUID();
  const { error: auditError } = await adminClient.from('admin_audit_logs').insert({
    actor_id: user.id,
    actor_role: 'admin',
    action: 'user_role_or_status_updated',
    target_table: 'profiles',
    target_id: targetUserId,
    before_data: { role: before.role, is_active: before.is_active },
    after_data: patch,
    reason,
    request_id: requestId,
  });

  if (auditError) {
    // Attempt compensating rollback so un-audited privilege changes are not left behind
    await adminClient
      .from('profiles')
      .update({ role: before.role, is_active: before.is_active })
      .eq('id', targetUserId);
    return jsonResponse({ error: 'Audit log failed; change rolled back', request_id: requestId }, 500);
  }

  return jsonResponse({ profile: after, request_id: requestId });
});
