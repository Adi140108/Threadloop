import { requireUser, route } from "@/lib/security/authorization";
import { passwordWasChanged } from "@/lib/services/auth/admin-account";

export const dynamic = "force-dynamic";

/** Admin panel: whether the default password has been changed (for the reminder banner). */
export const GET = route(async (req) => {
  await requireUser(req, { admin: true });
  return { passwordChanged: await passwordWasChanged() };
});
