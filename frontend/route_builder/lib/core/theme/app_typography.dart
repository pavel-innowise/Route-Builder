import 'package:flutter/painting.dart';

import 'app_colors.dart';

/// Type tokens from the design. Line heights are given in px in the design and
/// expressed here as `height` multipliers so they scale with the text scaler.
abstract final class AppTypography {
  static const String sans = 'Heebo';
  static const String mono = 'IBMPlexMono';

  static TextStyle _s(
    double size,
    double lineHeight, {
    FontWeight weight = FontWeight.w400,
    Color color = AppColors.textPrimary,
    String family = sans,
  }) => TextStyle(
    fontFamily: family,
    fontSize: size,
    height: lineHeight / size,
    fontWeight: weight,
    color: color,
  );

  static final TextStyle headerTitle = _s(20, 28, weight: FontWeight.w800);
  static final TextStyle headerTitleCompact = _s(
    15,
    20,
    weight: FontWeight.w700,
  );
  static final TextStyle headerStats = _s(
    12,
    16,
    color: AppColors.textSecondary,
  );

  static final TextStyle tabActive = _s(
    14,
    20,
    weight: FontWeight.w700,
    color: AppColors.primary,
  );
  static final TextStyle tabInactive = _s(
    14,
    20,
    color: AppColors.textSecondary,
  );

  static final TextStyle modeTitle = _s(15, 20, weight: FontWeight.w700);
  static final TextStyle modeSubtitle = _s(
    11,
    15,
    color: AppColors.textSecondary,
  );
  static final TextStyle badgeNew = _s(11, 15, weight: FontWeight.w700);

  static final TextStyle searchInput = _s(14, 20);
  static final TextStyle searchPlaceholder = _s(
    14,
    20,
    color: AppColors.textSecondary,
  );

  static final TextStyle groupHeader = _s(
    12,
    16,
    weight: FontWeight.w700,
    color: AppColors.textSecondary,
  );
  static final TextStyle avatarInitials = _s(12, 16, weight: FontWeight.w700);
  static final TextStyle rowName = _s(14, 20);
  static final TextStyle rowAddress = _s(
    12,
    16,
    color: AppColors.textSecondary,
  );
  static final TextStyle rowPhone = _s(13, 18, color: AppColors.textSecondary);

  static final TextStyle quantityPill = _s(
    12,
    16,
    weight: FontWeight.w500,
    color: AppColors.primary,
    family: mono,
  );
  static final TextStyle quantityPillSmall = _s(
    11,
    15,
    weight: FontWeight.w500,
    color: AppColors.primary,
    family: mono,
  );
  static final TextStyle stepperValue = _s(
    24,
    30,
    weight: FontWeight.w500,
    family: mono,
  );

  static final TextStyle popoverLabel = _s(
    13,
    18,
    color: AppColors.textSecondary,
  );
  static final TextStyle buttonSmall = _s(
    14,
    20,
    weight: FontWeight.w700,
    color: AppColors.surface,
  );
  static final TextStyle buttonLarge = _s(
    15,
    20,
    weight: FontWeight.w700,
    color: AppColors.surface,
  );
  static final TextStyle buttonLargeDisabled = _s(
    15,
    20,
    weight: FontWeight.w700,
    color: AppColors.buttonDisabledText,
  );

  static final TextStyle selectedCardName = _s(13, 18, weight: FontWeight.w500);
  static final TextStyle selectedCardRemove = _s(
    13,
    16,
    color: AppColors.textSecondary,
  );

  static final TextStyle emptyTitle = _s(16, 22, weight: FontWeight.w700);
  static final TextStyle emptyBody = _s(13, 18, color: AppColors.textSecondary);

  // Screen 2 · Instructions (research R11).
  static final TextStyle cardName = _s(15, 23);
  static final TextStyle cardPackages = _s(
    13,
    17,
    weight: FontWeight.w500,
    color: AppColors.primary,
    family: mono,
  );
  static final TextStyle cardAddress = _s(11, 15, color: AppColors.primary);
  static final TextStyle cardSectionLabel = _s(
    11,
    15,
    color: AppColors.textSecondary,
  );
  static final TextStyle instructionsText = _s(15, 23);
  static final TextStyle instructionsPlaceholder = _s(
    15,
    23,
    color: AppColors.textSecondary,
  );
  static final TextStyle counter = _s(
    12,
    16,
    color: AppColors.textSecondary,
    family: mono,
  );
  static final TextStyle clearAll = _s(
    12,
    16,
    color: AppColors.textSecondary,
  ).copyWith(decoration: TextDecoration.underline);
  static final TextStyle clearAllInactive = _s(
    12,
    16,
    color: AppColors.buttonDisabledText,
  ).copyWith(decoration: TextDecoration.underline);
  static final TextStyle warning = _s(12, 16, color: AppColors.warningText);
  static final TextStyle warningIcon = _s(
    10,
    10,
    weight: FontWeight.w700,
    color: AppColors.surface,
  );
  static final TextStyle dropOffLabel = _s(14, 20);
  static final TextStyle cardCaption = _s(
    10.5,
    14,
    color: AppColors.textSecondary,
  );
  static final TextStyle photoLabel = _s(10, 14, color: AppColors.surface);
  static final TextStyle removeLabel = _s(
    14,
    20,
    weight: FontWeight.w700,
    color: AppColors.surface,
  );
  static final TextStyle photosMessage = _s(
    12,
    16,
    color: AppColors.textSecondary,
  );
  static final TextStyle photosRetry = _s(
    12,
    16,
    weight: FontWeight.w500,
    color: AppColors.primary,
  ).copyWith(decoration: TextDecoration.underline);
  static final TextStyle snackBar = _s(14, 20, color: AppColors.surface);

  static final TextStyle alphabetLetter = _s(
    9.5,
    11,
    color: AppColors.textSecondary,
  );
}
