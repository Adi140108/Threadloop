import { ProfileSchema } from "@threadloop/shared";
import { body, HttpError, requireUser, route } from "@/lib/security/authorization";
import { getProfile, saveProfile } from "@/lib/services/customers";

export const dynamic = "force-dynamic";

/** The signed-in customer's own details. Nobody else can read them through this route. */
export const GET = route(async (req) => {
  const me = await requireUser(req);
  return { profile: await getProfile(me.uid) };
});

export const PUT = route(async (req) => {
  const me = await requireUser(req);
  if (me.isAdmin) throw new HttpError(403, "The admin account doesn't have a customer profile.");
  return { profile: await saveProfile(me.uid, await body(req, ProfileSchema)) };
});
