"use client";
import { useEffect, useState } from "react";

/**
 * − [typed quantity] +. Only positive whole numbers can be typed; 0 or empty puts the old value back.
 * Typed values apply on Enter or when leaving the box, kept inside [min, max].
 * With onRemove, the minus button at the minimum becomes "remove from cart".
 */
export function QtyStepper({
  value,
  min,
  max,
  onChange,
  onRemove,
  small = false,
  block = false,
  disabled = false,
}: {
  value: number;
  min: number;
  max: number;
  onChange: (v: number) => void;
  onRemove?: () => void;
  small?: boolean;
  /** Stretch to the full width of the container (product cards). */
  block?: boolean;
  disabled?: boolean;
}) {
  const [draft, setDraft] = useState(String(value));
  useEffect(() => setDraft(String(value)), [value]);
  const top = Math.max(max, min);

  const apply = (v: number) => {
    const c = Math.max(min, Math.min(top, v));
    setDraft(String(c));
    if (c !== value) onChange(c);
  };
  const commit = () => {
    const v = Number(draft);
    if (!Number.isInteger(v) || v < 1) return setDraft(String(value));
    apply(v);
  };

  const atMin = value <= min;
  const removes = atMin && !!onRemove;
  const h = small ? "h-9" : "h-11";
  const btn = "grid h-full place-items-center text-lg leading-none hover:bg-paper disabled:text-line-strong disabled:hover:bg-transparent";

  return (
    <div
      className={`${block ? "grid w-full grid-cols-[44px_1fr_44px]" : "inline-grid grid-cols-[40px_76px_40px]"} ${h} items-center rounded-sm bg-white shadow-[inset_0_0_0_1.5px_var(--color-green-700)]`}
    >
      <button
        type="button"
        className={`${btn} rounded-l-sm ${removes ? "text-problem" : "text-green-700"}`}
        onClick={() => (removes ? onRemove!() : apply(value - 1))}
        disabled={disabled || (atMin && !onRemove)}
        aria-label={removes ? "Remove from cart" : "Decrease quantity"}
      >
        {removes ? (
          <svg width="16" height="16" viewBox="0 0 24 24" aria-hidden="true">
            <path d="M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" />
          </svg>
        ) : (
          "−"
        )}
      </button>
      <input
        className="figure h-full w-full min-w-0 bg-transparent text-center font-medium outline-none focus:bg-mint-50"
        inputMode="numeric"
        pattern="[1-9][0-9]*"
        aria-label="Quantity"
        value={draft}
        disabled={disabled}
        onFocus={(e) => e.target.select()}
        onChange={(e) => setDraft(e.target.value.replace(/\D/g, "").replace(/^0+/, "").slice(0, 6))}
        onBlur={commit}
        onKeyDown={(e) => {
          if (e.key === "Enter") {
            e.preventDefault();
            commit();
          }
        }}
      />
      <button type="button" className={`${btn} rounded-r-sm text-green-700`} onClick={() => apply(value + 1)} disabled={disabled || value >= top} aria-label="Increase quantity">
        +
      </button>
    </div>
  );
}
