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
import 'package:paysnap_my/views/home_shell.dart';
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

late Map<String, Map<String, dynamic>> _loadedTranslations;

Widget _wrapApp({
  required Widget home,
  required AppProvider provider,
}) {
  return EasyLocalization(
    supportedLocales: const [Locale('en'), Locale('ms'), Locale('zh')],
    path: 'assets/lang',
    fallbackLocale: const Locale('en'),
    startLocale: const Locale('en'),
    saveLocale: false,
    assetLoader: _MemoryAssetLoader(_loadedTranslations),
    child: MultiProvider(
      providers: [
        Provider<AdService>(
          create: (_) => AdService(),
          dispose: (_, s) => s.dispose(),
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
          home: home,
        ),
      ),
    ),
  );
}

void _assertClean(WidgetTester tester, String label) {
  final ex = tester.takeException();
  expect(ex, isNull, reason: 'Unexpected Flutter exception in $label: $ex');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _loadedTranslations = {
      for (final code in ['en', 'ms', 'zh'])
        code: jsonDecode(File('assets/lang/$code.json').readAsStringSync())
            as Map<String, dynamic>,
    };
    await EasyLocalization.ensureInitialized();
  });

  group('Untested calculator & provider edge cases', () {
    test('buildTextSummary outputs non-empty formatted summary for default state',
        () {
      final p = AppProvider();
      final text = p.buildTextSummary();
      expect(text, contains('PaySnap MY'));
      expect(text, contains('Gross Salary: RM '));
      expect(text, contains('Net Take-Home: RM '));
      expect(text, contains('DSR Score:'));
      expect(text, contains('Home Loan'));
      expect(text, contains('Car Loan'));
      p.dispose();
    });

    test('exportBackupJson -> importBackupJson round-trips scenarios and salary',
        () async {
      SharedPreferences.setMockInitialValues({});
      final src = AppProvider();
      src.updateSalary(const SalaryInput(
        monthlyGross: 7800,
        monthlyZakat: 150,
        maritalStatus: MaritalTaxStatus.single,
      ));
      await src.addScenario(src.buildSalaryScenario('Offer Alpha'));
      await src.addScenario(
        src.buildLoanScenario('Home Beta', src.homeLoanResult),
      );
      final json = src.exportBackupJson();

      final dst = AppProvider();
      final ok = await dst.importBackupJson(json);
      expect(ok, isTrue);
      expect(dst.salaryInput.monthlyGross, 7800);
      expect(dst.salaryInput.monthlyZakat, 150);
      expect(dst.scenarios.length, 2);
      expect(dst.scenarios.first.title, 'Home Beta');
      src.dispose();
      dst.dispose();
    });

    test('calculateCarEarlySettlement handles boundary inputs safely', () {
      expect(
        PayCalculator.calculateCarEarlySettlement(
          principal: 0,
          flatAnnualRatePct: 2.9,
          tenureYears: 5,
          monthsPaid: 12,
        ),
        isNull,
      );
      expect(
        PayCalculator.calculateCarEarlySettlement(
          principal: 60000,
          flatAnnualRatePct: 2.9,
          tenureYears: 0,
          monthsPaid: 12,
        ),
        isNull,
      );
      final clamped = PayCalculator.calculateCarEarlySettlement(
        principal: 60000,
        flatAnnualRatePct: 0.0,
        tenureYears: 5,
        monthsPaid: 999,
      );
      expect(clamped, isNotNull);
      expect(clamped!.monthsPaid, 59);
      expect(clamped.remainingMonths, 1);
      expect(clamped.rule78InterestRebate, 0.0);
    });

    test('buildFullAmortizationCsv returns header-only on zero/invalid inputs',
        () {
      final csv = PayCalculator.buildFullAmortizationCsv(
        principal: double.nan,
        annualRatePct: 4.2,
        tenureYears: 30,
      );
      final lines = csv.trim().split('\n');
      expect(lines.length, 1);
      expect(lines.first, contains('Month,Year,Payment'));
    });

    test('consumeOneTimeExportPass is no-op when billing.isPro is true via guard',
        () async {
      SharedPreferences.setMockInitialValues({});
      final provider = AppProvider();
      provider.grantOneTimeExportPass();
      final billing = BillingService();
      await billing.init();
      await billing.purchaseLifetimePro();
      expect(billing.isPro, isTrue);
      // Matches the exact guard used in SalaryTab, LoanTab, CompareTab
      if (!billing.isPro && provider.hasOneTimeExportPass) {
        provider.consumeOneTimeExportPass();
      }
      expect(provider.hasOneTimeExportPass, isTrue);
      provider.dispose();
    });

    test('NaN/Infinity secondary params return finite results safely', () {
      final dsr = PayCalculator.calculateDsr(
        const DsrInput(netMonthlyIncome: 5000, maxDsrThresholdPct: double.nan),
      );
      expect(dsr.remainingCapacityMonthly.isFinite, isTrue);
      expect(dsr.estimatedMaxHomeLoan.isFinite, isTrue);

      final yld = PayCalculator.calculateRentalYield(
        propertyPrice: 500000,
        monthlyMortgage: 2000,
        monthlyRent: 2500,
        vacancyMonthsPerYear: double.nan,
        annualRepairPctOfRent: double.nan,
        agentMonthsPerYear: double.nan,
      );
      expect(yld.netYieldPct.isFinite, isTrue);
      expect(yld.monthlyNetCashFlow.isFinite, isTrue);

      final refi = PayCalculator.calculateRefinanceEnhanced(
        principal: 400000,
        currentMonthly: 2100,
        tenureYears: 30,
        newRatePct: 3.5,
        closingCosts: 5000,
        lockInPenaltyPct: double.nan,
      );
      expect(refi.totalUpfrontCosts.isFinite, isTrue);
      expect(refi.lockInPenaltyAmount, 0.0);

      final ptptn = PayCalculator.calculatePtptnDecision(
        balance: 30000,
        remainingYears: 15,
        discountPct: double.nan,
      );
      expect(ptptn.settlementToday.isFinite, isTrue);
      expect(ptptn.discountSaved, 0.0);

      final ret = PayCalculator.calculateRetirementRunway(
        startingBalance: 500000,
        initialMonthlySpend: 2500,
        inflationPct: double.nan,
        postRetireReturnPct: double.infinity,
      );
      expect(ret.yearsLasted.isFinite, isTrue);
      expect(ret.yearsLasted, greaterThan(10));

      final stamp = PayCalculator.calculateTenancyStampDuty(
        monthlyRent: 1e308,
        tenureYears: 2,
      );
      expect(stamp.totalDuty.isFinite, isTrue);

      final stampHuge = PayCalculator.calculateTenancyStampDuty(
        monthlyRent: 1e25,
        tenureYears: 2,
      );
      expect(stampHuge.totalDuty, 0.0);

      final evHuge = PayCalculator.calculateEvRoadTax2026(motorKw: 1e25);
      expect(evHuge.annualRoadTax.isFinite, isTrue);
    });
  });

  group('Untested widget & Stitch modal flows at 360px', () {
    testWidgets('ShareSummaryCard renders cleanly with extreme values & Joint DSR',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sal = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 950000),
      );
      final dsr = PayCalculator.calculateDsr(
        const DsrInput(
          netMonthlyIncome: 750000,
          isJointApplication: true,
          spouseNetIncome: 500000,
          housingLoan: 45000,
        ),
      );
      final loan = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 15000000,
          downPaymentValue: 10,
          annualRatePct: 4.5,
          tenureYears: 30,
        ),
      );
      final aff = PayCalculator.evaluateCarAffordability(
        carLoan: loan,
        salary: sal,
      );

      await tester.pumpWidget(
        _wrapApp(
          home: Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ShareSummaryCard(
                  salary: sal,
                  dsr: dsr,
                  activeLoan: loan,
                  carAffordability: aff,
                ),
              ),
            ),
          ),
          provider: AppProvider(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('WhatsApp Ready'), findsOneWidget);
      _assertClean(tester, 'ShareSummaryCard extreme values 360px');
    });

    testWidgets('UnlockSheet renders all 3 reasons without overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = AppProvider();
      await tester.pumpWidget(
        _wrapApp(
          provider: provider,
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Column(
                children: [
                  TextButton(
                    onPressed: () =>
                        showUnlockSheet(ctx, reason: UnlockReason.pdfExport),
                    child: const Text('open_pdf'),
                  ),
                  TextButton(
                    onPressed: () =>
                        showUnlockSheet(ctx, reason: UnlockReason.extraCompare),
                    child: const Text('open_cmp'),
                  ),
                  TextButton(
                    onPressed: () =>
                        showUnlockSheet(ctx, reason: UnlockReason.proUpgrade),
                    child: const Text('open_pro'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      for (final btn in ['open_pdf', 'open_cmp', 'open_pro']) {
        await tester.tap(find.text(btn));
        await tester.pumpAndSettle();
        _assertClean(tester, 'UnlockSheet $btn 360px');
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
      }
      provider.dispose();
    });

    testWidgets('Expanded Stitch dual-column accordions render with zero overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = AppProvider();
      await tester.pumpWidget(
        _wrapApp(
          provider: provider,
          home: const HomeShell(),
        ),
      );
      await tester.pumpAndSettle();

      // Expand KWSP 2026 RIA on Salary tab
      final riaTitle = find.text('KWSP 2026 RIA & i-Saraan Check');
      for (int i = 0; i < 12 && riaTitle.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -450));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(riaTitle);
      await tester.pumpAndSettle();
      await tester.tap(riaTitle);
      await tester.pumpAndSettle();
      expect(find.text('Basic RM390k'), findsOneWidget);
      _assertClean(tester, 'Salary KWSP RIA accordion 360px');

      // Expand Debt Snowball vs Avalanche on DSR tab
      await tester.tap(find.byType(NavigationDestination).at(1));
      await tester.pumpAndSettle();
      final snowTitle = find.text('Debt Snowball vs Avalanche');
      for (int i = 0; i < 12 && snowTitle.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -450));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(snowTitle);
      await tester.pumpAndSettle();
      await tester.tap(snowTitle);
      await tester.pumpAndSettle();
      _assertClean(tester, 'DSR Snowball dual card 360px');

      // Expand MRTA vs MLTA on Loan tab
      await tester.tap(find.byType(NavigationDestination).at(2));
      await tester.pumpAndSettle();
      final mrtaTitle = find.text('MRTA Bundle vs MLTA / Unbundled');
      for (int i = 0; i < 12 && mrtaTitle.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -450));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(mrtaTitle);
      await tester.pumpAndSettle();
      await tester.tap(mrtaTitle);
      await tester.pumpAndSettle();
      expect(find.text('Bundled MRTA'), findsOneWidget);
      expect(find.text('Unbundled + MLTA'), findsOneWidget);
      _assertClean(tester, 'Loan MRTA dual card 360px');

      // Expand Total Comp & ASBF on Compare tab + test Clear All
      await tester.tap(find.byType(NavigationDestination).at(3));
      await tester.pumpAndSettle();
      await tester.tap(find.text('+ Salary'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(provider.scenarios.length, 1);

      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();
      expect(provider.scenarios, isEmpty);

      final tcTitle = find.text('Total Compensation Offer Compare');
      for (int i = 0; i < 12 && tcTitle.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -450));
        await tester.pumpAndSettle();
      }
      await tester.ensureVisible(tcTitle);
      await tester.pumpAndSettle();
      await tester.tap(tcTitle);
      await tester.pumpAndSettle();
      _assertClean(tester, 'Compare Total Comp dual card 360px');

      provider.dispose();
    });
  });
}
