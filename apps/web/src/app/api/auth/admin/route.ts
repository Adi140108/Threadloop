import { SHOP_ADMIN_UID } from "@threadloop/shared";
import { audit } from "@/lib/security/audit";
import { HttpError, route } from "@/lib/security/authorization";
import { adminLoginId, adminSignInToken, bypassEnabled } from "@/lib/services/auth/admin-account";

export const dynamic = "force-dynamic";

/** Sign-in page setup. Answers from settings only (no database calls), so the page shows the bypass at once. */
export const GET = route(async () => ({ loginId: adminLoginId(), bypass: bypassEnabled(), defaultPassword: null }));

/** One-click bypass: a sign-in token for the admin, no password needed. */
export const POST = route(async () => {
  if (!bypassEnabled()) throw new HttpError(403, "Admin bypass is turned off. Sign in with the admin ID and password.");
  const token = await adminSignInToken();
  await audit(null, { actorId: SHOP_ADMIN_UID, action: "admin.bypass-signin", entity: "auth", entityId: SHOP_ADMIN_UID });
  return { token };
});
