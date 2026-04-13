"use client";

import { useEffect, useState } from "react";
import OrdersTable from "@/components/tables/orders-table";
import { apiGet } from "@/lib/api";
import type { OrderSummary } from "@/types/orders.types";

type OrdersResponse = {
  data: OrderSummary[];
  meta: { page: number; limit: number; total: number };
};

export default function OrdersPage() {
  const [rows, setRows] = useState<OrderSummary[]>([]);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    apiGet<OrdersResponse>("/admin/orders?limit=50")
      .then((res) => setRows(res.data))
      .catch((e) => setError(String(e.message ?? e)));
  }, []);

  return (
    <section className="space-y-4">
      <h1 className="text-2xl font-semibold">Orders</h1>
      {error ? <p className="text-sm text-red-600">{error}</p> : <OrdersTable rows={rows} />}
    </section>
  );
}
