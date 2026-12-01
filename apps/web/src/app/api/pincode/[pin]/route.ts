import { HttpError, route } from "@/lib/security/authorization";
import { rateLimit } from "@/lib/security/rate-limit";
import { lookupPincode } from "@/lib/services/location/pincode";

type Ctx = { params: Promise<{ pin: string }> };

export const GET = route<Ctx>(async (req, ctx) => {
  const { pin } = await ctx.params;
  if (!/^[1-9]\d{5}$/.test(pin)) throw new HttpError(400, "Enter a 6-digit PIN code.");
  rateLimit(req, "pincode", 60);
  return lookupPincode(pin);
});
