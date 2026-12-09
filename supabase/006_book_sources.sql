-- Granthalay: where each book came from (source, translator, rights), Dec 2026.
-- Paste into Supabase > SQL Editor > New query, then click Run. Safe to run twice.
--
-- Adds columns filled by the bulk import from the catalogue spreadsheet.
-- catalogue_id (e.g. GB0001) stops the same book being imported twice.

alter table public.books add column if not exists translator text not null default '';
alter table public.books add column if not exists source text not null default '';
alter table public.books add column if not exists source_url text not null default '';
alter table public.books add column if not exists rights text not null default '';
alter table public.books add column if not exists rights_risk text not null default '';
alter table public.books add column if not exists catalogue_id text not null default '';

create unique index if not exists books_catalogue_id_key on public.books (catalogue_id) where catalogue_id <> '';
