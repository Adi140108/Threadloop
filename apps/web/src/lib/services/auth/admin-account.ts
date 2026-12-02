import "server-only";
import { randomBytes, scrypt as scryptCb, timingSafeEqual } from "node:crypto";
import { promisify } from "node:util";
import { ADMIN_CLAIM, COL, SHOP_ADMIN_UID } from "@threadloop/shared";
import { adminAuth, adminDb } from "@/lib/firebase/admin";

const scrypt = promisify(scryptCb) as (password: string, salt: Buffer, keylen: number) => Promise<Buffer>;

/**
 * The shop has one admin, checked by this server (not by a Firebase Authentication account, which
 * others in this shared project could delete). Default ID admin@999 and password 123456; a changed
 * password is stored as a scrypt hash in tlshop_settings/admin.
 */
export const adminLoginId = () => (process.env.ADMIN_LOGIN_ID || "admin@999").trim().toLowerCase();
const defaultPassword = () => process.env.ADMIN_DEFAULT_PASSWORD || "123456";
export const adminSettings = () => adminDb().collection(COL.settings).doc("admin");

/**
 * One-click admin bypass. Off unless ADMIN_BYPASS=true, and additionally off in production builds
 * unless ADMIN_BYPASS_IN_PRODUCTION=true — so it can't reach a live site by accident.
 */
export function bypassEnabled() {
  if (process.env.ADMIN_BYPASS !== "true") return false;
  return process.env.NODE_ENV !== "production" || process.env.ADMIN_BYPASS_IN_PRODUCTION === "true";
}

const same = (a: Buffer, b: Buffer) => a.length === b.length && timingSafeEqual(a, b);

async function hash(password: string) {
  const salt = randomBytes(16);
  return `scrypt:${salt.toString("hex")}:${(await scrypt(password, salt, 32)).toString("hex")}`;
}

async function matches(password: string, stored: string | undefined) {
  if (!stored) return same(Buffer.from(password), Buffer.from(defaultPassword()));
  const [, salt, want] = stored.split(":");
  return same(await scrypt(password, Buffer.from(salt, "hex"), 32), Buffer.from(want, "hex"));
}

/** Is this the admin ID and its current password? */
export async function checkAdminLogin(id: string, password: string) {
  const stored = (await adminSettings().get()).get("passwordHash") as string | undefined;
  const ok = await matches(password, stored); // always compared, so a wrong ID takes the same time
  return ok && id.trim().toLowerCase() === adminLoginId();
}

export async function setAdminPassword(next: string) {
  await adminSettings().set({ passwordHash: await hash(next), passwordChanged: true, changedAt: Date.now() }, { merge: true });
}

export async function passwordWasChanged() {
  return (await adminSettings().get()).get("passwordChanged") === true;
}

/** A one-time sign-in token for the admin identity, carrying the shop-admin claim. */
export async function adminSignInToken() {
  const auth = adminAuth();
  // Keep a readable name on the account if it exists; sign-in creates it otherwise.
  await auth.updateUser(SHOP_ADMIN_UID, { displayName: "ThreadLoop Admin" }).catch(() => {});
  return auth.createCustomToken(SHOP_ADMIN_UID, { [ADMIN_CLAIM]: true });
}
