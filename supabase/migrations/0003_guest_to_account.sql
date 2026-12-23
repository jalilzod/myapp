-- A guest who signs in keeps everything. Run once, after 0002_partners.sql.
-- The phone asks for a one-time token while still a guest, signs in with Google,
-- Apple or an email code, and then hands the token in as the new user.

create table public.guest_claims (
  token      uuid primary key default gen_random_uuid(),
  guest_id   uuid not null unique references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);
create table public.guest_merges (      -- at most 3 per account, so points cannot be farmed with guests
  user_id    uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);
create index guest_merges_user on public.guest_merges (user_id);
alter table public.guest_claims enable row level security;
alter table public.guest_merges enable row level security;
revoke all on public.guest_claims, public.guest_merges from anon, authenticated;

create function public.guest_token() returns uuid
language plpgsql security definer set search_path = '' as $$
declare uid uuid := auth.uid(); t uuid;
begin
  if not exists (select 1 from auth.users where id = uid and is_anonymous) then
    raise exception 'not a guest';
  end if;
  insert into public.guest_claims (guest_id) values (uid)
    on conflict (guest_id) do update set token = gen_random_uuid(), created_at = now()
    returning token into t;
  return t;
end $$;

create function public.claim_guest(p_token uuid) returns boolean
language plpgsql security definer set search_path = '' as $$
declare uid uuid := auth.uid(); g uuid;
begin
  if not exists (select 1 from auth.users where id = uid and not coalesce(is_anonymous, false)) then
    raise exception 'account needed';
  end if;
  perform 1 from public.profiles where id = uid for update;
  delete from public.guest_claims
    where token = p_token and created_at > now() - interval '1 day' returning guest_id into g;
  if g is null then return false; end if;
  if (select count(*) from public.guest_merges where user_id = uid) >= 3 then return false; end if;
  insert into public.guest_merges (user_id) values (uid);

  insert into public.word_progress as w (user_id, word_id, box, due_at, seen, missed)
    select uid, word_id, box, due_at, seen, missed from public.word_progress where user_id = g
    on conflict (user_id, word_id) do update set
      due_at = case when excluded.box > w.box then excluded.due_at else w.due_at end,
      box    = greatest(w.box, excluded.box),
      seen   = w.seen + excluded.seen, missed = w.missed + excluded.missed;
  insert into public.study_days as d (user_id, day, seconds)
    select uid, day, seconds from public.study_days where user_id = g
    on conflict (user_id, day) do update set seconds = d.seconds + excluded.seconds;
  update public.results set user_id = uid where user_id = g;
  update public.scores s set points = s.points + o.points
    from public.scores o where o.user_id = g and s.user_id = uid and s.category = o.category;
  delete from auth.users where id = g and is_anonymous;
  return true;
end $$;

revoke execute on function public.guest_token(), public.claim_guest(uuid) from public, anon, authenticated;
grant  execute on function public.guest_token(), public.claim_guest(uuid) to authenticated;
