-- Hanora database. Run once in Supabase: SQL Editor > New query > paste > Run.
-- Rule used everywhere: the app never writes scores. It reports what happened,
-- and the functions below decide the points. That keeps the rankings fair.

-- ---------- content (updatable without a new app release) ----------
create table public.content_packs (
  name       text primary key,              -- words, sentences, grammar, china, ui
  version    int  not null default 1,       -- raise it to push an update to every phone
  data       jsonb not null,
  updated_at timestamptz not null default now()
);

-- ---------- users ----------
create table public.profiles (
  id           uuid primary key references auth.users(id) on delete cascade,
  username     text not null unique check (username ~ '^[A-Za-z0-9_]{3,20}$'),
  country      text not null default 'XX' check (country ~ '^[A-Z]{2}$'),
  lang         text not null default 'en',
  target_level int  not null default 1 check (target_level between 1 and 9),
  created_at   timestamptz not null default now()
);

create table public.scores (
  user_id  uuid not null references public.profiles(id) on delete cascade,
  category text not null check (category in ('games','vocabulary','grammar','tests','hours')),
  points   bigint not null default 0,        -- for 'hours' this is seconds studied
  country  text not null default 'XX',
  primary key (user_id, category)
);
create index scores_global  on public.scores (category, points desc);
create index scores_country on public.scores (category, country, points desc);

-- ---------- learning progress ----------
create table public.word_progress (
  user_id uuid not null references public.profiles(id) on delete cascade,
  word_id text not null check (length(word_id) <= 40),
  box     int  not null default 0 check (box between 0 and 6),
  due_at  timestamptz not null default now(),
  seen    int not null default 0,
  missed  int not null default 0,
  primary key (user_id, word_id)
);

create table public.results (
  id         bigint generated always as identity primary key,
  user_id    uuid not null references public.profiles(id) on delete cascade,
  kind       text not null check (kind in ('unit','game','grammar','test')),
  ref_id     text not null check (length(ref_id) <= 60),
  correct    int not null,
  total      int not null,
  points     int not null,
  created_at timestamptz not null default now()
);
create index results_user on public.results (user_id, created_at desc);

create table public.study_days (
  user_id uuid not null references public.profiles(id) on delete cascade,
  day     date not null,
  seconds int  not null default 0,
  primary key (user_id, day)
);

create table public.study_clock (
  user_id   uuid primary key references public.profiles(id) on delete cascade,
  last_beat timestamptz not null
);

-- ---------- new account: profile + a zero score in every ranking ----------
create function public.on_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, username)
  values (new.id, 'learner_' || right(new.id::text, 12));
  insert into public.scores (user_id, category)
  select new.id, c from unnest(array['games','vocabulary','grammar','tests','hours']) c;
  return new;
end $$;
create trigger hanora_new_user after insert on auth.users
  for each row execute function public.on_new_user();

create function public.on_country_change() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  update public.scores set country = new.country where user_id = new.id;
  return new;
end $$;
create trigger hanora_country after update of country on public.profiles
  for each row when (old.country is distinct from new.country)
  execute function public.on_country_change();

-- ---------- security: everyone sees only their own rows ----------
alter table public.content_packs enable row level security;
alter table public.profiles      enable row level security;
alter table public.scores        enable row level security;
alter table public.word_progress enable row level security;
alter table public.results       enable row level security;
alter table public.study_days    enable row level security;
alter table public.study_clock   enable row level security;

create policy "content is public" on public.content_packs for select using (true);
create policy "own profile read"  on public.profiles for select using (id = (select auth.uid()));
create policy "own profile edit"  on public.profiles for update
  using (id = (select auth.uid())) with check (id = (select auth.uid()));
create policy "own scores"   on public.scores        for select using (user_id = (select auth.uid()));
create policy "own words"    on public.word_progress for select using (user_id = (select auth.uid()));
create policy "own results"  on public.results       for select using (user_id = (select auth.uid()));
create policy "own days"     on public.study_days    for select using (user_id = (select auth.uid()));

revoke all on all tables in schema public from anon, authenticated;
grant select on public.content_packs to anon, authenticated;
grant select on public.profiles, public.scores, public.word_progress,
                public.results, public.study_days to authenticated;
grant update (username, country, lang, target_level) on public.profiles to authenticated;

-- ---------- functions the app calls ----------
create function public.add_points(p_user uuid, p_category text, p_points int) returns void
language sql security definer set search_path = '' as $$
  update public.scores set points = points + p_points
  where user_id = p_user and category = p_category;
$$;

-- A finished lesson, game, grammar quiz or test.
create function public.submit_result(p_kind text, p_ref text, p_correct int, p_total int)
returns int language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := auth.uid();
  cat text := case p_kind when 'unit' then 'vocabulary' when 'game' then 'games'
                          when 'grammar' then 'grammar' when 'test' then 'tests' end;
  pts int; today int;
begin
  if uid is null then raise exception 'not signed in'; end if;
  if cat is null then raise exception 'unknown kind'; end if;
  if p_correct is null or p_total is null
     or p_total not between 1 and 60 or p_correct not between 0 and p_total then
    raise exception 'bad result';
  end if;
  -- one at a time per user, so parallel calls cannot slip past the limits
  perform 1 from public.profiles where id = uid for update;
  if (select count(*) from public.results
      where user_id = uid and created_at > now() - interval '10 minutes') >= 30 then
    raise exception 'too many results, slow down';
  end if;
  pts := p_correct * 2 + case when p_correct = p_total then 5 else 0 end;
  -- at most 1000 points per kind per day
  select coalesce(sum(points), 0) into today from public.results
   where user_id = uid and kind = p_kind and created_at > now() - interval '1 day';
  pts := greatest(0, least(pts, 1000 - today));
  insert into public.results (user_id, kind, ref_id, correct, total, points)
  values (uid, p_kind, p_ref, p_correct, p_total, pts);
  perform public.add_points(uid, cat, pts);
  return pts;
end $$;

-- Spaced repetition. A word moves up only when it is due, so repeating it
-- ten times in a minute earns nothing extra. p_items: [{"id":"爱","ok":true}, ...]
create function public.review_words(p_items jsonb) returns int
language plpgsql security definer set search_path = '' as $$
declare
  uid uuid := auth.uid();
  steps interval[] := array['10 minutes','1 day','3 days','7 days','16 days','35 days','90 days']::interval[];
  it jsonb; w public.word_progress; earned int := 0; nb int;
begin
  if uid is null then raise exception 'not signed in'; end if;
  if jsonb_typeof(p_items) <> 'array' or jsonb_array_length(p_items) > 100 then
    raise exception 'bad items';
  end if;
  perform 1 from public.profiles where id = uid for update;
  for it in select * from jsonb_array_elements(p_items) loop
    -- only real words count
    continue when not exists (select 1 from public.content_packs c
      where c.name = 'word_ids' and c.data ? (it->>'id'));
    insert into public.word_progress (user_id, word_id) values (uid, it->>'id')
      on conflict do nothing;
    select * into w from public.word_progress
      where user_id = uid and word_id = it->>'id';
    if (it->>'ok')::boolean then
      if w.due_at <= now() then
        nb := least(w.box + 1, 6);
        earned := earned + 3;
        update public.word_progress set box = nb, due_at = now() + steps[nb + 1], seen = seen + 1
          where user_id = uid and word_id = w.word_id;
      end if;
    else
      update public.word_progress
        set box = greatest(w.box - 2, 0), due_at = now() + steps[1], seen = seen + 1, missed = missed + 1
        where user_id = uid and word_id = w.word_id;
    end if;
  end loop;
  perform public.add_points(uid, 'vocabulary', earned);
  return earned;
end $$;

-- The app calls this every 30 seconds while someone is really studying.
-- Time comes from the server clock, so it cannot be faked by the phone.
create function public.heartbeat() returns int
language plpgsql security definer set search_path = '' as $$
declare uid uuid := auth.uid(); prev timestamptz; add_s int := 0;
begin
  if uid is null then raise exception 'not signed in'; end if;
  perform 1 from public.profiles where id = uid for update;
  select last_beat into prev from public.study_clock where user_id = uid;
  if prev is not null and clock_timestamp() - prev <= interval '75 seconds' then
    add_s := floor(extract(epoch from clock_timestamp() - prev));
  end if;
  if prev is not null and add_s = 0 and clock_timestamp() - prev < interval '1 second' then
    return 0;
  end if;
  insert into public.study_clock values (uid, clock_timestamp())
    on conflict (user_id) do update set last_beat = excluded.last_beat;
  if add_s > 0 then
    insert into public.study_days (user_id, day, seconds) values (uid, current_date, add_s)
      on conflict (user_id, day) do update set seconds = public.study_days.seconds + excluded.seconds;
    perform public.add_points(uid, 'hours', add_s);
  end if;
  return add_s;
end $$;

-- Top of a ranking. p_local = true shows only the user's own country.
create function public.leaderboard(p_category text, p_local boolean default false, p_limit int default 50)
returns table (rank bigint, username text, country text, points bigint, is_me boolean)
language sql stable security definer set search_path = '' as $$
  select rank() over (order by s.points desc), p.username, s.country, s.points, s.user_id = auth.uid()
  from public.scores s join public.profiles p on p.id = s.user_id
  where auth.uid() is not null and s.category = p_category
    and (not p_local or s.country = (select country from public.profiles where id = auth.uid()))
  order by s.points desc, p.created_at
  limit least(greatest(p_limit, 1), 100);
$$;

-- My position in all five rankings, both worldwide and in my country.
create function public.my_ranks()
returns table (category text, points bigint, global_rank bigint, global_total bigint,
               country_rank bigint, country_total bigint)
language sql stable security definer set search_path = '' as $$
  select m.category, m.points,
    (select count(*) + 1 from public.scores s where s.category = m.category and s.points > m.points),
    (select count(*)     from public.scores s where s.category = m.category),
    (select count(*) + 1 from public.scores s where s.category = m.category and s.country = m.country and s.points > m.points),
    (select count(*)     from public.scores s where s.category = m.category and s.country = m.country)
  from public.scores m where m.user_id = auth.uid();
$$;

-- App Store and Google Play both require in-app account deletion.
create function public.delete_account() returns void
language plpgsql security definer set search_path = '' as $$
begin
  if auth.uid() is null then raise exception 'not signed in'; end if;
  delete from auth.users where id = auth.uid();
end $$;

revoke execute on all functions in schema public from public, anon, authenticated;
grant execute on function
  public.submit_result(text, text, int, int), public.review_words(jsonb), public.heartbeat(),
  public.leaderboard(text, boolean, int), public.my_ranks(), public.delete_account()
  to authenticated;

-- ---------- photos for the China section ----------
insert into storage.buckets (id, name, public) values ('china', 'china', true)
  on conflict (id) do nothing;
