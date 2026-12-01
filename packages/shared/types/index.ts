// Firestore document shapes. All money is integer paise.
import type { MaterialKey, OrderStatus, ProductStatus } from "../constants";

export type Millis = number;

export interface Photo {
  publicId: string;
  url: string;
}

export type Unit = "piece" | "kg";
export type PriceTier = "retail" | "wholesale";

export interface CategoryDoc {
  id: string;
  name: string;
  createdAt: Millis;
}

/**
 * products/{id} — readable by everyone while live, so it must never contain internal data.
 * At least one of retail / wholesale price is set; the other is null.
 */
export interface ProductDoc {
  title: string;
  description: string;
  /** What textile waste the product was made from (shown to customers). */
  wasteUsed: string;
  material: MaterialKey;
  /** Fabric construction, e.g. "Single jersey". Older listings may not have it. */
  fabricType?: string;
  /** Category id from tlshop_categories. */
  category: string;
  images: Photo[];
  retailPricePaise: number | null;
  wholesalePricePaise: number | null;
  /** Quantity from which the wholesale price applies (per piece / kg). */
  wholesaleMinQty: number | null;
  unit: Unit;
  stock: number;
  sold: number;
  featured: boolean;
  status: ProductStatus;
  createdAt: Millis;
  updatedAt: Millis;
}

/** productPrivate/{id} — admin only. */
export interface ProductPrivateDoc {
  batchId: string;
  updatedAt: Millis;
}

export interface OrderItem {
  productId: string;
  title: string;
  qty: number;
  unitPricePaise: number;
  tier: PriceTier;
  unit: Unit;
  image?: string;
}

export interface Address {
  name: string;
  phone: string;
  /** Door / flat number. */
  line1: string;
  /** Area or street. Orders placed before profiles existed may not have area or state. */
  area?: string;
  city: string;
  state?: string;
  pincode: string;
}

export interface Business {
  company: string;
  gstin: string;
}

/** customers/{uid} — the details collected at signup. */
export interface CustomerProfile {
  name: string;
  phone: string;
  /** Contact email printed on receipts. */
  email: string;
  address: { line1: string; area: string; city: string; state: string; pincode: string };
  business: Business | null;
  createdAt: Millis;
  updatedAt: Millis;
}

export interface Payment {
  method: "razorpay";
  status: "pending" | "paid" | "failed";
  /** Razorpay order id (once live keys are configured). */
  providerOrderId?: string;
  paymentId?: string;
  /** "test" payments come from the placeholder and move no money. */
  mode?: "test" | "live";
  paidAt?: Millis;
  /** Set when a paid order is cancelled and the money still has to be returned. */
  refundDue?: boolean;
}

export interface OrderDoc {
  number: string;
  /** Issued when payment succeeds. */
  receiptNumber?: string;
  buyerId: string;
  buyerName: string;
  buyerEmail?: string;
  items: OrderItem[];
  subtotalPaise: number;
  /** Always 0: delivery and other charges are informed separately. */
  shippingPaise: number;
  totalPaise: number;
  address: Address;
  /** Copied from the buyer's profile when the order was placed. */
  business?: Business | null;
  payment: Payment;
  status: OrderStatus;
  tracking?: string;
  createdAt: Millis;
  updatedAt: Millis;
}
