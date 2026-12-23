-- Study partners. Run once in Supabase SQL Editor, after 0001_hanora.sql.
-- Safety rules built into the database, so no app version can get around them:
--   * nobody can be found unless they turn it on themselves
--   * no free text between users: no chat, no bio, only a username
--   * guests cannot take part, so nobody can come back with endless new accounts
--   * a block works both ways and is never announced
--   * someone reported by 5 different people disappears from search

alter table public.profiles
  add column discoverable boolean not null default false,
  add column hidden       boolean not null default false;   -- set by reports, not by users
grant update (discoverable) on public.profiles to authenticated;
create index profiles_find on public.profiles (target_level, country) where discoverable and not hidden;

create table public.friends (
  a uuid not null references public.profiles(id) on delete cascade,
  b uuid not null references public.profiles(id) on delete cascade,
  asked_by   uuid not null,
  accepted   boolean not null default false,
  created_at timestamptz not null default now(),
  primary key (a, b),
  check (a < b), check (asked_by in (a, b))
);
create index friends_b on public.friends (b);

create table public.request_log (             -- for the daily limit
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);
create index request_log_user on public.request_log (user_id, created_at);

create table public.blocks (
  user_id    uuid not null references public.profiles(id) on delete cascade,
  blocked_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, blocked_id)
);
create index blocks_other on public.blocks (blocked_id);

create table public.reports (                 -- read these in the Table Editor
  id          bigint generated always as identity primary key,
  reporter_id uuid references public.profiles(id) on delete set null,
  reported_id uuid not null references public.profiles(id) on delete cascade,
  username    text not null,                  -- the name at the time of the report
  reason      text not null check (reason in ('name','cheating','annoying','other')),
  created_at  timestamptz not null default now(),
  unique (reporter_id, reported_id)
);

create table public.challenges (
  id           uuid primary key default gen_random_uuid(),
  from_user    uuid not null references public.profiles(id) on delete cascade,
  to_user      uuid not null references public.profiles(id) on delete cascade,
  game         text not null check (game in ('meaning','listen','tone','character')),
  words        text[] not null check (cardinality(words) = 10),
  from_correct int not null check (from_correct between 0 and 10),
  from_ms      int not null check (from_ms between 1000 and 3600000),
  to_correct   int check (to_correct between 0 and 10),
  to_ms        int check (to_ms between 1000 and 3600000),
  created_at   timestamptz not null default now(),
  played_at    timestamptz
);
create index challenges_to   on public.challenges (to_user, created_at desc);
create index challenges_from on public.challenges (from_user, created_at desc);

-- Nobody reads or writes these tables directly, only through the functions.
alter table public.friends     enable row level security;
alter table public.request_log enable row level security;
alter table public.blocks      enable row level security;
alter table public.reports     enable row level security;
alter table public.challenges  enable row level security;
revoke all on public.friends, public.request_log, public.blocks, public.reports, public.challenges
  from anon, authenticated;

-- ---------- helpers ----------
create function public.me() returns uuid
language plpgsql stable security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  if (select is_anonymous from auth.users where id = auth.uid()) then
    raise exception 'account needed';
  end if;
  return auth.uid();
end $$;

create function public.blocked_between(x uuid, y uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.blocks
    where (user_id = x and blocked_id = y) or (user_id = y and blocked_id = x));
$$;

create function public.are_friends(x uuid, y uuid) returns boolean
language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.friends
    where a = least(x, y) and b = greatest(x, y) and accepted);
$$;

-- ---------- finding people ----------
create function public.find_partners(p_level int default null, p_local boolean default false)
returns table (id uuid, username text, country text, level int, points bigint, week_minutes int)
language sql stable security definer set search_path = '' as $$
  with mine as (select p.* from public.profiles p where p.id = public.me())
  select p.id, p.username, p.country, p.target_level, s.points,
         coalesce((select sum(d.seconds) / 60 from public.study_days d
                   where d.user_id = p.id and d.day > current_date - 7), 0)::int as week
  from public.profiles p
  join public.scores s on s.user_id = p.id and s.category = 'vocabulary'
  cross join mine m
  where m.discoverable and p.discoverable and not p.hidden and p.id <> m.id
    and (p_level is null or p.target_level = p_level)
    and (not p_local or p.country = m.country)
    and not public.blocked_between(m.id, p.id)
    and not exists (select 1 from public.friends f
                    where f.a = least(m.id, p.id) and f.b = greatest(m.id, p.id))
  order by week desc, s.points desc
  limit 30;
$$;

create function public.request_partner(p_user uuid) returns text
language plpgsql security definer set search_path = '' as $$
declare uid uuid := public.me(); f public.friends; x uuid; y uuid;
begin
  if p_user is null or p_user = uid or public.blocked_between(uid, p_user)
     or not exists (select 1 from public.profiles where id = p_user and not hidden) then
    raise exception 'not found';
  end if;
  x := least(uid, p_user); y := greatest(uid, p_user);
  select * into f from public.friends where a = x and b = y for update;
  if found then
    if f.accepted then return 'friends'; end if;
    if f.asked_by = uid then return 'sent'; end if;
    update public.friends set accepted = true where a = x and b = y;   -- both asked
    return 'friends';
  end if;
  perform 1 from public.profiles where id = uid for update;
  if (select count(*) from public.request_log
      where user_id = uid and created_at > now() - interval '1 day') >= 20 then
    raise exception 'too many requests';
  end if;
  if (select count(*) from public.friends where a = uid or b = uid) >= 200 then
    raise exception 'too many friends';
  end if;
  insert into public.request_log (user_id) values (uid);
  insert into public.friends (a, b, asked_by) values (x, y, uid) on conflict do nothing;
  return 'sent';
end $$;

-- From the list of people who can be found.
create function public.ask_partner(p_user uuid) returns text
language plpgsql security definer set search_path = '' as $$
begin
  if not exists (select 1 from public.profiles where id = p_user and discoverable)
     and not exists (select 1 from public.friends
       where a = least(public.me(), p_user) and b = greatest(public.me(), p_user)) then
    raise exception 'not found';
  end if;
  return public.request_partner(p_user);
end $$;

-- For people who know each other: exact username, works without being in the search.
create function public.ask_by_name(p_username text) returns text
language plpgsql security definer set search_path = '' as $$
begin
  return public.request_partner(
    (select id from public.profiles where lower(username) = lower(trim(p_username)) limit 1));
end $$;

create function public.answer_partner(p_user uuid, p_yes boolean) returns void
language plpgsql security definer set search_path = '' as $$
declare uid uuid := public.me();
begin
  if p_yes then
    update public.friends set accepted = true
      where a = least(uid, p_user) and b = greatest(uid, p_user) and asked_by = p_user;
  else
    delete from public.friends
      where a = least(uid, p_user) and b = greatest(uid, p_user);
  end if;
end $$;

-- Friends and open requests in one list. state: friends, incoming, sent
create function public.my_partners()
returns table (id uuid, username text, country text, level int, points bigint, week_minutes int, state text)
language sql stable security definer set search_path = '' as $$
  select p.id, p.username, p.country, p.target_level, s.points,
    case when f.accepted then coalesce((select sum(d.seconds) / 60 from public.study_days d
         where d.user_id = p.id and d.day > current_date - 7), 0)::int else 0 end,
    case when f.accepted then 'friends' when f.asked_by = public.me() then 'sent' else 'incoming' end
  from public.friends f
  join public.profiles p on p.id = case when f.a = public.me() then f.b else f.a end
  join public.scores s on s.user_id = p.id and s.category = 'vocabulary'
  where public.me() in (f.a, f.b)
  order by f.accepted, 6 desc, p.username;
$$;

-- ---------- block and report ----------
create function public.block_user(p_user uuid) returns void
language plpgsql security definer set search_path = '' as $$
declare uid uuid := public.me();
begin
  if p_user = uid then raise exception 'not found'; end if;
  insert into public.blocks (user_id, blocked_id) values (uid, p_user) on conflict do nothing;
  delete from public.friends where a = least(uid, p_user) and b = greatest(uid, p_user);
  delete from public.challenges
    where (from_user = uid and to_user = p_user) or (from_user = p_user and to_user = uid);
end $$;

create function public.unblock_user(p_user uuid) returns void
language sql security definer set search_path = '' as $$
  delete from public.blocks where user_id = public.me() and blocked_id = p_user;
$$;

create function public.my_blocks() returns table (id uuid, username text)
language sql stable security definer set search_path = '' as $$
  select p.id, p.username from public.blocks b join public.profiles p on p.id = b.blocked_id
  where b.user_id = public.me() order by b.created_at desc;
$$;

create function public.report_user(p_user uuid, p_reason text) returns void
language plpgsql security definer set search_path = '' as $$
declare uid uuid := public.me();
begin
  insert into public.reports (reporter_id, reported_id, username, reason)
    select uid, p.id, p.username, p_reason from public.profiles p where p.id = p_user and p.id <> uid
    on conflict (reporter_id, reported_id) do nothing;
  if (select count(distinct reporter_id) from public.reports
      where reported_id = p_user and created_at > now() - interval '30 days') >= 5 then
    update public.profiles set hidden = true where id = p_user;
  end if;
  perform public.block_user(p_user);
end $$;

-- ---------- challenges: ten words, both answer the same ones ----------
create function public.send_challenge(p_user uuid, p_game text, p_words text[], p_correct int, p_ms int)
returns uuid language plpgsql security definer set search_path = '' as $$
declare uid uuid := public.me(); cid uuid;
begin
  if not public.are_friends(uid, p_user) then raise exception 'not friends'; end if;
  if (select count(distinct w) from unnest(p_words) w) <> 10
     or exists (select 1 from unnest(p_words) w where not exists
          (select 1 from public.content_packs c where c.name = 'word_ids' and c.data ? w)) then
    raise exception 'bad words';
  end if;
  perform 1 from public.profiles where id = uid for update;
  if (select count(*) from public.challenges
      where from_user = uid and created_at > now() - interval '1 day') >= 50 then
    raise exception 'too many challenges';
  end if;
  insert into public.challenges (from_user, to_user, game, words, from_correct, from_ms)
    values (uid, p_user, p_game, p_words, p_correct, p_ms) returning id into cid;
  return cid;
end $$;

-- The sender's score stays secret until the other one has played.
-- An unanswered challenge disappears after 7 days.
create function public.my_challenges()
returns table (id uuid, other_id uuid, username text, country text, game text, words text[],
               mine boolean, my_correct int, my_ms int, their_correct int, their_ms int, played boolean)
language sql stable security definer set search_path = '' as $$
  select c.id, p.id, p.username, p.country, c.game, c.words, c.from_user = public.me(),
    case when c.from_user = public.me() then c.from_correct else c.to_correct end,
    case when c.from_user = public.me() then c.from_ms else c.to_ms end,
    case when c.played_at is null then null when c.from_user = public.me() then c.to_correct else c.from_correct end,
    case when c.played_at is null then null when c.from_user = public.me() then c.to_ms else c.from_ms end,
    c.played_at is not null
  from public.challenges c
  join public.profiles p on p.id = case when c.from_user = public.me() then c.to_user else c.from_user end
  where public.me() in (c.from_user, c.to_user)
    and (c.played_at is not null or c.created_at > now() - interval '7 days')
  order by coalesce(c.played_at, c.created_at) desc
  limit 50;
$$;

create function public.play_challenge(p_id uuid, p_correct int, p_ms int)
returns table (their_correct int, their_ms int)
language plpgsql security definer set search_path = '' as $$
declare uid uuid := public.me();
begin
  if p_correct is null or p_ms is null then raise exception 'bad result'; end if;
  return query
    update public.challenges c set to_correct = p_correct, to_ms = p_ms, played_at = now()
    where c.id = p_id and c.to_user = uid and c.played_at is null
    returning c.from_correct, c.from_ms;
  if not found then raise exception 'not found'; end if;
end $$;

revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function
  public.submit_result(text, text, int, int), public.review_words(jsonb), public.heartbeat(),
  public.leaderboard(text, boolean, int), public.my_ranks(), public.delete_account(),
  public.find_partners(int, boolean), public.ask_partner(uuid), public.ask_by_name(text),
  public.answer_partner(uuid, boolean), public.my_partners(), public.block_user(uuid),
  public.unblock_user(uuid), public.my_blocks(), public.report_user(uuid, text),
  public.send_challenge(uuid, text, text[], int, int), public.my_challenges(),
  public.play_challenge(uuid, int, int)
  to authenticated;
