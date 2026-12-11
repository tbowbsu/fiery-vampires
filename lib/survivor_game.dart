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
  bulletSize,
  criticalDamage,
  sonicFan,
  burn,
  lifesteal,
  orbitingBlades,
  stopwatch,
  dashBoots,
  maxHealth,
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
  SurvivorGame({this.onGameOver, this.soundVolume = 1, math.Random? random})
    : _random = random ?? math.Random();

  static const int pointsPerKill = 100;
  static const int pointsPerBruteKill = 250;
  static const int upgradeScoreInterval = 2500;
  static const int chestScoreRequirementIncrease = 250;
  static const double startingHealth = 100;
  static const double commonContactDamage = startingHealth / 3;
  static const double maxHealthUpgradeFraction = 0.25;
  static const double lifePickupHealFraction = 0.5;
  static const double lifeDropChance = 0.02;
  static const double contactDamageCooldown = 1;
  static const double hitStopDuration = 0.12;
  static const double hitInvulnerabilityDuration = 0.5;
  static const double damageSpeedBoostDuration = 0.5;
  static const double damageSpeedBoostMultiplier = 1.5;
  static const double rewardedContinueInvulnerabilityDuration = 10;
  static const double damageFlashDuration = 0.22;
  static const double bossSpawnTime = 60;
  static const double enemyHealthGrowthPerMinute = 0.25;
  static const int bossStartingHealth = 40;
  static const double enemyStartingHealth = 2;
  static const double bruteStartingHealth = 10;
  static const double bruteSpawnChance = 0.18;
  static const double maxCriticalChance = 0.75;
  static const double maxBulletSizeMultiplier = 5;
  static const double bulletSizeUpgradeStep = 0.3;
  static const double criticalDamageUpgradeStep = 0.2;
  static const double orbitDamage = 2;
  static const double bulletDamageUpgradeStep = 0.3;
  static const double projectileSpeedUpgradeStep = 0.3;
  static const double burnDamageUpgradeStep = 0.2;
  static const int sonicFanStartingProjectiles = 3;
  static const double sonicFanSpreadAngle = math.pi / 4;
  static const double weakEnemySpawnMinimumDistance = 300;
  static const double weakEnemySpawnMaximumDistance = 460;
  static const double bruteSpawnMinimumDistance = 520;
  static const double bruteSpawnMaximumDistance = 780;
  static const double criticalHitEffectDuration = 0.36;
  static const double crowdTargetingRadius = 22;
  static const double projectileLifetime = 2;
  static const double bossProjectileInterval = 2;
  static const double bossProjectileSpeed = 95;
  static const double bossProjectileDamage = commonContactDamage;
  static const double arenaHalfExtent = 1080;
  static const double initialEnemySpawnInterval = 1.65;
  static const double minimumEnemySpawnInterval = 0.3;
  static const double initialFireInterval = 0.75;
  static const double minimumFireInterval = 0.25;
  static const double initialProjectileSpeed = 240;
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
  static const double stopwatchCooldown = 20;
  static const double dashDuration = 0.3;
  static const double dashInvulnerabilityDuration = 0.3;
  static const double dashStartingDistance = 150;
  static const double dashStartingCooldown = 8;

  final ValueChanged<int>? onGameOver;
  final double soundVolume;
  final math.Random _random;
  final List<_Enemy> _enemies = [];
  final List<GameBullet> _bullets = [];
  final List<_CriticalHitEffect> _criticalHitEffects = [];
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
  double _damageSpeedBoostRemaining = 0;
  double _damageFlashRemaining = 0;
  double _hitInvulnerabilityRemaining = 0;
  double _elapsed = 0;
  double _nextBossSpawnTime = bossSpawnTime;
  double _criticalChance = 0;
  double _moveSpeedMultiplier = 1;
  double _shotInterval = initialFireInterval;
  double _projectileSpeedMultiplier = 1;
  double _bulletSizeMultiplier = 1;
  double _criticalDamageBonus = 0;
  double _stopwatchRemaining = 0;
  double _stopwatchCooldownRemaining = 0;
  double _dashRemaining = 0;
  double _dashInvulnerabilityRemaining = 0;
  double _dashCooldownRemaining = 0;
  int _kills = 0;
  int _score = 0;
  double _health = startingHealth;
  double _maxHealth = startingHealth;
  int _nextUpgradeScore = upgradeScoreInterval;
  int _upgradeScoreRequirement = upgradeScoreInterval;
  double _damageMultiplier = 1;
  int _orbitingBlades = 0;
  int _stopwatchLevel = 0;
  int _dashBootsLevel = 0;
  int _attackSpeedLevel = 0;
  int _projectileSpeedLevel = 0;
  int _bulletSizeLevel = 0;
  int _sonicFanLevel = 0;
  int _burnLevel = 0;
  int _lifestealLevel = 0;
  bool _scoreChestPending = false;
  bool _rewardedContinueUsed = false;
  Vector2 _lastMovement = Vector2(1, 0);
  Vector2 _dashDirection = Vector2(1, 0);
  ActiveItem? _equippedActiveItem;
  bool _dashInvulnerableThisFrame = false;
  bool _gameOver = false;
  bool _isPaused = false;

  void _playSound(GameSound sound, {required double volume}) {
    if (soundVolume > 0) {
      GameAudio.play(sound, volume: volume * soundVolume);
    }
  }

  double get elapsed => _elapsed;
  double get enemyHealthMultiplier => _healthMultiplierAt(_elapsed);
  int get nextUpgradeScore => _nextUpgradeScore;
  int get upgradeScoreRequirement => _upgradeScoreRequirement;
  double get enemySpawnInterval => math.max(
    minimumEnemySpawnInterval,
    initialEnemySpawnInterval / enemyHealthMultiplier,
  );
  double get health => _health;
  double get maxHealth => _maxHealth;
  Vector2 get playerPosition => Vector2(_playerPosition.x, _playerPosition.y);
  int get bruteCount => _enemies.where((enemy) => enemy.isBrute).length;
  double? get nearestWeakEnemyDistance {
    final weakEnemies = _enemies.where(
      (enemy) => !enemy.isBrute && !enemy.isBoss,
    );
    if (weakEnemies.isEmpty) return null;
    return weakEnemies
        .map((enemy) => (enemy.position - _playerPosition).length)
        .reduce(math.min);
  }

  int get criticalHitEffectCount => _criticalHitEffects.length;
  int get sonicBoomProjectileCount =>
      _bullets.where((bullet) => bullet.isSonicBoom).length;
  int get lifePickupCount => _lifePickups.length;
  int get bossCount => _enemies.where((enemy) => enemy.isBoss).length;
  bool get isBossAlive => bossCount > 0;
  int get bossProjectileCount => _enemyProjectiles.length;
  double get bossHealth =>
      _enemies.where((enemy) => enemy.isBoss).firstOrNull?.health ?? 0;
  double get bossHealthFraction {
    final boss = _enemies.where((enemy) => enemy.isBoss).firstOrNull;
    return boss == null ? 0 : boss.health / boss.maxHealth;
  }

  double get bossBurnDamageFraction {
    final boss = _enemies.where((enemy) => enemy.isBoss).firstOrNull;
    return boss == null
        ? 0
        : boss.burn.visibleDamageFraction(boss.health, boss.maxHealth);
  }

  int get kills => _kills;
  int get score => _score;
  double get damageMultiplier => _damageMultiplier;
  double get orbitingBladeDamage => orbitDamage * _damageMultiplier;
  double get criticalChance => _criticalChance;
  double get criticalDamageBonus => _criticalDamageBonus;
  double get bulletSizeMultiplier => _bulletSizeMultiplier;
  int get bulletSizeLevel => _bulletSizeLevel;
  int get sonicFanLevel => _sonicFanLevel;
  int get burnLevel => _burnLevel;
  int get lifestealLevel => _lifestealLevel;
  double get lifestealFraction => _lifestealLevel / 100;
  double get burnDamageMultiplier =>
      _burnLevel == 0 ? 0 : 1 + (_burnLevel - 1) * burnDamageUpgradeStep;
  int get burningEnemyCount =>
      _enemies.where((enemy) => enemy.burn.isBurning).length;
  int get sonicFanProjectileCount => _sonicFanLevel == 0
      ? 0
      : sonicFanStartingProjectiles + _sonicFanLevel - 1;
  bool get canUpgradeCriticalChance => _criticalChance < maxCriticalChance;
  bool get canUpgradeBulletSize =>
      _bulletSizeMultiplier < maxBulletSizeMultiplier;
  double get moveSpeedMultiplier => _moveSpeedMultiplier;
  double get shotInterval => _shotInterval;
  int get attackSpeedLevel => _attackSpeedLevel;
  double get projectileSpeedMultiplier => _projectileSpeedMultiplier;
  int get projectileSpeedLevel => _projectileSpeedLevel;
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
  bool get canContinueAfterRewardedAd => _gameOver && !_rewardedContinueUsed;
  double get hitStopRemaining => _hitStopRemaining;
  double get damageSpeedBoostRemaining => _damageSpeedBoostRemaining;
  double get damageFlashRemaining => _damageFlashRemaining;
  double get hitInvulnerabilityRemaining => _hitInvulnerabilityRemaining;
  ActiveItem? get equippedActiveItem => _equippedActiveItem;
  bool get canActivateStopwatch =>
      _equippedActiveItem == ActiveItem.stopwatch &&
      _stopwatchLevel > 0 &&
      !isStopwatchActive &&
      _stopwatchCooldownRemaining <= 0 &&
      !_isPaused &&
      !_gameOver &&
      !isChoosingUpgrade;
  bool get canActivateDashBoots =>
      _equippedActiveItem == ActiveItem.dashBoots &&
      _dashBootsLevel > 0 &&
      !isDashActive &&
      _dashCooldownRemaining <= 0 &&
      !_isPaused &&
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
  bool get isPaused => _isPaused;

  void pauseGame() {
    _isPaused = true;
    pauseEngine();
  }

  void resumeGame() {
    _isPaused = false;
    resumeEngine();
  }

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

  bool tryDamagePlayer(double damage) {
    if (!damage.isFinite || damage <= 0) {
      throw ArgumentError.value(damage, 'damage', 'Must be greater than zero.');
    }
    if (_isPaused || _gameOver || isPlayerInvulnerable) return false;

    _health = math.max(0, _health - damage);
    _hitStopRemaining = hitStopDuration;
    _damageSpeedBoostRemaining = damageSpeedBoostDuration;
    _damageFlashRemaining = damageFlashDuration;
    _hitInvulnerabilityRemaining = hitInvulnerabilityDuration;
    _playSound(GameSound.hit, volume: 0.7);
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

  bool continueAfterRewardedAd() {
    if (!canContinueAfterRewardedAd) return false;

    _health = _maxHealth * 0.5;
    _gameOver = false;
    _rewardedContinueUsed = true;
    _hitStopRemaining = 0;
    _damageFlashRemaining = 0;
    _hitInvulnerabilityRemaining = rewardedContinueInvulnerabilityDuration;
    return true;
  }

  bool activateActiveItem() {
    if (canActivateStopwatch) {
      _stopwatchRemaining = stopwatchDuration;
      _stopwatchCooldownRemaining = stopwatchCooldown;
      return true;
    }
    if (canActivateDashBoots) {
      final screenDirection = _worldDirectionToScreen(_lastMovement)
        ..normalize();
      _dashDirection = worldOffsetFromScreen(screenDirection);
      _dashRemaining = dashDuration;
      _dashInvulnerabilityRemaining = dashInvulnerabilityDuration;
      _dashCooldownRemaining = dashCooldownDuration;
      _playSound(GameSound.dash, volume: 0.65);
      return true;
    }
    return false;
  }

  @override
  void update(double dt) {
    if (_isPaused) return;
    super.update(dt);
    _damageFlashRemaining = math.max(0, _damageFlashRemaining - dt);
    for (final effect in _criticalHitEffects) {
      effect.remainingLifetime -= dt;
    }
    _criticalHitEffects.removeWhere((effect) => effect.remainingLifetime <= 0);
    if (_gameOver || isChoosingUpgrade) return;
    if (_hitStopRemaining > 0) {
      _hitStopRemaining = math.max(0, _hitStopRemaining - dt);
      return;
    }

    final damageSpeedBoostAtFrameStart = _damageSpeedBoostRemaining;
    _damageSpeedBoostRemaining = math.max(0, _damageSpeedBoostRemaining - dt);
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
        final boostedWalkingDt = math.max(
          0,
          math.min(walkingDt, damageSpeedBoostAtFrameStart - dashDt),
        );
        final normalWalkingDt = walkingDt - boostedWalkingDt;
        final walkingSpeed = initialPlayerSpeed * _moveSpeedMultiplier;
        _playerPosition.add(
          _movement *
              walkingSpeed *
              (normalWalkingDt + boostedWalkingDt * damageSpeedBoostMultiplier),
        );
      }
    }
    _playerPosition = _clampToArena(_playerPosition);
    _updateLifePickups(dt);
    _updateBurns(dt);
    if (isChoosingUpgrade) return;

    while (_elapsed >= _nextBossSpawnTime) {
      _spawnBoss(_nextBossSpawnTime);
      _nextBossSpawnTime += bossSpawnTime;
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
      _scoreChestPending = true;
      _upgradeOptions = _createUpgradeOptions();
      return;
    }

    _updateEnemies(dt, worldTimeScale);

    if (_health <= 0) {
      _health = 0;
      _gameOver = true;
      _movement = Vector2.zero();
      onGameOver?.call(_score);
    }
  }

  void _spawnEnemy() {
    final angle = _random.nextDouble() * math.pi * 2;
    final isBrute = _random.nextDouble() < bruteSpawnChance;
    final distance = isBrute
        ? bruteSpawnMinimumDistance +
              _random.nextDouble() *
                  (bruteSpawnMaximumDistance - bruteSpawnMinimumDistance)
        : weakEnemySpawnMinimumDistance +
              _random.nextDouble() *
                  (weakEnemySpawnMaximumDistance -
                      weakEnemySpawnMinimumDistance);
    final position =
        _playerPosition +
        Vector2(math.cos(angle) * distance, math.sin(angle) * distance);
    _enemies.add(
      _Enemy(
        position: _clampToArena(position, margin: 24),
        speed: isBrute
            ? bruteBaseSpeed + _random.nextDouble() * bruteSpeedVariation
            : enemyBaseSpeed + _random.nextDouble() * enemySpeedVariation,
        health:
            (isBrute ? bruteStartingHealth : enemyStartingHealth) *
            enemyHealthMultiplier,
        isBrute: isBrute,
        contactDamage:
            commonContactDamage * (isBrute ? 2 : 1) * enemyHealthMultiplier,
      ),
    );
  }

  double _healthMultiplierAt(double elapsed) =>
      1 + elapsed / bossSpawnTime * enemyHealthGrowthPerMinute;

  void _spawnBoss(double elapsedAtSpawn) {
    _playSound(GameSound.bossSpawn, volume: 0.8);
    final angle = _random.nextDouble() * math.pi * 2;
    const distance = 320.0;
    final position =
        _playerPosition +
        Vector2(math.cos(angle) * distance, math.sin(angle) * distance);
    _enemies.add(
      _Enemy(
        position: _clampToArena(position, margin: 32),
        speed: bossSpeed,
        health: bossStartingHealth * _healthMultiplierAt(elapsedAtSpawn),
        isBoss: true,
        contactDamage:
            commonContactDamage * 2 * _healthMultiplierAt(elapsedAtSpawn),
        projectileDamage:
            bossProjectileDamage * _healthMultiplierAt(elapsedAtSpawn),
        projectileTimer: bossProjectileInterval,
      ),
    );
  }

  void _fireAtNearestEnemy() {
    final target = _findTarget();
    if (target == null) return;

    final toTarget = _worldDirectionToScreen(target.position - _playerPosition)
      ..normalize();
    _fireBullet(toTarget);
    final fanCount = sonicFanProjectileCount;
    for (var index = 0; index < fanCount; index++) {
      final fraction = fanCount == 1 ? 0.0 : index / (fanCount - 1) - 0.5;
      final angle = fraction * sonicFanSpreadAngle;
      final direction = Vector2(
        toTarget.x * math.cos(angle) - toTarget.y * math.sin(angle),
        toTarget.x * math.sin(angle) + toTarget.y * math.cos(angle),
      );
      _fireBullet(direction, isSonicBoom: true);
    }
    _playSound(GameSound.shot, volume: 0.2);
  }

  _Enemy? _findTarget() {
    final targetRange =
        initialProjectileSpeed *
        _projectileSpeedMultiplier *
        projectileLifetime;
    final candidates = <_Enemy>[];
    var closestBossDistance = double.infinity;
    _Enemy? closestBoss;

    for (final enemy in _enemies) {
      final screenOffset = _worldDirectionToScreen(
        enemy.position - _playerPosition,
      );
      final distance = screenOffset.length;
      if (distance > targetRange) continue;
      candidates.add(enemy);
      if (enemy.isBoss && distance < closestBossDistance) {
        closestBoss = enemy;
        closestBossDistance = distance;
      }
    }

    if (closestBoss != null) return closestBoss;
    if (candidates.isEmpty) return null;

    final aimDirection = _worldDirectionToScreen(_lastMovement)..normalize();
    _Enemy? bestTarget;
    var bestScore = double.negativeInfinity;
    for (final candidate in candidates) {
      final targetOffset = _worldDirectionToScreen(
        candidate.position - _playerPosition,
      );
      final targetDistance = targetOffset.length;
      if (targetDistance == 0) continue;
      final direction = targetOffset / targetDistance;
      var enemiesAlongPath = 0;

      for (final enemy in candidates) {
        final offset = _worldDirectionToScreen(
          enemy.position - _playerPosition,
        );
        final alongPath = offset.dot(direction);
        if (alongPath < 0 || alongPath > targetRange) continue;
        final offPath = offset - direction * alongPath;
        if (offPath.length <= crowdTargetingRadius) {
          enemiesAlongPath++;
        }
      }

      final aimAlignment = math.max(0, direction.dot(aimDirection));
      final distancePreference = (targetRange - targetDistance) / targetRange;
      final score =
          enemiesAlongPath + aimAlignment * 0.2 + distancePreference * 0.01;
      if (score > bestScore) {
        bestTarget = candidate;
        bestScore = score;
      }
    }
    return bestTarget;
  }

  Vector2 _worldDirectionToScreen(Vector2 direction) {
    return Vector2(
      (direction.x - direction.y) * _isometricXScale,
      (direction.x + direction.y) * _isometricYScale,
    );
  }

  void _fireBullet(Vector2 screenDirection, {bool isSonicBoom = false}) {
    final isCritical = _random.nextDouble() < _criticalChance;
    final damageMultiplier = isCritical ? 2 + _criticalDamageBonus : 1.0;
    final velocity = worldOffsetFromScreen(
      screenDirection * initialProjectileSpeed * _projectileSpeedMultiplier,
    );
    final muzzleOffset = worldOffsetFromScreen(screenDirection * 18);
    _bullets.add(
      GameBullet(
        position: _playerPosition + muzzleOffset,
        velocity: velocity,
        damage: _damageMultiplier * damageMultiplier,
        isCritical: isCritical,
        piercing: true,
        sizeMultiplier: _bulletSizeMultiplier,
        isSonicBoom: isSonicBoom,
      ),
    );
  }

  void _updateBullets(double dt) {
    for (final bullet in _bullets) {
      bullet.position.add(bullet.velocity * dt);
      bullet.life -= dt;
      final hitRadius = 21 + (bullet.sizeMultiplier - 1) * 4.5;
      for (final enemy in _enemies) {
        if (enemy.health <= 0) continue;
        if ((enemy.position - bullet.position).length2 <
            hitRadius * hitRadius) {
          if (!bullet.registerHit(enemy)) continue;
          final damageDealt = math.min(enemy.health, bullet.damage);
          enemy.health -= bullet.damage;
          _health = math.min(
            _maxHealth,
            _health + damageDealt * lifestealFraction,
          );
          if (_burnLevel > 0) {
            enemy.burn.recordBulletHit(bullet.damage, burnDamageMultiplier);
          }
          if (bullet.isCritical) {
            _criticalHitEffects.add(
              _CriticalHitEffect(
                position: Vector2(enemy.position.x, enemy.position.y),
              ),
            );
          }
        }
      }
    }
    _bullets.removeWhere((bullet) => bullet.life <= 0);

    _awardDefeatedEnemies();
  }

  void _updateBurns(double dt) {
    for (final enemy in _enemies) {
      enemy.health -= enemy.burn.update(dt);
    }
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
          enemy.health -= orbitingBladeDamage;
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
    for (final enemy in defeated) {
      awardPoints(enemy.isBrute ? pointsPerBruteKill : pointsPerKill);
      if (enemy.isBoss) {
        _scoreChestPending = false;
        _upgradeOptions = _createUpgradeOptions();
      }
      if (_health < _maxHealth && _random.nextDouble() < lifeDropChance) {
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
      if (_health < _maxHealth &&
          (pickup.position - _playerPosition).length2 <=
              initialLifePickupRange * initialLifePickupRange) {
        _health = math.min(
          _maxHealth,
          _health + _maxHealth * lifePickupHealFraction,
        );
        pickup.remainingLifetime = 0;
        _playSound(GameSound.lifePickup, volume: 0.7);
      }
    }
    _lifePickups.removeWhere((pickup) => pickup.remainingLifetime <= 0);
  }

  List<UpgradeOption> _createUpgradeOptions() {
    final options = <UpgradeOption>[];
    if (canUpgradeCriticalChance) {
      final nextCriticalChance = math
          .min(maxCriticalChance, _criticalChance + 0.1)
          .toDouble();
      final addedChance = ((nextCriticalChance - _criticalChance) * 100)
          .round();
      options.add(
        UpgradeOption(
          type: UpgradeType.criticalChance,
          title: 'DEADLY PRECISION',
          description:
              '+$addedChance% Critical Chance\n'
              'Current: ${(_criticalChance * 100).round()}%',
        ),
      );
    }
    options.addAll([
      UpgradeOption(
        type: UpgradeType.damage,
        title: 'BLOOD FOR POWER',
        description:
            '+${(bulletDamageUpgradeStep * 100).round()}% Bolt Damage\n'
            'Current: +${((_damageMultiplier - 1) * 100).round()}%',
      ),
      UpgradeOption(
        type: UpgradeType.moveSpeed,
        title: 'NIGHT WIND',
        description:
            '+10% Movement Speed\n'
            'Current: +${((_moveSpeedMultiplier - 1) * 100).round()}%',
      ),
      UpgradeOption(
        type: UpgradeType.projectileSpeed,
        title: 'WIND-BORN BOLTS',
        description:
            '+${(projectileSpeedUpgradeStep * 100).round()}% Projectile Speed\n'
            'Current: +${((_projectileSpeedMultiplier - 1) * 100).round()}%',
      ),
      UpgradeOption(
        type: UpgradeType.sonicFan,
        title: _sonicFanLevel == 0 ? 'SONIC BOOM' : 'WIDER SHOCKWAVE',
        description: _sonicFanLevel == 0
            ? 'Unleash a fan of sonic waves: $sonicFanStartingProjectiles '
                  'shots around your aim.'
            : '+1 Sonic Wave\nCurrent: $sonicFanProjectileCount',
      ),
      UpgradeOption(
        type: UpgradeType.burn,
        title: _burnLevel == 0 ? 'KINDLING SHOTS' : 'BLAZING SHOTS',
        description: _burnLevel == 0
            ? 'Every 5 bullet hits ignite a foe, dealing 100% of those hits '
                  'as damage over 5 seconds.'
            : '+20% burn damage scaling\n'
                  'Current: ${(burnDamageMultiplier * 100).round()}%',
      ),
      UpgradeOption(
        type: UpgradeType.orbitingBlades,
        title: _orbitingBlades == 0 ? 'VESPER ORBIT' : 'WIDER ORBIT',
        description: '+1 Orbiting Orb\nCurrent: $_orbitingBlades',
      ),
      UpgradeOption(
        type: UpgradeType.maxHealth,
        title: 'VITALITY',
        description:
            '+25% Maximum Health; restores the added health.\n'
            'Current: ${_maxHealth.toStringAsFixed(0)}',
      ),
    ]);
    if (_lifestealLevel < 100) {
      options.add(
        UpgradeOption(
          type: UpgradeType.lifesteal,
          title: 'VAMPIRIC BOLTS',
          description: '+1% bullet lifesteal\nCurrent: $_lifestealLevel%',
        ),
      );
    }
    if (canUpgradeBulletSize) {
      final nextSize = math
          .min(
            maxBulletSizeMultiplier,
            _bulletSizeMultiplier + bulletSizeUpgradeStep,
          )
          .toDouble();
      final addedSize = ((nextSize - _bulletSizeMultiplier) * 100).round();
      options.add(
        UpgradeOption(
          type: UpgradeType.bulletSize,
          title: 'GIANT’S BANE',
          description:
              '+$addedSize% Bullet Size\n'
              'Current: ${(_bulletSizeMultiplier * 100).round()}%',
        ),
      );
    }
    if (_criticalChance > 0) {
      options.add(
        UpgradeOption(
          type: UpgradeType.criticalDamage,
          title: 'BRUTAL CRITICALS',
          description:
              '+20% Critical Damage\n'
              'Current: +${((1 + _criticalDamageBonus) * 100).round()}%',
        ),
      );
    }
    if (_shotInterval > minimumFireInterval) {
      options.add(
        UpgradeOption(
          type: UpgradeType.attackSpeed,
          title: 'QUICKENED BLOOD',
          description:
              '+10% Attack Speed\n'
              'Current: +${((initialFireInterval / _shotInterval - 1) * 100).round()}%',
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
                  'speed. Activate with E; returns after ${stopwatchCooldown.round()} seconds.',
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
        _criticalChance = math
            .min(maxCriticalChance, _criticalChance + 0.1)
            .toDouble();
      case UpgradeType.damage:
        _damageMultiplier *= 1 + bulletDamageUpgradeStep;
      case UpgradeType.moveSpeed:
        _moveSpeedMultiplier += 0.1;
      case UpgradeType.attackSpeed:
        _attackSpeedLevel += 1;
        _shotInterval = math
            .max(minimumFireInterval, _shotInterval / 1.1)
            .toDouble();
      case UpgradeType.projectileSpeed:
        _projectileSpeedLevel += 1;
        _projectileSpeedMultiplier *= 1 + projectileSpeedUpgradeStep;
      case UpgradeType.bulletSize:
        _bulletSizeLevel += 1;
        _bulletSizeMultiplier = math
            .min(
              maxBulletSizeMultiplier,
              _bulletSizeMultiplier + bulletSizeUpgradeStep,
            )
            .toDouble();
      case UpgradeType.criticalDamage:
        _criticalDamageBonus += criticalDamageUpgradeStep;
      case UpgradeType.sonicFan:
        _sonicFanLevel += 1;
      case UpgradeType.burn:
        _burnLevel += 1;
      case UpgradeType.lifesteal:
        _lifestealLevel += 1;
      case UpgradeType.orbitingBlades:
        _orbitingBlades += 1;
      case UpgradeType.stopwatch:
        _stopwatchLevel += 1;
        _equippedActiveItem = ActiveItem.stopwatch;
      case UpgradeType.dashBoots:
        _dashBootsLevel += 1;
        _equippedActiveItem = ActiveItem.dashBoots;
      case UpgradeType.maxHealth:
        final addedHealth = _maxHealth * maxHealthUpgradeFraction;
        _maxHealth += addedHealth;
        _health += addedHealth;
    }
    if (_scoreChestPending) {
      _nextUpgradeScore += _upgradeScoreRequirement;
      _upgradeScoreRequirement += chestScoreRequirementIncrease;
      _scoreChestPending = false;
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
                damage: enemy.projectileDamage,
              ),
            );
            _playSound(GameSound.bossProjectile, volume: 0.4);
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
    _criticalHitEffects.clear();
    _enemyProjectiles.clear();
    _lifePickups.clear();
    _playerPosition = Vector2.zero();
    _movement = Vector2.zero();
    _spawnTimer = 0;
    _shotTimer = 0;
    _contactTimer = 0;
    _hitStopRemaining = 0;
    _damageSpeedBoostRemaining = 0;
    _damageFlashRemaining = 0;
    _hitInvulnerabilityRemaining = 0;
    _elapsed = 0;
    _nextBossSpawnTime = bossSpawnTime;
    _health = startingHealth;
    _maxHealth = startingHealth;
    _criticalChance = 0;
    _criticalDamageBonus = 0;
    _moveSpeedMultiplier = 1;
    _shotInterval = initialFireInterval;
    _projectileSpeedMultiplier = 1;
    _bulletSizeMultiplier = 1;
    _stopwatchRemaining = 0;
    _stopwatchCooldownRemaining = 0;
    _dashRemaining = 0;
    _dashInvulnerabilityRemaining = 0;
    _dashCooldownRemaining = 0;
    _kills = 0;
    _score = 0;
    _nextUpgradeScore = upgradeScoreInterval;
    _upgradeScoreRequirement = upgradeScoreInterval;
    _damageMultiplier = 1;
    _orbitingBlades = 0;
    _stopwatchLevel = 0;
    _dashBootsLevel = 0;
    _attackSpeedLevel = 0;
    _projectileSpeedLevel = 0;
    _bulletSizeLevel = 0;
    _sonicFanLevel = 0;
    _burnLevel = 0;
    _lifestealLevel = 0;
    _scoreChestPending = false;
    _rewardedContinueUsed = false;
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
      final scale = bullet.sizeMultiplier;
      if (bullet.isSonicBoom) {
        final screenVelocity = _worldDirectionToScreen(bullet.velocity);
        final angle = math.atan2(screenVelocity.y, screenVelocity.x);
        canvas.save();
        canvas.translate(point.dx, point.dy);
        canvas.rotate(angle);
        canvas.drawLine(
          const Offset(-19, 0),
          const Offset(-8, 0),
          Paint()
            ..color = const Color(0xAA8CEBFF)
            ..strokeWidth = 3
            ..strokeCap = StrokeCap.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
        );
        canvas.drawCircle(
          Offset.zero,
          8 * scale,
          Paint()
            ..color = const Color(0xAA8CEBFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3 * scale
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 3 * scale),
        );
        canvas.drawCircle(
          Offset.zero,
          4 * scale,
          Paint()
            ..color = const Color(0xFFE2FBFF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5 * scale,
        );
        canvas.restore();
      } else {
        canvas.drawCircle(
          point,
          (bullet.isCritical ? 6 : 4.5) * scale,
          Paint()
            ..color = bullet.isCritical
                ? const Color(0xFFFF775C)
                : const Color(0xFFFFD886)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, 4 * scale),
        );
        canvas.drawCircle(
          point,
          (bullet.isCritical ? 3 : 2.4) * scale,
          Paint()..color = const Color(0xFFFFEDB0),
        );
      }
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
    for (final effect in _criticalHitEffects) {
      _drawCriticalHitEffect(
        canvas,
        _screenPosition(effect.position, center),
        effect,
      );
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

  void _drawCriticalHitEffect(
    Canvas canvas,
    Offset point,
    _CriticalHitEffect effect,
  ) {
    final progress = 1 - effect.remainingLifetime / criticalHitEffectDuration;
    final opacity = (1 - progress).clamp(0, 1).toDouble();
    final radius = 5 + progress * 18;
    canvas.drawCircle(
      point,
      radius,
      Paint()
        ..color = Color.fromRGBO(255, 213, 122, opacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3 * opacity
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );
    final sparkPaint = Paint()
      ..color = Color.fromRGBO(255, 248, 207, opacity)
      ..strokeWidth = 2 * opacity
      ..strokeCap = StrokeCap.round;
    for (var index = 0; index < 6; index++) {
      final angle = math.pi * 2 * index / 6;
      canvas.drawLine(
        Offset(
          point.dx + math.cos(angle) * (radius + 2),
          point.dy + math.sin(angle) * (radius + 2),
        ),
        Offset(
          point.dx + math.cos(angle) * (radius + 7),
          point.dy + math.sin(angle) * (radius + 7),
        ),
        sparkPaint,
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
        if (point.dx < -halfWidth ||
            point.dx > size.x + halfWidth ||
            point.dy < -halfHeight ||
            point.dy > size.y + halfHeight) {
          continue;
        }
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
    final barWidth = enemy.isBoss
        ? 56.0
        : enemy.isBrute
        ? 34.0
        : 22.0;
    final barHeight = enemy.isBoss
        ? 6.0
        : enemy.isBrute
        ? 4.0
        : 3.0;
    final barTop = enemy.isBoss
        ? 48.0
        : enemy.isBrute
        ? 30.0
        : 22.0;
    final barRect = Rect.fromLTWH(
      point.dx - barWidth / 2,
      point.dy - barTop,
      barWidth,
      barHeight,
    );
    final healthColor = enemy.isBoss
        ? const Color(0xFFE16A67)
        : enemy.isBrute
        ? const Color(0xFFD89062)
        : const Color(0xFF94B879);
    final healthFraction = (enemy.health / enemy.maxHealth)
        .clamp(0, 1)
        .toDouble();
    canvas.drawRRect(
      RRect.fromRectAndRadius(barRect, const Radius.circular(3)),
      Paint()..color = const Color(0xFF33252B),
    );
    if (healthFraction > 0) {
      final filledRect = Rect.fromLTWH(
        barRect.left,
        barRect.top,
        barRect.width * healthFraction,
        barRect.height,
      );
      final filledBar = RRect.fromRectAndRadius(
        filledRect,
        const Radius.circular(3),
      );
      canvas.drawRRect(filledBar, Paint()..color = healthColor);
      final burnFraction = enemy.burn.visibleDamageFraction(
        enemy.health,
        enemy.maxHealth,
      );
      if (burnFraction > 0) {
        canvas.save();
        canvas.clipRRect(filledBar);
        canvas.drawRect(
          Rect.fromLTWH(
            filledRect.right - barRect.width * burnFraction,
            barRect.top,
            barRect.width * burnFraction,
            barRect.height,
          ),
          Paint()..color = Colors.white,
        );
        canvas.restore();
      }
    }
    if (enemy.burn.isBurning) {
      final flame = Path()
        ..moveTo(barRect.right + 8, barRect.top - 9)
        ..quadraticBezierTo(
          barRect.right + 1,
          barRect.top - 2,
          barRect.right + 5,
          barRect.top + 2,
        )
        ..quadraticBezierTo(
          barRect.right + 8,
          barRect.top + 5,
          barRect.right + 11,
          barRect.top + 2,
        )
        ..quadraticBezierTo(
          barRect.right + 14,
          barRect.top - 2,
          barRect.right + 8,
          barRect.top - 9,
        )
        ..close();
      canvas.drawPath(flame, Paint()..color = const Color(0xFFFF7A24));
      canvas.drawCircle(
        Offset(barRect.right + 8, barRect.top),
        2,
        Paint()..color = const Color(0xFFFFDC70),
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
    required this.contactDamage,
    this.projectileDamage = 0,
    this.projectileTimer = 0,
  }) : maxHealth = health;

  final Vector2 position;
  final double speed;
  final bool isBoss;
  final bool isBrute;
  final double maxHealth;
  final double contactDamage;
  final double projectileDamage;
  double health;
  double projectileTimer;
  double orbitHitCooldown = 0;
  final BurnEffect burn = BurnEffect();
}

class BurnEffect {
  static const int hitsToIgnite = 5;
  static const double duration = 5;

  int _hitCount = 0;
  double _hitDamage = 0;
  double _remainingDamage = 0;
  double _remainingTime = 0;

  bool get isBurning => _remainingTime > 0;

  double visibleDamageFraction(double health, double maxHealth) =>
      (math.min(_remainingDamage, health) / maxHealth).clamp(0.0, 1.0);

  void recordBulletHit(double damage, double multiplier) {
    _hitCount++;
    _hitDamage += damage;
    if (_hitCount == hitsToIgnite) {
      _remainingDamage += _hitDamage * multiplier;
      _remainingTime = duration;
      _hitCount = 0;
      _hitDamage = 0;
    }
  }

  double update(double dt) {
    if (!isBurning) return 0;
    final elapsed = math.min(dt, _remainingTime);
    final damage = _remainingDamage * elapsed / _remainingTime;
    _remainingDamage -= damage;
    _remainingTime -= elapsed;
    return damage;
  }
}

class _EnemyProjectile {
  _EnemyProjectile({
    required this.position,
    required this.velocity,
    required this.damage,
  });

  final Vector2 position;
  final Vector2 velocity;
  final double damage;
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
    this.isSonicBoom = false,
    this.sizeMultiplier = 1,
    this.piercing = true,
  });

  final Vector2 position;
  final Vector2 velocity;
  final double damage;
  final bool isCritical;
  final bool isSonicBoom;
  final double sizeMultiplier;
  final bool piercing;
  final Set<Object> _hitTargets = {};
  double life = SurvivorGame.projectileLifetime;

  bool registerHit(Object target) {
    if (life <= 0 || !_hitTargets.add(target)) return false;
    if (!piercing) life = 0;
    return true;
  }
}

class _CriticalHitEffect {
  _CriticalHitEffect({required this.position});

  final Vector2 position;
  double remainingLifetime = SurvivorGame.criticalHitEffectDuration;
}

class _Actor {
  const _Actor(this.position, {this.enemy, this.isPlayer = false});

  final Vector2 position;
  final _Enemy? enemy;
  final bool isPlayer;
}
