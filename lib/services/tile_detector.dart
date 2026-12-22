import 'package:camera/camera.dart' show CameraImage;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    show InputImageRotation;

import '../models/detected_tile.dart';

/// Kamera karelerinden okey taşı tespit eden motorların ortak arayüzü.
///
/// Özel eğitilmiş bir model hazır olduğunda yalnızca bu arayüzü uygulayan yeni
/// bir sınıf (örn. `TfliteTileDetector`) yazıp `TileScannerScreen`'e vermek yeterlidir.
abstract class TileDetector {
  /// Kareyi işler. Motor meşgulse, örnekleme aralığı dolmadıysa veya kare
  /// işlenemediyse null döner; çağıran bu kareyi atlamalıdır.
  Future<TileDetectionResult?> detect(
    CameraImage image,
    InputImageRotation rotation,
  );

  Future<void> close();
}
