"use client";
import { useMemo } from "react";
import { useAllProducts } from "./useShopData";

/** Product id → batch ID, for admin screens only (read through the shop's server). */
export function useBatchIds() {
  const { data } = useAllProducts();
  return useMemo(() => Object.fromEntries((data || []).map((d) => [d.id, d.batchId])) as Record<string, string>, [data]);
}
