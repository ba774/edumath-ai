-- TYPE UP! cloud class management
-- Run this in the SQL Editor of eduverse-funkenherz-dev.
create table if not exists public.typeup_classes (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  local_id text not null,
  name text not null check (char_length(name) between 1 and 80),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (owner_id, local_id)
);

create table if not exists public.typeup_class_students (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users(id) on delete cascade,
  local_id text not null,
  class_id uuid references public.typeup_classes(id) on delete set null,
  student_name text not null,
  profile jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (owner_id, local_id)
);

create index if not exists typeup_classes_owner_idx on public.typeup_classes(owner_id);
create index if not exists typeup_class_students_owner_idx on public.typeup_class_students(owner_id);
create index if not exists typeup_class_students_class_idx on public.typeup_class_students(class_id);

alter table public.typeup_classes enable row level security;
alter table public.typeup_class_students enable row level security;

drop policy if exists "TYPE UP teachers manage own classes" on public.typeup_classes;
create policy "TYPE UP teachers manage own classes"
on public.typeup_classes for all to authenticated
using (owner_id = (select auth.uid()))
with check (owner_id = (select auth.uid()));

drop policy if exists "TYPE UP teachers manage own students" on public.typeup_class_students;
create policy "TYPE UP teachers manage own students"
on public.typeup_class_students for all to authenticated
using (owner_id = (select auth.uid()))
with check (
  owner_id = (select auth.uid())
  and (
    class_id is null or exists (
      select 1 from public.typeup_classes c
      where c.id = class_id and c.owner_id = (select auth.uid())
    )
  )
);

grant select, insert, update, delete on public.typeup_classes to authenticated;
grant select, insert, update, delete on public.typeup_class_students to authenticated;
