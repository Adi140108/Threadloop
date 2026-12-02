"use client";
import type { OrderDoc, ProductDoc } from "@threadloop/shared";
import { useServer } from "./useServer";
import type { WithId } from "./useLive";

export type Product = WithId<ProductDoc>;
export type AdminProduct = Product & { batchId: string };
export type Order = WithId<OrderDoc>;

/** Same shape the pages used before: data is null while loading. */
const out = <T,>(r: { data: T | undefined; error: string | null }) => ({ data: r.data === undefined ? null : r.data, error: r.error });

/** Live products, for the shop. */
export function useLiveProducts() {
  const r = useServer<{ products: Product[] }>("/api/products");
  return out({ data: r.data?.products ?? (r.error ? [] : undefined), error: r.error });
}

/** Every product with its batch ID (admin only). */
export function useAllProducts() {
  const r = useServer<{ products: AdminProduct[] }>("/api/products?all=1");
  return out({ data: r.data?.products ?? (r.error ? [] : undefined), error: r.error });
}

/** One product. `data` is null if it doesn't exist or isn't available; `loading` until known. */
export function useProduct<T extends Product = Product>(id: string | null) {
  const r = useServer<{ product: T }>(id ? `/api/products/${id}` : null);
  return { data: r.data?.product ?? null, loading: !!id && r.data === undefined && !r.error };
}

/** Orders: the signed-in customer's own, or every order for the admin. */
export function useOrders(scope: "mine" | "all" | null) {
  const r = useServer<{ orders: Order[] }>(scope ? (scope === "all" ? "/api/orders?all=1" : "/api/orders") : null);
  return out({ data: r.data?.orders ?? (r.error ? [] : undefined), error: r.error });
}

/** One order (its buyer or the admin). */
export function useOrder(id: string | null) {
  const r = useServer<{ order: Order }>(id ? `/api/orders/${id}` : null, 4000);
  return { data: r.data?.order ?? null, loading: !!id && r.data === undefined && !r.error };
}
