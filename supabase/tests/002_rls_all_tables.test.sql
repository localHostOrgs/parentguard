-- RLS tests for all 12 tables.
--   Actors:  pa = parent of family A, pb = parent of family B (other family),
--            ca = child of family A (anonymous session).

begin;
create extension if not exists pgtap with schema extensions;
select * from no_plan();


-- Fixtures (superuser, RLS does not apply)

insert into auth.users (id, email) values
  ('a0000000-0000-0000-0000-000000000001', 'pa@example.test'),
  ('b0000000-0000-0000-0000-000000000001', 'pb@example.test'),
  ('c0000000-0000-0000-0000-000000000001', 'ca@example.test');

-- the families trigger adds each creator as a parent
insert into public.families (id, name, created_by) values
  ('f0000000-0000-0000-0000-00000000000a', 'Family A', 'a0000000-0000-0000-0000-000000000001'),
  ('f0000000-0000-0000-0000-00000000000b', 'Family B', 'b0000000-0000-0000-0000-000000000001');

insert into public.family_members (family_id, user_id, role) values
  ('f0000000-0000-0000-0000-00000000000a', 'c0000000-0000-0000-0000-000000000001', 'child');

insert into public.devices (id, family_id, child_user_id, platform) values
  ('d0000000-0000-0000-0000-00000000000a',
   'f0000000-0000-0000-0000-00000000000a',
   'c0000000-0000-0000-0000-000000000001', 'android');

insert into public.pairing_codes (family_id, created_by, code_hash, expires_at) values
  ('f0000000-0000-0000-0000-00000000000a', 'a0000000-0000-0000-0000-000000000001',
   'hash-a', now() + interval '10 minutes');

insert into public.rules (device_id, app_category, daily_limit_minutes) values
  ('d0000000-0000-0000-0000-00000000000a', 'social', 60);

insert into public.usage_summaries (device_id, summary_date) values
  ('d0000000-0000-0000-0000-00000000000a', current_date);

insert into public.location_shares (device_id, enabled) values
  ('d0000000-0000-0000-0000-00000000000a', true);

insert into public.screen_share_sessions (id, device_id, requested_by) values
  ('e0000000-0000-0000-0000-00000000000a',
   'd0000000-0000-0000-0000-00000000000a',
   'a0000000-0000-0000-0000-000000000001');

insert into public.alerts (family_id, device_id, type) values
  ('f0000000-0000-0000-0000-00000000000a', 'd0000000-0000-0000-0000-00000000000a', 'limit_reached');

insert into public.consent_records (family_id, device_id, user_id, feature) values
  ('f0000000-0000-0000-0000-00000000000a', 'd0000000-0000-0000-0000-00000000000a',
   'c0000000-0000-0000-0000-000000000001', 'usage_summaries');

insert into public.retention_config (table_name, retain_days) values ('usage_summaries', 90);
insert into public.rate_limits (key) values ('test-key');

-- Sanity: a parent in the same family DOES see the data
-- (guards against is_empty tests passing for the wrong reason)

set local role authenticated;
set local request.jwt.claims =
  '{"sub":"a0000000-0000-0000-0000-000000000001","role":"authenticated"}';

select isnt_empty($$ select 1 from public.families $$,        'parent A sees family A');
select isnt_empty($$ select 1 from public.devices $$,         'parent A sees devices');
select isnt_empty($$ select 1 from public.rules $$,           'parent A sees rules');
select isnt_empty($$ select 1 from public.location_shares $$, 'parent A sees location shares');

-- parent-only role for usage_summaries: parents cannot write child usage data
select throws_ok(
  $$ insert into public.usage_summaries (device_id, summary_date)
     values ('d0000000-0000-0000-0000-00000000000a', current_date - 1) $$,
  '42501', null, 'usage_summaries: parent cannot insert (device child only)');


-- Another family's parent (pb) is denied

reset role;
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"b0000000-0000-0000-0000-000000000001","role":"authenticated"}';

select is_empty($$ select 1 from public.families where id = 'f0000000-0000-0000-0000-00000000000a' $$,
  'families: other family cannot read');
select is_empty($$ select 1 from public.family_members where family_id = 'f0000000-0000-0000-0000-00000000000a' $$,
  'family_members: other family cannot read');
select is_empty($$ select 1 from public.devices where family_id = 'f0000000-0000-0000-0000-00000000000a' $$,
  'devices: other family cannot read');
select is_empty($$ select 1 from public.pairing_codes $$,
  'pairing_codes: no client can read');
select is_empty($$ select 1 from public.rules $$,
  'rules: other family cannot read');
select is_empty($$ select 1 from public.usage_summaries $$,
  'usage_summaries: other family cannot read');
select is_empty($$ select 1 from public.location_shares $$,
  'location_shares: other family cannot read');
select is_empty($$ select 1 from public.screen_share_sessions $$,
  'screen_share_sessions: other family cannot read');
select is_empty($$ select 1 from public.alerts $$,
  'alerts: other family cannot read');
select is_empty($$ select 1 from public.consent_records $$,
  'consent_records: other family cannot read');
select is_empty($$ select 1 from public.retention_config $$,
  'retention_config: no client can read');
select is_empty($$ select 1 from public.rate_limits $$,
  'rate_limits: no client can read');

-- writes into family A are denied
select throws_ok(
  $$ insert into public.rules (device_id, app_category, daily_limit_minutes)
     values ('d0000000-0000-0000-0000-00000000000a', 'games', 30) $$,
  '42501', null, 'rules: other family cannot insert');
select throws_ok(
  $$ insert into public.screen_share_sessions (device_id, requested_by)
     values ('d0000000-0000-0000-0000-00000000000a', 'b0000000-0000-0000-0000-000000000001') $$,
  '42501', null, 'screen_share_sessions: other family cannot request');
select throws_ok(
  $$ insert into public.consent_records (family_id, user_id, feature)
     values ('f0000000-0000-0000-0000-00000000000a', 'b0000000-0000-0000-0000-000000000001', 'location_sharing') $$,
  '42501', null, 'consent_records: other family cannot insert');
select throws_ok(
  $$ insert into public.family_members (family_id, user_id, role)
     values ('f0000000-0000-0000-0000-00000000000a', 'b0000000-0000-0000-0000-000000000001', 'parent') $$,
  '42501', null, 'family_members: nobody can add themselves to another family');
select throws_ok(
  $$ insert into public.pairing_codes (family_id, created_by, code_hash, expires_at)
     values ('f0000000-0000-0000-0000-00000000000a', 'b0000000-0000-0000-0000-000000000001', 'x', now()) $$,
  '42501', null, 'pairing_codes: no client can insert');
select throws_ok(
  $$ insert into public.retention_config (table_name, retain_days) values ('rules', 1) $$,
  '42501', null, 'retention_config: no client can insert');
select throws_ok(
  $$ insert into public.rate_limits (key) values ('x') $$,
  '42501', null, 'rate_limits: no client can insert');


-- Anonymous child session (ca) cannot do parent-only actions

reset role;
set local role authenticated;
set local request.jwt.claims =
  '{"sub":"c0000000-0000-0000-0000-000000000001","role":"authenticated","is_anonymous":true}';

-- updates/deletes that RLS filters out affect zero rows, so check the data afterwards
update public.families set name = 'hacked'
  where id = 'f0000000-0000-0000-0000-00000000000a';
select is((select name from public.families where id = 'f0000000-0000-0000-0000-00000000000a'),
  'Family A', 'families: child cannot rename the family');

delete from public.families where id = 'f0000000-0000-0000-0000-00000000000a';
select isnt_empty($$ select 1 from public.families where id = 'f0000000-0000-0000-0000-00000000000a' $$,
  'families: child cannot delete the family');

select throws_ok(
  $$ insert into public.family_members (family_id, user_id, role)
     values ('f0000000-0000-0000-0000-00000000000a', 'c0000000-0000-0000-0000-000000000001', 'parent') $$,
  '42501', null, 'family_members: child cannot promote themselves');

update public.devices set status = 'hacked'
  where id = 'd0000000-0000-0000-0000-00000000000a';
select is((select status from public.devices where id = 'd0000000-0000-0000-0000-00000000000a'),
  'active', 'devices: child cannot edit device settings');

select throws_ok(
  $$ insert into public.pairing_codes (family_id, created_by, code_hash, expires_at)
     values ('f0000000-0000-0000-0000-00000000000a', 'c0000000-0000-0000-0000-000000000001', 'y', now()) $$,
  '42501', null, 'pairing_codes: child cannot create codes');

select throws_ok(
  $$ insert into public.rules (device_id, app_category, daily_limit_minutes)
     values ('d0000000-0000-0000-0000-00000000000a', 'games', 999) $$,
  '42501', null, 'rules: child cannot create rules');

-- usage_summaries has no parent-only action; the child may write its own device's data
select lives_ok(
  $$ insert into public.usage_summaries (device_id, summary_date)
     values ('d0000000-0000-0000-0000-00000000000a', current_date - 2) $$,
  'usage_summaries: child can write own device usage (allowed)');

select isnt_empty($$ select 1 from public.location_shares $$,
  'location_shares: child can see own device sharing status (allowed)');

select throws_ok(
  $$ insert into public.screen_share_sessions (device_id, requested_by)
     values ('d0000000-0000-0000-0000-00000000000a', 'c0000000-0000-0000-0000-000000000001') $$,
  '42501', null, 'screen_share_sessions: child cannot request a session');

update public.screen_share_sessions set status = 'active'
  where id = 'e0000000-0000-0000-0000-00000000000a';
select is((select status from public.screen_share_sessions where id = 'e0000000-0000-0000-0000-00000000000a'),
  'requested', 'screen_share_sessions: no direct status updates (use transition function)');

update public.alerts set read_at = now();
select is_empty($$ select 1 from public.alerts where read_at is not null $$,
  'alerts: child cannot mark alerts read');

select throws_ok(
  $$ insert into public.consent_records (family_id, user_id, feature)
     values ('f0000000-0000-0000-0000-00000000000a', 'a0000000-0000-0000-0000-000000000001', 'screen_sharing') $$,
  '42501', null, 'consent_records: child cannot record consent for the parent');

select throws_ok(
  $$ insert into public.retention_config (table_name, retain_days) values ('alerts', 1) $$,
  '42501', null, 'retention_config: child cannot write');
select throws_ok(
  $$ insert into public.rate_limits (key) values ('child') $$,
  '42501', null, 'rate_limits: child cannot write');

select * from finish();
rollback;