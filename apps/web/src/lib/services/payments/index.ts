import "server-only";
import { FieldValue, type Transaction } from "firebase-admin/firestore";
import { COL, type OrderDoc } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { audit } from "@/lib/security/audit";
import { HttpError } from "@/lib/security/authorization";

export const receiptNumberFor = (orderId: string) => `TLR-${new Date().toISOString().slice(2, 10).replace(/-/g, "")}-${orderId.slice(0, 5).toUpperCase()}`;

/**
 * The single place an order becomes "confirmed" — used by the checkout verification and the webhook.
 * Safe to call twice. Issues the receipt number and empties the buyer's cart.
 */
export async function confirmPayment(orderId: string, pay: { paymentId: string; mode: "test" | "live" }) {
  const db = adminDb();
  const ref = db.collection(COL.orders).doc(orderId);
  return db.runTransaction(async (tx) => {
    const o = (await tx.get(ref)).data() as OrderDoc | undefined;
    if (!o) throw new HttpError(404, "Order not found.");
    if (o.payment.status === "paid") return { receiptNumber: o.receiptNumber!, already: true };
    if (o.status !== "pending") throw new HttpError(409, "This order was cancelled. Please check out again.");
    const now = Date.now();
    const receiptNumber = receiptNumberFor(orderId);
    tx.update(ref, {
      status: "confirmed",
      receiptNumber,
      "payment.status": "paid",
      "payment.paymentId": pay.paymentId,
      "payment.mode": pay.mode,
      "payment.paidAt": now,
      updatedAt: now,
    });
    tx.set(db.collection(COL.carts).doc(o.buyerId), { items: [], updatedAt: now });
    audit(tx, { actorId: o.buyerId, action: "order.paid", entity: "order", entityId: orderId, after: { paymentId: pay.paymentId, mode: pay.mode } });
    return { receiptNumber, already: false };
  });
}

/** Which of these orders' products still exist. A read, so call it before any write in the transaction. */
export async function listedProducts(tx: Transaction, orders: OrderDoc[]): Promise<Set<string>> {
  const ids = [...new Set(orders.flatMap((o) => o.items.map((i) => i.productId)))];
  if (!ids.length) return new Set();
  const snaps = await tx.getAll(...ids.map((id) => adminDb().collection(COL.products).doc(id)));
  return new Set(snaps.filter((s) => s.exists).map((s) => s.id));
}

/** Cancels an order inside a transaction and puts its stock back (not for products since deleted). */
export function cancelInTx(tx: Transaction, orderId: string, o: OrderDoc, listed: Set<string>, extra: Record<string, unknown> = {}) {
  const db = adminDb();
  const now = Date.now();
  tx.update(db.collection(COL.orders).doc(orderId), { status: "cancelled", updatedAt: now, ...extra });
  for (const it of o.items.filter((i) => listed.has(i.productId))) {
    tx.set(db.collection(COL.products).doc(it.productId), { stock: FieldValue.increment(it.qty), sold: FieldValue.increment(-it.qty), updatedAt: now }, { merge: true });
  }
}
