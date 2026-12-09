-- Tests for 005_functions.sql

begin;
create extension if not exists pgtap with schema extensions;
select * from no_plan();


-- Fixtures (superuser)

insert into auth.users (id, email) values
  ('a0000000-0000-0000-0000-000000000001', 'pa@example.test'),
  ('b0000000-0000-0000-0000-000000000001', 'pb@example.test'),
  ('c0000000-0000-0000-0000-000000000001', 'ca@example.test'),
  ('c0000000-0000-0000-0000-000000000002', 'ca2@example.test'),
  ('c0000000-0000-0000-0000-000000000003', 'cb@example.test');

insert into public.families (id, name, created_by) values
  ('f0000000-0000-0000-0000-00000000000a', 'Family A', 'a0000000-0000-0000-0000-000000000001'),
  ('f0000000-0000-0000-0000-00000000000b', 'Family B', 'b0000000-0000-0000-0000-000000000001');

-- family B already has a child and device (must survive deleting family A)
insert into public.family_members (family_id, user_id, role) values
  ('f0000000-0000-0000-0000-00000000000b', 'c0000000-0000-0000-0000-000000000003', 'child');
insert into public.devices (id, family_id, child_user_id, platform) values
  ('d0000000-0000-0000-0000-00000000000b',
   'f0000000-0000-0000-0000-00000000000b',
   'c0000000-0000-0000-0000-000000000003', 'android');

insert into public.pairing_codes (family_id, created_by, code_hash, expires_at, used_at) values
  ('f0000000-0000-0000-0000-00000000000a', 'a0000000-0000-0000-0000-000000000001',
   'good',  now() + interval '10 minutes', null),
  ('f0000000-0000-0000-0000-00000000000a', 'a0000000-0000-0000-0000-000000000001',
   'good2', now() + interval '10 minutes', null),
  ('f0000000-0000-0000-0000-00000000000a', 'a0000000-0000-0000-0000-000000000001',
   'old',   now() - interval '1 minute',   null),
  ('f0000000-0000-0000-0000-00000000000a', 'a0000000-0000-0000-0000-000000000001',
   'used',  now() + interval '10 minutes', now() - interval '1 minute');


-- check_rate_limit

select is(public.check_rate_limit('k1', 2, 60), true,  'rate limit: 1st call allowed');
select is(public.check_rate_limit('k1', 2, 60), true,  'rate limit: 2nd call allowed');
select is(public.check_rate_limit('k1', 2, 60), false, 'rate limit: 3rd call blocked');
select is(public.check_rate_limit('k-other', 2, 60), true, 'rate limit: other key unaffected');

insert into public.rate_limits (key, hit_at) values
  ('k-old', now() - interval '2 hours'),
  ('k-old', now() - interval '2 hours');
select is(public.check_rate_limit('k-old', 1, 60), true,
  'rate limit: hits outside the window do not count');


-- redeem_pairing_code

select lives_ok(
  $$ select * from public.redeem_pairing_code(
       'good', 'c0000000-0000-0000-0000-000000000001', 'android', '1.0',
       array['usage_summaries', 'location_sharing']) $$,
  'redeem: valid code works');

select isnt(
  (select used_at from public.pairing_codes where code_hash = 'good'), null,
  'redeem: code is marked used');
select is(
  (select role from public.family_members
    where family_id = 'f0000000-0000-0000-0000-00000000000a'
      and user_id = 'c0000000-0000-0000-0000-000000000001'),
  'child', 'redeem: child added to family');
select is(
  (select count(*) from public.devices
    where child_user_id = 'c0000000-0000-0000-0000-000000000001')::int,
  1, 'redeem: device created');
select is(
  (select count(*) from public.consent_records
    where user_id = 'c0000000-0000-0000-0000-000000000001')::int,
  2, 'redeem: one consent record per consent');

select throws_ok(
  $$ select * from public.redeem_pairing_code(
       'good', 'c0000000-0000-0000-0000-000000000002', 'android', '1.0', '{}') $$,
  'P0001', 'invalid_code', 'redeem: reused code raises invalid_code');
select throws_ok(
  $$ select * from public.redeem_pairing_code(
       'old', 'c0000000-0000-0000-0000-000000000002', 'android', '1.0', '{}') $$,
  'P0001', 'invalid_code', 'redeem: expired code raises invalid_code');
select throws_ok(
  $$ select * from public.redeem_pairing_code(
       'used', 'c0000000-0000-0000-0000-000000000002', 'android', '1.0', '{}') $$,
  'P0001', 'invalid_code', 'redeem: already-used code raises invalid_code');
select throws_ok(
  $$ select * from public.redeem_pairing_code(
       'nope', 'c0000000-0000-0000-0000-000000000002', 'android', '1.0', '{}') $$,
  'P0001', 'invalid_code', 'redeem: unknown code raises invalid_code');

-- atomicity: a bad consent value must roll back the whole redemption
select throws_ok(
  $$ select * from public.redeem_pairing_code(
       'good2', 'c0000000-0000-0000-0000-000000000002', 'android', '1.0',
       array['not_a_feature']) $$,
  '23514', null, 'redeem: invalid consent value is rejected');
select is(
  (select used_at from public.pairing_codes where code_hash = 'good2'), null,
  'redeem: failed redemption leaves the code unused');
select is(
  (select count(*) from public.devices
    where child_user_id = 'c0000000-0000-0000-0000-000000000002')::int,
  0, 'redeem: failed redemption creates no device');


-- export_family_data

select is(
  public.export_family_data('f0000000-0000-0000-0000-00000000000a') -> 'family' ->> 'name',
  'Family A', 'export: includes the family');
select is(
  jsonb_array_length(public.export_family_data('f0000000-0000-0000-0000-00000000000a') -> 'family_members'),
  2, 'export: includes parent and child');
select is(
  jsonb_array_length(public.export_family_data('f0000000-0000-0000-0000-00000000000a') -> 'devices'),
  1, 'export: only this family''s devices');
select ok(
  not exists (
    select 1
    from jsonb_array_elements(
           public.export_family_data('f0000000-0000-0000-0000-00000000000a') -> 'pairing_codes') e
    where e ? 'code_hash'),
  'export: pairing code hashes are not exported');


-- Clients cannot call any of these functions

set local role authenticated;

select throws_ok($$ select public.check_rate_limit('x', 1, 60) $$,
  '42501', null, 'authenticated cannot call check_rate_limit');
select throws_ok(
  $$ select * from public.redeem_pairing_code('good2', 'c0000000-0000-0000-0000-000000000002', 'android', '1.0', '{}') $$,
  '42501', null, 'authenticated cannot call redeem_pairing_code');
select throws_ok(
  $$ select public.export_family_data('f0000000-0000-0000-0000-00000000000a') $$,
  '42501', null, 'authenticated cannot call export_family_data');
select throws_ok(
  $$ select public.delete_family_data('f0000000-0000-0000-0000-00000000000a') $$,
  '42501', null, 'authenticated cannot call delete_family_data');

reset role;


-- delete_family_data

select lives_ok(
  $$ select public.delete_family_data('f0000000-0000-0000-0000-00000000000a') $$,
  'delete: runs');

select is_empty($$ select 1 from public.families        where id = 'f0000000-0000-0000-0000-00000000000a' $$,
  'delete: family removed');
select is_empty($$ select 1 from public.family_members  where family_id = 'f0000000-0000-0000-0000-00000000000a' $$,
  'delete: members removed');
select is_empty($$ select 1 from public.devices         where family_id = 'f0000000-0000-0000-0000-00000000000a' $$,
  'delete: devices removed');
select is_empty($$ select 1 from public.pairing_codes   where family_id = 'f0000000-0000-0000-0000-00000000000a' $$,
  'delete: pairing codes removed');
select is_empty($$ select 1 from public.consent_records where family_id = 'f0000000-0000-0000-0000-00000000000a' $$,
  'delete: consent records removed');

select isnt_empty($$ select 1 from public.families where id = 'f0000000-0000-0000-0000-00000000000b' $$,
  'delete: other family untouched');
select isnt_empty($$ select 1 from public.devices where family_id = 'f0000000-0000-0000-0000-00000000000b' $$,
  'delete: other family devices untouched');

select lives_ok(
  $$ select public.delete_family_data('99999999-9999-9999-9999-999999999999') $$,
  'delete: unknown family is a no-op');

select * from finish();
rollback;