import { audit } from "@/lib/security/audit";
import { requireUser, route } from "@/lib/security/authorization";
import { adminSettings } from "@/lib/services/auth/admin-account";

/** Records that the admin changed the default password (the password itself is handled by Firebase Auth). */
export const POST = route(async (req) => {
  const me = await requireUser(req, { admin: true });
  await adminSettings().set({ passwordChanged: true, changedAt: Date.now() }, { merge: true });
  await audit(null, { actorId: me.uid, action: "admin.password-changed", entity: "auth", entityId: me.uid });
  return { ok: true };
});
