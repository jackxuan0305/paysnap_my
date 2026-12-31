import 'dart:convert';
import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paysnap_my/core/config.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/ad_service.dart';
import 'package:paysnap_my/services/billing_service.dart';
import 'package:paysnap_my/views/compare/compare_tab.dart';
import 'package:paysnap_my/views/widgets/unlock_sheet.dart';

class _MemoryAssetLoader extends AssetLoader {
  final Map<String, Map<String, dynamic>> translations;

  const _MemoryAssetLoader(this.translations);

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) {
    return Future.value(translations[locale.languageCode]);
  }
}

late Map<String, Map<String, dynamic>> _translations;

Widget _wrap({
  required Widget home,
  required AppProvider provider,
  AdService? ads,
  BillingService? billing,
}) {
  return EasyLocalization(
    supportedLocales: const [Locale('en'), Locale('ms'), Locale('zh')],
    path: 'assets/lang',
    fallbackLocale: const Locale('en'),
    startLocale: const Locale('en'),
    saveLocale: false,
    assetLoader: _MemoryAssetLoader(_translations),
    child: MultiProvider(
      providers: [
        Provider<AdService>(
          create: (_) => ads ?? AdService(),
          dispose: (_, s) {
            if (ads == null) s.dispose();
          },
        ),
        ChangeNotifierProvider<BillingService>(
          create: (_) => billing ?? BillingService(),
        ),
        ChangeNotifierProvider<AppProvider>.value(value: provider),
      ],
      child: Builder(
        builder: (context) => MaterialApp(
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          theme: ThemeData(brightness: Brightness.light, useMaterial3: true),
          home: Scaffold(body: home),
        ),
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _translations = {
      for (final code in ['en', 'ms', 'zh'])
        code: jsonDecode(File('assets/lang/$code.json').readAsStringSync())
            as Map<String, dynamic>,
    };
    await EasyLocalization.ensureInitialized();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('InterstitialFrequencyCap (5-min cooldown, 3/day cap, ad-free skip)', () {
    test('enforces 300-second cooldown and allows at exact 300s boundary', () {
      final cap = InterstitialFrequencyCap();
      final last = DateTime(2026, 12, 31, 10, 0, 0);

      expect(
        cap.isEligible(
          isPro: false,
          isAdFreePassActive: false,
          now: last.add(const Duration(seconds: 299)),
          lastShownAt: last,
          storedDay: '2026-12-31',
          storedDayCount: 1,
        ),
        isFalse,
      );

      expect(
        cap.isEligible(
          isPro: false,
          isAdFreePassActive: false,
          now: last.add(const Duration(seconds: 300)),
          lastShownAt: last,
          storedDay: '2026-12-31',
          storedDayCount: 1,
        ),
        isTrue,
      );
    });

    test('enforces daily cap of 3 and resets on next calendar day', () async {
      var now = DateTime(2026, 12, 31, 9, 0, 0);
      final cap = InterstitialFrequencyCap(clock: () => now);

      expect(await cap.canShow(isPro: false, isAdFreePassActive: false), isTrue);

      // Show #1 at 09:00
      await cap.recordShown();
      expect(await cap.getTodayCount(), 1);
      // Blocked during 5-min cooldown
      now = now.add(const Duration(seconds: 180));
      expect(await cap.canShow(isPro: false, isAdFreePassActive: false), isFalse);

      // Show #2 at 09:06
      now = DateTime(2026, 12, 31, 9, 6, 0);
      expect(await cap.canShow(isPro: false, isAdFreePassActive: false), isTrue);
      await cap.recordShown();
      expect(await cap.getTodayCount(), 2);

      // Show #3 at 09:12
      now = DateTime(2026, 12, 31, 9, 12, 0);
      expect(await cap.canShow(isPro: false, isAdFreePassActive: false), isTrue);
      await cap.recordShown();
      expect(await cap.getTodayCount(), 3);

      // 4th attempt same day blocked even hours later
      now = DateTime(2026, 12, 31, 22, 0, 0);
      expect(await cap.canShow(isPro: false, isAdFreePassActive: false), isFalse);

      // Next calendar day resets daily count and allows again
      now = DateTime(2027, 1, 1, 8, 0, 0);
      expect(await cap.getTodayCount(), 0);
      expect(await cap.canShow(isPro: false, isAdFreePassActive: false), isTrue);
    });

    test('skips interstitial unconditionally for PRO and 24h ad-free pass',
        () async {
      final cap = InterstitialFrequencyCap(
        clock: () => DateTime(2026, 12, 31, 12, 0, 0),
      );
      expect(await cap.canShow(isPro: true, isAdFreePassActive: false), isFalse);
      expect(await cap.canShow(isPro: false, isAdFreePassActive: true), isFalse);
      expect(await cap.canShow(isPro: true, isAdFreePassActive: true), isFalse);

      final ads = AdService(interstitialCap: cap);
      expect(
        await ads.showInterstitialIfAllowed(
          isPro: true,
          isAdFreePassActive: false,
        ),
        isFalse,
      );
      expect(
        await ads.showInterstitialIfAllowed(
          isPro: false,
          isAdFreePassActive: true,
        ),
        isFalse,
      );
      ads.dispose();
    });
  });

  group('24h Ad-Free Pass & existing one-time export pass', () {
    test('persists 24h ad-free pass and expires after 24 hours', () async {
      final baseTime = DateTime(2026, 12, 31, 12, 0, 0);
      final p1 = AppProvider();
      expect(p1.isAdFreePassActive(now: baseTime), isFalse);

      await p1.grantAdFreePass(now: baseTime);
      expect(
        p1.isAdFreePassActive(now: baseTime.add(const Duration(hours: 23))),
        isTrue,
      );
      expect(
        p1.isAdFreePassActive(now: baseTime.add(const Duration(hours: 24))),
        isFalse,
      );

      final p2 = AppProvider();
      await p2.loadAdFreePass();
      expect(
        p2.isAdFreePassActive(now: baseTime.add(const Duration(hours: 1))),
        isTrue,
      );
      p1.dispose();
      p2.dispose();
    });

    test('preserves existing one-time export pass grant/consume behavior', () {
      final p = AppProvider();
      expect(p.hasOneTimeExportPass, isFalse);
      p.grantOneTimeExportPass();
      expect(p.hasOneTimeExportPass, isTrue);
      p.consumeOneTimeExportPass();
      expect(p.hasOneTimeExportPass, isFalse);
      p.dispose();
    });

    test('loadAdFreePass never overwrites newer grantAdFreePass or notifies after dispose',
        () async {
      final baseTime = DateTime(2026, 12, 31, 12, 0, 0);
      final p = AppProvider();
      final loadFut = p.loadAdFreePass();
      await p.grantAdFreePass(now: baseTime);
      await loadFut;
      expect(p.isAdFreePassActive(now: baseTime.add(const Duration(hours: 1))), isTrue);

      final p2 = AppProvider();
      final loadFut2 = p2.loadAdFreePass();
      p2.dispose();
      await loadFut2;

      final b = BillingService();
      final initFut = b.init();
      b.dispose();
      await initFut;
    });
  });

  group('AppConfig defaults & cross-promotion hiding', () {
    test('uses test interstitial ID and keeps unconfirmed store URLs empty', () {
      expect(AppConfig.lifetimePriceMyr, 9.90);
      expect(AppConfig.interstitialCooldown, const Duration(seconds: 300));
      expect(AppConfig.interstitialDailyCap, 3);
      expect(AppConfig.idSnapStoreUrl, isEmpty);
      expect(AppConfig.speakSpmStoreUrl, isEmpty);
      expect(AppConfig.taxSnapPlayStoreUrl, contains('com.jxdigital.taxsnap'));
      expect(AppConfig.admobInterstitialUnitId, isNotEmpty);
    });

    test('visibleCrossPromoApps hides empty/whitespace URLs', () {
      final defaultList = visibleCrossPromoApps();
      expect(defaultList.map((e) => e.id).toList(), ['taxsnap']);

      final emptyAll = visibleCrossPromoApps(
        taxSnapUrl: '',
        idSnapUrl: '   ',
        speakSpmUrl: '',
      );
      expect(emptyAll, isEmpty);

      final withRealLinks = visibleCrossPromoApps(
        taxSnapUrl: 'https://play.google.com/store/apps/details?id=com.jxdigital.taxsnap',
        idSnapUrl: 'https://play.google.com/store/apps/details?id=com.jxdigital.idsnap',
        speakSpmUrl: '',
      );
      expect(withRealLinks.map((e) => e.id).toList(), ['taxsnap', 'idsnap']);
    });
  });

  group('CompareTab & UnlockSheet ad/restore UI', () {
    testWidgets(
      'CompareTab shows PRO/Restore, 24h ad-free button, TaxSnap only (hides empty URLs)',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final provider = AppProvider();
        await tester.pumpWidget(_wrap(home: const CompareTab(), provider: provider));
        await tester.pumpAndSettle();

        final list = find.byType(ListView).first;
        for (int i = 0; i < 16 && find.byKey(const Key('cross_promo_taxsnap')).evaluate().isEmpty; i++) {
          await tester.drag(list, const Offset(0, -500));
          await tester.pumpAndSettle();
        }

        expect(find.byKey(const Key('claim_ad_free_24h_btn')), findsOneWidget);
        expect(find.text('Restore Purchase'), findsOneWidget);
        expect(find.byKey(const Key('cross_promo_taxsnap')), findsOneWidget);
        expect(find.byKey(const Key('cross_promo_idsnap')), findsNothing);
        expect(find.byKey(const Key('cross_promo_speakspm')), findsNothing);

        // Once 24h pass is granted, button swaps to active countdown
        await provider.grantAdFreePass();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('claim_ad_free_24h_btn')), findsNothing);
        expect(find.textContaining('Ad-Free Pass Active'), findsOneWidget);

        provider.dispose();
      },
    );

    testWidgets('UnlockSheet shows visible Restore Purchase button',
        (tester) async {
      final provider = AppProvider();
      await tester.pumpWidget(
        _wrap(
          provider: provider,
          home: Builder(
            builder: (ctx) => Center(
              child: TextButton(
                onPressed: () =>
                    showUnlockSheet(ctx, reason: UnlockReason.pdfExport),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('Restore Purchase'), findsOneWidget);
      provider.dispose();
    });
  });
}
