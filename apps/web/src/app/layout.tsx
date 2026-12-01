import type { Metadata, Viewport } from "next";
import type { ReactNode } from "react";
import { Archivo, Geist, Geist_Mono } from "next/font/google";
import "@/styles/globals.css";
import { AuthProvider } from "@/contexts/AuthContext";
import { CartProvider } from "@/contexts/CartContext";
import { ToastProvider } from "@/contexts/ToastContext";
import { ConfirmProvider } from "@/contexts/ConfirmContext";
import { SplashProvider } from "@/components/brand/LoginSplash";

const archivo = Archivo({ subsets: ["latin"], axes: ["wdth"], variable: "--font-archivo", display: "swap" });
const geist = Geist({ subsets: ["latin"], variable: "--font-geist", display: "swap" });
const geistMono = Geist_Mono({ subsets: ["latin"], variable: "--font-geist-mono", display: "swap" });

export const metadata: Metadata = {
  title: { default: "ThreadLoop · Products made from textile waste", template: "%s · ThreadLoop" },
  description: "Recycled products and yarn made from textile waste. Buy at retail or order in bulk at wholesale prices.",
  icons: { icon: "/brand/favicon.png", apple: "/brand/favicon.png" },
};
export const viewport: Viewport = { themeColor: "#0B3D2A", width: "device-width", initialScale: 1 };

export default function RootLayout({ children }: { children: ReactNode }) {
  return (
    <html lang="en-IN" className={`${archivo.variable} ${geist.variable} ${geistMono.variable}`}>
      <body>
        <AuthProvider>
          <CartProvider>
            <ToastProvider>
              <ConfirmProvider>
                <SplashProvider>{children}</SplashProvider>
              </ConfirmProvider>
            </ToastProvider>
          </CartProvider>
        </AuthProvider>
      </body>
    </html>
  );
}
