-- Additional RLS, export, pairing, and family-deletion regression tests.

begin;
create extension if not exists pgtap with schema extensions;
select * from no_plan();

-- Fixtures (superuser; RLS does not apply).
insert into auth.users (id, email) values
  ('a0000000-0000-0000-0000-000000000011', 'parent-a@example.test'),
  ('b0000000-0000-0000-0000-000000000011', 'parent-b@example.test'),
  ('c0000000-0000-0000-0000-000000000011', 'child-a1@example.test'),
  ('c0000000-0000-0000-0000-000000000012', 'child-a2@example.test'),
  ('c0000000-0000-0000-0000-000000000013', 'child-b@example.test');

insert into public.families (id, name, created_by) values
  ('f0000000-0000-0000-0000-000000000011', 'Family A', 'a0000000-0000-0000-0000-000000000011'),
  ('f0000000-0000-0000-0000-000000000012', 'Family B', 'b0000000-0000-0000-0000-000000000011');

insert into public.family_members (family_id, user_id, role) values
  ('f0000000-0000-0000-0000-000000000011', 'c0000000-0000-0000-0000-000000000011', 'child'),
  ('f0000000-0000-0000-0000-000000000011', 'c0000000-0000-0000-0000-000000000012', 'child'),
  ('f0000000-0000-0000-0000-000000000012', 'c0000000-0000-0000-0000-000000000013', 'child');

insert into public.devices (id, family_id, child_user_id, platform) values
  ('d0000000-0000-0000-0000-000000000011',
   'f0000000-0000-0000-0000-000000000011',
   'c0000000-0000-0000-0000-000000000011', 'android'),
  ('d0000000-0000-0000-0000-000000000012',
   'f0000000-0000-0000-0000-000000000011',
   'c0000000-0000-0000-0000-000000000012', 'ios'),
  ('d0000000-0000-0000-0000-000000000013',
   'f0000000-0000-0000-0000-000000000012',
   'c0000000-0000-0000-0000-000000000013', 'android');

insert into public.pairing_codes (family_id, created_by, code_hash, expires_at) values
  ('f0000000-0000-0000-0000-000000000011',
   'a0000000-0000-0000-0000-000000000011', 'export-a', now() + interval '10 minutes'),
  ('f0000000-0000-0000-0000-000000000012',
   'b0000000-0000-0000-0000-000000000011', 'export-b', now() + interval '10 minutes'),
  ('f0000000-0000-0000-0000-000000000011',
   'a0000000-0000-0000-0000-000000000011', 'repair-a', now() + interval '10 minutes');

insert into public.rules (device_id, app_category, daily_limit_minutes) values
  ('d0000000-0000-0000-0000-000000000011', 'social', 60),
  ('d0000000-0000-0000-0000-000000000013', 'games', 30);
insert into public.usage_summaries (device_id, summary_date) values
  ('d0000000-0000-0000-0000-000000000011', current_date),
  ('d0000000-0000-0000-0000-000000000013', current_date);
insert into public.location_shares (device_id, enabled) values
  ('d0000000-0000-0000-0000-000000000011', true),
  ('d0000000-0000-0000-0000-000000000013', true);
insert into public.screen_share_sessions (device_id, requested_by) values
  ('d0000000-0000-0000-0000-000000000011', 'a0000000-0000-0000-0000-000000000011'),
  ('d0000000-0000-0000-0000-000000000013', 'b0000000-0000-0000-0000-000000000011');
insert into public.alerts (family_id, device_id, type) values
  ('f0000000-0000-0000-0000-000000000011', 'd0000000-0000-0000-0000-000000000011', 'limit_reached'),
  ('f0000000-0000-0000-0000-000000000012', 'd0000000-0000-0000-0000-000000000013', 'limit_reached');
insert into public.consent_records (family_id, device_id, user_id, feature) values
  ('f0000000-0000-0000-0000-000000000011',
   'd0000000-0000-0000-0000-000000000011',
   'c0000000-0000-0000-0000-000000000011', 'usage_summaries'),
  ('f0000000-0000-0000-0000-000000000012',
   'd0000000-0000-0000-0000-000000000013',
   'c0000000-0000-0000-0000-000000000013', 'usage_summaries');

-- Export contains only the requested family's records.
select is(
  public.export_family_data('f0000000-0000-0000-0000-000000000011') -> 'family' ->> 'name',
  'Family A', 'export: requested family is included');
select is(
  jsonb_array_length(public.export_family_data('f0000000-0000-0000-0000-000000000011') -> 'family_members'),
  3, 'export: only family A members are included');
select is(
  jsonb_array_length(public.export_family_data('f0000000-0000-0000-0000-000000000011') -> 'devices'),
  2, 'export: only family A devices are included');
select is(
  jsonb_array_length(public.export_family_data('f0000000-0000-0000-0000-000000000011') -> 'pairing_codes'),
  2, 'export: only family A pairing codes are included');
select ok(
  not exists (
    select 1
    from jsonb_array_elements(
      public.export_family_data('f0000000-0000-0000-0000-000000000011') -> 'pairing_codes') e
    where e ? 'code_hash'),
  'export: pairing code hashes are excluded');
select is(
  jsonb_array_length(public.export_family_data('f0000000-0000-0000-0000-000000000011') -> 'rules'),
  1, 'export: only family A rules are included');
select is(
  jsonb_array_length(public.export_family_data('f0000000-0000-0000-0000-000000000011') -> 'usage_summaries'),
  1, 'export: only family A usage is included');
select is(
  jsonb_array_length(public.export_family_data('f0000000-0000-0000-0000-000000000011') -> 'location_shares'),
  1, 'export: only family A location shares are included');
select is(
  jsonb_array_length(public.export_family_data('f0000000-0000-0000-0000-000000000011') -> 'screen_share_sessions'),
  1, 'export: only family A screen-share sessions are included');
select is(
  jsonb_array_length(public.export_family_data('f0000000-0000-0000-0000-000000000011') -> 'alerts'),
  1, 'export: only family A alerts are included');
select is(
  jsonb_array_length(public.export_family_data('f0000000-0000-0000-0000-000000000011') -> 'consent_records'),
  1, 'export: only family A consent records are included');

-- Re-pairing an existing child retains one membership and accepts an empty consent list.
select lives_ok(
  $$ select * from public.redeem_pairing_code(
       'repair-a', 'c0000000-0000-0000-0000-000000000011', 'android', '2.0', '{}') $$,
  'redeem: existing child can pair another device without consents');
select is(
  (select count(*) from public.family_members
   where family_id = 'f0000000-0000-0000-0000-000000000011'
     and user_id = 'c0000000-0000-0000-0000-000000000011')::int,
  1, 'redeem: re-pairing does not duplicate family membership');
select is(
  (select count(*) from public.devices
   where family_id = 'f0000000-0000-0000-0000-000000000011'
     and child_user_id = 'c0000000-0000-0000-0000-000000000011')::int,
  2, 'redeem: re-pairing creates the additional device');
select is(
  (select count(*) from public.consent_records
   where device_id in (
     select id from public.devices
     where family_id = 'f0000000-0000-0000-0000-000000000011'
       and child_user_id = 'c0000000-0000-0000-0000-000000000011')
     and feature in ('usage_summaries', 'location_sharing'))::int,
  1, 'redeem: empty consents do not create consent records');

-- Parent A can perform permitted writes; child A1 can only write their own device.
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"a0000000-0000-0000-0000-000000000011","role":"authenticated"}';

update public.families set name = 'Family A Updated'
where id = 'f0000000-0000-0000-0000-000000000011';
select is(
  (select name from public.families where id = 'f0000000-0000-0000-0000-000000000011'),
  'Family A Updated', 'RLS: family parent can rename their family');

insert into public.rules (device_id, app_category, daily_limit_minutes)
values ('d0000000-0000-0000-0000-000000000011', 'education', 90);
select is(
  (select count(*) from public.rules
   where device_id = 'd0000000-0000-0000-0000-000000000011'
     and app_category = 'education')::int,
  1, 'RLS: family parent can add a device rule');

update public.devices set status = 'paused'
where id = 'd0000000-0000-0000-0000-000000000011';
select is(
  (select status from public.devices where id = 'd0000000-0000-0000-0000-000000000011'),
  'paused', 'RLS: family parent can update a device');

update public.alerts set read_at = now()
where family_id = 'f0000000-0000-0000-0000-000000000011';
select isnt(
  (select read_at from public.alerts
   where family_id = 'f0000000-0000-0000-0000-000000000011'),
  null, 'RLS: family parent can mark an alert read');

insert into public.screen_share_sessions (device_id, requested_by)
values ('d0000000-0000-0000-0000-000000000012',
        'a0000000-0000-0000-0000-000000000011');
select is(
  (select count(*) from public.screen_share_sessions
   where device_id = 'd0000000-0000-0000-0000-000000000012'
     and requested_by = 'a0000000-0000-0000-0000-000000000011')::int,
  1, 'RLS: family parent can request a screen-share session');

reset role;
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"c0000000-0000-0000-0000-000000000011","role":"authenticated","is_anonymous":true}';

select lives_ok(
  $$ insert into public.usage_summaries (device_id, summary_date)
     values ('d0000000-0000-0000-0000-000000000011', current_date - 1) $$,
  'RLS: child can add usage for their own device');
select throws_ok(
  $$ insert into public.usage_summaries (device_id, summary_date)
     values ('d0000000-0000-0000-0000-000000000012', current_date - 1) $$,
  '42501', null, 'RLS: child cannot add usage for another child device');

update public.location_shares set enabled = false
where device_id = 'd0000000-0000-0000-0000-000000000011';
select is(
  (select enabled from public.location_shares
   where device_id = 'd0000000-0000-0000-0000-000000000011'),
  false, 'RLS: child can update location sharing on their own device');
select throws_ok(
  $$ insert into public.location_shares (device_id, enabled)
     values ('d0000000-0000-0000-0000-000000000012', true) $$,
  '42501', null, 'RLS: child cannot enable location sharing for another child device');

insert into public.consent_records (family_id, device_id, user_id, feature)
values ('f0000000-0000-0000-0000-000000000011',
        'd0000000-0000-0000-0000-000000000011',
        'c0000000-0000-0000-0000-000000000011', 'screen_sharing');
select is(
  (select count(*) from public.consent_records
   where user_id = 'c0000000-0000-0000-0000-000000000011'
     and feature = 'screen_sharing')::int,
  1, 'RLS: family member can record their own consent');

-- The actual anon database role has no family data access or server-function access.
reset role;
set local role anon;
set local request.jwt.claims = '{"role":"anon"}';
select is_empty($$ select 1 from public.families $$, 'anon: cannot read families');
select is_empty($$ select 1 from public.pairing_codes $$, 'anon: cannot read pairing codes');
select is_empty($$ select 1 from public.retention_config $$, 'anon: cannot read retention config');
select is_empty($$ select 1 from public.rate_limits $$, 'anon: cannot read rate limits');
select throws_ok(
  $$ select public.export_family_data('f0000000-0000-0000-0000-000000000011') $$,
  '42501', null, 'anon: cannot call export_family_data');
select throws_ok(
  $$ select public.delete_family_data('f0000000-0000-0000-0000-000000000011') $$,
  '42501', null, 'anon: cannot call delete_family_data');

-- Deleting family A removes all associated rows and leaves family B untouched.
reset role;
select lives_ok(
  $$ select public.delete_family_data('f0000000-0000-0000-0000-000000000011') $$,
  'delete: removes family A data');
select is_empty(
  $$ select 1 from public.families where id = 'f0000000-0000-0000-0000-000000000011' $$,
  'delete: family A is removed');
select is_empty(
  $$ select 1 from public.family_members where family_id = 'f0000000-0000-0000-0000-000000000011' $$,
  'delete: family A memberships are removed');
select is_empty(
  $$ select 1 from public.devices where family_id = 'f0000000-0000-0000-0000-000000000011' $$,
  'delete: family A devices are removed');
select is_empty(
  $$ select 1 from public.pairing_codes where family_id = 'f0000000-0000-0000-0000-000000000011' $$,
  'delete: family A pairing codes are removed');
select is_empty(
  $$ select 1 from public.rules
     where device_id in ('d0000000-0000-0000-0000-000000000011',
                         'd0000000-0000-0000-0000-000000000012') $$,
  'delete: family A rules are removed');
select is_empty(
  $$ select 1 from public.usage_summaries
     where device_id in ('d0000000-0000-0000-0000-000000000011',
                         'd0000000-0000-0000-0000-000000000012') $$,
  'delete: family A usage summaries are removed');
select is_empty(
  $$ select 1 from public.location_shares
     where device_id in ('d0000000-0000-0000-0000-000000000011',
                         'd0000000-0000-0000-0000-000000000012') $$,
  'delete: family A location shares are removed');
select is_empty(
  $$ select 1 from public.screen_share_sessions
     where device_id in ('d0000000-0000-0000-0000-000000000011',
                         'd0000000-0000-0000-0000-000000000012') $$,
  'delete: family A screen-share sessions are removed');
select is_empty(
  $$ select 1 from public.alerts where family_id = 'f0000000-0000-0000-0000-000000000011' $$,
  'delete: family A alerts are removed');
select is_empty(
  $$ select 1 from public.consent_records where family_id = 'f0000000-0000-0000-0000-000000000011' $$,
  'delete: family A consent records are removed');
select isnt_empty(
  $$ select 1 from public.families where id = 'f0000000-0000-0000-0000-000000000012' $$,
  'delete: family B remains');
select isnt_empty(
  $$ select 1 from public.devices where id = 'd0000000-0000-0000-0000-000000000013' $$,
  'delete: family B device remains');
select isnt_empty(
  $$ select 1 from public.rules where device_id = 'd0000000-0000-0000-0000-000000000013' $$,
  'delete: family B rules remain');
select isnt_empty(
  $$ select 1 from auth.users where id = 'a0000000-0000-0000-0000-000000000011' $$,
  'delete: auth user account is retained');

select * from finish();
rollback;
