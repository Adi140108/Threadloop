"use client";
import { useEffect, useRef, type ReactNode } from "react";
import { MATERIAL_BY_ID, STATUS_CHIP, type MaterialKey } from "@threadloop/shared";

export function StatusChip({ kind, status }: { kind: "product" | "order" | "payment"; status: string }) {
  const s = STATUS_CHIP[`${kind}:${status}`] || { label: status, tone: "idle" };
  return <span className={`st st-${s.tone}`}>{s.label}</span>;
}

/** DESIGN.md §2.2 material chip: tint + dye text + dye dot. */
export function MaterialChip({ id, small = false }: { id: MaterialKey; small?: boolean }) {
  const m = MATERIAL_BY_ID[id] || MATERIAL_BY_ID.other;
  return (
    <span
      className={`inline-flex items-center gap-1.5 rounded-full font-medium whitespace-nowrap ${small ? "h-5 px-2 text-[11px]" : "h-[26px] px-2.5 text-[13px]"}`}
      style={{ background: m.tint, color: m.text }}
    >
      <i className="inline-block h-2 w-2 rounded-full" style={{ background: m.fill }} />
      {m.short}
    </span>
  );
}

export function PageHeader({ title, sub, actions }: { title: string; sub?: ReactNode; actions?: ReactNode }) {
  return (
    <div className="mb-6 flex flex-wrap items-end justify-between gap-4">
      <div className="min-w-0">
        <h1 className="text-[26px] font-semibold leading-tight tracking-[-0.02em]">{title}</h1>
        {sub && <p className="mt-1 text-[15px] text-muted">{sub}</p>}
      </div>
      {actions && <div className="flex flex-wrap gap-2">{actions}</div>}
    </div>
  );
}

export function Stat({ label, value, sub }: { label: string; value: ReactNode; sub?: ReactNode }) {
  return (
    <div className="min-w-0">
      <div className="text-[13px] text-muted">{label}</div>
      <div className="figure mt-1 text-[26px] font-medium leading-tight">{value}</div>
      {sub && <div className="mt-0.5 text-[13px] text-muted">{sub}</div>}
    </div>
  );
}

export function EmptyState({ title, text, action }: { title: string; text: string; action?: ReactNode }) {
  return (
    <div className="flex items-start gap-4 py-6">
      <svg width="40" height="54" viewBox="0 0 72 96" aria-hidden="true" className="shrink-0">
        <path d="M24 12 H48 L64 84 H8 Z" fill="#E8A317" />
        <path d="M29 4 H43 L45 12 H27 Z" fill="#E2DCCB" />
        <g stroke="#fff" strokeOpacity=".35" strokeWidth="1.4">
          {[26, 36, 46, 56, 66, 76].map((y) => (
            <path key={y} d={`M${24 - (y - 12) / 4.5} ${y} H${48 + (y - 12) / 4.5}`} />
          ))}
        </g>
      </svg>
      <div className="grid gap-1.5">
        <b className="font-semibold">{title}</b>
        <p className="max-w-[46ch] text-sm text-muted">{text}</p>
        {action && <div className="mt-1">{action}</div>}
      </div>
    </div>
  );
}

export function SkeletonRows({ rows = 3 }: { rows?: number }) {
  return (
    <div className="grid gap-3" aria-busy="true" aria-label="Loading">
      {Array.from({ length: rows }).map((_, i) => (
        <div key={i} className="skeleton h-14" />
      ))}
    </div>
  );
}

export function Spinner() {
  return <span className="inline-block h-4 w-4 animate-spin rounded-full border-2 border-current border-r-transparent" aria-hidden="true" />;
}

/** Bottom sheet on mobile, dialog on desktop. Esc / backdrop closes, focus moves inside. */
export function Sheet({ open, onClose, title, children }: { open: boolean; onClose: () => void; title: string; children: ReactNode }) {
  const ref = useRef<HTMLDivElement>(null);
  const close = useRef(onClose);
  close.current = onClose;
  useEffect(() => {
    if (!open) return;
    const k = (e: KeyboardEvent) => e.key === "Escape" && close.current();
    window.addEventListener("keydown", k);
    ref.current?.querySelector<HTMLElement>("input,select,textarea,button")?.focus();
    return () => window.removeEventListener("keydown", k);
  }, [open]);
  if (!open) return null;
  return (
    <div className="fixed inset-0 z-40 flex items-end justify-center bg-ink/35 sm:items-center sm:p-6" onMouseDown={(e) => e.target === e.currentTarget && onClose()}>
      <div
        ref={ref}
        role="dialog"
        aria-modal="true"
        aria-label={title}
        className="anim-rise max-h-[92vh] w-full max-w-lg overflow-auto rounded-t-[20px] bg-white p-5 shadow-[0_12px_32px_rgb(15_26_20/.14)] sm:rounded-[20px]"
      >
        <div className="mx-auto mb-3 h-1 w-9 rounded bg-line sm:hidden" />
        <div className="mb-4 flex items-center justify-between gap-4">
          <h2 className="text-lg font-semibold">{title}</h2>
          <button className="btn btn-quiet btn-sm" onClick={onClose} type="button">
            Close
          </button>
        </div>
        {children}
      </div>
    </div>
  );
}

/** Labelled form field with help text or an error. */
export function Field({ label, help, error, required, children, id }: { label: string; help?: string; error?: string; required?: boolean; children: ReactNode; id?: string }) {
  return (
    <div className="grid content-start gap-1.5">
      <label className="label" htmlFor={id}>
        {label}
        {required && <span className="text-problem"> *</span>}
      </label>
      {children}
      {error ? (
        <span className="err" role="alert">
          {error}
        </span>
      ) : help ? (
        <span className="help">{help}</span>
      ) : null}
    </div>
  );
}
