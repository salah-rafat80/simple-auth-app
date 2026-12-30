-- Simple Auth App: admin control over users.
-- Run this once in the Supabase dashboard -> SQL Editor -> New query,
-- after 20261230000000_create_profiles.sql.
--
-- Adds two columns the admin panel controls without touching code:
--   role      'admin' can manage everyone, 'user' is a normal account
--   is_active false blocks the account from signing in (app-enforced)
-- Row Level Security lets admins read and update every profile, while
-- normal users still only see their own. A trigger stops a normal user
-- from promoting themselves or reactivating their own account.

alter table public.profiles
  add column if not exists role text not null default 'user'
    check (role in ('admin', 'user')),
  add column if not exists is_active boolean not null default true;

-- Is the currently signed-in user an admin?
create or replace function public.is_admin()
returns boolean
language sql
security definer
set search_path = public
stable
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'admin' and is_active
  );
$$;

drop policy if exists "Admins can view all profiles" on public.profiles;
create policy "Admins can view all profiles"
  on public.profiles
  for select
  using (public.is_admin());

drop policy if exists "Admins can update all profiles" on public.profiles;
create policy "Admins can update all profiles"
  on public.profiles
  for update
  using (public.is_admin())
  with check (public.is_admin());

-- Only admins (or the dashboard / service role, where auth.uid() is
-- null) may change role or is_active.
create or replace function public.guard_profile_permissions()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if (new.role is distinct from old.role
      or new.is_active is distinct from old.is_active)
     and auth.uid() is not null
     and not public.is_admin() then
    raise exception 'Only admins can change role or active status';
  end if;
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists guard_profile_permissions on public.profiles;
create trigger guard_profile_permissions
  before update on public.profiles
  for each row
  execute function public.guard_profile_permissions();

-- Make the demo account an admin so the panel can be tried right away.
-- Change this email to your own account, or promote yourself later with:
--   update public.profiles set role = 'admin' where email = 'you@example.com';
update public.profiles
set role = 'admin'
where email = 'salah.test@example.com';
