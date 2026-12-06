-- Replace the red member swatch with pink and add a patterned leopard option.
alter table public.profile drop constraint if exists profile_member_color_check;

update public.profile set member_color = 'pink' where member_color = 'tomato';

alter table public.profile
  add constraint profile_member_color_palette_check
  check (member_color in ('pink', 'sun', 'mint', 'lilac', 'sky', 'leopard'));

-- New profiles continue to receive a stable color from the updated palette.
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
    (array['pink', 'sun', 'mint', 'lilac', 'sky', 'leopard'])[
      mod(mod(hashtextextended(new.id::text, 0)::numeric, 6) + 6, 6)::int + 1
    ]
  )
  on conflict (user_id) do nothing;
  return new;
end;
$$;

create or replace function public.rpc_update_member_color(p_member_color text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if app.current_user_id() is null then
    raise exception 'not_authenticated' using errcode = '28000';
  end if;
  if p_member_color is null or p_member_color not in ('pink', 'sun', 'mint', 'lilac', 'sky', 'leopard') then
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
