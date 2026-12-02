import { describe, expect, it } from "vitest";
import { balances, validateAward } from "@/lib/credits";

describe("awards", () => {
  it("allows 50 SC", () => expect(validateAward(50, "Built motor mount")).toBeNull());
  it("rejects more than 50 SC", () => expect(validateAward(51, "Too much")).not.toBeNull());
  it("sums balances with corrections", () =>
    expect(balances([{ member_id: "a", amount: 30 }, { member_id: "a", amount: -5 }]).get("a")).toBe(25));
});
