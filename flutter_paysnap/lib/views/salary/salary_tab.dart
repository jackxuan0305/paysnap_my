import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:paysnap_my/core/config.dart';
import 'package:paysnap_my/core/formatters.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/billing_service.dart';
import 'package:paysnap_my/services/pay_calculator.dart';
import 'package:paysnap_my/views/widgets/accordion_card.dart';
import 'package:paysnap_my/views/widgets/charts.dart';
import 'package:paysnap_my/views/widgets/common_widgets.dart';
import 'package:paysnap_my/views/widgets/unlock_sheet.dart';

class SalaryTab extends StatefulWidget {
  const SalaryTab({super.key});

  @override
  State<SalaryTab> createState() => _SalaryTabState();
}

class _SalaryTabState extends State<SalaryTab> {
  late final TextEditingController _grossCtrl;
  late final TextEditingController _bonusCtrl;
  late final TextEditingController _exemptCtrl;
  late final TextEditingController _prevGrossCtrl;
  late final TextEditingController _oneOffBonusCtrl;
  late final TextEditingController _targetNetCtrl;
  late final TextEditingController _customEpfCtrl;
  late final TextEditingController _zakatCtrl;
  late final TextEditingController _extraReliefCtrl;
  late final TextEditingController _otDailyHrsCtrl;
  late final TextEditingController _otNormalCtrl;
  late final TextEditingController _otRestCtrl;
  late final TextEditingController _otPublicCtrl;
  late final TextEditingController _tp3MonthCtrl;
  late final TextEditingController _tp3PrevGrossCtrl;
  late final TextEditingController _tp3PrevEpfCtrl;
  late final TextEditingController _tp3PrevPcbCtrl;
  late final TextEditingController _sdnProfitCtrl;
  late final TextEditingController _sdnSalaryCtrl;
  late final TextEditingController _riaAgeCtrl;
  late final TextEditingController _riaBalCtrl;
  late final TextEditingController _riaVolCtrl;
  late final TextEditingController _cpRevCtrl;
  late final TextEditingController _cpExpCtrl;
  late final TextEditingController _cpEpfCtrl;
  late final TextEditingController _rwSpendCtrl;
  late final TextEditingController _rwInfCtrl;
  late final TextEditingController _eisYosCtrl;
  late final TextEditingController _eisLeaveCtrl;
  late final TextEditingController _eisNoticeCtrl;
  late final TextEditingController _jtSpouseYrCtrl;
  late final TextEditingController _jtSpouseEpfCtrl;
  late final TextEditingController _jtPrsCtrl;
  late final TextEditingController _jtSspnCtrl;
  late final TextEditingController _sgSgdCtrl;
  late final TextEditingController _sgFxCtrl;
  late final TextEditingController _s18aCalCtrl;
  late final TextEditingController _s18aLeaveCtrl;
  late final TextEditingController _resignShortCtrl;
  late final TextEditingController _zakNisabCtrl;
  late final TextEditingController _otGoalCtrl;
  double _zakNisab = 29000;
  double _otGoal = 500;
  bool _y26Childcare = false;
  bool _y26Ld = false;
  bool _y26Vax = false;
  bool _y26Life = false;
  bool _y26Sport = false;
  bool _y26Parent = false;
  bool _y27Lindung = false;
  bool _y27LindungApplied = false;
  double _pdyNeedsPct = 50;
  double _pdyWantsPct = 30;
  bool _resignMode = false;
  double _resignShortDays = 15;
  final _kEpf = GlobalKey();
  final _kBonus = GlobalKey();
  final _kOt = GlobalKey();
  final _kTp3 = GlobalKey();
  final _kSdn = GlobalKey();
  final _kRia = GlobalKey();
  final _kCp = GlobalKey();
  final _kEis = GlobalKey();
  final _kJtax = GlobalKey();
  final _kSg = GlobalKey();
  double _epfDividendRate = 5.5;
  double _otDailyHours = 8.0;
  double _otNormalHours = 0.0;
  double _otRestHours = 0.0;
  double _otPublicHours = 0.0;
  int _tp3Month = 6;
  double _tp3PrevGross = 20000;
  double _tp3PrevEpf = 2200;
  double _tp3PrevPcb = 0;
  double _sdnProfit = 250000;
  double _sdnSalary = 5000;
  int _riaAge = 30;
  double _riaBal = 35000;
  double _riaVol = 2500;
  double _cpRev = 96000;
  double _cpExp = 18000;
  double _cpEpf = 2500;
  double _rwSpend = 3500;
  double _rwInf = 3.0;
  double _eisYos = 3.0;
  double _eisLeave = 8.0;
  double _eisNotice = 1.0;
  double _jtSpouseYr = 48000;
  double _jtSpouseEpf = 4000;
  double _jtPrs = 3000;
  double _jtSspn = 0;
  double _sgSgd = 4500;
  double _sgFx = 3.30;
  bool _sgResident = true;
  int _s18aCalDays = 30;
  double _s18aLeaveDays = 2;
  int _lastSalarySyncRev = -1;

  @override
  void initState() {
    super.initState();
    final provider = context.read<AppProvider>();
    final input = provider.salaryInput;
    _grossCtrl =
        TextEditingController(text: input.monthlyGross.toStringAsFixed(0));
    _bonusCtrl = TextEditingController(text: _nz(input.monthlyBonusOrAllowance));
    _exemptCtrl = TextEditingController(text: _nz(input.monthlyExemptAllowance));
    _prevGrossCtrl =
        TextEditingController(text: _nz(input.previousGrossMonthly));
    _oneOffBonusCtrl =
        TextEditingController(text: _nz(input.oneOffBonusAmount));
    _targetNetCtrl =
        TextEditingController(text: provider.targetNetSalary.toStringAsFixed(0));
    _customEpfCtrl =
        TextEditingController(text: input.customEpfRatePct.toStringAsFixed(1));
    _zakatCtrl = TextEditingController(text: _nz(input.monthlyZakat));
    _extraReliefCtrl =
        TextEditingController(text: _nz(input.annualExtraTaxRelief));
    _otDailyHrsCtrl = TextEditingController(text: '8');
    _otNormalCtrl = TextEditingController();
    _otRestCtrl = TextEditingController();
    _otPublicCtrl = TextEditingController();
    _tp3MonthCtrl = TextEditingController(text: '6');
    _tp3PrevGrossCtrl = TextEditingController(text: '20000');
    _tp3PrevEpfCtrl = TextEditingController(text: '2200');
    _tp3PrevPcbCtrl = TextEditingController(text: '0');
    _sdnProfitCtrl = TextEditingController(text: '250000');
    _sdnSalaryCtrl = TextEditingController(text: '5000');
    _riaAgeCtrl = TextEditingController(text: '30');
    _riaBalCtrl = TextEditingController(text: '35000');
    _riaVolCtrl = TextEditingController(text: '2500');
    _cpRevCtrl = TextEditingController(text: '96000');
    _cpExpCtrl = TextEditingController(text: '18000');
    _cpEpfCtrl = TextEditingController(text: '2500');
    _rwSpendCtrl = TextEditingController(text: '3500');
    _rwInfCtrl = TextEditingController(text: '3.0');
    _eisYosCtrl = TextEditingController(text: '3');
    _eisLeaveCtrl = TextEditingController(text: '8');
    _eisNoticeCtrl = TextEditingController(text: '1');
    _jtSpouseYrCtrl = TextEditingController(text: '48000');
    _jtSpouseEpfCtrl = TextEditingController(text: '4000');
    _jtPrsCtrl = TextEditingController(text: '3000');
    _jtSspnCtrl = TextEditingController(text: '0');
    _sgSgdCtrl = TextEditingController(text: '4500');
    _sgFxCtrl = TextEditingController(text: '3.30');
    _s18aCalCtrl = TextEditingController(text: '30');
    _s18aLeaveCtrl = TextEditingController(text: '2');
    _resignShortCtrl = TextEditingController(text: '15');
    _zakNisabCtrl = TextEditingController(text: '29000');
    _otGoalCtrl = TextEditingController(text: '500');
    _lastSalarySyncRev = provider.salarySyncRevision;
  }

  static String _nz(double v) => v > 0 ? v.toStringAsFixed(0) : '';

  void _syncFromDraftIfNeeded(AppProvider provider) {
    if (provider.salarySyncRevision == _lastSalarySyncRev) return;
    _lastSalarySyncRev = provider.salarySyncRevision;
    final i = provider.salaryInput;
    _grossCtrl.text = i.monthlyGross.toStringAsFixed(0);
    _bonusCtrl.text = _nz(i.monthlyBonusOrAllowance);
    _exemptCtrl.text = _nz(i.monthlyExemptAllowance);
    _prevGrossCtrl.text = _nz(i.previousGrossMonthly);
    _oneOffBonusCtrl.text = _nz(i.oneOffBonusAmount);
    _targetNetCtrl.text = provider.targetNetSalary.toStringAsFixed(0);
    _customEpfCtrl.text = i.customEpfRatePct.toStringAsFixed(1);
    _zakatCtrl.text = _nz(i.monthlyZakat);
    _extraReliefCtrl.text = _nz(i.annualExtraTaxRelief);
  }

  @override
  void dispose() {
    _grossCtrl.dispose();
    _bonusCtrl.dispose();
    _exemptCtrl.dispose();
    _prevGrossCtrl.dispose();
    _oneOffBonusCtrl.dispose();
    _targetNetCtrl.dispose();
    _customEpfCtrl.dispose();
    _zakatCtrl.dispose();
    _extraReliefCtrl.dispose();
    _otDailyHrsCtrl.dispose();
    _otNormalCtrl.dispose();
    _otRestCtrl.dispose();
    _otPublicCtrl.dispose();
    _tp3MonthCtrl.dispose();
    _tp3PrevGrossCtrl.dispose();
    _tp3PrevEpfCtrl.dispose();
    _tp3PrevPcbCtrl.dispose();
    _sdnProfitCtrl.dispose();
    _sdnSalaryCtrl.dispose();
    _riaAgeCtrl.dispose();
    _riaBalCtrl.dispose();
    _riaVolCtrl.dispose();
    _cpRevCtrl.dispose();
    _cpExpCtrl.dispose();
    _cpEpfCtrl.dispose();
    _rwSpendCtrl.dispose();
    _rwInfCtrl.dispose();
    _eisYosCtrl.dispose();
    _eisLeaveCtrl.dispose();
    _eisNoticeCtrl.dispose();
    _jtSpouseYrCtrl.dispose();
    _jtSpouseEpfCtrl.dispose();
    _jtPrsCtrl.dispose();
    _jtSspnCtrl.dispose();
    _sgSgdCtrl.dispose();
    _sgFxCtrl.dispose();
    _s18aCalCtrl.dispose();
    _s18aLeaveCtrl.dispose();
    _resignShortCtrl.dispose();
    _zakNisabCtrl.dispose();
    _otGoalCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveCurrentOffer() async {
    final provider = context.read<AppProvider>();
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

    final defaultName =
        'Offer ${provider.scenarios.where((s) => s.kind == ScenarioKind.salary).length + 1}';
    final title = await showScenarioTitleDialog(
      context,
      title: 'compare_dialog_title'.tr(),
      hint: 'compare_dialog_hint'.tr(),
      initialValue: defaultName,
      cancelLabel: 'compare_cancel'.tr(),
      saveLabel: 'compare_save'.tr(),
    );
    if (title == null || !mounted) return;

    await provider.addScenario(provider.buildSalaryScenario(title));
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

  @override
  Widget build(BuildContext context) {
    // Subscribe to EasyLocalization locale changes so all .tr() strings rebuild.
    context.locale;
    final provider = context.read<AppProvider>();
    context.select<AppProvider, (SalaryCalcMode, double, SalaryInput, SalaryResult, int)>(
      (p) => (p.salaryMode, p.targetNetSalary, p.salaryInput, p.salaryResult, p.salarySyncRevision),
    );
    _syncFromDraftIfNeeded(provider);
    final input = provider.salaryInput;
    final result = provider.salaryResult;
    final isReverse = provider.salaryMode == SalaryCalcMode.netToGross;

    final maritalShort = switch (input.maritalStatus) {
      MaritalTaxStatus.single => 'salary_marital_single'.tr(),
      MaritalTaxStatus.marriedWorkingSpouse => 'salary_marital_working'.tr(),
      MaritalTaxStatus.marriedNonWorkingSpouse =>
        'salary_marital_nonworking'.tr(),
    };

    final slices = [
      ChartSlice(
        value: result.netMonthly,
        color: AppColors.chartNet,
        label: 'salary_net'.tr(),
      ),
      ChartSlice(
        value: result.epfEmployee,
        color: AppColors.chartEpf,
        label: 'salary_epf'.tr(),
      ),
      ChartSlice(
        value: result.socsoEmployee,
        color: AppColors.chartSocso,
        label: 'salary_socso'.tr(),
      ),
      ChartSlice(
        value: result.eisEmployee,
        color: AppColors.chartEis,
        label: 'salary_eis'.tr(),
      ),
      ChartSlice(
        value: result.pcbMonthly,
        color: AppColors.chartPcb,
        label: 'salary_pcb'.tr(),
      ),
    ];

    final epfOptions = <(EpfScheme, String)>[
      (EpfScheme.standard11, '11%'),
      (EpfScheme.voluntary12, '12%'),
      (EpfScheme.voluntary13, '13%'),
      (EpfScheme.foreign2, 'salary_epf_foreign2'.tr()),
      (EpfScheme.senior5_5, '5.5%'),
      (EpfScheme.senior0, '0%'),
      (EpfScheme.custom, 'salary_epf_custom'.tr()),
    ];

    final p = AppPalette.of(context);
    final raise = result.raiseComparison;

    return ListView(
      cacheExtent: 4500,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // Gross -> Net vs Net -> Gross Mode Switch (full pill)
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: p.segmentBg,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            children: [
              _ModeSegment(
                label: 'salary_mode_forward'.tr(),
                selected: !isReverse,
                onTap: () {
                  if (!isReverse) return;
                  _grossCtrl.text = result.grossMonthly.toStringAsFixed(0);
                  _bonusCtrl.text = '';
                  provider.setSalaryMode(SalaryCalcMode.grossToNet);
                },
              ),
              _ModeSegment(
                label: 'salary_mode_reverse'.tr(),
                selected: isReverse,
                onTap: () {
                  if (isReverse) return;
                  _targetNetCtrl.text = result.netMonthly.toStringAsFixed(0);
                  provider.setSalaryMode(SalaryCalcMode.netToGross);
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Navy Hero Card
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
              Row(
                children: [
                  Expanded(
                    child: Text(
                      isReverse
                          ? 'salary_hero_reverse_label'.tr()
                          : 'salary_hero_label'.tr(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _saveCurrentOffer,
                    icon: const Icon(Icons.bookmark_add_outlined, size: 15),
                    label: Text(
                      'salary_save_offer'.tr(),
                      style: const TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.white,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatRm(
                          isReverse ? result.grossMonthly : result.netMonthly,
                          decimals: isReverse ? 0 : 2,
                        ),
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
              const SizedBox(height: 10),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        isReverse
                            ? 'salary_hero_prefix_net'.tr(namedArgs: {
                                'amt': formatRm(result.netMonthly),
                              })
                            : '${'salary_hero_prefix_gross'.tr(namedArgs: {
                                'amt': formatRm(result.grossMonthly, decimals: 0),
                              })}${result.exemptAllowance > 0 ? ' +${formatRm(result.exemptAllowance, decimals: 0)}' : ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFCBD5E1),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          '−${formatRm(result.totalDeductions)}',
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFFCA5A5),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
              if (!isReverse) ...[
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_gross_label'.tr(),
                        controller: _grossCtrl,
                        onChanged: (v) => provider
                            .updateSalary(input.copyWith(monthlyGross: v)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_bonus_label'.tr(),
                        controller: _bonusCtrl,
                        onChanged: (v) => provider.updateSalary(
                          input.copyWith(monthlyBonusOrAllowance: v),
                        ),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                MoneyInputField(
                  label: 'salary_target_net_label'.tr(),
                  controller: _targetNetCtrl,
                  helperText: 'salary_reverse_hint'.tr(namedArgs: {
                    'net': formatRm(provider.targetNetSalary, decimals: 0),
                    'gross': formatRm(result.grossMonthly, decimals: 0),
                  }),
                  onChanged: provider.updateTargetNetSalary,
                ),
              ],
              const SizedBox(height: 10),
              MoneyInputField(
                label: 'salary_exempt_label'.tr(),
                controller: _exemptCtrl,
                helperText: 'salary_exempt_sub'.tr(),
                onChanged: (v) => provider.updateSalary(
                  input.copyWith(monthlyExemptAllowance: v),
                ),
              ),
              if (!isReverse) ...[
                const SizedBox(height: 10),
                Row(
                  children: [3500.0, 5000.0, 8000.0, 12000.0].map((preset) {
                    final selected = input.monthlyGross == preset;
                    final label = preset >= 1000
                        ? 'RM ${(preset / 1000).toStringAsFixed(preset % 1000 == 0 ? 0 : 1)}k'
                        : 'RM ${preset.toStringAsFixed(0)}';
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: preset == 12000.0 ? 0 : 6,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(999),
                          onTap: () {
                            _grossCtrl.text = preset.toStringAsFixed(0);
                            provider.updateSalary(
                              input.copyWith(monthlyGross: preset),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected ? p.primaryLight : p.card,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: selected ? AppColors.primary : p.border,
                              ),
                            ),
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: selected
                                    ? AppColors.primary
                                    : AppColors.textMuted,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Compact Donut Breakdown Card
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: 'salary_breakdown_title'.tr(),
                trailing: Text(
                  'salary_rates_badge'.tr(),
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  DonutChart(
                    slices: slices,
                    size: 120,
                    centerTitle: (result.grossMonthly + result.exemptAllowance) > 0
                        ? '${((result.netMonthly / (result.grossMonthly + result.exemptAllowance)) * 100).toStringAsFixed(0)}%'
                        : '0%',
                    centerSubtitle: 'salary_net'.tr(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [
                        KeyValueRow(
                          dotColor: AppColors.chartNet,
                          label: 'salary_net'.tr(),
                          value: formatRm(result.netMonthly),
                          valueColor: AppColors.primary,
                          bold: true,
                        ),
                        KeyValueRow(
                          dotColor: AppColors.chartEpf,
                          label:
                              '${'salary_epf'.tr()} (${result.epfEmployeeRatePct.toStringAsFixed(1)}%)',
                          value: '-${formatRm(result.epfEmployee)}',
                        ),
                        KeyValueRow(
                          dotColor: AppColors.chartSocso,
                          label: 'salary_socso'.tr(),
                          value: '-${formatRm(result.socsoEmployee)}',
                        ),
                        KeyValueRow(
                          dotColor: AppColors.chartEis,
                          label: 'salary_eis'.tr(),
                          value: '-${formatRm(result.eisEmployee)}',
                        ),
                        if (result.lindung24JamEmployee > 0)
                          KeyValueRow(
                            dotColor: AppColors.warning,
                            label: 'salary_lindung'.tr(),
                            value: '-${formatRm(result.lindung24JamEmployee)}',
                          ),
                        KeyValueRow(
                          dotColor: AppColors.chartPcb,
                          label: 'salary_pcb'.tr(),
                          value: '-${formatRm(result.pcbMonthly)}',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: p.surfaceInput,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      'salary_effective_rate'.tr(namedArgs: {
                        'eff': result.effectiveTaxRatePct.toStringAsFixed(1),
                        'marg': result.marginalTaxRatePct.toStringAsFixed(0),
                      }),
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: p.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              if (!result.isTaxResident) ...[
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: p.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.public_rounded,
                          size: 14, color: AppColors.primary),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'salary_nonres_refund_tip'.tr(namedArgs: {
                            'amt': formatRm(
                              result.residentRefundAnnual,
                              decimals: 0,
                            ),
                            'mo': formatRm(
                              result.residentMonthlyDelta,
                              decimals: 0,
                            ),
                          }),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: p.textDark,
                            height: 1.3,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 6),
              Text(
                'salary_pcb_note'.tr(),
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textMuted,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: p.secondaryLight.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline_rounded,
                        size: 14, color: AppColors.secondary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'salary_tp3_note'.tr(),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: p.textDark,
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

        // Quick-jump strip for collapsible Salary tools
        QuickJumpBar(
          items: [
            QuickJumpItem('qjump_epf'.tr(), _kEpf),
            QuickJumpItem('qjump_bonus'.tr(), _kBonus),
            QuickJumpItem('qjump_ot'.tr(), _kOt),
            QuickJumpItem('qjump_tp3'.tr(), _kTp3),
            QuickJumpItem('qjump_sdnbhd'.tr(), _kSdn),
            QuickJumpItem('qjump_ria'.tr(), _kRia),
            QuickJumpItem('qjump_cp500'.tr(), _kCp),
            QuickJumpItem('qjump_eis'.tr(), _kEis),
            QuickJumpItem('qjump_joint_tax'.tr(), _kJtax),
            QuickJumpItem('qjump_sg'.tr(), _kSg),
          ],
        ),
        const SizedBox(height: 10),

        // Accordion 1: EPF & Tax Profile (collapsed by default!)
        AccordionCard(
          icon: Icons.tune_rounded,
          iconColor: p.textDark,
          iconBg: p.surfaceInput,
          title: 'salary_profile_title'.tr(),
          subtitle: 'salary_profile_sub'.tr(namedArgs: {
            'epf': formatRatePct(result.epfEmployeeRatePct),
            'status': maritalShort,
            'kids': '${input.childrenCount}',
          }),
          badgeText: '${formatRatePct(result.epfEmployeeRatePct)}%',
          badgeColor: p.textDark,
          badgeBgColor: p.surfaceInput,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'salary_epf_rate'.tr(),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: epfOptions.map((opt) {
                  final selected = input.epfScheme == opt.$1;
                  return ChoiceChip(
                    label: Text(
                      opt.$2,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : p.textDark,
                      ),
                    ),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    backgroundColor: p.surfaceInput,
                    side: BorderSide(
                      color: selected ? AppColors.primary : p.border,
                    ),
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => provider.updateSalary(
                      input.copyWith(epfScheme: opt.$1),
                    ),
                  );
                }).toList(),
              ),
              if (input.epfScheme == EpfScheme.foreign2) ...[
                const SizedBox(height: 6),
                Text(
                  input.taxYear >= 2027
                      ? 'salary_lindung_foreign_mandatory'.tr()
                      : 'salary_epf_foreign2_note'.tr(),
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                    height: 1.3,
                  ),
                ),
              ],
              if (input.epfScheme == EpfScheme.custom) ...[
                const SizedBox(height: 8),
                MoneyInputField(
                  label: 'salary_epf_custom_label'.tr(),
                  controller: _customEpfCtrl,
                  prefixText: null,
                  suffixText: '%',
                  onChanged: (v) => provider.updateSalary(
                    input.copyWith(customEpfRatePct: v.clamp(0, 50)),
                  ),
                ),
              ],
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  'salary_age_60'.tr(),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: p.textDark,
                  ),
                ),
                subtitle: Text(
                  'salary_age_60_sub'.tr(),
                  style: const TextStyle(
                      fontSize: 10.5, color: AppColors.textMuted),
                ),
                activeTrackColor: AppColors.primary,
                value: input.isAge60OrAbove,
                onChanged: (v) => provider.updateSalary(
                  input.copyWith(
                    isAge60OrAbove: v,
                    epfScheme: v && input.epfScheme == EpfScheme.standard11
                        ? EpfScheme.senior0
                        : (!v && input.epfScheme == EpfScheme.senior0
                            ? EpfScheme.standard11
                            : input.epfScheme),
                  ),
                ),
              ),
              const Divider(height: 14, color: AppColors.border),
              TaxYearSegmentedToggle(
                label: 'salary_tax_year_label'.tr(),
                label2026: 'salary_ya2026'.tr(),
                label2027: 'salary_ya2027'.tr(),
                selectedYear: input.taxYear,
                onChanged: provider.setTaxYear,
              ),
              if (!input.isAge60OrAbove) ...[
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    'salary_lindung_toggle'.tr(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: p.textDark,
                    ),
                  ),
                  subtitle: Text(
                    input.epfScheme == EpfScheme.foreign2
                        ? 'salary_lindung_sub_foreign'.tr()
                        : 'salary_lindung_sub_local'.tr(),
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textMuted,
                    ),
                  ),
                  activeTrackColor: AppColors.primary,
                  value: (input.taxYear >= 2027 &&
                          input.epfScheme == EpfScheme.foreign2)
                      ? true
                      : input.includeLindung24Jam,
                  onChanged: (input.taxYear >= 2027 &&
                          input.epfScheme == EpfScheme.foreign2)
                      ? null
                      : (v) {
                          if (v && input.taxYear >= 2027 && _y27LindungApplied) {
                            final reduced =
                                (input.annualExtraTaxRelief - 150.0)
                                    .clamp(0.0, double.infinity);
                            _y27Lindung = false;
                            _y27LindungApplied = false;
                            _extraReliefCtrl.text =
                                reduced > 0 ? reduced.toStringAsFixed(0) : '';
                            provider.updateSalary(
                              input.copyWith(
                                includeLindung24Jam: true,
                                annualExtraTaxRelief: reduced,
                              ),
                            );
                            return;
                          }
                          provider.updateSalary(
                            input.copyWith(includeLindung24Jam: v),
                          );
                        },
                ),
              ],
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  'salary_tax_resident'.tr(),
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: p.textDark,
                  ),
                ),
                subtitle: Text(
                  'salary_tax_resident_sub'.tr(),
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                  ),
                ),
                activeTrackColor: AppColors.primary,
                value: input.isTaxResident,
                onChanged: (v) => provider.updateSalary(
                  input.copyWith(isTaxResident: v),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'salary_tax_profile'.tr(),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final opt in [
                    (MaritalTaxStatus.single, 'salary_marital_single'.tr()),
                    (
                      MaritalTaxStatus.marriedWorkingSpouse,
                      'salary_marital_working'.tr()
                    ),
                    (
                      MaritalTaxStatus.marriedNonWorkingSpouse,
                      'salary_marital_nonworking'.tr()
                    ),
                  ])
                    ChoiceChip(
                      label: Text(
                        opt.$2,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: input.maritalStatus == opt.$1
                              ? Colors.white
                              : p.textDark,
                        ),
                      ),
                      selected: input.maritalStatus == opt.$1,
                      selectedColor: AppColors.navy,
                      backgroundColor: p.surfaceInput,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => provider.updateSalary(
                        input.copyWith(maritalStatus: opt.$1),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'salary_children'.tr(),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: p.textDark,
                      ),
                    ),
                  ),
                  _CounterButton(
                    icon: Icons.remove_rounded,
                    onTap: input.childrenCount > 0
                        ? () => provider.updateSalary(
                              input.copyWith(
                                  childrenCount: input.childrenCount - 1),
                            )
                        : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      '${input.childrenCount}',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  _CounterButton(
                    icon: Icons.add_rounded,
                    onTap: input.childrenCount < 12
                        ? () => provider.updateSalary(
                              input.copyWith(
                                  childrenCount: input.childrenCount + 1),
                            )
                        : null,
                  ),
                ],
              ),
              const Divider(height: 16, color: AppColors.border),
              MoneyInputField(
                label: 'salary_zakat_label'.tr(),
                controller: _zakatCtrl,
                helperText: 'salary_zakat_hint'.tr(),
                onChanged: (v) => provider.updateSalary(
                  input.copyWith(monthlyZakat: v),
                ),
              ),
              const SizedBox(height: 6),
              () {
                final zak = PayCalculator.calculateZakatPendapatan(
                  annualGross: result.annualGross,
                  stateNisabMyr: _zakNisab,
                );
                return Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: p.surfaceInput,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'salary_zak_hdr'.tr(),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: p.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Expanded(
                            child: MoneyInputField(
                              label: 'salary_zak_nisab'.tr(),
                              controller: _zakNisabCtrl,
                              onChanged: (v) => setState(() => _zakNisab = v),
                            ),
                          ),
                          const SizedBox(width: 8),
                          if (zak.meetsNisab)
                            TextButton(
                              style: TextButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 6),
                                minimumSize: Size.zero,
                                shape: const StadiumBorder(),
                              ),
                              onPressed: () {
                                _zakatCtrl.text =
                                    zak.monthlyPzb.toStringAsFixed(0);
                                provider.updateSalary(
                                  input.copyWith(monthlyZakat: zak.monthlyPzb),
                                );
                              },
                              child: Text(
                                'salary_zak_apply'.tr(),
                                style: const TextStyle(
                                    fontSize: 10, fontWeight: FontWeight.w800),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        zak.meetsNisab
                            ? '${'salary_zak_est'.tr()}: ${'unit_per_year'.tr(namedArgs: {'amt': formatRm(zak.annualZakat, decimals: 0)})} • ${'unit_per_month'.tr(namedArgs: {'amt': formatRm(zak.monthlyPzb)})}'
                            : 'salary_zak_below'.tr(),
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color:
                              zak.meetsNisab ? AppColors.primary : p.textMuted,
                        ),
                      ),
                    ],
                  ),
                );
              }(),
              const SizedBox(height: 10),
              MoneyInputField(
                label: 'salary_extra_relief_label'.tr(),
                controller: _extraReliefCtrl,
                helperText: 'salary_extra_relief_hint'.tr(),
                onChanged: (v) {
                  _y27LindungApplied = false;
                  provider.updateSalary(
                    input.copyWith(annualExtraTaxRelief: v),
                  );
                },
              ),
              const SizedBox(height: 10),
              () {
                final epfAnnual = result.epfEmployee * 12.0;
                final epfUsed = epfAnnual > 4000 ? 4000.0 : epfAnnual;
                return Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: p.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.primary.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'salary_epf_bucket_hdr'.tr(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: p.textDark,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'salary_epf_bucket_4k'.tr(namedArgs: {
                          'used': formatRm(epfUsed, decimals: 0),
                        }),
                        style: TextStyle(fontSize: 10.5, color: p.textDark),
                      ),
                      Text(
                        'salary_epf_bucket_3k'.tr(),
                        style: TextStyle(fontSize: 10.5, color: p.textMuted),
                      ),
                      Text(
                        'salary_epf_bucket_med'.tr(),
                        style: TextStyle(fontSize: 10.5, color: p.textMuted),
                      ),
                    ],
                  ),
                );
              }(),
              const SizedBox(height: 10),
              () {
                final is2027 = input.taxYear >= 2027;
                final showLindungChip =
                    is2027 && input.epfScheme != EpfScheme.foreign2;
                final lindungExtra =
                    (showLindungChip && _y27Lindung && result.lindung24JamRelief <= 0)
                        ? 150.0
                        : 0.0;
                final checkedTotal = (_y26Childcare ? 3000.0 : 0.0) +
                    (_y26Ld ? 10000.0 : 0.0) +
                    (_y26Vax ? 1000.0 : 0.0) +
                    (_y26Life ? 2500.0 : 0.0) +
                    (_y26Sport ? 1000.0 : 0.0) +
                    (_y26Parent ? 8000.0 : 0.0) +
                    lindungExtra;
                final baseCi =
                    result.annualChargeableIncome + input.annualExtraTaxRelief;
                final rSav = PayCalculator.calculateReliefTaxSavings(
                  baseChargeableIncome: baseCi,
                  extraRelief: checkedTotal,
                  zakatRebateMyr: input.monthlyZakat * 12.0,
                  taxYear: input.taxYear,
                );
                Widget chip(String lbl, bool val, ValueChanged<bool> onChg) =>
                    FilterChip(
                      label: Text(
                        lbl,
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: val ? AppColors.primary : p.textDark,
                        ),
                      ),
                      selected: val,
                      selectedColor: p.primaryLight,
                      backgroundColor: p.surfaceInput,
                      side: BorderSide(
                        color: val ? AppColors.primary : p.border,
                        width: val ? 1.2 : 1.0,
                      ),
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: onChg,
                    );
                return Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: p.surfaceInput,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        is2027 ? 'salary_y27_hdr'.tr() : 'salary_y26_hdr'.tr(),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: p.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 5,
                        runSpacing: 4,
                        children: [
                          chip('salary_y26_childcare'.tr(), _y26Childcare,
                              (v) => setState(() => _y26Childcare = v)),
                          chip('salary_y26_ld'.tr(), _y26Ld,
                              (v) => setState(() => _y26Ld = v)),
                          chip('salary_y26_vax'.tr(), _y26Vax,
                              (v) => setState(() => _y26Vax = v)),
                          chip(
                              is2027
                                  ? 'salary_y27_life'.tr()
                                  : 'salary_y26_life'.tr(),
                              _y26Life,
                              (v) => setState(() => _y26Life = v)),
                          chip(
                              is2027
                                  ? 'salary_y27_sport'.tr()
                                  : 'salary_y26_sport'.tr(),
                              _y26Sport,
                              (v) => setState(() => _y26Sport = v)),
                          chip(
                              is2027
                                  ? 'salary_y27_parent'.tr()
                                  : 'salary_y26_parent'.tr(),
                              _y26Parent,
                              (v) => setState(() => _y26Parent = v)),
                          if (showLindungChip)
                            chip('salary_y27_lindung'.tr(), _y27Lindung,
                                (v) => setState(() => _y27Lindung = v)),
                        ],
                      ),
                      if (is2027) ...[
                        const SizedBox(height: 5),
                        Text(
                          'salary_y27_extra_note'.tr(),
                          style: TextStyle(
                            fontSize: 9.8,
                            color: p.textMuted,
                            height: 1.25,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      KeyValueRow(
                        label: 'salary_y26_tot'.tr(),
                        value: formatRm(rSav.totalExtraRelief, decimals: 0),
                      ),
                      KeyValueRow(
                        label: 'salary_y26_saved'.tr(),
                        value: formatRm(rSav.actualTaxSaved, decimals: 0),
                        valueColor: AppColors.primary,
                        bold: true,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'salary_y26_pct'.tr(namedArgs: {
                                'pct': rSav.effectiveSavingPct
                                    .toStringAsFixed(1),
                              }),
                              style:
                                  TextStyle(fontSize: 10, color: p.textMuted),
                            ),
                          ),
                          if (checkedTotal > 0)
                            TextButton(
                              style: TextButton.styleFrom(
                                backgroundColor: AppColors.primary,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 4),
                                minimumSize: Size.zero,
                                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                shape: const StadiumBorder(),
                              ),
                              onPressed: () {
                                _y27LindungApplied = lindungExtra > 0;
                                _extraReliefCtrl.text =
                                    checkedTotal.toStringAsFixed(0);
                                provider.updateSalary(
                                  input.copyWith(
                                      annualExtraTaxRelief: checkedTotal),
                                );
                              },
                              child: Text(
                                'salary_y26_apply'.tr(),
                                style: const TextStyle(
                                    fontSize: 10, fontWeight: FontWeight.w800),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        result.grossMonthly <= 3000
                            ? 'salary_y26_stamp_ok'.tr()
                            : 'salary_y26_stamp_pay'.tr(),
                        style: TextStyle(fontSize: 10, color: p.textMuted),
                      ),
                    ],
                  ),
                );
              }(),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Payday Bucket Planner (Pay Yourself First)
        () {
          final bkt = PayCalculator.calculatePaydayBuckets(
            netMonthly: result.netMonthly,
            needsPct: _pdyNeedsPct,
            wantsPct: _pdyWantsPct,
          );
          final savePct =
              (100 - _pdyNeedsPct - _pdyWantsPct).clamp(0.0, 100.0);
          return AccordionCard(
            icon: Icons.account_balance_wallet_outlined,
            iconColor: AppColors.primary,
            iconBg: p.primaryLight,
            title: 'salary_pdy_title'.tr(),
            subtitle: 'salary_pdy_sub'.tr(),
            badgeText: formatRm(bkt.savingsAmt, decimals: 0),
            badgeColor: AppColors.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    for (final pr in [
                      (50.0, 30.0, '50 / 30 / 20'),
                      (40.0, 30.0, '40 / 30 / 30'),
                      (60.0, 20.0, '60 / 20 / 20'),
                    ])
                      ChoiceChip(
                        label: Text(
                          pr.$3,
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: _pdyNeedsPct == pr.$1 &&
                                    _pdyWantsPct == pr.$2
                                ? AppColors.primary
                                : p.textDark,
                          ),
                        ),
                        selected: _pdyNeedsPct == pr.$1 &&
                            _pdyWantsPct == pr.$2,
                        selectedColor: p.primaryLight,
                        backgroundColor: p.surfaceInput,
                        side: BorderSide(
                          color: _pdyNeedsPct == pr.$1 &&
                                  _pdyWantsPct == pr.$2
                              ? AppColors.primary
                              : p.border,
                          width: _pdyNeedsPct == pr.$1 &&
                                  _pdyWantsPct == pr.$2
                              ? 1.2
                              : 1.0,
                        ),
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() {
                          _pdyNeedsPct = pr.$1;
                          _pdyWantsPct = pr.$2;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label:
                      '${'salary_pdy_needs'.tr()} (${_pdyNeedsPct.toStringAsFixed(0)}%)',
                  value: formatRm(bkt.needsAmt, decimals: 0),
                ),
                KeyValueRow(
                  label:
                      '${'salary_pdy_wants'.tr()} (${_pdyWantsPct.toStringAsFixed(0)}%)',
                  value: formatRm(bkt.wantsAmt, decimals: 0),
                ),
                KeyValueRow(
                  label:
                      '${'salary_pdy_save'.tr()} (${savePct.toStringAsFixed(0)}%)',
                  value: formatRm(bkt.savingsAmt, decimals: 0),
                  valueColor: AppColors.primary,
                  bold: true,
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      final plan =
                          '${'salary_pdy_plan_hdr'.tr(namedArgs: {
                            'amt': formatRm(bkt.netMonthly, decimals: 0),
                          })}\n'
                          '- ${'salary_pdy_needs'.tr()} (${_pdyNeedsPct.toStringAsFixed(0)}%): ${formatRm(bkt.needsAmt, decimals: 0)}\n'
                          '- ${'salary_pdy_wants'.tr()} (${_pdyWantsPct.toStringAsFixed(0)}%): ${formatRm(bkt.wantsAmt, decimals: 0)}\n'
                          '- ${'salary_pdy_save'.tr()} (${savePct.toStringAsFixed(0)}%): ${formatRm(bkt.savingsAmt, decimals: 0)}';
                      Clipboard.setData(ClipboardData(text: plan));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('salary_pdy_copied'.tr()),
                          backgroundColor: AppColors.primary,
                        ),
                      );
                    },
                    icon: const Icon(Icons.copy_rounded, size: 14),
                    label: Text(
                      'salary_pdy_copy'.tr(),
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: p.textDark,
                      side: BorderSide(color: p.border),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      minimumSize: Size.zero,
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
              ],
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 2: Employer Bonus Contribution
        KeyedSubtree(
          key: _kEpf,
          child: AccordionCard(
          icon: Icons.card_giftcard_rounded,
          iconColor: AppColors.primary,
          iconBg: p.card,
          backgroundColor: p.primaryLight,
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.28)),
          title: 'salary_employer_bonus_title'.tr(),
          subtitle: 'salary_employer_bonus_sub'.tr(namedArgs: {
            'rate': result.epfEmployerRatePct.toStringAsFixed(0),
          }),
          badgeText: '+${formatRm(result.totalEmployerBonus)}',
          badgeColor: AppColors.primary,
          badgeBgColor: p.card,
          child: Column(
            children: [
              KeyValueRow(
                label: 'salary_employer_epf'.tr(namedArgs: {
                  'rate': result.epfEmployerRatePct.toStringAsFixed(0),
                }),
                value: formatRm(result.epfEmployer),
              ),
              KeyValueRow(
                label: 'salary_employer_socso'.tr(),
                value: formatRm(result.socsoEmployer),
              ),
              KeyValueRow(
                label: 'salary_employer_eis'.tr(),
                value: formatRm(result.eisEmployer),
              ),
              KeyValueRow(
                label: 'salary_employer_total'.tr(),
                value: formatRm(result.totalEmployerBonus),
                valueColor: AppColors.primary,
                bold: true,
              ),
              Divider(
                height: 16,
                color: AppColors.primary.withValues(alpha: 0.2),
              ),
              Text(
                result.epfAccountSplit.isAkaunEmas
                    ? 'salary_epf_akaun_emas_hdr'.tr(namedArgs: {
                        'total': formatRm(
                          result.epfAccountSplit.totalMonthlyEpf,
                          decimals: 0,
                        ),
                      })
                    : 'salary_epf_split_title'.tr(namedArgs: {
                        'total': formatRm(
                          result.epfAccountSplit.totalMonthlyEpf,
                          decimals: 0,
                        ),
                      }),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 4),
              if (result.epfAccountSplit.isAkaunEmas)
                KeyValueRow(
                  dotColor: AppColors.navy,
                  label: 'salary_epf_akaun_emas'.tr(),
                  value: formatRm(result.epfAccountSplit.totalMonthlyEpf),
                  bold: true,
                )
              else ...[
                KeyValueRow(
                  dotColor: AppColors.navy,
                  label: 'salary_epf_acc1'.tr(),
                  value: formatRm(result.epfAccountSplit.persaraan75),
                ),
                KeyValueRow(
                  dotColor: AppColors.secondary,
                  label: 'salary_epf_acc2'.tr(),
                  value: formatRm(result.epfAccountSplit.sejahtera15),
                ),
                KeyValueRow(
                  dotColor: AppColors.primary,
                  label: 'salary_epf_acc3'.tr(),
                  value: formatRm(result.epfAccountSplit.fleksibel10),
                ),
              ],
              if (result.epfAccountSplit.totalMonthlyEpf > 0) ...[
                Divider(
                  height: 16,
                  color: AppColors.primary.withValues(alpha: 0.2),
                ),
                () {
                  final proj = PayCalculator.calculateEpfProjection(
                    monthlyContribution: result.epfAccountSplit.totalMonthlyEpf,
                    dividendRatePct: _epfDividendRate,
                    withdrawalAmount: 10000,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'salary_epf_proj_title'.tr(namedArgs: {
                                'rate': _epfDividendRate.toStringAsFixed(1),
                              }),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: p.textDark,
                              ),
                            ),
                          ),
                          for (final r in [5.5, 6.0])
                            Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: ChoiceChip(
                                label: Text(
                                  '${r.toStringAsFixed(1)}%',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: _epfDividendRate == r
                                        ? Colors.white
                                        : p.textDark,
                                  ),
                                ),
                                selected: _epfDividendRate == r,
                                selectedColor: AppColors.primary,
                                backgroundColor: p.card,
                                showCheckmark: false,
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                onSelected: (_) =>
                                    setState(() => _epfDividendRate = r),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      KeyValueRow(
                        label: 'salary_epf_proj_10'.tr(),
                        value: formatRm(proj.projected10Yrs, decimals: 0),
                      ),
                      KeyValueRow(
                        label: 'salary_epf_proj_20'.tr(),
                        value: formatRm(proj.projected20Yrs, decimals: 0),
                        valueColor: AppColors.primary,
                        bold: true,
                      ),
                      KeyValueRow(
                        label: 'salary_epf_opp_cost'.tr(),
                        value: formatRm(proj.opportunityCost20Yrs, decimals: 0),
                        valueColor: AppColors.warning,
                      ),
                    ],
                  );
                }(),
              ],
            ],
          ),
        ),
        ),
        const SizedBox(height: 10),

        // Accordion 3: Bonus / 13th Month Preview
        KeyedSubtree(
          key: _kBonus,
          child: AccordionCard(
          icon: Icons.celebration_outlined,
          iconColor: AppColors.warning,
          iconBg: p.warningLight,
          title: 'salary_bonus_month_title'.tr(),
          subtitle: 'salary_bonus_month_sub'.tr(),
          badgeText: result.bonusMonth != null
              ? '+${formatRm(result.bonusMonth!.bonusNet, decimals: 0)}'
              : null,
          badgeColor: AppColors.warning,
          badgeBgColor: p.warningLight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MoneyInputField(
                label: 'salary_bonus_month_input'.tr(),
                controller: _oneOffBonusCtrl,
                onChanged: (v) => provider.updateSalary(
                  input.copyWith(oneOffBonusAmount: v),
                ),
              ),
              if (result.bonusMonth != null) ...[
                const SizedBox(height: 8),
                KeyValueRow(
                  label: 'salary_bonus_epf_ee'.tr(),
                  value: '-${formatRm(result.bonusMonth!.bonusEpfEmployee)}',
                ),
                KeyValueRow(
                  label: 'salary_bonus_socso'.tr(),
                  value: 'RM 0.00',
                  valueColor: AppColors.primary,
                ),
                KeyValueRow(
                  label: 'salary_bonus_pcb'.tr(),
                  value: '-${formatRm(result.bonusMonth!.bonusPcb)}',
                  valueColor: AppColors.warning,
                ),
                KeyValueRow(
                  label: 'salary_bonus_epf_er'.tr(),
                  value: '+${formatRm(result.bonusMonth!.bonusEpfEmployer)}',
                  valueColor: AppColors.primary,
                ),
                Divider(height: 12, color: p.border),
                KeyValueRow(
                  label: 'salary_bonus_net'.tr(),
                  value: formatRm(result.bonusMonth!.bonusNet),
                  valueColor: AppColors.primary,
                  bold: true,
                ),
                KeyValueRow(
                  label: 'salary_bonus_total_mo'.tr(),
                  value: formatRm(result.bonusMonth!.totalMonthNet),
                  valueColor: p.textDark,
                  bold: true,
                ),
              ],
            ],
          ),
        ),
        ),
        const SizedBox(height: 10),

        // Accordion 3: Raise / Job Hop Reality Check
        AccordionCard(
          icon: Icons.trending_up_rounded,
          iconColor: AppColors.secondary,
          iconBg: p.secondaryLight,
          title: 'salary_raise_title'.tr(),
          subtitle: 'salary_raise_sub'.tr(),
          badgeText: raise != null
              ? '${raise.grossPctChange >= 0 ? '+' : ''}${raise.grossPctChange.toStringAsFixed(1)}%'
              : null,
          badgeColor: raise != null
              ? (raise.beatsInflation ? AppColors.primary : AppColors.warning)
              : null,
          badgeBgColor: raise != null
              ? (raise.beatsInflation ? p.primaryLight : p.warningLight)
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MoneyInputField(
                label: 'salary_prev_gross_label'.tr(),
                controller: _prevGrossCtrl,
                onChanged: (v) => provider.updateSalary(
                  input.copyWith(previousGrossMonthly: v),
                ),
              ),
              if (raise != null) ...[
                const SizedBox(height: 10),
                KeyValueRow(
                  label: 'salary_raise_net_mo'.tr(),
                  value:
                      '${raise.netDiffMonthly >= 0 ? '+' : ''}${formatRm(raise.netDiffMonthly)}',
                  valueColor: raise.netDiffMonthly >= 0
                      ? AppColors.primary
                      : AppColors.danger,
                  bold: true,
                ),
                KeyValueRow(
                  label: 'salary_raise_net_yr'.tr(),
                  value:
                      '${raise.netDiffAnnual >= 0 ? '+' : ''}${formatRm(raise.netDiffAnnual, decimals: 0)}',
                  bold: true,
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: raise.beatsInflation
                        ? p.primaryLight
                        : p.warningLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        raise.beatsInflation
                            ? Icons.check_circle_rounded
                            : Icons.warning_amber_rounded,
                        size: 15,
                        color: raise.beatsInflation
                            ? AppColors.primary
                            : AppColors.warning,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          raise.beatsInflation
                              ? 'salary_raise_beats'.tr()
                              : 'salary_raise_below'.tr(),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: raise.beatsInflation
                                ? AppColors.primary
                                : AppColors.warning,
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
        const SizedBox(height: 10),

        // Accordion 5: Employment Act 1955 Overtime (OT) Checker
        () {
          final ot = PayCalculator.calculateOvertime(
            monthlyBasic: input.monthlyGross,
            dailyHours: _otDailyHours,
            normalHours: _otNormalHours,
            restHours: _otRestHours,
            publicHours: _otPublicHours,
          );
          return KeyedSubtree(
            key: _kOt,
            child: AccordionCard(
            icon: Icons.schedule_rounded,
            iconColor: AppColors.teal,
            iconBg: p.primaryLight,
            title: 'salary_ot_title'.tr(),
            subtitle: 'salary_ot_sub'.tr(),
            badgeText: ot.totalOvertimePay > 0
                ? '+${formatRm(ot.totalOvertimePay, decimals: 0)}'
                : null,
            badgeColor: AppColors.teal,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_ot_daily_hrs'.tr(),
                        controller: _otDailyHrsCtrl,
                        prefixText: null,
                        onChanged: (v) => setState(
                          () => _otDailyHours = v > 0 ? v : 8.0,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_ot_normal'.tr(),
                        controller: _otNormalCtrl,
                        prefixText: null,
                        onChanged: (v) => setState(() => _otNormalHours = v),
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
                        label: 'salary_ot_rest'.tr(),
                        controller: _otRestCtrl,
                        prefixText: null,
                        onChanged: (v) => setState(() => _otRestHours = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_ot_public'.tr(),
                        controller: _otPublicCtrl,
                        prefixText: null,
                        onChanged: (v) => setState(() => _otPublicHours = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label: 'salary_ot_hrp'.tr(),
                  value: formatRm(ot.hourlyRate),
                ),
                KeyValueRow(
                  label: 'salary_ot_total'.tr(),
                  value: formatRm(ot.totalOvertimePay),
                  valueColor: AppColors.primary,
                  bold: true,
                ),
                const SizedBox(height: 4),
                Text(
                  ot.isStatutoryCovered
                      ? 'salary_ot_note_covered'.tr()
                      : 'salary_ot_note_above'.tr(),
                  style: TextStyle(
                    fontSize: 10.5,
                    color: ot.isStatutoryCovered
                        ? AppColors.primary
                        : AppColors.warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Divider(height: 16, color: p.border),
                Text(
                  'salary_s18a_hdr'.tr(),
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
                        label: 'salary_s18a_cal'.tr(),
                        controller: _s18aCalCtrl,
                        prefixText: null,
                        allowDecimal: false,
                        onChanged: (v) => setState(
                          () => _s18aCalDays = v.round().clamp(28, 31),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_s18a_leave'.tr(),
                        controller: _s18aLeaveCtrl,
                        prefixText: null,
                        onChanged: (v) => setState(() => _s18aLeaveDays = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                () {
                  final pro = PayCalculator.calculateSection18aProration(
                    monthlySalary: input.monthlyGross,
                    calendarDaysInMonth: _s18aCalDays,
                    unpaidLeaveDays: _s18aLeaveDays,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      KeyValueRow(
                        label: 'salary_s18a_legal'.tr(namedArgs: {
                          'd': '$_s18aCalDays',
                        }),
                        value: '-${formatRm(pro.legalDeduction)}',
                        valueColor: AppColors.primary,
                        bold: true,
                      ),
                      KeyValueRow(
                        label: 'salary_s18a_wrong'.tr(),
                        value: '-${formatRm(pro.wrong26Deduction)}',
                        valueColor: AppColors.danger,
                      ),
                      if (pro.extraOverchargedBy26 > 0)
                        Text(
                          'salary_s18a_over'.tr(namedArgs: {
                            'amt': formatRm(pro.extraOverchargedBy26),
                          }),
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.danger,
                          ),
                        ),
                    ],
                  );
                }(),
                Divider(height: 16, color: p.border),
                () {
                  final otg = PayCalculator.calculateOtHoursForGoal(
                    monthlyBasic: input.monthlyGross,
                    targetExtraMonthly: _otGoal,
                    dailyHours: _otDailyHours,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'salary_otg_hdr'.tr(),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: p.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      MoneyInputField(
                        label: 'salary_otg_goal'.tr(),
                        controller: _otGoalCtrl,
                        onChanged: (v) => setState(() => _otGoal = v),
                      ),
                      const SizedBox(height: 6),
                      KeyValueRow(
                        label: 'salary_otg_15'.tr(namedArgs: {
                          'r': formatRm(otg.hourlyRate15x),
                        }),
                        value: 'salary_otg_hrs'.tr(namedArgs: {
                          'h': otg.hoursNeeded15x.toStringAsFixed(1),
                        }),
                        bold: true,
                      ),
                      KeyValueRow(
                        label: 'salary_otg_20'.tr(namedArgs: {
                          'r': formatRm(otg.hourlyRate20x),
                        }),
                        value: 'salary_otg_hrs'.tr(namedArgs: {
                          'h': otg.hoursNeeded20x.toStringAsFixed(1),
                        }),
                      ),
                      if (otg.belowMinimumWage1700)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: Text(
                            'salary_otg_mw'.tr(),
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.danger,
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          'salary_otg_mw_2027'.tr(),
                          style: TextStyle(
                            fontSize: 10,
                            color: p.textMuted,
                            height: 1.25,
                          ),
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
        const SizedBox(height: 10),

        // Accordion 6: Mid-Year Job Switch / Borang TP3 Simulator
        () {
          final tp3 = PayCalculator.calculateTp3Simulation(
            startMonth: _tp3Month,
            prevMonthsGross: _tp3PrevGross,
            prevMonthsEpf: _tp3PrevEpf,
            prevMonthsPcb: _tp3PrevPcb,
            newSalaryInput: input,
          );
          final isRefund = tp3.yearEndDeltaWithoutTp3 < 0;
          return KeyedSubtree(
            key: _kTp3,
            child: AccordionCard(
            icon: Icons.swap_horiz_rounded,
            iconColor: AppColors.secondary,
            iconBg: p.secondaryLight,
            title: 'salary_tp3_title'.tr(),
            subtitle: 'salary_tp3_sub'.tr(),
            badgeText: tp3.yearEndDeltaWithoutTp3.abs() > 0
                ? '${isRefund ? '+' : '-'}${formatRm(tp3.yearEndDeltaWithoutTp3.abs(), decimals: 0)}'
                : null,
            badgeColor: isRefund ? AppColors.primary : AppColors.warning,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_tp3_month'.tr(),
                        controller: _tp3MonthCtrl,
                        prefixText: null,
                        allowDecimal: false,
                        onChanged: (v) => setState(
                          () => _tp3Month = v.round().clamp(1, 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_tp3_prev_gross'.tr(),
                        controller: _tp3PrevGrossCtrl,
                        onChanged: (v) => setState(() => _tp3PrevGross = v),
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
                        label: 'salary_tp3_prev_epf'.tr(),
                        controller: _tp3PrevEpfCtrl,
                        onChanged: (v) => setState(() => _tp3PrevEpf = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_tp3_prev_pcb'.tr(),
                        controller: _tp3PrevPcbCtrl,
                        onChanged: (v) => setState(() => _tp3PrevPcb = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label: 'salary_tp3_annual_gross'.tr(),
                  value: formatRm(tp3.actualAnnualGross, decimals: 0),
                ),
                KeyValueRow(
                  label: 'salary_tp3_actual_tax'.tr(),
                  value: formatRm(tp3.actualAnnualTax, decimals: 0),
                ),
                KeyValueRow(
                  label: 'salary_tp3_without'.tr(),
                  value: formatRm(tp3.pcbWithoutTp3Monthly),
                  valueColor: AppColors.warning,
                ),
                KeyValueRow(
                  label: 'salary_tp3_with'.tr(),
                  value: formatRm(tp3.pcbWithTp3Monthly),
                  valueColor: AppColors.primary,
                  bold: true,
                ),
                KeyValueRow(
                  label: isRefund
                      ? 'salary_tp3_refund'.tr()
                      : 'salary_tp3_owe'.tr(),
                  value: formatRm(tp3.yearEndDeltaWithoutTp3.abs(), decimals: 0),
                  valueColor: isRefund ? AppColors.primary : AppColors.danger,
                  bold: true,
                ),
              ],
            ),
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 7: Sdn Bhd Salary vs Dividend Optimizer
        () {
          final sdn = PayCalculator.calculateSdnBhdSplit(
            annualCompanyProfit: _sdnProfit,
            monthlyDirectorSalary: _sdnSalary,
            extraAnnualRelief: input.annualExtraTaxRelief,
            taxYear: input.taxYear,
          );
          return KeyedSubtree(
            key: _kSdn,
            child: AccordionCard(
            icon: Icons.business_center_outlined,
            iconColor: AppColors.navy,
            iconBg: p.surfaceInput,
            title: 'salary_sdnbhd_title'.tr(),
            subtitle: input.taxYear >= 2027
                ? 'salary_sdnbhd_sub_2027'.tr()
                : 'salary_sdnbhd_sub'.tr(),
            badgeText: '${sdn.effectiveCombinedTaxPct.toStringAsFixed(1)}%',
            badgeColor: p.textDark,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_sdnbhd_profit'.tr(),
                        controller: _sdnProfitCtrl,
                        onChanged: (v) => setState(() => _sdnProfit = v),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_sdnbhd_dir_sal'.tr(),
                        controller: _sdnSalaryCtrl,
                        onChanged: (v) => setState(() => _sdnSalary = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label: 'salary_sdnbhd_corp_tax'.tr(),
                  value: formatRm(sdn.corporateTax, decimals: 0),
                ),
                KeyValueRow(
                  label: 'salary_sdnbhd_dividend'.tr(),
                  value: formatRm(sdn.singleTierDividend, decimals: 0),
                  valueColor: AppColors.primary,
                ),
                if (sdn.dividendTax2Pct > 0)
                  KeyValueRow(
                    label: 'salary_sdnbhd_div_tax'.tr(),
                    value: formatRm(sdn.dividendTax2Pct, decimals: 0),
                    valueColor: AppColors.warning,
                  ),
                KeyValueRow(
                  label: 'salary_sdnbhd_pers_tax'.tr(),
                  value: formatRm(sdn.personalTax, decimals: 0),
                ),
                KeyValueRow(
                  label: 'salary_sdnbhd_leakage'.tr(namedArgs: {
                    'pct': sdn.effectiveCombinedTaxPct.toStringAsFixed(1),
                  }),
                  value: formatRm(sdn.totalTaxLeakage, decimals: 0),
                  valueColor: AppColors.danger,
                  bold: true,
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'salary_sdnbhd_best'.tr(namedArgs: {
                      'sal': formatRm(sdn.optimalMonthlySalary, decimals: 0),
                      'tax': formatRm(sdn.optimalTaxLeakage, decimals: 0),
                    }),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: p.textDark,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'salary_sdnbhd_note'.tr(),
                  style: TextStyle(fontSize: 10, color: p.textMuted),
                ),
              ],
            ),
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 8: KWSP 2026/2027 RIA & i-Saraan Check
        () {
          final riaIs2027 = input.taxYear >= 2027;
          final ria = PayCalculator.calculateKwspRia(
            currentAge: _riaAge,
            currentEpfBalance: _riaBal,
            monthlyTotalEpf: result.epfAccountSplit.totalMonthlyEpf,
            voluntaryAnnual: _riaVol,
            dividendRatePct: _epfDividendRate,
            taxYear: input.taxYear,
          );
          final tierLabel = switch (ria.tierReached) {
            KwspRiaTier.enhanced => 'salary_ria_tier_enhanced'.tr(),
            KwspRiaTier.adequate => 'salary_ria_tier_adequate'.tr(),
            KwspRiaTier.basic => 'salary_ria_tier_basic'.tr(),
            KwspRiaTier.below => 'salary_ria_tier_below'.tr(),
          };
          final rw = PayCalculator.calculateRetirementRunway(
            startingBalance: ria.projectedAt60,
            initialMonthlySpend: _rwSpend,
            inflationPct: _rwInf,
          );
          return KeyedSubtree(
            key: _kRia,
            child: AccordionCard(
            icon: Icons.savings_outlined,
            iconColor: AppColors.primary,
            iconBg: p.primaryLight,
            title: riaIs2027
                ? 'salary_ria_title_2027'.tr()
                : 'salary_ria_title'.tr(),
            subtitle: riaIs2027
                ? 'salary_ria_sub_2027'.tr()
                : 'salary_ria_sub'.tr(),
            badgeText: ria.isOnTrack2026 ? 'OK' : formatRm(ria.gapAtAge2026.abs(), decimals: 0),
            badgeColor: ria.isOnTrack2026 ? AppColors.primary : AppColors.warning,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_ria_age'.tr(),
                        controller: _riaAgeCtrl,
                        prefixText: null,
                        allowDecimal: false,
                        onChanged: (v) =>
                            setState(() => _riaAge = v.round().clamp(18, 60)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_ria_bal'.tr(),
                        controller: _riaBalCtrl,
                        onChanged: (v) => setState(() => _riaBal = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                MoneyInputField(
                  label: 'salary_ria_vol'.tr(),
                  controller: _riaVolCtrl,
                  onChanged: (v) => setState(() => _riaVol = v),
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label: (riaIs2027
                          ? 'salary_ria_bench_2027'
                          : 'salary_ria_bench')
                      .tr(namedArgs: {'age': '$_riaAge'}),
                  value: formatRm(ria.ageBenchmark2026, decimals: 0),
                ),
                KeyValueRow(
                  label: ria.isOnTrack2026
                      ? 'salary_ria_ahead'.tr(namedArgs: {
                          'amt': formatRm(ria.gapAtAge2026.abs(), decimals: 0),
                        })
                      : 'salary_ria_behind'.tr(namedArgs: {
                          'amt': formatRm(ria.gapAtAge2026.abs(), decimals: 0),
                        }),
                  value: ria.isOnTrack2026 ? 'OK' : '!',
                  valueColor:
                      ria.isOnTrack2026 ? AppColors.primary : AppColors.warning,
                  bold: true,
                ),
                KeyValueRow(
                  label: 'salary_ria_proj60'.tr(),
                  value: formatRm(ria.projectedAt60, decimals: 0),
                  valueColor: AppColors.primary,
                  bold: true,
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 9,
                    width: double.infinity,
                    color: p.surfaceInput,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor:
                          (ria.projectedAt60 / 1300000.0).clamp(0.02, 1.0),
                      child: Container(
                        decoration: BoxDecoration(
                          color: ria.tierReached == KwspRiaTier.below
                              ? AppColors.warning
                              : AppColors.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 6,
                    runSpacing: 2,
                    children: [
                      Text(
                        'salary_ria_mark_basic'.tr(),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: ria.projectedAt60 >= 390000
                              ? AppColors.primary
                              : p.textMuted,
                        ),
                      ),
                      Text(
                        'salary_ria_mark_adequate'.tr(),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: ria.projectedAt60 >= 650000
                              ? AppColors.primary
                              : p.textMuted,
                        ),
                      ),
                      Text(
                        'salary_ria_mark_enhanced'.tr(),
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: ria.projectedAt60 >= 1300000
                              ? AppColors.primary
                              : p.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  tierLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: ria.tierReached == KwspRiaTier.below
                        ? AppColors.warning
                        : AppColors.primary,
                  ),
                ),
                if (riaIs2027) ...[
                  const SizedBox(height: 3),
                  Text(
                    'salary_ria_excess_2027'.tr(),
                    style: TextStyle(
                      fontSize: 9.8,
                      color: p.textMuted,
                      height: 1.25,
                    ),
                  ),
                ],
                if (ria.iSaraanMatchAnnual > 0) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    decoration: BoxDecoration(
                      color: p.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          size: 16,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'salary_ria_isaraan'.tr(namedArgs: {
                              'amt': formatRm(ria.iSaraanMatchAnnual,
                                  decimals: 0),
                            }),
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'salary_epf_100k_note'.tr(),
                    style: TextStyle(fontSize: 10, color: p.textMuted),
                  ),
                ],
                Divider(height: 16, color: p.border),
                Text(
                  'salary_runway_hdr'.tr(),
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
                        label: 'salary_runway_spend'.tr(),
                        controller: _rwSpendCtrl,
                        onChanged: (v) => setState(() => _rwSpend = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_runway_inf'.tr(),
                        controller: _rwInfCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _rwInf = v.clamp(0, 15)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                KeyValueRow(
                  label: 'salary_runway_safe4'.tr(),
                  value: 'unit_per_month'.tr(namedArgs: {
                    'amt': formatRm(rw.safeMonthly4Pct, decimals: 0),
                  }),
                ),
                KeyValueRow(
                  label: 'salary_runway_lasts'.tr(),
                  value: rw.lastsFull50Yrs
                      ? 'salary_runway_forever'.tr()
                      : 'salary_runway_yrs'.tr(namedArgs: {
                          'yrs': rw.yearsLasted.toStringAsFixed(1),
                          'age': '${rw.depletedAge}',
                        }),
                  valueColor: rw.lastsFull50Yrs || rw.yearsLasted >= 20
                      ? AppColors.primary
                      : AppColors.warning,
                  bold: true,
                ),
              ],
            ),
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 9: Freelancer Form B & CP500 Estimator
        () {
          final cp = PayCalculator.calculateFreelancerCp500(
            annualRevenue: _cpRev,
            businessExpenses: _cpExp,
            voluntaryEpf: _cpEpf,
            extraReliefs: input.annualExtraTaxRelief,
            maritalStatus: input.maritalStatus,
            childrenCount: input.childrenCount,
            taxYear: input.taxYear,
          );
          return KeyedSubtree(
            key: _kCp,
            child: AccordionCard(
            icon: Icons.laptop_mac_rounded,
            iconColor: AppColors.secondary,
            iconBg: p.secondaryLight,
            title: 'salary_cp500_title'.tr(),
            subtitle: 'salary_cp500_sub'.tr(),
            badgeText: cp.biMonthlyCp500 > 0
                ? formatRm(cp.biMonthlyCp500, decimals: 0)
                : 'RM 0',
            badgeColor: AppColors.secondary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_cp500_rev'.tr(),
                        controller: _cpRevCtrl,
                        onChanged: (v) => setState(() => _cpRev = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'salary_cp500_exp'.tr(),
                        controller: _cpExpCtrl,
                        onChanged: (v) => setState(() => _cpExp = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                MoneyInputField(
                  label: 'salary_cp500_epf'.tr(),
                  controller: _cpEpfCtrl,
                  onChanged: (v) => setState(() => _cpEpf = v),
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label: 'salary_cp500_net'.tr(),
                  value: formatRm(cp.netBusinessIncome, decimals: 0),
                ),
                KeyValueRow(
                  label: 'salary_cp500_tax'.tr(),
                  value: formatRm(cp.annualTax, decimals: 0),
                  bold: true,
                ),
                KeyValueRow(
                  label: 'salary_cp500_bimo'.tr(),
                  value: formatRm(cp.biMonthlyCp500),
                  valueColor: AppColors.secondary,
                  bold: true,
                ),
                KeyValueRow(
                  label: 'salary_cp500_reserve'.tr(),
                  value: 'unit_per_month'.tr(namedArgs: {
                    'amt': formatRm(cp.monthlyReserve),
                  }),
                  valueColor: AppColors.primary,
                ),
                const SizedBox(height: 4),
                Text(
                  'salary_cp500_tip'.tr(),
                  style: TextStyle(fontSize: 10.5, color: p.textMuted),
                ),
                const SizedBox(height: 4),
                Text(
                  _cpRev < 3000000
                      ? 'salary_einv_exempt'.tr()
                      : 'salary_einv_req'.tr(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    color: _cpRev < 3000000
                        ? AppColors.primary
                        : AppColors.warning,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'salary_rent_sst_note'.tr(),
                  style: TextStyle(fontSize: 10, color: p.textMuted),
                ),
              ],
            ),
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 10: Retrenchment & PERKESO EIS (JSA) Estimator
        () {
          final ret = PayCalculator.calculateRetrenchmentAndEis(
            monthlySalary: result.grossMonthly,
            yearsOfService: _eisYos,
            unusedLeaveDays: _eisLeave,
            noticeMonths: _eisNotice,
          );
          final jsa = ret.eisMonthlyPayouts;
          return KeyedSubtree(
            key: _kEis,
            child: AccordionCard(
              icon: Icons.work_off_outlined,
              iconColor: AppColors.warning,
              iconBg: p.warningLight,
              title: 'salary_eis_title'.tr(),
              subtitle: 'salary_eis_sub'.tr(),
              badgeText: formatRm(ret.eisTotal6Months, decimals: 0),
              badgeColor: AppColors.warning,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      ChoiceChip(
                        label: Text(
                          'salary_eis_mode_layoff'.tr(),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: !_resignMode ? Colors.white : p.textDark,
                          ),
                        ),
                        selected: !_resignMode,
                        selectedColor: AppColors.warning,
                        backgroundColor: p.surfaceInput,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _resignMode = false),
                      ),
                      ChoiceChip(
                        label: Text(
                          'salary_eis_mode_resign'.tr(),
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: _resignMode ? Colors.white : p.textDark,
                          ),
                        ),
                        selected: _resignMode,
                        selectedColor: AppColors.secondary,
                        backgroundColor: p.surfaceInput,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => setState(() => _resignMode = true),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_resignMode) ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: MoneyInputField(
                            label: 'salary_resign_short'.tr(),
                            controller: _resignShortCtrl,
                            prefixText: null,
                            onChanged: (v) =>
                                setState(() => _resignShortDays = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: MoneyInputField(
                            label: 'salary_eis_leave'.tr(),
                            controller: _eisLeaveCtrl,
                            prefixText: null,
                            onChanged: (v) => setState(() => _eisLeave = v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    () {
                      final r = PayCalculator.calculateResignationBuyout(
                        monthlySalary: result.grossMonthly,
                        shortfallDays: _resignShortDays,
                        unusedLeaveDays: _eisLeave,
                        calendarDaysInMonth: _s18aCalDays,
                      );
                      final receive = r.netSettlement >= 0;
                      return Column(
                        children: [
                          KeyValueRow(
                            label: 'salary_resign_owed'.tr(namedArgs: {
                              'd': '$_s18aCalDays',
                            }),
                            value: '-${formatRm(r.buyoutOwed, decimals: 0)}',
                            valueColor: AppColors.danger,
                          ),
                          KeyValueRow(
                            label: 'salary_resign_leave'.tr(),
                            value:
                                '+${formatRm(r.leaveEncashment, decimals: 0)}',
                            valueColor: AppColors.primary,
                          ),
                          KeyValueRow(
                            label: receive
                                ? 'salary_resign_net_recv'.tr()
                                : 'salary_resign_net_pay'.tr(),
                            value:
                                '${receive ? '+' : '-'}${formatRm(r.netSettlement.abs(), decimals: 0)}',
                            valueColor: receive
                                ? AppColors.primary
                                : AppColors.danger,
                            bold: true,
                          ),
                        ],
                      );
                    }(),
                  ] else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: MoneyInputField(
                            label: 'salary_eis_yos'.tr(),
                            controller: _eisYosCtrl,
                            prefixText: null,
                            onChanged: (v) => setState(() => _eisYos = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: MoneyInputField(
                            label: 'salary_eis_leave'.tr(),
                            controller: _eisLeaveCtrl,
                            prefixText: null,
                            onChanged: (v) => setState(() => _eisLeave = v),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    MoneyInputField(
                      label: 'salary_eis_notice'.tr(),
                      controller: _eisNoticeCtrl,
                      prefixText: null,
                      onChanged: (v) => setState(() => _eisNotice = v),
                    ),
                    const SizedBox(height: 8),
                    KeyValueRow(
                      label: 'salary_eis_sev'.tr(namedArgs: {
                        'days': '${ret.daysPerYear}',
                      }),
                      value: formatRm(ret.severancePay, decimals: 0),
                    ),
                    KeyValueRow(
                      label: 'salary_eis_exempt'.tr(),
                      value: formatRm(ret.exemptSeveranceAmount, decimals: 0),
                      valueColor: AppColors.primary,
                    ),
                    if (ret.taxableSeveranceExcess > 0)
                      KeyValueRow(
                        label: 'salary_eis_taxable_excess'.tr(),
                        value:
                            formatRm(ret.taxableSeveranceExcess, decimals: 0),
                        valueColor: AppColors.warning,
                      ),
                    KeyValueRow(
                      label: 'salary_eis_taxable_other'.tr(),
                      value: formatRm(
                        ret.leaveEncashment + ret.noticePay,
                        decimals: 0,
                      ),
                      valueColor: AppColors.warning,
                    ),
                    KeyValueRow(
                      label: 'salary_eis_leave_cash'.tr(),
                      value: formatRm(ret.leaveEncashment, decimals: 0),
                    ),
                    KeyValueRow(
                      label: 'salary_eis_notice_pay'.tr(),
                      value: formatRm(ret.noticePay, decimals: 0),
                    ),
                    KeyValueRow(
                      label: 'salary_eis_total_pkg'.tr(),
                      value: formatRm(ret.totalPackage, decimals: 0),
                      valueColor: AppColors.primary,
                      bold: true,
                    ),
                    Divider(height: 14, color: p.border),
                    KeyValueRow(
                      label: 'salary_eis_jsa_total'.tr(),
                      value: formatRm(ret.eisTotal6Months, decimals: 0),
                      valueColor: AppColors.warning,
                      bold: true,
                    ),
                    if (jsa.length == 6)
                      Text(
                        'salary_eis_jsa_row'.tr(namedArgs: {
                          'm1': formatRm(jsa[0], decimals: 0),
                          'm2': formatRm(jsa[1], decimals: 0),
                          'm3': formatRm(jsa[2], decimals: 0),
                          'm5': formatRm(jsa[4], decimals: 0),
                        }),
                        style: TextStyle(fontSize: 10.5, color: p.textMuted),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      ret.isStatutoryCovered
                          ? 'salary_eis_note_cov'.tr()
                          : 'salary_eis_note_above'.tr(),
                      style: TextStyle(fontSize: 10, color: p.textMuted),
                    ),
                  ],
                  Divider(height: 14, color: p.border),
                  () {
                    final lv = PayCalculator.getStatutoryLeaveTier(_eisYos);
                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(
                        color: p.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'salary_leave_hdr'.tr(),
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: p.textDark,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'salary_leave_row'.tr(namedArgs: {
                              'al': '${lv.annualDays}',
                              'mc': '${lv.sickDays}',
                              'h': '${lv.hospitalisationDays}',
                            }),
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'salary_mat_pat'.tr(),
                            style: TextStyle(fontSize: 10, color: p.textMuted),
                          ),
                        ],
                      ),
                    );
                  }(),
                ],
              ),
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 11: Joint vs Separate Tax + PRS / SSPN Savings
        () {
          final jt = PayCalculator.calculateJointVsSeparateTax(
            yourAnnualGross: result.annualGross,
            yourAnnualEpf: result.epfEmployee * 12.0,
            spouseAnnualGross: _jtSpouseYr,
            spouseAnnualEpf: _jtSpouseEpf,
            childrenCount: input.childrenCount,
            yourExtraRelief: input.annualExtraTaxRelief,
            prsContribution: _jtPrs,
            sspnContribution: _jtSspn,
            taxYear: input.taxYear,
          );
          final sepWins = jt.separateSavings >= 0;
          return KeyedSubtree(
            key: _kJtax,
            child: AccordionCard(
              icon: Icons.family_restroom_rounded,
              iconColor: AppColors.secondary,
              iconBg: p.secondaryLight,
              title: 'salary_jtax_title'.tr(),
              subtitle: 'salary_jtax_sub'.tr(),
              badgeText: formatRm(jt.separateSavings.abs(), decimals: 0),
              badgeColor: sepWins ? AppColors.primary : AppColors.secondary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'salary_jtax_spouse_yr'.tr(),
                          controller: _jtSpouseYrCtrl,
                          onChanged: (v) => setState(() => _jtSpouseYr = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'salary_jtax_spouse_epf'.tr(),
                          controller: _jtSpouseEpfCtrl,
                          onChanged: (v) => setState(() => _jtSpouseEpf = v),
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
                          label: 'salary_jtax_prs'.tr(),
                          controller: _jtPrsCtrl,
                          onChanged: (v) => setState(() => _jtPrs = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'salary_jtax_sspn'.tr(),
                          controller: _jtSspnCtrl,
                          onChanged: (v) => setState(() => _jtSspn = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  KeyValueRow(
                    label: 'salary_jtax_sep'.tr(),
                    value: formatRm(jt.separateTaxTotal, decimals: 0),
                    bold: sepWins,
                  ),
                  KeyValueRow(
                    label: 'salary_jtax_joint'.tr(),
                    value: formatRm(jt.jointTaxTotal, decimals: 0),
                    bold: !sepWins,
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: sepWins ? p.primaryLight : p.secondaryLight,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      sepWins
                          ? 'salary_jtax_sep_wins'.tr(namedArgs: {
                              'amt': formatRm(jt.separateSavings.abs(),
                                  decimals: 0),
                            })
                          : 'salary_jtax_joint_wins'.tr(namedArgs: {
                              'amt': formatRm(jt.separateSavings.abs(),
                                  decimals: 0),
                            }),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color:
                            sepWins ? AppColors.primary : AppColors.secondary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  KeyValueRow(
                    label: 'salary_jtax_prs_save'.tr(),
                    value: formatRm(jt.prsTaxSaved, decimals: 0),
                    valueColor: AppColors.primary,
                  ),
                  KeyValueRow(
                    label: 'salary_jtax_sspn_save'.tr(),
                    value: formatRm(jt.sspnTaxSaved, decimals: 0),
                    valueColor: AppColors.primary,
                  ),
                ],
              ),
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 12: SG <-> MY Cross-Border Commuter (Offline Manual FX)
        () {
          final sg = PayCalculator.calculateSgCommute(
            monthlySgdSalary: _sgSgd,
            sgdToMyrRate: _sgFx,
            isTaxResident: _sgResident,
          );
          return KeyedSubtree(
            key: _kSg,
            child: AccordionCard(
              icon: Icons.commute_rounded,
              iconColor: AppColors.teal,
              iconBg: p.primaryLight,
              title: 'salary_sg_title'.tr(),
              subtitle: 'salary_sg_sub'.tr(),
              badgeText: formatRm(sg.monthlyNetMyr, decimals: 0),
              badgeColor: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'salary_sg_gross'.tr(),
                          controller: _sgSgdCtrl,
                          prefixText: 'S\$ ',
                          onChanged: (v) => setState(() => _sgSgd = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'salary_sg_fx'.tr(),
                          controller: _sgFxCtrl,
                          prefixText: null,
                          onChanged: (v) => setState(() => _sgFx = v),
                        ),
                      ),
                    ],
                  ),
                  SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text(
                      'salary_sg_res'.tr(),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: p.textDark,
                      ),
                    ),
                    activeTrackColor: AppColors.primary,
                    value: _sgResident,
                    onChanged: (v) => setState(() => _sgResident = v),
                  ),
                  KeyValueRow(
                    label: 'salary_sg_tax_yr'.tr(),
                    value: 'S\$ ${sg.annualIrasTaxSgd.toStringAsFixed(0)}',
                  ),
                  KeyValueRow(
                    label: 'salary_sg_reserve'.tr(),
                    value: 'S\$ ${sg.monthlyTaxReserveSgd.toStringAsFixed(2)}',
                    valueColor: AppColors.warning,
                  ),
                  KeyValueRow(
                    label: 'salary_sg_net_sgd'.tr(),
                    value: 'S\$ ${sg.monthlyNetSgd.toStringAsFixed(2)}',
                    bold: true,
                  ),
                  KeyValueRow(
                    label: 'salary_sg_net_myr'.tr(),
                    value: formatRm(sg.monthlyNetMyr),
                    valueColor: AppColors.primary,
                    bold: true,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'salary_sg_note'.tr(),
                    style: TextStyle(fontSize: 10, color: p.textMuted),
                  ),
                ],
              ),
            ),
          );
        }(),
        const SizedBox(height: 14),

        // Core handoff CTA button -> Tab 2 DSR Check (pill)
        ElevatedButton.icon(
          onPressed: provider.sendNetSalaryToDsr,
          icon: const Icon(Icons.arrow_forward_rounded, size: 19),
          label: Text(
            'salary_use_for_dsr'.tr(),
            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 15),
            elevation: 0,
            shape: const StadiumBorder(),
          ),
        ),
      ],
    );
  }
}

class _ModeSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeSegment({
    required this.label,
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
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? p.card : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
            boxShadow: selected ? AppShadows.card : null,
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected ? p.textDark : p.textMuted,
            ),
          ),
        ),
      ),
    );
  }
}

class _CounterButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _CounterButton({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: onTap == null ? p.bg : p.surfaceInput,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: p.border),
        ),
        child: Icon(
          icon,
          size: 18,
          color: onTap == null ? p.border : p.textDark,
        ),
      ),
    );
  }
}
