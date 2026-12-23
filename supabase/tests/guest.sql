\set ON_ERROR_STOP on
\timing off
\set g '30000000-0000-0000-0000-0000000d0001'
\set u '30000000-0000-0000-0000-0000000d0002'
reset role;
insert into auth.users(id,is_anonymous) values (:'g',true),(:'u',false);
set role authenticated; set app.uid=:'g';
select public.review_words('[{"id":"一","ok":true},{"id":"二","ok":true}]'); select public.submit_result('unit','greet:0',10,10);
select public.guest_token() as tok \gset
select t.fails($$select * from public.guest_claims$$, 'tokens cannot be read');
select t.fails(format('select public.claim_guest(%L)', :'tok'), 'a guest cannot claim');
set app.uid=:'u';
select t.fails($$select public.guest_token()$$, 'an account gets no guest token');
select public.review_words('[{"id":"二","ok":true},{"id":"三","ok":true}]');
select t.ok(public.claim_guest(gen_random_uuid())=false, 'wrong token does nothing');
select t.ok(public.claim_guest(:'tok'), 'guest progress is taken over');
select t.ok((select points=6+6+25 from public.scores where category='vocabulary'), 'points are added once');
select t.ok((select count(*)=3 from public.word_progress), 'words are joined without doubles');
select t.ok((select count(*)=1 from public.results where ref_id='greet:0'), 'finished lessons come along');
select t.ok(public.claim_guest(:'tok')=false, 'a token works once');
reset role;
select t.ok((select count(*)=0 from auth.users where id=:'g'), 'the empty guest is deleted');
insert into public.guest_merges(user_id) select :'u' from generate_series(1,2);
insert into auth.users(id,is_anonymous) values (:'g',true); set role authenticated; set app.uid=:'g'; select public.guest_token() as tok \gset
set app.uid=:'u'; select t.ok(public.claim_guest(:'tok')=false, 'at most 3 guests per account');
