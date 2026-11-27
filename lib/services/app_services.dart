import 'package:damier/services/ads/ad_service.dart';
import 'package:damier/services/game_storage.dart';
import 'package:damier/services/puzzle_progress_service.dart';
import 'package:damier/services/settings_service.dart';
import 'package:damier/services/stats_service.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regroupe les services de l'application.
class AppServices {
  AppServices({
    required this.settings,
    required this.stats,
    required this.storage,
    required this.ads,
    required this.puzzles,
  });

  final SettingsService settings;
  final StatsService stats;
  final GameStorage storage;
  final AdService ads;
  final PuzzleProgressService puzzles;

  static Future<AppServices> load() async {
    final prefs = await SharedPreferences.getInstance();
    return AppServices(
      settings: SettingsService(prefs),
      stats: StatsService(prefs),
      storage: GameStorage(prefs),
      ads: const NoAdsService(),
      puzzles: PuzzleProgressService(prefs),
    );
  }
}

/// Donne accès aux services depuis n'importe quel widget : `AppScope.of(context)`.
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.services, required super.child});

  final AppServices services;

  static AppServices of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope manquant au-dessus de ce widget');
    return scope!.services;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) => services != oldWidget.services;
}
