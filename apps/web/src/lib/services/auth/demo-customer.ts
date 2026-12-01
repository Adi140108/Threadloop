import "server-only";
import { ADMIN_CLAIM, COL, ProfileSchema } from "@threadloop/shared";
import { adminAuth, adminDb } from "@/lib/firebase/admin";
import { HttpError } from "@/lib/security/authorization";
import { getProfile, saveProfile } from "@/lib/services/customers";

export const demoEmail = () => (process.env.CUSTOMER_BYPASS_EMAIL || "cust@gmail.com").trim().toLowerCase();

/** Same safety as the admin bypass: off unless enabled, and off in production unless forced. */
export function customerBypassEnabled() {
  if (process.env.CUSTOMER_BYPASS !== "true") return false;
  return process.env.NODE_ENV !== "production" || process.env.CUSTOMER_BYPASS_IN_PRODUCTION === "true";
}

/**
 * The demo shopper's signup details come from the server's environment (CUSTOMER_BYPASS_NAME …), so
 * nobody's phone number or address is written into the code. Saved once; later edits are kept.
 */
async function ensureDemoProfile(uid: string) {
  if (await getProfile(uid)) return null;
  const e = process.env;
  const input = ProfileSchema.safeParse({
    name: e.CUSTOMER_BYPASS_NAME,
    phone: e.CUSTOMER_BYPASS_PHONE,
    email: e.CUSTOMER_BYPASS_CONTACT_EMAIL || demoEmail(),
    address: { line1: e.CUSTOMER_BYPASS_DOOR, area: e.CUSTOMER_BYPASS_AREA, pincode: e.CUSTOMER_BYPASS_PINCODE, city: e.CUSTOMER_BYPASS_CITY, state: e.CUSTOMER_BYPASS_STATE },
    business: null,
  });
  return input.success ? saveProfile(uid, input.data) : null;
}

/** The demo shopper account, created on first use. An account someone else made is never used. */
let ready: Awaited<ReturnType<ReturnType<typeof adminAuth>["getUser"]>> | null = null;

export async function ensureDemoCustomer() {
  // Checked once per server instance; later quick logins skip straight to the token.
  if (ready) return ready;
  const auth = adminAuth();
  const ref = adminDb().collection(COL.settings).doc("demoCustomer");
  const [saved, found] = await Promise.all([
    ref.get(),
    auth.getUserByEmail(demoEmail()).catch((e: { code?: string }) => {
      if (e.code === "auth/user-not-found") return null;
      throw e;
    }),
  ]);
  const known = saved.get("uid") as string | undefined;
  let user = found;
  if (user && (user.uid !== known || user.customClaims?.[ADMIN_CLAIM]))
    throw new HttpError(409, `An account with ${demoEmail()} already exists and wasn't created by the shop, so the demo login won't use it.`);
  if (!user) {
    const password = process.env.CUSTOMER_BYPASS_PASSWORD;
    if (!password) throw new HttpError(503, "Set CUSTOMER_BYPASS_PASSWORD on the server to create the demo customer.");
    user = await auth.createUser({ email: demoEmail(), password, displayName: "Demo Customer" });
    await ref.set({ uid: user.uid, createdAt: Date.now() });
  }
  const profile = await ensureDemoProfile(user.uid);
  if (profile && user.displayName !== profile.name) await auth.updateUser(user.uid, { displayName: profile.name });
  ready = user;
  return user;
}
