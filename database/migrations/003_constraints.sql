-- Additional constraints / checks (extend as needed)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'chk_cart_qty_positive'
  ) THEN
    ALTER TABLE cart_items ADD CONSTRAINT chk_cart_qty_positive CHECK (quantity > 0);
  END IF;
END$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'chk_order_qty_positive'
  ) THEN
    ALTER TABLE order_items ADD CONSTRAINT chk_order_qty_positive CHECK (quantity > 0);
  END IF;
END$$;
