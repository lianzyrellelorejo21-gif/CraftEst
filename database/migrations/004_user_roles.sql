ALTER TABLE users
ADD COLUMN IF NOT EXISTS role VARCHAR(20) NOT NULL DEFAULT 'customer';

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1
    FROM pg_constraint
    WHERE conname = 'users_role_check'
  ) THEN
    ALTER TABLE users
    ADD CONSTRAINT users_role_check CHECK (role IN ('customer', 'seller', 'admin'));
  END IF;
END$$;

CREATE UNIQUE INDEX IF NOT EXISTS idx_users_single_seller
ON users ((role))
WHERE role = 'seller';
