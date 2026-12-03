import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

enum UpgradeType { criticalChance, damage, moveSpeed, orbitingBlades }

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
  SurvivorGame({this.onGameOver});

  static const int pointsPerKill = 100;
  static const int upgradeScoreInterval = 2500;

  final ValueChanged<int>? onGameOver;
  final math.Random _random = math.Random();
  final List<_Enemy> _enemies = [];
  final List<_Bullet> _bullets = [];
  List<UpgradeOption> _upgradeOptions = [];
  Vector2 _movement = Vector2.zero();
  Vector2 _playerPosition = Vector2.zero();
  double _orbitAngle = 0;
  double _spawnTimer = 0;
  double _shotTimer = 0;
  double _contactTimer = 0;
  double _elapsed = 0;
  double _health = 100;
  double _criticalChance = 0;
  double _moveSpeedMultiplier = 1;
  int _kills = 0;
  int _score = 0;
  int _nextUpgradeScore = upgradeScoreInterval;
  int _damage = 1;
  int _orbitingBlades = 0;
  bool _gameOver = false;

  double get elapsed => _elapsed;
  double get health => _health;
  int get kills => _kills;
  int get score => _score;
  int get damage => _damage;
  double get criticalChance => _criticalChance;
  double get moveSpeedMultiplier => _moveSpeedMultiplier;
  int get orbitingBlades => _orbitingBlades;
  bool get isChoosingUpgrade => _upgradeOptions.isNotEmpty;
  List<UpgradeOption> get upgradeOptions =>
      List<UpgradeOption>.unmodifiable(_upgradeOptions);
  bool get isGameOver => _gameOver;

  void setMovement(Vector2 movement) {
    _movement = movement;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (_gameOver || isChoosingUpgrade) return;

    _elapsed += dt;
    if (_movement.length2 > 0) {
      _playerPosition += _movement * (185 * _moveSpeedMultiplier * dt);
    }

    _spawnTimer -= dt;
    if (_spawnTimer <= 0 && _enemies.length < 36) {
      _spawnEnemy();
      _spawnTimer = math.max(0.55, 1.65 - _elapsed / 90);
    }

    _shotTimer -= dt;
    if (_shotTimer <= 0) {
      _fireAtNearestEnemy();
      _shotTimer = 0.48;
    }

    _updateBullets(dt);
    _updateOrbitingBlades(dt);
    if (_score >= _nextUpgradeScore) {
      _nextUpgradeScore += upgradeScoreInterval;
      _upgradeOptions = _createUpgradeOptions();
      return;
    }

    _updateEnemies(dt);

    if (_health <= 0) {
      _health = 0;
      _gameOver = true;
      _movement = Vector2.zero();
      onGameOver?.call(_score);
    }
  }

  void _spawnEnemy() {
    final angle = _random.nextDouble() * math.pi * 2;
    final distance = 520 + _random.nextDouble() * 260;
    _enemies.add(
      _Enemy(
        position:
            _playerPosition +
            Vector2(math.cos(angle) * distance, math.sin(angle) * distance),
        speed: 30 + _random.nextDouble() * 11,
        health: 2,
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
      _Bullet(
        position: _playerPosition + direction * 18,
        velocity: direction * 480,
        damage: _damage * (criticalCount + 1),
        isCritical: isCritical,
      ),
    );
  }

  void _updateBullets(double dt) {
    for (final bullet in _bullets) {
      bullet.position.add(bullet.velocity * dt);
      bullet.life -= dt;
      for (final enemy in _enemies) {
        if ((enemy.position - bullet.position).length2 < 21 * 21) {
          bullet.life = 0;
          enemy.health -= bullet.damage;
          break;
        }
      }
    }
    _bullets.removeWhere((bullet) => bullet.life <= 0);

    _awardDefeatedEnemies();
  }

  void _updateOrbitingBlades(double dt) {
    if (_orbitingBlades == 0) return;
    _orbitAngle = (_orbitAngle + dt * 2.8) % (math.pi * 2);

    for (final enemy in _enemies) {
      enemy.orbitHitCooldown = math.max(0, enemy.orbitHitCooldown - dt);
      if (enemy.orbitHitCooldown > 0) continue;

      for (var index = 0; index < _orbitingBlades; index++) {
        final angle = _orbitAngle + math.pi * 2 * index / _orbitingBlades;
        final bladePosition =
            _playerPosition +
            Vector2(math.cos(angle) * 48, math.sin(angle) * 48);
        if ((enemy.position - bladePosition).length2 <= 16 * 16) {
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
    _score += defeated.length * pointsPerKill;
    _enemies.removeWhere((enemy) => enemy.health <= 0);
  }

  List<UpgradeOption> _createUpgradeOptions() {
    final options = [
      UpgradeOption(
        type: UpgradeType.criticalChance,
        title: 'DEADLY PRECISION',
        description:
            '+10% crit chance (currently ${(_criticalChance * 100).round()}%). '
            'Chance above 100% adds more crit damage.',
      ),
      UpgradeOption(
        type: UpgradeType.damage,
        title: 'BLOOD FOR POWER',
        description: '+1 projectile damage ($_damage → ${_damage + 1}).',
      ),
      UpgradeOption(
        type: UpgradeType.moveSpeed,
        title: 'NIGHT WIND',
        description:
            '+10% movement speed (currently '
            '+${((_moveSpeedMultiplier - 1) * 100).round()}%).',
      ),
      UpgradeOption(
        type: UpgradeType.orbitingBlades,
        title: _orbitingBlades == 0 ? 'VESPER ORBIT' : 'WIDER ORBIT',
        description: _orbitingBlades == 0
            ? 'Summon a rotating orb that damages enemies on contact.'
            : 'Add a rotating orb ($_orbitingBlades → ${_orbitingBlades + 1}).',
      ),
    ]..shuffle(_random);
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
      case UpgradeType.orbitingBlades:
        _orbitingBlades += 1;
    }
    _upgradeOptions = [];
  }

  void _updateEnemies(double dt) {
    _contactTimer = math.max(0, _contactTimer - dt);
    for (final enemy in _enemies) {
      final toPlayer = _playerPosition - enemy.position;
      final distance = toPlayer.length;
      if (distance > 23) {
        toPlayer.normalize();
        enemy.position.add(toPlayer * (enemy.speed * dt));
      } else if (_contactTimer <= 0) {
        _health -= 8;
        _contactTimer = 0.62;
      }
    }
  }

  void restart() {
    _enemies.clear();
    _bullets.clear();
    _playerPosition = Vector2.zero();
    _movement = Vector2.zero();
    _spawnTimer = 0;
    _shotTimer = 0;
    _contactTimer = 0;
    _elapsed = 0;
    _health = 100;
    _criticalChance = 0;
    _moveSpeedMultiplier = 1;
    _kills = 0;
    _score = 0;
    _nextUpgradeScore = upgradeScoreInterval;
    _damage = 1;
    _orbitingBlades = 0;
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
  }

  void _drawOrbitTrack(Canvas canvas, Offset center) {
    if (_orbitingBlades == 0) return;
    canvas.drawOval(
      Rect.fromCenter(
        center: center,
        width: 48 * 2 * 0.72,
        height: 48 * 2 * 0.36,
      ),
      Paint()
        ..color = const Color(0x557A584A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );
  }

  void _drawOrbitingBlades(Canvas canvas, Offset center) {
    for (var index = 0; index < _orbitingBlades; index++) {
      final angle = _orbitAngle + math.pi * 2 * index / _orbitingBlades;
      final worldPosition =
          _playerPosition + Vector2(math.cos(angle) * 48, math.sin(angle) * 48);
      final point = _screenPosition(worldPosition, center);
      canvas.drawCircle(
        point,
        10,
        Paint()
          ..color = const Color(0xCCB84D56)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );
      canvas.drawCircle(point, 6, Paint()..color = const Color(0xFFFFB278));
      canvas.drawCircle(point, 2.5, Paint()..color = const Color(0xFFFFE6B5));
    }
  }

  void _drawGround(Canvas canvas, Offset center) {
    const tileSize = 108.0;
    const halfWidth = tileSize * 0.72;
    const halfHeight = tileSize * 0.36;
    final originX = (_playerPosition.x / tileSize).floor();
    final originY = (_playerPosition.y / tileSize).floor();
    final tilePaint = Paint();
    final outline = Paint()
      ..color = const Color(0x1C9AAA82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;

    for (var x = originX - 10; x <= originX + 10; x++) {
      for (var y = originY - 10; y <= originY + 10; y++) {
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
  }

  Offset _screenPosition(Vector2 worldPosition, Offset center) {
    final dx = worldPosition.x - _playerPosition.x;
    final dy = worldPosition.y - _playerPosition.y;
    return Offset(center.dx + (dx - dy) * 0.72, center.dy + (dx + dy) * 0.36);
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
    canvas.drawOval(
      Rect.fromCenter(center: point.translate(0, 5), width: 29, height: 12),
      Paint()..color = const Color(0x66404B3B),
    );
    final body = Path()
      ..moveTo(point.dx - 11, point.dy + 5)
      ..lineTo(point.dx - 9, point.dy - 5)
      ..quadraticBezierTo(point.dx, point.dy - 16, point.dx + 9, point.dy - 5)
      ..lineTo(point.dx + 12, point.dy + 5)
      ..quadraticBezierTo(point.dx, point.dy + 12, point.dx - 11, point.dy + 5)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFF627255));
    canvas.drawCircle(
      point.translate(0, -8),
      7,
      Paint()..color = const Color(0xFF8B9875),
    );
    final eyePaint = Paint()..color = const Color(0xFFE28768);
    canvas.drawCircle(point.translate(-2.8, -8), 1.1, eyePaint);
    canvas.drawCircle(point.translate(2.8, -8), 1.1, eyePaint);
    if (enemy.health == 1) {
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
  _Enemy({required this.position, required this.speed, required this.health});

  final Vector2 position;
  final double speed;
  int health;
  double orbitHitCooldown = 0;
}

class _Bullet {
  _Bullet({
    required this.position,
    required this.velocity,
    required this.damage,
    required this.isCritical,
  });

  final Vector2 position;
  final Vector2 velocity;
  final int damage;
  final bool isCritical;
  double life = 2.0;
}

class _Actor {
  const _Actor(this.position, {this.enemy, this.isPlayer = false});

  final Vector2 position;
  final _Enemy? enemy;
  final bool isPlayer;
}
