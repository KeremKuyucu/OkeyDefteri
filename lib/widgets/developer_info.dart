import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/localization_service.dart';

class DeveloperInfo {
  static Future<void> show(BuildContext context) async {
    String localVersion = '1.0.0';
    try {
      final PackageInfo packageInfo = await PackageInfo.fromPlatform();
      localVersion = packageInfo.version;
    } catch (e) {
      debugPrint('Sürüm bilgisi alınamadı: $e');
    }

    if (!context.mounted) return;

    showDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        final theme = Theme.of(dialogContext);
        final colorScheme = theme.colorScheme;

        return AlertDialog(
          icon: Icon(Icons.info_outline_rounded, color: colorScheme.primary),
          title: Text(Localization.t('about.title')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  Localization.t('about.app_name'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  Localization.t('about.app_version', args: [localVersion]),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const Divider(height: 24),
                _buildInfoTile(
                  context: dialogContext,
                  icon: Icons.person_outline_rounded,
                  title: Localization.t('about.developer'),
                  subtitle: 'Kerem Kuyucu',
                  url: 'https://github.com/keremkuyucu',
                ),
                _buildInfoTile(
                  context: dialogContext,
                  icon: Icons.code_rounded,
                  title: Localization.t('about.source_code'),
                  subtitle: 'github.com/keremkuyucu/okeydefteri',
                  url: 'https://github.com/KeremKuyucu/OkeyDefteri',
                ),
                _buildInfoTile(
                  context: dialogContext,
                  icon: Icons.email_outlined,
                  title: Localization.t('about.contact'),
                  subtitle: 'contact@keremkuyucu.com.tr',
                  url: 'mailto:contact@keremkuyucu.com.tr',
                ),
                const Divider(height: 24),
                Text(
                  Localization.t('about.description'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                Text(
                  'Made with ❤️ in Türkiye',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                showLicensePage(
                  context: dialogContext,
                  applicationName: Localization.t('about.app_name'),
                  applicationVersion: localVersion,
                  applicationLegalese: '© 2026 Kerem Kuyucu',
                );
              },
              child: Text(Localization.t('about.licenses')),
            ),
            FilledButton.tonal(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(Localization.t('common.close')),
            ),
          ],
        );
      },
    );
  }

  static Widget _buildInfoTile({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    String? url,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Icon(icon, color: colorScheme.primary),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(subtitle),
      onTap: url != null ? () => _launchURL(url) : null,
      trailing: url != null
          ? Icon(
              Icons.open_in_new_rounded,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            )
          : null,
      contentPadding: EdgeInsets.zero,
    );
  }

  static Future<void> _launchURL(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      debugPrint('Could not launch $urlString');
    }
  }
}
