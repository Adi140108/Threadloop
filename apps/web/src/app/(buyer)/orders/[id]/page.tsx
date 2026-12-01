"use client";
import Link from "next/link";
import { useParams, useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { addressLines, COL, DELIVERY_NOTE, type OrderDoc } from "@threadloop/shared";
import { useAuth } from "@/contexts/AuthContext";
import { useToast } from "@/contexts/ToastContext";
import { useLiveDoc } from "@/hooks/useLive";
import { date, qtyLabel, rupees } from "@/lib/utils/format";
import { downloadReceipt } from "@/lib/utils/receipt";
import { Spinner, StatusChip } from "@/components/ui";
import { Logo } from "@/components/brand/Logo";

/** One order: the "placed and confirmed" message after payment, and the on-screen receipt. */
function OrderView() {
  const { id } = useParams<{ id: string }>();
  const confirmed = useSearchParams().get("confirmed") === "1";
  const router = useRouter();
  const { user, loading: authLoading } = useAuth();
  const { data: o, loading } = useLiveDoc<OrderDoc>(user ? `${COL.orders}/${id}` : null);
  const toast = useToast();
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    if (!authLoading && !user) router.replace(`/login?next=/orders/${id}`);
  }, [authLoading, user, id, router]);

  async function download() {
    setBusy(true);
    try {
      await downloadReceipt(id, o?.receiptNumber);
    } catch (e) {
      toast((e as Error).message, { tone: "error" });
    } finally {
      setBusy(false);
    }
  }

  if (loading || authLoading)
    return (
      <div className="wrap max-w-3xl py-10">
        <div className="skeleton h-96" />
      </div>
    );
  if (!o)
    return (
      <div className="wrap py-16">
        <p className="text-lg">We couldn't find that order.</p>
        <Link href="/orders" className="btn btn-primary mt-4">My orders</Link>
      </div>
    );
  const paid = o.payment.status === "paid";

  return (
    <div className="wrap max-w-3xl py-6 sm:py-10">
      {confirmed && paid && (
        <div className="anim-rise mb-6 grid justify-items-center gap-3 rounded-lg bg-mint-50 p-8 text-center" role="status">
          <span className="grid h-16 w-16 place-items-center rounded-full bg-green-700 text-white">
            <svg width="32" height="32" viewBox="0 0 24 24" aria-hidden="true">
              <path d="M5 12.5 9.5 17 19 7.5" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round" />
            </svg>
          </span>
          <h1 className="font-display text-[clamp(26px,3.4vw,38px)] leading-none">Order placed and confirmed!</h1>
          <p className="text-muted">
            Payment received. Your order <b className="figure text-ink">{o.number}</b> is confirmed.
          </p>
          <div className="flex flex-wrap justify-center gap-2">
            <button className="btn btn-primary" onClick={download} disabled={busy}>
              {busy && <Spinner />}
              Download receipt (PDF)
            </button>
            <Link href="/shop" className="btn btn-secondary">Continue shopping</Link>
          </div>
        </div>
      )}

      {!paid && o.status === "pending" && (
        <div className="banner banner-attention mb-6 flex-wrap items-center justify-between text-sm">
          <span>This order isn't paid yet, so it isn't confirmed.</span>
          <Link href={`/checkout/payment/${id}`} className="btn btn-primary btn-sm">Pay now</Link>
        </div>
      )}

      <article className="card overflow-hidden">
        <header className="band-forest flex flex-wrap items-center justify-between gap-3 p-5">
          <Logo height={26} />
          <div className="text-right">
            <div className="font-semibold">{paid ? "Payment receipt" : "Order summary"}</div>
            <div className="figure text-[13px] text-mist">{o.receiptNumber || o.number}</div>
          </div>
        </header>
        <div className="grid gap-5 p-5 text-sm">
          <div className="flex flex-wrap items-center gap-2">
            <StatusChip kind="order" status={o.status} />
            {o.status !== "cancelled" && <StatusChip kind="payment" status={o.payment.status} />}
            {o.payment.mode === "test" && paid && <span className="st st-attention">Test payment</span>}
            {o.payment.refundDue && <span className="st st-problem">Refund due</span>}
          </div>
          <div className="grid gap-4 sm:grid-cols-2">
            <div>
              <div className="text-xs text-muted">Billed to</div>
              {o.business?.company && <div className="font-semibold">{o.business.company}</div>}
              <b className="font-medium">{o.address.name}</b>
              <div>{o.address.phone}</div>
              {addressLines(o.address).map((l) => (
                <div key={l}>{l}</div>
              ))}
              {o.buyerEmail && <div className="break-all">{o.buyerEmail}</div>}
              {o.business?.gstin && <div className="figure">GSTIN {o.business.gstin}</div>}
            </div>
            <dl className="grid grid-cols-[auto_1fr] content-start gap-x-4 gap-y-1">
              <dt className="text-muted">Order</dt>
              <dd className="figure m-0 text-right">{o.number}</dd>
              <dt className="text-muted">Date</dt>
              <dd className="m-0 text-right">{date(o.payment.paidAt || o.createdAt, true)}</dd>
              {o.payment.paymentId && (
                <>
                  <dt className="text-muted">Payment ID</dt>
                  <dd className="figure m-0 break-all text-right text-xs">{o.payment.paymentId}</dd>
                </>
              )}
              {o.tracking && (
                <>
                  <dt className="text-muted">Tracking</dt>
                  <dd className="figure m-0 text-right">{o.tracking}</dd>
                </>
              )}
            </dl>
          </div>
          <div className="overflow-x-auto">
            <table className="table min-w-[460px]">
              <thead>
                <tr>
                  <th>Item</th>
                  <th>Price type</th>
                  <th className="text-right">Qty</th>
                  <th className="text-right">Unit price</th>
                  <th className="text-right">Amount</th>
                </tr>
              </thead>
              <tbody>
                {o.items.map((i) => (
                  <tr key={i.productId}>
                    <td>{i.title}</td>
                    <td className="text-muted">{i.tier === "wholesale" ? "Wholesale" : "Retail"}</td>
                    <td className="figure text-right">{qtyLabel(i.qty, i.unit)}</td>
                    <td className="figure text-right">{rupees(i.unitPricePaise)}</td>
                    <td className="figure text-right">{rupees(i.unitPricePaise * i.qty)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
          <dl className="ml-auto grid w-full max-w-xs grid-cols-[1fr_auto] gap-y-1">
            <dt className="text-muted">Subtotal</dt>
            <dd className="figure m-0">{rupees(o.subtotalPaise)}</dd>
            <dt className="text-muted">Delivery &amp; other charges</dt>
            <dd className="m-0 text-muted">Informed at pickup</dd>
            <dt className="border-t-[1.5px] border-dashed border-line-strong pt-2 font-medium">{paid ? "Amount paid" : "To pay"}</dt>
            <dd className="figure m-0 border-t-[1.5px] border-dashed border-line-strong pt-2 text-xl font-medium">{rupees(o.totalPaise)}</dd>
          </dl>
          <p className="rounded-sm bg-mint-50 px-3 py-2 text-[13px] text-green-700">{DELIVERY_NOTE}</p>
        </div>
      </article>

      <div className="mt-4 flex flex-wrap gap-2">
        {paid && (
          <button className="btn btn-secondary" onClick={download} disabled={busy}>
            {busy && <Spinner />}
            Download receipt (PDF)
          </button>
        )}
        <Link href="/orders" className="btn btn-quiet">All my orders</Link>
      </div>
    </div>
  );
}

export default function Page() {
  return (
    <Suspense>
      <OrderView />
    </Suspense>
  );
}
