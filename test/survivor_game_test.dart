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

  test('spawn frequency grows alongside enemy health and respects its cap', () {
    final game = SurvivorGame(random: math.Random(7));
    final initialInterval = game.enemySpawnInterval;

    game.update(60);
    expect(game.enemySpawnInterval, closeTo(initialInterval / 1.25, 0.0001));
    game.update(60);
    expect(game.enemySpawnInterval, closeTo(initialInterval / 1.5, 0.0001));
    game.update(1200);
    expect(game.enemySpawnInterval, SurvivorGame.minimumEnemySpawnInterval);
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
    expect(game.health, game.maxHealth);
    game.damageBoss(1000);

    expect(game.lifePickupCount, 0);
  });

  test('life drops use a two percent chance when below maximum health', () {
    for (final (roll, expectedCount) in [(0.019, 1), (0.02, 0)]) {
      final game = SurvivorGame(random: _FixedRandom(roll), soundVolume: 0);
      game.update(SurvivorGame.bossSpawnTime);
      expect(game.tryDamagePlayer(1), isTrue);

      game.damageBoss(1000);

      expect(game.lifePickupCount, expectedCount);
      expect(game.score, 100);
    }
  });

  test('health pickups restore half of maximum health', () {
    for (final (damage, expectedHealth) in [(60.0, 89.999), (20.0, 100.0)]) {
      final game = SurvivorGame(random: _FixedRandom(0), soundVolume: 0);
      game.update(SurvivorGame.bossSpawnTime);
      expect(game.tryDamagePlayer(damage), isTrue);
      game.update(SurvivorGame.hitStopDuration);
      game.damageBoss(1000);
      expect(game.lifePickupCount, 1);
      game.chooseUpgrade(game.upgradeOptions.first.type);

      game.setMovement(Vector2(-1, 0));
      game.update(15.5);
      expect(game.tryDamagePlayer(0.001), isTrue);
      game.update(SurvivorGame.hitStopDuration);
      game.update(0.3);
      expect(game.lifePickupCount, 0);
      expect(game.health, closeTo(expectedHealth, 0.001));
    }
  });

  test('boss projectiles scale damage with health at spawn', () {
    final game = SurvivorGame(random: _FixedRandom(0.5), soundVolume: 0);
    game.update(SurvivorGame.bossSpawnTime);
    game.update(3.2);
    expect(
      game.health,
      closeTo(100 - SurvivorGame.bossProjectileDamage * 1.25, 0.001),
    );
  });

  test(
    'contact damage preserves initial balance and scales for later bosses',
    () {
      final common = SurvivorGame(random: _FixedRandom(0.5), soundVolume: 0);
      common.update(0);
      common.setMovement(Vector2(-1, 0));
      common.update(5.65);
      expect(common.health, closeTo(100 - 100 / 3, 0.001));

      final brute = SurvivorGame(random: _FixedRandom(0), soundVolume: 0);
      brute.update(0);
      brute.setMovement(Vector2(1, 0));
      brute.update(7.7);
      expect(brute.health, closeTo(100 - 200 / 3, 0.001));

      final boss = SurvivorGame(random: _FixedRandom(0.5), soundVolume: 0);
      boss.update(SurvivorGame.bossSpawnTime);
      boss.setMovement(Vector2(1, 0));
      boss.update(16);
      expect(boss.health, closeTo(100 - 200 / 3 * 1.25, 0.001));
    },
  );

  test('brutes award 250 points and common enemies award 100', () {
    for (final (roll, points) in [(0.0, 250), (0.5, 100)]) {
      final game = SurvivorGame(random: _FixedRandom(roll), soundVolume: 0);
      for (var i = 0; i < 1000 && game.kills == 0 && !game.isGameOver; i++) {
        game.update(0.05);
      }

      expect(game.kills, greaterThan(0));
      expect(game.score, game.kills * points);
    }
  });

  test('new stat upgrades stack and improve their respective stats', () {
    final game = SurvivorGame(random: math.Random(9));
    final initialShotInterval = game.shotInterval;
    final initialProjectileSpeed = game.projectileSpeedMultiplier;
    final initialDamageMultiplier = game.damageMultiplier;

    _chooseUpgradeUntil(game, UpgradeType.damage, 130, (game) {
      return (game.damageMultiplier * 100).round();
    });
    expect(
      game.damageMultiplier,
      closeTo(initialDamageMultiplier * 1.3, 0.001),
    );

    _chooseUpgradeUntil(game, UpgradeType.attackSpeed, 2, (game) {
      return game.attackSpeedLevel;
    });
    expect(game.shotInterval, lessThan(initialShotInterval));

    _chooseUpgradeUntil(game, UpgradeType.projectileSpeed, 2, (game) {
      return game.projectileSpeedLevel;
    });
    expect(game.projectileSpeedMultiplier, greaterThan(initialProjectileSpeed));
  });

  test('orbit damage scales with bolt-damage upgrades', () {
    final game = SurvivorGame(random: math.Random(19));
    final initialOrbDamage = game.orbitingBladeDamage;

    expect(initialOrbDamage, 2);
    _chooseUpgradeUntil(game, UpgradeType.damage, 130, (game) {
      return (game.damageMultiplier * 100).round();
    });

    expect(game.damageMultiplier, closeTo(1.3, 0.001));
    expect(game.orbitingBladeDamage, closeTo(2.6, 0.001));
  });

  test('lifesteal upgrades increase by 1% and stop at 100%', () {
    final game = SurvivorGame(random: math.Random(20), soundVolume: 0);
    _chooseUpgradeUntil(game, UpgradeType.lifesteal, 1, (game) {
      return game.lifestealLevel;
    });
    expect(game.lifestealFraction, closeTo(0.01, 0.0001));
    for (var level = 2; level <= 100; level++) {
      _chooseUpgradeUntil(game, UpgradeType.lifesteal, level, (game) {
        return game.lifestealLevel;
      });
    }
    expect(game.lifestealFraction, 1);
    _openNextScoreChest(game);
    expect(
      game.upgradeOptions.any((option) => option.type == UpgradeType.lifesteal),
      isFalse,
    );
    game.restart();
    expect(game.lifestealFraction, 0);
  });

  test('bullet damage heals the player by the lifesteal percentage', () {
    final game = SurvivorGame(random: math.Random(19), soundVolume: 0);
    _chooseUpgradeUntil(game, UpgradeType.lifesteal, 1, (game) {
      return game.lifestealLevel;
    });
    expect(game.tryDamagePlayer(50), isTrue);
    game.update(SurvivorGame.hitStopDuration);
    game.update(SurvivorGame.bossSpawnTime - 0.01);
    game.update(0.01);
    var sawBossHit = false;
    for (var i = 0; i < 500 && !game.isGameOver && !sawBossHit; i++) {
      final beforeBoss = game.bossHealth;
      final beforeHealth = game.health;
      game.update(0.05);
      if (game.bossHealth < beforeBoss && game.bossHealth > 0) {
        expect(
          game.health - beforeHealth,
          closeTo((beforeBoss - game.bossHealth) * 0.01, 0.0001),
        );
        sawBossHit = true;
      }
    }
    expect(sawBossHit, isTrue);
  });

  test(
    'burn builds from five bullet hits and deals their damage over time',
    () {
      final burn = BurnEffect();
      for (var damage = 1; damage <= 4; damage++) {
        burn.recordBulletHit(damage.toDouble(), 1);
      }
      expect(burn.isBurning, isFalse);
      expect(burn.update(10), 0);
      expect(burn.visibleDamageFraction(10, 20), 0);

      burn.recordBulletHit(5, 1);
      expect(burn.isBurning, isTrue);
      expect(burn.visibleDamageFraction(20, 20), closeTo(0.75, 0.0001));
      expect(burn.visibleDamageFraction(5, 20), closeTo(0.25, 0.0001));
      expect(burn.update(2), closeTo(6, 0.0001));
      expect(burn.visibleDamageFraction(20, 20), closeTo(0.45, 0.0001));
      expect(burn.update(3), closeTo(9, 0.0001));
      expect(burn.isBurning, isFalse);
      expect(burn.visibleDamageFraction(20, 20), 0);
      expect(burn.update(1), 0);
    },
  );

  test('reignition adds scaled damage and refreshes the burn duration', () {
    final burn = BurnEffect();
    for (var i = 0; i < 5; i++) {
      burn.recordBulletHit(2, 1);
    }
    expect(burn.update(2), closeTo(4, 0.0001));
    for (var i = 0; i < 5; i++) {
      burn.recordBulletHit(2, 1.2);
    }

    expect(burn.visibleDamageFraction(20, 20), closeTo(0.9, 0.0001));
    expect(burn.update(2.5), closeTo(9, 0.0001));
    expect(burn.isBurning, isTrue);
    expect(burn.update(10), closeTo(9, 0.0001));
    expect(burn.isBurning, isFalse);
  });

  test('burn upgrades stack without a cap and reset on restart', () {
    final game = SurvivorGame(random: math.Random(19), soundVolume: 0);
    _chooseUpgradeUntil(game, UpgradeType.burn, 4, (game) => game.burnLevel);
    expect(game.burnDamageMultiplier, closeTo(1.6, 0.0001));
    game.restart();
    expect(game.burnLevel, 0);
    expect(game.burnDamageMultiplier, 0);
  });

  test('bullet collisions ignite enemies after acquiring burn', () {
    final game = SurvivorGame(random: math.Random(19), soundVolume: 0);
    _chooseUpgradeUntil(game, UpgradeType.burn, 1, (game) => game.burnLevel);
    game.update(SurvivorGame.bossSpawnTime - 0.01);
    game.update(0.01);
    for (
      var i = 0;
      i < 500 && game.burningEnemyCount == 0 && !game.isGameOver;
      i++
    ) {
      if (game.isChoosingUpgrade) {
        game.chooseUpgrade(game.upgradeOptions.first.type);
      }
      game.update(0.05);
    }
    expect(
      game.burningEnemyCount,
      greaterThan(0),
      reason:
          'boss health: ${game.bossHealth}, health: ${game.health}, '
          'kills: ${game.kills}, elapsed: ${game.elapsed}',
    );
    expect(game.bossHealth, greaterThan(1));
    expect(game.bossBurnDamageFraction, greaterThan(0));
    game.damageBoss(game.bossHealth.ceil() - 1);
    expect(
      game.bossBurnDamageFraction,
      closeTo(game.bossHealthFraction, 0.0001),
    );
    final score = game.score;
    game.update(BurnEffect.duration);
    expect(game.bossCount, 0);
    expect(game.score, score + SurvivorGame.pointsPerKill);
    expect(game.isChoosingUpgrade, isTrue);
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
    expect(game.health, SurvivorGame.startingHealth - 1);
    expect(game.hitStopRemaining, SurvivorGame.hitStopDuration);
    expect(game.damageFlashRemaining, SurvivorGame.damageFlashDuration);
    expect(game.isPlayerInvulnerable, isTrue);
    expect(game.tryDamagePlayer(1), isFalse);
    expect(game.health, SurvivorGame.startingHealth - 1);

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

  test('pausing freezes gameplay and active-item timers until resumed', () {
    final game = SurvivorGame(random: math.Random(1), soundVolume: 0);
    _chooseUpgradeUntil(game, UpgradeType.stopwatch, 1, (game) {
      return game.stopwatchLevel;
    });
    expect(game.activateActiveItem(), isTrue);
    game.setMovement(Vector2(1, 0));
    game.pauseGame();
    final position = game.playerPosition;
    final elapsed = game.elapsed;
    game.update(5);
    expect(game.playerPosition, position);
    expect(game.elapsed, elapsed);
    expect(game.stopwatchRemaining, SurvivorGame.stopwatchDuration);
    expect(game.stopwatchCooldownRemaining, 20);
    expect(game.tryDamagePlayer(1), isFalse);
    expect(game.activateActiveItem(), isFalse);

    game.resumeGame();
    game.update(1);
    expect(game.elapsed, elapsed + 1);
    expect(game.playerPosition.x, greaterThan(position.x));
    expect(game.stopwatchRemaining, SurvivorGame.stopwatchDuration - 1);
    expect(game.stopwatchCooldownRemaining, 19);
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
    'rewarded continue restores half health and grants ten seconds of safety',
    () {
      final game = SurvivorGame(random: math.Random(17));

      expect(game.tryDamagePlayer(SurvivorGame.startingHealth), isTrue);
      game.update(SurvivorGame.hitStopDuration);
      game.update(0);
      expect(game.isGameOver, isTrue);
      expect(game.canContinueAfterRewardedAd, isTrue);

      expect(game.continueAfterRewardedAd(), isTrue);
      expect(game.isGameOver, isFalse);
      expect(game.health, game.maxHealth / 2);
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
        expect(game.stopwatchCooldownRemaining, 20);
      }
      expect(game.enemyTimeScale, closeTo([1, 0.5, 0.25, 0][level], 0.001));
    }

    expect(game.activateActiveItem(), isFalse);
    expect(game.stopwatchLevel, 3);
  });

  test('stopwatch can be activated again after 20 seconds', () {
    final game = SurvivorGame(random: math.Random(1), soundVolume: 0);
    _chooseUpgradeUntil(game, UpgradeType.stopwatch, 1, (game) {
      return game.stopwatchLevel;
    });
    expect(game.activateActiveItem(), isTrue);
    game.update(19.9);
    expect(game.canActivateStopwatch, isFalse);
    game.update(0.11);
    expect(game.canActivateStopwatch, isTrue);
    expect(game.activateActiveItem(), isTrue);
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

  test('dash travels the same screen distance in every movement direction', () {
    for (final direction in [
      Vector2(1, 0),
      Vector2(-1, 0),
      Vector2(0, 1),
      Vector2(0, -1),
      Vector2(1, 1)..normalize(),
      Vector2(1, -1)..normalize(),
      Vector2(-1, 1)..normalize(),
      Vector2(-1, -1)..normalize(),
    ]) {
      final game = SurvivorGame(random: math.Random(2), soundVolume: 0);
      _chooseUpgradeUntil(game, UpgradeType.dashBoots, 1, (game) {
        return game.dashBootsLevel;
      });
      game.setMovement(SurvivorGame.worldMovementFromScreen(direction));
      game.setMovement(Vector2.zero());
      final start = game.playerPosition;
      expect(game.activateActiveItem(), isTrue);
      game.update(SurvivorGame.dashDuration);
      final displacement = game.playerPosition - start;
      final screenDisplacement = Vector2(
        (displacement.x - displacement.y) * 0.72,
        (displacement.x + displacement.y) * 0.36,
      );
      expect(screenDisplacement.x, closeTo(direction.x * 150, 0.001));
      expect(screenDisplacement.y, closeTo(direction.y * 150, 0.001));
    }
  });

  test('vitality increases maximum health by 25% and restores that amount', () {
    final game = SurvivorGame(random: math.Random(3));

    expect(game.tryDamagePlayer(20), isTrue);
    game.update(SurvivorGame.hitStopDuration);

    _chooseUpgradeUntil(game, UpgradeType.maxHealth, 1, (game) {
      return game.maxHealth > SurvivorGame.startingHealth ? 1 : 0;
    });

    expect(game.maxHealth, 125);
    expect(game.health, 105);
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

class _FixedRandom implements math.Random {
  _FixedRandom(this.value);

  final double value;

  @override
  bool nextBool() => value >= 0.5;

  @override
  double nextDouble() => value;

  @override
  int nextInt(int max) => (value * max).floor();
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
