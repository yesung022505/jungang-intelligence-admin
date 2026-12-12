import Link from 'next/link'

type NavKey = 'portal' | 'dashboard' | 'admin'

export interface HeaderUser {
  name: string
  roleLabel: string
  isAdmin: boolean
}

function Emblem() {
  return (
    <svg width="40" height="40" viewBox="0 0 40 40" aria-hidden="true">
      <path d="M20 3 35 8v11c0 9.5-6.2 15.6-15 18C11.2 34.6 5 28.5 5 19V8z" fill="#0b2a4a" />
      <path
        d="m20 10 2.6 5.6 6.1.7-4.5 4.2 1.2 6L20 23.4l-5.4 3.1 1.2-6-4.5-4.2 6.1-.7z"
        fill="none"
        stroke="#fff"
        strokeWidth="1.5"
        strokeLinejoin="round"
      />
    </svg>
  )
}

export function GovHeader({ active, user }: { active?: NavKey; user?: HeaderUser | null }) {
  return (
    <>
      <div className="utility">
        <div className="container utility-inner">
          <span>중앙정보부 통합 행정 시스템 내부 업무 서비스</span>
          <span>승인된 구성원 전용</span>
        </div>
      </div>
      <header className="header">
        <div className="container header-inner">
          <Link href="/portal" className="brand" aria-label="중앙정보부 통합 인증 시스템 첫 화면">
            <Emblem />
            <span className="brand-text">
              <strong>중앙정보부</strong>
              <small>통합 인증 시스템</small>
            </span>
          </Link>
          <nav className="nav" aria-label="주요 메뉴">
            <Link href="/portal" aria-current={active === 'portal' ? 'page' : undefined}>
              인증 포털
            </Link>
            <Link href="/dashboard" aria-current={active === 'dashboard' ? 'page' : undefined}>
              행정 시스템
            </Link>
            {user?.isAdmin ? (
              <Link href="/admin" aria-current={active === 'admin' ? 'page' : undefined}>
                관리 콘솔
              </Link>
            ) : null}
          </nav>
          {user ? (
            <div className="user-box">
              <span className="user-name">{user.name}</span>
              <span className="badge badge-role">{user.roleLabel}</span>
              <form action="/auth/signout" method="post">
                <button className="btn btn-outline btn-small" type="submit">
                  로그아웃
                </button>
              </form>
            </div>
          ) : null}
        </div>
      </header>
    </>
  )
}

export function GovFooter() {
  return (
    <footer className="footer">
      <div className="container">
        <p>
          <strong>중앙정보부 통합 인증 시스템</strong>
        </p>
        <p>모든 인증 및 접속 기록은 보관되며, 승인되지 않은 접근은 제한됩니다.</p>
        <p>본 시스템은 가상 설정을 위한 서비스입니다.</p>
      </div>
    </footer>
  )
}
