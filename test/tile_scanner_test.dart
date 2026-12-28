import 'dart:async';

import 'package:camera/camera.dart' show CameraImage;
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    show InputImageRotation;
import 'package:material_ui/material_ui.dart';
import 'package:okey_defteri/models/detected_tile.dart';
import 'package:okey_defteri/screens/tile_scanner_screen.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/purchase_service.dart';
import 'package:okey_defteri/services/settings_service.dart';
import 'package:okey_defteri/services/tile_detector.dart';
import 'package:okey_defteri/widgets/beta_badge.dart';
import 'package:okey_defteri/widgets/pro_upgrade_sheet.dart';
import 'package:okey_defteri/widgets/score_input_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCamera extends CameraPlatform {
  CameraException? createError;
  bool hasCamera = true;
  int activeCameras = 0;
  FlashMode? flashMode;
  bool isPreviewPaused = false;
  StreamController<CameraImageData>? frames;

  @override
  Future<List<CameraDescription>> availableCameras() async => [
    if (hasCamera)
      const CameraDescription(
        name: 'back',
        lensDirection: CameraLensDirection.back,
        sensorOrientation: 90,
      ),
  ];

  @override
  Future<int> createCameraWithSettings(
    CameraDescription description,
    MediaSettings? settings,
  ) async {
    if (createError case final error?) throw error;
    activeCameras++;
    return 1;
  }

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.value(
        CameraInitializedEvent(
          cameraId,
          1280,
          720,
          ExposureMode.auto,
          false,
          FocusMode.auto,
          false,
        ),
      );

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) =>
      StreamController<CameraErrorEvent>().stream;

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream.empty();

  @override
  Future<void> initializeCamera(
    int cameraId, {
    ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown,
  }) async {}

  @override
  bool supportsImageStreaming() => true;

  @override
  Stream<CameraImageData> onStreamedFrameAvailable(
    int cameraId, {
    CameraImageStreamOptions? options,
  }) =>
      // onCancel, eklentideki gibi asenkron; aksi halde cancel() sahte zamanda bitmez
      (frames = StreamController<CameraImageData>(
        onCancel: () async {},
      )).stream;

  void sendFrame() => frames!.add(
    CameraImageData(
      format: const CameraImageFormat(ImageFormatGroup.nv21, raw: 17),
      width: 1280,
      height: 720,
      planes: [CameraImagePlane(bytes: Uint8List(0), bytesPerRow: 1280)],
    ),
  );

  @override
  Widget buildPreview(int cameraId) => const SizedBox.expand();

  @override
  Future<void> pausePreview(int cameraId) async => isPreviewPaused = true;

  @override
  Future<void> resumePreview(int cameraId) async => isPreviewPaused = false;

  @override
  Future<void> setFlashMode(int cameraId, FlashMode mode) async =>
      flashMode = mode;

  @override
  Future<void> dispose(int cameraId) async => activeCameras--;
}

class _FakeDetector implements TileDetector {
  List<int> values;

  /// Kadrajın dışında kalan (önizlemede kırpılan) ek okuma
  int? croppedValue;
  bool isClosed = false;

  _FakeDetector(this.values);

  @override
  Future<TileDetectionResult?> detect(
    CameraImage image,
    InputImageRotation rotation,
  ) async => TileDetectionResult(
    imageSize: Size(image.width.toDouble(), image.height.toDouble()),
    rotation: rotation,
    tiles: [
      for (final (i, value) in values.indexed)
        DetectedTile(
          id: '$i',
          value: value,
          boundingBox: Rect.fromLTWH(150.0 + i * 120, 600, 50, 70),
          confidence: 0.9,
        ),
      if (croppedValue case final value?)
        DetectedTile(
          id: 'cropped',
          value: value,
          boundingBox: const Rect.fromLTWH(300, 1200, 50, 70),
          confidence: 0.9,
        ),
    ],
  );

  @override
  Future<void> close() async => isClosed = true;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _FakeCamera camera;
  late _FakeDetector detector;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      'app_language': 'tur',
      'vibration_enabled': false,
      'sound_enabled': false,
    });
    await SettingsService.init();
    Localization.init();
    await PurchaseService.resetForTesting();
    CameraPlatform.instance = camera = _FakeCamera();
    detector = _FakeDetector([4, 11, 13]);
  });

  void useTallView(WidgetTester tester) {
    tester.view.physicalSize = const Size(540, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  Future<List<List<int>?>> openScanner(WidgetTester tester) async {
    useTallView(tester);
    final results = <List<int>?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => results.add(
              await Navigator.push<List<int>>(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      TileScannerScreen(detectorBuilder: () => detector),
                ),
              ),
            ),
            child: const Text('aç'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('aç'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 5),
    );
    return results;
  }

  Future<void> sendFrames(WidgetTester tester, [int count = 3]) async {
    for (var i = 0; i < count; i++) {
      camera.sendFrame();
      await tester.pump();
      await tester.pump();
    }
  }

  Finder transfer() => find.text(Localization.current.scannerTransfer);

  testWidgets('önizlemede görünmeyen sayılar toplama katılmaz', (tester) async {
    detector.croppedValue = 10;
    await openScanner(tester);
    await sendFrames(tester);
    expect(find.text('Σ 28'), findsOneWidget);
  });

  testWidgets('tanınan taşlar silinebilir ve aktarılır', (tester) async {
    final results = await openScanner(tester);
    await sendFrames(tester);
    expect(find.text('Σ 28'), findsOneWidget);

    await tester.tap(find.widgetWithText(InputChip, '11'));
    await sendFrames(tester, 1);
    expect(find.text('Σ 17'), findsOneWidget);

    await tester.tap(transfer());
    await tester.pumpAndSettle();
    expect(results, [
      [4, 13],
    ]);
    expect(camera.activeCameras, 0);
    expect(detector.isClosed, isTrue);
  });

  testWidgets('çerçeveye dokunmak o taşı siler', (tester) async {
    await openScanner(tester);
    await sendFrames(tester);
    final overlay = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is TileOverlayPainter,
    );
    final painter =
        tester.widget<CustomPaint>(overlay).painter! as TileOverlayPainter;
    expect(painter.imageSize, const Size(720, 1280));
    final box = mapImageRectToCanvas(
      painter.tiles.first.boundingBox,
      painter.imageSize,
      tester.getSize(overlay),
    );
    await tester.tapAt(tester.getTopLeft(overlay) + box.center);
    await tester.pump();
    expect(find.text('Σ 24'), findsOneWidget);
  });

  testWidgets('dondurulunca yeni kareler listeyi değiştirmez', (tester) async {
    await openScanner(tester);
    await sendFrames(tester);
    await tester.tap(find.text(Localization.current.scannerFreeze));
    await tester.pump();
    expect(camera.isPreviewPaused, isTrue);

    detector.values = [1];
    await sendFrames(tester, 6);
    expect(find.text('Σ 28'), findsOneWidget);

    await tester.tap(find.text(Localization.current.commonContinue));
    await tester.pump();
    await sendFrames(tester);
    expect(camera.isPreviewPaused, isFalse);
    expect(find.text('Σ 1'), findsOneWidget);
  });

  testWidgets('flaş açılıp kapanır', (tester) async {
    await openScanner(tester);
    await tester.tap(find.byTooltip(Localization.current.scannerTorchOn));
    await tester.pump();
    expect(camera.flashMode, FlashMode.torch);
    await tester.tap(find.byTooltip(Localization.current.scannerTorchOff));
    await tester.pump();
    expect(camera.flashMode, FlashMode.off);
  });

  testWidgets('arka planda kamera bırakılır, dönünce yeniden açılır', (
    tester,
  ) async {
    await openScanner(tester);
    expect(camera.activeCameras, 1);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    expect(camera.activeCameras, 0);
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pumpAndSettle();
    expect(camera.activeCameras, 1);
    expect(transfer(), findsOneWidget);
  });

  testWidgets('izin reddinde mesaj gösterir, tekrar dene çalışır', (
    tester,
  ) async {
    camera.createError = CameraException('CameraAccessDenied', '');
    await openScanner(tester);
    expect(
      find.text(Localization.current.scannerErrorPermission),
      findsOneWidget,
    );
    camera.createError = null;
    await tester.tap(find.text(Localization.current.scannerRetry));
    await tester.pumpAndSettle();
    expect(transfer(), findsOneWidget);
  });

  testWidgets('kamera yoksa anlaşılır hata verir', (tester) async {
    camera.hasCamera = false;
    await openScanner(tester);
    expect(
      find.text(Localization.current.scannerErrorNoCamera),
      findsOneWidget,
    );
  });

  testWidgets('Android dışında desteklenmiyor mesajı gösterir', (tester) async {
    await openScanner(tester);
    expect(find.text(Localization.current.scannerUnsupported), findsOneWidget);
    expect(camera.activeCameras, 0);
  }, variant: TargetPlatformVariant.only(TargetPlatform.windows));

  group('hesaplayıcıdan tarama', () {
    Future<void> tapScan(WidgetTester tester) async {
      useTallView(tester);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: CalculatorDialog(title: 'Test')),
        ),
      );
      expect(find.byType(BetaBadge), findsOneWidget);
      await tester.tap(find.byIcon(Icons.photo_camera_rounded));
      await tester.pumpAndSettle();
    }

    testWidgets('Pro olmayan kullanıcı üst üste, engelsiz tarar', (
      tester,
    ) async {
      expect(PurchaseService.isProNotifier.value, isFalse);
      await tapScan(tester);
      for (final (tiles, sum) in [
        (<int>[4, 13], 17),
        (<int>[9], 26),
      ]) {
        expect(find.byType(TileScannerScreen), findsOneWidget);
        expect(find.byType(ProUpgradeSheet), findsNothing);
        Navigator.of(
          tester.element(find.byType(TileScannerScreen)),
        ).pop(tiles);
        await tester.pumpAndSettle();
        expect(find.text('Σ $sum'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.photo_camera_rounded));
        await tester.pumpAndSettle();
      }
    });

    testWidgets('vazgeçilince taş listesi değişmez', (tester) async {
      await tapScan(tester);
      Navigator.of(tester.element(find.byType(TileScannerScreen))).pop();
      await tester.pumpAndSettle();
      expect(find.text('Σ 0'), findsOneWidget);
    });
  });

  testWidgets('dar ekran ve büyük yazıda Beta etiketi taşmaz', (tester) async {
    tester.view.physicalSize = const Size(320, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: const Scaffold(body: CalculatorDialog(title: 'Test')),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.byType(BetaBadge), findsOneWidget);
  });
}
