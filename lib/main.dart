import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/money.dart';
import 'core/theme.dart';
import 'data/database.dart';
import 'data/recurring.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/shell/home_shell.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = AppDatabase();
  final settings = await SettingsController.load(db);

  // Apply global formatting before first frame.
  Money.currencySymbol = settings.currencySymbol;
  Money.locale = settings.locale == 'en' ? 'en_US' : 'de_DE';

  // Auto-book due subscriptions in the background (spec 4.6). Only meaningful
  // after onboarding created at least one account.
  if (settings.onboardingDone) {
    await processDueSubscriptions(db);
  }

  runApp(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        settingsProvider.overrideWith(
          (ref) => SettingsController(db, settings),
        ),
      ],
      child: const SparkyApp(),
    ),
  );
}

class SparkyApp extends ConsumerWidget {
  const SparkyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboardingDone =
        ref.watch(settingsProvider.select((s) => s.onboardingDone));

    final router = GoRouter(
      initialLocation: onboardingDone ? '/' : '/onboarding',
      routes: [
        GoRoute(path: '/onboarding', builder: (_, _) => const OnboardingScreen()),
        GoRoute(path: '/', builder: (_, _) => const HomeShell()),
      ],
      redirect: (context, state) {
        final atOnboarding = state.matchedLocation == '/onboarding';
        if (!onboardingDone && !atOnboarding) return '/onboarding';
        if (onboardingDone && atOnboarding) return '/';
        return null;
      },
    );

    return MaterialApp.router(
      title: 'Sparky',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.dark, // dark mode is mandatory (spec 6.3)
      routerConfig: router,
      locale: const Locale('de'),
      supportedLocales: const [Locale('de'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
    );
  }
}
