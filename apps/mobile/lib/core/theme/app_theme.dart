import 'package:flutter/material.dart';

/// ThreadLoop Design System v3 tokens mapped to Flutter.
/// Source of truth: DESIGN.md
abstract final class ThreadLoopColors {
  // Core palette
  static const Color forest900 = Color(0xFF0B3D2A);
  static const Color forest800 = Color(0xFF0E5233);
  static const Color green700 = Color(0xFF11643E);
  static const Color green600 = Color(0xFF178A52);
  static const Color green500 = Color(0xFF1E9E5E);
  static const Color mint300 = Color(0xFF9BE3B8);
  static const Color mint100 = Color(0xFFD5EEDD);
  static const Color mint50 = Color(0xFFEAF6EE);
  static const Color greige = Color(0xFFF2EFE6);
  static const Color paper = Color(0xFFF6F7F4);
  static const Color white = Color(0xFFFFFFFF);
  static const Color line = Color(0xFFE3E7E2);
  static const Color lineStrong = Color(0xFF8A948D);
  static const Color ink = Color(0xFF0F1A14);
  static const Color muted = Color(0xFF56625B);
  static const Color mist = Color(0xFFA9C7B6);

  // Logo surface
  static const Color logoBg = Color(0xFF060D0F);
  static const Color logoVolt = Color(0xFFA3F717);

  // Fabric dye colours: fill / text (on tint) / tint
  static const Color cottonFill = Color(0xFF3B5BA9);
  static const Color cottonText = Color(0xFF2C4583);
  static const Color cottonTint = Color(0xFFE9EEFA);

  static const Color polyesterFill = Color(0xFFE0573B);
  static const Color polyesterText = Color(0xFFA93A22);
  static const Color polyesterTint = Color(0xFFFDECE6);

  static const Color viscoseFill = Color(0xFFE8A317);
  static const Color viscoseText = Color(0xFF7A5200);
  static const Color viscoseTint = Color(0xFFFDF3DA);

  static const Color blendFill = Color(0xFF8E4C8F);
  static const Color blendText = Color(0xFF713A72);
  static const Color blendTint = Color(0xFFF5EAF5);

  static const Color otherFill = Color(0xFF6B7280);
  static const Color otherText = Color(0xFF4A5560);
  static const Color otherTint = Color(0xFFEEF0EE);

  // Status colours
  static const Color okText = Color(0xFF11643E);
  static const Color okBg = Color(0xFFEAF6EE);
  static const Color progressText = Color(0xFF2F4E8C);
  static const Color progressBg = Color(0xFFEAF0FA);
  static const Color attentionText = Color(0xFF8A5300);
  static const Color attentionBg = Color(0xFFFFF3D9);
  static const Color problemText = Color(0xFFB42318);
  static const Color problemBg = Color(0xFFFDECEA);
  static const Color idleText = Color(0xFF4A5560);
  static const Color idleBg = Color(0xFFEEF0EE);

  static const List<Color> fabricDyes = [
    cottonFill,
    polyesterFill,
    viscoseFill,
    blendFill,
    otherFill,
  ];
}

abstract final class ThreadLoopRadii {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 20;
  static const double pill = 999;
}

abstract final class ThreadLoopMotion {
  static const Duration quick = Duration(milliseconds: 120);
  static const Duration move = Duration(milliseconds: 220);
  static const Duration fill = Duration(milliseconds: 500);
  static const Curve easeMove = Cubic(0.2, 0.7, 0.2, 1.0);
}

abstract final class ThreadLoopTheme {
  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: ThreadLoopColors.paper,
      colorScheme: const ColorScheme.light(
        primary: ThreadLoopColors.green700,
        onPrimary: ThreadLoopColors.white,
        secondary: ThreadLoopColors.mint300,
        onSecondary: ThreadLoopColors.forest900,
        surface: ThreadLoopColors.white,
        onSurface: ThreadLoopColors.ink,
        outline: ThreadLoopColors.line,
      ),
      textTheme: base.textTheme.apply(
        bodyColor: ThreadLoopColors.ink,
        displayColor: ThreadLoopColors.ink,
      ),
    );
  }
}
