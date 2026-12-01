"use client";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useState } from "react";
import { GoogleAuthProvider, sendPasswordResetEmail, signInWithCustomToken, signInWithEmailAndPassword, signInWithPopup } from "firebase/auth";
import { auth } from "@/lib/firebase/client";
import { useAuth } from "@/contexts/AuthContext";
import { Spinner } from "@/components/ui";
import { GoogleIcon } from "@/components/brand/GoogleIcon";
import { authError } from "@/lib/utils/authError";
import { safeNext } from "@/lib/utils/safeNext";
import { api } from "@/lib/utils/api";
import { SIGNUP_EMAIL_KEY } from "@/lib/utils/signup";
import { preloadSplash, useSplash } from "@/components/brand/LoginSplash";

function Login() {
  const { user, isAdmin, loading, profile, profileError } = useAuth();
  const play = useSplash();
  const router = useRouter();
  const next = safeNext(useSearchParams().get("next"));
  const [email, setEmail] = useState("");
  const [pw, setPw] = useState("");
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState("");
  const [info, setInfo] = useState("");
  const [demo, setDemo] = useState<{ email: string } | null>(null);

  useEffect(preloadSplash, []);
  useEffect(() => {
    api<{ bypass: boolean; email?: string; password?: string }>("/api/auth/customer")
      .then((d) => {
        if (!d.bypass || !d.email) return;
        setDemo({ email: d.email });
        setEmail((x) => x || d.email!);
        setPw((x) => x || d.password || "");
      })
      .catch((e) => setErr(e.message));
  }, []);

  async function demoSignIn() {
    setBusy(true);
    setErr("");
    try {
      const { token } = await api<{ token: string }>("/api/auth/customer", { method: "POST" });
      await signInWithCustomToken(auth, token);
      play();
    } catch (e) {
      setErr((e as Error).message);
      setBusy(false);
    }
  }

  const qs = next ? `?next=${encodeURIComponent(next)}` : "";

  // Where to go once signed in. Anyone who hasn't registered with the shop finishes signup first.
  useEffect(() => {
    if (loading || !user) return;
    if (isAdmin) return router.replace(next || "/admin/dashboard");
    if (profile === undefined && !profileError) return; // still checking
    router.replace(profile === null ? `/register${qs}` : next || "/shop");
  }, [user, isAdmin, loading, profile, profileError, next, qs, router]);

  async function emailSignIn() {
    setBusy(true);
    setErr("");
    setInfo("");
    try {
      await signInWithEmailAndPassword(auth, email.trim(), pw);
      play();
    } catch (e) {
      const code = (e as { code?: string }).code || "";
      // Firebase won't say whether the email exists, so ask our server before choosing the message.
      if (["auth/invalid-credential", "auth/invalid-login-credentials", "auth/user-not-found"].includes(code)) {
        const found = await api<{ exists: boolean }>("/api/auth/lookup", { body: { email: email.trim() } }).catch(() => null);
        if (found && !found.exists) {
          sessionStorage.setItem(SIGNUP_EMAIL_KEY, email.trim().toLowerCase());
          router.push(`/register${qs}`);
          return;
        }
        setErr(found ? "That password isn't right. Try again, use Forgot password, or Continue with Google if you signed up that way." : authError(code));
      } else setErr(authError(code));
    }
    setBusy(false);
  }

  async function run(fn: () => Promise<unknown>) {
    setBusy(true);
    setErr("");
    setInfo("");
    try {
      await fn();
    } catch (e) {
      setErr(authError((e as { code?: string }).code || ""));
    } finally {
      setBusy(false);
    }
  }

  return (
    <div className="panel-float anim-rise grid w-full max-w-md gap-5 p-5 sm:p-8">
      <div>
        <h1 className="font-display text-3xl leading-none">Sign in</h1>
        <p className="mt-2 text-sm text-muted">Sign in to check out and track your orders.</p>
      </div>
      {demo && (
        <div className="grid gap-1.5">
          <button type="button" className="btn btn-primary btn-field" disabled={busy} onClick={demoSignIn}>
            {busy && <Spinner />}
            Quick login as {demo.email}
          </button>
          <span className="help text-center">Demo customer account. No typing needed.</span>
        </div>
      )}
      <button type="button" className="btn btn-secondary w-full" disabled={busy} onClick={() => run(() => signInWithPopup(auth, new GoogleAuthProvider()).then(play))}>
        <GoogleIcon />
        Continue with Google
      </button>
      <div className="flex items-center gap-3 text-xs text-muted">
        <span className="h-px flex-1 bg-line" />
        or with email
        <span className="h-px flex-1 bg-line" />
      </div>
      <form
        className="grid gap-4"
        onSubmit={(e) => {
          e.preventDefault();
          emailSignIn();
        }}
      >
        <label className="grid gap-1.5">
          <span className="label">Email</span>
          <input className="input" type="email" autoComplete="email" required value={email} onChange={(e) => setEmail(e.target.value)} />
        </label>
        <label className="grid gap-1.5">
          <span className="flex justify-between">
            <span className="label">Password</span>
            <button
              type="button"
              className="text-[13px] font-medium text-green-700"
              onClick={() => {
                if (!email.trim()) return setErr("Enter your email first, then tap Forgot password.");
                if (demo && email.trim().toLowerCase() === demo.email) {
                  setErr("");
                  return setInfo("This is the demo account, so no reset email is sent. Use Quick login.");
                }
                run(async () => {
                  await sendPasswordResetEmail(auth, email.trim());
                  setInfo("If that email has an account, a reset link is on its way.");
                });
              }}
            >
              Forgot password?
            </button>
          </span>
          <input className="input" type="password" autoComplete="current-password" required value={pw} onChange={(e) => setPw(e.target.value)} />
        </label>
        {err && (
          <p className="banner banner-problem" role="alert">
            {err}
          </p>
        )}
        {info && <p className="banner banner-ok">{info}</p>}
        <button className="btn btn-primary btn-field" disabled={busy}>
          {busy && <Spinner />} {busy ? "Signing in…" : "Sign in"}
        </button>
      </form>
      <p className="text-sm text-muted">
        New here?{" "}
        <Link href={`/register${qs}`} className="font-semibold">
          Create an account
        </Link>
      </p>
    </div>
  );
}

export default function Page() {
  return (
    <Suspense>
      <Login />
    </Suspense>
  );
}
