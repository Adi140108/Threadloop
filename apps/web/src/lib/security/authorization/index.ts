import "server-only";
import { NextResponse } from "next/server";
import { ZodError, type ZodType } from "zod";
import { ADMIN_CLAIM } from "@threadloop/shared";
import { AdminNotConfigured, adminAuth } from "@/lib/firebase/admin";

export class HttpError extends Error {
  constructor(
    public status: number,
    message: string,
  ) {
    super(message);
  }
}

export interface Caller {
  uid: string;
  isAdmin: boolean;
  email?: string;
  name?: string;
}

/** Verifies the Firebase ID token (signed by Google; works even if the account record was deleted since). */
export async function requireUser(req: Request, opts: { admin?: boolean } = {}): Promise<Caller> {
  const h = req.headers.get("authorization") || "";
  const token = h.startsWith("Bearer ") ? h.slice(7) : "";
  if (!token) throw new HttpError(401, "Please sign in.");
  let decoded;
  try {
    decoded = await adminAuth().verifyIdToken(token);
  } catch (e) {
    if (e instanceof AdminNotConfigured) throw e;
    throw new HttpError(401, "Your session has expired. Please sign in again.");
  }
  const isAdmin = decoded[ADMIN_CLAIM] === true;
  if (opts.admin && !isAdmin) throw new HttpError(403, "Only the admin can do this.");
  return { uid: decoded.uid, isAdmin, email: decoded.email, name: decoded.name };
}

/** The caller if a sign-in token was sent, otherwise null (for pages anyone can open). */
export async function optionalUser(req: Request): Promise<Caller | null> {
  return (req.headers.get("authorization") || "").startsWith("Bearer ") ? requireUser(req) : null;
}

export async function body<T>(req: Request, schema: ZodType<T>): Promise<T> {
  let raw: unknown;
  try {
    raw = await req.json();
  } catch {
    throw new HttpError(400, "Send a JSON body.");
  }
  return schema.parse(raw);
}

/** Wraps a route handler: JSON errors with proper status codes, nothing internal leaks. */
export function route<C = unknown>(fn: (req: Request, ctx: C) => Promise<unknown>) {
  return async (req: Request, ctx: C) => {
    try {
      const out = await fn(req, ctx);
      return out instanceof Response ? out : NextResponse.json(out ?? { ok: true });
    } catch (e) {
      if (e instanceof HttpError) return NextResponse.json({ error: e.message }, { status: e.status });
      if (e instanceof ZodError) {
        const fields = Object.fromEntries(e.issues.map((i) => [i.path.join(".") || "form", i.message]));
        return NextResponse.json({ error: e.issues[0]?.message || "Please check the form.", fields }, { status: 400 });
      }
      if (e instanceof AdminNotConfigured) return NextResponse.json({ error: e.message }, { status: 503 });
      console.error("[api]", e);
      return NextResponse.json({ error: "Something went wrong on our side. Try again." }, { status: 500 });
    }
  };
}
