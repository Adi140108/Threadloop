import { FabricSchema } from "@threadloop/shared";
import { audit } from "@/lib/security/audit";
import { body, requireUser, route } from "@/lib/security/authorization";
import { fabrics } from "@/lib/services/marketplace/fabrics";

type Ctx = { params: Promise<{ id: string }> };

/** Renaming also renames it on every product that uses it. */
export const PATCH = route<Ctx>(async (req, ctx) => {
  const me = await requireUser(req, { admin: true });
  const { id } = await ctx.params;
  const { name } = await body(req, FabricSchema);
  await fabrics.rename(id, name);
  await audit(null, { actorId: me.uid, action: "fabric.rename", entity: "fabric", entityId: id, after: { name } });
  return { ok: true };
});

export const DELETE = route<Ctx>(async (req, ctx) => {
  const me = await requireUser(req, { admin: true });
  const { id } = await ctx.params;
  const moveTo = new URL(req.url).searchParams.get("moveTo");
  const moved = await fabrics.remove(id, moveTo);
  await audit(null, { actorId: me.uid, action: "fabric.delete", entity: "fabric", entityId: id, after: { moved, moveTo } });
  return { ok: true, moved };
});
