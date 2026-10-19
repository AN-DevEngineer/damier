import 'package:damier/app/app.dart';
import 'package:damier/services/app_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);

  final services = await AppServices.load();
  runApp(AppScope(services: services, child: const DamierApp()));
}
