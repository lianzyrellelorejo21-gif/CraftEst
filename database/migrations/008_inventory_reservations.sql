-- Reservation stock model for oversell prevention

ALTER TABLE products
ADD COLUMN IF NOT EXISTS reserved_stock INT NOT NULL DEFAULT 0;

ALTER TABLE flowers
ADD COLUMN IF NOT EXISTS reserved_stock INT NOT NULL DEFAULT 0;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'products_reserved_stock_non_negative'
  ) THEN
    ALTER TABLE products
    ADD CONSTRAINT products_reserved_stock_non_negative CHECK (reserved_stock >= 0);
  END IF;
END$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'products_reserved_stock_within_stock'
  ) THEN
    ALTER TABLE products
    ADD CONSTRAINT products_reserved_stock_within_stock CHECK (reserved_stock <= stock_quantity);
  END IF;
END$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'flowers_reserved_stock_non_negative'
  ) THEN
    ALTER TABLE flowers
    ADD CONSTRAINT flowers_reserved_stock_non_negative CHECK (reserved_stock >= 0);
  END IF;
END$$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'flowers_reserved_stock_within_stock'
  ) THEN
    ALTER TABLE flowers
    ADD CONSTRAINT flowers_reserved_stock_within_stock CHECK (reserved_stock <= available_stock);
  END IF;
END$$;
