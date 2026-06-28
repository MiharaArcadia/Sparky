import 'package:flutter/material.dart';

/// ArcadiaApps / Sparky design tokens.
/// All values are mandated by the app spec (section 2). Do not deviate.
class AppColors {
  AppColors._();

  static const primary = Color(0xFFFF6B35); // CTAs, rings, highlights, accent
  static const bg = Color(0xFF1A1A2E); // app background (dark mode)
  static const surface = Color(0xFF2D2D44); // cards, modal, bottomsheet
  static const surface2 = Color(0xFF3A3A55); // input fields, secondary cards
  static const text = Color(0xFFF0F0F0); // primary text
  static const textMuted = Color(0xFF888888); // secondary text, labels
  static const success = Color(0xFF4CAF50); // budget green, positive values
  static const warning = Color(0xFFFF9800); // budget 80% reached
  static const danger = Color(0xFFF44336); // budget exceeded, negative
  static const white = Color(0xFFFFFFFF); // text on colored surfaces

  /// Palette offered in the category color picker.
  static const categoryPalette = <Color>[
    Color(0xFFFF6B35),
    Color(0xFF4CAF50),
    Color(0xFF42A5F5),
    Color(0xFFAB47BC),
    Color(0xFFFFB300),
    Color(0xFF26C6DA),
    Color(0xFFEC407A),
    Color(0xFF8D6E63),
    Color(0xFF66BB6A),
    Color(0xFF5C6BC0),
    Color(0xFFEF5350),
    Color(0xFF78909C),
  ];
}

/// Spacing scale: 4 / 8 / 12 / 16 / 24 / 32 / 48 px.
class AppSpacing {
  AppSpacing._();
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;
  static const xxxl = 48.0;
}

/// Border radii: 16 cards, 12 buttons, 8 inputs.
class AppRadius {
  AppRadius._();
  static const card = 16.0;
  static const button = 12.0;
  static const input = 8.0;
  static const pill = 999.0;
}

class AppShadows {
  AppShadows._();
  static const elevation1 = <BoxShadow>[
    BoxShadow(color: Color(0x4D000000), blurRadius: 8, offset: Offset(0, 2)),
  ];
  static const elevation2 = <BoxShadow>[
    BoxShadow(color: Color(0x66000000), blurRadius: 16, offset: Offset(0, 4)),
  ];
}

class AppDurations {
  AppDurations._();
  static const ring = Duration(milliseconds: 600); // ring chart animation
}
