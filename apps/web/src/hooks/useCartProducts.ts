"use client";
import {
  lineProblem,
  tierFor,
  unitPriceFor,
  type LineProblem,
  type PriceTier,
  type ProductDoc,
} from "@threadloop/shared";
import { useLiveProducts } from "./useShopData";
import { useCart } from "@/contexts/CartContext";

export type CartProduct = ProductDoc & { id: string };
export interface CartRow {
  productId: string;
  qty: number;
  p: CartProduct | null;
  tier: PriceTier;
  unitPrice: number | null;
  total: number;
  problem: LineProblem | "unavailable";
}

/** Joins cart lines with live product data (price, stock) and applies the retail/wholesale rule. */
export function useCartProducts() {
  const cart = useCart();
  // Live products from the shop's server; anything not in that list is no longer available.
  const { data: live } = useLiveProducts();
  const products: Record<string, CartProduct | null> = Object.fromEntries(cart.items.map((i) => [i.productId, live?.find((x) => x.id === i.productId) ?? null]));
  const rows: CartRow[] = cart.items.map(({ productId, qty }) => {
    const p = products[productId] ?? null;
    const unitPrice = p ? unitPriceFor(p, qty) : null;
    const problem = !p ? "unavailable" : lineProblem(p, qty);
    return { productId, qty, p, tier: p ? tierFor(p, qty) : "retail", unitPrice, total: (unitPrice ?? 0) * qty, problem };
  });
  const loading = !cart.ready || (cart.items.length > 0 && !live);
  const total = rows.filter((r) => !r.problem).reduce((a, r) => a + r.total, 0);
  return { ...cart, rows, loading, total, canCheckout: rows.length > 0 && rows.every((r) => !r.problem) };
}
