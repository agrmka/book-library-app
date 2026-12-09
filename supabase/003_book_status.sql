-- Granthalay: book status (Draft / Live / Hidden), Dec 2026.
-- Paste into Supabase > SQL Editor > New query, then click Run. Safe to run twice.
--
-- "hidden" stays the switch that decides what readers can see (the reader
-- app and its database rule use it), and is now kept in step with status:
-- only Live books are visible.

alter table public.books add column if not exists status text not null default 'live';

alter table public.books drop constraint if exists books_status_check;
alter table public.books add constraint books_status_check check (status in ('live', 'draft', 'hidden'));

-- Existing books: hidden ones become Hidden, the rest Live.
update public.books set status = case when hidden then 'hidden' else 'live' end
where (status = 'live' and hidden) or (status <> 'live' and not hidden);

create or replace function public.books_sync_hidden() returns trigger
language plpgsql as $$
begin
  new.hidden := new.status <> 'live';
  return new;
end;
$$;

drop trigger if exists books_sync_hidden on public.books;
create trigger books_sync_hidden before insert or update on public.books
  for each row execute function public.books_sync_hidden();
