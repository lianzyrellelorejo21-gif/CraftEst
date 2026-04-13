CREATE TABLE IF NOT EXISTS custom_bouquets (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  order_id UUID REFERENCES orders(id) ON DELETE CASCADE,
  user_id UUID REFERENCES users(id),
  design_name VARCHAR(100),
  arrangement_style VARCHAR(50),
  total_stems INT NOT NULL,
  vase_type VARCHAR(50),
  wrapping_type VARCHAR(50),
  special_instructions TEXT,
  base_price DECIMAL(10, 2),
  arrangement_fee DECIMAL(8, 2),
  vase_fee DECIMAL(8, 2),
  wrapping_fee DECIMAL(8, 2),
  total_price DECIMAL(10, 2) NOT NULL,
  preview_image_url VARCHAR(255),
  is_draft BOOLEAN DEFAULT false,
  status VARCHAR(50) DEFAULT 'pending',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_custom_bouquets_user ON custom_bouquets(user_id);
CREATE INDEX IF NOT EXISTS idx_custom_bouquets_order ON custom_bouquets(order_id);

CREATE TABLE IF NOT EXISTS bouquet_flower_items (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  custom_bouquet_id UUID REFERENCES custom_bouquets(id) ON DELETE CASCADE,
  flower_id UUID REFERENCES flowers(id),
  quantity INT NOT NULL,
  color_variant VARCHAR(50),
  position_in_bouquet INT,
  unit_price DECIMAL(6, 2),
  subtotal DECIMAL(10, 2),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT check_bouquet_item_qty CHECK (quantity > 0)
);

CREATE INDEX IF NOT EXISTS idx_bouquet_items_bouquet ON bouquet_flower_items(custom_bouquet_id);

CREATE TABLE IF NOT EXISTS bouquet_addons (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  custom_bouquet_id UUID REFERENCES custom_bouquets(id) ON DELETE CASCADE,
  addon_name VARCHAR(100),
  addon_type VARCHAR(50),
  addon_price DECIMAL(8, 2),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS saved_bouquet_designs (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID REFERENCES users(id) ON DELETE CASCADE,
  design_name VARCHAR(100) NOT NULL,
  description TEXT,
  flowers_composition JSONB,
  arrangement_style VARCHAR(50),
  vase_type VARCHAR(50),
  wrapping_type VARCHAR(50),
  preview_image_url VARCHAR(255),
  is_template BOOLEAN DEFAULT false,
  is_public BOOLEAN DEFAULT false,
  share_token VARCHAR(255) UNIQUE,
  view_count INT DEFAULT 0,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX IF NOT EXISTS idx_saved_designs_user ON saved_bouquet_designs(user_id);
CREATE INDEX IF NOT EXISTS idx_saved_designs_template ON saved_bouquet_designs(is_template);
