import 'dart:math' as math;
import 'dart:typed_data';

/// Sayıların altındaki dolu renk işaretlerini (yuvarlak, kalp) kareden siler.
///
/// Metin tanıma bu işaretleri karakter sanıp satırları kaçırdığından, sayılar
/// işaretler silinince çok daha tutarlı okunur. İşaretler, çevresinden koyu,
/// dik görüntüde eni boyundan belirgin dar olmayan ve kutusunu büyük ölçüde
/// dolduran küçük lekeler olarak bulunur; rakamlar daha dar olduğundan etkilenmez.
///
/// [isSideways], karenin dik hale gelmek için 90° veya 270° döndürülmesi
/// gerektiğini belirtir. [nv21] değiştirilmez; yalnızca parlaklık düzlemi düzenlenmiş kopya döner.
Uint8List eraseTileMarks(
  Uint8List nv21,
  int width,
  int height, {
  required bool isSideways,
}) {
  final out = Uint8List.fromList(nv21);
  final dark = _darkerThanSurroundings(nv21, width, height);

  final shortSide = math.min(width, height);
  final minSize = math.max(5, shortSide ~/ 120);
  final maxSize = shortSide ~/ 10;

  final stack = Int32List(width * height);
  for (var start = 0; start < dark.length; start++) {
    if (dark[start] == 0) continue;

    // Bağlı lekeyi gez, kutusunu ve alanını çıkar
    var top = 0;
    stack[top++] = start;
    dark[start] = 0;
    var area = 0;
    var minX = width, maxX = 0, minY = height, maxY = 0;
    while (top > 0) {
      final p = stack[--top];
      final x = p % width;
      final y = p ~/ width;
      area++;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
      if (x > 0 && dark[p - 1] != 0) {
        dark[p - 1] = 0;
        stack[top++] = p - 1;
      }
      if (x < width - 1 && dark[p + 1] != 0) {
        dark[p + 1] = 0;
        stack[top++] = p + 1;
      }
      if (y > 0 && dark[p - width] != 0) {
        dark[p - width] = 0;
        stack[top++] = p - width;
      }
      if (y < height - 1 && dark[p + width] != 0) {
        dark[p + width] = 0;
        stack[top++] = p + width;
      }
    }

    final w = maxX - minX + 1;
    final h = maxY - minY + 1;
    final uprightAspect = isSideways ? h / w : w / h;
    final isMark =
        w >= minSize &&
        h >= minSize &&
        w <= maxSize &&
        h <= maxSize &&
        uprightAspect > 0.82 &&
        uprightAspect < 1.4 &&
        area > w * h * 0.55;
    if (isMark) {
      _fillWithSurroundings(out, width, height, minX, minY, maxX, maxY);
    }
  }
  return out;
}

/// Yerel ortalamadan belirgin koyu pikselleri 1 ile işaretler.
Uint8List _darkerThanSurroundings(Uint8List luma, int width, int height) {
  const contrast = 18;
  final radius = math.max(8, math.min(width, height) ~/ 24);
  final stride = width + 1;
  final sums = Uint32List(stride * (height + 1));
  for (var y = 0; y < height; y++) {
    var row = 0;
    for (var x = 0; x < width; x++) {
      row += luma[y * width + x];
      sums[(y + 1) * stride + x + 1] = sums[y * stride + x + 1] + row;
    }
  }

  final dark = Uint8List(width * height);
  for (var y = 0; y < height; y++) {
    final y0 = math.max(0, y - radius) * stride;
    final y1 = math.min(height, y + radius + 1) * stride;
    final rows = (y1 - y0) ~/ stride;
    for (var x = 0; x < width; x++) {
      final x0 = math.max(0, x - radius);
      final x1 = math.min(width, x + radius + 1);
      final sum = sums[y1 + x1] - sums[y0 + x1] - sums[y1 + x0] + sums[y0 + x0];
      final count = rows * (x1 - x0);
      if ((luma[y * width + x] + contrast) * count < sum) {
        dark[y * width + x] = 1;
      }
    }
  }
  return dark;
}

void _fillWithSurroundings(
  Uint8List luma,
  int width,
  int height,
  int minX,
  int minY,
  int maxX,
  int maxY,
) {
  const margin = 2;
  final left = math.max(0, minX - margin);
  final right = math.min(width - 1, maxX + margin);
  final top = math.max(0, minY - margin);
  final bottom = math.min(height - 1, maxY + margin);

  var sum = 0;
  var count = 0;
  for (var x = left; x <= right; x++) {
    sum += luma[top * width + x] + luma[bottom * width + x];
    count += 2;
  }
  for (var y = top; y <= bottom; y++) {
    sum += luma[y * width + left] + luma[y * width + right];
    count += 2;
  }
  final background = sum ~/ count;
  for (var y = top; y <= bottom; y++) {
    luma.fillRange(y * width + left, y * width + right + 1, background);
  }
}
