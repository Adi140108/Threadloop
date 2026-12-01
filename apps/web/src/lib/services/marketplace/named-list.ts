import "server-only";
import { COL } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { HttpError } from "@/lib/security/authorization";

export interface ListItem {
  id: string;
  name: string;
  createdAt: number;
}

/**
 * A list the admin manages (categories, fabric types). Products point at an item either by its id or
 * by its name; renaming or deleting an item keeps those products in step.
 */
export function namedList(config: {
  collection: string;
  /** Settings document that remembers the starting items were created. */
  flag: string;
  /** Used in messages, e.g. "category". */
  noun: string;
  field: "category" | "fabricType";
  productsStore: "id" | "name";
  defaults: () => Promise<{ id: string; name: string }[]>;
}) {
  const { collection, flag, noun, field, productsStore, defaults } = config;
  const Noun = noun[0].toUpperCase() + noun.slice(1);
  const col = () => adminDb().collection(collection);

  const slug = (name: string) =>
    name
      .toLowerCase()
      .normalize("NFKD")
      .replace(/[^a-z0-9\s-]/g, "")
      .trim()
      .replace(/[\s-]+/g, "-")
      .slice(0, 40) || "item";

  /** Creates the starting items once. Deleting them later doesn't bring them back. */
  async function ensureSeeded() {
    const db = adminDb();
    const ref = db.collection(COL.settings).doc(flag);
    if ((await ref.get()).get("seeded")) return;
    const items = await defaults();
    await db.runTransaction(async (tx) => {
      if ((await tx.get(ref)).get("seeded")) return;
      items.forEach((c, i) => tx.set(col().doc(c.id), { name: c.name, createdAt: i + 1 }));
      tx.set(ref, { seeded: true });
    });
  }

  async function list(): Promise<ListItem[]> {
    await ensureSeeded();
    const snap = await col().get();
    return snap.docs.map((d) => ({ id: d.id, name: d.get("name") as string, createdAt: d.get("createdAt") as number })).sort((a, b) => a.createdAt - b.createdAt);
  }

  async function get(id: string) {
    await ensureSeeded();
    if (!id || id.includes("/")) return null;
    const d = await col().doc(id).get();
    return d.exists ? { id: d.id, name: d.get("name") as string } : null;
  }

  async function assertUniqueName(name: string, exceptId?: string) {
    const clash = (await list()).find((c) => c.name.toLowerCase() === name.toLowerCase() && c.id !== exceptId);
    if (clash) throw new HttpError(409, `"${clash.name}" is already in the list.`);
  }

  async function create(name: string): Promise<ListItem> {
    await assertUniqueName(name);
    const base = slug(name);
    let id = base;
    for (let i = 2; (await col().doc(id).get()).exists; i++) id = `${base}-${i}`;
    const doc = { name, createdAt: Date.now() };
    await col().doc(id).set(doc);
    return { id, ...doc };
  }

  /** Points every product using `from` at `to`. */
  async function repoint(from: string, to: string) {
    const db = adminDb();
    const used = await db.collection(COL.products).where(field, "==", from).get();
    for (let i = 0; i < used.docs.length; i += 400) {
      const batch = db.batch();
      used.docs.slice(i, i + 400).forEach((d) => batch.update(d.ref, { [field]: to, updatedAt: Date.now() }));
      await batch.commit();
    }
    return used.size;
  }

  const productValue = (item: { id: string; name: string }) => (productsStore === "id" ? item.id : item.name);

  async function rename(id: string, name: string) {
    const item = await get(id);
    if (!item) throw new HttpError(404, `${Noun} not found.`);
    await assertUniqueName(name, id);
    await col().doc(id).update({ name });
    if (productsStore === "name" && item.name !== name) await repoint(item.name, name);
  }

  /** An item that products still use can only be deleted if they're moved to another one. */
  async function remove(id: string, moveTo: string | null) {
    const item = await get(id);
    if (!item) throw new HttpError(404, `${Noun} not found.`);
    const used = await adminDb().collection(COL.products).where(field, "==", productValue(item)).get();
    if (used.size) {
      if (!moveTo) throw new HttpError(409, `${used.size} product${used.size === 1 ? " uses" : "s use"} this ${noun}. Choose where to move them.`);
      const target = moveTo === id ? null : await get(moveTo);
      if (!target) throw new HttpError(400, `Choose another ${noun} to move the products to.`);
      await repoint(productValue(item), productValue(target));
    }
    await col().doc(id).delete();
    return used.size;
  }

  /** Is this the value of an item, as a product would store it? */
  const has = async (value: string) => (productsStore === "id" ? !!(await get(value)) : (await list()).some((c) => c.name === value));

  return { list, get, has, create, rename, remove };
}
