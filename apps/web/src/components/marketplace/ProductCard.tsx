"use client";
import Link from "next/link";
import { useState } from "react";
import { hasRetail, hasWholesale, inStock, minOrderQty, tierFor, wholesaleInStock, type ProductDoc } from "@threadloop/shared";
import { cld } from "@/lib/integrations/cloudinary";
import { perUnit, qtyLabel, rupees } from "@/lib/utils/format";
import { useCart } from "@/contexts/CartContext";
import { useToast } from "@/contexts/ToastContext";
import { MaterialChip, Sheet } from "@/components/ui";
import { CardPrices } from "./pricing";
import { QtyStepper } from "./QtyStepper";

type P = ProductDoc & { id: string };

/** "Retail or bulk?" shown when a card offers both prices. */
function ChooseTier({ p, open, onClose, onPick }: { p: P; open: boolean; onClose: () => void; onPick: (qty: number) => void }) {
  const bulkOk = wholesaleInStock(p);
  const options = [
    { key: "retail", title: "Retail", price: p.retailPricePaise, detail: `Add 1 ${perUnit(p.unit)}`, qty: 1, disabled: false },
    {
      key: "bulk",
      title: "Bulk (wholesale)",
      price: p.wholesalePricePaise,
      detail: bulkOk ? `Minimum ${qtyLabel(p.wholesaleMinQty!, p.unit)}` : "Not enough stock for bulk",
      qty: p.wholesaleMinQty!,
      disabled: !bulkOk,
    },
  ];
  return (
    <Sheet open={open} onClose={onClose} title="How would you like to buy?">
      <p className="mb-3 text-sm text-muted">{p.title}</p>
      <div className="grid gap-2">
        {options.map((o) => (
          <button
            key={o.key}
            type="button"
            disabled={o.disabled}
            onClick={() => onPick(o.qty)}
            className="flex items-center justify-between gap-4 rounded-md p-4 text-left shadow-[inset_0_0_0_1px_var(--color-line-strong)] hover:bg-mint-50 hover:shadow-[inset_0_0_0_2px_var(--color-green-700)] disabled:cursor-not-allowed disabled:opacity-50"
          >
            <span>
              <b className="block font-semibold">{o.title}</b>
              <span className="text-[13px] text-muted">{o.detail}</span>
            </span>
            <span className="text-right">
              <span className="figure block text-xl font-medium">{rupees(o.price)}</span>
              <span className="text-xs text-muted">per {perUnit(p.unit)}</span>
            </span>
          </button>
        ))}
      </div>
    </Sheet>
  );
}

export function ProductCard({ p }: { p: P }) {
  const { add, setQty, remove, items } = useCart();
  const toast = useToast();
  const [choosing, setChoosing] = useState(false);
  const available = inStock(p);
  const inCart = items.find((i) => i.productId === p.id)?.qty ?? 0;

  const addQty = (qty: number) => {
    setChoosing(false);
    add(p.id, qty);
    toast(`Added ${qtyLabel(qty, p.unit)} of "${p.title}"${tierFor(p, qty) === "wholesale" ? " at the bulk price" : ""}`);
  };
  const onAdd = () => {
    if (hasRetail(p) && hasWholesale(p)) setChoosing(true);
    else addQty(Math.min(minOrderQty(p), p.stock));
  };

  return (
    <article className="group flex flex-col gap-3">
      <Link href={`/products/${p.id}`} className="relative block aspect-[4/5] overflow-hidden rounded-md bg-greige">
        {p.images?.[0] && (
          // eslint-disable-next-line @next/next/no-img-element
          <img src={cld(p.images[0].url, 600)} alt={p.title} loading="lazy" className="h-full w-full object-cover transition duration-500 group-hover:scale-[1.03]" />
        )}
        {!available && <span className="st st-idle absolute bottom-2.5 left-2.5">Sold out</span>}
        {inCart > 0 && <span className="st st-ok absolute right-2.5 top-2.5">{inCart} in cart</span>}
      </Link>
      <div className="grid gap-1.5">
        <MaterialChip id={p.material} small />
        <Link href={`/products/${p.id}`} className="line-clamp-2 font-medium leading-snug text-ink hover:underline">
          {p.title}
        </Link>
        <CardPrices p={p} />
      </div>
      <div className="mt-auto">
        {inCart > 0 && available ? (
          <div className="grid gap-1">
            <QtyStepper block small value={inCart} min={minOrderQty(p)} max={p.stock} onChange={(q) => setQty(p.id, q)} onRemove={() => remove(p.id)} />
            <span className="text-center text-xs text-muted">
              {tierFor(p, inCart) === "wholesale" ? "Bulk price applied" : "Retail price"}
              {inCart >= p.stock ? " · all stock in cart" : ""}
            </span>
          </div>
        ) : (
          <button type="button" disabled={!available} onClick={onAdd} className="btn btn-secondary btn-sm w-full">
            {!available ? "Sold out" : "Add to cart"}
          </button>
        )}
      </div>
      {choosing && <ChooseTier p={p} open={choosing} onClose={() => setChoosing(false)} onPick={addQty} />}
    </article>
  );
}
