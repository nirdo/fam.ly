-- A shared member color makes people easier to distinguish in the car calendar.
alter table public.profile
  add column member_color text not null default 'sun'
  check (member_color in ('tomato', 'sun', 'mint', 'lilac', 'sky'));

-- Give existing profiles a stable color based on their user id.
update public.profile
   set member_color = (array['tomato', 'sun', 'mint', 'lilac', 'sky'])[
     mod(mod(hashtextextended(user_id::text, 0)::numeric, 5) + 5, 5)::int + 1
   ];

-- New profiles receive a stable palette color too.
create or replace function app.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.profile (user_id, display_name, member_color)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'display_name', ''),
    (array['tomato', 'sun', 'mint', 'lilac', 'sky'])[
      mod(mod(hashtextextended(new.id::text, 0)::numeric, 5) + 5, 5)::int + 1
    ]
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

create function public.rpc_update_member_color(p_member_color text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if app.current_user_id() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_member_color is null or p_member_color not in ('tomato', 'sun', 'mint', 'lilac', 'sky') then
    raise exception 'invalid_member_color' using errcode = '22023';
  end if;
  update public.profile
     set member_color = p_member_color
   where user_id = app.current_user_id();
  if not found then
    raise exception 'not_found' using errcode = 'P0002';
  end if;
end;
$$;

revoke execute on function public.rpc_update_member_color(text) from public, anon;
grant execute on function public.rpc_update_member_color(text) to authenticated;
