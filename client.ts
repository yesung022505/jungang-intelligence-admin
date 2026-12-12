import { createBrowserClient } from '@supabase/ssr'
import { SUPABASE_KEY, SUPABASE_URL } from './config'

// 브라우저(클라이언트 컴포넌트)에서만 사용합니다.
export function createClient() {
  return createBrowserClient(SUPABASE_URL, SUPABASE_KEY)
}
