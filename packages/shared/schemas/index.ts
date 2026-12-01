// Request schemas (zod). The same rules run in the admin form and on the server.
import { z } from "zod";
import { MATERIAL_IDS, MAX_IMAGES, MAX_QTY, PRODUCT_STATUSES } from "../constants";

const photo = z.object({ publicId: z.string().min(1).max(300), url: z.string().url().max(600) });
const paise = z.number().int().min(1, "Enter a price above ₹0").max(100_000_000, "That price is too large");

export const ProductSchema = z
  .object({
    title: z.string().trim().min(3, "Name needs at least 3 characters").max(100),
    description: z.string().trim().min(10, "Describe the product (at least 10 characters)").max(3000),
    wasteUsed: z.string().trim().min(3, "Say what waste was used to make it").max(300),
    material: z.enum(MATERIAL_IDS, { message: "Choose the material type" }),
    fabricType: z.string().trim().max(60).default(""),
    category: z.string().trim().min(1, "Choose a category").max(60),
    batchId: z.string().trim().min(1, "Enter the batch ID").max(60),
    images: z.array(photo).min(1, "Add at least one photo").max(MAX_IMAGES),
    retailPricePaise: paise.nullable(),
    wholesalePricePaise: paise.nullable(),
    wholesaleMinQty: z.number().int().min(2, "Minimum wholesale quantity must be 2 or more").max(MAX_QTY).nullable(),
    unit: z.enum(["piece", "kg"]),
    stock: z.number().int("Stock must be a whole number").min(0, "Stock can't be negative").max(1_000_000),
    featured: z.boolean(),
    status: z.enum(PRODUCT_STATUSES),
  })
  .superRefine((p, ctx) => {
    if (p.retailPricePaise === null && p.wholesalePricePaise === null)
      ctx.addIssue({ code: "custom", path: ["retailPricePaise"], message: "Enter a retail price or a wholesale price (at least one is required)" });
    if (p.wholesalePricePaise !== null && p.wholesaleMinQty === null)
      ctx.addIssue({ code: "custom", path: ["wholesaleMinQty"], message: "Enter the minimum wholesale quantity" });
    if (p.retailPricePaise !== null && p.wholesalePricePaise !== null && p.wholesalePricePaise >= p.retailPricePaise)
      ctx.addIssue({ code: "custom", path: ["wholesalePricePaise"], message: "Wholesale price must be lower than the retail price" });
  });
export type ProductInput = z.infer<typeof ProductSchema>;

export const CategorySchema = z.object({
  name: z.string().trim().min(2, "Category name needs at least 2 characters").max(40, "Keep it under 40 characters"),
});
export const FabricSchema = z.object({
  name: z.string().trim().min(2, "Fabric type needs at least 2 characters").max(60, "Keep it under 60 characters"),
});

const fullName = z.string().trim().min(2, "Enter your full name").max(80);
/** Indian mobile number; spaces, dashes, +91 and a leading 0 are accepted and removed. */
const mobile = z
  .string()
  .transform((v) => v.replace(/[\s-]/g, "").replace(/^(\+91|91|0)(?=\d{10}$)/, ""))
  .pipe(z.string().regex(/^[6-9]\d{9}$/, "Enter a 10-digit mobile number"));

const place = {
  line1: z.string().trim().min(1, "Enter your door or flat number").max(100),
  area: z.string().trim().min(2, "Enter your area or street").max(160),
  city: z.string().trim().min(2, "Enter your city").max(60),
  state: z.string().trim().min(2, "Enter your state").max(60),
  pincode: z
    .string()
    .trim()
    .regex(/^[1-9]\d{5}$/, "Enter a 6-digit PIN code"),
};

/** Signup step 1. */
export const ContactSchema = z.object({
  name: fullName,
  phone: mobile,
  email: z.string().trim().toLowerCase().max(120).pipe(z.string().email("Enter a valid email address")),
});
/** Signup step 2. */
export const PlaceSchema = z.object(place);
/** Signup step 3 (optional). A GSTIN is 15 characters, e.g. 29ABCDE1234F1Z5. */
export const BusinessSchema = z.object({
  company: z.string().trim().max(120).default(""),
  gstin: z
    .string()
    .default("")
    .transform((v) => v.replace(/\s/g, "").toUpperCase())
    .pipe(z.string().regex(/^(\d{2}[A-Z]{5}\d{4}[A-Z][1-9A-Z]Z[0-9A-Z])?$/, "Enter a valid 15-character GSTIN")),
});
export const ProfileSchema = ContactSchema.extend({
  address: PlaceSchema,
  business: BusinessSchema.nullable().default(null),
});
export type ProfileInput = z.infer<typeof ProfileSchema>;

export const AddressSchema = z.object({ name: fullName, phone: mobile, ...place });

export const OrderSchema = z.object({
  items: z
    .array(z.object({ productId: z.string().min(1).max(60), qty: z.number().int().min(1).max(MAX_QTY) }))
    .min(1, "Your cart is empty")
    .max(50),
  address: AddressSchema,
});

/** Admin actions. "confirmed" is reached only through payment. */
export const OrderStatusSchema = z.object({
  status: z.enum(["shipped", "delivered", "cancelled"]),
  tracking: z.string().trim().max(80).optional(),
});

export const PaymentVerifySchema = z.object({
  orderId: z.string().min(1).max(60),
  razorpay_order_id: z.string().max(80).optional(),
  razorpay_payment_id: z.string().max(80).optional(),
  razorpay_signature: z.string().max(200).optional(),
  /** Placeholder only (test mode). */
  simulate: z.enum(["success", "failure"]).optional(),
});
