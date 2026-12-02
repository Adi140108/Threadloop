import { z } from "zod";
import { audit } from "@/lib/security/audit";
import { body, HttpError, requireUser, route } from "@/lib/security/authorization";
import { rateLimit } from "@/lib/security/rate-limit";
import { adminLoginId, checkAdminLogin, setAdminPassword } from "@/lib/services/auth/admin-account";

const Schema = z.object({
  current: z.string().max(200),
  next: z.string().min(8, "Use at least 8 characters for the new password.").max(200),
});

/** The signed-in admin changes the admin password (the current one is checked first). */
export const POST = route(async (req) => {
  const me = await requireUser(req, { admin: true });
  rateLimit(req, "admin-password", 10);
  const { current, next } = await body(req, Schema);
  if (!(await checkAdminLogin(adminLoginId(), current))) throw new HttpError(400, "The current password is wrong.");
  if (current === next) throw new HttpError(400, "Choose a password different from the current one.");
  await setAdminPassword(next);
  await audit(null, { actorId: me.uid, action: "admin.password-changed", entity: "auth", entityId: me.uid });
  return { ok: true };
});
