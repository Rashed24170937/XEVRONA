import 'package:flutter_localizations/flutter_localizations.dart'
    hide GlobalMaterialLocalizations, GlobalCupertinoLocalizations;
import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/network/api_client.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/home/presentation/home_screen.dart';

class XevronaApp extends StatefulWidget {
  const XevronaApp({super.key});

  @override
  State<XevronaApp> createState() => _XevronaAppState();
}

class _XevronaAppState extends State<XevronaApp> {
  Locale _locale = const Locale('en');
  late final ApiClient _apiClient = ApiClient();
  late final AuthRepository _authRepository = AuthRepository(_apiClient);

  void _changeLocale(Locale locale) => setState(() => _locale = locale);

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
      locale: _locale,
      supportedLocales: AppConfig.supportedLocales,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: HomeScreen(
        locale: _locale,
        onLocaleChanged: _changeLocale,
        authRepository: _authRepository,
      ),
    );
  }
}
