import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paysnap_my/core/formatters.dart';
import 'package:paysnap_my/data/statutory_tables.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/ad_service.dart';
import 'package:paysnap_my/services/billing_service.dart';
import 'package:paysnap_my/services/draft_storage.dart';
import 'package:paysnap_my/services/pay_calculator.dart';
import 'package:paysnap_my/services/scenario_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ScenarioStorage persistence & fault tolerance', () {
    test('returns empty list on missing, corrupt, or non-list JSON', () async {
      final storage = ScenarioStorage();

      SharedPreferences.setMockInitialValues({});
      expect(await storage.loadAll(), isEmpty);

      SharedPreferences.setMockInitialValues({
        'paysnap_saved_scenarios_v1': '{broken json',
      });
      expect(await storage.loadAll(), isEmpty);

      SharedPreferences.setMockInitialValues({
        'paysnap_saved_scenarios_v1': '{"not":"a list"}',
      });
      expect(await storage.loadAll(), isEmpty);
    });

    test('saves and reloads scenarios preserving all fields', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = ScenarioStorage();
      final item = SavedScenario(
        id: 's1',
        title: 'Offer 测试',
        kind: ScenarioKind.salary,
        createdAt: DateTime(2026, 12, 29),
        primaryValue: 4305.35,
        secondaryValue: 5000.0,
        tertiaryValue: 694.65,
        quaternaryValue: 746.55,
        details: const {'EPF': '11%'},
      );
      await storage.saveAll([item]);
      final loaded = await storage.loadAll();
      expect(loaded.length, 1);
      expect(loaded.first.title, 'Offer 测试');
      expect(loaded.first.primaryValue, 4305.35);
      expect(loaded.first.details['EPF'], '11%');
    });
  });

  group('Formatters edge cases', () {
    test('formatRm handles zero, commas, negatives, and decimals', () {
      expect(formatRm(0), 'RM 0.00');
      expect(formatRm(0, decimals: 0), 'RM 0');
      expect(formatRm(1234567.89), 'RM 1,234,567.89');
      expect(formatRm(-550.5), '-RM 550.50');
    });

    test('formatRmCompact abbreviates k and M cleanly', () {
      expect(formatRmCompact(850), 'RM 850');
      expect(formatRmCompact(5000), 'RM 5k');
      expect(formatRmCompact(5500), 'RM 5.5k');
      expect(formatRmCompact(1250000), 'RM 1.25M');
      expect(formatRmCompact(-2500), '-RM 2.5k');
    });

    test('formatRatePct trims trailing .0 while keeping .5', () {
      expect(formatRatePct(11.0), '11');
      expect(formatRatePct(5.5), '5.5');
      expect(formatRatePct(9.5), '9.5');
      expect(formatRatePct(0.0), '0');
    });
  });

  group('Extreme calculation boundary guards', () {
    test('solveGrossFromNet returns RM 0 gross when exempt allowance covers target', () {
      final res = PayCalculator.solveGrossFromNet(
        targetNetMonthly: 3000,
        baseInput: const SalaryInput(monthlyExemptAllowance: 4000),
      );
      expect(res.grossMonthly, 0.0);
      expect(res.netMonthly, 4000.0);
    });

    test('calculateLoan handles 100% down payment and 0% interest cleanly', () {
      final fullDown = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 400000,
          downPaymentMode: DownPaymentMode.percent,
          downPaymentValue: 100,
          annualRatePct: 0,
          tenureYears: 30,
        ),
      );
      expect(fullDown.principal, 0.0);
      expect(fullDown.monthlyPayment, 0.0);
      expect(fullDown.totalInterest, 0.0);
      expect(fullDown.totalPayment, 0.0);

      final zeroRate = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 120000,
          downPaymentMode: DownPaymentMode.amount,
          downPaymentValue: 0,
          annualRatePct: 0,
          tenureYears: 10,
        ),
      );
      expect(zeroRate.monthlyPayment, 1000.0);
      expect(zeroRate.totalInterest, 0.0);
    });

    test('calculateDsr handles zero income with non-zero debt without NaN/Inf', () {
      final res = PayCalculator.calculateDsr(
        const DsrInput(netMonthlyIncome: 0, carLoan: 800),
      );
      expect(res.dsrPct.isFinite, true);
      expect(res.dsrPct, 100.0);
      expect(res.riskLevel, DsrRiskLevel.high);
      expect(res.remainingCapacityMonthly, 0.0);
    });
  });

  group('BillingService demo fallback', () {
    test('init, demo purchase, and restore persist PRO flag locally', () async {
      SharedPreferences.setMockInitialValues({});
      final billing = BillingService();
      await billing.init();
      expect(billing.isPro, false);
      expect(billing.isRevenueCatConfigured, false);
      expect(billing.lifetimePriceLabel, 'RM 9.90');

      expect(await billing.restorePurchases(), false);
      expect(await billing.purchaseLifetimePro(), true);
      expect(billing.isPro, true);

      // Fresh instance reloads persisted unlock status
      final reloaded = BillingService();
      await reloaded.init();
      expect(reloaded.isPro, true);
      expect(await reloaded.restorePurchases(), true);
    });
  });

  group('Pass 9 resilience regressions', () {
    test('ScenarioStorage skips malformed item without dropping valid entries',
        () async {
      final valid = SavedScenario(
        id: 'ok_1',
        title: 'Valid Offer',
        kind: ScenarioKind.salary,
        createdAt: DateTime(2026, 12, 29),
        primaryValue: 5000,
        secondaryValue: 6000,
        tertiaryValue: 1000,
        quaternaryValue: 800,
        details: const {},
      );
      final encoded = jsonEncode([
        {'id': 'bad_1', 'primaryValue': 'not-a-number'},
        valid.toJson(),
      ]);
      SharedPreferences.setMockInitialValues(
        {'paysnap_saved_scenarios_v1': encoded},
      );
      final loaded = await ScenarioStorage().loadAll();
      expect(loaded.length, 1);
      expect(loaded.first.id, 'ok_1');
    });

    test('0% interest handles extra payment and 2026 reducing car loan', () {
      final home0 = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 300000,
          downPaymentValue: 0,
          annualRatePct: 0.0,
          tenureYears: 25,
          extraMonthlyPayment: 500,
        ),
      );
      expect(home0.monthlyPayment, 1000.0);
      expect(home0.extraPaymentSavings!.newTotalMonths, 200);
      expect(home0.extraPaymentSavings!.interestSaved, 0.0);

      final car0 = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.carLoan,
          carLoanMethod: CarLoanMethod.reducingBalance2026,
          price: 60000,
          downPaymentValue: 0,
          annualRatePct: 0.0,
          tenureYears: 5,
        ),
      );
      expect(car0.monthlyPayment, 1000.0);
      expect(car0.effectiveInterestRatePct, 0.0);
    });
  });

  group('Runtime hazard regressions', () {
    test('PayCalculator handles extreme interest rates and Infinity without NaN',
        () {
      final extremeHome = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 500000,
          downPaymentValue: 10,
          annualRatePct: 10000.0,
          tenureYears: 35,
          extraMonthlyPayment: 500,
        ),
      );
      expect(extremeHome.monthlyPayment.isFinite, isTrue);
      expect(extremeHome.totalInterest.isFinite, isTrue);
      expect(extremeHome.totalPayment.isFinite, isTrue);

      final extremePrincipal = PayCalculator.estimatePrincipalFromMonthlyPayment(
        monthlyPayment: 2000,
        annualRatePct: 10000.0,
        tenureYears: 35,
      );
      expect(extremePrincipal.isFinite, isTrue);

      final infSal = PayCalculator.calculateSalary(
        const SalaryInput(
          monthlyGross: double.infinity,
          monthlyExemptAllowance: double.nan,
        ),
      );
      expect(infSal.grossMonthly, 0.0);
      expect(infSal.netMonthly, 0.0);
      expect(infSal.totalDeductions, 0.0);

      final infRev = PayCalculator.solveGrossFromNet(
        targetNetMonthly: double.infinity,
        baseInput: const SalaryInput(),
      );
      expect(infRev.grossMonthly, 0.0);
      expect(infRev.netMonthly.isFinite, isTrue);

      final infBonus = PayCalculator.calculateSalary(
        const SalaryInput(
          monthlyGross: 5000,
          oneOffBonusAmount: double.infinity,
          previousGrossMonthly: double.infinity,
        ),
      );
      expect(infBonus.bonusMonth, isNull);
      expect(infBonus.raiseComparison, isNull);

      final infRefi = PayCalculator.calculateRefinanceBreakEven(
        principal: 400000,
        currentMonthly: 2000,
        tenureYears: 30,
        newRatePct: 3.5,
        closingCosts: double.infinity,
      );
      expect(infRefi, isNotNull);
      expect(infRefi!.breakEvenMonths, 0);
      expect(infRefi.closingCosts, 0.0);
    });

    test('AppProvider serializes overlapping add/clear scenario writes',
        () async {
      SharedPreferences.setMockInitialValues({});
      final provider = AppProvider();
      final f1 = provider.addScenario(provider.buildSalaryScenario('A'));
      final f2 = provider.addScenario(provider.buildSalaryScenario('B'));
      final f3 = provider.clearScenarios();
      // In-memory state updates immediately before disk await resolves
      expect(provider.scenarios, isEmpty);
      await Future.wait([f1, f2, f3]);

      final persisted = await ScenarioStorage().loadAll();
      expect(persisted, isEmpty);
    });

    test('AdService dispose is idempotent and prevents post-dispose preload',
        () async {
      final ads = AdService();
      ads.dispose();
      ads.dispose();
      await ads.preloadRewardedAd();
      expect(ads.hasPreloadedRewarded, isFalse);
    });

    test('DraftStorage persists inputs across AppProvider restarts',
        () async {
      SharedPreferences.setMockInitialValues({});
      final storage = DraftStorage();
      await storage.save({
        'currentTab': 2,
        'salaryMode': 'netToGross',
        'targetNetSalary': 6500.0,
        'salaryInput': DraftStorage.salaryToJson(const SalaryInput(
          monthlyGross: 8800,
          monthlyZakat: 120,
          epfScheme: EpfScheme.foreign2,
        )),
        'dsrInput': DraftStorage.dsrToJson(const DsrInput(
          netMonthlyIncome: 7200,
          microDebt: 250,
        )),
        'activeLoanType': 'carLoan',
        'homeLoanInput': DraftStorage.loanToJson(const LoanInput(
          type: LoanType.homeLoan,
          price: 620000,
          annualRatePct: 4.1,
          tenureYears: 30,
          isSubsale: true,
        )),
        'carLoanInput': DraftStorage.loanToJson(const LoanInput(
          type: LoanType.carLoan,
          price: 110000,
          annualRatePct: 2.8,
          tenureYears: 7,
          carMonthsPaid: 18,
        )),
      });

      final restored = AppProvider(draftStorage: storage);
      await restored.loadDraft();
      expect(restored.currentTab, 2);
      expect(restored.salaryMode, SalaryCalcMode.netToGross);
      expect(restored.targetNetSalary, 6500.0);
      expect(restored.salaryInput.epfScheme, EpfScheme.foreign2);
      expect(restored.salaryInput.monthlyZakat, 120.0);
      expect(restored.dsrInput.microDebt, 250.0);
      expect(restored.activeLoanType, LoanType.carLoan);
      expect(restored.homeLoanInput.isSubsale, true);
      expect(restored.carLoanInput.carMonthsPaid, 18);
      restored.dispose();
    });

    test('formatters handle NaN and Infinity safely without RangeError', () {
      expect(formatRm(double.nan), 'RM 0.00');
      expect(formatRm(double.infinity), 'RM 0.00');
      expect(formatRm(double.negativeInfinity, decimals: 0), 'RM 0');
      expect(formatRmCompact(double.nan), 'RM 0');
      expect(formatRmCompact(double.infinity), 'RM 0');
      expect(formatPercent(double.nan), '0.0%');
      expect(formatRatePct(double.infinity), '0');
    });

    test('StatutoryTables.lookup returns zero bracket for NaN and negative wage',
        () {
      final nanB = StatutoryTables.lookup(double.nan);
      expect(nanB.socsoCat1Employee, 0);
      expect(nanB.eisEmployee, 0);
      final negB = StatutoryTables.lookup(-500);
      expect(negB.socsoCat1Employee, 0);
      final infB = StatutoryTables.lookup(double.infinity);
      expect(infB.socsoCat1Employee, 29.75);
      expect(infB.eisEmployee, 11.90);
    });

    test('SavedScenario.fromJson rejects non-finite numeric values', () {
      expect(
        () => SavedScenario.fromJson({
          'id': 'inf_1',
          'title': 'Bad',
          'kind': 'salary',
          'primaryValue': double.infinity,
        }),
        throwsFormatException,
      );
      expect(
        () => SavedScenario.fromJson({
          'id': 'nan_1',
          'title': 'Bad',
          'kind': 'salary',
          'secondaryValue': double.nan,
        }),
        throwsFormatException,
      );
    });

    test('AppProvider.importBackupJson rolls back atomically on bad scenarios',
        () async {
      SharedPreferences.setMockInitialValues({});
      final provider = AppProvider();
      final origGross = provider.salaryInput.monthlyGross;
      final badBackup = jsonEncode({
        'draft': {
          'salaryInput': DraftStorage.salaryToJson(
            const SalaryInput(monthlyGross: 9999),
          ),
        },
        'scenarios': [
          {'id': 'bad', 'primaryValue': 'not-a-number'},
        ],
      });
      final ok = await provider.importBackupJson(badBackup);
      expect(ok, isFalse);
      expect(provider.salaryInput.monthlyGross, origGross);
      provider.dispose();
    });

    test('AdService.createBannerAd returns null safely after dispose',
        () async {
      final ads = AdService();
      var failedCalled = false;
      ads.dispose();
      final banner = await ads.createBannerAd(
        onFailed: () => failedCalled = true,
      );
      expect(banner, isNull);
      expect(failedCalled, isFalse);
    });

    test('PayCalculator guards NaN and near-zero savings cleanly', () {
      expect(
        PayCalculator.calculateExtraPaymentSavings(
          principal: double.nan,
          annualRatePct: 4.2,
          tenureYears: 30,
          extraMonthly: 500,
        ),
        isNull,
      );
      expect(
        PayCalculator.solveEffectiveInterestRate(
          principal: double.nan,
          monthlyPayment: 1000,
          totalMonths: 60,
        ),
        0.0,
      );
      final refiTiny = PayCalculator.calculateRefinanceEnhanced(
        principal: 400000,
        currentMonthly: 2000.0000001,
        tenureYears: 30,
        newRatePct: 0.0,
        closingCosts: 6000,
      );
      expect(refiTiny.breakEvenMonths, greaterThanOrEqualTo(0));

      final trap = PayCalculator.calculateCardDebtTrap(
        balance: 5000,
        annualInterestRatePct: double.nan,
        minPaymentPct: double.nan,
        btMonths: 12,
        btUpfrontFeePct: double.nan,
        personalLoanFlatRatePct: double.nan,
      );
      expect(trap.minPayTotalInterest.isFinite, isTrue);

      final ut = PayCalculator.calculateUnitTrustDrag(
        initialLumpSum: 10000,
        monthlyContribution: 500,
        years: 10,
        grossAnnualReturnPct: double.nan,
        salesChargePct: double.nan,
        annualMerPct: double.nan,
        lowFeeMerPct: double.nan,
      );
      expect(ut.feeDragTotal.isFinite, isTrue);

      final snow = PayCalculator.calculateDebtSnowballVsAvalanche(
        debts: const [
          DebtItemInput(
              name: 'Bad', balance: double.nan, aprPct: 18, minPayment: 100),
          DebtItemInput(
              name: 'Card', balance: 5000, aprPct: double.nan, minPayment: 100),
          DebtItemInput(
              name: 'Loan', balance: 8000, aprPct: 6.0, minPayment: double.nan),
        ],
        extraMonthlyBudget: 200,
      );
      expect(snow.avalancheTotalInterest.isFinite, isTrue);
      expect(snow.snowballTotalInterest.isFinite, isTrue);
    });
  });
}
