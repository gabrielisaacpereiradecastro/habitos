-- Migração: aba Treinos. Rode no SQL Editor do projeto finplan (seguro rodar de novo).

create table if not exists workouts (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  name        text not null,
  sort_order  integer not null default 0,
  archived    boolean not null default false,
  created_at  timestamptz not null default now()
);

create table if not exists workout_exercises (
  id          uuid primary key default gen_random_uuid(),
  user_id     uuid not null references auth.users(id) on delete cascade,
  workout_id  uuid not null references workouts(id) on delete cascade,
  name        text not null,
  sets        integer not null default 3,
  reps        text not null default '',
  load_type   text not null default 'total' check (load_type in ('halter','total','corpo')),
  drop_set    boolean not null default false,
  coach_note  text not null default '',
  my_notes    text not null default '',
  video_url   text,
  sort_order  integer not null default 0,
  archived    boolean not null default false,
  created_at  timestamptz not null default now()
);

alter table workout_exercises add column if not exists tips text not null default '';
alter table workout_exercises drop constraint if exists workout_exercises_load_type_check;
alter table workout_exercises add constraint workout_exercises_load_type_check
  check (load_type in ('halter','lado','total','corpo'));

create table if not exists workout_sessions (
  id            uuid primary key default gen_random_uuid(),
  user_id       uuid not null references auth.users(id) on delete cascade,
  workout_id    uuid not null references workouts(id) on delete cascade,
  session_date  date not null,
  duration_sec  integer,
  created_at    timestamptz not null default now()
);

create table if not exists workout_sets (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references auth.users(id) on delete cascade,
  session_id      uuid not null references workout_sessions(id) on delete cascade,
  exercise_id     uuid not null references workout_exercises(id) on delete cascade,
  set_number      integer not null,
  weight_kg       numeric,
  reps            integer not null,
  drop_weight_kg  numeric,
  drop_reps       integer,
  unique (session_id, exercise_id, set_number)
);

create index if not exists workout_sets_exercise_idx on workout_sets (exercise_id);
create index if not exists workout_sessions_user_idx on workout_sessions (user_id, session_date);

-- cada pessoa só acessa os próprios registros
do $$
declare t text;
begin
  foreach t in array array['workouts','workout_exercises','workout_sessions','workout_sets'] loop
    execute format('alter table %I enable row level security', t);
    execute format('grant select, insert, update, delete on %I to authenticated', t);
    execute format('drop policy if exists %I on %I', t || '_own', t);
    execute format('create policy %I on %I for all using (user_id = auth.uid()) with check (user_id = auth.uid())', t || '_own', t);
  end loop;
end $$;
