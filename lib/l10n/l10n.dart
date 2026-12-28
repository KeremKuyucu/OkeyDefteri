import 'package:flutter/widgets.dart';

import '../services/localization_service.dart';
import 'generated/app_localizations.dart';

export 'generated/app_localizations.dart';

/// Metnin dilini, gösterildiği yerde seçtiren kısaltma.
typedef L10nSelector = String Function(AppLocalizations l10n);

extension BuildContextL10n on BuildContext {
  AppLocalizations get l10n =>
      AppLocalizations.of(this) ?? Localization.current;
}
