"use client";
import { useState } from "react";
import type { Item } from "@/hooks/managedList";
import { useToast } from "@/contexts/ToastContext";
import { api } from "@/lib/utils/api";
import { EmptyState, PageHeader, Sheet, SkeletonRows, Spinner } from "@/components/ui";

/**
 * Admin screen for a list that products use: add, rename, delete. Deleting one that products still
 * use asks which item to move them to.
 */
export function ManagedList({
  title,
  sub,
  noun,
  endpoint,
  items,
  refresh,
  used,
  schema,
  placeholder,
}: {
  title: string;
  sub: string;
  /** e.g. "category", "fabric type". */
  noun: string;
  endpoint: string;
  items: Item[] | null;
  refresh: () => Promise<unknown>;
  /** How many products use this item. */
  used: (item: Item) => number;
  /** Same name rule as the server. */
  schema: { safeParse: (v: unknown) => { success: boolean; data?: { name: string }; error?: { issues: { message: string }[] } } };
  placeholder: string;
}) {
  const toast = useToast();
  const [name, setName] = useState("");
  const [find, setFind] = useState("");
  const [error, setError] = useState("");
  const [editing, setEditing] = useState<Item | null>(null);
  const [removing, setRemoving] = useState<Item | null>(null);
  const [moveTo, setMoveTo] = useState("");
  const [busy, setBusy] = useState("");

  const products = (n: number) => `${n} product${n === 1 ? "" : "s"}`;
  const shown = (items || []).filter((i) => i.name.toLowerCase().includes(find.trim().toLowerCase()));

  async function run(key: string, fn: () => Promise<unknown>, ok: string) {
    setBusy(key);
    setError("");
    try {
      await fn();
      await refresh();
      toast(ok);
      return true;
    } catch (e) {
      setError((e as Error).message);
      toast((e as Error).message, { tone: "error" });
      return false;
    } finally {
      setBusy("");
    }
  }

  const check = (value: string) => {
    const r = schema.safeParse({ name: value });
    if (!r.success) setError(r.error!.issues[0].message);
    return r.success ? r.data!.name : null;
  };

  async function add(e: React.FormEvent) {
    e.preventDefault();
    const value = check(name);
    if (value && (await run("add", () => api(endpoint, { body: { name: value } }), `Added "${value}"`))) setName("");
  }

  async function rename(e: React.FormEvent) {
    e.preventDefault();
    if (!editing) return;
    const value = check(editing.name);
    if (value && (await run(editing.id, () => api(`${endpoint}/${editing.id}`, { method: "PATCH", body: { name: value } }), `Renamed to "${value}"`))) setEditing(null);
  }

  async function remove() {
    if (!removing) return;
    const q = used(removing) ? `?moveTo=${encodeURIComponent(moveTo)}` : "";
    if (await run(removing.id, () => api(`${endpoint}/${removing.id}${q}`, { method: "DELETE" }), `Deleted "${removing.name}"`)) setRemoving(null);
  }

  return (
    <>
      <PageHeader title={title} sub={sub} />
      <div className="grid gap-6 lg:grid-cols-[1fr_360px]">
        <div className="grid h-fit content-start gap-3">
          {(items?.length || 0) > 10 && (
            <input className="input" placeholder={`Search ${title.toLowerCase()}…`} value={find} onChange={(e) => setFind(e.target.value)} aria-label={`Search ${title.toLowerCase()}`} />
          )}
          <div className="card divide-y divide-line">
            {!items ? (
              <div className="p-4">
                <SkeletonRows />
              </div>
            ) : !shown.length ? (
              <div className="px-5">
                <EmptyState title={items.length ? "Nothing matches" : `No ${noun} yet`} text={items.length ? "Try another word." : "Add one to start."} />
              </div>
            ) : (
              shown.map((item) => (
                <div key={item.id} className="flex flex-wrap items-center gap-3 p-4">
                  {editing?.id === item.id ? (
                    <form onSubmit={rename} className="flex flex-1 flex-wrap gap-2">
                      <input className="input h-9 min-w-[180px] flex-1" autoFocus maxLength={60} value={editing.name} onChange={(e) => setEditing({ id: item.id, name: e.target.value })} aria-label={`New name for ${item.name}`} />
                      <button className="btn btn-primary btn-sm" disabled={busy === item.id}>
                        {busy === item.id && <Spinner />}
                        Save
                      </button>
                      <button type="button" className="btn btn-quiet btn-sm" onClick={() => setEditing(null)}>
                        Cancel
                      </button>
                    </form>
                  ) : (
                    <>
                      <span className="min-w-0 flex-1">
                        <b className="font-medium">{item.name}</b>
                        <span className="figure block text-xs text-muted">{products(used(item))}</span>
                      </span>
                      <button
                        className="btn btn-quiet btn-sm"
                        onClick={() => {
                          setError("");
                          setEditing(item);
                        }}
                      >
                        Edit
                      </button>
                      <button
                        className="btn btn-quiet btn-sm text-problem"
                        onClick={() => {
                          setRemoving(item);
                          setMoveTo("");
                        }}
                      >
                        Delete
                      </button>
                    </>
                  )}
                </div>
              ))
            )}
          </div>
        </div>
        {/* First on phones, so adding doesn't mean scrolling past a long list. */}
        <form onSubmit={add} className="card order-first grid h-fit gap-3 p-5 lg:order-none lg:sticky lg:top-6">
          <h2 className="font-semibold">Add {noun}</h2>
          <input
            className="input"
            placeholder={placeholder}
            maxLength={60}
            value={name}
            onChange={(e) => {
              setName(e.target.value);
              setError("");
            }}
            aria-label={`New ${noun} name`}
          />
          {error && (
            <p className="err" role="alert">
              {error}
            </p>
          )}
          <button className="btn btn-primary" disabled={busy === "add" || !name.trim()}>
            {busy === "add" && <Spinner />}
            Add {noun}
          </button>
        </form>
      </div>

      <Sheet open={!!removing} onClose={() => setRemoving(null)} title={removing ? `Delete "${removing.name}"?` : ""}>
        {removing && (
          <div className="grid gap-4 text-sm">
            {used(removing) ? (
              <label className="grid gap-1.5">
                <span>
                  {products(used(removing))} use this {noun}. Move them to:
                </span>
                <select className="input" value={moveTo} onChange={(e) => setMoveTo(e.target.value)}>
                  <option value="">Choose a {noun}</option>
                  {(items || [])
                    .filter((i) => i.id !== removing.id)
                    .map((i) => (
                      <option key={i.id} value={i.id}>
                        {i.name}
                      </option>
                    ))}
                </select>
              </label>
            ) : (
              <p>No products use it. It will disappear from the product form.</p>
            )}
            <button className="btn btn-danger" disabled={!!busy || (!!used(removing) && !moveTo)} onClick={remove}>
              {busy === removing.id && <Spinner />}
              Delete {noun}
            </button>
          </div>
        )}
      </Sheet>
    </>
  );
}
