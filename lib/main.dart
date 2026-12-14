import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_ui_localizations/firebase_ui_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'l10n/app_localizations.dart';
import 'providers/language_provider.dart';
import 'screens/splash_screen.dart';
import 'services/match_push_service.dart';
import 'services/notifications.dart';
import 'styles/app_styles.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp();
      }
    } catch (e) {
      debugPrint('Error inicializando Firebase: $e');
    }
  }

  await NotificationService.instance.init();
  await NotificationService.instance.requestPermissions();
  await MatchPushService.instance.init();

  final languageProvider = LanguageProvider();
  await languageProvider.loadSavedLanguage();

  runApp(
    ChangeNotifierProvider<LanguageProvider>.value(
      value: languageProvider,
      child: const HemerotecaApp(),
    ),
  );
}

class HemerotecaApp extends StatelessWidget {
  const HemerotecaApp({super.key});

  @override
  Widget build(BuildContext context) {
    final currentLocale = context.watch<LanguageProvider>().locale;

    return MaterialApp(
      title: 'Hemeroteca FC',
      debugShowCheckedModeBanner: false,
      locale: currentLocale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        FirebaseUILocalizations.delegate,
      ],
      theme: AppStyles.lightTheme,
      themeMode: ThemeMode.light,
      home: const SplashScreen(),
    );
  }
}
