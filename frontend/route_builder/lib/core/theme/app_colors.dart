import 'dart:ui' show Color;

/// Color tokens taken from `designs/Route Builder - Screens.html` (research R11).
///
/// Widgets must use these tokens instead of literal colors (Constitution III).
abstract final class AppColors {
  static const Color primary = Color(0xFF0D6E76);
  static const Color primaryTint = Color(0xFFE3F0F1);
  static const Color textPrimary = Color(0xFF16232E);
  static const Color textSecondary = Color(0xFF6B7C8A);
  static const Color border = Color(0xFFDFE5E9);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color screenBackground = Color(0xFFEEF1F3);
  static const Color checkboxBorder = Color(0xFFC3CDD4);
  static const Color highlight = Color(0xFFFFEDA8);
  static const Color buttonDisabled = Color(0xFFD6DEE2);
  static const Color buttonDisabledText = Color(0xFF93A3AC);
  static const Color letterInactive = Color(0xFFC3CDD4);

  /// Popover scrim: rgba(22, 35, 46, 0.38).
  static const Color scrim = Color(0x6116232E);

  /// Popover shadow: rgba(10, 25, 35, 0.20).
  static const Color popoverShadow = Color(0x330A1923);

  // Screen 2 · Instructions (research R11, design states 5–7).
  static const Color feedBackground = Color(0xFFCBD7DD);

  /// Decorative circles: rgba(13, 110, 118, 0.10).
  static const Color feedDecor = Color(0x1A0D6E76);
  static const Color cardSurface = Color(0xFFF7FAFB);

  /// Card shadow: rgba(10, 25, 35, 0.18), 0 8 24.
  static const Color cardShadow = Color(0x2E0A1923);
  static const Color warning = Color(0xFFB4762A);
  static const Color warningText = Color(0xFF8A5A1E);
  static const Color removeArea = Color(0xFF33454F);
  static const Color indicatorDot = Color(0xFFBFCCD2);
  static const Color photoStripeA = Color(0xFFDCE4E8);
  static const Color photoStripeB = Color(0xFFE9EEF1);

  /// Photo label strip: rgba(22, 35, 46, 0.62).
  static const Color photoLabelScrim = Color(0x9E16232E);

  /// Avatar backgrounds, cycled by stop id (as in the design's rows).
  static const List<Color> avatarPalette = <Color>[
    Color(0xFFDCEAEA),
    Color(0xFFEAE3D8),
    Color(0xFFE1E6EF),
    Color(0xFFEFE2E4),
    Color(0xFFE6EADF),
  ];
}
