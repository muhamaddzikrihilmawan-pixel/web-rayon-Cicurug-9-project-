create table if not exists public.rayon_data (
  id text primary key check (id = 'main'),
  data jsonb not null
    check (
      jsonb_typeof(data -> 'struktur') = 'array'
      and jsonb_typeof(data -> 'piket') = 'array'
      and pg_column_size(data) < 1048576
    ),
  updated_at timestamptz not null default pg_catalog.now()
);

create table if not exists public.rayon_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

alter table public.rayon_data enable row level security;
alter table public.rayon_admins enable row level security;

grant select, insert, update, delete on public.rayon_data to anon, authenticated;
revoke all on public.rayon_admins from anon, authenticated;
grant select on public.rayon_admins to authenticated;

drop policy if exists "Public can read rayon data" on public.rayon_data;
drop policy if exists "Public can insert rayon data" on public.rayon_data;
drop policy if exists "Public can update rayon data" on public.rayon_data;
drop policy if exists "Public can manage rayon data" on public.rayon_data;
drop policy if exists "Admins can insert rayon data" on public.rayon_data;
drop policy if exists "Admins can update rayon data" on public.rayon_data;
drop policy if exists "Admins can delete rayon data" on public.rayon_data;
create policy "Public can read rayon data"
  on public.rayon_data for select to anon, authenticated
  using (id = 'main');

create policy "Admins can insert rayon data"
  on public.rayon_data for insert to authenticated
  with check (
    id = 'main'
    and exists (
      select 1
      from public.rayon_admins as admin
      where admin.user_id = (select auth.uid())
    )
  );

create policy "Admins can update rayon data"
  on public.rayon_data for update to authenticated
  using (
    id = 'main'
    and exists (
      select 1
      from public.rayon_admins as admin
      where admin.user_id = (select auth.uid())
    )
  )
  with check (
    id = 'main'
    and exists (
      select 1
      from public.rayon_admins as admin
      where admin.user_id = (select auth.uid())
    )
  );

create policy "Admins can delete rayon data"
  on public.rayon_data for delete to authenticated
  using (
    id = 'main'
    and exists (
      select 1
      from public.rayon_admins as admin
      where admin.user_id = (select auth.uid())
    )
  );

drop policy if exists "Admins can read own admin access" on public.rayon_admins;
create policy "Admins can read own admin access"
  on public.rayon_admins for select to authenticated
  using (user_id = (select auth.uid()));

-- After creating the admin in Supabase Auth, add that user's UUID:
-- insert into public.rayon_admins (user_id) values ('USER-UUID');

create or replace function public.set_rayon_data_updated_at()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at = pg_catalog.now();
  return new;
end;
$$;

drop trigger if exists set_rayon_data_updated_at on public.rayon_data;
create trigger set_rayon_data_updated_at
  before update on public.rayon_data
  for each row
  execute function public.set_rayon_data_updated_at();
