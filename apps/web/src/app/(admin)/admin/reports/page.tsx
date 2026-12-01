"use client";
import { useState } from "react";
import { collection, getDocs } from "firebase/firestore";
import { COL, MATERIAL_BY_ID, type OrderDoc, type ProductDoc } from "@threadloop/shared";
import { db } from "@/lib/firebase/client";
import { useToast } from "@/contexts/ToastContext";
import { api } from "@/lib/utils/api";
import { PageHeader, Spinner } from "@/components/ui";

type Row = (string | number)[];
const money = (p: number | null | undefined) => (p ? p / 100 : "");
const iso = (ms: number) => new Date(ms).toISOString().slice(0, 19).replace("T", " ");

/** Quotes cells and blocks spreadsheet formulas (a cell starting with = + - @). */
const cell = (v: string | number) => {
  let s = String(v ?? "");
  if (typeof v === "string" && /^[=+\-@]/.test(s)) s = `'${s}`;
  return /[",\n]/.test(s) ? `"${s.replace(/"/g, '""')}"` : s;
};

async function productRows(): Promise<Row[]> {
  const [products, priv, cats] = await Promise.all([
    getDocs(collection(db, COL.products)),
    getDocs(collection(db, COL.productPrivate)),
    api<{ categories: { id: string; name: string }[] }>("/api/categories"),
  ]);
  const batch = new Map(priv.docs.map((d) => [d.id, d.get("batchId") as string]));
  const category = new Map(cats.categories.map((c) => [c.id, c.name]));
  return [
    ["name", "batch_id", "material", "fabric_type", "waste_used", "category", "retail_rupees", "wholesale_rupees", "min_wholesale_qty", "unit", "stock", "sold", "status"],
    ...products.docs.map((d) => {
      const p = d.data() as ProductDoc;
      return [p.title, batch.get(d.id) || "", MATERIAL_BY_ID[p.material]?.name || p.material, p.fabricType || "", p.wasteUsed, category.get(p.category) || p.category, money(p.retailPricePaise), money(p.wholesalePricePaise), p.wholesaleMinQty ?? "", p.unit, p.stock, p.sold || 0, p.status];
    }),
  ];
}

async function orderRows(): Promise<Row[]> {
  const [orders, priv] = await Promise.all([getDocs(collection(db, COL.orders)), getDocs(collection(db, COL.productPrivate))]);
  const batch = new Map(priv.docs.map((d) => [d.id, d.get("batchId") as string]));
  return [
    ["order", "date_utc", "customer", "phone", "email", "company", "gstin", "door", "area", "city", "state", "pincode", "product", "batch_id", "qty", "price_type", "unit_price_rupees", "line_rupees", "order_total_rupees", "status", "payment", "payment_id", "payment_mode", "receipt"],
    ...orders.docs.flatMap((d) => {
      const o = d.data() as OrderDoc;
      return o.items.map((i) => [o.number, iso(o.createdAt), o.address.name, o.address.phone, o.buyerEmail || "", o.business?.company || "", o.business?.gstin || "", o.address.line1, o.address.area || "", o.address.city, o.address.state || "", o.address.pincode, i.title, batch.get(i.productId) || "", i.qty, i.tier, i.unitPricePaise / 100, (i.unitPricePaise * i.qty) / 100, o.totalPaise / 100, o.status, o.payment.status, o.payment.paymentId || "", o.payment.mode || "", o.receiptNumber || ""]);
    }),
  ];
}

const REPORTS = [
  { id: "products", title: "Products", text: "Every product with batch ID, material, fabric type, category, prices and stock.", load: productRows },
  { id: "orders", title: "Orders", text: "One line per product ordered, with customer, business and payment details.", load: orderRows },
];

export default function Reports() {
  const [busy, setBusy] = useState("");
  const toast = useToast();
  async function download(r: (typeof REPORTS)[number]) {
    setBusy(r.id);
    try {
      const rows = await r.load();
      const csv = "﻿" + rows.map((row) => row.map(cell).join(",")).join("\r\n");
      const url = URL.createObjectURL(new Blob([csv], { type: "text/csv;charset=utf-8" }));
      const a = Object.assign(document.createElement("a"), { href: url, download: `threadloop-${r.id}-${new Date().toISOString().slice(0, 10)}.csv` });
      document.body.appendChild(a);
      a.click();
      a.remove();
      URL.revokeObjectURL(url);
      toast(`${rows.length - 1} rows exported`);
    } catch (e) {
      toast((e as Error).message, { tone: "error" });
    } finally {
      setBusy("");
    }
  }
  return (
    <>
      <PageHeader title="Reports" sub="CSV files that open in Excel or Google Sheets." />
      <div className="grid gap-3 md:grid-cols-2">
        {REPORTS.map((r) => (
          <div key={r.id} className="card flex flex-wrap items-center justify-between gap-4 p-5">
            <div>
              <b className="font-semibold">{r.title}</b>
              <p className="text-[13px] text-muted">{r.text}</p>
            </div>
            <button className="btn btn-secondary btn-sm" onClick={() => download(r)} disabled={!!busy}>
              {busy === r.id && <Spinner />}
              Download CSV
            </button>
          </div>
        ))}
      </div>
    </>
  );
}
