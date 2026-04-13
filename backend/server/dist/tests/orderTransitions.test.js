import test from "node:test";
import assert from "node:assert/strict";
import { canTransitionOrderStatus } from "../utils/orderStatus.js";
test("allows valid order status transition", () => {
    assert.equal(canTransitionOrderStatus("pending", "processing"), true);
    assert.equal(canTransitionOrderStatus("ready", "out_for_delivery"), true);
});
test("blocks invalid order status transition", () => {
    assert.equal(canTransitionOrderStatus("pending", "delivered"), false);
    assert.equal(canTransitionOrderStatus("completed", "processing"), false);
});
