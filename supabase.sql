-- =====================================================================
--  ONS HUIS IN FRANKRIJK  –  Supabase database
--  Plak dit HELE bestand in Supabase > SQL Editor > New query > Run
--  Je kunt het veilig opnieuw draaien (bestaande data blijft staan).
-- =====================================================================

-- ---------- 1. Families -------------------------------------------------
create table if not exists public.families (
  code        text primary key,           -- HT / RP / CA
  name        text not null,              -- Helen & Toon
  color       text not null,              -- pastel achtergrond
  color_dark  text not null,              -- donkere tekstkleur
  sort_order  int  not null default 0
);

insert into public.families (code, name, color, color_dark, sort_order) values
  ('HT', 'Helen & Toon', '#BFD9F2', '#1F4E79', 1),
  ('RP', 'Rita & Paul',  '#F6C6CF', '#8A2E45', 2),
  ('CA', 'Carla & Aad',  '#C8E6C2', '#2F6B2A', 3)
on conflict (code) do nothing;

-- ---------- 2. Accounts (koppelt inlog-e-mail aan rol/familie) ----------
create table if not exists public.accounts (
  email   text primary key,
  role    text not null check (role in ('familie','admin','gast')),
  family  text references public.families(code)
);

insert into public.accounts (email, role, family) values
  ('ht@example.com',    'familie', 'HT'),
  ('rp@example.com',    'familie', 'RP'),
  ('ca@example.com',    'familie', 'CA'),
  ('admin@example.com', 'admin',   null),
  ('gast@example.com',  'gast',    null)
on conflict (email) do nothing;

-- Hulpfuncties: wie is er ingelogd?
create or replace function public.app_role() returns text
language sql stable security definer set search_path = public as $$
  select role from public.accounts where lower(email) = lower(auth.jwt() ->> 'email')
$$;

create or replace function public.app_family() returns text
language sql stable security definer set search_path = public as $$
  select family from public.accounts where lower(email) = lower(auth.jwt() ->> 'email')
$$;

create or replace function public.is_member() returns boolean
language sql stable as $$ select coalesce(public.app_role() in ('familie','admin'), false) $$;

create or replace function public.is_admin() returns boolean
language sql stable as $$ select coalesce(public.app_role() = 'admin', false) $$;

-- Mijn profiel (voor de app)
create or replace function public.my_account()
returns table(role text, family text)
language sql stable security definer set search_path = public as $$
  select role, family from public.accounts where lower(email) = lower(auth.jwt() ->> 'email')
$$;

-- ---------- 3. Periodes (wie heeft welk blok) ---------------------------
create table if not exists public.periods (
  id          bigint generated always as identity primary key,
  family      text not null references public.families(code),
  start_date  date not null,      -- altijd een zaterdag
  end_date    date not null,      -- laatste nacht (vrijdag)
  check (end_date >= start_date)
);
create index if not exists periods_dates on public.periods(start_date, end_date);

-- ---------- 4. Boekingen ------------------------------------------------
create table if not exists public.bookings (
  id            uuid primary key default gen_random_uuid(),
  family        text not null references public.families(code),
  for_guests    boolean not null default false,
  guest_name    text,
  persons       int not null default 2 check (persons between 1 and 30),
  start_date    date not null,          -- aankomst
  end_date      date not null,          -- vertrek
  note          text,
  status        text not null default 'bevestigd'
                check (status in ('bevestigd','optie','afgewezen','geannuleerd')),
  created_at    timestamptz not null default now(),
  check (end_date > start_date)
);
create index if not exists bookings_dates on public.bookings(start_date, end_date);

create table if not exists public.booking_approvals (
  booking_id  uuid references public.bookings(id) on delete cascade,
  family      text references public.families(code),
  status      text not null default 'wachten' check (status in ('wachten','goedgekeurd','afgewezen')),
  note        text,
  decided_at  timestamptz,
  primary key (booking_id, family)
);

-- ---------- 5. Meldingen (in de app) -----------------------------------
create table if not exists public.notifications (
  id          bigint generated always as identity primary key,
  to_family   text,                    -- null = voor beheer
  text        text not null,
  booking_id  uuid references public.bookings(id) on delete cascade,
  is_read     boolean not null default false,
  created_at  timestamptz not null default now()
);

-- ---------- 6. Klussen --------------------------------------------------
create table if not exists public.chores (
  id               uuid primary key default gen_random_uuid(),
  title            text not null,
  description      text,
  category         text not null default 'Overig',
  priority         text not null default 'normaal' check (priority in ('dringend','normaal','later')),
  assigned_family  text references public.families(code),     -- null = iedereen
  assigned_person  text,
  status           text not null default 'open' check (status in ('open','klaar')),
  created_by       text,                                       -- HT/RP/CA/ADMIN
  created_at       timestamptz not null default now(),
  done_by          text,
  done_at          timestamptz,
  done_note        text
);

alter table public.chores add column if not exists assigned_person text;

create table if not exists public.chore_files (
  id          uuid primary key default gen_random_uuid(),
  chore_id    uuid not null references public.chores(id) on delete cascade,
  kind        text not null check (kind in ('foto_todo','foto_klaar','bon','offerte')),
  path        text not null,
  file_name   text,
  uploaded_by text,
  created_at  timestamptz not null default now()
);

-- ---------- 7. Prikbord -------------------------------------------------
create table if not exists public.messages (
  id          bigint generated always as identity primary key,
  author      text not null,            -- HT/RP/CA/ADMIN
  text        text not null,
  pinned      boolean not null default false,
  created_at  timestamptz not null default now()
);

-- ---------- 8. Huisinformatie & checklists -----------------------------
create table if not exists public.house_info (
  id          bigint generated always as identity primary key,
  icon        text not null default '📌',
  title       text not null,
  content     text not null default '',
  sort_order  int not null default 0
);

create table if not exists public.checklist_items (
  id          bigint generated always as identity primary key,
  list        text not null check (list in ('aankomst','vertrek')),
  text        text not null,
  sort_order  int not null default 0
);

-- Startinhoud (alleen als de tabellen nog leeg zijn)
insert into public.house_info (icon, title, content, sort_order)
select * from (values
  ('📶','Wifi','Netwerk: (naam invullen)
Wachtwoord: (invullen)
Werkt het niet? Haal de stekker van het kastje in de gang 10 seconden eruit.',1),
  ('🔑','Sleutels & aankomst','Waar ligt de sleutel? (invullen)
Hoofdkraan water: (invullen)
Stoppenkast: (invullen)',2),
  ('🌱','Grasmaaien & tuin','Waar staat de maaier? (invullen)
Benzine/opladen: (invullen)
Wanneer maaien: ongeveer elke 2 weken in voor- en najaar.',3),
  ('🔥','Water, verwarming & winter','Boiler: (invullen)
Kachel/hout: (invullen)
Winter: water aftappen? (invullen)',4),
  ('🗑️','Afval','Ophaaldag: (invullen)
Containers: (invullen)
Glas: (invullen)',5),
  ('🛒','In de buurt','Bakker: (invullen)
Supermarkt: (invullen)
Markt: (invullen)
Leuke uitjes: (invullen)',6),
  ('🚑','Noodnummers','Algemeen alarmnummer: 112
Huisarts: (invullen)
Apotheek: (invullen)
Buren: (invullen)
Loodgieter / elektricien: (invullen)',7)
) v(icon,title,content,sort_order)
where not exists (select 1 from public.house_info);

insert into public.checklist_items (list, text, sort_order)
select * from (values
  ('aankomst','Hoofdkraan water open',1),
  ('aankomst','Stroom / stoppen aan',2),
  ('aankomst','Boiler aan',3),
  ('aankomst','Luiken open en even luchten',4),
  ('aankomst','Koelkast aan',5),
  ('vertrek','Koelkast leeg, schoon en deurtje open',1),
  ('vertrek','Afval weggebracht',2),
  ('vertrek','Bedden afgehaald',3),
  ('vertrek','Boiler uit',4),
  ('vertrek','Hoofdkraan water dicht',5),
  ('vertrek','Ramen en luiken dicht',6),
  ('vertrek','Deuren op slot, sleutel terug',7)
) v(list,text,sort_order)
where not exists (select 1 from public.checklist_items);

-- =====================================================================
--  FUNCTIES (de "slimme" logica zit hier, veilig op de server)
-- =====================================================================

-- Boeking maken: bepaalt zelf of het een optie wordt
create or replace function public.create_booking(
  p_start date, p_end date, p_for_guests boolean, p_guest_name text,
  p_persons int, p_note text, p_family text default null)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
  v_family text := coalesce(case when public.is_admin() then p_family end, public.app_family());
  v_id uuid;
  v_others text[];
  v_who text;
  f text;
begin
  if not public.is_member() then raise exception 'Geen toegang'; end if;
  if v_family is null then raise exception 'Kies een familie'; end if;
  if p_end <= p_start then raise exception 'Vertrek moet na aankomst zijn'; end if;

  -- Welke andere families hebben een blok in deze nachten?
  select array_agg(distinct p.family) into v_others
  from public.periods p
  where p.start_date <= p_end - 1 and p.end_date >= p_start and p.family <> v_family;

  insert into public.bookings(family, for_guests, guest_name, persons, start_date, end_date, note, status)
  values (v_family, coalesce(p_for_guests,false), nullif(trim(p_guest_name),''),
          greatest(1, coalesce(p_persons,1)), p_start, p_end, nullif(trim(p_note),''),
          case when v_others is null then 'bevestigd' else 'optie' end)
  returning id into v_id;

  select name into v_who from public.families where code = v_family;

  if v_others is not null then
    foreach f in array v_others loop
      insert into public.booking_approvals(booking_id, family) values (v_id, f);
      insert into public.notifications(to_family, text, booking_id)
      values (f, v_who || ' vraagt een optie aan in jullie periode: '
              || to_char(p_start,'DD-MM') || ' t/m ' || to_char(p_end,'DD-MM')
              || case when p_for_guests then ' (gasten: ' || coalesce(nullif(trim(p_guest_name),''),'?') || ')' else '' end, v_id);
    end loop;
  end if;
  return v_id;
end $$;

-- Optie goedkeuren of afwijzen
create or replace function public.decide_booking(p_booking uuid, p_approve boolean, p_note text default null, p_family text default null)
returns text
language plpgsql security definer set search_path = public as $$
declare
  v_family text := coalesce(case when public.is_admin() then p_family end, public.app_family());
  v_booking public.bookings;
  v_new text;
  v_name text;
begin
  if not public.is_member() then raise exception 'Geen toegang'; end if;

  update public.booking_approvals
     set status = case when p_approve then 'goedgekeurd' else 'afgewezen' end,
         note = nullif(trim(p_note),''), decided_at = now()
   where booking_id = p_booking and family = v_family;
  if not found then raise exception 'Deze aanvraag hoeft niet door jullie beoordeeld te worden'; end if;

  select * into v_booking from public.bookings where id = p_booking;

  if exists (select 1 from public.booking_approvals where booking_id = p_booking and status = 'afgewezen') then
    v_new := 'afgewezen';
  elsif not exists (select 1 from public.booking_approvals where booking_id = p_booking and status = 'wachten') then
    v_new := 'bevestigd';
  else
    v_new := 'optie';
  end if;

  if v_booking.status in ('optie','bevestigd','afgewezen') then
    update public.bookings set status = v_new where id = p_booking;
  end if;

  select name into v_name from public.families where code = v_family;
  insert into public.notifications(to_family, text, booking_id)
  values (v_booking.family, v_name || case when p_approve then ' heeft jullie optie GOEDGEKEURD: ' else ' heeft jullie optie afgewezen: ' end
          || to_char(v_booking.start_date,'DD-MM') || ' t/m ' || to_char(v_booking.end_date,'DD-MM')
          || coalesce(' – "' || nullif(trim(p_note),'') || '"',''), p_booking);
  return v_new;
end $$;

-- Boeking annuleren (eigen familie of beheer)
create or replace function public.cancel_booking(p_booking uuid)
returns void
language plpgsql security definer set search_path = public as $$
declare v_b public.bookings; v_name text; a record;
begin
  select * into v_b from public.bookings where id = p_booking;
  if v_b.id is null then raise exception 'Niet gevonden'; end if;
  if not (public.is_admin() or v_b.family = public.app_family()) then raise exception 'Alleen de eigen familie kan annuleren'; end if;
  update public.bookings set status = 'geannuleerd' where id = p_booking;
  select name into v_name from public.families where code = v_b.family;
  for a in select family from public.booking_approvals where booking_id = p_booking loop
    insert into public.notifications(to_family, text, booking_id)
    values (a.family, v_name || ' heeft de aanvraag ' || to_char(v_b.start_date,'DD-MM') || ' t/m '
            || to_char(v_b.end_date,'DD-MM') || ' geannuleerd', p_booking);
  end loop;
end $$;

-- Planning voor een jaar maken (beheer)
-- Blok begint op de 1e zaterdag van de maand en loopt tot de vrijdag vóór de 1e zaterdag van de volgende maand.
-- p_start_family = familie die het januari-blok krijgt; daarna HT -> RP -> CA -> HT ...
create or replace function public.generate_periods(p_year int, p_start_family text)
returns int
language plpgsql security definer set search_path = public as $$
declare
  v_order text[] := array['HT','RP','CA'];
  v_idx int; m int; s date; e date; n int := 0;
begin
  if not public.is_admin() then raise exception 'Alleen beheer'; end if;
  v_idx := array_position(v_order, p_start_family);
  if v_idx is null then raise exception 'Onbekende familie'; end if;

  delete from public.periods where extract(year from start_date) = p_year;

  for m in 1..12 loop
    s := make_date(p_year, m, 1);
    s := s + ((6 - extract(dow from s)::int + 7) % 7);           -- 1e zaterdag
    e := (make_date(p_year, m, 1) + interval '1 month')::date;
    e := e + ((6 - extract(dow from e)::int + 7) % 7) - 1;       -- vrijdag ervoor
    insert into public.periods(family, start_date, end_date)
    values (v_order[((v_idx - 1 + m - 1) % 3) + 1], s, e);
    n := n + 1;
  end loop;
  return n;
end $$;

-- =====================================================================
--  BEVEILIGING (Row Level Security)
-- =====================================================================
alter table public.families          enable row level security;
alter table public.accounts          enable row level security;
alter table public.periods           enable row level security;
alter table public.bookings          enable row level security;
alter table public.booking_approvals enable row level security;
alter table public.notifications     enable row level security;
alter table public.chores            enable row level security;
alter table public.chore_files       enable row level security;
alter table public.messages          enable row level security;
alter table public.house_info        enable row level security;
alter table public.checklist_items   enable row level security;

do $$ declare r record; begin
  for r in select policyname, tablename from pg_policies where schemaname = 'public'
           and tablename in ('families','accounts','periods','bookings','booking_approvals','notifications',
                             'chores','chore_files','messages','house_info','checklist_items')
  loop execute format('drop policy %I on public.%I', r.policyname, r.tablename); end loop;
end $$;

-- Iedereen die is ingelogd (ook gast) mag families, huisinfo en checklists lezen
create policy fam_read   on public.families        for select to authenticated using (true);
create policy info_read  on public.house_info      for select to authenticated using (true);
create policy check_read on public.checklist_items for select to authenticated using (true);
create policy info_admin  on public.house_info      for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy check_admin on public.checklist_items for all to authenticated using (public.is_admin()) with check (public.is_admin());
create policy fam_admin   on public.families        for update to authenticated using (public.is_admin()) with check (public.is_admin());

-- Agenda: alleen families en beheer
create policy per_read  on public.periods  for select to authenticated using (public.is_member());
create policy per_admin on public.periods  for all    to authenticated using (public.is_admin()) with check (public.is_admin());
create policy bk_read   on public.bookings for select to authenticated using (public.is_member());
create policy bk_del    on public.bookings for delete to authenticated using (public.is_admin());
create policy ap_read   on public.booking_approvals for select to authenticated using (public.is_member());

-- Meldingen: alleen je eigen (beheer ziet alles)
create policy nt_read on public.notifications for select to authenticated
  using (public.is_admin() or to_family = public.app_family());
create policy nt_upd  on public.notifications for update to authenticated
  using (public.is_admin() or to_family = public.app_family()) with check (public.is_admin() or to_family = public.app_family());

-- Klussen
create policy ch_read on public.chores for select to authenticated using (public.is_member());
create policy ch_ins  on public.chores for insert to authenticated with check (public.is_member());
create policy ch_upd  on public.chores for update to authenticated using (public.is_member()) with check (public.is_member());
create policy ch_del  on public.chores for delete to authenticated using (public.is_admin() or created_by = public.app_family());
create policy cf_read on public.chore_files for select to authenticated using (public.is_member());
create policy cf_ins  on public.chore_files for insert to authenticated with check (public.is_member());
create policy cf_del  on public.chore_files for delete to authenticated using (public.is_member());

-- Prikbord
create policy ms_read on public.messages for select to authenticated using (public.is_member());
create policy ms_ins  on public.messages for insert to authenticated with check (public.is_member());
create policy ms_upd  on public.messages for update to authenticated using (public.is_admin()) with check (public.is_admin());
create policy ms_del  on public.messages for delete to authenticated
  using (public.is_admin() or author = public.app_family());

-- Rechten voor ingelogde gebruikers (RLS hierboven bepaalt wát ze mogen)
grant usage on schema public to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;

-- Functies mogen alleen door ingelogde gebruikers worden aangeroepen
revoke execute on function public.create_booking(date,date,boolean,text,int,text,text) from public, anon;
revoke execute on function public.decide_booking(uuid,boolean,text,text) from public, anon;
revoke execute on function public.cancel_booking(uuid) from public, anon;
revoke execute on function public.generate_periods(int,text) from public, anon;
grant execute on function public.create_booking(date,date,boolean,text,int,text,text) to authenticated;
grant execute on function public.decide_booking(uuid,boolean,text,text) to authenticated;
grant execute on function public.cancel_booking(uuid) to authenticated;
grant execute on function public.generate_periods(int,text) to authenticated;
grant execute on function public.my_account() to authenticated;

-- =====================================================================
--  OPSLAG voor foto's, bonnetjes en offertes
-- =====================================================================
insert into storage.buckets (id, name, public, file_size_limit)
values ('klussen', 'klussen', false, 15728640)       -- max 15 MB per bestand
on conflict (id) do nothing;

drop policy if exists "klussen lezen"     on storage.objects;
drop policy if exists "klussen uploaden"  on storage.objects;
drop policy if exists "klussen verwijderen" on storage.objects;

create policy "klussen lezen" on storage.objects for select to authenticated
  using (bucket_id = 'klussen' and public.is_member());
create policy "klussen uploaden" on storage.objects for insert to authenticated
  with check (bucket_id = 'klussen' and public.is_member());
create policy "klussen verwijderen" on storage.objects for delete to authenticated
  using (bucket_id = 'klussen' and public.is_member());

-- =====================================================================
--  START-PLANNING 2027 (Helen & Toon beginnen in januari)
--  Pas later aan via het Beheer-scherm in de app.
-- =====================================================================
do $$
declare m int; s date; e date; v_order text[] := array['HT','RP','CA'];
begin
  if not exists (select 1 from public.periods where extract(year from start_date) = 2027) then
    for m in 1..12 loop
      s := make_date(2027, m, 1);  s := s + ((6 - extract(dow from s)::int + 7) % 7);
      e := (make_date(2027, m, 1) + interval '1 month')::date;
      e := e + ((6 - extract(dow from e)::int + 7) % 7) - 1;
      insert into public.periods(family, start_date, end_date) values (v_order[((m - 1) % 3) + 1], s, e);
    end loop;
  end if;
end $$;

-- Klaar!  Controle:  select * from public.periods order by start_date;
