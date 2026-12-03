import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fiery_vampires/high_score_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test(
    'persists new high scores without replacing them with lower scores',
    () async {
      final store = HighScoreStore();

      expect(await store.load(), 0);
      expect(await store.record(120), 120);
      expect(await store.record(80), 120);
      expect(await store.load(), 120);
    },
  );
}
