import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:okey_defteri/models/game_models.dart';
import 'package:okey_defteri/services/localization_service.dart';
import 'package:okey_defteri/services/settings_service.dart';
import 'package:okey_defteri/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Reklam eklentisi testte bulunmadığından ekranlar Android dışı platformda açılır.
final noAds = TargetPlatformVariant.only(TargetPlatform.windows);

bool _areFontsLoaded = false;

/// Test fontu kare glifli ve çok geniştir; taşmalar gerçek fontla ölçülür.
Future<void> _loadRoboto() async {
  if (_areFontsLoaded) return;
  _areFontsLoaded = true;
  final dir =
      '${Platform.environment['FLUTTER_ROOT']!}/bin/cache/artifacts/material_fonts';
  final loader = FontLoader('Roboto');
  for (final weight in ['regular', 'medium', 'bold', 'black']) {
    final bytes = File('$dir/roboto-$weight.ttf').readAsBytesSync();
    loader.addFont(Future.value(ByteData.sublistView(bytes)));
  }
  await loader.load();
}

Future<void> initTestApp({String language = 'tur'}) async {
  await _loadRoboto();
  SharedPreferences.setMockInitialValues({
    'sound_enabled': false,
    'vibration_enabled': false,
    'telemetry_enabled': false,
    'app_language': language,
  });
  await SettingsService.init();
  await Localization.init();
}

Game makeGame({
  String id = 'g1',
  GameMode mode = GameMode.okey101,
  int currentRound = 1,
  bool isFinished = false,
  DateTime? createdAt,
  List<String> names = const ['Ayşe', 'Can', 'Mehmet', 'Zeynep'],
  List<String> teamNames = const ['Bizimkiler', 'Rakipler'],
}) {
  Player player(int seat) =>
      Player(id: '$id-p$seat', name: names[seat], seatIndex: seat);
  return Game(
    id: id,
    createdAt: createdAt ?? DateTime(2026),
    gameMode: mode,
    currentRound: currentRound,
    isFinished: isFinished,
    team1: Team(
      id: '$id-t1',
      name: teamNames[0],
      player1: player(0),
      player2: player(2),
    ),
    team2: Team(
      id: '$id-t2',
      name: teamNames[1],
      player1: player(1),
      player2: player(3),
    ),
  );
}

ScoreEntry entry(
  ScoreType type, {
  int? points,
  int round = 1,
  bool isCiftli = false,
}) => ScoreEntry(
  id: '${type.name}-$round-$points',
  type: type,
  points: points ?? type.defaultPoints,
  isCiftli: isCiftli,
  timestamp: DateTime(2026, 1, 1, 20, round),
  roundNumber: round,
);

Future<void> pumpScreen(
  WidgetTester tester,
  Widget screen, {
  Size size = const Size(540, 900),
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final theme = AppTheme.buildTheme(
    AppTheme.buildColorScheme(
      brightness: Brightness.light,
      useDynamicColor: false,
      seedPalette: OkeySeedPalette.feltGreen,
    ),
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: theme.copyWith(
        textTheme: theme.textTheme.apply(fontFamily: 'Roboto'),
      ),
      builder: (context, child) => MediaQuery.withClampedTextScaling(
        minScaleFactor: textScale,
        maxScaleFactor: textScale,
        child: DefaultTextStyle.merge(
          style: const TextStyle(fontFamily: 'Roboto'),
          child: child!,
        ),
      ),
      home: screen,
    ),
  );
  await tester.pumpAndSettle();
}
