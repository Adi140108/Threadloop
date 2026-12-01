"use client";
import Link from "next/link";
import { useEffect } from "react";

export default function ErrorPage({ error, reset }: { error: Error; reset: () => void }) {
  useEffect(() => {
    console.error(error);
  }, [error]);
  return (
    <div className="grid min-h-screen content-center justify-items-center gap-4 p-6 text-center">
      <h1 className="font-display text-3xl leading-none">Something went wrong</h1>
      <p className="max-w-[44ch] text-muted">We couldn't load this page. Check your connection and try again.</p>
      <div className="flex gap-2">
        <button className="btn btn-primary" onClick={reset}>
          Try again
        </button>
        <Link href="/" className="btn btn-secondary">
          Home
        </Link>
      </div>
    </div>
  );
}
