import 'package:material_ui/material_ui.dart';

class AppConfig {
  AppConfig._();

  // Override with --dart-define=XEVRONA_API_BASE_URL=https://your-api-host
  static const apiBaseUrl = String.fromEnvironment(
    'XEVRONA_API_BASE_URL',
    defaultValue: 'https://xevrona.shop',
  );

  // Play builds rely on Google Play for updates, never the direct APK installer.
  static const isPlayStoreBuild = bool.fromEnvironment(
    'XEVRONA_PLAY_STORE_BUILD',
    defaultValue: false,
  );

  // Public Firebase client identifiers; never put service-account secrets here.
  static const firebaseApiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const firebaseAppId = String.fromEnvironment('FIREBASE_APP_ID');
  static const firebaseMessagingSenderId =
      String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  static const firebaseProjectId =
      String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const firebaseIosBundleId =
      String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID');

  static bool get firebaseConfigured =>
      firebaseApiKey.isNotEmpty &&
      firebaseAppId.isNotEmpty &&
      firebaseMessagingSenderId.isNotEmpty &&
      firebaseProjectId.isNotEmpty;

  static const supportedLocales = <Locale>[Locale('en'), Locale('bn')];
}
