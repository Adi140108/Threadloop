"use client";
import { useEffect, useId, useRef, useState } from "react";
import { Spinner } from "./index";

export interface Option {
  value: string;
  label: string;
}

/** A dropdown you can type in to search. With onCreate, a new entry can be added from what you typed. */
export function SearchSelect({
  id,
  value,
  options,
  onChange,
  onCreate,
  placeholder,
  invalid,
  createHint,
}: {
  id: string;
  value: string;
  options: Option[];
  onChange: (value: string) => void;
  /** Returns the value to select (e.g. the new category id). */
  onCreate?: (label: string) => Promise<string> | string;
  placeholder: string;
  invalid?: boolean;
  /** Shown at the bottom of the open list, before anything is typed. */
  createHint?: string;
}) {
  const [open, setOpen] = useState(false);
  const [q, setQ] = useState("");
  const [hi, setHi] = useState(0);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const listId = useId();
  const input = useRef<HTMLInputElement>(null);
  const list = useRef<HTMLUListElement>(null);

  const term = q.trim().toLowerCase();
  const filtered = options.filter((o) => o.label.toLowerCase().includes(term));
  const canCreate = !!onCreate && term.length >= 2 && !options.some((o) => o.label.toLowerCase() === term);
  const rows = [...filtered.map((o) => ({ ...o, create: false })), ...(canCreate ? [{ value: q.trim(), label: q.trim(), create: true }] : [])];
  const selected = options.find((o) => o.value === value)?.label ?? value;

  useEffect(() => setHi(0), [q, open]);
  useEffect(() => {
    list.current?.querySelector<HTMLElement>(`[data-i="${hi}"]`)?.scrollIntoView({ block: "nearest" });
  }, [hi]);

  const close = () => {
    setOpen(false);
    setQ("");
  };
  async function pick(row: (typeof rows)[number]) {
    setError("");
    if (!row.create) {
      onChange(row.value);
      close();
      input.current?.blur();
      return;
    }
    setBusy(true);
    try {
      onChange(await onCreate!(row.value));
      close();
      input.current?.blur();
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="relative">
      <input
        ref={input}
        id={id}
        role="combobox"
        aria-expanded={open}
        aria-controls={listId}
        aria-autocomplete="list"
        aria-invalid={invalid}
        autoComplete="off"
        className="input pr-9"
        placeholder={open && selected ? selected : placeholder}
        value={open ? q : selected}
        onFocus={() => setOpen(true)}
        onClick={() => setOpen(true)}
        onBlur={close}
        onChange={(e) => {
          setOpen(true);
          setQ(e.target.value);
        }}
        onKeyDown={(e) => {
          if (e.key === "ArrowDown") {
            e.preventDefault();
            setOpen(true);
            setHi((h) => Math.min(h + 1, rows.length - 1));
          } else if (e.key === "ArrowUp") {
            e.preventDefault();
            setHi((h) => Math.max(h - 1, 0));
          } else if (e.key === "Enter") {
            e.preventDefault();
            if (open && rows[hi]) pick(rows[hi]);
          } else if (e.key === "Escape") {
            close();
          }
        }}
      />
      <span className="pointer-events-none absolute right-3 top-1/2 -translate-y-1/2 text-muted">
        {busy ? (
          <Spinner />
        ) : (
          <svg width="12" height="8" viewBox="0 0 12 8" aria-hidden="true">
            <path d="M1 1l5 5 5-5" fill="none" stroke="currentColor" strokeWidth="1.6" />
          </svg>
        )}
      </span>
      {open && (
        <ul ref={list} id={listId} role="listbox" className="absolute inset-x-0 top-[calc(100%+4px)] z-30 m-0 max-h-60 list-none overflow-auto rounded-sm bg-white p-1 shadow-[0_12px_32px_rgb(15_26_20/.16),0_0_0_1px_var(--color-line)]">
          {rows.map((r, i) => (
            <li
              key={(r.create ? "new:" : "") + r.value}
              data-i={i}
              role="option"
              aria-selected={r.value === value && !r.create}
              onMouseDown={(e) => e.preventDefault()}
              onClick={() => pick(r)}
              onMouseEnter={() => setHi(i)}
              className={`flex cursor-pointer items-center justify-between gap-2 rounded-[6px] px-3 py-2 text-sm ${i === hi ? "bg-mint-50" : ""} ${r.value === value && !r.create ? "font-semibold text-green-700" : ""}`}
            >
              {r.create ? (
                <span>
                  Add “<b>{r.label}</b>”
                </span>
              ) : (
                r.label
              )}
              {r.value === value && !r.create && <span aria-hidden="true">✓</span>}
            </li>
          ))}
          {!rows.length && <li className="px-3 py-2 text-sm text-muted">No matches</li>}
          {createHint && !term && (
            <li role="presentation" className="sticky bottom-0 border-t border-line bg-white px-3 py-2 text-xs text-muted" onMouseDown={(e) => e.preventDefault()}>
              {createHint}
            </li>
          )}
        </ul>
      )}
      {error && (
        <span className="err mt-1 block" role="alert">
          {error}
        </span>
      )}
    </div>
  );
}
