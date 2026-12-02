import { COL, type OrderDoc } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { HttpError, requireUser, route } from "@/lib/security/authorization";

type Ctx = { params: Promise<{ id: string }> };

export const dynamic = "force-dynamic";

/** One order, for its buyer or the admin. */
export const GET = route<Ctx>(async (req, ctx) => {
  const me = await requireUser(req);
  const { id } = await ctx.params;
  const o = (await adminDb().collection(COL.orders).doc(id).get()).data() as OrderDoc | undefined;
  if (!o || (!me.isAdmin && o.buyerId !== me.uid)) throw new HttpError(404, "Order not found.");
  return { order: { id, ...o } };
});
