"use client";
import { useState } from "react";
import { addressLines, type CustomerProfile } from "@threadloop/shared";
import { useAuth } from "@/contexts/AuthContext";
import { useToast } from "@/contexts/ToastContext";
import { AccountShell } from "@/components/account/AccountShell";
import { AddressFields, BusinessFields, ContactFields, fromProfile, toProfile, validate, type Details, type Errors } from "@/components/account/ProfileFields";
import { Spinner } from "@/components/ui";
import { api, ApiError } from "@/lib/utils/api";

function Block({ title, children }: { title: string; children: React.ReactNode }) {
  return (
    <section className="card grid gap-1 p-4 sm:p-5">
      <h2 className="text-[13px] font-medium text-muted">{title}</h2>
      <div className="break-words text-[15px]">{children}</div>
    </section>
  );
}

function Profile() {
  const { profile, profileError, setProfile } = useAuth();
  const toast = useToast();
  const [d, setD] = useState<Details | null>(null);
  const [errors, setErrors] = useState<Errors>({});
  const [busy, setBusy] = useState(false);
  const [err, setErr] = useState("");

  if (!profile) return profileError ? <p className="banner banner-problem">Couldn't load your details. Refresh to try again.</p> : <div className="skeleton h-64" />;

  const change = (patch: Partial<Details>) => {
    setErr("");
    setD((x) => ({ ...x!, ...patch }));
    setErrors((x) => ({ ...x, ...Object.fromEntries(Object.keys(patch).map((k) => [k, undefined])) }));
  };

  async function save(e: React.FormEvent) {
    e.preventDefault();
    setErr("");
    const problems = { ...validate("contact", d!), ...validate("address", d!), ...validate("business", d!) };
    setErrors(problems);
    if (Object.keys(problems).length) return setErr("Check the highlighted fields.");
    setBusy(true);
    try {
      const r = await api<{ profile: CustomerProfile }>("/api/customers/me", { method: "PUT", body: toProfile(d!) });
      setProfile(r.profile);
      setD(null);
      toast("Your details are saved");
    } catch (e2) {
      if (e2 instanceof ApiError) setErrors(Object.fromEntries(Object.entries(e2.fields).map(([k, v]) => [k.split(".").pop()!, v])));
      setErr((e2 as Error).message);
    } finally {
      setBusy(false);
    }
  }

  if (d) {
    const fields = { values: d, onChange: change, errors };
    return (
      <form className="grid gap-5" onSubmit={save} noValidate>
        <fieldset className="card grid gap-4 p-4 sm:p-5">
          <legend className="sr-only">Contact</legend>
          <b className="font-semibold">Contact</b>
          <ContactFields {...fields} />
        </fieldset>
        <fieldset className="card grid gap-4 p-4 sm:p-5">
          <legend className="sr-only">Address</legend>
          <b className="font-semibold">Address</b>
          <AddressFields {...fields} />
        </fieldset>
        <fieldset className="card grid gap-4 p-4 sm:p-5">
          <legend className="sr-only">Business details</legend>
          <b className="font-semibold">Business details (optional)</b>
          <BusinessFields {...fields} />
        </fieldset>
        {err && (
          <p className="banner banner-problem" role="alert">
            {err}
          </p>
        )}
        <div className="grid grid-cols-2 gap-2 sm:flex">
          <button className="btn btn-primary h-12" disabled={busy}>
            {busy && <Spinner />}
            Save changes
          </button>
          <button type="button" className="btn btn-secondary h-12" disabled={busy} onClick={() => setD(null)}>
            Cancel
          </button>
        </div>
      </form>
    );
  }

  return (
    <div className="grid gap-3">
      <Block title="Contact">
        <b className="font-semibold">{profile.name}</b>
        <br />
        {profile.phone}
        <br />
        {profile.email}
      </Block>
      <Block title="Delivery address">
        {addressLines(profile.address).map((l) => (
          <div key={l}>{l}</div>
        ))}
      </Block>
      <Block title="Business details">
        {profile.business ? (
          <>
            {profile.business.company && <div>{profile.business.company}</div>}
            {profile.business.gstin && <div className="figure">GSTIN {profile.business.gstin}</div>}
          </>
        ) : (
          <span className="text-muted">None added.</span>
        )}
      </Block>
      <p className="help">These details are used at checkout and printed on new receipts. Past receipts don't change.</p>
      <button
        className="btn btn-primary h-12 sm:justify-self-start"
        onClick={() => {
          setErrors({});
          setErr("");
          setD(fromProfile(profile));
        }}
      >
        Edit details
      </button>
    </div>
  );
}

export default function Page() {
  return (
    <AccountShell title="My profile">
      <Profile />
    </AccountShell>
  );
}
