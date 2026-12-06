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

  testWidgets('shows the survival game and movement controls', (tester) async {
    await tester.pumpWidget(const VampireSurvivorsApp());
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
    await tester.pumpWidget(const VampireSurvivorsApp());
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
