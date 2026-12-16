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


## Integration Review — 2026-12-16

Reviewed the complete 103-file comparison at the integration boundary, including the shared Next.js routes/actions, Admin Team UI, Prisma schema/migration, mobile API client/session handling, Android signing configuration, and CI/release workflows.

### Review findings and corrections
- Found a CI quality gap: the previous Dart format step ran `dart format lib test`, which rewrote files instead of failing when formatting drift existed. Changed it to `dart format --output=none --set-exit-if-changed lib test` so CI now enforces formatting.
- Found missing CI path filters for `app/actions/super.ts`, `app/super/team/**`, and `prisma/migrations/**`. Added these to both push and pull-request filters, so changes to Super Admin permission controls and database migrations trigger validation. Added the release workflow file to pull-request path filters as well.
- These workflow corrections are on `feat/mobile-app-foundation` only. They do not change website `main`, Render, production environment variables, or the production database.

### Integration constraints / outstanding gates
- The app API client defaults to `https://xevrona.shop`; staff and customer sessions are carried in secure-storage-managed HTTP cookies. Actual production API connectivity remains unverified because the required staff routes are not on `main`.
- Staff mobile product/order/dashboard endpoints enforce server-side permissions. Order read-only and manage permissions are distinct; Super Admin bypass is explicit.
- The email-change endpoints require an authenticated customer, use hashed six-digit OTPs with expiry/attempt limits, consume the OTP transactionally, and handle duplicate email conflicts. End-to-end email delivery and customer account flows still need production-like tests.
- Android release signing depends on GitHub Actions secrets and has not been exercised. CI debug APK is not a signed release.
- The feature branch still contains 103 changed files across mobile implementation and shared integration surfaces. Do not merge wholesale without a deliberate integration plan.
- The new Staff order-permission migration adds two non-null boolean columns with false defaults. Render's production build runs `prisma migrate deploy`; therefore merging the migration to `main` can apply it during an automatic production deploy. No merge or production migration is authorized or performed here.

### CI after review corrections
- Commits `893f34c` and `e82959e` update CI validation behavior and path filters.
- A fresh CI run is expected from the workflow changes. CI #231's green result validates the prior code commit, not these new workflow corrections.
- Release decision remains **NOT RELEASE READY** pending fresh CI, production API rollout planning, device testing, and release signing.


## Security hardening follow-up — 2026-12-16

- The first mobile CI workflow version granted repository write and Actions write permissions to the CI job and attempted to auto-commit formatter changes. This was unnecessary privilege for a validation workflow, particularly because the same workflow also runs for pull requests.
- Restricted workflow token permissions to `contents: read`; removed automatic Git push and workflow-dispatch behavior; Dart formatting is now a non-mutating check using `dart format --output=none --set-exit-if-changed lib test`.
- Change commit: `f80645c45f26c6977b84669e2b3488753435dd06` on `feat/mobile-app-foundation`.
- CI #233 passed all three jobs on its previous workflow/code revision. A fresh CI #234 is running against this least-privilege workflow revision; do not treat #233 as validation of this change.
- No changes to `main`, Render, production database, payment settings, or live website. No merge, PR, migration, release tag, or signed APK was created.


## CI least-privilege and formatter validation — 2026-12-16

- Isolated formatting writes into the `format-mobile` job, which runs only for pushes to `feat/mobile-app-foundation`. Its write permissions are job-scoped; the backend, Flutter, and iOS validation jobs use the workflow's read-only token permissions. Pull-request runs skip the write-enabled formatter job.
- The formatter job resolves Flutter package configuration before formatting, so it uses the same Dart language version as the validation job. The final formatting commit is `316e87f41e96faf9147e67e2ac311cc519708092`.
- CI #237 passed on that exact code commit: backend API/Prisma/TypeScript/tests, Dart formatting, Flutter analysis/tests, Android debug APK build/artifact upload, and iOS unsigned build. https://github.com/Rashed24170937/XEVRONA/actions/runs/49690937267
- The green CI does not prove live API connectivity or physical-device behavior. Existing backend automated tests currently cover checkout route/schema only; dedicated automated tests for mobile staff dashboard, order, and product permission boundaries remain a test-coverage gap.
- Production API rollout and migration remain blocked pending a coordinated review: Render deploys `main`, and its build command runs `prisma migrate deploy`. Do not merge/deploy the feature branch or apply the staff-order migration as part of this mobile-only validation.
- Branch boundary verified: feature branch `316e87f41e96faf9147e67e2ac311cc519708092`; production `main` remains `79d49bf3c7dc78768186926f93ee6e46bfaee099`. No merge, PR, production deployment, database migration, payment configuration change, release tag, or signed APK was made.


## Staff permission policy centralization — 2026-12-16

- Added `lib/mobile-staff-permissions.ts` as the shared server-side policy for product permissions and order read/manage access. The mobile dashboard, staff profile, product API and order API now use the same policy functions.
- Added `tests/mobile-staff-permissions.test.ts` covering: no order access by default, read-only order access, manage-implies-read, Super Admin bypass, separation between order/product permissions, and independent product permissions.
- Added `tests/**` and the shared permission helper to the mobile CI path filters so changes trigger backend tests and TypeScript validation.
- These changes are on `feat/mobile-app-foundation` only. Latest code commit at this audit update: `50983fdb826847882a2b0d30222e258593f39b12`.
- CI for the permission-policy refactor is queued; the previous CI #237 passed on the immediately preceding code revision, but does not validate these latest permission helper/tests. Do not mark the new tests as passed until the queued run completes.
- No production/main, Render, database, payment, merge, PR, or release changes were made.
