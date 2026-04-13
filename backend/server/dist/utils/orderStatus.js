export const ORDER_STATUS = [
    "pending",
    "processing",
    "ready",
    "out_for_delivery",
    "delivered",
    "completed",
    "cancelled",
    "failed",
];
export const statusTransitions = {
    pending: ["processing", "cancelled", "failed"],
    processing: ["ready", "cancelled", "failed"],
    ready: ["out_for_delivery", "cancelled", "failed"],
    out_for_delivery: ["delivered", "failed"],
    delivered: ["completed"],
    completed: [],
    cancelled: [],
    failed: [],
};
export function canTransitionOrderStatus(from, to) {
    return statusTransitions[from].includes(to);
}
