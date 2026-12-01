import "server-only";

export interface PinResult {
  city: string;
  state: string;
  /** "indiapost" is a real match; "range" means only the state could be guessed from the number. */
  source: "indiapost" | "range";
}

/** First two digits of an Indian PIN code → state. Used only when the lookup service can't answer. */
const STATE_BY_PREFIX: [number, number, string][] = [
  [11, 11, "Delhi"], [12, 13, "Haryana"], [14, 16, "Punjab"], [17, 17, "Himachal Pradesh"], [18, 19, "Jammu and Kashmir"],
  [20, 28, "Uttar Pradesh"], [30, 34, "Rajasthan"], [36, 39, "Gujarat"], [40, 44, "Maharashtra"], [45, 48, "Madhya Pradesh"],
  [49, 49, "Chhattisgarh"], [50, 50, "Telangana"], [51, 53, "Andhra Pradesh"], [56, 59, "Karnataka"], [60, 64, "Tamil Nadu"],
  [67, 69, "Kerala"], [70, 74, "West Bengal"], [75, 77, "Odisha"], [78, 78, "Assam"], [80, 85, "Bihar"],
];

const cache = new Map<string, PinResult>();

/** City (district) and state for a PIN code, from India Post's public lookup (api.postalpincode.in). */
export async function lookupPincode(pin: string): Promise<PinResult> {
  const known = cache.get(pin);
  if (known) return known;
  try {
    const r = await fetch(`https://api.postalpincode.in/pincode/${pin}`, { signal: AbortSignal.timeout(6000), cache: "no-store" });
    const [data] = (await r.json()) as [{ PostOffice?: { District?: string; State?: string }[] }];
    const office = data?.PostOffice?.[0];
    if (office?.District && office.State) {
      const found: PinResult = { city: office.District, state: office.State, source: "indiapost" };
      cache.set(pin, found);
      return found;
    }
  } catch {
    // Service down or slow: fall through to the state guess.
  }
  const two = Number(pin.slice(0, 2));
  return { city: "", state: STATE_BY_PREFIX.find(([a, b]) => two >= a && two <= b)?.[2] || "", source: "range" };
}
