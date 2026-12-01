"use client";
import { useEffect, useState } from "react";
import { rupees } from "@/lib/utils/format";

/**
 * Two-handle price range (in rupees). The ends are the cheapest and dearest price among the
 * products that match every other filter, so the slider always covers exactly what's on offer.
 */
export function PriceSlider({
  min,
  max,
  from,
  to,
  onCommit,
}: {
  min: number;
  max: number;
  from: number;
  to: number;
  onCommit: (from: number, to: number) => void;
}) {
  const [v, setV] = useState<[number, number]>([from, to]);
  useEffect(() => setV([from, to]), [from, to]);

  if (max <= min)
    return (
      <p className="text-sm text-muted">
        Everything shown is <span className="figure text-ink">{rupees(min * 100)}</span>.
      </p>
    );

  const pct = (x: number) => ((x - min) / (max - min)) * 100;
  const commit = () => (v[0] !== from || v[1] !== to) && onCommit(v[0], v[1]);
  const events = { onPointerUp: commit, onKeyUp: commit, onTouchEnd: commit, onBlur: commit };

  return (
    <div className="grid gap-2">
      <div className="figure flex justify-between text-sm">
        <span>{rupees(v[0] * 100)}</span>
        <span>{rupees(v[1] * 100)}</span>
      </div>
      <div className="dual-range">
        <span className="dual-track" />
        <span className="dual-fill" style={{ left: `${pct(v[0])}%`, right: `${100 - pct(v[1])}%` }} />
        <input
          type="range"
          min={min}
          max={max}
          step={1}
          value={v[0]}
          aria-label="Lowest price in rupees"
          aria-valuetext={rupees(v[0] * 100)}
          style={{ zIndex: v[0] > min + (max - min) * 0.9 ? 4 : 3 }}
          onChange={(e) => setV([Math.min(Number(e.target.value), v[1]), v[1]])}
          {...events}
        />
        <input
          type="range"
          min={min}
          max={max}
          step={1}
          value={v[1]}
          aria-label="Highest price in rupees"
          aria-valuetext={rupees(v[1] * 100)}
          style={{ zIndex: 3 }}
          onChange={(e) => setV([v[0], Math.max(Number(e.target.value), v[0])])}
          {...events}
        />
      </div>
      <div className="figure flex justify-between text-[11px] text-muted">
        <span>Lowest {rupees(min * 100)}</span>
        <span>Highest {rupees(max * 100)}</span>
      </div>
    </div>
  );
}
