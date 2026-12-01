"use client";
import Link from "next/link";
import { useEffect, useRef, useState, type PointerEvent } from "react";
import { MATERIAL_BY_ID } from "@threadloop/shared";

type Paint = [string, string, string, string];

const STATIONS = [
  { label: "Cut pieces", title: "Cut pieces", text: "Offcuts and leftover stock, sorted by fabric.", at: [50, 15] },
  { label: "Yarn", title: "Back to yarn", text: "Sorted material is spun into yarn again.", at: [85, 50] },
  { label: "Fabric", title: "New fabric", text: "That yarn becomes cloth with a second life.", at: [50, 85] },
  { label: "Products", title: "Made to use", text: "Throws, bags and accessories you can buy.", at: [15, 50] },
];

const stitch = { fill: "none", stroke: "#fff", strokeOpacity: 0.7, strokeWidth: 1, strokeDasharray: "2.5 2.5" } as const;

/** The four drawings: what the material looks like at each point of the loop. */
function Drawing({ station, paint }: { station: number; paint: Paint }) {
  return (
    <svg viewBox="0 0 64 64" className="h-[72%] w-[72%]" aria-hidden="true">
      {station === 0 && (
        <>
          <path d="M6 36 L22 24 L36 34 L30 52 L12 50 Z" fill={paint[0]} />
          <path d="M26 14 L48 10 L52 28 L34 34 Z" fill={paint[1]} />
          <path d="M32 36 L56 30 L60 46 L44 56 L30 50 Z" fill={paint[2]} />
          <path d="M10 18 L24 10 L28 24 L16 30 Z" fill={paint[3]} />
          <path d="M11 39 L22 30 L31 36 L27 47 L15 46 Z" {...stitch} />
          <path d="M36 40 L52 35 L55 44 L43 51 L35 47 Z" {...stitch} />
        </>
      )}
      {station === 1 && (
        <>
          <ellipse cx="32" cy="56" rx="22" ry="4" fill="#0F1A14" opacity=".14" />
          <path d="M24 10 H40 L50 52 H14 Z" fill={paint[1]} />
          {[18, 24, 30, 36, 42, 48].map((y) => (
            <path key={y} d={`M${24 - (y - 10) / 4.2} ${y + 2} L${40 + (y - 10) / 4.2} ${y - 2}`} stroke="#fff" strokeOpacity=".35" strokeWidth="1.3" />
          ))}
          <path d="M28 4 H36 L38 10 H26 Z" fill="#CFC7B2" />
          <path d="M45 34 C58 36 52 50 62 52" fill="none" stroke={paint[1]} strokeWidth="1.6" strokeLinecap="round" />
        </>
      )}
      {station === 2 && (
        <>
          <path d="M22 22 H54 C58 30 50 38 56 52 H24 C20 40 26 32 22 22 Z" fill={paint[2]} />
          {[28, 34, 40, 46].map((y) => (
            <path key={y} d={`M24 ${y} H53`} stroke="#fff" strokeOpacity=".35" strokeWidth="1.4" strokeDasharray="4 2" />
          ))}
          {[30, 38, 46].map((x) => (
            <path key={x} d={`M${x} 23 V51`} stroke="#0F1A14" strokeOpacity=".16" strokeWidth="1.2" />
          ))}
          <rect x="8" y="12" width="16" height="42" rx="8" fill={paint[2]} />
          <rect x="8" y="12" width="16" height="42" rx="8" fill="#0F1A14" opacity=".16" />
          <ellipse cx="16" cy="20" rx="8" ry="7" fill="#EDE6D3" />
          <path d="M16 20 m-5 0 a5 4.5 0 1 1 5 4.5 a3 2.6 0 1 1 -2.6 -3" fill="none" stroke={paint[2]} strokeWidth="1.5" />
        </>
      )}
      {station === 3 && (
        <>
          <path d="M23 26 C23 6 41 6 41 26" fill="none" stroke={paint[3]} strokeWidth="3.6" strokeLinecap="round" />
          <path d="M13 24 H51 L55 56 H9 Z" fill={paint[3]} />
          <path d="M16 28 H48 L51 52 H13 Z" {...stitch} />
          <rect x="23" y="34" width="18" height="12" rx="2" fill="#F2EFE6" />
          <path d="M27 40 c3 -4 6 4 10 0 c-3 -4 -6 4 -10 0 Z" fill="none" stroke="#11643E" strokeWidth="1.5" />
        </>
      )}
    </svg>
  );
}

const mod = (n: number, m: number) => ((n % m) + m) % m;

/** All the fabric dyes together: mixed scraps first, then one dye for each stage after it. */
const dye = (id: "cotton" | "polyester" | "viscose" | "blend") => MATERIAL_BY_ID[id].fill;
const one = (c: string): Paint => [c, c, c, c];
const PAINT: Paint[] = [[dye("cotton"), dye("polyester"), dye("viscose"), dye("blend")], one(dye("cotton")), one(dye("polyester")), one(dye("viscose"))];
const TRAIL = "#9BE3B8";

/**
 * The landing-page illustration: material travelling round a closed loop. It plays by itself; tap or
 * hover a stage, or drag the needle round the thread.
 */
export function ClosedLoop() {
  /** Needle angle in degrees from the top. It keeps counting up so it always travels forward. */
  const [angle, setAngle] = useState(0);
  const [held, setHeld] = useState(false);
  const [dragging, setDragging] = useState(false);
  const stage = useRef<HTMLDivElement>(null);
  const active = mod(Math.round(angle / 90), 4);
  const station = STATIONS[active];

  // Re-armed after every move, so a stage you just chose stays for the full time.
  useEffect(() => {
    if (held || dragging || window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    let t: ReturnType<typeof setTimeout>;
    const next = () => {
      if (document.hidden) t = setTimeout(next, 4000);
      else setAngle((a) => (Math.floor(a / 90) + 1) * 90);
    };
    t = setTimeout(next, 4000);
    return () => clearTimeout(t);
  }, [angle, held, dragging]);

  const goTo = (i: number) => setAngle((a) => a + mod(i * 90 - a, 360));

  const angleAt = (e: PointerEvent) => {
    const b = stage.current!.getBoundingClientRect();
    return (Math.atan2(e.clientY - b.top - b.height / 2, e.clientX - b.left - b.width / 2) * 180) / Math.PI + 90;
  };
  const follow = (e: PointerEvent) => {
    const target = angleAt(e);
    // Take the short way round from wherever the needle is now.
    setAngle((a) => a + mod(target - a + 180, 360) - 180);
  };
  const release = () => {
    if (!dragging) return;
    setDragging(false);
    setAngle((a) => Math.round(a / 90) * 90);
  };

  return (
    <div className="mx-auto grid w-full max-w-[540px] justify-items-center gap-4 pt-5">
      <div
        ref={stage}
        className={`relative mb-3 aspect-square w-full max-w-[480px] select-none${dragging ? "cursor-grabbing" : "cursor-grab"}`}
        style={{ touchAction: "pan-y" }}
        onPointerEnter={(e) => e.pointerType === "mouse" && setHeld(true)}
        onPointerLeave={() => {
          setHeld(false);
          release();
        }}
        onPointerDown={(e) => {
          if ((e.target as HTMLElement).closest("button")) return;
          e.currentTarget.setPointerCapture(e.pointerId);
          setDragging(true);
          follow(e);
        }}
        onPointerMove={(e) => dragging && follow(e)}
        onPointerUp={release}
        onPointerCancel={release}
      >
        <svg viewBox="0 0 400 400" className="absolute inset-0 h-full w-full" aria-hidden="true">
          <circle cx="200" cy="200" r="104" fill="#fff" fillOpacity=".045" stroke="#fff" strokeOpacity=".09" />
          {/* The thread: a soft core with a twist running along it */}
          <circle cx="200" cy="200" r="140" fill="none" stroke="#9BE3B8" strokeOpacity=".16" strokeWidth="9" />
          <circle className="loop-twist" cx="200" cy="200" r="140" fill="none" stroke="#9BE3B8" strokeOpacity=".5" strokeWidth="2.5" strokeDasharray="9 7" strokeLinecap="round" />
          {[45, 135, 225, 315].map((a) => (
            <path key={a} d="M196 54 L205 60 L196 66" fill="none" stroke="#fff" strokeOpacity=".65" strokeWidth="2.5" strokeLinecap="round" strokeLinejoin="round" transform={`rotate(${a} 200 200)`} />
          ))}
          {/* The needle and the freshly dyed thread trailing behind it */}
          <g className={dragging ? undefined : "loop-needle"} style={{ transform: `rotate(${angle}deg)`, transformOrigin: "200px 200px" }}>
            <path d="M79 130 A140 140 0 0 1 200 60" fill="none" stroke={TRAIL} strokeWidth="9" strokeLinecap="round" opacity=".45" />
            <path d="M130 79 A140 140 0 0 1 200 60" fill="none" stroke={TRAIL} strokeWidth="9" strokeLinecap="round" />
            <circle cx="200" cy="60" r="11" fill="#fff" />
            <circle cx="200" cy="60" r="5" fill={TRAIL} />
          </g>
        </svg>

        {STATIONS.map((s, i) => (
          <button
            key={s.label}
            type="button"
            aria-pressed={active === i}
            onClick={() => goTo(i)}
            onPointerEnter={(e) => e.pointerType === "mouse" && !dragging && goTo(i)}
            onFocus={() => {
              setHeld(true);
              goTo(i);
            }}
            onBlur={() => setHeld(false)}
            className="loop-station"
            style={{ left: `${s.at[0]}%`, top: `${s.at[1]}%` }}
          >
            <span className="loop-disc">
              <Drawing station={i} paint={PAINT[i]} />
            </span>
            <span className={`loop-label ${i === 0 ? "loop-label-above" : ""}`}>{s.label}</span>
          </button>
        ))}

        <div className="pointer-events-none absolute inset-[27%] grid place-content-center justify-items-center text-center">
          <div key={active} className="anim-rise grid justify-items-center gap-1 sm:gap-2">
            <span className="figure text-[11px] text-mist">
              {active + 1} of {STATIONS.length}
            </span>
            <b className="font-display text-[17px] leading-[1.05] text-white sm:text-2xl">{station.title}</b>
            <p className="max-w-[24ch] text-[11.5px] leading-snug text-mist sm:text-sm">{station.text}</p>
          </div>
        </div>
      </div>

      <Link href="/shop" className="text-sm font-semibold text-mint-300 hover:underline">
        Shop all products →
      </Link>
    </div>
  );
}
