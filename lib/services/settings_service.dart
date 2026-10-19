import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Préférences de l'utilisateur (thème du plateau, aides, vibrations).
class SettingsService extends ChangeNotifier {
  SettingsService(this._prefs)
      : _boardThemeId = _prefs.getString(_kTheme) ?? 'noyer',
        _showHints = _prefs.getBool(_kHints) ?? true,
        _haptics = _prefs.getBool(_kHaptics) ?? true;

  static const _kTheme = 'settings.boardTheme';
  static const _kHints = 'settings.hints';
  static const _kHaptics = 'settings.haptics';

  final SharedPreferences _prefs;
  String _boardThemeId;
  bool _showHints;
  bool _haptics;

  String get boardThemeId => _boardThemeId;
  bool get showHints => _showHints;
  bool get haptics => _haptics;

  void setBoardTheme(String id) {
    _boardThemeId = id;
    _prefs.setString(_kTheme, id);
    notifyListeners();
  }

  void setShowHints(bool value) {
    _showHints = value;
    _prefs.setBool(_kHints, value);
    notifyListeners();
  }

  void setHaptics(bool value) {
    _haptics = value;
    _prefs.setBool(_kHaptics, value);
    notifyListeners();
  }

  void tap() {
    if (_haptics) HapticFeedback.selectionClick();
  }

  void impact() {
    if (_haptics) HapticFeedback.mediumImpact();
  }

  void warn() {
    if (_haptics) HapticFeedback.heavyImpact();
  }
}
