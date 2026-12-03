import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';

import 'package:fiery_vampires/survivor_game.dart';

void main() {
  test('taking a hit causes hit stop and brief invulnerability', () {
    final game = SurvivorGame(random: math.Random(5));

    expect(game.tryDamagePlayer(1), isTrue);
    expect(game.lives, SurvivorGame.startingLives - 1);
    expect(game.hitStopRemaining, SurvivorGame.hitStopDuration);
    expect(game.isPlayerInvulnerable, isTrue);
    expect(game.tryDamagePlayer(1), isFalse);
    expect(game.lives, SurvivorGame.startingLives - 1);

    game.update(SurvivorGame.hitStopDuration);
    expect(game.elapsed, 0);

    game.update(SurvivorGame.hitInvulnerabilityDuration);
    expect(game.isPlayerInvulnerable, isFalse);
  });

  test('stopwatch stacks from a slow to a complete enemy freeze', () {
    final game = SurvivorGame(random: math.Random(1));

    expect(game.canActivateActiveItem, isFalse);

    for (var level = 1; level <= 3; level++) {
      var attempts = 0;
      while (game.stopwatchLevel < level && attempts < 40) {
        game.awardPoints(SurvivorGame.upgradeScoreInterval);
        game.update(0);
        expect(game.upgradeOptions, hasLength(3));

        final stopwatchOffered = game.upgradeOptions.any(
          (option) => option.type == UpgradeType.stopwatch,
        );
        game.chooseUpgrade(
          stopwatchOffered
              ? UpgradeType.stopwatch
              : game.upgradeOptions.first.type,
        );
        attempts++;
      }

      expect(game.stopwatchLevel, level);
      if (level == 1) {
        expect(game.canActivateActiveItem, isTrue);
        expect(game.activateActiveItem(), isTrue);
        expect(game.stopwatchRemaining, SurvivorGame.stopwatchDuration);
        expect(game.stopwatchCooldownRemaining, SurvivorGame.stopwatchCooldown);
      }
      expect(game.enemyTimeScale, closeTo([1, 0.5, 0.25, 0][level], 0.001));
    }

    expect(game.activateActiveItem(), isFalse);
    expect(game.stopwatchLevel, 3);
  });

  test(
    'dash boots equip in the shared slot and stack distance and cooldown',
    () {
      final game = SurvivorGame(random: math.Random(2));

      _chooseUpgradeUntil(game, UpgradeType.dashBoots, 1, (game) {
        return game.dashBootsLevel;
      });

      expect(game.equippedActiveItem, ActiveItem.dashBoots);
      expect(game.dashRollDistance, closeTo(150, 0.001));
      expect(game.dashCooldownDuration, 8);
      expect(game.canActivateActiveItem, isTrue);
      expect(game.activateActiveItem(), isTrue);
      expect(game.isPlayerInvulnerable, isTrue);
      expect(game.dashCooldownRemaining, 8);

      _chooseUpgradeUntil(game, UpgradeType.dashBoots, 2, (game) {
        return game.dashBootsLevel;
      });

      expect(game.equippedActiveItem, ActiveItem.dashBoots);
      expect(game.dashRollDistance, closeTo(180, 0.001));
      expect(game.dashCooldownDuration, 7);
      expect(game.isPlayerInvulnerable, isTrue);

      _chooseUpgradeUntil(game, UpgradeType.stopwatch, 1, (game) {
        return game.stopwatchLevel;
      });

      expect(game.equippedActiveItem, ActiveItem.stopwatch);
      expect(game.dashBootsLevel, 2);
    },
  );

  test('extra life chest increases both current and maximum lives', () {
    final game = SurvivorGame(random: math.Random(3));

    expect(game.lives, SurvivorGame.startingLives);
    expect(game.maxLives, SurvivorGame.startingLives);

    _chooseUpgradeUntil(game, UpgradeType.maxLives, 1, (game) {
      return game.maxLives - SurvivorGame.startingLives;
    });

    expect(game.maxLives, SurvivorGame.startingLives + 1);
    expect(game.lives, SurvivorGame.startingLives + 1);
  });

  test(
    'boss appears after two minutes and killing it opens upgrade chests',
    () {
      final game = SurvivorGame(random: math.Random(4));

      game.update(SurvivorGame.bossSpawnTime - 1);
      expect(game.isBossAlive, isFalse);

      game.update(1);
      expect(game.isBossAlive, isTrue);
      expect(game.bossHealthFraction, 1);

      game.update(SurvivorGame.bossProjectileInterval);
      expect(game.bossProjectileCount, greaterThan(0));

      game.damageBoss(SurvivorGame.bossStartingHealth);
      expect(game.isBossAlive, isFalse);
      expect(game.isChoosingUpgrade, isTrue);
      expect(game.upgradeOptions, hasLength(3));
    },
  );
}

void _chooseUpgradeUntil(
  SurvivorGame game,
  UpgradeType target,
  int level,
  int Function(SurvivorGame) getLevel,
) {
  var attempts = 0;
  while (getLevel(game) < level && attempts < 40) {
    game.awardPoints(SurvivorGame.upgradeScoreInterval);
    game.update(0);
    expect(game.upgradeOptions, hasLength(3));

    final targetOffered = game.upgradeOptions.any(
      (option) => option.type == target,
    );
    game.chooseUpgrade(targetOffered ? target : game.upgradeOptions.first.type);
    attempts++;
  }
  expect(getLevel(game), level);
}
