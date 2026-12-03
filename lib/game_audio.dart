import 'dart:async';

import 'package:flame_audio/flame_audio.dart';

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

  static Future<void> initialize() async {
    await FlameAudio.audioCache.loadAll(_assets.values.toList());
    _ready = true;
  }

  static void play(GameSound sound, {double volume = 1}) {
    if (!_ready) return;
    unawaited(FlameAudio.play(_assets[sound]!, volume: volume));
  }
}
