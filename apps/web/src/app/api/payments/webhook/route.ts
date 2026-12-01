import { COL, type OrderDoc } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { verifyWebhookSignature } from "@/lib/integrations/razorpay/server";
import { HttpError, route } from "@/lib/security/authorization";
import { confirmPayment } from "@/lib/services/payments";

/**
 * RAZORPAY PLACEHOLDER (after payment): register this URL in the Razorpay dashboard with the
 * "payment.captured" event. It confirms orders even if the customer closes the browser early.
 */
export const POST = route(async (req) => {
  const raw = await req.text();
  if (!verifyWebhookSignature(raw, req.headers.get("x-razorpay-signature") || "")) throw new HttpError(401, "Bad signature.");
  const event = JSON.parse(raw) as { event?: string; payload?: { payment?: { entity?: { id: string; order_id: string; amount: number } } } };
  const pay = event.payload?.payment?.entity;
  if (event.event !== "payment.captured" || !pay) return { ignored: true };
  const snap = await adminDb().collection(COL.orders).where("payment.providerOrderId", "==", pay.order_id).limit(1).get();
  if (snap.empty) return { ignored: true };
  const doc = snap.docs[0];
  if ((doc.data() as OrderDoc).totalPaise !== pay.amount) throw new HttpError(409, "Amount doesn't match the order.");
  await confirmPayment(doc.id, { paymentId: pay.id, mode: "live" });
  return { ok: true };
});
