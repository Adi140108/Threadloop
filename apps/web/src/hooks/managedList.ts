"use client";
import { useEffect, useSyncExternalStore } from "react";

export interface Item {
  id: string;
  name: string;
}

/** One shared copy of an admin-managed list (categories, fabric types) for every screen that shows it. */
export function managedList(url: string, key: string) {
  let cache: Item[] | null = null;
  let loading: Promise<void> | null = null;
  const listeners = new Set<() => void>();
  const emit = () => listeners.forEach((l) => l());

  /** Fetches the list again (call after changing it). */
  const refresh = () => {
    loading = fetch(url, { cache: "no-store" })
      .then((r) => (r.ok ? r.json() : Promise.reject(new Error(key))))
      .then((j: Record<string, Item[]>) => {
        cache = j[key];
        emit();
      })
      .catch(() => {
        cache = cache ?? [];
        emit();
      });
    return loading;
  };

  const useItems = () => {
    const items = useSyncExternalStore(
      (l) => {
        listeners.add(l);
        return () => listeners.delete(l);
      },
      () => cache,
      () => null,
    );
    useEffect(() => {
      if (!loading) refresh();
    }, []);
    return items;
  };

  return { refresh, useItems };
}
