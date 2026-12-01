"use client";
import { useEffect, useRef, useState, type PointerEvent } from "react";
import { MATERIALS } from "@threadloop/shared";

export const ROWS = 12;

const WARPS = Array.from({ length: 17 }, (_, i) => 76 + i * 20.5);
/** Cloth builds from the bottom up, as on a real loom. */
const rowY = (r: number) => 298 - r * 20.5;
const NATURAL = "#CBBFA4";
/** Every fabric dye in turn, one stripe per row. */
const colour = (r: number) => MATERIALS[r % MATERIALS.length].fill;

type Push = { x: number; y: number; s: number };

/** Moves a point away from the finger or cursor, so the weave dimples where you touch it. */
function pushed(x: number, y: number, p: Push) {
  const dx = x - p.x;
  const dy = y - p.y;
  const d = Math.hypot(dx, dy) || 1;
  const a = 20 * p.s * Math.exp(-(d * d) / (2 * 36 * 36));
  return `${(x + (dx / d) * a).toFixed(1)} ${(y + (dy / d) * a).toFixed(1)}`;
}
const path = (points: [number, number][], p: Push) => points.map(([x, y], i) => `${i ? "L" : "M"}${pushed(x, y, p)}`).join("");

/** Eases the dimple towards the pointer; runs only while something is still moving. */
function usePluck() {
  const [push, setPush] = useState<Push>({ x: 240, y: 180, s: 0 });
  const target = useRef<Push>({ x: 240, y: 180, s: 0 });
  const frame = useRef(0);
  const still = useRef(false);

  useEffect(() => {
    still.current = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
    return () => cancelAnimationFrame(frame.current);
  }, []);

  const run = () => {
    if (frame.current) return;
    const step = () => {
      setPush((c) => {
        const t = target.current;
        const next = { x: c.x + (t.x - c.x) * 0.25, y: c.y + (t.y - c.y) * 0.25, s: c.s + (t.s - c.s) * 0.14 };
        const done = Math.abs(next.s - t.s) < 0.01 && Math.abs(next.x - t.x) < 0.5 && Math.abs(next.y - t.y) < 0.5;
        frame.current = done ? 0 : requestAnimationFrame(step);
        return done ? { ...t } : next;
      });
    };
    frame.current = requestAnimationFrame(step);
  };

  const move = (e: PointerEvent<SVGSVGElement>) => {
    if (still.current) return;
    const box = e.currentTarget.getBoundingClientRect();
    target.current = { x: ((e.clientX - box.left) / box.width) * 480, y: ((e.clientY - box.top) / box.height) * 350, s: 1 };
    run();
  };
  const leave = () => {
    target.current = { ...target.current, s: 0 };
    run();
  };
  return { push, move, leave };
}

/**
 * The sign-in illustration: a loom that weaves a row of cloth as you type. The shuttle crosses on
 * every keystroke, the cloth can be pushed with a finger or cursor, and it shakes if something's wrong.
 */
export function WeavingLoom({ rows, strokes, busy, snag, className }: { rows: number; strokes: number; busy: boolean; snag: boolean; className?: string }) {
  const { push, move, leave } = usePluck();
  const woven = Array.from({ length: rows }, (_, r) => r);
  const shuttleY = Math.max(52, rowY(rows));
  const right = strokes % 2 === 1;
  const shuttleDye = colour(Math.min(rows, ROWS - 1));
  const warpColour = snag ? "#E3A595" : NATURAL;

  return (
    <svg viewBox="0 0 480 350" className={className} style={{ touchAction: "pan-y" }} onPointerMove={move} onPointerDown={move} onPointerLeave={leave} onPointerUp={leave} aria-hidden="true">
      <ellipse cx="240" cy="340" rx="200" ry="7" fill="#0F1A14" opacity=".07" />
      {/* Frame */}
      {[40, 430].map((x) => (
        <rect key={x} x={x} y="18" width="10" height="320" rx="5" fill="#0E5233" />
      ))}

      <g key={snag ? "snag" : "ok"} className={snag ? "loom-snag" : undefined}>
        {/* Warp: the threads already on the loom */}
        {WARPS.map((x) => (
          <path key={x} d={path([[x, 36], ...Array.from({ length: ROWS }, (_, r): [number, number] => [x, rowY(ROWS - 1 - r)]), [x, 320]], push)} fill="none" stroke={warpColour} strokeWidth="4.5" strokeLinejoin="round" />
        ))}

        {/* Weft: one row per step of progress, over and under the warp */}
        {woven.map((r) => {
          const y = rowY(r);
          const points: [number, number][] = [[62, y], ...WARPS.map((x, i): [number, number] => [x, y + ((i + r) % 2 ? -1.8 : 1.8)]), [418, y]];
          if (r % 2) points.reverse();
          return (
            <g key={r}>
              <path className="loom-weft" pathLength="1" d={path(points, push)} fill="none" stroke={colour(r)} strokeWidth="14.5" strokeLinecap="round" strokeLinejoin="round" />
              <g className="loom-cover">
                {WARPS.map((x, i) =>
                  (i + r) % 2 ? null : <path key={x} d={path([[x, y - 8], [x, y], [x, y + 8]], push)} fill="none" stroke={warpColour} strokeWidth="4.5" strokeLinecap="round" />,
                )}
              </g>
            </g>
          );
        })}
      </g>

      {/* Beams with a peg for each warp thread */}
      {[22, 318].map((y) => (
        <g key={y}>
          <rect x="28" y={y} width="424" height="20" rx="10" fill="#0B3D2A" />
          {WARPS.map((x) => (
            <circle key={x} cx={x} cy={y + 10} r="2.4" fill="#9BE3B8" />
          ))}
        </g>
      ))}

      {/* Shuttle */}
      <g className="loom-lift" style={{ transform: `translateY(${shuttleY}px)` }}>
        <g className={busy ? "loom-shuttle loom-shuttle-busy" : "loom-shuttle"} style={{ transform: `translateX(${right ? 388 : 92}px)` }}>
          <path d="M-44 0 Q-24 -13 0 -13 Q24 -13 44 0 Q24 13 0 13 Q-24 13 -44 0 Z" fill="#B98552" />
          <path d="M-44 0 Q-24 -13 0 -13 Q24 -13 44 0" fill="none" stroke="#fff" strokeOpacity=".35" strokeWidth="1.5" />
          <rect x="-19" y="-6" width="38" height="12" rx="6" fill="#6F4A2A" />
          <rect x="-15" y="-4.5" width="30" height="9" rx="4.5" fill={shuttleDye} />
        </g>
      </g>
    </svg>
  );
}
