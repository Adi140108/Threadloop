"use client";
import Link from "next/link";
import { usePathname, useRouter } from "next/navigation";
import { useEffect, useRef, type ReactNode } from "react";
import { useToast } from "@/contexts/ToastContext";
import { Logo } from "@/components/brand/Logo";
import { useAuth } from "@/contexts/AuthContext";
import { useOrders } from "@/hooks/useShopData";
import { useServer } from "@/hooks/useServer";
import { Icon } from "./icons";

const NAV = [
  { href: "/admin/dashboard", label: "Dashboard", icon: "home", tab: true },
  { href: "/admin/products", label: "Products", icon: "tag", tab: true },
  { href: "/admin/products/new", label: "Add product", icon: "plus", tab: true },
  { href: "/admin/transactions", label: "Orders", icon: "cart", tab: true },
  { href: "/admin/categories", label: "Categories", icon: "list", tab: false },
  { href: "/admin/fabrics", label: "Fabric types", icon: "layers", tab: false },
  { href: "/admin/reports", label: "Reports", icon: "doc", tab: false },
  { href: "/admin/settings", label: "Settings", icon: "user", tab: true },
];

/** Live count of paid orders waiting to ship; announces each new one while the admin is working. */
function useNewOrders(enabled: boolean) {
  const { data: all } = useOrders(enabled ? "all" : null);
  const data = all ? all.filter((o) => o.status === "confirmed") : null;
  const key = data ? data.map((o) => o.id).join(",") : null;
  const seen = useRef<Set<string> | null>(null);
  const toast = useToast();
  const router = useRouter();
  useEffect(() => {
    if (!data) return;
    const ids = new Set(data.map((d) => d.id));
    if (seen.current) {
      const fresh = data.find((d) => !seen.current!.has(d.id));
      if (fresh) toast(`New order ${fresh.number} placed and paid`, { action: { label: "View", onClick: () => router.push("/admin/transactions") } });
    }
    seen.current = ids;
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [key, toast, router]);
  return data?.length || 0;
}

/** Admin back office: forest sidebar on desktop, bottom tabs on phones. */
export function AdminShell({ children }: { children: ReactNode }) {
  const { user, isAdmin, loading, signOut } = useAuth();
  const router = useRouter();
  const path = usePathname();
  const { data: settings, loading: settingsLoading } = useServer<{ passwordChanged: boolean }>(isAdmin ? "/api/admin/settings" : null, 60000);
  const newOrders = useNewOrders(isAdmin);

  useEffect(() => {
    if (!loading && !user) router.replace("/admin-login");
  }, [loading, user, router]);

  if (loading || !user)
    return (
      <div className="grid min-h-screen place-items-center bg-paper">
        <div className="skeleton h-10 w-40" />
      </div>
    );
  if (!isAdmin)
    return (
      <div className="grid min-h-screen place-items-center bg-paper p-6">
        <div className="card grid max-w-md gap-3 p-6">
          <h1 className="text-xl font-semibold">This area is for the shop admin</h1>
          <p className="text-sm text-muted">You're signed in with a customer account.</p>
          <button className="btn btn-primary w-fit" onClick={() => signOut().then(() => router.push("/admin-login"))}>
            Sign out and use admin sign-in
          </button>
          <Link href="/shop" className="text-sm font-medium">
            Back to the shop
          </Link>
        </div>
      </div>
    );

  const active = (href: string) =>
    href === "/admin/products" ? path === href || (path.startsWith("/admin/products/") && path !== "/admin/products/new") : path === href;
  const logout = () => signOut().then(() => router.push("/admin-login"));

  return (
    <div className="min-h-screen bg-paper lg:grid lg:grid-cols-[240px_1fr]">
      <aside className="band-forest sticky top-0 hidden h-screen flex-col gap-5 overflow-y-auto px-4 py-5 lg:flex">
        <Link href="/admin/dashboard" aria-label="Admin dashboard" className="px-2">
          <Logo height={24} />
        </Link>
        <nav className="grid gap-0.5" aria-label="Admin">
          {NAV.map((i) => (
            <Link
              key={i.href}
              href={i.href}
              aria-current={active(i.href) ? "page" : undefined}
              className={`flex items-center gap-3 rounded-sm px-2.5 py-2 text-sm font-medium ${active(i.href) ? "bg-white/10 text-white" : "text-mist hover:bg-white/5 hover:text-white"}`}
            >
              <Icon name={i.icon} size={18} />
              {i.label}
              {i.href === "/admin/transactions" && newOrders > 0 && <span className="figure ml-auto rounded-full bg-mint-300 px-1.5 text-[11px] text-forest-900">{newOrders}</span>}
            </Link>
          ))}
        </nav>
        <div className="mt-auto grid gap-1 border-t border-white/10 pt-4 text-sm">
          <Link href="/shop" className="flex items-center gap-3 rounded-sm px-2.5 py-2 text-mist hover:bg-white/5 hover:text-white">
            <Icon name="shop" size={18} />
            View shop
          </Link>
          <button onClick={logout} className="flex items-center gap-3 rounded-sm px-2.5 py-2 text-left text-mist hover:bg-white/5 hover:text-white">
            <Icon name="out" size={18} />
            Sign out
          </button>
        </div>
      </aside>

      <div className="band-forest sticky top-0 z-30 flex h-14 items-center justify-between gap-3 px-4 lg:hidden">
        <Link href="/admin/dashboard" aria-label="Admin dashboard" className="shrink-0">
          <Logo height={20} />
        </Link>
        <div className="flex min-w-0 items-center text-sm">
          {/* Swipe sideways on narrow phones; sign out stays put. */}
          <div className="flex min-w-0 items-center gap-1 overflow-x-auto whitespace-nowrap [scrollbar-width:none]">
            <Link href="/admin/categories" className="rounded-sm px-2 py-1.5 text-mist">Categories</Link>
            <Link href="/admin/fabrics" className="rounded-sm px-2 py-1.5 text-mist">Fabrics</Link>
            <Link href="/admin/reports" className="rounded-sm px-2 py-1.5 text-mist">Reports</Link>
            <Link href="/shop" className="rounded-sm px-2 py-1.5 text-mist">Shop</Link>
          </div>
          <button onClick={logout} className="shrink-0 rounded-sm p-2 text-mist" aria-label="Sign out">
            <Icon name="out" size={18} />
          </button>
        </div>
      </div>

      <main className="min-w-0 pb-24 lg:pb-10">
        {isAdmin && !settingsLoading && !settings?.passwordChanged && !path.startsWith("/admin/settings") && (
          <div className="banner banner-attention mx-4 mt-4 flex-wrap items-center justify-between lg:mx-8">
            <span>You're still using the default admin password. Change it before the shop goes live.</span>
            <Link href="/admin/settings" className="font-semibold">
              Change password
            </Link>
          </div>
        )}
        <div className="mx-auto w-full max-w-[1280px] px-4 py-6 sm:px-6 lg:px-8 lg:py-8">{children}</div>
      </main>

      <nav className="fixed inset-x-0 bottom-0 z-30 grid grid-cols-5 border-t border-line bg-white pb-[env(safe-area-inset-bottom)] lg:hidden" aria-label="Admin sections">
        {NAV.filter((n) => n.tab).map((t) => (
          <Link key={t.href} href={t.href} aria-current={active(t.href) ? "page" : undefined} className={`grid place-items-center gap-0.5 py-2 text-[11px] font-medium ${active(t.href) ? "text-green-700" : "text-muted"}`}>
            <span className="relative">
              <Icon name={t.icon} size={22} />
              {t.href === "/admin/transactions" && newOrders > 0 && <span className="figure absolute -right-2 -top-1 grid h-4 min-w-4 place-items-center rounded-full bg-green-700 px-1 text-[10px] text-white">{newOrders}</span>}
            </span>
            {t.label}
          </Link>
        ))}
      </nav>
    </div>
  );
}
