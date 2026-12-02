import "server-only";
import { ProfileSchema, SHOP_DEMO_CUSTOMER_UID } from "@threadloop/shared";
import { adminAuth } from "@/lib/firebase/admin";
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
async function ensureDemoProfile() {
  if (await getProfile(SHOP_DEMO_CUSTOMER_UID)) return;
  const e = process.env;
  const input = ProfileSchema.safeParse({
    name: e.CUSTOMER_BYPASS_NAME,
    phone: e.CUSTOMER_BYPASS_PHONE,
    email: e.CUSTOMER_BYPASS_CONTACT_EMAIL || demoEmail(),
    address: { line1: e.CUSTOMER_BYPASS_DOOR, area: e.CUSTOMER_BYPASS_AREA, pincode: e.CUSTOMER_BYPASS_PINCODE, city: e.CUSTOMER_BYPASS_CITY, state: e.CUSTOMER_BYPASS_STATE },
    business: null,
  });
  if (input.success) await saveProfile(SHOP_DEMO_CUSTOMER_UID, input.data);
}

/**
 * A one-time sign-in token for the demo shopper. Like the admin, it is a fixed identity the server
 * issues itself, so it keeps working (with its profile and orders) even if its Firebase
 * Authentication record is deleted: the next sign-in recreates it.
 */
export async function demoCustomerToken() {
  // Checked on every quick login (one read), so the details come back if someone deletes them.
  const [token] = await Promise.all([adminAuth().createCustomToken(SHOP_DEMO_CUSTOMER_UID), ensureDemoProfile()]);
  return token;
}
