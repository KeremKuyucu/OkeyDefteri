import 'dart:math' as math;
import 'dart:ui';

import '../models/detected_tile.dart';

const _onesLookalikes = {'I', 'l', '|'};
const _zeroLookalikes = {'O', 'o'};
final _edgeNoise = RegExp(r'^[^0-9A-Za-z|]+|[^0-9A-Za-z|]+$');

/// OCR metnini taş sayısına (1–13) çevirir; taş olamayacak metinde null döner.
///
/// Yalnızca güvenli karışıklıklar düzeltilir: `I`, `l`, `|` → 1 ve iki
/// basamaklı `10` içindeki `O` → 0. Birleşik okunan komşu taşlar ("789" gibi)
/// burada elenir; konum bilgisiyle bölmek için bkz. [splitIntoTiles].
int? parseTileNumber(String raw) {
  // Taş üzerindeki renk işareti noktalama gibi okunabilir
  final text = raw.trim().replaceAll(_edgeNoise, '');
  if (text.isEmpty || text.length > 2) return null;

  final first = _onesLookalikes.contains(text[0]) ? '1' : text[0];
  if (text.length == 1) return _inRange(first);

  var second = text[1];
  if (_onesLookalikes.contains(second)) second = '1';
  if (first == '1' && _zeroLookalikes.contains(second)) second = '0';
  if (first == '0') return null;
  return _inRange('$first$second');
}

int? _inRange(String digits) {
  if (!RegExp(r'^[0-9]+$').hasMatch(digits)) return null;
  final value = int.parse(digits);
  return value >= 1 && value <= 13 ? value : null;
}

/// OCR'ın okuduğu tek karakter ve konumu
typedef OcrSymbol = ({String text, Rect box});

/// Bir OCR sözcüğünü taşlara böler. Istakada yan yana duran taşlar genellikle
/// tek sözcük ("891011|12") okunduğundan, hangi basamakların aynı taşta olduğu
/// karakterlerin aralığından çıkarılır.
///
/// İki basamaklı taşlar yalnızca 10–13 olabildiği için tek belirsizlik `1` ve
/// ardından gelen 1–3 arası rakamdır. En yakın basamaklar önce eşlenir: komşu
/// taşa yakın duran bir basamak zaten kendi taşındaki daha yakın eşini bulur.
List<({int value, Rect box})> splitIntoTiles(List<OcrSymbol> symbols) {
  // Sözcükteki harfler metin olduğunu gösterir (marka, tabela vb.)
  final isNumeric = RegExp(r'^[0-9IlOo|]+$');
  final read = [
    for (final s in symbols)
      if (s.text.replaceAll(RegExp('[^0-9A-Za-z|]'), '').isNotEmpty) s,
  ];
  if (read.isEmpty || !read.every((s) => isNumeric.hasMatch(s.text))) {
    return const [];
  }
  final hasDigit = read.any((s) => RegExp('[0-9]').hasMatch(s.text));
  if (!hasDigit && read.length > 2) return const [];

  // Uzun dizilerde "|" taşların arasındaki kenar çizgisidir; null ile işaretlenir
  final digits = <String?>[];
  for (final s in read) {
    if (s.text == '|' && read.length > 2) {
      digits.add(null);
    } else if (_onesLookalikes.contains(s.text)) {
      digits.add('1');
    } else if (_zeroLookalikes.contains(s.text)) {
      digits.add(digits.isNotEmpty && digits.last == '1' ? '0' : null);
    } else {
      digits.add(s.text);
    }
  }

  double gapAfter(int i) =>
      (read[i + 1].box.center - read[i].box.center).distance;
  // Yan yana iki tek basamaklı taşın aralığı bundan büyüktür
  double maxGap(int i) =>
      math.max(read[i].box.height, read[i + 1].box.height) * 1.1;

  final pairs = [
    for (var i = 0; i + 1 < digits.length; i++)
      if (digits[i] == '1' &&
          const {'0', '1', '2', '3'}.contains(digits[i + 1]) &&
          (digits[i + 1] == '0' || gapAfter(i) < maxGap(i)))
        i,
  ]..sort((a, b) => gapAfter(a).compareTo(gapAfter(b)));

  final joined = <int>{};
  for (final i in pairs) {
    if (!joined.contains(i - 1) && !joined.contains(i + 1)) joined.add(i);
  }

  final tiles = <({int value, Rect box})>[];
  for (var i = 0; i < digits.length; i++) {
    final digit = digits[i];
    if (digit == null) continue;
    if (joined.contains(i)) {
      tiles.add((
        value: int.parse('$digit${digits[i + 1]}'),
        box: read[i].box.expandToInclude(read[i + 1].box),
      ));
      i++;
    } else if (digit != '0') {
      tiles.add((value: int.parse(digit), box: read[i].box));
    }
  }
  return tiles;
}

/// İki kutunun kesişim / birleşim oranı (0–1)
double intersectionOverUnion(Rect a, Rect b) {
  final overlap = a.intersect(b);
  if (overlap.width <= 0 || overlap.height <= 0) return 0;
  final shared = overlap.width * overlap.height;
  return shared / (a.width * a.height + b.width * b.height - shared);
}

/// Kutuların aynı taşa ait olup olmadığını örtüşme veya merkez yakınlığıyla
/// belirler. [centerFactor] büyük kutunun uzun kenarına oranla mesafe eşiğidir;
/// komşu taşların rakamları en az bir rakam boyu ayrık durur.
bool isSameTile(
  Rect a,
  Rect b, {
  double iouThreshold = 0.3,
  double centerFactor = 0.6,
}) {
  if (intersectionOverUnion(a, b) >= iouThreshold) return true;
  final size = math.max(a.longestSide, b.longestSide);
  return (a.center - b.center).distance < size * centerFactor;
}

/// Aynı taşın çift okumalarını eler (güveni yüksek olan kalır) ve kalanları
/// okuma sırasına (üstten alta, soldan sağa) dizer.
List<DetectedTile> deduplicateTiles(List<DetectedTile> tiles) {
  final byConfidence = [...tiles]
    ..sort((a, b) => b.confidence.compareTo(a.confidence));
  final kept = <DetectedTile>[];
  for (final tile in byConfidence) {
    if (!kept.any((k) => isSameTile(k.boundingBox, tile.boundingBox))) {
      kept.add(tile);
    }
  }
  return sortInReadingOrder(kept);
}

List<DetectedTile> sortInReadingOrder(List<DetectedTile> tiles) {
  final byTop = [
    ...tiles,
  ]..sort((a, b) => a.boundingBox.center.dy.compareTo(b.boundingBox.center.dy));
  final rows = <List<DetectedTile>>[];
  for (final tile in byTop) {
    final box = tile.boundingBox;
    final isSameRow =
        rows.isNotEmpty &&
        (box.center.dy - rows.last.last.boundingBox.center.dy).abs() <
            box.height * 0.6;
    if (isSameRow) {
      rows.last.add(tile);
    } else {
      rows.add([tile]);
    }
  }
  return [
    for (final row in rows)
      ...row..sort(
        (a, b) => a.boundingBox.center.dx.compareTo(b.boundingBox.center.dx),
      ),
  ];
}
