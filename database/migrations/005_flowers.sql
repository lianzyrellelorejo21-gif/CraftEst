CREATE TABLE IF NOT EXISTS flowers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name VARCHAR(100) NOT NULL,
  description TEXT,
  category VARCHAR(50) NOT NULL,
  subcategory VARCHAR(50),
  price_per_stem DECIMAL(6, 2) NOT NULL,
  available_stock INT DEFAULT 0,
  colors JSONB DEFAULT '[]',
  image_url VARCHAR(255),
  thumbnail_url VARCHAR(255),
  season VARCHAR(50),
  care_instructions TEXT,
  is_premium BOOLEAN DEFAULT false,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT check_flowers_price CHECK (price_per_stem > 0),
  CONSTRAINT check_flowers_stock CHECK (available_stock >= 0)
);

CREATE INDEX IF NOT EXISTS idx_flowers_category ON flowers(category);
CREATE INDEX IF NOT EXISTS idx_flowers_active ON flowers(is_active);
CREATE UNIQUE INDEX IF NOT EXISTS idx_flowers_unique_name_category ON flowers(name, category);
