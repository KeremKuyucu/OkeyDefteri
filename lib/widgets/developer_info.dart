import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/l10n.dart';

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
          title: Text(context.l10n.aboutTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  context.l10n.aboutAppName,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: colorScheme.primary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  context.l10n.aboutAppVersion(localVersion),
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
                const Divider(height: 24),
                _buildInfoTile(
                  context: dialogContext,
                  icon: Icons.person_outline_rounded,
                  title: context.l10n.aboutDeveloper,
                  subtitle: 'Kerem Kuyucu',
                  url: 'https://github.com/keremkuyucu',
                ),
                _buildInfoTile(
                  context: dialogContext,
                  icon: Icons.code_rounded,
                  title: context.l10n.aboutSourceCode,
                  subtitle: 'github.com/keremkuyucu/okeydefteri',
                  url: 'https://github.com/KeremKuyucu/OkeyDefteri',
                ),
                _buildInfoTile(
                  context: dialogContext,
                  icon: Icons.email_outlined,
                  title: context.l10n.aboutContact,
                  subtitle: 'contact@kuyucu.dev',
                  url: 'mailto:contact@kuyucu.dev',
                ),
                const Divider(height: 24),
                Text(
                  context.l10n.aboutDescription,
                  style: theme.textTheme.bodySmall?.copyWith(
                    height: 1.5,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                showLicensePage(
                  context: dialogContext,
                  applicationName: context.l10n.aboutAppName,
                  applicationVersion: localVersion,
                  applicationLegalese: '© 2026 Kerem Kuyucu',
                );
              },
              child: Text(context.l10n.aboutLicenses),
            ),
            FilledButton.tonal(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(context.l10n.commonClose),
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
