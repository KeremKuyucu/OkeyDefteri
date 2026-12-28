import '../l10n/l10n.dart';
import 'score_models.dart';

/// Oyun modu
enum GameMode { okey101, americano, americanoSolo, normalOkey }

/// Americano tur kuralı modeli
class AmericanoRound {
  final int roundNumber;
  final String emoji;

  const AmericanoRound({required this.roundNumber, required this.emoji});

  static const List<AmericanoRound> rounds = [
    AmericanoRound(roundNumber: 1, emoji: '🃏'),
    AmericanoRound(roundNumber: 2, emoji: '🎴'),
    AmericanoRound(roundNumber: 3, emoji: '🃏🃏'),
    AmericanoRound(roundNumber: 4, emoji: '🎴🎴'),
    AmericanoRound(roundNumber: 5, emoji: '🃏🎴'),
    AmericanoRound(roundNumber: 6, emoji: '⬛'),
    AmericanoRound(roundNumber: 7, emoji: '📏'),
    AmericanoRound(roundNumber: 8, emoji: '⬛⬛'),
    AmericanoRound(roundNumber: 9, emoji: '📏📏'),
    AmericanoRound(roundNumber: 10, emoji: '⬛📏'),
    AmericanoRound(roundNumber: 11, emoji: '📏✨'),
    AmericanoRound(roundNumber: 12, emoji: '👑'),
  ];

  static AmericanoRound? forRound(int round) {
    if (round < 1 || round > rounds.length) return null;
    return rounds[round - 1];
  }

  String title(AppLocalizations l10n) => switch (roundNumber) {
    1 => l10n.americanoRound1,
    2 => l10n.americanoRound2,
    3 => l10n.americanoRound3,
    4 => l10n.americanoRound4,
    5 => l10n.americanoRound5,
    6 => l10n.americanoRound6,
    7 => l10n.americanoRound7,
    8 => l10n.americanoRound8,
    9 => l10n.americanoRound9,
    10 => l10n.americanoRound10,
    11 => l10n.americanoRound11,
    _ => l10n.americanoRound12,
  };
}

/// Masa kuralları ve puan çarpanları
class GameRules {
  /// Katlamalı modda her turun başlangıç (ve en düşük) açma barajı
  static const int baseKatlamaliThreshold = 101;

  final bool isKatlamali;
  final int penaltyPoints; // Standart 101
  final int cantOpenPoints; // Standart 202
  final int finishPoints; // Standart -101
  int
  currentKatlamaliThreshold; // Katlamalı için güncel baraj puanı (başlangıç 101)
  final int? targetScore; // İsteğe bağlı hedef puan limiti

  GameRules({
    this.isKatlamali = false,
    this.penaltyPoints = 101,
    this.cantOpenPoints = 202,
    this.finishPoints = -101,
    this.currentKatlamaliThreshold = baseKatlamaliThreshold,
    this.targetScore,
  });

  /// Puan türüne göre kuraldaki uygun temel puanı döndürür
  int getPointsFor(ScoreType type) {
    switch (type) {
      case ScoreType.islekAtti:
      case ScoreType.okeyAtti:
      case ScoreType.okeyiniAldilar:
      case ScoreType.yanlisElActi:
        return penaltyPoints;
      case ScoreType.acamadi:
        return cantOpenPoints;
      case ScoreType.normalBitti:
        return finishPoints;
      case ScoreType.eldenBitti:
      case ScoreType.okeyAtarakBitti:
        return finishPoints * 2;
      case ScoreType.okeyAtarakEldenBitti:
        return finishPoints * 4;
      default:
        return type.defaultPoints;
    }
  }

  Map<String, dynamic> toJson() => {
    'isKatlamali': isKatlamali,
    'penaltyPoints': penaltyPoints,
    'cantOpenPoints': cantOpenPoints,
    'finishPoints': finishPoints,
    'currentKatlamaliThreshold': currentKatlamaliThreshold,
    if (targetScore != null) 'targetScore': targetScore,
  };

  factory GameRules.fromJson(Map<String, dynamic>? json) {
    if (json == null) return GameRules();
    return GameRules(
      isKatlamali: json['isKatlamali'] ?? false,
      penaltyPoints: json['penaltyPoints'] ?? 101,
      cantOpenPoints: json['cantOpenPoints'] ?? 202,
      finishPoints: json['finishPoints'] ?? -101,
      currentKatlamaliThreshold:
          json['currentKatlamaliThreshold'] ?? baseKatlamaliThreshold,
      targetScore: json['targetScore'] as int?,
    );
  }

  GameRules copyWith({
    bool? isKatlamali,
    int? penaltyPoints,
    int? cantOpenPoints,
    int? finishPoints,
    int? currentKatlamaliThreshold,
    int? targetScore,
  }) {
    return GameRules(
      isKatlamali: isKatlamali ?? this.isKatlamali,
      penaltyPoints: penaltyPoints ?? this.penaltyPoints,
      cantOpenPoints: cantOpenPoints ?? this.cantOpenPoints,
      finishPoints: finishPoints ?? this.finishPoints,
      currentKatlamaliThreshold:
          currentKatlamaliThreshold ?? this.currentKatlamaliThreshold,
      targetScore: targetScore ?? this.targetScore,
    );
  }
}
