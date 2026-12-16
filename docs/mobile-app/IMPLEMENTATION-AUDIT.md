# XEVRONA Mobile App — Current Implementation Audit

**Audit date:** 2026-12-16  
**Repository:** `Rashed24170937/XEVRONA`  
**Working branch:** `feat/mobile-app-foundation`  
**Production branch:** `main` (not modified)

## Verified CI status

Latest successful workflow: [XEVRONA Mobile CI #231](https://github.com/Rashed24170937/XEVRONA/actions/runs/49685317417), tested code commit `b4bf15e16a5523cb87fbbc349216da05fe9c9dd1` (completed successfully).

All three jobs passed:
- Backend API check: Prisma schema validation, TypeScript check for web/mobile API routes, and backend tests.
- Flutter checks: Dart formatting, Flutter analyze, Flutter tests, Android debug APK build and artifact upload.
- iOS check: unsigned iOS build.

Debug artifact: `app-debug.apk` (uploaded successfully by CI #231; artifact size not independently rechecked in this run; CI validation only, not a signed release APK).

## Implemented in the app branch

- Customer storefront: product catalogue, search, categories, New Arrivals (30-day rule), product details, variants, BDT prices and stock display.
- Persistent cart, quantity editing and quantity/stock limits.
- Address Book: GPS/reverse-geocoding flow, multiple addresses, editing, deletion and default selection.
- Checkout: COD only; online payment remains disabled.
- Customer authentication: email/password + email OTP, second-factor flow, profile, order history, password/2FA settings and account preferences.
- Staff access in the same app: Admin and Super Admin sign-in with a separate staff session.
- Staff dashboard and server-provided permission flags.
- Staff product UI and APIs: list, create, edit, publish/archive, inventory and delete/archive behavior with server-side granular permission checks.
- Staff order UI and APIs: search/filter, status update, courier, tracking code, internal notes and paginated loading (50 per page).
- Shared backend checks and Android/iOS CI build workflows.

## Important limitations — not release complete

1. **Staff order permissions — implemented in the feature branch; migration and CI verification pending.** Added `canReadOrders` and `canManageOrders` flags, exposed them in Super Admin's Admin Team permission controls, and enforced them on the mobile orders API. Admins without either permission cannot read orders; `canReadOrders` grants read-only access; `canManageOrders` grants read and update access. Super Admin bypasses the flags. Dashboard order statistics/recent-order data are hidden from Admins without order access. The Flutter order screen is read-only when only `canReadOrders` is granted. The database migration must be applied before deploying these code changes. CI run #231 has passed backend API/Prisma/TypeScript/tests, Flutter format/analyze/tests/Android debug APK build and artifact upload, and the iOS unsigned build.
2. **Production API deployment is not verified.** The mobile API routes added in this feature branch are not confirmed deployed to `https://xevrona.shop`. A green CI run validates code/build/tests, not production connectivity.
3. **Physical-device testing is outstanding.** Android permissions, GPS, OTP email delivery, session persistence, cart restore, COD order placement, staff permissions and deep navigation have not been verified on a real device.
4. **iOS validation is limited to an unsigned CI build (CI #231 passed).** No physical iPhone test, signing, TestFlight or App Store distribution has been verified.
5. **Release signing is not verified.** The release workflow requires Android keystore and signing values in GitHub Actions Secrets. No signed release build has been run.
6. **Not implemented in the mobile UI:** native Google/Facebook OAuth callback, phone-number OTP/change, push-notification delivery, profile-photo upload UI, and direct product image upload. Staff product form currently accepts image URLs/paths.
7. **Seller features are excluded.** Existing backend schema has no Seller role/domain model; no Seller panel should be represented as implemented.
8. **Customer guest checkout, account recovery and email-change flows need end-to-end production-like tests**, even where the UI/API code exists.

## Data, payment and branch boundaries

- App and website are designed to use the existing API and same PostgreSQL/Prisma database; no second mobile database is introduced.
- COD is the only payment method exposed by the mobile app. Online payment remains disabled.
- No production secrets are embedded in the Flutter app.
- Website `main` and production deployment were not modified by this mobile work.
- All mobile implementation changes remain on `feat/mobile-app-foundation`.
- CI debug APK is not the final release APK. No new final release tag or signed APK has been created.

## Release decision

**NOT RELEASE READY.** CI run #231 is fully green: backend, Flutter/Android, and iOS unsigned build all passed. The migration has not been applied to the production database. Production API deployment/connection, real-device testing, and release signing also remain open. Do not publish a final APK until these gates are completed.


## Production integration check (2026-12-16)

- Render production service `xevrona-fuf2` is configured to deploy repository branch `main`; latest observed live deploy commit is `79d49bf3c7dc78768186926f93ee6e46bfaee099`.
- The production/main branch contains `app/api/mobile/products/route.ts`.
- The production/main branch does **not** yet contain `app/api/staff/mobile/dashboard/route.ts`, `app/api/staff/mobile/orders/route.ts`, or migration `20261216010000_staff_order_permissions` (GitHub contents API returned 404 for these paths on `main`). These are present in the mobile feature branch.
- Therefore production mobile staff dashboard/order integration is not ready. Do not deploy the feature branch blindly: it includes a database migration and staff authorization changes that require a reviewed, coordinated rollout. The Render service remains on `main`; no production deploy, database migration, environment-variable change, or website edit was made during this check.
- Direct public endpoint probing could not be completed from this runtime due DNS/network resolution failure; repository and Render configuration checks above are the verified evidence.


## Staff Permission Boundary Review — 2026-12-16

- Reviewed mobile staff dashboard, order APIs, product APIs, staff profile API, Super Admin permission actions, and the new order-permission migration.
- Fixed a dashboard data-exposure issue: Admins without product-read permission no longer receive or see active-product counts; low-stock details are returned and shown only to staff with inventory-management permission.
- Added order-read and order-manage flags to the staff profile response so all staff profile consumers receive the same effective permission state as the dashboard.
- Fixed create-only Admin navigation: staff with product-create permission can open the product screen and create a product without requiring the product-list read endpoint. Product list data remains restricted to product-read permission.
- The order permission migration is the only migration added beyond `main`; it adds two non-null boolean columns with false defaults. It remains unapplied to production.
- CI run #231 completed successfully for code commit `b4bf15e16a5523cb87fbbc349216da05fe9c9dd1`. All three jobs passed: `backend-api-check`, `flutter-checks` (including Android Debug APK build and artifact upload), and `ios-check` (unsigned build). Workflow conclusion: `success`. https://github.com/Rashed24170937/XEVRONA/actions/runs/49685317417
- CI validates the feature-branch code and build only; it does not deploy the API or apply the migration to production.
- No merge, Render deploy, production database migration, environment-variable change, or website-main edit was performed.
