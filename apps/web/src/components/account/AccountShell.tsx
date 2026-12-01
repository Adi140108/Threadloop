"use client";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useEffect, type ReactNode } from "react";
import { useAuth } from "@/contexts/AuthContext";

export const ACCOUNT_LINKS = [
  { href: "/account", label: "My profile" },
  { href: "/orders", label: "My orders" },
  { href: "/settings", label: "Settings" },
];

/** Shared frame for the customer's own pages: title, the three tabs, and the sign-in / signup gate. */
export function AccountShell({ title, children }: { title: string; children: ReactNode }) {
  const { user, isAdmin, loading, profile } = useAuth();
  const path = usePathname();
  const router = useRouter();

  useEffect(() => {
    if (loading) return;
    if (!user) router.replace(`/login?next=${path}`);
    else if (!isAdmin && profile === null) router.replace(`/register?next=${path}`);
  }, [loading, user, isAdmin, profile, path, router]);

  return (
    <div className="wrap max-w-3xl py-6 sm:py-10">
      <h1 className="font-display text-[clamp(28px,3.6vw,44px)] leading-none">{title}</h1>
      <nav className="mt-5 grid grid-cols-3 gap-1 rounded-md bg-paper p-1" aria-label="My account">
        {ACCOUNT_LINKS.map((l) => (
          <Link
            key={l.href}
            href={l.href}
            aria-current={path === l.href ? "page" : undefined}
            className={`grid h-10 place-items-center rounded-sm text-sm font-semibold ${path === l.href ? "bg-white text-green-700 shadow-[0_0_0_1px_var(--color-line)]" : "text-muted"}`}
          >
            {l.label}
          </Link>
        ))}
      </nav>
      <div className="mt-6">
        {loading || !user ? (
          <div className="skeleton h-64" />
        ) : isAdmin && path !== "/orders" ? (
          <p className="banner banner-info text-sm">
            <span>
              You're signed in as the shop admin. Admin settings are in the <Link href="/admin/settings">admin panel</Link>.
            </span>
          </p>
        ) : (
          children
        )}
      </div>
    </div>
  );
}
