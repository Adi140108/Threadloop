import { CategorySchema } from "@threadloop/shared";
import { audit } from "@/lib/security/audit";
import { body, requireUser, route } from "@/lib/security/authorization";
import { categories } from "@/lib/services/marketplace/categories";

type Ctx = { params: Promise<{ id: string }> };

export const PATCH = route<Ctx>(async (req, ctx) => {
  const me = await requireUser(req, { admin: true });
  const { id } = await ctx.params;
  const { name } = await body(req, CategorySchema);
  await categories.rename(id, name);
  await audit(null, { actorId: me.uid, action: "category.rename", entity: "category", entityId: id, after: { name } });
  return { ok: true };
});

export const DELETE = route<Ctx>(async (req, ctx) => {
  const me = await requireUser(req, { admin: true });
  const { id } = await ctx.params;
  const moveTo = new URL(req.url).searchParams.get("moveTo");
  const moved = await categories.remove(id, moveTo);
  await audit(null, { actorId: me.uid, action: "category.delete", entity: "category", entityId: id, after: { moved, moveTo } });
  return { ok: true, moved };
});
