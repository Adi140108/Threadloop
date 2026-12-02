"use client";
import { FabricSchema } from "@threadloop/shared";
import { useAllProducts } from "@/hooks/useShopData";
import { refreshFabrics, useFabrics } from "@/hooks/useFabrics";
import { ManagedList } from "@/components/admin/ManagedList";

/** Add, rename and delete the fabric types offered when adding a product. */
export default function Fabrics() {
  const fabrics = useFabrics();
  const { data: products } = useAllProducts();
  return (
    <ManagedList
      title="Fabric types"
      sub="Offered when adding a product, and used in the shop's fabric filter. Renaming one renames it on its products."
      noun="fabric type"
      endpoint="/api/fabrics"
      items={fabrics}
      refresh={refreshFabrics}
      used={(f) => (products || []).filter((p) => p.fabricType === f.name).length}
      schema={FabricSchema}
      placeholder="e.g. Waffle knit"
    />
  );
}
