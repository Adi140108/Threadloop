"use client";
import Link from "next/link";
import { useParams, useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import {
  clampQty,
  COL,
  DELIVERY_NOTE,
  hasRetail,
  hasWholesale,
  inStock,
  MATERIAL_BY_ID,
  minOrderQty,
  tierFor,
  unitPriceFor,
  type ProductDoc,
} from "@threadloop/shared";
import { useLiveDoc } from "@/hooks/useLive";
import { useCategories } from "@/hooks/useCategories";
import { cld } from "@/lib/integrations/cloudinary";
import { perUnit, qtyLabel, rupees } from "@/lib/utils/format";
import { useCart } from "@/contexts/CartContext";
import { useToast } from "@/contexts/ToastContext";
import { QtyStepper } from "@/components/marketplace/QtyStepper";
import { PriceHint, TierSwitch } from "@/components/marketplace/pricing";
import { MaterialChip } from "@/components/ui";

export default function ProductPage() {
  const { id } = useParams<{ id: string }>();
  const router = useRouter();
  const { data: p, loading } = useLiveDoc<ProductDoc>(`${COL.products}/${id}`);
  const { name: categoryName } = useCategories();
  const [img, setImg] = useState(0);
  const [pending, setPending] = useState<number | null>(null);
  const { add, setQty, remove, items } = useCart();
  const toast = useToast();

  useEffect(() => {
    setPending(null);
    setImg(0);
  }, [id]);
  useEffect(() => {
    if (p) document.title = `${p.title} · ThreadLoop`;
  }, [p]);

  if (loading)
    return (
      <div className="wrap grid gap-8 py-10 lg:grid-cols-2">
        <div className="skeleton aspect-square" />
        <div className="skeleton h-96" />
      </div>
    );
  if (!p || p.status !== "live")
    return (
      <div className="wrap py-20">
        <h1 className="text-2xl font-semibold">This product isn't available</h1>
        <Link href="/shop" className="btn btn-primary mt-4">
          Back to the shop
        </Link>
      </div>
    );

  const available = inStock(p);
  const inCart = items.find((i) => i.productId === id)?.qty ?? 0;
  // Once it's in the cart, this page edits the cart quantity directly; before that, it picks a quantity.
  const qty = inCart > 0 ? inCart : clampQty(p, pending ?? minOrderQty(p));
  const change = (v: number) => (inCart > 0 ? setQty(id, v) : setPending(v));
  const tier = tierFor(p, qty);
  const unit = unitPriceFor(p, qty);
  const material = MATERIAL_BY_ID[p.material];
  const cat = categoryName(p.category);

  const addToCart = () => {
    add(id, qty);
    setPending(null);
    toast(`Added ${qtyLabel(qty, p.unit)} to your cart${tier === "wholesale" ? " at the bulk price" : ""}`, {
      action: { label: "View cart", onClick: () => router.push("/cart") },
    });
  };

  const rows: [string, string | undefined][] = [
    ["Material", material?.name],
    ["Fabric type", p.fabricType || undefined],
    ["Waste used", p.wasteUsed],
    ["Category", cat],
    ["Sold by", p.unit === "kg" ? "Kilogram" : "Piece"],
    ["Retail price", hasRetail(p) ? `${rupees(p.retailPricePaise)} / ${perUnit(p.unit)}` : undefined],
    ["Wholesale price", hasWholesale(p) ? `${rupees(p.wholesalePricePaise)} / ${perUnit(p.unit)} from ${qtyLabel(p.wholesaleMinQty!, p.unit)}` : undefined],
  ];

  return (
    <div className="wrap grid gap-10 py-8 lg:grid-cols-[7fr_5fr] lg:py-12">
      <div className="min-w-0">
        <nav className="mb-4 text-[13px] text-muted" aria-label="Breadcrumb">
          <Link href="/shop" className="text-muted hover:text-ink">Shop</Link> /{" "}
          <Link href={`/shop?category=${p.category}`} className="text-muted hover:text-ink">{cat}</Link>
        </nav>
        <div className="grid gap-3">
          <div className="aspect-[5/4] overflow-hidden rounded-md bg-greige">
            {p.images[img] && (
              // eslint-disable-next-line @next/next/no-img-element
              <img src={cld(p.images[img].url, 1200, "c_limit")} alt={p.title} className="h-full w-full object-contain" />
            )}
          </div>
          {p.images.length > 1 && (
            <div className="grid grid-cols-5 gap-2.5">
              {p.images.map((im, i) => (
                <button key={im.publicId} onClick={() => setImg(i)} aria-pressed={img === i} aria-label={`Photo ${i + 1}`} className={`aspect-square overflow-hidden rounded-sm bg-paper ${img === i ? "ring-2 ring-green-700" : "ring-1 ring-line"}`}>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={cld(im.url, 200)} alt="" className="h-full w-full object-cover" />
                </button>
              ))}
            </div>
          )}
        </div>
      </div>

      <div className="grid content-start gap-5">
        <div className="grid gap-2">
          <MaterialChip id={p.material} />
          <h1 className="font-display text-[clamp(28px,3vw,36px)] leading-[1.02]">{p.title}</h1>
        </div>

        <div className="flex flex-wrap items-baseline gap-x-3 gap-y-1">
          <span className="figure text-[34px] font-medium tracking-[-0.02em]">{rupees(unit)}</span>
          <span className="text-sm text-muted">
            per {perUnit(p.unit)} · {tier === "wholesale" ? "bulk (wholesale)" : "retail"} price
          </span>
          {tier === "wholesale" && hasRetail(p) && <s className="figure text-subtle">{rupees(p.retailPricePaise)}</s>}
        </div>

        <TierSwitch p={p} qty={qty} onPick={(v) => change(clampQty(p, v))} />
        {!hasRetail(p) && hasWholesale(p) && <p className="banner banner-info">Sold in bulk only. Minimum order {qtyLabel(p.wholesaleMinQty!, p.unit)}.</p>}

        {available ? (
          <>
            <div className="flex flex-wrap items-center gap-4">
              <QtyStepper value={qty} min={minOrderQty(p)} max={p.stock} onChange={change} onRemove={inCart > 0 ? () => remove(id) : undefined} />
              <div>
                <div className="text-xs text-muted">{inCart > 0 ? "In your cart" : "Total"}</div>
                <div className="figure text-xl font-medium">{rupees((unit ?? 0) * qty)}</div>
              </div>
            </div>
            <PriceHint p={p} qty={qty} />
            <div className="grid gap-2 sm:grid-cols-2">
              {inCart > 0 ? (
                <Link href="/cart" className="btn btn-primary btn-field">
                  View cart
                </Link>
              ) : (
                <button className="btn btn-primary btn-field" onClick={addToCart}>
                  Add to cart
                </button>
              )}
              <button
                className="btn btn-secondary btn-field"
                onClick={() => {
                  if (!inCart) add(id, qty);
                  router.push("/checkout");
                }}
              >
                Buy now
              </button>
            </div>
            <p className="text-[13px] text-muted">
              {p.stock <= 5 ? `Only ${p.stock} left. ` : "In stock. "}
              {DELIVERY_NOTE}
            </p>
          </>
        ) : (
          <p className="banner banner-attention">Sold out for now.</p>
        )}

        <section className="band-mint rounded-md p-4" aria-label="Made from waste">
          <div className="text-xs font-bold tracking-[0.08em] text-green-700">MADE FROM TEXTILE WASTE</div>
          <p className="mt-1.5 text-[15px] font-medium">{p.wasteUsed}</p>
          <p className="mt-1 text-[13px]" style={{ color: material?.text }}>
            {material?.name}
            {p.fabricType ? ` · ${p.fabricType}` : ""}
          </p>
        </section>

        <table className="w-full text-sm">
          <caption className="mb-1 text-left font-semibold">Product details</caption>
          <tbody>
            {rows
              .filter(([, v]) => v)
              .map(([k, v]) => (
                <tr key={k} className="border-b border-line">
                  <th scope="row" className="w-36 py-2 pr-4 text-left align-top font-normal text-muted">{k}</th>
                  <td className="py-2">{v}</td>
                </tr>
              ))}
          </tbody>
        </table>
        <p className="whitespace-pre-line text-[15px] leading-relaxed">{p.description}</p>
      </div>
    </div>
  );
}
