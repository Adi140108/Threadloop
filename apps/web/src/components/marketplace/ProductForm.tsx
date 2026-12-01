"use client";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useState } from "react";
import { MATERIALS, ProductSchema, type MaterialKey, type Photo, type ProductDoc } from "@threadloop/shared";
import { refreshFabrics, useFabrics } from "@/hooks/useFabrics";
import { refreshCategories, useCategories } from "@/hooks/useCategories";
import { SearchSelect } from "@/components/ui/SearchSelect";
import { api, ApiError } from "@/lib/utils/api";
import { useToast } from "@/contexts/ToastContext";
import { Field, Spinner } from "@/components/ui";
import { ImageUploader } from "./ImageUploader";

type Initial = Partial<ProductDoc> & { batchId?: string };

const toRupees = (paise?: number | null) => (paise ? String(paise / 100) : "");
/** "" → null (not entered); invalid → NaN. */
function toPaise(s: string): number | null {
  const v = s.trim();
  if (!v) return null;
  return /^\d{1,7}(\.\d{1,2})?$/.test(v) ? Math.round(Number(v) * 100) : NaN;
}

/** Add / edit a product. Validated here with the same rules the server uses. */
export function ProductForm({ initial, id }: { initial?: Initial; id?: string }) {
  const router = useRouter();
  const toast = useToast();
  const [f, setF] = useState({
    title: initial?.title ?? "",
    description: initial?.description ?? "",
    wasteUsed: initial?.wasteUsed ?? "",
    material: (initial?.material ?? "") as MaterialKey | "",
    category: initial?.category ?? "",
    fabricType: initial?.fabricType ?? "",
    batchId: initial?.batchId ?? "",
    unit: initial?.unit ?? "piece",
    retail: toRupees(initial?.retailPricePaise),
    wholesale: toRupees(initial?.wholesalePricePaise),
    minQty: initial?.wholesaleMinQty ? String(initial.wholesaleMinQty) : "",
    stock: initial?.stock !== undefined ? String(initial.stock) : "",
    featured: initial?.featured ?? false,
  });
  const [images, setImages] = useState<Photo[]>(initial?.images ?? []);
  const [errors, setErrors] = useState<Record<string, string>>({});
  const [formError, setFormError] = useState("");
  const [busy, setBusy] = useState<"" | "live" | "draft">("");
  const { categories } = useCategories();
  const fabrics = useFabrics();
  // An older product may carry a type that has since left the list; keep it visible until changed.
  const fabricOptions = [...(fabrics || []).map((x) => x.name), ...(f.fabricType && !fabrics?.some((x) => x.name === f.fabricType) ? [f.fabricType] : [])].map((v) => ({ value: v, label: v }));
  const choose = (k: "category" | "fabricType") => (v: string) => {
    setF((x) => ({ ...x, [k]: v }));
    setErrors((x) => ({ ...x, [k]: "" }));
  };
  async function createCategory(name: string) {
    const c = await api<{ id: string }>("/api/categories", { body: { name } });
    await refreshCategories();
    toast(`Added category "${name}"`);
    return c.id;
  }

  async function createFabric(name: string) {
    const c = await api<{ name: string }>("/api/fabrics", { body: { name } });
    await refreshFabrics();
    toast(`Added fabric type "${c.name}"`);
    return c.name;
  }

  const set = (k: keyof typeof f) => (e: React.ChangeEvent<HTMLInputElement | HTMLTextAreaElement | HTMLSelectElement>) => {
    setF((x) => ({ ...x, [k]: e.target.value }));
    setErrors((x) => ({ ...x, [k]: "" }));
  };

  async function save(status: "live" | "draft") {
    setFormError("");
    const retail = toPaise(f.retail);
    const wholesale = toPaise(f.wholesale);
    const local: Record<string, string> = {};
    if (Number.isNaN(retail)) local.retailPricePaise = "Use numbers only, e.g. 499 or 12.50";
    if (Number.isNaN(wholesale)) local.wholesalePricePaise = "Use numbers only, e.g. 399 or 9.75";
    if (f.stock.trim() === "") local.stock = "Enter how many you have";
    if (!f.fabricType.trim()) local.fabricType = "Choose the type of fabric";
    if (!f.category) local.category = "Choose a category";
    const payload = {
      title: f.title,
      description: f.description,
      wasteUsed: f.wasteUsed,
      material: f.material,
      fabricType: f.fabricType,
      category: f.category,
      batchId: f.batchId,
      images,
      retailPricePaise: Number.isNaN(retail) ? null : retail,
      wholesalePricePaise: Number.isNaN(wholesale) ? null : wholesale,
      wholesaleMinQty: wholesale === null || !f.minQty.trim() ? null : Number(f.minQty),
      unit: f.unit,
      stock: Number(f.stock || 0),
      featured: f.featured,
      status,
    };
    const parsed = ProductSchema.safeParse(payload);
    if (!parsed.success) for (const i of parsed.error.issues) local[String(i.path[0] ?? "form")] ??= i.message;
    if (Object.keys(local).length) {
      setErrors(local);
      setFormError("Please fix the highlighted fields.");
      return;
    }
    setErrors({});
    setBusy(status);
    try {
      if (id) await api(`/api/products/${id}`, { method: "PATCH", body: parsed.data });
      else await api("/api/products", { body: parsed.data });
      toast(status === "draft" ? "Saved as draft" : id ? "Product updated" : "Product is live in the shop");
      router.push("/admin/products");
    } catch (e) {
      if (e instanceof ApiError) setErrors(e.fields);
      setFormError((e as Error).message);
      setBusy("");
    }
  }

  return (
    <form
      noValidate
      onSubmit={(e) => {
        e.preventDefault();
        save("live");
      }}
      className="grid gap-6 xl:grid-cols-[1fr_380px]"
    >
      <div className="grid content-start gap-6">
        <section className="card grid gap-3 p-5">
          <h2 className="font-semibold">
            Photos<span className="text-problem"> *</span>
          </h2>
          <ImageUploader
            value={images}
            onChange={(v) => {
              setImages(v);
              setErrors((x) => ({ ...x, images: "" }));
            }}
            error={errors.images}
          />
        </section>

        <section className="card grid gap-4 p-5">
          <h2 className="font-semibold">Details</h2>
          <Field id="title" label="Product name" required error={errors.title}>
            <input id="title" className="input" maxLength={100} value={f.title} onChange={set("title")} aria-invalid={!!errors.title} placeholder="Recycled cotton throw" />
          </Field>
          <Field id="description" label="Description" required error={errors.description}>
            <textarea id="description" className="input" rows={4} maxLength={3000} value={f.description} onChange={set("description")} aria-invalid={!!errors.description} placeholder="Size, feel, care instructions" />
          </Field>
          <Field id="wasteUsed" label="What waste was used to make it" required error={errors.wasteUsed} help="Shown to customers on the product page.">
            <input id="wasteUsed" className="input" maxLength={300} value={f.wasteUsed} onChange={set("wasteUsed")} aria-invalid={!!errors.wasteUsed} placeholder="Cotton knit cut pieces from garment units" />
          </Field>
          <Field label="Material type" required error={errors.material}>
            <div className="flex flex-wrap gap-2" role="radiogroup" aria-label="Material type">
              {MATERIALS.map((m) => (
                <button
                  key={m.id}
                  type="button"
                  role="radio"
                  aria-checked={f.material === m.id}
                  aria-pressed={f.material === m.id}
                  onClick={() => {
                    setF((x) => ({ ...x, material: m.id }));
                    setErrors((x) => ({ ...x, material: "" }));
                  }}
                  className="choice"
                  style={{ ["--fill" as string]: m.fill, ["--text" as string]: m.text, ["--tint" as string]: m.tint }}
                >
                  <i className="inline-block h-2.5 w-2.5 rounded-full" style={{ background: m.fill }} />
                  {m.name}
                </button>
              ))}
            </div>
          </Field>
          <div className="grid gap-4 sm:grid-cols-2">
            <Field id="fabricType" label="Type of fabric" required error={errors.fabricType}>
              <SearchSelect
                id="fabricType"
                value={f.fabricType}
                options={fabricOptions}
                onChange={choose("fabricType")}
                onCreate={createFabric}
                createHint="Type a new name to add it"
                placeholder={fabrics ? "Select or search fabric type…" : "Loading…"}
                invalid={!!errors.fabricType}
              />
              <span className="help">
                Pick from the list, or type a new one to add it. <Link href="/admin/fabrics">Manage fabric types</Link>
              </span>
            </Field>
            <Field id="category" label="Category" required error={errors.category} help="Search, or add a new category.">
              <SearchSelect
                id="category"
                value={f.category}
                options={(categories || []).map((c) => ({ value: c.id, label: c.name }))}
                onChange={choose("category")}
                onCreate={createCategory}
                placeholder={categories ? "Search categories…" : "Loading…"}
                invalid={!!errors.category}
              />
            </Field>
          </div>
          <div className="grid gap-4 sm:grid-cols-2">
            <Field id="batchId" label="Batch ID" required error={errors.batchId} help="Only you can see this. Never shown to customers.">
              <input id="batchId" className="input figure" maxLength={60} value={f.batchId} onChange={set("batchId")} aria-invalid={!!errors.batchId} placeholder="e.g. TPR-2026-014" />
            </Field>
          </div>
        </section>

        <section className="card grid gap-4 p-5">
          <div>
            <h2 className="font-semibold">Pricing</h2>
            <p className="help mt-1">Enter a retail price, a wholesale price, or both. At least one is required. Wholesale price is per piece (or kg).</p>
          </div>
          <div className="grid gap-4 sm:grid-cols-3">
            <Field id="unit" label="Sold by">
              <select id="unit" className="input" value={f.unit} onChange={set("unit")}>
                <option value="piece">Piece</option>
                <option value="kg">Kilogram</option>
              </select>
            </Field>
            <Field id="retail" label={`Retail price ₹ / ${f.unit}`} error={errors.retailPricePaise}>
              <input id="retail" className="input figure" inputMode="decimal" value={f.retail} onChange={(e) => { set("retail")(e); setErrors((x) => ({ ...x, retailPricePaise: "" })); }} aria-invalid={!!errors.retailPricePaise} placeholder="e.g. 499" />
            </Field>
            <Field id="wholesale" label={`Wholesale price ₹ / ${f.unit}`} error={errors.wholesalePricePaise}>
              <input id="wholesale" className="input figure" inputMode="decimal" value={f.wholesale} onChange={(e) => { set("wholesale")(e); setErrors((x) => ({ ...x, wholesalePricePaise: "", retailPricePaise: "" })); }} aria-invalid={!!errors.wholesalePricePaise} placeholder="e.g. 399" />
            </Field>
          </div>
          <div className="grid gap-4 sm:grid-cols-3">
            <Field
              id="minQty"
              label="Minimum wholesale quantity"
              required={!!f.wholesale.trim()}
              error={errors.wholesaleMinQty}
              help={f.wholesale.trim() ? "Orders of this many or more get the wholesale price." : "Only needed with a wholesale price."}
            >
              <input
                id="minQty"
                className="input figure"
                inputMode="numeric"
                disabled={!f.wholesale.trim()}
                value={f.minQty}
                onChange={(e) => {
                  setF((x) => ({ ...x, minQty: e.target.value.replace(/\D/g, "").slice(0, 6) }));
                  setErrors((x) => ({ ...x, wholesaleMinQty: "" }));
                }}
                aria-invalid={!!errors.wholesaleMinQty}
                placeholder="e.g. 10"
              />
            </Field>
            <Field id="stock" label={`Stock (${f.unit === "kg" ? "kg" : "pieces"})`} required error={errors.stock}>
              <input
                id="stock"
                className="input figure"
                inputMode="numeric"
                value={f.stock}
                onChange={(e) => {
                  setF((x) => ({ ...x, stock: e.target.value.replace(/\D/g, "").slice(0, 7) }));
                  setErrors((x) => ({ ...x, stock: "" }));
                }}
                aria-invalid={!!errors.stock}
                placeholder="e.g. 50"
              />
            </Field>
          </div>
        </section>
      </div>

      <aside className="grid h-fit gap-4 xl:sticky xl:top-6">
        <section className="card grid gap-3 p-5">
          <label className="flex items-center gap-2 text-sm">
            <input type="checkbox" className="h-4 w-4 accent-green-700" checked={f.featured} onChange={(e) => setF((x) => ({ ...x, featured: e.target.checked }))} />
            Show on the home page first
          </label>
          {formError && (
            <p className="banner banner-problem" role="alert">
              {formError}
            </p>
          )}
          <button className="btn btn-primary btn-field" disabled={!!busy}>
            {busy === "live" && <Spinner />}
            {busy === "live" ? "Saving…" : id ? "Save & publish" : "Publish to shop"}
          </button>
          <button type="button" className="btn btn-secondary" disabled={!!busy} onClick={() => save("draft")}>
            {busy === "draft" && <Spinner />}
            Save as draft
          </button>
          <button type="button" className="btn btn-quiet" onClick={() => router.push("/admin/products")}>
            Cancel
          </button>
        </section>
      </aside>
    </form>
  );
}
