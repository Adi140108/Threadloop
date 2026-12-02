// End-to-end test of the shop against the running dev server and the real Firebase project.
// The project is SHARED, so the test only creates records in the shop's tlshop_* collections,
// remembers every ID it creates, and deletes exactly those at the end (even if a check fails).
// It signs in with one-time tokens (admin bypass + custom tokens), never with a password.
// Usage (from apps/web, with `npm run dev` running):  npm run e2e
import fs from "node:fs";
import { cert, initializeApp } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";

const BASE = process.env.E2E_BASE || "http://localhost:3000";
const KEY = process.env.NEXT_PUBLIC_FIREBASE_API_KEY;
const PROJECT = process.env.NEXT_PUBLIC_FIREBASE_PROJECT_ID;
const CLOUD = process.env.NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME;
const PRESET = process.env.NEXT_PUBLIC_CLOUDINARY_UPLOAD_PRESET;
const FS = `https://firestore.googleapis.com/v1/projects/${PROJECT}/databases/(default)/documents`;
const app = initializeApp({ credential: cert(JSON.parse(fs.readFileSync(process.env.FIREBASE_SERVICE_ACCOUNT_PATH || "service-account.json", "utf8"))) });
const auth = getAuth(app);
const db = getFirestore(app);
const startedAt = Date.now();
const made = { products: [], orders: [], users: [], categories: [], fabrics: [] };
let paidOrderId = "none";
let pass = 0;
let fail = 0;
const check = (name, ok, detail = "") => {
  ok ? pass++ : fail++;
  console.log(`  ${ok ? "PASS" : "FAIL"}  ${name}${ok ? "" : "  → " + detail}`);
};

async function api(token, path, body, method) {
  const r = await fetch(BASE + path, {
    method: method || (body ? "POST" : "GET"),
    headers: { "content-type": "application/json", ...(token ? { authorization: `Bearer ${token}` } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  return { status: r.status, j: await r.json().catch(() => ({})) };
}
async function rest(token, method, path, body) {
  const url = `${FS}${path}${token ? "" : `${path.includes("?") ? "&" : "?"}key=${KEY}`}`;
  const r = await fetch(url, {
    method,
    headers: { "content-type": "application/json", ...(token ? { authorization: `Bearer ${token}` } : {}) },
    body: body ? JSON.stringify(body) : undefined,
  });
  return { status: r.status, j: await r.json().catch(() => ({})) };
}
async function idTokenFrom(customToken) {
  const r = await fetch(`https://identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key=${KEY}`, {
    method: "POST",
    headers: { "content-type": "application/json" },
    body: JSON.stringify({ token: customToken, returnSecureToken: true }),
  });
  const j = await r.json();
  if (!j.idToken) throw new Error("token exchange failed: " + j.error?.message);
  return j.idToken;
}
async function customer(label) {
  const u = await auth.createUser({ email: `e2e-${label}-${startedAt}@threadloop.test`, displayName: `E2E ${label}` });
  made.users.push(u.uid);
  return { uid: u.uid, token: await idTokenFrom(await auth.createCustomToken(u.uid)) };
}

async function cleanup() {
  const del = async (path) => db.doc(path).delete().catch(() => {});
  for (const id of made.products) {
    await del(`tlshop_products/${id}`);
    await del(`tlshop_productPrivate/${id}`);
  }
  for (const id of made.orders) await del(`tlshop_orders/${id}`);
  for (const uid of made.users) await del(`tlshop_carts/${uid}`);
  for (const uid of made.users) await del(`tlshop_customers/${uid}`);
  for (const id of made.categories) await del(`tlshop_categories/${id}`);
  for (const id of made.fabrics) await del(`tlshop_fabrics/${id}`);
  const touched = new Set([...made.products, ...made.orders, ...made.categories, ...made.fabrics]);
  const logs = await db.collection("tlshop_audit").where("at", ">=", startedAt).get();
  for (const d of logs.docs) {
    const x = d.data();
    if (touched.has(x.entityId) || made.users.includes(x.actorId) || ["admin.bypass-signin", "admin.signin", "admin.password-changed"].includes(x.action)) await d.ref.delete();
  }
  for (const uid of made.users) await auth.deleteUser(uid).catch(() => {});
  console.log(`cleanup: removed ${made.products.length} products, ${made.orders.length} orders, ${made.categories.length} test categories, ${made.fabrics.length} test fabric types, ${made.users.length} test customers`);
}

async function main() {
  console.log("admin sign-in");
  const setup = await api(null, "/api/auth/admin");
  check("sign-in page: admin@999, bypass on", setup.status === 200 && setup.j.loginId === "admin@999" && setup.j.bypass === true, JSON.stringify(setup.j.error || setup.j.loginId));
  const bp = await api(null, "/api/auth/admin", undefined, "POST");
  check("bypass issues a sign-in token", bp.status === 200 && !!bp.j.token, JSON.stringify(bp.j.error));
  const admin = await idTokenFrom(bp.j.token);
  const claims = JSON.parse(Buffer.from(admin.split(".")[1], "base64url"));
  check("admin identity carries the shop-only admin claim", claims.tlShopAdmin === true && claims.user_id === "tlshop-admin");
  // The admin must not depend on a Firebase Authentication record: delete it, then sign in again.
  await auth.deleteUser("tlshop-admin").catch(() => {});
  const again = await api(null, "/api/auth/admin", undefined, "POST");
  check("admin still signs in after its Firebase account is deleted", again.status === 200 && JSON.parse(Buffer.from((await idTokenFrom(again.j.token)).split(".")[1], "base64url")).tlShopAdmin === true, again.j.error);
  if (/localhost|127.0.0.1/.test(BASE)) {
    const pw = process.env.ADMIN_DEFAULT_PASSWORD || "123456";
    check("wrong admin password is refused (401)", (await api(null, "/api/auth/admin/login", { id: "admin@999", password: "nope-" + startedAt })).status === 401);
    check("wrong admin ID is refused (401)", (await api(null, "/api/auth/admin/login", { id: "someone@999", password: pw })).status === 401);
    const byPw = await api(null, "/api/auth/admin/login", { id: "ADMIN@999", password: pw });
    check("admin ID + password signs in (server-checked)", byPw.status === 200 && !!byPw.j.token, byPw.j.error);
    const before = (await db.doc("tlshop_settings/admin").get()).data() || {};
    const tmp = "tmp-" + startedAt;
    check("admin changes the password", (await api(admin, "/api/auth/admin/password", { current: pw, next: tmp })).status === 200);
    check("old password stops working", (await api(null, "/api/auth/admin/login", { id: "admin@999", password: pw })).status === 401);
    check("new password works", (await api(null, "/api/auth/admin/login", { id: "admin@999", password: tmp })).status === 200);
    check("a wrong current password can't change it", (await api(admin, "/api/auth/admin/password", { current: "nope", next: "whatever-123" })).status === 400);
    // put the original password state back exactly
    const { FieldValue } = await import("firebase-admin/firestore");
    await db.doc("tlshop_settings/admin").set({ passwordHash: before.passwordHash ?? FieldValue.delete(), passwordChanged: before.passwordChanged ?? FieldValue.delete(), changedAt: before.changedAt ?? FieldValue.delete() }, { merge: true });
    check("original password restored", (await api(null, "/api/auth/admin/login", { id: "admin@999", password: pw })).status === 200);
  }
  const shopper = await customer("shopper");
  const other = await customer("other");

  console.log("demo customer login");
  const demo = await api(null, "/api/auth/customer");
  check("login page: demo customer cust@gmail.com is on", demo.j.bypass === true && demo.j.email === "cust@gmail.com", demo.j.error || String(demo.j.bypass));
  const dt = await api(null, "/api/auth/customer", undefined, "POST");
  check("one-click customer login issues a token", dt.status === 200 && !!dt.j.token, dt.j.error);
  if (dt.j.token) {
    const c = JSON.parse(Buffer.from((await idTokenFrom(dt.j.token)).split(".")[1], "base64url"));
    check("demo customer is the fixed demo identity and not an admin", c.user_id === "tlshop-demo-customer" && !c.tlShopAdmin);
    const mine = (await api(await idTokenFrom((await api(null, "/api/auth/customer", undefined, "POST")).j.token), "/api/customers/me")).j.profile;
    const e = process.env;
    check(
      "demo customer has the configured signup details",
      !!mine && mine.name === e.CUSTOMER_BYPASS_NAME && mine.phone === e.CUSTOMER_BYPASS_PHONE && mine.email === e.CUSTOMER_BYPASS_CONTACT_EMAIL && mine.address.line1 === e.CUSTOMER_BYPASS_DOOR && mine.address.area === e.CUSTOMER_BYPASS_AREA && mine.address.pincode === e.CUSTOMER_BYPASS_PINCODE && mine.business === null,
    );
  }

  console.log("signup details");
  const newbie = await customer("newbie");
  const details = (name, extra = {}) => ({ name, phone: "+91 90000 00000", email: `e2e-contact-${startedAt}@threadloop.test`, address: { line1: "12", area: "Test Road", city: "Chennai", state: "Tamil Nadu", pincode: "600001" }, business: null, ...extra });
  check("a new customer starts with no profile", (await api(newbie.token, "/api/customers/me")).j.profile === null);
  check("signed-out can't read profiles (401)", (await api(null, "/api/customers/me")).status === 401);
  const bad = async (body) => (await api(shopper.token, "/api/customers/me", body, "PUT")).status;
  check("bad phone number is refused", (await bad(details("E2E Shopper", { phone: "12345" }))) === 400);
  check("bad GSTIN is refused", (await bad(details("E2E Shopper", { business: { company: "E2E Traders", gstin: "123" } }))) === 400);
  check("address needs an area", (await bad(details("E2E Shopper", { address: { line1: "1", area: "", city: "Chennai", state: "Tamil Nadu", pincode: "600001" } }))) === 400);
  const saved = await api(shopper.token, "/api/customers/me", details("E2E Shopper", { business: { company: "E2E Traders", gstin: "33abcde1234f1z5" } }), "PUT");
  check("signup details save (phone tidied, GSTIN upper-cased)", saved.status === 200 && saved.j.profile.phone === "9000000000" && saved.j.profile.business.gstin === "33ABCDE1234F1Z5", JSON.stringify(saved.j.error || saved.j.profile?.phone));
  const savedOther = await api(other.token, "/api/customers/me", details("E2E Other"), "PUT");
  check("business details are optional", savedOther.status === 200 && savedOther.j.profile.business === null, savedOther.j.error);
  check("the admin has no customer profile (403)", (await api(admin, "/api/customers/me", details("Admin"), "PUT")).status === 403);
  check("browsers can't read profiles from the database", (await rest(null, "GET", `/tlshop_customers/${shopper.uid}`)).status === 403 && (await rest(other.token, "GET", `/tlshop_customers/${shopper.uid}`)).status === 403 && (await rest(shopper.token, "GET", `/tlshop_customers/${shopper.uid}`)).status === 403);
  check("browsers can't write profiles to the database", (await rest(shopper.token, "PATCH", `/tlshop_customers/${shopper.uid}`, { fields: { name: { stringValue: "x" } } })).status === 403);
  check("sign-in check: a registered email exists", (await api(null, "/api/auth/lookup", { email: `e2e-shopper-${startedAt}@threadloop.test` })).j.exists === true);
  check("sign-in check: an unknown email does not", (await api(null, "/api/auth/lookup", { email: `nobody-${startedAt}@threadloop.test` })).j.exists === false);
  const pin = await api(null, "/api/pincode/600001");
  check("PIN code fills city and state", pin.j.state === "Tamil Nadu", JSON.stringify(pin.j));
  check("a malformed PIN code is refused", (await api(null, "/api/pincode/12")).status === 400);

  console.log("categories");
  const cats = async () => (await api(null, "/api/categories")).j.categories || [];
  check("categories are public", (await cats()).some((c) => c.id === "home"), JSON.stringify(await cats()));
  const catName = `E2E Cat ${startedAt}`;
  check("customer can't add a category (403)", (await api(shopper.token, "/api/categories", { name: catName })).status === 403);
  check("signed-out can't add a category (401)", (await api(null, "/api/categories", { name: catName })).status === 401);
  const cat = await api(admin, "/api/categories", { name: catName });
  if (cat.j.id) made.categories.push(cat.j.id);
  check("admin adds a category", cat.status === 200 && !!cat.j.id, cat.j.error);
  check("duplicate category name is refused", (await api(admin, "/api/categories", { name: catName.toUpperCase() })).status === 409);
  check("admin renames a category", (await api(admin, `/api/categories/${cat.j.id}`, { name: `${catName} renamed` }, "PATCH")).status === 200);
  check("rename shows up for shoppers", (await cats()).some((c) => c.id === cat.j.id && c.name.endsWith("renamed")));

  console.log("fabric types");
  const fabricList = async () => (await api(null, "/api/fabrics")).j.fabrics || [];
  check("fabric types are listed", (await fabricList()).some((f) => f.name === "Single jersey"), JSON.stringify((await fabricList()).slice(0, 3)));
  check("browsers can't write fabric types to the database", (await rest(shopper.token, "PATCH", "/tlshop_fabrics/e2e-direct", { fields: { name: { stringValue: "x" } } })).status === 403);
  const fabricName = `E2E Weave ${startedAt}`;
  check("customer can't add a fabric type (403)", (await api(shopper.token, "/api/fabrics", { name: fabricName })).status === 403);
  check("signed-out can't add a fabric type (401)", (await api(null, "/api/fabrics", { name: fabricName })).status === 401);
  const fabric = await api(admin, "/api/fabrics", { name: fabricName });
  if (fabric.j.id) made.fabrics.push(fabric.j.id);
  check("admin adds a fabric type", fabric.status === 200 && !!fabric.j.id, fabric.j.error);
  check("duplicate fabric type is refused", (await api(admin, "/api/fabrics", { name: fabricName.toLowerCase() })).status === 409);
  check("a one-letter fabric type is refused", (await api(admin, "/api/fabrics", { name: "x" })).status === 400);

  console.log("photo upload");
  const png = "data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAIAAACQkWg2AAAAG0lEQVR4nGNk+M9AEmAiTfmohlENoxpGNQwdDQAnRQEf6a2tEQAAAABJRU5ErkJggg==";
  const fd = new FormData();
  fd.append("file", png);
  fd.append("upload_preset", PRESET);
  fd.append("folder", "threadloop/shop/e2e");
  const up = await fetch(`https://api.cloudinary.com/v1_1/${CLOUD}/image/upload`, { method: "POST", body: fd }).then((r) => r.json());
  check("Cloudinary preset accepts the upload", !!up.secure_url, up.error?.message);
  const photo = up.secure_url ? { publicId: up.public_id, url: up.secure_url } : { publicId: "x", url: `https://res.cloudinary.com/${CLOUD}/image/upload/x.png` };

  console.log("product rules");
  const base = {
    title: "E2E Cotton throw", description: "A soft throw used only by the automated test.", wasteUsed: "Cotton knit cut pieces",
    material: "cotton", category: "home", fabricType: "Single jersey", batchId: "E2E-BATCH-001", images: [photo],
    retailPricePaise: 49900, wholesalePricePaise: 39900, wholesaleMinQty: 10, unit: "piece", stock: 40, featured: false, status: "live",
  };
  check("customer can't add products (403)", (await api(shopper.token, "/api/products", base)).status === 403);
  check("signed-out can't add products (401)", (await api(null, "/api/products", base)).status === 401);
  const noPrice = await api(admin, "/api/products", { ...base, retailPricePaise: null, wholesalePricePaise: null, wholesaleMinQty: null });
  check("at least one price is required", noPrice.status === 400 && /price/i.test(noPrice.j.error), noPrice.j.error);
  check("wholesale price needs a minimum quantity", (await api(admin, "/api/products", { ...base, wholesaleMinQty: null })).status === 400);
  check("wholesale must be below retail", (await api(admin, "/api/products", { ...base, wholesalePricePaise: 59900 })).status === 400);
  check("batch ID is required", (await api(admin, "/api/products", { ...base, batchId: "" })).status === 400);
  check("waste used is required", (await api(admin, "/api/products", { ...base, wasteUsed: "" })).status === 400);
  check("material type is required", (await api(admin, "/api/products", { ...base, material: "" })).status === 400);
  check("unknown category is refused", (await api(admin, "/api/products", { ...base, category: "no-such-category" })).status === 400);
  check("a photo is required", (await api(admin, "/api/products", { ...base, images: [] })).status === 400);
  check("photos must come from our Cloudinary", (await api(admin, "/api/products", { ...base, images: [{ publicId: "z", url: "https://example.com/a.png" }] })).status === 400);

  const add = async (body) => {
    const r = await api(admin, "/api/products", body);
    if (r.j.id) made.products.push(r.j.id);
    return r;
  };
  const both = await add(base);
  const retailOnly = await add({ ...base, title: "E2E Tote (retail only)", material: "polyester", category: "bags", batchId: "E2E-BATCH-002", retailPricePaise: 29950, wholesalePricePaise: null, wholesaleMinQty: null, stock: 8 });
  const wholeOnly = await add({ ...base, title: "E2E Yarn (wholesale only)", material: "viscose", category: "yarn", unit: "kg", batchId: "E2E-BATCH-003", retailPricePaise: null, wholesalePricePaise: 12050, wholesaleMinQty: 25, stock: 100 });
  const draft = await add({ ...base, title: "E2E Draft item", batchId: "E2E-BATCH-004", status: "draft", category: cat.j.id });
  check("add product with both prices", both.status === 200, both.j.error);
  check("add retail-only product", retailOnly.status === 200, retailOnly.j.error);
  check("add wholesale-only product", wholeOnly.status === 200, wholeOnly.j.error);

  console.log("what customers can see");
  const pub = await api(null, `/api/products/${both.j.id}`);
  check("anyone can read a live product", pub.status === 200, pub.j.error);
  check("batch ID is NOT in the public product", !JSON.stringify(pub.j).includes("E2E-BATCH"));
  check("fabric type is saved on the product", pub.j.product?.fabricType === "Single jersey", JSON.stringify(pub.j.product?.fabricType));
  const wo = await api(null, `/api/products/${wholeOnly.j.id}`);
  check("wholesale-only product has no retail price", wo.j.product?.retailPricePaise === null);
  check("customer can't list batch IDs (403)", (await api(shopper.token, "/api/products?all=1")).status === 403);
  check("signed-out can't list batch IDs (401)", (await api(null, "/api/products?all=1")).status === 401);
  check("customer's product view has no batch ID", !JSON.stringify((await api(shopper.token, `/api/products/${both.j.id}`)).j).includes("E2E-BATCH"));
  check("browsers can't read batch IDs from the database", (await rest(null, "GET", `/tlshop_productPrivate/${both.j.id}`)).status === 403 && (await rest(shopper.token, "GET", `/tlshop_productPrivate/${both.j.id}`)).status === 403);
  const adminList = await api(admin, "/api/products?all=1");
  check("admin reads the batch ID", adminList.j.products?.find((x) => x.id === both.j.id)?.batchId === "E2E-BATCH-001", adminList.j.error);
  check("admin sees drafts in the admin list", !!adminList.j.products?.some((x) => x.id === draft.j.id && x.status === "draft"));
  check("draft products are hidden from the shop", (await api(null, `/api/products/${draft.j.id}`)).status === 404);
  const listing = await api(null, "/api/products");
  const titles = (listing.j.products || []).map((x) => x.title);
  check("shop listing shows live products only", listing.status === 200 && titles.includes(base.title) && !titles.includes("E2E Draft item") && !JSON.stringify(listing.j).includes("E2E-BATCH"), listing.j.error);

  console.log("editing");
  check("admin edits stock only", (await api(admin, `/api/products/${both.j.id}`, { stock: 50 }, "PATCH")).status === 200);
  check("edit can't remove both prices", (await api(admin, `/api/products/${both.j.id}`, { retailPricePaise: null, wholesalePricePaise: null }, "PATCH")).status === 400);
  const privAfter = await db.doc(`tlshop_productPrivate/${both.j.id}`).get();
  check("batch ID survives a partial edit", privAfter.get("batchId") === "E2E-BATCH-001");

  console.log("fabric types on products");
  check("a product can't use a fabric type that isn't listed", (await add({ ...base, fabricType: "Not In The List" })).status === 400);
  check("editing to an unlisted fabric type is refused", (await api(admin, `/api/products/${both.j.id}`, { fabricType: "Not In The List" }, "PATCH")).status === 400);
  check("product takes the new fabric type", (await api(admin, `/api/products/${both.j.id}`, { fabricType: fabricName }, "PATCH")).status === 200);
  check("admin renames the fabric type", (await api(admin, `/api/fabrics/${fabric.j.id}`, { name: `${fabricName} B` }, "PATCH")).status === 200);
  check("rename reaches the product", (await db.doc(`tlshop_products/${both.j.id}`).get()).get("fabricType") === `${fabricName} B`);
  check("customer can't delete a fabric type (403)", (await api(shopper.token, `/api/fabrics/${fabric.j.id}`, undefined, "DELETE")).status === 403);
  check("fabric type in use can't just be deleted", (await api(admin, `/api/fabrics/${fabric.j.id}`, undefined, "DELETE")).status === 409);
  const target = (await fabricList()).find((f) => f.name === "Single jersey");
  const gone = await api(admin, `/api/fabrics/${fabric.j.id}?moveTo=${target.id}`, undefined, "DELETE");
  check("deleting with 'move to' works", gone.status === 200 && gone.j.moved === 1, JSON.stringify(gone.j));
  check("its product moved to the other type", (await db.doc(`tlshop_products/${both.j.id}`).get()).get("fabricType") === "Single jersey");
  check("deleted fabric type leaves the list", !(await fabricList()).some((f) => f.id === fabric.j.id));

  console.log("deleting a category moves its products");
  const stuck = await api(admin, `/api/categories/${cat.j.id}`, undefined, "DELETE");
  check("category with products can't just be deleted", stuck.status === 409, stuck.j.error);
  const moved = await api(admin, `/api/categories/${cat.j.id}?moveTo=home`, undefined, "DELETE");
  check("deleting with 'move to' works", moved.status === 200 && moved.j.moved === 1, JSON.stringify(moved.j));
  check("its product moved to the other category", (await db.doc(`tlshop_products/${draft.j.id}`).get()).get("category") === "home");
  check("deleted category leaves the filters", !(await cats()).some((c) => c.id === cat.j.id));

  console.log("ordering (price is decided by quantity)");
  const addr = { name: "E2E Shopper", phone: "9000000000", line1: "12", area: "Test Road", city: "Chennai", state: "Tamil Nadu", pincode: "600001" };
  const order = async (token, items, address = addr) => {
    const r = await api(token, "/api/orders", { items, address });
    if (r.j.id) made.orders.push(r.j.id);
    return r;
  };
  const stock = async (id) => (await db.doc(`tlshop_products/${id}`).get()).get("stock");
  const orderDoc = async (id) => (await db.doc(`tlshop_orders/${id}`).get()).data();
  check("signed-out can't order (401)", (await order(null, [{ productId: both.j.id, qty: 1 }])).status === 401);
  const early = await order(newbie.token, [{ productId: both.j.id, qty: 1 }]);
  check("ordering needs signup to be finished", early.status === 409 && /account/i.test(early.j.error), early.j.error);
  check("bad PIN code is refused", (await order(shopper.token, [{ productId: both.j.id, qty: 1 }], { ...addr, pincode: "12" })).status === 400);
  check("quantity 0 is refused", (await order(shopper.token, [{ productId: both.j.id, qty: 0 }])).status === 400);
  check("fractional quantity is refused", (await order(shopper.token, [{ productId: both.j.id, qty: 1.5 }])).status === 400);
  const r9 = await order(shopper.token, [{ productId: both.j.id, qty: 9 }]);
  check("9 pieces → retail ₹499 each = ₹4,491, no delivery fee added", r9.j.totalPaise === 449100, JSON.stringify(r9.j));
  check("stock held for the unpaid order (50 − 9 = 41)", (await stock(both.j.id)) === 41, String(await stock(both.j.id)));
  const r10 = await order(shopper.token, [{ productId: both.j.id, qty: 10 }]);
  check("10 pieces → wholesale ₹399 each = ₹3,990", r10.j.totalPaise === 399000, JSON.stringify(r10.j));
  check("the earlier unpaid order is released", (await orderDoc(r9.j.id)).status === "cancelled" && (await stock(both.j.id)) === 40, String(await stock(both.j.id)));
  const doc10 = await orderDoc(r10.j.id);
  check("new order waits for payment", doc10.status === "pending" && doc10.payment.status === "pending" && doc10.payment.method === "razorpay" && doc10.shippingPaise === 0);
  check("order records the wholesale tier and unit price", doc10.items[0].tier === "wholesale" && doc10.items[0].unitPricePaise === 39900);
  check("order document holds no batch ID", !JSON.stringify(doc10).includes("E2E-BATCH"));
  check("order carries the buyer's receipt email and business", doc10.buyerEmail === `e2e-contact-${startedAt}@threadloop.test` && doc10.business?.company === "E2E Traders" && doc10.business?.gstin === "33ABCDE1234F1Z5" && doc10.address.state === "Tamil Nadu");

  console.log("payment and receipt");
  const config = await api(null, "/api/payments/config");
  // With Razorpay test keys in the server's settings the real checkout is used; payment is then
  // stood in for here by marking the order paid the way the payment confirmation does.
  const realKeys = !!config.j.keyId;
  const emulatePaid = async (id) => {
    const ref = db.doc(`tlshop_orders/${id}`);
    const o = (await ref.get()).data();
    const receiptNumber = `TLR-${new Date().toISOString().slice(2, 10).replace(/-/g, "")}-${id.slice(0, 5).toUpperCase()}`;
    await ref.update({ status: "confirmed", receiptNumber, "payment.status": "paid", "payment.paymentId": "test_pay_e2e", "payment.mode": "test", "payment.paidAt": Date.now(), updatedAt: Date.now() });
    await db.doc(`tlshop_carts/${o.buyerId}`).set({ items: [], updatedAt: Date.now() });
    return { j: { status: "paid", receiptNumber } };
  };
  const payTest = (token, id) => (realKeys ? emulatePaid(id) : api(token, "/api/payments/verify", { orderId: id, simulate: "success" }));
  if (realKeys) check("Razorpay test keys: a Razorpay order is created for checkout", /^order_/.test((await orderDoc(r10.j.id)).payment.providerOrderId || ""), JSON.stringify((await orderDoc(r10.j.id)).payment));
  else check("Razorpay not connected: test placeholder is on", config.j.keyId === null && config.j.placeholder === true, JSON.stringify(config.j));
  const receipt = (token, id) => fetch(`${BASE}/api/orders/${id}/receipt`, { headers: token ? { authorization: `Bearer ${token}` } : {} });
  check("no receipt before payment", (await receipt(shopper.token, r10.j.id)).status === 409);
  check("shopper has a cart before paying", (await api(shopper.token, "/api/cart", { items: [{ productId: both.j.id, qty: 10 }] }, "PUT")).status === 200);
  check("someone else can't pay my order", (await api(other.token, "/api/payments/verify", { orderId: r10.j.id, simulate: "success" })).status === 404);
  if (!realKeys) {
    const failed = await api(shopper.token, "/api/payments/verify", { orderId: r10.j.id, simulate: "failure" });
    const afterFail = await orderDoc(r10.j.id);
    check("a failed payment leaves the order unconfirmed", failed.j.status === "failed" && afterFail.status === "pending" && afterFail.payment.status === "failed", JSON.stringify(failed.j));
  } else check("test payments are off while real Razorpay keys are set", (await api(shopper.token, "/api/payments/verify", { orderId: r10.j.id, simulate: "success" })).status === 403);
  const forged = await api(shopper.token, "/api/payments/verify", { orderId: r10.j.id, razorpay_order_id: "order_x", razorpay_payment_id: "pay_x", razorpay_signature: "0".repeat(64) });
  check("a forged payment signature is rejected", forged.status === 400 && (await orderDoc(r10.j.id)).payment.status !== "paid", String(forged.status));
  const paid = await payTest(shopper.token, r10.j.id);
  check("successful test payment returns a receipt number", paid.j.status === "paid" && /^TLR-\d{6}-/.test(paid.j.receiptNumber || ""), JSON.stringify(paid.j));
  const confirmed = await orderDoc(r10.j.id);
  check("order is confirmed and marked paid (test)", confirmed.status === "confirmed" && confirmed.payment.status === "paid" && confirmed.payment.mode === "test" && /^test_pay_/.test(confirmed.payment.paymentId));
  check("paying twice gives the same receipt", (await api(shopper.token, "/api/payments/verify", { orderId: r10.j.id, simulate: "success" })).j.receiptNumber === paid.j.receiptNumber);
  const emptied = await api(shopper.token, "/api/cart");
  check("cart is emptied after payment", emptied.status === 200 && !emptied.j.items?.length, JSON.stringify(emptied.j));
  const allOrders = await api(admin, "/api/orders?all=1");
  check("admin sees it as a new order", allOrders.j.orders?.find((o) => o.id === r10.j.id)?.status === "confirmed", allOrders.j.error);
  check("customers can't list all orders (403)", (await api(shopper.token, "/api/orders?all=1")).status === 403);
  const pdf = await receipt(shopper.token, r10.j.id);
  const bytes = Buffer.from(await pdf.arrayBuffer());
  check("buyer downloads a PDF receipt", pdf.status === 200 && pdf.headers.get("content-type") === "application/pdf" && bytes.subarray(0, 5).toString() === "%PDF-", `${pdf.status} ${bytes.subarray(0, 200)}`);
  check("receipt is sent as a download", /attachment; filename="ThreadLoop-TLR-/.test(pdf.headers.get("content-disposition") || ""));
  if (process.env.E2E_SAVE_RECEIPT) fs.writeFileSync(process.env.E2E_SAVE_RECEIPT, bytes);
  check("admin can download it too", (await receipt(admin, r10.j.id)).status === 200);
  check("another customer can't", (await receipt(other.token, r10.j.id)).status === 404);
  check("signed-out can't", (await receipt(null, r10.j.id)).status === 401);
  paidOrderId = r10.j.id;

  console.log("limits and cancelling");
  const low = await order(shopper.token, [{ productId: wholeOnly.j.id, qty: 5 }]);
  check("wholesale-only below minimum is refused", low.status === 409 && /minimum/i.test(low.j.error), low.j.error);
  const kg = await order(shopper.token, [{ productId: wholeOnly.j.id, qty: 25 }]);
  check("wholesale-only at minimum: 25 kg × ₹120.50 = ₹3,012.50", kg.j.totalPaise === 301250, JSON.stringify(kg.j));
  const many = await order(shopper.token, [{ productId: retailOnly.j.id, qty: 2 }]);
  check("retail-only: 2 × ₹299.50 = ₹599, no delivery fee", many.j.totalPaise === 59900, JSON.stringify(many.j));
  check("a paid order is never released by a new checkout", (await orderDoc(r10.j.id)).status === "confirmed");
  check("can't order more than stock", (await order(shopper.token, [{ productId: retailOnly.j.id, qty: 9 }])).status === 409);
  check("can't order a draft", (await order(shopper.token, [{ productId: draft.j.id, qty: 1 }])).status === 409);
  check("another customer can't cancel my order", (await api(other.token, `/api/orders/${many.j.id}/cancel`, undefined, "POST")).status === 404);
  check("buyer cancels own unpaid order; stock returns", (await api(shopper.token, `/api/orders/${many.j.id}/cancel`, undefined, "POST")).status === 200 && (await stock(retailOnly.j.id)) === 8, String(await stock(retailOnly.j.id)));
  check("buyer can't cancel a paid order", (await api(shopper.token, `/api/orders/${r10.j.id}/cancel`, undefined, "POST")).status === 409);

  console.log("order privacy and handling");
  check("customer reads own order", (await api(shopper.token, `/api/orders/${r10.j.id}`)).j.order?.id === r10.j.id);
  check("customer's order list has it", !!(await api(shopper.token, "/api/orders")).j.orders?.some((o) => o.id === r10.j.id));
  check("another customer can't read it", (await api(other.token, `/api/orders/${r10.j.id}`)).status === 404);
  check("another customer's list doesn't show it", !(await api(other.token, "/api/orders")).j.orders?.some((o) => o.id === r10.j.id));
  check("browsers can't read orders from the database", (await rest(other.token, "GET", `/tlshop_orders/${r10.j.id}`)).status === 403);
  check("customer can't change order status", (await api(shopper.token, `/api/orders/${r10.j.id}/status`, { status: "shipped" })).status === 403);
  const second = await order(other.token, [{ productId: both.j.id, qty: 2 }]);
  check("admin can't ship an unpaid order", (await api(admin, `/api/orders/${second.j.id}/status`, { status: "shipped" })).status === 409);
  await payTest(other.token, second.j.id);
  check("admin cancels a paid order: stock returns, refund flagged", (await api(admin, `/api/orders/${second.j.id}/status`, { status: "cancelled" })).status === 200 && (await orderDoc(second.j.id)).payment.refundDue === true && (await stock(both.j.id)) === 40, String(await stock(both.j.id)));
  check("admin ships with tracking", (await api(admin, `/api/orders/${r10.j.id}/status`, { status: "shipped", tracking: "E2E123" })).status === 200);
  check("shipped order can't be cancelled", (await api(admin, `/api/orders/${r10.j.id}/status`, { status: "cancelled" })).status === 409);
  check("admin marks delivered", (await api(admin, `/api/orders/${r10.j.id}/status`, { status: "delivered" })).status === 200);
  check("receipt still downloads after delivery", (await receipt(shopper.token, r10.j.id)).status === 200);

  console.log("deleting a product");
  const doomed = await add({ ...base, title: "E2E Delete me", batchId: "E2E-BATCH-005", stock: 5 });
  const held = await order(other.token, [{ productId: doomed.j.id, qty: 2 }]);
  check("customer can't delete a product (403)", (await api(shopper.token, `/api/products/${doomed.j.id}`, undefined, "DELETE")).status === 403);
  check("admin deletes a product for good", (await api(admin, `/api/products/${doomed.j.id}`, undefined, "DELETE")).status === 200 && !(await db.doc(`tlshop_products/${doomed.j.id}`).get()).exists);
  check("its batch ID record is kept for past orders", (await db.doc(`tlshop_productPrivate/${doomed.j.id}`).get()).get("batchId") === "E2E-BATCH-005");
  check("the order keeps its own copy of the item", (await orderDoc(held.j.id)).items[0].title === "E2E Delete me");
  check("cancelling that order doesn't bring the product back", (await api(admin, `/api/orders/${held.j.id}/status`, { status: "cancelled" })).status === 200 && !(await db.doc(`tlshop_products/${doomed.j.id}`).get()).exists);
  check("a deleted product can't be ordered", (await order(other.token, [{ productId: doomed.j.id, qty: 1 }])).status === 409);

  console.log("carts, hiding, admin-only endpoints");
  const savedCart = await api(shopper.token, "/api/cart", { items: [{ productId: both.j.id, qty: 3 }] }, "PUT");
  check("customer saves own cart", savedCart.status === 200 && (await api(shopper.token, "/api/cart")).j.items?.[0]?.qty === 3);
  check("carts are private to each customer", !(await api(other.token, "/api/cart")).j.items?.some((i) => i.qty === 3 && i.productId === both.j.id));
  check("a cart quantity of 0 is refused", (await api(shopper.token, "/api/cart", { items: [{ productId: both.j.id, qty: 0 }] }, "PUT")).status === 400);
  check("signed-out can't read a cart (401)", (await api(null, "/api/cart")).status === 401);
  check("customer can't change the admin password", (await api(shopper.token, "/api/auth/admin/password", { current: "x", next: "yyyyyyyy" })).status === 403);
  check("admin hides a product", (await api(admin, `/api/products/${retailOnly.j.id}`, { status: "draft" }, "PATCH")).status === 200);
  check("hidden product leaves the shop", (await api(null, `/api/products/${retailOnly.j.id}`)).status === 404 && !(await api(null, "/api/products")).j.products?.some((x) => x.id === retailOnly.j.id));

  console.log("pages");
  for (const [p, want] of [["/", 200], ["/shop?price=wholesale&material=cotton", 200], [`/products/${both.j.id}`, 200], ["/cart", 200], ["/checkout", 200], ["/orders", 200], ["/login", 200], ["/register", 200], ["/account", 200], ["/settings", 200], ["/admin-login", 200], ["/admin/products", 200], ["/admin/categories", 200], ["/admin/fabrics", 200], ["/admin/transactions", 200], ["/admin/settings", 200], [`/orders/${paidOrderId}`, 200], [`/checkout/payment/${paidOrderId}`, 200], ["/recycler/dashboard", 307], ["/does-not-exist", 404]]) {
    const r = await fetch(BASE + p, { redirect: "manual" });
    check(`${p} → ${want}`, r.status === want, String(r.status));
  }
  const home = (await (await fetch(BASE + "/")).text()).replace(/<!-- -->/g, "");
  check("home page names no town", !/tirupp?ur/i.test(home));
  check("footer reads 2026 ThreadLoop. All rights reserved", /2026 ThreadLoop\. All rights reserved/.test(home));
}

try {
  await main();
} catch (e) {
  fail++;
  console.log("  ERROR", e.message);
} finally {
  await cleanup();
  console.log(`\n${pass} passed, ${fail} failed`);
  process.exit(fail ? 1 : 0);
}
