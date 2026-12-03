import 'package:flutter_test/flutter_test.dart';

import 'package:fiery_vampires/main.dart';

void main() {
  testWidgets('shows the survival game and movement controls', (tester) async {
    await tester.pumpWidget(const VampireSurvivorsApp());
    await tester.pump();

    expect(find.text('NIGHTFALL'), findsOneWidget);
    expect(find.text('THE HOLLOW WOODS'), findsOneWidget);
    expect(find.text('WASD / ARROWS TO MOVE'), findsOneWidget);
  });
}
