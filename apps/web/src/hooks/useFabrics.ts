"use client";
import { managedList } from "./managedList";

const list = managedList("/api/fabrics", "fabrics");
/** Fetches the fabric types again (call after the admin changes them). */
export const refreshFabrics = list.refresh;
/** Fabric types managed by the admin (A to Z), or null while loading. */
export const useFabrics = () => list.useItems();
