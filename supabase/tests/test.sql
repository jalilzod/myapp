\set ON_ERROR_STOP on
create schema t;
create function t.ok(c boolean, msg text) returns text language plpgsql as $$
begin if c is not true then raise exception 'FAILED: %', msg; end if; return 'ok   ' || msg; end $$;
create function t.fails(q text, msg text) returns text language plpgsql as $$
begin begin execute q; exception when others then return 'ok   ' || msg || '  (' || sqlerrm || ')'; end; raise exception 'FAILED: %', msg; end $$;
grant usage on schema t to authenticated, anon;
insert into public.content_packs(name,data) values ('word_ids','["爱","八"]') on conflict (name) do update set data=excluded.data;

-- 12,000 users with scores, then one brand-new user
insert into auth.users(id) select gen_random_uuid() from generate_series(1,12000);
update public.scores set points = 1 + floor(random()*5000);
update public.profiles set country = case when random()<.2 then 'TJ' when random()<.5 then 'RU' else 'KZ' end;
insert into auth.users(id) values ('00000000-0000-0000-0000-000000000001'),('00000000-0000-0000-0000-000000000002');
analyze;
set role authenticated; set app.uid = '00000000-0000-0000-0000-000000000001';
update public.profiles set country='TJ', username='derik' where id = auth.uid();
select t.ok((select count(*)=5 from public.my_ranks()), 'new user is in all 5 rankings');
select t.ok((select global_rank=12001 and global_total=12002 from public.my_ranks() where category='games'), 'new user rank is 12001 of 12002');
select t.ok((select country_rank=country_total and country_total between 2000 and 2900 from public.my_ranks() where category='games'), 'country ranking counts only Tajikistan');
select t.ok(public.submit_result('game','tone',10,10)=25, 'perfect game gives 25 points');
select t.ok((select points=25 from public.scores where category='games'), 'points go to games');
select t.ok((select points=0 from public.scores where category='tests'), 'other rankings unchanged');
select t.fails($$select public.submit_result('game','x',99,10)$$, 'impossible score refused');
select t.fails($$select public.submit_result('game','x',null,10)$$, 'empty score refused');
select t.fails($$update public.scores set points=999999$$, 'app cannot write scores directly');
select t.fails($$select public.add_points(auth.uid(),'games',9999)$$, 'app cannot call add_points');
select t.fails($$insert into public.results(user_id,kind,ref_id,correct,total,points) values(auth.uid(),'game','x',1,1,99)$$, 'app cannot insert results');
select t.fails($q$do $x$ begin for i in 1..40 loop perform public.submit_result('game','x',1,2); end loop; end $x$$q$, 'spam is limited');
select t.ok(public.review_words('[{"id":"爱","ok":true},{"id":"fake","ok":true}]')=3, 'real word earns points, fake word does not');
select t.ok(public.review_words('[{"id":"爱","ok":true}]')=0, 'repeating before due earns nothing');
select t.ok((select box=1 from public.word_progress where word_id='爱'), 'word moved to box 1');
select public.review_words('[{"id":"爱","ok":false}]');
select t.ok((select box=0 and missed=1 from public.word_progress where word_id='爱'), 'missed word moves down');
select t.ok(public.heartbeat()=0, 'first heartbeat adds nothing');
select pg_sleep(2.1);
select t.ok(public.heartbeat()=2, 'second heartbeat adds real seconds');
select t.ok((select points=2 from public.scores where category='hours'), 'study time is ranked');
select t.ok((select count(*)=50 from public.leaderboard('games')), 'leaderboard returns top 50');
select t.ok((select bool_and(country='TJ') from public.leaderboard('games',true)), 'local leaderboard is one country');
select t.ok((select count(*)=1 from public.profiles), 'user sees only own profile');
select t.fails($$update public.profiles set username='a b!'$$, 'bad username refused');
set app.uid='00000000-0000-0000-0000-000000000002';
select t.ok((select count(*)=0 from public.word_progress), 'other user cannot see my words');
select t.fails($$update public.profiles set username='derik'$$, 'taken username refused');
select public.delete_account();
reset role; select t.ok((select count(*)=0 from public.scores where user_id='00000000-0000-0000-0000-000000000002'), 'deleting the account removes the data');
set role anon; set app.uid='';
select t.fails($$select * from public.leaderboard('games')$$, 'signed-out visitors cannot read rankings');
select t.ok((select count(*)=1 from public.content_packs), 'content is public');
reset role; set app.uid='00000000-0000-0000-0000-000000000001';
\timing on
select count(*) from public.my_ranks(); select count(*) from public.leaderboard('games',false,50);
