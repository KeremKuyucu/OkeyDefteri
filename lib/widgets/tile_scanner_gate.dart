import 'package:material_ui/material_ui.dart';

import '../screens/tile_scanner_screen.dart';
import '../services/purchase_service.dart';
import 'pro_upgrade_sheet.dart';

/// Kamera tarayıcısına tek giriş noktası: Pro / tarama hakkı kontrolünü yapar,
/// gerekirse paywall'u gösterir ve hakkı yalnızca taşlar aktarıldığında düşer.
class TileScannerGate {
  TileScannerGate._();

  static bool get isSupported => TileScannerScreen.isSupported;

  /// Taranan taşları döndürür; kullanıcı vazgeçerse null döner.
  static Future<List<int>?> scan(BuildContext context) async {
    if (!isSupported) return null;

    if (!PurchaseService.canUseTileScanner) {
      final hasAccess = await ProUpgradeSheet.show(
        context,
        showRewardedOption: true,
      );
      if (!hasAccess || !context.mounted) return null;
    }

    final tiles = await TileScannerScreen.open(context);
    if (tiles == null || tiles.isEmpty) return null;
    await PurchaseService.consumeScanCredit();
    return tiles;
  }
}
