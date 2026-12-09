-- check_rate_limit

create or replace function public.check_rate_limit(
  p_key text,
  p_max int,
  p_window_seconds int
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_count int;
begin
  -- serialise concurrent calls for the same key so the count stays accurate
  perform pg_advisory_xact_lock(hashtext(p_key));

  select count(*) into v_count
  from public.rate_limits rl
  where rl.key = p_key
    and rl.hit_at > now() - make_interval(secs => p_window_seconds);

  if v_count < p_max then
    insert into public.rate_limits (key, hit_at) values (p_key, now());
    return true;
  end if;

  return false;
end;
$$;

-- redeem_pairing_code
create or replace function public.redeem_pairing_code(
  p_code_hash text,
  p_child_user_id uuid,
  p_platform text,
  p_app_version text,
  p_consents text[]
)
returns table (family_id uuid, device_id uuid)
language plpgsql
security definer
set search_path = ''
as $$
#variable_conflict use_column
declare
  v_code_id    uuid;
  v_family_id  uuid;
  v_device_id  uuid;
begin
  -- lock the code row so two redemptions cannot both succeed
  select pc.id, pc.family_id
    into v_code_id, v_family_id
  from public.pairing_codes pc
  where pc.code_hash = p_code_hash
    and pc.used_at is null
    and pc.expires_at > now()
  for update;

  if not found then
    raise exception 'invalid_code';
  end if;

  update public.pairing_codes
     set used_at = now()
   where id = v_code_id;

  -- a child re-pairing a new device keeps their existing membership
  insert into public.family_members (family_id, user_id, role)
  values (v_family_id, p_child_user_id, 'child')
  on conflict (family_id, user_id) do nothing;

  insert into public.devices (family_id, child_user_id, platform, app_version)
  values (v_family_id, p_child_user_id, p_platform, p_app_version)
  returning id into v_device_id;

  -- an unknown feature violates the consent_records check and rolls everything back
  insert into public.consent_records (family_id, device_id, user_id, feature)
  select distinct v_family_id, v_device_id, p_child_user_id, f
  from unnest(coalesce(p_consents, '{}'::text[])) as f;

  return query select v_family_id, v_device_id;
end;
$$;

-- export_family_data
-- pairing code hashes are left out.
create or replace function public.export_family_data(p_family_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'family', (
      select to_jsonb(f) from public.families f where f.id = p_family_id),
    'family_members', (
      select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb)
      from public.family_members x where x.family_id = p_family_id),
    'devices', (
      select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb)
      from public.devices x where x.family_id = p_family_id),
    'pairing_codes', (
      select coalesce(jsonb_agg(to_jsonb(x) - 'code_hash'), '[]'::jsonb)
      from public.pairing_codes x where x.family_id = p_family_id),
    'rules', (
      select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb)
      from public.rules x
      where x.device_id in (select d.id from public.devices d where d.family_id = p_family_id)),
    'usage_summaries', (
      select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb)
      from public.usage_summaries x
      where x.device_id in (select d.id from public.devices d where d.family_id = p_family_id)),
    'location_shares', (
      select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb)
      from public.location_shares x
      where x.device_id in (select d.id from public.devices d where d.family_id = p_family_id)),
    'screen_share_sessions', (
      select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb)
      from public.screen_share_sessions x
      where x.device_id in (select d.id from public.devices d where d.family_id = p_family_id)),
    'alerts', (
      select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb)
      from public.alerts x where x.family_id = p_family_id),
    'consent_records', (
      select coalesce(jsonb_agg(to_jsonb(x)), '[]'::jsonb)
      from public.consent_records x where x.family_id = p_family_id)
  );
$$;

-- delete_family_data
-- Deletes every row belonging to the family, children first.
-- It does NOT delete auth.users accounts. It also deletes consent_records,
create or replace function public.delete_family_data(p_family_id uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  delete from public.screen_share_sessions
   where device_id in (select d.id from public.devices d where d.family_id = p_family_id);
  delete from public.location_shares
   where device_id in (select d.id from public.devices d where d.family_id = p_family_id);
  delete from public.usage_summaries
   where device_id in (select d.id from public.devices d where d.family_id = p_family_id);
  delete from public.rules
   where device_id in (select d.id from public.devices d where d.family_id = p_family_id);

  delete from public.alerts          where family_id = p_family_id;
  delete from public.consent_records where family_id = p_family_id;
  delete from public.pairing_codes   where family_id = p_family_id;
  delete from public.devices         where family_id = p_family_id;
  delete from public.family_members  where family_id = p_family_id;
  delete from public.families        where id = p_family_id;
end;
$$;

-- Permissions: service_role only

revoke execute on function public.check_rate_limit(text, int, int)
  from public, anon, authenticated;
revoke execute on function public.redeem_pairing_code(text, uuid, text, text, text[])
  from public, anon, authenticated;
revoke execute on function public.export_family_data(uuid)
  from public, anon, authenticated;
revoke execute on function public.delete_family_data(uuid)
  from public, anon, authenticated;

grant execute on function public.check_rate_limit(text, int, int) to service_role;
grant execute on function public.redeem_pairing_code(text, uuid, text, text, text[]) to service_role;
grant execute on function public.export_family_data(uuid) to service_role;
grant execute on function public.delete_family_data(uuid) to service_role;