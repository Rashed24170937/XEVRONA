import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/dashboard/presentation/customer_dashboard_screen.dart';

class XevronaApp extends StatefulWidget {
  const XevronaApp({super.key});

  @override
  State<XevronaApp> createState() => _XevronaAppState();
}

class _XevronaAppState extends State<XevronaApp> {
  Locale _locale = const Locale('en');
  bool _darkMode = false;
  double _fontScale = 1.0;
  static const _settingsStorage = FlutterSecureStorage();
  late final ApiClient _apiClient = ApiClient();
  late final AuthRepository _authRepository = AuthRepository(_apiClient);

  @override
  void initState() {
    super.initState();
    _restoreDisplaySettings();
  }

  Future<void> _restoreDisplaySettings() async {
    final results = await Future.wait([
      _settingsStorage.read(key: 'settings_dark_mode'),
      _settingsStorage.read(key: 'settings_font_scale'),
      _settingsStorage.read(key: 'settings_locale'),
    ]);
    if (!mounted) return;
    final savedLocale = results[2];
    setState(() {
      _darkMode = results[0] == 'true';
      _fontScale =
          double.tryParse(results[1] ?? '')?.clamp(0.9, 1.2).toDouble() ?? 1.0;
      _locale = savedLocale == 'bn' ? const Locale('bn') : const Locale('en');
    });
  }

  Future<void> _changeLocale(Locale locale) async {
    final normalized =
        locale.languageCode == 'bn' ? const Locale('bn') : const Locale('en');
    setState(() => _locale = normalized);
    await _settingsStorage.write(
      key: 'settings_locale',
      value: normalized.languageCode,
    );
  }

  Future<void> _changeDarkMode(bool value) async {
    setState(() => _darkMode = value);
    await _settingsStorage.write(
      key: 'settings_dark_mode',
      value: value.toString(),
    );
  }

  Future<void> _changeFontScale(double value) async {
    final normalized = value.clamp(0.9, 1.2).toDouble();
    setState(() => _fontScale = normalized);
    await _settingsStorage.write(
      key: 'settings_font_scale',
      value: normalized.toString(),
    );
  }

  @override
  void dispose() {
    _apiClient.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'XEVRONA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(_fontScale)),
        child: child ?? const SizedBox.shrink(),
      ),
      locale: _locale,
      supportedLocales: AppConfig.supportedLocales,
      // material_ui is a standalone design-system package. Its widgets need
      // the matching localization delegates from the same package.
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: CustomerDashboardScreen(
        locale: _locale,
        onLocaleChanged: _changeLocale,
        isDarkMode: _darkMode,
        fontScale: _fontScale,
        onDarkModeChanged: _changeDarkMode,
        onFontScaleChanged: _changeFontScale,
        authRepository: _authRepository,
        apiClient: _apiClient,
        guestMode: true,
      ),
    );
  }
}
