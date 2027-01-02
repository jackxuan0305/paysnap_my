enum EpfScheme {
  standard11, // Local <60 yrs: 11%
  voluntary12, // Voluntary increased: 12%
  voluntary13, // Voluntary increased: 13%
  foreign2, // Non-citizen mandatory (Oct 2025): 2% EE + 2% ER
  senior0, // 60+ yrs: 0% employee (optional)
  senior5_5, // 60+ yrs / optional: 5.5%
  custom,
}

enum MaritalTaxStatus {
  single,
  marriedWorkingSpouse,
  marriedNonWorkingSpouse, // Adds RM4,000 spouse relief
}

enum DsrRiskLevel {
  low, // <= 30% (Green)
  moderate, // 31% - 60% (Amber)
  high, // > 60% (Red)
}

enum LoanType {
  homeLoan, // Reducing Balance
  carLoan, // Hire Purchase (Flat Rate or 2026 Reducing Balance)
}

enum CarLoanMethod {
  flatRate, // Traditional Hire Purchase flat rate / Rule of 78
  reducingBalance2026, // Hire Purchase (Amendment) Act 2026 reducing balance
}

enum DownPaymentMode {
  percent,
  amount,
}

enum SalaryCalcMode {
  grossToNet,
  netToGross,
}

class SalaryInput {
  final double monthlyGross;
  final double monthlyBonusOrAllowance; // EPF/SOCSO-able fixed allowance
  final double monthlyExemptAllowance; // Reimbursements / EPF & PCB exempt
  final double previousGrossMonthly; // Optional: for Raise Reality Check
  final double oneOffBonusAmount; // Optional: 13th month / annual bonus preview
  final EpfScheme epfScheme;
  final double customEpfRatePct;
  final bool isAge60OrAbove;
  final MaritalTaxStatus maritalStatus;
  final int childrenCount;
  final double monthlyZakat; // Optional monthly PZB (1:1 tax rebate)
  final double annualExtraTaxRelief; // Optional annual reliefs (lifestyle, medical, etc.)
  final bool isTaxResident; // False = Non-resident 30% flat tax (no reliefs)
  final int taxYear; // 2026 (default) or 2027 (Budget 2027)
  final bool includeLindung24Jam; // Voluntary local (RM150 relief in YA 2027) or mandatory foreign 0.75%

  const SalaryInput({
    this.monthlyGross = 5000,
    this.monthlyBonusOrAllowance = 0,
    this.monthlyExemptAllowance = 0,
    this.previousGrossMonthly = 0,
    this.oneOffBonusAmount = 0,
    this.epfScheme = EpfScheme.standard11,
    this.customEpfRatePct = 11.0,
    this.isAge60OrAbove = false,
    this.maritalStatus = MaritalTaxStatus.single,
    this.childrenCount = 0,
    this.monthlyZakat = 0,
    this.annualExtraTaxRelief = 0,
    this.isTaxResident = true,
    this.taxYear = 2026,
    this.includeLindung24Jam = false,
  });

  /// Statutory-liable monthly gross (basic + EPF-able fixed allowance).
  double get totalMonthlyGross =>
      (monthlyGross < 0 ? 0 : monthlyGross) +
      (monthlyBonusOrAllowance < 0 ? 0 : monthlyBonusOrAllowance);

  double get safeExemptAllowance =>
      monthlyExemptAllowance < 0 ? 0 : monthlyExemptAllowance;

  double get employeeEpfRatePct {
    if (epfScheme == EpfScheme.foreign2) return 2.0;
    if (isAge60OrAbove && epfScheme == EpfScheme.standard11) return 0.0;
    return switch (epfScheme) {
      EpfScheme.standard11 => 11.0,
      EpfScheme.voluntary12 => 12.0,
      EpfScheme.voluntary13 => 13.0,
      EpfScheme.foreign2 => 2.0,
      EpfScheme.senior0 => 0.0,
      EpfScheme.senior5_5 => 5.5,
      EpfScheme.custom => customEpfRatePct.clamp(0.0, 50.0),
    };
  }

  SalaryInput copyWith({
    double? monthlyGross,
    double? monthlyBonusOrAllowance,
    double? monthlyExemptAllowance,
    double? previousGrossMonthly,
    double? oneOffBonusAmount,
    EpfScheme? epfScheme,
    double? customEpfRatePct,
    bool? isAge60OrAbove,
    MaritalTaxStatus? maritalStatus,
    int? childrenCount,
    double? monthlyZakat,
    double? annualExtraTaxRelief,
    bool? isTaxResident,
    int? taxYear,
    bool? includeLindung24Jam,
  }) {
    return SalaryInput(
      monthlyGross: monthlyGross ?? this.monthlyGross,
      monthlyBonusOrAllowance:
          monthlyBonusOrAllowance ?? this.monthlyBonusOrAllowance,
      monthlyExemptAllowance:
          monthlyExemptAllowance ?? this.monthlyExemptAllowance,
      previousGrossMonthly: previousGrossMonthly ?? this.previousGrossMonthly,
      oneOffBonusAmount: oneOffBonusAmount ?? this.oneOffBonusAmount,
      epfScheme: epfScheme ?? this.epfScheme,
      customEpfRatePct: customEpfRatePct ?? this.customEpfRatePct,
      isAge60OrAbove: isAge60OrAbove ?? this.isAge60OrAbove,
      maritalStatus: maritalStatus ?? this.maritalStatus,
      childrenCount: childrenCount ?? this.childrenCount,
      monthlyZakat: monthlyZakat ?? this.monthlyZakat,
      annualExtraTaxRelief: annualExtraTaxRelief ?? this.annualExtraTaxRelief,
      isTaxResident: isTaxResident ?? this.isTaxResident,
      taxYear: taxYear ?? this.taxYear,
      includeLindung24Jam: includeLindung24Jam ?? this.includeLindung24Jam,
    );
  }
}

class EpfAccountSplit {
  final double totalMonthlyEpf; // Employee + Employer
  final double persaraan75; // Account 1 (75%) or 100% Akaun Emas when 60+
  final double sejahtera15; // Account 2 (15%)
  final double fleksibel10; // Account 3 (10%)
  final bool isAkaunEmas; // True when age 60+ (all contributions go to Akaun Emas)

  const EpfAccountSplit({
    required this.totalMonthlyEpf,
    required this.persaraan75,
    required this.sejahtera15,
    required this.fleksibel10,
    this.isAkaunEmas = false,
  });
}

class BonusMonthResult {
  final double bonusGross;
  final double bonusEpfEmployee;
  final double bonusEpfEmployer;
  final double bonusPcb; // Additional Remuneration incremental tax
  final double bonusNet;
  final double totalMonthNet; // Regular monthly net + net bonus

  const BonusMonthResult({
    required this.bonusGross,
    required this.bonusEpfEmployee,
    required this.bonusEpfEmployer,
    required this.bonusPcb,
    required this.bonusNet,
    required this.totalMonthNet,
  });
}

class RaiseComparison {
  final double previousGross;
  final double grossDiffMonthly;
  final double grossPctChange;
  final double netDiffMonthly;
  final double netDiffAnnual;
  final bool beatsInflation; // >= 3.0% benchmark

  const RaiseComparison({
    required this.previousGross,
    required this.grossDiffMonthly,
    required this.grossPctChange,
    required this.netDiffMonthly,
    required this.netDiffAnnual,
    required this.beatsInflation,
  });
}

class SalaryResult {
  final double grossMonthly; // Statutory-liable gross
  final double exemptAllowance; // Non-statutory reimbursement/allowance
  final double epfEmployee;
  final double epfEmployeeRatePct;
  final double socsoEmployee;
  final double eisEmployee;
  final double lindung24JamEmployee;
  final double pcbMonthly;
  final double totalDeductions;
  final double netMonthly; // Take-home incl. exempt allowance

  // Employer bonus contribution info
  final double epfEmployer;
  final double epfEmployerRatePct;
  final double socsoEmployer;
  final double eisEmployer;
  final double totalEmployerBonus;

  // Tax details (for transparency)
  final double annualGross;
  final double annualChargeableIncome;
  final double annualTaxEstimated;
  final double marginalTaxRatePct;
  final double effectiveTaxRatePct;
  final bool isTaxResident;
  final double residentRefundAnnual;
  final double residentMonthlyDelta;
  final double zakatMonthly;
  final double annualZakatRebate;
  final double annualExtraTaxRelief;
  final double lindung24JamRelief;
  final int taxYear;

  final RaiseComparison? raiseComparison;
  final EpfAccountSplit epfAccountSplit;
  final BonusMonthResult? bonusMonth;

  const SalaryResult({
    required this.grossMonthly,
    this.exemptAllowance = 0,
    required this.epfEmployee,
    required this.epfEmployeeRatePct,
    required this.socsoEmployee,
    required this.eisEmployee,
    this.lindung24JamEmployee = 0,
    required this.pcbMonthly,
    required this.totalDeductions,
    required this.netMonthly,
    required this.epfEmployer,
    required this.epfEmployerRatePct,
    required this.socsoEmployer,
    required this.eisEmployer,
    required this.totalEmployerBonus,
    required this.annualGross,
    required this.annualChargeableIncome,
    required this.annualTaxEstimated,
    required this.marginalTaxRatePct,
    this.effectiveTaxRatePct = 0,
    this.isTaxResident = true,
    this.residentRefundAnnual = 0,
    this.residentMonthlyDelta = 0,
    this.zakatMonthly = 0,
    this.annualZakatRebate = 0,
    this.annualExtraTaxRelief = 0,
    this.lindung24JamRelief = 0,
    this.taxYear = 2026,
    this.raiseComparison,
    this.epfAccountSplit = const EpfAccountSplit(
      totalMonthlyEpf: 0,
      persaraan75: 0,
      sejahtera15: 0,
      fleksibel10: 0,
    ),
    this.bonusMonth,
  });

  double get totalCostToEmployer =>
      grossMonthly + exemptAllowance + totalEmployerBonus;
}

class DsrInput {
  final double netMonthlyIncome;
  final double variableIncomeMonthly; // Commission / bonus / freelance avg
  final double variableHaircutPct; // Bank recognition % (e.g. 50-100%)
  final bool isJointApplication;
  final double spouseNetIncome;
  final double spouseCommitments;
  final double housingLoan;
  final double carLoan;
  final double personalLoan;
  final double ptptn;
  final double creditCardBalance; // Bank estimates 5% min payment
  final double microDebt; // BNPL / SPayLater / ASB Financing monthly commitment
  final double maxDsrThresholdPct; // Default 65%
  final double refHomeRatePct; // Reference rate for reverse mortgage estimate
  final int refHomeYears; // Reference tenure for reverse mortgage estimate

  const DsrInput({
    this.netMonthlyIncome = 0,
    this.variableIncomeMonthly = 0,
    this.variableHaircutPct = 70.0,
    this.isJointApplication = false,
    this.spouseNetIncome = 0,
    this.spouseCommitments = 0,
    this.housingLoan = 0,
    this.carLoan = 0,
    this.personalLoan = 0,
    this.ptptn = 0,
    this.creditCardBalance = 0,
    this.microDebt = 0,
    this.maxDsrThresholdPct = 65.0,
    this.refHomeRatePct = 4.2,
    this.refHomeYears = 35,
  });

  static double _nonNegFinite(double v) => v.isFinite && v > 0 ? v : 0.0;

  double get recognizedVariableIncome =>
      _nonNegFinite(variableIncomeMonthly) *
      ((variableHaircutPct.isFinite ? variableHaircutPct : 0.0)
              .clamp(0.0, 100.0) /
          100.0);

  double get safeSpouseNet =>
      isJointApplication ? _nonNegFinite(spouseNetIncome) : 0.0;

  double get safeSpouseCommitments =>
      isJointApplication ? _nonNegFinite(spouseCommitments) : 0.0;

  double get effectiveNetIncome =>
      _nonNegFinite(netMonthlyIncome) +
      recognizedVariableIncome +
      safeSpouseNet;

  double get creditCardMinPayment => _nonNegFinite(creditCardBalance) * 0.05;

  double get totalCommitments =>
      _nonNegFinite(housingLoan) +
      _nonNegFinite(carLoan) +
      _nonNegFinite(personalLoan) +
      _nonNegFinite(ptptn) +
      creditCardMinPayment +
      _nonNegFinite(microDebt) +
      safeSpouseCommitments;

  DsrInput copyWith({
    double? netMonthlyIncome,
    double? variableIncomeMonthly,
    double? variableHaircutPct,
    bool? isJointApplication,
    double? spouseNetIncome,
    double? spouseCommitments,
    double? housingLoan,
    double? carLoan,
    double? personalLoan,
    double? ptptn,
    double? creditCardBalance,
    double? microDebt,
    double? maxDsrThresholdPct,
    double? refHomeRatePct,
    int? refHomeYears,
  }) {
    return DsrInput(
      netMonthlyIncome: netMonthlyIncome ?? this.netMonthlyIncome,
      variableIncomeMonthly:
          variableIncomeMonthly ?? this.variableIncomeMonthly,
      variableHaircutPct: variableHaircutPct ?? this.variableHaircutPct,
      isJointApplication: isJointApplication ?? this.isJointApplication,
      spouseNetIncome: spouseNetIncome ?? this.spouseNetIncome,
      spouseCommitments: spouseCommitments ?? this.spouseCommitments,
      housingLoan: housingLoan ?? this.housingLoan,
      carLoan: carLoan ?? this.carLoan,
      personalLoan: personalLoan ?? this.personalLoan,
      ptptn: ptptn ?? this.ptptn,
      creditCardBalance: creditCardBalance ?? this.creditCardBalance,
      microDebt: microDebt ?? this.microDebt,
      maxDsrThresholdPct: maxDsrThresholdPct ?? this.maxDsrThresholdPct,
      refHomeRatePct: refHomeRatePct ?? this.refHomeRatePct,
      refHomeYears: refHomeYears ?? this.refHomeYears,
    );
  }
}

class OprStressPoint {
  final double deltaRatePct;
  final double stressedRatePct;
  final double extraMonthlyPayment;
  final double stressedDsrPct;

  const OprStressPoint({
    required this.deltaRatePct,
    required this.stressedRatePct,
    required this.extraMonthlyPayment,
    required this.stressedDsrPct,
  });
}

class DsrResult {
  final double netMonthlyIncome;
  final double recognizedVariableIncome;
  final double spouseNetIncome;
  final double spouseCommitments;
  final bool isJointApplication;
  final double effectiveNetIncome;
  final double creditCardMinPayment;
  final double totalCommitments;
  final double dsrPct;
  final DsrRiskLevel riskLevel;
  final double maxDsrThresholdPct;
  final double remainingCapacityMonthly;
  final double estimatedMaxHomeLoan;
  final double oprStressPrincipal;
  final List<OprStressPoint> oprStressPoints;

  const DsrResult({
    required this.netMonthlyIncome,
    required this.recognizedVariableIncome,
    this.spouseNetIncome = 0,
    this.spouseCommitments = 0,
    this.isJointApplication = false,
    required this.effectiveNetIncome,
    required this.creditCardMinPayment,
    required this.totalCommitments,
    required this.dsrPct,
    required this.riskLevel,
    required this.maxDsrThresholdPct,
    required this.remainingCapacityMonthly,
    required this.estimatedMaxHomeLoan,
    this.oprStressPrincipal = 0,
    required this.oprStressPoints,
  });
}

class HomeUpfrontCost {
  final double downPayment;
  final double motStampDuty;
  final double loanStampDuty;
  final double spaLegalFee;
  final double loanLegalFee;
  final double legalSst8Pct;
  final double valuationFee;
  final double disbursementFee;
  final bool firstTimeExemptApplied;
  final bool firstTimePartialExemptApplied;
  final double stampDutySavedByFtb;
  final bool nonCitizenRateApplied;
  final double localEquivalentMot;

  const HomeUpfrontCost({
    required this.downPayment,
    required this.motStampDuty,
    required this.loanStampDuty,
    required this.spaLegalFee,
    required this.loanLegalFee,
    this.legalSst8Pct = 0,
    this.valuationFee = 0,
    this.disbursementFee = 0,
    required this.firstTimeExemptApplied,
    this.firstTimePartialExemptApplied = false,
    this.stampDutySavedByFtb = 0,
    this.nonCitizenRateApplied = false,
    this.localEquivalentMot = 0,
  });

  double get totalStampAndLegal =>
      motStampDuty +
      loanStampDuty +
      spaLegalFee +
      loanLegalFee +
      legalSst8Pct +
      valuationFee +
      disbursementFee;

  double get totalCashNeeded => downPayment + totalStampAndLegal;
}

class OvertimeResult {
  final double ordinaryRatePerDay;
  final double hourlyRate;
  final double normalPay;
  final double restDayPay;
  final double publicHolidayPay;
  final double totalOvertimePay;
  final bool isStatutoryCovered; // Employment Act 1955 <= RM4,000

  const OvertimeResult({
    required this.ordinaryRatePerDay,
    required this.hourlyRate,
    required this.normalPay,
    required this.restDayPay,
    required this.publicHolidayPay,
    required this.totalOvertimePay,
    required this.isStatutoryCovered,
  });
}

class EpfProjection {
  final double dividendRatePct;
  final double projected10Yrs;
  final double projected20Yrs;
  final double withdrawalAmount;
  final double opportunityCost20Yrs;

  const EpfProjection({
    required this.dividendRatePct,
    required this.projected10Yrs,
    required this.projected20Yrs,
    required this.withdrawalAmount,
    required this.opportunityCost20Yrs,
  });
}

class RpgtResult {
  final double grossGain;
  final double chargeableGain;
  final double ratePct;
  final double estimatedTax;
  final double lifetimeExemptionAmount;

  const RpgtResult({
    required this.grossGain,
    required this.chargeableGain,
    required this.ratePct,
    required this.estimatedTax,
    required this.lifetimeExemptionAmount,
  });
}

class Tp3SimulationResult {
  final int remainingMonths;
  final double actualAnnualGross;
  final double actualAnnualTax;
  final double pcbWithoutTp3Monthly;
  final double pcbWithTp3Monthly;
  final double yearEndDeltaWithoutTp3; // <0 = refund, >0 = balance payable

  const Tp3SimulationResult({
    required this.remainingMonths,
    required this.actualAnnualGross,
    required this.actualAnnualTax,
    required this.pcbWithoutTp3Monthly,
    required this.pcbWithTp3Monthly,
    required this.yearEndDeltaWithoutTp3,
  });
}

class SdnBhdSplitResult {
  final double annualSalary;
  final double employerEpf;
  final double companyTaxableProfit;
  final double corporateTax;
  final double singleTierDividend;
  final double dividendTax2Pct; // YA 2025: 2% above RM100k dividend
  final double personalTax;
  final double employeeEpf;
  final double totalTaxLeakage;
  final double effectiveCombinedTaxPct;
  final double optimalMonthlySalary;
  final double optimalTaxLeakage;

  const SdnBhdSplitResult({
    required this.annualSalary,
    required this.employerEpf,
    required this.companyTaxableProfit,
    required this.corporateTax,
    required this.singleTierDividend,
    required this.dividendTax2Pct,
    required this.personalTax,
    required this.employeeEpf,
    required this.totalTaxLeakage,
    required this.effectiveCombinedTaxPct,
    required this.optimalMonthlySalary,
    required this.optimalTaxLeakage,
  });
}

class CardDebtTrapResult {
  final int minPayMonths;
  final double minPayTotalInterest;
  final bool hitMaxCap;
  final double btUpfrontFee;
  final double btMonthlyPayment;
  final double btEffectiveRatePct;
  final double btSavingsVsMin;
  final double plTotalInterest;
  final double plSavingsVsMin;

  const CardDebtTrapResult({
    required this.minPayMonths,
    required this.minPayTotalInterest,
    required this.hitMaxCap,
    required this.btUpfrontFee,
    required this.btMonthlyPayment,
    required this.btEffectiveRatePct,
    required this.btSavingsVsMin,
    required this.plTotalInterest,
    required this.plSavingsVsMin,
  });
}

class RentVsBuyResult {
  final int horizonYears;
  final double ownerTrueMonthlyYear1;
  final double buyerEquity;
  final double renterNetWorth;
  final double buyAdvantage; // >0 buy wins, <0 rent wins

  const RentVsBuyResult({
    required this.horizonYears,
    required this.ownerTrueMonthlyYear1,
    required this.buyerEquity,
    required this.renterNetWorth,
    required this.buyAdvantage,
  });
}

class ProgressiveStage {
  final int stage;
  final String labelKey;
  final int cumulativePct;
  final double disbursedAmount;
  final double monthlyInterest;

  const ProgressiveStage({
    required this.stage,
    required this.labelKey,
    required this.cumulativePct,
    required this.disbursedAmount,
    required this.monthlyInterest,
  });
}

class ProgressiveInterestResult {
  final List<ProgressiveStage> stages;
  final double peakMonthlyInterest;
  final double peakCombinedWithRent;
  final double totalPreVpInterest;

  const ProgressiveInterestResult({
    required this.stages,
    required this.peakMonthlyInterest,
    required this.peakCombinedWithRent,
    required this.totalPreVpInterest,
  });
}

class PayVsInvestResult {
  final double investReturnPct;
  final double payDownEndWealth;
  final double investEndWealth;
  final double investAdvantage; // >0 invest wins, <0 pay down wins
  final double interestSavedByPayDown;
  final double yearsSavedByPayDown;

  const PayVsInvestResult({
    required this.investReturnPct,
    required this.payDownEndWealth,
    required this.investEndWealth,
    required this.investAdvantage,
    required this.interestSavedByPayDown,
    required this.yearsSavedByPayDown,
  });
}

class RentalYieldResult {
  final double grossAnnualRent;
  final double effectiveAnnualRent;
  final double annualHoldingCosts;
  final double grossYieldPct;
  final double netYieldPct;
  final double monthlyNetCashFlow;
  final double breakEvenMonthlyRent;

  const RentalYieldResult({
    required this.grossAnnualRent,
    required this.effectiveAnnualRent,
    required this.annualHoldingCosts,
    required this.grossYieldPct,
    required this.netYieldPct,
    required this.monthlyNetCashFlow,
    required this.breakEvenMonthlyRent,
  });
}

enum KwspRiaTier { below, basic, adequate, enhanced }

class KwspRiaResult {
  final double ageBenchmark2026;
  final bool isOnTrack2026;
  final double gapAtAge2026; // >0 ahead, <0 behind
  final double projectedAt60;
  final KwspRiaTier tierReached;
  final double iSaraanMatchAnnual;

  const KwspRiaResult({
    required this.ageBenchmark2026,
    required this.isOnTrack2026,
    required this.gapAtAge2026,
    required this.projectedAt60,
    required this.tierReached,
    required this.iSaraanMatchAnnual,
  });
}

class RefinanceEnhancedResult {
  final double baseNewMonthly;
  final double monthlySavings;
  final double lockInPenaltyAmount;
  final double totalUpfrontCosts;
  final int breakEvenMonths;
  final double cashOutMonthly10Yr;
  final double combinedNewMonthly;

  const RefinanceEnhancedResult({
    required this.baseNewMonthly,
    required this.monthlySavings,
    required this.lockInPenaltyAmount,
    required this.totalUpfrontCosts,
    required this.breakEvenMonths,
    required this.cashOutMonthly10Yr,
    required this.combinedNewMonthly,
  });
}

class MrtaVsMltaResult {
  final double bundledMonthly;
  final double bundledTotalCost;
  final double unbundledMonthly;
  final double unbundledTotalCost;
  final double unbundledAdvantage; // >0 MLTA/unbundled cheaper, <0 MRTA cheaper

  const MrtaVsMltaResult({
    required this.bundledMonthly,
    required this.bundledTotalCost,
    required this.unbundledMonthly,
    required this.unbundledTotalCost,
    required this.unbundledAdvantage,
  });
}

class PtptnDecisionResult {
  final double settlementToday;
  final double discountSaved;
  final double scheduledMonthly;
  final double payOffEndWealth;
  final double investEndWealth;
  final double payOffAdvantage; // >0 settle early wins, <0 invest wins

  const PtptnDecisionResult({
    required this.settlementToday,
    required this.discountSaved,
    required this.scheduledMonthly,
    required this.payOffEndWealth,
    required this.investEndWealth,
    required this.payOffAdvantage,
  });
}

class FreelancerCp500Result {
  final double netBusinessIncome;
  final double chargeableIncome;
  final double annualTax;
  final double biMonthlyCp500;
  final double monthlyReserve;
  final double marginalRatePct;

  const FreelancerCp500Result({
    required this.netBusinessIncome,
    required this.chargeableIncome,
    required this.annualTax,
    required this.biMonthlyCp500,
    required this.monthlyReserve,
    required this.marginalRatePct,
  });
}

class UnitTrustDragResult {
  final double highFeeEndValue;
  final double lowFeeEndValue;
  final double feeDragTotal;

  const UnitTrustDragResult({
    required this.highFeeEndValue,
    required this.lowFeeEndValue,
    required this.feeDragTotal,
  });
}

class BlendedFdResult {
  final double promoPortion;
  final double basePortion;
  final double annualInterest;
  final double monthlyInterest;
  final double blendedRatePct;

  const BlendedFdResult({
    required this.promoPortion,
    required this.basePortion,
    required this.annualInterest,
    required this.monthlyInterest,
    required this.blendedRatePct,
  });
}

class RetrenchmentResult {
  final int daysPerYear;
  final double severancePay;
  final double exemptSeveranceAmount; // RM10,000 * completed full years
  final double taxableSeveranceExcess;
  final double leaveEncashment;
  final double noticePay;
  final double totalPackage;
  final bool isStatutoryCovered; // Basic <= RM4,000
  final List<double> eisMonthlyPayouts; // 6 months JSA
  final double eisTotal6Months;

  const RetrenchmentResult({
    required this.daysPerYear,
    required this.severancePay,
    this.exemptSeveranceAmount = 0,
    this.taxableSeveranceExcess = 0,
    required this.leaveEncashment,
    required this.noticePay,
    required this.totalPackage,
    required this.isStatutoryCovered,
    required this.eisMonthlyPayouts,
    required this.eisTotal6Months,
  });
}

class JointTaxCompareResult {
  final double separateTaxTotal;
  final double jointTaxTotal;
  final double separateSavings; // >0 separate cheaper, <0 joint cheaper
  final double prsTaxSaved;
  final double sspnTaxSaved;

  const JointTaxCompareResult({
    required this.separateTaxTotal,
    required this.jointTaxTotal,
    required this.separateSavings,
    required this.prsTaxSaved,
    required this.sspnTaxSaved,
  });
}

class RetirementRunwayResult {
  final double safeMonthly4Pct;
  final double yearsLasted;
  final int depletedAge;
  final bool lastsFull50Yrs;

  const RetirementRunwayResult({
    required this.safeMonthly4Pct,
    required this.yearsLasted,
    required this.depletedAge,
    required this.lastsFull50Yrs,
  });
}

class DebtItemInput {
  final String name;
  final double balance;
  final double aprPct;
  final double minPayment;

  const DebtItemInput({
    required this.name,
    required this.balance,
    required this.aprPct,
    required this.minPayment,
  });
}

class DebtPayoffComparison {
  final int snowballMonths;
  final double snowballTotalInterest;
  final int avalancheMonths;
  final double avalancheTotalInterest;
  final double interestSavedByAvalanche;
  final String firstSnowballTarget;
  final String firstAvalancheTarget;

  const DebtPayoffComparison({
    required this.snowballMonths,
    required this.snowballTotalInterest,
    required this.avalancheMonths,
    required this.avalancheTotalInterest,
    required this.interestSavedByAvalanche,
    required this.firstSnowballTarget,
    required this.firstAvalancheTarget,
  });
}

class EmergencyFundResult {
  final double runwayMonths;
  final double runwayWithEisMonths;
  final double gap6Months;
  final double gap12Months;

  const EmergencyFundResult({
    required this.runwayMonths,
    required this.runwayWithEisMonths,
    required this.gap6Months,
    required this.gap12Months,
  });
}

class RentalTaxResult {
  final double yr1InterestDeductible;
  final double totalDeductibleExpenses;
  final double taxableNetRental;
  final double estimatedRentalTax;

  const RentalTaxResult({
    required this.yr1InterestDeductible,
    required this.totalDeductibleExpenses,
    required this.taxableNetRental,
    required this.estimatedRentalTax,
  });
}

class TotalCompOfferResult {
  final double annualCash;
  final double annualEmployerEpf;
  final double annualCommuteCost;
  final double adjustedAnnualTotal;
  final double effectiveHourlyRate;

  const TotalCompOfferResult({
    required this.annualCash,
    required this.annualEmployerEpf,
    required this.annualCommuteCost,
    required this.adjustedAnnualTotal,
    required this.effectiveHourlyRate,
  });
}

class SgCommuteResult {
  final double annualSgdGross;
  final double annualIrasTaxSgd;
  final double monthlyTaxReserveSgd;
  final double monthlyNetSgd;
  final double monthlyNetMyr;

  const SgCommuteResult({
    required this.annualSgdGross,
    required this.annualIrasTaxSgd,
    required this.monthlyTaxReserveSgd,
    required this.monthlyNetSgd,
    required this.monthlyNetMyr,
  });
}

class ProrationResult {
  final double legalDeduction; // Section 18A: monthly / calendarDays * leaveDays
  final double legalNetPay;
  final double wrong26Deduction; // Common SME HR error: monthly / 26 * leaveDays
  final double extraOverchargedBy26; // >0 means employee loses extra money

  const ProrationResult({
    required this.legalDeduction,
    required this.legalNetPay,
    required this.wrong26Deduction,
    required this.extraOverchargedBy26,
  });
}

class TenancyStampResult {
  final double averageAnnualRent;
  final int ratePer250; // RM1, RM3, RM5, RM7 (Stamp Act 1949 Item 49(a), 2025+)
  final double originalDuty; // Minimum RM10, NO RM2,400 exemption
  final double duplicateDuty; // RM10 per extra copy
  final double totalDuty;

  const TenancyStampResult({
    required this.averageAnnualRent,
    required this.ratePer250,
    required this.originalDuty,
    required this.duplicateDuty,
    required this.totalDuty,
  });
}

class EvRoadTaxResult {
  final String groupCode; // A..K
  final double annualRoadTax;
  final bool isCustomHypercar;

  const EvRoadTaxResult({
    required this.groupCode,
    required this.annualRoadTax,
    this.isCustomHypercar = false,
  });
}

class NcdDecisionResult {
  final double currentAnnualPremium;
  final double nextYearPremiumAfterClaim;
  final double extraCost3Years;
  final bool payCashRecommended;

  const NcdDecisionResult({
    required this.currentAnnualPremium,
    required this.nextYearPremiumAfterClaim,
    required this.extraCost3Years,
    required this.payCashRecommended,
  });
}

class IslamicSellingPriceResult {
  final double sellingPrice;
  final double ceilingMonthly;
  final double maxProjectedIbraRebate;

  const IslamicSellingPriceResult({
    required this.sellingPrice,
    required this.ceilingMonthly,
    required this.maxProjectedIbraRebate,
  });
}

class AsbfComparisonResult {
  final double monthlyInstalment;
  final double totalPaid;
  final double totalDividends;
  final double surrenderValue;
  final double asbfNetProfit;
  final double dcaEndValue;
  final double dcaNetProfit;
  final double asbfAdvantage;

  const AsbfComparisonResult({
    required this.monthlyInstalment,
    required this.totalPaid,
    required this.totalDividends,
    required this.surrenderValue,
    required this.asbfNetProfit,
    required this.dcaEndValue,
    required this.dcaNetProfit,
    required this.asbfAdvantage,
  });
}

class EpfHousingWithdrawalResult {
  final double formulaCap;
  final double maxEligible;
  final double remainingCashAfterEpf;

  const EpfHousingWithdrawalResult({
    required this.formulaCap,
    required this.maxEligible,
    required this.remainingCashAfterEpf,
  });
}

class Budi95VsEvResult {
  final double monthlyLitres;
  final bool exceedsBudi95Quota;
  final double monthlyIceCost;
  final double monthlyEvCost;
  final double monthlySavings;
  final double breakEvenYears;

  const Budi95VsEvResult({
    required this.monthlyLitres,
    required this.exceedsBudi95Quota,
    required this.monthlyIceCost,
    required this.monthlyEvCost,
    required this.monthlySavings,
    required this.breakEvenYears,
  });
}

class StatutoryLeaveTier {
  final int annualDays;
  final int sickDays;
  final int hospitalisationDays;

  const StatutoryLeaveTier({
    required this.annualDays,
    required this.sickDays,
    required this.hospitalisationDays,
  });
}

class ReliefSavingsResult {
  final double totalExtraRelief;
  final double taxWithoutRelief;
  final double taxWithRelief;
  final double actualTaxSaved;
  final double effectiveSavingPct;

  const ReliefSavingsResult({
    required this.totalExtraRelief,
    required this.taxWithoutRelief,
    required this.taxWithRelief,
    required this.actualTaxSaved,
    required this.effectiveSavingPct,
  });
}

class HouseholdSplitResult {
  final double sharedBills;
  final double equalEach;
  final double yourEqualLeft;
  final double partnerEqualLeft;
  final double yourPropShare;
  final double partnerPropShare;
  final double yourPropPct;
  final double yourPropLeft;
  final double partnerPropLeft;

  const HouseholdSplitResult({
    required this.sharedBills,
    required this.equalEach,
    required this.yourEqualLeft,
    required this.partnerEqualLeft,
    required this.yourPropShare,
    required this.partnerPropShare,
    required this.yourPropPct,
    required this.yourPropLeft,
    required this.partnerPropLeft,
  });
}

class PaydayBucketsResult {
  final double netMonthly;
  final double needsAmt;
  final double wantsAmt;
  final double savingsAmt;

  const PaydayBucketsResult({
    required this.netMonthly,
    required this.needsAmt,
    required this.wantsAmt,
    required this.savingsAmt,
  });
}

class MedicalRepricingResult {
  final double year5Monthly;
  final double year10Monthly;
  final double endMonthly;
  final double totalPaidFull;
  final double totalPaidDiscounted;
  final double premiumSavedTotal;
  final double recommendedDeductibleFund;

  const MedicalRepricingResult({
    required this.year5Monthly,
    required this.year10Monthly,
    required this.endMonthly,
    required this.totalPaidFull,
    required this.totalPaidDiscounted,
    required this.premiumSavedTotal,
    required this.recommendedDeductibleFund,
  });
}

class EpfVsMortgageResult {
  final double withdrawalAmount;
  final double mortgageInterestSaved;
  final double epfCompoundedEndValue;
  final double epfOpportunityCost;
  final double keepEpfAdvantage; // >0 means keep money in EPF

  const EpfVsMortgageResult({
    required this.withdrawalAmount,
    required this.mortgageInterestSaved,
    required this.epfCompoundedEndValue,
    required this.epfOpportunityCost,
    required this.keepEpfAdvantage,
  });
}

class ResignationBuyoutResult {
  final double dailyRateUsed;
  final double buyoutOwed;
  final double leaveEncashment;
  final double netSettlement; // >0 receive cash, <0 owe employer

  const ResignationBuyoutResult({
    required this.dailyRateUsed,
    required this.buyoutOwed,
    required this.leaveEncashment,
    required this.netSettlement,
  });
}

class HdaLadResult {
  final double ladAmount;
  final double dailyRate;
  final bool withinTribunalCap; // <= RM50,000 Homebuyer Tribunal

  const HdaLadResult({
    required this.ladAmount,
    required this.dailyRate,
    required this.withinTribunalCap,
  });
}

class BettermentResult {
  final double bettermentPct;
  final double outOfPocketParts;
  final double insurerPartsShare;
  final double windscreenAddonPremium; // ~15% of insured glass value

  const BettermentResult({
    required this.bettermentPct,
    required this.outOfPocketParts,
    required this.insurerPartsShare,
    required this.windscreenAddonPremium,
  });
}

class BursaTradeCostResult {
  final double brokerageFee;
  final double platformFee;
  final double clearingFee;
  final double stampDuty;
  final double totalOneWayFee;
  final double roundTripFee;
  final double feeDragPctOneWay;
  final double breakEvenMovePct;

  const BursaTradeCostResult({
    required this.brokerageFee,
    required this.platformFee,
    required this.clearingFee,
    required this.stampDuty,
    required this.totalOneWayFee,
    required this.roundTripFee,
    required this.feeDragPctOneWay,
    required this.breakEvenMovePct,
  });
}

class CashbackCapResult {
  final double rawCashback;
  final double actualCashback;
  final double wastedByCap;
  final double effectiveRatePct;
  final double annualSstCost; // RM25 * activated cards

  const CashbackCapResult({
    required this.rawCashback,
    required this.actualCashback,
    required this.wastedByCap,
    required this.effectiveRatePct,
    required this.annualSstCost,
  });
}

class ZakatEstimateResult {
  final bool meetsNisab;
  final double annualZakat;
  final double monthlyPzb;

  const ZakatEstimateResult({
    required this.meetsNisab,
    required this.annualZakat,
    required this.monthlyPzb,
  });
}

class OtGoalResult {
  final double hourlyRate15x;
  final double hourlyRate20x;
  final double hoursNeeded15x;
  final double hoursNeeded20x;
  final bool belowMinimumWage1700;

  const OtGoalResult({
    required this.hourlyRate15x,
    required this.hourlyRate20x,
    required this.hoursNeeded15x,
    required this.hoursNeeded20x,
    required this.belowMinimumWage1700,
  });
}

class IceRoadTaxResult {
  final double annualRoadTax;
  final bool isEastMalaysiaApprox;

  const IceRoadTaxResult({
    required this.annualRoadTax,
    this.isEastMalaysiaApprox = false,
  });
}

class EtfWhtResult {
  final double endValueUs30;
  final double endValueIrish15;
  final double taxDragSavedByIrish;
  final double ruleOf72DoublingYears;
  final bool exceedsUsEstateTax60k;

  const EtfWhtResult({
    required this.endValueUs30,
    required this.endValueIrish15,
    required this.taxDragSavedByIrish,
    required this.ruleOf72DoublingYears,
    required this.exceedsUsEstateTax60k,
  });
}

class MreitTaxResult {
  final double grossAnnualDist;
  final double oldNet10Pct;
  final double newNetMarginal;
  final double oldYieldPct;
  final double newYieldPct;
  final double annualDiff;

  const MreitTaxResult({
    required this.grossAnnualDist,
    required this.oldNet10Pct,
    required this.newNetMarginal,
    required this.oldYieldPct,
    required this.newYieldPct,
    required this.annualDiff,
  });
}

class CreditUtilizationResult {
  final double utilizationPct;
  final double payDownTo30Pct;
  final String tier; // 'good' | 'warn' | 'high'

  const CreditUtilizationResult({
    required this.utilizationPct,
    required this.payDownTo30Pct,
    required this.tier,
  });
}

class CarTcoResult {
  final double estimatedResale5Yr;
  final double depreciation5Yr;
  final double interest5YrEst;
  final double running5Yr;
  final double trueMonthlyTco;

  const CarTcoResult({
    required this.estimatedResale5Yr,
    required this.depreciation5Yr,
    required this.interest5YrEst,
    required this.running5Yr,
    required this.trueMonthlyTco,
  });
}

class AmortizationMilestone {
  final int year;
  final double remainingBalance;
  final double cumulativePrincipal;
  final double cumulativeInterest;
  final double yearInterestSharePct;

  const AmortizationMilestone({
    required this.year,
    required this.remainingBalance,
    required this.cumulativePrincipal,
    required this.cumulativeInterest,
    required this.yearInterestSharePct,
  });
}

class CarEarlySettlement {
  final int monthsPaid;
  final int remainingMonths;
  final double rule78InterestRebate;
  final double rule78SettlementAmount;
  final double reducingSettlementAmount;
  final double differenceSavedVsRule78;

  const CarEarlySettlement({
    required this.monthsPaid,
    required this.remainingMonths,
    required this.rule78InterestRebate,
    required this.rule78SettlementAmount,
    required this.reducingSettlementAmount,
    required this.differenceSavedVsRule78,
  });
}

class ExtraPaymentSavings {
  final double extraMonthly;
  final int newTotalMonths;
  final double yearsSaved;
  final double interestSaved;

  const ExtraPaymentSavings({
    required this.extraMonthly,
    required this.newTotalMonths,
    required this.yearsSaved,
    required this.interestSaved,
  });
}

class RefinanceEstimate {
  final double newRatePct;
  final double newMonthlyPayment;
  final double monthlySavings;
  final double closingCosts;
  final int breakEvenMonths; // 0 if no savings

  const RefinanceEstimate({
    required this.newRatePct,
    required this.newMonthlyPayment,
    required this.monthlySavings,
    required this.closingCosts,
    required this.breakEvenMonths,
  });
}

class CarAffordabilityCheck {
  final double annualGrossSalary;
  final double netMonthlySalary;
  final double priceInSalaryMonths; // Ideal <= 12
  final double instalmentShareOfNetPct; // Ideal <= 15%
  final double recommendedMaxCarPrice; // 12x monthly gross
  final double trueMonthlyCost; // Instalment + running overhead
  final bool passes12MonthRule;
  final bool passes15PctRule;

  const CarAffordabilityCheck({
    required this.annualGrossSalary,
    required this.netMonthlySalary,
    required this.priceInSalaryMonths,
    required this.instalmentShareOfNetPct,
    required this.recommendedMaxCarPrice,
    required this.trueMonthlyCost,
    required this.passes12MonthRule,
    required this.passes15PctRule,
  });
}

class LoanInput {
  final LoanType type;
  final CarLoanMethod carLoanMethod;
  final bool isFirstTimeHomeBuyer;
  final bool isSubsale;
  final bool isNonCitizenBuyer;
  final int taxYear; // 2026 (default) or 2027 (Budget 2027)
  final double price;
  final DownPaymentMode downPaymentMode;
  final double downPaymentValue; // % (0-100) or RM depending on mode
  final double annualRatePct;
  final int tenureYears;

  // Home Loan optional tools
  final double extraMonthlyPayment;
  final double refinanceNewRatePct;
  final double refinanceFees;
  final bool includeLegalSst8Pct;
  final double mrtaAmount;

  // Car Loan optional running costs & early settlement
  final double carRunningCostMonthly; // Insurance/12 + road tax/12 + fuel + maint
  final int carMonthsPaid;

  const LoanInput({
    required this.type,
    this.carLoanMethod = CarLoanMethod.flatRate,
    this.isFirstTimeHomeBuyer = false,
    this.isSubsale = false,
    this.isNonCitizenBuyer = false,
    this.taxYear = 2026,
    required this.price,
    this.downPaymentMode = DownPaymentMode.percent,
    this.downPaymentValue = 10.0,
    required this.annualRatePct,
    required this.tenureYears,
    this.extraMonthlyPayment = 0,
    this.refinanceNewRatePct = 0,
    this.refinanceFees = 6000,
    this.includeLegalSst8Pct = true,
    this.mrtaAmount = 0,
    this.carRunningCostMonthly = 450,
    this.carMonthsPaid = 36,
  });

  double get downPaymentAmount {
    final safePrice = price < 0 ? 0.0 : price;
    if (downPaymentMode == DownPaymentMode.percent) {
      final pct = downPaymentValue.clamp(0.0, 100.0);
      return safePrice * (pct / 100.0);
    }
    return downPaymentValue.clamp(0.0, safePrice);
  }

  double get downPaymentPercent {
    final safePrice = price < 0 ? 0.0 : price;
    if (safePrice <= 0) return 0.0;
    return (downPaymentAmount / safePrice) * 100.0;
  }

  double get principal =>
      ((price < 0 ? 0.0 : price) - downPaymentAmount).clamp(0.0, double.infinity);

  LoanInput copyWith({
    LoanType? type,
    CarLoanMethod? carLoanMethod,
    bool? isFirstTimeHomeBuyer,
    bool? isSubsale,
    bool? isNonCitizenBuyer,
    int? taxYear,
    double? price,
    DownPaymentMode? downPaymentMode,
    double? downPaymentValue,
    double? annualRatePct,
    int? tenureYears,
    double? extraMonthlyPayment,
    double? refinanceNewRatePct,
    double? refinanceFees,
    bool? includeLegalSst8Pct,
    double? mrtaAmount,
    double? carRunningCostMonthly,
    int? carMonthsPaid,
  }) {
    return LoanInput(
      type: type ?? this.type,
      carLoanMethod: carLoanMethod ?? this.carLoanMethod,
      isFirstTimeHomeBuyer: isFirstTimeHomeBuyer ?? this.isFirstTimeHomeBuyer,
      isSubsale: isSubsale ?? this.isSubsale,
      isNonCitizenBuyer: isNonCitizenBuyer ?? this.isNonCitizenBuyer,
      taxYear: taxYear ?? this.taxYear,
      price: price ?? this.price,
      downPaymentMode: downPaymentMode ?? this.downPaymentMode,
      downPaymentValue: downPaymentValue ?? this.downPaymentValue,
      annualRatePct: annualRatePct ?? this.annualRatePct,
      tenureYears: tenureYears ?? this.tenureYears,
      extraMonthlyPayment: extraMonthlyPayment ?? this.extraMonthlyPayment,
      refinanceNewRatePct: refinanceNewRatePct ?? this.refinanceNewRatePct,
      refinanceFees: refinanceFees ?? this.refinanceFees,
      includeLegalSst8Pct: includeLegalSst8Pct ?? this.includeLegalSst8Pct,
      mrtaAmount: mrtaAmount ?? this.mrtaAmount,
      carRunningCostMonthly:
          carRunningCostMonthly ?? this.carRunningCostMonthly,
      carMonthsPaid: carMonthsPaid ?? this.carMonthsPaid,
    );
  }
}

class LoanResult {
  final LoanType type;
  final CarLoanMethod carLoanMethod;
  final double price;
  final double downPaymentAmount;
  final double downPaymentPercent;
  final double principal;
  final double annualRatePct;
  final double effectiveInterestRatePct;
  final int tenureYears;
  final int totalMonths;
  final double monthlyPayment;
  final double totalInterest;
  final double totalPayment;
  final HomeUpfrontCost? homeUpfrontCost;
  final ExtraPaymentSavings? extraPaymentSavings;
  final RefinanceEstimate? refinanceEstimate;
  final double mrtaAmount;
  final double mrtaExtraInterest;
  final List<AmortizationMilestone> amortizationMilestones;
  final CarEarlySettlement? carEarlySettlement;
  final double carRunningCostMonthly;

  const LoanResult({
    required this.type,
    this.carLoanMethod = CarLoanMethod.flatRate,
    required this.price,
    required this.downPaymentAmount,
    required this.downPaymentPercent,
    required this.principal,
    required this.annualRatePct,
    required this.effectiveInterestRatePct,
    required this.tenureYears,
    required this.totalMonths,
    required this.monthlyPayment,
    required this.totalInterest,
    required this.totalPayment,
    this.homeUpfrontCost,
    this.extraPaymentSavings,
    this.refinanceEstimate,
    this.mrtaAmount = 0,
    this.mrtaExtraInterest = 0,
    this.amortizationMilestones = const [],
    this.carEarlySettlement,
    this.carRunningCostMonthly = 0,
  });

  double get principalRatio =>
      totalPayment > 0 ? (principal / totalPayment).clamp(0.0, 1.0) : 0.0;
  double get interestRatio =>
      totalPayment > 0 ? (totalInterest / totalPayment).clamp(0.0, 1.0) : 0.0;
}

enum ScenarioKind {
  salary,
  homeLoan,
  carLoan,
}

class SavedScenario {
  final String id;
  final String title;
  final ScenarioKind kind;
  final DateTime createdAt;

  final double primaryValue; // Net salary or monthly instalment
  final double secondaryValue; // Gross salary or total interest
  final double tertiaryValue; // Total deductions or principal
  final double quaternaryValue; // Employer total or down payment
  final Map<String, String> details;

  const SavedScenario({
    required this.id,
    required this.title,
    required this.kind,
    required this.createdAt,
    required this.primaryValue,
    required this.secondaryValue,
    required this.tertiaryValue,
    required this.quaternaryValue,
    required this.details,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'kind': kind.name,
        'createdAt': createdAt.toIso8601String(),
        'primaryValue': primaryValue,
        'secondaryValue': secondaryValue,
        'tertiaryValue': tertiaryValue,
        'quaternaryValue': quaternaryValue,
        'details': details,
      };

  factory SavedScenario.fromJson(Map<String, dynamic> json) {
    final kindStr = (json['kind'] as String?) ?? ScenarioKind.salary.name;
    final kind = ScenarioKind.values.firstWhere(
      (k) => k.name == kindStr,
      orElse: () => ScenarioKind.salary,
    );
    final rawDetails = json['details'];
    final details = <String, String>{};
    if (rawDetails is Map) {
      rawDetails.forEach((k, v) {
        details[k.toString()] = v.toString();
      });
    }
    double finiteNum(dynamic raw) {
      final d = (raw as num?)?.toDouble() ?? 0.0;
      if (!d.isFinite) {
        throw const FormatException('Non-finite numeric value in scenario');
      }
      return d;
    }

    return SavedScenario(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? 'Scenario',
      kind: kind,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
      primaryValue: finiteNum(json['primaryValue']),
      secondaryValue: finiteNum(json['secondaryValue']),
      tertiaryValue: finiteNum(json['tertiaryValue']),
      quaternaryValue: finiteNum(json['quaternaryValue']),
      details: details,
    );
  }
}
