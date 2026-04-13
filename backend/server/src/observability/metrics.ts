type CounterName =
  | "orders_created_total"
  | "checkout_failed_total"
  | "low_stock_products_count";

const counters: Record<CounterName, number> = {
  orders_created_total: 0,
  checkout_failed_total: 0,
  low_stock_products_count: 0,
};

export function incrementCounter(name: CounterName, by = 1): void {
  counters[name] += by;
}

export function setCounter(name: CounterName, value: number): void {
  counters[name] = value;
}

export function getCounters(): Record<CounterName, number> {
  return { ...counters };
}
