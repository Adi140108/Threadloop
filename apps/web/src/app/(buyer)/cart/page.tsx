"use client";
import Link from "next/link";
import { clampQty, inStock, minOrderQty } from "@threadloop/shared";
import { useCartProducts, type CartRow } from "@/hooks/useCartProducts";
import { cld } from "@/lib/integrations/cloudinary";
import { perUnit, qtyLabel, rupees } from "@/lib/utils/format";
import { QtyStepper } from "@/components/marketplace/QtyStepper";
import { PriceHint, TierSwitch } from "@/components/marketplace/pricing";
import { OrderSummary } from "@/components/marketplace/OrderSummary";

function Line({ r, setQty, remove }: { r: CartRow; setQty: (id: string, q: number) => void; remove: (id: string) => void }) {
  const p = r.p;
  return (
    <li className="grid grid-cols-[80px_1fr] gap-4 py-5 sm:grid-cols-[104px_1fr_auto]">
      <div className="aspect-square overflow-hidden rounded-sm bg-greige">
        {p?.images?.[0] && (
          // eslint-disable-next-line @next/next/no-img-element
          <img src={cld(p.images[0].url, 240)} alt="" className="h-full w-full object-cover" />
        )}
      </div>
      <div className="grid min-w-0 content-start gap-2">
        {p ? (
          <Link href={`/products/${p.id}`} className="font-medium text-ink hover:underline">
            {p.title}
          </Link>
        ) : (
          <span className="font-medium text-muted">No longer available</span>
        )}
        {p && r.unitPrice !== null && (
          <span className="flex flex-wrap items-center gap-2 text-[13px] text-muted">
            <span className="figure text-ink">{rupees(r.unitPrice)}</span> / {perUnit(p.unit)}
            <span className={`st ${r.tier === "wholesale" ? "st-ok" : "st-idle"}`}>{r.tier === "wholesale" ? "Wholesale" : "Retail"}</span>
          </span>
        )}
        {p && inStock(p) && (
          <>
            <div className="max-w-sm">
              <TierSwitch small p={p} qty={r.qty} onPick={(q) => setQty(r.productId, clampQty(p, q))} />
            </div>
            <QtyStepper small value={r.qty} min={minOrderQty(p)} max={p.stock} onChange={(q) => setQty(r.productId, q)} onRemove={() => remove(r.productId)} />
            <PriceHint p={p} qty={r.qty} />
          </>
        )}
        {p && r.problem === "below-min" && (
          <p className="err">
            Minimum order is {qtyLabel(minOrderQty(p), p.unit)}.{" "}
            <button className="font-semibold underline" onClick={() => setQty(r.productId, minOrderQty(p))}>
              Set to {minOrderQty(p)}
            </button>
          </p>
        )}
        {p && r.problem === "over-stock" && (
          <p className="err">
            Only {qtyLabel(p.stock, p.unit)} left.{" "}
            <button className="font-semibold underline" onClick={() => setQty(r.productId, p.stock)}>
              Reduce to {p.stock}
            </button>
          </p>
        )}
        {p && r.problem === "out-of-stock" && <p className="err">Sold out. Remove it to continue.</p>}
        {!p && <p className="err">Remove it to continue.</p>}
        <button className="w-fit text-[13px] font-medium text-problem" onClick={() => remove(r.productId)}>
          Remove
        </button>
      </div>
      {p && !r.problem && <span className="figure col-start-2 text-lg font-medium sm:col-start-3 sm:text-right">{rupees(r.total)}</span>}
    </li>
  );
}

export default function CartPage() {
  const { rows, setQty, remove, total, loading, canCheckout } = useCartProducts();
  return (
    <div className="wrap py-10">
      <h1 className="font-display text-[clamp(30px,3.6vw,44px)] leading-none">Your cart</h1>
      {loading ? (
        <div className="mt-8 grid gap-3">
          <div className="skeleton h-28" />
          <div className="skeleton h-28" />
        </div>
      ) : !rows.length ? (
        <div className="py-14">
          <p className="text-lg">Your cart is empty.</p>
          <Link href="/shop" className="btn btn-primary mt-4">
            Browse the shop
          </Link>
        </div>
      ) : (
        <div className="mt-8 grid gap-10 lg:grid-cols-[1fr_380px]">
          <ul className="divide-y divide-line border-y border-line">
            {rows.map((r) => (
              <Line key={r.productId} r={r} setQty={setQty} remove={remove} />
            ))}
          </ul>
          <OrderSummary total={total}>
            {canCheckout ? (
              <Link href="/checkout" className="btn btn-primary btn-field">
                Checkout
              </Link>
            ) : (
              <button className="btn btn-primary btn-field" disabled>
                Fix the items above to check out
              </button>
            )}
            <Link href="/shop" className="btn btn-quiet">
              Keep shopping
            </Link>
          </OrderSummary>
        </div>
      )}
    </div>
  );
}
