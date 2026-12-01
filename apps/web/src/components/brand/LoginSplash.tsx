"use client";
import { usePathname } from "next/navigation";
import { createContext, useCallback, useContext, useEffect, useRef, useState, type ReactNode } from "react";

const LAYERS = ["/brand/logo-thread.png", "/brand/logo-loop.png"];
const LENGTH = 2800;

const Ctx = createContext<() => void>(() => {});
/** Plays the intro animation over whatever page loads next (used after signing in). */
export const useSplash = () => useContext(Ctx);

/** Fetch the two logo halves early, so the animation never starts blank. */
export function preloadSplash() {
  LAYERS.forEach((src) => {
    new Image().src = src;
  });
}

/**
 * "Thread" and "loop" arrive from opposite sides and join, a thread ties a loop under them, and the
 * tagline settles in. It opens the landing page when the site is loaded (not each time you click
 * back to it), and plays after signing in. Tap or press a key to skip; shown still for people who
 * prefer less motion.
 */
export function SplashProvider({ children }: { children: ReactNode }) {
  const path = usePathname();
  // Starting on the landing page, the overlay is already in the server's HTML, so the page never shows first.
  const [on, setOn] = useState(path === "/");
  const intro = useRef(path === "/");
  const play = useCallback(() => setOn(true), []);

  useEffect(() => {
    if (!on) return;
    const still = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const stop = () => setOn(false);
    // The animation began when the page first painted, so only wait for what's left of it.
    const left = intro.current ? Math.max(300, LENGTH - performance.now()) : LENGTH;
    intro.current = false;
    const t = setTimeout(stop, still ? 1000 : left);
    window.addEventListener("keydown", stop);
    return () => {
      clearTimeout(t);
      window.removeEventListener("keydown", stop);
    };
  }, [on]);

  return (
    <Ctx.Provider value={play}>
      {children}
      {on && (
        <div className="splash band-forest" role="status" aria-label="ThreadLoop. Closed loop textile network" onClick={() => setOn(false)}>
          <div className="splash-mark" aria-hidden="true">
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={LAYERS[0]} alt="" className="splash-thread" />
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src={LAYERS[1]} alt="" className="splash-loop" />
          </div>
          <svg className="splash-line" viewBox="0 0 520 30" aria-hidden="true">
            <path pathLength="1" d="M6 24 H228 C270 24 290 4 262 4 C234 4 254 24 296 24 H514" />
          </svg>
          <p className="splash-tag" aria-hidden="true">
            Closed Loop Textile Network
          </p>
        </div>
      )}
    </Ctx.Provider>
  );
}
