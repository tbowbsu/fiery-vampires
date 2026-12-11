import 'dart:async';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fiery_vampires/main.dart';
import 'package:fiery_vampires/survivor_game.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('starts a new game from the menu and returns to it', (
    tester,
  ) async {
    await tester.pumpWidget(const VampireSurvivorsApp());
    await tester.pumpAndSettle();
    expect(find.text('START GAME'), findsOneWidget);
    expect(find.byType(SurvivalScreen), findsNothing);

    await tester.tap(find.text('START GAME'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byType(SurvivalScreen), findsOneWidget);
    final firstGame = tester
        .widget<GameWidget<SurvivorGame>>(find.byType(GameWidget<SurvivorGame>))
        .game;

    await tester.tap(find.byTooltip('Return to main menu (ends run)'));
    await tester.pump();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('START GAME'), findsOneWidget);
    expect(find.byType(SurvivalScreen), findsNothing);

    await tester.tap(find.text('START GAME'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final secondGame = tester
        .widget<GameWidget<SurvivorGame>>(find.byType(GameWidget<SurvivorGame>))
        .game;
    expect(secondGame, isNot(same(firstGame)));

    await tester.tap(find.byTooltip('Pause game'));
    await tester.pump();
    await tester.tap(find.text('MAIN MENU'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('START GAME'), findsOneWidget);
  });

  testWidgets('persists settings and applies them to new games', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const VampireSurvivorsApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('SETTINGS'));
    await tester.pumpAndSettle();

    for (var i = 0; i < 3; i++) {
      await tester.tap(find.byTooltip('Decrease volume'));
      await tester.pumpAndSettle();
    }
    expect(find.text('70%'), findsOneWidget);
    await tester.tap(find.text('Sound effects'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Right-side joystick'));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    tester.view.physicalSize = const Size(600, 800);
    await tester.pump();
    await tester.tap(find.text('START GAME'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    var game = tester
        .widget<GameWidget<SurvivorGame>>(find.byType(GameWidget<SurvivorGame>))
        .game!;
    expect(game.soundVolume, 0);
    expect(
      tester.getCenter(find.byKey(const ValueKey('movement-joystick'))).dx,
      greaterThan(tester.getCenter(find.text('WASD / ARROWS TO MOVE')).dx),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpWidget(const VampireSurvivorsApp());
    await tester.pumpAndSettle();
    await tester.tap(find.text('SETTINGS'));
    await tester.pumpAndSettle();
    expect(find.text('70%'), findsOneWidget);
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Sound effects'),
          )
          .value,
      isFalse,
    );
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Right-side joystick'),
          )
          .value,
      isTrue,
    );

    await tester.tap(find.text('Sound effects'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.text('START GAME'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    game = tester
        .widget<GameWidget<SurvivorGame>>(find.byType(GameWidget<SurvivorGame>))
        .game!;
    expect(game.soundVolume, 0.7);
    expect(
      tester.getCenter(find.byKey(const ValueKey('movement-joystick'))).dx,
      greaterThan(tester.getCenter(find.text('WASD / ARROWS TO MOVE')).dx),
    );
  });

  testWidgets('shows the survival game and movement controls', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SurvivalScreen()));
    await tester.pump();

    expect(find.text('NIGHTFALL'), findsOneWidget);
    expect(find.text('THE HOLLOW WOODS'), findsOneWidget);
    expect(find.text('WASD / ARROWS TO MOVE'), findsOneWidget);
    expect(find.text('FIND IN CHEST'), findsOneWidget);
    expect(find.byKey(const ValueKey('player-health')), findsOneWidget);
    final game = tester
        .widget<GameWidget<SurvivorGame>>(find.byType(GameWidget<SurvivorGame>))
        .game!;
    expect(game.tryDamagePlayer(50), isTrue);
    await tester.pump(const Duration(milliseconds: 121));
    expect(
      tester
          .widget<LinearProgressIndicator>(
            find.byKey(const ValueKey('player-health')),
          )
          .value,
      0.5,
    );
  });

  testWidgets('keeps keyboard focus on the survival screen for movement', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: SurvivalScreen()));
    await tester.pump();

    expect(FocusManager.instance.primaryFocus?.debugLabel, 'survival-screen');
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
  });

  testWidgets('Escape pauses and resumes the game', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SurvivalScreen()));
    await tester.pump();
    final game = tester
        .widget<GameWidget<SurvivorGame>>(find.byType(GameWidget<SurvivorGame>))
        .game!;

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(game.isPaused, isTrue);
    expect(find.text('PAUSED'), findsOneWidget);

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(game.isPaused, isFalse);
    expect(find.text('PAUSED'), findsNothing);
  });

  testWidgets('pause menu freezes the run and clears held movement', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const MaterialApp(home: SurvivalScreen()));
    await tester.pump();
    final game = tester
        .widget<GameWidget<SurvivorGame>>(find.byType(GameWidget<SurvivorGame>))
        .game!;
    await tester.sendKeyDownEvent(LogicalKeyboardKey.keyW);
    await tester.tap(find.byTooltip('Pause game'));
    await tester.pump();
    expect(find.text('PAUSED'), findsOneWidget);
    expect(game.isPaused, isTrue);
    final position = game.playerPosition;
    final elapsed = game.elapsed;
    game.update(5);
    expect(game.elapsed, elapsed);
    expect(game.playerPosition, position);

    await tester.sendKeyUpEvent(LogicalKeyboardKey.keyW);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(game.isPaused, isFalse);
    expect(find.text('PAUSED'), findsNothing);
    game.update(0.1);
    expect(game.playerPosition, position);
  });

  testWidgets('backgrounding pauses until the player manually resumes', (
    tester,
  ) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    addTearDown(() {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });
    await tester.pumpWidget(const MaterialApp(home: SurvivalScreen()));
    await tester.pump();
    final game = tester
        .widget<GameWidget<SurvivorGame>>(find.byType(GameWidget<SurvivorGame>))
        .game!;

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    expect(game.isPaused, isTrue);
    expect(find.text('PAUSED'), findsOneWidget);
    final elapsed = game.elapsed;
    game.update(30);
    expect(game.elapsed, elapsed);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(game.isPaused, isTrue);
    expect(game.paused, isTrue);
    await tester.tap(find.text('RESUME'));
    await tester.pump();
    expect(game.isPaused, isFalse);
    expect(game.paused, isFalse);
    game.update(0.1);
    expect(game.elapsed, greaterThan(elapsed));
  });

  testWidgets('awards a continue after a rewarded test ad', (tester) async {
    var restarted = false;
    var continued = false;
    var watchedAd = false;
    var returnedToMenu = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameOverOverlay(
            elapsed: '01:23',
            kills: 12,
            score: 120,
            highScore: 300,
            canContinueAfterRewardedAd: true,
            onWatchAdToContinue: () async {
              watchedAd = true;
              return true;
            },
            onContinue: () => continued = true,
            onRestart: () => restarted = true,
            onMainMenu: () => returnedToMenu = true,
          ),
        ),
      ),
    );

    expect(find.text('THE NIGHT CLAIMS YOU'), findsOneWidget);
    expect(find.text('ANDROID TEST AD'), findsOneWidget);
    expect(find.text('Survived 01:23  ·  12 souls'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
    expect(find.text('300'), findsOneWidget);
    expect(find.text('WATCH TEST AD TO CONTINUE'), findsOneWidget);

    await tester.tap(find.text('WATCH TEST AD TO CONTINUE'));
    await tester.pumpAndSettle();
    expect(watchedAd, isTrue);
    expect(continued, isTrue);

    await tester.tap(find.text('RISE AGAIN'));
    expect(restarted, isTrue);
    await tester.ensureVisible(find.text('MAIN MENU'));
    await tester.tap(find.text('MAIN MENU'));
    expect(returnedToMenu, isTrue);
  });

  testWidgets('disables rewarded test ads on unsupported platforms', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameOverOverlay(
            elapsed: '00:10',
            kills: 1,
            score: 10,
            highScore: 10,
            canContinueAfterRewardedAd: true,
            onContinue: () {},
            onRestart: () {},
          ),
        ),
      ),
    );

    expect(find.text('TEST ADS ARE AVAILABLE ON ANDROID ONLY'), findsOneWidget);
    final continueButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'WATCH TEST AD TO CONTINUE'),
    );
    expect(continueButton.onPressed, isNull);
  });

  testWidgets('keeps the run unchanged when a test ad earns no reward', (
    tester,
  ) async {
    final ad = Completer<bool>();
    var continued = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameOverOverlay(
            elapsed: '00:10',
            kills: 1,
            score: 100,
            highScore: 100,
            canContinueAfterRewardedAd: true,
            onWatchAdToContinue: () => ad.future,
            onContinue: () => continued = true,
            onRestart: () {},
            onMainMenu: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('WATCH TEST AD TO CONTINUE'));
    await tester.pump();
    expect(find.text('LOADING OR WATCHING TEST AD…'), findsOneWidget);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'RISE AGAIN'))
          .onPressed,
      isNull,
    );
    expect(
      tester
          .widget<TextButton>(find.widgetWithText(TextButton, 'MAIN MENU'))
          .onPressed,
      isNull,
    );
    ad.complete(false);
    await tester.pumpAndSettle();
    expect(continued, isFalse);
    expect(
      find.text('The ad was not completed; your run is unchanged.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'WATCH TEST AD TO CONTINUE'),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('reports an ad error and allows retrying', (tester) async {
    final oldOnError = FlutterError.onError;
    FlutterErrorDetails? reportedError;
    FlutterError.onError = (details) => reportedError = details;
    addTearDown(() => FlutterError.onError = oldOnError);
    var continued = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: GameOverOverlay(
            elapsed: '00:10',
            kills: 1,
            score: 100,
            highScore: 100,
            canContinueAfterRewardedAd: true,
            onWatchAdToContinue: () async => throw StateError('offline'),
            onContinue: () => continued = true,
            onRestart: () {},
          ),
        ),
      ),
    );

    await tester.tap(find.text('WATCH TEST AD TO CONTINUE'));
    await tester.pumpAndSettle();
    expect(continued, isFalse);
    expect(reportedError?.exception, isA<StateError>());
    expect(
      find.text('The ad could not be shown. Please try again.'),
      findsOneWidget,
    );
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'WATCH TEST AD TO CONTINUE'),
          )
          .onPressed,
      isNotNull,
    );
  });

  testWidgets('offers three upgrade chests and reports the selected choice', (
    tester,
  ) async {
    UpgradeType? selected;
    final options = [
      const UpgradeOption(
        type: UpgradeType.criticalChance,
        title: 'DEADLY PRECISION',
        description: '+25% critical chance.',
      ),
      const UpgradeOption(
        type: UpgradeType.damage,
        title: 'BLOOD FOR POWER',
        description: '+1 projectile damage.',
      ),
      const UpgradeOption(
        type: UpgradeType.orbitingBlades,
        title: 'VESPER ORBIT',
        description: 'Summon a rotating orb.',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UpgradeSelectionOverlay(
            options: options,
            onSelected: (type) => selected = type,
          ),
        ),
      ),
    );

    expect(find.text('A HAUNTED CACHE'), findsOneWidget);
    expect(find.byType(Icon), findsNWidgets(4));
    await tester.tap(find.text('VESPER ORBIT'));
    expect(selected, UpgradeType.orbitingBlades);
  });
}
