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

- `ApiClient` sends JSON requests to the existing Next.js API and stores only the XEVRONA customer session/challenge cookies using platform secure storage.
- `AuthRepository` follows the existing customer email-code request and verification endpoints.
- The current website returns an HTTP-only `xv_customer` cookie. Native cookie persistence and the complete sign-in / second-factor lifecycle must be verified on real Android devices before calling authentication production-ready.
- Staff login and privileged Admin/Super Admin actions are not wired into the UI yet. Authorization must always be enforced by the server, never by client-side role values.
- No production database schema, hosting secret, payment setting or live service was changed by this foundation commit.

## Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
