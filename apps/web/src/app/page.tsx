"use client";
import Link from "next/link";
import { useMemo } from "react";
import { collection, query, where } from "firebase/firestore";
import { COL, type ProductDoc } from "@threadloop/shared";
import { db } from "@/lib/firebase/client";
import { useLiveQuery } from "@/hooks/useLive";
import { ClosedLoop } from "@/components/loop/ClosedLoop";
import { SiteFooter, SiteHeader } from "@/components/layout/SiteChrome";
import { ProductCard } from "@/components/marketplace/ProductCard";

const STEPS = [
  ["Pick your price", "Buy one piece at the retail price, or order the minimum quantity for the wholesale price."],
  ["Order and pay", "Add to cart, check out and pay online. Your receipt is ready to download straight away."],
  ["Delivered", "Delivery and other charges are informed separately at the time of pickup. Track every step."],
];

export default function Home() {
  const q = useMemo(() => query(collection(db, COL.products), where("status", "==", "live")), []);
  const { data: products } = useLiveQuery<ProductDoc>(q);
  const picks = [...(products || [])].sort((a, b) => Number(b.featured) - Number(a.featured) || b.createdAt - a.createdAt).slice(0, 8);

  return (
    <>
      <section className="band-forest relative isolate overflow-hidden">
        <SiteHeader overHero />
        <div className="wrap relative z-[1] grid gap-10 pb-20 pt-10 lg:grid-cols-[1fr_1fr] lg:items-center lg:pb-20 lg:pt-10">
          <div>
            <h1 className="font-display max-w-[13ch] text-[clamp(40px,6vw,72px)] leading-[0.98]">
              New things from textile <span className="text-mint-300">waste.</span>
            </h1>
            <p className="mt-6 max-w-[46ch] text-lg text-mist">Throws, bags, accessories and recycled yarn made from cut pieces. Retail for you, wholesale for your business.</p>
            <div className="mt-7 flex flex-wrap gap-2.5">
              <Link href="/shop" className="btn btn-primary">
                Shop now
              </Link>
              <Link href="/shop?price=wholesale" className="btn btn-secondary">
                Wholesale prices
              </Link>
            </div>
          </div>
          <ClosedLoop />
        </div>
      </section>

      <section className="band-mint">
        <div className="wrap py-16">
          <div className="mb-8 flex flex-wrap items-end justify-between gap-4">
            <h2 className="font-display text-[clamp(28px,3.4vw,40px)] leading-none">In the shop</h2>
            <Link href="/shop" className="btn btn-secondary">
              See everything
            </Link>
          </div>
          {!products ? (
            <div className="grid grid-cols-2 gap-4 md:grid-cols-4">
              {Array.from({ length: 4 }).map((_, i) => (
                <div key={i} className="skeleton aspect-[4/5]" />
              ))}
            </div>
          ) : picks.length ? (
            <div className="grid grid-cols-2 gap-x-4 gap-y-8 md:grid-cols-4">
              {picks.map((p) => (
                <ProductCard key={p.id} p={p} />
              ))}
            </div>
          ) : (
            <p className="text-muted">New products are on their way. Check back soon.</p>
          )}
        </div>
      </section>

      <section className="wrap py-16">
        <h2 className="font-display mb-8 text-[clamp(28px,3.4vw,40px)] leading-none">How ordering works</h2>
        <ol className="grid gap-px overflow-hidden rounded-lg bg-line sm:grid-cols-3">
          {STEPS.map(([t, d], i) => (
            <li key={t} className="grid content-start gap-3 bg-white p-6">
              <span className="figure text-[13px] text-muted">{String(i + 1).padStart(2, "0")}</span>
              <b className="text-lg font-semibold">{t}</b>
              <p className="text-sm text-muted">{d}</p>
            </li>
          ))}
        </ol>
      </section>
      <SiteFooter />
    </>
  );
}
