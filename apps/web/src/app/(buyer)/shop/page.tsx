"use client";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { Suspense, useMemo, useState } from "react";
import { collection, query, where } from "firebase/firestore";
import {
  COL,
  hasRetail,
  hasWholesale,
  inStock,
  MATERIAL_BY_ID,
  MATERIALS,
  PRICE_FILTERS,
  pricesFor,
  sortPrice,
  type PriceFilter,
  type ProductDoc,
} from "@threadloop/shared";
import { db } from "@/lib/firebase/client";
import { useLiveQuery } from "@/hooks/useLive";
import { useCategories } from "@/hooks/useCategories";
import { ProductCard } from "@/components/marketplace/ProductCard";
import { PriceSlider } from "@/components/marketplace/PriceSlider";
import { Sheet } from "@/components/ui";

const SORTS = { new: "Newest", low: "Price: low to high", high: "Price: high to low" } as const;
type Dimension = "category" | "material" | "fabric" | "price" | "range" | "stock";

/** All filters live in the URL, so a filtered view can be shared or bookmarked. */
function useFilters() {
  const sp = useSearchParams();
  const router = useRouter();
  const path = usePathname();
  const list = (k: string) => (sp.get(k) || "").split(",").filter(Boolean);
  const f = {
    category: sp.get("category") || "all",
    materials: list("material").filter((m) => m in MATERIAL_BY_ID),
    fabrics: list("fabric"),
    price: (PRICE_FILTERS.some((p) => p.id === sp.get("price")) ? sp.get("price") : "all") as PriceFilter,
    min: sp.get("min") ? Number(sp.get("min")) : null,
    max: sp.get("max") ? Number(sp.get("max")) : null,
    stock: sp.get("stock") === "1",
    sort: (sp.get("sort") || "new") as keyof typeof SORTS,
    q: sp.get("q") || "",
  };
  const set = (patch: Record<string, string>) => {
    const next = new URLSearchParams(sp.toString());
    for (const [k, v] of Object.entries(patch)) {
      if (!v || v === "all" || (k === "sort" && v === "new")) next.delete(k);
      else next.set(k, v);
    }
    const s = next.toString();
    router.replace(s ? `${path}?${s}` : path, { scroll: false });
  };
  const activeCount = [f.category !== "all", f.materials.length > 0, f.fabrics.length > 0, f.price !== "all", f.min !== null || f.max !== null, f.stock].filter(Boolean).length;
  return { ...f, set, activeCount, clear: () => router.replace(path, { scroll: false }) };
}
type Filters = ReturnType<typeof useFilters>;
type P = ProductDoc & { id: string };

const matchesPriceType = (p: P, t: PriceFilter) =>
  t === "all" || (t === "retail" && hasRetail(p)) || (t === "wholesale" && hasWholesale(p)) || (t === "both" && hasRetail(p) && hasWholesale(p));

/** Does the product pass every filter except `skip`? Used for results, option counts and slider ends. */
function matches(p: P, f: Filters, range: [number, number] | null, skip?: Dimension) {
  const t = f.q.trim().toLowerCase();
  if (t && !`${p.title} ${p.description} ${p.wasteUsed} ${p.fabricType || ""} ${MATERIAL_BY_ID[p.material]?.name}`.toLowerCase().includes(t)) return false;
  if (skip !== "category" && f.category !== "all" && p.category !== f.category) return false;
  if (skip !== "material" && f.materials.length && !f.materials.includes(p.material)) return false;
  if (skip !== "fabric" && f.fabrics.length && !f.fabrics.includes(p.fabricType || "")) return false;
  if (skip !== "price" && !matchesPriceType(p, f.price)) return false;
  if (skip !== "stock" && f.stock && !inStock(p)) return false;
  if (skip !== "range" && range && !pricesFor(p, f.price).some((v) => v >= range[0] * 100 && v <= range[1] * 100)) return false;
  return true;
}

/** Slider ends (rupees) and the selected range, from products matching the other filters. */
function priceRange(all: P[], f: Filters) {
  const prices = all.filter((p) => matches(p, f, null, "range")).flatMap((p) => pricesFor(p, f.price));
  const lo = prices.length ? Math.floor(Math.min(...prices) / 100) : 0;
  const hi = prices.length ? Math.ceil(Math.max(...prices) / 100) : 0;
  const clamp = (v: number) => Math.min(hi, Math.max(lo, v));
  const from = f.min === null ? lo : clamp(f.min);
  const to = f.max === null ? hi : Math.max(from, clamp(f.max));
  const active: [number, number] | null = f.min === null && f.max === null ? null : [from, to];
  return { lo, hi, from, to, active, has: prices.length > 0 };
}

function Option({ type, name, checked, onChange, children, count }: { type: "radio" | "checkbox"; name?: string; checked: boolean; onChange: (on: boolean) => void; children: React.ReactNode; count: number }) {
  return (
    <label className={`flex cursor-pointer items-center gap-2 text-sm ${!count && !checked ? "text-subtle" : ""}`}>
      <input type={type} name={name} className="h-4 w-4 accent-green-700" checked={checked} onChange={(e) => onChange(e.target.checked)} />
      <span className="flex min-w-0 flex-1 items-center gap-2">{children}</span>
      <span className="figure text-xs text-muted">{count}</span>
    </label>
  );
}

function FilterPanel({ f, all, results }: { f: Filters; all: P[]; results: number }) {
  const { categories } = useCategories();
  const range = priceRange(all, f);
  const count = (dim: Dimension, test: (p: P) => boolean) => all.filter((p) => matches(p, f, range.active, dim) && test(p)).length;
  const fabrics = [...new Set(all.map((p) => p.fabricType).filter((x): x is string => !!x))].sort();
  const group = (title: string, children: React.ReactNode) => (
    <fieldset className="grid gap-2 border-b border-line pb-4 last:border-0">
      <legend className="mb-2 text-sm font-semibold">{title}</legend>
      {children}
    </fieldset>
  );
  const toggle = (key: "material" | "fabric", current: string[], value: string, on: boolean) => f.set({ [key]: (on ? [...current, value] : current.filter((x) => x !== value)).join(",") });

  return (
    <div className="grid gap-4">
      <div className="flex items-baseline justify-between gap-2" aria-live="polite">
        <h2 className="text-base font-semibold">Filters</h2>
        <span className="figure rounded-full bg-mint-50 px-2.5 py-0.5 text-[13px] text-green-700">
          {results} product{results === 1 ? "" : "s"}
        </span>
      </div>
      {group(
        "Price type",
        <div className="grid grid-cols-2 gap-1.5">
          {PRICE_FILTERS.map((p) => (
            <button key={p.id} type="button" className="choice h-9 justify-center rounded-sm px-2" aria-pressed={f.price === p.id} onClick={() => f.set({ price: p.id, min: "", max: "" })}>
              {p.name} <span className="figure text-xs text-muted">{count("price", (x) => matchesPriceType(x, p.id))}</span>
            </button>
          ))}
        </div>,
      )}
      {group(
        "Price (₹)",
        range.has ? (
          <PriceSlider
            min={range.lo}
            max={range.hi}
            from={range.from}
            to={range.to}
            onCommit={(a, b) => f.set({ min: a <= range.lo ? "" : String(a), max: b >= range.hi ? "" : String(b) })}
          />
        ) : (
          <p className="text-sm text-muted">No prices for these filters.</p>
        ),
      )}
      {group(
        "Category",
        <div className="grid gap-1.5">
          <Option type="radio" name="category" checked={f.category === "all"} onChange={() => f.set({ category: "all" })} count={count("category", () => true)}>
            All categories
          </Option>
          {(categories || []).map((c) => (
            <Option key={c.id} type="radio" name="category" checked={f.category === c.id} onChange={() => f.set({ category: c.id })} count={count("category", (p) => p.category === c.id)}>
              <span className="truncate">{c.name}</span>
            </Option>
          ))}
        </div>,
      )}
      {group(
        "Material",
        <div className="grid gap-1.5">
          {MATERIALS.map((m) => (
            <Option key={m.id} type="checkbox" checked={f.materials.includes(m.id)} onChange={(on) => toggle("material", f.materials, m.id, on)} count={count("material", (p) => p.material === m.id)}>
              <i className="h-2.5 w-2.5 shrink-0 rounded-full" style={{ background: m.fill }} />
              {m.name}
            </Option>
          ))}
        </div>,
      )}
      {fabrics.length > 0 &&
        group(
          "Fabric type",
          <div className="grid max-h-52 gap-1.5 overflow-y-auto pr-1">
            {fabrics.map((x) => (
              <Option key={x} type="checkbox" checked={f.fabrics.includes(x)} onChange={(on) => toggle("fabric", f.fabrics, x, on)} count={count("fabric", (p) => p.fabricType === x)}>
                <span className="truncate">{x}</span>
              </Option>
            ))}
          </div>,
        )}
      {group(
        "Availability",
        <Option type="checkbox" checked={f.stock} onChange={(on) => f.set({ stock: on ? "1" : "" })} count={count("stock", (p) => inStock(p))}>
          In stock only
        </Option>,
      )}
      {f.activeCount > 0 && (
        <button type="button" className="btn btn-secondary btn-sm" onClick={f.clear}>
          Clear all filters
        </button>
      )}
    </div>
  );
}

function Shop() {
  const f = useFilters();
  const { categories } = useCategories();
  const [open, setOpen] = useState(false);
  const live = useMemo(() => query(collection(db, COL.products), where("status", "==", "live")), []);
  const { data, error } = useLiveQuery<ProductDoc>(live);

  const range = priceRange(data || [], f);
  const list = (data || [])
    .filter((p) => matches(p, f, range.active))
    .sort((a, b) => {
      if (f.sort === "low") return sortPrice(a, f.price) - sortPrice(b, f.price);
      if (f.sort === "high") return sortPrice(b, f.price) - sortPrice(a, f.price);
      return b.createdAt - a.createdAt;
    });

  const category = categories?.find((c) => c.id === f.category)?.name;
  const title = category ?? (f.price === "wholesale" ? "Wholesale" : f.price === "retail" ? "Retail" : "Shop");

  return (
    <>
      <section className="band-mint">
        <div className="wrap py-10">
          <h1 className="font-display text-[clamp(32px,4.2vw,52px)] leading-none">{title}</h1>
          <p className="mt-3 max-w-[60ch] text-[16px] text-muted">
            Products made from textile waste. Buy single pieces at retail, or order the minimum quantity to get the wholesale price.
          </p>
        </div>
      </section>

      <div className="wrap grid gap-8 py-8 lg:grid-cols-[250px_1fr]">
        <aside className="hidden lg:block">
          <FilterPanel f={f} all={data || []} results={list.length} />
        </aside>
        <div className="min-w-0">
          <div className="mb-5 flex flex-wrap items-center gap-2">
            <button type="button" className="btn btn-secondary btn-sm lg:hidden" onClick={() => setOpen(true)}>
              Filters{f.activeCount ? ` (${f.activeCount})` : ""} · <span className="figure">{list.length}</span>
            </button>
            <input className="input h-9 min-w-[160px] flex-1" placeholder="Search products" value={f.q} onChange={(e) => f.set({ q: e.target.value })} aria-label="Search products" />
            <label className="flex items-center gap-2 text-sm">
              <span className="hidden text-muted sm:inline">Sort</span>
              <select className="input h-9 w-auto" value={f.sort} onChange={(e) => f.set({ sort: e.target.value })} aria-label="Sort products">
                {Object.entries(SORTS).map(([k, v]) => (
                  <option key={k} value={k}>
                    {v}
                  </option>
                ))}
              </select>
            </label>
          </div>
          {error && <p className="banner banner-problem mb-4">{error}</p>}
          {!data ? (
            <div className="grid grid-cols-2 gap-4 md:grid-cols-3 xl:grid-cols-4">
              {Array.from({ length: 8 }).map((_, i) => (
                <div key={i} className="skeleton aspect-[4/5]" />
              ))}
            </div>
          ) : list.length ? (
            <div className="grid grid-cols-2 gap-x-4 gap-y-10 md:grid-cols-3 xl:grid-cols-4">
              {list.map((p) => (
                <ProductCard key={p.id} p={p} />
              ))}
            </div>
          ) : (
            <div className="py-14">
              <h2 className="text-xl font-semibold">{data.length ? "Nothing matches these filters" : "The shop is getting ready"}</h2>
              <p className="mt-2 text-muted">{data.length ? "Try removing a filter or searching for something else." : "Products appear here as soon as they're published."}</p>
              {data.length > 0 && (
                <button className="btn btn-primary mt-4" onClick={f.clear}>
                  Clear filters
                </button>
              )}
            </div>
          )}
        </div>
      </div>

      <Sheet open={open} onClose={() => setOpen(false)} title="Filter products">
        <FilterPanel f={f} all={data || []} results={list.length} />
        <button className="btn btn-primary btn-field mt-4" onClick={() => setOpen(false)}>
          Show {list.length} product{list.length === 1 ? "" : "s"}
        </button>
      </Sheet>
    </>
  );
}

export default function Page() {
  return (
    <Suspense>
      <Shop />
    </Suspense>
  );
}
