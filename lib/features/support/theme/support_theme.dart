import 'package:flutter/material.dart';

/// ============================================================================
/// Support Module Theme
/// Used across the entire Support feature.
/// ============================================================================

class SupportTheme {
  const SupportTheme._();
}

/// ============================================================================
/// Colors
/// ============================================================================

class SupportColors {
  SupportColors._();

  /// Brand
  static const Color primary = Color(0xFFFF8A00);
  static const Color secondary = Color(0xFFFF5E00);

  /// Background
  // static const Color background = Color(0xFFF8F9FB);
  // static const Color card = Colors.white;

  static const Color background = Color(0xFFF2F2F2);
  static const Color card = Color(0xFFFFFFFF);

  /// Text
  static const Color textPrimary = Color(0xFF1F2937);
  static const Color textSecondary = Color(0xFF6B7280);
  static const Color textHint = Color(0xFF9CA3AF);

  /// Divider
  static const Color divider = Color(0xFFE5E7EB);

  /// Status
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF57C00);
  static const Color danger = Color(0xFFD32F2F);
  static const Color info = Color(0xFF1976D2);

  /// Ticket Status
  static const Color open = Color(0xFF1976D2);
  static const Color assigned = Color(0xFFFF8A00);
  static const Color inProgress = Color(0xFFFF5722);
  static const Color waiting = Color(0xFF7B1FA2);
  static const Color resolved = Color(0xFF2E7D32);
  static const Color closed = Color(0xFF757575);

  /// Priority
  static const Color low = Color(0xFF43A047);
  static const Color medium = Color(0xFFFF9800);
  static const Color high = Color(0xFFFF5722);
  static const Color critical = Color(0xFFD32F2F);
}

/// ============================================================================
/// Radius
/// ============================================================================

class SupportRadius {
  SupportRadius._();

  static const BorderRadius xs =
  BorderRadius.all(Radius.circular(8));

  static const BorderRadius sm =
  BorderRadius.all(Radius.circular(12));

  static const BorderRadius md =
  BorderRadius.all(Radius.circular(16));

  static const BorderRadius lg =
  BorderRadius.all(Radius.circular(20));

  static const BorderRadius xl =
  BorderRadius.all(Radius.circular(28));
}

/// ============================================================================
/// Padding
/// ============================================================================

class SupportSpacing {
  SupportSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 16;
  static const double lg = 24;
  static const double xl = 32;

  static const EdgeInsets page =
  EdgeInsets.all(16);

  static const EdgeInsets card =
  EdgeInsets.all(16);

  static const EdgeInsets section =
  EdgeInsets.symmetric(
    horizontal: 16,
    vertical: 12,
  );
}

/// ============================================================================
/// Shadows
/// ============================================================================

class SupportShadows {
  SupportShadows._();

  static List<BoxShadow> get card =>
      [
        BoxShadow(
          color: Colors.black.withOpacity(.05),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ];

  static List<BoxShadow> primary(Color color) =>
      [
        BoxShadow(
          color: color.withOpacity(.18),
          blurRadius: 16,
          offset: const Offset(0, 8),
        ),
      ];
}

/// ============================================================================
/// Text Styles
/// ============================================================================

class SupportTextStyles {
  SupportTextStyles._();

  static const TextStyle title = TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: SupportColors.textPrimary,
  );

  static const TextStyle heading = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: SupportColors.textPrimary,
  );

  static const TextStyle subtitle = TextStyle(
    fontSize: 15,
    fontWeight: FontWeight.w600,
    color: SupportColors.textPrimary,
  );

  static const TextStyle body = TextStyle(
    fontSize: 14,
    color: SupportColors.textSecondary,
    height: 1.5,
  );

  static const TextStyle caption = TextStyle(
    fontSize: 12,
    color: SupportColors.textHint,
  );

  static const TextStyle button = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    color: Colors.white,
  );
}

/// ============================================================================
/// Animation
/// ============================================================================

class SupportAnimation {
  SupportAnimation._();

  static const Duration fast =
  Duration(milliseconds: 150);

  static const Duration normal =
  Duration(milliseconds: 250);

  static const Duration slow =
  Duration(milliseconds: 400);
}