"use client";
import Link from "next/link";
import { useMemo, useState } from "react";
import { collection, query, where } from "firebase/firestore";
import { COL, type OrderDoc, type OrderStatus } from "@threadloop/shared";
import { db } from "@/lib/firebase/client";
import { useAuth } from "@/contexts/AuthContext";
import { useToast } from "@/contexts/ToastContext";
import { useConfirm } from "@/contexts/ConfirmContext";
import { useLiveQuery } from "@/hooks/useLive";
import { api } from "@/lib/utils/api";
import { cld } from "@/lib/integrations/cloudinary";
import { date, qtyLabel, rupees } from "@/lib/utils/format";
import { downloadReceipt } from "@/lib/utils/receipt";
import { StatusChip } from "@/components/ui";
import { AccountShell } from "@/components/account/AccountShell";

const STEPS: { id: OrderStatus; label: string }[] = [
  { id: "confirmed", label: "Confirmed" },
  { id: "shipped", label: "Shipped" },
  { id: "delivered", label: "Delivered" },
];

function Orders() {
  const { user } = useAuth();
  const toast = useToast();
  const confirm = useConfirm();
  const [busy, setBusy] = useState("");
  const q = useMemo(() => (user ? query(collection(db, COL.orders), where("buyerId", "==", user.uid)) : null), [user]);
  const { data, error } = useLiveQuery<OrderDoc>(q, [user?.uid]);
  const list = [...(data || [])].sort((a, b) => b.createdAt - a.createdAt);

  async function run(key: string, fn: () => Promise<unknown>) {
    setBusy(key);
    try {
      await fn();
    } catch (e) {
      toast((e as Error).message, { tone: "error" });
    } finally {
      setBusy("");
    }
  }

  return (
    <>
      {error && <div className="banner banner-problem mb-4">{error}</div>}
      {!data ? (
        <div className="grid gap-3">
          <div className="skeleton h-32" />
          <div className="skeleton h-32" />
        </div>
      ) : !list.length ? (
        <div className="py-6">
          <p className="text-lg">You haven't ordered anything yet.</p>
          <Link href="/shop" className="btn btn-primary mt-4">Browse the shop</Link>
        </div>
      ) : (
        <div className="grid gap-4">
          {list.map((o) => (
            <article key={o.id} className="card grid gap-4 p-4 sm:p-5">
              <header className="flex flex-wrap items-center justify-between gap-3">
                <div>
                  <Link href={`/orders/${o.id}`} className="figure font-semibold text-ink hover:underline">{o.number}</Link>{" "}
                  <span className="text-sm text-muted">· {date(o.createdAt, true)}</span>
                </div>
                <div className="flex flex-wrap items-center gap-2">
                  <StatusChip kind="order" status={o.status} />
                  {o.status !== "cancelled" && o.status !== "pending" && <StatusChip kind="payment" status={o.payment.status} />}
                  <span className="figure font-medium">{rupees(o.totalPaise)}</span>
                </div>
              </header>
              {STEPS.some((s) => s.id === o.status) && (
                <ol className="grid grid-cols-3 gap-1" aria-label="Order progress">
                  {STEPS.map((s, i) => {
                    const done = STEPS.findIndex((x) => x.id === o.status) >= i;
                    return (
                      <li key={s.id} className="grid gap-1.5">
                        <span className={`h-1 rounded-full ${done ? "bg-green-700" : "bg-line"}`} />
                        <span className={`text-xs ${done ? "text-ink" : "text-muted"}`}>{s.label}</span>
                      </li>
                    );
                  })}
                </ol>
              )}
              <ul className="grid gap-3">
                {o.items.map((it) => (
                  <li key={it.productId} className="flex items-center gap-3 text-sm">
                    <span className="h-12 w-12 shrink-0 overflow-hidden rounded-sm bg-greige">
                      {/* eslint-disable-next-line @next/next/no-img-element */}
                      {it.image && <img src={cld(it.image, 120)} alt="" className="h-full w-full object-cover" />}
                    </span>
                    <span className="min-w-0 flex-1">
                      <Link href={`/products/${it.productId}`} className="text-ink hover:underline">{it.title}</Link>
                      <span className="block text-xs text-muted">
                        {qtyLabel(it.qty, it.unit)} × {rupees(it.unitPricePaise)} · {it.tier === "wholesale" ? "wholesale" : "retail"}
                      </span>
                    </span>
                    <span className="figure">{rupees(it.unitPricePaise * it.qty)}</span>
                  </li>
                ))}
              </ul>
              <div className="flex flex-wrap gap-2">
                <Link href={`/orders/${o.id}`} className="btn btn-quiet btn-sm">View details</Link>
                {o.payment.status === "paid" && (
                  <button className="btn btn-secondary btn-sm" disabled={busy === o.id} onClick={() => run(o.id, () => downloadReceipt(o.id, o.receiptNumber))}>
                    Download receipt
                  </button>
                )}
                {o.status === "pending" && (
                  <>
                    <Link href={`/checkout/payment/${o.id}`} className="btn btn-primary btn-sm">Pay now</Link>
                    <button
                      className="btn btn-danger btn-sm"
                      disabled={busy === o.id}
                      onClick={async () => {
                        const ok = await confirm({ title: `Cancel order ${o.number}?`, body: "You haven't paid for it, so nothing is charged.", yes: "Cancel order" });
                        if (ok) run(o.id, () => api(`/api/orders/${o.id}/cancel`, { method: "POST" }));
                      }}
                    >
                      Cancel
                    </button>
                  </>
                )}
              </div>
            </article>
          ))}
        </div>
      )}
    </>
  );
}

export default function Page() {
  return (
    <AccountShell title="My orders">
      <Orders />
    </AccountShell>
  );
}
