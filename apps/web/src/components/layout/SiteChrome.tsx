"use client";
import Link from "next/link";
import { usePathname, useRouter, useSearchParams } from "next/navigation";
import { Suspense, useEffect, useRef, useState } from "react";
import { Logo } from "@/components/brand/Logo";
import { useAuth } from "@/contexts/AuthContext";
import { useCart } from "@/contexts/CartContext";
import { ACCOUNT_LINKS } from "@/components/account/AccountShell";
import { Icon } from "./icons";

const LINKS = [
  { href: "/shop?price=wholesale", label: "Wholesale", price: "wholesale" },
  { href: "/shop?price=retail", label: "Retail", price: "retail" },
];

/** The two links beside the logo; the one you're browsing is highlighted. */
function PriceLinks({ active }: { active?: string | null }) {
  return (
    <nav className="flex items-center gap-1" aria-label="Price type">
      {LINKS.map((l) => (
        <Link
          key={l.href}
          href={l.href}
          aria-current={active === l.price ? "page" : undefined}
          className={`rounded-full px-3 py-1.5 text-sm font-semibold ${active === l.price ? "bg-mint-300 text-forest-900" : "text-mist hover:bg-white/10 hover:text-white"}`}
        >
          {l.label}
        </Link>
      ))}
    </nav>
  );
}
function ActivePriceLinks() {
  const path = usePathname();
  const price = useSearchParams().get("price");
  return <PriceLinks active={path === "/shop" ? price : null} />;
}

/** Public header on a dark band (the logo is white and lime). `overHero` blends it into the home hero. */
export function SiteHeader({ overHero = false }: { overHero?: boolean }) {
  const { user, isAdmin, profile, signOut } = useAuth();
  const { count } = useCart();
  const path = usePathname();
  const router = useRouter();
  const [q, setQ] = useState("");
  const [menu, setMenu] = useState<"" | "account" | "mobile">("");
  const ref = useRef<HTMLElement>(null);

  useEffect(() => setMenu(""), [path]);
  useEffect(() => {
    if (!menu) return;
    const close = (e: Event) => {
      if (e instanceof KeyboardEvent ? e.key === "Escape" : !ref.current?.contains(e.target as Node)) setMenu("");
    };
    document.addEventListener("mousedown", close);
    document.addEventListener("keydown", close);
    return () => {
      document.removeEventListener("mousedown", close);
      document.removeEventListener("keydown", close);
    };
  }, [menu]);

  // What a signed-in person can open from the account and phone menus.
  const mine = isAdmin
    ? [{ href: "/admin/dashboard", label: "Admin panel" }, { href: "/admin/products/new", label: "Add a product" }]
    : profile === null
      ? [{ href: "/register", label: "Finish registration" }, ...ACCOUNT_LINKS.slice(1, 2)]
      : ACCOUNT_LINKS;
  const out = () => {
    setMenu("");
    signOut().then(() => router.push("/"));
  };

  const search = (e: React.FormEvent) => {
    e.preventDefault();
    setMenu("");
    router.push(`/shop${q.trim() ? `?q=${encodeURIComponent(q.trim())}` : ""}`);
  };
  const searchBox = (onDark: boolean) => (
    <label className="relative block">
      <span className="sr-only">Search products</span>
      <Icon name="search" size={16} className={`absolute left-3 top-1/2 -translate-y-1/2 ${onDark ? "text-mist" : "text-muted"}`} />
      <input
        value={q}
        onChange={(e) => setQ(e.target.value)}
        placeholder="Search products…"
        className={`h-9 w-full rounded-full pl-9 pr-3 text-sm outline-none ${onDark ? "bg-white/10 text-white placeholder:text-mist" : "bg-paper text-ink placeholder:text-subtle focus:shadow-[inset_0_0_0_2px_var(--color-green-700)]"}`}
      />
    </label>
  );

  return (
    <header ref={ref} className={overHero ? "relative z-20 text-white" : "band-forest sticky top-0 z-30 border-b border-white/10"}>
      <div className="wrap flex h-16 items-center gap-2 sm:gap-4">
        <Link href="/" aria-label="ThreadLoop home" className="shrink-0">
          <Logo height={24} className="max-sm:!h-[19px] max-sm:!w-auto" />
        </Link>
        <div className="hidden sm:block">
          <Suspense fallback={<PriceLinks />}>
            <ActivePriceLinks />
          </Suspense>
        </div>
        <form className="ml-auto hidden max-w-xs flex-1 lg:block" onSubmit={search}>
          {searchBox(true)}
        </form>
        <div className="ml-auto flex items-center gap-0.5 sm:gap-1 lg:ml-0">
          {isAdmin ? (
            <Link href="/admin/dashboard" className="btn btn-secondary btn-sm hidden md:inline-flex">
              Admin panel
            </Link>
          ) : (
            <Link href="/admin-login" className="hidden h-10 items-center rounded-sm px-2.5 text-sm font-medium text-mist hover:bg-white/5 hover:text-white md:flex">
              Admin
            </Link>
          )}
          <Link href="/cart" className="relative flex h-10 items-center gap-1.5 rounded-sm px-2 text-sm font-medium text-white hover:bg-white/10" aria-label={`Cart, ${count} product${count === 1 ? "" : "s"}`}>
            <Icon name="cart" />
            <span className="hidden md:inline">Cart</span>
            {count > 0 && <span className="figure grid h-[18px] min-w-[18px] place-items-center rounded-full bg-mint-300 px-1 text-[11px] text-forest-900">{count}</span>}
          </Link>
          {user ? (
            <div className="relative">
              <button onClick={() => setMenu(menu === "account" ? "" : "account")} className="flex h-10 items-center gap-1.5 rounded-sm px-2 text-sm font-medium text-white hover:bg-white/10" aria-expanded={menu === "account"} aria-label="Account">
                <Icon name="user" />
                <span className="hidden md:inline">Account</span>
              </button>
              {menu === "account" && (
                <div className="anim-rise absolute right-0 top-12 z-40 grid w-56 gap-0.5 rounded-md bg-white p-1.5 text-sm text-ink shadow-[0_12px_32px_rgb(15_26_20/.14),0_0_0_1px_var(--color-line)]">
                  <span className="grid px-3 py-1.5">
                    <b className="truncate font-semibold">{isAdmin ? "ThreadLoop admin" : profile?.name || user.displayName || "My account"}</b>
                    {!isAdmin && <span className="truncate text-xs text-muted">{profile?.email || user.email}</span>}
                  </span>
                  {mine.map((l) => (
                    <Link key={l.href} className="rounded-sm px-3 py-2.5 text-ink hover:bg-paper" href={l.href} onClick={() => setMenu("")}>
                      {l.label}
                    </Link>
                  ))}
                  <button className="rounded-sm px-3 py-2.5 text-left hover:bg-paper" onClick={out}>
                    Sign out
                  </button>
                </div>
              )}
            </div>
          ) : (
            <Link href={`/login?next=${encodeURIComponent(path || "/")}`} className="btn btn-primary btn-sm">
              Sign in
            </Link>
          )}
          <button className="grid h-10 w-9 shrink-0 place-items-center rounded-sm text-white hover:bg-white/10 md:hidden" onClick={() => setMenu(menu === "mobile" ? "" : "mobile")} aria-label="Menu" aria-expanded={menu === "mobile"}>
            <Icon name="menu" />
          </button>
        </div>
      </div>
      {/* Phones: the two price links get their own row under the logo. */}
      <div className="wrap -mt-1 pb-2 sm:hidden">
        <Suspense fallback={<PriceLinks />}>
          <ActivePriceLinks />
        </Suspense>
      </div>
      {menu === "mobile" && (
        <div className="anim-rise absolute inset-x-0 top-full z-40 grid gap-1 border-b border-line bg-white p-4 text-ink shadow-[0_12px_32px_rgb(15_26_20/.14)] md:hidden">
          <form onSubmit={search} className="mb-2">
            {searchBox(false)}
          </form>
          {[...LINKS, { href: "/shop", label: "All products" }, ...(user ? mine : [{ href: "/login", label: "Sign in" }, { href: "/register", label: "Create account" }]), ...(isAdmin ? [] : [{ href: "/admin-login", label: "Admin sign in" }])].map((l) => (
            <Link key={l.href} href={l.href} className="rounded-sm px-3 py-3 font-medium text-ink hover:bg-paper" onClick={() => setMenu("")}>
              {l.label}
            </Link>
          ))}
          {user && (
            <button className="rounded-sm px-3 py-3 text-left font-medium text-ink hover:bg-paper" onClick={out}>
              Sign out
            </button>
          )}
        </div>
      )}
    </header>
  );
}

export function SiteFooter() {
  const { user } = useAuth();
  const cols: [string, [string, string][]][] = [
    ["Shop", [["Wholesale", "/shop?price=wholesale"], ["Retail", "/shop?price=retail"]]],
    ["Account", [...(user ? [] : ([["Sign in", "/login"]] as [string, string][])), ["My profile", "/account"], ["My orders", "/orders"], ["Settings", "/settings"], ["Cart", "/cart"]]],
    ["ThreadLoop", [["Admin sign in", "/admin-login"]]],
  ];
  return (
    <footer className="band-forest">
      <div className="wrap grid gap-8 py-14 md:grid-cols-[1.4fr_1fr_1fr_1fr]">
        <div className="grid content-start gap-4">
          <Logo height={28} />
          <p className="max-w-[36ch] text-sm text-mist">Products made from textile waste. Retail and wholesale.</p>
        </div>
        {cols.map(([title, links]) => (
          <div key={title} className="grid content-start gap-2 text-sm">
            <b className="font-semibold text-white">{title}</b>
            {links.map(([label, href]) => (
              <Link key={href + label} href={href} className="text-mist hover:text-white">
                {label}
              </Link>
            ))}
          </div>
        ))}
      </div>
      <div className="wrap border-t border-white/10 py-5 text-[13px] text-mist">© 2026 ThreadLoop. All rights reserved.</div>
    </footer>
  );
}
