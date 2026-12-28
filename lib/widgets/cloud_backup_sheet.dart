import 'package:material_ui/material_ui.dart';

import '../services/auth_service.dart';
import '../services/localization_service.dart';
import '../theme/app_theme.dart';
import '../utils/text_utils.dart';

class CloudBackupSheet extends StatelessWidget {
  final VoidCallback onRestore;
  final VoidCallback onSyncAll;
  final VoidCallback onSignOut;
  final VoidCallback onSignInWithGoogle;

  const CloudBackupSheet({
    super.key,
    required this.onRestore,
    required this.onSyncAll,
    required this.onSignOut,
    required this.onSignInWithGoogle,
  });

  static void show(
    BuildContext context, {
    required VoidCallback onRestore,
    required VoidCallback onSyncAll,
    required VoidCallback onSignOut,
    required VoidCallback onSignInWithGoogle,
  }) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => CloudBackupSheet(
        onRestore: onRestore,
        onSyncAll: onSyncAll,
        onSignOut: onSignOut,
        onSignInWithGoogle: onSignInWithGoogle,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final scoreColors = OkeyScoreColors.of(context);
    final isSignedIn = AuthService.isSignedIn;
    final name = AuthService.displayName;
    final avatarUrl = AuthService.avatarUrl;

    return Padding(
      padding: EdgeInsets.only(
        left: 24,
        right: 24,
        top: 4,
        bottom: MediaQuery.paddingOf(context).bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isSignedIn) ...[
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: colorScheme.primaryContainer,
                  foregroundColor: colorScheme.onPrimaryContainer,
                  backgroundImage:
                      avatarUrl != null ? NetworkImage(avatarUrl) : null,
                  child: avatarUrl == null
                      ? Text(
                          name.isNotEmpty ? initialOf(name) : 'U',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: colorScheme.onPrimaryContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        Localization.t('cloud.active'),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scoreColors.good,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Card.filled(
              color: colorScheme.surfaceContainerHigh,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      Icons.cloud_download_rounded,
                      color: colorScheme.primary,
                    ),
                    title: Text(Localization.t('cloud.restore')),
                    subtitle: Text(Localization.t('cloud.restore_subtitle')),
                    onTap: () {
                      Navigator.pop(context);
                      onRestore();
                    },
                  ),
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: Icon(
                      Icons.cloud_upload_rounded,
                      color: colorScheme.tertiary,
                    ),
                    title: Text(Localization.t('cloud.push_all')),
                    subtitle: Text(Localization.t('cloud.push_all_subtitle')),
                    onTap: () {
                      Navigator.pop(context);
                      onSyncAll();
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.tonalIcon(
                onPressed: () {
                  Navigator.pop(context);
                  onSignOut();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.errorContainer,
                  foregroundColor: colorScheme.onErrorContainer,
                ),
                icon: const Icon(Icons.logout_rounded, size: 20),
                label: Text(Localization.t('cloud.sign_out')),
              ),
            ),
          ] else ...[
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.cloud_outlined,
                color: colorScheme.onSecondaryContainer,
                size: 32,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              Localization.t('cloud.title'),
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              Localization.t('cloud.desc'),
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(context);
                  onSignInWithGoogle();
                },
                icon: const Icon(Icons.login_rounded),
                label: Text(Localization.t('cloud.sign_in_google')),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
