create table households (
  id uuid primary key default gen_random_uuid(),
  default_duration_minutes int not null default 60
);
create table household_members (
  household_id uuid references households on delete cascade,
  user_id uuid references auth.users on delete cascade,
  primary key (household_id, user_id)
);
create table tasks (
  id uuid primary key default gen_random_uuid(),
  household_id uuid not null references households on delete cascade,
  title text not null,
  duration_minutes int,
  due_at timestamptz,
  done_at timestamptz,
  created_by uuid not null default auth.uid() references auth.users,
  created_at timestamptz not null default now()
);
create table task_assignees (
  task_id uuid references tasks on delete cascade,
  user_id uuid references auth.users on delete cascade,
  primary key (task_id, user_id)
);

create function is_member(h uuid) returns boolean
language sql security definer stable set search_path = public as $$
  select exists (select 1 from household_members
                 where household_id = h and user_id = auth.uid())
$$;

alter table households enable row level security;
alter table household_members enable row level security;
alter table tasks enable row level security;
alter table task_assignees enable row level security;

create policy foyer on households for all to authenticated
  using (is_member(id)) with check (is_member(id));
create policy membres on household_members for select to authenticated
  using (is_member(household_id));
create policy taches on tasks for all to authenticated
  using (is_member(household_id)) with check (is_member(household_id));
create policy assignes on task_assignees for all to authenticated
  using (exists (select 1 from tasks t where t.id = task_id and is_member(t.household_id)))
  with check (exists (select 1 from tasks t where t.id = task_id and is_member(t.household_id)));

grant select, update on households to authenticated;
grant select on household_members to authenticated;
grant select, insert, update, delete on tasks, task_assignees to authenticated;
