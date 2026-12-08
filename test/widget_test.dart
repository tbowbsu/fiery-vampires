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
    expect(find.byIcon(Icons.favorite), findsNWidgets(3));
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

  testWidgets('shows the ad slot and restart action on the death overlay', (
    tester,
  ) async {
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
    expect(find.text('AD GOES HERE'), findsOneWidget);
    expect(find.text('Survived 01:23  ·  12 souls'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
    expect(find.text('300'), findsOneWidget);
    expect(find.text('WATCH AD TO CONTINUE'), findsOneWidget);

    await tester.tap(find.text('WATCH AD TO CONTINUE'));
    await tester.pumpAndSettle();
    expect(watchedAd, isTrue);
    expect(continued, isTrue);

    await tester.tap(find.text('RISE AGAIN'));
    expect(restarted, isTrue);
    await tester.ensureVisible(find.text('MAIN MENU'));
    await tester.tap(find.text('MAIN MENU'));
    expect(returnedToMenu, isTrue);
  });

  testWidgets('disables rewarded continue until an ad provider is connected', (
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

    expect(find.text('REWARDED ADS ARE NOT CONNECTED YET'), findsOneWidget);
    final continueButton = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'WATCH AD TO CONTINUE'),
    );
    expect(continueButton.onPressed, isNull);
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
