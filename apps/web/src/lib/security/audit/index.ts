import "server-only";
import type { Transaction } from "firebase-admin/firestore";
import { COL } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";

/** Append-only audit trail for every shop change that matters. */
export function audit(
  tx: Transaction | null,
  entry: { actorId: string; action: string; entity: string; entityId: string; before?: unknown; after?: unknown },
) {
  const ref = adminDb().collection(COL.audit).doc();
  const doc = { ...entry, at: Date.now() };
  if (tx) tx.set(ref, doc);
  else return ref.set(doc);
}
