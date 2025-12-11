import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdMobService {
  AdMobService._internal();
  static final AdMobService _instance = AdMobService._internal();
  factory AdMobService() => _instance;

  static Future<InitializationStatus> initialize() {
    return MobileAds.instance.initialize();
  }

  final bool _useTestAds = true;

  String get _rewardedAdUnitId => _useTestAds
      ? 'ca-app-pub-3940256099942544/5224354917'
      : 'ca-app-pub-1070148813268065/3484526248';

  RewardedAd? _rewardedAd;
  bool _isLoading = false;

  bool get isRewardedAdLoaded => _rewardedAd != null;

  Future<void> loadRewardedAd() async {
    if (_isLoading || _rewardedAd != null) return;
    _isLoading = true;

    await RewardedAd.load(
      adUnitId: _rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          _isLoading = false;
        },
        onAdFailedToLoad: (err) {
          _rewardedAd = null;
          _isLoading = false;
        },
      ),
    );
  }

  void showRewardedAd({
    required VoidCallback onRewardEarned,
    required VoidCallback onAdFailedOrDismissed,
    VoidCallback? onAdClosedAfterReward,
  }) {
    final ad = _rewardedAd;
    if (ad == null) {
      loadRewardedAd();
      onAdFailedOrDismissed();
      return;
    }

    _rewardedAd = null;
    var hasRewarded = false;
    var completed = false;

    void complete(bool rewarded) {
      if (completed) return;
      completed = true;
      if (rewarded) {
        onRewardEarned();
      } else {
        onAdFailedOrDismissed();
      }
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        if (hasRewarded) {
          onAdClosedAfterReward?.call();
        } else {
          complete(false);
        }
        loadRewardedAd();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        complete(false);
        loadRewardedAd();
      },
    );

    ad.show(
      onUserEarnedReward: (_, __) {
        hasRewarded = true;
        complete(true);
      },
    );
  }
}
