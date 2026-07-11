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
import 'features/splash/splash_screen.dart';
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

class SparkyApp extends ConsumerStatefulWidget {
  const SparkyApp({super.key});

  @override
  ConsumerState<SparkyApp> createState() => _SparkyAppState();
}

class _SparkyAppState extends ConsumerState<SparkyApp>
    with SingleTickerProviderStateMixin {
  // Splash fade-out controller. Splash shows once on cold start above the
  // router, then fades out.
  late final AnimationController _splash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 500),
    value: 1.0,
  );
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    Future<void>.delayed(const Duration(milliseconds: 1800), () async {
      if (!mounted) return;
      await _splash.reverse();
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  void dispose() {
    _splash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
      builder: (context, child) {
        return Stack(
          children: [
            child ?? const SizedBox.shrink(),
            if (!_splashDone)
              FadeTransition(
                opacity: _splash,
                child: SplashScreen(animation: _splash),
              ),
          ],
        );
      },
    );
  }
}
