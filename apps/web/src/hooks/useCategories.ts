"use client";
import { managedList, type Item } from "./managedList";

export type Category = Item;

const list = managedList("/api/categories", "categories");
/** Fetches the category list again (call after the admin changes it). */
export const refreshCategories = list.refresh;

/** Categories managed by the admin, shared by the filters, forms and product pages. */
export function useCategories() {
  const categories = list.useItems();
  const name = (id: string) => categories?.find((c) => c.id === id)?.name ?? id;
  return { categories, name };
}
