import test from "node:test";
import assert from "node:assert/strict";
import { calculateBouquetPrice } from "../utils/bouquetPricing.js";
test("calculates bouquet total with fees and add-ons", () => {
    const result = calculateBouquetPrice([
        { count: 10, pricePerStem: 100 },
        { count: 5, pricePerStem: 50 },
    ], {
        arrangementStyle: "round",
        vaseType: "glass",
        wrappingType: "kraft",
        addOns: [{ price: 150 }, { price: 50 }],
    });
    assert.equal(result.basePrice, 1250);
    assert.equal(result.arrangementFee, 200);
    assert.equal(result.vaseFee, 150);
    assert.equal(result.wrappingFee, 20);
    assert.equal(result.addOnsFee, 200);
    assert.equal(result.totalPrice, 1820);
});
