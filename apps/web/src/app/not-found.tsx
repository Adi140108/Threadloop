import Link from "next/link";
import { Logo } from "@/components/brand/Logo";

export default function NotFound() {
  return (
    <div className="band-forest grid min-h-screen content-center justify-items-center gap-4 p-6 text-center">
      <Logo height={34} />
      <h1 className="font-display text-4xl leading-none">Page not found</h1>
      <p className="text-mist">The page you're looking for doesn't exist.</p>
      <div className="flex gap-2">
        <Link href="/shop" className="btn btn-primary">
          Go to the shop
        </Link>
        <Link href="/" className="btn btn-secondary">
          Home
        </Link>
      </div>
    </div>
  );
}
