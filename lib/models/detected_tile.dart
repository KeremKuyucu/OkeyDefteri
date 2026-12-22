import 'dart:math' as math;
import 'dart:ui';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    show InputImageRotation;

/// Görüntüde tanınan tek bir okey taşı
class DetectedTile {
  /// Kareler arasında aynı taşı izlemek için kimlik
  final String id;

  /// Taşın üzerindeki sayı (1–13)
  final int value;

  /// Döndürülmüş (dik) görüntü koordinatlarındaki konum,
  /// bkz. [TileDetectionResult.uprightSize]
  final Rect boundingBox;

  /// 0–1 arası güven puanı
  final double confidence;

  const DetectedTile({
    required this.id,
    required this.value,
    required this.boundingBox,
    required this.confidence,
  });

  DetectedTile copyWith({String? id, int? value}) => DetectedTile(
    id: id ?? this.id,
    value: value ?? this.value,
    boundingBox: boundingBox,
    confidence: confidence,
  );
}

/// Tek bir kamera karesinin tespit sonucu
class TileDetectionResult {
  final List<DetectedTile> tiles;

  /// Kamera sensöründen gelen ham karenin boyutu
  final Size imageSize;

  /// Ham kareyi dik hale getiren dönüş
  final InputImageRotation rotation;

  const TileDetectionResult({
    required this.tiles,
    required this.imageSize,
    required this.rotation,
  });

  /// [DetectedTile.boundingBox] değerlerinin ait olduğu dik görüntünün boyutu
  Size get uprightSize => switch (rotation) {
    InputImageRotation.rotation90deg ||
    InputImageRotation.rotation270deg => imageSize.flipped,
    _ => imageSize,
  };
}

/// Dik görüntü koordinatlarını, görüntüyü [BoxFit.cover] ile dolduran
/// [canvas] alanının koordinatlarına çevirir.
Rect mapImageRectToCanvas(Rect rect, Size image, Size canvas) {
  if (image.isEmpty) return Rect.zero;
  final scale = math.max(
    canvas.width / image.width,
    canvas.height / image.height,
  );
  final dx = (canvas.width - image.width * scale) / 2;
  final dy = (canvas.height - image.height * scale) / 2;
  return Rect.fromLTRB(
    rect.left * scale + dx,
    rect.top * scale + dy,
    rect.right * scale + dx,
    rect.bottom * scale + dy,
  );
}
