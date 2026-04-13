export const ORDER_STATUS = [
  "pending",
  "processing",
  "ready",
  "out_for_delivery",
  "delivered",
  "completed",
  "cancelled",
  "failed",
] as const;

export type OrderStatus = (typeof ORDER_STATUS)[number];

export const statusTransitions: Record<OrderStatus, OrderStatus[]> = {
  pending: ["processing", "cancelled", "failed"],
  processing: ["ready", "cancelled", "failed"],
  ready: ["out_for_delivery", "cancelled", "failed"],
  out_for_delivery: ["delivered", "failed"],
  delivered: ["completed"],
  completed: [],
  cancelled: [],
  failed: [],
};

export function canTransitionOrderStatus(from: OrderStatus, to: OrderStatus): boolean {
  return statusTransitions[from].includes(to);
}
