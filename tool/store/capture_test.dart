// ignore_for_file: invalid_use_of_visible_for_testing_member
// Mağaza görselleri için uygulamanın GERÇEK ekranlarını çeker.
//
//   flutter test tool/store/capture_test.dart
//
// Telefon veya emülatör gerekmez; görüntülerde durum çubuğu, reklam ve
// kullanıcı verisi bulunmaz. Çıktı: build/store/shots/<dil>/*.png ve rects_*.json
// Diller:   --dart-define=LANGS=tr,en
// Sahneler: --dart-define=SCENES=table,input,records,palettes,readme
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:camera/camera.dart' show CameraImage;
import 'package:camera_platform_interface/camera_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart'
    show InputImageRotation;
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:okey_defteri/models/detected_tile.dart';
import 'package:okey_defteri/models/game_models.dart';
import 'package:okey_defteri/screens/americano_game_screen.dart';
import 'package:okey_defteri/screens/career_screen.dart';
import 'package:okey_defteri/screens/game_rules_screen.dart';
import 'package:okey_defteri/screens/game_screen.dart';
import 'package:okey_defteri/screens/home_screen.dart';
import 'package:okey_defteri/screens/new_game_screen.dart';
import 'package:okey_defteri/screens/past_games_screen.dart';
import 'package:okey_defteri/screens/score_history_screen.dart';
import 'package:okey_defteri/screens/stats_screen.dart';
import 'package:okey_defteri/screens/tile_scanner_screen.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/purchase_service.dart';
import 'package:okey_defteri/services/settings_service.dart';
import 'package:okey_defteri/services/tile_detector.dart';
import 'package:okey_defteri/theme/app_theme.dart';
import 'package:okey_defteri/widgets/bulk_round_end_dialog.dart';
import 'package:okey_defteri/widgets/player_card.dart';
import 'package:okey_defteri/widgets/score_input_dialog.dart';
import 'package:okey_defteri/widgets/score_trend_chart.dart';
import 'package:okey_defteri/widgets/settings_sheet.dart';
import 'package:okey_defteri/widgets/team_score_bar.dart';

const _langs = String.fromEnvironment('LANGS', defaultValue: 'tr,en');
const _scenes = String.fromEnvironment('SCENES',
    defaultValue: 'table,input,records,palettes,readme');
const _size = Size(400, 860);
const _ratio = 3.0;
final _root = GlobalKey();
final _rects = <String, Map<String, List<List<double>>>>{};
late String _lang;

// ------------------------------------------------------------------ veri

/// Görsellerde gerçek kişi adı kullanılmaz.
const _names = {
  'tr': ['Ayşe', 'Can', 'Mehmet', 'Zeynep', 'Bizimkiler', 'Rakipler'],
  'en': ['Ava', 'Leo', 'Noah', 'Mia', 'Us', 'Them'],
};

typedef _Score = (ScoreType, int);

ScoreEntry _entry(int seat, int round, _Score s, bool okeyFinish) => ScoreEntry(
      id: '$round-$seat-${s.$1.name}',
      type: s.$1,
      points: s.$2,
      finishMultiplier: okeyFinish && !s.$1.isFinishType ? 2 : 1,
      timestamp: DateTime(2026, 1, 10, 20, round * 6),
      roundNumber: round,
    );

/// [rounds]: her tur için koltuk numarası -> puanlar. Koltuklar: 0 üst, 1 sağ,
/// 2 alt, 3 sol; 0 ile 2 eştir.
Game _makeGame(
  List<Map<int, List<_Score>>> rounds, {
  String id = 'g',
  GameMode mode = GameMode.okey101,
  bool finished = false,
  DateTime? start,
  List<int> seats = const [0, 1, 2, 3],
}) {
  final n = _names[_lang]!;
  Player player(int seat) => Player(
        id: '$id-p$seat',
        name: n[seats[seat]],
        seatIndex: seat,
        scores: [
          for (final (i, round) in rounds.indexed)
            for (final s in round[seat] ?? const <_Score>[])
              _entry(
                seat,
                i + 1,
                s,
                round.values.expand((e) => e).any(
                      (e) => e.$1 == ScoreType.okeyAtarakBitti,
                    ),
              ),
        ],
      );
  final createdAt = start ?? DateTime(2026, 1, 10, 20);
  return Game(
    id: id,
    createdAt: createdAt,
    endedAt: finished
        ? createdAt.add(Duration(minutes: 34 + rounds.length * 7))
        : null,
    isFinished: finished,
    currentRound: finished ? rounds.length : rounds.length + 1,
    gameMode: mode,
    team1:
        Team(id: '$id-t1', name: n[4], player1: player(0), player2: player(2)),
    team2:
        Team(id: '$id-t2', name: n[5], player1: player(1), player2: player(3)),
  );
}

const _win = (ScoreType.normalBitti, -101);
const _okeyWin = (ScoreType.okeyAtarakBitti, -202);
const _cantOpen = (ScoreType.acamadi, 202);
_Score _hand(int points) => (ScoreType.eldeKalanTaslar, points);

/// Biten oyuncunun eşi ceza almaz; okey atarak bitilen elde kalan taşlar ikiye
/// katlanır. Üstünlük el değiştirdiği için grafikte de bir hikâye oluşur.
Game _match({bool finished = false, String id = 'g', DateTime? start}) =>
    _makeGame([
      {0: [_win], 1: [_hand(46)], 3: [_hand(71)]},
      {3: [_win], 0: [_hand(38)], 2: [_cantOpen]},
      {
        2: [_win],
        1: [_hand(64), (ScoreType.islekAtti, 101)],
        3: [_hand(29)],
      },
      {1: [_okeyWin], 0: [_hand(52)], 2: [_hand(35)]},
      {0: [_win], 1: [_hand(83)], 3: [_hand(41)]},
      {2: [_okeyWin], 1: [_hand(27)], 3: [_hand(48)]},
    ], finished: finished, id: id, start: start);

Game _americano() {
  const w = (ScoreType.americanoKazandi, -30);
  _Score h(int p) => (ScoreType.americanoEldeKalan, p);
  return _makeGame([
    {0: [h(24)], 1: [w], 2: [h(41)], 3: [h(18)]},
    {0: [w], 1: [h(33)], 2: [h(12)], 3: [h(57)]},
    {0: [h(19)], 1: [h(26)], 2: [w], 3: [h(44)]},
    {0: [w], 1: [h(15)], 2: [h(38)], 3: [h(22)]},
    {0: [h(31)], 1: [h(48)], 2: [h(9)], 3: [w]},
  ], mode: GameMode.americanoSolo);
}

/// Kariyer ekranı için bitmiş maçlar; eşler değişir, kazananlar farklıdır.
List<Game> _archive() {
  const order = [
    [0, 1, 2, 3],
    [0, 1, 2, 3],
    [0, 2, 3, 1],
    [1, 0, 2, 3],
    [0, 1, 2, 3],
    [2, 0, 1, 3],
    [0, 3, 1, 2],
    [0, 1, 2, 3],
    [3, 0, 2, 1],
    [0, 1, 2, 3],
  ];
  return [
    for (final (i, seats) in order.indexed)
      _makeGame([
        {0: [_win], 1: [_hand(31 + i * 4)], 3: [_hand(62 - i * 3)]},
        {
          1: [_win],
          0: [_hand(44 + i)],
          2: [_hand(27), if (i.isEven) (ScoreType.islekAtti, 101)],
        },
        {2: [_okeyWin], 1: [_hand(23 + i)], 3: [_hand(36)]},
      ],
          id: 'a$i',
          finished: true,
          seats: seats,
          start: DateTime(2026, 1, 1 + i, 20, 15)),
    _match(finished: true, id: 'son', start: DateTime(2026, 1, 12, 21)),
  ];
}

// ------------------------------------------------------------------ altyapı

Future<void> _loadFonts() async {
  final dir =
      '${Platform.environment['FLUTTER_ROOT']!}/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String path) async =>
      ByteData.sublistView(await File(path).readAsBytes());
  final roboto = FontLoader('Roboto');
  for (final w in ['regular', 'medium', 'bold', 'black']) {
    roboto.addFont(read('$dir/roboto-$w.ttf'));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')
        ..addFont(read('$dir/materialicons-regular.otf')))
      .load();
  await (FontLoader('Emoji')..addFont(read('tool/store/noto_emoji.ttf')))
      .load();
}

/// Android, ailesi yazılmamış metni Roboto ile, emojileri sistem fontuyla çizer.
/// Testte ikisi de blok görünür; bu yüzden aileler burada eklenir.
InlineSpan? _withFonts(InlineSpan? span) {
  if (span is! TextSpan || span.style?.fontFamily != null && _hasEmoji(span)) {
    return span;
  }
  return TextSpan(
    text: span.text,
    children: span.children,
    style: (span.style ?? const TextStyle()).copyWith(
      fontFamily: span.style?.fontFamily ?? 'Roboto',
      fontFamilyFallback: const ['Emoji'],
    ),
    recognizer: span.recognizer,
    semanticsLabel: span.semanticsLabel,
  );
}

bool _hasEmoji(TextSpan span) =>
    span.style?.fontFamilyFallback?.contains('Emoji') ?? false;

/// Grafik ve kamera etiketleri gibi doğrudan çizilen yazılar da buradan geçer.
void _onObjectEvent(ObjectEvent event) {
  if (event case ObjectCreated(object: final TextPainter painter)) {
    painter.text = _withFonts(painter.text);
  }
}

/// Sonradan değişen yazılar yeni çizici oluşturmaz; çekimden önce taranır.
Future<void> _fixFonts(WidgetTester t) async {
  void visit(RenderObject object) {
    if (object is RenderParagraph) object.text = _withFonts(object.text)!;
    object.visitChildren(visit);
  }

  visit(_root.currentContext!.findRenderObject()!);
  await t.pump();
}

/// Asset yüklemeleri gerçek zamanlıdır; sahte saatle ilerleyen testte
/// tamamlanmaları için gerçek süre tanınır.
Future<void> _settle(WidgetTester t, {int rounds = 5}) async {
  for (var i = 0; i < rounds; i++) {
    await t
        .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _show(
  WidgetTester t,
  Widget home, {
  OkeySeedPalette palette = OkeySeedPalette.feltGreen,
  Brightness brightness = Brightness.light,
}) async {
  await t.pumpWidget(const SizedBox());
  await t.pumpWidget(RepaintBoundary(
    key: _root,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(AppTheme.buildColorScheme(
        brightness: brightness,
        useDynamicColor: false,
        seedPalette: palette,
      )),
      home: home,
    ),
  ));
  await _settle(t);
  await t.runAsync(() async {
    for (final e in find.byType(Image).evaluate()) {
      await precacheImage((e.widget as Image).image, e);
    }
  });
  await _settle(t, rounds: 2);
}

Future<void> _shoot(WidgetTester t, String name,
    [Map<String, Finder> parts = const {}]) async {
  await _fixFonts(t);
  await t.runAsync(() async {
    final boundary =
        _root.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: _ratio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('build/store/shots/$_lang/$name.png');
    await file.create(recursive: true);
    await file.writeAsBytes(png!.buffer.asUint8List());
    image.dispose();
  });
  _rects[name] = {
    for (final p in parts.entries)
      p.key: [
        for (final e in p.value.evaluate())
          () {
            final box = e.renderObject! as RenderBox;
            final r = box.localToGlobal(Offset.zero) & box.size;
            return [r.left, r.top, r.width, r.height]
                .map((v) => v * _ratio)
                .toList();
          }(),
      ],
  };
}

BuildContext _context(WidgetTester t) => t.element(find.byType(Scaffold).first);

Finder _sheet() => find.byType(BottomSheet);

Future<void> _save(List<Game> games, {Game? active}) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(
      'saved_games', jsonEncode([for (final g in games) g.toJson()]));
  if (active == null) {
    await prefs.remove('active_game');
  } else {
    await prefs.setString('active_game', jsonEncode(active.toJson()));
  }
}

// ------------------------------------------------------------------ kamera

/// Kamera önizlemesi yerine ıstakada kalan taşları çizer; tanıma sonucu da
/// çizilen taşların yeridir.
class _Camera extends CameraPlatform {
  static const size = Size(720, 1280);
  static const tiles = [
    (3, Color(0xFFC62828)),
    (4, Color(0xFFC62828)),
    (9, Color(0xFF1B1B1B)),
    (7, Color(0xFF1565C0)),
    (11, Color(0xFFE08600)),
    (12, Color(0xFFE08600)),
  ];
  static Rect tile(int i) =>
      Rect.fromLTWH(90 + (i % 3) * 190, 345 + (i ~/ 3) * 330, 160, 225);

  final frames = StreamController<CameraImageData>.broadcast();

  @override
  Future<List<CameraDescription>> availableCameras() async => const [
        CameraDescription(
          name: 'back',
          lensDirection: CameraLensDirection.back,
          sensorOrientation: 90,
        ),
      ];

  @override
  Future<int> createCameraWithSettings(
          CameraDescription description, MediaSettings? settings) async =>
      1;

  @override
  Stream<CameraInitializedEvent> onCameraInitialized(int cameraId) =>
      Stream.value(CameraInitializedEvent(cameraId, 1280, 720,
          ExposureMode.auto, false, FocusMode.auto, false));

  @override
  Stream<CameraErrorEvent> onCameraError(int cameraId) =>
      StreamController<CameraErrorEvent>().stream; // hiç hata gelmez, kapanmaz

  @override
  Stream<DeviceOrientationChangedEvent> onDeviceOrientationChanged() =>
      const Stream.empty();

  @override
  Future<void> initializeCamera(int cameraId,
      {ImageFormatGroup imageFormatGroup = ImageFormatGroup.unknown}) async {}

  @override
  bool supportsImageStreaming() => true;

  @override
  Stream<CameraImageData> onStreamedFrameAvailable(int cameraId,
          {CameraImageStreamOptions? options}) =>
      frames.stream;

  @override
  Widget buildPreview(int cameraId) => CustomPaint(painter: _RackPainter());

  @override
  Future<void> dispose(int cameraId) async {}
}

class _RackPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final all = Offset.zero & size;
    canvas.drawRect(
      all,
      Paint()
        ..shader = const RadialGradient(
          radius: 0.9,
          colors: [Color(0xFFE3C79B), Color(0xFFA97F4E)],
        ).createShader(all),
    );
    for (final row in [0, 1]) {
      final y = _Camera.tile(row * 3).bottom;
      final wood = Rect.fromLTWH(-20, y - 14, size.width + 40, 62);
      canvas.drawRect(
        wood,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF9A6236), Color(0xFF5B3417)],
          ).createShader(wood),
      );
    }
    for (final (i, (value, color)) in _Camera.tiles.indexed) {
      final r = _Camera.tile(i);
      final shape = RRect.fromRectAndRadius(r, const Radius.circular(20));
      canvas.drawRRect(
        shape.shift(const Offset(5, 9)),
        Paint()
          ..color = Colors.black45
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 9),
      );
      canvas.drawRRect(
        shape,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFFBEF), Color(0xFFE6DCC2)],
          ).createShader(r),
      );
      final text = TextPainter(
        text: TextSpan(
          text: '$value',
          style: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 104,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text.paint(canvas, Offset(r.center.dx - text.width / 2, r.top + 16));
      canvas.drawCircle(
          Offset(r.center.dx, r.bottom - 44), 19, Paint()..color = color);
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_RackPainter oldDelegate) => false;
}

class _Detector implements TileDetector {
  @override
  Future<TileDetectionResult?> detect(
          CameraImage image, InputImageRotation rotation) async =>
      TileDetectionResult(
        imageSize: _Camera.size.flipped,
        rotation: InputImageRotation.rotation90deg,
        tiles: [
          for (final (i, (value, _)) in _Camera.tiles.indexed)
            DetectedTile(
              id: '$i',
              value: value,
              boundingBox: _Camera.tile(i).inflate(4),
              confidence: 0.95,
            ),
        ],
      );

  @override
  Future<void> close() async {}
}

// ------------------------------------------------------------------ sahneler

final _cards = find.byType(PlayerCard);

Future<void> _table(WidgetTester t) async {
  await _show(t, GameScreen(game: _match()));
  await _shoot(
      t, 'game', {'cards': _cards, 'score': find.byType(TeamScoreBar)});
  await _show(t, AmericanoGameScreen(game: _americano()));
  await _shoot(t, 'americano', {
    'round': find
        .ancestor(
          of: find.text(AmericanoRound.forRound(6)!.title),
          matching: find.byType(Card),
        )
        .first,
  });
}

Future<void> _input(WidgetTester t) async {
  await _show(t, GameScreen(game: _match()));
  unawaited(BulkRoundEndDialog.show(_context(t), game: _match()));
  await _settle(t);
  final n = _names[_lang]!;
  Finder inSheet(Finder f) => find.descendant(of: _sheet(), matching: f);
  await t.tap(inSheet(find.text(n[0])));
  await _settle(t, rounds: 2);
  final fields = inSheet(find.byType(TextField));
  await t.enterText(fields.at(0), '46');
  await t.enterText(fields.at(1), '71');
  FocusManager.instance.primaryFocus?.unfocus();
  await _settle(t);
  await _shoot(t, 'round_end', {'sheet': _sheet()});

  await _show(t, GameScreen(game: _match()));
  unawaited(CalculatorDialog.show(
    _context(t),
    title: Localization.t('game.calc_title'),
    cantOpenPoints: 202,
    initialNumbers: [for (final (v, _) in _Camera.tiles) v],
  ));
  await _settle(t);
  await _shoot(t, 'calculator', {'sheet': _sheet()});

  final camera = _Camera();
  CameraPlatform.instance = camera;
  await _show(t, TileScannerScreen(detectorBuilder: _Detector.new));
  for (var i = 0; i < 4; i++) {
    camera.frames.add(CameraImageData(
      format: const CameraImageFormat(ImageFormatGroup.nv21, raw: 17),
      width: 1280,
      height: 720,
      planes: [CameraImagePlane(bytes: Uint8List(0), bytesPerRow: 1280)],
    ));
    await _settle(t, rounds: 1);
  }
  final sum = _Camera.tiles.fold(0, (s, e) => s + e.$1);
  expect(find.text('Σ $sum'), findsOneWidget);
  await _shoot(t, 'scanner');
}

Future<void> _records(WidgetTester t) async {
  await _show(t, StatsScreen(game: _match()));
  await _shoot(t, 'stats', {'chart': find.byType(ScoreTrendChart)});
  await t.runAsync(() => _save(_archive()));
  await _show(t, const CareerScreen());
  await _shoot(t, 'career');
}

Future<void> _palettes(WidgetTester t) async {
  for (final palette in OkeySeedPalette.values) {
    for (final brightness in Brightness.values) {
      await _show(t, GameScreen(game: _match()),
          palette: palette, brightness: brightness);
      await _shoot(t, 'game_${palette.name}_${brightness.name}');
    }
  }
}

Future<void> _readme(WidgetTester t) async {
  await t.runAsync(() => _save(_archive(), active: _match()));
  await _show(t, const HomeScreen());
  await _shoot(t, 'home');
  await _show(t, const PastGamesScreen());
  await _shoot(t, 'past_games');
  await _show(t, const NewGameScreen());
  await _shoot(t, 'new_game');
  await _show(t, ScoreHistoryScreen(game: _match()));
  await _shoot(t, 'score_history');
  await _show(t, const GameRulesScreen());
  await _shoot(t, 'game_rules');
  await _show(t, const HomeScreen());
  SettingsSheet.show(_context(t));
  await _settle(t);
  await _shoot(t, 'settings');
}

void main() {
  testWidgets('mağaza ekranları', (t) async {
    debugDisableShadows = false;
    FlutterMemoryAllocations.instance.addListener(_onObjectEvent);
    addTearDown(
        () => FlutterMemoryAllocations.instance.removeListener(_onObjectEvent));
    t.view
      ..padding = const FakeViewPadding(top: 30 * _ratio)
      ..viewPadding = const FakeViewPadding(top: 30 * _ratio)
      ..physicalSize = _size * _ratio
      ..devicePixelRatio = _ratio;
    addTearDown(t.view.reset);

    // Pro açık: reklam alanı görünmez ve reklam isteği yapılmaz.
    PurchaseService.isProNotifier.value = true;
    SharedPreferences.setMockInitialValues({
      'theme_mode': 'light',
      'use_dynamic_color': false,
      'quick_tips_dismissed': true,
      'vibration_enabled': false,
      'sound_enabled': false,
      'telemetry_enabled': false,
    });
    final version = RegExp(r'^version: (.+)\+(\d+)', multiLine: true)
        .firstMatch(File('pubspec.yaml').readAsStringSync())!;
    PackageInfo.setMockInitialValues(
      appName: 'Okey Defteri',
      packageName: 'com.keremkuyucu.okey_defteri',
      version: version[1]!,
      buildNumber: version[2]!,
      buildSignature: '',
    );
    t.binding.defaultBinaryMessenger.setMockStreamHandler(
      const EventChannel('com.llfbandit.app_links/events'),
      MockStreamHandler.inline(onListen: (_, _) {}),
    );
    await t.runAsync(() async {
      await _loadFonts();
      await SettingsService.init();
      await Supabase.initialize(
          url: 'http://localhost', publishableKey: 'capture');
    });

    for (_lang in _langs.split(',')) {
      await t.runAsync(
          () => Localization.changeLanguage(_lang == 'tr' ? 'tur' : 'eng'));
      final scenes = {
        'table': _table,
        'input': _input,
        'records': _records,
        'palettes': _palettes,
        'readme': _readme,
      };
      for (final scene in _scenes.split(',')) {
        _rects.clear();
        await scenes[scene]!(t);
        File('build/store/shots/$_lang/rects_$scene.json')
            .writeAsStringSync(jsonEncode(_rects));
      }
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 2));
    debugDisableShadows = true;
  }, timeout: const Timeout(Duration(minutes: 3)));
}
