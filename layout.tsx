import type { Metadata } from 'next'
import type { ReactNode } from 'react'
import './globals.css'

export const metadata: Metadata = {
  title: {
    default: '중앙정보부 통합 인증 시스템',
    template: '%s | 중앙정보부',
  },
  description: '중앙정보부 통합 행정 시스템 이용을 위한 통합 인증 포털',
}

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="ko">
      <body>{children}</body>
    </html>
  )
}
