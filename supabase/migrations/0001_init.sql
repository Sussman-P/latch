create table public.profiles (
  id uuid primary key references auth.users on delete cascade,
  email text,
  created_at timestamptz not null default now()
);

create table public.tags (
  id uuid primary key default gen_random_uuid(),
  token_hash text not null unique,
  status text not null default 'unclaimed' check (status in ('unclaimed','claimed','disabled')),
  owner_id uuid references auth.users on delete set null,
  claimed_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.orders (
  id uuid primary key default gen_random_uuid(),
  stripe_session_id text not null unique,
  stripe_payment_intent text,
  email text,
  amount_total integer,
  currency text,
  shipping jsonb,
  status text not null default 'paid' check (status in ('paid','shipped','refunded')),
  created_at timestamptz not null default now()
);

-- A profile row for every new sign up
create function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, email) values (new.id, new.email);
  return new;
end $$;

create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Deleting an account frees its tag so it can be claimed again
create function public.release_tag() returns trigger
language plpgsql set search_path = '' as $$
begin
  if new.owner_id is null and new.status = 'claimed' then
    new.status := 'unclaimed';
    new.claimed_at := null;
  end if;
  return new;
end $$;

create trigger on_tag_release before update on public.tags
  for each row execute function public.release_tag();

-- The paywall: the only way a user can get a tag
create function public.claim_tag(p_token text) returns text
language plpgsql security definer set search_path = '' as $$
declare
  v_user uuid := auth.uid();
  v_hash text := encode(sha256(convert_to(p_token, 'UTF8')), 'hex');
  v_tag public.tags;
begin
  if v_user is null then
    raise exception 'not signed in';
  end if;

  update public.tags set owner_id = v_user, status = 'claimed', claimed_at = now()
    where token_hash = v_hash and status = 'unclaimed';
  if found then return 'claimed'; end if;

  select * into v_tag from public.tags where token_hash = v_hash;
  if not found then return 'unknown'; end if;
  if v_tag.status = 'disabled' then return 'disabled'; end if;
  if v_tag.owner_id = v_user then return 'claimed'; end if;
  return 'taken';
end $$;

alter table public.profiles enable row level security;
alter table public.tags enable row level security;
alter table public.orders enable row level security;

create policy "read own profile" on public.profiles for select to authenticated
  using (id = auth.uid());
create policy "read own tags" on public.tags for select to authenticated
  using (owner_id = auth.uid() and status = 'claimed');
-- orders has no policy: only the server can touch it

revoke all on public.profiles, public.tags, public.orders from anon, authenticated;
grant select on public.profiles, public.tags to authenticated;
grant all on public.profiles, public.tags, public.orders to service_role;

revoke execute on function public.claim_tag(text) from public, anon;
grant execute on function public.claim_tag(text) to authenticated;
