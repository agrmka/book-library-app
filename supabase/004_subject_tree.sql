-- Granthalay: subject tree built on tags, Dec 2026.
-- Paste into Supabase > SQL Editor > New query, then click Run. Safe to run twice.
--
-- What it does:
-- 1. Adds a "subjects" table: each subject has a parent (empty for top
--    level), an English and a Hindi name, and the tags whose books it shows.
-- 2. Moves the old flat subjects (categories) into it, one top-level
--    subject each, and adds each book's old subject to its tags.
-- 3. Frees books from the old categories list, so the tree decides.
-- Nothing is deleted: the old "categories" table and "category" column stay.

create table if not exists public.subjects (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid references public.subjects(id) on delete cascade,
  name_en text not null,
  name_hi text not null default '',
  tags text[] not null default '{}',
  sort int not null default 0
);

alter table public.subjects enable row level security;

-- Readers (no login) see the whole tree; only the super-admin changes it.
drop policy if exists "read subjects" on public.subjects;
create policy "read subjects" on public.subjects for select using (true);
drop policy if exists "super admin manages subjects" on public.subjects;
create policy "super admin manages subjects" on public.subjects for all
  using (public.is_super_admin()) with check (public.is_super_admin());

grant select on public.subjects to anon, authenticated;
grant insert, update, delete on public.subjects to authenticated;
grant all on public.subjects to service_role;

-- 2. Old subjects become top-level subjects (only the first time).
insert into public.subjects (name_en, name_hi, tags, sort)
select c.name,
       case c.name
         when 'Vedas & Upanishads' then 'वेद एवं उपनिषद्'
         when 'Bhagavad Gita' then 'भगवद्गीता'
         when 'Yoga' then 'योग'
         when 'Ayurveda' then 'आयुर्वेद'
         when 'Epics & Puranas' then 'इतिहास एवं पुराण'
         when 'Bhakti & Stotras' then 'भक्ति एवं स्तोत्र'
         when 'Vedanta' then 'वेदान्त'
         else ''
       end,
       array[c.name],
       c.sort
from public.categories c
where not exists (select 1 from public.subjects);

-- Each book carries its old subject as a tag.
update public.books
set tags = array_append(tags, category)
where category <> '' and not (category = any(tags));

-- 3. The "category" column no longer has to match the old list.
alter table public.books drop constraint if exists books_category_fkey;
alter table public.books alter column category set default '';
