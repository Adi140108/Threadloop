"use client";
import Link from "next/link";
import { useRouter } from "next/navigation";
import { useEffect, useState } from "react";
import { signInWithCustomToken, signInWithEmailAndPassword, signOut } from "firebase/auth";
import { ADMIN_CLAIM, loginIdToEmail } from "@threadloop/shared";
import { auth } from "@/lib/firebase/client";
import { api } from "@/lib/utils/api";
import { authError } from "@/lib/utils/authError";
import { useAuth } from "@/contexts/AuthContext";
import { Spinner } from "@/components/ui";
import { preloadSplash, useSplash } from "@/components/brand/LoginSplash";

type Setup = { loginId: string; bypass: boolean; defaultPassword: string | null };

/** Admin sign-in: the fixed admin ID + password, or the one-click bypass when the server allows it. */
export default function AdminLogin() {
  const router = useRouter();
  const { user, isAdmin, loading } = useAuth();
  const [setup, setSetup] = useState<Setup | null>(null);
  const [id, setId] = useState("");
  const [pw, setPw] = useState("");
  const [busy, setBusy] = useState<"" | "bypass" | "form">("");
  const [err, setErr] = useState("");
  const play = useSplash();
  useEffect(preloadSplash, []);

  useEffect(() => {
    if (!loading && user && isAdmin) router.replace("/admin/dashboard");
  }, [loading, user, isAdmin, router]);

  useEffect(() => {
    api<Setup>("/api/auth/admin")
      .then((s) => {
        setSetup(s);
        setId(s.loginId);
        if (s.defaultPassword) setPw(s.defaultPassword);
      })
      .catch((e) => setErr(e.message));
  }, []);

  async function bypass() {
    setBusy("bypass");
    setErr("");
    try {
      const { token } = await api<{ token: string }>("/api/auth/admin", { method: "POST" });
      await signInWithCustomToken(auth, token);
      play();
      router.replace("/admin/dashboard");
    } catch (e) {
      setErr((e as Error).message);
      setBusy("");
    }
  }

  async function login(e: React.FormEvent) {
    e.preventDefault();
    setBusy("form");
    setErr("");
    try {
      const cred = await signInWithEmailAndPassword(auth, loginIdToEmail(id), pw);
      const t = await cred.user.getIdTokenResult();
      if (t.claims[ADMIN_CLAIM] !== true) {
        await signOut(auth);
        throw new Error("That account isn't the shop admin.");
      }
      play();
      router.replace("/admin/dashboard");
    } catch (e2) {
      const code = (e2 as { code?: string }).code;
      setErr(code ? (code === "auth/invalid-credential" ? "Wrong admin ID or password." : authError(code)) : (e2 as Error).message);
      setBusy("");
    }
  }

  return (
    <div className="panel-float anim-rise grid w-full max-w-md gap-5 p-6 sm:p-8">
      <div>
        <span className="st st-progress">Admin</span>
        <h1 className="font-display mt-3 text-3xl leading-none">Admin sign in</h1>
        <p className="mt-2 text-sm text-muted">Add products, manage orders and stock.</p>
      </div>

      {setup?.bypass && (
        <>
          <button type="button" className="btn btn-primary btn-field" disabled={!!busy} onClick={bypass}>
            {busy === "bypass" && <Spinner />}
            Enter admin panel (bypass)
          </button>
          <p className="help -mt-3">No typing needed. Everything is saved under {setup.loginId}.</p>
          <div className="flex items-center gap-3 text-xs text-muted">
            <span className="h-px flex-1 bg-line" />
            or sign in
            <span className="h-px flex-1 bg-line" />
          </div>
        </>
      )}

      <form className="grid gap-4" onSubmit={login}>
        <label className="grid gap-1.5">
          <span className="label">Admin ID</span>
          <input className="input figure" autoComplete="username" required value={id} onChange={(e) => setId(e.target.value)} />
        </label>
        <label className="grid gap-1.5">
          <span className="label">Password</span>
          <input className="input" type="password" autoComplete="current-password" required value={pw} onChange={(e) => setPw(e.target.value)} />
        </label>
        {err && (
          <p className="banner banner-problem" role="alert">
            {err}
          </p>
        )}
        <button className={`btn ${setup?.bypass ? "btn-secondary" : "btn-primary btn-field"}`} disabled={!!busy || !setup}>
          {busy === "form" && <Spinner />}
          Sign in
        </button>
      </form>
      <Link href="/shop" className="text-sm font-medium">
        Back to the shop
      </Link>
    </div>
  );
}
