const counters = {
    orders_created_total: 0,
    checkout_failed_total: 0,
    low_stock_products_count: 0,
};
export function incrementCounter(name, by = 1) {
    counters[name] += by;
}
export function setCounter(name, value) {
    counters[name] = value;
}
export function getCounters() {
    return { ...counters };
}
