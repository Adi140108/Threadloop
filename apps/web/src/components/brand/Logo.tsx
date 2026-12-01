/**
 * The supplied ThreadLoop logo with its background removed (see scripts/process-logo.py).
 * The lettering is white and lime, so it must always sit on a dark surface.
 */
const RATIO = 1331 / 246;

export function Logo({ height = 26, className = "" }: { height?: number; className?: string }) {
  return (
    // eslint-disable-next-line @next/next/no-img-element
    <img src="/brand/logo.png" alt="ThreadLoop" width={Math.round(height * RATIO)} height={height} className={`block shrink-0 ${className}`} style={{ height, width: Math.round(height * RATIO) }} />
  );
}
