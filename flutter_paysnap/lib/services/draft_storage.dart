import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paysnap_my/models/calc_models.dart';

/// Pure local persistence for last-used calculator inputs and UI preferences.
class DraftStorage {
  static const _key = 'paysnap_draft_v1';

  Future<Map<String, dynamic>?> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> save(Map<String, dynamic> draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(draft));
  }

  static Map<String, dynamic> salaryToJson(SalaryInput s) => {
        'monthlyGross': s.monthlyGross,
        'monthlyBonusOrAllowance': s.monthlyBonusOrAllowance,
        'monthlyExemptAllowance': s.monthlyExemptAllowance,
        'previousGrossMonthly': s.previousGrossMonthly,
        'oneOffBonusAmount': s.oneOffBonusAmount,
        'epfScheme': s.epfScheme.name,
        'customEpfRatePct': s.customEpfRatePct,
        'isAge60OrAbove': s.isAge60OrAbove,
        'maritalStatus': s.maritalStatus.name,
        'childrenCount': s.childrenCount,
        'monthlyZakat': s.monthlyZakat,
        'annualExtraTaxRelief': s.annualExtraTaxRelief,
        'isTaxResident': s.isTaxResident,
        'taxYear': s.taxYear,
        'includeLindung24Jam': s.includeLindung24Jam,
      };

  static SalaryInput salaryFromJson(Map<String, dynamic> m) => SalaryInput(
        monthlyGross: _dbl(m['monthlyGross'], 5000),
        monthlyBonusOrAllowance: _dbl(m['monthlyBonusOrAllowance'], 0),
        monthlyExemptAllowance: _dbl(m['monthlyExemptAllowance'], 0),
        previousGrossMonthly: _dbl(m['previousGrossMonthly'], 0),
        oneOffBonusAmount: _dbl(m['oneOffBonusAmount'], 0),
        epfScheme: _enumByName(
            EpfScheme.values, m['epfScheme'], EpfScheme.standard11),
        customEpfRatePct: _dbl(m['customEpfRatePct'], 11.0),
        isAge60OrAbove: m['isAge60OrAbove'] == true,
        maritalStatus: _enumByName(MaritalTaxStatus.values, m['maritalStatus'],
            MaritalTaxStatus.single),
        childrenCount: _int(m['childrenCount'], 0).clamp(0, 12),
        monthlyZakat: _dbl(m['monthlyZakat'], 0),
        annualExtraTaxRelief: _dbl(m['annualExtraTaxRelief'], 0),
        isTaxResident: m['isTaxResident'] != false,
        taxYear: _int(m['taxYear'], 2026) >= 2027 ? 2027 : 2026,
        includeLindung24Jam: m['includeLindung24Jam'] == true,
      );

  static Map<String, dynamic> dsrToJson(DsrInput d) => {
        'netMonthlyIncome': d.netMonthlyIncome,
        'variableIncomeMonthly': d.variableIncomeMonthly,
        'variableHaircutPct': d.variableHaircutPct,
        'isJointApplication': d.isJointApplication,
        'spouseNetIncome': d.spouseNetIncome,
        'spouseCommitments': d.spouseCommitments,
        'housingLoan': d.housingLoan,
        'carLoan': d.carLoan,
        'personalLoan': d.personalLoan,
        'ptptn': d.ptptn,
        'creditCardBalance': d.creditCardBalance,
        'microDebt': d.microDebt,
        'maxDsrThresholdPct': d.maxDsrThresholdPct,
        'refHomeRatePct': d.refHomeRatePct,
        'refHomeYears': d.refHomeYears,
      };

  static DsrInput dsrFromJson(Map<String, dynamic> m) => DsrInput(
        netMonthlyIncome: _dbl(m['netMonthlyIncome'], 4200),
        variableIncomeMonthly: _dbl(m['variableIncomeMonthly'], 0),
        variableHaircutPct: _dbl(m['variableHaircutPct'], 70.0),
        isJointApplication: m['isJointApplication'] == true,
        spouseNetIncome: _dbl(m['spouseNetIncome'], 0),
        spouseCommitments: _dbl(m['spouseCommitments'], 0),
        housingLoan: _dbl(m['housingLoan'], 0),
        carLoan: _dbl(m['carLoan'], 750),
        personalLoan: _dbl(m['personalLoan'], 0),
        ptptn: _dbl(m['ptptn'], 200),
        creditCardBalance: _dbl(m['creditCardBalance'], 2000),
        microDebt: _dbl(m['microDebt'], 0),
        maxDsrThresholdPct: _dbl(m['maxDsrThresholdPct'], 65.0),
        refHomeRatePct: _dbl(m['refHomeRatePct'], 4.2),
        refHomeYears: _int(m['refHomeYears'], 35).clamp(1, 35),
      );

  static Map<String, dynamic> loanToJson(LoanInput l) => {
        'type': l.type.name,
        'carLoanMethod': l.carLoanMethod.name,
        'isFirstTimeHomeBuyer': l.isFirstTimeHomeBuyer,
        'isSubsale': l.isSubsale,
        'isNonCitizenBuyer': l.isNonCitizenBuyer,
        'taxYear': l.taxYear,
        'price': l.price,
        'downPaymentMode': l.downPaymentMode.name,
        'downPaymentValue': l.downPaymentValue,
        'annualRatePct': l.annualRatePct,
        'tenureYears': l.tenureYears,
        'extraMonthlyPayment': l.extraMonthlyPayment,
        'refinanceNewRatePct': l.refinanceNewRatePct,
        'refinanceFees': l.refinanceFees,
        'includeLegalSst8Pct': l.includeLegalSst8Pct,
        'mrtaAmount': l.mrtaAmount,
        'carRunningCostMonthly': l.carRunningCostMonthly,
        'carMonthsPaid': l.carMonthsPaid,
      };

  static LoanInput loanFromJson(
    Map<String, dynamic> m, {
    required LoanType fallbackType,
  }) =>
      LoanInput(
        type: _enumByName(LoanType.values, m['type'], fallbackType),
        carLoanMethod: _enumByName(CarLoanMethod.values, m['carLoanMethod'],
            CarLoanMethod.flatRate),
        isFirstTimeHomeBuyer: m['isFirstTimeHomeBuyer'] == true,
        isSubsale: m['isSubsale'] == true,
        isNonCitizenBuyer: m['isNonCitizenBuyer'] == true,
        taxYear: _int(m['taxYear'], 2026) >= 2027 ? 2027 : 2026,
        price: _dbl(
            m['price'], fallbackType == LoanType.homeLoan ? 500000 : 90000),
        downPaymentMode: _enumByName(DownPaymentMode.values,
            m['downPaymentMode'], DownPaymentMode.percent),
        downPaymentValue: _dbl(m['downPaymentValue'], 10.0),
        annualRatePct: _dbl(
            m['annualRatePct'], fallbackType == LoanType.homeLoan ? 4.2 : 2.9),
        tenureYears: _int(
          m['tenureYears'],
          fallbackType == LoanType.homeLoan ? 35 : 9,
        ).clamp(1, fallbackType == LoanType.homeLoan ? 35 : 9),
        extraMonthlyPayment: _dbl(m['extraMonthlyPayment'], 0),
        refinanceNewRatePct: _dbl(m['refinanceNewRatePct'], 0),
        refinanceFees: _dbl(m['refinanceFees'], 6000),
        includeLegalSst8Pct: m['includeLegalSst8Pct'] != false,
        mrtaAmount: _dbl(m['mrtaAmount'], 0),
        carRunningCostMonthly: _dbl(m['carRunningCostMonthly'], 450),
        carMonthsPaid: _int(m['carMonthsPaid'], 36).clamp(1, 108),
      );

  static double _dbl(dynamic v, double fallback) {
    if (v is num && v.toDouble().isFinite) return v.toDouble();
    return fallback;
  }

  static int _int(dynamic v, int fallback) {
    if (v is num && v.toDouble().isFinite) return v.round();
    return fallback;
  }

  static T _enumByName<T extends Enum>(
      List<T> values, dynamic raw, T fallback) {
    if (raw is! String) return fallback;
    for (final v in values) {
      if (v.name == raw) return v;
    }
    return fallback;
  }
}
