"use client";
import { useMemo, useState } from "react";
import { collection, query } from "firebase/firestore";
import { addressLines, COL, DELIVERY_NOTE, type OrderDoc, type OrderStatus } from "@threadloop/shared";
import { db } from "@/lib/firebase/client";
import { useLiveQuery } from "@/hooks/useLive";
import { useBatchIds } from "@/hooks/useBatchIds";
import { useToast } from "@/contexts/ToastContext";
import { useConfirm } from "@/contexts/ConfirmContext";
import { api } from "@/lib/utils/api";
import { date, qtyLabel, rupees } from "@/lib/utils/format";
import { downloadReceipt } from "@/lib/utils/receipt";
import { EmptyState, PageHeader, Sheet, SkeletonRows, Spinner, StatusChip } from "@/components/ui";

const TABS: { id: OrderStatus | "all"; label: string }[] = [
  { id: "confirmed", label: "New · to ship" },
  { id: "shipped", label: "Shipped" },
  { id: "delivered", label: "Delivered" },
  { id: "pending", label: "Awaiting payment" },
  { id: "cancelled", label: "Cancelled" },
  { id: "all", label: "All" },
];

export default function Orders() {
  const { data, error } = useLiveQuery<OrderDoc>(useMemo(() => query(collection(db, COL.orders)), []));
  const batches = useBatchIds();
  const [tab, setTab] = useState<OrderStatus | "all">("confirmed");
  const [openId, setOpenId] = useState<string | null>(null);
  const [tracking, setTracking] = useState("");
  const [busy, setBusy] = useState("");
  const toast = useToast();
  const confirm = useConfirm();
  const list = (data || []).filter((o) => tab === "all" || o.status === tab).sort((a, b) => b.createdAt - a.createdAt);
  const open = (data || []).find((o) => o.id === openId) || null;

  async function run(key: string, fn: () => Promise<unknown>, msg?: string) {
    setBusy(key);
    try {
      await fn();
      if (msg) toast(msg);
    } catch (e) {
      toast((e as Error).message, { tone: "error" });
    } finally {
      setBusy("");
    }
  }
  const update = (body: Record<string, unknown>, msg: string) => run(String(body.status), () => api(`/api/orders/${openId}/status`, { body }), msg);

  return (
    <>
      <PageHeader title="Orders" sub="Paid orders arrive here as soon as the customer pays. Ship them, add tracking, or cancel (stock goes back)." />
      <div className="-mx-4 mb-4 flex gap-2 overflow-x-auto px-4 pb-1 sm:mx-0 sm:flex-wrap sm:px-0">
        {TABS.map((t) => (
          <button key={t.id} className="choice h-9 shrink-0 whitespace-nowrap" aria-pressed={tab === t.id} onClick={() => setTab(t.id)}>
            {t.label} <span className="figure text-xs text-muted">{(data || []).filter((o) => t.id === "all" || o.status === t.id).length}</span>
          </button>
        ))}
      </div>
      {error && <p className="banner banner-problem mb-4">{error}</p>}
      {/* Phones: tap an order card to open it. */}
      {!!list.length && (
        <ul className="grid gap-3 md:hidden">
          {list.map((o) => (
            <li key={o.id}>
              <button
                className="card grid w-full gap-2 p-4 text-left"
                onClick={() => {
                  setOpenId(o.id);
                  setTracking(o.tracking || "");
                }}
              >
                <span className="flex items-baseline justify-between gap-3">
                  <b className="figure">{o.number}</b>
                  <span className="figure font-medium">{rupees(o.totalPaise)}</span>
                </span>
                <span className="text-[13px] text-muted">
                  {o.address.name} · {o.address.city} · {date(o.createdAt, true)}
                </span>
                <span className="flex flex-wrap gap-1">
                  <StatusChip kind="order" status={o.status} />
                  <StatusChip kind="payment" status={o.payment.status} />
                  {o.payment.refundDue && <span className="st st-problem">Refund due</span>}
                  {o.items.some((i) => i.tier === "wholesale") && <span className="st st-progress">Wholesale</span>}
                </span>
              </button>
            </li>
          ))}
        </ul>
      )}
      <div className={`card overflow-x-auto ${list.length ? "hidden md:block" : ""}`}>
        {!data ? (
          <div className="p-4">
            <SkeletonRows />
          </div>
        ) : !list.length ? (
          <div className="px-5">
            <EmptyState title="No orders here" text="Orders show up as soon as customers check out." />
          </div>
        ) : (
          <table className="table min-w-[780px]">
            <thead>
              <tr>
                <th>Order</th>
                <th>Customer</th>
                <th>Items</th>
                <th>Status</th>
                <th>Payment</th>
                <th className="text-right">Total</th>
                <th />
              </tr>
            </thead>
            <tbody>
              {list.map((o) => (
                <tr key={o.id}>
                  <td>
                    <b className="figure">{o.number}</b>
                    <div className="text-xs text-muted">{date(o.createdAt, true)}</div>
                  </td>
                  <td>
                    {o.address.name}
                    <div className="text-xs text-muted">
                      {o.address.city} {o.address.pincode}
                    </div>
                  </td>
                  <td className="text-muted">
                    {o.items.length} product{o.items.length > 1 ? "s" : ""}
                    {o.items.some((i) => i.tier === "wholesale") && <span className="st st-progress ml-2">Wholesale</span>}
                  </td>
                  <td>
                    <StatusChip kind="order" status={o.status} />
                  </td>
                  <td>
                    <span className="flex flex-wrap gap-1">
                      <StatusChip kind="payment" status={o.payment.status} />
                      {o.payment.refundDue && <span className="st st-problem">Refund due</span>}
                    </span>
                  </td>
                  <td className="figure text-right">{rupees(o.totalPaise)}</td>
                  <td className="text-right">
                    <button
                      className="btn btn-quiet btn-sm"
                      onClick={() => {
                        setOpenId(o.id);
                        setTracking(o.tracking || "");
                      }}
                    >
                      Open
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>

      <Sheet open={!!open} onClose={() => setOpenId(null)} title={open ? `Order ${open.number}` : ""}>
        {open && (
          <div className="grid gap-4 text-sm">
            <div className="flex flex-wrap items-center justify-between gap-2">
              <span className="flex flex-wrap gap-2">
                <StatusChip kind="order" status={open.status} />
                <StatusChip kind="payment" status={open.payment.status} />
                {open.payment.mode === "test" && open.payment.status === "paid" && <span className="st st-attention">Test payment</span>}
              </span>
              <span className="text-muted">{date(open.createdAt, true)}</span>
            </div>
            {open.payment.refundDue && <p className="banner banner-problem">This order was paid and then cancelled. Refund {rupees(open.totalPaise)} to the customer.</p>}
            <ul className="divide-y divide-line border-y border-line">
              {open.items.map((i) => (
                <li key={i.productId} className="grid gap-0.5 py-2">
                  <span className="flex justify-between gap-3">
                    <b className="font-medium">{i.title}</b>
                    <span className="figure">{rupees(i.unitPricePaise * i.qty)}</span>
                  </span>
                  <span className="text-[13px] text-muted">
                    {qtyLabel(i.qty, i.unit)} × {rupees(i.unitPricePaise)} · {i.tier} · batch <span className="figure text-ink">{batches[i.productId] || "—"}</span>
                  </span>
                </li>
              ))}
            </ul>
            <dl className="grid grid-cols-[1fr_auto] gap-y-1">
              <dt className="text-muted">Subtotal</dt>
              <dd className="figure m-0">{rupees(open.subtotalPaise)}</dd>
              <dt className="text-muted">Delivery &amp; other charges</dt>
              <dd className="m-0 text-muted">Informed at pickup</dd>
              <dt className="font-medium">{open.payment.status === "paid" ? "Amount paid" : "To pay"}</dt>
              <dd className="figure m-0 font-medium">{rupees(open.totalPaise)}</dd>
            </dl>
            <p className="text-[13px] text-muted">{DELIVERY_NOTE}</p>
            {open.payment.status === "paid" && (
              <dl className="grid grid-cols-[auto_1fr] gap-x-4 gap-y-1">
                <dt className="text-muted">Receipt</dt>
                <dd className="figure m-0 text-right">{open.receiptNumber || "—"}</dd>
                <dt className="text-muted">Payment ID</dt>
                <dd className="figure m-0 break-all text-right text-xs">{open.payment.paymentId || "—"}</dd>
                <dt className="text-muted">Paid on</dt>
                <dd className="m-0 text-right">{open.payment.paidAt ? date(open.payment.paidAt, true) : "—"}</dd>
              </dl>
            )}
            <div className="break-words rounded-sm bg-paper p-3">
              <b>{open.address.name}</b> · {open.address.phone}
              {addressLines(open.address).map((l) => (
                <div key={l}>{l}</div>
              ))}
              {open.buyerEmail && <div className="text-muted">{open.buyerEmail}</div>}
              {open.business && (
                <div className="mt-2 border-t border-line pt-2">
                  {open.business.company && <div className="font-medium">{open.business.company}</div>}
                  {open.business.gstin && <div className="figure">GSTIN {open.business.gstin}</div>}
                </div>
              )}
            </div>
            {open.tracking && open.status !== "confirmed" && (
              <p className="text-muted">
                Tracking: <span className="figure text-ink">{open.tracking}</span>
              </p>
            )}
            {open.status === "confirmed" && (
              <>
                <label className="grid gap-1.5">
                  <span className="label">Tracking number (optional)</span>
                  <input className="input" maxLength={80} value={tracking} onChange={(e) => setTracking(e.target.value)} />
                </label>
                <button className="btn btn-primary" disabled={!!busy} onClick={() => update({ status: "shipped", tracking: tracking || undefined }, "Marked as shipped")}>
                  {busy === "shipped" && <Spinner />}
                  Mark as shipped
                </button>
              </>
            )}
            {open.status === "shipped" && (
              <button className="btn btn-primary" disabled={!!busy} onClick={() => update({ status: "delivered" }, "Marked as delivered")}>
                {busy === "delivered" && <Spinner />}
                Mark as delivered
              </button>
            )}
            {open.payment.status === "paid" && (
              <button className="btn btn-secondary" disabled={!!busy} onClick={() => run("receipt", () => downloadReceipt(open.id, open.receiptNumber))}>
                {busy === "receipt" && <Spinner />}
                Download receipt (PDF)
              </button>
            )}
            {(open.status === "confirmed" || open.status === "pending") && (
              <button
                className="btn btn-danger"
                disabled={!!busy}
                onClick={async () => {
                  const ok = await confirm({
                    title: `Cancel order ${open.number}?`,
                    body: open.status === "confirmed" ? "The stock goes back and a refund is marked as due, because this order is already paid." : "The stock goes back into the shop.",
                    yes: "Cancel order",
                  });
                  if (ok) update({ status: "cancelled" }, "Order cancelled, stock restored");
                }}
              >
                Cancel order
              </button>
            )}
          </div>
        )}
      </Sheet>
    </>
  );
}
