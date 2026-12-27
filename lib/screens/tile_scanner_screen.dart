import 'dart:async';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:material_ui/material_ui.dart';

import '../models/detected_tile.dart';
import '../services/localization_service.dart';
import '../services/mlkit_tile_detector.dart';
import '../services/settings_service.dart';
import '../services/tile_detector.dart';
import '../services/tile_tracker.dart';
import '../theme/app_theme.dart';
import '../widgets/beta_badge.dart';

/// Kamerayla okey taşlarını canlı tanıyan ekran. "Hesaplayıcıya Aktar" ile
/// tanınan sayıları (`List<int>`) döndürür.
class TileScannerScreen extends StatefulWidget {
  /// Farklı bir tespit motoru vermek için; varsayılan [MlKitTileDetector].
  final TileDetector Function()? detectorBuilder;

  const TileScannerScreen({super.key, this.detectorBuilder});

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<List<int>?> open(BuildContext context) {
    return Navigator.push<List<int>>(
      context,
      MaterialPageRoute(builder: (_) => const TileScannerScreen()),
    );
  }

  @override
  State<TileScannerScreen> createState() => _TileScannerScreenState();
}

class _TileScannerScreenState extends State<TileScannerScreen>
    with WidgetsBindingObserver {
  final TileTracker _tracker = TileTracker();
  TileDetector? _detector;
  CameraController? _controller;
  InputImageRotation _rotation = InputImageRotation.rotation90deg;

  /// Her başlatma/durdurmada artar; eskiyen asenkron işler sonucunu bırakır.
  int _session = 0;

  List<DetectedTile> _tiles = const [];
  Size _uprightSize = Size.zero;
  Size _previewSize = Size.zero;
  String? _errorKey;
  bool _isFrozen = false;
  bool _isTorchOn = false;
  bool _isStoppedByLifecycle = false;

  @override
  void initState() {
    super.initState();
    if (!TileScannerScreen.isSupported) return;
    WidgetsBinding.instance.addObserver(this);
    _detector = widget.detectorBuilder?.call() ?? MlKitTileDetector();
    _startCamera();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _session++;
    final controller = _controller;
    _controller = null;
    unawaited(_release(controller, _detector));
    super.dispose();
  }

  static Future<void> _release(
    CameraController? controller, [
    TileDetector? detector,
  ]) async {
    try {
      if (controller != null) {
        if (controller.value.isStreamingImages) {
          await controller.stopImageStream();
        }
        await controller.dispose();
      }
    } catch (e) {
      debugPrint('TileScanner: kamera kapatma hatası: $e');
    } finally {
      await detector?.close();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // İzin penceresi yalnızca "inactive" yapar; kamera sadece gerçekten
    // arka plana geçildiğinde bırakılır.
    if (state == AppLifecycleState.paused && _controller != null) {
      _isStoppedByLifecycle = true;
      _stopCamera();
    } else if (state == AppLifecycleState.resumed && _isStoppedByLifecycle) {
      _startCamera();
    }
  }

  void _stopCamera() {
    _session++;
    final controller = _controller;
    _tracker.clear();
    setState(() {
      _controller = null;
      _tiles = const [];
      _isFrozen = false;
      _isTorchOn = false;
    });
    unawaited(_release(controller));
  }

  Future<void> _startCamera() async {
    final session = ++_session;
    _isStoppedByLifecycle = false;
    if (_errorKey != null) setState(() => _errorKey = null);

    CameraController? controller;
    try {
      final cameras = await availableCameras();
      if (session != _session) return;
      if (cameras.isEmpty) {
        setState(() => _errorKey = 'scanner.error_no_camera');
        return;
      }
      final camera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      controller = CameraController(
        camera,
        ResolutionPreset.high,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.nv21,
      );
      await controller.initialize();
      if (session != _session) {
        await _release(controller);
        return;
      }
      await controller.startImageStream(_onFrame);
      if (session != _session) {
        await _release(controller);
        return;
      }
      setState(() {
        // Uygulama dikey kilitli olduğundan dönüş yalnızca sensöre bağlıdır
        _rotation =
            InputImageRotationValue.fromRawValue(camera.sensorOrientation) ??
            InputImageRotation.rotation90deg;
        _controller = controller;
      });
    } catch (e) {
      debugPrint('TileScanner: kamera başlatılamadı: $e');
      await _release(controller);
      if (session != _session) return;
      final isDenied =
          e is CameraException && e.code.startsWith('CameraAccess');
      setState(
        () => _errorKey = isDenied
            ? 'scanner.error_permission'
            : 'scanner.error_camera',
      );
    }
  }

  Future<void> _onFrame(CameraImage image) async {
    if (_isFrozen || _controller == null) return;
    final session = _session;
    final result = await _detector?.detect(image, _rotation);
    if (result == null || session != _session || _isFrozen) return;
    setState(() {
      _uprightSize = result.uprightSize;
      _tiles = _tracker.update([
        for (final tile in result.tiles)
          if (_isInPreview(tile)) tile,
      ]);
    });
  }

  /// Önizleme ekranı doldurmak için kırpılır; kırpılan kenarlarda okunan
  /// sayılar kullanıcıya görünmediğinden toplama da katılmaz.
  bool _isInPreview(DetectedTile tile) =>
      _previewSize.isEmpty ||
      (Offset.zero & _previewSize).contains(
        mapImageRectToCanvas(
          tile.boundingBox,
          _uprightSize,
          _previewSize,
        ).center,
      );

  Future<void> _toggleFreeze() async {
    final controller = _controller;
    if (controller == null) return;
    AudioVibrationService.vibrate();
    final shouldFreeze = !_isFrozen;
    if (!shouldFreeze) _tracker.clear();
    setState(() {
      _isFrozen = shouldFreeze;
      if (!shouldFreeze) _tiles = const [];
    });
    try {
      if (shouldFreeze) {
        await controller.pausePreview();
      } else {
        await controller.resumePreview();
      }
    } catch (e) {
      debugPrint('TileScanner: önizleme durumu değiştirilemedi: $e');
    }
  }

  Future<void> _toggleTorch() async {
    final controller = _controller;
    if (controller == null) return;
    final shouldTurnOn = !_isTorchOn;
    try {
      await controller.setFlashMode(
        shouldTurnOn ? FlashMode.torch : FlashMode.off,
      );
      if (mounted && controller == _controller) {
        setState(() => _isTorchOn = shouldTurnOn);
      }
    } catch (e) {
      debugPrint('TileScanner: flaş hatası: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(Localization.t('scanner.torch_unavailable'))),
      );
    }
  }

  void _removeTile(String id) {
    AudioVibrationService.vibrate();
    _tracker.remove(id);
    setState(() => _tiles = _tiles.where((t) => t.id != id).toList());
  }

  void _onPreviewTap(Offset position, Size canvas) {
    for (final tile in _tiles) {
      final box = mapImageRectToCanvas(
        tile.boundingBox,
        _uprightSize,
        canvas,
      ).inflate(TileOverlayPainter.boxPadding + 6);
      if (box.contains(position)) {
        _removeTile(tile.id);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    final Widget body;
    if (!TileScannerScreen.isSupported) {
      body = _ScannerMessage(
        icon: Icons.no_photography_rounded,
        message: Localization.t('scanner.unsupported'),
      );
    } else if (_errorKey != null) {
      body = _ScannerMessage(
        icon: Icons.no_photography_rounded,
        message: Localization.t(_errorKey!),
        onRetry: _startCamera,
      );
    } else if (controller == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = Column(
        children: [
          Expanded(child: _buildPreview(context, controller)),
          _buildControls(context),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                Localization.t('scanner.title'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            const SizedBox(width: 8),
            const BetaBadge(),
          ],
        ),
        actions: [
          if (controller != null)
            IconButton(
              tooltip: Localization.t(
                _isTorchOn ? 'scanner.torch_off' : 'scanner.torch_on',
              ),
              isSelected: _isTorchOn,
              icon: const Icon(Icons.flash_off_rounded),
              selectedIcon: const Icon(Icons.flash_on_rounded),
              onPressed: _toggleTorch,
            ),
        ],
      ),
      body: SafeArea(child: body),
    );
  }

  Widget _buildPreview(BuildContext context, CameraController controller) {
    final colorScheme = Theme.of(context).colorScheme;
    // previewSize sensör yönündedir; ekran dikey olduğundan çevrilir
    final previewSize = controller.value.previewSize!.flipped;

    return LayoutBuilder(
      builder: (context, constraints) {
        final canvas = _previewSize = constraints.biggest;
        return GestureDetector(
          onTapUp: (details) => _onPreviewTap(details.localPosition, canvas),
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox.fromSize(
                    size: previewSize,
                    child: CameraPreview(controller),
                  ),
                ),
                CustomPaint(
                  painter: TileOverlayPainter(
                    tiles: _tiles,
                    imageSize: _uprightSize,
                    boxColor: colorScheme.primary,
                    labelColor: colorScheme.onPrimary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildControls(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final total = _tiles.fold(0, (sum, t) => sum + t.value);

    return Material(
      color: colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Taş sayısı değişince önizlemenin boyu oynamasın diye sabit
            SizedBox(
              height: 88,
              child: Row(
                children: [
                  Expanded(
                    child: _tiles.isEmpty
                        ? Text(
                            Localization.t('scanner.hint'),
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          )
                        : SingleChildScrollView(
                            child: Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                for (final tile in _tiles)
                                  InputChip(
                                    key: ValueKey(tile.id),
                                    label: Text(
                                      '${tile.value}',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: AppTheme.tabularFigures,
                                      ),
                                    ),
                                    materialTapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                    visualDensity: VisualDensity.compact,
                                    deleteButtonTooltipMessage: Localization.t(
                                      'common.delete',
                                    ),
                                    onPressed: () => _removeTile(tile.id),
                                    onDeleted: () => _removeTile(tile.id),
                                  ),
                              ],
                            ),
                          ),
                  ),
                  const SizedBox(width: 10),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      'Σ $total',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                        fontFeatures: AppTheme.tabularFigures,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _toggleFreeze,
                    child: Text(
                      Localization.t(
                        _isFrozen ? 'common.continue' : 'scanner.freeze',
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _tiles.isEmpty
                        ? null
                        : () => Navigator.pop(context, [
                            for (final tile in _tiles) tile.value,
                          ]),
                    child: Text(
                      Localization.t('scanner.transfer'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerMessage extends StatelessWidget {
  final IconData icon;
  final String message;
  final VoidCallback? onRetry;

  const _ScannerMessage({
    required this.icon,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 20),
            if (onRetry != null)
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(Localization.t('scanner.retry')),
              ),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(Localization.t('common.close')),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tanınan taşların çerçevelerini ve sayı rozetlerini çizer.
class TileOverlayPainter extends CustomPainter {
  static const double boxPadding = 4;

  final List<DetectedTile> tiles;
  final Size imageSize;
  final Color boxColor;
  final Color labelColor;

  const TileOverlayPainter({
    required this.tiles,
    required this.imageSize,
    required this.boxColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = boxColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;
    final fill = Paint()..color = boxColor;

    for (final tile in tiles) {
      final box = mapImageRectToCanvas(
        tile.boundingBox,
        imageSize,
        size,
      ).inflate(boxPadding);
      canvas.drawRRect(
        RRect.fromRectAndRadius(box, const Radius.circular(8)),
        stroke,
      );

      final label = TextPainter(
        text: TextSpan(
          text: '${tile.value}',
          style: TextStyle(
            color: labelColor,
            fontSize: 14,
            fontWeight: FontWeight.w800,
            fontFeatures: AppTheme.tabularFigures,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final badge = Rect.fromLTWH(
        box.center.dx - label.width / 2 - 7,
        box.top - label.height - 4,
        label.width + 14,
        label.height + 4,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(badge, const Radius.circular(7)),
        fill,
      );
      label.paint(canvas, badge.topLeft + const Offset(7, 2));
      label.dispose();
    }
  }

  @override
  bool shouldRepaint(TileOverlayPainter oldDelegate) =>
      oldDelegate.tiles != tiles ||
      oldDelegate.imageSize != imageSize ||
      oldDelegate.boxColor != boxColor ||
      oldDelegate.labelColor != labelColor;
}
