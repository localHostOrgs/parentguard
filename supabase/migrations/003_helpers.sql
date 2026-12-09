create or replace function public.is_family_member(family_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.family_members fm
    where fm.family_id = is_family_member.family_id
    and fm.user_id = auth.uid()
  );
$$;

create or replace function public.is_family_parent(family_id uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.family_members fm
    where fm.family_id = is_family_parent.family_id
      and fm.user_id = auth.uid()
      and fm.role = 'parent'
  );
$$;

revoke execute on function public.is_family_member(uuid) from public, anon;
revoke execute on function public.is_family_parent(uuid) from public, anon;
grant execute on function public.is_family_member(uuid) to authenticated, service_role;
grant execute on function public.is_family_parent(uuid) to authenticated, service_role;

-- family creator automatically becomes its first parent
create or replace function public.add_creator_as_parent()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.family_members (family_id, user_id, role)
  values (new.id, new.created_by, 'parent');
  return new;
end;
$$;

revoke execute on function public.add_creator_as_parent() from public, anon, authenticated;

create trigger families_add_creator
  after insert on public.families
  for each row execute function public.add_creator_as_parent();
