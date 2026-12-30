-- Road Trip HQ: database schema, access rules and functions.
-- Run this whole file once in Supabase: SQL Editor > New query > paste > Run.
-- It is safe to run again (it will not delete data).

-- ───────────────────────── Tables ─────────────────────────

-- "users": public profile of each signed-in account (auth.users holds the login).
create table if not exists public.users (
  id uuid primary key references auth.users(id) on delete cascade,
  email text,
  display_name text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.trips (
  id uuid primary key default gen_random_uuid(),
  name text not null default 'New trip',
  start_location text,
  destination text,
  departure_date date,
  return_date date,
  travelers text,
  adults int not null default 2 check (adults >= 0),
  children int not null default 0 check (children >= 0),
  description text,
  preferences text,
  budget numeric(12,2) not null default 0,
  saved_amount numeric(12,2) not null default 0,
  general_notes text,
  cover_path text,
  archived boolean not null default false,
  created_by uuid references public.users(id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint trip_dates check (return_date is null or departure_date is null or return_date >= departure_date),
  constraint trip_length check (return_date is null or departure_date is null or return_date - departure_date <= 180)
);

create table if not exists public.trip_members (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  user_id uuid not null references public.users(id) on delete cascade,
  role text not null default 'editor' check (role in ('owner','editor','viewer')),
  created_at timestamptz not null default now(),
  unique (trip_id, user_id)
);

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  name text not null,
  color text not null default '#2f5d46',
  position int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, trip_id),
  unique (trip_id, name)
);

create table if not exists public.tags (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  name text not null,
  created_at timestamptz not null default now(),
  unique (id, trip_id),
  unique (trip_id, name)
);

create table if not exists public.locations (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  category_id uuid,
  name text not null,
  address text, city text, state text, country text default 'USA',
  latitude double precision check (latitude between -90 and 90),
  longitude double precision check (longitude between -180 and 180),
  website text, phone text, description text,
  admission_price text, visit_minutes int check (visit_minutes >= 0), opening_hours text,
  age_suitability text, accessibility_notes text, parking_info text, research_notes text,
  personal_rating int check (personal_rating between 1 and 5),
  family_rating int check (family_rating between 1 and 5),
  priority text not null default 'Medium' check (priority in ('High','Medium','Low')),
  status text not null default 'Interested'
    check (status in ('Interested','Researching','Shortlisted','Selected','Visited','Not going')),
  favorite boolean not null default false,
  stroller_access text, restrooms text, food_options text, indoor_outdoor text,
  walking text, sensory text,
  provider_data jsonb,          -- snapshot of what the place-search provider returned
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, trip_id),
  foreign key (category_id, trip_id) references public.categories(id, trip_id) on delete set null (category_id)
);

create table if not exists public.location_tags (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  location_id uuid not null,
  tag_id uuid not null,
  created_at timestamptz not null default now(),
  unique (location_id, tag_id),
  foreign key (location_id, trip_id) references public.locations(id, trip_id) on delete cascade,
  foreign key (tag_id, trip_id) references public.tags(id, trip_id) on delete cascade
);

create table if not exists public.location_photos (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  location_id uuid not null,
  storage_path text,
  external_url text,
  caption text,
  created_at timestamptz not null default now(),
  check (storage_path is not null or external_url is not null),
  foreign key (location_id, trip_id) references public.locations(id, trip_id) on delete cascade
);

create table if not exists public.location_sources (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  location_id uuid not null,
  title text,
  url text not null,
  created_at timestamptz not null default now(),
  foreign key (location_id, trip_id) references public.locations(id, trip_id) on delete cascade
);

create table if not exists public.itinerary_days (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  day_date date not null,
  title text,
  start_location text, start_lat double precision, start_lng double precision,
  destination text, end_lat double precision, end_lng double precision,
  hotel text, meals text, notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, trip_id),
  unique (trip_id, day_date)
);

create table if not exists public.itinerary_stops (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  day_id uuid not null,
  location_id uuid,            -- removing a stop never removes the research record
  kind text not null default 'location' check (kind in ('location','activity','break','overnight')),
  title text not null,
  start_time time,
  duration_minutes int check (duration_minutes >= 0),
  position int not null default 0,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (day_id, trip_id) references public.itinerary_days(id, trip_id) on delete cascade,
  foreign key (location_id, trip_id) references public.locations(id, trip_id) on delete set null (location_id)
);

create table if not exists public.reservations (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  location_id uuid,
  kind text not null default 'Hotel' check (kind in ('Hotel','Restaurant','Activity','Tickets','Rental vehicle','Other')),
  name text not null,
  address text,
  check_in timestamp,       -- local time at the destination
  check_out timestamp,
  confirmation_number text,
  website text,
  total_cost numeric(12,2) not null default 0,
  deposit numeric(12,2) not null default 0,
  payment_deadline date,
  cancellation_deadline date,
  payment_status text not null default 'Unpaid' check (payment_status in ('Unpaid','Deposit paid','Paid','Refunded')),
  remaining_balance numeric(12,2) generated always as
    (case when payment_status in ('Paid','Refunded') then 0 else greatest(total_cost - deposit, 0) end) stored,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, trip_id),
  foreign key (location_id, trip_id) references public.locations(id, trip_id) on delete set null (location_id)
);

create table if not exists public.expenses (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  reservation_id uuid,
  description text not null,
  category text not null default 'Other',
  estimated_amount numeric(12,2) not null default 0,
  actual_amount numeric(12,2),
  payment_status text not null default 'Unpaid' check (payment_status in ('Unpaid','Partially paid','Paid')),
  amount_paid numeric(12,2) not null default 0,
  payment_date date,
  notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (reservation_id, trip_id) references public.reservations(id, trip_id) on delete set null (reservation_id)
);

create table if not exists public.packing_lists (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  name text not null,
  position int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, trip_id)
);

create table if not exists public.packing_items (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  list_id uuid not null,
  label text not null,
  quantity int not null default 1,
  checked boolean not null default false,
  position int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (list_id, trip_id) references public.packing_lists(id, trip_id) on delete cascade
);

create table if not exists public.checklists (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  name text not null,
  position int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, trip_id)
);

create table if not exists public.checklist_items (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  checklist_id uuid not null,
  label text not null,
  checked boolean not null default false,
  due_date date,
  position int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  foreign key (checklist_id, trip_id) references public.checklists(id, trip_id) on delete cascade
);

create table if not exists public.family_memories (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  location_id uuid,
  kind text not null default 'Family memory'
    check (kind in ('Family memory','Personal story','Important family location','For the children','Special note')),
  title text not null,
  story text,
  who text,
  when_text text,
  address text,
  latitude double precision check (latitude between -90 and 90),
  longitude double precision check (longitude between -180 and 180),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (id, trip_id),
  foreign key (location_id, trip_id) references public.locations(id, trip_id) on delete set null (location_id)
);

create table if not exists public.notes (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  title text not null default 'Note',
  body text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- Uploaded files (confirmations, documents, memory photos).
create table if not exists public.attachments (
  id uuid primary key default gen_random_uuid(),
  trip_id uuid not null references public.trips(id) on delete cascade,
  reservation_id uuid,
  memory_id uuid,
  storage_path text not null,
  file_name text not null,
  mime_type text,
  created_at timestamptz not null default now(),
  foreign key (reservation_id, trip_id) references public.reservations(id, trip_id) on delete cascade,
  foreign key (memory_id, trip_id) references public.family_memories(id, trip_id) on delete cascade
);

-- ───────────────────────── Indexes and timestamps ─────────────────────────

create index if not exists trip_members_user_idx on public.trip_members(user_id);
create index if not exists locations_trip_idx on public.locations(trip_id, status);
create index if not exists stops_day_idx on public.itinerary_stops(day_id, position);
create index if not exists expenses_trip_idx on public.expenses(trip_id);
create index if not exists reservations_trip_idx on public.reservations(trip_id, check_in);

create or replace function public.touch_updated_at() returns trigger language plpgsql as $$
begin new.updated_at := now(); return new; end $$;

do $$
declare t text;
begin
  foreach t in array array['categories','tags','location_tags','locations','location_photos','location_sources',
    'itinerary_days','itinerary_stops','reservations','expenses','packing_lists','packing_items','checklists',
    'checklist_items','family_memories','notes','attachments']
  loop
    execute format('create index if not exists %I on public.%I(trip_id)', t || '_trip_fk_idx', t);
  end loop;
  foreach t in array array['users','trips','categories','locations','itinerary_days','itinerary_stops','reservations',
    'expenses','packing_lists','packing_items','checklists','checklist_items','family_memories','notes']
  loop
    execute format('drop trigger if exists touch on public.%I', t);
    execute format('create trigger touch before update on public.%I for each row execute function public.touch_updated_at()', t);
  end loop;
end $$;

-- ───────────────────────── Accounts ─────────────────────────

create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.users(id, email, display_name)
  values (new.id, new.email, split_part(coalesce(new.email,''), '@', 1))
  on conflict (id) do nothing;
  return new;
end $$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

insert into public.users(id, email, display_name)
  select id, email, split_part(coalesce(email,''), '@', 1) from auth.users
  on conflict (id) do nothing;

-- ───────────────────────── Membership helpers ─────────────────────────

create or replace function public.is_member(p_trip uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from trip_members where trip_id = p_trip and user_id = auth.uid())
$$;

create or replace function public.can_edit(p_trip uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from trip_members where trip_id = p_trip and user_id = auth.uid() and role in ('owner','editor'))
$$;

create or replace function public.is_owner(p_trip uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from trip_members where trip_id = p_trip and user_id = auth.uid() and role = 'owner')
$$;

create or replace function public.shares_trip(p_user uuid) returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from trip_members a join trip_members b on a.trip_id = b.trip_id
                where a.user_id = auth.uid() and b.user_id = p_user)
$$;

-- ───────────────────────── New-trip defaults and itinerary days ─────────────────────────

create or replace function public.sync_days(p_trip uuid) returns void
language plpgsql security definer set search_path = public as $$
declare t trips%rowtype;
begin
  if auth.uid() is not null and not can_edit(p_trip) then return; end if;
  select * into t from trips where id = p_trip;
  if t.departure_date is null or t.return_date is null then return; end if;
  -- days outside the new dates are removed only when they hold nothing
  delete from itinerary_days d
   where d.trip_id = p_trip
     and (d.day_date < t.departure_date or d.day_date > t.return_date)
     and coalesce(d.title,'') = '' and coalesce(d.hotel,'') = '' and coalesce(d.meals,'') = ''
     and coalesce(d.notes,'') = '' and coalesce(d.start_location,'') = '' and coalesce(d.destination,'') = ''
     and not exists (select 1 from itinerary_stops s where s.day_id = d.id);
  insert into itinerary_days(trip_id, day_date)
    select p_trip, g::date from generate_series(t.departure_date, t.return_date, interval '1 day') g
    on conflict (trip_id, day_date) do nothing;
end $$;

create or replace function public.after_trip_insert() returns trigger
language plpgsql security definer set search_path = public as $$
declare uid uuid := auth.uid();
begin
  if uid is not null then
    insert into trip_members(trip_id, user_id, role) values (new.id, uid, 'owner');
  end if;
  -- import/duplicate brings its own categories and lists
  if coalesce(current_setting('app.importing', true), '') <> 'on' then
    insert into categories(trip_id, name, color, position)
    select new.id, c.name, c.color, c.ord from (values
      ('Kids and family attractions','#d9822b',1),('Museums','#6d4c8f',2),('Dinosaurs and science','#2e7d6b',3),
      ('Zoos and animals','#7a9a3a',4),('Old West and cowboy history','#9a5b2d',5),('Historic towns','#a8434a',6),
      ('Ghost towns','#6b6b6b',7),('Route 66','#c0392b',8),('Nature and national parks','#2f6b3f',9),
      ('Scenic viewpoints','#2f7ea8',10),('Trains and railroads','#3d4a5c',11),('Weird and unusual attractions','#b0468c',12),
      ('Restaurants','#d4572a',13),('Hotels','#274c77',14),('Shopping','#b8860b',15),('Rest stops','#5f8a8b',16),
      ('Family history','#8b2942',17),('Other','#80765f',18)
    ) as c(name, color, ord);
    insert into packing_lists(trip_id, name, position)
    select new.id, n, o from unnest(array['Adults','Child 1','Child 2','Vehicle','Toiletries','Electronics','Documents'])
      with ordinality as x(n, o);
    with c as (insert into checklists(trip_id, name, position) values (new.id, 'Travel checklist', 1) returning id)
    insert into checklist_items(trip_id, checklist_id, label, position)
    select new.id, c.id, l, o from c, unnest(array['Book rental car','Reserve hotels','Confirm reservations',
      'Prepare emergency contacts','Check vehicle arrangements','Pack bags','Download offline maps',
      'Confirm attraction hours']) with ordinality as x(l, o);
  end if;
  perform sync_days(new.id);
  return new;
end $$;

drop trigger if exists trip_after_insert on public.trips;
create trigger trip_after_insert after insert on public.trips for each row execute function public.after_trip_insert();

create or replace function public.after_trip_dates() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  perform sync_days(new.id);
  return new;
end $$;

drop trigger if exists trip_after_dates on public.trips;
create trigger trip_after_dates after update of departure_date, return_date on public.trips
  for each row when (old.departure_date is distinct from new.departure_date or old.return_date is distinct from new.return_date)
  execute function public.after_trip_dates();

-- A trip must always keep at least one owner.
create or replace function public.keep_an_owner() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if old.role = 'owner'
     and (tg_op = 'DELETE' or new.role <> 'owner')
     and exists (select 1 from trips where id = old.trip_id)
     and not exists (select 1 from trip_members where trip_id = old.trip_id and role = 'owner' and id <> old.id)
  then raise exception 'A trip needs at least one owner';
  end if;
  if tg_op = 'DELETE' then return old; end if;
  return new;
end $$;

drop trigger if exists keep_owner on public.trip_members;
create trigger keep_owner before update or delete on public.trip_members for each row execute function public.keep_an_owner();

-- ───────────────────────── Row level security ─────────────────────────

alter table public.users enable row level security;
alter table public.trips enable row level security;
alter table public.trip_members enable row level security;

drop policy if exists users_read on public.users;
create policy users_read on public.users for select to authenticated using (id = auth.uid() or public.shares_trip(id));
drop policy if exists users_update on public.users;
create policy users_update on public.users for update to authenticated using (id = auth.uid()) with check (id = auth.uid());

drop policy if exists trips_read on public.trips;
create policy trips_read on public.trips for select to authenticated
  using (public.is_member(id) or created_by = auth.uid() and not exists (select 1 from public.trip_members m where m.trip_id = trips.id));
drop policy if exists trips_insert on public.trips;
create policy trips_insert on public.trips for insert to authenticated with check (created_by = auth.uid());
drop policy if exists trips_update on public.trips;
create policy trips_update on public.trips for update to authenticated using (public.can_edit(id)) with check (public.can_edit(id));
drop policy if exists trips_delete on public.trips;
create policy trips_delete on public.trips for delete to authenticated using (public.is_owner(id));

drop policy if exists members_read on public.trip_members;
create policy members_read on public.trip_members for select to authenticated using (public.is_member(trip_id));
drop policy if exists members_insert on public.trip_members;
create policy members_insert on public.trip_members for insert to authenticated with check (public.is_owner(trip_id));
drop policy if exists members_update on public.trip_members;
create policy members_update on public.trip_members for update to authenticated using (public.is_owner(trip_id)) with check (public.is_owner(trip_id));
drop policy if exists members_delete on public.trip_members;
create policy members_delete on public.trip_members for delete to authenticated using (public.is_owner(trip_id) or user_id = auth.uid());

do $$
declare t text;
begin
  foreach t in array array['categories','tags','location_tags','locations','location_photos','location_sources',
    'itinerary_days','itinerary_stops','reservations','expenses','packing_lists','packing_items','checklists',
    'checklist_items','family_memories','notes','attachments']
  loop
    execute format('alter table public.%I enable row level security', t);
    execute format('drop policy if exists member_read on public.%I', t);
    execute format('create policy member_read on public.%I for select to authenticated using (public.is_member(trip_id))', t);
    execute format('drop policy if exists editor_insert on public.%I', t);
    execute format('create policy editor_insert on public.%I for insert to authenticated with check (public.can_edit(trip_id))', t);
    execute format('drop policy if exists editor_update on public.%I', t);
    execute format('create policy editor_update on public.%I for update to authenticated using (public.can_edit(trip_id)) with check (public.can_edit(trip_id))', t);
    execute format('drop policy if exists editor_delete on public.%I', t);
    execute format('create policy editor_delete on public.%I for delete to authenticated using (public.can_edit(trip_id))', t);
  end loop;
end $$;

grant usage on schema public to authenticated;
grant select, insert, update, delete on all tables in schema public to authenticated;
revoke all on all tables in schema public from anon;

-- ───────────────────────── Actions the app calls ─────────────────────────

create or replace function public.add_member(p_trip uuid, p_email text, p_role text default 'editor') returns void
language plpgsql security definer set search_path = public as $$
declare uid uuid;
begin
  if not is_owner(p_trip) then raise exception 'Only a trip owner can add family members'; end if;
  if p_role not in ('owner','editor','viewer') then raise exception 'Unknown role'; end if;
  select id into uid from users where lower(email) = lower(trim(p_email));
  if uid is null then raise exception 'No account with that email yet. Create it first (see README), then add it here.'; end if;
  insert into trip_members(trip_id, user_id, role) values (p_trip, uid, p_role)
  on conflict (trip_id, user_id) do update set role = excluded.role;
end $$;

create or replace function public.reorder_stops(p_day uuid, p_ids uuid[]) returns void
language plpgsql security invoker set search_path = public as $$
declare n int;
begin
  update itinerary_stops s set position = x.ord, day_id = p_day
    from unnest(p_ids) with ordinality as x(id, ord)
   where s.id = x.id and s.trip_id = (select trip_id from itinerary_days where id = p_day);
  get diagnostics n = row_count;
  if n <> coalesce(array_length(p_ids, 1), 0) then raise exception 'Could not reorder these stops'; end if;
end $$;

-- True only when the whole database has no trips yet (first ever sign-in).
create or replace function public.is_fresh_install() returns boolean
language sql stable security definer set search_path = public as $$
  select not exists(select 1 from trips)
$$;

create or replace function public.seed_starter_trip() returns uuid
language plpgsql security invoker set search_path = public as $$
declare tid uuid := gen_random_uuid();
begin
  insert into trips(id, name, start_location, destination, departure_date, return_date, travelers, adults, children, created_by)
  values (tid, 'Wyoming Family Road Trip 2027', 'Phoenix, Arizona', 'Wyoming', '2027-07-21', '2027-08-01',
          '2 adults and 2 children', 2, 2, auth.uid());
  -- names and places only: no coordinates, prices or hours are assumed
  insert into locations(trip_id, name, city, state, category_id)
  select tid, v.name, v.city, v.state, (select id from categories c where c.trip_id = tid and c.name = v.cat)
  from (values
    ('El Rancho Hotel','Gallup','New Mexico','Hotels'),
    ('Explora','Albuquerque','New Mexico','Dinosaurs and science'),
    ('New Mexico Museum of Natural History and Science','Albuquerque','New Mexico','Museums'),
    ('ABQ BioPark Zoo','Albuquerque','New Mexico','Zoos and animals'),
    ('Historic downtown Trinidad','Trinidad','Colorado','Historic towns'),
    ('Ghost Town Museum','Colorado Springs','Colorado','Old West and cowboy history'),
    ('Cheyenne Mountain Zoo','Colorado Springs','Colorado','Zoos and animals'),
    ('Fort Collins Museum of Discovery','Fort Collins','Colorado','Museums'),
    ('Cheyenne','Cheyenne','Wyoming','Historic towns'),
    ('Laramie','Laramie','Wyoming','Historic towns'),
    ('Vedauwoo',null,'Wyoming','Nature and national parks'),
    ('Tree in the Rock',null,'Wyoming','Weird and unusual attractions'),
    ('Ames Monument',null,'Wyoming','Trains and railroads'),
    ('Lincoln Monument at Sherman Summit',null,'Wyoming','Scenic viewpoints')
  ) as v(name, city, state, cat);
  return tid;
end $$;

-- Whole-trip export: used by Export, Backup and Duplicate.
create or replace function public.export_trip(p_trip uuid) returns jsonb
language plpgsql stable security invoker set search_path = public as $$
declare t text; rows jsonb; out jsonb;
begin
  select jsonb_build_object('format','road-trip-hq','version',1,'exported_at',now(),'trip',to_jsonb(x))
    into out from trips x where x.id = p_trip;
  if out is null then raise exception 'Trip not found'; end if;
  foreach t in array array['categories','tags','locations','location_tags','location_photos','location_sources',
    'itinerary_days','itinerary_stops','reservations','expenses','packing_lists','packing_items','checklists',
    'checklist_items','family_memories','notes','attachments']
  loop
    execute format('select coalesce(jsonb_agg(to_jsonb(x) order by x.created_at, x.id), ''[]'') from %I x where trip_id = $1', t)
      into rows using p_trip;
    out := out || jsonb_build_object(t, rows);
  end loop;
  return out;
end $$;

-- Creates a NEW trip from exported data, giving every record a new id. All or nothing.
create or replace function public.import_trip(p_data jsonb, p_name text default null) returns jsonb
language plpgsql security invoker set search_path = public as $$
declare
  t text; r jsonb; k text; cols text; newid uuid;
  tid uuid := gen_random_uuid();
  ids jsonb := '{}'::jsonb;
  tables text[] := array['categories','tags','locations','location_tags','location_photos','location_sources',
    'itinerary_days','itinerary_stops','reservations','expenses','packing_lists','packing_items','checklists',
    'checklist_items','family_memories','notes','attachments'];
begin
  if p_data->>'format' is distinct from 'road-trip-hq' then raise exception 'This is not a Road Trip HQ export file'; end if;
  perform set_config('app.importing', 'on', true);
  r := p_data->'trip';
  insert into trips(id, name, start_location, destination, departure_date, return_date, travelers, adults, children,
    description, preferences, budget, saved_amount, general_notes, created_by)
  values (tid, coalesce(p_name, r->>'name', 'Imported trip'), r->>'start_location', r->>'destination',
    (r->>'departure_date')::date, (r->>'return_date')::date, r->>'travelers',
    coalesce((r->>'adults')::int, 2), coalesce((r->>'children')::int, 0), r->>'description', r->>'preferences',
    coalesce((r->>'budget')::numeric, 0), coalesce((r->>'saved_amount')::numeric, 0), r->>'general_notes', auth.uid());
  delete from itinerary_days where trip_id = tid;   -- replaced by the imported days

  foreach t in array tables loop
    for r in select value from jsonb_array_elements(coalesce(p_data->t, '[]'::jsonb)) loop
      newid := gen_random_uuid();
      ids := ids || jsonb_build_object(r->>'id', newid);
      r := r || jsonb_build_object('id', newid, 'trip_id', tid);
      foreach k in array array['category_id','tag_id','location_id','day_id','reservation_id','list_id','checklist_id','memory_id'] loop
        if r->>k is not null then r := jsonb_set(r, array[k], coalesce(ids->(r->>k), 'null'::jsonb)); end if;
      end loop;
      -- uploaded files belong to the old trip's folder; the app re-uploads them from a full backup
      if t = 'attachments' then continue; end if;
      if t = 'location_photos' and r->>'external_url' is null then continue; end if;
      if t = 'location_photos' then r := r - 'storage_path'; end if;
      select string_agg(quote_ident(c.column_name), ',') into cols
        from information_schema.columns c
       where c.table_schema = 'public' and c.table_name = t and c.is_generated = 'NEVER' and r ? c.column_name;
      execute format('insert into %I (%s) select %s from jsonb_populate_record(null::%I, $1)', t, cols, cols, t) using r;
    end loop;
  end loop;
  perform sync_days(tid);
  perform set_config('app.importing', 'off', true);
  return jsonb_build_object('trip_id', tid, 'id_map', ids);
end $$;

revoke execute on all functions in schema public from anon, public;
grant execute on all functions in schema public to authenticated;

-- ───────────────────────── File storage (private bucket) ─────────────────────────

insert into storage.buckets (id, name, public, file_size_limit)
values ('trip-files', 'trip-files', false, 15728640)
on conflict (id) do nothing;

drop policy if exists trip_files_read on storage.objects;
create policy trip_files_read on storage.objects for select to authenticated
  using (bucket_id = 'trip-files' and public.is_member(((storage.foldername(name))[1])::uuid));
drop policy if exists trip_files_insert on storage.objects;
create policy trip_files_insert on storage.objects for insert to authenticated
  with check (bucket_id = 'trip-files' and public.can_edit(((storage.foldername(name))[1])::uuid));
drop policy if exists trip_files_update on storage.objects;
create policy trip_files_update on storage.objects for update to authenticated
  using (bucket_id = 'trip-files' and public.can_edit(((storage.foldername(name))[1])::uuid));
drop policy if exists trip_files_delete on storage.objects;
create policy trip_files_delete on storage.objects for delete to authenticated
  using (bucket_id = 'trip-files' and public.can_edit(((storage.foldername(name))[1])::uuid));
