-- Етап 2 / празен Supabase проект. Изпълнете целия файл в SQL Editor.
-- При съществуваща различна схема първо направете миграция; не изтривайте данни.
begin;
create table if not exists public.profiles (
 id uuid primary key references auth.users(id) on delete cascade,
 display_name text not null default 'Изследовател' check (char_length(display_name) between 2 and 30),
 created_at timestamptz not null default now()
);
create table if not exists public.eras (
 id uuid primary key default gen_random_uuid(), title text not null, title_en text not null,
 sort_order smallint not null unique check (sort_order between 1 and 5),
 intro text not null default '', intro_en text not null default '',
 character_name text not null default 'Ехо', character_dialogue text not null default ''
);
create table if not exists public.events (
 id uuid primary key default gen_random_uuid(), era_id uuid not null references public.eras(id),
 title text not null, title_en text not null, year integer not null check (year <> 0), source_url text not null
);
create table if not exists public.artifacts (
 id uuid primary key default gen_random_uuid(), era_id uuid not null unique references public.eras(id),
 name text not null, name_en text not null, description text not null, description_en text not null,
 source_url text not null, image_path text
);
create table if not exists public.quests (
 id uuid primary key default gen_random_uuid(), era_id uuid not null references public.eras(id),
 prompt text not null, prompt_en text not null, type text not null check (type in ('choice','chronology')),
 difficulty smallint not null default 1 check (difficulty between 1 and 3), sort_order smallint not null,
 options jsonb not null check (jsonb_typeof(options) = 'array'), correct_answer jsonb not null,
 hint text not null, hint_en text not null, explanation text not null, explanation_en text not null,
 source_url text not null, verified boolean not null default false, unique(era_id,sort_order)
);
create table if not exists public.player_progress (
 user_id uuid not null references public.profiles(id) on delete cascade,
 era_id uuid not null references public.eras(id),
 status text not null default 'in_progress' check (status in ('in_progress','completed')),
 difficulty smallint not null default 1 check (difficulty between 1 and 3),
 success_streak smallint not null default 0 check(success_streak>=0),
 error_streak smallint not null default 0 check(error_streak>=0),
 updated_at timestamptz not null default now(), primary key(user_id,era_id)
);
create table if not exists public.quest_progress (
 user_id uuid not null references public.profiles(id) on delete cascade,
 quest_id uuid not null references public.quests(id), attempts integer not null default 0 check(attempts>=0),
 solved boolean not null default false, first_correct boolean, hint_used boolean not null default false,
 updated_at timestamptz not null default now(), primary key(user_id,quest_id)
);
create table if not exists public.inventory (
 user_id uuid not null references public.profiles(id) on delete cascade,
 artifact_id uuid not null references public.artifacts(id), acquired_at timestamptz not null default now(),
 primary key(user_id,artifact_id)
);
create index if not exists events_era_idx on public.events(era_id);
create index if not exists player_progress_era_idx on public.player_progress(era_id);
create index if not exists quest_progress_quest_idx on public.quest_progress(quest_id);
create index if not exists inventory_artifact_idx on public.inventory(artifact_id);

-- Няма клиентски INSERT/UPDATE/DELETE на наградите и прогреса.
revoke all on public.profiles, public.eras, public.events, public.artifacts, public.quests,
 public.player_progress, public.quest_progress, public.inventory from anon, authenticated;
grant select on public.profiles, public.eras, public.events, public.artifacts, public.quests,
 public.player_progress, public.quest_progress, public.inventory to authenticated;
alter table public.profiles enable row level security;
alter table public.eras enable row level security;
alter table public.events enable row level security;
alter table public.artifacts enable row level security;
alter table public.quests enable row level security;
alter table public.player_progress enable row level security;
alter table public.quest_progress enable row level security;
alter table public.inventory enable row level security;
drop policy if exists profiles_own on public.profiles;
create policy profiles_own on public.profiles for select to authenticated using ((select auth.uid()) = id);
drop policy if exists eras_read on public.eras;
create policy eras_read on public.eras for select to authenticated using (true);
drop policy if exists events_read on public.events;
create policy events_read on public.events for select to authenticated using (true);
drop policy if exists artifacts_read on public.artifacts;
create policy artifacts_read on public.artifacts for select to authenticated using (true);
drop policy if exists quests_read on public.quests;
create policy quests_read on public.quests for select to authenticated using (verified);
drop policy if exists player_progress_own on public.player_progress;
create policy player_progress_own on public.player_progress for select to authenticated using ((select auth.uid()) = user_id);
drop policy if exists quest_progress_own on public.quest_progress;
create policy quest_progress_own on public.quest_progress for select to authenticated using ((select auth.uid()) = user_id);
drop policy if exists inventory_own on public.inventory;
create policy inventory_own on public.inventory for select to authenticated using ((select auth.uid()) = user_id);

create or replace function public.tq_submit_answer(p_quest_id uuid, p_option_id text, p_hint_used boolean default false)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
 v_user uuid := auth.uid(); q public.quests%rowtype; progress public.quest_progress%rowtype;
 v_correct boolean; v_complete boolean; v_awarded boolean; v_era_order smallint;
begin
 if v_user is null then raise exception 'AUTH_REQUIRED'; end if;
 select * into q from public.quests where id = p_quest_id and verified;
 if not found then raise exception 'QUEST_NOT_FOUND'; end if;
 if q.type <> 'choice' then raise exception 'QUEST_TYPE_NOT_IMPLEMENTED'; end if;
 if p_option_id is null or not exists (
   select 1 from jsonb_array_elements(q.options) option where option->>'id' = p_option_id
 ) then raise exception 'INVALID_OPTION'; end if;
 insert into public.profiles(id) values(v_user) on conflict(id) do nothing;
 -- Един ред на играч сериализира отговорите и нулирането.
 perform 1 from public.profiles where id=v_user for update;
 select sort_order into v_era_order from public.eras where id=q.era_id;
 if exists(select 1 from public.eras e where e.sort_order < v_era_order and not exists(
   select 1 from public.player_progress p where p.user_id=v_user and p.era_id=e.id and p.status='completed'
 )) then raise exception 'ERA_LOCKED'; end if;
 insert into public.quest_progress(user_id,quest_id) values(v_user,q.id) on conflict do nothing;
 select * into progress from public.quest_progress where user_id=v_user and quest_id=q.id;
 v_correct := q.correct_answer = to_jsonb(p_option_id);
 if not progress.solved then
   update public.quest_progress set attempts=attempts+1, solved=v_correct,
     first_correct=case when attempts=0 then v_correct else first_correct end,
     hint_used=hint_used or coalesce(p_hint_used,false), updated_at=now()
   where user_id=v_user and quest_id=q.id returning * into progress;
 end if;
 v_complete := not exists(select 1 from public.quests needed where needed.era_id=q.era_id and needed.verified
   and not exists(select 1 from public.quest_progress done where done.user_id=v_user and done.quest_id=needed.id and done.solved));
 insert into public.player_progress(user_id,era_id,status) values(v_user,q.era_id,case when v_complete then 'completed' else 'in_progress' end)
 on conflict(user_id,era_id) do update set status=excluded.status,updated_at=now();
 if v_complete then
   insert into public.inventory(user_id,artifact_id) select v_user,id from public.artifacts where era_id=q.era_id
   on conflict(user_id,artifact_id) do nothing;
 end if;
 select exists(select 1 from public.inventory i join public.artifacts a on a.id=i.artifact_id
   where i.user_id=v_user and a.era_id=q.era_id) into v_awarded;
 return jsonb_build_object('correct',v_correct,'solved',progress.solved,'attempts',progress.attempts,'awarded',v_awarded);
end $$;

create or replace function public.tq_reset_era(p_era_id uuid)
returns void language plpgsql security definer set search_path = '' as $$
declare v_user uuid:=auth.uid();
begin
 if v_user is null then raise exception 'AUTH_REQUIRED'; end if;
 -- Етап 2 има само първата мисия. По-късните зависимости ще се добавят в Етап 3.
 if p_era_id <> '10000000-0000-4000-8000-000000000001'::uuid or p_era_id is null then
   raise exception 'RESET_NOT_AVAILABLE';
 end if;
 insert into public.profiles(id) values(v_user) on conflict do nothing;
 perform 1 from public.profiles where id=v_user for update;
 if exists(select 1 from public.player_progress where user_id=v_user and era_id<>p_era_id and status='completed') then
   raise exception 'LATER_PROGRESS_EXISTS';
 end if;
 delete from public.inventory where user_id=v_user and artifact_id in(select id from public.artifacts where era_id=p_era_id);
 delete from public.quest_progress where user_id=v_user and quest_id in(select id from public.quests where era_id=p_era_id);
 delete from public.player_progress where user_id=v_user and era_id=p_era_id;
end $$;
revoke all on function public.tq_submit_answer(uuid,text,boolean) from public, anon;
revoke all on function public.tq_reset_era(uuid) from public, anon;
grant execute on function public.tq_submit_answer(uuid,text,boolean) to authenticated;
grant execute on function public.tq_reset_era(uuid) to authenticated;
commit;
