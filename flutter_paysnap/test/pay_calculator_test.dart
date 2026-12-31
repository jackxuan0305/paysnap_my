import 'package:flutter_test/flutter_test.dart';
import 'package:paysnap_my/data/statutory_tables.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/draft_storage.dart';
import 'package:paysnap_my/services/pay_calculator.dart';

void main() {
  group('PERKESO SOCSO & EIS wage-bracket lookup', () {
    test('verifies lower brackets and RM6,000 ceiling checkpoints', () {
      final b300 = StatutoryTables.lookup(250);
      expect(b300.socsoCat1Employee, 1.25);
      expect(b300.socsoCat1Employer, 4.35);
      expect(b300.eisEmployee, 0.50);

      final b400 = StatutoryTables.lookup(350);
      expect(b400.socsoCat1Employee, 1.75);
      expect(b400.socsoCat1Employer, 6.15);

      final b500 = StatutoryTables.lookup(450);
      expect(b500.socsoCat1Employee, 2.25);
      expect(b500.socsoCat1Employer, 7.85);

      final b1000 = StatutoryTables.lookup(950);
      expect(b1000.socsoCat1Employee, 4.75);
      expect(b1000.socsoCat1Employer, 16.65);
      expect(b1000.eisEmployee, 1.90);

      final b2000 = StatutoryTables.lookup(2000);
      expect(b2000.socsoCat1Employee, 9.75);
      expect(b2000.socsoCat1Employer, 34.15);
      expect(b2000.eisEmployee, 3.90);

      final b5000 = StatutoryTables.lookup(5000);
      expect(b5000.socsoCat1Employee, 24.75);
      expect(b5000.socsoCat1Employer, 86.65);
      expect(b5000.eisEmployee, 9.90);

      final b6000 = StatutoryTables.lookup(6000);
      expect(b6000.socsoCat1Employee, 29.75);
      expect(b6000.socsoCat1Employer, 104.15);
      expect(b6000.socsoCat2Employer, 74.40);
      expect(b6000.eisEmployee, 11.90);
      expect(b6000.eisEmployer, 11.90);

      // Above RM6,000 remains strictly capped
      final b12000 = StatutoryTables.lookup(12000);
      expect(b12000.socsoCat1Employee, 29.75);
      expect(b12000.socsoCat1Employer, 104.15);
      expect(b12000.eisEmployee, 11.90);
    });
  });

  group('Salary & PCB calculations', () {
    test('RM5,000 salary uses 13% employer EPF and RM4,000 tax relief cap', () {
      final res = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 5000),
      );
      expect(res.epfEmployee, 550.0); // 11%
      expect(res.epfEmployerRatePct, 13.0);
      expect(res.epfEmployer, 650.0);
      expect(res.socsoEmployee, 24.75);
      expect(res.eisEmployee, 9.90);
      // Chargeable: 60000 - 4000 (EPF cap) - 9000 (personal) = 47000
      expect(res.annualChargeableIncome, 47000.0);
      // Tax on 47000: 0 + 150 + 450 + 12000*0.06(720) = 1320 -> 110/mo
      expect(res.annualTaxEstimated, 1320.0);
      expect(res.pcbMonthly, 110.0);
      expect(res.netMonthly, closeTo(5000 - 550 - 24.75 - 9.90 - 110.0, 0.01));
    });

    test('RM6,500 salary drops employer EPF to 12% and caps SOCSO/EIS', () {
      final res = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 6500),
      );
      expect(res.epfEmployerRatePct, 12.0);
      expect(res.socsoEmployee, 29.75);
      expect(res.eisEmployee, 11.90);
    });

    test('Age 60+ switches to SOCSO Cat 2 (0% employee) and 0% EIS', () {
      final res = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 6000, isAge60OrAbove: true),
      );
      expect(res.socsoEmployee, 0.0);
      expect(res.socsoEmployer, 74.40);
      expect(res.eisEmployee, 0.0);
      expect(res.eisEmployer, 0.0);
      expect(res.epfEmployee, 0.0);
      expect(res.epfEmployerRatePct, 4.0);
    });

    test('Married non-working spouse + 2 children lowers PCB', () {
      final single = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 8000),
      );
      final family = PayCalculator.calculateSalary(
        const SalaryInput(
          monthlyGross: 8000,
          maritalStatus: MaritalTaxStatus.marriedNonWorkingSpouse,
          childrenCount: 2,
        ),
      );
      expect(family.pcbMonthly, lessThan(single.pcbMonthly));
      expect(
        single.annualChargeableIncome - family.annualChargeableIncome,
        8000.0, // 4000 spouse + 2*2000 children
      );
    });
  });

  group('DSR & reverse mortgage estimate', () {
    test('calculates 5% credit card minimum and risk tiers accurately', () {
      final low = PayCalculator.calculateDsr(
        const DsrInput(
          netMonthlyIncome: 5000,
          carLoan: 700,
          ptptn: 200,
          creditCardBalance: 2000, // 5% = 100
        ),
      );
      expect(low.creditCardMinPayment, 100.0);
      expect(low.totalCommitments, 1000.0);
      expect(low.dsrPct, 20.0);
      expect(low.riskLevel, DsrRiskLevel.low);
      // At 65% cap: 3250 - 1000 = 2250 remaining monthly capacity
      expect(low.remainingCapacityMonthly, 2250.0);
      expect(low.estimatedMaxHomeLoan, greaterThan(450000));

      final mid = PayCalculator.calculateDsr(
        const DsrInput(netMonthlyIncome: 4000, housingLoan: 1500, carLoan: 500),
      );
      expect(mid.dsrPct, 50.0);
      expect(mid.riskLevel, DsrRiskLevel.moderate);

      final high = PayCalculator.calculateDsr(
        const DsrInput(netMonthlyIncome: 4000, housingLoan: 2200, carLoan: 600),
      );
      expect(high.dsrPct, 70.0);
      expect(high.riskLevel, DsrRiskLevel.high);
      expect(high.remainingCapacityMonthly, 0.0);
    });
  });

  group('Loan formulas (Home Reducing Balance vs Car Flat Rate)', () {
    test('home loan reducing balance matches standard mortgage math', () {
      final res = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 500000,
          downPaymentMode: DownPaymentMode.percent,
          downPaymentValue: 10,
          annualRatePct: 4.2,
          tenureYears: 35,
        ),
      );
      expect(res.downPaymentAmount, 50000.0);
      expect(res.principal, 450000.0);
      // Standard RM450k @ 4.2% / 35 yrs (420 mos, r=0.0035) = RM2,046.83/mo
      expect(res.monthlyPayment, closeTo(2046.83, 0.05));
      expect(res.totalInterest, greaterThan(400000));
    });

    test('car loan flat rate matches hire purchase formula', () {
      final res = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.carLoan,
          price: 100000,
          downPaymentMode: DownPaymentMode.amount,
          downPaymentValue: 10000,
          annualRatePct: 3.0,
          tenureYears: 5,
        ),
      );
      expect(res.principal, 90000.0);
      expect(res.downPaymentPercent, 10.0);
      // Total interest = 90000 * 0.03 * 5 = 13500
      expect(res.totalInterest, 13500.0);
      // Monthly = (90000 + 13500) / 60 = 1725.00
      expect(res.monthlyPayment, 1725.00);
    });
  });

  group('Scenario serialization', () {
    test('SavedScenario round-trips cleanly through JSON', () {
      final orig = SavedScenario(
        id: 's1',
        title: 'Offer A',
        kind: ScenarioKind.salary,
        createdAt: DateTime(2026, 12, 29),
        primaryValue: 4305.35,
        secondaryValue: 5000.0,
        tertiaryValue: 694.65,
        quaternaryValue: 746.55,
        details: {'EPF': 'RM 550.00'},
      );
      final restored = SavedScenario.fromJson(orig.toJson());
      expect(restored.id, orig.id);
      expect(restored.title, orig.title);
      expect(restored.kind, orig.kind);
      expect(restored.primaryValue, orig.primaryValue);
      expect(restored.details['EPF'], 'RM 550.00');
    });
  });

  group('P0 differentiator features', () {
    test('Net -> Gross reverse solver meets target take-home pay accurately', () {
      final res = PayCalculator.solveGrossFromNet(
        targetNetMonthly: 5000,
        baseInput: const SalaryInput(),
      );
      expect(res.netMonthly, greaterThanOrEqualTo(5000.0));
      expect(res.netMonthly, lessThanOrEqualTo(5005.0));
      expect(res.grossMonthly, greaterThan(5500.0));
    });

    test('DSR applies variable income haircut and computes OPR stress test', () {
      final res = PayCalculator.calculateDsr(
        const DsrInput(
          netMonthlyIncome: 4000,
          variableIncomeMonthly: 2000,
          variableHaircutPct: 70, // recognizes 1400
          carLoan: 1000,
          maxDsrThresholdPct: 65,
        ),
      );
      expect(res.recognizedVariableIncome, 1400.0);
      expect(res.effectiveNetIncome, 5400.0);
      expect(res.dsrPct, closeTo((1000 / 5400) * 100, 0.05));
      expect(res.oprStressPoints.length, 2);
      expect(res.oprStressPoints[0].deltaRatePct, 0.25);
      expect(res.oprStressPoints[1].deltaRatePct, 0.50);
      expect(
        res.oprStressPoints[1].extraMonthlyPayment,
        greaterThan(res.oprStressPoints[0].extraMonthlyPayment),
      );
      expect(res.oprStressPoints[1].stressedDsrPct, greaterThan(65.0));
    });

    test('Car loan flat rate discloses true EIR vs 2026 reducing balance', () {
      final flat = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.carLoan,
          carLoanMethod: CarLoanMethod.flatRate,
          price: 100000,
          downPaymentValue: 10,
          annualRatePct: 2.9,
          tenureYears: 9,
        ),
      );
      // 2.9% flat over 9 yrs corresponds to ~5.3%-5.6% true EIR
      expect(flat.effectiveInterestRatePct, greaterThan(5.0));
      expect(flat.effectiveInterestRatePct, lessThan(6.0));

      final reducing = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.carLoan,
          carLoanMethod: CarLoanMethod.reducingBalance2026,
          price: 100000,
          downPaymentValue: 10,
          annualRatePct: 2.9,
          tenureYears: 9,
        ),
      );
      expect(reducing.effectiveInterestRatePct, 2.9);
      expect(reducing.totalInterest, lessThan(flat.totalInterest));
    });

    test('Home loan upfront costs compute MOT, 0.5% loan stamp & first-time exemption', () {
      final standard = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 500000,
          downPaymentValue: 10,
          annualRatePct: 4.2,
          tenureYears: 35,
          isFirstTimeHomeBuyer: false,
        ),
      );
      final cost = standard.homeUpfrontCost!;
      expect(cost.motStampDuty, 9000.0); // 100k*1% + 400k*2%
      expect(cost.loanStampDuty, 2250.0); // 450k*0.5%
      expect(cost.spaLegalFee, 6250.0); // 500k*1.25%
      expect(cost.loanLegalFee, 5625.0); // 450k*1.25%
      expect(cost.firstTimeExemptApplied, false);

      final firstTime = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 500000,
          downPaymentValue: 10,
          annualRatePct: 4.2,
          tenureYears: 35,
          isFirstTimeHomeBuyer: true,
        ),
      );
      final fCost = firstTime.homeUpfrontCost!;
      expect(fCost.firstTimeExemptApplied, true);
      expect(fCost.motStampDuty, 0.0);
      expect(fCost.loanStampDuty, 0.0);
      expect(fCost.spaLegalFee, 6250.0);
    });
  });

  group('Extended community pain-point features', () {
    test('EPF-exempt allowance increases net pay without affecting EPF/SOCSO/PCB', () {
      final base = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 5000),
      );
      final withExempt = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 5000, monthlyExemptAllowance: 400),
      );
      expect(withExempt.epfEmployee, base.epfEmployee);
      expect(withExempt.socsoEmployee, base.socsoEmployee);
      expect(withExempt.pcbMonthly, base.pcbMonthly);
      expect(withExempt.netMonthly, closeTo(base.netMonthly + 400, 0.01));
    });

    test('Raise reality check flags raises above and below 3% inflation', () {
      final smallRaise = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 5100, previousGrossMonthly: 5000),
      );
      expect(smallRaise.raiseComparison!.grossPctChange, 2.0);
      expect(smallRaise.raiseComparison!.beatsInflation, false);
      expect(smallRaise.raiseComparison!.netDiffMonthly, lessThan(100.0));

      final bigRaise = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 6000, previousGrossMonthly: 5000),
      );
      expect(bigRaise.raiseComparison!.grossPctChange, 20.0);
      expect(bigRaise.raiseComparison!.beatsInflation, true);
      expect(bigRaise.raiseComparison!.netDiffAnnual, greaterThan(7000));
    });

    test('Joint DSR merges spouse net income and commitments', () {
      final res = PayCalculator.calculateDsr(
        const DsrInput(
          netMonthlyIncome: 4000,
          carLoan: 1200,
          isJointApplication: true,
          spouseNetIncome: 4000,
          spouseCommitments: 800,
        ),
      );
      expect(res.effectiveNetIncome, 8000.0);
      expect(res.totalCommitments, 2000.0);
      expect(res.dsrPct, 25.0);
      expect(res.riskLevel, DsrRiskLevel.low);
    });

    test('Home extra monthly payment reduces tenure and total interest', () {
      final loan = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 500000,
          downPaymentValue: 10,
          annualRatePct: 4.2,
          tenureYears: 35,
          extraMonthlyPayment: 300,
        ),
      );
      final savings = loan.extraPaymentSavings!;
      expect(savings.yearsSaved, greaterThan(5.0));
      expect(savings.interestSaved, greaterThan(70000.0));
    });

    test('Refinance break-even computes months to recover fees', () {
      final loan = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 500000,
          downPaymentValue: 10,
          annualRatePct: 4.5,
          tenureYears: 30,
          refinanceNewRatePct: 3.9,
          refinanceFees: 6000,
        ),
      );
      final refi = loan.refinanceEstimate!;
      expect(refi.monthlySavings, greaterThan(140.0));
      expect(refi.breakEvenMonths, greaterThan(20));
      expect(refi.breakEvenMonths, lessThan(45));
    });

    test('Car 12-month salary rule and true monthly cost evaluate accurately', () {
      final salary = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 5000),
      );
      final car = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.carLoan,
          price: 90000,
          downPaymentValue: 10,
          annualRatePct: 2.9,
          tenureYears: 9,
          carRunningCostMonthly: 450,
        ),
      );
      final check = PayCalculator.evaluateCarAffordability(
        carLoan: car,
        salary: salary,
      );
      expect(check.recommendedMaxCarPrice, 60000.0);
      expect(check.priceInSalaryMonths, 18.0);
      expect(check.passes12MonthRule, false);
      expect(check.trueMonthlyCost, closeTo(car.monthlyPayment + 450, 0.01));
    });

    test('EPF 3-account split uses 75% / 15% / 10% accurately', () {
      final res = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 5000),
      );
      // Total EPF = 550 (EE) + 650 (ER 13%) = 1200
      expect(res.epfAccountSplit.totalMonthlyEpf, 1200.0);
      expect(res.epfAccountSplit.persaraan75, 900.0);
      expect(res.epfAccountSplit.sejahtera15, 180.0);
      expect(res.epfAccountSplit.fleksibel10, 120.0);
    });

    test('Bonus month applies EPF & incremental PCB with RM0 extra SOCSO/EIS', () {
      final res = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 5000, oneOffBonusAmount: 5000),
      );
      final bm = res.bonusMonth!;
      expect(bm.bonusGross, 5000.0);
      expect(bm.bonusEpfEmployee, 550.0); // 11% of 5000
      expect(bm.bonusPcb, greaterThan(200.0)); // Additional Remuneration spike
      expect(
        bm.bonusNet,
        closeTo(5000.0 - bm.bonusEpfEmployee - bm.bonusPcb, 0.01),
      );
      expect(bm.totalMonthNet, closeTo(res.netMonthly + bm.bonusNet, 0.01));
    });
  });

  group('Audit regression tests', () {
    test('Age 60+ EPF allocates 100% to Akaun Emas instead of 75/15/10', () {
      final res = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 6000, isAge60OrAbove: true),
      );
      expect(res.epfAccountSplit.isAkaunEmas, true);
      expect(res.epfAccountSplit.totalMonthlyEpf, res.epfEmployer);
      expect(res.epfAccountSplit.persaraan75, res.epfEmployer);
      expect(res.epfAccountSplit.sejahtera15, 0.0);
      expect(res.epfAccountSplit.fleksibel10, 0.0);
    });

    test('solveGrossFromNet rejects unsolvable custom EPF >= 100% cleanly', () {
      // Also verifies SalaryInput clamps custom EPF to realistic 50% ceiling
      const cappedInput = SalaryInput(
        epfScheme: EpfScheme.custom,
        customEpfRatePct: 100.0,
      );
      expect(cappedInput.employeeEpfRatePct, 50.0);

      final res = PayCalculator.solveGrossFromNet(
        targetNetMonthly: 5000,
        baseInput: cappedInput,
      );
      expect(res.grossMonthly, lessThan(20000.0));
      expect(res.netMonthly, greaterThanOrEqualTo(5000.0));
    });

    test('AppProvider.applyLoanToDsr updates loan and bumps dsrSyncRevision', () {
      final provider = AppProvider();
      final revBefore = provider.dsrSyncRevision;
      final homeLoan = provider.homeLoanResult;
      provider.applyLoanToDsr(homeLoan);
      expect(provider.dsrInput.housingLoan, homeLoan.monthlyPayment);
      expect(provider.dsrSyncRevision, greaterThan(revBefore));
      expect(provider.dsrSyncedFromSalary, false);
      provider.sendNetSalaryToDsr();
      expect(provider.dsrSyncedFromSalary, true);
    });

    test('Salary mode toggle merges bonus into basic gross cleanly', () {
      final provider = AppProvider();
      provider.updateSalary(
        const SalaryInput(monthlyGross: 5000, monthlyBonusOrAllowance: 1000),
      );
      expect(provider.salaryResult.grossMonthly, 6000.0);
      provider.setSalaryMode(SalaryCalcMode.netToGross);
      provider.setSalaryMode(SalaryCalcMode.grossToNet);
      expect(provider.salaryInput.monthlyBonusOrAllowance, 0.0);
      expect(provider.salaryInput.monthlyGross, greaterThanOrEqualTo(6000.0));
    });

    test('Scenario IDs remain unique when created rapidly', () {
      final provider = AppProvider();
      final s1 = provider.buildSalaryScenario('Offer A');
      final s2 = provider.buildSalaryScenario('Offer B');
      final l1 = provider.buildLoanScenario('Home A', provider.homeLoanResult);
      final l2 = provider.buildLoanScenario('Home B', provider.homeLoanResult);
      expect({s1.id, s2.id, l1.id, l2.id}.length, 4);
    });

    test('High-DSR OPR stress test exposes inferred principal instead of instalment', () {
      final res = PayCalculator.calculateDsr(
        const DsrInput(
          netMonthlyIncome: 4000,
          housingLoan: 2500,
          carLoan: 700,
          ptptn: 200,
        ),
      );
      expect(res.estimatedMaxHomeLoan, 0.0);
      expect(res.oprStressPrincipal, greaterThan(500000.0));
    });

    test('PERKESO brackets are strictly non-decreasing from RM0 to RM10,000', () {
      WageBracket? prev;
      for (int w = 0; w <= 10000; w += 10) {
        final cur = StatutoryTables.lookup(w.toDouble());
        if (prev != null) {
          expect(cur.socsoCat1Employee, greaterThanOrEqualTo(prev.socsoCat1Employee));
          expect(cur.socsoCat1Employer, greaterThanOrEqualTo(prev.socsoCat1Employer));
          expect(cur.socsoCat2Employer, greaterThanOrEqualTo(prev.socsoCat2Employer));
          expect(cur.eisEmployee, greaterThanOrEqualTo(prev.eisEmployee));
        }
        prev = cur;
      }
    });

    test('Malaysia tax brackets reflect RM35,000 rebate cliff accurately', () {
      expect(PayCalculator.computeMalaysiaTax(35000).taxPayable, 200.0);
      expect(PayCalculator.computeMalaysiaTax(35001).taxPayable, 600.06);
      expect(PayCalculator.computeMalaysiaTax(5000000).taxPayable.isFinite, true);
    });
  });

  group('Competitive pain-point upgrades (all 8 items)', () {
    test('Monthly Zakat (PZB) offsets PCB 1:1 as tax rebate', () {
      final base = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 8000),
      );
      final withZakat = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 8000, monthlyZakat: 200),
      );
      expect(withZakat.annualZakatRebate, 2400.0);
      expect(
        base.annualTaxEstimated - withZakat.annualTaxEstimated,
        closeTo(2400.0, 0.01),
      );
      expect(withZakat.pcbMonthly, lessThan(base.pcbMonthly));

      // Zakat exceeding tax bill clamps tax payable to RM0 (never negative)
      final capped = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 5000, monthlyZakat: 500),
      );
      expect(capped.annualTaxEstimated, 0.0);
      expect(capped.pcbMonthly, 0.0);
    });

    test('Foreign worker 2% EPF applies 2% EE + 2% ER rounded up to RM', () {
      final res = PayCalculator.calculateSalary(
        const SalaryInput(
          monthlyGross: 2501,
          epfScheme: EpfScheme.foreign2,
          oneOffBonusAmount: 1000,
        ),
      );
      // 2501 * 2% = 50.02 -> ceil to 51
      expect(res.epfEmployeeRatePct, 2.0);
      expect(res.epfEmployerRatePct, 2.0);
      expect(res.epfEmployee, 51.0);
      expect(res.epfEmployer, 51.0);
      // Bonus combined 3501 * 2% = 70.02 -> 71, incremental = 20
      expect(res.bonusMonth!.bonusEpfEmployee, 20.0);
      expect(res.bonusMonth!.bonusEpfEmployer, 20.0);
    });

    test('Annual extra tax relief lowers chargeable income and PCB', () {
      final base = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 8000),
      );
      final relieved = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 8000, annualExtraTaxRelief: 6000),
      );
      expect(
        base.annualChargeableIncome - relieved.annualChargeableIncome,
        6000.0,
      );
      expect(relieved.pcbMonthly, lessThan(base.pcbMonthly));
    });

    test('DSR includes BNPL / SPayLater / ASBF micro-debt commitment', () {
      final res = PayCalculator.calculateDsr(
        const DsrInput(
          netMonthlyIncome: 5000,
          carLoan: 700,
          microDebt: 300,
        ),
      );
      expect(res.totalCommitments, 1000.0);
      expect(res.dsrPct, 20.0);
    });

    test('Home upfront includes 8% legal SST and computes MRTA extra interest', () {
      final res = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 500000,
          downPaymentValue: 10,
          annualRatePct: 4.2,
          tenureYears: 35,
          includeLegalSst8Pct: true,
          mrtaAmount: 15000,
        ),
      );
      final c = res.homeUpfrontCost!;
      // (6250 + 5625) * 8% = 950.00
      expect(c.legalSst8Pct, 950.0);
      expect(c.totalStampAndLegal, 9000 + 2250 + 6250 + 5625 + 950);
      expect(res.mrtaAmount, 15000.0);
      expect(res.mrtaExtraInterest, greaterThan(12000.0));

      final noSst = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 500000,
          downPaymentValue: 10,
          annualRatePct: 4.2,
          tenureYears: 35,
          includeLegalSst8Pct: false,
        ),
      );
      expect(noSst.homeUpfrontCost!.legalSst8Pct, 0.0);
    });

    test('Home amortization milestones show front-loaded interest and zero final balance', () {
      final milestones = PayCalculator.buildAmortizationMilestones(
        principal: 450000,
        annualRatePct: 4.2,
        tenureYears: 35,
      );
      expect(milestones.map((m) => m.year).toList(), [1, 5, 10, 20, 35]);
      // First year is predominantly interest (>70%)
      expect(milestones.first.yearInterestSharePct, greaterThan(70.0));
      // Final year balance reaches RM0
      expect(milestones.last.remainingBalance, closeTo(0.0, 0.01));
    });

    test('Car Rule of 78 early settlement computes statutory rebate vs 2026 reducing balance', () {
      final settle = PayCalculator.calculateCarEarlySettlement(
        principal: 90000,
        flatAnnualRatePct: 3.0,
        tenureYears: 5,
        monthsPaid: 24,
      )!;
      expect(settle.monthsPaid, 24);
      expect(settle.remainingMonths, 36);
      // Total interest = 13500; rebate = 13500 * (36*37)/(60*61) = 4913.11
      expect(settle.rule78InterestRebate, closeTo(4913.11, 0.05));
      // Monthly = 1725; 1725 * 36 - 4913.11 = 57186.89
      expect(settle.rule78SettlementAmount, closeTo(57186.89, 0.05));
      expect(settle.reducingSettlementAmount, greaterThan(50000));
    });
  });

  group('Second-wave upgrades (v3)', () {
    test('Subsale upfront adds valuation fee and disbursements', () {
      final res = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 500000,
          downPaymentValue: 10,
          annualRatePct: 4.2,
          tenureYears: 35,
          isSubsale: true,
        ),
      );
      final c = res.homeUpfrontCost!;
      // 100k * 0.25% (250) + 400k * 0.20% (800) = 1050
      expect(c.valuationFee, 1050.0);
      expect(c.disbursementFee, 1600.0);
      expect(
        c.totalStampAndLegal,
        9000 + 2250 + 6250 + 5625 + 950 + 1050 + 1600,
      );
    });

    test('Employment Act 1955 overtime uses statutory /26 formula', () {
      final ot = PayCalculator.calculateOvertime(
        monthlyBasic: 2600,
        dailyHours: 8,
        normalHours: 2,
        restHours: 1,
        publicHours: 1,
      );
      // ORP = 2600/26 = 100, HRP = 100/8 = 12.50
      expect(ot.ordinaryRatePerDay, 100.0);
      expect(ot.hourlyRate, 12.50);
      expect(ot.normalPay, 37.50); // 12.5 * 1.5 * 2
      expect(ot.restDayPay, 25.00); // 12.5 * 2.0 * 1
      expect(ot.publicHolidayPay, 37.50); // 12.5 * 3.0 * 1
      expect(ot.totalOvertimePay, 100.0);
      expect(ot.isStatutoryCovered, true);

      final exec = PayCalculator.calculateOvertime(monthlyBasic: 6000);
      expect(exec.isStatutoryCovered, false);
    });

    test('EPF dividend projection and RM10k withdrawal opportunity cost', () {
      final p = PayCalculator.calculateEpfProjection(
        monthlyContribution: 1200,
        dividendRatePct: 5.5,
        withdrawalAmount: 10000,
      );
      expect(p.projected10Yrs, greaterThan(180000));
      expect(p.projected20Yrs, greaterThan(500000));
      // 10000 * 1.055^20 = 29177.57
      expect(p.opportunityCost20Yrs, closeTo(29177.57, 1.0));
    });

    test('RPGT estimator handles citizen vs foreigner holding tiers', () {
      final c4 = PayCalculator.calculateRpgt(
        acquisitionPrice: 400000,
        disposalPrice: 550000,
        allowableCosts: 25000,
        holdingYears: 4,
        isCitizenOrPr: true,
      );
      expect(c4.chargeableGain, 125000.0);
      expect(c4.ratePct, 20.0);
      expect(c4.estimatedTax, 25000.0);
      expect(c4.lifetimeExemptionAmount, 12500.0); // max(10k, 10%)

      final c6 = PayCalculator.calculateRpgt(
        acquisitionPrice: 400000,
        disposalPrice: 550000,
        holdingYears: 6,
        isCitizenOrPr: true,
      );
      expect(c6.ratePct, 0.0);
      expect(c6.estimatedTax, 0.0);

      final f6 = PayCalculator.calculateRpgt(
        acquisitionPrice: 400000,
        disposalPrice: 550000,
        holdingYears: 6,
        isCitizenOrPr: false,
      );
      expect(f6.ratePct, 10.0);
      expect(f6.estimatedTax, 15000.0);
    });

    test('buildFullAmortizationCsv outputs header + all monthly rows ending at 0', () {
      final csv = PayCalculator.buildFullAmortizationCsv(
        principal: 450000,
        annualRatePct: 4.2,
        tenureYears: 35,
      );
      final lines = csv.trim().split('\n');
      expect(lines.length, 421); // header + 420 months
      expect(lines.first, contains('Cumulative Interest'));
      expect(lines.last, contains(',0.00,'));
    });
  });

  group('Competitive pain-point upgrades v4 (all 8 items)', () {
    test('Non-resident 30% flat tax computes refund vs resident progressive tax', () {
      final res = PayCalculator.calculateSalary(
        const SalaryInput(
          monthlyGross: 10000,
          isTaxResident: false,
          oneOffBonusAmount: 5000,
        ),
      );
      expect(res.isTaxResident, false);
      expect(res.annualTaxEstimated, 36000.0); // 30% of 120,000
      expect(res.pcbMonthly, 3000.0);
      expect(res.effectiveTaxRatePct, 30.0);
      expect(res.marginalTaxRatePct, 30.0);
      expect(res.residentRefundAnnual, greaterThan(20000.0));
      expect(res.bonusMonth!.bonusPcb, 1500.0); // 30% of 5,000

      final resident = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 10000, isTaxResident: true),
      );
      expect(resident.effectiveTaxRatePct, lessThan(resident.marginalTaxRatePct));
      expect(resident.residentRefundAnnual, 0.0);
    });

    test('Mid-year job switch TP3 simulator computes overpaid refund accurately', () {
      final tp3 = PayCalculator.calculateTp3Simulation(
        startMonth: 7, // 6 months remaining
        prevMonthsGross: 24000, // RM4k x 6
        prevMonthsEpf: 2640,
        prevMonthsPcb: 0,
        newSalaryInput: const SalaryInput(monthlyGross: 8000),
      );
      expect(tp3.remainingMonths, 6);
      expect(tp3.actualAnnualGross, 72000.0); // 24k + 48k
      expect(tp3.pcbWithoutTp3Monthly, greaterThan(tp3.pcbWithTp3Monthly));
      expect(tp3.yearEndDeltaWithoutTp3, lessThan(0)); // overpaid -> refund!
    });

    test('Sdn Bhd Salary vs Dividend includes SME tiers and 2% dividend tax > RM100k', () {
      final res = PayCalculator.calculateSdnBhdSplit(
        annualCompanyProfit: 250000,
        monthlyDirectorSalary: 5000,
      );
      expect(res.annualSalary, 60000.0);
      expect(res.employerEpf, 7800.0); // 13% of 5000 * 12
      expect(res.companyTaxableProfit, 182200.0);
      // 150k * 15% + 32.2k * 17% = 22,500 + 5,474 = 27,974
      expect(res.corporateTax, 27974.0);
      // Dividend = 182,200 - 27,974 = 154,226 -> 2% on 54,226 = 1,084.52
      expect(res.singleTierDividend, 154226.0);
      expect(res.dividendTax2Pct, closeTo(1084.52, 0.01));
      expect(res.optimalTaxLeakage, lessThanOrEqualTo(res.totalTaxLeakage));
    });

    test('Credit Card 5% minimum payment trap & 0% Balance Transfer EIR', () {
      final trap = PayCalculator.calculateCardDebtTrap(
        balance: 10000,
        annualInterestRatePct: 18.0,
        btMonths: 12,
        btUpfrontFeePct: 2.0,
        personalLoanFlatRatePct: 5.0,
      );
      expect(trap.minPayMonths, greaterThan(60));
      expect(trap.minPayTotalInterest, greaterThan(3900.0));
      expect(trap.minPayTotalInterest, lessThan(4100.0));
      expect(trap.btUpfrontFee, 200.0);
      expect(trap.btEffectiveRatePct, greaterThan(2.0));
      expect(trap.btSavingsVsMin, greaterThan(trap.plSavingsVsMin));

      final empty = PayCalculator.calculateCardDebtTrap(balance: 0);
      expect(empty.minPayMonths, 0);
      expect(empty.minPayTotalInterest, 0.0);
    });

    test('Rent vs Buy includes recurring ownership costs accurately', () {
      final rvb = PayCalculator.calculateRentVsBuy(
        propertyPrice: 500000,
        loanPrincipal: 450000,
        loanAnnualRatePct: 4.2,
        loanTenureYears: 35,
        upfrontCashNeeded: 73125,
        monthlyRent: 1800,
        monthlyMaintenance: 350,
        annualFireAndCukai: 1200, // 100/mo
        horizonYears: 10,
      );
      expect(rvb.horizonYears, 10);
      expect(rvb.ownerTrueMonthlyYear1, closeTo(2046.83 + 350 + 100, 0.1));
      expect(rvb.buyerEquity, greaterThan(0));
      expect(rvb.renterNetWorth, greaterThan(0));
      expect(rvb.buyAdvantage, closeTo(rvb.buyerEquity - rvb.renterNetWorth, 0.01));
    });

    test('Progressive interest computes 6 stages and rent overlap peak', () {
      final prog = PayCalculator.calculateProgressiveInterest(
        loanPrincipal: 450000,
        annualRatePct: 4.2,
        constructionMonths: 36,
        monthlyRentWhileWaiting: 1500,
      );
      expect(prog.stages.length, 6);
      expect(prog.stages.first.disbursedAmount, 45000.0); // 10%
      expect(prog.stages.last.disbursedAmount, 450000.0); // 100%
      expect(prog.peakMonthlyInterest, closeTo(1575.0, 0.1));
      expect(prog.peakCombinedWithRent, closeTo(3075.0, 0.1));
      expect(prog.totalPreVpInterest, greaterThan(20000.0));
    });

    test('Pay down home loan vs Invest extra cash favors higher return rate', () {
      final lowInv = PayCalculator.calculatePayVsInvest(
        loanPrincipal: 450000,
        loanAnnualRatePct: 4.2,
        tenureYears: 35,
        extraMonthly: 500,
        investAnnualReturnPct: 3.0,
      );
      final highInv = PayCalculator.calculatePayVsInvest(
        loanPrincipal: 450000,
        loanAnnualRatePct: 4.2,
        tenureYears: 35,
        extraMonthly: 500,
        investAnnualReturnPct: 6.0,
      );
      expect(lowInv.investAdvantage, lessThan(0)); // 3% < 4.2% -> pay down wins
      expect(highInv.investAdvantage, greaterThan(0)); // 6% > 4.2% -> invest wins
    });

    test('DraftStorage persists SalaryInput.isTaxResident flag', () {
      final json = DraftStorage.salaryToJson(
        const SalaryInput(monthlyGross: 9000, isTaxResident: false),
      );
      final restored = DraftStorage.salaryFromJson(json);
      expect(restored.isTaxResident, false);

      // Missing key defaults to true for backward compatibility
      final legacy = DraftStorage.salaryFromJson({'monthlyGross': 5000});
      expect(legacy.isTaxResident, true);
    });
  });

  group('Competitive pain-point upgrades v5 (all 8 items)', () {
    test('Rental Yield calculates Gross vs Net Yield and negative cash flow', () {
      final yld = PayCalculator.calculateRentalYield(
        propertyPrice: 500000,
        monthlyMortgage: 2046.83,
        monthlyRent: 2000,
        vacancyMonthsPerYear: 1,
        monthlyMaintenance: 350,
        annualFireAndCukai: 1500,
        annualRepairPctOfRent: 5.0,
        agentMonthsPerYear: 0.5,
      );
      expect(yld.grossYieldPct, 4.8);
      expect(yld.netYieldPct, lessThan(yld.grossYieldPct));
      expect(yld.monthlyNetCashFlow, lessThan(0));
      expect(yld.breakEvenMonthlyRent, greaterThan(2500));
    });

    test('KWSP 2026 RIA benchmark check and i-Saraan 20% match cap', () {
      final ria = PayCalculator.calculateKwspRia(
        currentAge: 30,
        currentEpfBalance: 35000,
        monthlyTotalEpf: 1200,
        voluntaryAnnual: 2500,
        dividendRatePct: 5.5,
      );
      expect(ria.ageBenchmark2026, 26300.0);
      expect(ria.isOnTrack2026, true);
      expect(ria.iSaraanMatchAnnual, 500.0); // 20% of 2500 = RM500 cap
      expect(ria.projectedAt60, greaterThan(650000.0));

      final capped = PayCalculator.calculateKwspRia(
        currentAge: 30,
        currentEpfBalance: 10000,
        monthlyTotalEpf: 500,
        voluntaryAnnual: 10000,
      );
      expect(capped.iSaraanMatchAnnual, 500.0);
      expect(capped.isOnTrack2026, false);
    });

    test('Refinance enhanced includes lock-in penalty and 10-yr BNM cash-out cap', () {
      final refi = PayCalculator.calculateRefinanceEnhanced(
        principal: 450000,
        currentMonthly: 2046.83,
        tenureYears: 35,
        newRatePct: 3.9,
        closingCosts: 6000,
        lockInPenaltyPct: 2.0,
        cashOutAmount: 50000,
      );
      expect(refi.lockInPenaltyAmount, 9000.0);
      expect(refi.totalUpfrontCosts, 15000.0);
      expect(refi.monthlySavings, greaterThan(0));
      expect(refi.cashOutMonthly10Yr, greaterThan(450.0));
      expect(refi.combinedNewMonthly, closeTo(refi.baseNewMonthly + refi.cashOutMonthly10Yr, 0.01));
    });

    test('MRTA bundle vs unbundled MLTA compares total lifetime outflow', () {
      final cmp = PayCalculator.calculateMrtaVsMlta(
        principal: 450000,
        tenureYears: 35,
        bundledRatePct: 4.2,
        mrtaFinanced: 15000,
        unbundledRatePct: 4.3,
        annualMltaPremium: 1800,
      );
      expect(cmp.bundledTotalCost, greaterThan(465000.0));
      expect(cmp.unbundledTotalCost, greaterThan(450000.0));
      expect(cmp.unbundledAdvantage, closeTo(cmp.bundledTotalCost - cmp.unbundledTotalCost, 0.01));
    });

    test('PTPTN 1% early settlement favors invest w/ 0% disc and early payoff w/ big disc', () {
      final noDisc = PayCalculator.calculatePtptnDecision(
        balance: 25000,
        remainingYears: 10,
        discountPct: 0,
        investReturnPct: 5.5,
      );
      expect(noDisc.payOffAdvantage, lessThan(0)); // Keep 1% loan & invest wins!

      final bigDisc = PayCalculator.calculatePtptnDecision(
        balance: 25000,
        remainingYears: 10,
        discountPct: 20,
        investReturnPct: 4.0,
      );
      expect(bigDisc.discountSaved, 5000.0);
      expect(bigDisc.payOffAdvantage, greaterThan(0)); // 20% discount beats 4%
    });

    test('Freelancer Form B & CP500 divides annual tax into 6 bi-monthly instalments', () {
      final cp = PayCalculator.calculateFreelancerCp500(
        annualRevenue: 96000,
        businessExpenses: 18000,
        voluntaryEpf: 2500,
      );
      expect(cp.netBusinessIncome, 78000.0);
      expect(cp.biMonthlyCp500, closeTo(cp.annualTax / 6.0, 0.01));
      expect(cp.monthlyReserve, closeTo(cp.annualTax / 12.0, 0.01));
    });

    test('Unit Trust fee drag quantifies compounding lost to sales charge + MER', () {
      final ut = PayCalculator.calculateUnitTrustDrag(
        initialLumpSum: 20000,
        monthlyContribution: 500,
        years: 15,
        grossAnnualReturnPct: 7.0,
        salesChargePct: 5.0,
        annualMerPct: 1.5,
      );
      expect(ut.lowFeeEndValue, greaterThan(ut.highFeeEndValue));
      expect(ut.feeDragTotal, closeTo(ut.lowFeeEndValue - ut.highFeeEndValue, 0.01));
      expect(ut.feeDragTotal, greaterThan(20000.0));
    });

    test('Blended FD rate accurately weights promo tier cap vs excess base rate', () {
      final fd = PayCalculator.calculateBlendedFd(
        totalDeposit: 100000,
        promoCap: 50000,
        promoRatePct: 4.5,
        baseRatePct: 2.0,
      );
      expect(fd.blendedRatePct, 3.25);
      expect(fd.annualInterest, 3250.0);
      expect(fd.monthlyInterest, closeTo(270.83, 0.01));
    });
  });

  group('Competitive pain-point upgrades v6 (all 8 items)', () {
    test('Retrenchment & EIS JSA follows 10/15/20 days and RM6k cap', () {
      final ret = PayCalculator.calculateRetrenchmentAndEis(
        monthlySalary: 8000,
        yearsOfService: 3,
        unusedLeaveDays: 8,
        noticeMonths: 1,
      );
      expect(ret.daysPerYear, 15);
      expect(ret.isStatutoryCovered, false);
      expect(ret.eisMonthlyPayouts.first, 4800.0); // 80% of RM6,000 cap
      expect(ret.eisTotal6Months, 16200.0); // 2.70 * 6,000
      expect(ret.totalPackage, greaterThan(ret.severancePay));

      final junior = PayCalculator.calculateRetrenchmentAndEis(
        monthlySalary: 3000,
        yearsOfService: 1,
      );
      expect(junior.daysPerYear, 10);
      expect(junior.isStatutoryCovered, true);
    });

    test('Joint vs Separate tax favors Separate when both earn well + PRS/SSPN savings', () {
      final res = PayCalculator.calculateJointVsSeparateTax(
        yourAnnualGross: 90000,
        yourAnnualEpf: 4000,
        spouseAnnualGross: 60000,
        spouseAnnualEpf: 4000,
        prsContribution: 3000,
        sspnContribution: 8000,
      );
      expect(res.separateSavings, greaterThan(0));
      expect(res.prsTaxSaved, greaterThan(0));
      expect(res.sspnTaxSaved, greaterThan(res.prsTaxSaved));
    });

    test('Retirement drawdown runway computes 4% safe withdrawal and depletion age', () {
      final rw = PayCalculator.calculateRetirementRunway(
        startingBalance: 650000,
        initialMonthlySpend: 3500,
        inflationPct: 3.0,
        postRetireReturnPct: 5.0,
      );
      expect(rw.safeMonthly4Pct, closeTo(2166.67, 0.01));
      expect(rw.yearsLasted, greaterThan(15));
      expect(rw.depletedAge, greaterThan(75));
    });

    test('Debt Snowball vs Avalanche saves interest by targeting highest APR first', () {
      final cmp = PayCalculator.calculateDebtSnowballVsAvalanche(
        debts: const [
          DebtItemInput(name: 'SmallLow', balance: 3000, aprPct: 2.0, minPayment: 100),
          DebtItemInput(name: 'BigHigh', balance: 10000, aprPct: 18.0, minPayment: 400),
        ],
        extraMonthlyBudget: 500,
      );
      expect(cmp.firstSnowballTarget, 'SmallLow');
      expect(cmp.firstAvalancheTarget, 'BigHigh');
      expect(cmp.avalancheTotalInterest, lessThan(cmp.snowballTotalInterest));
      expect(cmp.interestSavedByAvalanche, greaterThan(0));
    });

    test('Emergency fund runway computes months covered and EIS buffer', () {
      final ef = PayCalculator.calculateEmergencyFund(
        liquidCash: 15000,
        monthlyEssentialExpenses: 3000,
        eisTotal6Mo: 9000,
      );
      expect(ef.runwayMonths, 5.0);
      expect(ef.runwayWithEisMonths, 8.0);
      expect(ef.gap6Months, 3000.0);
      expect(ef.gap12Months, 21000.0);
    });

    test('Section 4(d) rental tax deducts interest only and floors losses at RM0', () {
      final taxed = PayCalculator.calculateRentalTaxSection4d(
        effectiveAnnualRent: 36000,
        yr1InterestOnly: 18000,
        annualNonInterestCosts: 6000,
        marginalTaxRatePct: 19,
      );
      expect(taxed.taxableNetRental, 12000.0);
      expect(taxed.estimatedRentalTax, 2280.0);

      final loss = PayCalculator.calculateRentalTaxSection4d(
        effectiveAnnualRent: 20000,
        yr1InterestOnly: 18000,
        annualNonInterestCosts: 6000,
        marginalTaxRatePct: 19,
      );
      expect(loss.taxableNetRental, 0.0);
      expect(loss.estimatedRentalTax, 0.0);
    });

    test('Total Compensation accounts for bonus, employer EPF, commute and hours', () {
      final offerA = PayCalculator.calculateTotalComp(
        monthlyBasic: 6000,
        fixedMonths: 13,
        variableBonusMonths: 1,
        employerEpfPct: 12,
        monthlyCommuteCost: 0,
        weeklyHours: 40,
      );
      final offerB = PayCalculator.calculateTotalComp(
        monthlyBasic: 7000,
        fixedMonths: 12,
        variableBonusMonths: 0,
        employerEpfPct: 12,
        monthlyCommuteCost: 600,
        weeklyHours: 50,
      );
      expect(offerA.adjustedAnnualTotal, greaterThan(offerB.adjustedAnnualTotal));
      expect(offerA.effectiveHourlyRate, greaterThan(offerB.effectiveHourlyRate));
    });
  });

  group('Polish & trust release v7 (all 6 items)', () {
    test('Severance applies RM10,000 exemption per completed FULL year only', () {
      final ret = PayCalculator.calculateRetrenchmentAndEis(
        monthlySalary: 20000,
        yearsOfService: 4.9, // 4 completed full years -> RM40,000 cap
        unusedLeaveDays: 5,
        noticeMonths: 1,
      );
      expect(ret.severancePay, greaterThan(40000.0));
      expect(ret.exemptSeveranceAmount, 40000.0);
      expect(ret.taxableSeveranceExcess, closeTo(ret.severancePay - 40000.0, 0.01));
    });

    test('SG <-> MY commute computes IRAS resident progressive vs 15% non-resident', () {
      final res = PayCalculator.calculateSgCommute(
        monthlySgdSalary: 5000, // SGD 60,000/yr
        sgdToMyrRate: 3.30,
        isTaxResident: true,
      );
      // First 20k 0% + 10k*2% (200) + 10k*3.5% (350) + 20k*7% (1400) = 1950
      expect(res.annualIrasTaxSgd, 1950.0);
      expect(res.monthlyNetSgd, closeTo(5000 - 162.5, 0.01));
      expect(res.monthlyNetMyr, closeTo(res.monthlyNetSgd * 3.30, 0.01));

      final nonRes = PayCalculator.calculateSgCommute(
        monthlySgdSalary: 5000,
        sgdToMyrRate: 3.30,
        isTaxResident: false,
      );
      expect(nonRes.annualIrasTaxSgd, 9000.0); // 15% of 60k
    });

    test('AppProvider backup JSON round-trips, rejects invalid JSON, and resets cleanly', () async {
      final p1 = AppProvider();
      p1.updateSalary(const SalaryInput(monthlyGross: 8888, isTaxResident: false));
      await p1.addScenario(p1.buildSalaryScenario('Test Offer'));
      final backup = p1.exportBackupJson();
      final textSummary = p1.buildTextSummary();
      expect(textSummary, contains('8888.00'));
      expect(textSummary, contains('PaySnap MY'));

      final p2 = AppProvider();
      expect(await p2.importBackupJson('not json'), false);
      expect(await p2.importBackupJson(backup), true);
      expect(p2.salaryInput.monthlyGross, 8888.0);
      expect(p2.salaryInput.isTaxResident, false);
      expect(p2.scenarios.length, 1);

      p2.resetAllInputs();
      expect(p2.salaryInput.monthlyGross, 5000.0);
      expect(p2.salaryInput.isTaxResident, true);
      expect(p2.scenarios.length, 1); // Saved comparisons preserved on reset
    });
  });

  group('2025/26 policy & gap upgrades v8 (all 6 items)', () {
    test('Section 18A unpaid leave uses calendar days vs wrong /26 divisor', () {
      final res = PayCalculator.calculateSection18aProration(
        monthlySalary: 3000,
        calendarDaysInMonth: 31,
        unpaidLeaveDays: 2,
      );
      expect(res.legalDeduction, closeTo(193.55, 0.01));
      expect(res.legalNetPay, closeTo(2806.45, 0.01));
      expect(res.wrong26Deduction, closeTo(230.77, 0.01));
      expect(res.extraOverchargedBy26, closeTo(37.22, 0.01));
    });

    test('Tenancy Stamp Duty 2025/26 uses Item 49(a) with no RM2,400 exemption', () {
      final y1 = PayCalculator.calculateTenancyStampDuty(
        monthlyRent: 2000, // RM24,000/yr = 96 blocks of RM250
        tenureYears: 1,
        duplicateCopies: 1,
      );
      expect(y1.ratePer250, 1);
      expect(y1.originalDuty, 96.0);
      expect(y1.duplicateDuty, 10.0);
      expect(y1.totalDuty, 106.0);

      final y3 = PayCalculator.calculateTenancyStampDuty(
        monthlyRent: 2000,
        tenureYears: 3,
        duplicateCopies: 1,
      );
      expect(y3.ratePer250, 3);
      expect(y3.originalDuty, 288.0);

      final minDuty = PayCalculator.calculateTenancyStampDuty(
        monthlyRent: 100, // RM1,200/yr = 5 blocks * 1 = 5 -> min RM10
        tenureYears: 1,
        duplicateCopies: 0,
      );
      expect(minDuty.originalDuty, 10.0);
    });

    test('JPJ 2026 EV road tax matches official kW block checkpoints', () {
      expect(PayCalculator.calculateEvRoadTax2026(motorKw: 50).annualRoadTax, 20.0);
      expect(PayCalculator.calculateEvRoadTax2026(motorKw: 100).annualRoadTax, 70.0);
      expect(PayCalculator.calculateEvRoadTax2026(motorKw: 150).annualRoadTax, 160.0); // BYD Atto 3
      expect(PayCalculator.calculateEvRoadTax2026(motorKw: 160).annualRoadTax, 180.0); // Proton e.MAS 7
      expect(PayCalculator.calculateEvRoadTax2026(motorKw: 220).annualRoadTax, 305.0);
      expect(PayCalculator.calculateEvRoadTax2026(motorKw: 230).annualRoadTax, 335.0);
      expect(PayCalculator.calculateEvRoadTax2026(motorKw: 1050).groupCode, 'K');
    });

    test('NCD claim vs pay-cash decision computes 3-year reset loss accurately', () {
      final smallRepair = PayCalculator.calculateNcdClaimDecision(
        baseAnnualPremium: 2400,
        currentNcdPct: 55,
        repairBill: 1200,
      );
      // Keep 55% for 3 yrs = 1080*3 = 3240; Reset 0/25/30 = 2400+1800+1680 = 5880; loss = 2640
      expect(smallRepair.currentAnnualPremium, 1080.0);
      expect(smallRepair.extraCost3Years, 2640.0);
      expect(smallRepair.payCashRecommended, true);

      final bigRepair = PayCalculator.calculateNcdClaimDecision(
        baseAnnualPremium: 2400,
        currentNcdPct: 55,
        repairBill: 5000,
      );
      expect(bigRepair.payCashRecommended, false);
    });

    test('Islamic Selling Price calculates ceiling rate total and Ibra rebate', () {
      final isl = PayCalculator.calculateIslamicSellingPrice(
        principal: 450000,
        applicableRatePct: 4.2,
        ceilingRatePct: 10.5,
        tenureYears: 35,
      );
      expect(isl.sellingPrice, greaterThan(1500000.0));
      expect(isl.maxProjectedIbraRebate, greaterThan(600000.0));
    });
  });

  group('v9 upgrades (all 6 items)', () {
    test('ASBF vs Manual DCA calculates compounded dividends, surrender value and DCA comparison', () {
      final res = PayCalculator.calculateAsbfVsDca(
        loanAmount: 100000,
        financingRatePct: 4.70,
        tenureYears: 30,
        dividendRatePct: 5.25,
        holdYears: 5,
      );
      expect(res.monthlyInstalment, closeTo(518.64, 0.5));
      expect(res.totalPaid, closeTo(res.monthlyInstalment * 60, 0.5));
      expect(res.totalDividends, closeTo(100000 * (1.0525 * 1.0525 * 1.0525 * 1.0525 * 1.0525 - 1), 1.0));
      expect(res.surrenderValue, greaterThan(7000.0));
      expect(res.asbfNetProfit, closeTo(res.totalDividends + res.surrenderValue - res.totalPaid, 0.1));
      expect(res.dcaNetProfit, greaterThan(0));
      expect(res.asbfAdvantage, closeTo(res.asbfNetProfit - res.dcaNetProfit, 0.1));
    });

    test('EPF Akaun Sejahtera housing withdrawal applies min(diff+10%, balance) cap', () {
      final cappedByFormula = PayCalculator.calculateEpfHousingWithdrawal(
        purchasePrice: 500000,
        loanPrincipal: 450000, // diff = 50k, +10% (50k) = 100k cap
        akaunSejahteraBalance: 150000,
        totalCashNeeded: 73000,
      );
      expect(cappedByFormula.formulaCap, 100000.0);
      expect(cappedByFormula.maxEligible, 100000.0);
      expect(cappedByFormula.remainingCashAfterEpf, 0.0);

      final cappedByBal = PayCalculator.calculateEpfHousingWithdrawal(
        purchasePrice: 500000,
        loanPrincipal: 450000,
        akaunSejahteraBalance: 40000,
        totalCashNeeded: 73000,
      );
      expect(cappedByBal.maxEligible, 40000.0);
      expect(cappedByBal.remainingCashAfterEpf, 33000.0);
    });

    test('BUDI95 petrol vs EV charging computes monthly cost, quota flag, and break-even', () {
      final normal = PayCalculator.calculateBudi95VsEv(
        monthlyKm: 1500,
        iceKmPerL: 13.0,
        petrolPricePerL: 1.99,
        evKwhPer100km: 15.0,
        chargeRatePerKwh: 0.50,
        evPricePremium: 20000,
      );
      expect(normal.monthlyLitres, closeTo(115.38, 0.05));
      expect(normal.exceedsBudi95Quota, false);
      expect(normal.monthlyIceCost, closeTo(229.62, 0.1));
      expect(normal.monthlyEvCost, closeTo(112.50, 0.1));
      expect(normal.monthlySavings, closeTo(117.12, 0.1));
      expect(normal.breakEvenYears, closeTo(20000 / (117.12 * 12), 0.1));

      final highMileage = PayCalculator.calculateBudi95VsEv(
        monthlyKm: 4000,
        iceKmPerL: 12.0,
        petrolPricePerL: 1.99,
        evKwhPer100km: 16.0,
        chargeRatePerKwh: 0.50,
      );
      expect(highMileage.exceedsBudi95Quota, true);
    });

    test('Employment Act 1955 Section 60E leave tiers match <2, 2-<5, >=5 years', () {
      final t1 = PayCalculator.getStatutoryLeaveTier(1.5);
      expect(t1.annualDays, 8);
      expect(t1.sickDays, 14);
      expect(t1.hospitalisationDays, 60);

      final t2 = PayCalculator.getStatutoryLeaveTier(3.0);
      expect(t2.annualDays, 12);
      expect(t2.sickDays, 18);
      expect(t2.hospitalisationDays, 60);

      final t3 = PayCalculator.getStatutoryLeaveTier(5.0);
      expect(t3.annualDays, 16);
      expect(t3.sickDays, 22);
      expect(t3.hospitalisationDays, 60);
    });
  });

  group('v10 upgrades (all 7 items)', () {
    test('Budget 2026 non-citizen buyer applies flat 8% MOT and blocks FTB exemption', () {
      final local = PayCalculator.calculateHomeUpfrontCost(
        price: 500000,
        downPayment: 50000,
        principal: 450000,
        isFirstTimeHomeBuyer: true,
        isNonCitizenBuyer: false,
      );
      expect(local.firstTimeExemptApplied, true);
      expect(local.motStampDuty, 0.0);

      final foreign = PayCalculator.calculateHomeUpfrontCost(
        price: 500000,
        downPayment: 50000,
        principal: 450000,
        isFirstTimeHomeBuyer: true,
        isNonCitizenBuyer: true,
      );
      expect(foreign.firstTimeExemptApplied, false);
      expect(foreign.nonCitizenRateApplied, true);
      expect(foreign.motStampDuty, 40000.0); // 8% flat
      expect(foreign.localEquivalentMot, 9000.0); // 1k + 8k
    });

    test('YA 2026 relief tax savings clarifies relief != 1:1 cash refund', () {
      final r = PayCalculator.calculateReliefTaxSavings(
        baseChargeableIncome: 60000, // 11% bracket
        extraRelief: 5000,
      );
      expect(r.actualTaxSaved, 550.0);
      expect(r.effectiveSavingPct, 11.0);
    });

    test('Household bill split compares 50/50 vs proportional by net income', () {
      final sp = PayCalculator.calculateHouseholdSplit(
        yourNet: 6000,
        partnerNet: 4000,
        sharedBills: 3000,
      );
      expect(sp.equalEach, 1500.0);
      expect(sp.yourPropPct, 60.0);
      expect(sp.yourPropShare, 1800.0);
      expect(sp.partnerPropShare, 1200.0);
      expect(sp.yourPropLeft, 4200.0);
      expect(sp.partnerPropLeft, 2800.0);
    });

    test('Payday buckets split net pay accurately', () {
      final b = PayCalculator.calculatePaydayBuckets(
        netMonthly: 5000,
        needsPct: 50,
        wantsPct: 30,
      );
      expect(b.needsAmt, 2500.0);
      expect(b.wantsAmt, 1500.0);
      expect(b.savingsAmt, 1000.0);
    });

    test('Medical card repricing compounds annual inflation and co-pay savings', () {
      final m = PayCalculator.calculateMedicalRepricing(
        currentMonthlyPremium: 250,
        annualInflationPct: 12,
        years: 10,
        coPayDiscountPct: 20,
        deductibleAmount: 5000,
      );
      expect(m.year5Monthly, closeTo(250 * 1.12 * 1.12 * 1.12 * 1.12 * 1.12, 0.2));
      expect(m.year10Monthly, greaterThan(m.year5Monthly));
      expect(m.premiumSavedTotal, closeTo(m.totalPaidFull * 0.20, 0.2));
      expect(m.recommendedDeductibleFund, 5000.0);
    });

    test('EPF Acc 2 vs Mortgage prepayment compares interest saved vs compounding lost', () {
      final res = PayCalculator.calculateEpfVsMortgage(
        lumpSum: 50000,
        loanPrincipal: 450000,
        mortgageRatePct: 4.2,
        remainingYears: 20,
        epfDividendPct: 5.5,
      );
      expect(res.mortgageInterestSaved, greaterThan(0));
      expect(res.epfOpportunityCost, greaterThan(0));
      expect(res.keepEpfAdvantage, closeTo(res.epfOpportunityCost - res.mortgageInterestSaved, 0.1));
    });

    test('Resignation notice buyout offsets unused AL encashment accurately', () {
      final netOwe = PayCalculator.calculateResignationBuyout(
        monthlySalary: 3000,
        shortfallDays: 15,
        unusedLeaveDays: 5,
        calendarDaysInMonth: 30,
      );
      // Buyout = 3000/30*15 = 1500; Leave = 3000/26*5 = 576.92
      expect(netOwe.buyoutOwed, 1500.0);
      expect(netOwe.leaveEncashment, closeTo(576.92, 0.01));
      expect(netOwe.netSettlement, closeTo(-923.08, 0.01));
    });
  });

  group('v11 upgrades (all 6 items)', () {
    test('HDA LAD computes 10% p.a. daily rate and RM50k Tribunal cap flag', () {
      final under = PayCalculator.calculateHdaLad(spaPrice: 500000, lateDays: 180);
      expect(under.dailyRate, closeTo(136.99, 0.01));
      expect(under.ladAmount, closeTo(24657.53, 0.1));
      expect(under.withinTribunalCap, true);

      final over = PayCalculator.calculateHdaLad(spaPrice: 800000, lateDays: 300);
      expect(over.ladAmount, greaterThan(50000.0));
      expect(over.withinTribunalCap, false);
    });

    test('PIAM Betterment schedule matches 0% (<5y), 15%-40% (5-10+y) & 15% windscreen', () {
      expect(PayCalculator.calculateBettermentAndWindscreen(carAgeYears: 4, newPartsCost: 3000).bettermentPct, 0.0);
      expect(PayCalculator.calculateBettermentAndWindscreen(carAgeYears: 5, newPartsCost: 3000).outOfPocketParts, 450.0);
      final age8 = PayCalculator.calculateBettermentAndWindscreen(
        carAgeYears: 8,
        newPartsCost: 3000,
        windscreenSumInsured: 1500,
      );
      expect(age8.bettermentPct, 30.0);
      expect(age8.outOfPocketParts, 900.0);
      expect(age8.insurerPartsShare, 2100.0);
      expect(age8.windscreenAddonPremium, 225.0);
      expect(PayCalculator.calculateBettermentAndWindscreen(carAgeYears: 12, newPartsCost: 1000).bettermentPct, 40.0);
    });

    test('Bursa Malaysia trade cost applies min brokerage, 0.03% clearing, RM1/1k stamp & 0% SST', () {
      final small = PayCalculator.calculateBursaTradeCost(
        tradeValue: 2000,
        brokerageRatePct: 0.08,
        minBrokerageMyr: 8,
        platformFeeMyr: 3,
      );
      // Brokerage min 8 + platform 3 + clearing 0.60 + stamp 2 = 13.60 one-way; round-trip 27.20
      expect(small.brokerageFee, 8.0);
      expect(small.clearingFee, 0.6);
      expect(small.stampDuty, 2.0);
      expect(small.totalOneWayFee, 13.6);
      expect(small.roundTripFee, 27.2);
      expect(small.breakEvenMovePct, closeTo(1.36, 0.01));
    });

    test('Credit card cashback cap trap computes wasted amount and RM25 SST per card', () {
      final cb = PayCalculator.calculateCashbackCapTrap(
        monthlySpend: 1000,
        advertisedRatePct: 8.0,
        monthlyCapMyr: 30.0,
        activatedCardCount: 2,
      );
      expect(cb.rawCashback, 80.0);
      expect(cb.actualCashback, 30.0);
      expect(cb.wastedByCap, 50.0);
      expect(cb.effectiveRatePct, 3.0);
      expect(cb.annualSstCost, 50.0);
    });

    test('Zakat Pendapatan estimates 2.5% above Nisab and RM0 below Nisab', () {
      final above = PayCalculator.calculateZakatPendapatan(
        annualGross: 60000,
        stateNisabMyr: 29000,
      );
      expect(above.meetsNisab, true);
      expect(above.annualZakat, 1500.0);
      expect(above.monthlyPzb, 125.0);

      final below = PayCalculator.calculateZakatPendapatan(
        annualGross: 24000,
        stateNisabMyr: 29000,
      );
      expect(below.meetsNisab, false);
      expect(below.annualZakat, 0.0);
    });

    test('OT goal solver computes 1.5x/2.0x hours and flags <RM1,700 minimum wage', () {
      final mw = PayCalculator.calculateOtHoursForGoal(
        monthlyBasic: 1500,
        targetExtraMonthly: 500,
      );
      expect(mw.belowMinimumWage1700, true);
      expect(mw.hoursNeeded15x, greaterThan(mw.hoursNeeded20x));

      final ok = PayCalculator.calculateOtHoursForGoal(
        monthlyBasic: 1700,
        targetExtraMonthly: 500,
      );
      expect(ok.belowMinimumWage1700, false);
    });
  });

  group('v12 upgrades (Tool Search, ICE road tax, ETF WHT & Rule of 72)', () {
    test('JPJ ICE private saloon road tax matches Peninsular & East MY checkpoints', () {
      expect(PayCalculator.calculateIceRoadTax(engineCc: 1000).annualRoadTax, 20.0);
      expect(PayCalculator.calculateIceRoadTax(engineCc: 1200).annualRoadTax, 55.0);
      expect(PayCalculator.calculateIceRoadTax(engineCc: 1400).annualRoadTax, 70.0);
      expect(PayCalculator.calculateIceRoadTax(engineCc: 1500).annualRoadTax, 90.0);
      expect(PayCalculator.calculateIceRoadTax(engineCc: 1798).annualRoadTax, 279.2);
      expect(PayCalculator.calculateIceRoadTax(engineCc: 1996).annualRoadTax, 378.0);
      expect(PayCalculator.calculateIceRoadTax(engineCc: 2499).annualRoadTax, 879.0);
      expect(PayCalculator.calculateIceRoadTax(engineCc: 2998).annualRoadTax, 2125.0);

      expect(PayCalculator.calculateIceRoadTax(engineCc: 1500, isEastMalaysia: true).annualRoadTax, 72.0);
      expect(PayCalculator.calculateIceRoadTax(engineCc: 1500, isEastMalaysia: true).isEastMalaysiaApprox, false);
      expect(PayCalculator.calculateIceRoadTax(engineCc: 2000, isEastMalaysia: true).isEastMalaysiaApprox, true);
    });

    test('US vs Irish ETF WHT computes 30% vs 15% drag, Rule of 72 & USD60k estate flag', () {
      final res = PayCalculator.calculateEtfWhtComparison(
        portfolioMyr: 300000, // > USD 60k at 4.40
        dividendYieldPct: 1.5,
        totalAnnualReturnPct: 8.0,
        years: 20,
        myrPerUsd: 4.40,
      );
      expect(res.endValueIrish15, greaterThan(res.endValueUs30));
      expect(res.taxDragSavedByIrish, closeTo(res.endValueIrish15 - res.endValueUs30, 0.1));
      expect(res.ruleOf72DoublingYears, 9.0);
      expect(res.exceedsUsEstateTax60k, true);

      final small = PayCalculator.calculateEtfWhtComparison(
        portfolioMyr: 100000,
        dividendYieldPct: 1.5,
        totalAnnualReturnPct: 8.0,
        years: 10,
      );
      expect(small.exceedsUsEstateTax60k, false);
    });
  });

  group('v13 final polish (M-REIT YA 2026, CTOS utilization, Car TCO 5yr)', () {
    test('M-REIT YA 2026 compares expired 10% WHT vs marginal/non-resident tax', () {
      final high = PayCalculator.calculateMreitTax2026(
        portfolioMyr: 100000,
        grossYieldPct: 6.0,
        effectiveTaxRatePct: 25.0,
      );
      expect(high.grossAnnualDist, 6000.0);
      expect(high.oldNet10Pct, 5400.0);
      expect(high.newNetMarginal, 4500.0);
      expect(high.annualDiff, -900.0);

      final low = PayCalculator.calculateMreitTax2026(
        portfolioMyr: 100000,
        grossYieldPct: 6.0,
        effectiveTaxRatePct: 3.0,
      );
      expect(low.newNetMarginal, 5820.0);
      expect(low.annualDiff, 420.0);
    });

    test('Credit card utilization flags <=30% good, 31-70% warn, >70% high', () {
      final good = PayCalculator.calculateCreditUtilization(
        monthEndBalance: 2000,
        totalCreditLimit: 10000,
      );
      expect(good.utilizationPct, 20.0);
      expect(good.tier, 'good');
      expect(good.payDownTo30Pct, 0.0);

      final high = PayCalculator.calculateCreditUtilization(
        monthEndBalance: 8000,
        totalCreditLimit: 10000,
      );
      expect(high.utilizationPct, 80.0);
      expect(high.tier, 'high');
      expect(high.payDownTo30Pct, 5000.0);
    });

    test('Car 5-yr TCO combines depreciation, interest and running costs', () {
      final tco = PayCalculator.calculateCarTco5Yr(
        carPrice: 90000,
        totalLoanInterest: 21141,
        loanTenureYears: 9,
        monthlyRunningCost: 450,
        resalePctAt5Yr: 55,
      );
      expect(tco.depreciation5Yr, 40500.0);
      expect(tco.running5Yr, 27000.0);
      expect(tco.trueMonthlyTco, greaterThan(1200.0));
    });
  });
}
