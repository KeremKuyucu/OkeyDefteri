import '../models/detected_tile.dart';
import 'tile_parser.dart';

/// Tespitleri kareler arasında izleyerek el titremesi ve anlık okuma
/// hatalarında sayıların zıplamasını önler.
class TileTracker {
  /// Bir taşın gösterilmesi için gereken en az görülme sayısı
  static const int minHits = 2;

  /// Taş art arda bu kadar karede görünmezse listeden çıkar
  static const int maxMisses = 4;

  /// Sayıya karar verirken oy veren son okuma sayısı
  static const int voteWindow = 7;

  final List<_Track> _tracks = [];
  int _nextId = 0;

  /// Yeni karenin tespitlerini işler ve kararlı taşları okuma sırasıyla döndürür.
  List<DetectedTile> update(List<DetectedTile> detections) {
    final unmatched = [..._tracks];
    for (final tile in detections) {
      _Track? match;
      var bestDistance = double.infinity;
      for (final track in unmatched) {
        final distance =
            (track.latest.boundingBox.center - tile.boundingBox.center)
                .distance;
        if (distance < bestDistance &&
            isSameTile(track.latest.boundingBox, tile.boundingBox)) {
          match = track;
          bestDistance = distance;
        }
      }
      if (match == null) {
        _tracks.add(_Track('t${_nextId++}', tile));
      } else {
        unmatched.remove(match);
        match.add(tile);
      }
    }
    for (final track in unmatched) {
      track.misses++;
    }
    _tracks.removeWhere((t) => t.misses >= maxMisses);
    return visibleTiles;
  }

  List<DetectedTile> get visibleTiles => sortInReadingOrder([
    for (final track in _tracks)
      if (!track.isRemoved && track.hits >= minHits)
        track.latest.copyWith(id: track.id, value: track.votedValue),
  ]);

  /// Kullanıcının sildiği taş, görüntüde kaldığı sürece geri gelmez.
  void remove(String id) {
    for (final track in _tracks) {
      if (track.id == id) track.isRemoved = true;
    }
  }

  void clear() => _tracks.clear();
}

class _Track {
  final String id;
  final List<int> _votes;
  DetectedTile latest;
  int hits = 1;
  int misses = 0;
  bool isRemoved = false;

  _Track(this.id, this.latest) : _votes = [latest.value];

  void add(DetectedTile tile) {
    latest = tile;
    hits++;
    misses = 0;
    _votes.add(tile.value);
    if (_votes.length > TileTracker.voteWindow) _votes.removeAt(0);
  }

  /// En çok okunan sayı; eşitlikte en son okunan kazanır.
  int get votedValue {
    final counts = <int, int>{};
    for (final vote in _votes) {
      counts[vote] = (counts[vote] ?? 0) + 1;
    }
    var best = _votes.last;
    for (final vote in _votes.reversed) {
      if (counts[vote]! > counts[best]!) best = vote;
    }
    return best;
  }
}
