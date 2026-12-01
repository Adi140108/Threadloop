<div align="center">

# ThreadLoop

**Textile waste, weighed, recycled and traced.**

A closed-loop platform that buys kilo-level textile waste from small garment units at a fair price, pools it by area until it's worth a recycler's truck, verifies every pickup by QR, and sells the recycled products on a shop where each item traces back to the waste it came from.

Team **Merge_chaos** · Team ID `26NGB20074` · Next Gen Build-a-thon

![Status](https://img.shields.io/badge/status-in%20development-1E9E5E)
![Next.js](https://img.shields.io/badge/Next.js-App%20Router-0F1A14)
![Firebase](https://img.shields.io/badge/Firebase-Firestore%20%2B%20Auth-E8A317)
![SDG 12](https://img.shields.io/badge/SDG-12%20Responsible%20Consumption-BF8B2E)

</div>

---

## The problem

Small garment units, stitching units and tailors in Tiruppur produce textile waste every day: cut pieces, clips, defective pieces and unsold dead stock. Each unit makes **kilos, not tonnes**.

Recyclers only buy sorted material in bulk minimum quantities, and one trip for 30–50 kg costs more than the waste is worth. So the waste gets **burnt, dumped with garbage or given away free**, with no weighing, no payment and no record.

On our field visit to a garment unit in T.N.K Puram, Tiruppur (28 Nov 2026), we saw exactly this: dead stock, multi-colour cut pieces mixed with plastic and cardboard, and waste blocking storage. It was being dumped, burnt or given away.

## Our solution

ThreadLoop is a website plus a companion mobile app that:

1. **Buys waste at a fair, transparent per-kg rate.** The manufacturer takes a photo, picks the fabric and enters a weight. The price is shown and locked before pickup.
2. **Pools small lots by area.** Pickups in the same ~5 km area and category add up until they reach a recycler's minimum lot. Then one vehicle goes.
3. **Verifies every pickup with a QR scan.** Our collector scans the unit's QR, re-weighs and checks the fabric on the spot. The final price uses the verified weight.
4. **Delivers to verified recyclers** with free capacity, and sends wearable dead stock to **NGOs**.
5. **Sells the recycled products and yarn on our own shop.** Every product shows exactly which waste it came from, on a public trace page and a QR on the product tag.

The shop is what makes this trustworthy: it proves the waste became a real product instead of being dumped again. It also gives the platform a revenue model (commission on product sales plus a margin on waste).

### What makes it different

- **We take the small pieces too.** Cut pieces and clips, not just rejected fabric or dead stock.
- **Area pooling** makes kilo-level lots worth collecting.
- **QR-verified weighing** makes pricing fair and hard to cheat.
- **Every product traces back** to its waste: product → batch → lot → pickups.

No single competitor combines all four. See [Competitors](#competitors).

---

## How the loop works

```mermaid
flowchart LR
    M[Manufacturer<br/>sells waste] -->|QR-verified pickup| C[Collector]
    C --> P[Area pool<br/>≥ recycler minimum]
    P -->|gate scan| L[Recycler<br/>lot]
    L --> B[Output batch<br/>yarn / fabric / product]
    B --> S[Shop<br/>traceable product]
    S --> U[Buyer scans tag<br/>→ trace page]
    M -.->|dead stock| N[NGO donation]
    B -.->|recycled yarn| M
```

| # | Step | What happens |
|---|---|---|
| 1 | **Sell waste** | The manufacturer uploads 1–3 photos. Gemini says only *sorted* or *mixed*. The manufacturer picks the fabric type and enters kg. The server computes the price and locks the rate. A QR is issued. |
| 2 | **Pool** | The pickup joins the open pool for its area and category. When the pool reaches the minimum lot of a matching recycler with free capacity, it becomes **ready**. |
| 3 | **Dispatch** | Admin assigns a recycler and a collector. OSRM orders the stops. |
| 4 | **Verify** | The collector scans the QR, re-weighs, and confirms the fabric and sorting. Final price = verified kg × locked rate. The payout is recorded. |
| 5 | **Lot** | At the recycler's gate, the pool QR is scanned and the kg received is entered. A lot is created that links all its pickups. |
| 6 | **Batch** | The recycler records the output (yarn, fabric or product) and which lots it used, plus rejects and where they went. |
| 7 | **Sell** | Products are listed from batches. Admin approves them. The shop shows a trace card. |
| 8 | **Buy & trace** | The buyer pays (Razorpay test mode in the demo). The tag QR opens `/trace/{id}`. |
| 9 | **Audit** | A monthly mass balance per recycler compares kg in with kg out + rejects. A mismatch raises a flag and lowers the recycler's green score. |

### Pricing (example rates, editable by admin)

| Category | When | ₹ / kg |
|---|---|---|
| Unsorted | Gemini says mixed, **or** confidence < 0.6, **or** fabric is "Other" | 22 |
| Sorted, natural | Sorted **and** cotton or viscose | 40 |
| Sorted, synthetic | Sorted **and** polyester or cotton-poly | 25 |

The rate is locked at booking. A collector can downgrade *sorted → unsorted* but never upgrade without admin. All money is stored as integer paise.

> **Why Gemini doesn't identify the fabric:** published tests show fabric is the hardest attribute for vision models (Gemini 2.0 Flash: 34–63% F1, arXiv 2507.09950), and our own phone-camera tests reached only 22–30%. So the manufacturer selects the fabric and the collector verifies it. A handheld NIR fabric scanner is on the roadmap.

---

## Who uses it

| Role | Who | What they do |
|---|---|---|
| **Manufacturer** | Garment units, stitching units, tailors | Sell waste, book pickups, show the QR, track earnings, donate dead stock, optionally sell products made with recycled yarn |
| **Recycler** | Textile recycling and spinning units | Set materials, capacity and minimum lot; accept pools; gate-scan lots; record batches; list products; see mass balance |
| **NGO** | Charitable organisations | Register clothing needs, accept donations, confirm receipt |
| **Buyer** | Shoppers, brands, garment units buying yarn | Browse, cart, checkout, order history, trace products |
| **Collector** | Our field staff | See the assigned route, scan QR codes, verify kg and fabric, close pickups |
| **Admin** | Us | Verify users, set rates, manage pools and dispatch, approve products, see orders, audits and reports |

Recyclers and NGOs are approved by admin after document checks (pollution-control consent, GST, optional GRS certificate).

---

## Tech stack (free tiers only)

| Layer | Choice |
|---|---|
| Website | **Next.js** (App Router, TypeScript) on **Vercel**, **Tailwind CSS** |
| Mobile app | **Flutter** (Android first), for camera capture and QR scanning in the field |
| API | Next.js route handlers in `/app/api` with the Firebase Admin SDK |
| Database | **Cloud Firestore** (Spark plan) |
| Auth | Firebase Auth (email + Google); phone OTP through an Indian OTP provider bridged with Firebase custom tokens |
| Images | **Cloudinary** (signed uploads, `f_auto,q_auto`) |
| Documents & PDFs | **Backblaze B2** through its S3 API (private bucket, presigned URLs) |
| Vision | **Gemini API** (`@google/genai`), sorted vs mixed only |
| Maps & routing | OpenStreetMap tiles (Leaflet) + **OSRM** |
| Payments | **Razorpay** (test mode) with webhook signature checks |
| Notifications | Firebase Cloud Messaging |
| QR | `qrcode` (generate), `html5-qrcode` (web scan), `mobile_scanner` (Flutter) |
| PDF | `pdf-lib` on the server (donation receipts, reports) |

### Architecture

```mermaid
flowchart TB
    subgraph Clients
        W[Website · Next.js on Vercel<br/>shop · sell waste · portals · admin]
        A[Mobile app · Flutter<br/>manufacturer · collector]
    end
    subgraph API["Vercel route handlers /api/*"]
        R[auth · scan · price · pickups · pools · dispatch<br/>verify · lots · batches · products · checkout · trace]
    end
    W --> R
    A --> R
    R --> FS[(Firestore)]
    R --> FA[Firebase Auth]
    R --> G[Gemini]
    R --> CL[Cloudinary]
    R --> B2[Backblaze B2]
    R --> O[OSRM]
    R --> RZ[Razorpay]
    R --> FCM[FCM]
```

- Every API call sends the Firebase ID token. The server verifies it and checks the role claim.
- Clients read their own data straight from Firestore. **Every state change that matters (price, verification, pooling, lot receipt, batch, order) is written by the server**, never by the client.
- Secrets live only on the server, never in client code or git.
- Background jobs (pool expiry, monthly mass balance, impact snapshots) run on Vercel Cron.

---

## Project structure (planned)

```
threadloop/
├── web/                         # Next.js (App Router, TS, Tailwind)
│   ├── app/
│   │   ├── (public)/  shop/  trace/[id]/  sell-waste/
│   │   ├── dashboard/{manufacturer,recycler,ngo}/
│   │   ├── collector/  admin/
│   │   └── api/**/route.ts
│   ├── lib/        # firebase, auth, pricing, pooling, qr, trace, osrm, gemini,
│   │               # cloudinary, b2, razorpay, impact, validators (zod)
│   ├── components/ # ui/ (generic) and loop/ (WeighSlip, PoolBar, TraceThread …)
│   ├── scripts/seed.ts
│   ├── firestore.rules  firestore.indexes.json  vercel.json
├── mobile/                      # Flutter app (P1)
├── DESIGN.md                    # design system
├── DECISIONS.md                 # choices made during the build
└── README.md
```

---

## Getting started

> The codebase is being built now. These steps describe the setup once `web/` lands.

**Prerequisites:** Node.js 20+, a Firebase project (Spark plan), and free accounts for Cloudinary, Backblaze B2, Gemini API and Razorpay (test mode).

```bash
git clone https://github.com/Adi140108/Threadloop.git
cd Threadloop/web
npm install
cp .env.example .env.local   # fill in the values below
npm run seed                 # demo data: admin, collector, 3 units, recycler, NGO, rates
npm run dev                  # http://localhost:3000
```

### Environment variables

Client-safe values start with `NEXT_PUBLIC_`. **Never commit `.env.local`.**

| Group | Variables |
|---|---|
| Firebase (client) | `NEXT_PUBLIC_FIREBASE_API_KEY`, `NEXT_PUBLIC_FIREBASE_AUTH_DOMAIN`, `NEXT_PUBLIC_FIREBASE_PROJECT_ID`, `NEXT_PUBLIC_FIREBASE_APP_ID`, `NEXT_PUBLIC_FIREBASE_VAPID_KEY` |
| Firebase (server) | `FIREBASE_SERVICE_ACCOUNT_JSON` |
| Phone OTP | `OTP_PROVIDER_API_KEY`, `OTP_PROVIDER_BASE_URL`, `OTP_DEV_BYPASS` |
| Gemini | `GEMINI_API_KEY`, `GEMINI_MODEL` |
| Cloudinary | `NEXT_PUBLIC_CLOUDINARY_CLOUD_NAME`, `CLOUDINARY_API_KEY`, `CLOUDINARY_API_SECRET` |
| Backblaze B2 | `B2_KEY_ID`, `B2_APP_KEY`, `B2_BUCKET`, `B2_REGION`, `B2_ENDPOINT` |
| Razorpay | `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `RAZORPAY_WEBHOOK_SECRET`, `NEXT_PUBLIC_RAZORPAY_KEY_ID` |
| Routing | `OSRM_BASE_URL` (default `https://router.project-osrm.org`) |
| App | `QR_SECRET`, `CRON_SECRET`, `COMMISSION_PCT=10`, `MASS_BALANCE_LOSS_PCT=20` |

---

## Demo (3 minutes)

The seed script loads 1 admin, 1 collector, 3 manufacturers in the same area, 1 approved recycler (minimum lot 100 kg), 1 NGO, rates, fabric types, and one product with a full trace.

1. **Manufacturer A** books 40 kg of mixed cotton cut pieces → **₹880** at ₹22/kg.
2. **B and C** book 35 kg each → the pool reaches **110 kg** → **ready**.
3. **Admin** assigns the recycler and collector → the route appears.
4. **Collector** scans A's QR and enters 38 kg → final **₹836**.
5. **Recycler** scans the pool QR at the gate → lot of **108 kg** → batch: **90 kg** recycled yarn + **12 kg** reject → lists a "Recycled cotton throw".
6. **Admin** approves → the shop shows the product → the trace page opens from the QR: waste kg, 3 contributing units, timeline → **buy** with a Razorpay test card.

---

## Roadmap

| Phase | Scope | Done when |
|---|---|---|
| **P0 · core loop** | Auth and roles · rates and fabric seeds · pickup wizard with Gemini scan, price and QR · pooling · admin assign · collector QR verify · recycler gate scan → lot · batch · product listing + approval · shop list/detail with trace card · `/trace` page | The seeded demo runs end to end with correct prices and a trace page showing the right total kg. Unauthorised role calls return 403. |
| **P1 · commerce & trust** | Cart + Razorpay checkout + webhook · orders · payouts ledger · mass balance + green score + cron · donations + NGO + receipt PDF · push notifications · yarn wholesale · Flutter app · `/impact` page | A test payment marks an order paid exactly once. A mass-balance flag appears for > 20% unexplained loss. A donation receipt downloads from B2. |
| **P2 · later** | Multilingual UI (Tamil, Hindi) · handheld NIR fabric scanner · CSR/ESG reports · split payouts · shipping integration · reviews · offline capture | — |

---

## Impact: UN Sustainable Development Goals

Every impact claim maps to a number the app computes, so it is measured, not assumed.

| SDG target | How ThreadLoop helps | Metric in the app |
|---|---|---|
| **12.5** Reduce waste through recycling and reuse | Collects kilo-level waste that is otherwise burnt or dumped; dead stock goes to NGOs | `kgCollected`, `kgRecycled`, recycling rate, `kgReused` |
| **12.2** Efficient use of natural resources | Recycled fibre and yarn replace new fibre | `kgRecycledFibreSold` |
| **11.6** Reduce cities' environmental impact (air quality, waste) | Moves waste out of open burning into a tracked chain | `kgDivertedFromBurningDumping` |
| **8.4** Resource efficiency | Pooling cuts transport per kg | `truckKmSaved`, `kgPerTrip` |
| **8.3** Support micro and small enterprises | Fair per-kg price, digital records, collector jobs | `paidToUnitsPaise`, `activeUnits` |
| **12.6** Sustainability reporting | Every unit and recycler gets a downloadable waste report | `reportsGenerated` |
| **9.4** Sustainable, efficient industry | Steady supply matched to recycler capacity; mass balance tracks process loss | capacity utilisation, `avgLossPct` |
| **12.4** Sound management of all wastes | Rejects must be declared with their destination | % of reject kg with a declared destination |

SDG 13 (Climate Action) is an indirect benefit and is not claimed as a target.

---

## Competitors

ThreadLoop spans two markets: moving waste from generators to recyclers, and selling recycled products to buyers. Most players cover one part of one market.

| Capability | Scrap traders | MuddleArt | Reverse Resources | Recykal | Brown Living | **ThreadLoop** |
|---|:-:|:-:|:-:|:-:|:-:|:-:|
| Serves small units at kilo level | ✓ | — | — | Partly | — | ✓ |
| Transparent per-kg rate before pickup | — | — | — | Partly | — | ✓ |
| Area pooling to reach recycler minimum | — | — | — | — | — | ✓ |
| QR-verified weighing at pickup | — | — | — | — | — | ✓ |
| Recycler capacity / minimum matching | — | ✓ | ✓ | ✓ | — | ✓ |
| Digital traceability of waste | — | Partly | ✓ | ✓ | — | ✓ |
| Dead stock → NGO lane | — | — | — | — | — | ✓ |
| Consumer shop for recycled products | — | — | — | Partly | ✓ | ✓ |
| Product page traces back to the waste | — | — | Partly | — | — | ✓ |

*Based on public information as of Dec 2026. ✓ = clearly offered · Partly = partially or for other materials · — = no public evidence.*

---

## Design

The design system lives in **[DESIGN.md](DESIGN.md)**:
- a white + green base with forest, mint and greige bands
- **one dye colour per fabric** (cotton indigo, polyester coral, viscose turmeric, blend plum, other slate)
- Archivo Expanded headlines with Geist and Geist Mono
- three signature patterns: the **Weigh slip**, the **Pool bar** and the **Trace thread**

## Security & privacy

- Firebase ID tokens on every API call; roles come from server-set custom claims.
- Server-only fields are protected by Firestore rules; only the Admin SDK can write them.
- QR tokens are HMAC-signed and single-use. Razorpay webhooks are signature-verified.
- Rate limits on the OTP and scan endpoints.
- **Manufacturer names and addresses are never shown publicly.** Trace pages show counts only.
- Phone numbers are masked in logs. The B2 bucket is private, and Cloudinary uploads are signed.

---

## Team

**Merge_chaos** · Team ID `26NGB20074` · Next Gen Build-a-thon, 2026

Built in Tiruppur, for Tiruppur's small garment units.
