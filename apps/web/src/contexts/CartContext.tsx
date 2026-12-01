"use client";
import { createContext, useCallback, useContext, useEffect, useMemo, useRef, useState, type ReactNode } from "react";
import { doc, getDoc, onSnapshot, setDoc } from "firebase/firestore";
import { COL, MAX_QTY } from "@threadloop/shared";
import { db } from "@/lib/firebase/client";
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
 * Guests keep the cart in the browser; signed-in customers keep it in Firestore. Guest items merge in on sign-in.
 * Only product IDs and quantities are stored — the price (retail or wholesale) always comes from the product.
 */
export function CartProvider({ children }: { children: ReactNode }) {
  const { user, loading } = useAuth();
  const [items, setItems] = useState<CartLine[]>([]);
  const [ready, setReady] = useState(false);
  const uidRef = useRef<string | null>(null);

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
    const ref = doc(db, COL.carts, user.uid);
    let unsub = () => {};
    let cancelled = false;
    (async () => {
      const guest = readLocal();
      if (guest.length) {
        const cur = await getDoc(ref).catch(() => null);
        await setDoc(ref, { items: merge(clean(cur?.data()?.items), guest), updatedAt: Date.now() }).catch(() => {});
        writeLocal([]);
      }
      if (cancelled) return;
      unsub = onSnapshot(
        ref,
        (s) => {
          setItems(clean(s.data()?.items));
          setReady(true);
        },
        () => setReady(true),
      );
    })();
    return () => {
      cancelled = true;
      unsub();
    };
  }, [user, loading]);

  const save = useCallback((next: CartLine[]) => {
    setItems(next);
    if (uidRef.current) setDoc(doc(db, COL.carts, uidRef.current), { items: next, updatedAt: Date.now() }).catch(() => {});
    else writeLocal(next);
  }, []);

  const value = useMemo<CartState>(
    () => ({
      items,
      ready,
      count: items.length,
      add: (productId, qty) => {
        const uid = uidRef.current;
        if (uid && !ready) {
          // The saved cart hasn't loaded yet: add to what's on the server instead of replacing it.
          const ref = doc(db, COL.carts, uid);
          getDoc(ref)
            .then((cur) => setDoc(ref, { items: merge(clean(cur.data()?.items), [{ productId, qty }]), updatedAt: Date.now() }))
            .catch(() => {});
          return;
        }
        save(merge(items, [{ productId, qty }]));
      },
      setQty: (productId, qty) =>
        save(qty <= 0 ? items.filter((l) => l.productId !== productId) : items.map((l) => (l.productId === productId ? { ...l, qty: Math.min(MAX_QTY, qty) } : l))),
      remove: (productId) => save(items.filter((l) => l.productId !== productId)),
    }),
    [items, ready, save],
  );
  return <Ctx.Provider value={value}>{children}</Ctx.Provider>;
}

export function useCart() {
  const v = useContext(Ctx);
  if (!v) throw new Error("useCart outside CartProvider");
  return v;
}
