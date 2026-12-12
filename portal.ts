import { redirect } from 'next/navigation'
import { createClient } from './supabase/server'

export type Role = 'member' | 'officer' | 'admin'
export type Status = 'draft' | 'pending' | 'approved' | 'rejected' | 'suspended'

export interface PortalProfile {
  id: string
  discord_id: string | null
  discord_username: string | null
  display_name: string | null
  avatar_url: string | null
  status: Status
  role: Role
  real_name: string | null
  department: string | null
  reason: string | null
  reject_reason: string | null
  applied_at: string | null
  reviewed_at: string | null
  last_login_at: string | null
  created_at: string
}

export interface AuditLog {
  id: number
  actor_id: string | null
  actor_name: string | null
  action: string
  target_id: string | null
  target_name: string | null
  detail: Record<string, unknown> | null
  created_at: string
}

export const ROLE_LABEL: Record<Role, string> = {
  admin: '관리자',
  officer: '간부',
  member: '구성원',
}

export const STATUS_LABEL: Record<Status, string> = {
  draft: '신청 전',
  pending: '승인 대기',
  approved: '승인됨',
  rejected: '반려',
  suspended: '이용 정지',
}

export const ACTION_LABEL: Record<string, string> = {
  login: '로그인',
  logout: '로그아웃',
  apply: '가입 신청',
  approve: '가입 승인',
  reject: '가입 반려',
  update_user: '계정 변경',
}

/** 로그인 후 이동할 경로가 사이트 내부 경로인지 확인합니다 (외부 주소로 보내는 공격 방지). */
export function safeNext(value: string | null | undefined, fallback = '/portal'): string {
  if (!value) return fallback
  if (!value.startsWith('/') || value.startsWith('//') || value.includes('\\')) return fallback
  return value
}

export function formatDate(iso: string | null | undefined): string {
  if (!iso) return '-'
  return new Date(iso).toLocaleString('ko-KR', {
    timeZone: 'Asia/Seoul',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
    hour: '2-digit',
    minute: '2-digit',
  })
}

export function profileName(p: Pick<PortalProfile, 'display_name' | 'discord_username'>): string {
  return p.display_name || p.discord_username || '이름 없음'
}

export function headerUser(profile: PortalProfile | null) {
  if (!profile) return null
  return {
    name: profile.real_name || profileName(profile),
    roleLabel: profile.status === 'approved' ? ROLE_LABEL[profile.role] : STATUS_LABEL[profile.status],
    isAdmin: profile.status === 'approved' && profile.role === 'admin',
  }
}

/** 현재 로그인한 사용자와 포털 프로필을 서버에서 확인합니다. */
export async function getCurrentProfile() {
  const supabase = await createClient()
  const {
    data: { user },
  } = await supabase.auth.getUser()

  if (!user) return { user: null, profile: null as PortalProfile | null }

  let row: unknown = null
  const first = await supabase.from('portal_profiles').select('*').eq('id', user.id).maybeSingle()
  row = first.data

  if (!row) {
    // 데이터베이스 설정 이전에 만들어진 계정이면 프로필을 자동으로 만들어 줍니다.
    await supabase.rpc('portal_ensure_profile')
    const retry = await supabase.from('portal_profiles').select('*').eq('id', user.id).maybeSingle()
    row = retry.data
  }

  return { user, profile: (row as PortalProfile | null) ?? null }
}

/** 승인된 사용자만 통과시킵니다. */
export async function requireApproved(returnPath: string) {
  const { user, profile } = await getCurrentProfile()
  if (!user) redirect('/portal')
  if (!profile || profile.status !== 'approved') redirect('/portal')
  void returnPath
  return { user, profile }
}

/** 승인된 관리자만 통과시킵니다. */
export async function requireAdmin() {
  const ctx = await requireApproved('/admin')
  if (ctx.profile.role !== 'admin') redirect('/dashboard')
  return ctx
}
