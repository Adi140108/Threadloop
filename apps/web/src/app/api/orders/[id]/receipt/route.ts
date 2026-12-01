import { COL, type OrderDoc } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";
import { HttpError, requireUser, route } from "@/lib/security/authorization";
import { buildReceiptPdf } from "@/lib/services/payments/receipt";

type Ctx = { params: Promise<{ id: string }> };

/** The buyer or the admin downloads the PDF receipt of a paid order. */
export const GET = route<Ctx>(async (req, ctx) => {
  const me = await requireUser(req);
  const { id } = await ctx.params;
  const o = (await adminDb().collection(COL.orders).doc(id).get()).data() as OrderDoc | undefined;
  if (!o || (!me.isAdmin && o.buyerId !== me.uid)) throw new HttpError(404, "Order not found.");
  if (o.payment.status !== "paid") throw new HttpError(409, "A receipt is available once the order is paid.");
  const pdf = await buildReceiptPdf(o);
  return new Response(Buffer.from(pdf), {
    headers: {
      "content-type": "application/pdf",
      "content-disposition": `attachment; filename="ThreadLoop-${o.receiptNumber}.pdf"`,
      "cache-control": "private, no-store",
    },
  });
});
