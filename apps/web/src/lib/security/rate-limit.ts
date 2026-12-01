import "server-only";
import { HttpError } from "@/lib/security/authorization";

const hits = new Map<string, number[]>();

/** Simple per-visitor limit (in memory, per server instance). */
export function rateLimit(req: Request, name: string, max: number, windowMs = 60_000) {
  const who = req.headers.get("x-forwarded-for")?.split(",")[0].trim() || "local";
  const key = `${name}:${who}`;
  const now = Date.now();
  const recent = (hits.get(key) || []).filter((t) => now - t < windowMs);
  if (recent.length >= max) throw new HttpError(429, "Too many tries. Wait a minute and try again.");
  recent.push(now);
  hits.set(key, recent);
  if (hits.size > 5000) hits.clear();
}
