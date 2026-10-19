import 'package:flutter/material.dart';

/// Palette de l'application : noyer sombre, ivoire, ambre.
/// Un seul accent (ambre) pour l'action ; le rouge braise n'est utilisé
/// que pour la prise obligatoire et les erreurs.
class AppColors {
  const AppColors._();

  static const walnut = Color(0xFF1E140E);
  static const surface = Color(0xFF2B1D14);
  static const raised = Color(0xFF3A281C);
  static const outline = Color(0xFF4D3726);
  static const ivory = Color(0xFFF3E9D6);
  static const ivoryDim = Color(0xFFB9A98F);
  static const amber = Color(0xFFE3A33B);
  static const amberDeep = Color(0xFFB87A1C);
  static const ember = Color(0xFFD1533A);
  static const moss = Color(0xFF7FA867);
}

class AppText {
  const AppText._();

  /// Titres : empattement, un peu serré.
  static const display = TextStyle(
    fontFamily: 'serif',
    fontWeight: FontWeight.w700,
    letterSpacing: -0.6,
    color: AppColors.ivory,
    height: 1.05,
  );

  static const title = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w700,
    color: AppColors.ivory,
  );

  static const body = TextStyle(
    fontSize: 15,
    height: 1.4,
    color: AppColors.ivory,
  );

  static const caption = TextStyle(
    fontSize: 13,
    height: 1.35,
    color: AppColors.ivoryDim,
  );
}

ThemeData buildAppTheme() {
  const scheme = ColorScheme.dark(
    primary: AppColors.amber,
    onPrimary: AppColors.walnut,
    secondary: AppColors.amber,
    onSecondary: AppColors.walnut,
    surface: AppColors.surface,
    onSurface: AppColors.ivory,
    error: AppColors.ember,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.walnut,
    canvasColor: AppColors.walnut,
    textTheme: Typography.whiteMountainView.apply(
      bodyColor: AppColors.ivory,
      displayColor: AppColors.ivory,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.surface,
      indicatorColor: AppColors.amber.withAlpha(46),
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected ? AppColors.amber : AppColors.ivoryDim,
        );
      }),
      iconTheme: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return IconThemeData(
          color: selected ? AppColors.amber : AppColors.ivoryDim,
        );
      }),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: AppColors.surface,
      showDragHandle: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.walnut
            : AppColors.ivoryDim,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? AppColors.amber
            : AppColors.raised,
      ),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
  );
}
