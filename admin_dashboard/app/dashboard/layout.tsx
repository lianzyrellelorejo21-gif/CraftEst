import type { ReactNode } from 'react'
import SidebarNav from '@/components/dashboard/sidebar-nav'

export default function DashboardLayout({ children }: { children: ReactNode }) {
  return (
    <div className="min-h-screen grid grid-cols-[240px_1fr]">
      <aside className="border-r bg-white"><SidebarNav /></aside>
      <main className="p-6">{children}</main>
    </div>
  )
}
