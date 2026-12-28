import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/game_models.dart';
import 'auth_service.dart';

/// Supabase ile okey oyunu verilerini senkronize eder.
/// Tablo: okey_games
class CloudService {
  static final _supabase = Supabase.instance.client;
  static const _table = 'okey_games';

  /// Tek oyunu buluta kaydet / guncelle. Donus: buluta yazildi mi
  static Future<bool> syncGame(Game game) async {
    try {
      if (!AuthService.isSignedIn) return false;
      await _supabase.from(_table).upsert({
        'id': game.id,
        'user_id': AuthService.currentUser!.id,
        'data': game.toJson(),
        'game_mode': game.gameMode.name,
        'is_finished': game.isFinished,
        'created_at': game.createdAt.toIso8601String(),
        'ended_at': game.endedAt?.toIso8601String(),
        'synced_at': DateTime.now().toIso8601String(),
      });
      return true;
    } catch (e) {
      debugPrint('CloudService.syncGame hatasi: $e');
      return false;
    }
  }

  /// Tüm oyunlari buluttan indir. Buluta ulasilamazsa hata firlatir;
  /// okunamayan tek bir kayit digerlerini engellemez.
  static Future<List<Game>> fetchAllGames() async {
    if (!AuthService.isSignedIn) return [];
    final response = await _supabase
        .from(_table)
        .select('data')
        .eq('user_id', AuthService.currentUser!.id)
        .order('created_at', ascending: false);

    final games = <Game>[];
    for (final row in response) {
      try {
        games.add(Game.fromJson(row['data'] as Map<String, dynamic>));
      } catch (e) {
        debugPrint('CloudService.fetchAllGames okunamayan kayit: $e');
      }
    }
    return games;
  }

  /// Oyunu buluttan sil. Donus: silindi mi
  static Future<bool> deleteGame(String gameId) async {
    try {
      if (!AuthService.isSignedIn) return false;
      await _supabase
          .from(_table)
          .delete()
          .eq('id', gameId)
          .eq('user_id', AuthService.currentUser!.id);
      return true;
    } catch (e) {
      debugPrint('CloudService.deleteGame hatasi: $e');
      return false;
    }
  }

  /// Yerel oyunlari toplu olarak buluta yukle. Donus: yuklenen oyun sayisi
  static Future<int> pushLocalGames(List<Game> games) async {
    if (!AuthService.isSignedIn || games.isEmpty) return 0;
    int count = 0;
    for (final game in games) {
      if (await syncGame(game)) count++;
    }
    return count;
  }

  /// Buluttaki oyunlari indir, yereldekileri koru (merge)
  /// Donus: buluttan gelen yeni oyun sayisi
  static Future<List<Game>> fetchAndMerge(List<Game> localGames) async {
    final cloudGames = await fetchAllGames();
    if (cloudGames.isEmpty) return [];

    final localIds = localGames.map((g) => g.id).toSet();
    // Yerelde olmayan oyunlari dondur
    return cloudGames.where((g) => !localIds.contains(g.id)).toList();
  }
}
