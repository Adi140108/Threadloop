import { z } from "zod";
import { COL, MAX_QTY } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { body, requireUser, route } from "@/lib/security/authorization";

export const dynamic = "force-dynamic";

const Items = z.object({
  items: z.array(z.object({ productId: z.string().min(1).max(60), qty: z.number().int().min(1).max(MAX_QTY) })).max(100),
});

const ref = (uid: string) => adminDb().collection(COL.carts).doc(uid);

/** The signed-in customer's saved cart (product IDs and quantities only; prices always come from the product). */
export const GET = route(async (req) => {
  const me = await requireUser(req);
  const items = ((await ref(me.uid).get()).get("items") as unknown[]) || [];
  return Items.safeParse({ items }).success ? { items } : { items: [] };
});

export const PUT = route(async (req) => {
  const me = await requireUser(req);
  const { items } = await body(req, Items);
  await ref(me.uid).set({ items, updatedAt: Date.now() });
  return { items };
});
