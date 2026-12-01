import "server-only";
import { COL, FABRIC_TYPES } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { namedList } from "./named-list";

/** Products store the fabric type's name, so it reads well in filters, product pages and reports. */
export const fabrics = namedList({
  collection: COL.fabrics,
  flag: "fabrics",
  noun: "fabric type",
  field: "fabricType",
  productsStore: "name",
  // The usual fabric types, plus any already typed on a product.
  defaults: async () => {
    const used = (await adminDb().collection(COL.products).get()).docs.map((d) => d.get("fabricType") as string | undefined);
    const names = new Map<string, string>();
    for (const name of [...FABRIC_TYPES, ...used]) if (name?.trim()) names.set(name.trim().toLowerCase(), name.trim());
    return [...names.values()].map((name, i) => ({ id: `${name.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "") || "fabric"}-${i + 1}`, name }));
  },
});
