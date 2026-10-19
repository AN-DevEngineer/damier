import 'package:damier/app/router.dart';
import 'package:damier/app/theme/app_theme.dart';
import 'package:flutter/material.dart';

class DamierApp extends StatelessWidget {
  const DamierApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Damier',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: appRouter,
    );
  }
}
