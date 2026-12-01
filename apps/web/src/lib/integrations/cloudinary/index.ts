// Cloudinary helpers usable on client and server. Uploads use the unsigned preset from the console.
export const CLOUD_NAME = process.env.NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME || "jxr0mt5q";
export const UPLOAD_PRESET = process.env.NEXT_PUBLIC_CLOUDINARY_UPLOAD_PRESET || "Threadloop";

const MAX_BYTES = 8 * 1024 * 1024;
const OK_TYPES = ["image/jpeg", "image/png", "image/webp", "image/heic", "image/heif"];

/** Delivery URL with f_auto,q_auto and a width, per DESIGN.md §11. */
export function cld(publicIdOrUrl: string | undefined, w = 800, extra = "c_fill"): string {
  if (!publicIdOrUrl) return "";
  if (publicIdOrUrl.startsWith("http")) {
    return publicIdOrUrl.includes("/image/upload/")
      ? publicIdOrUrl.replace("/image/upload/", `/image/upload/f_auto,q_auto,w_${w},${extra}/`)
      : publicIdOrUrl;
  }
  return `https://res.cloudinary.com/${CLOUD_NAME}/image/upload/f_auto,q_auto,w_${w},${extra}/${publicIdOrUrl}`;
}

export async function uploadImage(file: File, folder: string): Promise<{ publicId: string; url: string }> {
  if (!OK_TYPES.includes(file.type)) throw new Error("Use a JPG, PNG or WebP photo.");
  if (file.size > MAX_BYTES) throw new Error("That photo is over 8 MB. Try a smaller one.");
  const fd = new FormData();
  fd.append("file", file);
  fd.append("upload_preset", UPLOAD_PRESET);
  fd.append("folder", `threadloop/${folder}`);
  const r = await fetch(`https://api.cloudinary.com/v1_1/${CLOUD_NAME}/image/upload`, { method: "POST", body: fd });
  const j = await r.json();
  if (!r.ok) throw new Error(j?.error?.message || "Photo upload failed. Try again.");
  return { publicId: j.public_id, url: j.secure_url };
}
