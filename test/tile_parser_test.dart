import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    show InputImageRotation, RecognizedText;
import 'package:okey_defteri/models/detected_tile.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/mlkit_tile_detector.dart';
import 'package:okey_defteri/services/settings_service.dart';
import 'package:okey_defteri/services/tile_image_preprocessor.dart';
import 'package:okey_defteri/services/tile_parser.dart';
import 'package:okey_defteri/services/tile_tracker.dart';
import 'package:okey_defteri/widgets/score_input_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

DetectedTile _tile(
  int value,
  double x,
  double y, {
  double confidence = 0.9,
  double size = 40,
}) => DetectedTile(
  id: '$value@$x,$y',
  value: value,
  boundingBox: Rect.fromLTWH(x, y, size * 0.7, size),
  confidence: confidence,
);

List<int> _values(List<DetectedTile> tiles) => [for (final t in tiles) t.value];

/// ML Kit eklentisinin platformdan aldığı biçimde tek satırlık OCR çıktısı
RecognizedText _recognized(List<(String, Rect, double?)> elements) {
  Map<String, dynamic> node(String text, Rect r, double? confidence) => {
    'text': text,
    'rect': {
      'left': r.left,
      'top': r.top,
      'right': r.right,
      'bottom': r.bottom,
    },
    'recognizedLanguages': <String>[],
    'points': <Map<String, int>>[],
    'confidence': confidence,
    'angle': 0.0,
    'symbols': <Map<String, dynamic>>[],
  };
  const all = Rect.fromLTWH(0, 0, 500, 100);
  return RecognizedText.fromJson({
    'text': '',
    'blocks': [
      {
        ...node('', all, null),
        'lines': [
          {
            ...node('', all, null),
            'elements': [for (final (t, r, c) in elements) node(t, r, c)],
          },
        ],
      },
    ],
  });
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('parseTileNumber', () {
    test('1–13 arası sayıları kabul eder', () {
      for (var i = 1; i <= 13; i++) {
        expect(parseTileNumber('$i'), i);
      }
    });

    test('aralık dışını ve anlamsız metni eler', () {
      for (final text in [
        '', ' ', '0', '00', '01', '14', '20', '99', '101', '789', '-', //
        'A', 'OKEY', 'a1', '1a', 'O', 'OO', 'O1', '3O', '♥',
      ]) {
        expect(parseTileNumber(text), isNull, reason: '"$text"');
      }
    });

    test('yaygın OCR karışıklıklarını düzeltir', () {
      const cases = {
        'I': 1, 'l': 1, '|': 1, 'lO': 10, '1O': 10, '1o': 10, 'IO': 10, //
        'l2': 12, 'I3': 13, '1l': 11, 'II': 11,
      };
      cases.forEach(
        (text, value) => expect(parseTileNumber(text), value, reason: text),
      );
    });

    test('kenardaki boşluk ve noktalama gürültüsünü atar', () {
      expect(parseTileNumber(' 7 '), 7);
      expect(parseTileNumber('12.'), 12);
      expect(parseTileNumber('•9'), 9);
    });
  });

  group('splitIntoTiles', () {
    /// (karakter, merkez x) çiftlerinden aynı satırda semboller üretir
    List<int> split(List<(String, double)> symbols, {double height = 44}) => [
      for (final tile in splitIntoTiles([
        for (final (text, x) in symbols)
          (
            text: text,
            box: Rect.fromCenter(
              center: Offset(x, 100),
              width: 24,
              height: height,
            ),
          ),
      ]))
        tile.value,
    ];

    // Konumlar gerçek ML Kit çıktısından alınmıştır
    test('kenar çizgisiyle ayrılmış birleşik taşları böler', () {
      expect(
        split([
          ('1', 265), ('0', 302), ('|', 331), ('1', 360), ('1', 390), //
          ('|', 412), ('1', 455), ('2', 493), ('|', 521), ('1', 558),
          ('3', 587),
        ]),
        [10, 11, 12, 13],
      );
    });

    test('ayraçsız 11 ve 11 taşlarını aralıktan ayırır', () {
      expect(
        split([
          ('5', 187), ('6', 285), ('1', 362), ('1', 391), ('1', 458), //
          ('1', 488),
        ], height: 58),
        [5, 6, 11, 11],
      );
    });

    test('yan yana tek basamaklıları birleştirmez', () {
      expect(
        split([
          ('1', 122),
          ('2', 255),
          ('3', 372),
          ('1', 505),
          ('3', 546),
        ], height: 80),
        [1, 2, 3, 13],
      );
    });

    test('tek taşlık iki basamak ve OCR karışıklığı', () {
      expect(split([('1', 100), ('O', 134)]), [10]);
      expect(split([('l', 100), ('2', 134)]), [12]);
      expect(split([('7', 100), ('8', 198)]), [7, 8]);
    });

    test('harf içeren sözcükleri ve boşta kalan sıfırı eler', () {
      expect(split([('B', 100), ('1', 134), ('2', 168)]), isEmpty);
      expect(split([('I', 100), ('l', 134), ('l', 168)]), isEmpty);
      expect(split([('0', 100), ('8', 198)]), [8]);
    });
  });

  group('eraseTileMarks', () {
    const width = 240, height = 160;

    /// Açık taş zemini üzerinde koyu dolu şekil çizer
    Uint8List draw(bool Function(int x, int y) isInk) {
      final frame = Uint8List(width * height * 3 ~/ 2)
        ..fillRange(0, width * height, 230)
        ..fillRange(width * height, width * height * 3 ~/ 2, 128);
      for (var y = 0; y < height; y++) {
        for (var x = 0; x < width; x++) {
          if (isInk(x, y)) frame[y * width + x] = 60;
        }
      }
      return frame;
    }

    test('yuvarlak işareti siler, girdiyi değiştirmez', () {
      final frame = draw((x, y) {
        final dx = x - 120, dy = y - 80;
        return dx * dx + dy * dy <= 36;
      });
      final cleaned = eraseTileMarks(frame, width, height, isSideways: true);
      expect(cleaned[80 * width + 120], greaterThan(200));
      expect(frame[80 * width + 120], 60);
      expect(cleaned.length, frame.length);
    });

    test('dar rakam gövdesine dokunmaz', () {
      // Yan duran karede "1": dik görüntüde 6x14
      final frame = draw((x, y) => x >= 100 && x < 114 && y >= 70 && y < 76);
      expect(eraseTileMarks(frame, width, height, isSideways: true), frame);
    });
  });

  group('deduplicateTiles', () {
    test('aynı konumdaki çift okumada güveni yüksek olan kalır', () {
      final result = deduplicateTiles([
        _tile(1, 100, 100, confidence: 0.5),
        _tile(11, 104, 102, confidence: 0.9),
      ]);
      expect(_values(result), [11]);
    });

    test('çakışan iki satırda okunan aynı taş bir kez sayılır', () {
      // ML Kit'in aynı taşlar için döndürdüğü iki ayrı satır (ölçülmüş kutular)
      DetectedTile measured(int value, Rect box) =>
          DetectedTile(id: '', value: value, boundingBox: box, confidence: 0.9);
      final result = deduplicateTiles([
        measured(3, const Rect.fromLTWH(244, 413, 29, 41)),
        measured(3, const Rect.fromLTWH(271, 404, 17, 56)),
        measured(4, const Rect.fromLTWH(342, 413, 30, 41)),
        measured(4, const Rect.fromLTWH(369, 403, 17, 56)),
      ]);
      expect(_values(result), [3, 4]);
    });

    test('yan yana aynı sayılı iki taş ayrı sayılır', () {
      final result = deduplicateTiles([_tile(5, 100, 100), _tile(5, 150, 100)]);
      expect(_values(result), [5, 5]);
    });

    test('satır satır, soldan sağa sıralar', () {
      final result = deduplicateTiles([
        _tile(4, 200, 304),
        _tile(2, 200, 96),
        _tile(3, 50, 300),
        _tile(1, 50, 104),
      ]);
      expect(_values(result), [1, 2, 3, 4]);
    });

    test('IoU hesaplar', () {
      const a = Rect.fromLTWH(0, 0, 10, 10);
      expect(intersectionOverUnion(a, a), 1);
      expect(intersectionOverUnion(a, a.shift(const Offset(20, 0))), 0);
      expect(
        intersectionOverUnion(a, a.shift(const Offset(5, 0))),
        closeTo(1 / 3, 1e-9),
      );
    });
  });

  test('ML Kit çıktısından yalnızca güvenilir taşlar ayıklanır', () {
    final tiles = tilesFromRecognizedText(
      _recognized([
        ('7', const Rect.fromLTWH(10, 10, 20, 30), 0.9),
        ('lO', const Rect.fromLTWH(80, 10, 30, 30), null),
        ('SET', const Rect.fromLTWH(150, 10, 60, 30), 0.95),
        ('4', const Rect.fromLTWH(250, 10, 20, 30), 0.1),
        ('7', const Rect.fromLTWH(12, 11, 20, 30), 0.6),
      ]),
    );
    expect(_values(tiles), [7, 10]);
  });

  group('TileTracker', () {
    test('tek karelik görüntüyü yok sayar, sonra kararlı kimlik verir', () {
      final tracker = TileTracker();
      expect(tracker.update([_tile(8, 100, 100)]), isEmpty);
      final second = tracker.update([_tile(8, 106, 98)]);
      final third = tracker.update([_tile(8, 110, 103)]);
      expect(_values(second), [8]);
      expect(third.single.id, second.single.id);
    });

    test('anlık yanlış okuma ve kısa kayıp sayıyı değiştirmez', () {
      final tracker = TileTracker();
      for (var i = 0; i < 4; i++) {
        tracker.update([_tile(6, 100, 100)]);
      }
      expect(_values(tracker.update([_tile(8, 101, 100)])), [6]);
      expect(_values(tracker.update([])), [6]);
    });

    test('uzun süre görünmeyen taş düşer', () {
      final tracker = TileTracker()
        ..update([_tile(6, 100, 100)])
        ..update([_tile(6, 100, 100)]);
      for (var i = 0; i < TileTracker.maxMisses; i++) {
        tracker.update([]);
      }
      expect(tracker.visibleTiles, isEmpty);
    });

    test('silinen taş görüntüde kaldıkça geri gelmez', () {
      final tracker = TileTracker()..update([_tile(6, 100, 100)]);
      final id = tracker.update([_tile(6, 100, 100)]).single.id;
      tracker.remove(id);
      expect(tracker.update([_tile(6, 100, 100)]), isEmpty);
    });
  });

  group('koordinat ve görüntü dönüşümü', () {
    test('90° dönüşte dik görüntü boyutu çevrilir', () {
      const size = Size(1280, 720);
      TileDetectionResult result(InputImageRotation r) =>
          TileDetectionResult(tiles: const [], imageSize: size, rotation: r);
      expect(
        result(InputImageRotation.rotation90deg).uprightSize,
        const Size(720, 1280),
      );
      expect(result(InputImageRotation.rotation0deg).uprightSize, size);
    });

    test('BoxFit.cover taşmasını hesaba katar', () {
      // 720x1280 görüntü 360x360 alanı 0.5 ölçekle kaplar, dikeyde 140 taşar
      expect(
        mapImageRectToCanvas(
          const Rect.fromLTWH(360, 640, 72, 128),
          const Size(720, 1280),
          const Size(360, 360),
        ),
        const Rect.fromLTWH(180, 180, 36, 64),
      );
    });

    test('YUV420 satır dolgusu atılıp NV21 (VU) dizilir', () {
      final nv21 = yuv420ToNv21(
        width: 2,
        height: 2,
        y: Uint8List.fromList([1, 2, 99, 3, 4, 99]),
        u: Uint8List.fromList([50, 0]),
        v: Uint8List.fromList([60, 0]),
        yRowStride: 3,
        uvRowStride: 2,
        uvPixelStride: 2,
      );
      expect(nv21, [1, 2, 3, 4, 60, 50]);
    });
  });

  group('CalculatorDialog', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'app_language': 'tur',
        'vibration_enabled': false,
      });
      await SettingsService.init();
      await Localization.init();
    });

    Future<List<int?>> open(WidgetTester tester, List<int>? numbers) async {
      tester.view.physicalSize = const Size(540, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final results = <int?>[];
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () async => results.add(
                await CalculatorDialog.show(
                  context,
                  title: 'Test',
                  initialNumbers: numbers,
                ),
              ),
              child: const Text('aç'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('aç'));
      await tester.pumpAndSettle();
      return results;
    }

    final scanButton = find.byIcon(Icons.photo_camera_rounded);

    testWidgets('hazır taşlar düzenlenip onaylanabilir', (tester) async {
      final numbers = [3, 10, 13];
      final results = await open(tester, numbers);
      expect(find.text('Σ 26'), findsOneWidget);
      expect(find.byType(InputChip), findsNWidgets(3));

      await tester.tap(find.widgetWithText(FilledButton, '5'));
      await tester.pump();
      tester
          .widget<InputChip>(find.widgetWithText(InputChip, '13'))
          .onDeleted!();
      await tester.pump();
      expect(find.text('Σ 18'), findsOneWidget);
      expect(numbers, [3, 10, 13], reason: 'çağıranın listesi değişmemeli');

      await tester.tap(
        find.text(Localization.t('game.calc_confirm', args: [18])),
      );
      await tester.pumpAndSettle();
      expect(results, [18]);
    });

    testWidgets('başlangıç taşı verilmezse boş açılır', (tester) async {
      await open(tester, null);
      expect(find.text('Σ 0'), findsOneWidget);
      expect(scanButton, findsOneWidget);
    });

    testWidgets('Android dışında tarama butonu gizlidir', (tester) async {
      await open(tester, null);
      expect(scanButton, findsNothing);
    }, variant: TargetPlatformVariant.only(TargetPlatform.windows));
  });
}
