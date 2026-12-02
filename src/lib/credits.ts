export const MAX_AWARD = 50;

export function validateAward(amount: number, reason: string): string | null {
  if (!Number.isInteger(amount) || amount === 0) return "Enter a whole number other than 0.";
  if (amount > MAX_AWARD) return `Awards are capped at ${MAX_AWARD} SC.`;
  if (reason.trim().length < 3) return "Add a short reason.";
  return null;
}

export function balances(rows: { member_id: string; amount: number }[]) {
  const map = new Map<string, number>();
  for (const r of rows) map.set(r.member_id, (map.get(r.member_id) ?? 0) + r.amount);
  return map;
}
