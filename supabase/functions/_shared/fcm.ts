// Firebase Cloud Messaging (HTTP v1) helpers for notify-order-status.
// Pure functions + two fetch calls, so they can be unit-tested (see fcm_test.ts).

const TOKEN_URL = 'https://oauth2.googleapis.com/token';
const FCM_SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

// ---------------------------------------------------------------------------
// Service account -> OAuth access token
// ---------------------------------------------------------------------------

export interface ServiceAccount {
  client_email: string;
  private_key: string;
  project_id: string;
}

/** Parses the JSON key downloaded from Firebase (Project settings -> Service accounts). */
export function parseServiceAccount(raw: string): ServiceAccount {
  const parsed = JSON.parse(raw);
  if (!parsed?.client_email || !parsed?.private_key || !parsed?.project_id) {
    throw new Error('Service account JSON must contain client_email, private_key and project_id');
  }
  return parsed as ServiceAccount;
}

export function base64UrlEncode(input: Uint8Array | string): string {
  const bytes = typeof input === 'string' ? new TextEncoder().encode(input) : input;
  let binary = '';
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
}

export function pemToDer(pem: string): Uint8Array {
  const base64 = pem
    .replace(/-----BEGIN [A-Z ]+-----/g, '')
    .replace(/-----END [A-Z ]+-----/g, '')
    .replace(/\s+/g, '');
  const binary = atob(base64);
  const bytes = new Uint8Array(binary.length);
  for (let i = 0; i < binary.length; i++) bytes[i] = binary.charCodeAt(i);
  return bytes;
}

/** Signed JWT (RS256) that Google exchanges for an access token. */
export async function buildJwtAssertion(
  account: ServiceAccount,
  nowSeconds: number,
): Promise<string> {
  const header = base64UrlEncode(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claims = base64UrlEncode(
    JSON.stringify({
      iss: account.client_email,
      scope: FCM_SCOPE,
      aud: TOKEN_URL,
      iat: nowSeconds,
      exp: nowSeconds + 3600,
    }),
  );
  const unsigned = `${header}.${claims}`;

  const key = await crypto.subtle.importKey(
    'pkcs8',
    pemToDer(account.private_key),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(unsigned),
  );
  return `${unsigned}.${base64UrlEncode(new Uint8Array(signature))}`;
}

let cached: { token: string; expiresAtMs: number } | null = null;

/** Access token for the FCM API. Cached while the function instance stays warm. */
export async function getAccessToken(account: ServiceAccount): Promise<string> {
  const now = Date.now();
  if (cached && cached.expiresAtMs - 5 * 60_000 > now) return cached.token;

  const assertion = await buildJwtAssertion(account, Math.floor(now / 1000));
  const response = await fetch(TOKEN_URL, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
    signal: AbortSignal.timeout(10_000),
  });

  if (!response.ok) {
    throw new Error(`Google token request failed (${response.status}): ${await response.text()}`);
  }

  const data = await response.json();
  cached = { token: data.access_token, expiresAtMs: now + Number(data.expires_in ?? 3600) * 1000 };
  return cached.token;
}

// ---------------------------------------------------------------------------
// What to tell the customer
// ---------------------------------------------------------------------------

export interface OrderChange {
  order_id: string;
  user_id: string;
  order_number: number;
  old_status: string;
  status: string;
  old_payment_status: string;
  payment_status: string;
  payment_method: string;
}

export interface PushContent {
  title: string;
  body: string;
}

const STATUS_MESSAGES: Record<string, (n: number) => PushContent> = {
  confirmed: (n) => ({
    title: 'Order confirmed',
    body: `Order #${n} was confirmed by the store.`,
  }),
  preparing: (n) => ({
    title: "We're preparing your order",
    body: `Order #${n} is being packed right now.`,
  }),
  out_for_delivery: (n) => ({
    title: 'Your order is on its way',
    body: `Order #${n} is out for delivery.`,
  }),
  delivered: (n) => ({
    title: 'Order delivered',
    body: `Order #${n} was delivered. Enjoy!`,
  }),
  cancelled: (n) => ({
    title: 'Order cancelled',
    body: `Order #${n} was cancelled.`,
  }),
};

/** Returns the notification for this change, or null when there is nothing to say. */
export function composeNotification(change: OrderChange): PushContent | null {
  const n = change.order_number;

  // A status change wins (delivering a cash order also flips payment to "paid": one push is enough).
  if (change.status !== change.old_status) {
    const make = STATUS_MESSAGES[change.status];
    if (!make) return null;

    const content = make(n);
    if (change.status === 'cancelled' && change.payment_status === 'paid') {
      content.body = `Order #${n} was cancelled. Your payment will be refunded.`;
    }
    return content;
  }

  if (change.payment_status !== change.old_payment_status) {
    if (change.payment_status === 'paid' && change.payment_method !== 'cod') {
      return { title: 'Payment received', body: `We received the payment for order #${n}.` };
    }
    if (change.payment_status === 'refunded') {
      return { title: 'Payment refunded', body: `Your payment for order #${n} was refunded.` };
    }
  }

  return null;
}

// ---------------------------------------------------------------------------
// FCM HTTP v1 request
// ---------------------------------------------------------------------------

/** Payload of one push. `data` values must be strings (FCM requirement). */
export function buildFcmMessage(token: string, content: PushContent, change: OrderChange) {
  return {
    message: {
      token,
      notification: { title: content.title, body: content.body },
      data: {
        type: 'order_status',
        order_id: change.order_id,
        status: change.status,
        payment_status: change.payment_status,
      },
      android: {
        priority: 'HIGH',
        notification: {
          channel_id: 'order_updates',
          // Same tag = a newer update of this order replaces the previous notification.
          tag: change.order_id,
          color: '#08650B',
        },
      },
      apns: {
        headers: { 'apns-priority': '10', 'apns-collapse-id': change.order_id },
        payload: { aps: { sound: 'default', 'thread-id': change.order_id } },
      },
    },
  };
}

export type SendResult = 'sent' | 'stale' | 'failed';

/**
 * 'stale' = the token is not valid anymore (app uninstalled / data cleared):
 * the caller deletes it. Anything else that fails is only logged.
 */
export async function sendFcm(
  projectId: string,
  accessToken: string,
  payload: unknown,
): Promise<SendResult> {
  const response = await fetch(`https://fcm.googleapis.com/v1/projects/${projectId}/messages:send`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${accessToken}`, 'Content-Type': 'application/json' },
    body: JSON.stringify(payload),
    signal: AbortSignal.timeout(10_000),
  });

  if (response.ok) return 'sent';

  const body = await response.json().catch(() => null);
  const details: Array<Record<string, unknown>> = body?.error?.details ?? [];
  const errorCode = details.find((d) => typeof d.errorCode === 'string')?.errorCode;

  if (response.status === 404 || errorCode === 'UNREGISTERED') return 'stale';

  console.warn('FCM send failed', response.status, JSON.stringify(body?.error ?? body));
  return 'failed';
}

// ---------------------------------------------------------------------------
// Misc
// ---------------------------------------------------------------------------

/** Constant-time string comparison (webhook secret). */
export function timingSafeEqualString(a: string, b: string): boolean {
  const encoder = new TextEncoder();
  const x = encoder.encode(a);
  const y = encoder.encode(b);
  let diff = x.length ^ y.length;
  const length = Math.max(x.length, y.length);
  for (let i = 0; i < length; i++) diff |= (x[i] ?? 0) ^ (y[i] ?? 0);
  return diff === 0;
}
