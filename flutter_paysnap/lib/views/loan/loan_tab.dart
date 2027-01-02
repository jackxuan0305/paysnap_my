import 'dart:async';
import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:paysnap_my/core/config.dart';
import 'package:paysnap_my/core/formatters.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/ad_service.dart';
import 'package:paysnap_my/services/billing_service.dart';
import 'package:paysnap_my/services/pay_calculator.dart';
import 'package:paysnap_my/views/widgets/accordion_card.dart';
import 'package:paysnap_my/views/widgets/charts.dart';
import 'package:paysnap_my/views/widgets/common_widgets.dart';
import 'package:paysnap_my/views/widgets/unlock_sheet.dart';

class LoanTab extends StatefulWidget {
  const LoanTab({super.key});

  @override
  State<LoanTab> createState() => _LoanTabState();
}

class _LoanTabState extends State<LoanTab> {
  late final TextEditingController _homePriceCtrl;
  late final TextEditingController _homeDownCtrl;
  late final TextEditingController _homeRateCtrl;
  late final TextEditingController _homeTenureCtrl;
  late final TextEditingController _homeExtraCtrl;
  late final TextEditingController _refiRateCtrl;
  late final TextEditingController _refiFeesCtrl;
  late final TextEditingController _mrtaCtrl;

  late final TextEditingController _carPriceCtrl;
  late final TextEditingController _carDownCtrl;
  late final TextEditingController _carRateCtrl;
  late final TextEditingController _carTenureCtrl;
  late final TextEditingController _carRunningCtrl;
  late final TextEditingController _carMonthsPaidCtrl;
  late final TextEditingController _rpgtBuyCtrl;
  late final TextEditingController _rpgtSellCtrl;
  late final TextEditingController _rpgtCostsCtrl;
  late final TextEditingController _rpgtYearsCtrl;
  late final TextEditingController _rvbRentCtrl;
  late final TextEditingController _rvbMaintCtrl;
  late final TextEditingController _rvbAnnualTaxCtrl;
  late final TextEditingController _rvbHorizonCtrl;
  late final TextEditingController _rvbInvRateCtrl;
  late final TextEditingController _rvbPropGrowthCtrl;
  late final TextEditingController _progMonthsCtrl;
  late final TextEditingController _progRentCtrl;
  late final TextEditingController _refiPenCtrl;
  late final TextEditingController _refiCashOutCtrl;
  late final TextEditingController _yieldRentCtrl;
  late final TextEditingController _yieldVacCtrl;
  late final TextEditingController _yieldMaintCtrl;
  late final TextEditingController _yieldTaxCtrl;
  late final TextEditingController _yieldRepCtrl;
  late final TextEditingController _yieldAgentCtrl;
  late final TextEditingController _mrtaUnbRateCtrl;
  late final TextEditingController _mltaYrCtrl;
  late final TextEditingController _carTradeInCtrl;
  late final TextEditingController _tenancyYrsCtrl;
  late final TextEditingController _tenancyDupsCtrl;
  late final TextEditingController _islamicCeilCtrl;
  late final TextEditingController _evKwCtrl;
  late final TextEditingController _ncdBaseCtrl;
  late final TextEditingController _ncdRepairCtrl;
  late final TextEditingController _epf2BalCtrl;
  late final TextEditingController _epfVsAmtCtrl;
  late final TextEditingController _epfVsDivCtrl;
  late final TextEditingController _ladDaysCtrl;
  late final TextEditingController _betAgeCtrl;
  late final TextEditingController _betPartsCtrl;
  late final TextEditingController _betGlassCtrl;
  late final TextEditingController _iceCcCtrl;
  late final TextEditingController _tcoResaleCtrl;
  double _tcoResalePct = 55;
  bool _roadTaxIsIce = false;
  bool _iceEastMy = false;
  int _iceCc = 1500;
  int _ladDays = 180;
  int _betAge = 8;
  double _betParts = 3000;
  double _betGlass = 1500;
  late final TextEditingController _budiKmCtrl;
  double _epfVsAmt = 50000;
  double _epfVsDiv = 5.5;
  late final TextEditingController _budiIceCtrl;
  late final TextEditingController _budiPriceCtrl;
  late final TextEditingController _budiEvCtrl;
  late final TextEditingController _budiRateCtrl;
  late final TextEditingController _budiPremCtrl;
  bool _isThirdProperty70 = false;
  double _epf2Bal = 0;
  double _budiKm = 1500;
  double _budiIce = 13.0;
  double _budiPrice = 1.99;
  double _budiEv = 15.0;
  double _budiRate = 0.50;
  double _budiPrem = 0;
  double _carTradeIn = 0;
  int _tenancyYrs = 1;
  int _tenancyDups = 1;
  double _islamicCeilPct = 10.5;
  double _evKw = 160;
  double _ncdBase = 2400;
  double _ncdPct = 55;
  double _ncdRepair = 1200;
  final _kUpfront = GlobalKey();
  final _kRefi = GlobalKey();
  final _kMrta = GlobalKey();
  final _kYield = GlobalKey();
  final _kLppsa = GlobalKey();
  final _kRvb = GlobalKey();
  final _kProg = GlobalKey();
  final _kRpgt = GlobalKey();
  double _rpgtBuy = 400000;
  double _rpgtSell = 550000;
  double _rpgtCosts = 25000;
  int _rpgtYears = 4;
  bool _rpgtCitizen = true;
  double _rvbRent = 1800;
  double _rvbMaint = 350;
  double _rvbAnnualTax = 1500;
  int _rvbHorizon = 10;
  double _rvbInvRate = 5.5;
  double _rvbPropGrowth = 2.5;
  int _progMonths = 36;
  double _progRent = 1500;
  double _pviReturnPct = 5.5;
  double _refiPenPct = 0.0;
  double _refiCashOut = 0.0;
  double _yieldRent = 2000;
  double _yieldVac = 1.0;
  double _yieldMaint = 350;
  double _yieldTax = 1500;
  double _yieldRep = 5.0;
  double _yieldAgent = 0.5;
  double _mrtaUnbRate = 4.30;
  double _mltaYr = 1800;
  bool _exportingCsv = false;
  int _lastLoanSyncRev = -1;

  @override
  void initState() {
    super.initState();
    final p = context.read<AppProvider>();
    final h = p.homeLoanInput;
    final c = p.carLoanInput;
    _homePriceCtrl = TextEditingController(text: h.price.toStringAsFixed(0));
    _homeDownCtrl = TextEditingController(
      text: h.downPaymentMode == DownPaymentMode.percent
          ? formatRatePct(h.downPaymentValue)
          : h.downPaymentValue.toStringAsFixed(0),
    );
    _homeRateCtrl =
        TextEditingController(text: h.annualRatePct.toStringAsFixed(2));
    _homeTenureCtrl = TextEditingController(text: '${h.tenureYears}');
    _homeExtraCtrl = TextEditingController(
      text: h.extraMonthlyPayment > 0
          ? h.extraMonthlyPayment.toStringAsFixed(0)
          : '',
    );
    _refiRateCtrl = TextEditingController(
      text: h.refinanceNewRatePct > 0
          ? h.refinanceNewRatePct.toStringAsFixed(2)
          : '',
    );
    _refiFeesCtrl =
        TextEditingController(text: h.refinanceFees.toStringAsFixed(0));
    _mrtaCtrl = TextEditingController(
      text: h.mrtaAmount > 0 ? h.mrtaAmount.toStringAsFixed(0) : '',
    );

    _carPriceCtrl = TextEditingController(text: c.price.toStringAsFixed(0));
    _carDownCtrl = TextEditingController(
      text: c.downPaymentMode == DownPaymentMode.percent
          ? formatRatePct(c.downPaymentValue)
          : c.downPaymentValue.toStringAsFixed(0),
    );
    _carRateCtrl =
        TextEditingController(text: c.annualRatePct.toStringAsFixed(2));
    _carTenureCtrl = TextEditingController(text: '${c.tenureYears}');
    _carRunningCtrl =
        TextEditingController(text: c.carRunningCostMonthly.toStringAsFixed(0));
    _carMonthsPaidCtrl = TextEditingController(text: '${c.carMonthsPaid}');
    _rpgtBuyCtrl = TextEditingController(text: '400000');
    _rpgtSellCtrl = TextEditingController(text: '550000');
    _rpgtCostsCtrl = TextEditingController(text: '25000');
    _rpgtYearsCtrl = TextEditingController(text: '4');
    _rvbRentCtrl = TextEditingController(text: '1800');
    _rvbMaintCtrl = TextEditingController(text: '350');
    _rvbAnnualTaxCtrl = TextEditingController(text: '1500');
    _rvbHorizonCtrl = TextEditingController(text: '10');
    _rvbInvRateCtrl = TextEditingController(text: '5.5');
    _rvbPropGrowthCtrl = TextEditingController(text: '2.5');
    _progMonthsCtrl = TextEditingController(text: '36');
    _progRentCtrl = TextEditingController(text: '1500');
    _refiPenCtrl = TextEditingController(text: '0');
    _refiCashOutCtrl = TextEditingController(text: '0');
    _yieldRentCtrl = TextEditingController(text: '2000');
    _yieldVacCtrl = TextEditingController(text: '1');
    _yieldMaintCtrl = TextEditingController(text: '350');
    _yieldTaxCtrl = TextEditingController(text: '1500');
    _yieldRepCtrl = TextEditingController(text: '5');
    _yieldAgentCtrl = TextEditingController(text: '0.5');
    _mrtaUnbRateCtrl = TextEditingController(text: '4.30');
    _mltaYrCtrl = TextEditingController(text: '1800');
    _carTradeInCtrl = TextEditingController();
    _tenancyYrsCtrl = TextEditingController(text: '1');
    _tenancyDupsCtrl = TextEditingController(text: '1');
    _islamicCeilCtrl = TextEditingController(text: '10.5');
    _evKwCtrl = TextEditingController(text: '160');
    _ncdBaseCtrl = TextEditingController(text: '2400');
    _ncdRepairCtrl = TextEditingController(text: '1200');
    _epf2BalCtrl = TextEditingController();
    _epfVsAmtCtrl = TextEditingController(text: '50000');
    _epfVsDivCtrl = TextEditingController(text: '5.5');
    _ladDaysCtrl = TextEditingController(text: '180');
    _betAgeCtrl = TextEditingController(text: '8');
    _betPartsCtrl = TextEditingController(text: '3000');
    _betGlassCtrl = TextEditingController(text: '1500');
    _iceCcCtrl = TextEditingController(text: '1500');
    _tcoResaleCtrl = TextEditingController(text: '55');
    _budiKmCtrl = TextEditingController(text: '1500');
    _budiIceCtrl = TextEditingController(text: '13.0');
    _budiPriceCtrl = TextEditingController(text: '1.99');
    _budiEvCtrl = TextEditingController(text: '15.0');
    _budiRateCtrl = TextEditingController(text: '0.50');
    _budiPremCtrl = TextEditingController(text: '0');
    _lastLoanSyncRev = p.loanSyncRevision;
  }

  void _syncFromDraftIfNeeded(AppProvider provider) {
    if (provider.loanSyncRevision == _lastLoanSyncRev) return;
    _lastLoanSyncRev = provider.loanSyncRevision;
    final h = provider.homeLoanInput;
    final c = provider.carLoanInput;
    _homePriceCtrl.text = h.price.toStringAsFixed(0);
    _homeDownCtrl.text = h.downPaymentMode == DownPaymentMode.percent
        ? formatRatePct(h.downPaymentValue)
        : h.downPaymentValue.toStringAsFixed(0);
    _homeRateCtrl.text = h.annualRatePct.toStringAsFixed(2);
    _homeTenureCtrl.text = '${h.tenureYears}';
    _homeExtraCtrl.text = h.extraMonthlyPayment > 0
        ? h.extraMonthlyPayment.toStringAsFixed(0)
        : '';
    _refiRateCtrl.text = h.refinanceNewRatePct > 0
        ? h.refinanceNewRatePct.toStringAsFixed(2)
        : '';
    _refiFeesCtrl.text = h.refinanceFees.toStringAsFixed(0);
    _mrtaCtrl.text = h.mrtaAmount > 0 ? h.mrtaAmount.toStringAsFixed(0) : '';
    _carPriceCtrl.text = c.price.toStringAsFixed(0);
    _carDownCtrl.text = c.downPaymentMode == DownPaymentMode.percent
        ? formatRatePct(c.downPaymentValue)
        : c.downPaymentValue.toStringAsFixed(0);
    _carRateCtrl.text = c.annualRatePct.toStringAsFixed(2);
    _carTenureCtrl.text = '${c.tenureYears}';
    _carRunningCtrl.text = c.carRunningCostMonthly.toStringAsFixed(0);
    _carMonthsPaidCtrl.text = '${c.carMonthsPaid}';
  }

  Future<void> _exportAmortizationCsv(LoanResult result) async {
    if (_exportingCsv) return;
    setState(() => _exportingCsv = true);
    try {
      final csv = PayCalculator.buildFullAmortizationCsv(
        principal: result.principal,
        annualRatePct: result.annualRatePct,
        tenureYears: result.tenureYears,
      );
      final dir = await getTemporaryDirectory();
      final file = File(
        p.join(
          dir.path,
          'GajiMate_Amortization_${result.tenureYears}yrs_${DateTime.now().millisecondsSinceEpoch}.csv',
        ),
      );
      await file.writeAsString(csv);
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      final origin = (box != null && box.hasSize && box.size.width > 0)
          ? box.localToGlobal(Offset.zero) & box.size
          : const Rect.fromLTWH(0, 0, 1, 1);
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'GajiMate Amortization Schedule',
        sharePositionOrigin: origin,
      );
      if (mounted) {
        final billing = context.read<BillingService>();
        final provider = context.read<AppProvider>();
        unawaited(
          context.read<AdService>().showInterstitialIfAllowed(
                isPro: billing.isPro,
                isAdFreePassActive: provider.isAdFreePassActive(),
              ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('loan_csv_failed'.tr(namedArgs: {
            'err': friendlyErrorMessage(e),
          })),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _exportingCsv = false);
    }
  }

  @override
  void dispose() {
    _homePriceCtrl.dispose();
    _homeDownCtrl.dispose();
    _homeRateCtrl.dispose();
    _homeTenureCtrl.dispose();
    _homeExtraCtrl.dispose();
    _refiRateCtrl.dispose();
    _refiFeesCtrl.dispose();
    _mrtaCtrl.dispose();
    _carPriceCtrl.dispose();
    _carDownCtrl.dispose();
    _carRateCtrl.dispose();
    _carTenureCtrl.dispose();
    _carRunningCtrl.dispose();
    _carMonthsPaidCtrl.dispose();
    _rpgtBuyCtrl.dispose();
    _rpgtSellCtrl.dispose();
    _rpgtCostsCtrl.dispose();
    _rpgtYearsCtrl.dispose();
    _rvbRentCtrl.dispose();
    _rvbMaintCtrl.dispose();
    _rvbAnnualTaxCtrl.dispose();
    _rvbHorizonCtrl.dispose();
    _rvbInvRateCtrl.dispose();
    _rvbPropGrowthCtrl.dispose();
    _progMonthsCtrl.dispose();
    _progRentCtrl.dispose();
    _refiPenCtrl.dispose();
    _refiCashOutCtrl.dispose();
    _yieldRentCtrl.dispose();
    _yieldVacCtrl.dispose();
    _yieldMaintCtrl.dispose();
    _yieldTaxCtrl.dispose();
    _yieldRepCtrl.dispose();
    _yieldAgentCtrl.dispose();
    _mrtaUnbRateCtrl.dispose();
    _mltaYrCtrl.dispose();
    _carTradeInCtrl.dispose();
    _tenancyYrsCtrl.dispose();
    _tenancyDupsCtrl.dispose();
    _islamicCeilCtrl.dispose();
    _evKwCtrl.dispose();
    _ncdBaseCtrl.dispose();
    _ncdRepairCtrl.dispose();
    _epf2BalCtrl.dispose();
    _epfVsAmtCtrl.dispose();
    _epfVsDivCtrl.dispose();
    _ladDaysCtrl.dispose();
    _betAgeCtrl.dispose();
    _betPartsCtrl.dispose();
    _betGlassCtrl.dispose();
    _iceCcCtrl.dispose();
    _tcoResaleCtrl.dispose();
    _budiKmCtrl.dispose();
    _budiIceCtrl.dispose();
    _budiPriceCtrl.dispose();
    _budiEvCtrl.dispose();
    _budiRateCtrl.dispose();
    _budiPremCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveLoanScenario(AppProvider provider, LoanResult result) async {
    final billing = context.read<BillingService>();
    final needsUnlock = !billing.isPro &&
        provider.scenarios.length >= AppConfig.freeCompareSlots;
    if (needsUnlock && !provider.hasOneTimeExportPass) {
      final outcome = await showUnlockSheet(
        context,
        reason: UnlockReason.extraCompare,
      );
      if (outcome == UnlockOutcome.cancelled || !mounted) return;
      if (outcome == UnlockOutcome.watchedAd) {
        provider.grantOneTimeExportPass();
      }
    }

    final prefix = result.type == LoanType.homeLoan ? 'Home' : 'Car';
    final initial = '$prefix ${result.annualRatePct.toStringAsFixed(2)}%';
    final title = await showScenarioTitleDialog(
      context,
      title: 'compare_dialog_title'.tr(),
      hint: 'compare_dialog_hint'.tr(),
      initialValue: initial,
      cancelLabel: 'compare_cancel'.tr(),
      saveLabel: 'compare_save'.tr(),
    );
    if (title == null || !mounted) return;
    await provider.addScenario(provider.buildLoanScenario(title, result));
    if (!billing.isPro && needsUnlock && provider.hasOneTimeExportPass) {
      provider.consumeOneTimeExportPass();
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('salary_saved_toast'.tr(namedArgs: {'title': title})),
        backgroundColor: AppColors.primary,
      ),
    );
  }

  void _addLoanToDsr(AppProvider provider, LoanResult result) {
    provider.applyLoanToDsr(result);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('loan_added_to_dsr'.tr(namedArgs: {
          'amt': formatRm(result.monthlyPayment),
        })),
        backgroundColor: AppColors.navy,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Subscribe to EasyLocalization locale changes so all .tr() strings rebuild.
    context.locale;
    final provider = context.read<AppProvider>();
    context.select<AppProvider, (LoanType, LoanInput, LoanResult, LoanInput, LoanResult, int, SalaryResult)>(
      (p) => (
        p.activeLoanType,
        p.homeLoanInput,
        p.homeLoanResult,
        p.carLoanInput,
        p.carLoanResult,
        p.loanSyncRevision,
        p.salaryResult,
      ),
    );
    _syncFromDraftIfNeeded(provider);
    final isHome = provider.activeLoanType == LoanType.homeLoan;
    final input = isHome ? provider.homeLoanInput : provider.carLoanInput;
    final result = isHome ? provider.homeLoanResult : provider.carLoanResult;
    final carCheck = provider.carAffordability;

    final priceCtrl = isHome ? _homePriceCtrl : _carPriceCtrl;
    final downCtrl = isHome ? _homeDownCtrl : _carDownCtrl;
    final rateCtrl = isHome ? _homeRateCtrl : _carRateCtrl;
    final tenureCtrl = isHome ? _homeTenureCtrl : _carTenureCtrl;

    void updateLoan(LoanInput next) {
      if (isHome) {
        provider.updateHomeLoan(next);
      } else {
        provider.updateCarLoan(next);
      }
    }

    final isCarFlat =
        !isHome && input.carLoanMethod == CarLoanMethod.flatRate;
    final eirMult = (isCarFlat && result.annualRatePct > 0)
        ? (result.effectiveInterestRatePct / result.annualRatePct)
            .toStringAsFixed(2)
        : '1.00';

    final p = AppPalette.of(context);
    return ListView(
      cacheExtent: 4500,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // Segmented Switch: Home Loan vs Car Loan (pill)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.segmentBg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              _SegmentButton(
                label: 'loan_home_tab'.tr(),
                icon: Icons.home_rounded,
                selected: isHome,
                onTap: () => provider.setLoanType(LoanType.homeLoan),
              ),
              _SegmentButton(
                label: 'loan_car_tab'.tr(),
                icon: Icons.directions_car_rounded,
                selected: !isHome,
                onTap: () => provider.setLoanType(LoanType.carLoan),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Hero Monthly Instalment Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [AppColors.navy, AppColors.navySoft],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: AppShadows.hero,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isHome
                          ? 'loan_home_method'.tr()
                          : (isCarFlat
                              ? 'loan_car_method_flat'.tr()
                              : 'loan_car_method_reducing'.tr()),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF6EE7B7),
                      ),
                    ),
                  ),
                  if (!isHome && carCheck.annualGrossSalary > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: (carCheck.passes12MonthRule
                                ? AppColors.success
                                : AppColors.warning)
                            .withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        (carCheck.passes12MonthRule
                                ? 'loan_car_rule_pass'
                                : 'loan_car_rule_warn')
                            .tr(namedArgs: {
                          'm': carCheck.priceInSalaryMonths.toStringAsFixed(1),
                        }),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: carCheck.passes12MonthRule
                              ? const Color(0xFF6EE7B7)
                              : const Color(0xFFFCD34D),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                'loan_monthly_label'.tr(),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.78),
                ),
              ),
              const SizedBox(height: 2),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatRm(result.monthlyPayment),
                        style: const TextStyle(
                          fontSize: 33,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          letterSpacing: -1,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'salary_per_month'.tr(),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Colors.white.withValues(alpha: 0.65),
                    ),
                  ),
                ],
              ),
              if (!isHome) ...[
                const SizedBox(height: 10),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                  decoration: BoxDecoration(
                    color: (isCarFlat ? AppColors.warning : AppColors.primary)
                        .withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: (isCarFlat ? const Color(0xFFFBBF24) : const Color(0xFF34D399))
                          .withValues(alpha: 0.45),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isCarFlat
                            ? Icons.warning_amber_rounded
                            : Icons.verified_outlined,
                        size: 14,
                        color: isCarFlat
                            ? const Color(0xFFFCD34D)
                            : const Color(0xFF6EE7B7),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          isCarFlat
                              ? 'loan_eir_warning'.tr(namedArgs: {
                                  'eir': result.effectiveInterestRatePct
                                      .toStringAsFixed(2),
                                  'flat':
                                      result.annualRatePct.toStringAsFixed(2),
                                  'mult': eirMult,
                                })
                              : 'loan_eir_transparent'.tr(namedArgs: {
                                  'eir': result.effectiveInterestRatePct
                                      .toStringAsFixed(2),
                                }),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Core Compact Inputs
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isHome) ...[
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ChoiceChip(
                      label: Text(
                        'loan_car_method_flat'.tr(),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: isCarFlat ? Colors.white : p.textDark,
                        ),
                      ),
                      selected: isCarFlat,
                      selectedColor: AppColors.navy,
                      backgroundColor: p.surfaceInput,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => updateLoan(
                        input.copyWith(carLoanMethod: CarLoanMethod.flatRate),
                      ),
                    ),
                    ChoiceChip(
                      label: Text(
                        'loan_car_method_reducing'.tr(),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: !isCarFlat ? Colors.white : p.textDark,
                        ),
                      ),
                      selected: !isCarFlat,
                      selectedColor: AppColors.primary,
                      backgroundColor: p.surfaceInput,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => updateLoan(
                        input.copyWith(
                          carLoanMethod: CarLoanMethod.reducingBalance2026,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
              ],
              MoneyInputField(
                label: isHome
                    ? 'loan_property_price'.tr()
                    : 'loan_car_price'.tr(),
                controller: priceCtrl,
                onChanged: (v) => updateLoan(input.copyWith(price: v)),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: MoneyInputField(
                      label: 'loan_down_payment'.tr(),
                      controller: downCtrl,
                      prefixText:
                          input.downPaymentMode == DownPaymentMode.amount
                              ? 'RM '
                              : null,
                      suffixText:
                          input.downPaymentMode == DownPaymentMode.percent
                              ? '%'
                              : null,
                      helperText:
                          '${formatRm(result.downPaymentAmount, decimals: 0)} (${formatPercent(result.downPaymentPercent)})',
                      onChanged: (v) =>
                          updateLoan(input.copyWith(downPaymentValue: v)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 18),
                    child: ToggleButtons(
                      isSelected: [
                        input.downPaymentMode == DownPaymentMode.percent,
                        input.downPaymentMode == DownPaymentMode.amount,
                      ],
                      onPressed: (idx) {
                        final targetMode = idx == 0
                            ? DownPaymentMode.percent
                            : DownPaymentMode.amount;
                        if (targetMode == input.downPaymentMode) return;
                        final converted = targetMode == DownPaymentMode.percent
                            ? result.downPaymentPercent
                            : result.downPaymentAmount;
                        downCtrl.text = targetMode == DownPaymentMode.percent
                            ? formatRatePct(converted)
                            : converted.toStringAsFixed(0);
                        updateLoan(
                          input.copyWith(
                            downPaymentMode: targetMode,
                            downPaymentValue: converted,
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(10),
                      selectedColor: Colors.white,
                      fillColor: AppColors.navy,
                      constraints:
                          const BoxConstraints(minWidth: 42, minHeight: 40),
                      children: [
                        Text('loan_down_pct'.tr(),
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                        Text('loan_down_rm'.tr(),
                            style:
                                const TextStyle(fontWeight: FontWeight.w800)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: MoneyInputField(
                      label: 'loan_interest_rate'.tr(),
                      controller: rateCtrl,
                      prefixText: null,
                      suffixText: '%',
                      onChanged: (v) =>
                          updateLoan(input.copyWith(annualRatePct: v)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MoneyInputField(
                      label: 'loan_tenure'.tr(),
                      controller: tenureCtrl,
                      prefixText: null,
                      allowDecimal: false,
                      onChanged: (v) => updateLoan(
                        input.copyWith(
                          tenureYears: v.round().clamp(1, isHome ? 35 : 9),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Principal vs Interest Ratio Card
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: 'loan_ratio_title'.tr(),
                trailing: Text(
                  '${formatPercent(result.principalRatio * 100, decimals: 0)} / ${formatPercent(result.interestRatio * 100, decimals: 0)}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              StackedRatioBar(
                firstRatio: result.totalPayment > 0 ? result.principalRatio : 0,
                firstColor: result.totalPayment > 0
                    ? AppColors.primary
                    : AppColors.border,
                secondColor: result.totalPayment > 0
                    ? AppColors.warning
                    : AppColors.border,
              ),
              const SizedBox(height: 10),
              KeyValueRow(
                dotColor: AppColors.primary,
                label: 'loan_principal'.tr(),
                value: formatRm(result.principal),
              ),
              KeyValueRow(
                dotColor: AppColors.warning,
                label: 'loan_total_interest'.tr(),
                value: formatRm(result.totalInterest),
                valueColor: AppColors.warning,
              ),
              const Divider(height: 12, color: AppColors.border),
              KeyValueRow(
                label: 'loan_total_repayment'.tr(),
                value: formatRm(result.totalPayment),
                bold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Progressive-Disclosure Accordions (clean & non-bloated!)
        if (isHome) ...[
          QuickJumpBar(
            items: [
              QuickJumpItem('qjump_upfront'.tr(), _kUpfront),
              QuickJumpItem('qjump_refi'.tr(), _kRefi),
              QuickJumpItem('qjump_mrta'.tr(), _kMrta),
              QuickJumpItem('qjump_yield'.tr(), _kYield),
              QuickJumpItem('qjump_lppsa'.tr(), _kLppsa),
              QuickJumpItem('qjump_rvb'.tr(), _kRvb),
              if (!input.isSubsale) QuickJumpItem('qjump_prog'.tr(), _kProg),
              QuickJumpItem('qjump_rpgt'.tr(), _kRpgt),
            ],
          ),
          const SizedBox(height: 10),
        ],
        if (isHome && result.homeUpfrontCost != null) ...[
          KeyedSubtree(
            key: _kUpfront,
            child: AccordionCard(
              icon: Icons.account_balance_wallet_outlined,
            iconColor: AppColors.warning,
            iconBg: p.card,
            headerBackgroundColor: p.warningLight,
            title: 'loan_upfront_title'.tr(),
            subtitle: result.homeUpfrontCost!.firstTimeExemptApplied
                ? 'loan_first_time_buyer'.tr()
                : (result.homeUpfrontCost!.firstTimePartialExemptApplied
                    ? 'loan_partial_exempt_badge'.tr()
                    : 'loan_upfront_sub'.tr()),
            badgeText: formatRm(result.homeUpfrontCost!.totalCashNeeded,
                decimals: 0),
            badgeColor: p.textDark,
            badgeBgColor: p.card,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TaxYearSegmentedToggle(
                  label: 'salary_tax_year_label'.tr(),
                  label2026: 'salary_ya2026'.tr(),
                  label2027: 'salary_ya2027'.tr(),
                  selectedYear: input.taxYear,
                  onChanged: provider.setTaxYear,
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    input.taxYear >= 2027
                        ? 'loan_first_time_buyer_2027'.tr()
                        : 'loan_first_time_buyer'.tr(),
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    input.taxYear >= 2027
                        ? 'loan_first_time_sub_2027'.tr()
                        : 'loan_first_time_sub'.tr(),
                    style: const TextStyle(
                        fontSize: 10.5, color: AppColors.textMuted),
                  ),
                  activeTrackColor: AppColors.primary,
                  value: input.isFirstTimeHomeBuyer,
                  onChanged: (v) =>
                      updateLoan(input.copyWith(isFirstTimeHomeBuyer: v)),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    'loan_noncit_toggle'.tr(),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'loan_noncit_sub'.tr(),
                    style: const TextStyle(
                        fontSize: 10.5, color: AppColors.textMuted),
                  ),
                  activeTrackColor: AppColors.danger,
                  value: input.isNonCitizenBuyer,
                  onChanged: (v) =>
                      updateLoan(input.copyWith(isNonCitizenBuyer: v)),
                ),
                if (result.homeUpfrontCost!.nonCitizenRateApplied &&
                    result.homeUpfrontCost!.motStampDuty >
                        result.homeUpfrontCost!.localEquivalentMot)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'loan_noncit_diff'.tr(namedArgs: {
                        'amt': formatRm(
                          result.homeUpfrontCost!.motStampDuty -
                              result.homeUpfrontCost!.localEquivalentMot,
                          decimals: 0,
                        ),
                      }),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.danger,
                      ),
                    ),
                  ),
                const Divider(height: 10, color: AppColors.border),
                KeyValueRow(
                  label: 'loan_mot_stamp'.tr(),
                  value: result.homeUpfrontCost!.firstTimeExemptApplied
                      ? 'loan_exempt_badge'.tr()
                      : formatRm(result.homeUpfrontCost!.motStampDuty,
                          decimals: 0),
                  valueColor: (result.homeUpfrontCost!.firstTimeExemptApplied ||
                          result.homeUpfrontCost!.firstTimePartialExemptApplied)
                      ? AppColors.primary
                      : null,
                ),
                KeyValueRow(
                  label: 'loan_stamp_duty'.tr(),
                  value: result.homeUpfrontCost!.firstTimeExemptApplied
                      ? 'loan_exempt_badge'.tr()
                      : formatRm(result.homeUpfrontCost!.loanStampDuty,
                          decimals: 0),
                  valueColor: (result.homeUpfrontCost!.firstTimeExemptApplied ||
                          result.homeUpfrontCost!.firstTimePartialExemptApplied)
                      ? AppColors.primary
                      : null,
                ),
                if (result.homeUpfrontCost!.firstTimePartialExemptApplied &&
                    result.homeUpfrontCost!.stampDutySavedByFtb > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      'loan_ftb_saved'.tr(namedArgs: {
                        'amt': formatRm(
                          result.homeUpfrontCost!.stampDutySavedByFtb,
                          decimals: 0,
                        ),
                      }),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                KeyValueRow(
                  label: 'loan_spa_legal'.tr(),
                  value: formatRm(result.homeUpfrontCost!.spaLegalFee,
                      decimals: 0),
                ),
                KeyValueRow(
                  label: 'loan_loan_legal'.tr(),
                  value: formatRm(result.homeUpfrontCost!.loanLegalFee,
                      decimals: 0),
                ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    'loan_legal_sst_toggle'.tr(),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  activeTrackColor: AppColors.primary,
                  value: input.includeLegalSst8Pct,
                  onChanged: (v) =>
                      updateLoan(input.copyWith(includeLegalSst8Pct: v)),
                ),
                if (input.includeLegalSst8Pct)
                  KeyValueRow(
                    label: 'loan_legal_sst'.tr(),
                    value: formatRm(result.homeUpfrontCost!.legalSst8Pct,
                        decimals: 0),
                  ),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    'loan_subsale_toggle'.tr(),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'loan_subsale_sub'.tr(),
                    style: const TextStyle(
                        fontSize: 10.5, color: AppColors.textMuted),
                  ),
                  activeTrackColor: AppColors.primary,
                  value: input.isSubsale,
                  onChanged: (v) =>
                      updateLoan(input.copyWith(isSubsale: v)),
                ),
                if (input.isSubsale) ...[
                  if (result.homeUpfrontCost!.valuationFee > 0)
                    KeyValueRow(
                      label: 'loan_valuation_fee'.tr(),
                      value: formatRm(result.homeUpfrontCost!.valuationFee,
                          decimals: 0),
                    ),
                  KeyValueRow(
                    label: 'loan_disbursement_fee'.tr(),
                    value: formatRm(result.homeUpfrontCost!.disbursementFee,
                        decimals: 0),
                  ),
                ],
                const Divider(height: 10, color: AppColors.border),
                KeyValueRow(
                  label: 'loan_total_upfront_extra'.tr(),
                  value: formatRm(result.homeUpfrontCost!.totalStampAndLegal,
                      decimals: 0),
                  valueColor: AppColors.warning,
                  bold: true,
                ),
                KeyValueRow(
                  label: 'loan_total_cash_needed'.tr(),
                  value: formatRm(result.homeUpfrontCost!.totalCashNeeded,
                      decimals: 0),
                  valueColor: AppPalette.of(context).textDark,
                  bold: true,
                ),
                if (input.isFirstTimeHomeBuyer &&
                    input.price > 0 &&
                    input.price <= 750000) ...[
                  const SizedBox(height: 8),
                  () {
                    final cap = input.price <= 500000 ? 7000.0 : 5000.0;
                    final marginal = provider.salaryResult.marginalTaxRatePct;
                    final estYr1Int = result.amortizationMilestones.isNotEmpty
                        ? result.amortizationMilestones.first.cumulativeInterest
                        : 0.0;
                    final claimable = estYr1Int > 0
                        ? (estYr1Int < cap ? estYr1Int : cap)
                        : cap;
                    final est3YrSaved = claimable * (marginal / 100.0) * 3;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: AppPalette.of(context).primaryLight,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.primary.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.savings_outlined,
                              size: 15, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              marginal > 0
                                  ? 'loan_interest_relief_tip'.tr(namedArgs: {
                                      'cap': formatRm(cap, decimals: 0),
                                      'saved':
                                          formatRm(est3YrSaved, decimals: 0),
                                      'rate': marginal.toStringAsFixed(0),
                                    })
                                  : 'loan_interest_relief_cap_only'
                                      .tr(namedArgs: {
                                      'cap': formatRm(cap, decimals: 0),
                                    }),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600,
                                color: AppPalette.of(context).textDark,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }(),
                ],
                const Divider(height: 12, color: AppColors.border),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    'loan_ltv3_toggle'.tr(),
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    'loan_ltv3_sub'.tr(),
                    style: const TextStyle(
                        fontSize: 10.5, color: AppColors.textMuted),
                  ),
                  activeTrackColor: AppColors.warning,
                  value: _isThirdProperty70,
                  onChanged: (v) => setState(() => _isThirdProperty70 = v),
                ),
                if (_isThirdProperty70) ...[
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: p.warningLight,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning_amber_rounded,
                            size: 16, color: AppColors.warning),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'loan_ltv3_warn'.tr(namedArgs: {
                              'amt': formatRm(input.price * 0.30, decimals: 0),
                            }),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: p.textDark,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        TextButton(
                          style: TextButton.styleFrom(
                            backgroundColor: AppColors.warning,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: () {
                            _homeDownCtrl.text = '30';
                            updateLoan(
                              input.copyWith(
                                downPaymentMode: DownPaymentMode.percent,
                                downPaymentValue: 30,
                              ),
                            );
                          },
                          child: Text(
                            'loan_ltv3_btn'.tr(),
                            style: const TextStyle(
                                fontSize: 10.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const Divider(height: 12, color: AppColors.border),
                Text(
                  'loan_epf2_hdr'.tr(),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: p.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                MoneyInputField(
                  label: 'loan_epf2_bal'.tr(),
                  controller: _epf2BalCtrl,
                  onChanged: (v) => setState(() => _epf2Bal = v),
                ),
                if (_epf2Bal > 0 || input.price > 0) ...[
                  const SizedBox(height: 6),
                  () {
                    final epf2 = PayCalculator.calculateEpfHousingWithdrawal(
                      purchasePrice: input.price,
                      loanPrincipal: result.principal,
                      akaunSejahteraBalance: _epf2Bal,
                      totalCashNeeded: result.homeUpfrontCost!.totalCashNeeded,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KeyValueRow(
                          label: 'loan_epf2_cap'.tr(),
                          value: formatRm(epf2.formulaCap, decimals: 0),
                        ),
                        KeyValueRow(
                          label: 'loan_epf2_max'.tr(),
                          value: formatRm(epf2.maxEligible, decimals: 0),
                          valueColor: AppColors.primary,
                          bold: true,
                        ),
                        KeyValueRow(
                          label: 'loan_epf2_left'.tr(),
                          value: formatRm(epf2.remainingCashAfterEpf,
                              decimals: 0),
                          valueColor: p.textDark,
                          bold: true,
                        ),
                        const SizedBox(height: 6),
                        Divider(height: 12, color: p.border),
                        Text(
                          'loan_epf_vs_hdr'.tr(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: p.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: MoneyInputField(
                                label: 'loan_epf_vs_amt'.tr(),
                                controller: _epfVsAmtCtrl,
                                onChanged: (v) =>
                                    setState(() => _epfVsAmt = v),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: MoneyInputField(
                                label: 'loan_epf_vs_div'.tr(),
                                controller: _epfVsDivCtrl,
                                prefixText: null,
                                suffixText: '%',
                                onChanged: (v) => setState(
                                    () => _epfVsDiv = v.clamp(0, 15)),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        () {
                          final evm = PayCalculator.calculateEpfVsMortgage(
                            lumpSum: _epfVsAmt,
                            loanPrincipal: result.principal,
                            mortgageRatePct: result.annualRatePct,
                            remainingYears: result.tenureYears,
                            epfDividendPct: _epfVsDiv,
                          );
                          final keepWins = evm.keepEpfAdvantage >= 0;
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              KeyValueRow(
                                label: 'loan_epf_vs_int'.tr(),
                                value: formatRm(evm.mortgageInterestSaved,
                                    decimals: 0),
                              ),
                              KeyValueRow(
                                label: 'loan_epf_vs_lost'.tr(),
                                value: formatRm(evm.epfOpportunityCost,
                                    decimals: 0),
                              ),
                              const SizedBox(height: 4),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 7),
                                decoration: BoxDecoration(
                                  color: keepWins
                                      ? p.primaryLight
                                      : p.warningLight,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  keepWins
                                      ? 'loan_epf_vs_keep'.tr(namedArgs: {
                                          'amt': formatRm(
                                              evm.keepEpfAdvantage.abs(),
                                              decimals: 0),
                                        })
                                      : 'loan_epf_vs_pay'.tr(namedArgs: {
                                          'amt': formatRm(
                                              evm.keepEpfAdvantage.abs(),
                                              decimals: 0),
                                        }),
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    color: keepWins
                                        ? AppColors.primary
                                        : AppColors.warning,
                                  ),
                                ),
                              ),
                            ],
                          );
                        }(),
                      ],
                    );
                  }(),
                ],
                const Divider(height: 12, color: AppColors.border),
                MoneyInputField(
                  label: 'loan_mrta_input'.tr(),
                  controller: _mrtaCtrl,
                  onChanged: (v) =>
                      updateLoan(input.copyWith(mrtaAmount: v)),
                ),
                if (result.mrtaAmount > 0) ...[
                  const SizedBox(height: 4),
                  KeyValueRow(
                    label: 'loan_mrta_extra_int'.tr(namedArgs: {
                      'years': '${result.tenureYears}',
                    }),
                    value: '+${formatRm(result.mrtaExtraInterest, decimals: 0)}',
                    valueColor: AppColors.danger,
                    bold: true,
                  ),
                ],
                const SizedBox(height: 6),
                Text(
                  'loan_sas_2026_note'.tr(),
                  style: TextStyle(fontSize: 10, color: p.textMuted),
                ),
              ],
            ),
            ),
          ),
          if (result.amortizationMilestones.isNotEmpty) ...[
            const SizedBox(height: 10),
            AccordionCard(
              icon: Icons.bar_chart_rounded,
              iconColor: AppColors.navy,
              iconBg: p.surfaceInput,
              title: 'loan_amort_title'.tr(),
              subtitle: 'loan_amort_sub'.tr(),
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          'loan_amort_col_yr'.tr(),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          'loan_amort_col_bal'.tr(),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          'loan_amort_col_int'.tr(),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'loan_amort_col_share'.tr(),
                          textAlign: TextAlign.right,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 10, color: AppColors.border),
                  ...result.amortizationMilestones.map(
                    (m) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: Text(
                              'Y${m.year}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: AppColors.navy,
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                formatRmCompact(m.remainingBalance),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 3,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                formatRmCompact(m.cumulativeInterest),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.warning,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            flex: 2,
                            child: Text(
                              '${m.yearInterestSharePct.toStringAsFixed(0)}%',
                              textAlign: TextAlign.right,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: m.yearInterestSharePct >= 60
                                    ? AppColors.danger
                                    : AppColors.primary,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: _exportingCsv
                        ? null
                        : () => _exportAmortizationCsv(result),
                    icon: _exportingCsv
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.table_view_rounded, size: 16),
                    label: Text(
                      'loan_export_csv'.tr(),
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          AccordionCard(
            icon: Icons.bolt_rounded,
            title: 'loan_extra_title'.tr(),
            subtitle: 'loan_extra_sub'.tr(),
            badgeText: result.extraPaymentSavings != null
                ? '-${result.extraPaymentSavings!.yearsSaved.toStringAsFixed(1)}y'
                : null,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                MoneyInputField(
                  label: 'loan_extra_input'.tr(),
                  controller: _homeExtraCtrl,
                  onChanged: (v) =>
                      updateLoan(input.copyWith(extraMonthlyPayment: v)),
                ),
                if (result.extraPaymentSavings != null) ...[
                  const SizedBox(height: 8),
                  KeyValueRow(
                    label: 'loan_extra_years_saved'.tr(),
                    value: 'unit_years_short'.tr(namedArgs: {
                      'val': result.extraPaymentSavings!.yearsSaved.toStringAsFixed(1),
                    }),
                    valueColor: AppColors.primary,
                    bold: true,
                  ),
                  KeyValueRow(
                    label: 'loan_extra_interest_saved'.tr(),
                    value: formatRm(result.extraPaymentSavings!.interestSaved,
                        decimals: 0),
                    valueColor: AppColors.primary,
                    bold: true,
                  ),
                ],
                const SizedBox(height: 8),
                Divider(height: 16, color: p.border),
                Text(
                  'loan_pvi_header'.tr(),
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: p.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'loan_pvi_rate_label'.tr(),
                      style: TextStyle(fontSize: 11, color: p.textMuted),
                    ),
                    for (final r in [4.0, 5.5, 6.0])
                      ChoiceChip(
                        label: Text(
                          '${r.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: _pviReturnPct == r
                                ? Colors.white
                                : p.textDark,
                          ),
                        ),
                        selected: _pviReturnPct == r,
                        selectedColor: AppColors.primary,
                        backgroundColor: p.surfaceInput,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _pviReturnPct = r),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                if (input.extraMonthlyPayment <= 0)
                  Text(
                    'loan_pvi_need_extra'.tr(),
                    style: TextStyle(fontSize: 11, color: p.textMuted),
                  )
                else
                  () {
                    final pvi = PayCalculator.calculatePayVsInvest(
                      loanPrincipal: result.principal,
                      loanAnnualRatePct: result.annualRatePct,
                      tenureYears: result.tenureYears,
                      extraMonthly: input.extraMonthlyPayment,
                      investAnnualReturnPct: _pviReturnPct,
                    );
                    final invWins = pvi.investAdvantage >= 0;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KeyValueRow(
                          label: 'loan_pvi_pay_wealth'.tr(),
                          value: formatRm(pvi.payDownEndWealth, decimals: 0),
                        ),
                        KeyValueRow(
                          label: 'loan_pvi_inv_wealth'.tr(),
                          value: formatRm(pvi.investEndWealth, decimals: 0),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          invWins
                              ? 'loan_pvi_inv_wins'.tr(namedArgs: {
                                  'amt': formatRm(
                                      pvi.investAdvantage.abs(), decimals: 0),
                                })
                              : 'loan_pvi_pay_wins'.tr(namedArgs: {
                                  'amt': formatRm(
                                      pvi.investAdvantage.abs(), decimals: 0),
                                }),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: invWins
                                ? AppColors.secondary
                                : AppColors.primary,
                          ),
                        ),
                      ],
                    );
                  }(),
                const SizedBox(height: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: p.secondaryLight.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.info_outline_rounded,
                          size: 14, color: AppColors.secondary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'loan_extra_tip'.tr(),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: p.textDark,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          KeyedSubtree(
            key: _kRefi,
            child: AccordionCard(
            icon: Icons.sync_alt_rounded,
            iconColor: AppColors.secondary,
            iconBg: p.secondaryLight,
            title: 'loan_refi_title'.tr(),
            subtitle: 'loan_refi_sub'.tr(),
            badgeText: (result.refinanceEstimate != null &&
                    result.refinanceEstimate!.breakEvenMonths > 0)
                ? '${result.refinanceEstimate!.breakEvenMonths}m'
                : null,
            badgeColor: AppColors.secondary,
            badgeBgColor: p.secondaryLight,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'loan_refi_new_rate'.tr(),
                        controller: _refiRateCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            updateLoan(input.copyWith(refinanceNewRatePct: v)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MoneyInputField(
                        label: 'loan_refi_fees'.tr(),
                        controller: _refiFeesCtrl,
                        onChanged: (v) =>
                            updateLoan(input.copyWith(refinanceFees: v)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'loan_refi_pen_pct'.tr(),
                        controller: _refiPenCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _refiPenPct = v.clamp(0, 10)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MoneyInputField(
                        label: 'loan_refi_cashout'.tr(),
                        controller: _refiCashOutCtrl,
                        onChanged: (v) => setState(() => _refiCashOut = v),
                      ),
                    ),
                  ],
                ),
                if (input.refinanceNewRatePct > 0) ...[
                  const SizedBox(height: 8),
                  () {
                    final refiE = PayCalculator.calculateRefinanceEnhanced(
                      principal: result.principal,
                      currentMonthly: result.monthlyPayment,
                      tenureYears: result.tenureYears,
                      newRatePct: input.refinanceNewRatePct,
                      closingCosts: input.refinanceFees,
                      lockInPenaltyPct: _refiPenPct,
                      cashOutAmount: _refiCashOut,
                    );
                    if (refiE.monthlySavings <= 0 && _refiCashOut <= 0) {
                      return Text(
                        'loan_refi_no_save'.tr(),
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: AppColors.textMuted,
                        ),
                      );
                    }
                    return Column(
                      children: [
                        if (refiE.lockInPenaltyAmount > 0)
                          KeyValueRow(
                            label: 'loan_refi_pen_amt'.tr(),
                            value: formatRm(refiE.lockInPenaltyAmount,
                                decimals: 0),
                            valueColor: AppColors.warning,
                          ),
                        KeyValueRow(
                          label: 'loan_refi_total_upfront'.tr(),
                          value: formatRm(refiE.totalUpfrontCosts, decimals: 0),
                        ),
                        if (refiE.monthlySavings > 0) ...[
                          KeyValueRow(
                            label: 'loan_refi_monthly_save'.tr(),
                            value: formatRm(refiE.monthlySavings),
                            valueColor: AppColors.primary,
                            bold: true,
                          ),
                          KeyValueRow(
                            label: 'loan_refi_breakeven'.tr(),
                            value: 'loan_refi_months'.tr(namedArgs: {
                              'm': '${refiE.breakEvenMonths}',
                            }),
                            bold: true,
                          ),
                        ],
                        if (_refiCashOut > 0) ...[
                          KeyValueRow(
                            label: 'loan_refi_cashout_mo'.tr(),
                            value: 'unit_per_month'.tr(namedArgs: {
                              'amt': formatRm(refiE.cashOutMonthly10Yr),
                            }),
                            valueColor: AppColors.warning,
                          ),
                          KeyValueRow(
                            label: 'loan_refi_combined'.tr(),
                            value: 'unit_per_month'.tr(namedArgs: {
                              'amt': formatRm(refiE.combinedNewMonthly),
                            }),
                            bold: true,
                          ),
                        ],
                      ],
                    );
                  }(),
                ],
              ],
            ),
            ),
          ),
          const SizedBox(height: 10),
          // MRTA Bundle vs Unbundled + MLTA
          () {
            final cmp = PayCalculator.calculateMrtaVsMlta(
              principal: result.principal,
              tenureYears: result.tenureYears,
              bundledRatePct: input.annualRatePct,
              mrtaFinanced: input.mrtaAmount > 0 ? input.mrtaAmount : 15000,
              unbundledRatePct: _mrtaUnbRate,
              annualMltaPremium: _mltaYr,
            );
            final mltaWins = cmp.unbundledAdvantage >= 0;
            return KeyedSubtree(
              key: _kMrta,
              child: AccordionCard(
              icon: Icons.shield_outlined,
              iconColor: AppColors.secondary,
              iconBg: p.secondaryLight,
              title: 'loan_mrta_cmp_title'.tr(),
              subtitle: 'loan_mrta_cmp_sub'.tr(),
              badgeText: formatRm(cmp.unbundledAdvantage.abs(), decimals: 0),
              badgeColor: mltaWins ? AppColors.primary : AppColors.secondary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_mrta_unbundled_rate'.tr(),
                          controller: _mrtaUnbRateCtrl,
                          prefixText: null,
                          suffixText: '%',
                          onChanged: (v) =>
                              setState(() => _mrtaUnbRate = v.clamp(0, 20)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_mrta_mlta_yr'.tr(),
                          controller: _mltaYrCtrl,
                          onChanged: (v) => setState(() => _mltaYr = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: !mltaWins ? p.primaryLight : p.surfaceInput,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: !mltaWins
                                  ? AppColors.primary.withValues(alpha: 0.35)
                                  : p.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'loan_mrta_card_bundled'.tr(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: !mltaWins
                                      ? AppColors.primary
                                      : p.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${input.annualRatePct.toStringAsFixed(2)}% p.a.',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.textMuted,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  formatRm(cmp.bundledTotalCost, decimals: 0),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: !mltaWins
                                        ? AppColors.primary
                                        : p.textDark,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: mltaWins ? p.primaryLight : p.surfaceInput,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: mltaWins
                                  ? AppColors.primary.withValues(alpha: 0.35)
                                  : p.border,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'loan_mrta_card_unbundled'.tr(),
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: mltaWins
                                      ? AppColors.primary
                                      : AppColors.secondary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_mrtaUnbRate.toStringAsFixed(2)}% p.a.',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.textMuted,
                                ),
                              ),
                              const SizedBox(height: 3),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  formatRm(cmp.unbundledTotalCost, decimals: 0),
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w900,
                                    color: mltaWins
                                        ? AppColors.primary
                                        : p.textDark,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Container(
                    width: double.infinity,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: mltaWins ? p.primaryLight : p.secondaryLight,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      mltaWins
                          ? 'loan_mrta_mlta_wins'.tr(namedArgs: {
                              'amt': formatRm(cmp.unbundledAdvantage.abs(),
                                  decimals: 0),
                            })
                          : 'loan_mrta_mrta_wins'.tr(namedArgs: {
                              'amt': formatRm(cmp.unbundledAdvantage.abs(),
                                  decimals: 0),
                            }),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color:
                            mltaWins ? AppColors.primary : AppColors.secondary,
                      ),
                    ),
                  ),
                ],
              ),
              ),
            );
          }(),
          const SizedBox(height: 10),
          // Rental Yield & Net Cash Flow (Investment Property)
          () {
            final yld = PayCalculator.calculateRentalYield(
              propertyPrice: result.price,
              monthlyMortgage: result.monthlyPayment,
              monthlyRent: _yieldRent,
              vacancyMonthsPerYear: _yieldVac,
              monthlyMaintenance: _yieldMaint,
              annualFireAndCukai: _yieldTax,
              annualRepairPctOfRent: _yieldRep,
              agentMonthsPerYear: _yieldAgent,
            );
            final positiveCf = yld.monthlyNetCashFlow >= 0;
            final yr1IntOnly = result.amortizationMilestones.isNotEmpty
                ? result.amortizationMilestones.first.cumulativeInterest
                : 0.0;
            final rTax = PayCalculator.calculateRentalTaxSection4d(
              effectiveAnnualRent: yld.effectiveAnnualRent,
              yr1InterestOnly: yr1IntOnly,
              annualNonInterestCosts: yld.annualHoldingCosts,
              marginalTaxRatePct: provider.salaryResult.marginalTaxRatePct,
            );
            return KeyedSubtree(
              key: _kYield,
              child: AccordionCard(
              icon: Icons.apartment_rounded,
              iconColor: positiveCf ? AppColors.primary : AppColors.danger,
              iconBg: positiveCf ? p.primaryLight : const Color(0xFFFEE2E2),
              title: 'loan_yield_title'.tr(),
              subtitle: 'loan_yield_sub'.tr(),
              badgeText: '${yld.netYieldPct.toStringAsFixed(1)}%',
              badgeColor: positiveCf ? AppColors.primary : AppColors.danger,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_yield_rent'.tr(),
                          controller: _yieldRentCtrl,
                          onChanged: (v) => setState(() => _yieldRent = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_yield_vac'.tr(),
                          controller: _yieldVacCtrl,
                          prefixText: null,
                          onChanged: (v) =>
                              setState(() => _yieldVac = v.clamp(0, 12)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_yield_maint'.tr(),
                          controller: _yieldMaintCtrl,
                          onChanged: (v) => setState(() => _yieldMaint = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_yield_tax'.tr(),
                          controller: _yieldTaxCtrl,
                          onChanged: (v) => setState(() => _yieldTax = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_yield_rep'.tr(),
                          controller: _yieldRepCtrl,
                          prefixText: null,
                          suffixText: '%',
                          onChanged: (v) =>
                              setState(() => _yieldRep = v.clamp(0, 50)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_yield_agent'.tr(),
                          controller: _yieldAgentCtrl,
                          prefixText: null,
                          onChanged: (v) =>
                              setState(() => _yieldAgent = v.clamp(0, 4)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  KeyValueRow(
                    label: 'loan_yield_gross'.tr(),
                    value: '${yld.grossYieldPct.toStringAsFixed(2)}%',
                  ),
                  KeyValueRow(
                    label: 'loan_yield_net'.tr(),
                    value: '${yld.netYieldPct.toStringAsFixed(2)}%',
                    valueColor: AppColors.primary,
                    bold: true,
                  ),
                  KeyValueRow(
                    label: 'loan_yield_cf'.tr(),
                    value: 'unit_per_month'.tr(namedArgs: {
                      'amt':
                          '${positiveCf ? '+' : ''}${formatRm(yld.monthlyNetCashFlow)}',
                    }),
                    valueColor: positiveCf ? AppColors.primary : AppColors.danger,
                    bold: true,
                  ),
                  KeyValueRow(
                    label: 'loan_yield_be'.tr(),
                    value: 'unit_per_month'.tr(namedArgs: {
                      'amt': formatRm(yld.breakEvenMonthlyRent, decimals: 0),
                    }),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: p.surfaceInput,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'loan_rtax_hdr'.tr(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: p.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        KeyValueRow(
                          label: 'loan_rtax_int'.tr(),
                          value: formatRm(rTax.yr1InterestDeductible,
                              decimals: 0),
                        ),
                        KeyValueRow(
                          label: 'loan_rtax_net'.tr(),
                          value:
                              formatRm(rTax.taxableNetRental, decimals: 0),
                        ),
                        KeyValueRow(
                          label: 'loan_rtax_est'.tr(namedArgs: {
                            'rate': provider.salaryResult.marginalTaxRatePct
                                .toStringAsFixed(0),
                          }),
                          value:
                              formatRm(rTax.estimatedRentalTax, decimals: 0),
                          valueColor: rTax.estimatedRentalTax > 0
                              ? AppColors.warning
                              : AppColors.primary,
                          bold: true,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'loan_rtax_note'.tr(),
                          style: TextStyle(fontSize: 10, color: p.textMuted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              ),
            );
          }(),
          const SizedBox(height: 10),
          // LPPSA 4% vs Commercial Bank Comparison
          () {
            final lppsa = PayCalculator.calculateLoan(
              input.copyWith(annualRatePct: 4.0, mrtaAmount: 0),
            );
            final bankOpr = PayCalculator.calculateLoan(
              input.copyWith(
                  annualRatePct: input.annualRatePct + 0.5, mrtaAmount: 0),
            );
            return KeyedSubtree(
              key: _kLppsa,
              child: AccordionCard(
              icon: Icons.account_balance_outlined,
              iconColor: AppColors.teal,
              iconBg: p.primaryLight,
              title: 'loan_lppsa_title'.tr(),
              subtitle: 'loan_lppsa_sub'.tr(),
              badgeText: formatRm(lppsa.monthlyPayment, decimals: 0),
              badgeColor: AppColors.teal,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KeyValueRow(
                    label: 'loan_lppsa_fixed'.tr(),
                    value: 'unit_per_month'.tr(namedArgs: {
                      'amt': formatRm(lppsa.monthlyPayment),
                    }),
                    valueColor: AppColors.primary,
                    bold: true,
                  ),
                  KeyValueRow(
                    label: 'loan_lppsa_bank'.tr(namedArgs: {
                      'rate': input.annualRatePct.toStringAsFixed(2),
                    }),
                    value: 'unit_per_month'.tr(namedArgs: {
                      'amt': formatRm(result.monthlyPayment),
                    }),
                  ),
                  KeyValueRow(
                    label: 'loan_lppsa_bank_opr'.tr(namedArgs: {
                      'rate': (input.annualRatePct + 0.5).toStringAsFixed(2),
                    }),
                    value: 'unit_per_month'.tr(namedArgs: {
                      'amt': formatRm(bankOpr.monthlyPayment),
                    }),
                    valueColor: AppColors.warning,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'loan_lppsa_note'.tr(),
                    style: TextStyle(
                      fontSize: 10.5,
                      color: p.textMuted,
                      height: 1.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: p.surfaceInput,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: p.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'loan_islamic_hdr'.tr(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: p.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        MoneyInputField(
                          label: 'loan_islamic_ceil'.tr(),
                          controller: _islamicCeilCtrl,
                          prefixText: null,
                          suffixText: '%',
                          onChanged: (v) =>
                              setState(() => _islamicCeilPct = v.clamp(0, 20)),
                        ),
                        const SizedBox(height: 6),
                        () {
                          final isl =
                              PayCalculator.calculateIslamicSellingPrice(
                            principal: result.principal,
                            applicableRatePct: result.annualRatePct,
                            ceilingRatePct: _islamicCeilPct,
                            tenureYears: result.tenureYears,
                          );
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              KeyValueRow(
                                label: 'loan_islamic_sp'.tr(),
                                value:
                                    formatRm(isl.sellingPrice, decimals: 0),
                                bold: true,
                              ),
                              KeyValueRow(
                                label: 'loan_islamic_ibra'.tr(namedArgs: {
                                  'rate':
                                      result.annualRatePct.toStringAsFixed(2),
                                }),
                                value: formatRm(isl.maxProjectedIbraRebate,
                                    decimals: 0),
                                valueColor: AppColors.primary,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'loan_islamic_note'.tr(),
                                style: TextStyle(
                                    fontSize: 10, color: p.textMuted),
                              ),
                            ],
                          );
                        }(),
                      ],
                    ),
                  ),
                ],
              ),
              ),
            );
          }(),
          const SizedBox(height: 10),
          // Rent vs Buy & Real Ownership Monthly Cost
          () {
            final upfront = result.homeUpfrontCost?.totalCashNeeded ??
                result.downPaymentAmount;
            final rvb = PayCalculator.calculateRentVsBuy(
              propertyPrice: result.price,
              loanPrincipal: result.principal,
              loanAnnualRatePct: result.annualRatePct,
              loanTenureYears: result.tenureYears,
              upfrontCashNeeded: upfront,
              monthlyRent: _rvbRent,
              monthlyMaintenance: _rvbMaint,
              annualFireAndCukai: _rvbAnnualTax,
              horizonYears: _rvbHorizon,
              investmentReturnPct: _rvbInvRate,
              propertyGrowthPct: _rvbPropGrowth,
            );
            final buyWins = rvb.buyAdvantage >= 0;
            return KeyedSubtree(
              key: _kRvb,
              child: AccordionCard(
              icon: Icons.compare_arrows_rounded,
              iconColor: AppColors.secondary,
              iconBg: p.secondaryLight,
              title: 'loan_rvb_title'.tr(),
              subtitle: 'loan_rvb_sub'.tr(),
              badgeText: formatRm(rvb.ownerTrueMonthlyYear1, decimals: 0),
              badgeColor: AppColors.secondary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_rvb_rent'.tr(),
                          controller: _rvbRentCtrl,
                          onChanged: (v) => setState(() => _rvbRent = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_rvb_maint'.tr(),
                          controller: _rvbMaintCtrl,
                          onChanged: (v) => setState(() => _rvbMaint = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_rvb_annual_tax'.tr(),
                          controller: _rvbAnnualTaxCtrl,
                          onChanged: (v) => setState(() => _rvbAnnualTax = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_rvb_horizon'.tr(),
                          controller: _rvbHorizonCtrl,
                          prefixText: null,
                          allowDecimal: false,
                          onChanged: (v) => setState(
                            () => _rvbHorizon = v.round().clamp(1, 35),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_rvb_inv_rate'.tr(),
                          controller: _rvbInvRateCtrl,
                          prefixText: null,
                          suffixText: '%',
                          onChanged: (v) => setState(
                            () => _rvbInvRate = v.clamp(0, 20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_rvb_prop_growth'.tr(),
                          controller: _rvbPropGrowthCtrl,
                          prefixText: null,
                          suffixText: '%',
                          onChanged: (v) => setState(
                            () => _rvbPropGrowth = v.clamp(0, 15),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  KeyValueRow(
                    label: 'loan_rvb_true_mo'.tr(),
                    value: 'unit_per_month'.tr(namedArgs: {
                      'amt': formatRm(rvb.ownerTrueMonthlyYear1),
                    }),
                    bold: true,
                  ),
                  KeyValueRow(
                    label: 'loan_rvb_buyer_eq'.tr(),
                    value: formatRm(rvb.buyerEquity, decimals: 0),
                  ),
                  KeyValueRow(
                    label: 'loan_rvb_renter_nw'.tr(),
                    value: formatRm(rvb.renterNetWorth, decimals: 0),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: buyWins ? p.primaryLight : p.secondaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      buyWins
                          ? 'loan_rvb_buy_wins'.tr(namedArgs: {
                              'amt':
                                  formatRm(rvb.buyAdvantage.abs(), decimals: 0),
                            })
                          : 'loan_rvb_rent_wins'.tr(namedArgs: {
                              'amt':
                                  formatRm(rvb.buyAdvantage.abs(), decimals: 0),
                            }),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: buyWins ? AppColors.primary : AppColors.secondary,
                      ),
                    ),
                  ),
                  Divider(height: 16, color: p.border),
                  Text(
                    'loan_tenancy_hdr'.tr(),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: p.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_tenancy_yrs'.tr(),
                          controller: _tenancyYrsCtrl,
                          prefixText: null,
                          allowDecimal: false,
                          onChanged: (v) => setState(
                            () => _tenancyYrs = v.round().clamp(1, 20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_tenancy_dups'.tr(),
                          controller: _tenancyDupsCtrl,
                          prefixText: null,
                          allowDecimal: false,
                          onChanged: (v) => setState(
                            () => _tenancyDups = v.round().clamp(0, 10),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  () {
                    final stamp = PayCalculator.calculateTenancyStampDuty(
                      monthlyRent: _rvbRent,
                      tenureYears: _tenancyYrs,
                      duplicateCopies: _tenancyDups,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KeyValueRow(
                          label: 'loan_tenancy_orig'.tr(namedArgs: {
                            'r': '${stamp.ratePer250}',
                          }),
                          value: formatRm(stamp.originalDuty, decimals: 0),
                        ),
                        KeyValueRow(
                          label: 'loan_tenancy_tot'.tr(),
                          value: formatRm(stamp.totalDuty, decimals: 0),
                          valueColor: AppColors.primary,
                          bold: true,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'loan_tenancy_note'.tr(),
                          style: TextStyle(fontSize: 10, color: p.textMuted),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'loan_sas_2026_note'.tr(),
                          style: TextStyle(fontSize: 10, color: p.textMuted),
                        ),
                        Divider(height: 14, color: p.border),
                        Text(
                          'loan_movein_hdr'.tr(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: p.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        KeyValueRow(
                          label: 'loan_movein_dep'.tr(),
                          value: formatRm(_rvbRent * 3.5, decimals: 0),
                        ),
                        KeyValueRow(
                          label: 'loan_movein_tot'.tr(),
                          value: formatRm(
                            (_rvbRent * 3.5) + stamp.totalDuty,
                            decimals: 0,
                          ),
                          valueColor: AppColors.primary,
                          bold: true,
                        ),
                      ],
                    );
                  }(),
                ],
              ),
              ),
            );
          }(),
          if (!input.isSubsale) ...[
            const SizedBox(height: 10),
            // Under-Construction Progressive Interest
            () {
              final prog = PayCalculator.calculateProgressiveInterest(
                loanPrincipal: result.principal,
                annualRatePct: result.annualRatePct,
                constructionMonths: _progMonths,
                monthlyRentWhileWaiting: _progRent,
              );
              return KeyedSubtree(
                key: _kProg,
                child: AccordionCard(
                icon: Icons.construction_rounded,
                iconColor: AppColors.warning,
                iconBg: p.warningLight,
                title: 'loan_prog_title'.tr(),
                subtitle: 'loan_prog_sub'.tr(),
                badgeText: formatRm(prog.totalPreVpInterest, decimals: 0),
                badgeColor: AppColors.warning,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: MoneyInputField(
                            label: 'loan_prog_months'.tr(),
                            controller: _progMonthsCtrl,
                            prefixText: null,
                            allowDecimal: false,
                            onChanged: (v) => setState(
                              () => _progMonths = v.round().clamp(6, 60),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: MoneyInputField(
                            label: 'loan_prog_rent'.tr(),
                            controller: _progRentCtrl,
                            onChanged: (v) => setState(() => _progRent = v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final st in prog.stages)
                      KeyValueRow(
                        label: st.labelKey.tr(),
                        value: 'unit_per_month'.tr(namedArgs: {
                          'amt': formatRm(st.monthlyInterest, decimals: 0),
                        }),
                      ),
                    Divider(height: 14, color: p.border),
                    KeyValueRow(
                      label: 'loan_prog_peak'.tr(),
                      value: 'unit_per_month'.tr(namedArgs: {
                        'amt': formatRm(prog.peakMonthlyInterest, decimals: 0),
                      }),
                      valueColor: AppColors.warning,
                      bold: true,
                    ),
                    KeyValueRow(
                      label: 'loan_prog_peak_rent'.tr(),
                      value: 'unit_per_month'.tr(namedArgs: {
                        'amt': formatRm(prog.peakCombinedWithRent, decimals: 0),
                      }),
                      valueColor: AppColors.danger,
                      bold: true,
                    ),
                    KeyValueRow(
                      label: 'loan_prog_total'.tr(),
                      value: formatRm(prog.totalPreVpInterest, decimals: 0),
                      valueColor: AppColors.warning,
                      bold: true,
                    ),
                    Divider(height: 14, color: p.border),
                    () {
                      final lad = PayCalculator.calculateHdaLad(
                        spaPrice: input.price,
                        lateDays: _ladDays,
                      );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'loan_lad_hdr'.tr(),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: p.textDark,
                            ),
                          ),
                          const SizedBox(height: 6),
                          MoneyInputField(
                            label: 'loan_lad_days'.tr(),
                            controller: _ladDaysCtrl,
                            prefixText: null,
                            allowDecimal: false,
                            onChanged: (v) => setState(
                                () => _ladDays = v.round().clamp(0, 3650)),
                          ),
                          const SizedBox(height: 6),
                          KeyValueRow(
                            label: 'loan_lad_daily'.tr(),
                            value: formatRm(lad.dailyRate),
                          ),
                          Divider(height: 10, color: p.border),
                          KeyValueRow(
                            label: 'loan_lad_tot'.tr(),
                            value: formatRm(lad.ladAmount, decimals: 0),
                            valueColor: AppColors.primary,
                            bold: true,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            lad.withinTribunalCap
                                ? 'loan_lad_trib'.tr()
                                : 'loan_lad_court'.tr(),
                            style: TextStyle(
                              fontSize: 10,
                              color: lad.withinTribunalCap
                                  ? p.textMuted
                                  : AppColors.warning,
                            ),
                          ),
                        ],
                      );
                    }(),
                  ],
                ),
                ),
              );
            }(),
          ],
          const SizedBox(height: 10),
          () {
            final rpgt = PayCalculator.calculateRpgt(
              acquisitionPrice: _rpgtBuy,
              disposalPrice: _rpgtSell,
              allowableCosts: _rpgtCosts,
              holdingYears: _rpgtYears,
              isCitizenOrPr: _rpgtCitizen,
            );
            return KeyedSubtree(
              key: _kRpgt,
              child: AccordionCard(
              icon: Icons.sell_outlined,
              iconColor: AppColors.warning,
              iconBg: AppPalette.of(context).warningLight,
              title: 'loan_rpgt_title'.tr(),
              subtitle: 'loan_rpgt_sub'.tr(),
              badgeText: rpgt.estimatedTax > 0
                  ? formatRm(rpgt.estimatedTax, decimals: 0)
                  : '0%',
              badgeColor: rpgt.estimatedTax > 0
                  ? AppColors.warning
                  : AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_rpgt_buy'.tr(),
                          controller: _rpgtBuyCtrl,
                          onChanged: (v) => setState(() => _rpgtBuy = v),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_rpgt_sell'.tr(),
                          controller: _rpgtSellCtrl,
                          onChanged: (v) => setState(() => _rpgtSell = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_rpgt_costs'.tr(),
                          controller: _rpgtCostsCtrl,
                          onChanged: (v) => setState(() => _rpgtCosts = v),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_rpgt_years'.tr(),
                          controller: _rpgtYearsCtrl,
                          prefixText: null,
                          allowDecimal: false,
                          onChanged: (v) =>
                              setState(() => _rpgtYears = v.round().clamp(1, 50)),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      'loan_rpgt_citizen'.tr(),
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    activeTrackColor: AppColors.primary,
                    value: _rpgtCitizen,
                    onChanged: (v) => setState(() => _rpgtCitizen = v),
                  ),
                  KeyValueRow(
                    label: 'loan_rpgt_gain'.tr(),
                    value: formatRm(rpgt.chargeableGain, decimals: 0),
                  ),
                  KeyValueRow(
                    label: 'loan_rpgt_rate'.tr(),
                    value: '${rpgt.ratePct.toStringAsFixed(0)}%',
                  ),
                  KeyValueRow(
                    label: 'loan_rpgt_tax'.tr(),
                    value: formatRm(rpgt.estimatedTax, decimals: 0),
                    valueColor: rpgt.estimatedTax > 0
                        ? AppColors.danger
                        : AppColors.primary,
                    bold: true,
                  ),
                  if (_rpgtCitizen && rpgt.lifetimeExemptionAmount > 0) ...[
                    const SizedBox(height: 4),
                    Text(
                      'loan_rpgt_exempt_note'.tr(namedArgs: {
                        'amt':
                            formatRm(rpgt.lifetimeExemptionAmount, decimals: 0),
                      }),
                      style: TextStyle(
                        fontSize: 10.5,
                        color: AppPalette.of(context).textMuted,
                      ),
                    ),
                  ],
                ],
              ),
              ),
            );
          }(),
        ] else if (!isHome) ...[
          AccordionCard(
            icon: Icons.health_and_safety_outlined,
            iconColor: carCheck.passes12MonthRule
                ? AppColors.primary
                : AppColors.warning,
            iconBg: carCheck.passes12MonthRule
                ? p.primaryLight
                : p.warningLight,
            title: 'loan_car_rule_title'.tr(),
            subtitle: 'loan_car_rule_sub'.tr(namedArgs: {
              'gross': formatRm(provider.salaryResult.grossMonthly, decimals: 0),
            }),
            badgeText: formatRm(carCheck.trueMonthlyCost, decimals: 0),
            badgeColor: carCheck.passes12MonthRule
                ? AppColors.primary
                : AppColors.warning,
            badgeBgColor: carCheck.passes12MonthRule
                ? p.primaryLight
                : p.warningLight,
            child: Column(
              children: [
                KeyValueRow(
                  label: 'loan_car_price_months'.tr(namedArgs: {
                    'max': formatRm(carCheck.recommendedMaxCarPrice, decimals: 0),
                  }),
                  value: 'unit_months_short'.tr(namedArgs: {
                    'val': carCheck.priceInSalaryMonths.toStringAsFixed(1),
                  }),
                  valueColor: carCheck.passes12MonthRule
                      ? AppColors.primary
                      : AppColors.warning,
                  bold: true,
                ),
                KeyValueRow(
                  label: 'loan_car_inst_share'.tr(),
                  value: formatPercent(carCheck.instalmentShareOfNetPct),
                  valueColor: carCheck.passes15PctRule
                      ? AppColors.primary
                      : AppColors.danger,
                  bold: true,
                ),
                const SizedBox(height: 8),
                MoneyInputField(
                  label: 'loan_car_running_input'.tr(),
                  controller: _carRunningCtrl,
                  onChanged: (v) =>
                      updateLoan(input.copyWith(carRunningCostMonthly: v)),
                ),
                const SizedBox(height: 6),
                KeyValueRow(
                  label: 'loan_car_true_cost'.tr(),
                  value: 'unit_per_month'.tr(namedArgs: {
                    'amt': formatRm(carCheck.trueMonthlyCost),
                  }),
                  valueColor: p.textDark,
                  bold: true,
                ),
                Divider(height: 14, color: p.border),
                () {
                  final tco = PayCalculator.calculateCarTco5Yr(
                    carPrice: input.price,
                    totalLoanInterest: result.totalInterest,
                    loanTenureYears: result.tenureYears,
                    monthlyRunningCost: input.carRunningCostMonthly,
                    resalePctAt5Yr: _tcoResalePct,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'loan_tco_hdr'.tr(),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: p.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      MoneyInputField(
                        label: 'loan_tco_resale'.tr(),
                        controller: _tcoResaleCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) => setState(
                            () => _tcoResalePct = v.clamp(0, 100)),
                      ),
                      const SizedBox(height: 6),
                      KeyValueRow(
                        label: 'loan_tco_dep'.tr(),
                        value: formatRm(tco.depreciation5Yr, decimals: 0),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: p.warningLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.30),
                          ),
                        ),
                        child: KeyValueRow(
                          label: 'loan_tco_mo'.tr(),
                          value: 'unit_per_month'.tr(namedArgs: {
                            'amt': formatRm(tco.trueMonthlyTco, decimals: 0),
                          }),
                          valueColor: AppColors.warning,
                          bold: true,
                        ),
                      ),
                    ],
                  );
                }(),
              ],
            ),
          ),
          if (isCarFlat && result.carEarlySettlement != null) ...[
            const SizedBox(height: 10),
            AccordionCard(
              icon: Icons.history_toggle_off_rounded,
              iconColor: AppColors.warning,
              iconBg: p.warningLight,
              title: 'loan_car_settle_title'.tr(),
              subtitle: 'loan_car_settle_sub'.tr(),
              badgeText: formatRm(
                result.carEarlySettlement!.rule78SettlementAmount,
                decimals: 0,
              ),
              badgeColor: AppColors.warning,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MoneyInputField(
                    label: 'loan_car_months_paid'.tr(),
                    controller: _carMonthsPaidCtrl,
                    prefixText: null,
                    allowDecimal: false,
                    onChanged: (v) => updateLoan(
                      input.copyWith(
                        carMonthsPaid:
                            v.round().clamp(1, (result.totalMonths - 1).clamp(1, 108)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: p.surfaceInput,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: p.border),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'loan_car_rebate'.tr(),
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                  color: p.textMuted,
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  formatRm(
                                    result.carEarlySettlement!
                                        .rule78InterestRebate,
                                    decimals: 0,
                                  ),
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: p.textDark,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: p.primaryLight,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'loan_car_settle_2026'.tr(),
                                style: const TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  formatRm(
                                    result.carEarlySettlement!
                                        .reducingSettlementAmount,
                                    decimals: 0,
                                  ),
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  KeyValueRow(
                    label: 'loan_car_settle_78'.tr(),
                    value: formatRm(
                      result.carEarlySettlement!.rule78SettlementAmount,
                      decimals: 0,
                    ),
                    bold: true,
                  ),
                  if (result.carEarlySettlement!.differenceSavedVsRule78 > 0)
                    KeyValueRow(
                      label: 'loan_car_settle_diff'.tr(),
                      value: formatRm(
                        result.carEarlySettlement!.differenceSavedVsRule78,
                        decimals: 0,
                      ),
                      valueColor: AppColors.danger,
                      bold: true,
                    ),
                  const SizedBox(height: 6),
                  Divider(height: 14, color: p.border),
                  MoneyInputField(
                    label: 'loan_car_tradein_label'.tr(),
                    controller: _carTradeInCtrl,
                    onChanged: (v) => setState(() => _carTradeIn = v),
                  ),
                  if (_carTradeIn > 0) ...[
                    const SizedBox(height: 6),
                    () {
                      final eq = _carTradeIn -
                          result.carEarlySettlement!.rule78SettlementAmount;
                      final isPos = eq >= 0;
                      return KeyValueRow(
                        label: isPos
                            ? 'loan_car_pos_eq'.tr()
                            : 'loan_car_neg_eq'.tr(),
                        value:
                            '${isPos ? '+' : '-'}${formatRm(eq.abs(), decimals: 0)}',
                        valueColor:
                            isPos ? AppColors.primary : AppColors.danger,
                        bold: true,
                      );
                    }(),
                  ],
                  const SizedBox(height: 6),
                  Text(
                    'loan_car_settle_tip'.tr(),
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textMuted,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 10),
          // 2026 JPJ EV Road Tax & NCD Claim Decision
          () {
            final ev = PayCalculator.calculateEvRoadTax2026(motorKw: _evKw);
            final ncd = PayCalculator.calculateNcdClaimDecision(
              baseAnnualPremium: _ncdBase,
              currentNcdPct: _ncdPct,
              repairBill: _ncdRepair,
            );
            return AccordionCard(
              icon: Icons.electric_car_rounded,
              iconColor: AppColors.teal,
              iconBg: p.primaryLight,
              title: 'loan_ev_title'.tr(),
              subtitle: 'loan_ev_sub'.tr(),
              badgeText: formatRm(ev.annualRoadTax, decimals: 0),
              badgeColor: AppColors.teal,
              badgeBgColor: p.primaryLight,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      ChoiceChip(
                        label: Text(
                          'loan_rt_ev'.tr(),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: !_roadTaxIsIce ? Colors.white : p.textDark,
                          ),
                        ),
                        selected: !_roadTaxIsIce,
                        selectedColor: AppColors.teal,
                        backgroundColor: p.surfaceInput,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _roadTaxIsIce = false),
                      ),
                      ChoiceChip(
                        label: Text(
                          'loan_rt_ice'.tr(),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: _roadTaxIsIce ? Colors.white : p.textDark,
                          ),
                        ),
                        selected: _roadTaxIsIce,
                        selectedColor: AppColors.navy,
                        backgroundColor: p.surfaceInput,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _roadTaxIsIce = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (_roadTaxIsIce) ...[
                    () {
                      final ice = PayCalculator.calculateIceRoadTax(
                        engineCc: _iceCc,
                        isEastMalaysia: _iceEastMy,
                      );
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          MoneyInputField(
                            label: 'loan_ice_cc'.tr(),
                            controller: _iceCcCtrl,
                            prefixText: null,
                            suffixText: 'cc',
                            allowDecimal: false,
                            onChanged: (v) =>
                                setState(() => _iceCc = v.round()),
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 6,
                            children: [
                              ChoiceChip(
                                label: Text(
                                  'loan_ice_pen'.tr(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: !_iceEastMy
                                        ? AppColors.primary
                                        : p.textDark,
                                  ),
                                ),
                                selected: !_iceEastMy,
                                selectedColor: p.primaryLight,
                                backgroundColor: p.surfaceInput,
                                side: BorderSide(
                                  color: !_iceEastMy
                                      ? AppColors.primary
                                      : p.border,
                                  width: !_iceEastMy ? 1.2 : 1.0,
                                ),
                                showCheckmark: false,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) =>
                                    setState(() => _iceEastMy = false),
                              ),
                              ChoiceChip(
                                label: Text(
                                  'loan_ice_em'.tr(),
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: _iceEastMy
                                        ? AppColors.primary
                                        : p.textDark,
                                  ),
                                ),
                                selected: _iceEastMy,
                                selectedColor: p.primaryLight,
                                backgroundColor: p.surfaceInput,
                                side: BorderSide(
                                  color: _iceEastMy
                                      ? AppColors.primary
                                      : p.border,
                                  width: _iceEastMy ? 1.2 : 1.0,
                                ),
                                showCheckmark: false,
                                visualDensity: VisualDensity.compact,
                                onSelected: (_) =>
                                    setState(() => _iceEastMy = true),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          KeyValueRow(
                            label: 'loan_ice_tax'.tr(),
                            value: 'unit_per_year'.tr(namedArgs: {
                              'amt': formatRm(ice.annualRoadTax, decimals: 0),
                            }),
                            valueColor: AppColors.primary,
                            bold: true,
                          ),
                          Text(
                            'loan_ice_approx'.tr(),
                            style: TextStyle(fontSize: 10, color: p.textMuted),
                          ),
                        ],
                      );
                    }(),
                  ] else ...[
                    MoneyInputField(
                      label: 'loan_ev_kw'.tr(),
                      controller: _evKwCtrl,
                      prefixText: null,
                      suffixText: 'kW',
                      onChanged: (v) => setState(() => _evKw = v),
                    ),
                    const SizedBox(height: 6),
                    KeyValueRow(
                      label: 'loan_ev_tax'.tr(namedArgs: {'g': ev.groupCode}),
                      value: 'unit_per_year'.tr(namedArgs: {
                        'amt': formatRm(ev.annualRoadTax, decimals: 0),
                      }),
                      valueColor: AppColors.primary,
                      bold: true,
                    ),
                    if (ev.isCustomHypercar)
                      Text(
                        'loan_ev_hyper'.tr(),
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppColors.warning,
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        'loan_ev_incentive_note'.tr(),
                        style: TextStyle(
                          fontSize: 10,
                          color: p.textMuted,
                          height: 1.25,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        'loan_jpj_crackdown_note'.tr(),
                        style: const TextStyle(
                          fontSize: 9.8,
                          color: AppColors.warning,
                          height: 1.25,
                        ),
                      ),
                    ),
                  ],
                  Divider(height: 16, color: p.border),
                  Text(
                    'loan_ncd_hdr'.tr(),
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: p.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_ncd_base'.tr(),
                          controller: _ncdBaseCtrl,
                          onChanged: (v) => setState(() => _ncdBase = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'loan_ncd_repair'.tr(),
                          controller: _ncdRepairCtrl,
                          onChanged: (v) => setState(() => _ncdRepair = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      for (final tier in [0.0, 25.0, 30.0, 38.33, 45.0, 55.0])
                        ChoiceChip(
                          label: Text(
                            tier == 38.33
                                ? '38.3%'
                                : '${tier.toStringAsFixed(0)}%',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: _ncdPct == tier
                                  ? Colors.white
                                  : p.textDark,
                            ),
                          ),
                          selected: _ncdPct == tier,
                          selectedColor: AppColors.primary,
                          backgroundColor: p.surfaceInput,
                          showCheckmark: false,
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          onSelected: (_) => setState(() => _ncdPct = tier),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  KeyValueRow(
                    label: 'loan_ncd_cur'.tr(namedArgs: {
                      'ncd': _ncdPct == 38.33
                          ? '38.33'
                          : _ncdPct.toStringAsFixed(0),
                    }),
                    value: formatRm(ncd.currentAnnualPremium, decimals: 0),
                  ),
                  KeyValueRow(
                    label: 'loan_ncd_loss'.tr(),
                    value: formatRm(ncd.extraCost3Years, decimals: 0),
                    valueColor: AppColors.warning,
                    bold: true,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: ncd.payCashRecommended
                          ? p.primaryLight
                          : p.warningLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      ncd.payCashRecommended
                          ? 'loan_ncd_cash'.tr(namedArgs: {
                              'amt': formatRm(
                                (ncd.extraCost3Years - _ncdRepair).abs(),
                                decimals: 0,
                              ),
                            })
                          : 'loan_ncd_claim'.tr(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: ncd.payCashRecommended
                            ? AppColors.primary
                            : AppColors.warning,
                      ),
                    ),
                  ),
                  Divider(height: 16, color: p.border),
                  () {
                    final budi = PayCalculator.calculateBudi95VsEv(
                      monthlyKm: _budiKm,
                      iceKmPerL: _budiIce,
                      petrolPricePerL: _budiPrice,
                      evKwhPer100km: _budiEv,
                      chargeRatePerKwh: _budiRate,
                      evPricePremium: _budiPrem,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'loan_budi_hdr'.tr(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: p.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: MoneyInputField(
                                label: 'loan_budi_km'.tr(),
                                controller: _budiKmCtrl,
                                prefixText: null,
                                allowDecimal: false,
                                onChanged: (v) => setState(() => _budiKm = v),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: MoneyInputField(
                                label: 'loan_budi_ice'.tr(),
                                controller: _budiIceCtrl,
                                prefixText: null,
                                onChanged: (v) => setState(() => _budiIce = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: MoneyInputField(
                                label: 'loan_budi_price'.tr(),
                                controller: _budiPriceCtrl,
                                prefixText: null,
                                onChanged: (v) =>
                                    setState(() => _budiPrice = v),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: MoneyInputField(
                                label: 'loan_budi_ev'.tr(),
                                controller: _budiEvCtrl,
                                prefixText: null,
                                onChanged: (v) => setState(() => _budiEv = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: MoneyInputField(
                                label: 'loan_budi_rate'.tr(),
                                controller: _budiRateCtrl,
                                prefixText: null,
                                onChanged: (v) => setState(() => _budiRate = v),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: MoneyInputField(
                                label: 'loan_budi_prem'.tr(),
                                controller: _budiPremCtrl,
                                onChanged: (v) => setState(() => _budiPrem = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        KeyValueRow(
                          label: 'loan_budi_ice_cost'.tr(namedArgs: {
                            'l': budi.monthlyLitres.toStringAsFixed(0),
                          }),
                          value: formatRm(budi.monthlyIceCost, decimals: 0),
                        ),
                        KeyValueRow(
                          label: 'loan_budi_ev_cost'.tr(),
                          value: formatRm(budi.monthlyEvCost, decimals: 0),
                          valueColor: AppColors.primary,
                        ),
                        KeyValueRow(
                          label: 'loan_budi_save'.tr(),
                          value: formatRm(budi.monthlySavings, decimals: 0),
                          valueColor: budi.monthlySavings >= 0
                              ? AppColors.primary
                              : AppColors.danger,
                          bold: true,
                        ),
                        if (budi.breakEvenYears > 0)
                          KeyValueRow(
                            label: 'loan_budi_be'.tr(),
                            value: 'loan_budi_be_yrs'.tr(namedArgs: {
                              'yrs': budi.breakEvenYears.toStringAsFixed(1),
                            }),
                            bold: true,
                          ),
                        const SizedBox(height: 3),
                        Text(
                          budi.exceedsBudi95Quota
                              ? 'loan_budi_over'.tr()
                              : 'loan_budi_quota'.tr(),
                          style: TextStyle(
                            fontSize: 10,
                            color: budi.exceedsBudi95Quota
                                ? AppColors.warning
                                : p.textMuted,
                          ),
                        ),
                      ],
                    );
                  }(),
                  Divider(height: 16, color: p.border),
                  () {
                    final bet =
                        PayCalculator.calculateBettermentAndWindscreen(
                      carAgeYears: _betAge,
                      newPartsCost: _betParts,
                      windscreenSumInsured: _betGlass,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'loan_bet_hdr'.tr(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: p.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Expanded(
                              child: MoneyInputField(
                                label: 'loan_bet_age'.tr(),
                                controller: _betAgeCtrl,
                                prefixText: null,
                                allowDecimal: false,
                                onChanged: (v) => setState(
                                    () => _betAge = v.round().clamp(0, 40)),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: MoneyInputField(
                                label: 'loan_bet_parts'.tr(),
                                controller: _betPartsCtrl,
                                onChanged: (v) =>
                                    setState(() => _betParts = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        MoneyInputField(
                          label: 'loan_bet_glass'.tr(),
                          controller: _betGlassCtrl,
                          onChanged: (v) => setState(() => _betGlass = v),
                        ),
                        const SizedBox(height: 6),
                        KeyValueRow(
                          label: 'loan_bet_you'.tr(namedArgs: {
                            'pct': bet.bettermentPct.toStringAsFixed(0),
                          }),
                          value: formatRm(bet.outOfPocketParts, decimals: 0),
                          valueColor: bet.outOfPocketParts > 0
                              ? AppColors.warning
                              : AppColors.primary,
                          bold: true,
                        ),
                        KeyValueRow(
                          label: 'loan_bet_ins'.tr(),
                          value:
                              formatRm(bet.insurerPartsShare, decimals: 0),
                        ),
                        if (_betGlass > 0)
                          KeyValueRow(
                            label: 'loan_bet_ws'.tr(),
                            value: formatRm(bet.windscreenAddonPremium,
                                decimals: 0),
                            valueColor: AppColors.primary,
                          ),
                      ],
                    );
                  }(),
                ],
              ),
            );
          }(),
        ],
        const SizedBox(height: 12),

        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _addLoanToDsr(provider, result),
                icon: const Icon(Icons.speed_rounded, size: 17),
                label: Text(
                  'loan_send_to_dsr'.tr(),
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.textDark,
                  side: BorderSide(color: p.border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: p.card,
                  shape: const StadiumBorder(),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _saveLoanScenario(provider, result),
                icon: const Icon(Icons.bookmark_add_outlined, size: 17),
                label: Text(
                  'loan_save_scenario'.tr(),
                  style: const TextStyle(
                      fontSize: 12.5, fontWeight: FontWeight.w800),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _SegmentButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: selected ? p.card : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected ? AppShadows.card : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.primary : p.textMuted,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: selected ? p.textDark : p.textMuted,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
