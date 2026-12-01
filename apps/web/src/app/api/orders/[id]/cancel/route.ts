import { COL, type OrderDoc } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { audit } from "@/lib/security/audit";
import { HttpError, requireUser, route } from "@/lib/security/authorization";
import { cancelInTx, listedProducts } from "@/lib/services/payments";

type Ctx = { params: Promise<{ id: string }> };

/** A customer cancels their own order before paying for it. */
export const POST = route<Ctx>(async (req, ctx) => {
  const me = await requireUser(req);
  const { id } = await ctx.params;
  const db = adminDb();
  await db.runTransaction(async (tx) => {
    const o = (await tx.get(db.collection(COL.orders).doc(id))).data() as OrderDoc | undefined;
    if (!o || o.buyerId !== me.uid) throw new HttpError(404, "Order not found.");
    if (o.status !== "pending" || o.payment.status === "paid") throw new HttpError(409, "Only unpaid orders can be cancelled here.");
    cancelInTx(tx, id, o, await listedProducts(tx, [o]));
    audit(tx, { actorId: me.uid, action: "order.cancel", entity: "order", entityId: id });
  });
  return { ok: true };
});
