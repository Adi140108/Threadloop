"use client";
import { useMemo } from "react";
import { collection, query } from "firebase/firestore";
import { COL, type ProductPrivateDoc } from "@threadloop/shared";
import { db } from "@/lib/firebase/client";
import { useLiveQuery } from "./useLive";

/** Admin only: product ID → batch ID. */
export function useBatchIds() {
  const { data } = useLiveQuery<ProductPrivateDoc>(useMemo(() => query(collection(db, COL.productPrivate)), []));
  return useMemo(() => Object.fromEntries((data || []).map((d) => [d.id, d.batchId])) as Record<string, string>, [data]);
}
