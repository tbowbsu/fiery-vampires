import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import 'game_audio.dart';

enum UpgradeType {
  criticalChance,
  damage,
  moveSpeed,
  attackSpeed,
  projectileSpeed,
  pickupRange,
  orbitingBlades,
  stopwatch,
  dashBoots,
  maxLives,
}

enum ActiveItem { stopwatch, dashBoots }

class UpgradeOption {
  const UpgradeOption({
    required this.type,
    required this.title,
    required this.description,
  });

  final UpgradeType type;
  final String title;
  final String description;
}

class SurvivorGame extends FlameGame {
  SurvivorGame({this.onGameOver, math.Random? random})
    : _random = random ?? math.Random();

  static const int pointsPerKill = 100;
  static const int upgradeScoreInterval = 2500;
  static const int startingLives = 3;
  static const double lifeDropChance = 0.01;
  static const double contactDamageCooldown = 1;
  static const double hitStopDuration = 0.12;
  static const double hitInvulnerabilityDuration = 0.5;
  static const double damageFlashDuration = 0.22;
  static const double bossSpawnTime = 60;
  static const int bossStartingHealth = 40;
  static const int enemyStartingHealth = 2;
  static const int bruteStartingHealth = 10;
  static const double bruteSpawnChance = 0.18;
  static const double bossProjectileInterval = 2;
  static const double bossProjectileSpeed = 95;
  static const int bossProjectileDamage = 1;
  static const double arenaHalfExtent = 1080;
  static const double initialEnemySpawnInterval = 1.65;
  static const double minimumEnemySpawnInterval = 0.3;
  static const double initialFireInterval = 0.75;
  static const double minimumFireInterval = 0.25;
  static const double initialProjectileSpeed = 480;
  static const double initialLifePickupRange = 28;
  static const double initialPlayerSpeed = 64;
  static const double enemyBaseSpeed = 52;
  static const double enemySpeedVariation = 8;
  static const double bruteBaseSpeed = 36;
  static const double bruteSpeedVariation = 8;
  static const double bossSpeed = 25;
  static const double _isometricXScale = 0.72;
  static const double _isometricYScale = 0.36;
  static const double orbitRadius = 82;
  static const double orbitOrbRadius = 15;
  static const double stopwatchDuration = 8;
  static const double stopwatchCooldown = 30;
  static const double dashDuration = 0.3;
  static const double dashInvulnerabilityDuration = 0.3;
  static const double dashStartingDistance = 150;
  static const double dashStartingCooldown = 8;

  final ValueChanged<int>? onGameOver;
  final math.Random _random;
  final List<_Enemy> _enemies = [];
  final List<GameBullet> _bullets = [];
  final List<_EnemyProjectile> _enemyProjectiles = [];
  final List<_LifePickup> _lifePickups = [];
  List<UpgradeOption> _upgradeOptions = [];
  Vector2 _movement = Vector2.zero();
  Vector2 _playerPosition = Vector2.zero();
  double _orbitAngle = 0;
  double _spawnTimer = 0;
  double _shotTimer = 0;
  double _contactTimer = 0;
  double _hitStopRemaining = 0;
  double _damageFlashRemaining = 0;
  double _hitInvulnerabilityRemaining = 0;
  double _elapsed = 0;
  double _criticalChance = 0;
  double _moveSpeedMultiplier = 1;
  double _shotInterval = initialFireInterval;
  double _projectileSpeedMultiplier = 1;
  double _lifePickupRangeMultiplier = 1;
  double _stopwatchRemaining = 0;
  double _stopwatchCooldownRemaining = 0;
  double _dashRemaining = 0;
  double _dashInvulnerabilityRemaining = 0;
  double _dashCooldownRemaining = 0;
  int _kills = 0;
  int _score = 0;
  int _lives = startingLives;
  int _maxLives = startingLives;
  int _nextUpgradeScore = upgradeScoreInterval;
  int _damage = 1;
  int _orbitingBlades = 0;
  int _stopwatchLevel = 0;
  int _dashBootsLevel = 0;
  int _attackSpeedLevel = 0;
  int _projectileSpeedLevel = 0;
  int _pickupRangeLevel = 0;
  bool _bossSpawned = false;
  bool _bossDefeated = false;
  Vector2 _lastMovement = Vector2(1, 0);
  Vector2 _dashDirection = Vector2(1, 0);
  ActiveItem? _equippedActiveItem;
  bool _dashInvulnerableThisFrame = false;
  bool _gameOver = false;

  double get elapsed => _elapsed;
  double get enemySpawnInterval => math.max(
    minimumEnemySpawnInterval,
    initialEnemySpawnInterval / (1 + _elapsed / 60),
  );
  int get lives => _lives;
  int get maxLives => _maxLives;
  Vector2 get playerPosition => Vector2(_playerPosition.x, _playerPosition.y);
  int get bruteCount => _enemies.where((enemy) => enemy.isBrute).length;
  int get lifePickupCount => _lifePickups.length;
  bool get isBossAlive => _bossSpawned && !_bossDefeated;
  int get bossProjectileCount => _enemyProjectiles.length;
  double get bossHealthFraction {
    final boss = _enemies.where((enemy) => enemy.isBoss).firstOrNull;
    return boss == null ? 0 : boss.health / boss.maxHealth;
  }

  int get kills => _kills;
  int get score => _score;
  int get damage => _damage;
  double get criticalChance => _criticalChance;
  double get moveSpeedMultiplier => _moveSpeedMultiplier;
  double get shotInterval => _shotInterval;
  int get attackSpeedLevel => _attackSpeedLevel;
  double get projectileSpeedMultiplier => _projectileSpeedMultiplier;
  int get projectileSpeedLevel => _projectileSpeedLevel;
  double get lifePickupRange =>
      initialLifePickupRange * _lifePickupRangeMultiplier;
  int get pickupRangeLevel => _pickupRangeLevel;
  int get orbitingBlades => _orbitingBlades;
  int get stopwatchLevel => _stopwatchLevel;
  double get stopwatchRemaining => _stopwatchRemaining;
  double get stopwatchCooldownRemaining => _stopwatchCooldownRemaining;
  bool get isStopwatchActive => _stopwatchRemaining > 0;
  int get dashBootsLevel => _dashBootsLevel;
  double get dashRemaining => _dashRemaining;
  double get dashCooldownRemaining => _dashCooldownRemaining;
  double get dashRollDistance => _dashBootsLevel == 0
      ? 0
      : dashStartingDistance * math.pow(1.2, _dashBootsLevel - 1);
  double get dashCooldownDuration =>
      math.max(3, dashStartingCooldown - (_dashBootsLevel - 1));
  bool get isDashActive => _dashRemaining > 0;
  bool get isPlayerInvulnerable =>
      _hitInvulnerabilityRemaining > 0 ||
      _dashInvulnerabilityRemaining > 0 ||
      _dashInvulnerableThisFrame;
  double get hitStopRemaining => _hitStopRemaining;
  double get damageFlashRemaining => _damageFlashRemaining;
  ActiveItem? get equippedActiveItem => _equippedActiveItem;
  bool get canActivateStopwatch =>
      _equippedActiveItem == ActiveItem.stopwatch &&
      _stopwatchLevel > 0 &&
      !isStopwatchActive &&
      _stopwatchCooldownRemaining <= 0 &&
      !_gameOver &&
      !isChoosingUpgrade;
  bool get canActivateDashBoots =>
      _equippedActiveItem == ActiveItem.dashBoots &&
      _dashBootsLevel > 0 &&
      !isDashActive &&
      _dashCooldownRemaining <= 0 &&
      !_gameOver &&
      !isChoosingUpgrade;
  bool get canActivateActiveItem =>
      canActivateStopwatch || canActivateDashBoots;
  double get enemyTimeScale {
    if (!isStopwatchActive) return 1;
    if (_stopwatchLevel == 1) return 0.5;
    if (_stopwatchLevel == 2) return 0.25;
    return 0;
  }

  bool get isChoosingUpgrade => _upgradeOptions.isNotEmpty;
  List<UpgradeOption> get upgradeOptions =>
      List<UpgradeOption>.unmodifiable(_upgradeOptions);
  bool get isGameOver => _gameOver;

  void setMovement(Vector2 movement) {
    _movement = movement;
    if (movement.length2 > 0) {
      _lastMovement = Vector2(movement.x, movement.y)..normalize();
    }
  }

  static Vector2 worldMovementFromScreen(Vector2 direction) {
    return worldOffsetFromScreen(direction);
  }

  static Vector2 worldOffsetFromScreen(Vector2 offset) {
    return Vector2(
      (offset.x / _isometricXScale + offset.y / _isometricYScale) / 2,
      (offset.y / _isometricYScale - offset.x / _isometricXScale) / 2,
    );
  }

  void awardPoints(int points) {
    if (points < 0) {
      throw ArgumentError.value(points, 'points', 'Must not be negative.');
    }
    _score += points;
  }

  bool tryDamagePlayer(int damage) {
    if (damage <= 0) {
      throw ArgumentError.value(damage, 'damage', 'Must be greater than zero.');
    }
    if (_gameOver || isPlayerInvulnerable) return false;

    _lives = math.max(0, _lives - damage);
    _hitStopRemaining = hitStopDuration;
    _damageFlashRemaining = damageFlashDuration;
    _hitInvulnerabilityRemaining = hitInvulnerabilityDuration;
    GameAudio.play(GameSound.hit, volume: 0.7);
    return true;
  }

  void damageBoss(int damage) {
    if (damage <= 0) {
      throw ArgumentError.value(damage, 'damage', 'Must be greater than zero.');
    }
    final boss = _enemies.where((enemy) => enemy.isBoss).firstOrNull;
    if (boss == null) return;

    boss.health -= damage;
    _awardDefeatedEnemies();
  }

  bool activateActiveItem() {
    if (canActivateStopwatch) {
      _stopwatchRemaining = stopwatchDuration;
      _stopwatchCooldownRemaining = stopwatchCooldown;
      return true;
    }
    if (canActivateDashBoots) {
      _dashDirection = Vector2(_lastMovement.x, _lastMovement.y);
      _dashRemaining = dashDuration;
      _dashInvulnerabilityRemaining = dashInvulnerabilityDuration;
      _dashCooldownRemaining = dashCooldownDuration;
      GameAudio.play(GameSound.dash, volume: 0.65);
      return true;
    }
    return false;
  }

  @override
  void update(double dt) {
    super.update(dt);
    _damageFlashRemaining = math.max(0, _damageFlashRemaining - dt);
    if (_gameOver || isChoosingUpgrade) return;
    if (_hitStopRemaining > 0) {
      _hitStopRemaining = math.max(0, _hitStopRemaining - dt);
      return;
    }

    final worldTimeScale = enemyTimeScale;
    _hitInvulnerabilityRemaining = math.max(
      0,
      _hitInvulnerabilityRemaining - dt,
    );
    _stopwatchRemaining = math.max(0, _stopwatchRemaining - dt);
    _stopwatchCooldownRemaining = math.max(0, _stopwatchCooldownRemaining - dt);
    _dashInvulnerableThisFrame = _dashInvulnerabilityRemaining > 0;
    _dashInvulnerabilityRemaining = math.max(
      0,
      _dashInvulnerabilityRemaining - dt,
    );
    final dashDt = math.min(dt, _dashRemaining);
    _dashRemaining = math.max(0, _dashRemaining - dt);
    _dashCooldownRemaining = math.max(0, _dashCooldownRemaining - dt);
    _elapsed += dt;
    if (dashDt > 0) {
      _playerPosition.add(
        _dashDirection * (dashRollDistance / dashDuration * dashDt),
      );
    }
    if (_movement.length2 > 0) {
      final walkingDt = dt - dashDt;
      if (walkingDt > 0) {
        _playerPosition.add(
          _movement * (initialPlayerSpeed * _moveSpeedMultiplier * walkingDt),
        );
      }
    }
    _playerPosition = _clampToArena(_playerPosition);
    _updateLifePickups(dt);

    if (!_bossSpawned && _elapsed >= bossSpawnTime) {
      _spawnBoss();
    }

    _spawnTimer -= dt * worldTimeScale;
    if (_spawnTimer <= 0 && _enemies.length < 48) {
      _spawnEnemy();
      _spawnTimer = enemySpawnInterval;
    }

    _shotTimer -= dt;
    if (_shotTimer <= 0) {
      _fireAtNearestEnemy();
      _shotTimer = _shotInterval;
    }

    _updateBullets(dt);
    _updateEnemyProjectiles(dt, worldTimeScale);
    _updateOrbitingBlades(dt);
    if (isChoosingUpgrade) return;
    if (_score >= _nextUpgradeScore) {
      while (_score >= _nextUpgradeScore) {
        _nextUpgradeScore += upgradeScoreInterval;
      }
      _upgradeOptions = _createUpgradeOptions();
      return;
    }

    _updateEnemies(dt, worldTimeScale);

    if (_lives <= 0) {
      _lives = 0;
      _gameOver = true;
      _movement = Vector2.zero();
      onGameOver?.call(_score);
    }
  }

  void _spawnEnemy() {
    final angle = _random.nextDouble() * math.pi * 2;
    final distance = 520 + _random.nextDouble() * 260;
    final isBrute = _random.nextDouble() < bruteSpawnChance;
    final position =
        _playerPosition +
        Vector2(math.cos(angle) * distance, math.sin(angle) * distance);
    _enemies.add(
      _Enemy(
        position: _clampToArena(position, margin: 24),
        speed: isBrute
            ? bruteBaseSpeed + _random.nextDouble() * bruteSpeedVariation
            : enemyBaseSpeed + _random.nextDouble() * enemySpeedVariation,
        health: isBrute ? bruteStartingHealth : enemyStartingHealth,
        isBrute: isBrute,
        contactDamage: isBrute ? 2 : 1,
      ),
    );
  }

  void _spawnBoss() {
    _bossSpawned = true;
    GameAudio.play(GameSound.bossSpawn, volume: 0.8);
    final angle = _random.nextDouble() * math.pi * 2;
    const distance = 320.0;
    final position =
        _playerPosition +
        Vector2(math.cos(angle) * distance, math.sin(angle) * distance);
    _enemies.add(
      _Enemy(
        position: _clampToArena(position, margin: 32),
        speed: bossSpeed,
        health: bossStartingHealth,
        isBoss: true,
        contactDamage: 2,
        projectileTimer: bossProjectileInterval,
      ),
    );
  }

  void _fireAtNearestEnemy() {
    _Enemy? nearest;
    var closestDistance = 540.0;
    for (final enemy in _enemies) {
      final distance = (enemy.position - _playerPosition).length;
      if (distance < closestDistance) {
        closestDistance = distance;
        nearest = enemy;
      }
    }
    if (nearest == null) return;

    final direction = nearest.position - _playerPosition;
    direction.normalize();
    final guaranteedCriticals = _criticalChance.floor();
    final extraCritical =
        _random.nextDouble() < _criticalChance - guaranteedCriticals ? 1 : 0;
    final criticalCount = guaranteedCriticals + extraCritical;
    final isCritical = criticalCount > 0;
    _bullets.add(
      GameBullet(
        position: _playerPosition + direction * 18,
        velocity:
            direction * initialProjectileSpeed * _projectileSpeedMultiplier,
        damage: _damage * (criticalCount + 1),
        isCritical: isCritical,
        piercing: true,
      ),
    );
    GameAudio.play(GameSound.shot, volume: 0.2);
  }

  void _updateBullets(double dt) {
    for (final bullet in _bullets) {
      bullet.position.add(bullet.velocity * dt);
      bullet.life -= dt;
      for (final enemy in _enemies) {
        if ((enemy.position - bullet.position).length2 < 21 * 21) {
          if (!bullet.registerHit(enemy)) continue;
          enemy.health -= bullet.damage;
        }
      }
    }
    _bullets.removeWhere((bullet) => bullet.life <= 0);

    _awardDefeatedEnemies();
  }

  void _updateEnemyProjectiles(double dt, double timeScale) {
    if (timeScale == 0) return;
    for (final projectile in _enemyProjectiles) {
      projectile.position.add(projectile.velocity * (dt * timeScale));
      projectile.remainingLifetime -= dt * timeScale;
      if ((projectile.position - _playerPosition).length2 <= 20 * 20) {
        tryDamagePlayer(projectile.damage);
        projectile.remainingLifetime = 0;
      }
    }
    _enemyProjectiles.removeWhere(
      (projectile) => projectile.remainingLifetime <= 0,
    );
  }

  void _updateOrbitingBlades(double dt) {
    if (_orbitingBlades == 0) return;
    _orbitAngle = (_orbitAngle + dt * 2.8) % (math.pi * 2);

    for (final enemy in _enemies) {
      enemy.orbitHitCooldown = math.max(0, enemy.orbitHitCooldown - dt);
      if (enemy.orbitHitCooldown > 0) continue;

      for (var index = 0; index < _orbitingBlades; index++) {
        final angle = _orbitAngle + math.pi * 2 * index / _orbitingBlades;
        final bladeOffset = worldOffsetFromScreen(
          Vector2(math.cos(angle) * orbitRadius, math.sin(angle) * orbitRadius),
        );
        final bladePosition = _playerPosition + bladeOffset;
        const hitRadius = orbitOrbRadius + 4;
        if ((enemy.position - bladePosition).length2 <= hitRadius * hitRadius) {
          enemy.health -= 1;
          enemy.orbitHitCooldown = 0.65;
          break;
        }
      }
    }

    _awardDefeatedEnemies();
  }

  void _awardDefeatedEnemies() {
    final defeated = _enemies.where((enemy) => enemy.health <= 0).toList();
    _kills += defeated.length;
    awardPoints(defeated.length * pointsPerKill);
    for (final enemy in defeated) {
      if (enemy.isBoss) {
        _bossDefeated = true;
        _upgradeOptions = _createUpgradeOptions();
        while (_score >= _nextUpgradeScore) {
          _nextUpgradeScore += upgradeScoreInterval;
        }
      }
      if (_lives < _maxLives && _random.nextDouble() < lifeDropChance) {
        _lifePickups.add(
          _LifePickup(position: Vector2(enemy.position.x, enemy.position.y)),
        );
      }
    }
    _enemies.removeWhere((enemy) => enemy.health <= 0);
  }

  void _updateLifePickups(double dt) {
    for (final pickup in _lifePickups) {
      pickup.remainingLifetime -= dt;
      if (_lives < _maxLives &&
          (pickup.position - _playerPosition).length2 <=
              lifePickupRange * lifePickupRange) {
        _lives += 1;
        pickup.remainingLifetime = 0;
        GameAudio.play(GameSound.lifePickup, volume: 0.7);
      }
    }
    _lifePickups.removeWhere((pickup) => pickup.remainingLifetime <= 0);
  }

  List<UpgradeOption> _createUpgradeOptions() {
    final currentProjectileSpeed =
        initialProjectileSpeed * _projectileSpeedMultiplier;
    final currentPickupRange = lifePickupRange;
    final options = <UpgradeOption>[
      UpgradeOption(
        type: UpgradeType.criticalChance,
        title: 'DEADLY PRECISION',
        description:
            'Your chance to land a crushing blow rises from '
            '${(_criticalChance * 100).round()}% to '
            '${((_criticalChance + 0.1) * 100).round()}%. Beyond certainty, '
            'critical blows grow even deadlier.',
      ),
      UpgradeOption(
        type: UpgradeType.damage,
        title: 'BLOOD FOR POWER',
        description:
            'Feed the bloodfire: each bolt strikes harder, dealing '
            '${_damage + 1} instead of $_damage.',
      ),
      UpgradeOption(
        type: UpgradeType.moveSpeed,
        title: 'NIGHT WIND',
        description:
            'Let the night carry you faster: movement speed rises from '
            '+${((_moveSpeedMultiplier - 1) * 100).round()}% to '
            '+${((_moveSpeedMultiplier + 0.1 - 1) * 100).round()}%.',
      ),
      UpgradeOption(
        type: UpgradeType.projectileSpeed,
        title: 'WIND-BORN BOLTS',
        description:
            'Whisper a wind-charm to your bolts: they fly 15% faster, from '
            '${currentProjectileSpeed.round()} to '
            '${(currentProjectileSpeed * 1.15).round()} units per second.',
      ),
      UpgradeOption(
        type: UpgradeType.pickupRange,
        title: 'GRASPING SHADOW',
        description:
            'Life drops are drawn to you from farther away '
            '(${currentPickupRange.round()} to '
            '${(currentPickupRange * 1.2).round()} units).',
      ),
      UpgradeOption(
        type: UpgradeType.orbitingBlades,
        title: _orbitingBlades == 0 ? 'VESPER ORBIT' : 'WIDER ORBIT',
        description: _orbitingBlades == 0
            ? 'A witchlight circles you, scorching any foe it touches.'
            : 'Another witchlight joins your orbit '
                  '($_orbitingBlades to ${_orbitingBlades + 1}).',
      ),
      UpgradeOption(
        type: UpgradeType.maxLives,
        title: 'EXTRA LIFE',
        description:
            'The woods surrender another heartbeat: +1 heart, restored now '
            '($_lives/$_maxLives to ${_lives + 1}/${_maxLives + 1}).',
      ),
    ];
    if (_shotInterval > minimumFireInterval) {
      final nextShotInterval = math
          .max(minimumFireInterval, _shotInterval / 1.1)
          .toDouble();
      options.add(
        UpgradeOption(
          type: UpgradeType.attackSpeed,
          title: 'QUICKENED BLOOD',
          description:
              'The blood quickens your aim: another bolt leaves every '
              '${nextShotInterval.toStringAsFixed(2)} seconds instead of '
              '${_shotInterval.toStringAsFixed(2)}.',
        ),
      );
    }
    if (_stopwatchLevel < 3) {
      options.add(
        UpgradeOption(
          type: UpgradeType.stopwatch,
          title: 'STOPWATCH',
          description: switch (_stopwatchLevel) {
            0 =>
              'Steal eight seconds from the hourglass: foes crawl at half '
                  'speed. Activate with E; returns after 30 seconds.',
            1 =>
              'Turn the hourglass again: foes crawl at a quarter speed for '
                  '8 seconds.',
            _ => 'Make the hourglass stand still: freeze foes for 8 seconds.',
          },
        ),
      );
    }
    final currentDashDistance = _dashBootsLevel == 0
        ? dashStartingDistance
        : dashRollDistance;
    final currentDashCooldown = _dashBootsLevel == 0
        ? dashStartingCooldown
        : dashCooldownDuration;
    options.add(
      UpgradeOption(
        type: UpgradeType.dashBoots,
        title: _dashBootsLevel == 0 ? 'DASH BOOTS' : 'DASH BOOTS · UPGRADE',
        description: _dashBootsLevel == 0
            ? 'Slip past the reaper: roll ${dashStartingDistance.round()} '
                  'units, untouched for ${dashInvulnerabilityDuration}s. '
                  'Activate with E; returns after ${dashStartingCooldown}s.'
            : 'Roll 20% farther—from ${currentDashDistance.round()} to '
                  '${(currentDashDistance * 1.2).round()} units—and the boots '
                  'are ready again in '
                  '${math.max(3, currentDashCooldown - 1).round()} seconds '
                  'instead of ${currentDashCooldown.round()}.',
      ),
    );
    options.shuffle(_random);
    return options.take(3).toList(growable: false);
  }

  void chooseUpgrade(UpgradeType type) {
    if (!_upgradeOptions.any((option) => option.type == type)) {
      throw StateError('That upgrade is not currently offered.');
    }

    switch (type) {
      case UpgradeType.criticalChance:
        _criticalChance += 0.1;
      case UpgradeType.damage:
        _damage += 1;
      case UpgradeType.moveSpeed:
        _moveSpeedMultiplier += 0.1;
      case UpgradeType.attackSpeed:
        _attackSpeedLevel += 1;
        _shotInterval = math
            .max(minimumFireInterval, _shotInterval / 1.1)
            .toDouble();
      case UpgradeType.projectileSpeed:
        _projectileSpeedLevel += 1;
        _projectileSpeedMultiplier *= 1.15;
      case UpgradeType.pickupRange:
        _pickupRangeLevel += 1;
        _lifePickupRangeMultiplier *= 1.2;
      case UpgradeType.orbitingBlades:
        _orbitingBlades += 1;
      case UpgradeType.stopwatch:
        _stopwatchLevel += 1;
        _equippedActiveItem = ActiveItem.stopwatch;
      case UpgradeType.dashBoots:
        _dashBootsLevel += 1;
        _equippedActiveItem = ActiveItem.dashBoots;
      case UpgradeType.maxLives:
        _maxLives += 1;
        _lives += 1;
    }
    _upgradeOptions = [];
  }

  void _updateEnemies(double dt, double timeScale) {
    final enemyDt = dt * timeScale;
    _contactTimer = math.max(0, _contactTimer - enemyDt);
    if (enemyDt == 0) return;

    for (final enemy in _enemies) {
      if (enemy.isBoss) {
        enemy.projectileTimer -= enemyDt;
        if (enemy.projectileTimer <= 0) {
          final direction = _playerPosition - enemy.position;
          if (direction.length2 > 0) {
            direction.normalize();
            _enemyProjectiles.add(
              _EnemyProjectile(
                position: Vector2(enemy.position.x, enemy.position.y),
                velocity: direction * bossProjectileSpeed,
                damage: bossProjectileDamage,
              ),
            );
            GameAudio.play(GameSound.bossProjectile, volume: 0.4);
          }
          enemy.projectileTimer = bossProjectileInterval;
        }
      }

      final toPlayer = _playerPosition - enemy.position;
      final distance = toPlayer.length;
      if (distance >
          (enemy.isBoss
              ? 40
              : enemy.isBrute
              ? 30
              : 23)) {
        final screenDirection = Vector2(
          (toPlayer.x - toPlayer.y) * _isometricXScale,
          (toPlayer.x + toPlayer.y) * _isometricYScale,
        )..normalize();
        final worldDirection = worldMovementFromScreen(screenDirection);
        enemy.position.add(worldDirection * (enemy.speed * enemyDt));
        final boundedPosition = _clampToArena(
          enemy.position,
          margin: enemy.isBoss || enemy.isBrute ? 32 : 24,
        );
        enemy.position
          ..x = boundedPosition.x
          ..y = boundedPosition.y;
      } else if (_contactTimer <= 0 && !isPlayerInvulnerable) {
        tryDamagePlayer(enemy.contactDamage);
        _contactTimer = contactDamageCooldown;
      }
    }
  }

  Vector2 _clampToArena(Vector2 position, {double margin = 0}) {
    final extent = arenaHalfExtent - margin;
    return Vector2(
      position.x.clamp(-extent, extent).toDouble(),
      position.y.clamp(-extent, extent).toDouble(),
    );
  }

  void restart() {
    _enemies.clear();
    _bullets.clear();
    _enemyProjectiles.clear();
    _lifePickups.clear();
    _playerPosition = Vector2.zero();
    _movement = Vector2.zero();
    _spawnTimer = 0;
    _shotTimer = 0;
    _contactTimer = 0;
    _hitStopRemaining = 0;
    _damageFlashRemaining = 0;
    _hitInvulnerabilityRemaining = 0;
    _elapsed = 0;
    _lives = startingLives;
    _maxLives = startingLives;
    _criticalChance = 0;
    _moveSpeedMultiplier = 1;
    _shotInterval = initialFireInterval;
    _projectileSpeedMultiplier = 1;
    _lifePickupRangeMultiplier = 1;
    _stopwatchRemaining = 0;
    _stopwatchCooldownRemaining = 0;
    _dashRemaining = 0;
    _dashInvulnerabilityRemaining = 0;
    _dashCooldownRemaining = 0;
    _kills = 0;
    _score = 0;
    _nextUpgradeScore = upgradeScoreInterval;
    _damage = 1;
    _orbitingBlades = 0;
    _stopwatchLevel = 0;
    _dashBootsLevel = 0;
    _attackSpeedLevel = 0;
    _projectileSpeedLevel = 0;
    _pickupRangeLevel = 0;
    _bossSpawned = false;
    _bossDefeated = false;
    _lastMovement = Vector2(1, 0);
    _dashDirection = Vector2(1, 0);
    _equippedActiveItem = null;
    _dashInvulnerableThisFrame = false;
    _orbitAngle = 0;
    _upgradeOptions = [];
    _gameOver = false;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final width = size.x;
    final height = size.y;
    if (width <= 0 || height <= 0) return;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFF18231F),
    );

    final center = Offset(width / 2, height * 0.49);
    _drawGround(canvas, center);
    _drawOrbitTrack(canvas, center);

    for (final pickup in _lifePickups) {
      _drawLifePickup(canvas, _screenPosition(pickup.position, center));
    }

    for (final bullet in _bullets) {
      final point = _screenPosition(bullet.position, center);
      canvas.drawCircle(
        point,
        bullet.isCritical ? 6 : 4.5,
        Paint()
          ..color = bullet.isCritical
              ? const Color(0xFFFF775C)
              : const Color(0xFFFFD886)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(
        point,
        bullet.isCritical ? 3 : 2.4,
        Paint()..color = const Color(0xFFFFEDB0),
      );
    }

    for (final projectile in _enemyProjectiles) {
      final point = _screenPosition(projectile.position, center);
      canvas.drawCircle(
        point,
        9,
        Paint()
          ..color = const Color(0x99E75E66)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(point, 5, Paint()..color = const Color(0xFFFF827A));
    }

    final actors =
        <_Actor>[
          for (final enemy in _enemies) _Actor(enemy.position, enemy: enemy),
          _Actor(_playerPosition, isPlayer: true),
        ]..sort(
          (a, b) => (a.position.x + a.position.y).compareTo(
            b.position.x + b.position.y,
          ),
        );

    for (final actor in actors) {
      final point = _screenPosition(actor.position, center);
      if (actor.isPlayer) {
        _drawPlayer(canvas, point);
      } else {
        _drawEnemy(canvas, point, actor.enemy!);
      }
    }
    _drawOrbitingBlades(canvas, center);
    if (_damageFlashRemaining > 0) {
      final opacity = 0.28 * (_damageFlashRemaining / damageFlashDuration);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, width, height),
        Paint()..color = Color.fromRGBO(190, 24, 32, opacity),
      );
    }
  }

  void _drawOrbitTrack(Canvas canvas, Offset center) {
    if (_orbitingBlades == 0) return;
    canvas.drawCircle(
      center,
      orbitRadius,
      Paint()
        ..color = const Color(0x557A584A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _drawOrbitingBlades(Canvas canvas, Offset center) {
    for (var index = 0; index < _orbitingBlades; index++) {
      final angle = _orbitAngle + math.pi * 2 * index / _orbitingBlades;
      final bladeOffset = worldOffsetFromScreen(
        Vector2(math.cos(angle) * orbitRadius, math.sin(angle) * orbitRadius),
      );
      final worldPosition = _playerPosition + bladeOffset;
      final point = _screenPosition(worldPosition, center);
      canvas.drawCircle(
        point,
        orbitOrbRadius + 3,
        Paint()
          ..color = const Color(0xCCB84D56)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      canvas.drawCircle(
        point,
        orbitOrbRadius,
        Paint()..color = const Color(0xFFFFB278),
      );
      canvas.drawCircle(point, 4, Paint()..color = const Color(0xFFFFE6B5));
    }
  }

  void _drawLifePickup(Canvas canvas, Offset point) {
    canvas.drawCircle(
      point,
      13,
      Paint()
        ..color = const Color(0x99E66A67)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
    );
    final heart = Path()
      ..moveTo(point.dx, point.dy + 8)
      ..cubicTo(
        point.dx - 3,
        point.dy + 4,
        point.dx - 10,
        point.dy,
        point.dx - 8,
        point.dy - 5,
      )
      ..cubicTo(
        point.dx - 6,
        point.dy - 11,
        point.dx - 1,
        point.dy - 9,
        point.dx,
        point.dy - 5,
      )
      ..cubicTo(
        point.dx + 1,
        point.dy - 9,
        point.dx + 6,
        point.dy - 11,
        point.dx + 8,
        point.dy - 5,
      )
      ..cubicTo(
        point.dx + 10,
        point.dy,
        point.dx + 3,
        point.dy + 4,
        point.dx,
        point.dy + 8,
      )
      ..close();
    canvas.drawPath(heart, Paint()..color = const Color(0xFFFF7772));
  }

  void _drawGround(Canvas canvas, Offset center) {
    const tileSize = 108.0;
    const halfWidth = tileSize * _isometricXScale;
    const halfHeight = tileSize * _isometricYScale;
    final tilePaint = Paint();
    final outline = Paint()
      ..color = const Color(0x1C9AAA82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (var x = -10; x < 10; x++) {
      for (var y = -10; y < 10; y++) {
        final worldCenter = Vector2((x + 0.5) * tileSize, (y + 0.5) * tileSize);
        final point = _screenPosition(worldCenter, center);
        final diamond = Path()
          ..moveTo(point.dx, point.dy - halfHeight)
          ..lineTo(point.dx + halfWidth, point.dy)
          ..lineTo(point.dx, point.dy + halfHeight)
          ..lineTo(point.dx - halfWidth, point.dy)
          ..close();
        tilePaint.color = (x + y).isEven
            ? const Color(0xFF1E2B24)
            : const Color(0xFF202D26);
        canvas.drawPath(diamond, tilePaint);
        canvas.drawPath(diamond, outline);
        if ((x * 7 + y * 13) % 31 == 0) {
          canvas.drawCircle(
            point.translate(0, 4),
            2.1,
            Paint()..color = const Color(0x557A8156),
          );
        }
      }
    }

    final edge = arenaHalfExtent;
    final corners = [
      Vector2(-edge, -edge),
      Vector2(edge, -edge),
      Vector2(edge, edge),
      Vector2(-edge, edge),
    ];
    final firstCorner = _screenPosition(corners.first, center);
    final boundary = Path()..moveTo(firstCorner.dx, firstCorner.dy);
    for (final corner in corners.skip(1)) {
      final point = _screenPosition(corner, center);
      boundary.lineTo(point.dx, point.dy);
    }
    boundary.close();
    canvas.drawPath(
      boundary,
      Paint()
        ..color = const Color(0x997D8E70)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3,
    );
  }

  Offset _screenPosition(Vector2 worldPosition, Offset center) {
    final dx = worldPosition.x - _playerPosition.x;
    final dy = worldPosition.y - _playerPosition.y;
    return Offset(
      center.dx + (dx - dy) * _isometricXScale,
      center.dy + (dx + dy) * _isometricYScale,
    );
  }

  void _drawPlayer(Canvas canvas, Offset point) {
    canvas.drawOval(
      Rect.fromCenter(center: point.translate(0, 7), width: 35, height: 15),
      Paint()..color = const Color(0x66323D32),
    );
    final cloak = Path()
      ..moveTo(point.dx - 13, point.dy - 5)
      ..quadraticBezierTo(point.dx - 17, point.dy + 9, point.dx, point.dy + 16)
      ..quadraticBezierTo(
        point.dx + 17,
        point.dy + 9,
        point.dx + 13,
        point.dy - 5,
      )
      ..close();
    canvas.drawPath(cloak, Paint()..color = const Color(0xFF763C46));
    canvas.drawCircle(
      point.translate(0, -9),
      9.5,
      Paint()..color = const Color(0xFFE0C6A0),
    );
    canvas.drawArc(
      Rect.fromCircle(center: point.translate(0, -11), radius: 11),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = const Color(0xFF29252B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4,
    );
    canvas.drawCircle(
      point.translate(3.2, -8),
      1.4,
      Paint()..color = const Color(0xFF8C353D),
    );
  }

  void _drawEnemy(Canvas canvas, Offset point, _Enemy enemy) {
    final sizeMultiplier = enemy.isBoss
        ? 2.4
        : enemy.isBrute
        ? 1.55
        : 1.0;
    if (sizeMultiplier > 1) {
      canvas.save();
      canvas.translate(point.dx, point.dy);
      canvas.scale(sizeMultiplier);
      canvas.translate(-point.dx, -point.dy);
    }
    canvas.drawOval(
      Rect.fromCenter(
        center: point.translate(0, 5),
        width: enemy.isBoss
            ? 39
            : enemy.isBrute
            ? 34
            : 29,
        height: enemy.isBoss
            ? 17
            : enemy.isBrute
            ? 15
            : 12,
      ),
      Paint()..color = const Color(0x66404B3B),
    );
    final body = Path()
      ..moveTo(point.dx - 11, point.dy + 5)
      ..lineTo(point.dx - 9, point.dy - 5)
      ..quadraticBezierTo(point.dx, point.dy - 16, point.dx + 9, point.dy - 5)
      ..lineTo(point.dx + 12, point.dy + 5)
      ..quadraticBezierTo(point.dx, point.dy + 12, point.dx - 11, point.dy + 5)
      ..close();
    canvas.drawPath(
      body,
      Paint()
        ..color = enemy.isBoss
            ? const Color(0xFF633B55)
            : enemy.isBrute
            ? const Color(0xFF704B42)
            : const Color(0xFF627255),
    );
    canvas.drawCircle(
      point.translate(0, -8),
      enemy.isBoss ? 9 : 7,
      Paint()
        ..color = enemy.isBoss
            ? const Color(0xFF9B5B79)
            : enemy.isBrute
            ? const Color(0xFFB27155)
            : const Color(0xFF8B9875),
    );
    final eyePaint = Paint()
      ..color = enemy.isBoss
          ? const Color(0xFFFF424A)
          : enemy.isBrute
          ? const Color(0xFFFFB16E)
          : const Color(0xFFE28768);
    canvas.drawCircle(point.translate(-2.8, -8), 1.1, eyePaint);
    canvas.drawCircle(point.translate(2.8, -8), 1.1, eyePaint);
    if (sizeMultiplier > 1) {
      canvas.restore();
    }
    if (enemy.isBoss || enemy.isBrute) {
      final barWidth = enemy.isBoss ? 56.0 : 34.0;
      final barHeight = enemy.isBoss ? 6.0 : 4.0;
      final barTop = enemy.isBoss ? 48.0 : 30.0;
      final barRect = Rect.fromLTWH(
        point.dx - barWidth / 2,
        point.dy - barTop,
        barWidth,
        barHeight,
      );
      final healthColor = enemy.isBoss
          ? const Color(0xFFE16A67)
          : const Color(0xFFD89062);
      canvas.drawRRect(
        RRect.fromRectAndRadius(barRect, const Radius.circular(3)),
        Paint()..color = const Color(0xFF33252B),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            barRect.left,
            barRect.top,
            barRect.width * (enemy.health / enemy.maxHealth).clamp(0, 1),
            barRect.height,
          ),
          const Radius.circular(3),
        ),
        Paint()..color = healthColor,
      );
    } else if (enemy.health == 1) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(point.dx - 8, point.dy - 21, 16, 2.5),
          const Radius.circular(2),
        ),
        Paint()..color = const Color(0xFFCA5C52),
      );
    }
  }
}

class _Enemy {
  _Enemy({
    required this.position,
    required this.speed,
    required this.health,
    this.isBoss = false,
    this.isBrute = false,
    this.contactDamage = 1,
    this.projectileTimer = 0,
  }) : maxHealth = health;

  final Vector2 position;
  final double speed;
  final bool isBoss;
  final bool isBrute;
  final int maxHealth;
  final int contactDamage;
  int health;
  double projectileTimer;
  double orbitHitCooldown = 0;
}

class _EnemyProjectile {
  _EnemyProjectile({
    required this.position,
    required this.velocity,
    required this.damage,
  });

  final Vector2 position;
  final Vector2 velocity;
  final int damage;
  double remainingLifetime = 8;
}

class _LifePickup {
  _LifePickup({required this.position});

  final Vector2 position;
  double remainingLifetime = 20;
}

class GameBullet {
  GameBullet({
    required this.position,
    required this.velocity,
    required this.damage,
    required this.isCritical,
    this.piercing = true,
  });

  final Vector2 position;
  final Vector2 velocity;
  final int damage;
  final bool isCritical;
  final bool piercing;
  final Set<Object> _hitTargets = {};
  double life = 2.0;

  bool registerHit(Object target) {
    if (life <= 0 || !_hitTargets.add(target)) return false;
    if (!piercing) life = 0;
    return true;
  }
}

class _Actor {
  const _Actor(this.position, {this.enemy, this.isPlayer = false});

  final Vector2 position;
  final _Enemy? enemy;
  final bool isPlayer;
}
