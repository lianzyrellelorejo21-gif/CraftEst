import Link from 'next/link'

const links = [
  ['/dashboard', 'Dashboard'],
  ['/dashboard/products', 'Products'],
  ['/dashboard/inventory', 'Inventory'],
  ['/dashboard/orders', 'Orders'],
  ['/dashboard/custom-bouquets', 'Custom Bouquets'],
  ['/dashboard/customers', 'Customers'],
  ['/dashboard/deliveries', 'Deliveries'],
  ['/dashboard/analytics', 'Analytics'],
  ['/dashboard/reports', 'Reports'],
  ['/dashboard/settings', 'Settings'],
]

export default function SidebarNav() {
  return (
    <nav className="p-4 space-y-2">
      {links.map(([href, label]) => (
        <Link key={href} href={href} className="block rounded px-3 py-2 hover:bg-slate-100">
          {label}
        </Link>
      ))}
    </nav>
  )
}
