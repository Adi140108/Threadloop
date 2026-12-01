"use client";
import { useEffect, useRef } from "react";
import { MATERIALS } from "@threadloop/shared";

/**
 * DESIGN.md §4 signature motion: five dye threads drift across the forest hero,
 * bend towards the pointer and converge into a mint knot. Paused off-screen; still under reduced motion.
 */
export function HeroThreads({ highlight = -1 }: { highlight?: number }) {
  const cv = useRef<HTMLCanvasElement>(null);
  const hi = useRef(highlight);
  hi.current = highlight;

  useEffect(() => {
    const canvas = cv.current!;
    const host = canvas.parentElement!;
    const ctx = canvas.getContext("2d")!;
    const reduce = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    const dpr = Math.min(window.devicePixelRatio || 1, 2);
    let W = 0, H = 0, my = -1, raf = 0, visible = true;
    const TH = MATERIALS.map((f, i) => ({ c: f.fill, y0: 0.38 + i * 0.11, ph: i * 1.7, sp: 0.00028 + i * 0.00005 }));
    const size = () => {
      const r = host.getBoundingClientRect();
      W = r.width;
      H = r.height;
      canvas.width = W * dpr;
      canvas.height = H * dpr;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    };
    const draw = (t: number) => {
      ctx.clearRect(0, 0, W, H);
      const wide = W > 1020;
      const kx = wide ? W * 0.66 : W * 0.5, ky = wide ? H * 0.5 : H * 0.62;
      TH.forEach((th, i) => {
        const wob = Math.sin(t * th.sp + th.ph), wob2 = Math.cos(t * th.sp * 1.3 + th.ph);
        const sy = H * th.y0;
        let c1y = sy + wob * H * 0.06;
        const c2y = ky + wob2 * H * 0.1;
        if (my >= 0) {
          const pull = Math.max(0, 1 - Math.abs(my - c1y) / (H * 0.4));
          c1y += (my - c1y) * 0.35 * pull;
        }
        const ey = H * (0.2 + i * 0.15) + wob2 * H * 0.05;
        ctx.beginPath();
        ctx.moveTo(-20, sy);
        ctx.bezierCurveTo(W * 0.22, c1y, kx - W * 0.16, c2y, kx, ky);
        ctx.bezierCurveTo(kx + W * 0.12, ky - (c2y - ky), W * 0.86, ey, W + 20, ey);
        const h = hi.current;
        ctx.strokeStyle = th.c;
        ctx.globalAlpha = h < 0 ? 0.55 : h === i ? 1 : 0.12;
        ctx.lineWidth = h === i ? 3.4 : 2;
        ctx.lineCap = "round";
        ctx.stroke();
      });
      ctx.globalAlpha = 1;
      ctx.beginPath(); ctx.arc(kx, ky, 5, 0, Math.PI * 2); ctx.fillStyle = "#9BE3B8"; ctx.fill();
      ctx.beginPath(); ctx.arc(kx, ky, 11, 0, Math.PI * 2); ctx.strokeStyle = "rgba(155,227,184,.35)"; ctx.lineWidth = 1.5; ctx.stroke();
    };
    const loop = (t: number) => {
      draw(t);
      if (visible && !reduce) raf = requestAnimationFrame(loop);
    };
    size();
    draw(0);
    const ro = new ResizeObserver(() => { size(); draw(performance.now()); });
    ro.observe(host);
    const io = new IntersectionObserver((es) => {
      visible = es[0].isIntersecting;
      cancelAnimationFrame(raf);
      if (visible && !reduce) raf = requestAnimationFrame(loop);
    });
    io.observe(host);
    const move = (e: PointerEvent) => { const r = host.getBoundingClientRect(); my = e.clientY - r.top; if (reduce) draw(0); };
    const leave = () => { my = -1; if (reduce) draw(0); };
    host.addEventListener("pointermove", move);
    host.addEventListener("pointerleave", leave);
    return () => {
      cancelAnimationFrame(raf);
      ro.disconnect();
      io.disconnect();
      host.removeEventListener("pointermove", move);
      host.removeEventListener("pointerleave", leave);
    };
  }, []);

  return <canvas ref={cv} aria-hidden="true" className="pointer-events-none absolute inset-0 z-0 h-full w-full" />;
}
