import 'dart:async';
import 'dart:math' as math;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_settings.dart';
import 'game_audio.dart';
import 'high_score_store.dart';
import 'rewarded_test_ad.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'survivor_game.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GameAudio.initialize();
  runApp(const VampireSurvivorsApp());
}

class VampireSurvivorsApp extends StatelessWidget {
  const VampireSurvivorsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Nightfall',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: const MainMenuScreen(),
    );
  }
}

class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({super.key});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  late Future<SharedPreferences> _preferences = _loadSettings();
  AppSettings _settings = const AppSettings();
  final RewardedTestAd _rewardedAd = RewardedTestAd();

  @override
  void initState() {
    super.initState();
    _rewardedAd.preload();
  }

  @override
  void dispose() {
    _rewardedAd.dispose();
    super.dispose();
  }

  Future<SharedPreferences> _loadSettings() async {
    final preferences = await SharedPreferences.getInstance();
    _settings = AppSettings.load(preferences);
    return preferences;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101A18),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.nightlight_round,
                  color: Color(0xFFE7B85C),
                  size: 64,
                ),
                const SizedBox(height: 20),
                const Text(
                  'NIGHTFALL',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Color(0xFFF3E7CE),
                    fontSize: 32,
                    letterSpacing: 5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'SURVIVE THE HOLLOW WOODS',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.6),
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 32),
                FutureBuilder<SharedPreferences>(
                  future: _preferences,
                  builder: (context, snapshot) {
                    if (snapshot.hasError) {
                      return Column(
                        children: [
                          const Text('Could not load settings.'),
                          TextButton(
                            onPressed: () {
                              setState(() => _preferences = _loadSettings());
                            },
                            child: const Text('RETRY'),
                          ),
                        ],
                      );
                    }
                    final preferences = snapshot.data;
                    if (preferences == null) {
                      return const CircularProgressIndicator();
                    }
                    return Column(
                      children: [
                        FilledButton.icon(
                          onPressed: () {
                            _rewardedAd.preload();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => SurvivalScreen(
                                  settings: _settings,
                                  rewardedAd: _rewardedAd,
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('START GAME'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => StatsScreen(),
                              ),
                            );
                          },
                          icon: const Icon(Icons.emoji_events),
                          label: const Text('HIGH SCORES'),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (context) => SettingsScreen(
                                  preferences: preferences,
                                  settings: _settings,
                                  onChanged: (settings) {
                                    setState(() => _settings = settings);
                                  },
                                ),
                              ),
                            );
                          },
                          icon: const Icon(Icons.settings),
                          label: const Text('SETTINGS'),
                        ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SurvivalScreen extends StatefulWidget {
  const SurvivalScreen({
    this.settings = const AppSettings(),
    this.rewardedAd,
    super.key,
  });

  final AppSettings settings;
  final RewardedTestAd? rewardedAd;

  @override
  State<SurvivalScreen> createState() => _SurvivalScreenState();
}

class _SurvivalScreenState extends State<SurvivalScreen>
    with WidgetsBindingObserver {
  final HighScoreStore _highScoreStore = HighScoreStore();
  final Set<LogicalKeyboardKey> _pressedKeys = {};
  final FocusNode _focusNode = FocusNode(debugLabel: 'survival-screen');
  Timer? _hudTimer;
  Vector2 _touchDirection = Vector2.zero();
  int _highScore = 0;
  late final SurvivorGame _game = SurvivorGame(
    soundVolume: widget.settings.soundEnabled
        ? widget.settings.volume / 100
        : 0,
    onGameOver: (score) {
      unawaited(_recordHighScore(score));
    },
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (lifecycle != null && lifecycle != AppLifecycleState.resumed) {
      _pauseGame();
    }
    unawaited(_loadHighScore());
    _hudTimer = Timer.periodic(const Duration(milliseconds: 120), (_) {
      if (!mounted) return;
      // Rebuild the Flutter overlay only when something it displays changed.
      final signature = _hudSignature();
      if (signature == _lastHudSignature) return;
      _lastHudSignature = signature;
      setState(() {});
    });
  }

  Object? _lastHudSignature;

  Object _hudSignature() => (
    _formatTime(_game.elapsed),
    _game.score,
    _game.kills,
    _game.health,
    _game.maxHealth,
    _game.isGameOver,
    _game.isChoosingUpgrade,
    _game.isBossAlive,
    _game.bossHealthFraction,
    _game.bossBurnDamageFraction,
    _game.equippedActiveItem,
    _game.stopwatchLevel,
    _game.dashBootsLevel,
    _game.isStopwatchActive,
    _game.isDashActive,
    _game.stopwatchRemaining.ceil(),
    (_game.dashRemaining * 10).ceil(),
    _game.stopwatchCooldownRemaining.ceil(),
    _game.dashCooldownRemaining.ceil(),
    _game.canContinueAfterRewardedAd,
  );

  Future<void> _loadHighScore() async {
    final highScore = await _highScoreStore.load();
    if (mounted) {
      setState(() => _highScore = math.max(_highScore, highScore));
    }
  }

  Future<void> _recordHighScore(int score) async {
    final highScore = await _highScoreStore.record(score);
    if (mounted) setState(() => _highScore = highScore);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _hudTimer?.cancel();
    _focusNode.dispose();
    super.dispose();
  }

  KeyEventResult _handleKey(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent &&
        event.logicalKey == LogicalKeyboardKey.escape) {
      if (_game.isPaused) {
        _resumeGame();
      } else if (!_game.isGameOver) {
        _pauseGame();
      }
      return KeyEventResult.handled;
    }
    if (_game.isPaused) return KeyEventResult.handled;
    if (event is KeyDownEvent || event is KeyRepeatEvent) {
      _pressedKeys.add(event.logicalKey);
    } else if (event is KeyUpEvent) {
      _pressedKeys.remove(event.logicalKey);
    }

    if (event is KeyDownEvent && event.logicalKey == LogicalKeyboardKey.keyE) {
      _game.activateActiveItem();
    }

    _syncMovement();
    return KeyEventResult.handled;
  }

  void _syncMovement() {
    var x = _touchDirection.x;
    var y = _touchDirection.y;
    if (_pressedKeys.any(_isLeft)) x -= 1;
    if (_pressedKeys.any(_isRight)) x += 1;
    if (_pressedKeys.any(_isUp)) y -= 1;
    if (_pressedKeys.any(_isDown)) y += 1;

    final length = math.sqrt(x * x + y * y);
    _game.setMovement(
      length > 0
          ? SurvivorGame.worldMovementFromScreen(
              Vector2(x / length, y / length),
            )
          : Vector2.zero(),
    );
  }

  bool _isLeft(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.keyA || key == LogicalKeyboardKey.arrowLeft;

  bool _isRight(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.keyD || key == LogicalKeyboardKey.arrowRight;

  bool _isUp(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.keyW || key == LogicalKeyboardKey.arrowUp;

  bool _isDown(LogicalKeyboardKey key) =>
      key == LogicalKeyboardKey.keyS || key == LogicalKeyboardKey.arrowDown;

  void _onJoystickChanged(Vector2 direction) {
    if (_game.isPaused) return;
    _touchDirection = direction;
    _syncMovement();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && !_game.isGameOver) {
      _pauseGame();
    }
  }

  void _pauseGame() {
    if (_game.isPaused) return;
    _pressedKeys.clear();
    _touchDirection = Vector2.zero();
    _game.setMovement(Vector2.zero());
    _game.pauseGame();
    setState(() {});
  }

  void _resumeGame() {
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (!_game.isPaused ||
        (lifecycle != null && lifecycle != AppLifecycleState.resumed)) {
      return;
    }
    _game.resumeGame();
    setState(() {});
    _focusNode.requestFocus();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101A18),
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKey,
        onFocusChange: (hasFocus) {
          if (!hasFocus) {
            _pressedKeys.clear();
            _syncMovement();
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            RepaintBoundary(
              child: GameWidget<SurvivorGame>(game: _game, autofocus: false),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),
                    const Spacer(),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final compact = constraints.maxWidth < 640;
                        final controls = Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            if (widget.settings.joystickOnRight)
                              _buildSurvivalStats()
                            else
                              _JoystickPad(
                                key: const ValueKey('movement-joystick'),
                                enabled: !_game.isPaused,
                                onChanged: _onJoystickChanged,
                              ),
                            const Spacer(),
                            if (!compact) _buildActiveAbilitySlot(),
                            if (!compact) const Spacer(),
                            if (widget.settings.joystickOnRight)
                              _JoystickPad(
                                key: const ValueKey('movement-joystick'),
                                enabled: !_game.isPaused,
                                onChanged: _onJoystickChanged,
                              )
                            else
                              _buildSurvivalStats(),
                          ],
                        );
                        if (!compact) return controls;

                        return Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Align(
                              alignment: widget.settings.joystickOnRight
                                  ? Alignment.centerLeft
                                  : Alignment.centerRight,
                              child: _buildActiveAbilitySlot(),
                            ),
                            const SizedBox(height: 10),
                            controls,
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
            if (_game.isChoosingUpgrade)
              UpgradeSelectionOverlay(
                options: _game.upgradeOptions,
                onSelected: _game.chooseUpgrade,
              ),
            if (_game.isBossAlive)
              Positioned(
                top: 76,
                left: 0,
                right: 0,
                child: Center(
                  child: _BossHealthBar(
                    healthFraction: _game.bossHealthFraction,
                    burnDamageFraction: _game.bossBurnDamageFraction,
                  ),
                ),
              ),
            if (_game.isGameOver)
              GameOverOverlay(
                elapsed: _formatTime(_game.elapsed),
                kills: _game.kills,
                score: _game.score,
                highScore: math.max(_highScore, _game.score),
                canContinueAfterRewardedAd: _game.canContinueAfterRewardedAd,
                onWatchAdToContinue: RewardedTestAd.isSupported
                    ? widget.rewardedAd?.show
                    : null,
                onContinue: () {
                  if (_game.continueAfterRewardedAd()) {
                    final lifecycle = WidgetsBinding.instance.lifecycleState;
                    if (lifecycle != null &&
                        lifecycle != AppLifecycleState.resumed) {
                      _pauseGame();
                    }
                    setState(() {});
                    _focusNode.requestFocus();
                  }
                },
                onRestart: () {
                  widget.rewardedAd?.preload();
                  _game.restart();
                  setState(() {});
                  _focusNode.requestFocus();
                },
                onMainMenu: Navigator.of(context).canPop()
                    ? () => Navigator.of(context).pop()
                    : null,
              ),
            if (_game.isPaused)
              _PauseOverlay(
                onResume: _resumeGame,
                onMainMenu: Navigator.of(context).canPop()
                    ? () => Navigator.of(context).pop()
                    : null,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (Navigator.of(context).canPop())
          IconButton(
            onPressed: () => Navigator.of(context).pop(),
            tooltip: 'Return to main menu (ends run)',
            icon: const Icon(Icons.arrow_back, color: Color(0xFFE7B85C)),
            iconSize: 25,
            constraints: const BoxConstraints(minWidth: 25, minHeight: 25),
            padding: EdgeInsets.zero,
          )
        else
          const Icon(
            Icons.nightlight_round,
            color: Color(0xFFE7B85C),
            size: 25,
          ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'NIGHTFALL',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Color(0xFFF3E7CE),
                  fontSize: 18,
                  letterSpacing: 4,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                'THE HOLLOW WOODS',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.53),
                  fontSize: 9,
                  letterSpacing: 2,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        _headerStat('TIME', _formatTime(_game.elapsed)),
        const SizedBox(width: 8),
        _headerStat('SCORE', '${_game.score}'),
        const SizedBox(width: 8),
        _headerStat('SOULS', '${_game.kills}'),
        const SizedBox(width: 4),
        IconButton(
          onPressed: _game.isGameOver ? null : _pauseGame,
          tooltip: 'Pause game',
          icon: const Icon(Icons.pause, color: Color(0xFFE7B85C)),
          constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
          padding: EdgeInsets.zero,
        ),
      ],
    );
  }

  Widget _headerStat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.48),
            fontSize: 9,
            letterSpacing: 1.8,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: const TextStyle(
            color: Color(0xFFF3E7CE),
            fontSize: 19,
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }

  Widget _buildSurvivalStats() {
    return SizedBox(
      width: 176,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            'HEALTH  ${_game.health.toStringAsFixed(0)}/${_game.maxHealth.toStringAsFixed(0)}',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
              fontSize: 9,
              letterSpacing: 1.7,
            ),
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              key: const ValueKey('player-health'),
              value: _game.health / _game.maxHealth,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.12),
              color: const Color(0xFFE16A67),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'WASD / ARROWS TO MOVE',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.45),
              fontSize: 8,
              letterSpacing: 1.1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveAbilitySlot() {
    final equippedItem = _game.equippedActiveItem;
    final title = switch (equippedItem) {
      ActiveItem.stopwatch => 'STOPWATCH  ${_game.stopwatchLevel}/3',
      ActiveItem.dashBoots => 'DASH BOOTS  ${_game.dashBootsLevel}',
      null => 'ACTIVE ITEM',
    };
    final icon = switch (equippedItem) {
      ActiveItem.stopwatch => Icons.hourglass_bottom,
      ActiveItem.dashBoots => Icons.directions_run,
      null => Icons.inventory_2_outlined,
    };
    final label = switch (equippedItem) {
      ActiveItem.stopwatch when _game.isStopwatchActive =>
        'ACTIVE ${_game.stopwatchRemaining.ceil()}s',
      ActiveItem.dashBoots when _game.isDashActive =>
        'ROLLING ${_game.dashRemaining.toStringAsFixed(1)}s',
      ActiveItem.stopwatch when _game.stopwatchCooldownRemaining > 0 =>
        'READY IN ${_game.stopwatchCooldownRemaining.ceil()}s',
      ActiveItem.dashBoots when _game.dashCooldownRemaining > 0 =>
        'READY IN ${_game.dashCooldownRemaining.ceil()}s',
      null => 'FIND IN CHEST',
      _ => 'ACTIVATE · E',
    };

    return Container(
      width: 176,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xCC1A2420),
        border: Border.all(color: const Color(0xFF786344)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(icon, color: Color(0xFFE7B85C), size: 19),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFFF3E7CE),
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          FilledButton.tonal(
            onPressed: _game.canActivateActiveItem
                ? _game.activateActiveItem
                : null,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              visualDensity: VisualDensity.compact,
            ),
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(fontSize: 10, letterSpacing: 0.4),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(double seconds) {
    final total = seconds.floor();
    final minutes = (total ~/ 60).toString().padLeft(2, '0');
    final remainder = (total % 60).toString().padLeft(2, '0');
    return '$minutes:$remainder';
  }
}

class _PauseOverlay extends StatelessWidget {
  const _PauseOverlay({required this.onResume, required this.onMainMenu});

  final VoidCallback onResume;
  final VoidCallback? onMainMenu;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xD90C120F),
      child: Center(
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1A2420),
            border: Border.all(color: const Color(0xFFE7B85C), width: 2),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'PAUSED',
                style: TextStyle(
                  color: Color(0xFFF3E7CE),
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 2.5,
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(onPressed: onResume, child: const Text('RESUME')),
              if (onMainMenu != null)
                TextButton(
                  onPressed: onMainMenu,
                  child: const Text('MAIN MENU'),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BossHealthBar extends StatelessWidget {
  const _BossHealthBar({
    required this.healthFraction,
    required this.burnDamageFraction,
  });

  final double healthFraction;
  final double burnDamageFraction;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xDD1A2420),
        border: Border.all(color: const Color(0xFF9A5A4A)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        children: [
          const Text(
            'THE HOLLOW WARDEN',
            style: TextStyle(
              color: Color(0xFFF3E7CE),
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LayoutBuilder(
              builder: (context, constraints) => SizedBox(
                height: 8,
                child: Stack(
                  children: [
                    LinearProgressIndicator(
                      value: healthFraction,
                      minHeight: 8,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      color: const Color(0xFFD9545E),
                    ),
                    if (burnDamageFraction > 0)
                      Positioned(
                        left:
                            constraints.maxWidth *
                            (healthFraction - burnDamageFraction),
                        width: constraints.maxWidth * burnDamageFraction,
                        top: 0,
                        bottom: 0,
                        child: const ColoredBox(
                          key: ValueKey('boss-burn-damage'),
                          color: Colors.white,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class GameOverOverlay extends StatefulWidget {
  const GameOverOverlay({
    required this.elapsed,
    required this.kills,
    required this.score,
    required this.highScore,
    required this.canContinueAfterRewardedAd,
    required this.onContinue,
    required this.onRestart,
    this.onWatchAdToContinue,
    this.onMainMenu,
    super.key,
  });

  final String elapsed;
  final int kills;
  final int score;
  final int highScore;
  final bool canContinueAfterRewardedAd;
  final Future<bool> Function()? onWatchAdToContinue;
  final VoidCallback onContinue;
  final VoidCallback onRestart;
  final VoidCallback? onMainMenu;

  @override
  State<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends State<GameOverOverlay> {
  bool _isWatchingAd = false;
  String? _adStatusMessage;

  Future<void> _watchAdToContinue() async {
    final showRewardedAd = widget.onWatchAdToContinue;
    if (_isWatchingAd ||
        !widget.canContinueAfterRewardedAd ||
        showRewardedAd == null) {
      return;
    }

    setState(() {
      _isWatchingAd = true;
      _adStatusMessage = null;
    });

    try {
      final rewardEarned = await showRewardedAd();
      if (!mounted) return;
      if (rewardEarned) {
        setState(() => _isWatchingAd = false);
        widget.onContinue();
        return;
      }
      setState(() {
        _isWatchingAd = false;
        _adStatusMessage = 'The ad was not completed; your run is unchanged.';
      });
    } catch (error, stackTrace) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'rewarded ad continue',
          context: ErrorDescription('while showing a rewarded ad'),
        ),
      );
      if (!mounted) return;
      setState(() {
        _isWatchingAd = false;
        _adStatusMessage = 'The ad could not be shown. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isWatchingAd,
      child: ColoredBox(
        color: const Color(0xC9101714),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A2420),
                  border: Border.all(color: const Color(0xFF9A5A4A), width: 2),
                  borderRadius: BorderRadius.circular(18),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x88000000),
                      blurRadius: 32,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.nightlight_round,
                      color: Color(0xFFE7B85C),
                      size: 34,
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'THE NIGHT CLAIMS YOU',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Color(0xFFF3E7CE),
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Survived ${widget.elapsed}  ·  ${widget.kills} souls',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _ScoreResult(label: 'SCORE', value: widget.score),
                        const SizedBox(width: 36),
                        _ScoreResult(
                          label: 'HIGH SCORE',
                          value: widget.highScore,
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    if (widget.onWatchAdToContinue != null)
                      const Text('ANDROID TEST AD'),
                    FilledButton.icon(
                      onPressed:
                          _isWatchingAd ||
                              !widget.canContinueAfterRewardedAd ||
                              widget.onWatchAdToContinue == null
                          ? null
                          : _watchAdToContinue,
                      icon: _isWatchingAd
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.play_circle_outline),
                      label: Text(
                        _isWatchingAd
                            ? 'LOADING OR WATCHING TEST AD…'
                            : 'WATCH TEST AD TO CONTINUE',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _adStatusMessage ??
                          (!widget.canContinueAfterRewardedAd
                              ? 'YOUR REWARDED CONTINUE HAS BEEN USED'
                              : widget.onWatchAdToContinue == null
                              ? 'TEST ADS ARE AVAILABLE ON ANDROID ONLY'
                              : 'RETURN WITH HALF HEALTH AND 10 SECONDS OF PROTECTION'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.55),
                        fontSize: 10,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _isWatchingAd ? null : widget.onRestart,
                      child: const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 8,
                        ),
                        child: Text('RISE AGAIN'),
                      ),
                    ),
                    if (widget.onMainMenu != null)
                      TextButton(
                        onPressed: _isWatchingAd ? null : widget.onMainMenu,
                        child: const Text('MAIN MENU'),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class UpgradeSelectionOverlay extends StatelessWidget {
  const UpgradeSelectionOverlay({
    required this.options,
    required this.onSelected,
    super.key,
  });

  final List<UpgradeOption> options;
  final ValueChanged<UpgradeType> onSelected;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xD90C120F),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 850),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: const Color(0xFF1A2420),
                border: Border.all(color: const Color(0xFFE7B85C), width: 2),
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x99000000),
                    blurRadius: 32,
                    offset: Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.inventory_2,
                    color: Color(0xFFE7B85C),
                    size: 38,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'A HAUNTED CACHE',
                    style: TextStyle(
                      color: Color(0xFFF3E7CE),
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'The woods offer a gift. Choose wisely.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 14,
                    runSpacing: 14,
                    children: [
                      for (final option in options)
                        _UpgradeChest(
                          option: option,
                          onTap: () => onSelected(option.type),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UpgradeChest extends StatelessWidget {
  const _UpgradeChest({required this.option, required this.onTap});

  final UpgradeOption option;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 230,
      child: Material(
        color: const Color(0xFF26342C),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          key: ValueKey(option.type),
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 190),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF596B55)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.inventory_2,
                  color: Color(0xFFD8A94F),
                  size: 42,
                ),
                const SizedBox(height: 12),
                Text(
                  option.title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFFF3E7CE),
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  option.description,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.68),
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ScoreResult extends StatelessWidget {
  const _ScoreResult({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 10,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$value',
          style: const TextStyle(
            color: Color(0xFFE7B85C),
            fontSize: 25,
            fontWeight: FontWeight.w800,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _JoystickPad extends StatefulWidget {
  const _JoystickPad({required this.onChanged, this.enabled = true, super.key});

  final ValueChanged<Vector2> onChanged;
  final bool enabled;

  @override
  State<_JoystickPad> createState() => _JoystickPadState();
}

class _JoystickPadState extends State<_JoystickPad> {
  Offset _knob = Offset.zero;
  static const double _radius = 45;

  @override
  void didUpdateWidget(covariant _JoystickPad oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled) _knob = Offset.zero;
  }

  void _update(Offset position) {
    if (!widget.enabled) return;
    var delta = position - const Offset(58, 58);
    if (delta.distance > _radius) {
      delta = Offset.fromDirection(delta.direction, _radius);
    }
    setState(() => _knob = delta);
    widget.onChanged(Vector2(delta.dx / _radius, delta.dy / _radius));
  }

  void _release() {
    setState(() => _knob = Offset.zero);
    widget.onChanged(Vector2.zero());
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Movement joystick',
      child: GestureDetector(
        onPanStart: (details) => _update(details.localPosition),
        onPanUpdate: (details) => _update(details.localPosition),
        onPanEnd: (_) => _release(),
        onPanCancel: _release,
        child: SizedBox(
          width: 116,
          height: 116,
          child: CustomPaint(painter: _JoystickPainter(_knob)),
        ),
      ),
    );
  }
}

class _JoystickPainter extends CustomPainter {
  const _JoystickPainter(this.knob);

  final Offset knob;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    canvas.drawCircle(center, 56, Paint()..color = const Color(0x88404D43));
    canvas.drawCircle(
      center,
      45,
      Paint()
        ..color = const Color(0x336F7D6E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    canvas.drawCircle(
      center + knob,
      21,
      Paint()..color = const Color(0xDDD9C49C),
    );
    canvas.drawCircle(
      center + knob,
      21,
      Paint()
        ..color = const Color(0x55FFFFFF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(_JoystickPainter oldDelegate) => oldDelegate.knob != knob;
}
