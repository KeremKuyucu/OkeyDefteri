import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vibration/vibration.dart';

import '../theme/app_theme.dart';

@immutable
class AppThemePreferences {
  final ThemeMode themeMode;
  final bool useDynamicColor;
  final OkeySeedPalette seedPalette;

  const AppThemePreferences({
    this.themeMode = ThemeMode.system,
    this.useDynamicColor = true,
    this.seedPalette = OkeySeedPalette.feltGreen,
  });

  AppThemePreferences copyWith({
    ThemeMode? themeMode,
    bool? useDynamicColor,
    OkeySeedPalette? seedPalette,
  }) {
    return AppThemePreferences(
      themeMode: themeMode ?? this.themeMode,
      useDynamicColor: useDynamicColor ?? this.useDynamicColor,
      seedPalette: seedPalette ?? this.seedPalette,
    );
  }

  @override
  bool operator ==(Object other) {
    return other is AppThemePreferences &&
        other.themeMode == themeMode &&
        other.useDynamicColor == useDynamicColor &&
        other.seedPalette == seedPalette;
  }

  @override
  int get hashCode => Object.hash(themeMode, useDynamicColor, seedPalette);
}

class SettingsService {
  static const String _vibrationKey = 'vibration_enabled';
  static const String _soundKey = 'sound_enabled';
  static const String _telemetryKey = 'telemetry_enabled';
  static const String _languageKey = 'app_language';
  static const String _toxicNicknamesKey = 'toxic_nicknames_enabled';
  static const String _themeModeKey = 'theme_mode';
  static const String _useDynamicColorKey = 'use_dynamic_color';
  static const String _seedPaletteKey = 'seed_palette';
  static const String _quickTipsDismissedKey = 'quick_tips_dismissed';

  static SharedPreferences? _prefs;

  static final ValueNotifier<AppThemePreferences> themeNotifier =
      ValueNotifier<AppThemePreferences>(const AppThemePreferences());

  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    themeNotifier.value = AppThemePreferences(
      themeMode: getThemeMode(),
      useDynamicColor: getUseDynamicColor(),
      seedPalette: getSeedPalette(),
    );
  }

  static String getLanguage() {
    return _prefs?.getString(_languageKey) ?? 'eng';
  }

  static Future<void> setLanguage(String value) async {
    await _prefs?.setString(_languageKey, value);
  }

  static bool getVibrationEnabled() {
    return _prefs?.getBool(_vibrationKey) ?? true;
  }

  static Future<void> setVibrationEnabled(bool value) async {
    await _prefs?.setBool(_vibrationKey, value);
  }

  static bool getSoundEnabled() {
    return _prefs?.getBool(_soundKey) ?? true;
  }

  static Future<void> setSoundEnabled(bool value) async {
    await _prefs?.setBool(_soundKey, value);
  }

  static bool getTelemetryEnabled() {
    return _prefs?.getBool(_telemetryKey) ?? true;
  }

  static Future<void> setTelemetryEnabled(bool value) async {
    await _prefs?.setBool(_telemetryKey, value);
  }

  static bool getToxicNicknamesEnabled() {
    return _prefs?.getBool(_toxicNicknamesKey) ?? false;
  }

  static Future<void> setToxicNicknamesEnabled(bool value) async {
    await _prefs?.setBool(_toxicNicknamesKey, value);
  }

  static ThemeMode getThemeMode() {
    final raw = _prefs?.getString(_themeModeKey);
    switch (raw) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      case 'system':
      default:
        return ThemeMode.system;
    }
  }

  static Future<void> setThemeMode(ThemeMode mode) async {
    await _prefs?.setString(_themeModeKey, mode.name);
    themeNotifier.value = themeNotifier.value.copyWith(themeMode: mode);
  }

  static bool getUseDynamicColor() {
    return _prefs?.getBool(_useDynamicColorKey) ?? true;
  }

  static Future<void> setUseDynamicColor(bool value) async {
    await _prefs?.setBool(_useDynamicColorKey, value);
    themeNotifier.value = themeNotifier.value.copyWith(useDynamicColor: value);
  }

  static OkeySeedPalette getSeedPalette() {
    return OkeySeedPalette.fromName(_prefs?.getString(_seedPaletteKey));
  }

  static Future<void> setSeedPalette(OkeySeedPalette palette) async {
    await _prefs?.setString(_seedPaletteKey, palette.name);
    themeNotifier.value = themeNotifier.value.copyWith(seedPalette: palette);
  }

  static bool getQuickTipsDismissed() {
    return _prefs?.getBool(_quickTipsDismissedKey) ?? false;
  }

  static Future<void> setQuickTipsDismissed(bool value) async {
    await _prefs?.setBool(_quickTipsDismissedKey, value);
  }
}

class AudioVibrationService {
  static final AudioPlayer _audioPlayer = AudioPlayer();

  static Future<void> playClickSound() async {
    final isSoundEnabled = SettingsService.getSoundEnabled();
    if (isSoundEnabled) {
      try {
        await _audioPlayer.play(AssetSource('sounds/click.mp3'));
      } catch (e) {
        // Ignore sound errors
      }
    }
  }

  static Future<void> vibrate() async {
    final isVibrationEnabled = SettingsService.getVibrationEnabled();
    if (isVibrationEnabled) {
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator) {
          Vibration.vibrate(duration: 50);
        }
      } catch (e) {
        // Ignore vibration errors
      }
    }
  }

  static Future<void> vibrateHeavy() async {
    final isVibrationEnabled = SettingsService.getVibrationEnabled();
    if (isVibrationEnabled) {
      try {
        final hasVibrator = await Vibration.hasVibrator();
        if (hasVibrator) {
          Vibration.vibrate(duration: 150);
        }
      } catch (e) {
        // Ignore vibration errors
      }
    }
  }
}
