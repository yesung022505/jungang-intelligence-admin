# 중앙정보부 통합 행정 시스템

공공기관형 디자인을 적용한 독립형 역사·행정 시뮬레이션 웹 프로젝트입니다. 대한민국 정부기관의 공식 서비스가 아니며 실제 기관과 무관합니다.

## 기술 구성
- Next.js 15 / TypeScript
- Supabase Auth (Discord OAuth)
- Supabase PostgreSQL + Row Level Security
- Vercel 배포 지원

## 1. 설치
```bash
npm install
cp .env.example .env.local
```
`.env.local`에 Supabase 프로젝트 URL과 anon key를 입력합니다.

## 2. Supabase 설정
1. Supabase에서 프로젝트를 생성합니다.
2. Authentication → Providers → Discord를 활성화하고 Discord Application의 Client ID / Client Secret을 입력합니다.
3. Supabase Authentication → URL Configuration에서 Site URL을 개발 중에는 `http://localhost:3000`, 배포 후에는 실제 Vercel 도메인으로 설정합니다.
4. Redirect URLs에 `http://localhost:3000/auth/callback` 및 `https://배포도메인/auth/callback`을 추가합니다.
5. SQL Editor에서 `database/schema.sql` 전체를 실행합니다.
6. Project Settings → API에서 Project URL과 anon/public key를 복사해 `.env.local`에 입력합니다.

## 3. Discord 설정
Discord Developer Portal에서 OAuth2 Redirects에 Supabase가 안내하는 Callback URL을 등록합니다. 보통 `https://<project-ref>.supabase.co/auth/v1/callback` 형식이며, 반드시 Supabase 대시보드에 표시되는 값을 그대로 사용합니다.

## 4. 로컬 실행
```bash
npm run dev
```
브라우저에서 `http://localhost:3000`을 엽니다.

## 5. 관리자 권한 부여
첫 Discord 로그인 후 Supabase → Authentication → Users에서 계정 UUID를 확인합니다. SQL Editor에서 다음을 실행합니다.
```sql
update public.profiles set role='admin' where id='실제-사용자-UUID';
```
현재 기본 화면은 관리자/직원별 메뉴 제한을 아직 적용하지 않은 초기 버전입니다. 관리자 역할은 데이터베이스에 준비되어 있으며, 역할별 접근제어는 다음 개발 단계에서 연결해야 합니다.

## 6. Vercel 배포
GitHub에 저장소를 올리고 Vercel에서 Import Project를 선택합니다. Framework Preset은 Next.js, Root Directory는 프로젝트 루트로 둡니다. Environment Variables에 `.env.local`의 두 변수를 등록한 뒤 Deploy합니다. 배포 도메인을 Supabase URL Configuration과 Redirect URLs에 추가합니다.

## 보안 유의사항
- `service_role` 키는 브라우저 환경변수에 절대 넣지 않습니다.
- 실제 개인정보, 국가기밀, 민감한 보안정보를 저장하지 않습니다.
- 운영 전 허용 사용자 목록, 관리자 권한 분리, 감사 로그, 입력 검증 및 백업 정책을 추가해야 합니다.
