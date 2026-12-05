// Run with: deno test supabase/functions/_shared/fcm_test.ts
import { assertEquals, assertNotEquals } from 'jsr:@std/assert@1';
import {
  base64UrlEncode,
  buildFcmMessage,
  composeNotification,
  type OrderChange,
  parseServiceAccount,
  pemToDer,
  timingSafeEqualString,
} from './fcm.ts';

const base: OrderChange = {
  order_id: '0b9a5c3e-1f7d-4a3b-9c1e-2d4f6a8b0c1d',
  user_id: '7a1c9d02-5b7e-4c0a-8f31-0e6b2a9d4c11',
  order_number: 1012,
  old_status: 'pending',
  status: 'pending',
  old_payment_status: 'unpaid',
  payment_status: 'unpaid',
  payment_method: 'cod',
};

Deno.test('every status change has a message', () => {
  for (const status of ['confirmed', 'preparing', 'out_for_delivery', 'delivered', 'cancelled']) {
    const content = composeNotification({ ...base, status });
    assertNotEquals(content, null);
    assertEquals(content!.body.includes('#1012'), true);
  }
});

Deno.test('no message for pending or unknown statuses', () => {
  assertEquals(composeNotification({ ...base, status: 'pending', old_status: 'confirmed' }), null);
  assertEquals(composeNotification({ ...base, status: 'weird' }), null);
});

Deno.test('status change wins over the simultaneous payment change (cash delivered)', () => {
  const content = composeNotification({
    ...base,
    old_status: 'out_for_delivery',
    status: 'delivered',
    payment_status: 'paid',
  });
  assertEquals(content!.title, 'Order delivered');
});

Deno.test('cancelled after payment mentions the refund', () => {
  const content = composeNotification({
    ...base,
    old_status: 'confirmed',
    status: 'cancelled',
    payment_status: 'paid',
    payment_method: 'card',
  });
  assertEquals(content!.body.includes('refunded'), true);
});

Deno.test('payment notifications', () => {
  assertEquals(
    composeNotification({ ...base, payment_method: 'card', payment_status: 'paid' })!.title,
    'Payment received',
  );
  assertEquals(
    composeNotification({ ...base, payment_method: 'card', old_payment_status: 'paid', payment_status: 'refunded' })!.title,
    'Payment refunded',
  );
  // Cash orders become "paid" on delivery: no separate payment push
  assertEquals(composeNotification({ ...base, payment_method: 'cod', payment_status: 'paid' }), null);
  assertEquals(composeNotification({ ...base, payment_status: 'failed' }), null);
});

Deno.test('FCM message: string-only data and per-order replacement keys', () => {
  const { message } = buildFcmMessage('tok', { title: 't', body: 'b' }, { ...base, status: 'confirmed' });
  for (const value of Object.values(message.data)) assertEquals(typeof value, 'string');
  assertEquals(message.android.notification.tag, base.order_id);
  assertEquals(message.apns.headers['apns-collapse-id'], base.order_id);
});

Deno.test('service account parsing', () => {
  const ok = parseServiceAccount(JSON.stringify({ client_email: 'a@b', private_key: 'k', project_id: 'p' }));
  assertEquals(ok.project_id, 'p');
  let failed = false;
  try {
    parseServiceAccount('{"client_email":"a@b"}');
  } catch {
    failed = true;
  }
  assertEquals(failed, true);
});

Deno.test('base64url and PEM helpers', () => {
  assertEquals(base64UrlEncode('hello?>>'), 'aGVsbG8_Pj4');
  assertEquals(Array.from(pemToDer('-----BEGIN PRIVATE KEY-----\nAQID\n-----END PRIVATE KEY-----')), [1, 2, 3]);
});

Deno.test('timingSafeEqualString', () => {
  assertEquals(timingSafeEqualString('secret', 'secret'), true);
  assertEquals(timingSafeEqualString('secret', 'secreT'), false);
  assertEquals(timingSafeEqualString('secret', 'secret2'), false);
  assertEquals(timingSafeEqualString('', 'x'), false);
});
