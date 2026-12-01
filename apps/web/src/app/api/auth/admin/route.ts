import { adminAuth } from "@/lib/firebase/admin";
import { audit } from "@/lib/security/audit";
import { HttpError, route } from "@/lib/security/authorization";
import { adminLoginId, bypassEnabled, ensureAdminAccount, passwordWasChanged } from "@/lib/services/auth/admin-account";

export const dynamic = "force-dynamic";

/** Sign-in page setup: makes sure the admin account exists; shares the default password only while bypass is on. */
export const GET = route(async () => {
  await ensureAdminAccount();
  const bypass = bypassEnabled();
  const defaultPassword = bypass && !(await passwordWasChanged()) ? process.env.ADMIN_DEFAULT_PASSWORD || null : null;
  return { loginId: adminLoginId(), bypass, defaultPassword };
});

/** One-click bypass: a sign-in token for the admin account, no password needed. */
export const POST = route(async () => {
  if (!bypassEnabled()) throw new HttpError(403, "Admin bypass is turned off. Sign in with the admin ID and password.");
  const user = await ensureAdminAccount();
  const token = await adminAuth().createCustomToken(user.uid);
  await audit(null, { actorId: user.uid, action: "admin.bypass-signin", entity: "users", entityId: user.uid });
  return { token };
});
