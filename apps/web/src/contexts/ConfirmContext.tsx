"use client";
import { createContext, useCallback, useContext, useState, type ReactNode } from "react";
import { Sheet } from "@/components/ui";

export interface Question {
  title: string;
  body?: string;
  /** Label of the button that goes ahead. */
  yes: string;
}

const Ctx = createContext<(q: Question) => Promise<boolean>>(async () => false);

/** `if (await confirm({...}))` — our own dialog, because browsers can silently block window.confirm. */
export const useConfirm = () => useContext(Ctx);

export function ConfirmProvider({ children }: { children: ReactNode }) {
  const [asking, setAsking] = useState<(Question & { answer: (yes: boolean) => void }) | null>(null);
  const confirm = useCallback((q: Question) => new Promise<boolean>((answer) => setAsking({ ...q, answer })), []);
  const close = (yes: boolean) => {
    asking?.answer(yes);
    setAsking(null);
  };

  return (
    <Ctx.Provider value={confirm}>
      {children}
      <Sheet open={!!asking} onClose={() => close(false)} title={asking?.title || ""}>
        {asking?.body && <p className="text-sm text-muted">{asking.body}</p>}
        <div className="mt-5 grid grid-cols-2 gap-2">
          <button type="button" className="btn btn-secondary h-12" onClick={() => close(false)}>
            Keep it
          </button>
          <button type="button" className="btn btn-danger h-12" onClick={() => close(true)}>
            {asking?.yes}
          </button>
        </div>
      </Sheet>
    </Ctx.Provider>
  );
}
