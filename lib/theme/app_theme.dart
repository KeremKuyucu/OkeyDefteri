import 'package:dynamic_color/dynamic_color.dart';
import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';

/// Dinamik renk kapalıyken veya desteklenmeyen platformlarda kullanılacak
/// hazır Material 3 seed paletleri.
enum OkeySeedPalette {
  feltGreen(seedColor: Color(0xFF2E7D32)),
  lavender(seedColor: Color(0xFF6750A4)),
  oceanBlue(seedColor: Color(0xFF0061A4)),
  terracotta(seedColor: Color(0xFF9C4130));

  final Color seedColor;

  const OkeySeedPalette({required this.seedColor});

  String label(AppLocalizations l10n) => switch (this) {
    feltGreen => l10n.settingsPaletteFeltGreen,
    lavender => l10n.settingsPaletteLavender,
    oceanBlue => l10n.settingsPaletteOceanBlue,
    terracotta => l10n.settingsPaletteTerracotta,
  };

  static OkeySeedPalette fromName(String? name) {
    if (name == null) return OkeySeedPalette.feltGreen;
    for (final value in OkeySeedPalette.values) {
      if (value.name == name) return value;
    }
    return OkeySeedPalette.feltGreen;
  }
}

/// Skor anlamlarını (iyi/düşük puan, ceza/yüksek puan, uyarı, okey bonusu)
/// dinamik Material You renkleriyle uyumlu ve okunaklı tutan ThemeExtension.
@immutable
class OkeyScoreColors extends ThemeExtension<OkeyScoreColors> {
  static const Color _goodBaseSeed = Color(0xFF2E7D32);
  static const Color _warningBaseSeed = Color(0xFFB26A00);
  static const Color _specialBaseSeed = Color(0xFF6750A4);

  final Color good;
  final Color onGood;
  final Color goodContainer;
  final Color onGoodContainer;

  final Color penalty;
  final Color onPenalty;
  final Color penaltyContainer;
  final Color onPenaltyContainer;

  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;

  final Color special;
  final Color onSpecial;
  final Color specialContainer;
  final Color onSpecialContainer;

  const OkeyScoreColors({
    required this.good,
    required this.onGood,
    required this.goodContainer,
    required this.onGoodContainer,
    required this.penalty,
    required this.onPenalty,
    required this.penaltyContainer,
    required this.onPenaltyContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.special,
    required this.onSpecial,
    required this.specialContainer,
    required this.onSpecialContainer,
  });

  factory OkeyScoreColors.fromColorScheme(ColorScheme colorScheme) {
    final harmonizedScheme = colorScheme.harmonized();
    final primary = harmonizedScheme.primary;
    final brightness = harmonizedScheme.brightness;

    final goodScheme = ColorScheme.fromSeed(
      seedColor: _goodBaseSeed.harmonizeWith(primary),
      brightness: brightness,
    );
    final warningScheme = ColorScheme.fromSeed(
      seedColor: _warningBaseSeed.harmonizeWith(primary),
      brightness: brightness,
    );
    final specialScheme = ColorScheme.fromSeed(
      seedColor: _specialBaseSeed.harmonizeWith(primary),
      brightness: brightness,
    );

    return OkeyScoreColors(
      good: goodScheme.primary,
      onGood: goodScheme.onPrimary,
      goodContainer: goodScheme.primaryContainer,
      onGoodContainer: goodScheme.onPrimaryContainer,
      penalty: harmonizedScheme.error,
      onPenalty: harmonizedScheme.onError,
      penaltyContainer: harmonizedScheme.errorContainer,
      onPenaltyContainer: harmonizedScheme.onErrorContainer,
      warning: warningScheme.primary,
      onWarning: warningScheme.onPrimary,
      warningContainer: warningScheme.primaryContainer,
      onWarningContainer: warningScheme.onPrimaryContainer,
      special: specialScheme.primary,
      onSpecial: specialScheme.onPrimary,
      specialContainer: specialScheme.primaryContainer,
      onSpecialContainer: specialScheme.onPrimaryContainer,
    );
  }

  static OkeyScoreColors of(BuildContext context) {
    final ext = Theme.of(context).extension<OkeyScoreColors>();
    if (ext != null) return ext;
    return OkeyScoreColors.fromColorScheme(Theme.of(context).colorScheme);
  }

  /// Puan değerinin anlamına göre ön plan rengini döndürür.
  /// 101/Americano'da negatif skor iyidir; Klasik Okey'de pozitif skor iyidir.
  Color forScore(
    int score,
    ColorScheme scheme, {
    bool isHigherBetter = false,
  }) {
    if (score == 0) return scheme.onSurface;
    final isGood = isHigherBetter ? score > 0 : score < 0;
    return isGood ? good : penalty;
  }

  /// Puan rozeti için tonal arka plan rengi.
  Color containerForScore(
    int score,
    ColorScheme scheme, {
    bool isHigherBetter = false,
  }) {
    if (score == 0) return scheme.surfaceContainerHighest;
    final isGood = isHigherBetter ? score > 0 : score < 0;
    return isGood ? goodContainer : penaltyContainer;
  }

  /// Puan rozeti üzerindeki metin rengi.
  Color onContainerForScore(
    int score,
    ColorScheme scheme, {
    bool isHigherBetter = false,
  }) {
    if (score == 0) return scheme.onSurface;
    final isGood = isHigherBetter ? score > 0 : score < 0;
    return isGood ? onGoodContainer : onPenaltyContainer;
  }

  @override
  OkeyScoreColors copyWith({
    Color? good,
    Color? onGood,
    Color? goodContainer,
    Color? onGoodContainer,
    Color? penalty,
    Color? onPenalty,
    Color? penaltyContainer,
    Color? onPenaltyContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? special,
    Color? onSpecial,
    Color? specialContainer,
    Color? onSpecialContainer,
  }) {
    return OkeyScoreColors(
      good: good ?? this.good,
      onGood: onGood ?? this.onGood,
      goodContainer: goodContainer ?? this.goodContainer,
      onGoodContainer: onGoodContainer ?? this.onGoodContainer,
      penalty: penalty ?? this.penalty,
      onPenalty: onPenalty ?? this.onPenalty,
      penaltyContainer: penaltyContainer ?? this.penaltyContainer,
      onPenaltyContainer: onPenaltyContainer ?? this.onPenaltyContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      special: special ?? this.special,
      onSpecial: onSpecial ?? this.onSpecial,
      specialContainer: specialContainer ?? this.specialContainer,
      onSpecialContainer: onSpecialContainer ?? this.onSpecialContainer,
    );
  }

  @override
  OkeyScoreColors lerp(covariant ThemeExtension<OkeyScoreColors>? other, double t) {
    if (other is! OkeyScoreColors) return this;
    return OkeyScoreColors(
      good: Color.lerp(good, other.good, t)!,
      onGood: Color.lerp(onGood, other.onGood, t)!,
      goodContainer: Color.lerp(goodContainer, other.goodContainer, t)!,
      onGoodContainer: Color.lerp(onGoodContainer, other.onGoodContainer, t)!,
      penalty: Color.lerp(penalty, other.penalty, t)!,
      onPenalty: Color.lerp(onPenalty, other.onPenalty, t)!,
      penaltyContainer: Color.lerp(penaltyContainer, other.penaltyContainer, t)!,
      onPenaltyContainer:
          Color.lerp(onPenaltyContainer, other.onPenaltyContainer, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      onWarning: Color.lerp(onWarning, other.onWarning, t)!,
      warningContainer: Color.lerp(warningContainer, other.warningContainer, t)!,
      onWarningContainer:
          Color.lerp(onWarningContainer, other.onWarningContainer, t)!,
      special: Color.lerp(special, other.special, t)!,
      onSpecial: Color.lerp(onSpecial, other.onSpecial, t)!,
      specialContainer: Color.lerp(specialContainer, other.specialContainer, t)!,
      onSpecialContainer:
          Color.lerp(onSpecialContainer, other.onSpecialContainer, t)!,
    );
  }
}

class AppTheme {
  static const Color defaultSeedColor = Color(0xFF2E7D32);
  static const List<FontFeature> tabularFigures = [
    FontFeature.tabularFigures(),
  ];

  static ColorScheme buildColorScheme({
    required Brightness brightness,
    required bool useDynamicColor,
    required OkeySeedPalette seedPalette,
    ColorScheme? dynamicScheme,
  }) {
    final base = (useDynamicColor && dynamicScheme != null)
        ? dynamicScheme
        : ColorScheme.fromSeed(
            seedColor: seedPalette.seedColor,
            brightness: brightness,
          );
    return base.harmonized();
  }

  static ThemeData buildTheme(ColorScheme colorScheme) {
    final scoreColors = OkeyScoreColors.fromColorScheme(colorScheme);

    return ThemeData(
      useMaterial3: true,
      brightness: colorScheme.brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colorScheme.surface,
      extensions: [scoreColors],
      appBarTheme: AppBarTheme(
        backgroundColor: colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
        surfaceTintColor: colorScheme.surfaceTint,
        elevation: 0,
        scrolledUnderElevation: 2,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.1,
        ),
        iconTheme: IconThemeData(color: colorScheme.onSurface),
      ),
      cardTheme: CardThemeData(
        color: colorScheme.surfaceContainerLow,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
      ),
      bottomAppBarTheme: BottomAppBarThemeData(
        color: colorScheme.surfaceContainer,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        elevation: 1,
        highlightElevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          side: BorderSide(color: colorScheme.outlineVariant),
          textStyle: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: colorScheme.secondaryContainer,
          selectedForegroundColor: colorScheme.onSecondaryContainer,
          foregroundColor: colorScheme.onSurfaceVariant,
          side: BorderSide(color: colorScheme.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        selectedColor: colorScheme.secondaryContainer,
        secondarySelectedColor: colorScheme.secondaryContainer,
        labelStyle: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        secondaryLabelStyle: TextStyle(
          color: colorScheme.onSecondaryContainer,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        side: BorderSide.none,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        labelStyle: TextStyle(color: colorScheme.onSurfaceVariant),
        hintStyle: TextStyle(
          color: colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: colorScheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(28),
        ),
        titleTextStyle: TextStyle(
          color: colorScheme.onSurface,
          fontSize: 20,
          fontWeight: FontWeight.w700,
        ),
        contentTextStyle: TextStyle(
          color: colorScheme.onSurfaceVariant,
          fontSize: 14,
          height: 1.45,
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: colorScheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        showDragHandle: true,
        dragHandleColor: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: colorScheme.inverseSurface,
        contentTextStyle: TextStyle(
          color: colorScheme.onInverseSurface,
          fontSize: 14,
          fontWeight: FontWeight.w500,
        ),
        actionTextColor: colorScheme.inversePrimary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        elevation: 2,
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: colorScheme.surfaceContainerHigh,
        surfaceTintColor: Colors.transparent,
        elevation: 3,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: colorScheme.primary,
        unselectedLabelColor: colorScheme.onSurfaceVariant,
        indicatorColor: colorScheme.primary,
        dividerColor: colorScheme.outlineVariant,
        labelStyle: const TextStyle(
          fontWeight: FontWeight.w700,
          fontSize: 13,
        ),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 13,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: colorScheme.onSurfaceVariant,
        textColor: colorScheme.onSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: colorScheme.outlineVariant,
        thickness: 1,
      ),
    );
  }
}
