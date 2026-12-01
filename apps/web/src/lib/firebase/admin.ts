import "server-only";
import fs from "node:fs";
import path from "node:path";
import { applicationDefault, cert, getApps, initializeApp, type App } from "firebase-admin/app";
import { getAuth } from "firebase-admin/auth";
import { getFirestore } from "firebase-admin/firestore";

/**
 * Admin SDK. Credentials, in order:
 * 1. FIREBASE_CLIENT_EMAIL + FIREBASE_PRIVATE_KEY (Vercel / hosted)
 * 2. FIREBASE_SERVICE_ACCOUNT_PATH or SHOP_SERVICE_ACCOUNT_PATH (a key file, gitignored; the second
 *    name exists because Firebase Functions reserve names starting with FIREBASE_)
 * 3. On Google Cloud (Firebase Hosting + Functions), the service account the function runs as
 */
function init(): App {
  const existing = getApps()[0];
  if (existing) return existing;
  const projectId = process.env.FIREBASE_PROJECT_ID || process.env.NEXT_PUBLIC_FIREBASE_PROJECT_ID;
  const email = process.env.FIREBASE_CLIENT_EMAIL;
  const key = process.env.FIREBASE_PRIVATE_KEY?.replace(/\\n/g, "\n");
  if (email && key) {
    return initializeApp({ credential: cert({ projectId, clientEmail: email, privateKey: key }), projectId });
  }
  const p = process.env.FIREBASE_SERVICE_ACCOUNT_PATH || process.env.SHOP_SERVICE_ACCOUNT_PATH;
  if (p) {
    // Local-only key file; the ignore comment stops the build from tracing the whole project because of it.
    const full = path.isAbsolute(p) ? p : path.join(/*turbopackIgnore: true*/ process.cwd(), p);
    if (fs.existsSync(full)) {
      const sa = JSON.parse(fs.readFileSync(full, "utf8"));
      return initializeApp({ credential: cert(sa), projectId: sa.project_id || projectId });
    }
  }
  if (process.env.K_SERVICE || process.env.FUNCTION_TARGET) return initializeApp({ credential: applicationDefault(), projectId });
  throw new AdminNotConfigured();
}

export class AdminNotConfigured extends Error {
  constructor() {
    super(
      "Server is missing its Firebase key. Download it from Firebase console → Project settings → Service accounts and save it as apps/web/service-account.json.",
    );
  }
}

let _db: ReturnType<typeof getFirestore> | null = null;
export function adminDb() {
  if (!_db) {
    _db = getFirestore(init());
    try {
      _db.settings({ ignoreUndefinedProperties: true });
    } catch {
      // The dev server's hot reload reloads this file but keeps the same Firestore, already set up.
    }
  }
  return _db;
}
export function adminAuth() {
  return getAuth(init());
}
