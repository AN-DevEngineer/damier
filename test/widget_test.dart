import 'package:damier/app/app.dart';
import 'package:damier/services/app_services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('l\'accueil s\'affiche', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final services = await tester.runAsync(AppServices.load);

    await tester.pumpWidget(
      AppScope(services: services!, child: const DamierApp()),
    );
    await tester.pumpAndSettle();

    expect(find.text('Damier'), findsOneWidget);
    expect(find.text('Damier 5×5'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Trio 3×3'), 200);
    expect(find.text('Trio 3×3'), findsOneWidget);
  });
}