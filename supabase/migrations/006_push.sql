-- ============================================================
-- 006_push.sql
-- Push notifications (FCM): device tokens + a trigger that calls the
-- `notify-order-status` Edge Function when an order changes.
-- Depends on: 001, 003, 004, 005
-- Run in: Supabase Dashboard -> SQL Editor
--
-- ONE-TIME SETUP (run separately, with your own values) -------------
--
--   -- where the Edge Functions live (no trailing slash)
--   select vault.create_secret(
--     'https://YOUR-PROJECT-REF.supabase.co/functions/v1',
--     'functions_base_url'
--   );
--
--   -- shared secret: the trigger sends it, the Edge Function checks it.
--   -- Generate a long random value (e.g. `openssl rand -hex 32`) and use
--   -- the SAME value for the Edge Function secret ORDER_WEBHOOK_SECRET.
--   select vault.create_secret('PASTE-A-LONG-RANDOM-VALUE', 'order_webhook_secret');
--
-- (To change one later: select vault.update_secret(<secret id>, '<new value>');)
-- ============================================================

create extension if not exists pg_net;

-- 1) device_tokens: one row per phone that can receive pushes ----
create table if not exists public.device_tokens (
  id           uuid primary key default gen_random_uuid(),
  user_id      uuid not null references auth.users (id) on delete cascade,
  token        text not null unique,
  platform     text not null check (platform in ('android', 'ios', 'other')),
  created_at   timestamptz not null default now(),
  last_seen_at timestamptz not null default now()
);

create index if not exists device_tokens_user_idx on public.device_tokens (user_id);

-- RLS on and NO policies on purpose: customers never read tokens (they are
-- credentials to push to a device). The app uses the two RPCs below and the
-- Edge Function reads the table with the service role.
alter table public.device_tokens enable row level security;

-- 2) register_device_token ---------------------------------------
-- Upsert by token: if the same phone signs in with another account the token
-- simply moves to that account (a token identifies a device, not a person).
create or replace function public.register_device_token(
  p_token    text,
  p_platform text default 'other'
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_uid      uuid := auth.uid();
  v_platform text := case when p_platform in ('android', 'ios') then p_platform else 'other' end;
begin
  if v_uid is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;

  if p_token is null or char_length(p_token) < 20 or char_length(p_token) > 4096 then
    raise exception 'INVALID_TOKEN';
  end if;

  insert into public.device_tokens (user_id, token, platform)
  values (v_uid, p_token, v_platform)
  on conflict (token) do update
    set user_id      = excluded.user_id,
        platform     = excluded.platform,
        last_seen_at = now();

  -- Keep only the 10 most recent devices of this user
  delete from public.device_tokens
  where user_id = v_uid
    and id not in (
      select id from public.device_tokens
      where user_id = v_uid
      order by last_seen_at desc
      limit 10
    );
end;
$$;

-- 3) unregister_device_token (called on sign out) ----------------
create or replace function public.unregister_device_token(p_token text)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  if auth.uid() is null then
    raise exception 'NOT_AUTHENTICATED';
  end if;

  delete from public.device_tokens
  where token = p_token and user_id = auth.uid();
end;
$$;

revoke all on function public.register_device_token(text, text) from public, anon;
grant execute on function public.register_device_token(text, text) to authenticated;

revoke all on function public.unregister_device_token(text) from public, anon;
grant execute on function public.unregister_device_token(text) to authenticated;

-- 4) Trigger: tell the Edge Function that an order changed -------
-- Fires only when status or payment_status really changed. It never blocks
-- the order update: any failure here is logged as a warning and ignored.
create or replace function public.notify_order_change()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_url    text;
  v_secret text;
begin
  -- The customer did this themself (e.g. cancelled): no push needed.
  if auth.uid() is not null and auth.uid() = new.user_id then
    return new;
  end if;

  select decrypted_secret into v_url
    from vault.decrypted_secrets where name = 'functions_base_url';
  select decrypted_secret into v_secret
    from vault.decrypted_secrets where name = 'order_webhook_secret';

  if v_url is null or v_secret is null then
    raise warning 'notify_order_change: push is not configured (vault secrets missing)';
    return new;
  end if;

  perform net.http_post(
    url                  := v_url || '/notify-order-status',
    headers              := jsonb_build_object(
                              'Content-Type', 'application/json',
                              'x-webhook-secret', v_secret
                            ),
    body                 := jsonb_build_object(
                              'order_id',           new.id,
                              'user_id',            new.user_id,
                              'order_number',       new.order_number,
                              'old_status',         old.status,
                              'status',             new.status,
                              'old_payment_status', old.payment_status,
                              'payment_status',     new.payment_status,
                              'payment_method',     new.payment_method
                            ),
    timeout_milliseconds := 5000
  );

  return new;
exception when others then
  raise warning 'notify_order_change failed: %', sqlerrm;
  return new;
end;
$$;

drop trigger if exists orders_notify on public.orders;
create trigger orders_notify
  after update of status, payment_status on public.orders
  for each row
  when (old.status is distinct from new.status
        or old.payment_status is distinct from new.payment_status)
  execute function public.notify_order_change();

-- Debugging: the answer of every webhook call is stored by pg_net
--   select id, status_code, content, created
--   from net._http_response order by created desc limit 10;
