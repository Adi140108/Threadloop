import "server-only";
import fs from "node:fs/promises";
import path from "node:path";
import fontkit from "@pdf-lib/fontkit";
import { PDFDocument, rgb, type PDFFont, type PDFPage } from "pdf-lib";
import { addressLines, DELIVERY_NOTE, type OrderDoc } from "@threadloop/shared";

const INK = rgb(0.06, 0.1, 0.08);
const MUTED = rgb(0.34, 0.38, 0.36);
const FOREST = rgb(0.043, 0.239, 0.165);
const LINE = rgb(0.89, 0.91, 0.89);
const MINT = rgb(0.918, 0.965, 0.933);
const RED = rgb(0.71, 0.14, 0.09);

const money = (paise: number) =>
  "₹" + new Intl.NumberFormat("en-IN", { minimumFractionDigits: paise % 100 ? 2 : 0, maximumFractionDigits: 2 }).format(paise / 100);
const when = (ms: number) => new Date(ms).toLocaleString("en-IN", { timeZone: "Asia/Kolkata", day: "numeric", month: "short", year: "numeric", hour: "numeric", minute: "2-digit" });

/** The app's own files sit in the working folder, or one level down (apps/web) when hosted from the monorepo root. */
async function readAsset(...parts: string[]) {
  for (const base of [process.cwd(), path.join(process.cwd(), "apps", "web")]) {
    try {
      return await fs.readFile(path.join(base, ...parts));
    } catch {
      // try the next place
    }
  }
  throw new Error(`Receipt file missing: ${parts.join("/")}`);
}

/** Receipt as a downloadable A4 PDF. Geist is embedded so the ₹ sign prints correctly. */
export async function buildReceiptPdf(order: OrderDoc): Promise<Uint8Array> {
  const [fontBytes, logoBytes] = await Promise.all([readAsset("assets", "fonts", "Geist-Regular.ttf"), readAsset("public", "brand", "logo.png")]);
  const pdf = await PDFDocument.create();
  pdf.registerFontkit(fontkit);
  const font = await pdf.embedFont(fontBytes, { subset: true });
  const logo = await pdf.embedPng(logoBytes);
  pdf.setTitle(`Receipt ${order.receiptNumber} · ThreadLoop`);

  const W = 595.28;
  const H = 841.89;
  const M = 48;
  let page: PDFPage = pdf.addPage([W, H]);
  let y = H;

  const text = (s: string, x: number, yy: number, size = 10, color = INK, f: PDFFont = font) => page.drawText(s, { x, y: yy, size, color, font: f });
  const right = (s: string, x: number, yy: number, size = 10, color = INK) => text(s, x - font.widthOfTextAtSize(s, size), yy, size, color);
  const fit = (s: string, width: number, size: number) => {
    if (font.widthOfTextAtSize(s, size) <= width) return s;
    let t = s;
    while (t.length > 1 && font.widthOfTextAtSize(t + "…", size) > width) t = t.slice(0, -1);
    return t + "…";
  };
  /** Breaks long address lines onto the next line instead of cutting them off. */
  const wrap = (s: string, width: number, size: number) => {
    const out: string[] = [""];
    for (const word of s.split(/\s+/)) {
      const tried = out[out.length - 1] ? `${out[out.length - 1]} ${word}` : word;
      if (font.widthOfTextAtSize(tried, size) <= width || !out[out.length - 1]) out[out.length - 1] = tried;
      else out.push(word);
    }
    return out.map((line) => fit(line, width, size));
  };
  const rule = (yy: number) => page.drawLine({ start: { x: M, y: yy }, end: { x: W - M, y: yy }, thickness: 0.8, color: LINE });

  // Header band (the logo is white and lime, so it sits on forest green).
  page.drawRectangle({ x: 0, y: H - 100, width: W, height: 100, color: FOREST });
  const lw = 170;
  page.drawImage(logo, { x: M, y: H - 66, width: lw, height: (lw * logo.height) / logo.width });
  right("PAYMENT RECEIPT", W - M, H - 48, 14, rgb(1, 1, 1));
  right(order.receiptNumber || "", W - M, H - 68, 10, rgb(0.66, 0.78, 0.71));
  y = H - 134;

  const meta: [string, string][] = [
    ["Order number", order.number],
    ["Paid on", order.payment.paidAt ? when(order.payment.paidAt) : "-"],
    ["Payment", "Razorpay"],
    ["Payment ID", order.payment.paymentId || "-"],
  ];
  const addr = order.address;
  const biz = order.business;
  const billed = [biz?.company || "", addr.name, addr.phone, ...addressLines(addr), order.buyerEmail || "", biz?.gstin ? `GSTIN ${biz.gstin}` : ""].filter(Boolean).flatMap((l) => wrap(l, 250, 10));
  text("Billed to", M, y, 9, MUTED);
  billed.forEach((l, i) => text(l, M, y - 16 - i * 14, 10));
  meta.forEach(([k, v], i) => {
    text(k, 330, y - i * 16, 9, MUTED);
    right(fit(v, 150, 10), W - M, y - i * 16, 10);
  });
  y -= 16 + Math.max(billed.length, meta.length) * 14 + 24;

  if (order.payment.mode === "test") {
    page.drawRectangle({ x: M, y: y - 6, width: W - 2 * M, height: 22, color: rgb(1, 0.95, 0.85) });
    text("TEST PAYMENT: no money was received. For testing only.", M + 8, y + 1, 10, RED);
    y -= 34;
  }
  if (order.status === "cancelled") {
    text(order.payment.refundDue ? "This order was cancelled. A refund is due." : "This order was cancelled.", M, y, 11, RED);
    y -= 24;
  }

  const cols = { item: M, type: 300, qty: 392, price: 468, amount: W - M };
  const head = () => {
    page.drawRectangle({ x: M, y: y - 6, width: W - 2 * M, height: 20, color: MINT });
    text("Item", cols.item + 6, y, 9, MUTED);
    text("Price type", cols.type, y, 9, MUTED);
    right("Qty", cols.qty, y, 9, MUTED);
    right("Unit price", cols.price, y, 9, MUTED);
    right("Amount", cols.amount - 6, y, 9, MUTED);
    y -= 24;
  };
  head();
  for (const it of order.items) {
    if (y < 150) {
      page = pdf.addPage([W, H]);
      y = H - M;
      head();
    }
    text(fit(it.title, cols.type - cols.item - 14, 10), cols.item + 6, y, 10);
    text(it.tier === "wholesale" ? "Wholesale" : "Retail", cols.type, y, 10, MUTED);
    right(`${it.qty}${it.unit === "kg" ? " kg" : ""}`, cols.qty, y, 10);
    right(money(it.unitPricePaise), cols.price, y, 10);
    right(money(it.unitPricePaise * it.qty), cols.amount - 6, y, 10);
    y -= 10;
    rule(y);
    y -= 16;
  }

  y -= 4;
  const total = (label: string, value: string, size = 10, color = MUTED) => {
    text(label, 330, y, size, color);
    right(value, W - M - 6, y, size, INK);
    y -= size + 8;
  };
  total("Subtotal", money(order.subtotalPaise));
  total("Delivery & other charges", "Informed at pickup");
  y -= 2;
  page.drawLine({ start: { x: 330, y: y + 6 }, end: { x: W - M, y: y + 6 }, thickness: 1, color: INK, dashArray: [3, 3] });
  y -= 12;
  total("Amount paid", money(order.totalPaise), 14, INK);

  y -= 24;
  text(DELIVERY_NOTE, M, y, 9, MUTED);
  text("This is a computer-generated receipt. Thank you for shopping with ThreadLoop.", M, y - 16, 9, MUTED);

  return pdf.save();
}
