import "server-only";
import { COL, type CustomerProfile, type ProfileInput } from "@threadloop/shared";
import { adminDb } from "@/lib/firebase/admin";

const ref = (uid: string) => adminDb().collection(COL.customers).doc(uid);

export async function getProfile(uid: string): Promise<CustomerProfile | null> {
  return ((await ref(uid).get()).data() as CustomerProfile | undefined) ?? null;
}

/** A customer is "registered" with the shop once this exists. */
export async function saveProfile(uid: string, input: ProfileInput): Promise<CustomerProfile> {
  const now = Date.now();
  const business = input.business && (input.business.company || input.business.gstin) ? input.business : null;
  const profile: CustomerProfile = {
    name: input.name,
    phone: input.phone,
    email: input.email,
    address: input.address,
    business,
    createdAt: (await getProfile(uid))?.createdAt ?? now,
    updatedAt: now,
  };
  await ref(uid).set(profile);
  return profile;
}
