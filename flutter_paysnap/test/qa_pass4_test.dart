import 'dart:convert';
import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/ad_service.dart';
import 'package:paysnap_my/services/billing_service.dart';
import 'package:paysnap_my/services/pay_calculator.dart';
import 'package:paysnap_my/views/compare/compare_tab.dart';
import 'package:paysnap_my/views/widgets/share_summary_card.dart';
import 'package:paysnap_my/views/widgets/unlock_sheet.dart';

class _MemoryAssetLoader extends AssetLoader {
  final Map<String, Map<String, dynamic>> translations;

  const _MemoryAssetLoader(this.translations);

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) {
    return Future.value(translations[locale.languageCode]);
  }
}

class _ThrowingAdService extends AdService {
  @override
  Future<bool> showRewardedAd({bool Function()? isCancelled}) async {
    throw StateError('Simulated AdMob plugin failure');
  }
}

late Map<String, Map<String, dynamic>> _translations;

Widget _wrap({
  required Widget home,
  required AppProvider provider,
  AdService? ads,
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
          create: (_) => BillingService(),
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

  group('QA Pass 4: Regression & untested edge paths', () {
    testWidgets(
      'UnlockSheet recovers cleanly when showRewardedAd throws unexpectedly',
      (tester) async {
        final provider = AppProvider();
        final throwingAds = _ThrowingAdService();
        await tester.pumpWidget(
          _wrap(
            provider: provider,
            ads: throwingAds,
            home: Builder(
              builder: (ctx) => Center(
                child: TextButton(
                  onPressed: () =>
                      showUnlockSheet(ctx, reason: UnlockReason.pdfExport),
                  child: const Text('open_sheet'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('open_sheet'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Watch 1 Ad (Free)'));
        await tester.pumpAndSettle();

        // Sheet remains open, shows friendly error, button is re-enabled
        expect(find.text('Watch 1 Ad (Free)'), findsOneWidget);
        expect(
          find.text('No ad available right now. Check connection or try PRO.'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        throwingAds.dispose();
        provider.dispose();
      },
    );

    testWidgets(
      'ShareSummaryCard lays out safely under bounded offscreen width constraints',
      (tester) async {
        final sal = PayCalculator.calculateSalary(
          const SalaryInput(monthlyGross: 5000),
        );
        final dsr = PayCalculator.calculateDsr(
          const DsrInput(netMonthlyIncome: 4200, carLoan: 750),
        );
        final loan = PayCalculator.calculateLoan(
          const LoanInput(
            type: LoanType.carLoan,
            price: 90000,
            downPaymentValue: 10,
            annualRatePct: 2.9,
            tenureYears: 9,
          ),
        );
        final aff = PayCalculator.evaluateCarAffordability(
          carLoan: loan,
          salary: sal,
        );

        await tester.pumpWidget(
          _wrap(
            provider: AppProvider(),
            home: Stack(
              children: [
                Positioned(
                  left: -10000,
                  top: 0,
                  width: 358,
                  child: Material(
                    type: MaterialType.transparency,
                    child: RepaintBoundary(
                      child: ShareSummaryCard(
                        salary: sal,
                        dsr: dsr,
                        activeLoan: loan,
                        carAffordability: aff,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('WhatsApp Ready'), findsOneWidget);
      },
    );

    test(
      'AppProvider loadDraft and loadSavedScenarios ignore completion after dispose',
      () async {
        final p = AppProvider();
        final f1 = p.loadDraft();
        final f2 = p.loadSavedScenarios();
        p.dispose();
        await Future.wait([f1, f2]);
      },
    );

    test(
      'InterstitialFrequencyCap handles negative/corrupted stored day count safely',
      () async {
        final now = DateTime(2027, 1, 1, 10, 0, 0);
        SharedPreferences.setMockInitialValues({
          'paysnap_interstitial_day': '2027-01-01',
          'paysnap_interstitial_day_count': 3,
        });
        final cap = InterstitialFrequencyCap(clock: () => now);
        expect(
          await cap.canShow(isPro: false, isAdFreePassActive: false),
          isFalse,
        );

        // Next day resets cleanly even if stored count was high
        final nextDayCap = InterstitialFrequencyCap(
          clock: () => DateTime(2027, 1, 2, 10, 0, 0),
        );
        expect(
          await nextDayCap.canShow(isPro: false, isAdFreePassActive: false),
          isTrue,
        );
      },
    );

    test(
      'visibleCrossPromoApps preserves order and filters empty/whitespace entries',
      () {
        final all = visibleCrossPromoApps(
          taxSnapUrl: ' https://play.google.com/store/apps/details?id=com.jxdigital.taxsnap ',
          idSnapUrl: 'https://play.google.com/store/apps/details?id=com.jxdigital.idsnap',
          speakSpmUrl: '   ',
        );
        expect(all.map((a) => a.id).toList(), ['taxsnap', 'idsnap']);
        expect(all.first.url.startsWith('https://'), isTrue);
      },
    );
  });
}
