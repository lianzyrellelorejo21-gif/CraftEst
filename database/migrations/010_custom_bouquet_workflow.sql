ALTER TABLE custom_bouquets
ADD COLUMN IF NOT EXISTS quality_photo_url VARCHAR(255);

ALTER TABLE custom_bouquets
ADD COLUMN IF NOT EXISTS quality_notes TEXT;

ALTER TABLE custom_bouquets
ADD COLUMN IF NOT EXISTS quality_checked_at TIMESTAMP;

ALTER TABLE custom_bouquets
ADD COLUMN IF NOT EXISTS customer_approved_at TIMESTAMP;

ALTER TABLE custom_bouquets
ADD COLUMN IF NOT EXISTS prepared_by UUID REFERENCES users(id) ON DELETE SET NULL;

CREATE TABLE IF NOT EXISTS custom_bouquet_status_history (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  custom_bouquet_id UUID NOT NULL REFERENCES custom_bouquets(id) ON DELETE CASCADE,
  from_status VARCHAR(50),
  to_status VARCHAR(50) NOT NULL,
  changed_by UUID REFERENCES users(id) ON DELETE SET NULL,
  changed_by_role VARCHAR(20),
  note TEXT,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_custom_bouquet_status_history_bouquet_created
ON custom_bouquet_status_history(custom_bouquet_id, created_at DESC);
