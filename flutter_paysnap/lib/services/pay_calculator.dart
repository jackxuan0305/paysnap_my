import 'dart:math';
import 'package:paysnap_my/data/statutory_tables.dart';
import 'package:paysnap_my/models/calc_models.dart';

/// Pure offline Malaysia Salary, EPF, SOCSO/EIS, PCB, DSR & Loan calculator.
/// Tax brackets reused directly from TaxSnap MY (lhdn_einvoice/local_tax_engine.dart).
class PayCalculator {
  static const double personalReliefMyr = 9000.0;
  static const double personalRelief2027Myr = 12000.0;
  static const double lindung24JamRate = 0.0075;
  static const double lindung24JamReliefCapMyr = 150.0;
  static const double spouseReliefMyr = 4000.0;
  static const double childReliefEachMyr = 2000.0;
  static const double epfTaxReliefCapMyr = 4000.0;
  static const double lowIncomeRebateThreshold = 35000.0;
  static const double individualRebateMyr = 400.0;
  static const double inflationBenchmarkPct = 3.0;

  static double personalReliefForYear(int taxYear) =>
      taxYear >= 2027 ? personalRelief2027Myr : personalReliefMyr;

  /// Malaysia resident progressive tax brackets (YA 2025/2026 default; YA 2027 Budget 2027).
  static ({double taxPayable, double marginalRatePct}) computeMalaysiaTax(
    double chargeableIncome, {
    double zakatRebateMyr = 0.0,
    bool isJointAssessment = false,
    int taxYear = 2026,
  }) {
    if (chargeableIncome <= 0) {
      return (taxPayable: 0.0, marginalRatePct: 0.0);
    }
    const brackets2026 = [
      (cap: 5000.0, rate: 0.00),
      (cap: 20000.0, rate: 0.01),
      (cap: 35000.0, rate: 0.03),
      (cap: 50000.0, rate: 0.06),
      (cap: 70000.0, rate: 0.11),
      (cap: 100000.0, rate: 0.19),
      (cap: 400000.0, rate: 0.25),
      (cap: 600000.0, rate: 0.26),
      (cap: 2000000.0, rate: 0.28),
      (cap: double.infinity, rate: 0.30),
    ];
    // Budget 2027 (YA 2027): 70k-100k 18%, 100k-150k 24%, >1M 30%.
    const brackets2027 = [
      (cap: 5000.0, rate: 0.00),
      (cap: 20000.0, rate: 0.01),
      (cap: 35000.0, rate: 0.03),
      (cap: 50000.0, rate: 0.06),
      (cap: 70000.0, rate: 0.11),
      (cap: 100000.0, rate: 0.18),
      (cap: 150000.0, rate: 0.24),
      (cap: 400000.0, rate: 0.25),
      (cap: 600000.0, rate: 0.26),
      (cap: 1000000.0, rate: 0.28),
      (cap: double.infinity, rate: 0.30),
    ];
    final brackets = taxYear >= 2027 ? brackets2027 : brackets2026;

    double prev = 0.0;
    double tax = 0.0;
    double marginal = 0.0;
    for (final b in brackets) {
      if (chargeableIncome > prev) {
        final slice = min(chargeableIncome, b.cap) - prev;
        tax += slice * b.rate;
        marginal = b.rate * 100.0;
        prev = b.cap;
      } else {
        break;
      }
    }

    if (chargeableIncome <= lowIncomeRebateThreshold) {
      tax = max(0.0, tax - (isJointAssessment ? 800.0 : individualRebateMyr));
    }
    if (zakatRebateMyr > 0) {
      tax = max(0.0, tax - zakatRebateMyr);
    }
    return (taxPayable: _round2(tax), marginalRatePct: marginal);
  }

  /// Calculates KWSP (EPF), PERKESO (SOCSO + EIS), estimated PCB (MTD),
  /// Net Take-Home Pay (plus EPF/PCB-exempt allowances), Employer bonus,
  /// and optional Raise Reality Check vs previous gross salary.
  static SalaryResult calculateSalary(
    SalaryInput input, {
    bool computeRaiseCheck = true,
  }) {
    final gross = input.totalMonthlyGross.isFinite
        ? max(0.0, input.totalMonthlyGross)
        : 0.0;
    final exempt =
        input.safeExemptAllowance.isFinite ? input.safeExemptAllowance : 0.0;
    if (gross <= 0 && exempt <= 0) {
      return SalaryResult(
        grossMonthly: 0,
        exemptAllowance: 0,
        epfEmployee: 0,
        epfEmployeeRatePct: 0,
        socsoEmployee: 0,
        eisEmployee: 0,
        pcbMonthly: 0,
        totalDeductions: 0,
        netMonthly: 0,
        epfEmployer: 0,
        epfEmployerRatePct: 0,
        socsoEmployer: 0,
        eisEmployer: 0,
        totalEmployerBonus: 0,
        annualGross: 0,
        annualChargeableIncome: 0,
        annualTaxEstimated: 0,
        marginalTaxRatePct: 0,
        taxYear: input.taxYear >= 2027 ? 2027 : 2026,
      );
    }

    final eeEpfRate = gross > 0 ? input.employeeEpfRatePct : 0.0;
    final epfEmployee =
        gross > 0 ? (gross * (eeEpfRate / 100.0)).ceilToDouble() : 0.0;

    final isForeign2 = input.epfScheme == EpfScheme.foreign2;
    final erEpfRate = gross > 0
        ? (isForeign2
            ? 2.0
            : (input.isAge60OrAbove ? 4.0 : (gross <= 5000.0 ? 13.0 : 12.0)))
        : 0.0;
    final epfEmployer =
        gross > 0 ? (gross * (erEpfRate / 100.0)).ceilToDouble() : 0.0;

    final bracket = StatutoryTables.lookup(gross);
    final socsoEmployee =
        (gross <= 0 || input.isAge60OrAbove) ? 0.0 : bracket.socsoCat1Employee;
    final socsoEmployer = gross <= 0
        ? 0.0
        : (input.isAge60OrAbove
            ? bracket.socsoCat2Employer
            : bracket.socsoCat1Employer);
    final eisEmployee =
        (gross <= 0 || input.isAge60OrAbove) ? 0.0 : bracket.eisEmployee;
    final eisEmployer =
        (gross <= 0 || input.isAge60OrAbove) ? 0.0 : bracket.eisEmployer;

    final taxYear = input.taxYear >= 2027 ? 2027 : 2026;
    final selfRelief = personalReliefForYear(taxYear);
    final lindungActive = gross > 0 &&
        !input.isAge60OrAbove &&
        (input.includeLindung24Jam || (taxYear >= 2027 && isForeign2));
    final lindung24JamEmployee = lindungActive
        ? _round2(min(gross, StatutoryTables.perkesoWageCeiling) * lindung24JamRate)
        : 0.0;
    final lindung24JamRelief =
        (taxYear >= 2027 && !isForeign2 && input.includeLindung24Jam)
            ? min(_round2(lindung24JamEmployee * 12.0), lindung24JamReliefCapMyr)
            : 0.0;

    final annualGross = gross * 12.0;
    final annualEpfRelief = min(epfEmployee * 12.0, epfTaxReliefCapMyr);
    final spouseRelief =
        input.maritalStatus == MaritalTaxStatus.marriedNonWorkingSpouse
            ? spouseReliefMyr
            : 0.0;
    final childRelief = max(0, input.childrenCount) * childReliefEachMyr;
    final safeExtraRelief = input.annualExtraTaxRelief.isFinite
        ? max(0.0, input.annualExtraTaxRelief)
        : 0.0;
    final safeZakatMonthly =
        input.monthlyZakat.isFinite ? max(0.0, input.monthlyZakat) : 0.0;
    final annualZakat = _round2(safeZakatMonthly * 12.0);
    final annualChargeable = max(
      0.0,
      annualGross -
          annualEpfRelief -
          selfRelief -
          spouseRelief -
          childRelief -
          lindung24JamRelief -
          safeExtraRelief,
    );
    final residentTaxInfo = computeMalaysiaTax(
      annualChargeable,
      zakatRebateMyr: annualZakat,
      taxYear: taxYear,
    );
    final isResident = input.isTaxResident;
    final nonResidentTaxAnnual = _round2(annualGross * 0.30);
    final annualTaxUsed =
        isResident ? residentTaxInfo.taxPayable : nonResidentTaxAnnual;
    final marginalRateUsed =
        isResident ? residentTaxInfo.marginalRatePct : 30.0;
    final effectiveTaxRatePct =
        annualGross > 0 ? _round2((annualTaxUsed / annualGross) * 100.0) : 0.0;
    final residentRefundAnnual = isResident
        ? 0.0
        : _round2(max(0.0, nonResidentTaxAnnual - residentTaxInfo.taxPayable));
    final residentMonthlyDelta = _round2(residentRefundAnnual / 12.0);
    final pcbMonthly = _round2(annualTaxUsed / 12.0);

    final totalDeductions = _round2(epfEmployee +
        socsoEmployee +
        eisEmployee +
        lindung24JamEmployee +
        pcbMonthly);
    final netMonthly = _round2(max(0.0, gross - totalDeductions) + exempt);
    final totalEmployerBonus =
        _round2(epfEmployer + socsoEmployer + eisEmployer);

    // EPF account allocation: age 60+ goes 100% to Akaun Emas; <60 splits 75% / 15% / 10%.
    final totalEpf = _round2(epfEmployee + epfEmployer);
    final EpfAccountSplit epfSplit;
    if (input.isAge60OrAbove) {
      epfSplit = EpfAccountSplit(
        totalMonthlyEpf: totalEpf,
        persaraan75: totalEpf,
        sejahtera15: 0,
        fleksibel10: 0,
        isAkaunEmas: true,
      );
    } else {
      final acc1 = _round2(totalEpf * 0.75);
      final acc2 = _round2(totalEpf * 0.15);
      final acc3 = _round2(max(0.0, totalEpf - acc1 - acc2));
      epfSplit = EpfAccountSplit(
        totalMonthlyEpf: totalEpf,
        persaraan75: acc1,
        sejahtera15: acc2,
        fleksibel10: acc3,
      );
    }

    // Bonus / 13th Month preview (EPF applies; SOCSO/EIS exempt; PCB via Additional Remuneration)
    BonusMonthResult? bonusMonth;
    if (input.oneOffBonusAmount.isFinite &&
        input.oneOffBonusAmount > 0 &&
        gross > 0) {
      final bonus = input.oneOffBonusAmount;
      final combinedMonthWage = gross + bonus;
      final eeCombinedEpf =
          (combinedMonthWage * (eeEpfRate / 100.0)).ceilToDouble();
      final erBonusRate = isForeign2
          ? 2.0
          : (input.isAge60OrAbove
              ? 4.0
              : (combinedMonthWage <= 5000.0 ? 13.0 : 12.0));
      final erCombinedEpf =
          (combinedMonthWage * (erBonusRate / 100.0)).ceilToDouble();
      final bonusEpfEe = max(0.0, eeCombinedEpf - epfEmployee);
      final bonusEpfEr = max(0.0, erCombinedEpf - epfEmployer);

      final annualEpfWithBonus =
          min(epfEmployee * 12.0 + bonusEpfEe, epfTaxReliefCapMyr);
      final chargeableWithBonus = max(
        0.0,
        annualGross +
            bonus -
            annualEpfWithBonus -
            selfRelief -
            spouseRelief -
            childRelief -
            lindung24JamRelief -
            safeExtraRelief,
      );
      final taxWithBonus = computeMalaysiaTax(
        chargeableWithBonus,
        zakatRebateMyr: annualZakat,
        taxYear: taxYear,
      ).taxPayable;
      final bonusPcb = isResident
          ? _round2(max(0.0, taxWithBonus - residentTaxInfo.taxPayable))
          : _round2(bonus * 0.30);
      final bonusNet = _round2(max(0.0, bonus - bonusEpfEe - bonusPcb));
      bonusMonth = BonusMonthResult(
        bonusGross: _round2(bonus),
        bonusEpfEmployee: bonusEpfEe,
        bonusEpfEmployer: bonusEpfEr,
        bonusPcb: bonusPcb,
        bonusNet: bonusNet,
        totalMonthNet: _round2(netMonthly + bonusNet),
      );
    }

    RaiseComparison? raise;
    if (computeRaiseCheck &&
        input.previousGrossMonthly.isFinite &&
        input.previousGrossMonthly > 0 &&
        gross > 0) {
      final prevRes = calculateSalary(
        input.copyWith(
          monthlyGross: input.previousGrossMonthly,
          monthlyBonusOrAllowance: 0,
          monthlyExemptAllowance: 0,
          previousGrossMonthly: 0,
          oneOffBonusAmount: 0,
        ),
        computeRaiseCheck: false,
      );
      final grossDiff = _round2(gross - input.previousGrossMonthly);
      final pct = (grossDiff / input.previousGrossMonthly) * 100.0;
      final netDiff = _round2((netMonthly - exempt) - prevRes.netMonthly);
      raise = RaiseComparison(
        previousGross: _round2(input.previousGrossMonthly),
        grossDiffMonthly: grossDiff,
        grossPctChange: _round2(pct),
        netDiffMonthly: netDiff,
        netDiffAnnual: _round2(netDiff * 12.0),
        beatsInflation: pct >= inflationBenchmarkPct,
      );
    }

    return SalaryResult(
      grossMonthly: _round2(gross),
      exemptAllowance: _round2(exempt),
      epfEmployee: epfEmployee,
      epfEmployeeRatePct: eeEpfRate,
      socsoEmployee: socsoEmployee,
      eisEmployee: eisEmployee,
      lindung24JamEmployee: lindung24JamEmployee,
      pcbMonthly: pcbMonthly,
      totalDeductions: totalDeductions,
      netMonthly: netMonthly,
      epfEmployer: epfEmployer,
      epfEmployerRatePct: erEpfRate,
      socsoEmployer: socsoEmployer,
      eisEmployer: eisEmployer,
      totalEmployerBonus: totalEmployerBonus,
      annualGross: _round2(annualGross),
      annualChargeableIncome: _round2(annualChargeable),
      annualTaxEstimated: annualTaxUsed,
      marginalTaxRatePct: marginalRateUsed,
      effectiveTaxRatePct: effectiveTaxRatePct,
      isTaxResident: isResident,
      residentRefundAnnual: residentRefundAnnual,
      residentMonthlyDelta: residentMonthlyDelta,
      zakatMonthly: _round2(safeZakatMonthly),
      annualZakatRebate: annualZakat,
      annualExtraTaxRelief: _round2(safeExtraRelief),
      lindung24JamRelief: lindung24JamRelief,
      taxYear: taxYear,
      raiseComparison: raise,
      epfAccountSplit: epfSplit,
      bonusMonth: bonusMonth,
    );
  }

  /// Reverse Net -> Gross salary solver using binary search so EPF rounding,
  /// SOCSO/EIS RM6,000 wage-bracket steps, and progressive PCB are respected.
  static SalaryResult solveGrossFromNet({
    required double targetNetMonthly,
    required SalaryInput baseInput,
  }) {
    final exempt =
        baseInput.safeExemptAllowance.isFinite ? baseInput.safeExemptAllowance : 0.0;
    final safeTarget = targetNetMonthly.isFinite ? targetNetMonthly : 0.0;
    final statutoryTargetNet = max(0.0, safeTarget - exempt);
    if (statutoryTargetNet <= 0 || baseInput.employeeEpfRatePct >= 100.0) {
      return calculateSalary(
        baseInput.copyWith(monthlyGross: 0, monthlyBonusOrAllowance: 0),
        computeRaiseCheck: false,
      );
    }

    double low = statutoryTargetNet;
    double high = max(statutoryTargetNet * 1.6 + 500, 1000);
    int expandSteps = 0;
    while (calculateSalary(
              baseInput.copyWith(
                monthlyGross: high,
                monthlyBonusOrAllowance: 0,
                monthlyExemptAllowance: 0,
              ),
              computeRaiseCheck: false,
            ).netMonthly <
            statutoryTargetNet &&
        expandSteps < 20) {
      high *= 1.8;
      expandSteps++;
    }
    if (calculateSalary(
          baseInput.copyWith(
            monthlyGross: high,
            monthlyBonusOrAllowance: 0,
            monthlyExemptAllowance: 0,
          ),
          computeRaiseCheck: false,
        ).netMonthly <
        statutoryTargetNet) {
      return calculateSalary(
        baseInput.copyWith(monthlyGross: 0, monthlyBonusOrAllowance: 0),
        computeRaiseCheck: false,
      );
    }

    for (int i = 0; i < 42; i++) {
      final mid = (low + high) / 2.0;
      final res = calculateSalary(
        baseInput.copyWith(
          monthlyGross: mid,
          monthlyBonusOrAllowance: 0,
          monthlyExemptAllowance: 0,
        ),
        computeRaiseCheck: false,
      );
      if (res.netMonthly < statutoryTargetNet) {
        low = mid;
      } else {
        high = mid;
      }
    }

    final solvedGross = high.ceilToDouble();
    return calculateSalary(
      baseInput.copyWith(monthlyGross: solvedGross, monthlyBonusOrAllowance: 0),
    );
  }

  /// Calculates DSR with variable-income haircut, optional joint applicant,
  /// reverse max mortgage capacity, and OPR (+0.25% / +0.50%) stress test.
  static DsrResult calculateDsr(DsrInput input) {
    final baseNet =
        input.netMonthlyIncome.isFinite ? max(0.0, input.netMonthlyIncome) : 0.0;
    final refRate =
        input.refHomeRatePct.isFinite ? max(0.0, input.refHomeRatePct) : 0.0;
    final refYears = max(1, input.refHomeYears);
    final varRecog = _round2(input.recognizedVariableIncome);
    final spouseNet = _round2(input.safeSpouseNet);
    final spouseCommit = _round2(input.safeSpouseCommitments);
    final effectiveNet = _round2(baseNet + varRecog + spouseNet);
    final ccMin = _round2(input.creditCardMinPayment);
    final totalCommit = _round2(input.totalCommitments);

    final dsrPct = effectiveNet > 0
        ? _round2((totalCommit / effectiveNet) * 100.0)
        : (totalCommit > 0 ? 100.0 : 0.0);

    final DsrRiskLevel riskLevel;
    if (dsrPct <= 30.0) {
      riskLevel = DsrRiskLevel.low;
    } else if (dsrPct <= 60.0) {
      riskLevel = DsrRiskLevel.moderate;
    } else {
      riskLevel = DsrRiskLevel.high;
    }

    final thresholdRatio =
        (input.maxDsrThresholdPct.isFinite ? input.maxDsrThresholdPct : 65.0)
                .clamp(1.0, 100.0) /
            100.0;
    final maxAllowedMonthly = effectiveNet * thresholdRatio;
    final remainingCapacity = _round2(max(0.0, maxAllowedMonthly - totalCommit));
    final maxHomeLoan = estimatePrincipalFromMonthlyPayment(
      monthlyPayment: remainingCapacity,
      annualRatePct: refRate,
      tenureYears: refYears,
    );

    final stressPrincipal = maxHomeLoan > 0
        ? maxHomeLoan
        : estimatePrincipalFromMonthlyPayment(
            monthlyPayment: input.housingLoan.isFinite
                ? max(0.0, input.housingLoan)
                : 0.0,
            annualRatePct: refRate,
            tenureYears: refYears,
          );
    final baseStressMonthly = stressPrincipal > 0
        ? _monthlyReducingBalance(
            principal: stressPrincipal,
            annualRatePct: refRate,
            months: refYears * 12,
          )
        : 0.0;
    final baseStressDsrBase =
        maxHomeLoan > 0 ? totalCommit + baseStressMonthly : totalCommit;

    final stressPoints = <OprStressPoint>[
      for (final delta in [0.25, 0.50])
        () {
          final stressedRate = refRate + delta;
          final stressedMonthly = stressPrincipal > 0
              ? _monthlyReducingBalance(
                  principal: stressPrincipal,
                  annualRatePct: stressedRate,
                  months: refYears * 12,
                )
              : 0.0;
          final extra = _round2(max(0.0, stressedMonthly - baseStressMonthly));
          final stressedDsr = effectiveNet > 0
              ? _round2(((baseStressDsrBase + extra) / effectiveNet) * 100.0)
              : 0.0;
          return OprStressPoint(
            deltaRatePct: delta,
            stressedRatePct: _round2(stressedRate),
            extraMonthlyPayment: extra,
            stressedDsrPct: stressedDsr,
          );
        }(),
    ];

    return DsrResult(
      netMonthlyIncome: _round2(baseNet),
      recognizedVariableIncome: varRecog,
      spouseNetIncome: spouseNet,
      spouseCommitments: spouseCommit,
      isJointApplication: input.isJointApplication,
      effectiveNetIncome: effectiveNet,
      creditCardMinPayment: ccMin,
      totalCommitments: totalCommit,
      dsrPct: dsrPct,
      riskLevel: riskLevel,
      maxDsrThresholdPct: input.maxDsrThresholdPct,
      remainingCapacityMonthly: remainingCapacity,
      estimatedMaxHomeLoan: _round2(maxHomeLoan),
      oprStressPrincipal: _round2(stressPrincipal),
      oprStressPoints: stressPoints,
    );
  }

  /// Malaysia tiered MOT Stamp Duty (1% / 2% / 3% / 4%), loan stamp duty (0.5%),
  /// SRO 2023 legal fee scale, optional 8% SST on legal fees, and
  /// P.U.(A) 448/449 2025 first-time buyer exemption (<=RM500k).
  static HomeUpfrontCost calculateHomeUpfrontCost({
    required double price,
    required double downPayment,
    required double principal,
    required bool isFirstTimeHomeBuyer,
    bool includeLegalSst8Pct = true,
    bool isSubsale = false,
    bool isNonCitizenBuyer = false,
    int taxYear = 2026,
  }) {
    final safePrice = price.isFinite ? max(0.0, price) : 0.0;
    final safePrincipal = principal.isFinite ? max(0.0, principal) : 0.0;
    final safeDownPayment = downPayment.isFinite ? max(0.0, downPayment) : 0.0;

    double localMot = 0.0;
    double rem = safePrice;
    const tiers = [
      (size: 100000.0, rate: 0.01),
      (size: 400000.0, rate: 0.02),
      (size: 500000.0, rate: 0.03),
      (size: double.infinity, rate: 0.04),
    ];
    for (final t in tiers) {
      if (rem <= 0) break;
      final slice = min(rem, t.size);
      localMot += slice * t.rate;
      rem -= slice;
    }

    // Budget 2026 (eff. 1 Jan 2026): non-citizen / foreign company residential MOT = flat 8%.
    final baseMot = isNonCitizenBuyer ? safePrice * 0.08 : localMot;
    final baseLoanStamp = safePrincipal * 0.005;
    double mot = baseMot;
    double loanStamp = baseLoanStamp;
    bool fullExempt = false;
    bool partialExempt = false;
    if (!isNonCitizenBuyer && isFirstTimeHomeBuyer && safePrice > 0) {
      if (safePrice <= 500000.0) {
        fullExempt = true;
        mot = 0.0;
        loanStamp = 0.0;
      } else if (taxYear >= 2027 && safePrice <= 750000.0) {
        // Budget 2027 (SPA 1 Jan 2027 - 31 Dec 2030): first RM500k 100% exempt + balance 50% exempt.
        partialExempt = true;
        mot = max(0.0, localMot - 9000.0) * 0.5;
        loanStamp = max(0.0, safePrincipal - 500000.0) * 0.005 * 0.5;
      }
    }
    final savedByFtb = _round2((baseMot - mot) + (baseLoanStamp - loanStamp));

    double legalFee(double amt) {
      if (amt <= 0) return 0.0;
      final first = min(amt, 500000.0) * 0.0125;
      final rest = max(0.0, amt - 500000.0) * 0.01;
      return max(500.0, _round2(first + rest));
    }

    double valuationFee(double amt) {
      if (!isSubsale || amt <= 0) return 0.0;
      final first100k = min(amt, 100000.0) * 0.0025;
      final next1_9m = min(max(0.0, amt - 100000.0), 1900000.0) * 0.002;
      final rest = max(0.0, amt - 2000000.0) * 0.00167;
      return max(500.0, _round2(first100k + next1_9m + rest));
    }

    final spaLegal = legalFee(safePrice);
    final loanLegal = legalFee(safePrincipal);
    final sst8 = includeLegalSst8Pct ? _round2((spaLegal + loanLegal) * 0.08) : 0.0;
    final valFee = safePrincipal > 0 ? valuationFee(safePrice) : 0.0;
    final disbursement = (isSubsale && safePrice > 0)
        ? (safePrincipal > 0 ? 1600.0 : 800.0)
        : 0.0;

    return HomeUpfrontCost(
      downPayment: _round2(safeDownPayment),
      motStampDuty: _round2(mot),
      loanStampDuty: _round2(loanStamp),
      spaLegalFee: spaLegal,
      loanLegalFee: loanLegal,
      legalSst8Pct: sst8,
      valuationFee: valFee,
      disbursementFee: disbursement,
      firstTimeExemptApplied: fullExempt,
      firstTimePartialExemptApplied: partialExempt,
      stampDutySavedByFtb: savedByFtb,
      nonCitizenRateApplied: isNonCitizenBuyer,
      localEquivalentMot: _round2(localMot),
    );
  }

  /// Malaysia Employment Act 1955 statutory overtime calculator (÷26 rule).
  static OvertimeResult calculateOvertime({
    required double monthlyBasic,
    double dailyHours = 8.0,
    double normalHours = 0.0,
    double restHours = 0.0,
    double publicHours = 0.0,
  }) {
    final safeBasic = monthlyBasic.isFinite ? max(0.0, monthlyBasic) : 0.0;
    final safeDaily = (dailyHours.isFinite && dailyHours > 0)
        ? dailyHours.clamp(1.0, 12.0)
        : 8.0;
    final orp = safeBasic / 26.0;
    final hrp = orp / safeDaily;
    final nPay = hrp * 1.5 * (normalHours.isFinite ? max(0.0, normalHours) : 0.0);
    final rPay = hrp * 2.0 * (restHours.isFinite ? max(0.0, restHours) : 0.0);
    final pPay = hrp * 3.0 * (publicHours.isFinite ? max(0.0, publicHours) : 0.0);
    return OvertimeResult(
      ordinaryRatePerDay: _round2(orp),
      hourlyRate: _round2(hrp),
      normalPay: _round2(nPay),
      restDayPay: _round2(rPay),
      publicHolidayPay: _round2(pPay),
      totalOvertimePay: _round2(nPay + rPay + pPay),
      isStatutoryCovered: safeBasic > 0 && safeBasic <= 4000.0,
    );
  }

  /// Compounds monthly EPF contributions at assumed dividend rate (e.g. 5.5%/6.0%)
  /// and estimates 20-year opportunity cost of withdrawing a lump sum today.
  static EpfProjection calculateEpfProjection({
    required double monthlyContribution,
    double dividendRatePct = 5.5,
    double withdrawalAmount = 10000.0,
  }) {
    final safeMonthly =
        monthlyContribution.isFinite ? max(0.0, monthlyContribution) : 0.0;
    final safeRate =
        dividendRatePct.isFinite ? dividendRatePct.clamp(0.0, 15.0) : 5.5;
    final safeWithdraw =
        withdrawalAmount.isFinite ? max(0.0, withdrawalAmount) : 0.0;

    double futureValue(int years) {
      final n = years * 12;
      if (safeMonthly <= 0) return 0.0;
      if (safeRate <= 0) return safeMonthly * n;
      final r = (safeRate / 100.0) / 12.0;
      return safeMonthly * ((pow(1 + r, n).toDouble() - 1) / r);
    }

    final oppCost = safeWithdraw * pow(1 + safeRate / 100.0, 20).toDouble();
    return EpfProjection(
      dividendRatePct: safeRate,
      projected10Yrs: _round2(futureValue(10)),
      projected20Yrs: _round2(futureValue(20)),
      withdrawalAmount: _round2(safeWithdraw),
      opportunityCost20Yrs: _round2(oppCost),
    );
  }

  /// Malaysia Real Property Gains Tax (RPGT) quick estimator.
  static RpgtResult calculateRpgt({
    required double acquisitionPrice,
    required double disposalPrice,
    double allowableCosts = 0.0,
    required int holdingYears,
    bool isCitizenOrPr = true,
  }) {
    final acq = acquisitionPrice.isFinite ? max(0.0, acquisitionPrice) : 0.0;
    final disp = disposalPrice.isFinite ? max(0.0, disposalPrice) : 0.0;
    final costs = allowableCosts.isFinite ? max(0.0, allowableCosts) : 0.0;
    final grossGain = disp - acq;
    final chargeable = max(0.0, grossGain - costs);
    final yrs = max(1, holdingYears);
    final double ratePct;
    if (isCitizenOrPr) {
      if (yrs <= 3) {
        ratePct = 30.0;
      } else if (yrs == 4) {
        ratePct = 20.0;
      } else if (yrs == 5) {
        ratePct = 15.0;
      } else {
        ratePct = 0.0;
      }
    } else {
      ratePct = yrs <= 5 ? 30.0 : 10.0;
    }
    final exemption =
        (isCitizenOrPr && chargeable > 0) ? max(10000.0, chargeable * 0.10) : 0.0;
    final tax = chargeable * (ratePct / 100.0);
    return RpgtResult(
      grossGain: _round2(grossGain),
      chargeableGain: _round2(chargeable),
      ratePct: ratePct,
      estimatedTax: _round2(tax),
      lifetimeExemptionAmount: _round2(min(chargeable, exemption)),
    );
  }

  /// Generates a full monthly amortization CSV ready for Google Sheets / Excel.
  static String buildFullAmortizationCsv({
    required double principal,
    required double annualRatePct,
    required int tenureYears,
  }) {
    final buf = StringBuffer();
    buf.writeln(
      'Month,Year,Payment (RM),Principal (RM),Interest (RM),Balance (RM),Cumulative Interest (RM)',
    );
    if (!principal.isFinite ||
        !annualRatePct.isFinite ||
        principal <= 0 ||
        tenureYears <= 0) {
      return buf.toString();
    }
    final totalMonths = tenureYears * 12;
    final r = max(0.0, annualRatePct) / 100.0 / 12.0;
    final monthly = _monthlyReducingBalance(
      principal: principal,
      annualRatePct: annualRatePct,
      months: totalMonths,
    );
    if (monthly <= 0) return buf.toString();
    double balance = principal;
    double cumInt = 0.0;
    for (int m = 1; m <= totalMonths; m++) {
      final interest = balance * r;
      final towardPrincipal =
          m == totalMonths ? balance : min(balance, max(0.0, monthly - interest));
      final actualPayment = towardPrincipal + interest;
      balance = max(0.0, balance - towardPrincipal);
      cumInt += interest;
      final yr = ((m - 1) ~/ 12) + 1;
      buf.writeln(
        '$m,$yr,${actualPayment.toStringAsFixed(2)},${towardPrincipal.toStringAsFixed(2)},${interest.toStringAsFixed(2)},${balance.toStringAsFixed(2)},${cumInt.toStringAsFixed(2)}',
      );
    }
    return buf.toString();
  }

  /// Builds year-by-year mortgage amortization milestones (Years 1, 5, 10, 20, final).
  static List<AmortizationMilestone> buildAmortizationMilestones({
    required double principal,
    required double annualRatePct,
    required int tenureYears,
  }) {
    if (!principal.isFinite ||
        !annualRatePct.isFinite ||
        principal <= 0 ||
        tenureYears <= 0) {
      return const [];
    }
    final totalMonths = tenureYears * 12;
    final r = max(0.0, annualRatePct) / 100.0 / 12.0;
    final monthly = _monthlyReducingBalance(
      principal: principal,
      annualRatePct: annualRatePct,
      months: totalMonths,
    );
    if (monthly <= 0) return const [];

    final targets = <int>{1, 5, 10, 20, tenureYears}
        .where((y) => y >= 1 && y <= tenureYears)
        .toList()
      ..sort();
    final targetSet = targets.toSet();

    final milestones = <AmortizationMilestone>[];
    double balance = principal;
    double cumPrincipal = 0.0;
    double cumInterest = 0.0;
    double yrPrincipal = 0.0;
    double yrInterest = 0.0;

    for (int m = 1; m <= totalMonths; m++) {
      final interest = balance * r;
      final towardPrincipal =
          m == totalMonths ? balance : min(balance, max(0.0, monthly - interest));
      balance = max(0.0, balance - towardPrincipal);
      cumPrincipal += towardPrincipal;
      cumInterest += interest;
      yrPrincipal += towardPrincipal;
      yrInterest += interest;

      if (m % 12 == 0) {
        final yr = m ~/ 12;
        if (targetSet.contains(yr)) {
          final yrTotal = yrPrincipal + yrInterest;
          final interestSharePct =
              yrTotal > 0 ? (yrInterest / yrTotal) * 100.0 : 0.0;
          milestones.add(
            AmortizationMilestone(
              year: yr,
              remainingBalance: _round2(balance),
              cumulativePrincipal: _round2(cumPrincipal),
              cumulativeInterest: _round2(cumInterest),
              yearInterestSharePct: _round2(interestSharePct),
            ),
          );
        }
        yrPrincipal = 0.0;
        yrInterest = 0.0;
      }
    }
    return milestones;
  }

  /// Estimates Malaysia Hire Purchase early settlement under Rule of 78
  /// (flat rate statutory rebate) vs 2026 reducing balance remaining principal.
  static CarEarlySettlement? calculateCarEarlySettlement({
    required double principal,
    required double flatAnnualRatePct,
    required int tenureYears,
    required int monthsPaid,
  }) {
    if (!principal.isFinite ||
        !flatAnnualRatePct.isFinite ||
        principal <= 0 ||
        tenureYears <= 0) {
      return null;
    }
    final n = tenureYears * 12;
    if (n <= 1) return null;
    final paid = monthsPaid.clamp(1, n - 1);
    final remaining = n - paid;

    final safeFlatRate = max(0.0, flatAnnualRatePct);
    final totalInterest = principal * (safeFlatRate / 100.0) * tenureYears;
    final monthlyFlat = (principal + totalInterest) / n;

    // Rule of 78 statutory rebate: totalInterest * k(k+1) / (n(n+1))
    final rebate = totalInterest * (remaining * (remaining + 1)) / (n * (n + 1));
    final rule78Settlement = max(0.0, (monthlyFlat * remaining) - rebate);

    // Compare against 2026 reducing balance using the equivalent EIR p.a.
    final eirPct = solveEffectiveInterestRate(
      principal: principal,
      monthlyPayment: monthlyFlat,
      totalMonths: n,
    );
    double reducingBalance;
    if (eirPct <= 0) {
      reducingBalance = principal * (remaining / n);
    } else {
      final r = (eirPct / 100.0) / 12.0;
      final factorPaid = pow(1 + r, paid).toDouble();
      final factorTotal = pow(1 + r, n).toDouble();
      if (!factorPaid.isFinite || !factorTotal.isFinite || factorTotal <= 1) {
        reducingBalance = principal * (remaining / n);
      } else {
        reducingBalance =
            principal * (factorTotal - factorPaid) / (factorTotal - 1);
      }
    }
    reducingBalance = max(0.0, reducingBalance);

    return CarEarlySettlement(
      monthsPaid: paid,
      remainingMonths: remaining,
      rule78InterestRebate: _round2(rebate),
      rule78SettlementAmount: _round2(rule78Settlement),
      reducingSettlementAmount: _round2(reducingBalance),
      differenceSavedVsRule78:
          _round2(max(0.0, rule78Settlement - reducingBalance)),
    );
  }

  /// Simulates Semi-Flexi / Full-Flexi extra monthly payment savings.
  static ExtraPaymentSavings? calculateExtraPaymentSavings({
    required double principal,
    required double annualRatePct,
    required int tenureYears,
    required double extraMonthly,
  }) {
    if (!principal.isFinite ||
        !annualRatePct.isFinite ||
        !extraMonthly.isFinite ||
        principal <= 0 ||
        tenureYears <= 0 ||
        extraMonthly <= 0) {
      return null;
    }
    final baseMonths = tenureYears * 12;
    final r = max(0.0, annualRatePct) / 100.0 / 12.0;
    final baseMonthly = _monthlyReducingBalance(
      principal: principal,
      annualRatePct: annualRatePct,
      months: baseMonths,
    );
    final baseTotalInterest = max(0.0, baseMonthly * baseMonths - principal);

    double balance = principal;
    double paidInterest = 0.0;
    int months = 0;
    final pay = baseMonthly + extraMonthly;

    while (balance > 0.01 && months < baseMonths) {
      final interest = balance * r;
      paidInterest += interest;
      final towardPrincipal = pay - interest;
      if (towardPrincipal <= 0) return null;
      balance -= towardPrincipal;
      months++;
    }

    final savedMonths = max(0, baseMonths - months);
    final interestSaved = max(0.0, baseTotalInterest - paidInterest);
    return ExtraPaymentSavings(
      extraMonthly: _round2(extraMonthly),
      newTotalMonths: months,
      yearsSaved: _round2(savedMonths / 12.0),
      interestSaved: _round2(interestSaved),
    );
  }

  /// Calculates refinance monthly savings & break-even months.
  static RefinanceEstimate? calculateRefinanceBreakEven({
    required double principal,
    required double currentMonthly,
    required int tenureYears,
    required double newRatePct,
    required double closingCosts,
  }) {
    if (!principal.isFinite ||
        !currentMonthly.isFinite ||
        !newRatePct.isFinite ||
        principal <= 0 ||
        tenureYears <= 0 ||
        newRatePct <= 0) {
      return null;
    }
    final newMonthly = _monthlyReducingBalance(
      principal: principal,
      annualRatePct: newRatePct,
      months: tenureYears * 12,
    );
    final monthlySavings = _round2(currentMonthly - newMonthly);
    final safeCosts = closingCosts.isFinite ? max(0.0, closingCosts) : 0.0;
    final ratio = monthlySavings > 0.01 ? safeCosts / monthlySavings : 0.0;
    final breakEven =
        (monthlySavings > 0.01 && ratio.isFinite) ? ratio.ceil() : 0;
    return RefinanceEstimate(
      newRatePct: _round2(newRatePct),
      newMonthlyPayment: _round2(newMonthly),
      monthlySavings: monthlySavings,
      closingCosts: _round2(safeCosts),
      breakEvenMonths: breakEven,
    );
  }

  /// Malaysia "12-Month Salary Rule" & 15% net instalment check + true running cost.
  static CarAffordabilityCheck evaluateCarAffordability({
    required LoanResult carLoan,
    required SalaryResult salary,
  }) {
    final annualGross = max(0.0, salary.grossMonthly * 12.0);
    final netMonthly = max(0.0, salary.netMonthly);
    final priceMonths =
        salary.grossMonthly > 0 ? carLoan.price / salary.grossMonthly : 0.0;
    final instSharePct =
        netMonthly > 0 ? (carLoan.monthlyPayment / netMonthly) * 100.0 : 0.0;

    return CarAffordabilityCheck(
      annualGrossSalary: _round2(annualGross),
      netMonthlySalary: _round2(netMonthly),
      priceInSalaryMonths: _round2(priceMonths),
      instalmentShareOfNetPct: _round2(instSharePct),
      recommendedMaxCarPrice: _round2(annualGross),
      trueMonthlyCost:
          _round2(carLoan.monthlyPayment + carLoan.carRunningCostMonthly),
      passes12MonthRule: annualGross > 0 && carLoan.price <= annualGross,
      passes15PctRule: netMonthly > 0 && instSharePct <= 15.0,
    );
  }

  /// Solves the Effective Interest Rate (EIR p.a. %) corresponding to a flat-rate
  /// hire purchase monthly instalment via binary search on the annuity formula.
  static double solveEffectiveInterestRate({
    required double principal,
    required double monthlyPayment,
    required int totalMonths,
  }) {
    if (!principal.isFinite ||
        !monthlyPayment.isFinite ||
        principal <= 0 ||
        monthlyPayment <= 0 ||
        totalMonths <= 0) {
      return 0.0;
    }
    if (monthlyPayment * totalMonths <= principal) return 0.0;

    double low = 0.0;
    double high = 0.50;
    for (int i = 0; i < 48; i++) {
      final mid = (low + high) / 2.0;
      final estPayment = _monthlyReducingBalance(
        principal: principal,
        annualRatePct: mid * 100.0,
        months: totalMonths,
      );
      if (estPayment < monthlyPayment) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return _round2(((low + high) / 2.0) * 100.0);
  }

  static double _monthlyReducingBalance({
    required double principal,
    required double annualRatePct,
    required int months,
  }) {
    if (!principal.isFinite || !annualRatePct.isFinite || principal <= 0 || months <= 0) {
      return 0.0;
    }
    final r = (max(0.0, annualRatePct) / 100.0) / 12.0;
    if (r == 0) return principal / months;
    final factor = pow(1 + r, months).toDouble();
    if (!factor.isFinite) {
      // As (1 + r)^n overflows double, annuity approaches interest-only P * r.
      final interestOnly = principal * r;
      return interestOnly.isFinite ? interestOnly : 0.0;
    }
    final payment = principal * (r * factor) / (factor - 1);
    return payment.isFinite ? payment : 0.0;
  }

  static double estimatePrincipalFromMonthlyPayment({
    required double monthlyPayment,
    required double annualRatePct,
    required int tenureYears,
  }) {
    if (!monthlyPayment.isFinite ||
        !annualRatePct.isFinite ||
        monthlyPayment <= 0 ||
        tenureYears <= 0) {
      return 0.0;
    }
    final n = tenureYears * 12;
    final r = max(0.0, annualRatePct) / 100.0 / 12.0;
    if (r == 0) return monthlyPayment * n;
    final factor = pow(1 + r, n).toDouble();
    if (!factor.isFinite) {
      // As (1 + r)^n overflows double, present value approaches M / r.
      final limit = monthlyPayment / r;
      return limit.isFinite ? limit : 0.0;
    }
    final principal = monthlyPayment * (factor - 1) / (r * factor);
    return principal.isFinite ? principal : 0.0;
  }

  /// Calculates Home Loan (Reducing Balance + Upfront + Extra Pay + Refinance)
  /// or Car Loan (Flat Rate w/ EIR OR 2026 Reducing Balance + running cost).
  static LoanResult calculateLoan(LoanInput input) {
    final price = input.price.isFinite ? max(0.0, input.price) : 0.0;
    final rawDown = input.downPaymentAmount;
    final downAmt = rawDown.isFinite ? _round2(rawDown) : 0.0;
    final rawDownPct = input.downPaymentPercent;
    final downPct = rawDownPct.isFinite ? _round2(rawDownPct) : 0.0;
    final rawPrincipal = input.principal;
    final principal = rawPrincipal.isFinite ? _round2(rawPrincipal) : 0.0;
    final years = max(1, input.tenureYears);
    final months = years * 12;
    final annualRate =
        input.annualRatePct.isFinite ? max(0.0, input.annualRatePct) : 0.0;
    final runningCost = input.type == LoanType.carLoan &&
            input.carRunningCostMonthly.isFinite
        ? _round2(max(0.0, input.carRunningCostMonthly))
        : 0.0;
    final upfront = input.type == LoanType.homeLoan
        ? calculateHomeUpfrontCost(
            price: price,
            downPayment: downAmt,
            principal: principal,
            isFirstTimeHomeBuyer: input.isFirstTimeHomeBuyer,
            includeLegalSst8Pct: input.includeLegalSst8Pct,
            isSubsale: input.isSubsale,
            isNonCitizenBuyer: input.isNonCitizenBuyer,
            taxYear: input.taxYear,
          )
        : null;
    final safeMrta =
        (input.type == LoanType.homeLoan && input.mrtaAmount.isFinite)
            ? max(0.0, input.mrtaAmount)
            : 0.0;
    final mrtaExtraInterest = safeMrta > 0
        ? _round2(
            max(
              0.0,
              _monthlyReducingBalance(
                        principal: safeMrta,
                        annualRatePct: annualRate,
                        months: months,
                      ) *
                      months -
                  safeMrta,
            ),
          )
        : 0.0;

    if (principal <= 0) {
      return LoanResult(
        type: input.type,
        carLoanMethod: input.carLoanMethod,
        price: _round2(price),
        downPaymentAmount: downAmt,
        downPaymentPercent: downPct,
        principal: 0,
        annualRatePct: annualRate,
        effectiveInterestRatePct: annualRate,
        tenureYears: years,
        totalMonths: months,
        monthlyPayment: 0,
        totalInterest: 0,
        totalPayment: 0,
        homeUpfrontCost: upfront,
        mrtaAmount: _round2(safeMrta),
        mrtaExtraInterest: mrtaExtraInterest,
        carRunningCostMonthly: runningCost,
      );
    }

    final useReducingBalance = input.type == LoanType.homeLoan ||
        input.carLoanMethod == CarLoanMethod.reducingBalance2026;

    if (useReducingBalance) {
      final monthly = _monthlyReducingBalance(
        principal: principal,
        annualRatePct: annualRate,
        months: months,
      );
      final totalPayment = monthly * months;
      final totalInterest = max(0.0, totalPayment - principal);
      final extraSavings = input.type == LoanType.homeLoan
          ? calculateExtraPaymentSavings(
              principal: principal,
              annualRatePct: annualRate,
              tenureYears: years,
              extraMonthly: input.extraMonthlyPayment,
            )
          : null;
      final refinance = input.type == LoanType.homeLoan &&
              input.refinanceNewRatePct > 0
          ? calculateRefinanceBreakEven(
              principal: principal,
              currentMonthly: monthly,
              tenureYears: years,
              newRatePct: input.refinanceNewRatePct,
              closingCosts: input.refinanceFees,
            )
          : null;
      final milestones = input.type == LoanType.homeLoan
          ? buildAmortizationMilestones(
              principal: principal,
              annualRatePct: annualRate,
              tenureYears: years,
            )
          : const <AmortizationMilestone>[];
      return LoanResult(
        type: input.type,
        carLoanMethod: input.carLoanMethod,
        price: _round2(price),
        downPaymentAmount: downAmt,
        downPaymentPercent: downPct,
        principal: principal,
        annualRatePct: annualRate,
        effectiveInterestRatePct: _round2(annualRate),
        tenureYears: years,
        totalMonths: months,
        monthlyPayment: _round2(monthly),
        totalInterest: _round2(totalInterest),
        totalPayment: _round2(totalPayment),
        homeUpfrontCost: upfront,
        extraPaymentSavings: extraSavings,
        refinanceEstimate: refinance,
        mrtaAmount: _round2(safeMrta),
        mrtaExtraInterest: mrtaExtraInterest,
        amortizationMilestones: milestones,
        carRunningCostMonthly: runningCost,
      );
    } else {
      final totalInterest = principal * (annualRate / 100.0) * years;
      final totalPayment = principal + totalInterest;
      final monthly = totalPayment / months;
      final eir = solveEffectiveInterestRate(
        principal: principal,
        monthlyPayment: monthly,
        totalMonths: months,
      );
      final earlySettlement = calculateCarEarlySettlement(
        principal: principal,
        flatAnnualRatePct: annualRate,
        tenureYears: years,
        monthsPaid: input.carMonthsPaid,
      );
      return LoanResult(
        type: input.type,
        carLoanMethod: input.carLoanMethod,
        price: _round2(price),
        downPaymentAmount: downAmt,
        downPaymentPercent: downPct,
        principal: principal,
        annualRatePct: annualRate,
        effectiveInterestRatePct: eir,
        tenureYears: years,
        totalMonths: months,
        monthlyPayment: _round2(monthly),
        totalInterest: _round2(totalInterest),
        totalPayment: _round2(totalPayment),
        carEarlySettlement: earlySettlement,
        carRunningCostMonthly: runningCost,
      );
    }
  }

  /// Mid-year job switch / Borang TP3 tax simulation.
  static Tp3SimulationResult calculateTp3Simulation({
    required int startMonth,
    required double prevMonthsGross,
    required double prevMonthsEpf,
    required double prevMonthsPcb,
    required SalaryInput newSalaryInput,
  }) {
    final safeStart = startMonth.clamp(1, 12);
    final remaining = 13 - safeStart;
    final safePrevGross =
        prevMonthsGross.isFinite ? max(0.0, prevMonthsGross) : 0.0;
    final safePrevEpf = prevMonthsEpf.isFinite ? max(0.0, prevMonthsEpf) : 0.0;
    final safePrevPcb = prevMonthsPcb.isFinite ? max(0.0, prevMonthsPcb) : 0.0;

    final newRes = calculateSalary(
      newSalaryInput.copyWith(isTaxResident: true),
      computeRaiseCheck: false,
    );
    final actualAnnualGross =
        _round2(safePrevGross + newRes.grossMonthly * remaining);
    final actualAnnualEpfRelief =
        min(safePrevEpf + newRes.epfEmployee * remaining, epfTaxReliefCapMyr);
    final spouseRelief =
        newSalaryInput.maritalStatus == MaritalTaxStatus.marriedNonWorkingSpouse
            ? spouseReliefMyr
            : 0.0;
    final childRelief = max(0, newSalaryInput.childrenCount) * childReliefEachMyr;
    final extraRelief = newSalaryInput.annualExtraTaxRelief.isFinite
        ? max(0.0, newSalaryInput.annualExtraTaxRelief)
        : 0.0;
    final annualZakat = newSalaryInput.monthlyZakat.isFinite
        ? max(0.0, newSalaryInput.monthlyZakat * 12.0)
        : 0.0;

    final taxYear = newSalaryInput.taxYear >= 2027 ? 2027 : 2026;
    final selfRelief = personalReliefForYear(taxYear);
    final chargeable = max(
      0.0,
      actualAnnualGross -
          actualAnnualEpfRelief -
          selfRelief -
          spouseRelief -
          childRelief -
          newRes.lindung24JamRelief -
          extraRelief,
    );
    final actualTax = computeMalaysiaTax(
      chargeable,
      zakatRebateMyr: annualZakat,
      taxYear: taxYear,
    ).taxPayable;
    final pcbWithoutTp3Monthly = newRes.pcbMonthly;
    final totalPcbWithoutTp3 = safePrevPcb + pcbWithoutTp3Monthly * remaining;
    final yearEndDelta = _round2(actualTax - totalPcbWithoutTp3);
    final pcbWithTp3Monthly =
        _round2(max(0.0, (actualTax - safePrevPcb) / remaining));

    return Tp3SimulationResult(
      remainingMonths: remaining,
      actualAnnualGross: actualAnnualGross,
      actualAnnualTax: actualTax,
      pcbWithoutTp3Monthly: pcbWithoutTp3Monthly,
      pcbWithTp3Monthly: pcbWithTp3Monthly,
      yearEndDeltaWithoutTp3: yearEndDelta,
    );
  }

  /// Malaysia SME corporate tax: YA 2024-2026 (15%/17%/24%), YA 2027 Budget 2027 (14%/16%/24%).
  static double _computeSmeCorporateTax(double profit, {int taxYear = 2026}) {
    if (!profit.isFinite || profit <= 0) return 0.0;
    final r1 = taxYear >= 2027 ? 0.14 : 0.15;
    final r2 = taxYear >= 2027 ? 0.16 : 0.17;
    double tax = 0.0;
    final tier1 = min(profit, 150000.0);
    tax += tier1 * r1;
    if (profit > 150000.0) {
      final tier2 = min(profit - 150000.0, 450000.0);
      tax += tier2 * r2;
    }
    if (profit > 600000.0) {
      tax += (profit - 600000.0) * 0.24;
    }
    return _round2(tax);
  }

  /// Sdn Bhd Director Salary vs Single-Tier Dividend optimizer
  /// (incl. YA 2025 2% dividend tax on individual dividend income > RM100,000).
  static SdnBhdSplitResult calculateSdnBhdSplit({
    required double annualCompanyProfit,
    required double monthlyDirectorSalary,
    double extraAnnualRelief = 0,
    int taxYear = 2026,
  }) {
    final safeProfit =
        annualCompanyProfit.isFinite ? max(0.0, annualCompanyProfit) : 0.0;
    final safeExtra =
        extraAnnualRelief.isFinite ? max(0.0, extraAnnualRelief) : 0.0;

    ({
      double annualSalary,
      double erEpf,
      double eeEpf,
      double companyTaxable,
      double corpTax,
      double dividend,
      double divTax,
      double personalTax,
      double leakage,
    }) evalAt(double monthlySal) {
      final mSal = max(0.0, monthlySal);
      final eeEpfMo = mSal > 0 ? (mSal * 0.11).ceilToDouble() : 0.0;
      final erRate = mSal <= 5000.0 ? 0.13 : 0.12;
      final erEpfMo = mSal > 0 ? (mSal * erRate).ceilToDouble() : 0.0;
      final annSal = _round2(mSal * 12.0);
      final annEr = _round2(erEpfMo * 12.0);
      final annEe = _round2(eeEpfMo * 12.0);
      final compTaxable = max(0.0, safeProfit - annSal - annEr);
      final corpTax = _computeSmeCorporateTax(compTaxable, taxYear: taxYear);
      final dividend = _round2(max(0.0, compTaxable - corpTax));
      final divTax = dividend > 100000.0
          ? _round2((dividend - 100000.0) * 0.02)
          : 0.0;
      final epfRelief = min(annEe, epfTaxReliefCapMyr);
      final selfRelief = personalReliefForYear(taxYear);
      final chargeable =
          max(0.0, annSal - epfRelief - selfRelief - safeExtra);
      final pTax = computeMalaysiaTax(chargeable, taxYear: taxYear).taxPayable;
      final leakage = _round2(corpTax + pTax + divTax);
      return (
        annualSalary: annSal,
        erEpf: annEr,
        eeEpf: annEe,
        companyTaxable: _round2(compTaxable),
        corpTax: corpTax,
        dividend: dividend,
        divTax: divTax,
        personalTax: pTax,
        leakage: leakage,
      );
    }

    final maxFeasibleMonthly = safeProfit > 0 ? safeProfit / (12.0 * 1.12) : 0.0;
    final current = evalAt(
      (monthlyDirectorSalary.isFinite ? max(0.0, monthlyDirectorSalary) : 0.0)
          .clamp(0.0, maxFeasibleMonthly),
    );

    double bestSal = 0.0;
    double bestLeak = evalAt(0.0).leakage;
    for (final candidate in const [
      1000.0,
      1500.0,
      2000.0,
      2500.0,
      3000.0,
      3500.0,
      4000.0,
      4500.0,
      5000.0,
      6000.0,
      7000.0,
      8000.0,
      10000.0,
      12000.0,
      15000.0,
      20000.0,
    ]) {
      if (candidate > maxFeasibleMonthly) break;
      final r = evalAt(candidate);
      if (r.leakage < bestLeak) {
        bestLeak = r.leakage;
        bestSal = candidate;
      }
    }

    final effPct =
        safeProfit > 0 ? _round2((current.leakage / safeProfit) * 100.0) : 0.0;
    return SdnBhdSplitResult(
      annualSalary: current.annualSalary,
      employerEpf: current.erEpf,
      companyTaxableProfit: current.companyTaxable,
      corporateTax: current.corpTax,
      singleTierDividend: current.dividend,
      dividendTax2Pct: current.divTax,
      personalTax: current.personalTax,
      employeeEpf: current.eeEpf,
      totalTaxLeakage: current.leakage,
      effectiveCombinedTaxPct: effPct,
      optimalMonthlySalary: bestSal,
      optimalTaxLeakage: bestLeak,
    );
  }

  /// Credit card 5% minimum payment trap (default 18% p.a.) vs 0% Balance Transfer
  /// (with upfront processing fee) vs Personal Loan flat rate consolidation.
  static CardDebtTrapResult calculateCardDebtTrap({
    required double balance,
    double annualInterestRatePct = 18.0,
    double minPaymentPct = 5.0,
    int btMonths = 12,
    double btUpfrontFeePct = 2.0,
    double personalLoanFlatRatePct = 5.0,
  }) {
    final safeBal = balance.isFinite ? max(0.0, balance) : 0.0;
    if (safeBal <= 0) {
      return const CardDebtTrapResult(
        minPayMonths: 0,
        minPayTotalInterest: 0,
        hitMaxCap: false,
        btUpfrontFee: 0,
        btMonthlyPayment: 0,
        btEffectiveRatePct: 0,
        btSavingsVsMin: 0,
        plTotalInterest: 0,
        plSavingsVsMin: 0,
      );
    }
    final safeApr =
        annualInterestRatePct.isFinite ? max(0.0, annualInterestRatePct) : 0.0;
    final rMonthly = safeApr / 100.0 / 12.0;
    final minPct =
        (minPaymentPct.isFinite ? minPaymentPct : 5.0).clamp(1.0, 100.0) /
            100.0;

    double rem = safeBal;
    double totalInt = 0.0;
    int months = 0;
    bool hitCap = false;
    while (rem > 0.01) {
      months++;
      final interest = rem * rMonthly;
      totalInt += interest;
      final owed = rem + interest;
      final pay = min(owed, max(50.0, owed * minPct));
      rem = owed - pay;
      if (months >= 600) {
        hitCap = rem > 0.01;
        break;
      }
    }

    final safeBtMonths = max(1, btMonths);
    final safeBtFeePct =
        btUpfrontFeePct.isFinite ? max(0.0, btUpfrontFeePct) : 0.0;
    final safePlRate = personalLoanFlatRatePct.isFinite
        ? max(0.0, personalLoanFlatRatePct)
        : 0.0;
    final btFee = _round2(safeBal * safeBtFeePct / 100.0);
    final btMonthly = _round2(safeBal / safeBtMonths);
    // Effective rate treating upfront fee as deducted from net proceeds received.
    final btNetProceeds = max(1.0, safeBal - btFee);
    final btEir = btFee > 0 && btNetProceeds > 0
        ? solveEffectiveInterestRate(
            principal: btNetProceeds,
            monthlyPayment: btMonthly,
            totalMonths: safeBtMonths,
          )
        : 0.0;
    final plInt = _round2(
      safeBal * (safePlRate / 100.0) * (safeBtMonths / 12.0),
    );

    return CardDebtTrapResult(
      minPayMonths: months,
      minPayTotalInterest: _round2(totalInt),
      hitMaxCap: hitCap,
      btUpfrontFee: btFee,
      btMonthlyPayment: btMonthly,
      btEffectiveRatePct: btEir,
      btSavingsVsMin: _round2(max(0.0, totalInt - btFee)),
      plTotalInterest: plInt,
      plSavingsVsMin: _round2(max(0.0, totalInt - plInt)),
    );
  }

  /// Rent vs Buy net-worth comparison including Malaysian recurring ownership costs
  /// (maintenance/sinking fund + fire insurance + cukai pintu/tanah).
  static RentVsBuyResult calculateRentVsBuy({
    required double propertyPrice,
    required double loanPrincipal,
    required double loanAnnualRatePct,
    required int loanTenureYears,
    required double upfrontCashNeeded,
    required double monthlyRent,
    required double monthlyMaintenance,
    required double annualFireAndCukai,
    required int horizonYears,
    double investmentReturnPct = 5.5,
    double propertyGrowthPct = 2.5,
    double rentGrowthPct = 2.0,
  }) {
    final safePrice = propertyPrice.isFinite ? max(0.0, propertyPrice) : 0.0;
    final safePrin = loanPrincipal.isFinite ? max(0.0, loanPrincipal) : 0.0;
    final safeYears = max(1, loanTenureYears);
    final safeHorizon = max(1, min(horizonYears, 40));
    final loanMonths = safeYears * 12;
    final mortgage = _monthlyReducingBalance(
      principal: safePrin,
      annualRatePct: loanAnnualRatePct,
      months: loanMonths,
    );
    final safeMaint =
        monthlyMaintenance.isFinite ? max(0.0, monthlyMaintenance) : 0.0;
    final monthlyFireCukai =
        (annualFireAndCukai.isFinite ? max(0.0, annualFireAndCukai) : 0.0) /
            12.0;
    final ownerTrueMonthlyY1 = _round2(mortgage + safeMaint + monthlyFireCukai);

    final loanR = max(0.0, loanAnnualRatePct) / 100.0 / 12.0;
    final invR = max(0.0, investmentReturnPct) / 100.0 / 12.0;
    final propR = max(-0.2, propertyGrowthPct) / 100.0 / 12.0;
    final rentR = max(0.0, rentGrowthPct) / 100.0 / 12.0;

    double loanBal = safePrin;
    double propVal = safePrice;
    double curRent = monthlyRent.isFinite ? max(0.0, monthlyRent) : 0.0;
    double renterNet =
        upfrontCashNeeded.isFinite ? max(0.0, upfrontCashNeeded) : 0.0;

    final totalM = safeHorizon * 12;
    for (int m = 1; m <= totalM; m++) {
      final ownerCash =
          (m <= loanMonths ? mortgage : 0.0) + safeMaint + monthlyFireCukai;
      if (m <= loanMonths && loanBal > 0) {
        final interest = loanBal * loanR;
        final prinPaid = min(loanBal, max(0.0, mortgage - interest));
        loanBal -= prinPaid;
      }
      propVal *= (1.0 + propR);
      renterNet = renterNet * (1.0 + invR) + (ownerCash - curRent);
      if (m % 12 == 0) {
        curRent *= pow(1.0 + rentR, 12).toDouble();
      }
    }

    final buyerEquity = _round2(propVal - loanBal);
    final rNet = _round2(renterNet);
    return RentVsBuyResult(
      horizonYears: safeHorizon,
      ownerTrueMonthlyYear1: ownerTrueMonthlyY1,
      buyerEquity: buyerEquity,
      renterNetWorth: rNet,
      buyAdvantage: _round2(buyerEquity - rNet),
    );
  }

  /// Under-construction Progressive Interest (simplified Malaysian Schedule G/H 6 stages).
  static ProgressiveInterestResult calculateProgressiveInterest({
    required double loanPrincipal,
    required double annualRatePct,
    required int constructionMonths,
    double monthlyRentWhileWaiting = 0,
  }) {
    final safePrin = loanPrincipal.isFinite ? max(0.0, loanPrincipal) : 0.0;
    final safeRate = annualRatePct.isFinite ? max(0.0, annualRatePct) : 0.0;
    final safeMonths = max(6, min(constructionMonths, 60));
    final safeRent = monthlyRentWhileWaiting.isFinite
        ? max(0.0, monthlyRentWhileWaiting)
        : 0.0;
    final stageMonths = safeMonths / 6.0;
    final rMonthly = safeRate / 100.0 / 12.0;

    const specs = [
      (pct: 10, key: 'loan_prog_stage_1'),
      (pct: 25, key: 'loan_prog_stage_2'),
      (pct: 45, key: 'loan_prog_stage_3'),
      (pct: 65, key: 'loan_prog_stage_4'),
      (pct: 85, key: 'loan_prog_stage_5'),
      (pct: 100, key: 'loan_prog_stage_6'),
    ];

    final stages = <ProgressiveStage>[];
    double totalInterest = 0.0;
    double peak = 0.0;
    for (int i = 0; i < specs.length; i++) {
      final disbursed = _round2(safePrin * (specs[i].pct / 100.0));
      final monthlyInt = _round2(disbursed * rMonthly);
      totalInterest += monthlyInt * stageMonths;
      if (monthlyInt > peak) peak = monthlyInt;
      stages.add(
        ProgressiveStage(
          stage: i + 1,
          labelKey: specs[i].key,
          cumulativePct: specs[i].pct,
          disbursedAmount: disbursed,
          monthlyInterest: monthlyInt,
        ),
      );
    }

    return ProgressiveInterestResult(
      stages: stages,
      peakMonthlyInterest: _round2(peak),
      peakCombinedWithRent: _round2(peak + safeRent),
      totalPreVpInterest: _round2(totalInterest),
    );
  }

  /// Apples-to-apples over full loan tenure:
  /// Strategy A (Pay Extra) finishes early then invests (base + extra) until tenure end.
  /// Strategy B (Invest Extra) pays base only and invests extra every month.
  static PayVsInvestResult calculatePayVsInvest({
    required double loanPrincipal,
    required double loanAnnualRatePct,
    required int tenureYears,
    required double extraMonthly,
    required double investAnnualReturnPct,
  }) {
    final safePrin = loanPrincipal.isFinite ? max(0.0, loanPrincipal) : 0.0;
    final safeExtra = extraMonthly.isFinite ? max(0.0, extraMonthly) : 0.0;
    final safeYears = max(1, tenureYears);
    final totalMonths = safeYears * 12;
    final safeReturn =
        investAnnualReturnPct.isFinite ? max(0.0, investAnnualReturnPct) : 0.0;

    if (safePrin <= 0 || safeExtra <= 0) {
      return PayVsInvestResult(
        investReturnPct: safeReturn,
        payDownEndWealth: 0,
        investEndWealth: 0,
        investAdvantage: 0,
        interestSavedByPayDown: 0,
        yearsSavedByPayDown: 0,
      );
    }

    final baseMonthly = _monthlyReducingBalance(
      principal: safePrin,
      annualRatePct: loanAnnualRatePct,
      months: totalMonths,
    );
    final savings = calculateExtraPaymentSavings(
      principal: safePrin,
      annualRatePct: loanAnnualRatePct,
      tenureYears: safeYears,
      extraMonthly: safeExtra,
    );
    final payoffMonths = savings?.newTotalMonths ?? totalMonths;
    final invR = safeReturn / 100.0 / 12.0;

    double wealthA = 0.0;
    double wealthB = 0.0;
    for (int m = 1; m <= totalMonths; m++) {
      wealthA = wealthA * (1.0 + invR) +
          (m > payoffMonths ? (baseMonthly + safeExtra) : 0.0);
      wealthB = wealthB * (1.0 + invR) + safeExtra;
    }

    final wA = _round2(wealthA);
    final wB = _round2(wealthB);
    return PayVsInvestResult(
      investReturnPct: safeReturn,
      payDownEndWealth: wA,
      investEndWealth: wB,
      investAdvantage: _round2(wB - wA),
      interestSavedByPayDown: savings?.interestSaved ?? 0,
      yearsSavedByPayDown: savings?.yearsSaved ?? 0,
    );
  }

  /// Property investment Gross vs Net Rental Yield + real monthly cash flow.
  static RentalYieldResult calculateRentalYield({
    required double propertyPrice,
    required double monthlyMortgage,
    required double monthlyRent,
    double vacancyMonthsPerYear = 1.0,
    double monthlyMaintenance = 0,
    double annualFireAndCukai = 0,
    double annualRepairPctOfRent = 5.0,
    double agentMonthsPerYear = 0.5,
  }) {
    final safePrice = propertyPrice.isFinite ? max(0.0, propertyPrice) : 0.0;
    final safeMort = monthlyMortgage.isFinite ? max(0.0, monthlyMortgage) : 0.0;
    final safeRent = monthlyRent.isFinite ? max(0.0, monthlyRent) : 0.0;
    final safeVac =
        (vacancyMonthsPerYear.isFinite ? vacancyMonthsPerYear : 0.0)
            .clamp(0.0, 12.0);
    final safeMaint =
        monthlyMaintenance.isFinite ? max(0.0, monthlyMaintenance) : 0.0;
    final safeTax =
        annualFireAndCukai.isFinite ? max(0.0, annualFireAndCukai) : 0.0;
    final safeRepPct =
        (annualRepairPctOfRent.isFinite ? annualRepairPctOfRent : 0.0)
                .clamp(0.0, 50.0) /
            100.0;
    final safeAgent =
        (agentMonthsPerYear.isFinite ? agentMonthsPerYear : 0.0)
            .clamp(0.0, 4.0);

    final grossAnnual = _round2(safeRent * 12.0);
    final effectiveAnnual = _round2(safeRent * max(0.0, 12.0 - safeVac));
    final holdingCosts = _round2(
      safeMaint * 12.0 +
          safeTax +
          grossAnnual * safeRepPct +
          safeRent * safeAgent,
    );
    final netAnnual = effectiveAnnual - holdingCosts;
    final grossYield = safePrice > 0 ? _round2((grossAnnual / safePrice) * 100.0) : 0.0;
    final netYield = safePrice > 0 ? _round2((netAnnual / safePrice) * 100.0) : 0.0;
    final monthlyNetCash = _round2((netAnnual / 12.0) - safeMort);
    final retentionFactor =
        max(0.05, ((12.0 - safeVac) / 12.0) - safeRepPct - (safeAgent / 12.0));
    final breakEvenRent = _round2(
      (safeMort + safeMaint + safeTax / 12.0) / retentionFactor,
    );

    return RentalYieldResult(
      grossAnnualRent: grossAnnual,
      effectiveAnnualRent: effectiveAnnual,
      annualHoldingCosts: holdingCosts,
      grossYieldPct: grossYield,
      netYieldPct: netYield,
      monthlyNetCashFlow: monthlyNetCash,
      breakEvenMonthlyRent: breakEvenRent,
    );
  }

  /// KWSP 2026 Retirement Income Adequacy (RIA) benchmark check & i-Saraan 20% match.
  static KwspRiaResult calculateKwspRia({
    required int currentAge,
    required double currentEpfBalance,
    required double monthlyTotalEpf,
    double voluntaryAnnual = 0,
    double dividendRatePct = 5.5,
    int taxYear = 2026,
  }) {
    final safeAge = currentAge.clamp(18, 60);
    final safeBal =
        currentEpfBalance.isFinite ? max(0.0, currentEpfBalance) : 0.0;
    final safeMo = monthlyTotalEpf.isFinite ? max(0.0, monthlyTotalEpf) : 0.0;
    final safeVol = voluntaryAnnual.isFinite ? max(0.0, voluntaryAnnual) : 0.0;
    final safeRate =
        dividendRatePct.isFinite ? dividendRatePct.clamp(0.0, 15.0) : 5.5;

    // Official KWSP Basic Savings schedule (Akaun Persaraan, age 20->60).
    // 2026: RM270k at 60. 2027 (eff. 1 Jan 2027, gazetted): RM300k at 60.
    const schedule2026 = [
      (20, 1500.0),
      (25, 11000.0),
      (30, 26300.0),
      (35, 47000.0),
      (40, 74000.0),
      (45, 108000.0),
      (50, 150000.0),
      (55, 203000.0),
      (60, 270000.0),
    ];
    const schedule2027 = [
      (20, 1600.0),
      (25, 12300.0),
      (30, 29300.0),
      (35, 52400.0),
      (40, 82400.0),
      (45, 120000.0),
      (50, 167000.0),
      (55, 226000.0),
      (60, 300000.0),
    ];
    final schedule = taxYear >= 2027 ? schedule2027 : schedule2026;
    double benchmark = schedule.first.$2;
    if (safeAge >= 60) {
      benchmark = schedule.last.$2;
    } else if (safeAge > 20) {
      for (int i = 0; i < schedule.length - 1; i++) {
        final a0 = schedule[i].$1;
        final v0 = schedule[i].$2;
        final a1 = schedule[i + 1].$1;
        final v1 = schedule[i + 1].$2;
        if (safeAge >= a0 && safeAge <= a1) {
          final t = (safeAge - a0) / (a1 - a0);
          benchmark = v0 + (v1 - v0) * t;
          break;
        }
      }
    }
    benchmark = _round2(benchmark);

    final monthsLeft = max(0, (60 - safeAge) * 12);
    final rMo = safeRate / 100.0 / 12.0;
    final contribMo = safeMo + (min(safeVol, 100000.0) / 12.0);
    double proj = safeBal;
    for (int m = 0; m < monthsLeft; m++) {
      proj = proj * (1.0 + rMo) + contribMo;
    }
    proj = _round2(proj);

    final KwspRiaTier tier;
    if (proj >= 1300000.0) {
      tier = KwspRiaTier.enhanced;
    } else if (proj >= 650000.0) {
      tier = KwspRiaTier.adequate;
    } else if (proj >= 390000.0) {
      tier = KwspRiaTier.basic;
    } else {
      tier = KwspRiaTier.below;
    }

    final iSaraan = _round2(min(500.0, safeVol * 0.20));
    return KwspRiaResult(
      ageBenchmark2026: benchmark,
      isOnTrack2026: safeBal >= benchmark,
      gapAtAge2026: _round2(safeBal - benchmark),
      projectedAt60: proj,
      tierReached: tier,
      iSaraanMatchAnnual: iSaraan,
    );
  }

  /// Refinance break-even including lock-in penalty % & BNM 10-yr cash-out cap.
  static RefinanceEnhancedResult calculateRefinanceEnhanced({
    required double principal,
    required double currentMonthly,
    required int tenureYears,
    required double newRatePct,
    required double closingCosts,
    double lockInPenaltyPct = 0,
    double cashOutAmount = 0,
  }) {
    final safePrin = principal.isFinite ? max(0.0, principal) : 0.0;
    final safeYears = max(1, tenureYears);
    final safeRate = newRatePct.isFinite ? max(0.0, newRatePct) : 0.0;
    final safeFees = closingCosts.isFinite ? max(0.0, closingCosts) : 0.0;
    final safePenPct =
        (lockInPenaltyPct.isFinite ? lockInPenaltyPct : 0.0).clamp(0.0, 10.0);
    final safeCashOut = cashOutAmount.isFinite ? max(0.0, cashOutAmount) : 0.0;

    final baseNew = _monthlyReducingBalance(
      principal: safePrin,
      annualRatePct: safeRate,
      months: safeYears * 12,
    );
    final safeCurrentMo = currentMonthly.isFinite ? max(0.0, currentMonthly) : 0.0;
    final monthlySavings = max(0.0, safeCurrentMo - baseNew);
    final penaltyAmt = _round2(safePrin * (safePenPct / 100.0));
    final totalUpfront = _round2(safeFees + penaltyAmt);
    final breakEvenRatio =
        monthlySavings > 0.01 ? totalUpfront / monthlySavings : 0.0;
    final breakEven = (monthlySavings > 0.01 &&
            breakEvenRatio.isFinite &&
            breakEvenRatio < 1000000)
        ? breakEvenRatio.ceil()
        : 0;
    // BNM regulation: cash-out portion tenure capped at 10 years (120 months).
    final cashOutMo = safeCashOut > 0
        ? _round2(_monthlyReducingBalance(
            principal: safeCashOut,
            annualRatePct: safeRate,
            months: 120,
          ))
        : 0.0;

    return RefinanceEnhancedResult(
      baseNewMonthly: _round2(baseNew),
      monthlySavings: _round2(monthlySavings),
      lockInPenaltyAmount: penaltyAmt,
      totalUpfrontCosts: totalUpfront,
      breakEvenMonths: breakEven,
      cashOutMonthly10Yr: cashOutMo,
      combinedNewMonthly: _round2(baseNew + cashOutMo),
    );
  }

  /// Bundled lower rate + MRTA financed vs slightly higher unbundled rate + MLTA.
  static MrtaVsMltaResult calculateMrtaVsMlta({
    required double principal,
    required int tenureYears,
    required double bundledRatePct,
    required double mrtaFinanced,
    required double unbundledRatePct,
    required double annualMltaPremium,
  }) {
    final safePrin = principal.isFinite ? max(0.0, principal) : 0.0;
    final n = max(1, tenureYears) * 12;
    final safeMrta = mrtaFinanced.isFinite ? max(0.0, mrtaFinanced) : 0.0;
    final safeMltaYr =
        annualMltaPremium.isFinite ? max(0.0, annualMltaPremium) : 0.0;

    final bundledMo = _monthlyReducingBalance(
      principal: safePrin + safeMrta,
      annualRatePct: bundledRatePct,
      months: n,
    );
    final bundledTotal = _round2(bundledMo * n);

    final unbundledLoanMo = _monthlyReducingBalance(
      principal: safePrin,
      annualRatePct: unbundledRatePct,
      months: n,
    );
    final unbundledTotal = _round2(unbundledLoanMo * n + safeMltaYr * (n / 12.0));

    return MrtaVsMltaResult(
      bundledMonthly: _round2(bundledMo),
      bundledTotalCost: bundledTotal,
      unbundledMonthly: _round2(unbundledLoanMo + safeMltaYr / 12.0),
      unbundledTotalCost: unbundledTotal,
      unbundledAdvantage: _round2(bundledTotal - unbundledTotal),
    );
  }

  /// PTPTN Ujrah 1% early settlement (w/ optional govt discount) vs investing lump sum.
  static PtptnDecisionResult calculatePtptnDecision({
    required double balance,
    required int remainingYears,
    double discountPct = 0,
    double investReturnPct = 5.5,
  }) {
    final safeBal = balance.isFinite ? max(0.0, balance) : 0.0;
    final safeYears = max(1, min(remainingYears, 30));
    final n = safeYears * 12;
    final disc =
        (discountPct.isFinite ? discountPct : 0.0).clamp(0.0, 50.0) / 100.0;
    final safeRet =
        investReturnPct.isFinite ? investReturnPct.clamp(0.0, 20.0) : 5.5;

    final settlementToday = _round2(safeBal * (1.0 - disc));
    final discountSaved = _round2(safeBal - settlementToday);
    // Ujrah 1% flat administrative fee p.a.
    final totalScheduled = safeBal + safeBal * 0.01 * safeYears;
    final scheduledMo = _round2(totalScheduled / n);
    final rMo = safeRet / 100.0 / 12.0;

    // Equal budget comparison:
    // A (Settle early): spends settlementToday now, invests scheduledMo each month.
    // B (Keep 1% loan): invests settlementToday now, pays scheduledMo to PTPTN.
    double endA = 0.0;
    for (int m = 0; m < n; m++) {
      endA = endA * (1.0 + rMo) + scheduledMo;
    }
    final endB = settlementToday * pow(1.0 + rMo, n).toDouble();

    final a = _round2(endA);
    final b = _round2(endB);
    return PtptnDecisionResult(
      settlementToday: settlementToday,
      discountSaved: discountSaved,
      scheduledMonthly: scheduledMo,
      payOffEndWealth: a,
      investEndWealth: b,
      payOffAdvantage: _round2(a - b),
    );
  }

  /// Freelancer / Sole Prop Form B tax & CP500 bi-monthly instalment estimator.
  static FreelancerCp500Result calculateFreelancerCp500({
    required double annualRevenue,
    required double businessExpenses,
    double voluntaryEpf = 0,
    double extraReliefs = 0,
    MaritalTaxStatus maritalStatus = MaritalTaxStatus.single,
    int childrenCount = 0,
    int taxYear = 2026,
  }) {
    final safeRev = annualRevenue.isFinite ? max(0.0, annualRevenue) : 0.0;
    final safeExp =
        businessExpenses.isFinite ? max(0.0, businessExpenses) : 0.0;
    final netBiz = _round2(max(0.0, safeRev - safeExp));
    final epfRelief =
        min(voluntaryEpf.isFinite ? max(0.0, voluntaryEpf) : 0.0, epfTaxReliefCapMyr);
    final spouseRelief =
        maritalStatus == MaritalTaxStatus.marriedNonWorkingSpouse
            ? spouseReliefMyr
            : 0.0;
    final childRelief = max(0, childrenCount) * childReliefEachMyr;
    final safeExtra = extraReliefs.isFinite ? max(0.0, extraReliefs) : 0.0;
    final selfRelief = personalReliefForYear(taxYear);
    final chargeable = max(
      0.0,
      netBiz - epfRelief - selfRelief - spouseRelief - childRelief - safeExtra,
    );
    final taxInfo = computeMalaysiaTax(chargeable, taxYear: taxYear);
    return FreelancerCp500Result(
      netBusinessIncome: netBiz,
      chargeableIncome: _round2(chargeable),
      annualTax: taxInfo.taxPayable,
      biMonthlyCp500: _round2(taxInfo.taxPayable / 6.0),
      monthlyReserve: _round2(taxInfo.taxPayable / 12.0),
      marginalRatePct: taxInfo.marginalRatePct,
    );
  }

  /// Unit Trust sales charge + annual MER fee drag vs low-fee ETF/EPF/ASB.
  static UnitTrustDragResult calculateUnitTrustDrag({
    required double initialLumpSum,
    required double monthlyContribution,
    required int years,
    required double grossAnnualReturnPct,
    double salesChargePct = 5.0,
    double annualMerPct = 1.5,
    double lowFeeMerPct = 0.2,
  }) {
    final safeInit = initialLumpSum.isFinite ? max(0.0, initialLumpSum) : 0.0;
    final safeMo =
        monthlyContribution.isFinite ? max(0.0, monthlyContribution) : 0.0;
    final n = max(1, min(years, 45)) * 12;
    final safeGross =
        grossAnnualReturnPct.isFinite ? max(0.0, grossAnnualReturnPct) : 0.0;
    final safeSc = salesChargePct.isFinite ? salesChargePct : 5.0;
    final safeHighMer = annualMerPct.isFinite ? annualMerPct : 1.5;
    final safeLowMer = lowFeeMerPct.isFinite ? lowFeeMerPct : 0.2;
    final sc = safeSc.clamp(0.0, 10.0) / 100.0;
    final highNetR =
        max(0.0, safeGross - safeHighMer.clamp(0.0, 5.0)) / 100.0 / 12.0;
    final lowNetR =
        max(0.0, safeGross - safeLowMer.clamp(0.0, 5.0)) / 100.0 / 12.0;

    double high = safeInit * (1.0 - sc);
    double low = safeInit;
    for (int m = 0; m < n; m++) {
      high = high * (1.0 + highNetR) + safeMo * (1.0 - sc);
      low = low * (1.0 + lowNetR) + safeMo;
    }
    final h = _round2(high);
    final l = _round2(low);
    return UnitTrustDragResult(
      highFeeEndValue: h,
      lowFeeEndValue: l,
      feeDragTotal: _round2(max(0.0, l - h)),
    );
  }

  /// Blended effective annual rate for tiered promo FD / HYSA deposits.
  static BlendedFdResult calculateBlendedFd({
    required double totalDeposit,
    required double promoCap,
    required double promoRatePct,
    required double baseRatePct,
  }) {
    final safeTot = totalDeposit.isFinite ? max(0.0, totalDeposit) : 0.0;
    final safeCap = promoCap.isFinite ? max(0.0, promoCap) : 0.0;
    final safePromo = promoRatePct.isFinite ? max(0.0, promoRatePct) : 0.0;
    final safeBase = baseRatePct.isFinite ? max(0.0, baseRatePct) : 0.0;

    final promoPart = min(safeTot, safeCap);
    final basePart = max(0.0, safeTot - safeCap);
    final annInt =
        promoPart * (safePromo / 100.0) + basePart * (safeBase / 100.0);
    final blended = safeTot > 0 ? (annInt / safeTot) * 100.0 : 0.0;

    return BlendedFdResult(
      promoPortion: _round2(promoPart),
      basePortion: _round2(basePart),
      annualInterest: _round2(annInt),
      monthlyInterest: _round2(annInt / 12.0),
      blendedRatePct: _round2(blended),
    );
  }

  /// Statutory retrenchment / termination benefits (1980 Regulations)
  /// + PERKESO EIS Job Search Allowance (JSA) 6-month payout (RM6,000 ceiling).
  static RetrenchmentResult calculateRetrenchmentAndEis({
    required double monthlySalary,
    required double yearsOfService,
    double unusedLeaveDays = 0,
    double noticeMonths = 1,
  }) {
    final safeSal = monthlySalary.isFinite ? max(0.0, monthlySalary) : 0.0;
    final safeYos = yearsOfService.isFinite ? max(0.0, yearsOfService) : 0.0;
    final safeLeave = unusedLeaveDays.isFinite ? max(0.0, unusedLeaveDays) : 0.0;
    final safeNotice = noticeMonths.isFinite ? max(0.0, noticeMonths) : 0.0;

    final int daysPerYear;
    if (safeYos < 2.0) {
      daysPerYear = 10;
    } else if (safeYos < 5.0) {
      daysPerYear = 15;
    } else {
      daysPerYear = 20;
    }
    final dailyOrp = (safeSal * 12.0) / 365.0;
    final severance = _round2(dailyOrp * daysPerYear * safeYos);
    // Income Tax Act 1967 Schedule 6 Para 15: RM10,000 exempt per COMPLETED full year.
    final completedYears = safeYos.floor();
    final exemptionCap = completedYears * 10000.0;
    final exemptSev = _round2(min(severance, exemptionCap));
    final taxableSevExcess = _round2(max(0.0, severance - exemptionCap));
    final leaveCash = _round2(dailyOrp * safeLeave);
    final noticePay = _round2(safeSal * safeNotice);
    final total = _round2(severance + leaveCash + noticePay);

    final insuredWage = min(safeSal, 6000.0);
    const rates = [0.80, 0.50, 0.40, 0.40, 0.30, 0.30];
    final payouts = rates.map((r) => _round2(insuredWage * r)).toList();
    final eisTotal = _round2(payouts.fold<double>(0, (s, v) => s + v));

    return RetrenchmentResult(
      daysPerYear: daysPerYear,
      severancePay: severance,
      exemptSeveranceAmount: exemptSev,
      taxableSeveranceExcess: taxableSevExcess,
      leaveEncashment: leaveCash,
      noticePay: noticePay,
      totalPackage: total,
      isStatutoryCovered: safeSal <= 4000.0,
      eisMonthlyPayouts: payouts,
      eisTotal6Months: eisTotal,
    );
  }

  /// Married couple Separate vs Joint LHDN tax assessment + PRS/SSPN marginal savings.
  static JointTaxCompareResult calculateJointVsSeparateTax({
    required double yourAnnualGross,
    required double yourAnnualEpf,
    required double spouseAnnualGross,
    required double spouseAnnualEpf,
    int childrenCount = 0,
    double yourExtraRelief = 0,
    double spouseExtraRelief = 0,
    double prsContribution = 0,
    double sspnContribution = 0,
    int taxYear = 2026,
  }) {
    final yG = yourAnnualGross.isFinite ? max(0.0, yourAnnualGross) : 0.0;
    final yE = min(yourAnnualEpf.isFinite ? max(0.0, yourAnnualEpf) : 0.0, epfTaxReliefCapMyr);
    final sG = spouseAnnualGross.isFinite ? max(0.0, spouseAnnualGross) : 0.0;
    final sE = min(spouseAnnualEpf.isFinite ? max(0.0, spouseAnnualEpf) : 0.0, epfTaxReliefCapMyr);
    final childRel = max(0, childrenCount) * childReliefEachMyr;
    final yEx = yourExtraRelief.isFinite ? max(0.0, yourExtraRelief) : 0.0;
    final sEx = spouseExtraRelief.isFinite ? max(0.0, spouseExtraRelief) : 0.0;
    final selfRelief = personalReliefForYear(taxYear);

    final yourChargeable = max(0.0, yG - yE - selfRelief - childRel - yEx);
    final yourTaxInfo = computeMalaysiaTax(yourChargeable, taxYear: taxYear);
    final spouseChargeable = max(0.0, sG - sE - selfRelief - sEx);
    final spouseTax = sG > 0
        ? computeMalaysiaTax(spouseChargeable, taxYear: taxYear).taxPayable
        : 0.0;
    final sepTotal = _round2(yourTaxInfo.taxPayable + spouseTax);

    // Joint assessment: combines income, single RM4k EPF cap, RM9k/12k+RM4k spouse relief, RM800 rebate threshold
    final jointEpfCap = min(yE + sE, epfTaxReliefCapMyr);
    final jointChargeable = max(
      0.0,
      (yG + sG) - jointEpfCap - selfRelief - spouseReliefMyr - childRel - yEx - sEx,
    );
    final jointTax = computeMalaysiaTax(
      jointChargeable,
      isJointAssessment: true,
      taxYear: taxYear,
    ).taxPayable;

    final margRate = yourTaxInfo.marginalRatePct / 100.0;
    final prsCap = min(prsContribution.isFinite ? max(0.0, prsContribution) : 0.0, 3000.0);
    final sspnCap = min(sspnContribution.isFinite ? max(0.0, sspnContribution) : 0.0, 8000.0);

    return JointTaxCompareResult(
      separateTaxTotal: sepTotal,
      jointTaxTotal: jointTax,
      separateSavings: _round2(jointTax - sepTotal),
      prsTaxSaved: _round2(prsCap * margRate),
      sspnTaxSaved: _round2(sspnCap * margRate),
    );
  }

  /// Retirement drawdown runway starting at age 60 (monthly spend grows w/ inflation).
  static RetirementRunwayResult calculateRetirementRunway({
    required double startingBalance,
    required double initialMonthlySpend,
    double inflationPct = 3.0,
    double postRetireReturnPct = 5.0,
    int startAge = 60,
  }) {
    final safeBal = startingBalance.isFinite ? max(0.0, startingBalance) : 0.0;
    final safeSpend =
        initialMonthlySpend.isFinite ? max(0.0, initialMonthlySpend) : 0.0;
    final infR =
        (inflationPct.isFinite ? max(0.0, inflationPct) : 0.0) / 100.0;
    final retMo = (postRetireReturnPct.isFinite
            ? max(0.0, postRetireReturnPct)
            : 0.0) /
        100.0 /
        12.0;
    final safe4 = _round2((safeBal * 0.04) / 12.0);

    if (safeBal <= 0 || safeSpend <= 0) {
      return RetirementRunwayResult(
        safeMonthly4Pct: safe4,
        yearsLasted: 0,
        depletedAge: startAge,
        lastsFull50Yrs: false,
      );
    }

    double bal = safeBal;
    double spend = safeSpend;
    int months = 0;
    while (bal > 0 && months < 600) {
      months++;
      bal = bal * (1.0 + retMo) - spend;
      if (months % 12 == 0) {
        spend *= (1.0 + infR);
      }
    }
    final lastsFull = bal > 0 && months >= 600;
    final yrs = _round2(months / 12.0);
    return RetirementRunwayResult(
      safeMonthly4Pct: safe4,
      yearsLasted: yrs,
      depletedAge: (startAge + yrs).round(),
      lastsFull50Yrs: lastsFull,
    );
  }

  /// Compares Debt Snowball (lowest balance first) vs Debt Avalanche (highest APR first).
  static DebtPayoffComparison calculateDebtSnowballVsAvalanche({
    required List<DebtItemInput> debts,
    required double extraMonthlyBudget,
  }) {
    final active =
        debts.where((d) => d.balance.isFinite && d.balance > 0).toList();
    if (active.isEmpty) {
      return const DebtPayoffComparison(
        snowballMonths: 0,
        snowballTotalInterest: 0,
        avalancheMonths: 0,
        avalancheTotalInterest: 0,
        interestSavedByAvalanche: 0,
        firstSnowballTarget: '-',
        firstAvalancheTarget: '-',
      );
    }
    final safeExtra =
        extraMonthlyBudget.isFinite ? max(0.0, extraMonthlyBudget) : 0.0;

    ({int months, double interest, String firstTarget}) simulate(bool avalanche) {
      final order = List<DebtItemInput>.from(active)
        ..sort((a, b) {
          final aApr = a.aprPct.isFinite ? a.aprPct : 0.0;
          final bApr = b.aprPct.isFinite ? b.aprPct : 0.0;
          return avalanche
              ? bApr.compareTo(aApr)
              : a.balance.compareTo(b.balance);
        });
      final balances = order.map((d) => d.balance).toList();
      final rates = order
          .map((d) => (d.aprPct.isFinite ? max(0.0, d.aprPct) : 0.0) / 100.0 / 12.0)
          .toList();
      final mins = order
          .map((d) => d.minPayment.isFinite ? max(1.0, d.minPayment) : 1.0)
          .toList();

      double totalInt = 0.0;
      int months = 0;
      final totalBaseBudget =
          mins.fold<double>(0, (s, v) => s + v) + safeExtra;

      while (balances.any((b) => b > 0.01) && months < 600) {
        months++;
        double remainingBudget = totalBaseBudget;
        for (int i = 0; i < balances.length; i++) {
          if (balances[i] <= 0.01) continue;
          final interest = balances[i] * rates[i];
          totalInt += interest;
          balances[i] += interest;
          final pay = min(balances[i], mins[i]);
          balances[i] -= pay;
          remainingBudget -= pay;
        }
        // Apply all leftover / snowball budget to priority debt first
        for (int i = 0; i < balances.length && remainingBudget > 0.01; i++) {
          if (balances[i] <= 0.01) continue;
          final extraPay = min(balances[i], remainingBudget);
          balances[i] -= extraPay;
          remainingBudget -= extraPay;
        }
      }
      return (
        months: months,
        interest: _round2(totalInt),
        firstTarget: order.first.name,
      );
    }

    final snow = simulate(false);
    final aval = simulate(true);
    return DebtPayoffComparison(
      snowballMonths: snow.months,
      snowballTotalInterest: snow.interest,
      avalancheMonths: aval.months,
      avalancheTotalInterest: aval.interest,
      interestSavedByAvalanche: _round2(max(0.0, snow.interest - aval.interest)),
      firstSnowballTarget: snow.firstTarget,
      firstAvalancheTarget: aval.firstTarget,
    );
  }

  /// Emergency fund runway in months (and with optional PERKESO EIS 6-month buffer).
  static EmergencyFundResult calculateEmergencyFund({
    required double liquidCash,
    required double monthlyEssentialExpenses,
    double eisTotal6Mo = 0,
  }) {
    final safeCash = liquidCash.isFinite ? max(0.0, liquidCash) : 0.0;
    final safeExp = monthlyEssentialExpenses.isFinite
        ? max(0.0, monthlyEssentialExpenses)
        : 0.0;
    final safeEis = eisTotal6Mo.isFinite ? max(0.0, eisTotal6Mo) : 0.0;
    if (safeExp <= 0) {
      return const EmergencyFundResult(
        runwayMonths: 0,
        runwayWithEisMonths: 0,
        gap6Months: 0,
        gap12Months: 0,
      );
    }
    return EmergencyFundResult(
      runwayMonths: _round2(safeCash / safeExp),
      runwayWithEisMonths: _round2((safeCash + safeEis) / safeExp),
      gap6Months: _round2(max(0.0, safeExp * 6.0 - safeCash)),
      gap12Months: _round2(max(0.0, safeExp * 12.0 - safeCash)),
    );
  }

  /// LHDN Section 4(d) rental income tax (deducts loan interest ONLY, never principal).
  static RentalTaxResult calculateRentalTaxSection4d({
    required double effectiveAnnualRent,
    required double yr1InterestOnly,
    required double annualNonInterestCosts,
    required double marginalTaxRatePct,
  }) {
    final rent =
        effectiveAnnualRent.isFinite ? max(0.0, effectiveAnnualRent) : 0.0;
    final intDed = yr1InterestOnly.isFinite ? max(0.0, yr1InterestOnly) : 0.0;
    final other = annualNonInterestCosts.isFinite
        ? max(0.0, annualNonInterestCosts)
        : 0.0;
    final marg = marginalTaxRatePct.isFinite ? max(0.0, marginalTaxRatePct) : 0.0;

    final totDed = _round2(intDed + other);
    final taxable = _round2(max(0.0, rent - totDed));
    final estTax = _round2(taxable * (marg / 100.0));
    return RentalTaxResult(
      yr1InterestDeductible: _round2(intDed),
      totalDeductibleExpenses: totDed,
      taxableNetRental: taxable,
      estimatedRentalTax: estTax,
    );
  }

  /// Job offer Total Compensation (annual cash + employer EPF - commute) & hourly rate.
  static TotalCompOfferResult calculateTotalComp({
    required double monthlyBasic,
    double fixedMonths = 12,
    double variableBonusMonths = 0,
    double employerEpfPct = 12,
    double monthlyCommuteCost = 0,
    double weeklyHours = 40,
  }) {
    final safeBasic = monthlyBasic.isFinite ? max(0.0, monthlyBasic) : 0.0;
    final safeFixed = max(0.0, fixedMonths);
    final safeVar = max(0.0, variableBonusMonths);
    final safeErEpf = max(0.0, employerEpfPct) / 100.0;
    final safeComm =
        monthlyCommuteCost.isFinite ? max(0.0, monthlyCommuteCost) : 0.0;
    final safeHrs = weeklyHours.isFinite ? max(0.0, weeklyHours) : 0.0;

    final cash = _round2(safeBasic * (safeFixed + safeVar));
    final epf = _round2(safeBasic * 12.0 * safeErEpf);
    final comm = _round2(safeComm * 12.0);
    final adj = _round2(cash + epf - comm);
    final hourly = safeHrs > 0 ? _round2(adj / (safeHrs * 52.0)) : 0.0;

    return TotalCompOfferResult(
      annualCash: cash,
      annualEmployerEpf: epf,
      annualCommuteCost: comm,
      adjustedAnnualTotal: adj,
      effectiveHourlyRate: hourly,
    );
  }

  /// Singapore IRAS YA 2024-2026 tax & offline manual FX conversion to MYR
  /// for JB <-> SG cross-border commuters (non-PR work pass = no CPF).
  static SgCommuteResult calculateSgCommute({
    required double monthlySgdSalary,
    required double sgdToMyrRate,
    bool isTaxResident = true,
  }) {
    final safeSgd =
        monthlySgdSalary.isFinite ? max(0.0, monthlySgdSalary) : 0.0;
    final safeFx = sgdToMyrRate.isFinite ? max(0.0, sgdToMyrRate) : 0.0;
    final annualSgd = _round2(safeSgd * 12.0);
    if (annualSgd <= 0) {
      return const SgCommuteResult(
        annualSgdGross: 0,
        annualIrasTaxSgd: 0,
        monthlyTaxReserveSgd: 0,
        monthlyNetSgd: 0,
        monthlyNetMyr: 0,
      );
    }

    double taxSgd = 0.0;
    if (!isTaxResident) {
      // Non-resident employment income flat rate: 15% (or resident tax if higher, simplified 15%)
      taxSgd = annualSgd * 0.15;
    } else {
      const brackets = [
        (cap: 20000.0, rate: 0.00),
        (cap: 30000.0, rate: 0.02),
        (cap: 40000.0, rate: 0.035),
        (cap: 80000.0, rate: 0.07),
        (cap: 120000.0, rate: 0.115),
        (cap: 160000.0, rate: 0.15),
        (cap: 200000.0, rate: 0.18),
        (cap: 240000.0, rate: 0.19),
        (cap: 280000.0, rate: 0.195),
        (cap: 320000.0, rate: 0.20),
        (cap: 500000.0, rate: 0.22),
        (cap: 1000000.0, rate: 0.23),
        (cap: double.infinity, rate: 0.24),
      ];
      double prev = 0.0;
      for (final b in brackets) {
        if (annualSgd > prev) {
          taxSgd += (min(annualSgd, b.cap) - prev) * b.rate;
          prev = b.cap;
        } else {
          break;
        }
      }
    }

    final annTax = _round2(taxSgd);
    final moReserve = _round2(annTax / 12.0);
    final netSgd = _round2(max(0.0, safeSgd - moReserve));
    return SgCommuteResult(
      annualSgdGross: annualSgd,
      annualIrasTaxSgd: annTax,
      monthlyTaxReserveSgd: moReserve,
      monthlyNetSgd: netSgd,
      monthlyNetMyr: _round2(netSgd * safeFx),
    );
  }

  /// Employment Act 1955 Section 18A unpaid-leave / incomplete-month deduction
  /// vs common SME HR mistake dividing by 26 (which is only for OT / ORP).
  static ProrationResult calculateSection18aProration({
    required double monthlySalary,
    required int calendarDaysInMonth,
    required double unpaidLeaveDays,
  }) {
    final safeSal = monthlySalary.isFinite ? max(0.0, monthlySalary) : 0.0;
    final calDays = calendarDaysInMonth.clamp(28, 31);
    final safeLeave = unpaidLeaveDays.isFinite
        ? max(0.0, min(unpaidLeaveDays, calDays.toDouble()))
        : 0.0;
    final legalDed = _round2((safeSal / calDays) * safeLeave);
    final wrong26Ded = _round2((safeSal / 26.0) * safeLeave);
    return ProrationResult(
      legalDeduction: legalDed,
      legalNetPay: _round2(max(0.0, safeSal - legalDed)),
      wrong26Deduction: wrong26Ded,
      extraOverchargedBy26: _round2(max(0.0, wrong26Ded - legalDed)),
    );
  }

  /// Malaysia Tenancy Agreement Stamp Duty (Stamp Act 1949 Item 49(a),
  /// effective 1 Jan 2025 under Finance Act 2024: RM2,400 exemption abolished).
  static TenancyStampResult calculateTenancyStampDuty({
    required double monthlyRent,
    required int tenureYears,
    int duplicateCopies = 1,
  }) {
    final safeRent = monthlyRent.isFinite ? max(0.0, monthlyRent) : 0.0;
    final safeYears = max(1, tenureYears);
    final safeDups = max(0, duplicateCopies);
    final annualRent = _round2(safeRent * 12.0);

    final int rate;
    if (safeYears <= 1) {
      rate = 1;
    } else if (safeYears <= 3) {
      rate = 3;
    } else if (safeYears <= 5) {
      rate = 5;
    } else {
      rate = 7;
    }

    if (annualRent <= 0) {
      return TenancyStampResult(
        averageAnnualRent: 0,
        ratePer250: rate,
        originalDuty: 0,
        duplicateDuty: 0,
        totalDuty: 0,
      );
    }

    final rawBlocks = annualRent / 250.0;
    if (!rawBlocks.isFinite || rawBlocks <= 0 || rawBlocks > 1e12) {
      return TenancyStampResult(
        averageAnnualRent: annualRent,
        ratePer250: rate,
        originalDuty: 0,
        duplicateDuty: 0,
        totalDuty: 0,
      );
    }
    final blocks = rawBlocks.ceil();
    final rawDuty = blocks * rate.toDouble();
    final original = _round2(max(10.0, rawDuty));
    final dup = _round2(safeDups * 10.0);
    return TenancyStampResult(
      averageAnnualRent: annualRent,
      ratePer250: rate,
      originalDuty: original,
      duplicateDuty: dup,
      totalDuty: _round2(original + dup),
    );
  }

  /// JPJ 2026 Peninsular Malaysia BEV/EV Road Tax by motor output (kW).
  static EvRoadTaxResult calculateEvRoadTax2026({required double motorKw}) {
    final kw = motorKw.isFinite ? motorKw.clamp(0.0, 5000.0) : 0.0;
    if (kw <= 0) {
      return const EvRoadTaxResult(groupCode: 'A', annualRoadTax: 0);
    }
    if (kw <= 100.0) {
      final blocksAbove50 = kw > 50.0 ? ((kw - 50.0) / 10.0).ceil() : 0;
      return EvRoadTaxResult(
        groupCode: 'A',
        annualRoadTax: _round2(20.0 + blocksAbove50 * 10.0),
      );
    }
    const tiers = [
      (code: 'B', startKw: 100.0, endKw: 210.0, base: 80.0, step: 20.0),
      (code: 'C', startKw: 210.0, endKw: 310.0, base: 305.0, step: 30.0),
      (code: 'D', startKw: 310.0, endKw: 410.0, base: 615.0, step: 50.0),
      (code: 'E', startKw: 410.0, endKw: 510.0, base: 1140.0, step: 100.0),
      (code: 'F', startKw: 510.0, endKw: 610.0, base: 2165.0, step: 150.0),
      (code: 'G', startKw: 610.0, endKw: 710.0, base: 3690.0, step: 200.0),
      (code: 'H', startKw: 710.0, endKw: 810.0, base: 5715.0, step: 250.0),
      (code: 'I', startKw: 810.0, endKw: 910.0, base: 8240.0, step: 300.0),
      (code: 'J', startKw: 910.0, endKw: 1010.0, base: 11265.0, step: 350.0),
    ];
    for (final t in tiers) {
      if (kw <= t.endKw) {
        final blockIdx = max(0, ((kw - t.startKw) / 10.0).ceil() - 1);
        return EvRoadTaxResult(
          groupCode: t.code,
          annualRoadTax: _round2(t.base + blockIdx * t.step),
        );
      }
    }
    final extraBlocks = ((kw - 1010.0) / 10.0).ceil();
    return EvRoadTaxResult(
      groupCode: 'K',
      annualRoadTax: _round2(14415.0 + extraBlocks * 500.0),
      isCustomHypercar: true,
    );
  }

  /// Malaysia car insurance NCD claim vs pay-cash decision over next 3 renewals.
  static NcdDecisionResult calculateNcdClaimDecision({
    required double baseAnnualPremium,
    required double currentNcdPct,
    required double repairBill,
  }) {
    final base = baseAnnualPremium.isFinite ? max(0.0, baseAnnualPremium) : 0.0;
    final repair = repairBill.isFinite ? max(0.0, repairBill) : 0.0;
    const ladder = [0.0, 25.0, 30.0, 38.33, 45.0, 55.0];
    int curIdx = 0;
    double bestDiff = double.infinity;
    for (int i = 0; i < ladder.length; i++) {
      final d = (ladder[i] - currentNcdPct).abs();
      if (d < bestDiff) {
        bestDiff = d;
        curIdx = i;
      }
    }

    final currentPrem = _round2(base * (1.0 - ladder[curIdx] / 100.0));
    final nextAfterClaim = _round2(base); // Resets to 0% NCD

    double keepCost3 = 0.0;
    double claimCost3 = 0.0;
    for (int y = 0; y < 3; y++) {
      final keepNcd = ladder[min(ladder.length - 1, curIdx + y)];
      final resetNcd = ladder[min(ladder.length - 1, y)];
      keepCost3 += base * (1.0 - keepNcd / 100.0);
      claimCost3 += base * (1.0 - resetNcd / 100.0);
    }
    final extra3 = _round2(max(0.0, claimCost3 - keepCost3));

    return NcdDecisionResult(
      currentAnnualPremium: currentPrem,
      nextYearPremiumAfterClaim: nextAfterClaim,
      extraCost3Years: extra3,
      payCashRecommended: repair > 0 && repair <= extra3,
    );
  }

  /// Islamic home financing (Tawarruq / BBA) contract Selling Price at ceiling rate
  /// vs current applicable rate total repayment (difference = projected Ibra' rebate).
  static IslamicSellingPriceResult calculateIslamicSellingPrice({
    required double principal,
    required double applicableRatePct,
    required double ceilingRatePct,
    required int tenureYears,
  }) {
    final safePrin = principal.isFinite ? max(0.0, principal) : 0.0;
    final safeYears = max(1, tenureYears);
    final months = safeYears * 12;
    final ceilRate = ceilingRatePct.isFinite
        ? max(applicableRatePct, ceilingRatePct)
        : applicableRatePct;
    final ceilMo = _monthlyReducingBalance(
      principal: safePrin,
      annualRatePct: ceilRate,
      months: months,
    );
    final appMo = _monthlyReducingBalance(
      principal: safePrin,
      annualRatePct: applicableRatePct,
      months: months,
    );
    final sellingPrice = _round2(ceilMo * months);
    final appTotal = _round2(appMo * months);
    return IslamicSellingPriceResult(
      sellingPrice: sellingPrice,
      ceilingMonthly: _round2(ceilMo),
      maxProjectedIbraRebate: _round2(max(0.0, sellingPrice - appTotal)),
    );
  }

  /// ASBF (ASB Financing) vs equal-monthly-cash manual DCA over [holdYears].
  /// Surrender value equals cumulative loan principal repaid at year [holdYears].
  static AsbfComparisonResult calculateAsbfVsDca({
    required double loanAmount,
    required double financingRatePct,
    required int tenureYears,
    required double dividendRatePct,
    required int holdYears,
  }) {
    final safeLoan = loanAmount.isFinite ? max(0.0, loanAmount) : 0.0;
    final safeTenure = max(1, tenureYears);
    final safeHold = holdYears.clamp(1, safeTenure);
    final holdMonths = safeHold * 12;
    final safeFinRate = financingRatePct.isFinite ? max(0.0, financingRatePct) : 0.0;
    final safeDivRate = dividendRatePct.isFinite ? max(0.0, dividendRatePct) : 0.0;

    final moInst = _monthlyReducingBalance(
      principal: safeLoan,
      annualRatePct: safeFinRate,
      months: safeTenure * 12,
    );
    final rLoan = (safeFinRate / 100.0) / 12.0;
    double bal = safeLoan;
    for (int m = 0; m < holdMonths; m++) {
      final interest = bal * rLoan;
      final principalPaid = max(0.0, moInst - interest);
      bal = max(0.0, bal - principalPaid);
    }
    final surrenderValue = max(0.0, safeLoan - bal);
    final totalPaid = moInst * holdMonths;

    final divRate = safeDivRate / 100.0;
    final totalDividends = safeLoan * (pow(1.0 + divRate, safeHold).toDouble() - 1.0);
    final asbfNetProfit = totalDividends + surrenderValue - totalPaid;

    // Equal monthly cash DCA invested into ASB compounding at effective annual dividendRatePct.
    final rDivMo = divRate > 0 ? pow(1.0 + divRate, 1.0 / 12.0).toDouble() - 1.0 : 0.0;
    double dcaEnd = 0.0;
    for (int m = 0; m < holdMonths; m++) {
      dcaEnd = (dcaEnd + moInst) * (1.0 + rDivMo);
    }
    final dcaNetProfit = dcaEnd - totalPaid;

    return AsbfComparisonResult(
      monthlyInstalment: _round2(moInst),
      totalPaid: _round2(totalPaid),
      totalDividends: _round2(totalDividends),
      surrenderValue: _round2(surrenderValue),
      asbfNetProfit: _round2(asbfNetProfit),
      dcaEndValue: _round2(dcaEnd),
      dcaNetProfit: _round2(dcaNetProfit),
      asbfAdvantage: _round2(asbfNetProfit - dcaNetProfit),
    );
  }

  /// KWSP Akaun Sejahtera (Account 2) housing purchase withdrawal formula:
  /// min((SPA Price - Loan Principal) + 10% of SPA Price, Account 2 Balance).
  static EpfHousingWithdrawalResult calculateEpfHousingWithdrawal({
    required double purchasePrice,
    required double loanPrincipal,
    required double akaunSejahteraBalance,
    double? totalCashNeeded,
  }) {
    final safePrice = purchasePrice.isFinite ? max(0.0, purchasePrice) : 0.0;
    final safeLoan = loanPrincipal.isFinite
        ? loanPrincipal.clamp(0.0, safePrice)
        : 0.0;
    final safeBal = akaunSejahteraBalance.isFinite
        ? max(0.0, akaunSejahteraBalance)
        : 0.0;
    final formulaCap = max(0.0, (safePrice - safeLoan) + 0.10 * safePrice);
    final maxEligible = min(formulaCap, safeBal);
    final cashBasis = (totalCashNeeded != null && totalCashNeeded.isFinite)
        ? max(0.0, totalCashNeeded)
        : max(0.0, safePrice - safeLoan);
    final remaining = max(0.0, cashBasis - maxEligible);

    return EpfHousingWithdrawalResult(
      formulaCap: _round2(formulaCap),
      maxEligible: _round2(maxEligible),
      remainingCashAfterEpf: _round2(remaining),
    );
  }

  /// BUDI95 RON95 petrol (300L/mo quota @ RM1.99/L) vs EV charging break-even.
  static Budi95VsEvResult calculateBudi95VsEv({
    required double monthlyKm,
    required double iceKmPerL,
    required double petrolPricePerL,
    required double evKwhPer100km,
    required double chargeRatePerKwh,
    double evPricePremium = 0.0,
  }) {
    final safeKm = monthlyKm.isFinite ? max(0.0, monthlyKm) : 0.0;
    final safeIceEff = (iceKmPerL.isFinite && iceKmPerL > 0) ? iceKmPerL : 1.0;
    final safePetrol = petrolPricePerL.isFinite ? max(0.0, petrolPricePerL) : 0.0;
    final safeEvEff = evKwhPer100km.isFinite ? max(0.0, evKwhPer100km) : 0.0;
    final safeTariff = chargeRatePerKwh.isFinite ? max(0.0, chargeRatePerKwh) : 0.0;
    final safePremium = evPricePremium.isFinite ? max(0.0, evPricePremium) : 0.0;

    final litres = safeKm / safeIceEff;
    final iceCost = litres * safePetrol;
    final evCost = (safeKm / 100.0) * safeEvEff * safeTariff;
    final savings = iceCost - evCost;
    final breakEven = (safePremium > 0 && savings > 0)
        ? safePremium / (savings * 12.0)
        : 0.0;

    return Budi95VsEvResult(
      monthlyLitres: _round2(litres),
      exceedsBudi95Quota: litres > 300.0,
      monthlyIceCost: _round2(iceCost),
      monthlyEvCost: _round2(evCost),
      monthlySavings: _round2(savings),
      breakEvenYears: _round2(breakEven),
    );
  }

  /// Malaysia Employment Act 1955 Section 60E statutory minimum leave tiers.
  static StatutoryLeaveTier getStatutoryLeaveTier(double yearsOfService) {
    final yos = yearsOfService.isFinite ? max(0.0, yearsOfService) : 0.0;
    if (yos < 2.0) {
      return const StatutoryLeaveTier(
        annualDays: 8,
        sickDays: 14,
        hospitalisationDays: 60,
      );
    } else if (yos < 5.0) {
      return const StatutoryLeaveTier(
        annualDays: 12,
        sickDays: 18,
        hospitalisationDays: 60,
      );
    }
    return const StatutoryLeaveTier(
      annualDays: 16,
      sickDays: 22,
      hospitalisationDays: 60,
    );
  }

  /// Actual tax saved by claiming [extraRelief] (relief != cash refund!).
  static ReliefSavingsResult calculateReliefTaxSavings({
    required double baseChargeableIncome,
    required double extraRelief,
    double zakatRebateMyr = 0.0,
    int taxYear = 2026,
  }) {
    final baseCi = baseChargeableIncome.isFinite
        ? max(0.0, baseChargeableIncome)
        : 0.0;
    final safeRelief = extraRelief.isFinite ? max(0.0, extraRelief) : 0.0;
    final afterCi = max(0.0, baseCi - safeRelief);
    final tBefore = computeMalaysiaTax(
      baseCi,
      zakatRebateMyr: zakatRebateMyr,
      taxYear: taxYear,
    ).taxPayable;
    final tAfter = computeMalaysiaTax(
      afterCi,
      zakatRebateMyr: zakatRebateMyr,
      taxYear: taxYear,
    ).taxPayable;
    final saved = _round2(max(0.0, tBefore - tAfter));
    final pct = safeRelief > 0 ? _round2((saved / safeRelief) * 100.0) : 0.0;
    return ReliefSavingsResult(
      totalExtraRelief: _round2(safeRelief),
      taxWithoutRelief: tBefore,
      taxWithRelief: tAfter,
      actualTaxSaved: saved,
      effectiveSavingPct: pct,
    );
  }

  /// Couple / household shared expense split: 50/50 vs proportional to net income.
  static HouseholdSplitResult calculateHouseholdSplit({
    required double yourNet,
    required double partnerNet,
    required double sharedBills,
  }) {
    final y = yourNet.isFinite ? max(0.0, yourNet) : 0.0;
    final pt = partnerNet.isFinite ? max(0.0, partnerNet) : 0.0;
    final bills = sharedBills.isFinite ? max(0.0, sharedBills) : 0.0;
    final totalInc = y + pt;
    final equal = bills / 2.0;
    final propRatio = totalInc > 0 ? (y / totalInc) : 0.5;
    final yProp = bills * propRatio;
    final ptProp = bills - yProp;
    return HouseholdSplitResult(
      sharedBills: _round2(bills),
      equalEach: _round2(equal),
      yourEqualLeft: _round2(y - equal),
      partnerEqualLeft: _round2(pt - equal),
      yourPropShare: _round2(yProp),
      partnerPropShare: _round2(ptProp),
      yourPropPct: _round2(propRatio * 100.0),
      yourPropLeft: _round2(y - yProp),
      partnerPropLeft: _round2(pt - ptProp),
    );
  }

  /// Top-down "Pay Yourself First" payday bucket planner.
  static PaydayBucketsResult calculatePaydayBuckets({
    required double netMonthly,
    required double needsPct,
    required double wantsPct,
  }) {
    final net = netMonthly.isFinite ? max(0.0, netMonthly) : 0.0;
    final nPct = needsPct.isFinite ? needsPct.clamp(0.0, 100.0) : 50.0;
    final wPct =
        wantsPct.isFinite ? wantsPct.clamp(0.0, 100.0 - nPct) : 30.0;
    final sPct = max(0.0, 100.0 - nPct - wPct);
    return PaydayBucketsResult(
      netMonthly: _round2(net),
      needsAmt: _round2(net * nPct / 100.0),
      wantsAmt: _round2(net * wPct / 100.0),
      savingsAmt: _round2(net * sPct / 100.0),
    );
  }

  /// Medical card annual repricing inflation shock vs co-payment/deductible savings.
  static MedicalRepricingResult calculateMedicalRepricing({
    required double currentMonthlyPremium,
    required double annualInflationPct,
    required int years,
    double coPayDiscountPct = 0.0,
    double deductibleAmount = 0.0,
  }) {
    final curMo = currentMonthlyPremium.isFinite
        ? max(0.0, currentMonthlyPremium)
        : 0.0;
    final inf = annualInflationPct.isFinite
        ? annualInflationPct.clamp(0.0, 40.0) / 100.0
        : 0.10;
    final yrs = years.clamp(1, 35);
    final disc = coPayDiscountPct.isFinite
        ? coPayDiscountPct.clamp(0.0, 70.0) / 100.0
        : 0.0;
    final ded = deductibleAmount.isFinite ? max(0.0, deductibleAmount) : 0.0;

    double totalFull = 0.0;
    double moY = curMo;
    for (int y = 0; y < yrs; y++) {
      totalFull += moY * 12.0;
      moY *= (1.0 + inf);
    }
    final endMo = curMo * pow(1.0 + inf, yrs).toDouble();
    final y5Mo = curMo * pow(1.0 + inf, 5).toDouble();
    final y10Mo = curMo * pow(1.0 + inf, 10).toDouble();
    final totalDisc = totalFull * (1.0 - disc);
    return MedicalRepricingResult(
      year5Monthly: _round2(y5Mo),
      year10Monthly: _round2(y10Mo),
      endMonthly: _round2(endMo),
      totalPaidFull: _round2(totalFull),
      totalPaidDiscounted: _round2(totalDisc),
      premiumSavedTotal: _round2(max(0.0, totalFull - totalDisc)),
      recommendedDeductibleFund: _round2(ded),
    );
  }

  /// Side-by-side: withdraw [lumpSum] from EPF Acc 2 to prepay mortgage principal
  /// vs leaving it compounded in EPF for [remainingYears].
  static EpfVsMortgageResult calculateEpfVsMortgage({
    required double lumpSum,
    required double loanPrincipal,
    required double mortgageRatePct,
    required int remainingYears,
    required double epfDividendPct,
  }) {
    final w = lumpSum.isFinite ? max(0.0, lumpSum) : 0.0;
    final p = loanPrincipal.isFinite ? max(0.0, loanPrincipal) : 0.0;
    final effectiveW = min(w, p > 0 ? p : w);
    final yrs = max(1, remainingYears);
    final months = yrs * 12;
    final rLoan = (mortgageRatePct.isFinite ? max(0.0, mortgageRatePct) : 0.0) /
        100.0 /
        12.0;
    final div =
        (epfDividendPct.isFinite ? max(0.0, epfDividendPct) : 5.5) / 100.0;

    // Total interest saved by reducing remaining mortgage principal by effectiveW (keeping term constant or amortizing).
    double interestSaved = 0.0;
    if (p > 0 && effectiveW > 0 && rLoan > 0) {
      final baseMo = _monthlyReducingBalance(
        principal: p,
        annualRatePct: max(0.0, mortgageRatePct),
        months: months,
      );
      final newP = max(0.0, p - effectiveW);
      double baseBal = p;
      double baseInt = 0.0;
      for (int m = 0; m < months && baseBal > 0; m++) {
        final i = baseBal * rLoan;
        baseInt += i;
        baseBal = max(0.0, baseBal - max(0.0, baseMo - i));
      }
      double newBal = newP;
      double newInt = 0.0;
      for (int m = 0; m < months && newBal > 0; m++) {
        final i = newBal * rLoan;
        newInt += i;
        newBal = max(0.0, newBal - max(0.0, baseMo - i));
      }
      interestSaved = max(0.0, baseInt - newInt);
    }

    final epfEnd = effectiveW * pow(1.0 + div, yrs).toDouble();
    final epfGain = max(0.0, epfEnd - effectiveW);
    return EpfVsMortgageResult(
      withdrawalAmount: _round2(effectiveW),
      mortgageInterestSaved: _round2(interestSaved),
      epfCompoundedEndValue: _round2(epfEnd),
      epfOpportunityCost: _round2(epfGain),
      keepEpfAdvantage: _round2(epfGain - interestSaved),
    );
  }

  /// Voluntary resignation: notice shortfall buyout owed vs unused annual leave encashment.
  static ResignationBuyoutResult calculateResignationBuyout({
    required double monthlySalary,
    required double shortfallDays,
    required double unusedLeaveDays,
    int calendarDaysInMonth = 30,
  }) {
    final sal = monthlySalary.isFinite ? max(0.0, monthlySalary) : 0.0;
    final shortD = shortfallDays.isFinite ? max(0.0, shortfallDays) : 0.0;
    final leaveD = unusedLeaveDays.isFinite ? max(0.0, unusedLeaveDays) : 0.0;
    final calD = calendarDaysInMonth.clamp(28, 31);
    final orp26 = sal / 26.0;
    final sec18aDaily = sal / calD;
    final buyoutOwed = sec18aDaily * shortD;
    final leaveCash = orp26 * leaveD;
    return ResignationBuyoutResult(
      dailyRateUsed: _round2(orp26),
      buyoutOwed: _round2(buyoutOwed),
      leaveEncashment: _round2(leaveCash),
      netSettlement: _round2(leaveCash - buyoutOwed),
    );
  }

  /// Malaysia HDA late vacant possession delivery LAD (10% p.a. daily).
  /// Tribunal for Homebuyer Claims handles claims up to RM50,000.
  static HdaLadResult calculateHdaLad({
    required double spaPrice,
    required int lateDays,
  }) {
    final safePrice = spaPrice.isFinite ? max(0.0, spaPrice) : 0.0;
    final days = max(0, lateDays);
    final daily = safePrice * 0.10 / 365.0;
    final total = daily * days;
    return HdaLadResult(
      ladAmount: _round2(total),
      dailyRate: _round2(daily),
      withinTribunalCap: total <= 50000.0,
    );
  }

  /// PIAM standard car insurance Betterment schedule for new original parts (5–10+ yrs)
  /// plus optional windscreen add-on premium (~15% of insured glass sum).
  static BettermentResult calculateBettermentAndWindscreen({
    required int carAgeYears,
    required double newPartsCost,
    double windscreenSumInsured = 0.0,
  }) {
    final age = max(0, carAgeYears);
    final parts = newPartsCost.isFinite ? max(0.0, newPartsCost) : 0.0;
    final glass =
        windscreenSumInsured.isFinite ? max(0.0, windscreenSumInsured) : 0.0;
    final double pct = switch (age) {
      < 5 => 0.0,
      5 => 15.0,
      6 => 20.0,
      7 => 25.0,
      8 => 30.0,
      9 => 35.0,
      _ => 40.0,
    };
    final outOfPocket = parts * (pct / 100.0);
    return BettermentResult(
      bettermentPct: pct,
      outOfPocketParts: _round2(outOfPocket),
      insurerPartsShare: _round2(max(0.0, parts - outOfPocket)),
      windscreenAddonPremium: _round2(glass * 0.15),
    );
  }

  /// Bursa Malaysia listed-share trading cost & round-trip break-even price move.
  /// Per Bursa Malaysia: share brokerage & clearing fees are EXEMPT from 8% SST.
  static BursaTradeCostResult calculateBursaTradeCost({
    required double tradeValue,
    required double brokerageRatePct,
    required double minBrokerageMyr,
    double platformFeeMyr = 0.0,
  }) {
    final val = tradeValue.isFinite ? max(0.0, tradeValue) : 0.0;
    final rate = brokerageRatePct.isFinite ? max(0.0, brokerageRatePct) : 0.0;
    final minBrok = minBrokerageMyr.isFinite ? max(0.0, minBrokerageMyr) : 0.0;
    final plat = platformFeeMyr.isFinite ? max(0.0, platformFeeMyr) : 0.0;

    if (val <= 0) {
      return const BursaTradeCostResult(
        brokerageFee: 0,
        platformFee: 0,
        clearingFee: 0,
        stampDuty: 0,
        totalOneWayFee: 0,
        roundTripFee: 0,
        feeDragPctOneWay: 0,
        breakEvenMovePct: 0,
      );
    }

    final brokerage = max(minBrok, val * (rate / 100.0));
    final clearing = min(1000.0, val * 0.0003);
    final stamp = min(1000.0, (val / 1000.0).ceilToDouble());
    final oneWay = brokerage + plat + clearing + stamp;
    final roundTrip = oneWay * 2.0;

    return BursaTradeCostResult(
      brokerageFee: _round2(brokerage),
      platformFee: _round2(plat),
      clearingFee: _round2(clearing),
      stampDuty: _round2(stamp),
      totalOneWayFee: _round2(oneWay),
      roundTripFee: _round2(roundTrip),
      feeDragPctOneWay: _round2((oneWay / val) * 100.0),
      breakEvenMovePct: _round2((roundTrip / val) * 100.0),
    );
  }

  /// Credit card cashback cap trap check & annual RM25 SST per activated card.
  static CashbackCapResult calculateCashbackCapTrap({
    required double monthlySpend,
    required double advertisedRatePct,
    required double monthlyCapMyr,
    required int activatedCardCount,
  }) {
    final spend = monthlySpend.isFinite ? max(0.0, monthlySpend) : 0.0;
    final rate = advertisedRatePct.isFinite ? max(0.0, advertisedRatePct) : 0.0;
    final cap = monthlyCapMyr.isFinite ? max(0.0, monthlyCapMyr) : 0.0;
    final cards = max(0, activatedCardCount);

    final raw = spend * (rate / 100.0);
    final actual = cap > 0 ? min(raw, cap) : raw;
    final wasted = max(0.0, raw - actual);
    final effPct = spend > 0 ? (actual / spend) * 100.0 : 0.0;
    return CashbackCapResult(
      rawCashback: _round2(raw),
      actualCashback: _round2(actual),
      wastedByCap: _round2(wasted),
      effectiveRatePct: _round2(effPct),
      annualSstCost: _round2(cards * 25.0),
    );
  }

  /// Zakat Pendapatan 2.5% estimate against editable state Nisab (1:1 LHDN rebate).
  static ZakatEstimateResult calculateZakatPendapatan({
    required double annualGross,
    required double stateNisabMyr,
  }) {
    final gross = annualGross.isFinite ? max(0.0, annualGross) : 0.0;
    final nisab = stateNisabMyr.isFinite ? max(0.0, stateNisabMyr) : 29000.0;
    final meets = gross >= nisab && gross > 0;
    final annual = meets ? gross * 0.025 : 0.0;
    return ZakatEstimateResult(
      meetsNisab: meets,
      annualZakat: _round2(annual),
      monthlyPzb: _round2(annual / 12.0),
    );
  }

  /// Reverse OT hours needed to earn [targetExtraMonthly] under EA 1955 ÷26 rule.
  static OtGoalResult calculateOtHoursForGoal({
    required double monthlyBasic,
    required double targetExtraMonthly,
    double dailyHours = 8.0,
  }) {
    final basic = monthlyBasic.isFinite ? max(0.0, monthlyBasic) : 0.0;
    final goal =
        targetExtraMonthly.isFinite ? max(0.0, targetExtraMonthly) : 0.0;
    final dHrs = (dailyHours.isFinite && dailyHours > 0)
        ? dailyHours.clamp(1.0, 12.0)
        : 8.0;
    final hrp = (basic / 26.0) / dHrs;
    final r15 = hrp * 1.5;
    final r20 = hrp * 2.0;
    return OtGoalResult(
      hourlyRate15x: _round2(r15),
      hourlyRate20x: _round2(r20),
      hoursNeeded15x: r15 > 0 ? _round2(goal / r15) : 0.0,
      hoursNeeded20x: r20 > 0 ? _round2(goal / r20) : 0.0,
      belowMinimumWage1700: basic > 0 && basic < 1700.0,
    );
  }

  /// JPJ private individual saloon ICE road tax (Peninsular exact formula;
  /// East MY exact 1001–1600cc rates & flagged approx above 1600cc).
  static IceRoadTaxResult calculateIceRoadTax({
    required int engineCc,
    bool isEastMalaysia = false,
  }) {
    final cc = max(0, engineCc);
    if (cc <= 0) {
      return const IceRoadTaxResult(annualRoadTax: 0);
    }
    double penTax;
    if (cc <= 1000) {
      penTax = 20.0;
    } else if (cc <= 1200) {
      penTax = 55.0;
    } else if (cc <= 1400) {
      penTax = 70.0;
    } else if (cc <= 1600) {
      penTax = 90.0;
    } else if (cc <= 1800) {
      penTax = 200.0 + (cc - 1600) * 0.40;
    } else if (cc <= 2000) {
      penTax = 280.0 + (cc - 1800) * 0.50;
    } else if (cc <= 2500) {
      penTax = 380.0 + (cc - 2000) * 1.00;
    } else if (cc <= 3000) {
      penTax = 880.0 + (cc - 2500) * 2.50;
    } else {
      penTax = 2130.0 + (cc - 3000) * 4.50;
    }

    if (!isEastMalaysia) {
      return IceRoadTaxResult(annualRoadTax: _round2(penTax));
    }

    double emTax;
    if (cc <= 1000) {
      emTax = 20.0;
    } else if (cc <= 1200) {
      emTax = 44.0;
    } else if (cc <= 1400) {
      emTax = 56.0;
    } else if (cc <= 1600) {
      emTax = 72.0;
    } else {
      emTax = penTax * 0.80; // Approx for East MY >1600cc
    }
    return IceRoadTaxResult(
      annualRoadTax: _round2(emTax),
      isEastMalaysiaApprox: cc > 1600,
    );
  }

  /// US-domiciled ETF (30% dividend WHT) vs Irish-domiciled UCITS (15% WHT)
  /// plus Rule of 72 doubling years and USD 60k US estate tax threshold check.
  static EtfWhtResult calculateEtfWhtComparison({
    required double portfolioMyr,
    required double dividendYieldPct,
    required double totalAnnualReturnPct,
    required int years,
    double myrPerUsd = 4.40,
  }) {
    final p = portfolioMyr.isFinite ? max(0.0, portfolioMyr) : 0.0;
    final div = dividendYieldPct.isFinite
        ? dividendYieldPct.clamp(0.0, 20.0) / 100.0
        : 0.015;
    final tot = totalAnnualReturnPct.isFinite
        ? totalAnnualReturnPct.clamp(0.0, 30.0) / 100.0
        : 0.08;
    final yrs = years.clamp(1, 50);
    final fx = (myrPerUsd.isFinite && myrPerUsd > 0) ? myrPerUsd : 4.40;

    final growth = max(0.0, tot - div);
    final rUs = growth + div * 0.70;
    final rIr = growth + div * 0.85;
    final endUs = p * pow(1.0 + rUs, yrs).toDouble();
    final endIr = p * pow(1.0 + rIr, yrs).toDouble();
    final totPct = tot * 100.0;
    final rule72 = totPct > 0 ? 72.0 / totPct : 0.0;
    return EtfWhtResult(
      endValueUs30: _round2(endUs),
      endValueIrish15: _round2(endIr),
      taxDragSavedByIrish: _round2(max(0.0, endIr - endUs)),
      ruleOf72DoublingYears: _round2(rule72),
      exceedsUsEstateTax60k: (p / fx) > 60000.0,
    );
  }

  /// M-REIT tax comparison: old 10% final WHT (expired 31 Dec 2025) vs
  /// YA 2026 LHDN Practice Note No. 2/2026 (0–30% progressive resident / 30% non-resident).
  static MreitTaxResult calculateMreitTax2026({
    required double portfolioMyr,
    required double grossYieldPct,
    required double effectiveTaxRatePct,
  }) {
    final p = portfolioMyr.isFinite ? max(0.0, portfolioMyr) : 0.0;
    final y = grossYieldPct.isFinite ? max(0.0, grossYieldPct) : 0.0;
    final t =
        effectiveTaxRatePct.isFinite ? effectiveTaxRatePct.clamp(0.0, 30.0) : 0.0;
    final grossDist = p * (y / 100.0);
    final oldNet = grossDist * 0.90;
    final newNet = grossDist * (1.0 - t / 100.0);
    return MreitTaxResult(
      grossAnnualDist: _round2(grossDist),
      oldNet10Pct: _round2(oldNet),
      newNetMarginal: _round2(newNet),
      oldYieldPct: _round2(y * 0.90),
      newYieldPct: _round2(y * (1.0 - t / 100.0)),
      annualDiff: _round2(newNet - oldNet),
    );
  }

  /// CTOS / CCRIS credit card utilization check (<=30% target before loan apps).
  static CreditUtilizationResult calculateCreditUtilization({
    required double monthEndBalance,
    required double totalCreditLimit,
  }) {
    final bal = monthEndBalance.isFinite ? max(0.0, monthEndBalance) : 0.0;
    final lim = totalCreditLimit.isFinite ? max(0.0, totalCreditLimit) : 0.0;
    if (lim <= 0) {
      return const CreditUtilizationResult(
        utilizationPct: 0,
        payDownTo30Pct: 0,
        tier: 'good',
      );
    }
    final utilPct = (bal / lim) * 100.0;
    final target = lim * 0.30;
    final payDown = max(0.0, bal - target);
    final tier = utilPct <= 30.0 ? 'good' : (utilPct <= 70.0 ? 'warn' : 'high');
    return CreditUtilizationResult(
      utilizationPct: _round2(utilPct),
      payDownTo30Pct: _round2(payDown),
      tier: tier,
    );
  }

  /// 5-year car Total Cost of Ownership (depreciation + est. 5-yr loan interest + running costs).
  static CarTcoResult calculateCarTco5Yr({
    required double carPrice,
    required double totalLoanInterest,
    required int loanTenureYears,
    required double monthlyRunningCost,
    required double resalePctAt5Yr,
  }) {
    final price = carPrice.isFinite ? max(0.0, carPrice) : 0.0;
    final intTot = totalLoanInterest.isFinite ? max(0.0, totalLoanInterest) : 0.0;
    final yrs = max(1, loanTenureYears);
    final runMo =
        monthlyRunningCost.isFinite ? max(0.0, monthlyRunningCost) : 0.0;
    final resPct =
        resalePctAt5Yr.isFinite ? resalePctAt5Yr.clamp(0.0, 100.0) : 55.0;

    final resale = price * (resPct / 100.0);
    final dep5 = max(0.0, price - resale);
    final int5 = intTot * (min(5, yrs) / yrs);
    final run5 = runMo * 60.0;
    final trueMo = (dep5 + int5 + run5) / 60.0;
    return CarTcoResult(
      estimatedResale5Yr: _round2(resale),
      depreciation5Yr: _round2(dep5),
      interest5YrEst: _round2(int5),
      running5Yr: _round2(run5),
      trueMonthlyTco: _round2(trueMo),
    );
  }

  static double _round2(double value) =>
      value.isFinite ? (value * 100.0).roundToDouble() / 100.0 : 0.0;
}
