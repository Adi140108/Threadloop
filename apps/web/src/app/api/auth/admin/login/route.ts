import { z } from "zod";
import { SHOP_ADMIN_UID } from "@threadloop/shared";
import { audit } from "@/lib/security/audit";
import { body, HttpError, route } from "@/lib/security/authorization";
import { rateLimit } from "@/lib/security/rate-limit";
import { adminSignInToken, checkAdminLogin } from "@/lib/services/auth/admin-account";

const Schema = z.object({ id: z.string().max(120), password: z.string().max(200) });

/** Admin ID + password, checked by this server. Returns a one-time sign-in token. */
export const POST = route(async (req) => {
  rateLimit(req, "admin-login", 10);
  const { id, password } = await body(req, Schema);
  if (!(await checkAdminLogin(id, password))) throw new HttpError(401, "Wrong admin ID or password.");
  const token = await adminSignInToken();
  await audit(null, { actorId: SHOP_ADMIN_UID, action: "admin.signin", entity: "auth", entityId: SHOP_ADMIN_UID });
  return { token };
});
