import { randomBytes } from "node:crypto";
import { COL, PaymentVerifySchema, type OrderDoc } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { placeholderEnabled, verifyCheckoutSignature } from "@/lib/integrations/razorpay/server";
import { body, HttpError, requireUser, route } from "@/lib/security/authorization";
import { confirmPayment } from "@/lib/services/payments";

/** Called after the payment window closes. Only a verified (or placeholder) payment confirms the order. */
export const POST = route(async (req) => {
  const me = await requireUser(req);
  const input = await body(req, PaymentVerifySchema);
  const ref = adminDb().collection(COL.orders).doc(input.orderId);
  const o = (await ref.get()).data() as OrderDoc | undefined;
  if (!o || o.buyerId !== me.uid) throw new HttpError(404, "Order not found.");
  if (o.payment.status === "paid") return { status: "paid", receiptNumber: o.receiptNumber };

  if (input.simulate) {
    if (!placeholderEnabled()) throw new HttpError(403, "Test payments are turned off.");
    if (input.simulate === "failure") {
      if (o.status !== "pending") throw new HttpError(409, "This order was cancelled.");
      await ref.update({ "payment.status": "failed", updatedAt: Date.now() });
      return { status: "failed" };
    }
    const r = await confirmPayment(input.orderId, { paymentId: `test_pay_${randomBytes(7).toString("hex")}`, mode: "test" });
    return { status: "paid", receiptNumber: r.receiptNumber };
  }

  const { razorpay_order_id: orderId, razorpay_payment_id: paymentId, razorpay_signature: signature } = input;
  if (!orderId || !paymentId || !signature || orderId !== o.payment.providerOrderId || !verifyCheckoutSignature(orderId, paymentId, signature))
    throw new HttpError(400, "We couldn't verify that payment. If money was taken, it will be confirmed or refunded.");
  const r = await confirmPayment(input.orderId, { paymentId, mode: "live" });
  return { status: "paid", receiptNumber: r.receiptNumber };
});
