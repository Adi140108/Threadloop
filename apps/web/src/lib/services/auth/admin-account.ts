import "server-only";
import type { UserRecord } from "firebase-admin/auth";
import { ADMIN_CLAIM, COL, loginIdToEmail } from "@threadloop/shared";
import { adminAuth, adminDb } from "@/lib/firebase/admin";
import { HttpError } from "@/lib/security/authorization";

export const adminLoginId = () => (process.env.ADMIN_LOGIN_ID || "admin@999").trim();
export const adminEmail = () => loginIdToEmail(adminLoginId());
export const adminSettings = () => adminDb().collection(COL.settings).doc("admin");

/**
 * One-click admin bypass. Off unless ADMIN_BYPASS=true, and additionally off in production builds
 * unless ADMIN_BYPASS_IN_PRODUCTION=true — so it can't reach a live site by accident.
 */
export function bypassEnabled() {
  if (process.env.ADMIN_BYPASS !== "true") return false;
  return process.env.NODE_ENV !== "production" || process.env.ADMIN_BYPASS_IN_PRODUCTION === "true";
}

/**
 * Returns the single fixed admin account, creating it on first use (never resetting its password).
 * The project is shared, so an account that already uses the admin address but wasn't created by the
 * shop is never promoted.
 */
let ready: UserRecord | null = null;

export async function ensureAdminAccount(): Promise<UserRecord> {
  // Checked once per server instance; later sign-ins skip straight to the token.
  if (ready) return ready;
  const auth = adminAuth();
  const email = adminEmail();
  const [settings, found] = await Promise.all([
    adminSettings().get(),
    auth.getUserByEmail(email).catch((e: { code?: string }) => {
      if (e.code === "auth/user-not-found") return null;
      throw e;
    }),
  ]);
  const knownUid = settings.get("uid") as string | undefined;
  let user = found;
  if (user && user.uid !== knownUid)
    throw new HttpError(409, `An account using the admin address (${email}) already exists but wasn't created by the shop. Remove it in the Firebase console.`);

  if (!user) {
    const password = process.env.ADMIN_DEFAULT_PASSWORD;
    if (!password) throw new HttpError(503, "Set ADMIN_DEFAULT_PASSWORD on the server to create the admin account.");
    user = await auth.createUser({ email, password, displayName: "ThreadLoop Admin", emailVerified: true });
    await adminSettings().set({ uid: user.uid, loginId: adminLoginId(), passwordChanged: false, createdAt: Date.now() });
  }
  if (user.customClaims?.[ADMIN_CLAIM] !== true) await auth.setCustomUserClaims(user.uid, { ...user.customClaims, [ADMIN_CLAIM]: true });
  ready = user;
  return user;
}

export async function passwordWasChanged() {
  return (await adminSettings().get()).get("passwordChanged") === true;
}
