import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('bundles all game sound effect assets', () async {
    for (final sound in [
      'shot.wav',
      'hit.wav',
      'life_pickup.wav',
      'dash.wav',
      'boss_spawn.wav',
      'boss_projectile.wav',
    ]) {
      final asset = await rootBundle.load('assets/audio/$sound');
      expect(asset.lengthInBytes, greaterThan(0), reason: sound);
    }
  });
}
