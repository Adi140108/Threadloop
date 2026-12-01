"use client";
import { createContext, useCallback, useContext, useRef, useState, type ReactNode } from "react";

interface Toast {
  id: number;
  text: string;
  tone: "default" | "error";
  action?: { label: string; onClick: () => void };
}
const Ctx = createContext<(text: string, opts?: { tone?: "default" | "error"; action?: Toast["action"] }) => void>(() => {});

/** DESIGN.md §6 toast: ink background, bottom centre, 4 s, one action. */
export function ToastProvider({ children }: { children: ReactNode }) {
  const [toast, setToast] = useState<Toast | null>(null);
  const timer = useRef<ReturnType<typeof setTimeout>>(undefined);
  const show = useCallback((text: string, opts?: { tone?: "default" | "error"; action?: Toast["action"] }) => {
    clearTimeout(timer.current);
    setToast({ id: Date.now(), text, tone: opts?.tone || "default", action: opts?.action });
    timer.current = setTimeout(() => setToast(null), 4000);
  }, []);
  return (
    <Ctx.Provider value={show}>
      {children}
      <div aria-live="polite" role="status" className="pointer-events-none fixed inset-x-0 bottom-6 z-50 flex justify-center px-4">
        {toast && (
          <div
            key={toast.id}
            className={`anim-rise pointer-events-auto flex max-w-lg items-center gap-4 rounded-sm px-4 py-3 text-sm text-white shadow-[0_12px_32px_rgb(15_26_20/.25)] ${
              toast.tone === "error" ? "bg-problem" : "bg-ink"
            }`}
          >
            <span>{toast.text}</span>
            {toast.action && (
              <button
                className="font-semibold text-mint-300"
                onClick={() => {
                  toast.action!.onClick();
                  setToast(null);
                }}
              >
                {toast.action.label}
              </button>
            )}
          </div>
        )}
      </div>
    </Ctx.Provider>
  );
}
export const useToast = () => useContext(Ctx);
