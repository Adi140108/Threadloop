import { adminAuth } from "@/lib/firebase/admin";
import { HttpError, route } from "@/lib/security/authorization";
import { customerBypassEnabled, demoEmail, ensureDemoCustomer } from "@/lib/services/auth/demo-customer";

export const dynamic = "force-dynamic";

/** Sign-in page: whether the demo customer login is on (and its pre-filled details). */
export const GET = route(async () => {
  if (!customerBypassEnabled()) return { bypass: false };
  await ensureDemoCustomer();
  return { bypass: true, email: demoEmail(), password: process.env.CUSTOMER_BYPASS_PASSWORD || null };
});

/** One click: a sign-in token for the demo customer. */
export const POST = route(async () => {
  if (!customerBypassEnabled()) throw new HttpError(403, "The demo login is turned off.");
  const user = await ensureDemoCustomer();
  return { token: await adminAuth().createCustomToken(user.uid) };
});
