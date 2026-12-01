"use client";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { AddressSchema, type CustomerProfile } from "@threadloop/shared";
import { useAuth } from "@/contexts/AuthContext";
import { useCartProducts, type CartRow } from "@/hooks/useCartProducts";
import { api, ApiError } from "@/lib/utils/api";
import { qtyLabel, rupees } from "@/lib/utils/format";
import { Spinner } from "@/components/ui";
import { OrderSummary } from "@/components/marketplace/OrderSummary";
import { AddressFields, ContactFields, EMPTY_DETAILS, fromProfile, type Details, type Errors } from "@/components/account/ProfileFields";

export default function Checkout() {
  const { user, isAdmin, loading: authLoading, profile, profileError } = useAuth();
  const router = useRouter();
  const { rows, total, loading, canCheckout } = useCartProducts();

  useEffect(() => {
    if (authLoading) return;
    if (!user) router.replace("/login?next=/checkout");
    else if (!isAdmin && profile === null) router.replace("/register?next=/checkout");
  }, [authLoading, user, isAdmin, profile, router]);

  if (loading || authLoading || !user || (!isAdmin && !profile && !profileError))
    return (
      <div className="wrap py-10">
        <div className="skeleton h-80" />
      </div>
    );
  if (profileError)
    return (
      <div className="wrap py-16">
        <p className="banner banner-problem">Couldn't load your details. Refresh to try again.</p>
      </div>
    );
  if (!rows.length)
    return (
      <div className="wrap py-16">
        <p className="text-lg">There's nothing to check out.</p>
        <Link href="/shop" className="btn btn-primary mt-4">
          Browse the shop
        </Link>
      </div>
    );
  if (!canCheckout)
    return (
      <div className="wrap py-16">
        <p className="text-lg">Some items in your cart need fixing first.</p>
        <Link href="/cart" className="btn btn-primary mt-4">
          Go to cart
        </Link>
      </div>
    );
  return <CheckoutForm profile={profile ?? null} rows={rows} total={total} />;
}

/** Mounted only once the profile is known, so the fields start filled in. */
function CheckoutForm({ profile, rows, total }: { profile: CustomerProfile | null; rows: CartRow[]; total: number }) {
  const router = useRouter();
  const [a, setA] = useState<Details>(() => (profile ? fromProfile(profile) : EMPTY_DETAILS));
  const [errors, setErrors] = useState<Errors>({});
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState("");

  const change = (patch: Partial<Details>) => {
    setErr("");
    setA((x) => ({ ...x, ...patch }));
    setErrors((x) => ({ ...x, ...Object.fromEntries(Object.keys(patch).map((k) => [k, undefined])) }));
  };

  async function place(e: React.FormEvent) {
    e.preventDefault();
    setErr("");
    const parsed = AddressSchema.safeParse(a);
    if (!parsed.success) {
      setErrors(Object.fromEntries(parsed.error.issues.map((i) => [String(i.path[0]), i.message])));
      setErr("Check the highlighted fields.");
      return;
    }
    setErrors({});
    setBusy(true);
    try {
      const r = await api<{ id: string }>("/api/orders", { body: { items: rows.map((x) => ({ productId: x.productId, qty: x.qty })), address: parsed.data } });
      router.push(`/checkout/payment/${r.id}`);
    } catch (e2) {
      if (e2 instanceof ApiError) setErrors(Object.fromEntries(Object.entries(e2.fields).map(([k, v]) => [k.replace(/^address\./, ""), v])));
      setErr((e2 as Error).message);
      setBusy(false);
    }
  }

  const fields = { values: a, onChange: change, errors };

  return (
    <form noValidate onSubmit={place} className="wrap grid gap-6 py-6 sm:py-10 lg:grid-cols-[1fr_400px] lg:gap-10">
      <div className="grid content-start gap-5">
        <h1 className="font-display text-[clamp(28px,3.6vw,44px)] leading-none">Checkout</h1>
        <div>
          <h2 className="font-semibold">Delivery address</h2>
          {profile && <p className="help">Filled from your profile. Change it here for this order only.</p>}
        </div>
        <div className="grid gap-4 sm:grid-cols-2 sm:items-start">
          <ContactFields {...fields} hideEmail />
        </div>
        <div className="grid gap-4">
          <AddressFields {...fields} />
        </div>
        {profile && (
          <div className="card grid gap-1 p-4 text-sm">
            <div className="flex items-center justify-between gap-3">
              <b className="font-semibold">On your receipt</b>
              <Link href="/account" className="font-medium">
                Edit
              </Link>
            </div>
            <span className="break-words text-muted">{profile.email}</span>
            {profile.business?.company && <span>{profile.business.company}</span>}
            {profile.business?.gstin && <span className="figure">GSTIN {profile.business.gstin}</span>}
          </div>
        )}
        <div className="banner banner-info text-sm">
          <span>
            <b className="text-ink">Online payment.</b> Pay on the next step. Your order is confirmed once payment succeeds, and the receipt is ready to download.
          </span>
        </div>
      </div>
      <OrderSummary
        lines={rows.map((r) => ({
          key: r.productId,
          label: (
            <>
              {r.p!.title}
              <span className="block text-xs text-muted">
                <span className="figure">{qtyLabel(r.qty, r.p!.unit)}</span> × {rupees(r.unitPrice)} · {r.tier}
              </span>
            </>
          ),
          amount: r.total,
        }))}
        total={total}
      >
        {err && (
          <p className="banner banner-problem" role="alert">
            {err}
          </p>
        )}
        <button className="btn btn-primary btn-field" disabled={busy}>
          {busy && <Spinner />}
          {busy ? "Preparing payment…" : `Proceed to payment · ${rupees(total)}`}
        </button>
        <Link href="/cart" className="btn btn-quiet">
          Back to cart
        </Link>
      </OrderSummary>
    </form>
  );
}
