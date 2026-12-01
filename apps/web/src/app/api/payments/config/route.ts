import { razorpayKeys, placeholderEnabled } from "@/lib/integrations/razorpay/server";
import { route } from "@/lib/security/authorization";

export const dynamic = "force-dynamic";

/** What the payment page should show: real Razorpay, the test placeholder, or neither. */
export const GET = route(async () => ({ keyId: razorpayKeys()?.keyId ?? null, placeholder: placeholderEnabled() }));
