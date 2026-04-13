CREATE TABLE IF NOT EXISTS shop_settings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  shop_name VARCHAR(120) NOT NULL DEFAULT 'CraftEst',
  shop_description TEXT,
  contact_phone VARCHAR(30),
  contact_email VARCHAR(255),
  cod_instructions TEXT,
  business_hours JSONB NOT NULL DEFAULT '{}'::jsonb,
  delivery_zones JSONB NOT NULL DEFAULT '[]'::jsonb,
  updated_by UUID REFERENCES users(id) ON DELETE SET NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO shop_settings (shop_name)
SELECT 'CraftEst'
WHERE NOT EXISTS (SELECT 1 FROM shop_settings);
