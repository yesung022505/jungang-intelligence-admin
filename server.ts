import { createServerClient, type CookieOptions } from '@supabase/ssr'
import { cookies } from 'next/headers'
import { SUPABASE_KEY, SUPABASE_URL } from './config'

// 서버 컴포넌트 · 서버 액션 · 라우트 핸들러에서 사용합니다.
export async function createClient() {
  const cookieStore = await cookies()

  return createServerClient(SUPABASE_URL, SUPABASE_KEY, {
    cookies: {
      getAll() {
        return cookieStore.getAll()
      },
      setAll(cookiesToSet: { name: string; value: string; options: CookieOptions }[]) {
        try {
          cookiesToSet.forEach(({ name, value, options }) =>
            cookieStore.set(name, value, options)
          )
        } catch {
          // 서버 컴포넌트에서 호출된 경우 쿠키를 쓸 수 없습니다.
          // 세션 갱신은 middleware.ts 가 담당하므로 무시해도 안전합니다.
        }
      },
    },
  })
}
