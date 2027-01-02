import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paysnap_my/core/config.dart';

/// Persisted frequency cap tracker for restrained post-share/export interstitials.
/// Default policy: >= 5 min cooldown and max 3 impressions per local calendar day.
class InterstitialFrequencyCap {
  static const _lastShownMsKey = 'paysnap_interstitial_last_shown_ms';
  static const _dayKey = 'paysnap_interstitial_day';
  static const _dayCountKey = 'paysnap_interstitial_day_count';

  final Duration cooldown;
  final int dailyCap;
  final DateTime Function() _clock;

  InterstitialFrequencyCap({
    this.cooldown = AppConfig.interstitialCooldown,
    this.dailyCap = AppConfig.interstitialDailyCap,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  static String _dayStamp(DateTime dt) {
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '${dt.year}-$m-$d';
  }

  /// Pure eligibility check used by both runtime gating and unit tests.
  bool isEligible({
    required bool isPro,
    required bool isAdFreePassActive,
    required DateTime now,
    DateTime? lastShownAt,
    required String? storedDay,
    required int storedDayCount,
  }) {
    if (isPro || isAdFreePassActive) return false;
    final today = _dayStamp(now);
    final countToday = (storedDay == today) ? storedDayCount : 0;
    if (countToday >= dailyCap) return false;
    if (lastShownAt != null) {
      final elapsed = now.difference(lastShownAt);
      if (elapsed < cooldown) return false;
    }
    return true;
  }

  Future<bool> canShow({
    required bool isPro,
    required bool isAdFreePassActive,
  }) async {
    if (isPro || isAdFreePassActive) return false;
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = _clock();
      final lastMs = prefs.getInt(_lastShownMsKey);
      final lastShown =
          lastMs != null ? DateTime.fromMillisecondsSinceEpoch(lastMs) : null;
      final storedDay = prefs.getString(_dayKey);
      final storedCount = prefs.getInt(_dayCountKey) ?? 0;
      return isEligible(
        isPro: isPro,
        isAdFreePassActive: isAdFreePassActive,
        now: now,
        lastShownAt: lastShown,
        storedDay: storedDay,
        storedDayCount: storedCount,
      );
    } catch (_) {
      return false;
    }
  }

  Future<void> recordShown() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = _clock();
      final today = _dayStamp(now);
      final prevDay = prefs.getString(_dayKey);
      final prevCount = (prevDay == today) ? (prefs.getInt(_dayCountKey) ?? 0) : 0;
      await prefs.setInt(_lastShownMsKey, now.millisecondsSinceEpoch);
      await prefs.setString(_dayKey, today);
      await prefs.setInt(_dayCountKey, prevCount + 1);
    } catch (_) {
      // Never crash post-export flow on preference write errors.
    }
  }

  Future<int> getTodayCount() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _dayStamp(_clock());
    if (prefs.getString(_dayKey) != today) return 0;
    return prefs.getInt(_dayCountKey) ?? 0;
  }
}

/// Zero-backend AdMob helper adapted from IDSnap MY.
/// Supports adaptive banner ads, single-grant rewarded ads, and capped interstitials.
class AdService {
  final InterstitialFrequencyCap interstitialCap;
  bool _initialized = false;
  bool _disposed = false;
  bool _isShowingFullscreenAd = false;
  RewardedAd? _preloadedRewarded;
  bool _isLoadingRewarded = false;
  InterstitialAd? _preloadedInterstitial;
  bool _isLoadingInterstitial = false;

  AdService({InterstitialFrequencyCap? interstitialCap})
      : interstitialCap = interstitialCap ?? InterstitialFrequencyCap();

  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool get hasPreloadedRewarded => _preloadedRewarded != null;
  bool get hasPreloadedInterstitial => _preloadedInterstitial != null;

  Future<void> ensureInitialized() async {
    if (_initialized || !isSupported) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
    } catch (_) {
      // Leave uninitialized so caller can surface a graceful offline notice.
    }
  }

  Future<BannerAd?> createBannerAd({
    double? maxWidth,
    void Function()? onFailed,
  }) async {
    if (_disposed || !isSupported) return null;
    await ensureInitialized();
    if (_disposed || !_initialized) {
      if (!_disposed) onFailed?.call();
      return null;
    }

    AdSize adSize = AdSize.banner;
    if (maxWidth != null && maxWidth.isFinite && maxWidth >= 100) {
      try {
        final adaptive =
            await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
          maxWidth.truncate(),
        );
        if (adaptive != null) adSize = adaptive;
      } catch (_) {
        adSize = AdSize.banner;
      }
    }
    if (_disposed) return null;

    final completer = Completer<BannerAd?>();
    var settled = false;
    var disposed = false;

    void disposeOnce(Ad target) {
      if (disposed) return;
      disposed = true;
      target.dispose();
    }

    final banner = BannerAd(
      adUnitId: AppConfig.admobBannerUnitId,
      size: adSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (Ad ad) {
          if (settled) {
            disposeOnce(ad);
            return;
          }
          settled = true;
          if (!completer.isCompleted) {
            completer.complete(ad as BannerAd);
          }
        },
        onAdFailedToLoad: (Ad ad, LoadAdError error) {
          debugPrint('[GajiMate][AdMob] banner failed: ${error.message}');
          disposeOnce(ad);
          if (settled) return;
          settled = true;
          onFailed?.call();
          if (!completer.isCompleted) {
            completer.complete(null);
          }
        },
      ),
    );
    try {
      await banner.load();
    } catch (_) {
      disposeOnce(banner);
      if (!settled) {
        settled = true;
        onFailed?.call();
        if (!completer.isCompleted) {
          completer.complete(null);
        }
      }
    }
    return completer.future.timeout(
      const Duration(seconds: 20),
      onTimeout: () {
        if (!settled) {
          settled = true;
          disposeOnce(banner);
          onFailed?.call();
        }
        return null;
      },
    );
  }

  Future<void> preloadRewardedAd() async {
    if (_disposed ||
        !isSupported ||
        _preloadedRewarded != null ||
        _isLoadingRewarded) {
      return;
    }
    _isLoadingRewarded = true;
    try {
      await ensureInitialized();
      if (_disposed || !_initialized || _preloadedRewarded != null) {
        _isLoadingRewarded = false;
        return;
      }
      await RewardedAd.load(
        adUnitId: AppConfig.admobRewardedUnitId,
        request: const AdRequest(),
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (RewardedAd ad) {
            _isLoadingRewarded = false;
            if (_disposed || _preloadedRewarded != null) {
              ad.dispose();
              return;
            }
            _preloadedRewarded = ad;
          },
          onAdFailedToLoad: (LoadAdError error) {
            debugPrint(
              '[GajiMate][AdMob] preload failed (${error.code}): ${error.message}',
            );
            _isLoadingRewarded = false;
            _preloadedRewarded = null;
          },
        ),
      );
    } catch (e) {
      debugPrint('[GajiMate][AdMob] preload error: $e');
      _isLoadingRewarded = false;
      _preloadedRewarded = null;
    }
  }

  /// Shows a preloaded rewarded ad, or loads one on demand.
  /// Returns `true` strictly once when `onUserEarnedReward` fires — never on dismiss.
  Future<bool> showRewardedAd({bool Function()? isCancelled}) async {
    if (_disposed || !isSupported || _isShowingFullscreenAd) return false;
    _isShowingFullscreenAd = true;
    try {
      await ensureInitialized();
      if (_disposed || (isCancelled?.call() ?? false)) return false;

      final cached = _preloadedRewarded;
      if (cached != null) {
        _preloadedRewarded = null;
        return await _showRewardedInstance(cached);
      }

      final loadCompleter = Completer<RewardedAd?>();
      var timedOut = false;

      try {
        await RewardedAd.load(
          adUnitId: AppConfig.admobRewardedUnitId,
          request: const AdRequest(),
          rewardedAdLoadCallback: RewardedAdLoadCallback(
            onAdLoaded: (RewardedAd ad) {
              if (_disposed ||
                  timedOut ||
                  loadCompleter.isCompleted ||
                  (isCancelled?.call() ?? false)) {
                ad.dispose();
                if (!loadCompleter.isCompleted) loadCompleter.complete(null);
                return;
              }
              loadCompleter.complete(ad);
            },
            onAdFailedToLoad: (LoadAdError error) {
              debugPrint(
                '[GajiMate][AdMob] load failed (${error.code}): ${error.message}',
              );
              if (!loadCompleter.isCompleted) loadCompleter.complete(null);
            },
          ),
        );
      } catch (e) {
        debugPrint('[GajiMate][AdMob] load error: $e');
        if (!loadCompleter.isCompleted) loadCompleter.complete(null);
        return false;
      }

      final ad = await loadCompleter.future.timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          timedOut = true;
          return null;
        },
      );
      if (ad == null) return false;
      if (_disposed || (isCancelled?.call() ?? false)) {
        ad.dispose();
        return false;
      }
      return await _showRewardedInstance(ad);
    } finally {
      _isShowingFullscreenAd = false;
    }
  }

  Future<bool> _showRewardedInstance(RewardedAd ad) {
    final completer = Completer<bool>();
    var rewardGranted = false;
    var disposed = false;

    void disposeOnce(Ad target) {
      if (disposed) return;
      disposed = true;
      target.dispose();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (Ad dismissed) {
        disposeOnce(dismissed);
        if (!completer.isCompleted) completer.complete(rewardGranted);
        if (!_disposed) unawaited(preloadRewardedAd());
      },
      onAdFailedToShowFullScreenContent: (Ad failed, AdError error) {
        debugPrint(
          '[GajiMate][AdMob] show failed (${error.code}): ${error.message}',
        );
        disposeOnce(failed);
        if (!completer.isCompleted) completer.complete(false);
      },
    );
    try {
      ad.show(
        onUserEarnedReward: (AdWithoutView adView, RewardItem reward) {
          // Single-grant re-entrancy guard: ignore duplicate callbacks for same show.
          if (rewardGranted) return;
          rewardGranted = true;
        },
      );
    } catch (_) {
      disposeOnce(ad);
      if (!completer.isCompleted) completer.complete(false);
    }
    return completer.future.timeout(
      const Duration(seconds: 90),
      onTimeout: () {
        disposeOnce(ad);
        return rewardGranted;
      },
    );
  }

  Future<void> preloadInterstitialAd() async {
    if (_disposed ||
        !isSupported ||
        _preloadedInterstitial != null ||
        _isLoadingInterstitial) {
      return;
    }
    _isLoadingInterstitial = true;
    try {
      await ensureInitialized();
      if (_disposed || !_initialized || _preloadedInterstitial != null) {
        _isLoadingInterstitial = false;
        return;
      }
      await InterstitialAd.load(
        adUnitId: AppConfig.admobInterstitialUnitId,
        request: const AdRequest(),
        adLoadCallback: InterstitialAdLoadCallback(
          onAdLoaded: (InterstitialAd ad) {
            _isLoadingInterstitial = false;
            if (_disposed || _preloadedInterstitial != null) {
              ad.dispose();
              return;
            }
            _preloadedInterstitial = ad;
          },
          onAdFailedToLoad: (LoadAdError error) {
            debugPrint(
              '[GajiMate][AdMob] interstitial preload failed (${error.code}): ${error.message}',
            );
            _isLoadingInterstitial = false;
            _preloadedInterstitial = null;
          },
        ),
      );
    } catch (e) {
      debugPrint('[GajiMate][AdMob] interstitial preload error: $e');
      _isLoadingInterstitial = false;
      _preloadedInterstitial = null;
    }
  }

  /// Restrained post-share/export interstitial.
  /// Silently skips when PRO, 24h ad-free pass active, cooling down (<5m),
  /// daily cap reached (3/day), or ad not ready. Never blocks user flow.
  Future<bool> showInterstitialIfAllowed({
    required bool isPro,
    required bool isAdFreePassActive,
  }) async {
    if (_disposed || !isSupported || _isShowingFullscreenAd) return false;
    final allowed = await interstitialCap.canShow(
      isPro: isPro,
      isAdFreePassActive: isAdFreePassActive,
    );
    if (!allowed || _disposed || _isShowingFullscreenAd) return false;

    final ad = _preloadedInterstitial;
    if (ad == null) {
      unawaited(preloadInterstitialAd());
      return false;
    }
    _preloadedInterstitial = null;
    _isShowingFullscreenAd = true;
    final completer = Completer<bool>();
    var shown = false;
    var disposed = false;

    void disposeOnce(Ad target) {
      if (disposed) return;
      disposed = true;
      target.dispose();
    }

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) {
        if (shown) return;
        shown = true;
        unawaited(interstitialCap.recordShown());
      },
      onAdDismissedFullScreenContent: (Ad dismissed) {
        disposeOnce(dismissed);
        if (!completer.isCompleted) completer.complete(shown);
        if (!_disposed) unawaited(preloadInterstitialAd());
      },
      onAdFailedToShowFullScreenContent: (Ad failed, AdError error) {
        debugPrint(
          '[GajiMate][AdMob] interstitial show failed (${error.code}): ${error.message}',
        );
        disposeOnce(failed);
        if (!completer.isCompleted) completer.complete(false);
        if (!_disposed) unawaited(preloadInterstitialAd());
      },
    );

    try {
      await ad.show();
      return await completer.future.timeout(
        const Duration(seconds: 60),
        onTimeout: () {
          disposeOnce(ad);
          return shown;
        },
      );
    } catch (_) {
      disposeOnce(ad);
      if (!completer.isCompleted) completer.complete(false);
      return false;
    } finally {
      _isShowingFullscreenAd = false;
    }
  }

  void dispose() {
    _disposed = true;
    _preloadedRewarded?.dispose();
    _preloadedRewarded = null;
    _preloadedInterstitial?.dispose();
    _preloadedInterstitial = null;
  }
}
