/** Only same-site paths are allowed as a "return to" target (blocks open redirects). */
export function safeNext(next: string | null): string {
  return next && next.startsWith("/") && !next.startsWith("//") && !next.startsWith("/\\") ? next : "";
}
