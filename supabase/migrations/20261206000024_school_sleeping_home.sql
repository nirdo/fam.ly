-- Replace Padel with School in shared departure activity and store tonight's sleeping plan.
alter table public.member_presence
  drop constraint if exists member_presence_activity_check;
update public.member_presence set activity = 'school' where activity = 'padel';
alter table public.member_presence
  add constraint member_presence_activity_check
  check (activity is null or activity in ('drive', 'gym', 'school', 'errand'));
alter table public.member_presence
  add column sleeping_at_home boolean not null default true,
  add column sleeping_for date;

create or replace function app.check_activity(p_activity text)
returns void language plpgsql immutable set search_path = '' as $$
begin
  if p_activity is not null and p_activity not in ('drive', 'gym', 'school', 'errand') then
    raise exception 'invalid_activity' using errcode = '22023';
  end if;
end;
$$;

create or replace function app.activity_label(p_activity text)
returns text language sql immutable set search_path = '' as $$
  select case p_activity when 'drive' then 'Drive' when 'gym' then 'Gym' when 'school' then 'School'
                         when 'errand' then 'Errand' end
$$;

create function public.rpc_set_sleeping_at_home(p_group_id uuid, p_sleeping_at_home boolean)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := app.current_user_id();
  v_today date;
begin
  perform app.assert_member(p_group_id);
  if p_sleeping_at_home is null then
    raise exception 'invalid_state' using errcode = '22023';
  end if;
  select (now() at time zone time_zone)::date into v_today
    from public.family_group where id = p_group_id;
  insert into public.member_presence
    (group_id, user_id, state, sleeping_at_home, sleeping_for)
  values (p_group_id, v_uid, 'home', p_sleeping_at_home, v_today)
  on conflict (group_id, user_id) do update
    set sleeping_at_home = excluded.sleeping_at_home,
        sleeping_for = excluded.sleeping_for;
  return jsonb_build_object('sleeping_at_home', p_sleeping_at_home, 'sleeping_for', v_today);
end;
$$;

revoke execute on function public.rpc_set_sleeping_at_home(uuid, boolean) from public, anon;
grant execute on function public.rpc_set_sleeping_at_home(uuid, boolean) to authenticated;
