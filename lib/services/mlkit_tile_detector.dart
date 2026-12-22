import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Rect, Size;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../models/detected_tile.dart';
import 'tile_detector.dart';
import 'tile_image_preprocessor.dart';
import 'tile_parser.dart';

/// ML Kit metin tanıma ile taş sayılarını cihaz üzerinde okuyan motor.
class MlKitTileDetector implements TileDetector {
  /// İki kare arasındaki en kısa işleme aralığı
  static const Duration sampleInterval = Duration(milliseconds: 200);

  /// Bu puanın altındaki okumalar gürültü sayılır
  static const double minConfidence = 0.3;

  final TextRecognizer _recognizer = TextRecognizer();
  final Stopwatch _sinceLastRun = Stopwatch();
  bool _isProcessing = false;
  bool _isClosed = false;

  @override
  Future<TileDetectionResult?> detect(
    CameraImage image,
    InputImageRotation rotation,
  ) async {
    if (_isProcessing ||
        _isClosed ||
        (_sinceLastRun.isRunning && _sinceLastRun.elapsed < sampleInterval)) {
      return null;
    }
    final bytes = _nv21BytesOf(image);
    if (bytes == null) return null;

    _isProcessing = true;
    _sinceLastRun
      ..reset()
      ..start();
    final imageSize = Size(image.width.toDouble(), image.height.toDouble());
    try {
      final cleaned = await compute(_eraseMarks, (
        bytes: bytes,
        width: image.width,
        height: image.height,
        isSideways:
            rotation == InputImageRotation.rotation90deg ||
            rotation == InputImageRotation.rotation270deg,
      ));
      if (_isClosed) return null;
      final recognized = await _recognizer.processImage(
        InputImage.fromBytes(
          bytes: cleaned,
          metadata: InputImageMetadata(
            size: imageSize,
            rotation: rotation,
            format: InputImageFormat.nv21,
            bytesPerRow: image.width,
          ),
        ),
      );
      return TileDetectionResult(
        tiles: tilesFromRecognizedText(recognized),
        imageSize: imageSize,
        rotation: rotation,
      );
    } catch (e) {
      debugPrint('MlKitTileDetector: kare işlenemedi: $e');
      return null;
    } finally {
      _isProcessing = false;
    }
  }

  @override
  Future<void> close() async {
    _isClosed = true;
    try {
      await _recognizer.close();
    } catch (e) {
      debugPrint('MlKitTileDetector: kapatma hatası: $e');
    }
  }

  static Uint8List? _nv21BytesOf(CameraImage image) {
    final planes = image.planes;
    if (planes.length == 1) return planes.first.bytes;
    if (planes.length != 3) return null;
    return yuv420ToNv21(
      width: image.width,
      height: image.height,
      y: planes[0].bytes,
      u: planes[1].bytes,
      v: planes[2].bytes,
      yRowStride: planes[0].bytesPerRow,
      uvRowStride: planes[1].bytesPerRow,
      uvPixelStride: planes[1].bytesPerPixel ?? 1,
    );
  }
}

typedef _Frame = ({Uint8List bytes, int width, int height, bool isSideways});

/// [compute] ile arayüzü bekletmeden arka plan isolate'inde çalışır.
Uint8List _eraseMarks(_Frame frame) => eraseTileMarks(
  frame.bytes,
  frame.width,
  frame.height,
  isSideways: frame.isSideways,
);

/// ML Kit çıktısındaki geçerli taş sayılarını, çift okumaları eleyerek ayıklar.
List<DetectedTile> tilesFromRecognizedText(RecognizedText recognized) {
  final tiles = <DetectedTile>[];
  for (final block in recognized.blocks) {
    for (final line in block.lines) {
      for (final element in line.elements) {
        final confidence = element.confidence ?? line.confidence ?? 1;
        if (confidence < MlKitTileDetector.minConfidence) continue;
        for (final (:value, :box) in _tilesInElement(element)) {
          tiles.add(
            DetectedTile(
              id: '${tiles.length}',
              value: value,
              boundingBox: box,
              confidence: confidence,
            ),
          );
        }
      }
    }
  }
  return deduplicateTiles(tiles);
}

List<({int value, Rect box})> _tilesInElement(TextElement element) {
  if (element.symbols.length > 1) {
    return splitIntoTiles([
      for (final s in element.symbols) (text: s.text, box: s.boundingBox),
    ]);
  }
  final value = parseTileNumber(element.text);
  return [if (value != null) (value: value, box: element.boundingBox)];
}

/// Üç düzlemli YUV420 kareyi ML Kit'in beklediği NV21 dizilimine çevirir.
Uint8List yuv420ToNv21({
  required int width,
  required int height,
  required Uint8List y,
  required Uint8List u,
  required Uint8List v,
  required int yRowStride,
  required int uvRowStride,
  required int uvPixelStride,
}) {
  final chromaWidth = (width + 1) ~/ 2;
  final chromaHeight = (height + 1) ~/ 2;
  final out = Uint8List(width * height + chromaWidth * chromaHeight * 2);
  var offset = 0;
  for (var row = 0; row < height; row++) {
    out.setRange(offset, offset + width, y, row * yRowStride);
    offset += width;
  }
  for (var row = 0; row < chromaHeight; row++) {
    for (var col = 0; col < chromaWidth; col++) {
      final index = row * uvRowStride + col * uvPixelStride;
      out[offset++] = v[index];
      out[offset++] = u[index];
    }
  }
  return out;
}
