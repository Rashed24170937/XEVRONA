# XEVRONA Mobile — Google Play Data Safety Evidence Audit

**Audit date:** 17 December 2026  
**Audited branch:** `feat/mobile-app-foundation`  
**Audited commit:** `de61d00d2d67e2c0ea78d1312d870aecde333bdf`  
**Purpose:** Prepare an evidence-based Play Console Data safety declaration. This is an engineering evidence inventory, not a completed Play Console declaration or legal certification.

## Evidence reviewed

- `mobile/pubspec.yaml`
- Android main and Play flavor manifests
- `mobile/lib/core/network/api_client.dart`
- `mobile/lib/core/services/firebase_push_service.dart`
- `mobile/lib/features/auth/data/auth_repository.dart`
- `mobile/lib/features/dashboard/presentation/address_book_screen.dart`
- `mobile/lib/features/settings/presentation/legal_information_screen.dart`
- Customer address, reverse-geocoding, profile-photo and push-token API routes
- Account deletion request/confirmation routes and Prisma relations

## Data categories evidenced in code

| Data category | Evidence / purpose | Current assessment |
|---|---|---|
| Personal info — name, email, phone | Customer registration, sign-in, profile and support flows | Collected by the service; exact fields depend on account flow |
| Address and location | Address book stores address, district, country, optional latitude/longitude; location permission is requested only when user invokes current-location address entry | Collected when user saves an address / uses the location feature; precise coordinates may be stored |
| Photos and videos — photos | Customer profile photo upload accepts JPG/PNG/WebP up to 5 MB and stores an image URL in the customer record | User-selected photo uploaded to object storage |
| App activity — orders / app interactions | Account and order services retain order history and account activity needed to operate the marketplace | Order history is processed; full event/analytics collection has not been established |
| Device or other IDs | Firebase Cloud Messaging registration token is associated with a customer or staff account for order notifications | Device/app notification token collected when push is enabled |
| Financial info | Native Flutter checkout currently hardcodes Cash on Delivery (COD); it sends order amount and COD method to XEVRONA backend but does not collect card/bank credentials or launch an online payment SDK | No in-app online payment data flow evidenced in this build; re-audit if online payment is added to native app |
| Messages / support content | Privacy text identifies support messages; backend support workflow was not fully traced here | Verify exact fields, retention and provider access before declaration |

## Third-party processing evidenced or indicated

- **Firebase Cloud Messaging:** push token registration and order notifications. Confirm Firebase project configuration, SDK data processing terms, and current Firebase/Google Play disclosures.
- **Object storage (S3-compatible endpoint):** selected customer avatar images are uploaded and stored. Confirm the actual production storage operator, region, access controls, retention and deletion behavior.
- **OpenStreetMap Nominatim:** a server reverse-geocoding endpoint forwards supplied latitude/longitude to the Nominatim reverse endpoint. Confirm whether the mobile app invokes this endpoint in production; the current address-book implementation also uses the device geocoding plugin.
- **Payment provider(s):** the in-app policy says payment providers process payment data. Identify the exact live providers and data fields exchanged by checkout before completing Data safety.
- **Hosting/database/email providers:** account, order, address and OTP flows necessarily use backend infrastructure; identify actual production processors and regions from deployment configuration and contracts, not from assumptions.

## Android permissions and build variants

- Main manifest requests `INTERNET`, `POST_NOTIFICATIONS`, `ACCESS_COARSE_LOCATION`, `ACCESS_FINE_LOCATION`, and `REQUEST_INSTALL_PACKAGES`.
- Play flavor overlay removes `REQUEST_INSTALL_PACKAGES`. CI's Play merged-manifest check passed on the audited commit.
- Location is described in-app as optional and user-initiated for address entry.
- Notification permission is requested when push notifications are activated.
- The direct APK flavor retains the APK updater; Play flavor is intended to use Play-managed updates.

## Deletion and retention evidence

- In-app account deletion requires email verification.
- Customer deletion removes the customer record and cascaded saved addresses, push tokens and deletion challenges.
- Order records are retained/minimized as described by the account-deletion implementation and privacy policy, including legally necessary records and open-order delivery details.
- Public account-deletion and privacy pages exist in the branch, but production deployment and live public URL verification are still pending owner approval.
- Support email deletion requests require a real support-operations process; this audit did not verify that process end to end.

## Outstanding before answering Play Console Data safety

1. Before adding native online payments, trace the selected payment processor and determine whether card/bank/payment credentials pass through XEVRONA servers or provider-hosted pages/SDKs. Current native app checkout is COD-only.
2. Inspect production Firebase configuration and SDK manifests/dependency graph for any additional collection (including diagnostics, crash reporting, analytics, advertising ID or device identifiers).
3. Inventory backend hosting, database, email, object-storage and geocoding processors, their regions, data sharing and retention.
4. Verify push-token and avatar deletion in the live service; verify data deletion requests and support handling end to end.
5. Verify actual network behavior on a clean Android device (permission prompts, location, upload, checkout, push) and inspect the Play release merged manifest.
6. Confirm the target audience/age declaration, account creation flow, public privacy URL, account deletion URL and all Play Console app-access details.
7. Complete Data safety answers in Play Console from the above evidence and current provider documentation; do not infer “not collected” merely because no analytics package appears in the direct dependency list.

## Current CI verification

Workflow run: [49955693280](https://github.com/Rashed24170937/XEVRONA/actions/runs/49955693280)

- Flutter formatting, analysis, tests and Android debug builds: PASS.
- Play flavor merged-manifest permission check: PASS.
- Backend Prisma validation, disposable CI migration, API type-check and tests: PASS.
- iOS no-code-signing build: PASS.
- Overall workflow conclusion: SUCCESS.
- This workflow did not produce a signed Play AAB; it produced a direct debug APK artifact. Signed APK/AAB build and certificate continuity were verified in a separate prior workflow run.

## Release boundary

No Play Console submission, track rollout, production deployment, Render change, production Neon migration, or website `main` change was performed. Do not publish until the owner explicitly approves.


## Additional checkout/payment trace

- The native Flutter checkout implementation inspected in `mobile/lib/features/dashboard/presentation/customer_dashboard_screen.dart` currently submits `paymentMethod: 'COD'` to `/api/checkout`. It sends order item IDs/quantities, recipient name, phone, email, delivery address, district, area and optional delivery note to the XEVRONA backend.
- The inspected native checkout path does not launch SSLCommerz or collect card/bank credentials in the app.
- The web/backend `app/api/checkout/route.ts` can initialize SSLCommerz when a request selects `SSLCOMMERZ`; `lib/sslcommerz.ts` sends the order amount, BDT currency, transaction/order ID, customer name/email/phone/address/district, country and item count to SSLCommerz and receives a hosted gateway URL. This is a website/backend integration; do not assume the native app uses it based on this code trace.
- The payment callback validates SSLCommerz server-side before marking an order paid.
- Therefore, for the current native app build, COD is the only checkout payment method evidenced in the Flutter checkout path. Re-audit before adding mobile online payments or other payment SDKs.

## Clarified native app data flow

- Cart line items are stored locally in Flutter Secure Storage; the cart repository persists product IDs, variant IDs and quantities.
- Customer orders are fetched from the authenticated backend and include delivery contact/address fields, order totals/status/payment method and line-item details.
- Native checkout uses the currently selected default saved address as a prefill, but sends the checkout fields again to the backend when placing an order.
