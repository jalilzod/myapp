\set ON_ERROR_STOP on
\timing off
\set ali '00000000-0000-0000-0000-0000000000a1'
\set bek '00000000-0000-0000-0000-0000000000b2'
\set cem '00000000-0000-0000-0000-0000000000c3'
reset role;
update public.content_packs set data='["一","二","三","四","五","六","七","八","九","十"]' where name='word_ids';
insert into auth.users(id) values (:'ali'),(:'bek'),(:'cem');
update public.profiles set username='ali', country='TJ', target_level=2 where id=:'ali';
update public.profiles set username='bek', country='TJ', target_level=2 where id=:'bek';
update public.profiles set username='cem', country='TR', target_level=4 where id=:'cem';
set role authenticated;
set app.uid = :'bek'; update public.profiles set discoverable=true where id=auth.uid();
set app.uid = :'ali';
select t.ok((select count(*)=0 from public.find_partners()), 'searching needs being findable yourself');
update public.profiles set discoverable=true where id=auth.uid();
select t.ok((select array_agg(username)=array['bek'] from public.find_partners(2)), 'finds the same level, only people who agreed');
select t.ok((select count(*)=0 from public.find_partners(4)), 'level filter works');
select t.fails($$update public.profiles set hidden=false$$, 'app cannot change the hidden mark');
select t.fails($$select * from public.friends$$, 'friend table is closed');
select t.fails($$select * from public.reports$$, 'reports are closed');
select t.fails($$select public.request_partner('00000000-0000-0000-0000-0000000000c3')$$, 'inner function is closed');
select t.fails($$select public.ask_partner('00000000-0000-0000-0000-0000000000c3')$$, 'cannot ask someone who is not findable');
select t.ok(public.ask_partner(:'bek')='sent', 'request sent');
select t.ok(public.ask_partner(:'bek')='sent', 'asking twice changes nothing');
select t.fails($$select public.send_challenge('00000000-0000-0000-0000-0000000000b2','meaning',array['一','二','三','四','五','六','七','八','九','十'],8,30000)$$, 'no challenge before being friends');
select public.answer_partner(:'bek', true);
select t.ok((select state='sent' from public.my_partners()), 'cannot accept my own request');
set app.uid = :'bek';
select t.ok((select state='incoming' and username='ali' from public.my_partners()), 'request arrives');
select public.answer_partner(:'ali', true);
select t.ok((select state='friends' from public.my_partners()), 'request accepted');
set app.uid = :'ali';
select t.ok((select count(*)=0 from public.find_partners()), 'friends are not shown in search');
select t.fails($$select public.send_challenge('00000000-0000-0000-0000-0000000000b2','meaning',array['一','一','三','四','五','六','七','八','九','十'],8,30000)$$, 'repeated words refused');
select t.fails($$select public.send_challenge('00000000-0000-0000-0000-0000000000b2','meaning',array['一','xx','三','四','五','六','七','八','九','十'],8,30000)$$, 'invented words refused');
select t.fails($$select public.send_challenge('00000000-0000-0000-0000-0000000000b2','meaning',array['一','二','三','四','五','六','七','八','九','十'],11,30000)$$, 'impossible score refused');
select t.ok(public.send_challenge(:'bek','meaning',array['一','二','三','四','五','六','七','八','九','十'],8,30000) is not null, 'challenge sent');
select t.ok((select mine and not played and my_correct=8 and their_correct is null from public.my_challenges()), 'sender sees own score');
select t.fails($$select * from public.play_challenge((select id from public.my_challenges()),10,9000)$$, 'sender cannot play for the friend');
set app.uid = :'cem';
select t.ok((select count(*)=0 from public.my_challenges()), 'others do not see the challenge');
set app.uid = :'bek';
select t.ok((select not mine and not played and their_correct is null and cardinality(words)=10 from public.my_challenges()), 'score to beat stays secret');
select t.ok((select their_correct=8 from public.play_challenge((select id from public.my_challenges()),9,41000)), 'friend plays, scores are shown');
select t.fails($$select * from public.play_challenge((select id from public.my_challenges()),10,9000)$$, 'cannot play twice');
set app.uid = :'cem';
select t.ok(public.ask_by_name(' ALI ')='sent', 'exact username works');
select t.fails($$select public.ask_by_name('nobody_here')$$, 'unknown name');
select t.fails($$select public.ask_by_name('cem')$$, 'cannot add myself');
set app.uid = :'ali'; select public.block_user(:'cem');
select t.ok((select count(*)=1 from public.my_partners()), 'block removes the request');
select t.ok((select username='cem' from public.my_blocks()), 'block list');
set app.uid = :'cem';
select t.fails($$select public.ask_by_name('ali')$$, 'blocked person gets "not found"');
set app.uid = :'ali'; select public.unblock_user(:'cem');
select t.ok((select count(*)=0 from public.my_blocks()), 'unblock works');
select public.block_user(:'bek');
select t.ok((select count(*)=0 from public.my_partners()) and (select count(*)=0 from public.my_challenges()), 'block removes friend and challenges');
reset role;
do $$ declare u uuid; begin
  for u in select id from public.profiles where username like 'learner_%' limit 5 loop
    perform set_config('app.uid', u::text, false); perform public.report_user('00000000-0000-0000-0000-0000000000b2','name');
    perform public.report_user('00000000-0000-0000-0000-0000000000b2','name');
  end loop; end $$;
select t.ok((select hidden from public.profiles where username='bek'), 'five reports hide a user');
select t.ok((select count(*)=5 from public.reports), 'one report per person');
set role authenticated; set app.uid = :'cem'; update public.profiles set discoverable=true where id=auth.uid();
select t.ok((select count(*)=0 from public.find_partners(2) where username='bek'), 'hidden user is not found');
select t.fails($$select public.ask_by_name('bek')$$, 'hidden user cannot be asked');
reset role; insert into auth.users(id) select ('10000000-0000-0000-0000-0000000000'||lpad(i::text,2,'0'))::uuid from generate_series(1,25) i;
update public.profiles set username='p'||right(id::text,4) where id::text like '10000000%';
set role authenticated;
select t.fails($q$do $x$ begin for i in 1..25 loop perform public.ask_by_name('p00'||lpad(i::text,2,'0')); end loop; end $x$$q$, 'request spam is limited');
reset role; insert into auth.users(id,is_anonymous) values ('20000000-0000-0000-0000-000000000001',true); set role authenticated; set app.uid='20000000-0000-0000-0000-000000000001';
select t.fails($$select * from public.my_partners()$$, 'guests cannot take part');
set role anon; set app.uid='';
select t.fails($$select * from public.find_partners()$$, 'signed-out visitors cannot search');
reset role; update public.profiles set discoverable=true; analyze; set app.uid = :'cem';
\timing on
select count(*) from public.find_partners(1); select count(*) from public.my_partners();
