-- Polina's Birthday: Supabase schema
-- Run this whole script in Supabase -> SQL Editor.
create extension if not exists pgcrypto;

create table if not exists public.rsvps (
  id uuid primary key default gen_random_uuid(),
  guest_name text not null check (char_length(guest_name) between 1 and 120),
  attendance text not null check (attendance in ('yes','no')),
  comment text default '' check (char_length(comment) <= 1000),
  created_at timestamptz not null default now()
);

create table if not exists public.gifts (
  id uuid primary key default gen_random_uuid(),
  title text not null,
  description text default '',
  price text default '',
  image_url text default '',
  product_url text default '',
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.event_settings (
  id integer primary key check (id = 1),
  venue_name text default 'Северный склон',
  address text default 'пос. Токсово, ул. Офицерская, д. 17Б',
  event_date timestamptz default '2027-01-09 10:00:00+03',
  music_url text default ''
);

insert into public.event_settings (id) values (1) on conflict (id) do nothing;

create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

alter table public.rsvps enable row level security;
alter table public.gifts enable row level security;
alter table public.event_settings enable row level security;
alter table public.admins enable row level security;

-- Anyone with the invitation can submit an RSVP. Public users cannot read responses.
create policy "Guests can submit RSVP" on public.rsvps
  for insert to anon, authenticated with check (
    char_length(guest_name) between 1 and 120 and attendance in ('yes','no')
  );

-- Public read access for active wish-list entries and event details.
create policy "Public can read active gifts" on public.gifts
  for select to anon, authenticated using (active = true);
create policy "Public can read event settings" on public.event_settings
  for select to anon, authenticated using (true);

-- Admin access is restricted to user IDs explicitly listed in public.admins.
create policy "Admins can read RSVPs" on public.rsvps
  for select to authenticated using (
    exists (select 1 from public.admins a where a.user_id = auth.uid())
  );
create policy "Admins can manage gifts" on public.gifts
  for all to authenticated using (
    exists (select 1 from public.admins a where a.user_id = auth.uid())
  ) with check (
    exists (select 1 from public.admins a where a.user_id = auth.uid())
  );
create policy "Admins can update event settings" on public.event_settings
  for all to authenticated using (
    exists (select 1 from public.admins a where a.user_id = auth.uid())
  ) with check (
    exists (select 1 from public.admins a where a.user_id = auth.uid())
  );
create policy "Admins can read admin list" on public.admins
  for select to authenticated using (user_id = auth.uid());

grant usage on schema public to anon, authenticated;
grant select, insert on public.rsvps to anon, authenticated;
grant select, insert, update, delete on public.gifts to anon, authenticated;
grant select, insert, update on public.event_settings to anon, authenticated;
grant select on public.admins to authenticated;
