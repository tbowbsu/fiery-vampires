import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class RewardedTestAd {
  static const _androidAdUnitId = 'ca-app-pub-3940256099942544/5224354917';
  static const _loadTimeout = Duration(seconds: 30);
  static const _maxAdAge = Duration(minutes: 55);

  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  RewardedAd? _ad;
  DateTime? _loadedAt;
  Future<RewardedAd>? _loading;
  final Completer<void> _closed = Completer<void>();
  bool _disposed = false;
  bool _showing = false;

  void preload() {
    if (!isSupported || _disposed || _showing) return;
    unawaited(
      _getAd().then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('Rewarded test ad preload failed: $error');
        },
      ),
    );
  }

  Future<RewardedAd> _getAd() {
    if (_disposed) {
      return Future.error(StateError('Rewarded test ad has been disposed.'));
    }
    final ad = _ad;
    if (ad != null) {
      if (DateTime.now().difference(_loadedAt!) < _maxAdAge) {
        return Future.value(ad);
      }
      _ad = null;
      _loadedAt = null;
      unawaited(ad.dispose());
    }
    return _loading ??= _load();
  }

  Future<RewardedAd> _load() async {
    try {
      return await _loadAd();
    } finally {
      _loading = null;
    }
  }

  Future<RewardedAd> _loadAd() async {
    if (!isSupported) {
      throw UnsupportedError('Rewarded test ads are only supported on Android.');
    }

    await _wait(MobileAds.instance.initialize());
    if (_disposed) {
      throw StateError('Rewarded test ad has been disposed.');
    }
    final loaded = Completer<RewardedAd>();
    var loadExpired = false;
    unawaited(
      RewardedAd.load(
        adUnitId: _androidAdUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            if (loadExpired || loaded.isCompleted || _disposed) {
              unawaited(ad.dispose());
              if (!loaded.isCompleted && !loadExpired) {
                loaded.completeError(
                  StateError('Rewarded test ad has been disposed.'),
                );
              }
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

    final RewardedAd ad;
    try {
      ad = await _wait(loaded.future);
    } finally {
      loadExpired = true;
    }
    if (_disposed) {
      unawaited(ad.dispose());
      throw StateError('Rewarded test ad has been disposed.');
    }
    _ad = ad;
    _loadedAt = DateTime.now();
    return ad;
  }

  Future<T> _wait<T>(Future<T> operation) {
    final result = Completer<T>();
    final timer = Timer(_loadTimeout, () {
      if (!result.isCompleted) {
        result.completeError(TimeoutException('Timed out loading the test ad.'));
      }
    });
    operation.then(
      (value) {
        if (!result.isCompleted) result.complete(value);
      },
      onError: (Object error, StackTrace stackTrace) {
        if (!result.isCompleted) result.completeError(error, stackTrace);
      },
    );
    _closed.future.then((_) {
      if (!result.isCompleted) {
        result.completeError(StateError('Rewarded test ad has been disposed.'));
      }
    });
    return result.future.whenComplete(timer.cancel);
  }

  Future<bool> show() async {
    if (_showing) throw StateError('A rewarded test ad is already in progress.');
    _showing = true;
    try {
      return await _show();
    } finally {
      _showing = false;
    }
  }

  Future<bool> _show() async {
    final ad = await _getAd();
    if (_disposed) throw StateError('Rewarded test ad has been disposed.');
    _ad = null;
    _loadedAt = null;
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

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _closed.complete();
    final ad = _ad;
    _ad = null;
    _loadedAt = null;
    if (ad != null) unawaited(ad.dispose());
  }
}
