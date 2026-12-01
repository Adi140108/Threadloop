import path from "node:path";
import type { NextConfig } from "next";

const nextConfig: NextConfig = {
  // The shared package is plain TypeScript in the monorepo, so Next compiles it.
  transpilePackages: ["@threadloop/shared"],
  // Monorepo root, so Turbopack can resolve the workspace package.
  turbopack: { root: path.join(__dirname, "../..") },
  serverExternalPackages: ["firebase-admin"],
  // A self-contained server folder (.next/standalone) that scripts/build-hosting.mjs packages for Firebase.
  // (Vercel builds its own way, so this is skipped there.)
  ...(process.env.VERCEL ? {} : { output: "standalone" as const }),
  outputFileTracingRoot: path.join(__dirname, "../.."),
  // Files the receipt PDF reads at runtime, so they're included when deployed.
  outputFileTracingIncludes: { "/api/orders/*/receipt": ["./assets/fonts/*", "./public/brand/logo.png"] },
  poweredByHeader: false,
  // The shop only sells: the repo's placeholder pages for the earlier waste-collection roles
  // (left untouched) send visitors to the shop instead of showing a blank page.
  async redirects() {
    const toShop = ["/manufacturer/:path*", "/recycler/:path*", "/ngo/:path*", "/collector/:path*", "/q/:path*", "/trace/:path*", "/verify-otp"];
    const toAdmin = ["collectors", "dispatch", "impact", "manufacturers", "ngos", "pooling", "pricing", "processing-audits", "product-approvals", "recyclers", "users"];
    return [
      ...toShop.map((source) => ({ source, destination: "/shop", permanent: false })),
      ...toAdmin.map((p) => ({ source: `/admin/${p}`, destination: "/admin/dashboard", permanent: false })),
    ];
  },
  async headers() {
    return [
      {
        source: "/:path*",
        headers: [
          { key: "X-Content-Type-Options", value: "nosniff" },
          { key: "Referrer-Policy", value: "strict-origin-when-cross-origin" },
          { key: "X-Frame-Options", value: "SAMEORIGIN" },
          { key: "Permissions-Policy", value: "microphone=(), geolocation=()" },
        ],
      },
    ];
  },
};

export default nextConfig;
