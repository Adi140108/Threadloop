"use client";
import { useEffect, useState } from "react";
import { doc, onSnapshot, type DocumentData, type Query } from "firebase/firestore";
import { db } from "@/lib/firebase/client";

export type WithId<T> = T & { id: string };

/** Live Firestore query. Pass null to skip (e.g. until signed in). */
export function useLiveQuery<T = DocumentData>(q: Query | null, deps: unknown[] = []) {
  const [data, setData] = useState<WithId<T>[] | null>(null);
  const [error, setError] = useState<string | null>(null);
  useEffect(() => {
    if (!q) {
      setData(null);
      return;
    }
    setError(null);
    return onSnapshot(
      q,
      (s) => setData(s.docs.map((d) => ({ id: d.id, ...(d.data() as T) }))),
      (e) => {
        console.warn("[firestore]", e.message);
        setError(e.code === "permission-denied" ? "You don't have access to this." : "Couldn't load this. Check your connection.");
        setData([]);
      },
    );
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, deps);
  return { data, error, loading: data === null && !error };
}

export function useLiveDoc<T = DocumentData>(path: string | null) {
  const [data, setData] = useState<WithId<T> | null | undefined>(undefined);
  useEffect(() => {
    if (!path) {
      setData(undefined);
      return;
    }
    return onSnapshot(
      doc(db, path),
      (s) => setData(s.exists() ? ({ id: s.id, ...(s.data() as T) } as WithId<T>) : null),
      () => setData(null),
    );
  }, [path]);
  return { data, loading: data === undefined };
}
