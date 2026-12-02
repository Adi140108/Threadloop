"use client";
import Link from "next/link";
import { useParams, useRouter } from "next/navigation";
import { useProduct, type AdminProduct } from "@/hooks/useShopData";
import { PageHeader, StatusChip } from "@/components/ui";
import { ProductForm } from "@/components/marketplace/ProductForm";
import { DeleteProductButton } from "@/components/marketplace/DeleteProductButton";

export default function EditProduct() {
  const { id } = useParams<{ id: string }>();
  const router = useRouter();
  const { data: product, loading } = useProduct<AdminProduct>(id);
  const priv = product ? { batchId: product.batchId } : null;

  if (loading) return <div className="skeleton h-96" />;
  if (!product)
    return (
      <p>
        Product not found. <Link href="/admin/products">Back to products</Link>
      </p>
    );
  return (
    <>
      <PageHeader
        title={product.title}
        sub={
          <span className="flex items-center gap-2">
            <StatusChip kind="product" status={product.status} /> {product.sold || 0} sold
          </span>
        }
        actions={
          <>
            {product.status === "live" && (
              <Link className="btn btn-secondary" href={`/products/${id}`}>
                View in shop
              </Link>
            )}
            <DeleteProductButton id={id} title={product.title} className="btn btn-danger" onDeleted={() => router.replace("/admin/products")} />
          </>
        }
      />
      {/* Keyed by id: the form takes its starting values once, so live updates don't overwrite typing. */}
      <ProductForm key={id} id={id} initial={{ ...product, batchId: priv?.batchId ?? "" }} />
    </>
  );
}
