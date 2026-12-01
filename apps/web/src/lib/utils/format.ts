const inr0 = new Intl.NumberFormat("en-IN", { style: "currency", currency: "INR", maximumFractionDigits: 0 });
const inr2 = new Intl.NumberFormat("en-IN", { style: "currency", currency: "INR", minimumFractionDigits: 2, maximumFractionDigits: 2 });
const num = new Intl.NumberFormat("en-IN");

/** ₹ from paise. Paise are shown only when the amount actually has them (₹12.50, ₹1,299). */
export function rupees(paise: number | null | undefined) {
  const p = Math.round(paise || 0);
  return (p % 100 ? inr2 : inr0).format(p / 100);
}
export const n = (v: number | undefined) => num.format(Math.round(v || 0));

export function date(ms?: number, withYear = false) {
  if (!ms) return "";
  return new Date(ms).toLocaleDateString("en-IN", {
    day: "numeric",
    month: "short",
    ...(withYear ? { year: "numeric" } : {}),
    timeZone: "Asia/Kolkata",
  });
}
export function ago(ms?: number) {
  if (!ms) return "";
  const s = Math.round((Date.now() - ms) / 1000);
  if (s < 60) return "just now";
  if (s < 3600) return `${Math.floor(s / 60)} min ago`;
  if (s < 86400) return `${Math.floor(s / 3600)} h ago`;
  return date(ms);
}
/** "1 piece" / "5 pieces" / "2 kg" */
export const qtyLabel = (qty: number, unit: "piece" | "kg") => (unit === "kg" ? `${n(qty)} kg` : `${n(qty)} ${qty === 1 ? "piece" : "pieces"}`);
export const perUnit = (unit: "piece" | "kg") => (unit === "kg" ? "kg" : "piece");
