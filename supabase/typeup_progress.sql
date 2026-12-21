-- TYPE UP! – private per-user progress storage
-- Run once in the SQL Editor of eduverse-funkenherz-dev.
-- Does not modify existing EduVerse tables or policies.

create table if not exists public.typeup_progress (
  user_id uuid primary key references auth.users(id) on delete cascade,
  profile jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.typeup_progress enable row level security;

drop policy if exists "typeup_progress_select_own" on public.typeup_progress;
create policy "typeup_progress_select_own"
on public.typeup_progress for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "typeup_progress_insert_own" on public.typeup_progress;
create policy "typeup_progress_insert_own"
on public.typeup_progress for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists "typeup_progress_update_own" on public.typeup_progress;
create policy "typeup_progress_update_own"
on public.typeup_progress for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

grant select, insert, update on public.typeup_progress to authenticated;
