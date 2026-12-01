import { CategorySchema } from "@threadloop/shared";
import { audit } from "@/lib/security/audit";
import { body, requireUser, route } from "@/lib/security/authorization";
import { categories } from "@/lib/services/marketplace/categories";

export const dynamic = "force-dynamic";

/** Public: the categories used by the shop's filters and product pages. */
export const GET = route(async () => ({ categories: (await categories.list()).map(({ id, name }) => ({ id, name })) }));

export const POST = route(async (req) => {
  const me = await requireUser(req, { admin: true });
  const { name } = await body(req, CategorySchema);
  const c = await categories.create(name);
  await audit(null, { actorId: me.uid, action: "category.create", entity: "category", entityId: c.id, after: { name } });
  return { id: c.id, name: c.name };
});
