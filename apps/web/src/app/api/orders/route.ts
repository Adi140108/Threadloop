import { FieldValue } from "firebase-admin/firestore";
import {
  COL,
  minOrderQty,
  OrderSchema,
  tierFor,
  unitPriceFor,
  type OrderDoc,
  type OrderItem,
  type ProductDoc,
} from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { createRazorpayOrder, razorpayKeys } from "@/lib/integrations/razorpay/server";
import { audit } from "@/lib/security/audit";
import { body, HttpError, requireUser, route } from "@/lib/security/authorization";
import { getProfile } from "@/lib/services/customers";
import { cancelInTx, listedProducts } from "@/lib/services/payments";

export const dynamic = "force-dynamic";

/** The signed-in customer's orders, or (admin, ?all=1) every order, newest first. */
export const GET = route(async (req) => {
  const all = new URL(req.url).searchParams.get("all") === "1";
  const me = await requireUser(req, { admin: all });
  const col = adminDb().collection(COL.orders);
  const snap = all ? await col.get() : await col.where("buyerId", "==", me.uid).get();
  const orders = snap.docs.map((d) => ({ id: d.id, ...(d.data() as OrderDoc) })).sort((a, b) => b.createdAt - a.createdAt);
  return { orders };
});

/**
 * Creates an unpaid order (stock is held for it) ready for the payment step. Prices and the
 * retail/wholesale tier are worked out here from the quantity — nothing the browser sends about
 * money is trusted. A buyer's earlier unpaid order is released so stock isn't held twice.
 */
export const POST = route(async (req) => {
  const me = await requireUser(req);
  const input = await body(req, OrderSchema);
  // Receipts need the buyer's details, so checkout is only open to registered customers.
  const profile = await getProfile(me.uid);
  if (!profile && !me.isAdmin) throw new HttpError(409, "Finish setting up your account before ordering.");
  const db = adminDb();
  const ref = db.collection(COL.orders).doc();
  const number = `TL-${new Date().toISOString().slice(2, 10).replace(/-/g, "")}-${ref.id.slice(0, 5).toUpperCase()}`;

  const order = await db.runTransaction(async (tx) => {
    const wanted = new Map<string, number>();
    for (const i of input.items) wanted.set(i.productId, (wanted.get(i.productId) || 0) + i.qty);
    const ids = [...wanted.keys()];
    const [snaps, stale] = await Promise.all([
      tx.getAll(...ids.map((id) => db.collection(COL.products).doc(id))),
      tx.get(db.collection(COL.orders).where("buyerId", "==", me.uid).where("status", "==", "pending")),
    ]);
    const unpaid = stale.docs.map((d) => ({ id: d.id, o: d.data() as OrderDoc })).filter((x) => x.o.payment.status !== "paid");
    const listed = await listedProducts(tx, unpaid.map((x) => x.o));
    const released = new Map<string, number>();
    unpaid.forEach((x) => x.o.items.forEach((i) => released.set(i.productId, (released.get(i.productId) || 0) + i.qty)));

    const items: OrderItem[] = snaps.map((s, i) => {
      const p = s.data() as ProductDoc | undefined;
      const qty = wanted.get(ids[i])!;
      if (!p || p.status !== "live") throw new HttpError(409, "A product in your cart is no longer available.");
      if (qty < minOrderQty(p)) throw new HttpError(409, `"${p.title}" is sold in bulk only. The minimum is ${minOrderQty(p)}.`);
      const stock = p.stock + (released.get(s.id) || 0);
      if (stock < qty) throw new HttpError(409, stock ? `Only ${stock} left of "${p.title}".` : `"${p.title}" is sold out.`);
      const unitPricePaise = unitPriceFor(p, qty);
      if (unitPricePaise === null) throw new HttpError(409, `"${p.title}" can't be bought in that quantity.`);
      return { productId: s.id, title: p.title, qty, unitPricePaise, tier: tierFor(p, qty), unit: p.unit, image: p.images?.[0]?.url };
    });

    const subtotal = items.reduce((a, i) => a + i.unitPricePaise * i.qty, 0);
    const now = Date.now();
    const doc: OrderDoc = {
      number,
      buyerId: me.uid,
      buyerName: input.address.name,
      buyerEmail: profile?.email || me.email,
      business: profile?.business ?? null,
      items,
      subtotalPaise: subtotal,
      shippingPaise: 0,
      totalPaise: subtotal,
      address: input.address,
      payment: { method: "razorpay", status: "pending", mode: razorpayKeys() ? "live" : "test" },
      status: "pending",
      createdAt: now,
      updatedAt: now,
    };
    unpaid.forEach((x) => cancelInTx(tx, x.id, x.o, listed));
    tx.set(ref, doc);
    snaps.forEach((s, i) => {
      const qty = wanted.get(ids[i])!;
      tx.set(s.ref, { stock: FieldValue.increment(-qty), sold: FieldValue.increment(qty), updatedAt: now }, { merge: true });
    });
    audit(tx, { actorId: me.uid, action: "order.create", entity: "order", entityId: ref.id, after: { total: doc.totalPaise } });
    return doc;
  });

  const providerOrderId = await createRazorpayOrder(order.totalPaise, number);
  if (providerOrderId) await ref.update({ "payment.providerOrderId": providerOrderId });
  return { id: ref.id, number, totalPaise: order.totalPaise };
});
