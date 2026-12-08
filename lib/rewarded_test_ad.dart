import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class RewardedTestAd {
  static const _androidAdUnitId = 'ca-app-pub-3940256099942544/5224354917';

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<bool> show() async {
    if (!isSupported) {
      throw UnsupportedError('Rewarded test ads are only supported on Android.');
    }

    await MobileAds.instance.initialize();
    final loaded = Completer<RewardedAd>();
    var loadExpired = false;
    unawaited(
      RewardedAd.load(
        adUnitId: _androidAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            if (loadExpired || loaded.isCompleted) {
              unawaited(ad.dispose());
            } else {
              loaded.complete(ad);
            }
          },
          onAdFailedToLoad: (error) {
            if (!loadExpired && !loaded.isCompleted) {
              loaded.completeError(StateError('Failed to load test ad: $error'));
            }
          },
        ),
      ).catchError((Object error, StackTrace stackTrace) {
        if (!loaded.isCompleted && !loadExpired) {
          loaded.completeError(error, stackTrace);
        }
      }),
    );

    final ad = await loaded.future.timeout(
      const Duration(seconds: 30),
      onTimeout: () {
        loadExpired = true;
        throw TimeoutException('Timed out loading the rewarded test ad.');
      },
    );
    final result = Completer<bool>();
    var rewardEarned = false;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        unawaited(ad.dispose());
        if (!result.isCompleted) result.complete(rewardEarned);
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        unawaited(ad.dispose());
        if (!result.isCompleted) {
          result.completeError(StateError('Failed to show test ad: $error'));
        }
      },
    );
    unawaited(
      ad.show(onUserEarnedReward: (_, _) => rewardEarned = true).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        unawaited(ad.dispose());
        if (!result.isCompleted) result.completeError(error, stackTrace);
      }),
    );
    return result.future;
  }
}
