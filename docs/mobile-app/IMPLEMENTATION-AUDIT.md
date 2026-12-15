# XEVRONA Mobile App — Current Implementation Audit

**Audit date:** 2026-12-16  
**Repository:** `Rashed24170937/XEVRONA`  
**Working branch:** `feat/mobile-app-foundation`  
**Production branch:** `main` (not modified)

## Verified CI status

Latest successful workflow: [XEVRONA Mobile CI #218](https://github.com/Rashed24170937/XEVRONA/actions/runs/49672050056), commit `7ffab13e1b37f2fc39ce6142c1d74d8004ea4c5f`.

All three jobs passed:
- Backend API check: Prisma schema validation, TypeScript check, backend tests.
- Flutter checks: Dart formatting, Flutter analyze, Flutter tests, Android debug APK build and artifact upload.
- iOS check: unsigned iOS build.

Debug artifact: `app-debug.apk` (CI validation only; not a signed release APK).

## Implemented in the app branch

- Customer storefront: product catalogue, search, categories, New Arrivals (30-day rule), product details, variants, BDT prices and stock display.
- Persistent cart, quantity editing and quantity/stock limits.
- Address Book: GPS/reverse-geocoding flow, multiple addresses, editing, deletion and default selection.
- Checkout: COD only; online payment remains disabled.
- Customer authentication: email/password + email OTP, second-factor flow, profile, order history, password/2FA settings and account preferences.
- Staff access in the same app: Admin and Super Admin sign-in with a separate staff session.
- Staff dashboard and server-provided permission flags.
- Staff product UI and APIs: list, create, edit, publish/archive, inventory and delete/archive behavior with server-side granular permission checks.
- Staff order UI and APIs: search/filter, status update, courier, tracking code and internal notes.
- Shared backend checks and Android/iOS CI build workflows.

## Important limitations — not release complete

1. **Production API deployment is not verified.** The mobile API routes added in this feature branch are not confirmed deployed to `https://xevrona.shop`. A green CI run validates code/build/tests, not production connectivity.
2. **Physical-device testing is outstanding.** Android permissions, GPS, OTP email delivery, session persistence, cart restore, COD order placement, staff permissions and deep navigation have not been verified on a real device.
3. **iOS validation is limited to an unsigned CI build.** No physical iPhone test, signing, TestFlight or App Store distribution has been verified.
4. **Release signing is not verified.** The release workflow requires Android keystore and signing values in GitHub Actions Secrets. No signed release build has been run.
5. **Not implemented in the mobile UI:** native Google/Facebook OAuth callback, phone-number OTP/change, push-notification delivery, profile-photo upload UI, and direct product image upload. Staff product form currently accepts image URLs/paths.
6. **Seller features are excluded.** Existing backend schema has no Seller role/domain model; no Seller panel should be represented as implemented.
7. **Staff orders API currently returns the latest 100 orders per request.** A complete paginated staff order history has not been verified.
8. **Staff product listing returns a bounded first page.** Loading additional pages for large catalogues needs verification/implementation.
9. **Customer guest checkout, account recovery and email-change flows need end-to-end production-like tests**, even where the UI/API code exists.

## Data, payment and branch boundaries

- App and website are designed to use the existing API and same PostgreSQL/Prisma database; no second mobile database is introduced.
- COD is the only payment method exposed by the mobile app. Online payment remains disabled.
- No production secrets are embedded in the Flutter app.
- Website `main` and production deployment were not modified by this mobile work.
- All mobile implementation changes remain on `feat/mobile-app-foundation`.
- CI debug APK is not the final release APK. No new final release tag or signed APK has been created.

## Release decision

**NOT RELEASE READY.** CI build validation is green, but production API deployment/connection, real-device testing, staff pagination, and release signing remain open. Do not publish a final APK until these gates are completed.
