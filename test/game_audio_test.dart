import 'dart:async';

import 'package:fiery_vampires/game_audio.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeSoundPlayer extends Fake implements AudioPlayer {
  FakeSoundPlayer({this.prepareGate, this.failPreparation = false});

  final Completer<void>? prepareGate;
  final bool failPreparation;
  final Completer<void> disposed = Completer<void>();
  final List<double> volumes = [];
  int resumes = 0;
  Completer<void>? onResume;

  @override
  Future<void> setAudioContext(AudioContext ctx) async {}

  @override
  Future<void> setReleaseMode(ReleaseMode releaseMode) async {}

  @override
  Future<void> setPlayerMode(PlayerMode mode) async {}

  @override
  Future<void> setSource(Source source) async {
    if (failPreparation) throw StateError('Preparation failed');
    await prepareGate?.future;
  }

  @override
  Future<void> stop() async {}

  @override
  Future<void> setVolume(double volume) async => volumes.add(volume);

  @override
  Future<void> resume() async {
    resumes++;
    onResume?.complete();
    onResume = null;
  }

  @override
  Future<void> dispose() async => disposed.complete();
}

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

  test('reuses one player and coalesces requests while it prepares', () async {
    final gate = Completer<void>();
    final player = FakeSoundPlayer(prepareGate: gate);
    var created = 0;
    final sound = SoundEffect('shot.wav', () {
      created++;
      return player;
    });

    sound.play(0.1);
    for (var i = 0; i < 100; i++) {
      sound.play(0.5);
    }
    gate.complete();
    await Future<void>.delayed(Duration.zero);

    expect(created, 1);
    expect(player.volumes, [0.1, 0.5]);
    expect(player.resumes, 2);

    final replayed = player.onResume = Completer<void>();
    sound.play(0.8);
    await replayed.future;
    expect(created, 1);
    expect(player.volumes.last, 0.8);
  });

  test('reports and disposes a failed player before retrying', () async {
    final errors = <FlutterErrorDetails>[];
    final previousHandler = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = previousHandler);

    final failed = FakeSoundPlayer(failPreparation: true);
    final replacement = FakeSoundPlayer();
    var created = 0;
    final sound = SoundEffect('shot.wav', () {
      created++;
      return created == 1 ? failed : replacement;
    });

    sound.play(1);
    await failed.disposed.future;
    final replayed = replacement.onResume = Completer<void>();
    sound.play(0.5);
    await replayed.future;

    expect(errors.single.exception, isA<StateError>());
    expect(created, 2);
    expect(replacement.volumes, [0.5]);
  });
}
