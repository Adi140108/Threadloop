import "server-only";
import { COL, DEFAULT_CATEGORIES } from "@threadloop/shared";
import { namedList } from "./named-list";

/** Products store the category's id. */
export const categories = namedList({
  collection: COL.categories,
  flag: "categories",
  noun: "category",
  field: "category",
  productsStore: "id",
  defaults: async () => DEFAULT_CATEGORIES,
});
