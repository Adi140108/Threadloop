"use client";
import { useState } from "react";
import { useConfirm } from "@/contexts/ConfirmContext";
import { useToast } from "@/contexts/ToastContext";
import { api } from "@/lib/utils/api";
import { refreshServer } from "@/hooks/useServer";
import { Spinner } from "@/components/ui";

/** Removes a listing for good, after a confirmation. "Hide" is the reversible choice. */
export function DeleteProductButton({ id, title, className, onDeleted }: { id: string; title: string; className: string; onDeleted?: () => void }) {
  const [busy, setBusy] = useState(false);
  const toast = useToast();
  const confirm = useConfirm();
  async function remove() {
    const ok = await confirm({
      title: `Delete "${title}"?`,
      body: "It leaves the shop and this list for good. Past orders and receipts keep their details. To take it off the shop for now, use Hide instead.",
      yes: "Delete product",
    });
    if (!ok) return;
    setBusy(true);
    try {
      await api(`/api/products/${id}`, { method: "DELETE" });
      await refreshServer();
      toast(`Deleted "${title}"`);
      onDeleted?.();
    } catch (e) {
      toast((e as Error).message, { tone: "error" });
      setBusy(false);
    }
  }
  return (
    <button type="button" className={className} disabled={busy} onClick={remove}>
      {busy && <Spinner />}
      Delete
    </button>
  );
}
