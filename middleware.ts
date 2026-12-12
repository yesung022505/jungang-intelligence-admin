import { NextResponse, type NextRequest } from 'next/server'
import { updateSession } from './lib/supabase/middleware'

export async function middleware(request: NextRequest) {
  try {
    return await updateSession(request)
  } catch {
    // 인증 서버에 일시적으로 연결하지 못해도 사이트 전체가 멈추지 않게 합니다.
    // (실제 접근 권한 검사는 각 페이지의 서버 코드에서 다시 수행합니다.)
    return NextResponse.next()
  }
}

export const config = {
  matcher: [
    '/((?!_next/static|_next/image|favicon.ico|.*\\.(?:svg|png|jpg|jpeg|gif|webp|ico)$).*)',
  ],
}
