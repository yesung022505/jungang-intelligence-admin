
'use client';

import { useState } from 'react';
import { createClient } from '@/lib/supabase/client';

export default function LoginPage() {
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState('');

  async function handleLogin() {
    setLoading(true);
    setError('');

    const supabase = createClient();

    const { error } = await supabase.auth.signInWithOAuth({
      provider: 'discord',
      options: {
        redirectTo: `${window.location.origin}/auth/callback`,
      },
    });

    if (error) {
      setError('디스코드 인증을 시작하지 못했습니다. 다시 시도해 주세요.');
      setLoading(false);
    }
  }

  return (
    <main className="login-page">
      <section className="login-panel">
        <p className="login-subtitle">CENTRAL INTELLIGENCE DEPARTMENT</p>
        <h1>중앙정보부</h1>
        <h2>통합 행정 시스템</h2>
        <p>등록된 디스코드 계정으로 로그인하십시오.</p>

        <button onClick={handleLogin} disabled={loading}>
          {loading ? '인증 페이지로 이동 중...' : '디스코드 계정으로 로그인'}
        </button>

        {error && <p role="alert">{error}</p>}
        <small>인가된 사용자만 이용할 수 있습니다.</small>
      </section>
    </main>
  );
}
