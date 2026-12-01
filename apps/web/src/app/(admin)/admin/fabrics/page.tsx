"use client";
import { useMemo } from "react";
import { collection, query } from "firebase/firestore";
import { COL, FabricSchema, type ProductDoc } from "@threadloop/shared";
import { db } from "@/lib/firebase/client";
import { useLiveQuery } from "@/hooks/useLive";
import { refreshFabrics, useFabrics } from "@/hooks/useFabrics";
import { ManagedList } from "@/components/admin/ManagedList";

/** Add, rename and delete the fabric types offered when adding a product. */
export default function Fabrics() {
  const fabrics = useFabrics();
  const { data: products } = useLiveQuery<ProductDoc>(useMemo(() => query(collection(db, COL.products)), []));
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
