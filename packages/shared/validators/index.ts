// Pricing rules, used by both the shop screens and the order API so they can never disagree.
import type { PriceTier, ProductDoc } from "../types";

type Priced = Pick<ProductDoc, "retailPricePaise" | "wholesalePricePaise" | "wholesaleMinQty" | "stock">;

export const hasRetail = (p: Pick<Priced, "retailPricePaise">) => typeof p.retailPricePaise === "number" && p.retailPricePaise > 0;

export const hasWholesale = (p: Pick<Priced, "wholesalePricePaise" | "wholesaleMinQty">) =>
  typeof p.wholesalePricePaise === "number" && p.wholesalePricePaise > 0 && (p.wholesaleMinQty ?? 0) >= 1;

/** Smallest quantity that can be ordered. Wholesale-only products start at the wholesale minimum. */
export const minOrderQty = (p: Priced) => (hasRetail(p) ? 1 : hasWholesale(p) ? p.wholesaleMinQty! : 1);

/** Quantity decides the price: at or above the wholesale minimum → wholesale price per unit. */
export const tierFor = (p: Priced, qty: number): PriceTier => (hasWholesale(p) && qty >= p.wholesaleMinQty! ? "wholesale" : "retail");

/** Price per unit for this quantity, or null if this quantity can't be bought. */
export function unitPriceFor(p: Priced, qty: number): number | null {
  if (tierFor(p, qty) === "wholesale") return p.wholesalePricePaise!;
  return hasRetail(p) ? p.retailPricePaise! : null;
}

export const inStock = (p: Priced) => p.stock >= minOrderQty(p);
export const wholesaleInStock = (p: Priced) => hasWholesale(p) && p.stock >= p.wholesaleMinQty!;

/** Keeps a quantity inside [minimum order, stock]. */
export function clampQty(p: Priced, qty: number): number {
  const min = minOrderQty(p);
  const q = Number.isFinite(qty) ? Math.floor(qty) : min;
  return Math.max(min, Math.min(q, Math.max(p.stock, min)));
}

export type LineProblem = "below-min" | "over-stock" | "out-of-stock" | null;

export function lineProblem(p: Priced, qty: number): LineProblem {
  if (!inStock(p)) return "out-of-stock";
  if (qty < minOrderQty(p)) return "below-min";
  if (qty > p.stock) return "over-stock";
  return null;
}

export const priceKind = (p: Priced): "retail" | "wholesale" | "both" =>
  hasRetail(p) && hasWholesale(p) ? "both" : hasWholesale(p) ? "wholesale" : "retail";

/** Price used for sorting. */
export const sortPrice = (p: Priced, filter: "all" | "retail" | "wholesale" | "both" = "all") =>
  (filter === "wholesale" ? p.wholesalePricePaise : p.retailPricePaise) ?? p.wholesalePricePaise ?? p.retailPricePaise ?? 0;

/** The prices that count for the price-range filter under a given price type. */
export function pricesFor(p: Priced, filter: "all" | "retail" | "wholesale" | "both" = "all"): number[] {
  const list: (number | null)[] = filter === "retail" ? [p.retailPricePaise] : filter === "wholesale" ? [p.wholesalePricePaise] : [p.retailPricePaise, p.wholesalePricePaise];
  return list.filter((v): v is number => typeof v === "number" && v > 0);
}

/** Address as printed lines. Orders placed before profiles existed may not have an area or state. */
export function addressLines(a: { line1: string; area?: string; city: string; state?: string; pincode: string }): string[] {
  return [a.line1, a.area || "", `${[a.city, a.state].filter(Boolean).join(", ")} ${a.pincode}`].filter(Boolean);
}
