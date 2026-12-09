-- Granthalay: book catalogue, categories and admin roles.
-- Paste into Supabase > SQL Editor > New query, then click Run. Safe to run twice.

create table if not exists public.categories (
  name text primary key,
  sort int not null default 0
);

create table if not exists public.books (
  id uuid primary key default gen_random_uuid(),
  title_en text not null,
  title_hi text not null default '',
  author_en text not null,
  author_hi text not null default '',
  language text not null default 'Hindi',
  category text not null references public.categories(name) on update cascade,
  tags text[] not null default '{}',
  description text not null default '',
  file_url text not null default '',
  cover_url text not null default '',
  pages int not null default 0,
  year int not null default 0,
  hidden boolean not null default false,
  added_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.admin_members (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  name text not null default '',
  role text not null check (role in ('super_admin', 'editor'))
);

-- Who is signed in, and what may they do?
create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admin_members where user_id = auth.uid());
$$;

create or replace function public.is_super_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admin_members where user_id = auth.uid() and role = 'super_admin');
$$;

alter table public.categories enable row level security;
alter table public.books enable row level security;
alter table public.admin_members enable row level security;

-- Readers (no login) see visible books and all categories. Admins see everything.
drop policy if exists "read books" on public.books;
create policy "read books" on public.books for select using (not hidden or public.is_admin());
drop policy if exists "admins add books" on public.books;
create policy "admins add books" on public.books for insert with check (public.is_admin());
drop policy if exists "admins edit books" on public.books;
create policy "admins edit books" on public.books for update using (public.is_admin()) with check (public.is_admin());
drop policy if exists "admins remove books" on public.books;
create policy "admins remove books" on public.books for delete using (public.is_admin());

drop policy if exists "read categories" on public.categories;
create policy "read categories" on public.categories for select using (true);
drop policy if exists "super admin manages categories" on public.categories;
create policy "super admin manages categories" on public.categories for all
  using (public.is_super_admin()) with check (public.is_super_admin());

drop policy if exists "see own or all if super admin" on public.admin_members;
create policy "see own or all if super admin" on public.admin_members for select
  using (user_id = auth.uid() or public.is_super_admin());
drop policy if exists "super admin manages team" on public.admin_members;
create policy "super admin manages team" on public.admin_members for all
  using (public.is_super_admin()) with check (public.is_super_admin());

-- Let the app reach these tables (the rules above still decide who sees what).
grant usage on schema public to anon, authenticated;
grant select on public.books, public.categories to anon, authenticated;
grant insert, update, delete on public.books, public.categories to authenticated;
grant select, insert, update, delete on public.admin_members to authenticated;
grant execute on function public.is_admin(), public.is_super_admin() to anon, authenticated;

insert into public.categories (name, sort) values
  ('Vedas & Upanishads', 1), ('Bhagavad Gita', 2), ('Yoga', 3), ('Ayurveda', 4),
  ('Epics & Puranas', 5), ('Bhakti & Stotras', 6), ('Vedanta', 7)
on conflict (name) do nothing;

-- Helper functions (Edge Functions) use the service role.
grant usage on schema public to service_role;
grant all on all tables in schema public to service_role;
