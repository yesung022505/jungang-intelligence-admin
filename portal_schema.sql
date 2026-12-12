-- ============================================================
-- 중앙정보부 통합 인증 시스템 데이터베이스 설정
-- 사용법: Supabase 대시보드 > SQL Editor > New query 에
--         이 파일 전체를 붙여넣고 Run 을 누르세요. (여러 번 실행해도 안전합니다)
-- 기존 테이블과 겹치지 않도록 모든 이름이 portal_ 로 시작합니다.
-- ============================================================

-- 1) 테이블 -----------------------------------------------------
create table if not exists public.portal_profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  discord_id text,
  discord_username text,
  display_name text,
  avatar_url text,
  status text not null default 'draft'
    check (status in ('draft', 'pending', 'approved', 'rejected', 'suspended')),
  role text not null default 'member'
    check (role in ('member', 'officer', 'admin')),
  real_name text,
  department text,
  reason text,
  reject_reason text,
  applied_at timestamptz,
  reviewed_by uuid references auth.users(id) on delete set null,
  reviewed_at timestamptz,
  last_login_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists portal_profiles_status_idx on public.portal_profiles (status);
create index if not exists portal_profiles_discord_id_idx on public.portal_profiles (discord_id);

create table if not exists public.portal_audit_logs (
  id bigint generated always as identity primary key,
  actor_id uuid,
  actor_name text,
  action text not null,
  target_id uuid,
  target_name text,
  detail jsonb not null default '{}'::jsonb,
  created_at timestamptz not null default now()
);

create index if not exists portal_audit_logs_created_idx on public.portal_audit_logs (created_at desc);

-- 2) 행 단위 보안(RLS): 브라우저에서 직접 수정은 모두 막고, 읽기만 제한적으로 허용 ----
alter table public.portal_profiles enable row level security;
alter table public.portal_audit_logs enable row level security;

revoke all on public.portal_profiles from anon;
revoke all on public.portal_audit_logs from anon;
revoke insert, update, delete on public.portal_profiles from authenticated;
revoke insert, update, delete on public.portal_audit_logs from authenticated;

create or replace function public.portal_is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.portal_profiles
    where id = auth.uid() and role = 'admin' and status = 'approved'
  );
$$;

drop policy if exists "portal_profiles_select_own" on public.portal_profiles;
create policy "portal_profiles_select_own" on public.portal_profiles
  for select to authenticated
  using (id = (select auth.uid()));

drop policy if exists "portal_profiles_select_admin" on public.portal_profiles;
create policy "portal_profiles_select_admin" on public.portal_profiles
  for select to authenticated
  using (public.portal_is_admin());

drop policy if exists "portal_audit_select_admin" on public.portal_audit_logs;
create policy "portal_audit_select_admin" on public.portal_audit_logs
  for select to authenticated
  using (public.portal_is_admin());

-- 3) 새 Discord 계정이 생기면 프로필 자동 생성 ---------------------------
create or replace function public.portal_handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  meta jsonb := coalesce(new.raw_user_meta_data, '{}'::jsonb);
begin
  insert into public.portal_profiles (id, discord_id, discord_username, display_name, avatar_url)
  values (
    new.id,
    coalesce(meta->>'provider_id', meta->>'sub'),
    coalesce(meta->>'name', meta->>'user_name', meta->>'full_name'),
    coalesce(meta->'custom_claims'->>'global_name', meta->>'full_name', meta->>'name'),
    meta->>'avatar_url'
  )
  on conflict (id) do nothing;
  return new;
exception when others then
  -- 프로필 생성에 실패해도 로그인 자체는 막지 않습니다. (첫 접속 때 다시 생성됨)
  raise warning 'portal_handle_new_user failed: %', sqlerrm;
  return new;
end;
$$;

drop trigger if exists portal_on_auth_user_created on auth.users;
create trigger portal_on_auth_user_created
  after insert on auth.users
  for each row execute function public.portal_handle_new_user();

-- 이미 만들어진 계정에도 프로필 생성
insert into public.portal_profiles (id, discord_id, discord_username, display_name, avatar_url)
select
  u.id,
  coalesce(u.raw_user_meta_data->>'provider_id', u.raw_user_meta_data->>'sub'),
  coalesce(u.raw_user_meta_data->>'name', u.raw_user_meta_data->>'user_name', u.raw_user_meta_data->>'full_name'),
  coalesce(u.raw_user_meta_data->'custom_claims'->>'global_name', u.raw_user_meta_data->>'full_name', u.raw_user_meta_data->>'name'),
  u.raw_user_meta_data->>'avatar_url'
from auth.users u
on conflict (id) do nothing;

-- 4) 서버 함수 (모든 권한 판단은 여기서 서버 쪽으로만 처리) -----------------
create or replace function public.portal_ensure_profile()
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  meta jsonb;
begin
  if auth.uid() is null then return; end if;
  select coalesce(raw_user_meta_data, '{}'::jsonb) into meta from auth.users where id = auth.uid();
  if meta is null then return; end if;
  insert into public.portal_profiles (id, discord_id, discord_username, display_name, avatar_url)
  values (
    auth.uid(),
    coalesce(meta->>'provider_id', meta->>'sub'),
    coalesce(meta->>'name', meta->>'user_name', meta->>'full_name'),
    coalesce(meta->'custom_claims'->>'global_name', meta->>'full_name', meta->>'name'),
    meta->>'avatar_url'
  )
  on conflict (id) do nothing;
end;
$$;

create or replace function public.portal_log_event(p_action text)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  me_name text;
begin
  if auth.uid() is null then return; end if;
  if p_action not in ('login', 'logout') then raise exception 'invalid action'; end if;

  select coalesce(real_name, display_name, discord_username) into me_name
  from public.portal_profiles where id = auth.uid();

  if p_action = 'login' then
    update public.portal_profiles set last_login_at = now() where id = auth.uid();
  end if;

  insert into public.portal_audit_logs (actor_id, actor_name, action, target_id, target_name)
  values (auth.uid(), me_name, p_action, auth.uid(), me_name);
end;
$$;

create or replace function public.portal_submit_application(
  p_real_name text, p_department text, p_reason text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  me public.portal_profiles%rowtype;
  me_name text;
begin
  if auth.uid() is null then raise exception 'not authenticated'; end if;
  if char_length(trim(coalesce(p_real_name, ''))) not between 2 and 30 then raise exception 'invalid name'; end if;
  if char_length(trim(coalesce(p_reason, ''))) not between 10 and 500 then raise exception 'invalid reason'; end if;

  select * into me from public.portal_profiles where id = auth.uid() for update;
  if not found then raise exception 'profile not found'; end if;
  if me.status not in ('draft', 'rejected') then
    raise exception 'application not allowed in status %', me.status;
  end if;

  update public.portal_profiles
  set status = 'pending',
      real_name = trim(p_real_name),
      department = nullif(trim(coalesce(p_department, '')), ''),
      reason = trim(p_reason),
      reject_reason = null,
      applied_at = now()
  where id = auth.uid();

  me_name := coalesce(trim(p_real_name), me.display_name, me.discord_username);
  insert into public.portal_audit_logs (actor_id, actor_name, action, target_id, target_name)
  values (auth.uid(), me_name, 'apply', auth.uid(), me_name);
end;
$$;

create or replace function public.portal_review_application(
  p_user_id uuid, p_decision text, p_role text, p_reason text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  target public.portal_profiles%rowtype;
  admin_name text;
begin
  if not public.portal_is_admin() then raise exception 'forbidden'; end if;
  if p_decision not in ('approve', 'reject') then raise exception 'invalid decision'; end if;

  select * into target from public.portal_profiles where id = p_user_id for update;
  if not found then raise exception 'target not found'; end if;
  if target.status <> 'pending' then raise exception 'not pending'; end if;

  select coalesce(real_name, display_name, discord_username) into admin_name
  from public.portal_profiles where id = auth.uid();

  if p_decision = 'approve' then
    if p_role not in ('member', 'officer', 'admin') then raise exception 'invalid role'; end if;
    update public.portal_profiles
    set status = 'approved', role = p_role, reject_reason = null,
        reviewed_by = auth.uid(), reviewed_at = now()
    where id = p_user_id;
  else
    update public.portal_profiles
    set status = 'rejected', reject_reason = nullif(trim(coalesce(p_reason, '')), ''),
        reviewed_by = auth.uid(), reviewed_at = now()
    where id = p_user_id;
  end if;

  insert into public.portal_audit_logs (actor_id, actor_name, action, target_id, target_name, detail)
  values (
    auth.uid(), admin_name, p_decision, p_user_id,
    coalesce(target.real_name, target.display_name, target.discord_username),
    case when p_decision = 'approve' then jsonb_build_object('role', p_role) else '{}'::jsonb end
  );
end;
$$;

create or replace function public.portal_update_user(
  p_user_id uuid, p_role text, p_status text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  target public.portal_profiles%rowtype;
  admin_name text;
begin
  if not public.portal_is_admin() then raise exception 'forbidden'; end if;
  if p_user_id = auth.uid() then raise exception 'cannot modify self'; end if;
  if p_role not in ('member', 'officer', 'admin') then raise exception 'invalid role'; end if;
  if p_status not in ('approved', 'suspended') then raise exception 'invalid status'; end if;

  select * into target from public.portal_profiles where id = p_user_id for update;
  if not found then raise exception 'target not found'; end if;
  if target.status not in ('approved', 'suspended') then raise exception 'use application review'; end if;

  select coalesce(real_name, display_name, discord_username) into admin_name
  from public.portal_profiles where id = auth.uid();

  update public.portal_profiles
  set role = p_role, status = p_status, reviewed_by = auth.uid(), reviewed_at = now()
  where id = p_user_id;

  insert into public.portal_audit_logs (actor_id, actor_name, action, target_id, target_name, detail)
  values (
    auth.uid(), admin_name, 'update_user', p_user_id,
    coalesce(target.real_name, target.display_name, target.discord_username),
    jsonb_build_object('role', p_role, 'status', p_status)
  );
end;
$$;

-- 함수 실행 권한: 로그인한 사용자만 (익명 접근 차단)
revoke all on function public.portal_is_admin() from public, anon;
revoke all on function public.portal_handle_new_user() from public, anon, authenticated;
revoke all on function public.portal_ensure_profile() from public, anon;
revoke all on function public.portal_log_event(text) from public, anon;
revoke all on function public.portal_submit_application(text, text, text) from public, anon;
revoke all on function public.portal_review_application(uuid, text, text, text) from public, anon;
revoke all on function public.portal_update_user(uuid, text, text) from public, anon;

grant execute on function public.portal_is_admin() to authenticated;
grant execute on function public.portal_ensure_profile() to authenticated;
grant execute on function public.portal_log_event(text) to authenticated;
grant execute on function public.portal_submit_application(text, text, text) to authenticated;
grant execute on function public.portal_review_application(uuid, text, text, text) to authenticated;
grant execute on function public.portal_update_user(uuid, text, text) to authenticated;

-- ============================================================
-- 최초 관리자 지정 (이 파일과 별도로, 로그인을 한 번 해본 뒤 실행)
--
-- 1) 사이트에서 Discord 로그인을 한 번 합니다.
-- 2) 아래 첫 줄로 내 계정의 id 를 찾습니다.
--      select id, discord_username, display_name from public.portal_profiles;
-- 3) 찾은 id 를 아래에 넣어 실행합니다.
--      update public.portal_profiles
--         set role = 'admin', status = 'approved', real_name = '관리자', reviewed_at = now()
--       where id = '여기에-내-id';
-- ============================================================
