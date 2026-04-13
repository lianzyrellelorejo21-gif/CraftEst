import type { OrderSummary } from "@/types/orders.types";

export default function OrdersTable({ rows }: { rows: OrderSummary[] }) {
  if (rows.length === 0) {
    return <div className="rounded border bg-white p-4 text-sm text-slate-500">No orders found.</div>;
  }

  return (
    <div className="overflow-x-auto rounded border bg-white">
      <table className="min-w-full text-sm">
        <thead className="bg-slate-50 text-left">
          <tr>
            <th className="px-3 py-2">Order</th>
            <th className="px-3 py-2">Customer</th>
            <th className="px-3 py-2">Type</th>
            <th className="px-3 py-2">Status</th>
            <th className="px-3 py-2">Payment</th>
            <th className="px-3 py-2">Total</th>
          </tr>
        </thead>
        <tbody>
          {rows.map((r) => (
            <tr key={r.id} className="border-t">
              <td className="px-3 py-2">{r.order_number}</td>
              <td className="px-3 py-2">{r.first_name} {r.last_name}</td>
              <td className="px-3 py-2">{r.is_custom ? "Custom" : "Regular"}</td>
              <td className="px-3 py-2">{r.status}</td>
              <td className="px-3 py-2">{r.payment_status}</td>
              <td className="px-3 py-2">₱{Number(r.total_amount).toFixed(2)}</td>
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
