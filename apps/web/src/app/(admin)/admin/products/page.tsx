"use client";
import Link from "next/link";
import { useMemo, useState } from "react";
import { collection, query } from "firebase/firestore";
import { COL, MATERIAL_BY_ID, type ProductDoc, type ProductStatus } from "@threadloop/shared";
import { db } from "@/lib/firebase/client";
import { useLiveQuery, type WithId } from "@/hooks/useLive";
import { useBatchIds } from "@/hooks/useBatchIds";
import { useCategories } from "@/hooks/useCategories";
import { useToast } from "@/contexts/ToastContext";
import { api } from "@/lib/utils/api";
import { cld } from "@/lib/integrations/cloudinary";
import { rupees } from "@/lib/utils/format";
import { EmptyState, MaterialChip, PageHeader, SkeletonRows, StatusChip } from "@/components/ui";
import { DeleteProductButton } from "@/components/marketplace/DeleteProductButton";

const TABS = [
  { id: "all", label: "All" },
  { id: "live", label: "Live" },
  { id: "draft", label: "Draft" },
] as const;

/** Product table — includes the batch ID, which customers never see. */
export default function AdminProducts() {
  const { data, error } = useLiveQuery<ProductDoc>(useMemo(() => query(collection(db, COL.products)), []));
  const batches = useBatchIds();
  const { name: categoryName } = useCategories();
  const [tab, setTab] = useState<(typeof TABS)[number]["id"]>("all");
  const [q, setQ] = useState("");
  const toast = useToast();

  const matchesTab = (p: ProductDoc) => tab === "all" || p.status === tab;
  const list = (data || [])
    .filter(matchesTab)
    .filter((p) => {
      const t = q.trim().toLowerCase();
      return !t || `${p.title} ${batches[p.id] || ""} ${p.wasteUsed} ${p.fabricType || ""} ${categoryName(p.category)} ${MATERIAL_BY_ID[p.material]?.name}`.toLowerCase().includes(t);
    })
    .sort((a, b) => b.updatedAt - a.updatedAt);
  const count = (t: (typeof TABS)[number]["id"]) => (data || []).filter((p) => t === "all" || p.status === t).length;

  async function setStatus(p: WithId<ProductDoc>, status: ProductStatus, msg: string) {
    try {
      await api(`/api/products/${p.id}`, { method: "PATCH", body: { status } });
      toast(msg);
    } catch (e) {
      toast((e as Error).message, { tone: "error" });
    }
  }

  const price = (v: number | null) => (v ? rupees(v) : <span className="text-subtle">—</span>);

  const actions = (p: WithId<ProductDoc>) => (
    <>
      <Link href={`/admin/products/${p.id}`} className="btn btn-quiet btn-sm">
        Edit
      </Link>
      {p.status === "live" ? (
        <button className="btn btn-quiet btn-sm" onClick={() => setStatus(p, "draft", "Hidden from the shop")}>
          Hide
        </button>
      ) : (
        <button className="btn btn-quiet btn-sm" onClick={() => setStatus(p, "live", "Live in the shop")}>
          Publish
        </button>
      )}
      <DeleteProductButton id={p.id} title={p.title} className="btn btn-quiet btn-sm text-problem" />
    </>
  );

  return (
    <>
      <PageHeader
        title="Products"
        sub="Batch IDs are visible only here."
        actions={
          <Link href="/admin/products/new" className="btn btn-primary">
            Add product
          </Link>
        }
      />
      <div className="mb-4 flex flex-wrap items-center gap-2">
        {TABS.map((t) => (
          <button key={t.id} className="choice h-9" aria-pressed={tab === t.id} onClick={() => setTab(t.id)}>
            {t.label} <span className="figure text-xs text-muted">{count(t.id)}</span>
          </button>
        ))}
        <input className="input h-9 w-full sm:ml-auto sm:max-w-xs" placeholder="Search name, batch ID, fabric…" value={q} onChange={(e) => setQ(e.target.value)} aria-label="Search products" />
      </div>
      {error && <p className="banner banner-problem mb-4">{error}</p>}
      {/* Phones: one card per product, so every action is on screen. */}
      {!!list.length && (
        <ul className="grid gap-3 md:hidden">
          {list.map((p) => (
            <li key={p.id} className="card grid gap-3 p-3">
              <div className="flex gap-3">
                <span className="h-16 w-16 shrink-0 overflow-hidden rounded-sm bg-greige">
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  {p.images?.[0] && <img src={cld(p.images[0].url, 160)} alt="" className="h-full w-full object-cover" />}
                </span>
                <div className="min-w-0 flex-1">
                  <Link href={`/admin/products/${p.id}`} className="line-clamp-2 font-semibold text-ink">
                    {p.title}
                  </Link>
                  <p className="text-[13px] text-muted">
                    Batch <span className="figure text-ink">{batches[p.id] || "—"}</span> · {categoryName(p.category)}
                    {p.fabricType ? ` · ${p.fabricType}` : ""}
                  </p>
                  <div className="mt-1 flex flex-wrap items-center gap-1.5">
                    <StatusChip kind="product" status={p.status} />
                    <MaterialChip id={p.material} small />
                  </div>
                </div>
              </div>
              <dl className="grid grid-cols-4 gap-2 rounded-sm bg-paper p-2 text-center text-[13px]">
                {([["Retail", price(p.retailPricePaise)], ["Wholesale", price(p.wholesalePricePaise)], ["Stock", p.stock], ["Sold", p.sold || 0]] as const).map(([k, v]) => (
                  <div key={k}>
                    <dt className="text-[11px] text-muted">{k}</dt>
                    <dd className="figure m-0">{v}</dd>
                  </div>
                ))}
              </dl>
              <div className="flex flex-wrap gap-1">{actions(p)}</div>
            </li>
          ))}
        </ul>
      )}
      <div className={`card overflow-x-auto ${list.length ? "hidden md:block" : ""}`}>
        {!data ? (
          <div className="p-4">
            <SkeletonRows />
          </div>
        ) : !list.length ? (
          <div className="px-5">
            <EmptyState
              title={data.length ? "Nothing matches" : "No products yet"}
              text={data.length ? "Try another tab or search." : "Add your first product. It appears in the shop as soon as you publish it."}
              action={
                <Link href="/admin/products/new" className="btn btn-primary btn-sm">
                  Add product
                </Link>
              }
            />
          </div>
        ) : (
          <table className="table min-w-[1280px]">
            <thead>
              <tr>
                <th>Product</th>
                <th>Batch ID</th>
                <th>Category</th>
                <th>Material</th>
                <th>Fabric type</th>
                <th>Waste used</th>
                <th className="text-right">Retail</th>
                <th className="text-right">Wholesale</th>
                <th className="text-right">Min qty</th>
                <th className="text-right">Stock</th>
                <th className="text-right">Sold</th>
                <th>Status</th>
                <th className="text-right">Actions</th>
              </tr>
            </thead>
            <tbody>
              {list.map((p) => (
                <tr key={p.id}>
                  <td>
                    <div className="flex items-center gap-3">
                      <span className="h-11 w-11 shrink-0 overflow-hidden rounded-sm bg-greige">
                        {/* eslint-disable-next-line @next/next/no-img-element */}
                        {p.images?.[0] && <img src={cld(p.images[0].url, 120)} alt="" className="h-full w-full object-cover" />}
                      </span>
                      <Link href={`/admin/products/${p.id}`} className="max-w-[200px] font-medium text-ink hover:underline">
                        {p.title}
                      </Link>
                    </div>
                  </td>
                  <td className="figure whitespace-nowrap">{batches[p.id] || "—"}</td>
                  <td className="whitespace-nowrap">{categoryName(p.category)}</td>
                  <td>
                    <MaterialChip id={p.material} small />
                  </td>
                  <td className="whitespace-nowrap">{p.fabricType || <span className="text-subtle">Not set</span>}</td>
                  <td className="max-w-[220px] text-[13px] text-muted">
                    <span className="line-clamp-2">{p.wasteUsed}</span>
                  </td>
                  <td className="figure text-right">{price(p.retailPricePaise)}</td>
                  <td className="figure text-right">{price(p.wholesalePricePaise)}</td>
                  <td className="figure text-right">{p.wholesaleMinQty ?? <span className="text-subtle">—</span>}</td>
                  <td className={`figure text-right ${p.stock <= 5 ? "text-problem" : ""}`}>{p.stock}</td>
                  <td className="figure text-right">{p.sold || 0}</td>
                  <td>
                    <StatusChip kind="product" status={p.status} />
                  </td>
                  <td>
                    <div className="flex justify-end gap-1 whitespace-nowrap">{actions(p)}</div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </div>
    </>
  );
}
