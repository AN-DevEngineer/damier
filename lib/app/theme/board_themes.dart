import 'package:flutter/material.dart';

/// Apparence d'un plateau et de ses pions.
class BoardTheme {
  final String id;
  final String name;

  /// Cases claires / foncées.
  final Color light;
  final Color dark;

  /// Cadre extérieur (haut / bas du dégradé).
  final Color frameTop;
  final Color frameBottom;

  /// Traits de grille / lignes du 3x3.
  final Color line;

  /// Pions blancs (haut / bas du dégradé) et leur liseré.
  final Color whiteTop;
  final Color whiteBottom;
  final Color whiteRim;

  /// Pions noirs.
  final Color blackTop;
  final Color blackBottom;
  final Color blackRim;

  /// Surbrillance du dernier coup et sélection.
  final Color highlight;

  const BoardTheme({
    required this.id,
    required this.name,
    required this.light,
    required this.dark,
    required this.frameTop,
    required this.frameBottom,
    required this.line,
    required this.whiteTop,
    required this.whiteBottom,
    required this.whiteRim,
    required this.blackTop,
    required this.blackBottom,
    required this.blackRim,
    required this.highlight,
  });

  static const noyer = BoardTheme(
    id: 'noyer',
    name: 'Noyer',
    light: Color(0xFFEAD2A6),
    dark: Color(0xFFB98757),
    frameTop: Color(0xFF6B4630),
    frameBottom: Color(0xFF4A2E1E),
    line: Color(0xFF7A5232),
    whiteTop: Color(0xFFFFF8E8),
    whiteBottom: Color(0xFFD9C6A0),
    whiteRim: Color(0xFFA78F66),
    blackTop: Color(0xFF5A483C),
    blackBottom: Color(0xFF19120E),
    blackRim: Color(0xFF0C0806),
    highlight: Color(0xFFE3A33B),
  );

  static const ardoise = BoardTheme(
    id: 'ardoise',
    name: 'Ardoise',
    light: Color(0xFFCBD6DD),
    dark: Color(0xFF6E8696),
    frameTop: Color(0xFF3B4C59),
    frameBottom: Color(0xFF263541),
    line: Color(0xFF4B6272),
    whiteTop: Color(0xFFFFFFFF),
    whiteBottom: Color(0xFFD3DDE4),
    whiteRim: Color(0xFF8FA3B1),
    blackTop: Color(0xFF45515B),
    blackBottom: Color(0xFF10161B),
    blackRim: Color(0xFF080C0F),
    highlight: Color(0xFFF2B84B),
  );

  static const emeraude = BoardTheme(
    id: 'emeraude',
    name: 'Émeraude',
    light: Color(0xFFDCE6C8),
    dark: Color(0xFF628F5E),
    frameTop: Color(0xFF35573A),
    frameBottom: Color(0xFF223D28),
    line: Color(0xFF3F6A45),
    whiteTop: Color(0xFFFBF8EA),
    whiteBottom: Color(0xFFD8D1B2),
    whiteRim: Color(0xFF9C9570),
    blackTop: Color(0xFF3C4A40),
    blackBottom: Color(0xFF0E1511),
    blackRim: Color(0xFF070B09),
    highlight: Color(0xFFF0B13E),
  );

  static const List<BoardTheme> all = [noyer, ardoise, emeraude];

  static BoardTheme byId(String id) =>
      all.firstWhere((t) => t.id == id, orElse: () => noyer);
}
