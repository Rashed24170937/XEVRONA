import 'package:material_ui/material_ui.dart';

class AppConfig {
  AppConfig._();

  // Override with --dart-define=XEVRONA_API_BASE_URL=https://your-api-host
  static const apiBaseUrl = String.fromEnvironment(
    'XEVRONA_API_BASE_URL',
    defaultValue: 'https://xevrona.shop',
  );

  static const supportedLocales = <Locale>[
    Locale('en'),
    Locale('bn'),
  ];
}
