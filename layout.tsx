import './globals.css';
import type { Metadata } from 'next';
export const metadata: Metadata = { title: '중앙정보부 통합 행정 시스템', description: '중앙정보부를 소재로 한 독립형 행정 시뮬레이션 시스템' };
export default function RootLayout({children}:{children:React.ReactNode}) { return <html lang="ko"><body>{children}</body></html>; }
