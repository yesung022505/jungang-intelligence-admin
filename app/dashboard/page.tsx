
import { redirect } from 'next/navigation';
import { createClient } from '@/lib/supabase/server';

export default async function DashboardPage() {
  const supabase = await createClient();

  const {
    data: { user },
  } = await supabase.auth.getUser();

  if (!user) {
    redirect('/login');
  }

  const discordName =
    user.user_metadata?.full_name ||
    user.user_metadata?.name ||
    user.email ||
    '사용자';

  return (
    <main className="dashboard-page">
      <header className="dashboard-header">
        <div>
          <p>CENTRAL INTELLIGENCE DEPARTMENT</p>
          <h1>중앙정보부 통합 행정 시스템</h1>
        </div>
        <form action="/auth/signout" method="post">
          <button type="submit">로그아웃</button>
        </form>
      </header>

      <section className="dashboard-content">
        <h2>통합 행정 대시보드</h2>
        <p>{discordName}님, 로그인되었습니다.</p>

        <div className="dashboard-panel">
          <h3>시스템 안내</h3>
          <p>중앙정보부 통합 행정 시스템에 접속하였습니다.</p>
          <p>현재 관리자 메뉴 및 조직 관리 기능을 준비하고 있습니다.</p>
        </div>
      </section>
    </main>
  );
}
