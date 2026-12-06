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

  test('enemy health scales continuously with elapsed time', () {
    final game = SurvivorGame(random: math.Random(15));

    expect(game.enemyHealthMultiplier, 1);
    game.update(60);
    expect(game.enemyHealthMultiplier, closeTo(1.25, 0.001));
    game.update(60);
    expect(game.enemyHealthMultiplier, closeTo(1.5, 0.001));
  });

  test('weak enemies spawn close enough to be in the opening fight', () {
    final game = SurvivorGame(random: math.Random(1));

    game.update(0);

    final spawnDistance = game.nearestWeakEnemyDistance;
    expect(spawnDistance, isNotNull);
    expect(spawnDistance!, greaterThanOrEqualTo(0));
    expect(
      spawnDistance,
      lessThanOrEqualTo(SurvivorGame.weakEnemySpawnMaximumDistance),
    );
    expect(
      SurvivorGame.weakEnemySpawnMaximumDistance,
      lessThan(SurvivorGame.bruteSpawnMinimumDistance),
    );
  });

  test('initial projectiles travel at half their previous speed', () {
    expect(SurvivorGame.initialProjectileSpeed, 240);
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
    game.damageBoss(1000);

    expect(game.lifePickupCount, 0);
  });

  test('new stat upgrades stack and improve their respective stats', () {
    final game = SurvivorGame(random: math.Random(9));
    final initialShotInterval = game.shotInterval;
    final initialProjectileSpeed = game.projectileSpeedMultiplier;
    final initialDamageMultiplier = game.damageMultiplier;

    _chooseUpgradeUntil(game, UpgradeType.attackSpeed, 2, (game) {
      return game.attackSpeedLevel;
    });
    expect(game.shotInterval, lessThan(initialShotInterval));

    _chooseUpgradeUntil(game, UpgradeType.projectileSpeed, 2, (game) {
      return game.projectileSpeedLevel;
    });
    expect(game.projectileSpeedMultiplier, greaterThan(initialProjectileSpeed));

    _chooseUpgradeUntil(game, UpgradeType.damage, 130, (game) {
      return (game.damageMultiplier * 100).round();
    });
    expect(
      game.damageMultiplier,
      closeTo(initialDamageMultiplier * 1.3, 0.001),
    );
  });

  test('orbit damage scales with bolt-damage upgrades', () {
    final game = SurvivorGame(random: math.Random(19));
    final initialOrbDamage = game.orbitingBladeDamage;

    expect(initialOrbDamage, 0.5);
    _chooseUpgradeUntil(game, UpgradeType.damage, 130, (game) {
      return (game.damageMultiplier * 100).round();
    });

    expect(game.damageMultiplier, closeTo(1.3, 0.001));
    expect(game.orbitingBladeDamage, closeTo(0.65, 0.001));
  });

  test('score chest requirements rise by a small amount after each choice', () {
    final game = SurvivorGame(random: math.Random(16));

    expect(game.nextUpgradeScore, SurvivorGame.upgradeScoreInterval);
    _openNextScoreChest(game);
    game.chooseUpgrade(game.upgradeOptions.first.type);

    expect(game.nextUpgradeScore, SurvivorGame.upgradeScoreInterval * 2);
    expect(
      game.upgradeScoreRequirement,
      SurvivorGame.upgradeScoreInterval +
          SurvivorGame.chestScoreRequirementIncrease,
    );

    game.awardPoints(SurvivorGame.upgradeScoreInterval - 1);
    game.update(0);
    expect(game.isChoosingUpgrade, isFalse);
    game.awardPoints(1);
    game.update(0);
    expect(game.isChoosingUpgrade, isTrue);
    game.chooseUpgrade(game.upgradeOptions.first.type);

    expect(game.nextUpgradeScore, 7750);
    expect(game.upgradeScoreRequirement, 3000);
  });

  test('sonic fan starts with three shots and gains one per upgrade', () {
    final game = SurvivorGame(random: math.Random(14));

    expect(game.sonicFanProjectileCount, 0);
    _chooseUpgradeUntil(game, UpgradeType.sonicFan, 1, (game) {
      return game.sonicFanLevel;
    });
    expect(
      game.sonicFanProjectileCount,
      SurvivorGame.sonicFanStartingProjectiles,
    );
    game.update(SurvivorGame.initialFireInterval);
    expect(game.sonicBoomProjectileCount, 3);

    _chooseUpgradeUntil(game, UpgradeType.sonicFan, 2, (game) {
      return game.sonicFanLevel;
    });
    expect(
      game.sonicFanProjectileCount,
      SurvivorGame.sonicFanStartingProjectiles + 1,
    );
  });

  test('critical chance caps at 75% while critical damage keeps stacking', () {
    final game = SurvivorGame(random: math.Random(11));

    _chooseUpgradeUntil(game, UpgradeType.criticalChance, 75, (game) {
      return (game.criticalChance * 100).round();
    });
    expect(game.criticalChance, closeTo(0.75, 0.001));

    _openNextScoreChest(game);
    expect(
      game.upgradeOptions.any(
        (option) => option.type == UpgradeType.criticalChance,
      ),
      isFalse,
    );

    _chooseUpgradeUntil(game, UpgradeType.criticalDamage, 4, (game) {
      return (game.criticalDamageBonus / SurvivorGame.criticalDamageUpgradeStep)
          .round();
    });
    expect(game.criticalDamageBonus, closeTo(0.8, 0.001));
  });

  test('critical hits create a brief impact effect', () {
    final game = SurvivorGame(random: math.Random(1));
    game.update(0);

    _chooseUpgradeUntil(game, UpgradeType.criticalChance, 75, (game) {
      return (game.criticalChance * 100).round();
    });

    for (
      var index = 0;
      index < 30 && game.criticalHitEffectCount == 0;
      index++
    ) {
      game.update(0.1);
    }

    expect(game.criticalHitEffectCount, greaterThan(0));
    game.update(SurvivorGame.criticalHitEffectDuration);
    expect(game.criticalHitEffectCount, 0);
  });

  test('bullet size reaches 500% and then leaves the chest pool', () {
    final game = SurvivorGame(random: math.Random(12));

    _chooseUpgradeUntil(game, UpgradeType.bulletSize, 14, (game) {
      return game.bulletSizeLevel;
    });
    expect(
      game.bulletSizeMultiplier,
      closeTo(SurvivorGame.maxBulletSizeMultiplier, 0.001),
    );

    _openNextScoreChest(game);
    expect(
      game.upgradeOptions.any(
        (option) => option.type == UpgradeType.bulletSize,
      ),
      isFalse,
    );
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

  test('taking damage boosts movement by 50% for half a second', () {
    final game = SurvivorGame(random: math.Random(18));
    game.setMovement(SurvivorGame.worldMovementFromScreen(Vector2(1, 0)));
    expect(game.tryDamagePlayer(1), isTrue);
    game.update(SurvivorGame.hitStopDuration);

    var previousPosition = game.playerPosition;
    game.update(0.2);
    var position = game.playerPosition;
    var screenDistance = Vector2(
      (position.x - previousPosition.x - (position.y - previousPosition.y)) *
          0.72,
      (position.x - previousPosition.x + position.y - previousPosition.y) *
          0.36,
    ).length;
    expect(
      screenDistance,
      closeTo(
        SurvivorGame.initialPlayerSpeed *
            0.2 *
            SurvivorGame.damageSpeedBoostMultiplier,
        0.001,
      ),
    );
    expect(game.damageSpeedBoostRemaining, closeTo(0.3, 0.001));

    previousPosition = position;
    game.update(0.4);
    position = game.playerPosition;
    screenDistance = Vector2(
      (position.x - previousPosition.x - (position.y - previousPosition.y)) *
          0.72,
      (position.x - previousPosition.x + position.y - previousPosition.y) *
          0.36,
    ).length;
    expect(
      screenDistance,
      closeTo(
        SurvivorGame.initialPlayerSpeed *
            (0.3 * SurvivorGame.damageSpeedBoostMultiplier + 0.1),
        0.001,
      ),
    );
    expect(game.damageSpeedBoostRemaining, 0);
  });

  test(
    'rewarded continue restores one life and grants ten seconds of safety',
    () {
      final game = SurvivorGame(random: math.Random(17));

      expect(game.tryDamagePlayer(SurvivorGame.startingLives), isTrue);
      game.update(SurvivorGame.hitStopDuration);
      game.update(0);
      expect(game.isGameOver, isTrue);
      expect(game.canContinueAfterRewardedAd, isTrue);

      expect(game.continueAfterRewardedAd(), isTrue);
      expect(game.isGameOver, isFalse);
      expect(game.lives, 1);
      expect(game.hitInvulnerabilityRemaining, 10);
      expect(game.isPlayerInvulnerable, isTrue);
      expect(game.canContinueAfterRewardedAd, isFalse);
      expect(game.continueAfterRewardedAd(), isFalse);

      game.update(5);
      expect(game.hitInvulnerabilityRemaining, closeTo(5, 0.001));
      game.restart();
      expect(game.hitInvulnerabilityRemaining, 0);
    },
  );

  test('stopwatch stacks from a slow to a complete enemy freeze', () {
    final game = SurvivorGame(random: math.Random(1));

    expect(game.canActivateActiveItem, isFalse);

    for (var level = 1; level <= 3; level++) {
      var attempts = 0;
      while (game.stopwatchLevel < level && attempts < 40) {
        _openNextScoreChest(game);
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

      _chooseUpgradeUntil(
        game,
        UpgradeType.stopwatch,
        game.stopwatchLevel + 1,
        (game) {
          return game.stopwatchLevel;
        },
      );

      expect(game.equippedActiveItem, ActiveItem.stopwatch);
      expect(game.dashBootsLevel, greaterThanOrEqualTo(2));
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

  test('bosses appear every minute and killing one opens an upgrade chest', () {
    final game = SurvivorGame(random: math.Random(4));

    game.update(SurvivorGame.bossSpawnTime - 1);
    expect(game.isBossAlive, isFalse);

    game.update(1);
    expect(game.isBossAlive, isTrue);
    expect(game.bossCount, 1);
    expect(
      game.enemyHealthMultiplier,
      closeTo(1 + SurvivorGame.enemyHealthGrowthPerMinute, 0.001),
    );
    expect(game.bossHealthFraction, 1);
    expect(
      game.bossHealth,
      closeTo(
        SurvivorGame.bossStartingHealth *
            (1 + SurvivorGame.enemyHealthGrowthPerMinute),
        0.001,
      ),
    );
    game.damageBoss(10);
    expect(game.bossHealthFraction, closeTo(0.8, 0.001));

    game.update(SurvivorGame.bossProjectileInterval);
    expect(game.bossProjectileCount, greaterThan(0));
    game.update(
      SurvivorGame.bossSpawnTime - SurvivorGame.bossProjectileInterval,
    );
    expect(game.bossCount, 2);

    game.damageBoss(1000);
    expect(game.bossCount, 1);
    expect(game.isChoosingUpgrade, isTrue);
    expect(game.upgradeOptions, hasLength(3));
    expect(game.nextUpgradeScore, SurvivorGame.upgradeScoreInterval);

    game.chooseUpgrade(game.upgradeOptions.first.type);
    game.update(SurvivorGame.bossSpawnTime);
    expect(game.bossCount, 2);
    expect(game.enemyHealthMultiplier, closeTo(1.75, 0.001));
  });

}

void _chooseUpgradeUntil(
  SurvivorGame game,
  UpgradeType target,
  int level,
  int Function(SurvivorGame) getLevel,
) {
  var attempts = 0;
  while (getLevel(game) < level && attempts < 200) {
    _openNextScoreChest(game);
    expect(game.upgradeOptions, hasLength(3));

    final targetOffered = game.upgradeOptions.any(
      (option) => option.type == target,
    );
    game.chooseUpgrade(targetOffered ? target : game.upgradeOptions.first.type);
    attempts++;
  }
  expect(getLevel(game), level);
}

void _openNextScoreChest(SurvivorGame game) {
  final requiredPoints = game.nextUpgradeScore - game.score;
  if (requiredPoints > 0) game.awardPoints(requiredPoints);
  game.update(0);
}
