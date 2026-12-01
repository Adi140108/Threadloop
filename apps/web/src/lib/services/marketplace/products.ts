import "server-only";
import { ProductSchema, type ProductDoc, type ProductInput } from "@threadloop/shared";
import { HttpError } from "@/lib/security/authorization";

/** Only photos uploaded to our own Cloudinary cloud are accepted. */
export function checkImages(images: ProductInput["images"]) {
  const cloud = process.env.NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME;
  const prefix = `https://res.cloudinary.com/${cloud}/image/upload/`;
  if (!images.every((i) => i.url.startsWith(prefix))) throw new HttpError(400, "Upload photos with the photo button (Cloudinary).");
}

/** Validates the full listing, then splits it into the public document and the admin-only batch ID. */
export function toDocs(input: unknown) {
  const raw = input as Record<string, unknown>;
  // A minimum quantity only means something with a wholesale price.
  const p = ProductSchema.parse({ ...raw, wholesaleMinQty: raw.wholesalePricePaise == null ? null : raw.wholesaleMinQty });
  checkImages(p.images);
  const { batchId, ...pub } = p;
  return { pub: pub as Omit<ProductDoc, "createdAt" | "updatedAt" | "sold">, batchId };
}
