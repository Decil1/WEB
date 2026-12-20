-- NEXUS 2.0 database + private storage setup
-- Run this entire script in Supabase Dashboard > SQL Editor.
-- Assumes your existing public.services table is present.

begin;

-- Existing services table: ensure NEXUS ownership/publication fields exist.
alter table public.services
  add column if not exists owner_id uuid references auth.users(id) on delete cascade;

alter table public.services
  add column if not exists is_public boolean not null default true;

alter table public.services enable row level security;

-- Reset policies on services so old permissive policies cannot accidentally
-- bypass the intended owner/public rules.
do $$
declare p record;
begin
  for p in
    select policyname
    from pg_policies
    where schemaname = 'public' and tablename = 'services'
  loop
    execute format('drop policy if exists %I on public.services', p.policyname);
  end loop;
end $$;

create policy "nexus_services_read_public_or_owner"
on public.services for select
to anon, authenticated
using (is_public = true or owner_id = auth.uid());

create policy "nexus_services_insert_owner"
on public.services for insert
to authenticated
with check (owner_id = auth.uid());

create policy "nexus_services_update_owner"
on public.services for update
to authenticated
using (owner_id = auth.uid())
with check (owner_id = auth.uid());

create policy "nexus_services_delete_owner"
on public.services for delete
to authenticated
using (owner_id = auth.uid());

grant select on public.services to anon, authenticated;
grant insert, update, delete on public.services to authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- Application launcher records.
create table if not exists public.nexus_apps (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  url text not null,
  category text,
  description text,
  created_at timestamptz not null default now()
);
alter table public.nexus_apps enable row level security;

drop policy if exists "nexus_apps_owner_all" on public.nexus_apps;
create policy "nexus_apps_owner_all"
on public.nexus_apps for all
to authenticated
using (owner_id = auth.uid())
with check (owner_id = auth.uid());

grant select, insert, update, delete on public.nexus_apps to authenticated;

-- Private API endpoint directory (stores endpoint details, not API code).
create table if not exists public.nexus_api_links (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  name text not null,
  method text not null default 'GET'
    check (method in ('GET','POST','PUT','PATCH','DELETE')),
  url text not null,
  description text,
  created_at timestamptz not null default now()
);
alter table public.nexus_api_links enable row level security;

drop policy if exists "nexus_api_links_owner_all" on public.nexus_api_links;
create policy "nexus_api_links_owner_all"
on public.nexus_api_links for all
to authenticated
using (owner_id = auth.uid())
with check (owner_id = auth.uid());

grant select, insert, update, delete on public.nexus_api_links to authenticated;

-- Create a private storage bucket. Existing bucket settings are made private.
insert into storage.buckets (id, name, public)
values ('nexus-files', 'nexus-files', false)
on conflict (id) do update set public = false;

-- Private file access: every user's files live in a first-level folder
-- whose name is their auth user UUID.
drop policy if exists "nexus_files_select_own" on storage.objects;
create policy "nexus_files_select_own"
on storage.objects for select
to authenticated
using (bucket_id = 'nexus-files' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "nexus_files_insert_own" on storage.objects;
create policy "nexus_files_insert_own"
on storage.objects for insert
to authenticated
with check (bucket_id = 'nexus-files' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "nexus_files_update_own" on storage.objects;
create policy "nexus_files_update_own"
on storage.objects for update
to authenticated
using (bucket_id = 'nexus-files' and (storage.foldername(name))[1] = auth.uid()::text)
with check (bucket_id = 'nexus-files' and (storage.foldername(name))[1] = auth.uid()::text);

drop policy if exists "nexus_files_delete_own" on storage.objects;
create policy "nexus_files_delete_own"
on storage.objects for delete
to authenticated
using (bucket_id = 'nexus-files' and (storage.foldername(name))[1] = auth.uid()::text);

commit;

-- After creating your own account, consider disabling public sign-ups:
-- Supabase Dashboard > Authentication > Settings > turn off new user sign-ups.
-- Existing users can still sign in. Do not disable this before creating your account.
