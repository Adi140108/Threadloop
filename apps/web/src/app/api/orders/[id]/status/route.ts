import { COL, OrderStatusSchema, type OrderDoc, type OrderStatus } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { audit } from "@/lib/security/audit";
import { body, HttpError, requireUser, route } from "@/lib/security/authorization";
import { cancelInTx, listedProducts } from "@/lib/services/payments";

type Ctx = { params: Promise<{ id: string }> };

const NEXT: Record<OrderStatus, OrderStatus[]> = {
  pending: ["cancelled"],
  confirmed: ["shipped", "cancelled"],
  shipped: ["delivered"],
  delivered: [],
  cancelled: [],
};

/** Admin ships, delivers or cancels. Cancelling puts the stock back; paid orders are flagged for refund. */
export const POST = route<Ctx>(async (req, ctx) => {
  const me = await requireUser(req, { admin: true });
  const { id } = await ctx.params;
  const input = await body(req, OrderStatusSchema);
  const db = adminDb();
  const ref = db.collection(COL.orders).doc(id);
  await db.runTransaction(async (tx) => {
    const o = (await tx.get(ref)).data() as OrderDoc | undefined;
    if (!o) throw new HttpError(404, "Order not found.");
    if (!NEXT[o.status]?.includes(input.status)) throw new HttpError(409, `An order that is ${o.status} can't become ${input.status}.`);
    if (input.status === "cancelled") cancelInTx(tx, id, o, await listedProducts(tx, [o]), o.payment.status === "paid" ? { "payment.refundDue": true } : {});
    else tx.update(ref, { status: input.status, ...(input.tracking ? { tracking: input.tracking } : {}), updatedAt: Date.now() });
    audit(tx, { actorId: me.uid, action: "order.update", entity: "order", entityId: id, before: { status: o.status }, after: input });
  });
  return { ok: true };
});
