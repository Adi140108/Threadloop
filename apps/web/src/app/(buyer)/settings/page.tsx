"use client";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { EmailAuthProvider, reauthenticateWithCredential, updatePassword } from "firebase/auth";
import { SHOP_DEMO_CUSTOMER_UID } from "@threadloop/shared";
import { useAuth } from "@/contexts/AuthContext";
import { useToast } from "@/contexts/ToastContext";
import { AccountShell } from "@/components/account/AccountShell";
import { Field, Spinner } from "@/components/ui";
import { api } from "@/lib/utils/api";
import { authError } from "@/lib/utils/authError";

const EMPTY = { current: "", next: "", again: "" };

function Settings() {
  const { user, profile, signOut } = useAuth();
  const router = useRouter();
  const toast = useToast();
  const [f, setF] = useState(EMPTY);
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState("");
  const [demoEmail, setDemoEmail] = useState("");

  // The demo login's password is fixed on the server, so changing it here would only break it.
  useEffect(() => {
    api<{ bypass: boolean; email?: string }>("/api/auth/customer")
      .then((d) => setDemoEmail(d.bypass ? d.email || "" : ""))
      .catch(() => {});
  }, []);

  if (!user) return null;
  const methods = user.providerData.map((p) => p.providerId);
  const hasPassword = methods.includes("password");
  const isDemo = !!demoEmail && (user.uid === SHOP_DEMO_CUSTOMER_UID || user.email === demoEmail);

  async function change(e: React.FormEvent) {
    e.preventDefault();
    setErr("");
    if (f.next.length < 8) return setErr("Use at least 8 characters for the new password.");
    if (f.next !== f.again) return setErr("The two new passwords don't match.");
    setBusy(true);
    try {
      await reauthenticateWithCredential(user!, EmailAuthProvider.credential(user!.email!, f.current));
      await updatePassword(user!, f.next);
      setF(EMPTY);
      toast("Password changed");
    } catch (e2) {
      const code = (e2 as { code?: string }).code || "";
      setErr(code === "auth/invalid-credential" || code === "auth/wrong-password" ? "Your current password isn't right." : authError(code));
    } finally {
      setBusy(false);
    }
  }

  const password = (k: keyof typeof EMPTY, label: string, autoComplete: string) => (
    <Field id={k} label={label} required>
      <input id={k} className="input" type="password" autoComplete={autoComplete} value={f[k]} onChange={(e) => setF({ ...f, [k]: e.target.value })} />
    </Field>
  );

  return (
    <div className="grid gap-4">
      <section className="card grid gap-1 p-4 sm:p-5">
        <h2 className="font-semibold">Sign-in</h2>
        <p className="break-words text-sm text-muted">
          {user.email || profile?.email || "Demo account"} · {[methods.includes("google.com") && "Google", hasPassword && "Email and password"].filter(Boolean).join(" + ") || "Quick login"}
        </p>
      </section>

      <section className="card grid gap-4 p-4 sm:p-5">
        <h2 className="font-semibold">Password</h2>
        {isDemo ? (
          <p className="text-sm text-muted">This is the demo account. Its password is fixed.</p>
        ) : !hasPassword ? (
          <p className="text-sm text-muted">You sign in with Google, so there's no ThreadLoop password to change.</p>
        ) : (
          <form className="grid gap-4" onSubmit={change} noValidate>
            {password("current", "Current password", "current-password")}
            {password("next", "New password", "new-password")}
            {password("again", "New password again", "new-password")}
            {err && (
              <p className="banner banner-problem" role="alert">
                {err}
              </p>
            )}
            <button className="btn btn-primary h-12 sm:justify-self-start" disabled={busy || !f.current || !f.next || !f.again}>
              {busy && <Spinner />}
              Change password
            </button>
          </form>
        )}
      </section>

      <section className="card flex flex-wrap items-center justify-between gap-3 p-4 sm:p-5">
        <div>
          <h2 className="font-semibold">Sign out</h2>
          <p className="text-sm text-muted">Signs you out on this device.</p>
        </div>
        <button className="btn btn-secondary" onClick={() => signOut().then(() => router.push("/"))}>
          Sign out
        </button>
      </section>
    </div>
  );
}

export default function Page() {
  return (
    <AccountShell title="Settings">
      <Settings />
    </AccountShell>
  );
}
