"use client";
import { useEffect, useReducer } from "react";
import { onAuthStateChanged } from "firebase/auth";
import { auth } from "@/lib/firebase/client";
import { api } from "@/lib/utils/api";

/**
 * Reads shop data through the shop's own server (/api/...), never straight from Firestore, so the
 * website keeps working whatever Firestore rules other apps in this shared project deploy.
 * Each path is fetched once and shared by every component showing it, refreshed every few seconds
 * while the tab is visible, when you come back to the tab, and right after changes (refreshServer).
 */
type Entry = { data?: unknown; error: string | null; loading?: Promise<void>; listeners: Set<() => void> };
const store = new Map<string, Entry>();

let uid: string | null | undefined;
const authReady = new Promise<void>((resolve) => {
  onAuthStateChanged(auth, (u) => {
    const next = u?.uid ?? null;
    if (uid !== undefined && next !== uid) {
      // Someone else signed in: forget the previous person's data and reload what's on screen.
      for (const [k, e] of store) {
        e.data = undefined;
        e.error = null;
        if (e.listeners.size) load(k);
        else store.delete(k);
      }
    }
    uid = next;
    resolve();
  });
});

const entry = (k: string) => {
  let e = store.get(k);
  if (!e) store.set(k, (e = { error: null, listeners: new Set() }));
  return e;
};

function load(k: string) {
  const e = entry(k);
  e.loading ??= authReady
    .then(() => api(k))
    .then((d) => {
      e.data = d;
      e.error = null;
    })
    .catch((err: Error & { status?: number }) => {
      e.error = err.message || "Couldn't load this. Check your connection.";
      if (e.data === undefined) e.data = null;
    })
    .finally(() => {
      e.loading = undefined;
      e.listeners.forEach((l) => l());
    });
  return e.loading;
}

/** Fetch again now (e.g. after adding or changing something). Pass a path prefix to limit it. */
export function refreshServer(prefix = "/api/") {
  return Promise.all([...store.keys()].filter((k) => k.startsWith(prefix)).map(load));
}

/** `data` is undefined while loading the first time; `error` is a message to show. */
export function useServer<T>(path: string | null, every = 8000) {
  const [, bump] = useReducer((x: number) => x + 1, 0);
  useEffect(() => {
    if (!path) return;
    const e = entry(path);
    e.listeners.add(bump);
    load(path);
    const t = setInterval(() => {
      if (!document.hidden) load(path);
    }, every);
    const back = () => load(path);
    window.addEventListener("focus", back);
    return () => {
      e.listeners.delete(bump);
      clearInterval(t);
      window.removeEventListener("focus", back);
    };
  }, [path, every]);
  const e = path ? store.get(path) : undefined;
  return { data: (e?.data ?? undefined) as T | undefined, error: e?.error ?? null, loading: !!path && e?.data === undefined };
}
