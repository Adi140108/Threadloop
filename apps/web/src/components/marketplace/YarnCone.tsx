import { MATERIAL_BY_ID, type MaterialKey } from "@threadloop/shared";

/** DESIGN.md §5.4 yarn cone, wound in the material's dye. */
export function YarnCone({ id, size = 72 }: { id: MaterialKey; size?: number }) {
  const m = MATERIAL_BY_ID[id];
  const g = `cone-${id}-${size}`;
  return (
    <svg width={size} height={Math.round(size * 1.33)} viewBox="0 0 72 96" aria-hidden="true">
      <defs>
        <clipPath id={`${g}c`}>
          <path d="M24 12 H48 L64 84 H8 Z" />
        </clipPath>
        <linearGradient id={`${g}s`} x1="0" x2="1">
          <stop offset="0" stopColor="#000" stopOpacity=".18" />
          <stop offset=".45" stopColor="#fff" stopOpacity=".12" />
          <stop offset="1" stopColor="#000" stopOpacity=".22" />
        </linearGradient>
      </defs>
      <ellipse cx="36" cy="88" rx="30" ry="5" fill="#0F1A14" opacity=".08" />
      <path d="M24 12 H48 L64 84 H8 Z" fill={m.fill} />
      <g clipPath={`url(#${g}c)`} stroke="#fff" strokeOpacity=".28" strokeWidth="1.2">
        {Array.from({ length: 14 }).map((_, i) => (
          <path key={i} d={`M0 ${18 + i * 5.4} L72 ${11 + i * 5.4}`} />
        ))}
      </g>
      <path d="M24 12 H48 L64 84 H8 Z" fill={`url(#${g}s)`} />
      <path d="M29 4 H43 L45 12 H27 Z" fill="#E2DCCB" />
      <ellipse cx="36" cy="4" rx="7" ry="2" fill="#CFC7B2" />
    </svg>
  );
}
