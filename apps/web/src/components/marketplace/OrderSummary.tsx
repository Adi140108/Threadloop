import type { ReactNode } from "react";
import { DELIVERY_NOTE } from "@threadloop/shared";
import { rupees } from "@/lib/utils/format";

/** DESIGN.md "Weigh slip": a printed-receipt block that shows the sum. Delivery is informed separately. */
export function OrderSummary({
  lines,
  total,
  children,
}: {
  lines?: { key: string; label: ReactNode; amount: number }[];
  total: number;
  children?: ReactNode;
}) {
  return (
    <aside className="h-fit lg:sticky lg:top-20">
      <div className="slip">
        <h2 className="mb-3 text-[13px] font-medium text-muted">Order summary</h2>
        {lines && (
          <ul className="mb-3 grid gap-2 border-b border-line pb-3 text-sm">
            {lines.map((l) => (
              <li key={l.key} className="flex justify-between gap-3">
                <span className="min-w-0">{l.label}</span>
                <span className="figure shrink-0">{rupees(l.amount)}</span>
              </li>
            ))}
          </ul>
        )}
        <dl className="grid grid-cols-[1fr_auto] gap-y-1.5 text-sm">
          <dt className="text-muted">Subtotal</dt>
          <dd className="figure m-0">{rupees(total)}</dd>
          <dt className="text-muted">Delivery &amp; other charges</dt>
          <dd className="m-0 text-muted">Informed separately</dd>
        </dl>
        <div className="mt-3 flex items-baseline justify-between border-t-[1.5px] border-dashed border-line-strong pt-3">
          <span className="font-medium">To pay now</span>
          <span className="figure text-2xl font-medium">{rupees(total)}</span>
        </div>
        <p className="mt-3 rounded-sm bg-mint-50 px-2.5 py-2 text-[13px] text-green-700">{DELIVERY_NOTE}</p>
      </div>
      {children && <div className="mt-4 grid gap-2">{children}</div>}
    </aside>
  );
}
