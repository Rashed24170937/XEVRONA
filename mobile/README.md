# XEVRONA Mobile

Flutter client foundation for the existing XEVRONA marketplace backend.

## Project decisions

- Android is the first release target; keep the same Flutter codebase iOS-ready.
- The website remains the source of truth for products, customers, orders and inventory.
- Product prices remain canonical in BDT (৳).
- English and Bengali are supported from the first screen.
- Navy + cream is the app's initial visual direction.
- Current server roles are Customer, Admin and Super Admin. Seller functionality is intentionally not exposed because the current backend has no Seller role or domain model.

## Requirements

- Flutter SDK (stable channel)
- Dart SDK compatible with the constraint in `pubspec.yaml`
- Android Studio or VS Code with Flutter and Dart extensions
- Android SDK and an emulator or physical Android device

## Complete the native platform folders

This repository adds the Flutter source foundation. Generate the standard Android and iOS runner projects with the installed Flutter SDK from this directory:

```bash
flutter create --platforms=android,ios --org shop.xevrona .
flutter pub get
flutter analyze
flutter test
```

Review the generated platform files before committing them. iOS builds require macOS and Xcode.

## Configure the API

The default API origin is the existing production website. For local or staging work, override it without editing source:

```bash
flutter run --dart-define=XEVRONA_API_BASE_URL=https://your-staging-host
```

Only a public API origin belongs in this setting. Never embed database URLs, AUTH_SECRET, payment credentials, storage keys, or other server secrets in a mobile app.

## Current integration boundary

### Implemented in the mobile branch

- Customer catalog, search, category filtering, New Arrivals, product details, variants, stock checks, and BDT prices.
- Persistent cart with quantity limits and direct quantity editing.
- Address Book with GPS autofill, reverse geocoding, add/edit/delete, and default-address selection.
- Checkout uses the selected default address when available and currently places Cash on Delivery orders only.
- Customer email OTP/password sign-in, second-factor verification, verified email-change flow, customer profile, order history, and account settings.
- Admin and Super Admin email/password + OTP sign-in in the same app, with a separate staff session and a permission-aware dashboard.
- Staff dashboard, permission-checked product management, and order management (status, COD payment state, courier, tracking code and internal notes) are available in the app.

### Not yet complete

- Staff product and order management are implemented in the mobile UI and call authenticated staff APIs. Product actions are checked against server-side granular permissions.
- Customer profile-photo selection and upload are already implemented in the customer dashboard and use the authenticated profile-photo API. Customer phone-number sign-in is implemented using Twilio Verify SMS, with email second-factor verification retained for accounts that require it; live SMS remains blocked until Twilio is configured server-side. Native Google/Facebook OAuth handoff, push notifications, and visual search are not yet implemented. Admin/Super Admin product image upload from the mobile app is implemented through the existing authenticated image-storage endpoint. The linked-phone change flow is implemented in the app and server API using Twilio Verify SMS, but live verification is blocked until a Twilio Verify Service is created and its credentials are configured server-side (see `docs/mobile-app/TWILIO-VERIFY-SETUP.md`). OAuth requires provider credentials and a native callback/deep-link flow before it can safely create the app session. The product API currently accepts existing image URLs/paths only.
- Seller features are not exposed because the current backend has no Seller role or Seller domain model.
- Online payment is intentionally disabled; COD is the only payment method shown in the app.
- The app's API routes added in this feature branch are not live on `xevrona.shop` until this branch's backend changes are deployed. Do not treat a CI build as proof of production API connectivity.

The app and website continue to use the same PostgreSQL/Prisma data source. No mobile-only product, customer, or order database is created. Staff permissions are enforced by the server; UI permission indicators are informational only.

## Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
