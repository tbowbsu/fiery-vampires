import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fiery_vampires/survivor_game.dart';

void main() {
  test('player remains inside the arena bounds', () {
    final game = SurvivorGame(random: math.Random(6));

    game.setMovement(Vector2(1, 0));
    game.update(20);

    expect(game.playerPosition.x, SurvivorGame.arenaHalfExtent);
    expect(game.playerPosition.y, 0);
  });

  test('player moves at the configured speed in every camera direction', () {
    final game = SurvivorGame(random: math.Random(8));
    const dt = 0.1;

    game.setMovement(SurvivorGame.worldMovementFromScreen(Vector2(1, 0)));
    game.update(dt);

    final position = game.playerPosition;
    final screenDistance = Vector2(
      (position.x - position.y) * 0.72,
      (position.x + position.y) * 0.36,
    );
    expect(
      screenDistance.length,
      closeTo(SurvivorGame.initialPlayerSpeed * dt, 0.001),
    );
  });

  test('player starts only slightly faster than common enemies', () {
    final fastestCommonEnemy =
        SurvivorGame.enemyBaseSpeed + SurvivorGame.enemySpeedVariation;

    expect(SurvivorGame.initialPlayerSpeed, greaterThan(fastestCommonEnemy));
    expect(SurvivorGame.initialPlayerSpeed / fastestCommonEnemy, lessThan(1.1));
  });

  test('enemy spawn interval decreases as the run progresses', () {
    final game = SurvivorGame(random: math.Random(7));
    final initialInterval = game.enemySpawnInterval;

    game.update(60);

    expect(game.enemySpawnInterval, lessThan(initialInterval));
    expect(
      game.enemySpawnInterval,
      greaterThanOrEqualTo(SurvivorGame.minimumEnemySpawnInterval),
    );
  });

  test('cardinal and diagonal movement have equal camera-space speed', () {
    final directions = [
      Vector2(1, 0),
      Vector2(-1, 0),
      Vector2(0, 1),
      Vector2(0, -1),
      Vector2(1, 1)..normalize(),
      Vector2(1, -1)..normalize(),
      Vector2(-1, 1)..normalize(),
      Vector2(-1, -1)..normalize(),
    ];
    for (final direction in directions) {
      final worldDirection = SurvivorGame.worldMovementFromScreen(direction);
      final screenDirection = Vector2(
        (worldDirection.x - worldDirection.y) * 0.72,
        (worldDirection.x + worldDirection.y) * 0.36,
      );

      expect(screenDirection.x, closeTo(direction.x, 0.001));
      expect(screenDirection.y, closeTo(direction.y, 0.001));
    }
  });

  test('orbit stays at a fixed radius in the camera-facing plane', () {
    for (var index = 0; index < 12; index++) {
      final angle = math.pi * 2 * index / 12;
      final worldOffset = SurvivorGame.worldOffsetFromScreen(
        Vector2(
          math.cos(angle) * SurvivorGame.orbitRadius,
          math.sin(angle) * SurvivorGame.orbitRadius,
        ),
      );
      final screenOffset = Vector2(
        (worldOffset.x - worldOffset.y) * 0.72,
        (worldOffset.x + worldOffset.y) * 0.36,
      );

      expect(screenOffset.length, closeTo(SurvivorGame.orbitRadius, 0.001));
    }
  });

  test('bullets pierce every distinct enemy without breaking on impact', () {
    final bullet = GameBullet(
      position: Vector2.zero(),
      velocity: Vector2(1, 0),
      damage: 1,
      isCritical: false,
    );
    final targets = List<Object>.generate(100, (_) => Object());

    expect(bullet.piercing, isTrue);
    for (final target in targets) {
      expect(bullet.registerHit(target), isTrue);
    }
    expect(bullet.registerHit(targets.first), isFalse);
    expect(bullet.life, greaterThan(0));
  });

  test('brutes are tougher than common enemies but weaker than the boss', () {
    expect(
      SurvivorGame.bruteStartingHealth,
      greaterThan(SurvivorGame.enemyStartingHealth),
    );
    expect(
      SurvivorGame.bruteStartingHealth,
      lessThan(SurvivorGame.bossStartingHealth),
    );

    var bruteSpawned = false;
    for (var seed = 0; seed < 100 && !bruteSpawned; seed++) {
      final game = SurvivorGame(random: math.Random(seed));
      game.update(0);
      bruteSpawned = game.bruteCount > 0;
    }
    expect(bruteSpawned, isTrue);
  });

  test('life drops do not spawn while the player is at full health', () {
    final game = SurvivorGame(random: math.Random(10));

    game.update(SurvivorGame.bossSpawnTime);
    expect(game.lives, game.maxLives);
    game.damageBoss(SurvivorGame.bossStartingHealth);

    expect(game.lifePickupCount, 0);
  });

  test('new stat upgrades stack and improve their respective stats', () {
    final game = SurvivorGame(random: math.Random(9));
    final initialShotInterval = game.shotInterval;
    final initialProjectileSpeed = game.projectileSpeedMultiplier;
    final initialPickupRange = game.lifePickupRange;

    _chooseUpgradeUntil(game, UpgradeType.attackSpeed, 2, (game) {
      return game.attackSpeedLevel;
    });
    expect(game.shotInterval, lessThan(initialShotInterval));

    _chooseUpgradeUntil(game, UpgradeType.projectileSpeed, 2, (game) {
      return game.projectileSpeedLevel;
    });
    expect(game.projectileSpeedMultiplier, greaterThan(initialProjectileSpeed));

    _chooseUpgradeUntil(game, UpgradeType.pickupRange, 2, (game) {
      return game.pickupRangeLevel;
    });
    expect(game.lifePickupRange, greaterThan(initialPickupRange));
  });

  test('taking a hit causes hit stop and brief invulnerability', () {
    final game = SurvivorGame(random: math.Random(5));

    expect(game.tryDamagePlayer(1), isTrue);
    expect(game.lives, SurvivorGame.startingLives - 1);
    expect(game.hitStopRemaining, SurvivorGame.hitStopDuration);
    expect(game.damageFlashRemaining, SurvivorGame.damageFlashDuration);
    expect(game.isPlayerInvulnerable, isTrue);
    expect(game.tryDamagePlayer(1), isFalse);
    expect(game.lives, SurvivorGame.startingLives - 1);

    game.update(SurvivorGame.hitStopDuration);
    expect(game.elapsed, 0);
    expect(
      game.damageFlashRemaining,
      lessThan(SurvivorGame.damageFlashDuration),
    );

    game.update(SurvivorGame.hitInvulnerabilityDuration);
    expect(game.isPlayerInvulnerable, isFalse);
    expect(game.damageFlashRemaining, 0);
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
