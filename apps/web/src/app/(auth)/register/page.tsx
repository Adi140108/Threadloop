"use client";
import Link from "next/link";
import { useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useRef, useState } from "react";
import { createUserWithEmailAndPassword, GoogleAuthProvider, signInWithPopup, updateProfile } from "firebase/auth";
import { addressLines, type CustomerProfile } from "@threadloop/shared";
import { auth } from "@/lib/firebase/client";
import { useAuth } from "@/contexts/AuthContext";
import { Field, Spinner } from "@/components/ui";
import { GoogleIcon } from "@/components/brand/GoogleIcon";
import { AddressFields, BusinessFields, ContactFields, EMPTY_DETAILS, toProfile, validate, type Details, type Errors } from "@/components/account/ProfileFields";
import { api, ApiError } from "@/lib/utils/api";
import { authError } from "@/lib/utils/authError";
import { safeNext } from "@/lib/utils/safeNext";
import { SIGNUP_EMAIL_KEY } from "@/lib/utils/signup";

const STEPS = ["Your details", "Address", "Business"];

function Progress({ step }: { step: number }) {
  return (
    <ol className="grid grid-cols-3 gap-2" aria-label={`Step ${step} of 3`}>
      {STEPS.map((label, i) => (
        <li key={label} className="grid gap-1.5" aria-current={step === i + 1 ? "step" : undefined}>
          <span className={`h-1.5 rounded-full transition-colors ${step > i ? "bg-green-700" : "bg-line"}`} />
          <span className={`text-xs ${step === i + 1 ? "font-semibold text-ink" : "text-muted"}`}>
            {i + 1}. {label}
          </span>
        </li>
      ))}
    </ol>
  );
}

function Register() {
  const { user, isAdmin, loading, profile, profileError, setProfile, signOut } = useAuth();
  const router = useRouter();
  const next = safeNext(useSearchParams().get("next"));
  const [step, setStep] = useState(1);
  const [d, setD] = useState<Details>(EMPTY_DETAILS);
  const [pw, setPw] = useState("");
  const [errors, setErrors] = useState<Errors & { password?: string }>({});
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState("");
  const [taken, setTaken] = useState(false);
  const [sentHere, setSentHere] = useState(false);
  const [done, setDone] = useState<CustomerProfile | null>(null);
  const finishing = useRef(false);
  const signedIn = !!user && !isAdmin;

  const change = (patch: Partial<Details>) => {
    setD((x) => ({ ...x, ...patch }));
    setErrors((x) => ({ ...x, ...Object.fromEntries(Object.keys(patch).map((k) => [k, undefined])) }));
    if ("email" in patch) setTaken(false);
  };

  // Someone who tried to sign in without an account arrives with their email already filled.
  useEffect(() => {
    const email = sessionStorage.getItem(SIGNUP_EMAIL_KEY);
    if (!email) return;
    sessionStorage.removeItem(SIGNUP_EMAIL_KEY);
    setSentHere(true);
    setD((x) => ({ ...x, email }));
  }, []);

  useEffect(() => {
    if (signedIn) setD((x) => ({ ...x, email: user.email || x.email, name: x.name || user.displayName || "" }));
  }, [signedIn, user]);

  // Already registered (or the admin): nothing to do here.
  useEffect(() => {
    if (loading || finishing.current) return;
    if (isAdmin) router.replace("/admin/dashboard");
    else if (user && profile) router.replace(next || "/");
  }, [loading, isAdmin, user, profile, next, router]);

  useEffect(() => {
    if (!done) return;
    const t = setTimeout(() => router.replace(next || "/"), 6000);
    return () => clearTimeout(t);
  }, [done, next, router]);

  // Braces matter: some browsers make scrollTo return a promise, which an effect must not return.
  useEffect(() => {
    window.scrollTo({ top: 0 });
  }, [step, done]);

  async function submit(e: React.FormEvent) {
    e.preventDefault();
    setErr("");
    if (step === 1) {
      const problems: typeof errors = validate("contact", d);
      if (!signedIn && pw.length < 8) problems.password = "Use at least 8 characters.";
      setErrors(problems);
      if (Object.keys(problems).length) return;
      if (!signedIn) {
        setBusy(true);
        try {
          const { exists } = await api<{ exists: boolean }>("/api/auth/lookup", { body: { email: d.email.trim() } });
          if (exists) return setTaken(true);
        } catch (e2) {
          return setErr((e2 as Error).message);
        } finally {
          setBusy(false);
        }
      }
      return setStep(2);
    }
    if (step === 2) {
      const problems = validate("address", d);
      setErrors(problems);
      if (!Object.keys(problems).length) setStep(3);
      return;
    }
    const problems = validate("business", d);
    setErrors(problems);
    if (!Object.keys(problems).length) finish(d);
  }

  /** Creates the sign-in (if they don't have one yet) and saves their details. */
  async function finish(values: Details) {
    finishing.current = true;
    setBusy(true);
    setErr("");
    try {
      if (!auth.currentUser) {
        const c = await createUserWithEmailAndPassword(auth, values.email.trim(), pw);
        await updateProfile(c.user, { displayName: values.name.trim() });
      }
      const r = await api<{ profile: CustomerProfile }>("/api/customers/me", { method: "PUT", body: toProfile(values) });
      setProfile(r.profile);
      setDone(r.profile);
    } catch (e) {
      finishing.current = false;
      const code = (e as { code?: string }).code;
      if (code === "auth/email-already-in-use") {
        setStep(1);
        setTaken(true);
      } else if (e instanceof ApiError && Object.keys(e.fields).length) {
        const fields = Object.fromEntries(Object.entries(e.fields).map(([k, v]) => [k.split(".").pop()!, v]));
        setErrors(fields);
        setStep(fields.name || fields.phone || fields.email ? 1 : fields.company || fields.gstin ? 3 : 2);
        setErr(e.message);
      } else setErr(code ? authError(code) : (e as Error).message);
    } finally {
      setBusy(false);
    }
  }

  if (done)
    return (
      <div className="panel-float anim-rise grid w-full max-w-md justify-items-center gap-4 p-6 text-center sm:p-8" role="status" data-weave="done">
        <span className="grid h-16 w-16 place-items-center rounded-full bg-green-700 text-white">
          <svg width="32" height="32" viewBox="0 0 24 24" aria-hidden="true">
            <path d="M5 12.5 9.5 17 19 7.5" fill="none" stroke="currentColor" strokeWidth="2.6" strokeLinecap="round" strokeLinejoin="round" />
          </svg>
        </span>
        <h1 className="font-display text-[28px] leading-none">You're registered!</h1>
        <p className="text-sm text-muted">Welcome to ThreadLoop, {done.name.split(" ")[0]}. These details will appear on your receipts.</p>
        <dl className="grid w-full gap-2 rounded-md bg-paper p-4 text-left text-sm">
          <div>
            <dt className="text-xs text-muted">Contact</dt>
            <dd className="m-0 break-words">
              {done.name} · {done.phone}
              <br />
              {done.email}
            </dd>
          </div>
          <div>
            <dt className="text-xs text-muted">Address</dt>
            <dd className="m-0">{addressLines(done.address).join(", ")}</dd>
          </div>
          {done.business && (
            <div>
              <dt className="text-xs text-muted">Business</dt>
              <dd className="m-0">{[done.business.company, done.business.gstin && `GSTIN ${done.business.gstin}`].filter(Boolean).join(" · ")}</dd>
            </div>
          )}
        </dl>
        <button className="btn btn-primary btn-field" onClick={() => router.replace(next || "/")}>
          {next ? "Continue" : "Go to home"}
        </button>
        <span className="help">{next ? "Taking you back in a few seconds." : "Taking you home in a few seconds."}</span>
      </div>
    );

  if (!finishing.current && (loading || (signedIn && profile === undefined && !profileError)))
    return <div className="panel-float skeleton h-96 w-full max-w-md" aria-busy="true" aria-label="Loading" />;

  const qs = next ? `?next=${encodeURIComponent(next)}` : "";
  const fields = { values: d, onChange: change, errors };

  return (
    <div className="panel-float anim-rise grid w-full max-w-md gap-5 p-5 sm:p-8" data-weave-step={step}>
      <div>
        <h1 className="font-display text-[28px] leading-none sm:text-3xl">Create your account</h1>
        <p className="mt-2 text-sm text-muted">
          {step === 3 ? "Buying for a business? Add it now, or skip." : step === 2 ? "Where should your orders go?" : "Three short steps."}
        </p>
      </div>
      <Progress step={step} />
      {step === 1 && (sentHere || signedIn) && (
        <p className="banner banner-attention" role="status">
          {signedIn ? "You're not registered yet. Add your details to finish setting up your account." : "That email isn't registered yet, so let's create your account."}
        </p>
      )}
      {step === 1 && !signedIn && (
        <>
          <button
            type="button"
            className="btn btn-secondary w-full"
            disabled={busy}
            onClick={() => signInWithPopup(auth, new GoogleAuthProvider()).catch((e) => setErr(authError(e.code)))}
          >
            <GoogleIcon />
            Continue with Google
          </button>
          <div className="flex items-center gap-3 text-xs text-muted">
            <span className="h-px flex-1 bg-line" />
            or with email
            <span className="h-px flex-1 bg-line" />
          </div>
        </>
      )}

      <form className="grid gap-4" onSubmit={submit} noValidate>
        {step === 1 && (
          <>
            <ContactFields {...fields} emailLocked={signedIn} />
            {!signedIn && (
              <Field id="password" label="Create a password" required error={errors.password} help="At least 8 characters.">
                <input
                  id="password"
                  className="input"
                  type="password"
                  autoComplete="new-password"
                  value={pw}
                  aria-invalid={!!errors.password}
                  onChange={(e) => {
                    setPw(e.target.value);
                    setErrors((x) => ({ ...x, password: undefined }));
                  }}
                />
              </Field>
            )}
          </>
        )}
        {step === 2 && <AddressFields {...fields} />}
        {step === 3 && <BusinessFields {...fields} />}

        {taken && step === 1 && (
          <p className="banner banner-problem" role="alert">
            <span>
              This email is already registered.{" "}
              <Link href={`/login${qs}`} className="font-semibold underline">
                Sign in instead
              </Link>
            </span>
          </p>
        )}
        {err && (
          <p className="banner banner-problem" role="alert">
            {err}
          </p>
        )}

        <div className="flex gap-2">
          {step > 1 && (
            <button type="button" className="btn btn-secondary h-14" disabled={busy} onClick={() => setStep(step - 1)}>
              Back
            </button>
          )}
          <button className="btn btn-primary btn-field flex-1" disabled={busy}>
            {busy && <Spinner />}
            {step === 3 ? (busy ? "Registering…" : "Finish registration") : "Continue"}
          </button>
        </div>
        {step === 3 && (
          <button
            type="button"
            className="btn btn-quiet"
            disabled={busy}
            onClick={() => {
              setErrors({});
              finish({ ...d, company: "", gstin: "" });
            }}
          >
            Skip, I'm not a business
          </button>
        )}
      </form>

      {signedIn ? (
        <p className="text-sm text-muted">
          Signed in as {user.email}.{" "}
          <button type="button" className="font-semibold text-green-700" onClick={() => signOut()}>
            Use a different account
          </button>
        </p>
      ) : (
        <p className="text-sm text-muted">
          Already have an account?{" "}
          <Link href={`/login${qs}`} className="font-semibold">
            Sign in
          </Link>
        </p>
      )}
    </div>
  );
}

export default function Page() {
  return (
    <Suspense>
      <Register />
    </Suspense>
  );
}
