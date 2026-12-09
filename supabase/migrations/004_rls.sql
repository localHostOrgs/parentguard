alter table public.families              enable row level security;
alter table public.family_members        enable row level security;
alter table public.devices               enable row level security;
alter table public.pairing_codes         enable row level security;
alter table public.rules                 enable row level security;
alter table public.usage_summaries       enable row level security;
alter table public.location_shares       enable row level security;
alter table public.screen_share_sessions enable row level security;
alter table public.alerts                enable row level security;
alter table public.consent_records       enable row level security;
alter table public.retention_config      enable row level security;
alter table public.rate_limits           enable row level security;

-- families
create policy families_select on public.families
  for select to authenticated using (public.is_family_member(id));
create policy families_insert on public.families
  for insert to authenticated with check (created_by = auth.uid());
create policy families_update on public.families
  for update to authenticated
  using (public.is_family_parent(id)) with check (public.is_family_parent(id));
create policy families_delete on public.families
  for delete to authenticated using (public.is_family_parent(id));

-- family_members: read-only for clients; changes go through server functions
create policy family_members_select on public.family_members
  for select to authenticated using (public.is_family_member(family_id));

-- devices: created only by redeem_pairing_code (service role)
create policy devices_select on public.devices
  for select to authenticated using (public.is_family_member(family_id));
create policy devices_update on public.devices
  for update to authenticated
  using (public.is_family_parent(family_id)) with check (public.is_family_parent(family_id));

-- pairing_codes, retention_config, rate_limits: RLS on, no policies
-- => only service_role (Edge Functions / SQL functions) can touch them

-- rules: members read, parents write
create policy rules_select on public.rules
  for select to authenticated using (
    exists (select 1 from public.devices d
            where d.id = rules.device_id and public.is_family_member(d.family_id)));
create policy rules_write on public.rules
  for all to authenticated
  using (exists (select 1 from public.devices d
                 where d.id = rules.device_id and public.is_family_parent(d.family_id)))
  with check (exists (select 1 from public.devices d
                      where d.id = rules.device_id and public.is_family_parent(d.family_id)));

-- usage_summaries: members read, the device's child writes
create policy usage_select on public.usage_summaries
  for select to authenticated using (
    exists (select 1 from public.devices d
            where d.id = usage_summaries.device_id and public.is_family_member(d.family_id)));
create policy usage_insert on public.usage_summaries
  for insert to authenticated with check (
    exists (select 1 from public.devices d
            where d.id = usage_summaries.device_id and d.child_user_id = auth.uid()));
create policy usage_update on public.usage_summaries
  for update to authenticated
  using (exists (select 1 from public.devices d
                 where d.id = usage_summaries.device_id and d.child_user_id = auth.uid()))
  with check (exists (select 1 from public.devices d
                      where d.id = usage_summaries.device_id and d.child_user_id = auth.uid()));

-- location_shares: parents read, the device's child controls
create policy location_select on public.location_shares
  for select to authenticated using (
    exists (select 1 from public.devices d
            where d.id = location_shares.device_id and public.is_family_parent(d.family_id)));
create policy location_child_write on public.location_shares
  for all to authenticated
  using (exists (select 1 from public.devices d
                 where d.id = location_shares.device_id and d.child_user_id = auth.uid()))
  with check (exists (select 1 from public.devices d
                      where d.id = location_shares.device_id and d.child_user_id = auth.uid()));

-- screen_share_sessions: members read, parents request; status changes
-- go only through transition_screen_share() (no update policy)
create policy screen_select on public.screen_share_sessions
  for select to authenticated using (
    exists (select 1 from public.devices d
            where d.id = screen_share_sessions.device_id and public.is_family_member(d.family_id)));
create policy screen_insert on public.screen_share_sessions
  for insert to authenticated with check (
    requested_by = auth.uid()
    and status = 'requested'
    and exists (select 1 from public.devices d
                where d.id = screen_share_sessions.device_id and public.is_family_parent(d.family_id)));

-- alerts: members read, parents mark read
create policy alerts_select on public.alerts
  for select to authenticated using (public.is_family_member(family_id));
create policy alerts_update on public.alerts
  for update to authenticated
  using (public.is_family_parent(family_id)) with check (public.is_family_parent(family_id));

-- consent_records: members read, users record their own consent
create policy consent_select on public.consent_records
  for select to authenticated using (public.is_family_member(family_id));
create policy consent_insert on public.consent_records
  for insert to authenticated with check (
    user_id = auth.uid() and public.is_family_member(family_id));