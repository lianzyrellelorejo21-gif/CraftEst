CREATE TABLE IF NOT EXISTS delivery_personnel (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(100) NOT NULL,
  phone VARCHAR(20),
  email VARCHAR(100),
  address TEXT,
  vehicle_type VARCHAR(50),
  license_plate VARCHAR(20),
  is_active BOOLEAN NOT NULL DEFAULT true,
  rating DECIMAL(3, 2),
  total_deliveries INT NOT NULL DEFAULT 0,
  successful_deliveries INT NOT NULL DEFAULT 0,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS delivery_assignments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  delivery_personnel_id UUID NOT NULL REFERENCES delivery_personnel(id) ON DELETE CASCADE,
  order_id UUID NOT NULL UNIQUE REFERENCES orders(id) ON DELETE CASCADE,
  assigned_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  pickup_time TIMESTAMP,
  delivery_time TIMESTAMP,
  status VARCHAR(50) NOT NULL DEFAULT 'assigned',
  notes TEXT,
  delivery_proof_photo VARCHAR(255),
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

ALTER TABLE payments
ADD COLUMN IF NOT EXISTS collected_amount DECIMAL(10, 2);

ALTER TABLE payments
ADD COLUMN IF NOT EXISTS collected_note TEXT;

ALTER TABLE payments
ADD COLUMN IF NOT EXISTS collected_by_delivery_id UUID REFERENCES delivery_personnel(id) ON DELETE SET NULL;

ALTER TABLE orders
ADD COLUMN IF NOT EXISTS delivered_at TIMESTAMP;

CREATE INDEX IF NOT EXISTS idx_delivery_personnel_active
ON delivery_personnel(is_active);

CREATE INDEX IF NOT EXISTS idx_delivery_assignments_personnel
ON delivery_assignments(delivery_personnel_id);

CREATE INDEX IF NOT EXISTS idx_delivery_assignments_status
ON delivery_assignments(status);
