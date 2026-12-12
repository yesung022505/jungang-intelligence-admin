// ─────────────────────────────────────────────────────────────
// Supabase 접속 설정 (브라우저/서버/미들웨어가 모두 이 파일 하나를 사용합니다)
//
// 중요: NEXT_PUBLIC_ 변수는 반드시 아래처럼 "process.env.이름" 형태로
// 직접 적어야 빌드할 때 값이 코드에 들어갑니다. (process.env[name] 방식은 동작하지 않음)
// ─────────────────────────────────────────────────────────────

const rawUrl = process.env.NEXT_PUBLIC_SUPABASE_URL
const rawPublishableKey = process.env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY
const rawAnonKey = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY

// 값 앞뒤의 공백·줄바꿈(붙여넣기 실수)을 제거합니다.
export const SUPABASE_URL: string = (
  rawUrl || 'https://iekpsosbljqmynrqmodc.supabase.co'
)
  .trim()
  .replace(/\/+$/, '')

// 새 이름(PUBLISHABLE_KEY)을 우선 사용하고, 예전 이름(ANON_KEY)도 그대로 인식합니다.
export const SUPABASE_KEY: string = (rawPublishableKey || rawAnonKey || '').trim()

export const isSupabaseConfigured: boolean =
  SUPABASE_URL.length > 0 && SUPABASE_KEY.length > 0
