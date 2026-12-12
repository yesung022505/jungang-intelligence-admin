import { NextResponse } from 'next/server'
import { SUPABASE_KEY, SUPABASE_URL } from '../../../lib/supabase/config'

export const dynamic = 'force-dynamic'

// 환경변수가 제대로 들어갔는지 확인하는 점검용 주소입니다. (키 값 자체는 절대 보여주지 않습니다)
export async function GET() {
  let keyType = 'none'
  if (SUPABASE_KEY.startsWith('sb_publishable_')) keyType = 'publishable'
  else if (SUPABASE_KEY.startsWith('sb_secret_')) keyType = 'SECRET-KEY-WRONG'
  else if (SUPABASE_KEY.startsWith('eyJ')) keyType = 'legacy-jwt'
  else if (SUPABASE_KEY.length > 0) keyType = 'unknown'

  return NextResponse.json({
    urlConfigured: SUPABASE_URL.length > 0,
    keyConfigured: SUPABASE_KEY.length > 0,
    keyType,
  })
}
