"use client";
import Link from "next/link";
import { usePathname } from "next/navigation";
import { useCallback, useEffect, useRef, useState, type ReactNode } from "react";
import { Logo } from "@/components/brand/Logo";
import { ROWS, WeavingLoom } from "./WeavingLoom";

const HEADINGS: Record<string, [string, string]> = {
  "/login": ["Pick up the thread.", "Your orders and receipts are where you left them."],
  "/register": ["Join the loop.", "Three short steps, and your cloth is woven."],
  "/admin-login": ["Run the loom.", "Products, orders and stock in one place."],
};

type Form = { rows: number; strokes: number; busy: boolean; snag: boolean };
const EMPTY: Form = { rows: 0, strokes: 0, busy: false, snag: false };

/** Reads how far the form on screen has got, so the loom can follow along without the pages knowing. */
function read(root: HTMLElement): Form {
  const chars = [...root.querySelectorAll("input")].reduce((n, i) => n + (["checkbox", "radio", "hidden", "file"].includes(i.type) ? 0 : i.value.length), 0);
  // Signup marks its step, so the cloth keeps growing from one step to the next.
  const done = !!root.querySelector('[data-weave="done"]');
  const step = Number(root.querySelector<HTMLElement>("[data-weave-step]")?.dataset.weaveStep || 0);
  const perStep = ROWS / 3;
  const rows = done ? ROWS : step ? (step - 1) * perStep + Math.min(perStep, Math.ceil(chars / 6)) : Math.min(ROWS, Math.ceil(chars / 2));
  return { rows, strokes: chars, busy: !!root.querySelector("button .animate-spin"), snag: !!root.querySelector('[role="alert"]') };
}

/**
 * Frame for sign-in and signup: an "unbleached cotton" workbench with the loom on one side and the
 * form on the other. Kept apart from the shop's forest green on purpose.
 */
export function AuthStage({ children }: { children: ReactNode }) {
  const path = usePathname();
  const [title, sub] = HEADINGS[path] || HEADINGS["/login"];
  const area = useRef<HTMLDivElement>(null);
  const [form, setForm] = useState<Form>(EMPTY);

  const sync = useCallback(() => {
    if (!area.current) return;
    const next = read(area.current);
    setForm((old) => (old.rows === next.rows && old.strokes === next.strokes && old.busy === next.busy && old.snag === next.snag ? old : next));
  }, []);

  useEffect(() => {
    const el = area.current!;
    // Typing fires "input"; prefilled values, errors and spinners show up as DOM changes.
    const watch = new MutationObserver(sync);
    watch.observe(el, { childList: true, subtree: true, attributes: true });
    el.addEventListener("input", sync);
    sync();
    return () => {
      watch.disconnect();
      el.removeEventListener("input", sync);
    };
  }, [sync]);

  const caption = form.snag
    ? "A thread snagged. Check the form."
    : form.busy
      ? "Closing the loop…"
      : form.rows >= ROWS
        ? "Your cloth is ready."
        : form.rows
          ? `Weaving… ${form.rows} of ${ROWS} rows`
          : "Start typing to weave your cloth.";

  return (
    <div className="auth">
      <aside className="auth-stage">
        <Link href="/" aria-label="ThreadLoop home" className="woven-label">
          <Logo height={24} />
          <span aria-hidden="true">Closed Loop Textile Network</span>
        </Link>
        <div className="grid w-full max-w-[520px] justify-items-center gap-2 lg:gap-4">
          <div className="hidden text-center lg:block">
            <h2 className="font-display text-[clamp(28px,2.8vw,40px)] leading-none text-forest-900">{title}</h2>
            <p className="mt-2 text-muted">{sub}</p>
          </div>
          <WeavingLoom {...form} className="h-auto w-full max-w-[230px] cursor-grab select-none sm:max-w-[340px] lg:max-w-[480px]" />
          <p className={`text-[13px] font-medium ${form.snag ? "text-problem" : "text-green-700"}`} aria-hidden="true">
            {caption}
          </p>
        </div>
        <span aria-hidden="true" className="hidden lg:block" />
      </aside>

      <div className="auth-form">
        <div className="hidden justify-end lg:flex">
          {/* The admin card already has its own link back. */}
          {path !== "/admin-login" && (
            <Link href="/shop" className="text-sm font-semibold">
              Back to the shop →
            </Link>
          )}
        </div>
        <div ref={area} className="grid w-full justify-items-center">
          {children}
        </div>
        <span aria-hidden="true" className="hidden lg:block" />
      </div>
    </div>
  );
}
