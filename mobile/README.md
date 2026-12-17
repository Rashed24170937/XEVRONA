# XEVRONA Mobile

Flutter client for the existing XEVRONA multi-category marketplace backend.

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
- Customer email/password sign-in with email OTP, second-factor verification, email-change flow, customer profile, order history, and account settings.
- Customer phone number can be added, changed, or cleared without SMS/OTP verification. A saved phone number is not marked as verified and is not used for customer sign-in.
- Admin and Super Admin email/password + email OTP sign-in in the same app, with a separate staff session and a permission-aware dashboard.
- Staff dashboard, permission-checked product management, and order management (status, COD payment state, courier, tracking code and internal notes).
- Customer profile-photo selection/upload and Admin/Super Admin product-image upload through authenticated APIs.

### Not yet complete / integration dependencies

- Native Google/Facebook OAuth handoff requires provider credentials and a native callback/deep-link flow.
- Authenticated customer and staff device-token registration endpoints are implemented in the mobile branch. Flutter Firebase Core/Messaging initialization, explicit permission handling, foreground local notification display, customer/staff token registration/refresh, and unregister on sign-out are implemented. Configure Firebase public app values with `--dart-define` before enabling push notifications. Server-side FCM delivery and real-device acceptance tests remain pending.
- Visual search requires an AI provider and server-side credentials.
- Seller features are not exposed because the current backend has no Seller role or Seller domain model.
- Online payment is intentionally disabled; COD is the only payment method shown in the app.
- Real-device acceptance testing is still required for camera/gallery, location permissions, navigation, and end-to-end customer/staff workflows.
- The app's API routes added in this feature branch are not live on `xevrona.shop` until this branch's backend changes are deployed. A passing CI build does not prove production API connectivity.

The app and website are designed to use the same PostgreSQL/Prisma data source. No mobile-only product, customer, or order database is created. Staff permissions are enforced by the server; UI permission indicators are informational only.

## Validation

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze
flutter test
flutter build apk --debug --flavor direct
```

The Android app has two distribution variants:

- `direct`: signed APK distribution with the existing GitHub-based APK updater.
- `play`: Google Play AAB distribution. The APK self-updater and `REQUEST_INSTALL_PACKAGES` permission are excluded; updates are managed by Google Play.

Build the Play Store bundle (after configuring the same Android upload keystore used for direct releases):

```bash
flutter build appbundle --release --flavor play --dart-define=XEVRONA_PLAY_STORE_BUILD=true
```


## Native Google and Facebook sign-in

The Flutter app supports a PKCE-protected mobile OAuth handoff through the XEVRONA backend. Configure the existing Google and Facebook OAuth client credentials and register the backend callback URL for each provider:

- `https://xevrona.shop/api/customer/oauth/callback/google`
- `https://xevrona.shop/api/customer/oauth/callback/facebook`

The app returns through the `xevrona://oauth/callback` scheme. Android and iOS URL-scheme handlers are included. The backend stores only a hash of the short-lived, single-use handoff ticket and validates the PKCE verifier and app state before issuing the app session cookie. Customer email-based second-factor verification remains required when enabled.

Provider login cannot be tested end-to-end until valid provider credentials and callback URLs are configured in the provider consoles. Do not deploy the backend migration or app changes to production without the release approval.

## Firebase Cloud Messaging (FCM)

The mobile client safely skips Firebase initialization until all required public Firebase app values are supplied. Configure them in your local build environment (do not commit them):

```bash
flutter run \
  --dart-define=FIREBASE_API_KEY=your-firebase-api-key \
  --dart-define=FIREBASE_APP_ID=your-firebase-app-id \
  --dart-define=FIREBASE_MESSAGING_SENDER_ID=your-sender-id \
  --dart-define=FIREBASE_PROJECT_ID=your-project-id \
  --dart-define=FIREBASE_IOS_BUNDLE_ID=your-ios-bundle-id
```

These values identify the Firebase client app. Never put Firebase Admin service-account JSON or private keys in the Flutter app. Android 13+ permission is requested when the customer enables Push Notifications in Settings. Token registration, refresh and unregister use the authenticated customer/staff APIs. iOS delivery additionally requires APNs configuration and a correctly signed provisioning profile. Server-side delivery still needs Firebase Admin credentials configured securely in the hosting environment.
