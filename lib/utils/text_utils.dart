import 'package:material_ui/material_ui.dart';

/// Avatarda gösterilen baş harf. Emoji gibi birden çok koddan oluşan
/// karakterler bölünmez.
String initialOf(String name) {
  final characters = name.trim().characters;
  return characters.isEmpty ? '?' : characters.first.toUpperCase();
}

/// Aramada büyük/küçük harf ve Türkçe I/İ/ı/i ayrımını yok sayar.
String searchKey(String text) =>
    text.trim().replaceAll(RegExp('[Iİı]'), 'i').toLowerCase();
