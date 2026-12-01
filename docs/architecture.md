# ThreadLoop AI — Architecture Overview

## Directory Structure

```text
ThreadLoop-AI/
├── apps/
│   ├── web/
│   │   ├── public/
│   │   │   ├── images/
│   │   │   ├── icons/
│   │   │   └── assets/
│   │   ├── src/
│   │   │   ├── app/
│   │   │   │   ├── (auth)/
│   │   │   │   ├── (manufacturer)/manufacturer/
│   │   │   │   ├── (recycler)/recycler/
│   │   │   │   ├── (collector)/collector/
│   │   │   │   ├── (buyer)/
│   │   │   │   ├── (ngo)/ngo/
│   │   │   │   ├── (admin)/admin/
│   │   │   │   ├── trace/[productId]/
│   │   │   │   ├── q/
│   │   │   │   ├── api/
│   │   │   │   ├── layout.tsx
│   │   │   │   └── page.tsx
│   │   │   ├── components/
│   │   │   ├── lib/
│   │   │   │   ├── config/
│   │   │   │   ├── firebase/
│   │   │   │   ├── services/
│   │   │   │   │   └── processing/
│   │   │   │   │       ├── batches/
│   │   │   │   │       ├── inspection/
│   │   │   │   │       ├── methods/
│   │   │   │   │       ├── outputs/
│   │   │   │   │       ├── inventory/
│   │   │   │       │       ├── quality/
│   │   │   │       │       └── evidence/
│   │   │   │   ├── integrations/
│   │   │   │   ├── security/
│   │   │   │   ├── validators/
│   │   │   │   └── utils/
│   │   │   ├── hooks/
│   │   │   ├── contexts/
│   │   │   ├── types/
│   │   │   └── styles/
│   │   ├── .env.example
│   │   ├── next.config.ts
│   │   ├── tsconfig.json
│   │   ├── package.json
│   │   └── README.md
│   └── mobile/
│       ├── lib/
│       │   ├── core/
│       │   ├── config/
│       │   ├── services/
│       │   ├── models/
│       │   ├── widgets/
│       │   └── features/
│       ├── assets/
│       └── pubspec.yaml
├── packages/
│   └── shared/
│       ├── types/
│       ├── constants/
│       ├── validators/
│       └── schemas/
├── infrastructure/
│   ├── firebase/
│   └── deployment/
├── docs/
└── scripts/
```

## Major Folder Explanations

- **`apps/web/`**: Primary web application built with Next.js (App Router), TypeScript, and Tailwind CSS.
  - **`src/app/`**: Next.js App Router route groups for each user role (`(auth)`, `(manufacturer)`, `(recycler)`, `(collector)`, `(buyer)`, `(ngo)`, `(admin)`), public traceability/QR routes (`trace/`, `q/`), and backend Route Handlers (`api/`).
  - **`src/components/`**: Reusable UI primitives, layout shells, and domain-specific React components.
  - **`src/lib/config/`**: Application configuration and environment variable readers.
  - **`src/lib/firebase/`**: Firebase client/admin SDK initialization.
  - **`src/lib/services/`**: Domain business logic organized by capability, including the dedicated `processing/` module (`batches`, `inspection`, `methods`, `outputs`, `inventory`, `quality`, `evidence`).
  - **`src/lib/integrations/`**: External service adapters (Firebase, Gemini, Cloudinary, Backblaze B2, OSRM, Razorpay, FCM), kept separate from business services.
  - **`src/lib/security/`**: Authorization, permissions, audit logging, and rate limiting.
  - **`src/lib/validators/`**: Request and domain input validation schemas.
  - **`src/lib/utils/`**: Pure utility and helper functions.
  - **`src/hooks/`, `src/contexts/`, `src/types/`, `src/styles/`**: Custom React hooks, context providers, web-specific TypeScript types, and global stylesheets.
- **`apps/mobile/`**: Flutter mobile application (Android-first, P1) structured by core utilities, config, services, models, shared widgets, and feature modules (`authentication`, `manufacturer`, `collector`, `qr_scanner`, `pickups`, `notifications`).
- **`packages/shared/`**: Cross-application shared TypeScript types, constants, validators, and schemas.
- **`infrastructure/`**: Firebase configuration/rules (`firebase/`) and deployment/hosting configuration (`deployment/`).
- **`docs/`**: Project documentation covering architecture, database schema, API endpoints, and business/traceability workflows.
- **`scripts/`**: Repository utility, setup, and maintenance scripts.
