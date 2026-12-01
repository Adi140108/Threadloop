import type { ReactNode } from "react";
import { AuthStage } from "@/components/auth/AuthStage";

export default function Layout({ children }: { children: ReactNode }) {
  return <AuthStage>{children}</AuthStage>;
}
