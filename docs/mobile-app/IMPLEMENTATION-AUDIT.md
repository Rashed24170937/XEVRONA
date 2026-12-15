# XEVRONA Mobile App — Implementation Audit

**Audit date:** 2026-12-16  
**Repository:** `Rashed24170937/XEVRONA`  
**Working branch:** `feat/mobile-app-foundation`  
**Production branch:** `main` (not modified by this mobile implementation)

## Executive status

The Flutter customer app and the shared-backend integration have progressed beyond the initial scaffold. Admin and Super Admin sign-in and a role-aware staff dashboard are now included in the same Flutter app. The branch has Android/iOS build configuration and a CI pipeline.

This is **not a final release approval**. Production API connectivity, physical-device testing, complete staff workflows, and the signed release APK remain outstanding.

## Implemented

- Customer storefront: catalog, search, category filtering, New Arrivals, product details, variants, BDT pricing, stock display.
- Cart: secure local persistence, quantity limits, direct quantity editing, stock-aware restore.
- Address Book: GPS permission flow, reverse geocoding, multiple saved addresses, editing, deletion, and default selection.
- Checkout: default-address preselection and Cash on Delivery only. Online payment remains disabled.
- Customer account: email/password + OTP sign-in, second-factor flow, profile, order history, password update, 2FA settings, account logs, preferences.
- Staff portal in the same app: Admin and Super Admin email/password + OTP login, separate `xv_staff` session handling, role-aware dashboard, product management, and order management.
- Staff backend APIs: authenticated staff profile and dashboard data; permission-checked product list/create/update/archive/delete/inventory operations; staff order listing and order-status/payment/tracking updates.
- API client: secure cookie storage, independent customer/staff session clearing, staff logout, and authenticated DELETE requests.
- Android and iOS native project folders and branded app display name.

## Fixes made during this audit

1. Second-factor sign-in previously requested a normal OTP again, which could invalidate the second-factor code. The app now uses the code already sent by the verification API.
2. Guest checkout code existed but was unreachable because checkout forced sign-in. That guard was removed; saved-address loading remains optional for guests.
3. The checkout UI showed an online-payment option even though online payment was disabled. The app now presents COD only.
4. Cart quantity can now be edited directly by tapping the displayed quantity, with 1–100 and stock validation.
5. Customer session expiry/logout now preserves a separately authenticated staff session; staff logout preserves the customer session.
6. Staff product permissions shown to the app now reflect the actual server permission flags, not the legacy `canManageProducts` field.

## CI verification

Latest fully successful CI run: [GitHub Actions run #200](https://github.com/Rashed24170937/XEVRONA/actions/runs/49668586288). The latest branch commit also fixes clearing an optional product category and expands CI path coverage; its full run is [#202](https://github.com/Rashed24170937/XEVRONA/actions/runs/49669505768) and is still running.

At the time of this audit:
- Dart format: PASS
- Flutter analyze: PASS
- Flutter unit/widget tests: PASS
- Prisma schema validation: PASS
- Full TypeScript check: PASS
- Backend tests: PASS
- Android debug APK build: in progress
- iOS no-code-sign build: queued

An earlier run completed Android debug APK and iOS no-code-sign builds successfully, but it predates the latest staff portal and staff API additions. The current branch must complete a fresh full run before build verification is marked complete.

## Outstanding work

- Staff product-management UI is not yet connected to the new staff product API.
- Staff order-management UI and order status/tracking updates are not yet wired into the app.
- Customer phone-number OTP/login and verified phone change, email-change UI, Google/Facebook OAuth, profile-photo upload UI (server endpoint exists), push notifications, and visual search are not implemented in the mobile UI.
- Seller functionality is excluded because the existing backend has no Seller role or Seller data model.
- New API routes in this branch have not been deployed to `xevrona.shop`; production API connectivity has therefore not been verified.
- No physical Android/iOS device testing has been performed in this CI audit. The iOS CI job is an unsigned build only; no App Store signing or distribution has been configured.
- No signed production APK, release tag, or public app release has been created. The release workflow requires the Android keystore and four signing values in GitHub Actions Secrets; those secrets have not been verified or used.

## Data, payment, and branch boundaries

- The mobile app reuses the existing website API and PostgreSQL/Prisma data. It does not create a second database.
- COD remains the only checkout payment method in the mobile UI.
- No live payment credentials or production secrets are embedded in the app.
- Website production branch `main` remains untouched.
- All mobile implementation work stays on `feat/mobile-app-foundation`.
- Debug APK artifacts are CI validation artifacts only, not final release packages.
