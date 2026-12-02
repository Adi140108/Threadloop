import { z } from "zod";
import { COL, type ProductDoc } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { audit } from "@/lib/security/audit";
import { body, HttpError, optionalUser, requireUser, route } from "@/lib/security/authorization";
import { toDocs } from "@/lib/services/marketplace/products";
import { categories } from "@/lib/services/marketplace/categories";
import { fabrics } from "@/lib/services/marketplace/fabrics";

type Ctx = { params: Promise<{ id: string }> };

export const dynamic = "force-dynamic";

/** One product: anyone can see it while it's live; the admin sees any product plus its batch ID. */
export const GET = route<Ctx>(async (req, ctx) => {
  const { id } = await ctx.params;
  const me = await optionalUser(req).catch(() => null);
  const db = adminDb();
  const snap = await db.collection(COL.products).doc(id).get();
  const p = snap.data() as ProductDoc | undefined;
  if (!p || (p.status !== "live" && !me?.isAdmin)) throw new HttpError(404, "This product isn't available.");
  if (!me?.isAdmin) return { product: { id, ...p } };
  const priv = await db.collection(COL.productPrivate).doc(id).get();
  return { product: { id, ...p, batchId: (priv.get("batchId") as string) || "" } };
});

/** Admin edits a listing (full form or just status / stock). The merged result must still be valid. */
export const PATCH = route<Ctx>(async (req, ctx) => {
  const me = await requireUser(req, { admin: true });
  const { id } = await ctx.params;
  const patch = await body(req, z.record(z.string(), z.unknown()));
  if (typeof patch.category === "string" && !(await categories.has(patch.category))) throw new HttpError(400, "That category no longer exists. Choose another.");
  if (typeof patch.fabricType === "string" && patch.fabricType.trim() && !(await fabrics.has(patch.fabricType.trim())))
    throw new HttpError(400, "That fabric type isn't in your list. Choose another or add it.");
  const db = adminDb();
  const ref = db.collection(COL.products).doc(id);
  const privRef = db.collection(COL.productPrivate).doc(id);
  await db.runTransaction(async (tx) => {
    const [snap, priv] = await tx.getAll(ref, privRef);
    if (!snap.exists) throw new HttpError(404, "Product not found.");
    const cur = snap.data() as ProductDoc;
    const { pub, batchId } = toDocs({ ...cur, batchId: priv.get("batchId") ?? "", ...patch });
    const now = Date.now();
    tx.set(ref, { ...pub, sold: cur.sold || 0, createdAt: cur.createdAt, updatedAt: now });
    tx.set(privRef, { batchId, updatedAt: now });
  });
  await audit(null, { actorId: me.uid, action: "product.update", entity: "product", entityId: id, after: { fields: Object.keys(patch) } });
  return { ok: true };
});

/** Removes a listing for good. Orders keep their own copy of the title and price, and the batch ID record is kept for them. */
export const DELETE = route<Ctx>(async (req, ctx) => {
  const me = await requireUser(req, { admin: true });
  const { id } = await ctx.params;
  const ref = adminDb().collection(COL.products).doc(id);
  const snap = await ref.get();
  if (!snap.exists) throw new HttpError(404, "Product not found.");
  await ref.delete();
  await audit(null, { actorId: me.uid, action: "product.delete", entity: "product", entityId: id, before: { title: snap.get("title") } });
  return { ok: true };
});
