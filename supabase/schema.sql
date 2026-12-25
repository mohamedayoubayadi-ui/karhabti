-- Karhabti : schéma Supabase (PostgreSQL) du MVP.
-- À exécuter dans le SQL Editor de Supabase.

create extension if not exists "pgcrypto";

-- Véhicules : chaque ligne appartient à un utilisateur.
create table vehicles (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null default auth.uid() references auth.users(id) on delete cascade,
  brand         text not null,
  model         text not null,
  year          int  not null check (year between 1980 and 2100),
  engine        text,
  vin           text,
  last_km       int  not null check (last_km >= 0),
  last_km_date  date not null default current_date,
  km_per_day    numeric not null default 40 check (km_per_day >= 0),
  created_at    timestamptz not null default now()
);

-- Catalogue des opérations : partagé, lecture seule pour les utilisateurs.
create table operations (
  id               uuid primary key default gen_random_uuid(),
  name             text not null unique,
  interval_km      int check (interval_km > 0),
  interval_months  int check (interval_months > 0),
  instructions     text,
  check (interval_km is not null or interval_months is not null)
);

-- Exceptions par modèle (ex. une motorisation qui demande une vidange plus tôt).
create table model_adjustments (
  id               uuid primary key default gen_random_uuid(),
  brand            text not null,
  model            text not null,
  operation_id     uuid not null references operations(id) on delete cascade,
  interval_km      int check (interval_km > 0),
  interval_months  int check (interval_months > 0),
  unique (brand, model, operation_id)
);

-- Entretiens réalisés.
create table maintenance_records (
  id            uuid primary key default gen_random_uuid(),
  vehicle_id    uuid not null references vehicles(id) on delete cascade,
  operation_id  uuid not null references operations(id),
  done_on       date not null,
  km            int  not null check (km >= 0),
  notes         text,
  created_at    timestamptz not null default now()
);
create index on maintenance_records (vehicle_id, operation_id, done_on desc);

-- Sécurité au niveau des lignes (RLS) : un utilisateur ne voit que ses données.
alter table vehicles            enable row level security;
alter table maintenance_records enable row level security;
alter table operations          enable row level security;
alter table model_adjustments   enable row level security;

create policy "mes véhicules" on vehicles
  for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "mes entretiens" on maintenance_records
  for all
  using (exists (select 1 from vehicles v
                 where v.id = vehicle_id and v.user_id = auth.uid()))
  with check (exists (select 1 from vehicles v
                      where v.id = vehicle_id and v.user_id = auth.uid()));

create policy "catalogue lisible" on operations
  for select to authenticated using (true);
create policy "ajustements lisibles" on model_adjustments
  for select to authenticated using (true);

-- Droits d'accès aux tables ; les policies ci-dessus filtrent les lignes.
grant usage on schema public to authenticated;
grant select, insert, update, delete on public.vehicles to authenticated;
grant select, insert, update, delete on public.maintenance_records to authenticated;
grant select on public.operations to authenticated;
grant select on public.model_adjustments to authenticated;

-- Données de départ (intervalles courants, à valider avec un mécanicien).
insert into operations (name, interval_km, interval_months, instructions) values
  ('Vidange moteur + filtre à huile', 10000, 12,
   'Moteur chaud, bouchon de vidange, joint neuf, huile selon carnet.'),
  ('Filtre à air',            20000, 24, null),
  ('Filtre à carburant',      30000, 24, null),
  ('Plaquettes de frein',     30000, null, null),
  ('Liquide de frein',        null,  24, null),
  ('Courroie de distribution',100000, 60, null),
  ('Bougies d''allumage',     40000, 48, null),
  ('Pneus (permutation)',     10000, null, null);
