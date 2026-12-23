import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../main.dart';
import '../services/ad_service.dart';
import '../services/localization_service.dart';
import '../services/purchase_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';
import 'developer_info.dart';
import 'pro_upgrade_sheet.dart';

class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => const SettingsSheet(),
    );
  }

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  Future<void> _openPrivacyPolicy() async {
    final lang = Localization.currentLanguage == 'tur' ? 'tr' : 'en';
    final url = Uri.parse('https://kuyucu.dev/auth/$lang/privacy');
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      debugPrint('Gizlilik politikası açılamadı: $url');
    }
  }

  late bool _isVibrationEnabled;
  late bool _isSoundEnabled;
  late bool _isTelemetryEnabled;

  @override
  void initState() {
    super.initState();
    _isVibrationEnabled = SettingsService.getVibrationEnabled();
    _isSoundEnabled = SettingsService.getSoundEnabled();
    _isTelemetryEnabled = SettingsService.getTelemetryEnabled();
  }

  Future<void> _handleTelemetryChange(bool value) async {
    if (!value) {
      final colorScheme = Theme.of(context).colorScheme;
      final shouldDisable = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Icon(
            Icons.security_rounded,
            color: colorScheme.error,
          ),
          title: Text(Localization.t('settings.telemetry_dialog_title')),
          content: Text(Localization.t('settings.telemetry_message')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(Localization.t('settings.keep_enabled')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.errorContainer,
                foregroundColor: colorScheme.onErrorContainer,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(Localization.t('settings.disable_anyway')),
            ),
          ],
        ),
      );
      if (shouldDisable != true) return;
    }

    await SettingsService.setTelemetryEnabled(value);
    if (mounted) {
      setState(() => _isTelemetryEnabled = value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ValueListenableBuilder<AppThemePreferences>(
      valueListenable: SettingsService.themeNotifier,
      builder: (context, themePrefs, _) {
        return DraggableScrollableSheet(
          initialChildSize: 0.78,
          minChildSize: 0.5,
          maxChildSize: 0.94,
          expand: false,
          builder: (context, scrollController) {
            return ListView(
              controller: scrollController,
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 4,
                bottom: MediaQuery.paddingOf(context).bottom + 24,
              ),
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    Localization.t('settings.title'),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // ── Okey Defteri Pro (yalnızca Android) ──
                if (PurchaseService.isSupported) ...[
                  const _ProCard(),
                  const SizedBox(height: 20),
                ],

                // ── Görünüm / Tema Bölümü ──
                _SectionLabel(label: Localization.t('settings.appearance')),
                const SizedBox(height: 8),
                Card.filled(
                  color: colorScheme.surfaceContainerHigh,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          Localization.t('settings.theme_mode'),
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: SegmentedButton<ThemeMode>(
                            showSelectedIcon: false,
                            segments: [
                              ButtonSegment<ThemeMode>(
                                value: ThemeMode.system,
                                icon: const Icon(
                                  Icons.brightness_auto_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  Localization.t('settings.theme_system'),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              ButtonSegment<ThemeMode>(
                                value: ThemeMode.light,
                                icon: const Icon(
                                  Icons.light_mode_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  Localization.t('settings.theme_light'),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              ButtonSegment<ThemeMode>(
                                value: ThemeMode.dark,
                                icon: const Icon(
                                  Icons.dark_mode_rounded,
                                  size: 18,
                                ),
                                label: Text(
                                  Localization.t('settings.theme_dark'),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                            selected: {themePrefs.themeMode},
                            onSelectionChanged: (selection) {
                              SettingsService.setThemeMode(selection.first);
                            },
                          ),
                        ),
                        const SizedBox(height: 12),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          secondary: Icon(
                            Icons.palette_outlined,
                            color: colorScheme.primary,
                          ),
                          title: Text(
                            Localization.t('settings.dynamic_color'),
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            Localization.t('settings.dynamic_color_subtitle'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          value: themePrefs.useDynamicColor,
                          onChanged: (value) {
                            SettingsService.setUseDynamicColor(value);
                          },
                        ),
                        const SizedBox(height: 8),
                        AnimatedOpacity(
                          duration: const Duration(milliseconds: 200),
                          opacity: themePrefs.useDynamicColor ? 0.45 : 1.0,
                          child: IgnorePointer(
                            ignoring: themePrefs.useDynamicColor,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  Localization.t('settings.color_palette'),
                                  style: theme.textTheme.labelLarge?.copyWith(
                                    color: colorScheme.onSurfaceVariant,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                _SeedPalettePicker(
                                  selectedPalette: themePrefs.seedPalette,
                                  brightness: theme.brightness,
                                  onSelected: SettingsService.setSeedPalette,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const _ThemeLivePreview(),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                // ── Genel Ayarlar ──
                _SectionLabel(label: Localization.t('settings.general')),
                const SizedBox(height: 8),
                Card.filled(
                  color: colorScheme.surfaceContainerHigh,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          Icons.language_rounded,
                          color: colorScheme.primary,
                        ),
                        title: Text(Localization.t('settings.language')),
                        trailing: DropdownButton<String>(
                          value: Localization.currentLanguage,
                          dropdownColor: colorScheme.surfaceContainerHighest,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurface,
                            fontWeight: FontWeight.w600,
                          ),
                          underline: const SizedBox.shrink(),
                          borderRadius: BorderRadius.circular(14),
                          icon: Icon(
                            Icons.arrow_drop_down_rounded,
                            color: colorScheme.primary,
                          ),
                          items: Localization.supportedLanguages.map((lang) {
                            return DropdownMenuItem<String>(
                              value: lang,
                              child: Text(Localization.getDisplayName(lang)),
                            );
                          }).toList(),
                          onChanged: (newValue) async {
                            if (newValue != null &&
                                newValue != Localization.currentLanguage) {
                              await SettingsService.setLanguage(newValue);
                              await Localization.changeLanguage(newValue);
                              if (context.mounted) {
                                Navigator.pop(context);
                                OkeyDefteriApp.restartApp(context);
                              }
                            }
                          },
                        ),
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        secondary: Icon(
                          Icons.vibration_rounded,
                          color: colorScheme.primary,
                        ),
                        title: Text(Localization.t('settings.vibration')),
                        value: _isVibrationEnabled,
                        onChanged: (v) async {
                          await SettingsService.setVibrationEnabled(v);
                          setState(() => _isVibrationEnabled = v);
                          if (v) {
                            AudioVibrationService.vibrate();
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        secondary: Icon(
                          Icons.volume_up_rounded,
                          color: colorScheme.primary,
                        ),
                        title: Text(Localization.t('settings.sound_effects')),
                        value: _isSoundEnabled,
                        onChanged: (v) async {
                          await SettingsService.setSoundEnabled(v);
                          setState(() => _isSoundEnabled = v);
                          if (v) {
                            AudioVibrationService.playClickSound();
                          }
                        },
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      SwitchListTile(
                        secondary: Icon(
                          Icons.security_rounded,
                          color: colorScheme.primary,
                        ),
                        title: Text(Localization.t('settings.telemetry')),
                        value: _isTelemetryEnabled,
                        onChanged: _handleTelemetryChange,
                      ),
                      if (AdService.isSupported &&
                          AdService.privacyOptionsRequired.value) ...[
                        const Divider(height: 1, indent: 16, endIndent: 16),
                        ListTile(
                          leading: Icon(
                            Icons.ads_click_rounded,
                            color: colorScheme.primary,
                          ),
                          title: Text(Localization.t('settings.ad_preferences')),
                          subtitle: Text(
                            Localization.t('settings.ad_preferences_desc'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: colorScheme.onSurfaceVariant,
                          ),
                          onTap: () {
                            AdService.showPrivacyOptionsForm(context);
                          },
                        ),
                      ],
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Icon(
                          Icons.privacy_tip_outlined,
                          color: colorScheme.primary,
                        ),
                        title: Text(Localization.t('settings.privacy_policy')),
                        trailing: Icon(
                          Icons.open_in_new_rounded,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        onTap: _openPrivacyPolicy,
                      ),
                      const Divider(height: 1, indent: 16, endIndent: 16),
                      ListTile(
                        leading: Icon(
                          Icons.info_outline_rounded,
                          color: colorScheme.primary,
                        ),
                        title: Text(Localization.t('settings.about')),
                        trailing: Icon(
                          Icons.chevron_right_rounded,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        onTap: () {
                          Navigator.pop(context);
                          DeveloperInfo.show(context);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ProCard extends StatefulWidget {
  const _ProCard();

  @override
  State<_ProCard> createState() => _ProCardState();
}

class _ProCardState extends State<_ProCard> {
  bool _isRestoring = false;
  String? _restoreMessage;

  Future<void> _restore() async {
    setState(() {
      _isRestoring = true;
      _restoreMessage = null;
    });
    final result = await PurchaseService.restorePurchases();
    if (!mounted) return;
    setState(() {
      _isRestoring = false;
      _restoreMessage = Localization.t(switch (result) {
        ProRestoreResult.restored => 'pro.restore_found',
        ProRestoreResult.pending => 'pro.purchase_pending',
        ProRestoreResult.notFound => 'pro.restore_not_found',
        ProRestoreResult.unavailable => 'pro.store_unavailable',
        ProRestoreResult.error => 'pro.restore_error',
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return ValueListenableBuilder<bool>(
      valueListenable: PurchaseService.isProNotifier,
      builder: (context, isPro, _) => Card.filled(
        color: colorScheme.primaryContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            ListTile(
              leading: Icon(
                Icons.workspace_premium_rounded,
                color: colorScheme.onPrimaryContainer,
              ),
              title: Text(
                Localization.t('pro.title'),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.w700,
                ),
              ),
              subtitle: Text(
                Localization.t(
                  isPro ? 'pro.active_desc' : 'pro.settings_subtitle',
                ),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colorScheme.onPrimaryContainer.withValues(alpha: 0.8),
                ),
              ),
              trailing: isPro
                  ? const ProActiveBadge()
                  : Icon(
                      Icons.chevron_right_rounded,
                      color: colorScheme.onPrimaryContainer,
                    ),
              onTap: () => ProUpgradeSheet.show(context),
            ),
            if (!isPro) ...[
              const Divider(height: 1, indent: 16, endIndent: 16),
              ListTile(
                dense: true,
                enabled: !_isRestoring,
                leading: Icon(
                  Icons.restore_rounded,
                  color: colorScheme.onPrimaryContainer,
                ),
                title: Text(
                  Localization.t('pro.restore'),
                  style: TextStyle(color: colorScheme.onPrimaryContainer),
                ),
                subtitle: _restoreMessage == null
                    ? null
                    : Text(
                        _restoreMessage!,
                        style: TextStyle(color: colorScheme.onPrimaryContainer),
                      ),
                onTap: _restore,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        label,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _SeedPalettePicker extends StatelessWidget {
  final OkeySeedPalette selectedPalette;
  final Brightness brightness;
  final ValueChanged<OkeySeedPalette> onSelected;

  const _SeedPalettePicker({
    required this.selectedPalette,
    required this.brightness,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      childAspectRatio: 2.75,
      children: OkeySeedPalette.values.map((palette) {
        final isSelected = palette == selectedPalette;
        final previewScheme = ColorScheme.fromSeed(
          seedColor: palette.seedColor,
          brightness: brightness,
        );

        return Material(
          color: isSelected
              ? previewScheme.primaryContainer
              : colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => onSelected(palette),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: previewScheme.primary,
                    ),
                    child: isSelected
                        ? Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: previewScheme.onPrimary,
                          )
                        : Center(
                            child: Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: previewScheme.tertiaryContainer,
                              ),
                            ),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      Localization.t(palette.labelKey),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: isSelected
                            ? previewScheme.onPrimaryContainer
                            : colorScheme.onSurface,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _ThemeLivePreview extends StatelessWidget {
  const _ThemeLivePreview();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                Localization.t('settings.theme_preview_title'),
                style: theme.textTheme.labelLarge?.copyWith(
                  color: colorScheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  Localization.t('game.round', args: [3]),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                    fontFeatures: AppTheme.tabularFigures,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: scoreColors.goodContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    Localization.t('settings.theme_preview_good'),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scoreColors.onGoodContainer,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: scoreColors.penaltyContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    Localization.t('settings.theme_preview_penalty'),
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: scoreColors.onPenaltyContainer,
                      fontWeight: FontWeight.w700,
                      fontFeatures: AppTheme.tabularFigures,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
