import 'package:flutter/material.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'features/home/presentation/home_screen.dart';

class XevronaApp extends StatefulWidget {
  const XevronaApp({super.key});

  @override
  State<XevronaApp> createState() => _XevronaAppState();
}

class _XevronaAppState extends State<XevronaApp> {
  Locale _locale = const Locale('en');

  void _changeLocale(Locale locale) {
    setState(() => _locale = locale);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'XEVRONA',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      locale: _locale,
      supportedLocales: AppConfig.supportedLocales,
      home: HomeScreen(
        locale: _locale,
        onLocaleChanged: _changeLocale,
      ),
    );
  }
}
