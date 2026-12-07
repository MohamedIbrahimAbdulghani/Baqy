import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants/app_colors.dart';
import 'core/localization/locale_provider.dart';
import 'core/routing/app_router.dart';
import 'core/services/notification_service.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_provider.dart';
import 'features/auth/presentation/providers/auth_providers.dart';
import 'features/security/data/repositories/security_repository_impl.dart';
import 'features/security/presentation/providers/security_providers.dart';
import 'features/security/presentation/widgets/app_lock_gate.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  bool firebaseInitFailed = false;
  try {
    await Firebase.initializeApp();
    if (Firebase.apps.isEmpty) {
      firebaseInitFailed = true;
    }
  } catch (_) {
    firebaseInitFailed = true;
    if (kDebugMode) {
      debugPrint('[FIREBASE] Initialization failed');
    }
  }

  if (!firebaseInitFailed) {
    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
      );
    } catch (_) {
      // App Check failure must never crash the app
    }
  }

  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    if (kDebugMode) {
      debugPrint('[ENV] Warning: Failed to load .env file: $e');
    }
  }

  // Initialize local notifications service (permissions requested on first reminder)
  try {
    await NotificationService.instance.initialize();
  } catch (e) {
    if (kDebugMode) {
      debugPrint('[NOTIFICATION] Failed to initialize NotificationService: $e');
    }
  }

  // Pre-load saved theme and locale synchronously so initial build has zero delay/flicker
  SharedPreferences? sharedPrefs;
  try {
    sharedPrefs = await SharedPreferences.getInstance();
    final savedTheme = sharedPrefs.getString('app_theme_mode');
    AppColors.isDark = (savedTheme == 'dark');
  } catch (_) {}

  final initialLocale = await LocaleNotifier.loadSavedLocale();

  runApp(
    ProviderScope(
      overrides: [
        firebaseInitFailedProvider.overrideWith(
          () => FirebaseInitFailedNotifier(initialFailed: firebaseInitFailed),
        ),
        localeProvider.overrideWith(() => LocaleNotifier(initialLocale: initialLocale)),
        if (sharedPrefs != null)
          securityRepositoryProvider.overrideWithValue(
            SecurityRepositoryImpl(prefs: sharedPrefs),
          ),
      ],
      child: const BaqyApp(),
    ),
  );
}

class BaqyApp extends ConsumerWidget {
  const BaqyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final locale = ref.watch(localeProvider);

    return MaterialApp.router(
      title: 'BAQY',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      routerConfig: appRouter,
      builder: (context, child) =>
          AppLockGate(child: child ?? const SizedBox.shrink()),
    );
  }
}
