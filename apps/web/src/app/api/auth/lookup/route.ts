import { z } from "zod";
import { adminAuth } from "@/lib/firebase/admin";
import { body, route } from "@/lib/security/authorization";
import { rateLimit } from "@/lib/security/rate-limit";

const Schema = z.object({ email: z.string().trim().toLowerCase().max(120).pipe(z.string().email("Enter a valid email address")) });

/** Lets the sign-in page send someone who isn't registered to signup. Rate limited, answers only yes/no. */
export const POST = route(async (req) => {
  rateLimit(req, "lookup", 12);
  const { email } = await body(req, Schema);
  try {
    await adminAuth().getUserByEmail(email);
    return { exists: true };
  } catch (e) {
    if ((e as { code?: string }).code === "auth/user-not-found") return { exists: false };
    throw e;
  }
});
