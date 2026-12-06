-- Member calendar colors are shared within a family and restricted to the palette.
begin;
select plan(6);

\ir _fixtures.psql

select pg_temp.login_as('00000000-0000-0000-0000-0000000000a1');
select lives_ok($$ select public.rpc_update_member_color('pink') $$, 'a member can choose pink');
select is((select member_color from public.profile where user_id = '00000000-0000-0000-0000-0000000000a1'),
  'pink', 'pink is saved on the member profile');
select lives_ok($$ select public.rpc_update_member_color('leopard') $$, 'a member can choose the leopard style');
select is((select member_color from public.profile where user_id = '00000000-0000-0000-0000-0000000000a1'),
  'leopard', 'the leopard style is saved on the member profile');
select throws_ok($$ select public.rpc_update_member_color('not-a-color') $$,
  '22023', 'invalid_member_color', 'colors outside the palette are rejected');

select pg_temp.login_as('00000000-0000-0000-0000-0000000000a2');
select is((select member_color from public.profile where user_id = '00000000-0000-0000-0000-0000000000a1'),
  'leopard', 'other family members can see the selected color');

select * from finish();
rollback;
