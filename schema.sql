-- 중앙정보부 통합 행정 시스템: Supabase SQL Editor에서 전체 실행
-- 본 프로젝트는 독립형 시뮬레이션이며 실제 기관 정보나 민감정보를 저장하지 마십시오.
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  role text not null default 'staff' check (role in ('admin','staff')),
  created_at timestamptz not null default now()
);

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = '' as $$
begin
  insert into public.profiles (id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'full_name', new.raw_user_meta_data->>'name', new.email));
  return new;
end;
$$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

create table if not exists public.admin_documents (
  id uuid primary key default gen_random_uuid(), title text not null, category text default '일반', content text,
  created_by uuid references auth.users(id) on delete set null, created_at timestamptz not null default now()
);
create table if not exists public.work_reports (
  id uuid primary key default gen_random_uuid(), title text not null, category text default '일반', content text,
  created_by uuid references auth.users(id) on delete set null, created_at timestamptz not null default now()
);
create table if not exists public.notices (
  id uuid primary key default gen_random_uuid(), title text not null, category text default '공지', content text,
  created_by uuid references auth.users(id) on delete set null, created_at timestamptz not null default now()
);

alter table public.profiles enable row level security;
alter table public.admin_documents enable row level security;
alter table public.work_reports enable row level security;
alter table public.notices enable row level security;

drop policy if exists "Users can read own profile" on public.profiles;
create policy "Users can read own profile" on public.profiles for select to authenticated using (auth.uid() = id);
drop policy if exists "Authenticated users can read documents" on public.admin_documents;
create policy "Authenticated users can read documents" on public.admin_documents for select to authenticated using (true);
drop policy if exists "Authenticated users can add documents" on public.admin_documents;
create policy "Authenticated users can add documents" on public.admin_documents for insert to authenticated with check (auth.uid() = created_by);
drop policy if exists "Authors or admins can delete documents" on public.admin_documents;
create policy "Authors or admins can delete documents" on public.admin_documents for delete to authenticated using (auth.uid() = created_by or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin'));

drop policy if exists "Authenticated users can read reports" on public.work_reports;
create policy "Authenticated users can read reports" on public.work_reports for select to authenticated using (true);
drop policy if exists "Authenticated users can add reports" on public.work_reports;
create policy "Authenticated users can add reports" on public.work_reports for insert to authenticated with check (auth.uid() = created_by);
drop policy if exists "Authors or admins can delete reports" on public.work_reports;
create policy "Authors or admins can delete reports" on public.work_reports for delete to authenticated using (auth.uid() = created_by or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin'));

drop policy if exists "Authenticated users can read notices" on public.notices;
create policy "Authenticated users can read notices" on public.notices for select to authenticated using (true);
drop policy if exists "Authenticated users can add notices" on public.notices;
create policy "Authenticated users can add notices" on public.notices for insert to authenticated with check (auth.uid() = created_by);
drop policy if exists "Authors or admins can delete notices" on public.notices;
create policy "Authors or admins can delete notices" on public.notices for delete to authenticated using (auth.uid() = created_by or exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin'));

-- 첫 번째 로그인 후 Supabase SQL Editor에서 해당 계정 UUID를 확인해 관리자 권한을 부여하세요.
-- update public.profiles set role='admin' where id='로그인한-사용자-UUID';
