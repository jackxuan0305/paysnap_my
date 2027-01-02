import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/draft_storage.dart';
import 'package:paysnap_my/services/pay_calculator.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Budget 2027 — Income tax brackets & RM12,000 self relief', () {
    test('defaults to YA 2026 with RM9,000 self relief', () {
      const input = SalaryInput(monthlyGross: 5000);
      expect(input.taxYear, 2026);
      final res = PayCalculator.calculateSalary(input);
      expect(res.taxYear, 2026);
      // 60,000 - 4,000 EPF cap - 9,000 self = 47,000
      expect(res.annualChargeableIncome, 47000.0);
    });

    test('YA 2027 applies RM12,000 self relief', () {
      const input = SalaryInput(monthlyGross: 5000, taxYear: 2027);
      final res = PayCalculator.calculateSalary(input);
      expect(res.taxYear, 2027);
      // 60,000 - 4,000 EPF cap - 12,000 self = 44,000
      expect(res.annualChargeableIncome, 44000.0);
    });

    test('YA 2027 brackets lower 70k-100k (18%), 100k-150k (24%), raise >1M (30%)', () {
      // At RM100,000 chargeable: 30k slice drops 19% -> 18% = -RM300
      final t26_100 = PayCalculator.computeMalaysiaTax(100000, taxYear: 2026);
      final t27_100 = PayCalculator.computeMalaysiaTax(100000, taxYear: 2027);
      expect(t26_100.marginalRatePct, 19.0);
      expect(t27_100.marginalRatePct, 18.0);
      expect(t26_100.taxPayable - t27_100.taxPayable, 300.0);

      // At RM150,000 chargeable: extra 50k slice drops 25% -> 24% = -RM500 (cum -RM800)
      final t26_150 = PayCalculator.computeMalaysiaTax(150000, taxYear: 2026);
      final t27_150 = PayCalculator.computeMalaysiaTax(150000, taxYear: 2027);
      expect(t26_150.marginalRatePct, 25.0);
      expect(t27_150.marginalRatePct, 24.0);
      expect(t26_150.taxPayable - t27_150.taxPayable, 800.0);

      // At RM1,500,000 chargeable: 500k slice rises 28% -> 30% = +RM10,000 (net +RM9,200)
      final t26_15m = PayCalculator.computeMalaysiaTax(1500000, taxYear: 2026);
      final t27_15m = PayCalculator.computeMalaysiaTax(1500000, taxYear: 2027);
      expect(t26_15m.marginalRatePct, closeTo(28.0, 0.001));
      expect(t27_15m.marginalRatePct, closeTo(30.0, 0.001));
      expect(t27_15m.taxPayable - t26_15m.taxPayable, 9200.0);
    });

    test('Secondary tax calculators respect YA 2027', () {
      final cp26 = PayCalculator.calculateFreelancerCp500(
        annualRevenue: 80000,
        businessExpenses: 0,
        taxYear: 2026,
      );
      final cp27 = PayCalculator.calculateFreelancerCp500(
        annualRevenue: 80000,
        businessExpenses: 0,
        taxYear: 2027,
      );
      expect(cp26.chargeableIncome - cp27.chargeableIncome, 3000.0);
      expect(cp27.annualTax, lessThan(cp26.annualTax));

      final jt26 = PayCalculator.calculateJointVsSeparateTax(
        yourAnnualGross: 90000,
        yourAnnualEpf: 4000,
        spouseAnnualGross: 60000,
        spouseAnnualEpf: 4000,
        taxYear: 2026,
      );
      final jt27 = PayCalculator.calculateJointVsSeparateTax(
        yourAnnualGross: 90000,
        yourAnnualEpf: 4000,
        spouseAnnualGross: 60000,
        spouseAnnualEpf: 4000,
        taxYear: 2027,
      );
      expect(jt27.separateTaxTotal, lessThan(jt26.separateTaxTotal));
      expect(jt27.jointTaxTotal, lessThan(jt26.jointTaxTotal));

      final sdn26 = PayCalculator.calculateSdnBhdSplit(
        annualCompanyProfit: 250000,
        monthlyDirectorSalary: 10000,
        taxYear: 2026,
      );
      final sdn27 = PayCalculator.calculateSdnBhdSplit(
        annualCompanyProfit: 250000,
        monthlyDirectorSalary: 10000,
        taxYear: 2027,
      );
      expect(sdn27.personalTax, lessThan(sdn26.personalTax));
      expect(sdn27.corporateTax, lessThan(sdn26.corporateTax));
    });

    test('SME corporate tax drops 1% (14/16/24%) in YA 2027', () {
      final c26 = PayCalculator.calculateSdnBhdSplit(
        annualCompanyProfit: 600000,
        monthlyDirectorSalary: 0,
        taxYear: 2026,
      );
      final c27 = PayCalculator.calculateSdnBhdSplit(
        annualCompanyProfit: 600000,
        monthlyDirectorSalary: 0,
        taxYear: 2027,
      );
      expect(c26.corporateTax, 99000.0);
      expect(c27.corporateTax, 93000.0);
    });

    test('KWSP RIA uses gazetted 2027 Basic Savings table when taxYear=2027', () {
      double bench(int age, int yr) => PayCalculator.calculateKwspRia(
            currentAge: age,
            currentEpfBalance: 0,
            monthlyTotalEpf: 0,
            taxYear: yr,
          ).ageBenchmark2026;
      expect(bench(20, 2026), 1500.0);
      expect(bench(20, 2027), 1600.0);
      expect(bench(30, 2026), 26300.0);
      expect(bench(30, 2027), 29300.0);
      expect(bench(45, 2026), 108000.0);
      expect(bench(45, 2027), 120000.0);
      expect(bench(60, 2026), 270000.0);
      expect(bench(60, 2027), 300000.0);
    });
  });

  group('Budget 2027 — First-time homebuyer stamp duty (RM500k–RM750k)', () {
    test('YA 2026 gives 0 exemption above RM500,000', () {
      final cost = PayCalculator.calculateHomeUpfrontCost(
        price: 650000,
        downPayment: 65000,
        principal: 585000,
        isFirstTimeHomeBuyer: true,
        taxYear: 2026,
      );
      expect(cost.firstTimeExemptApplied, false);
      expect(cost.firstTimePartialExemptApplied, false);
      expect(cost.motStampDuty, 13500.0);
      expect(cost.loanStampDuty, 2925.0);
      expect(cost.stampDutySavedByFtb, 0.0);
    });

    test('YA 2027 RM500,000 is 100% exempt', () {
      final cost = PayCalculator.calculateHomeUpfrontCost(
        price: 500000,
        downPayment: 50000,
        principal: 450000,
        isFirstTimeHomeBuyer: true,
        taxYear: 2027,
      );
      expect(cost.firstTimeExemptApplied, true);
      expect(cost.firstTimePartialExemptApplied, false);
      expect(cost.motStampDuty, 0.0);
      expect(cost.loanStampDuty, 0.0);
      expect(cost.stampDutySavedByFtb, 11250.0);
    });

    test('YA 2027 RM750,000 with 100% financing matches official example', () {
      final cost = PayCalculator.calculateHomeUpfrontCost(
        price: 750000,
        downPayment: 0,
        principal: 750000,
        isFirstTimeHomeBuyer: true,
        taxYear: 2027,
      );
      expect(cost.firstTimeExemptApplied, false);
      expect(cost.firstTimePartialExemptApplied, true);
      expect(cost.motStampDuty, 3750.0);
      expect(cost.loanStampDuty, 625.0);
      expect(cost.stampDutySavedByFtb, 15875.0);
    });

    test('YA 2027 RM750,000 with 90% LTV scales loan stamp duty balance', () {
      final cost = PayCalculator.calculateHomeUpfrontCost(
        price: 750000,
        downPayment: 75000,
        principal: 675000,
        isFirstTimeHomeBuyer: true,
        taxYear: 2027,
      );
      expect(cost.motStampDuty, 3750.0);
      // (675k - 500k) * 0.005 * 0.5 = 437.50
      expect(cost.loanStampDuty, 437.50);
    });

    test('YA 2027 RM750,001 and non-citizen get no FTB exemption', () {
      final over = PayCalculator.calculateHomeUpfrontCost(
        price: 750001,
        downPayment: 75000.1,
        principal: 675000.9,
        isFirstTimeHomeBuyer: true,
        taxYear: 2027,
      );
      expect(over.firstTimeExemptApplied, false);
      expect(over.firstTimePartialExemptApplied, false);
      expect(over.stampDutySavedByFtb, 0.0);

      final foreign = PayCalculator.calculateHomeUpfrontCost(
        price: 600000,
        downPayment: 60000,
        principal: 540000,
        isFirstTimeHomeBuyer: true,
        isNonCitizenBuyer: true,
        taxYear: 2027,
      );
      expect(foreign.nonCitizenRateApplied, true);
      expect(foreign.motStampDuty, 48000.0);
      expect(foreign.stampDutySavedByFtb, 0.0);
    });
  });

  group('Budget 2027 — LINDUNG 24 Jam (0.75%, RM6k cap, RM150 relief)', () {
    test('local voluntary YA 2027 deducts 0.75% and caps relief at RM150', () {
      const input = SalaryInput(
        monthlyGross: 4000,
        taxYear: 2027,
        includeLindung24Jam: true,
      );
      final res = PayCalculator.calculateSalary(input);
      expect(res.lindung24JamEmployee, 30.0);
      expect(res.lindung24JamRelief, 150.0);
      // 48,000 - 4,000 EPF - 12,000 self - 150 LINDUNG = 31,850
      expect(res.annualChargeableIncome, 31850.0);
    });

    test('foreign worker mandatory 0.75% in YA 2027 capped at RM45/mo', () {
      const y26 = SalaryInput(
        monthlyGross: 8000,
        epfScheme: EpfScheme.foreign2,
        taxYear: 2026,
      );
      const y27 = SalaryInput(
        monthlyGross: 8000,
        epfScheme: EpfScheme.foreign2,
        taxYear: 2027,
      );
      final r26 = PayCalculator.calculateSalary(y26);
      final r27 = PayCalculator.calculateSalary(y27);
      expect(r26.lindung24JamEmployee, 0.0);
      expect(r27.lindung24JamEmployee, 45.0);
      expect(r27.lindung24JamRelief, 0.0);
    });
  });

  group('Persistence, Provider sync & i18n parity', () {
    test('DraftStorage preserves taxYear and includeLindung24Jam', () {
      const s = SalaryInput(
        monthlyGross: 6200,
        taxYear: 2027,
        includeLindung24Jam: true,
      );
      final restored = DraftStorage.salaryFromJson(DraftStorage.salaryToJson(s));
      expect(restored.taxYear, 2027);
      expect(restored.includeLindung24Jam, true);

      // Legacy draft without taxYear defaults safely to 2026
      final legacy = DraftStorage.salaryFromJson({'monthlyGross': 5000});
      expect(legacy.taxYear, 2026);
      expect(legacy.includeLindung24Jam, false);
    });

    test('AppProvider.setTaxYear syncs salary and loans', () {
      final p = AppProvider();
      expect(p.salaryInput.taxYear, 2026);
      expect(p.homeLoanInput.taxYear, 2026);
      p.setTaxYear(2027);
      expect(p.salaryInput.taxYear, 2027);
      expect(p.homeLoanInput.taxYear, 2027);
      expect(p.carLoanInput.taxYear, 2027);
      p.dispose();
    });

    test('en/ms/zh lang files keep 100% key parity', () {
      Map<String, dynamic> load(String name) =>
          jsonDecode(File('assets/lang/$name.json').readAsStringSync())
              as Map<String, dynamic>;
      final enKeys = load('en').keys.toSet();
      final msKeys = load('ms').keys.toSet();
      final zhKeys = load('zh').keys.toSet();
      expect(msKeys, enKeys);
      expect(zhKeys, enKeys);
    });

    test('zero-gross retains taxYear and loan/upfront sanitize NaN/Infinity', () {
      final zero27 = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 0, taxYear: 2027),
      );
      expect(zero27.taxYear, 2027);

      final nanUpfront = PayCalculator.calculateHomeUpfrontCost(
        price: double.nan,
        downPayment: double.infinity,
        principal: double.nan,
        isFirstTimeHomeBuyer: true,
        taxYear: 2027,
      );
      expect(nanUpfront.totalCashNeeded.isFinite, true);
      expect(nanUpfront.totalCashNeeded, 0.0);

      final nanLoan = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: double.nan,
          annualRatePct: double.infinity,
          tenureYears: 30,
          taxYear: 2027,
        ),
      );
      expect(nanLoan.monthlyPayment.isFinite, true);
      expect(nanLoan.homeUpfrontCost!.totalCashNeeded.isFinite, true);

      final p = AppProvider();
      p.updateSalary(
        const SalaryInput(
          monthlyGross: 4000,
          taxYear: 2027,
          includeLindung24Jam: true,
        ),
      );
      expect(p.buildTextSummary(), contains('LINDUNG 24 Jam: -RM 30.00'));
      p.dispose();

      final nanDsr = PayCalculator.calculateDsr(
        const DsrInput(
          netMonthlyIncome: double.nan,
          variableIncomeMonthly: double.infinity,
          variableHaircutPct: double.nan,
          housingLoan: double.nan,
          creditCardBalance: double.infinity,
          refHomeRatePct: double.nan,
          refHomeYears: 0,
        ),
      );
      expect(nanDsr.dsrPct.isFinite, true);
      expect(nanDsr.totalCommitments.isFinite, true);
      expect(nanDsr.estimatedMaxHomeLoan.isFinite, true);
      expect(nanDsr.oprStressPoints.every((pt) => pt.stressedRatePct.isFinite), true);
    });
  });
}
