import 'package:fiery_vampires/high_score_store.dart';
import 'package:fiery_vampires/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('records runs and keeps the best score', () async {
    final store = HighScoreStore();
    await store.record(100);
    await store.record(40);

    final stats = await store.loadStats();
    expect(stats.highScore, 100);
    expect(stats.gamesPlayed, 2);
    expect(stats.totalScore, 140);
  });

  testWidgets('opens the stats page from the main menu', (tester) async {
    await tester.pumpWidget(const VampireSurvivorsApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('HIGH SCORES'));
    await tester.pumpAndSettle();

    expect(find.text('HIGH SCORES & STATS'), findsOneWidget);
    expect(find.text('AVERAGE SCORE'), findsOneWidget);
  });
}
