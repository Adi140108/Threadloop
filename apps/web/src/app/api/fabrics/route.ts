import { FabricSchema } from "@threadloop/shared";
import { audit } from "@/lib/security/audit";
import { body, requireUser, route } from "@/lib/security/authorization";
import { fabrics } from "@/lib/services/marketplace/fabrics";

export const dynamic = "force-dynamic";

/** The fabric types offered in the product form, A to Z. */
export const GET = route(async () => ({
  fabrics: (await fabrics.list()).map(({ id, name }) => ({ id, name })).sort((a, b) => a.name.localeCompare(b.name)),
}));

export const POST = route(async (req) => {
  const me = await requireUser(req, { admin: true });
  const { name } = await body(req, FabricSchema);
  const f = await fabrics.create(name);
  await audit(null, { actorId: me.uid, action: "fabric.create", entity: "fabric", entityId: f.id, after: { name } });
  return { id: f.id, name: f.name };
});
