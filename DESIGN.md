# ThreadLoop Design System · v3

> How ThreadLoop looks, feels, moves and reads, across the shop, the portals, the collector app and admin.
> Product rules live in `ThreadLoop_Build_Spec.pdf`. This file covers design only.
> v3.0 · 1 Dec 2026 · Team Merge_chaos · replaces v2 (plain white + green) and v1 (navy/orange)

**What changed from v2:**
- **More colour, with meaning.** Each fabric type now has its own dye colour, so the same colour follows a fabric from photo to pickup to pool to product.
- **Real backgrounds.** Pages are built from full-width bands: deep forest, mint, greige and white, instead of one plain white page.
- **A display face with character.** Archivo Expanded for headlines; Geist and Geist Mono stay for UI and numbers.
- **A signature motion:** a closed loop in the hero (cut pieces → yarn → fabric → products) that can be tapped and dragged.

---

## 1. Direction

**One line:** a textile mill floor, cleaned up. Deep green walls, white tables, coloured yarn cones, and numbers you can trust.

ThreadLoop has two audiences. Garment units want to know *how much they'll get*. Shoppers want to know *where the product came from*. Both are answered with numbers, and the colour tells you *which fabric* you're looking at.

### Principles

| | Principle | In practice |
|---|---|---|
| 1 | **The number is the interface** | "38.0 kg · ₹836" is the largest thing on a working screen, in mono. |
| 2 | **Colour means fabric** | Indigo is always cotton, coral always polyester. Colour is never random decoration. |
| 3 | **Bands, not boxes** | Group content with full-width background bands and hairlines. Use cards only for things you tap or move. |
| 4 | **One action colour per surface** | Green on light bands, mint on dark bands. One filled button per screen. |
| 5 | **Show the work** | Every price shows its sum; every product shows its waste trail. |
| 6 | **Built for a ₹8,000 phone** | Big targets, 16 px minimum on field screens, light pages, works in sunlight. |

### Things that make UI look generated (avoid)
- Uppercase eyebrow labels on every heading
- Every block in a rounded card with a shadow
- Emoji as icons; leaves, globes, recycling arrows
- Purple/blue gradient heroes; centred everything; three equal feature cards
- Colour used only to decorate, with no meaning behind it
- Copy like "seamless", "eco-friendly", "revolutionising"

---

## 2. Colour

### 2.1 Core

| Token | Hex | Role |
|---|---|---|
| `forest-900` | `#0B3D2A` | **Dark band.** Hero, the field-tools band, footer, admin sidebar |
| `forest-800` | `#0E5233` | Hover for primary buttons; raised surfaces on forest |
| `green-700` | `#11643E` | **Primary action on light bands.** Buttons, links, focus ring |
| `green-600` | `#178A52` | Icons, trace nodes, chart lines |
| `green-500` | `#1E9E5E` | Fills only (progress, success dots). Never behind text |
| `mint-300` | `#9BE3B8` | **Primary action on dark bands.** Highlights and links on forest |
| `mint-100` | `#D5EEDD` | Selected chips and rows |
| `mint-50` | `#EAF6EE` | **Light band.** Shop band, success banners, soft notes |
| `greige` | `#F2EFE6` | **Warm band.** Unbleached-cotton colour. Impact and story sections |
| `paper` | `#F6F7F4` | App background (portals, admin), table headers |
| `white` | `#FFFFFF` | Cards, sheets, inputs, product pages |
| `line` | `#E3E7E2` | Hairlines |
| `line-strong` | `#8A948D` | Input borders |
| `ink` | `#0F1A14` | Text on light |
| `muted` | `#56625B` | Secondary text on light |
| `mist` | `#A9C7B6` | Secondary text on forest |

### 2.2 Dye colours: one per fabric

These come from the dyed yarn cones in textile mills. They are used **only** to mean a fabric type, everywhere: choice chips, pool segments, fabric-mix bars, chart series, map pins and product filters.

| Fabric | Dye | Fill | Text (on tint) | Tint |
|---|---|---|---|---|
| Cotton | Indigo | `#3B5BA9` | `#2C4583` | `#E9EEFA` |
| Polyester | Coral | `#E0573B` | `#A93A22` | `#FDECE6` |
| Viscose | Turmeric | `#E8A317` | `#7A5200` | `#FDF3DA` |
| Cotton-poly blend | Plum | `#8E4C8F` | `#713A72` | `#F5EAF5` |
| Other / mixed | Slate | `#6B7280` | `#4A5560` | `#EEF0EE` |

- A **fabric chip** = tint background + text colour + a 8 px fill dot.
- A **fabric segment** (pool bar, mix bar, chart) = the fill colour, always with a label or legend next to it.
- Turmeric and coral fills are too light to carry white text (2.2:1 and 3.8:1). **Never put text on a dye fill.**

### 2.3 Status colours

| Token | Text | Background | Used for |
|---|---|---|---|
| `ok` | `#11643E` | `#EAF6EE` | Collected, paid, live, delivered |
| `progress` | `#2F4E8C` | `#EAF0FA` | Pooled, on the way, shipped |
| `attention` | `#8A5300` | `#FFF3D9` | Ready to dispatch, in review, weight mismatch |
| `problem` | `#B42318` | `#FDECEA` | Rejected, failed, mass-balance flag |
| `idle` | `#4A5560` | `#EEF0EE` | Booked, draft, closed |

Status chips are square-cornered (radius 4) and fabric chips are pills (radius 999), so the two never get confused.

### 2.4 Contrast (checked)

| Pair | Ratio |
|---|---|
| White on `forest-900` | 12.2:1 ✅ |
| `mint-300` on `forest-900` | 8.2:1 ✅ |
| `mist` on `forest-900` | 6.7:1 ✅ |
| White on `green-700` | 7.2:1 ✅ |
| `forest-900` on `mint-300` (button on dark) | 8.2:1 ✅ |
| `ink` on `greige` / `mint-50` | 15.5 / 16.1:1 ✅ |
| `muted` on `greige` / `mint-50` | 5.6 / 5.7:1 ✅ |
| Dye text on dye tint (all five) | 5.5 – 7.9:1 ✅ |
| White on turmeric / coral fill | 2.2 / 3.8:1 ❌ never |

### 2.5 Band system (backgrounds)

Pages are a stack of full-width bands. Each band has one job and one background:

| Band | Background | Text | Action colour | Typical use |
|---|---|---|---|---|
| **Forest** | `forest-900` + weave texture | white / `mist` | `mint-300` | Home hero, "how it works", field tools, footer |
| **Mint** | `mint-50` + knit texture | `ink` / `muted` | `green-700` | Shop listings, product trace, success screens |
| **Greige** | `greige` | `ink` / `muted` | `green-700` | Impact, stories, about |
| **White** | `white` | `ink` / `muted` | `green-700` | Product pages, forms, checkout |
| **Paper** | `paper` | `ink` / `muted` | `green-700` | Dashboards and admin |

**Textures** are drawn in CSS, so they cost nothing to load. Keep them at 3–5% opacity; they should only be noticed on a second look.
- *Weave* (forest): two crossing `repeating-linear-gradient`s, 1 px lines every 6 px, white at 3%.
- *Knit* (mint): a small chevron SVG pattern, `green-700` at 5%.

Rules: never put two dark bands next to each other, and give a long page no more than 3 forest bands. The checkout, forms and collector app stay on white/paper (no textures, maximum clarity).

---

## 3. Typography

| Role | Family | Settings |
|---|---|---|
| **Display** (hero, section titles, product names on the shop) | **Archivo**, expanded | width 118%, weight 700–800, tracking −0.02em |
| UI and body | **Geist** | 400, 500, 600 |
| Numbers, weights, prices, IDs | **Geist Mono** | 400, 500 |
| Later (Tamil/Hindi) | Noto Sans Tamil / Devanagari | P2 |

Archivo Expanded is wide and sturdy, like the printing on a bale label. Use it **only for big headlines** (32 px and up), never for paragraphs, buttons or labels.

Load with `next/font/google`: `Archivo({ axes: ['wdth'] })`, `Geist`, `Geist_Mono`.

### Scale

| Token | Size / line | Font | Use |
|---|---|---|---|
| `display` | 40/42 → 72/72 | Archivo Exp. 800 | Home hero only |
| `title` | 30/34 → 40/44 | Archivo Exp. 700 | Section and page titles on public pages |
| `heading` | 20/28 | Geist 600 | Titles in dashboards, cards, sheets |
| `label` | 14/20 | Geist 500 | Form labels, list titles |
| `body` | 16/24 | Geist 400 | Text |
| `small` | 13/18 | Geist 400 | Meta, help |
| `figure-xl` | 44/48 | Geist Mono 500 | The main quote, the verified kg |
| `figure` | 20/26 | Geist Mono 500 | Numbers in lists and strips |
| `figure-sm` | 13/18 | Geist Mono 400 | IDs, table numbers |

**Highlight words:** in a display headline, one key word may carry a hand-drawn underline (an SVG stroke in turmeric). Use it once per page at most.

Dashboards use Geist for titles (no Archivo). The expanded face is for the public, story-telling side.

---

## 4. Space, shape, depth, motion

- **Spacing** (4 px base): `4 8 12 16 20 24 32 40 56 80 120`. Bands get 80–120 px vertical padding on desktop, 56 on mobile.
- **Radius:** 4 (status chips) · 8 (inputs, buttons) · 12 (cards) · 20 (big feature panels, phone mockups) · 999 (fabric chips, pills).
- **Depth:** flat on light bands (hairlines). On forest bands, white panels get `0 24px 48px rgb(0 0 0 / .25)` so they float.
- **Motion:**

| Token | Value | Use |
|---|---|---|
| `quick` | 120 ms ease-out | Hover, press |
| `move` | 220 ms `cubic-bezier(.2,.7,.2,1)` | Wizard steps, sheets, expanding trace rows |
| `fill` | 500 ms same curve | Pool segments, bars growing, numbers rolling |
| `loop` | 900 ms move every 3.6 s | Hero closed loop only |

- **Hero closed loop:** a needle travels round a twisted thread through four stations (cut pieces, yarn, fabric, products). Hover or tap a station, or drag the needle. It always wears all the fabric dyes together. This is the home page's one "wow" moment, so don't add others.
- Numbers **roll** to new values. Chart bars **grow** in on first view.
- `prefers-reduced-motion`: the loop stays still until tapped, numbers swap instantly.

**Icons:** Lucide, 1.5 px stroke, 20 px, always with a text label in navigation.

---

## 5. Signature patterns

### 5.1 Weigh slip
A receipt-style block that shows a sum: price quote, collector verification, payouts and order totals.
- White, 1 px `line`, perforated top edge (radial-gradient mask), radius 12 at the bottom.
- Label + mono ID on top → `figure-xl` amount → label/value rows (`muted` / mono) → dashed rule → the sum (`40.0 × 22  ₹880`) → a `mint-50` note.
- States: **estimate** → **verified** (old amount struck through) → **paid** (an `ok` banner with the date).

### 5.2 Pool bar
An area pool filling up to a recycler's minimum lot. Each pickup is a segment, **coloured by its fabric dye**, so a glance shows the mix as well as the total.
- Track 14 px, radius 999, `paper` with a hairline. Segments are separated by 2 px gaps. The viewer's own segment has a 2 px `ink` outline and is labelled "You".
- Threshold marker: a 2 px `ink` tick with a turmeric dot, labelled "100 kg · recycler minimum".
- Legend under the bar: dye dot + "Unit B · 35". When the pool is full, an `attention` chip reads "Ready to dispatch".

### 5.3 Trace thread
**Product → batch → lot → pickups**, on the product page and `/trace/[id]`.
- A vertical 1.5 px connector. **Nodes take the fabric's dye colour**; the product node is an `ink` ring.
- Each row: title, mono figure, meta. Tap to expand (one open at a time).
- Above it, a **fabric-mix bar** (dye segments) and a summary strip: waste kg · units · kg per item.
- Privacy: no unit names or addresses, ever. Fewer than 3 units collapses to "Fewer than 3 garment units".

### 5.4 Yarn cone (new)
The visual for a fabric type: a simple cone drawn in SVG, wound in the fabric's dye. It's used on the "Sell waste" page (rates per fabric), in empty states and in the fabric picker on larger screens. Each cone shows the fabric name, the class (natural/synthetic) and the current rate.

---

## 6. Components

Generic parts go in `web/components/ui/`. ThreadLoop parts (`WeighSlip`, `PoolBar`, `TraceThread`, `FabricChip`, `FabricMixBar`, `YarnCone`, `KgStepper`, `QrPanel`, `Scanner`, `RollingFigure`, `HeroThreads`) go in `web/components/loop/`.

### Button

| Variant | On light bands | On forest bands |
|---|---|---|
| `primary` | `green-700` fill, white text | `mint-300` fill, `forest-900` text |
| `secondary` | white, 1 px `line-strong`, `ink` | transparent, 1 px `mint-300` at 50%, white text |
| `quiet` | `green-700` text | `mint-300` text |
| `destructive` | white, `problem` text and border | not used on forest |

Sizes: 36 / 44 / 56 (`field`). States: hover, pressed (scale .98), focus (2 px ring in the action colour, 2 px offset), disabled, loading ("Booking…" with a spinner).

### Chips
- **Fabric chip** (pill): tint bg, dye text, dye dot. When selected as a choice: dye fill outline 1.5 px + check.
- **Status chip** (square, radius 4): status colours from §2.3, the word only.

### Inputs
44 px (52 on field), radius 8, `line-strong` border, focus 2 px `green-700`. Labels above, help and errors below. **KgStepper** for every weight (mono figure, −/+ 0.5 kg, quick picks). **Choice chips** for 2–6 options.

### Lists, tables, feedback
- Lists are rows with hairlines, not card stacks: title, mono figure on the right, chip.
- Tables: 44 px rows, `paper` header, mono right-aligned numbers.
- **Toast:** `ink` (on light) or white (on forest), bottom centre, 4 s, one action.
- **Sheet / dialog:** radius 20 on top, a clear title, the consequence in one line.
- **Empty state:** left-aligned, a yarn cone, one line, one button.
- **Skeletons** in `paper`, slow shimmer.

### Charts
- Series = fabric dyes, always in the same order: cotton, polyester, viscose, blend, other.
- Gridlines in `line`, axis labels in `muted` `small`, values in mono. Bars radius 4 on the top only.
- Hover/tap shows a tooltip with the week, each fabric's kg and the total. The legend toggles series.

### Map
OSM at 60% saturation. Pickup pins use the fabric dye. Pools are circles sized by kg. The route is a 3 px `ink` line with numbered stops. A list always sits beside the map.

---

## 7. Layouts by surface

| Surface | Bands | Feel |
|---|---|---|
| **Home** | Forest hero (closed loop) → white "how it works" → mint shop picks → greige impact → forest footer | Rich, story-led |
| **Shop list / product** | White top bar → mint listing band (knit) → white product detail → mint trace band | Calm, colourful products, proof up front |
| **Trace page** | Mint, full page | One clear story |
| **Sell waste / Recyclers / NGOs** | Forest hero with yarn cones and rates → white explainer → greige FAQ | Inviting, numbers-first |
| **Portals** | `paper` background, white cards, forest sidebar on desktop, bottom tabs on mobile | Practical |
| **Collector app** | White, no textures, max contrast | Field tool |
| **Admin** | Forest sidebar, paper content, white tables | Dense, fast |

---

## 8. Key screens (summary)

- **Home:** a forest hero with the headline left, the live hero threads behind it, a fabric legend under the threads, and a figures row (mono, white). Next to it (desktop), a phone showing the pickup app. Then four simple ways in, as a list with arrows.
- **Product page:** gallery + details. Under the price: the fabric-mix bar, the summary strip, then the trace thread on a mint panel.
- **Pickup wizard:** Photos → photo check → fabric (yarn cones or chips) → weight (KgStepper) → review (Weigh slip) → booked (QR + Pool bar).
- **Collector verify:** booked strip, KgStepper, fabric chips, sorted/mixed (upgrade locked), live Weigh slip, "Verify & close". A difference of 20% or more requires a note.
- **Admin pools:** a list of Pool bars with dye segments plus the map; ready pools show "Assign & dispatch" with the suggested recycler.
- **Impact:** stacked weekly bars by fabric, a toggle between collected and recycled, and SDG figures with target badges (12.5, 11.6, 8.3 …).

---

## 9. Writing

Plain, specific, friendly. Numbers before adjectives. Buttons say exactly what happens ("Book pickup", "Verify & close").
- Money: `Intl.NumberFormat('en-IN', { style: 'currency', currency: 'INR', maximumFractionDigits: 0 })` → ₹1,23,456.
- Weight: one decimal on slips and field screens ("38.0 kg"), none on public totals ("1,240 kg").
- Never show internal words: geohash, category keys, Firestore IDs.
- Mixed waste is never an error: "Mixed is fine. It's paid at the unsorted rate."

---

## 10. Accessibility

- AA contrast for every text pair (§2.4). No text on dye fills or `green-500`.
- Fabric is never shown by colour alone: every dye segment, pin and chart series has a label or legend.
- Targets ≥ 44 px (56 on field screens). A visible focus ring in the band's action colour.
- Wizards and live prices announce politely. Errors are tied with `aria-describedby`.
- `prefers-reduced-motion`: still loop, no rolling or growing.
- Charts have a text summary ("Cotton was 46% of the 412 kg collected this week").

---

## 11. Performance

- Hero threads are one `<canvas>`, paused when off-screen (`IntersectionObserver`) and in background tabs.
- Textures are CSS only. Fonts: three families, latin subset, `display: swap`; Archivo only in the weights used.
- Cloudinary `f_auto,q_auto` images; shop and trace pages server-rendered. Target LCP < 2.5 s on a mid-range Android over 4G.

---

## 12. Tailwind v4 tokens

```css
@import "tailwindcss";

@theme {
  --color-forest-900: #0B3D2A;
  --color-forest-800: #0E5233;
  --color-green-700: #11643E;
  --color-green-600: #178A52;
  --color-green-500: #1E9E5E;
  --color-mint-300: #9BE3B8;
  --color-mint-100: #D5EEDD;
  --color-mint-50:  #EAF6EE;
  --color-greige: #F2EFE6;
  --color-paper: #F6F7F4;
  --color-line: #E3E7E2;
  --color-line-strong: #8A948D;
  --color-ink: #0F1A14;
  --color-muted: #56625B;
  --color-mist: #A9C7B6;

  /* fabric dyes: fill / text / tint */
  --color-cotton: #3B5BA9;    --color-cotton-text: #2C4583;    --color-cotton-tint: #E9EEFA;
  --color-polyester: #E0573B; --color-polyester-text: #A93A22; --color-polyester-tint: #FDECE6;
  --color-viscose: #E8A317;   --color-viscose-text: #7A5200;   --color-viscose-tint: #FDF3DA;
  --color-blend: #8E4C8F;     --color-blend-text: #713A72;     --color-blend-tint: #F5EAF5;
  --color-other: #6B7280;     --color-other-text: #4A5560;     --color-other-tint: #EEF0EE;

  /* status */
  --color-ok: #11643E;        --color-ok-bg: #EAF6EE;
  --color-progress: #2F4E8C;  --color-progress-bg: #EAF0FA;
  --color-attention: #8A5300; --color-attention-bg: #FFF3D9;
  --color-problem: #B42318;   --color-problem-bg: #FDECEA;
  --color-idle: #4A5560;      --color-idle-bg: #EEF0EE;

  --font-display: var(--font-archivo), ui-sans-serif, system-ui, sans-serif;
  --font-sans: var(--font-geist), ui-sans-serif, system-ui, sans-serif;
  --font-mono: var(--font-geist-mono), ui-monospace, monospace;

  --radius-xs: 4px; --radius-sm: 8px; --radius-md: 12px; --radius-lg: 20px;
  --ease-move: cubic-bezier(.2, .7, .2, 1);
}

.font-display { font-family: var(--font-display); font-stretch: 118%; letter-spacing: -0.02em; }
.figure { font-family: var(--font-mono); font-variant-numeric: tabular-nums; }
.band-forest { background-color: var(--color-forest-900);
  background-image: repeating-linear-gradient(0deg, rgb(255 255 255 / .03) 0 1px, transparent 1px 6px),
                    repeating-linear-gradient(90deg, rgb(255 255 255 / .03) 0 1px, transparent 1px 6px); }
```
Don't hard-code hex values in components; add a token here first.

---

## 13. Build order

1. Tokens, fonts, bands, `Button`, `Input`, `FabricChip`, `StatusChip`, `Skeleton`, `Toast`, `Sheet`.
2. `KgStepper`, `WeighSlip`, `PoolBar`, `TraceThread`, `FabricMixBar`, `YarnCone`, `QrPanel`, `Scanner`, `RollingFigure`.
3. P0 screens: pickup wizard → my pickups → admin pools/dispatch → collector verify → recycler gate/lot/batch/product → shop list/product → `/trace`.
4. P1: cart/checkout/orders, donations, mass balance, `/impact` (charts), `HeroThreads`, Flutter app.

Add an admin-only `/admin/design` page that renders every component in every state, on every band.
