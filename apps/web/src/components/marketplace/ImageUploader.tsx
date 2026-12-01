"use client";
import { useRef, useState } from "react";
import { MAX_IMAGES, type Photo } from "@threadloop/shared";
import { cld, uploadImage } from "@/lib/integrations/cloudinary";
import { Spinner } from "@/components/ui";

/** Product photos → Cloudinary (unsigned preset). The first photo is the cover. */
export function ImageUploader({ value, onChange, error }: { value: Photo[]; onChange: (p: Photo[]) => void; error?: string }) {
  const input = useRef<HTMLInputElement>(null);
  const [busy, setBusy] = useState(0);
  const [uploadError, setUploadError] = useState("");
  const full = value.length + busy >= MAX_IMAGES;
  // Photos can be removed or reordered while others upload, so add to the newest list.
  const latest = useRef(value);
  latest.current = value;

  async function pick(files: FileList | null) {
    if (!files?.length) return;
    setUploadError("");
    const list = Array.from(files).slice(0, MAX_IMAGES - value.length);
    setBusy(list.length);
    const done: Photo[] = [];
    for (const f of list) {
      try {
        done.push(await uploadImage(f, "shop/products"));
      } catch (e) {
        setUploadError((e as Error).message);
      }
      setBusy((b) => b - 1);
    }
    onChange([...latest.current, ...done]);
    if (input.current) input.current.value = "";
  }

  return (
    <div className="grid gap-3">
      <div className="grid grid-cols-3 gap-3 sm:grid-cols-4">
        {value.map((p, i) => (
          <figure key={p.publicId} className="relative m-0 aspect-square overflow-hidden rounded-sm bg-greige">
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={cld(p.url, 300)} alt={`Photo ${i + 1}`} className="h-full w-full object-cover" />
            {i === 0 ? (
              <span className="absolute left-1.5 top-1.5 rounded-full bg-white px-2 py-0.5 text-[11px] font-semibold">Cover</span>
            ) : (
              <button
                type="button"
                onClick={() => onChange([p, ...value.filter((x) => x.publicId !== p.publicId)])}
                className="absolute left-1.5 top-1.5 rounded-full bg-white/90 px-2 py-0.5 text-[11px] font-semibold text-green-700"
              >
                Make cover
              </button>
            )}
            <button
              type="button"
              onClick={() => onChange(value.filter((x) => x.publicId !== p.publicId))}
              aria-label={`Remove photo ${i + 1}`}
              className="absolute right-1.5 top-1.5 grid h-7 w-7 place-items-center rounded-full bg-ink/70 text-white"
            >
              <svg width="12" height="12" viewBox="0 0 24 24" aria-hidden="true">
                <path d="M6 6l12 12M18 6L6 18" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" />
              </svg>
            </button>
          </figure>
        ))}
        {!full && (
          <button
            type="button"
            onClick={() => input.current?.click()}
            className="grid aspect-square place-items-center content-center gap-1.5 rounded-sm bg-mint-50 text-green-700 shadow-[inset_0_0_0_1.5px_var(--color-green-600)] hover:bg-mint-100"
          >
            <svg width="24" height="24" viewBox="0 0 24 24" aria-hidden="true">
              <path d="M4 8h3l2-2.5h6L17 8h3v11H4z" fill="none" stroke="currentColor" strokeWidth="1.6" strokeLinejoin="round" />
              <circle cx="12" cy="13" r="3.5" fill="none" stroke="currentColor" strokeWidth="1.6" />
            </svg>
            <span className="text-[13px] font-semibold">{value.length ? "Add more" : "Add photos"}</span>
          </button>
        )}
        {busy > 0 && (
          <div className="grid aspect-square place-items-center content-center gap-1.5 rounded-sm bg-paper text-muted">
            <Spinner />
            <span className="text-[13px]">Uploading…</span>
          </div>
        )}
      </div>
      <input ref={input} type="file" accept="image/jpeg,image/png,image/webp" multiple className="hidden" onChange={(e) => pick(e.target.files)} />
      <span className="help">Up to {MAX_IMAGES} photos, JPG/PNG/WebP under 8 MB. Stored in Cloudinary.</span>
      {(uploadError || error) && (
        <span className="err" role="alert">
          {uploadError || error}
        </span>
      )}
    </div>
  );
}
