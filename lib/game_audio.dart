import 'dart:async';

import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';

enum GameSound {
  shot,
  hit,
  lifePickup,
  dash,
  bossSpawn,
  bossProjectile,
}

class GameAudio {
  static const Map<GameSound, String> _assets = {
    GameSound.shot: 'shot.wav',
    GameSound.hit: 'hit.wav',
    GameSound.lifePickup: 'life_pickup.wav',
    GameSound.dash: 'dash.wav',
    GameSound.bossSpawn: 'boss_spawn.wav',
    GameSound.bossProjectile: 'boss_projectile.wav',
  };

  static bool _ready = false;
  static final Map<GameSound, SoundEffect> _effects = {};

  static Future<void> initialize() async {
    await FlameAudio.audioCache.loadAll(_assets.values.toList());
    for (final entry in _assets.entries) {
      _effects[entry.key] = SoundEffect(
        entry.value,
        () => AudioPlayer()
          ..audioCache = FlameAudio.audioCache
          ..positionUpdater = null,
      );
    }
    _ready = true;
  }

  static void play(GameSound sound, {double volume = 1}) {
    if (!_ready) return;
    _effects[sound]!.play(volume);
  }
}

@visibleForTesting
class SoundEffect {
  SoundEffect(this._asset, this._createPlayer);

  final String _asset;
  final AudioPlayer Function() _createPlayer;
  AudioPlayer? _player;
  bool _prepared = false;
  bool _running = false;
  double? _pendingVolume;

  void play(double volume) {
    _pendingVolume = volume;
    if (!_running) unawaited(_drain());
  }

  Future<void> _drain() async {
    _running = true;
    while (_pendingVolume != null) {
      final volume = _pendingVolume!;
      _pendingVolume = null;
      try {
        final player = _player ??= _createPlayer();
        if (!_prepared) {
          await player.setAudioContext(
            AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers)
                .build(),
          );
          await player.setReleaseMode(ReleaseMode.stop);
          await player.setPlayerMode(PlayerMode.lowLatency);
          await player.setSource(AssetSource(_asset));
          _prepared = true;
        }
        await player.stop();
        await player.setVolume(volume);
        await player.resume();
      } catch (error, stackTrace) {
        _reportError(error, stackTrace, 'playing $_asset');
        final player = _player;
        _player = null;
        _prepared = false;
        if (player != null) {
          try {
            await player.dispose();
          } catch (error, stackTrace) {
            _reportError(error, stackTrace, 'disposing $_asset');
          }
        }
      }
    }
    _running = false;
  }

  void _reportError(Object error, StackTrace stackTrace, String action) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stackTrace,
        library: 'game audio',
        context: ErrorDescription('while $action'),
      ),
    );
  }
}
