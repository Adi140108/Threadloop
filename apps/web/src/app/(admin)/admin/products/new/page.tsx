"use client";
import { PageHeader } from "@/components/ui";
import { ProductForm } from "@/components/marketplace/ProductForm";

export default function NewProduct() {
  return (
    <>
      <PageHeader title="Add product" sub="Publishing puts it in the shop right away." />
      <ProductForm />
    </>
  );
}
