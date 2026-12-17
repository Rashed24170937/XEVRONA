# XEVRONA Android — Google Play Readiness

**Audit date:** 2026-12-17  
**Working branch:** `feat/mobile-app-foundation`  
**Current user-tested direct APK:** `v1.0.3`  
**Publishing decision:** Do not submit or publish to Google Play until the owner explicitly approves.

## Distribution architecture

- `direct` flavor preserves the existing signed APK distribution and GitHub-based update flow.
- `play` flavor is intended for Google Play App Bundle distribution.
- The Play flavor removes `REQUEST_INSTALL_PACKAGES` from the merged Android manifest and disables the in-app GitHub APK updater. Google Play manages updates for Play installs.
- Both variants retain the same application ID and share the existing XEVRONA backend/data model.
- Android target SDK is explicitly set to API 36.
- The release workflow is configured to build the direct APK and a signed Play AAB, then compare their signing certificate fingerprints. The workflow does not submit anything to Google Play.

## Changes made during this audit

- Removed repository write permission and automatic formatter commits from the mobile CI workflow.
- CI now checks Dart formatting without modifying the branch.
- Updated Android CI to use Java 21.
- Added direct and Play product flavors.
- Added a Play-only manifest overlay to remove the APK installer permission.
- Disabled the GitHub APK updater in Play builds.
- Updated CI and signed-release workflows for the direct flavor.
- Added signed Play AAB build and signing-continuity verification to the release workflow.
- Updated mobile build documentation.

## Required before Play submission

- [ ] Complete a successful CI run for the current flavor split and API 36 target.
- [ ] Build and inspect a signed Play AAB without creating a GitHub release or submitting to Play.
- [ ] Verify the Play flavor's merged manifest contains no `REQUEST_INSTALL_PACKAGES`.
- [ ] Run CI for the verified email-code account deletion flow and Prisma migration; deploy the public `/account-deletion` and `/pages/privacy` pages to the production website only after the owner approves the website change. The mobile branch now contains in-app deletion, order-record identifier minimization, and a public deletion-instructions page. The external email request path still requires support operations to complete the request.
- [ ] Verify `https://xevrona.shop/pages/privacy` and `https://xevrona.shop/account-deletion` are active, public, non-geofenced, and accurately describe all data collection/sharing after the website change is approved and deployed.
- [ ] Complete the Play Console Data safety declarations based on actual SDK/network behavior.
- [ ] Decide Play App Signing configuration and confirm whether direct APK users can update to Play installs without reinstalling. Register the final Play app-signing fingerprints with OAuth/API providers as needed.
- [ ] Prepare store listing, icon, screenshots, feature graphic, contact details, content rating, and app-access instructions.
- [ ] Complete internal testing and Play Console pre-launch checks.
- [ ] Confirm developer identity and package-name registration in Play Console.

## Policy references

- Google Play target API requirements: new apps and updates must target Android 16 / API 36 or higher from 31 August 2026.
- Google Play policy does not permit `REQUEST_INSTALL_PACKAGES` for an app's own self-update flow.
- Apps that allow account creation must provide in-app and external account-deletion initiation and delete associated account data subject to the policy's requirements.

## Safety boundary

No Google Play submission, track release, production deployment, Render change, Neon migration, or website `main` change was performed as part of this audit.
