"use client";
import Link from "next/link";
import { useParams, useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { COL, DELIVERY_NOTE, type OrderDoc } from "@threadloop/shared";
import { useAuth } from "@/contexts/AuthContext";
import { useLiveDoc } from "@/hooks/useLive";
import { api } from "@/lib/utils/api";
import { qtyLabel, rupees } from "@/lib/utils/format";
import { Spinner } from "@/components/ui";

type Config = { keyId: string | null; placeholder: boolean };
type RazorpayResponse = { razorpay_order_id: string; razorpay_payment_id: string; razorpay_signature: string };
declare global {
  interface Window {
    Razorpay?: new (options: Record<string, unknown>) => { open: () => void };
  }
}

/** Loads Razorpay Checkout (only used once real keys are configured). */
function loadRazorpay() {
  return new Promise<void>((resolve, reject) => {
    if (window.Razorpay) return resolve();
    const s = document.createElement("script");
    s.src = "https://checkout.razorpay.com/v1/checkout.js";
    s.onload = () => resolve();
    s.onerror = () => reject(new Error("Couldn't load Razorpay. Check your connection."));
    document.body.appendChild(s);
  });
}

export default function PaymentPage() {
  const { id } = useParams<{ id: string }>();
  const router = useRouter();
  const { user, loading: authLoading } = useAuth();
  const { data: order, loading } = useLiveDoc<OrderDoc>(user ? `${COL.orders}/${id}` : null);
  const [config, setConfig] = useState<Config | null>(null);
  const [busy, setBusy] = useState<"" | "pay" | "fail">("");
  const [err, setErr] = useState("");

  useEffect(() => {
    if (!authLoading && !user) router.replace(`/login?next=/checkout/payment/${id}`);
  }, [authLoading, user, id, router]);
  useEffect(() => {
    api<Config>("/api/payments/config").then(setConfig).catch((e) => setErr(e.message));
  }, []);
  useEffect(() => {
    if (order?.payment.status === "paid") router.replace(`/orders/${id}?confirmed=1`);
  }, [order?.payment.status, id, router]);

  async function verify(body: Record<string, unknown>) {
    const r = await api<{ status: string }>("/api/payments/verify", { body: { orderId: id, ...body } });
    if (r.status === "paid") router.replace(`/orders/${id}?confirmed=1`);
    else setErr("The payment didn't go through. No money was taken. You can try again.");
  }
  async function run(kind: "pay" | "fail", fn: () => Promise<void>) {
    setBusy(kind);
    setErr("");
    try {
      await fn();
    } catch (e) {
      setErr((e as Error).message);
    } finally {
      setBusy("");
    }
  }

  /** RAZORPAY PLACEHOLDER: runs once RAZORPAY_KEY_ID / SECRET are set on the server. */
  async function payWithRazorpay() {
    await loadRazorpay();
    new window.Razorpay!({
      key: config!.keyId,
      order_id: order!.payment.providerOrderId,
      amount: order!.totalPaise,
      currency: "INR",
      name: "ThreadLoop",
      description: `Order ${order!.number}`,
      prefill: { name: order!.address.name, email: order!.buyerEmail, contact: order!.address.phone },
      theme: { color: "#11643E" },
      handler: (r: RazorpayResponse) => run("pay", () => verify(r)),
    }).open();
  }

  if (loading || authLoading || !config)
    return (
      <div className="wrap max-w-2xl py-10">
        <div className="skeleton h-80" />
      </div>
    );
  if (!order)
    return (
      <div className="wrap py-16">
        <p className="text-lg">We couldn't find that order.</p>
        <Link href="/orders" className="btn btn-primary mt-4">My orders</Link>
      </div>
    );
  if (order.status === "cancelled")
    return (
      <div className="wrap py-16">
        <p className="text-lg">This order was cancelled.</p>
        <Link href="/cart" className="btn btn-primary mt-4">Back to cart</Link>
      </div>
    );

  return (
    <div className="wrap max-w-2xl py-10">
      <h1 className="font-display text-[clamp(28px,3.4vw,40px)] leading-none">Payment</h1>
      <p className="mt-2 text-muted">
        Order <b className="figure text-ink">{order.number}</b>
      </p>

      <div className="slip mt-6">
        <ul className="grid gap-2 border-b border-line pb-3 text-sm">
          {order.items.map((i) => (
            <li key={i.productId} className="flex justify-between gap-3">
              <span>
                {i.title} <span className="text-muted">· {qtyLabel(i.qty, i.unit)} × {rupees(i.unitPricePaise)}</span>
              </span>
              <span className="figure">{rupees(i.unitPricePaise * i.qty)}</span>
            </li>
          ))}
        </ul>
        <div className="mt-3 flex items-baseline justify-between">
          <span className="font-medium">To pay now</span>
          <span className="figure text-3xl font-medium">{rupees(order.totalPaise)}</span>
        </div>
        <p className="mt-3 text-[13px] text-muted">{DELIVERY_NOTE}</p>
      </div>

      <section className="mt-5 grid gap-3 rounded-md p-5 shadow-[inset_0_0_0_1.5px_var(--color-green-700)]">
        <div className="flex items-center justify-between gap-3">
          <b className="font-semibold">Pay with Razorpay</b>
          <span className="text-[13px] text-muted">UPI · Cards · Net banking</span>
        </div>
        {order.payment.status === "failed" && !err && <p className="banner banner-problem">Your last payment attempt failed. Try again.</p>}
        {err && (
          <p className="banner banner-problem" role="alert">
            {err}
          </p>
        )}
        {config.keyId ? (
          <button className="btn btn-primary btn-field" disabled={!!busy || !order.payment.providerOrderId} onClick={() => run("pay", payWithRazorpay)}>
            {busy === "pay" && <Spinner />}
            Pay {rupees(order.totalPaise)}
          </button>
        ) : config.placeholder ? (
          <>
            <p className="banner banner-attention">Razorpay isn't connected yet. This is a test payment: no money moves.</p>
            <button className="btn btn-primary btn-field" disabled={!!busy} onClick={() => run("pay", () => verify({ simulate: "success" }))}>
              {busy === "pay" && <Spinner />}
              Pay {rupees(order.totalPaise)} (test)
            </button>
            <button className="btn btn-quiet btn-sm" disabled={!!busy} onClick={() => run("fail", () => verify({ simulate: "failure" }))}>
              Test a failed payment
            </button>
          </>
        ) : (
          <p className="banner banner-info">Online payment isn't available right now. Your order is saved under My orders.</p>
        )}
      </section>
      <div className="mt-4 flex flex-wrap gap-2">
        <Link href="/orders" className="btn btn-quiet">Pay later from My orders</Link>
      </div>
    </div>
  );
}
