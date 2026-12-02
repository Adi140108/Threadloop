// Shop constants shared by the web app and its API. Dye colours: DESIGN.md §2.2 (one colour per material).

export type MaterialKey = "cotton" | "polyester" | "viscose" | "blend" | "other";

export interface MaterialDef {
  id: MaterialKey;
  name: string;
  short: string;
  /** dye fill / text on tint / tint */
  fill: string;
  text: string;
  tint: string;
}

export const MATERIALS: MaterialDef[] = [
  { id: "cotton", name: "Cotton", short: "Cotton", fill: "#3B5BA9", text: "#2C4583", tint: "#E9EEFA" },
  { id: "polyester", name: "Polyester", short: "Polyester", fill: "#E0573B", text: "#A93A22", tint: "#FDECE6" },
  { id: "viscose", name: "Viscose", short: "Viscose", fill: "#E8A317", text: "#7A5200", tint: "#FDF3DA" },
  { id: "blend", name: "Cotton-poly blend", short: "Blend", fill: "#8E4C8F", text: "#713A72", tint: "#F5EAF5" },
  { id: "other", name: "Other / mixed", short: "Mixed", fill: "#6B7280", text: "#4A5560", tint: "#EEF0EE" },
];
export const MATERIAL_BY_ID = Object.fromEntries(MATERIALS.map((m) => [m.id, m])) as Record<MaterialKey, MaterialDef>;
export const MATERIAL_IDS = MATERIALS.map((m) => m.id) as [MaterialKey, ...MaterialKey[]];

/** Fabric types created the first time the shop runs. After that the admin manages them. */
export const FABRIC_TYPES = [
  "Single jersey",
  "Interlock",
  "Rib knit",
  "Pique",
  "French terry",
  "Fleece",
  "Slub jersey",
  "Lycra jersey",
  "Denim",
  "Twill",
  "Poplin",
  "Canvas",
  "Chambray",
  "Oxford",
  "Voile",
  "Linen",
  "Satin",
  "Georgette",
  "Chiffon",
  "Crepe",
  "Velvet",
  "Corduroy",
  "Terry towelling",
  "Mesh",
  "Non-woven",
  "Yarn",
  "Mixed fabrics",
] as const;

/** Categories created the first time the shop runs. After that the admin manages them. */
export const DEFAULT_CATEGORIES = [
  { id: "home", name: "Home" },
  { id: "apparel", name: "Apparel" },
  { id: "bags", name: "Bags" },
  { id: "accessories", name: "Accessories" },
  { id: "yarn", name: "Recycled yarn" },
];

export const PRICE_FILTERS = [
  { id: "all", name: "All" },
  { id: "retail", name: "Retail" },
  { id: "wholesale", name: "Wholesale" },
  { id: "both", name: "Both" },
] as const;
export type PriceFilter = (typeof PRICE_FILTERS)[number]["id"];

export const PRODUCT_STATUSES = ["draft", "live"] as const;
export type ProductStatus = (typeof PRODUCT_STATUSES)[number];
/** pending = waiting for online payment; confirmed = paid. */
export const ORDER_STATUSES = ["pending", "confirmed", "shipped", "delivered", "cancelled"] as const;
export type OrderStatus = (typeof ORDER_STATUSES)[number];

export type Tone = "ok" | "progress" | "attention" | "problem" | "idle";
export const STATUS_CHIP: Record<string, { label: string; tone: Tone }> = {
  "product:draft": { label: "Draft", tone: "idle" },
  "product:live": { label: "Live", tone: "ok" },

  "order:pending": { label: "Awaiting payment", tone: "attention" },
  "order:confirmed": { label: "Confirmed", tone: "ok" },
  "order:shipped": { label: "Shipped", tone: "progress" },
  "order:delivered": { label: "Delivered", tone: "ok" },
  "order:cancelled": { label: "Cancelled", tone: "idle" },
  "payment:pending": { label: "Not paid", tone: "attention" },
  "payment:paid": { label: "Paid", tone: "ok" },
  "payment:failed": { label: "Payment failed", tone: "problem" },
};

export const DELIVERY_NOTE = "Delivery and other charges will be calculated and communicated separately at the time of pickup.";
export const MAX_QTY = 100_000;
export const MAX_IMAGES = 8;

/**
 * The admin signs in with an ID such as "admin@999". Firebase Auth needs a real email shape,
 * so an ID without a domain dot is mapped to an internal address.
 */
export function loginIdToEmail(id: string): string {
  const v = id.trim().toLowerCase();
  return /^[^@\s]+@[^@\s]+\.[^@\s]+$/.test(v) ? v : `${v}.threadloop.local`;
}

/** The Firebase project is shared with other apps, so every shop collection and claim is prefixed. */
export const COL = {
  products: "tlshop_products",
  productPrivate: "tlshop_productPrivate",
  categories: "tlshop_categories",
  /** Fabric types managed by the admin. Server-only, like categories. */
  fabrics: "tlshop_fabrics",
  orders: "tlshop_orders",
  /** Customer profiles (phone, address, business). Server-only: no rule lets browsers read it. */
  customers: "tlshop_customers",
  carts: "tlshop_carts",
  settings: "tlshop_settings",
  audit: "tlshop_audit",
} as const;
/** Custom claim that marks the shop admin. Deliberately not "role", which other apps may use. */
export const ADMIN_CLAIM = "tlShopAdmin";
/**
 * Fixed sign-in identities the shop's server issues itself. They don't depend on any account or password
 * stored in Firebase Authentication: if one is deleted there, the next sign-in recreates it.
 */
export const SHOP_ADMIN_UID = "tlshop-admin";
export const SHOP_DEMO_CUSTOMER_UID = "tlshop-demo-customer";
