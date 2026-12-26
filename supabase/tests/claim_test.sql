\set ON_ERROR_STOP on
insert into auth.users values
  ('00000000-0000-0000-0000-00000000000a','a@test.dev'),
  ('00000000-0000-0000-0000-00000000000b','b@test.dev');
insert into public.tags (token_hash) values (encode(sha256('good'::bytea),'hex'));
do $$ begin assert (select count(*) from public.profiles) = 2, 'profiles'; end $$;

set role authenticated;
set test.uid = '00000000-0000-0000-0000-00000000000a';
do $$ begin
  assert public.claim_tag('nope') = 'unknown';
  assert public.claim_tag('good') = 'claimed';
  assert public.claim_tag('good') = 'claimed';
  assert (select count(*) from public.tags) = 1;
end $$;
do $$ begin
  update public.tags set status = 'unclaimed';
  raise exception 'client could update tags';
exception when insufficient_privilege then null; end $$;
do $$ begin
  perform * from public.orders;
  raise exception 'client could read orders';
exception when insufficient_privilege then null; end $$;

set test.uid = '00000000-0000-0000-0000-00000000000b';
do $$ begin
  assert public.claim_tag('good') = 'taken';
  assert (select count(*) from public.tags) = 0;
end $$;

set role anon;
do $$ begin
  perform public.claim_tag('good');
  raise exception 'anon could claim';
exception when insufficient_privilege then null; end $$;

reset role;
delete from auth.users where id = '00000000-0000-0000-0000-00000000000a';
do $$ begin assert (select status from public.tags) = 'unclaimed', 'release'; end $$;
\echo ALL DATABASE TESTS PASSED
