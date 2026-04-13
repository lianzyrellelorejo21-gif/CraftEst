export interface OrderSummary {
  id: string;
  order_number: string;
  first_name: string;
  last_name: string;
  email: string;
  status: string;
  payment_status: string;
  is_custom: boolean;
  created_at: string;
  total_amount: number;
}
