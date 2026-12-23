// POST /functions/v1/notify-order-status   (called by the `orders_notify` database trigger)
//
// DEPLOY WITH:  supabase functions deploy notify-order-status --no-verify-jwt
//
// The caller is Postgres (pg_net), not a user, so there is no JWT. The request is
// accepted only if it carries the shared secret in `x-webhook-secret`.
//
// Secrets (supabase secrets set ...):
//   ORDER_WEBHOOK_SECRET        same value as the vault secret `order_webhook_secret`
//   FCM_SERVICE_ACCOUNT_JSON    the whole service-account key file from Firebase
// Provided by Supabase: SUPABASE_URL, SUPABASE_SECRET_KEYS

import { createClient } from 'npm:@supabase/supabase-js@2';
import { json } from '../_shared/cors.ts';
import { getSecretKey } from '../_shared/keys.ts';
import {
  buildFcmMessage,
  composeNotification,
  getAccessToken,
  type OrderChange,
  parseServiceAccount,
  sendFcm,
  timingSafeEqualString,
} from '../_shared/fcm.ts';

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

Deno.serve(async (req: Request) => {
  console.log('notify-order-status: request received');
  if (req.method !== 'POST') return json({ error: 'METHOD_NOT_ALLOWED' }, 405);

  const webhookSecret = Deno.env.get('ORDER_WEBHOOK_SECRET');
  const serviceAccountJson = Deno.env.get('FCM_SERVICE_ACCOUNT_JSON');
  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const serviceKey = getSecretKey();
  if (!webhookSecret || !serviceAccountJson || !supabaseUrl || !serviceKey) {
    console.error('notify-order-status: missing environment variables');
    return json({ error: 'SERVER_MISCONFIGURED' }, 500);
  }

  // 1) Only our own database may call this
  const provided = req.headers.get('x-webhook-secret') ?? '';
  if (!timingSafeEqualString(provided, webhookSecret)) {
    console.warn('notify-order-status: invalid webhook secret');
    return json({ error: 'UNAUTHORIZED' }, 401);
  }

  // 2) Validate the payload
  let change: OrderChange;
  try {
    change = await req.json();
  } catch {
    return json({ error: 'INVALID_JSON' }, 400);
  }
  if (!UUID.test(String(change?.order_id)) || !UUID.test(String(change?.user_id))) {
    return json({ error: 'INVALID_PAYLOAD' }, 400);
  }

  // 3) Is there anything to say?
  const content = composeNotification(change);
  if (!content) return json({ ignored: 'nothing_to_notify' });

  // 4) Which devices?
  const supabase = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });
  const { data: rows, error } = await supabase
    .from('device_tokens')
    .select('token')
    .eq('user_id', change.user_id);

  if (error) {
    console.error('notify-order-status: token query failed', error);
    return json({ error: 'DB_ERROR' }, 500);
  }
  const tokens = (rows ?? []).map((row: { token: string }) => row.token);
  if (tokens.length === 0) return json({ sent: 0, reason: 'no_devices' });

  // 5) Send
  let account;
  try {
    account = parseServiceAccount(serviceAccountJson);
  } catch (e) {
    console.error('notify-order-status: bad FCM_SERVICE_ACCOUNT_JSON', e);
    return json({ error: 'SERVER_MISCONFIGURED' }, 500);
  }

  let accessToken: string;
  try {
    accessToken = await getAccessToken(account);
  } catch (e) {
    console.error('notify-order-status: could not get a Google access token', e);
    return json({ error: 'PROVIDER_ERROR' }, 502);
  }

  const results = await Promise.all(
    tokens.map(async (token: string) => ({
      token,
      result: await sendFcm(account.project_id, accessToken, buildFcmMessage(token, content, change)),
    })),
  );

  // 6) Forget devices that no longer exist
  const stale = results.filter((r) => r.result === 'stale').map((r) => r.token);
  if (stale.length > 0) {
    const { error: deleteError } = await supabase.from('device_tokens').delete().in('token', stale);
    if (deleteError) console.warn('notify-order-status: could not delete stale tokens', deleteError);
  }

  const summary = {
    sent: results.filter((r) => r.result === 'sent').length,
    failed: results.filter((r) => r.result === 'failed').length,
    removed: stale.length,
  };
  console.log('notify-order-status', { orderId: change.order_id, status: change.status, ...summary });
  return json(summary);
});
