export type BouquetSelection = {
  count: number;
  pricePerStem: number;
};

export type BouquetConfig = {
  arrangementStyle?: string | null;
  vaseType?: string | null;
  wrappingType?: string | null;
  addOns?: Array<{ price: number }>;
};

const arrangementFees: Record<string, number> = {
  round: 200,
  linear: 200,
  cascading: 300,
  premium: 400,
};

const vaseFees: Record<string, number> = {
  glass: 150,
  ceramic: 250,
  gold: 500,
};

const wrappingFees: Record<string, number> = {
  premium_paper: 50,
  cellophane: 30,
  kraft: 20,
  gold: 100,
};

export function calculateBouquetPrice(flowers: BouquetSelection[], config: BouquetConfig) {
  const basePrice = flowers.reduce((sum, f) => sum + f.count * f.pricePerStem, 0);
  const arrangementFee = arrangementFees[(config.arrangementStyle ?? "").toLowerCase()] ?? 0;
  const vaseFee = vaseFees[(config.vaseType ?? "").toLowerCase()] ?? 0;
  const wrappingFee = wrappingFees[(config.wrappingType ?? "").toLowerCase()] ?? 0;
  const addOnsFee = (config.addOns ?? []).reduce((sum, a) => sum + (Number(a.price) || 0), 0);
  const totalPrice = basePrice + arrangementFee + vaseFee + wrappingFee + addOnsFee;

  return {
    basePrice,
    arrangementFee,
    vaseFee,
    wrappingFee,
    addOnsFee,
    totalPrice,
  };
}
