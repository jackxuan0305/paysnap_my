import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class AppConfig {
  static const String appName = 'PaySnap MY';
  static const String packageName = 'com.jxdigital.paysnap';
  static const String appVersion = '1.0.0';

  // RevenueCat Public SDK keys (pass via --dart-define in release builds).
  static const String revenueCatAppleKey = String.fromEnvironment(
    'REVENUECAT_APPLE_KEY',
    defaultValue: '',
  );
  static const String revenueCatGoogleKey = String.fromEnvironment(
    'REVENUECAT_GOOGLE_KEY',
    defaultValue: '',
  );

  // AdMob Unit IDs (default to Google's official test IDs for dev/QA).
  static const String _envAdmobRewardedId = String.fromEnvironment(
    'ADMOB_REWARDED_UNIT_ID',
    defaultValue: '',
  );
  static const String _envAdmobBannerId = String.fromEnvironment(
    'ADMOB_BANNER_UNIT_ID',
    defaultValue: '',
  );
  static const String _envAdmobInterstitialId = String.fromEnvironment(
    'ADMOB_INTERSTITIAL_UNIT_ID',
    defaultValue: '',
  );

  static String get admobRewardedUnitId {
    if (_envAdmobRewardedId.isNotEmpty) return _envAdmobRewardedId;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return 'ca-app-pub-3940256099942544/1712485313';
    }
    return 'ca-app-pub-3940256099942544/5224354917';
  }

  static String get admobBannerUnitId {
    if (_envAdmobBannerId.isNotEmpty) return _envAdmobBannerId;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return 'ca-app-pub-3940256099942544/2934735716';
    }
    return 'ca-app-pub-3940256099942544/6300978111';
  }

  static String get admobInterstitialUnitId {
    if (_envAdmobInterstitialId.isNotEmpty) return _envAdmobInterstitialId;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return 'ca-app-pub-3940256099942544/4411468910';
    }
    return 'ca-app-pub-3940256099942544/1033173712';
  }

  // Ad pacing & temporary rewarded pass policy
  static const Duration interstitialCooldown = Duration(seconds: 300);
  static const int interstitialDailyCap = 3;
  static const Duration adFreePassDuration = Duration(hours: 24);

  // Disabled automatically in release builds unless explicitly opted in for QA.
  static const bool allowDemoBilling = bool.fromEnvironment(
    'ALLOW_DEMO_BILLING',
    defaultValue: !kReleaseMode,
  );

  static const String proEntitlementId = 'pro';
  static const double lifetimePriceMyr = 9.90;
  static const int freeCompareSlots = 2;

  // Cross-promotion & static legal links (leave unconfirmed URLs empty to auto-hide)
  static const String taxSnapPlayStoreUrl =
      'https://play.google.com/store/apps/details?id=com.jxdigital.taxsnap';
  static const String idSnapStoreUrl = String.fromEnvironment(
    'IDSNAP_STORE_URL',
    defaultValue: '',
  );
  static const String speakSpmStoreUrl = String.fromEnvironment(
    'SPEAKSPM_STORE_URL',
    defaultValue: '',
  );
  static const String privacyPolicyUrl = String.fromEnvironment(
    'PRIVACY_POLICY_URL',
    defaultValue: 'https://jackxuan0305.github.io/paysnap_my/privacy',
  );
  static const String termsOfServiceUrl = String.fromEnvironment(
    'TERMS_OF_SERVICE_URL',
    defaultValue: 'https://jackxuan0305.github.io/paysnap_my/terms',
  );
}

/// Shared Navy + Emerald visual identity aligned with TaxSnap MY.
class AppColors {
  static const Color navy = Color(0xFF0B1220);
  static const Color navySoft = Color(0xFF162033);
  static const Color primary = Color(0xFF059669); // Emerald 600
  static const Color primaryLight = Color(0xFFECFDF5); // Emerald 50
  static const Color secondary = Color(0xFF4F46E5); // Indigo 600
  static const Color secondaryLight = Color(0xFFEEF2FF);
  static const Color teal = Color(0xFF0D9488);
  static const Color bg = Color(0xFFF6F7F9);
  static const Color card = Color(0xFFFFFFFF);
  static const Color surfaceInput = Color(0xFFF8FAFC);
  static const Color textDark = Color(0xFF0B1220);
  static const Color textMuted = Color(0xFF64748B);
  static const Color border = Color(0xFFE5E7EB);
  static const Color success = Color(0xFF059669);
  static const Color warning = Color(0xFFD97706);
  static const Color warningLight = Color(0xFFFEF9E7);
  static const Color danger = Color(0xFFDC2626);
  static const Color dangerLight = Color(0xFFFFF1F2);

  // Breakdown chart palette
  static const Color chartNet = Color(0xFF059669);
  static const Color chartEpf = Color(0xFF4F46E5);
  static const Color chartSocso = Color(0xFF0284C7);
  static const Color chartEis = Color(0xFF0D9488);
  static const Color chartPcb = Color(0xFFD97706);
}

/// Light surface & text palette matching the Navy + Emerald brand.
class AppPalette {
  final Color bg;
  final Color card;
  final Color surfaceInput;
  final Color textDark;
  final Color textMuted;
  final Color border;
  final Color primaryLight;
  final Color secondaryLight;
  final Color warningLight;
  final Color dangerLight;
  final Color segmentBg;
  final Color navBg;

  const AppPalette._({
    required this.bg,
    required this.card,
    required this.surfaceInput,
    required this.textDark,
    required this.textMuted,
    required this.border,
    required this.primaryLight,
    required this.secondaryLight,
    required this.warningLight,
    required this.dangerLight,
    required this.segmentBg,
    required this.navBg,
  });

  static const AppPalette light = AppPalette._(
    bg: AppColors.bg,
    card: AppColors.card,
    surfaceInput: AppColors.surfaceInput,
    textDark: AppColors.textDark,
    textMuted: AppColors.textMuted,
    border: AppColors.border,
    primaryLight: AppColors.primaryLight,
    secondaryLight: AppColors.secondaryLight,
    warningLight: AppColors.warningLight,
    dangerLight: AppColors.dangerLight,
    segmentBg: Color(0xFFE9EDF3),
    navBg: Colors.white,
  );

  static AppPalette of(BuildContext context) => light;
}

class AppShadows {
  static List<BoxShadow> get card => [
        BoxShadow(
          color: const Color(0xFF0B1220).withValues(alpha: 0.03),
          blurRadius: 10,
          offset: const Offset(0, 2),
        ),
      ];

  static List<BoxShadow> get hero => [
        BoxShadow(
          color: const Color(0xFF0B1220).withValues(alpha: 0.16),
          blurRadius: 20,
          offset: const Offset(0, 10),
        ),
      ];
}

String friendlyErrorMessage(Object error) {
  return error
      .toString()
      .replaceFirst(RegExp(r'^(Exception|Bad state):\s*'), '')
      .trim();
}
