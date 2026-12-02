"use client";
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from "react";
import { MAX_QTY } from "@threadloop/shared";
import { api } from "@/lib/utils/api";
import { useAuth } from "./AuthContext";

export interface CartLine {
  productId: string;
  qty: number;
}
interface CartState {
  items: CartLine[];
  count: number;
  add: (productId: string, qty: number) => void;
  setQty: (productId: string, qty: number) => void;
  remove: (productId: string) => void;
  ready: boolean;
}

const KEY = "tlshop_cart";
const Ctx = createContext<CartState | null>(null);
const clean = (items: unknown): CartLine[] =>
  Array.isArray(items)
    ? items
        .filter((l) => l && typeof l.productId === "string" && Number.isInteger(l.qty) && l.qty > 0)
        .map((l) => ({ productId: l.productId, qty: Math.min(l.qty, MAX_QTY) }))
    : [];

function readLocal(): CartLine[] {
  try {
    return clean(JSON.parse(localStorage.getItem(KEY) || "[]"));
  } catch {
    return [];
  }
}
function writeLocal(items: CartLine[]) {
  try {
    localStorage.setItem(KEY, JSON.stringify(items));
  } catch {}
}
function merge(a: CartLine[], b: CartLine[]) {
  const m = new Map<string, number>();
  for (const l of [...a, ...b]) m.set(l.productId, Math.min(MAX_QTY, (m.get(l.productId) || 0) + l.qty));
  return [...m].map(([productId, qty]) => ({ productId, qty }));
}

/**
 * Guests keep the cart in the browser; signed-in customers keep it on the shop's server (never read
 * straight from Firestore). Guest items merge in on sign-in.
 * Only product IDs and quantities are stored — the price (retail or wholesale) always comes from the product.
 */
export function CartProvider({ children }: { children: ReactNode }) {
  const { user, loading } = useAuth();
  const [items, setItems] = useState<CartLine[]>([]);
  const [ready, setReady] = useState(false);
  const uidRef = useRef<string | null>(null);

  // Writes go out one after another, so a slow request can never overwrite a newer cart.
  const pending = useRef<Promise<unknown>>(Promise.resolve());
  const writes = useRef(0);
  const put = useCallback((next: CartLine[]) => {
    writes.current++;
    pending.current = pending.current
      .then(() => api("/api/cart", { method: "PUT", body: { items: next } }))
      .catch(() => {})
      .finally(() => writes.current--);
    return pending.current;
  }, []);

  useEffect(() => {
    if (loading) return;
    if (!user) {
      uidRef.current = null;
      setItems(readLocal());
      setReady(true);
      return;
    }
    uidRef.current = user.uid;
    setReady(false);
    let cancelled = false;
    const fetchCart = () =>
      api<{ items: CartLine[] }>("/api/cart")
        .then((r) => clean(r.items))
        .catch(() => null);
    (async () => {
      let saved = (await fetchCart()) ?? [];
      const guest = readLocal();
      if (guest.length) {
        saved = merge(saved, guest);
        await put(saved);
        writeLocal([]);
      }
      if (cancelled) return;
      setItems(saved);
      setReady(true);
    })();
    // Pick up changes made elsewhere (another tab, or the cart emptied after payment).
    const sync = () => {
      if (document.hidden || writes.current) return;
      fetchCart().then((r) => {
        if (r && !cancelled && !writes.current) setItems((cur) => (JSON.stringify(cur) === JSON.stringify(r) ? cur : r));
      });
    };
    const t = setInterval(sync, 15000);
    window.addEventListener("focus", sync);
    return () => {
      cancelled = true;
      clearInterval(t);
      window.removeEventListener("focus", sync);
    };
  }, [user, loading, put]);

  const save = useCallback(
    (next: CartLine[]) => {
      setItems(next);
      if (uidRef.current) put(next);
      else writeLocal(next);
    },
    [put],
  );

  const value = useMemo<CartState>(
    () => ({
      items,
      ready,
      count: items.length,
      add: (productId, qty) => {
        if (uidRef.current && !ready) {
          // The saved cart hasn't loaded yet: add to what's on the server instead of replacing it.
          api<{ items: CartLine[] }>("/api/cart")
            .then((r) => put(merge(clean(r.items), [{ productId, qty }])))
            .catch(() => {});
          return;
        }
        save(merge(items, [{ productId, qty }]));
      },
      setQty: (productId, qty) =>
        save(qty <= 0 ? items.filter((l) => l.productId !== productId) : items.map((l) => (l.productId === productId ? { ...l, qty: Math.min(MAX_QTY, qty) } : l))),
      remove: (productId) => save(items.filter((l) => l.productId !== productId)),
    }),
    [items, ready, save, put],
  );
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>;
}

export function useCart() {
  const v = useContext(Ctx);
  if (!v) throw new Error("useCart outside CartProvider");
  return v;
}
