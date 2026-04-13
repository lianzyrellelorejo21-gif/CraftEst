"use client";

import { useEffect, useState } from "react";
import StatCard from "@/components/shared/stat-card";
import { apiGet } from "@/lib/api";

type DashboardResponse = {
  totals: {
    users: number;
    active_products: number;
    active_flowers: number;
    orders: number;
    delivered_revenue: string | number;
    pending_orders: number;
    custom_bouquet_orders: number;
  };
  recent_orders: Array<{
    id: string;
    order_number: string;
    total_amount: string | number;
    status: string;
    first_name: string;
    last_name: string;
  }>;
};

export default function DashboardPage() {
  const [data, setData] = useState<DashboardResponse | null>(null);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    apiGet<DashboardResponse>("/admin/dashboard")
      .then(setData)
      .catch((e) => setError(String(e.message ?? e)));
  }, []);

  if (error) return <div className="text-sm text-red-600">{error}</div>;
  if (!data) return <div className="text-sm text-slate-500">Loading dashboard...</div>;

  return (
    <section className="space-y-4">
      <h1 className="text-2xl font-semibold">Dashboard</h1>
      <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-4">
        <StatCard title="Orders" value={String(data.totals.orders)} />
        <StatCard title="Pending Orders" value={String(data.totals.pending_orders)} />
        <StatCard title="Custom Orders" value={String(data.totals.custom_bouquet_orders)} />
        <StatCard title="Revenue (Delivered)" value={`₱${Number(data.totals.delivered_revenue).toFixed(2)}`} />
      </div>

      <section className="rounded border bg-white p-4">
        <h2 className="text-lg font-semibold">Recent Orders</h2>
        <ul className="mt-3 space-y-2 text-sm">
          {data.recent_orders.map((o) => (
            <li key={o.id} className="flex items-center justify-between border-b pb-2 last:border-b-0">
              <span>{o.order_number} - {o.first_name} {o.last_name}</span>
              <span>{o.status} - ₱{Number(o.total_amount).toFixed(2)}</span>
            </li>
          ))}
        </ul>
      </section>
    </section>
  );
}
