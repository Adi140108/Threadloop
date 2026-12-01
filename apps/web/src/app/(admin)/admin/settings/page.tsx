"use client";
import { useEffect, useState } from "react";
import { EmailAuthProvider, reauthenticateWithCredential, updatePassword } from "firebase/auth";
import { auth } from "@/lib/firebase/client";
import { api } from "@/lib/utils/api";
import { authError } from "@/lib/utils/authError";
import { useToast } from "@/contexts/ToastContext";
import { Field, PageHeader, Spinner } from "@/components/ui";

/** Change the admin password (Firebase re-checks the current one first). */
export default function Settings() {
  const toast = useToast();
  const [setup, setSetup] = useState<{ loginId: string; bypass: boolean } | null>(null);
  const [current, setCurrent] = useState("");
  const [next, setNext] = useState("");
  const [confirm, setConfirm] = useState("");
  const [err, setErr] = useState("");
  const [done, setDone] = useState(false);
  const [busy, setBusy] = useState(false);

  useEffect(() => {
    api<{ loginId: string; bypass: boolean }>("/api/auth/admin").then(setSetup).catch(() => {});
  }, []);

  async function change(e: React.FormEvent) {
    e.preventDefault();
    setErr("");
    setDone(false);
    if (next.length < 8) return setErr("Use at least 8 characters for the new password.");
    if (next !== confirm) return setErr("The new passwords don't match.");
    if (next === current) return setErr("Choose a password different from the current one.");
    const user = auth.currentUser;
    if (!user?.email) return setErr("Please sign in again.");
    setBusy(true);
    try {
      await reauthenticateWithCredential(user, EmailAuthProvider.credential(user.email, current));
      await updatePassword(user, next);
      await user.getIdToken(true);
      await api("/api/auth/password-changed", { method: "POST" });
      setCurrent("");
      setNext("");
      setConfirm("");
      setDone(true);
      toast("Password changed");
    } catch (e2) {
      const code = (e2 as { code?: string }).code;
      setErr(code === "auth/invalid-credential" || code === "auth/wrong-password" ? "The current password is wrong." : code ? authError(code) : (e2 as Error).message);
    } finally {
      setBusy(false);
    }
  }

  return (
    <>
      <PageHeader title="Settings" sub={setup ? `Signed in as ${setup.loginId}` : "Admin account"} />
      <div className="grid gap-6 lg:grid-cols-[minmax(0,440px)_1fr]">
        <form onSubmit={change} className="card grid gap-4 p-5">
          <h2 className="font-semibold">Change password</h2>
          <Field id="cur" label="Current password" required>
            <input id="cur" className="input" type="password" autoComplete="current-password" required value={current} onChange={(e) => setCurrent(e.target.value)} />
          </Field>
          <Field id="new" label="New password" required help="At least 8 characters.">
            <input id="new" className="input" type="password" autoComplete="new-password" required value={next} onChange={(e) => setNext(e.target.value)} />
          </Field>
          <Field id="conf" label="Repeat new password" required>
            <input id="conf" className="input" type="password" autoComplete="new-password" required value={confirm} onChange={(e) => setConfirm(e.target.value)} />
          </Field>
          {err && (
            <p className="banner banner-problem" role="alert">
              {err}
            </p>
          )}
          {done && <p className="banner banner-ok">Password changed. Use the new one the next time you sign in.</p>}
          <button className="btn btn-primary" disabled={busy}>
            {busy && <Spinner />}
            {busy ? "Changing…" : "Change password"}
          </button>
        </form>
        <div className="card h-fit p-5 text-sm">
          <h2 className="mb-2 font-semibold">Admin bypass</h2>
          {setup?.bypass ? (
            <>
              <p>
                <span className="st st-attention">On</span> The sign-in page has a one-click button that opens this panel without a password — even after you change it.
              </p>
              <p className="mt-2 text-muted">
                It only works while the server has <code className="figure">ADMIN_BYPASS=true</code>, and it's off in production builds. Turn it off before showing the shop to anyone you don't trust.
              </p>
            </>
          ) : (
            <p>
              <span className="st st-ok">Off</span> Only the admin ID and password can open this panel.
            </p>
          )}
        </div>
      </div>
    </>
  );
}
