import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'core/ui.dart';
import 'providers/settings_provider.dart';
import 'screens/main_screen.dart';

class MasroufiApp extends StatelessWidget {
  const MasroufiApp({super.key});
  @override
  Widget build(BuildContext context) {
    final language = context.select<SettingsProvider, String>(
      (s) => s.language,
    );
    final theme = context.select<SettingsProvider, ThemeMode>((s) => s.theme);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: language == 'ar' ? 'مصروفي' : 'Masroufi',
      locale: Locale(language),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: appTheme(Brightness.light),
      darkTheme: appTheme(Brightness.dark),
      themeMode: theme,
      home: const MainScreen(),
    );
  }
}
