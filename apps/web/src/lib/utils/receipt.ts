"use client";
import { auth } from "@/lib/firebase/client";

/** Downloads the receipt PDF with the signed-in user's token. */
export async function downloadReceipt(orderId: string, receiptNumber?: string) {
  const token = await auth.currentUser?.getIdToken();
  const r = await fetch(`/api/orders/${orderId}/receipt`, { headers: token ? { authorization: `Bearer ${token}` } : {} });
  if (!r.ok) throw new Error((await r.json().catch(() => ({}))).error || "Couldn't download the receipt.");
  const url = URL.createObjectURL(await r.blob());
  const a = Object.assign(document.createElement("a"), { href: url, download: `ThreadLoop-${receiptNumber || orderId}.pdf` });
  document.body.appendChild(a);
  a.click();
  a.remove();
  setTimeout(() => URL.revokeObjectURL(url), 5000);
}
