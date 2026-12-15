# XEVRONA Mobile App — Phase 0 Repository Audit

**Audit date:** 2026-12-14  
**Repository:** `Rashed24170937/XEVRONA`  
**Audit base:** `main` at `3e51a910b5ab3c27bcf97478ea663c1facb8dffc`  
**Working branch:** `feat/mobile-app-foundation` (created from the audited `main` commit)

## Executive result

The existing XEVRONA website is a Next.js 15 / React 19 / TypeScript application backed by PostgreSQL and Prisma 6. The repository already contains customer, checkout, order, staff-admin, and super-admin flows plus JSON API routes. There is no Flutter, React Native, Expo, Capacitor, or other mobile-app project in the audited tree.

**Recommended direction:** create a Flutter application in a dedicated `mobile/` directory in this same repository and connect it to the existing website API/backend. Do not create a second database or copy product/order/customer data into a mobile-only store. Android is the first release target; keep the Flutter project iOS-capable for the later iOS release.

## Confirmed repository facts

- Default branch is `main`; the audit snapshot contains 115 tracked files.
- Existing web stack: Next.js 15.5.29, React 19, TypeScript 5.8, Prisma 6.19, PostgreSQL.
- Hosting/configuration references: Render, Neon PostgreSQL/Object Storage, Resend, SSLCommerz.
- Prisma models include `Customer`, `Staff`, `Product`, `Category`, `Order`, `OrderItem`, `OtpCode`, `CustomerOtpCode`, `Setting`, and `AuditLog`.
- Product price, compare price, order subtotal, shipping, and total are integer fields. The documented canonical currency is BDT (৳).
- Current staff roles are only `SUPER_ADMIN` and `ADMIN`. Product-management access for Admin is controlled by `Staff.canManageProducts`.
- No Seller role/model or seller-specific API was found in the Prisma schema/tree. A Seller dashboard cannot safely be assumed to exist; seller capabilities require a separately approved data/permission design if they are part of the intended business model.
- Existing customer API routes include OTP request/verify, profile, password, logout, OAuth start/callback, 2FA, and profile-photo upload.
- Existing checkout API is `POST /api/checkout`; customer profile supports authenticated `GET/PATCH /api/customer/profile`.
- Staff and customer sessions use signed JWTs in HTTP-only cookies (`xv_staff`, `xv_customer`). A mobile client must securely persist and resend session cookies, or a dedicated mobile-token exchange must be designed before native authentication is considered complete.
- `next.config.ts` currently sets browser security headers; no mobile-specific API/CORS configuration was found.
- `package.json` has test/dev/build scripts. Existing tests are under `tests/*.test.ts`; no Flutter test/build scripts exist.
- README states there is no committed `.env.example`; production secrets must remain in hosting secrets and must not be copied into the app.

## Phase 0 findings and risks

| Area | Audit finding | Mobile implication |
| --- | --- | --- |
| Shared data | Existing PostgreSQL/Prisma backend already owns catalog and orders | Reuse the same APIs/database; no data duplication |
| Customer authentication | Email OTP and optional second factor; cookie-based JWT session | Implement secure cookie handling or a dedicated mobile session exchange |
| Staff authentication | Separate Admin/Super Admin flows; role checks exist in server helpers | Use server-side role authorization; never trust a role supplied by the app |
| Seller architecture | No Seller role/model/API found | Do not expose a fake Seller dashboard; decide whether Seller is out of current scope |
| Product/catalog | Product and category models and storefront routes exist | Mobile catalog should read the same products and BDT prices |
| Checkout | Existing order creation and SSLCommerz integration | Reuse server-side checkout validation; test payment return/deep-link behavior |
| Images | S3-compatible Neon Object Storage configuration | Reuse existing upload/storage flow; do not embed storage secrets in the app |
| Localization | README says complete English/Bengali coverage is not complete | Mobile must implement localization without changing canonical BDT storage |
| Deployment | Render hosts the web app; Neon is the data layer | Mobile release is separate from web deployment; API stays on existing host |
| CI/tests | Node tests and TypeScript workflow exist; no mobile pipeline | Add Flutter analyze/test/build checks after scaffold exists |

## Scope decisions already confirmed

- Platform: Android first; iOS later from the same Flutter project.
- App architecture: one app with role-aware navigation, rather than separate customer/admin apps.
- Data: website and app share the existing backend and canonical data.
- Staff permissions: Super Admin retains control over Admin product-management permission.
- Currency: BDT (৳) remains canonical.
- Visual direction: retain the established XEVRONA navy + cream design direction.

## Recommended implementation sequence

1. **Phase 0 — Audit (this document):** repository, data model, API/auth, hosting, and mobile-readiness review. No production database or hosting changes.
2. **Phase 1 — Flutter foundation:** add `mobile/` Flutter app, environment configuration without secrets, theme, localization framework (English/Bengali), API client, secure session handling, role-aware app shell, and baseline tests.
3. **Phase 2 — Customer app:** catalog, product details, cart, checkout, order tracking, account/profile, and notifications where supported.
4. **Phase 3 — Staff app surfaces:** Admin and Super Admin dashboards gated by verified server session/permissions. Seller remains excluded until a Seller model/role is explicitly designed.
5. **Phase 4 — Hardening and release:** device testing, API authorization tests, payment callback/deep-link tests, accessibility, Android signing/release, then iOS preparation.

## Important safety boundary

This audit did not access production database records, retrieve secrets, alter Render/Neon settings, run migrations, or change the `main` branch. Any database schema changes, production configuration changes, payment-live activation, or deployment changes must be separately reviewed and tested.

## Phase 0 status

**Repository-level audit completed.** The project is suitable for a shared-backend mobile client, with authentication/session handling and the missing Seller domain identified as key design constraints. This document is an audit artifact, not proof that the Flutter app has been implemented or built.
