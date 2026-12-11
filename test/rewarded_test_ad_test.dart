import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
// The plugin exposes its test channel through this internal API.
// ignore: implementation_imports
import 'package:google_mobile_ads/src/ad_instance_manager.dart';

import 'package:fiery_vampires/rewarded_test_ad.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Completer<RewardedAd> requested;
  late Completer<void> shown;
  late List<String> calls;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    instanceManager = AdInstanceManager('plugins.flutter.io/google_mobile_ads');
    requested = Completer<RewardedAd>();
    shown = Completer<void>();
    calls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(instanceManager.channel, (call) async {
          calls.add(call.method);
          switch (call.method) {
            case 'MobileAds#initialize':
              return InitializationStatus({});
            case 'loadRewardedAd':
              expectSync(
                call.arguments['adUnitId'],
                'ca-app-pub-3940256099942544/5224354917',
              );
              requested.complete(
                instanceManager.adFor(call.arguments['adId'] as int)
                    as RewardedAd,
              );
              return null;
            case 'showAdWithoutView':
              shown.complete();
              return null;
            case 'disposeAd':
            case '_init':
              return null;
            default:
              throw StateError('Unexpected ad method: ${call.method}');
          }
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(instanceManager.channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  for (final earnedReward in [true, false]) {
    test('returns $earnedReward when the test ad is dismissed', () async {
      final result = RewardedTestAd().show();
      final ad = await requested.future;
      ad.rewardedAdLoadCallback.onAdLoaded(ad);
      await shown.future;
      if (earnedReward) {
        ad.onUserEarnedRewardCallback!(ad, RewardItem(1, 'continue'));
      }
      ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);

      expect(await result, earnedReward);
      expect(calls, contains('disposeAd'));
    });
  }

  test(
    'preloads once and shows the cached ad without another request',
    () async {
      final service = RewardedTestAd();
      service.preload();
      service.preload();
      final ad = await requested.future;
      ad.rewardedAdLoadCallback.onAdLoaded(ad);
      await Future<void>.delayed(Duration.zero);

      final result = service.show();
      await shown.future;
      expect(calls.where((call) => call == 'loadRewardedAd'), hasLength(1));
      ad.onUserEarnedRewardCallback!(ad, RewardItem(1, 'continue'));
      ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);
      expect(await result, isTrue);
      service.dispose();
    },
  );

  test(
    'disposes an ad that finishes loading after the menu is closed',
    () async {
      final service = RewardedTestAd();
      service.preload();
      final ad = await requested.future;
      service.dispose();
      ad.rewardedAdLoadCallback.onAdLoaded(ad);
      await Future<void>.delayed(Duration.zero);
      expect(calls, contains('disposeAd'));
      expect(calls, isNot(contains('showAdWithoutView')));
    },
  );

  test('retries a failed preload when the player chooses to watch', () async {
    final service = RewardedTestAd();
    service.preload();
    final failedAd = await requested.future;
    requested = Completer<RewardedAd>();
    // ignore: invalid_use_of_protected_member
    failedAd.rewardedAdLoadCallback.onAdFailedToLoad(
      LoadAdError(1, 'test', 'offline', null),
    );
    await Future<void>.delayed(Duration.zero);

    final result = service.show();
    final ad = await requested.future;
    ad.rewardedAdLoadCallback.onAdLoaded(ad);
    await shown.future;
    ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);
    expect(await result, isFalse);
    expect(calls.where((call) => call == 'loadRewardedAd'), hasLength(2));
    service.dispose();
  });

  test('reports an ad show failure without granting a reward', () async {
    final result = RewardedTestAd().show();
    final expectation = expectLater(result, throwsStateError);
    final ad = await requested.future;
    ad.rewardedAdLoadCallback.onAdLoaded(ad);
    await shown.future;
    // ignore: invalid_use_of_protected_member
    final error = AdError(1, 'test', 'show failed');
    ad.fullScreenContentCallback!.onAdFailedToShowFullScreenContent!(ad, error);
    await expectation;
    expect(calls, contains('disposeAd'));
  });

  test('reports a load failure without showing an ad', () async {
    final result = RewardedTestAd().show();
    final expectation = expectLater(result, throwsStateError);
    final ad = await requested.future;
    // ignore: invalid_use_of_protected_member
    ad.rewardedAdLoadCallback.onAdFailedToLoad(
      LoadAdError(1, 'test', 'offline', null),
    );
    await expectation;
    expect(calls, isNot(contains('showAdWithoutView')));
  });

  test('preserves rewards when the ad starts slowly', () async {
    var adLoaded = false;
    await runZoned(
      () async {
        var completed = false;
        final result = RewardedTestAd().show();
        result.then<void>(
          (_) => completed = true,
          onError: (Object error) => completed = true,
        );
        final ad = await requested.future;
        adLoaded = true;
        ad.rewardedAdLoadCallback.onAdLoaded(ad);
        await shown.future;
        await Future<void>.delayed(const Duration(milliseconds: 50));
        expect(completed, isFalse);

        ad.onUserEarnedRewardCallback!(ad, RewardItem(1, 'continue'));
        ad.fullScreenContentCallback!.onAdDismissedFullScreenContent!(ad);
        expect(await result, isTrue);
      },
      zoneSpecification: ZoneSpecification(
        createTimer: (self, parent, zone, duration, callback) {
          // Accelerate a show watchdog without affecting the earlier load.
          if (adLoaded && duration == const Duration(seconds: 30)) {
            return parent.createTimer(zone, Duration.zero, callback);
          }
          return parent.createTimer(zone, duration, callback);
        },
      ),
    );
  });
}
