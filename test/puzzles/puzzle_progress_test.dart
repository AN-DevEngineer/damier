import 'package:damier/services/puzzle_progress_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<(SharedPreferences, PuzzleProgressService)> make({
  Map<String, Object> initial = const {},
}) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  return (prefs, PuzzleProgressService(prefs));
}

void main() {
  test('au départ, aucun puzzle n’est réussi', () async {
    final (_, service) = await make();
    expect(service.isSolved('x'), isFalse);
    expect(service.recordOf('x').wrongMoves, 0);
  });

  test('réussi sans erreur ni indice', () async {
    final (_, service) = await make();
    await service.recordSolved('x', wrongMoves: 0, hints: 0);
    expect(service.isSolved('x'), isTrue);
    expect(service.recordOf('x').solvedClean, isTrue);
  });

  test('réussi avec aide : les erreurs et indices sont cumulés', () async {
    final (_, service) = await make();
    await service.recordSolved('x', wrongMoves: 2, hints: 1);
    expect(service.recordOf('x').solved, isTrue);
    expect(service.recordOf('x').solvedClean, isFalse);

    await service.recordSolved('x', wrongMoves: 0, hints: 0);
    final record = service.recordOf('x');
    expect(record.solvedClean, isTrue); // une réussite propre suffit
    expect(record.wrongMoves, 2);
    expect(record.hints, 1);
  });

  test('voir la solution n’est pas une réussite', () async {
    final (_, service) = await make();
    await service.recordSolutionViewed('x');
    expect(service.isSolved('x'), isFalse);
    expect(service.recordOf('x').solutionViewed, isTrue);
  });

  test('la progression est sauvegardée et relue', () async {
    final (prefs, first) = await make();
    await first.recordSolved('x', wrongMoves: 1, hints: 0);

    final second = PuzzleProgressService(prefs);
    expect(second.isSolved('x'), isTrue);
    expect(second.recordOf('x').wrongMoves, 1);
  });

  test('des données illisibles ne font pas planter', () async {
    final (_, service) = await make(initial: {'puzzles.v1': 'pas du json'});
    expect(service.isSolved('x'), isFalse);
  });

  test('réinitialiser efface tout et prévient les écouteurs', () async {
    final (_, service) = await make();
    await service.recordSolved('x', wrongMoves: 0, hints: 0);
    var notified = 0;
    service.addListener(() => notified++);
    await service.reset();
    expect(service.isSolved('x'), isFalse);
    expect(notified, 1);
  });
}
