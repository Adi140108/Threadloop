"use client";
import { useEffect, useState } from "react";
import { doc, onSnapshot } from "firebase/firestore";
import {
  COL,
  lineProblem,
  tierFor,
  unitPriceFor,
  type LineProblem,
  type PriceTier,
  type ProductDoc,
} from "@threadloop/shared";
import { db } from "@/lib/firebase/client";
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
  const [products, setProducts] = useState<Record<string, CartProduct | null>>({});
  const ids = cart.items.map((i) => i.productId).sort().join(",");

  useEffect(() => {
    const list = ids ? ids.split(",") : [];
    const unsubs = list.map((id) =>
      onSnapshot(
        doc(db, COL.products, id),
        (s) => {
          const data = s.exists() ? (s.data() as ProductDoc) : null;
          setProducts((m) => ({ ...m, [id]: data && data.status === "live" ? { id, ...data } : null }));
        },
        () => setProducts((m) => ({ ...m, [id]: null })),
      ),
    );
    return () => unsubs.forEach((u) => u());
  }, [ids]);

  const rows: CartRow[] = cart.items.map(({ productId, qty }) => {
    const p = products[productId] ?? null;
    const unitPrice = p ? unitPriceFor(p, qty) : null;
    const problem = !p ? "unavailable" : lineProblem(p, qty);
    return { productId, qty, p, tier: p ? tierFor(p, qty) : "retail", unitPrice, total: (unitPrice ?? 0) * qty, problem };
  });
  const loading = !cart.ready || cart.items.some((i) => !(i.productId in products));
  const total = rows.filter((r) => !r.problem).reduce((a, r) => a + r.total, 0);
  return { ...cart, rows, loading, total, canCheckout: rows.length > 0 && rows.every((r) => !r.problem) };
}
