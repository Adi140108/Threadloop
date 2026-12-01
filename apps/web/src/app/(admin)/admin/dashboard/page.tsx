"use client";
import Link from "next/link";
import { useMemo } from "react";
import { collection, query } from "firebase/firestore";
import { COL, inStock, type OrderDoc, type ProductDoc } from "@threadloop/shared";
import { db } from "@/lib/firebase/client";
import { useLiveQuery } from "@/hooks/useLive";
import { ago, n, rupees } from "@/lib/utils/format";
import { EmptyState, PageHeader, SkeletonRows, Stat, StatusChip } from "@/components/ui";

export default function Dashboard() {
  const { data: orders, error } = useLiveQuery<OrderDoc>(useMemo(() => query(collection(db, COL.orders)), []));
  const { data: products } = useLiveQuery<ProductDoc>(useMemo(() => query(collection(db, COL.products)), []));

  const paid = (orders || []).filter((o) => o.status !== "cancelled" && o.payment.status === "paid");
  const revenue = paid.reduce((a, o) => a + o.totalPaise, 0);
  const awaiting = (orders || []).filter((o) => o.status === "pending");
  const toShip = (orders || []).filter((o) => o.status === "confirmed").length;
  const refunds = (orders || []).filter((o) => o.payment.refundDue).length;
  const live = (products || []).filter((p) => p.status === "live");
  const low = (products || []).filter((p) => p.status === "live" && (!inStock(p) || p.stock <= 5));
  const recent = [...(orders || [])].sort((a, b) => b.createdAt - a.createdAt).slice(0, 6);

  return (
    <>
      <PageHeader
        title="Dashboard"
        sub="Your shop at a glance."
        actions={
          <Link href="/admin/products/new" className="btn btn-primary">
            Add product
          </Link>
        }
      />
      {error && <p className="banner banner-problem mb-4">{error}</p>}
      {refunds > 0 && (
        <p className="banner banner-problem mb-4">
          {n(refunds)} cancelled order{refunds > 1 ? "s were" : " was"} already paid. <Link href="/admin/transactions">Check refunds</Link>
        </p>
      )}
      <div className="grid gap-px overflow-hidden rounded-md bg-line sm:grid-cols-2 lg:grid-cols-4">
        <div className="bg-white p-5">
          <Stat label="Paid sales" value={rupees(revenue)} sub={`${n(paid.length)} paid orders`} />
        </div>
        <div className="bg-white p-5">
          <Stat label="Awaiting payment" value={rupees(awaiting.reduce((a, o) => a + o.totalPaise, 0))} sub={`${n(awaiting.length)} unpaid orders`} />
        </div>
        <div className="bg-white p-5">
          <Stat label="To ship" value={n(toShip)} sub={<Link href="/admin/transactions">Open orders</Link>} />
        </div>
        <div className="bg-white p-5">
          <Stat label="Live products" value={n(live.length)} sub={<Link href="/admin/products">Manage</Link>} />
        </div>
      </div>

      <div className="mt-6 grid gap-6 lg:grid-cols-[1.4fr_1fr]">
        <section className="card p-5">
          <div className="mb-2 flex items-center justify-between">
            <h2 className="font-semibold">Recent orders</h2>
            <Link href="/admin/transactions" className="text-sm font-medium">
              All orders
            </Link>
          </div>
          {!orders ? (
            <SkeletonRows />
          ) : recent.length ? (
            <ul className="divide-y divide-line">
              {recent.map((o) => (
                <li key={o.id} className="flex flex-wrap items-center justify-between gap-2 py-3 text-sm">
                  <span>
                    <b className="figure">{o.number}</b>{" "}
                    <span className="text-muted">
                      · {o.address.name} · {ago(o.createdAt)}
                    </span>
                  </span>
                  <span className="flex items-center gap-3">
                    <StatusChip kind="order" status={o.status} />
                    <span className="figure">{rupees(o.totalPaise)}</span>
                  </span>
                </li>
              ))}
            </ul>
          ) : (
            <EmptyState title="No orders yet" text="They appear here the moment a customer checks out and pays." />
          )}
        </section>
        <section className="card p-5">
          <h2 className="mb-2 font-semibold">Low or out of stock</h2>
          {!products ? (
            <SkeletonRows />
          ) : low.length ? (
            <ul className="divide-y divide-line">
              {low.slice(0, 8).map((p) => (
                <li key={p.id} className="flex items-center justify-between gap-3 py-2.5 text-sm">
                  <Link href={`/admin/products/${p.id}`} className="truncate text-ink hover:underline">
                    {p.title}
                  </Link>
                  <span className={`figure shrink-0 ${p.stock === 0 ? "text-problem" : "text-attention"}`}>{p.stock} left</span>
                </li>
              ))}
            </ul>
          ) : (
            <p className="text-sm text-muted">{products.length ? "Everything is well stocked." : "Add your first product to start selling."}</p>
          )}
        </section>
      </div>
    </>
  );
}
