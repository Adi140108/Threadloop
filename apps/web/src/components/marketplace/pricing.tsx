"use client";
import { hasRetail, hasWholesale, tierFor, wholesaleInStock, type ProductDoc } from "@threadloop/shared";
import { perUnit, qtyLabel, rupees } from "@/lib/utils/format";

type P = Pick<ProductDoc, "retailPricePaise" | "wholesalePricePaise" | "wholesaleMinQty" | "unit" | "stock">;

/** Shows only the prices the admin entered. */
export function CardPrices({ p }: { p: P }) {
  return (
    <div className="grid gap-0.5">
      {hasRetail(p) && (
        <div className="flex items-baseline gap-1.5">
          <span className="figure text-[18px] font-medium">{rupees(p.retailPricePaise)}</span>
          <span className="text-xs text-muted">retail{p.unit === "kg" ? " / kg" : ""}</span>
        </div>
      )}
      {hasWholesale(p) && (
        <p className="text-xs leading-snug text-muted">
          <span className={`figure font-medium text-ink ${hasRetail(p) ? "text-[14px]" : "text-[18px]"}`}>{rupees(p.wholesalePricePaise)}</span> wholesale
          {p.unit === "kg" ? " / kg" : ""} <span className="whitespace-nowrap">· min {p.wholesaleMinQty}</span>
        </p>
      )}
    </div>
  );
}

/** Retail / Wholesale switch. Choosing Wholesale jumps to the minimum wholesale quantity. */
export function TierSwitch({ p, qty, onPick, small = false }: { p: P; qty: number; onPick: (qty: number) => void; small?: boolean }) {
  if (!hasRetail(p) || !hasWholesale(p)) return null;
  const tier = tierFor(p, qty);
  const wholesaleOk = wholesaleInStock(p);
  const options = [
    { id: "retail" as const, label: "Retail", sub: `${rupees(p.retailPricePaise)} each`, onClick: () => onPick(qty >= p.wholesaleMinQty! ? 1 : qty), disabled: false },
    {
      id: "wholesale" as const,
      label: "Wholesale",
      sub: wholesaleOk ? `${rupees(p.wholesalePricePaise)} each · ${p.wholesaleMinQty}+` : "Not enough stock",
      onClick: () => onPick(Math.max(qty, p.wholesaleMinQty!)),
      disabled: !wholesaleOk,
    },
  ];
  return (
    <div className="grid grid-cols-2 gap-2" role="radiogroup" aria-label="Price type">
      {options.map((o) => (
        <button
          key={o.id}
          type="button"
          role="radio"
          aria-checked={tier === o.id}
          disabled={o.disabled}
          onClick={o.onClick}
          className={`grid gap-0.5 rounded-sm text-left transition disabled:cursor-not-allowed disabled:opacity-50 ${small ? "px-2.5 py-1.5" : "px-3.5 py-2.5"} ${
            tier === o.id ? "bg-mint-50 shadow-[inset_0_0_0_2px_var(--color-green-700)]" : "shadow-[inset_0_0_0_1px_var(--color-line-strong)] hover:bg-paper"
          }`}
        >
          <span className={`font-semibold ${small ? "text-[13px]" : "text-sm"}`}>{o.label}</span>
          <span className={`figure text-muted ${small ? "text-[11px]" : "text-[13px]"}`}>{o.sub}</span>
        </button>
      ))}
    </div>
  );
}

/** One line telling the customer which price applies and what it takes to get wholesale. */
export function PriceHint({ p, qty }: { p: P; qty: number }) {
  if (!hasWholesale(p)) return null;
  if (tierFor(p, qty) === "wholesale")
    return (
      <p className="text-[13px] font-medium text-green-700">
        Wholesale price applied{hasRetail(p) ? ` — you save ${rupees((p.retailPricePaise! - p.wholesalePricePaise!) * qty)}` : ""}.
      </p>
    );
  if (!hasRetail(p) || !wholesaleInStock(p)) return null;
  const more = p.wholesaleMinQty! - qty;
  return (
    <p className="text-[13px] text-muted">
      Add {qtyLabel(more, p.unit)} more to get the wholesale price of {rupees(p.wholesalePricePaise)} per {perUnit(p.unit)}.
    </p>
  );
}
