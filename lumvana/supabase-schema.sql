-- LUMVANA — schéma Supabase (à coller dans SQL Editor, puis Run)
-- Trois tables : profiles, likes, messages. RLS activée partout.

create extension if not exists "pgcrypto";

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nom text not null,
  age int check (age >= 18 and age <= 120),
  ville text,
  pays text default 'CG',
  sexe text check (sexe in ('F','H','A')),
  tel text,
  bio text,
  photo text,
  interets text[] default '{}',
  cree_le timestamptz not null default now(),
  maj_le timestamptz not null default now()
);
alter table public.profiles enable row level security;

drop policy if exists "profils lisibles par les connectes" on public.profiles;
create policy "profils lisibles par les connectes" on public.profiles
  for select to authenticated using (true);

drop policy if exists "je cree mon profil" on public.profiles;
create policy "je cree mon profil" on public.profiles
  for insert to authenticated with check (auth.uid() = id);

drop policy if exists "je modifie mon profil" on public.profiles;
create policy "je modifie mon profil" on public.profiles
  for update to authenticated using (auth.uid() = id) with check (auth.uid() = id);

drop policy if exists "je supprime mon profil" on public.profiles;
create policy "je supprime mon profil" on public.profiles
  for delete to authenticated using (auth.uid() = id);

create table if not exists public.likes (
  id bigserial primary key,
  de uuid not null references auth.users(id) on delete cascade,
  vers uuid not null references auth.users(id) on delete cascade,
  decision text not null check (decision in ('like','pass','super')),
  cree_le timestamptz not null default now(),
  unique (de, vers)
);
alter table public.likes enable row level security;

drop policy if exists "je vois mes likes" on public.likes;
create policy "je vois mes likes" on public.likes
  for select to authenticated using (auth.uid() = de or auth.uid() = vers);

drop policy if exists "j ecris mes likes" on public.likes;
create policy "j ecris mes likes" on public.likes
  for insert to authenticated with check (auth.uid() = de);

create table if not exists public.messages (
  id bigserial primary key,
  de uuid not null references auth.users(id) on delete cascade,
  vers uuid not null references auth.users(id) on delete cascade,
  texte text not null check (char_length(texte) between 1 and 2000),
  lu boolean not null default false,
  cree_le timestamptz not null default now()
);
alter table public.messages enable row level security;

drop policy if exists "je lis mes messages" on public.messages;
create policy "je lis mes messages" on public.messages
  for select to authenticated using (auth.uid() = de or auth.uid() = vers);

drop policy if exists "j envoie mes messages" on public.messages;
create policy "j envoie mes messages" on public.messages
  for insert to authenticated with check (auth.uid() = de);

drop policy if exists "je marque lu" on public.messages;
create policy "je marque lu" on public.messages
  for update to authenticated using (auth.uid() = vers) with check (auth.uid() = vers);

create index if not exists idx_likes_vers on public.likes (vers);
create index if not exists idx_messages_couple on public.messages (de, vers, cree_le desc);

create or replace function public.maj_horodatage() returns trigger language plpgsql as $$
begin new.maj_le = now(); return new; end $$;

drop trigger if exists trg_profiles_maj on public.profiles;
create trigger trg_profiles_maj before update on public.profiles
  for each row execute function public.maj_horodatage();
