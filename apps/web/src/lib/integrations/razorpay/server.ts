import "server-only";
import crypto from "node:crypto";

// ============================================================================
// RAZORPAY PLACEHOLDER — add these to .env.local to go live:
//   RAZORPAY_KEY_ID=rzp_test_...      (or rzp_live_...)
//   RAZORPAY_KEY_SECRET=...
//   RAZORPAY_WEBHOOK_SECRET=...       (Dashboard → Webhooks → /api/payments/webhook)
//   PAYMENT_PLACEHOLDER=false
// Until then, PAYMENT_PLACEHOLDER=true lets test payments succeed without money.
// ============================================================================

export const razorpayKeys = () => {
  const keyId = process.env.RAZORPAY_KEY_ID || "";
  const secret = process.env.RAZORPAY_KEY_SECRET || "";
  return keyId && secret ? { keyId, secret } : null;
};

/** Fake payments are only for development: never in a production build unless forced. */
export function placeholderEnabled() {
  if (razorpayKeys() || process.env.PAYMENT_PLACEHOLDER !== "true") return false;
  return process.env.NODE_ENV !== "production" || process.env.PAYMENT_PLACEHOLDER_IN_PRODUCTION === "true";
}

/** Creates the Razorpay order the checkout window pays against. Returns null until keys are set. */
export async function createRazorpayOrder(amountPaise: number, receipt: string): Promise<string | null> {
  const keys = razorpayKeys();
  if (!keys) return null;
  const r = await fetch("https://api.razorpay.com/v1/orders", {
    method: "POST",
    headers: { "content-type": "application/json", authorization: `Basic ${Buffer.from(`${keys.keyId}:${keys.secret}`).toString("base64")}` },
    body: JSON.stringify({ amount: amountPaise, currency: "INR", receipt }),
  });
  if (!r.ok) throw new Error(`Razorpay order failed (${r.status})`);
  return ((await r.json()) as { id: string }).id;
}

const hmac = (secret: string, data: string) => crypto.createHmac("sha256", secret).update(data).digest("hex");
const same = (a: string, b: string) => a.length === b.length && crypto.timingSafeEqual(Buffer.from(a), Buffer.from(b));

/** Checks the signature Razorpay Checkout hands back after a successful payment. */
export function verifyCheckoutSignature(orderId: string, paymentId: string, signature: string) {
  const keys = razorpayKeys();
  return !!keys && same(hmac(keys.secret, `${orderId}|${paymentId}`), signature);
}

export function verifyWebhookSignature(rawBody: string, signature: string) {
  const secret = process.env.RAZORPAY_WEBHOOK_SECRET;
  return !!secret && same(hmac(secret, rawBody), signature);
}
