import 'package:flutter/material.dart';

import '../../core/constants.dart';

/// Branded launch splash: ArcadiaApps logo on the app background. Shown once on
/// cold start as an overlay above the router, then faded out. Pure visual — no
/// navigation. Works identically on Windows and Android.
class SplashScreen extends StatelessWidget {
  final Animation<double> animation;
  const SplashScreen({super.key, required this.animation});

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: AppColors.bg,
      child: Center(
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(
            CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
          ),
          child: Image.asset(
            'assets/Arcadia_Apps_transparent.png',
            width: 260,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Text(
              'ArcadiaApps',
              style: TextStyle(
                  color: AppColors.text,
                  fontSize: 24,
                  fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}
