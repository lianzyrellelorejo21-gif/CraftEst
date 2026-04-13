CREATE TABLE IF NOT EXISTS cart_custom_bouquets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  custom_bouquet_id UUID NOT NULL REFERENCES custom_bouquets(id) ON DELETE CASCADE,
  added_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  UNIQUE (user_id, custom_bouquet_id)
);

CREATE INDEX IF NOT EXISTS idx_cart_custom_bouquets_user ON cart_custom_bouquets(user_id);
