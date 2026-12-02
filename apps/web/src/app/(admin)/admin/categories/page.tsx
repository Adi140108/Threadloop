"use client";
import { CategorySchema } from "@threadloop/shared";
import { useAllProducts } from "@/hooks/useShopData";
import { refreshCategories, useCategories } from "@/hooks/useCategories";
import { ManagedList } from "@/components/admin/ManagedList";

/** Add, rename and delete categories. The shop filters and product form follow immediately. */
export default function Categories() {
  const { categories } = useCategories();
  const { data: products } = useAllProducts();
  return (
    <ManagedList
      title="Categories"
      sub="Used in the shop filters, the product form and product pages."
      noun="category"
      endpoint="/api/categories"
      items={categories}
      refresh={refreshCategories}
      used={(c) => (products || []).filter((p) => p.category === c.id).length}
      schema={CategorySchema}
      placeholder="e.g. Kitchen linen"
    />
  );
}
