import { COL } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { audit } from "@/lib/security/audit";
import { body, HttpError, requireUser, route } from "@/lib/security/authorization";
import { toDocs } from "@/lib/services/marketplace/products";
import { categories } from "@/lib/services/marketplace/categories";
import { fabrics } from "@/lib/services/marketplace/fabrics";
import { z } from "zod";

/** Admin adds a product. The batch ID goes to productPrivate/{id}, which only the admin can read. */
export const POST = route(async (req) => {
  const me = await requireUser(req, { admin: true });
  const input = await body(req, z.record(z.string(), z.unknown()));
  const { pub, batchId } = toDocs(input);
  if (!(await categories.has(pub.category))) throw new HttpError(400, "That category no longer exists. Choose another.");
  if (pub.fabricType && !(await fabrics.has(pub.fabricType))) throw new HttpError(400, "That fabric type isn't in your list. Choose another or add it.");
  const db = adminDb();
  const ref = db.collection(COL.products).doc();
  const now = Date.now();
  const batch = db.batch();
  batch.set(ref, { ...pub, sold: 0, createdAt: now, updatedAt: now });
  batch.set(db.collection(COL.productPrivate).doc(ref.id), { batchId, updatedAt: now });
  await batch.commit();
  await audit(null, { actorId: me.uid, action: "product.create", entity: "product", entityId: ref.id, after: { title: pub.title, status: pub.status } });
  return { id: ref.id, status: pub.status };
});
