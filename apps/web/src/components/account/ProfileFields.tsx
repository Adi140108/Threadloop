"use client";
import { useEffect, useRef, useState } from "react";
import { BusinessSchema, ContactSchema, PlaceSchema, type CustomerProfile } from "@threadloop/shared";
import { api } from "@/lib/utils/api";
import { Field, Spinner } from "@/components/ui";

/** One flat object for every field, so signup, checkout and the profile page share the inputs. */
export interface Details {
  name: string;
  phone: string;
  email: string;
  line1: string;
  area: string;
  pincode: string;
  city: string;
  state: string;
  company: string;
  gstin: string;
}
export const EMPTY_DETAILS: Details = { name: "", phone: "", email: "", line1: "", area: "", pincode: "", city: "", state: "", company: "", gstin: "" };

export const fromProfile = (p: CustomerProfile): Details => ({
  name: p.name,
  phone: p.phone,
  email: p.email,
  ...p.address,
  company: p.business?.company || "",
  gstin: p.business?.gstin || "",
});
export const toProfile = (d: Details) => ({
  name: d.name,
  phone: d.phone,
  email: d.email,
  address: { line1: d.line1, area: d.area, pincode: d.pincode, city: d.city, state: d.state },
  business: d.company.trim() || d.gstin.trim() ? { company: d.company, gstin: d.gstin } : null,
});

export type Errors = Partial<Record<keyof Details, string>>;
const STEP_SCHEMA = { contact: ContactSchema, address: PlaceSchema, business: BusinessSchema };
export type Section = keyof typeof STEP_SCHEMA;

/** Checks one section with the same rules the server uses. */
export function validate(section: Section, d: Details): Errors {
  const r = STEP_SCHEMA[section].safeParse(d);
  return r.success ? {} : Object.fromEntries(r.error.issues.map((i) => [String(i.path[0]), i.message]));
}

type Props = { values: Details; onChange: (patch: Partial<Details>) => void; errors: Errors; idPrefix?: string };

function Input({ k, label, values, onChange, errors, idPrefix = "", required = true, help, ...rest }: Props & { k: keyof Details; label: string; required?: boolean; help?: string } & Omit<React.InputHTMLAttributes<HTMLInputElement>, "onChange">) {
  const id = idPrefix + k;
  return (
    <Field id={id} label={label} required={required} error={errors[k]} help={help}>
      <input id={id} name={k} className="input" value={values[k]} aria-invalid={!!errors[k]} onChange={(e) => onChange({ [k]: e.target.value })} {...rest} />
    </Field>
  );
}

export function ContactFields(props: Props & { emailLocked?: boolean; hideEmail?: boolean }) {
  const { emailLocked, hideEmail, ...p } = props;
  return (
    <>
      <Input {...p} k="name" label="Full name" autoComplete="name" maxLength={80} />
      <Input {...p} k="phone" label="Phone number" type="tel" inputMode="tel" autoComplete="tel-national" placeholder="10-digit mobile" maxLength={16} />
      {!hideEmail && (
        <Input {...p} k="email" label="Email" type="email" inputMode="email" autoComplete="email" readOnly={emailLocked} help={emailLocked ? "From your sign-in account." : undefined} />
      )}
    </>
  );
}

/** Door, street and PIN code. City and state fill in by themselves from the PIN code. */
export function AddressFields(props: Props) {
  const { values, onChange } = props;
  const [status, setStatus] = useState<"" | "looking" | "found" | "unknown">("");
  // A PIN that already came with a city (saved profile) isn't looked up again.
  const done = useRef(values.city ? values.pincode : "");
  const change = useRef(onChange);
  change.current = onChange;

  useEffect(() => {
    const pin = values.pincode.trim();
    if (!/^[1-9]\d{5}$/.test(pin)) {
      done.current = "";
      return setStatus("");
    }
    if (done.current === pin) return;
    let live = true;
    setStatus("looking");
    api<{ city: string; state: string; source: string }>(`/api/pincode/${pin}`)
      .then((r) => {
        if (!live) return;
        done.current = pin;
        change.current({ city: r.city, state: r.state });
        setStatus(r.source === "indiapost" ? "found" : "unknown");
      })
      .catch(() => live && setStatus("unknown"));
    return () => {
      live = false;
    };
  }, [values.pincode]);

  return (
    <>
      <Input {...props} k="line1" label="Door / flat no." autoComplete="address-line1" maxLength={100} />
      <Input {...props} k="area" label="Area / street" autoComplete="address-line2" maxLength={160} />
      <Input {...props} k="pincode" label="PIN code" inputMode="numeric" autoComplete="postal-code" maxLength={6} />
      {/* Always in the page so screen readers announce it; takes no space while empty. */}
      <div aria-live="polite" className={status ? "-mt-2 text-[13px]" : "-mt-4"}>
        {status === "looking" && (
          <span className="flex items-center gap-2 text-muted">
            <Spinner /> Finding your city and state…
          </span>
        )}
        {status === "found" && (
          <span className="text-green-700">
            ✓ {values.city}, {values.state}
          </span>
        )}
        {status === "unknown" && <span className="text-attention">We couldn't look up that PIN code. Check it, then type your city and state.</span>}
      </div>
      <div className="grid grid-cols-2 gap-3">
        <Input {...props} k="city" label="City" autoComplete="address-level2" maxLength={60} />
        <Input {...props} k="state" label="State" autoComplete="address-level1" maxLength={60} />
      </div>
    </>
  );
}

export function BusinessFields(props: Props) {
  return (
    <>
      <Input {...props} k="company" label="Company name" required={false} autoComplete="organization" maxLength={120} />
      <Input {...props} k="gstin" label="GSTIN number" required={false} maxLength={15} autoCapitalize="characters" placeholder="e.g. 29ABCDE1234F1Z5" help="15 characters. Printed on your receipts." />
    </>
  );
}
