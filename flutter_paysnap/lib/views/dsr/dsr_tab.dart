import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:paysnap_my/core/config.dart';
import 'package:paysnap_my/core/formatters.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/pay_calculator.dart';
import 'package:paysnap_my/views/widgets/accordion_card.dart';
import 'package:paysnap_my/views/widgets/charts.dart';
import 'package:paysnap_my/views/widgets/common_widgets.dart';

class DsrTab extends StatefulWidget {
  const DsrTab({super.key});

  @override
  State<DsrTab> createState() => _DsrTabState();
}

class _DsrTabState extends State<DsrTab> {
  late final TextEditingController _incomeCtrl;
  late final TextEditingController _varIncomeCtrl;
  late final TextEditingController _spouseIncomeCtrl;
  late final TextEditingController _spouseCommitCtrl;
  late final TextEditingController _housingCtrl;
  late final TextEditingController _carCtrl;
  late final TextEditingController _personalCtrl;
  late final TextEditingController _ptptnCtrl;
  late final TextEditingController _ccBalanceCtrl;
  late final TextEditingController _microDebtCtrl;
  late final TextEditingController _cardAprCtrl;
  late final TextEditingController _btMonthsCtrl;
  late final TextEditingController _btFeeCtrl;
  late final TextEditingController _plFlatCtrl;
  late final TextEditingController _ptptnBalCtrl;
  late final TextEditingController _ptptnYrsCtrl;
  late final TextEditingController _snowExtraCtrl;
  late final TextEditingController _snowCcAprCtrl;
  late final TextEditingController _snowPlAprCtrl;
  late final TextEditingController _snowPtAprCtrl;
  late final TextEditingController _emCashCtrl;
  late final TextEditingController _emLivingCtrl;
  late final TextEditingController _splitBillsCtrl;
  late final TextEditingController _splitPartnerCtrl;
  late final TextEditingController _cbSpendCtrl;
  late final TextEditingController _cbRateCtrl;
  late final TextEditingController _cbCapCtrl;
  late final TextEditingController _cbCardsCtrl;
  late final TextEditingController _ccLimitCtrl;
  double _ccLimit = 10000;
  double _cbSpend = 1000;
  double _cbRate = 8;
  double _cbCap = 30;
  int _cbCards = 2;
  double _splitBills = 3000;
  double _splitPartner = 3500;
  final _kCard = GlobalKey();
  final _kPtptn = GlobalKey();
  final _kSnow = GlobalKey();
  final _kEmerg = GlobalKey();
  final _kOpr = GlobalKey();
  double _cardApr = 18.0;
  int _btMonths = 12;
  double _btFeePct = 2.0;
  double _plFlatRatePct = 5.0;
  double _ptptnBal = 25000;
  int _ptptnYrs = 10;
  double _ptptnDiscPct = 10.0;
  double _ptptnInvPct = 5.5;
  double _snowExtra = 300;
  double _snowCcApr = 18.0;
  double _snowPlApr = 8.0;
  double _snowPtApr = 2.0;
  double _emCash = 15000;
  double _emLiving = 2000;
  int _lastSyncRevision = -1;
  bool _showSyncedBadge = false;

  @override
  void initState() {
    super.initState();
    final dsr = context.read<AppProvider>().dsrInput;
    _incomeCtrl =
        TextEditingController(text: dsr.netMonthlyIncome.toStringAsFixed(0));
    _varIncomeCtrl =
        TextEditingController(text: _nz(dsr.variableIncomeMonthly));
    _spouseIncomeCtrl = TextEditingController(text: _nz(dsr.spouseNetIncome));
    _spouseCommitCtrl = TextEditingController(text: _nz(dsr.spouseCommitments));
    _housingCtrl = TextEditingController(text: _nz(dsr.housingLoan));
    _carCtrl = TextEditingController(text: _nz(dsr.carLoan));
    _personalCtrl = TextEditingController(text: _nz(dsr.personalLoan));
    _ptptnCtrl = TextEditingController(text: _nz(dsr.ptptn));
    _ccBalanceCtrl = TextEditingController(text: _nz(dsr.creditCardBalance));
    _microDebtCtrl = TextEditingController(text: _nz(dsr.microDebt));
    _cardAprCtrl = TextEditingController(text: '18.0');
    _btMonthsCtrl = TextEditingController(text: '12');
    _btFeeCtrl = TextEditingController(text: '2.0');
    _plFlatCtrl = TextEditingController(text: '5.0');
    _ptptnBalCtrl = TextEditingController(text: '25000');
    _ptptnYrsCtrl = TextEditingController(text: '10');
    _snowExtraCtrl = TextEditingController(text: '300');
    _snowCcAprCtrl = TextEditingController(text: '18.0');
    _snowPlAprCtrl = TextEditingController(text: '8.0');
    _snowPtAprCtrl = TextEditingController(text: '2.0');
    _emCashCtrl = TextEditingController(text: '15000');
    _emLivingCtrl = TextEditingController(text: '2000');
    _splitBillsCtrl = TextEditingController(text: '3000');
    _splitPartnerCtrl = TextEditingController(text: '3500');
    _cbSpendCtrl = TextEditingController(text: '1000');
    _cbRateCtrl = TextEditingController(text: '8');
    _cbCapCtrl = TextEditingController(text: '30');
    _cbCardsCtrl = TextEditingController(text: '2');
    _ccLimitCtrl = TextEditingController(text: '10000');
    final provider = context.read<AppProvider>();
    _lastSyncRevision = provider.dsrSyncRevision;
    _showSyncedBadge = provider.dsrSyncedFromSalary;
  }

  static String _nz(double v) => v > 0 ? v.toStringAsFixed(0) : '';

  @override
  void dispose() {
    _incomeCtrl.dispose();
    _varIncomeCtrl.dispose();
    _spouseIncomeCtrl.dispose();
    _spouseCommitCtrl.dispose();
    _housingCtrl.dispose();
    _carCtrl.dispose();
    _personalCtrl.dispose();
    _ptptnCtrl.dispose();
    _ccBalanceCtrl.dispose();
    _microDebtCtrl.dispose();
    _cardAprCtrl.dispose();
    _btMonthsCtrl.dispose();
    _btFeeCtrl.dispose();
    _plFlatCtrl.dispose();
    _ptptnBalCtrl.dispose();
    _ptptnYrsCtrl.dispose();
    _snowExtraCtrl.dispose();
    _snowCcAprCtrl.dispose();
    _snowPlAprCtrl.dispose();
    _snowPtAprCtrl.dispose();
    _emCashCtrl.dispose();
    _emLivingCtrl.dispose();
    _splitBillsCtrl.dispose();
    _splitPartnerCtrl.dispose();
    _cbSpendCtrl.dispose();
    _cbRateCtrl.dispose();
    _cbCapCtrl.dispose();
    _cbCardsCtrl.dispose();
    _ccLimitCtrl.dispose();
    super.dispose();
  }

  void _syncControllersIfNeeded(AppProvider provider) {
    if (provider.dsrSyncRevision != _lastSyncRevision) {
      _lastSyncRevision = provider.dsrSyncRevision;
      final d = provider.dsrInput;
      _incomeCtrl.text = d.netMonthlyIncome.toStringAsFixed(0);
      _varIncomeCtrl.text = _nz(d.variableIncomeMonthly);
      _spouseIncomeCtrl.text = _nz(d.spouseNetIncome);
      _spouseCommitCtrl.text = _nz(d.spouseCommitments);
      _housingCtrl.text = _nz(d.housingLoan);
      _carCtrl.text = _nz(d.carLoan);
      _personalCtrl.text = _nz(d.personalLoan);
      _ptptnCtrl.text = _nz(d.ptptn);
      _ccBalanceCtrl.text = _nz(d.creditCardBalance);
      _microDebtCtrl.text = _nz(d.microDebt);
      _showSyncedBadge = provider.dsrSyncedFromSalary;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Subscribe to EasyLocalization locale changes so all .tr() strings rebuild.
    context.locale;
    final provider = context.read<AppProvider>();
    context.select<AppProvider, (DsrInput, DsrResult, int, bool, SalaryResult)>(
      (p) => (p.dsrInput, p.dsrResult, p.dsrSyncRevision, p.dsrSyncedFromSalary, p.salaryResult),
    );
    _syncControllersIfNeeded(provider);
    final input = provider.dsrInput;
    final res = provider.dsrResult;

    final p = AppPalette.of(context);
    final (Color riskColor, Color riskBg, String riskLabel) =
        switch (res.riskLevel) {
      DsrRiskLevel.low => (
          AppColors.success,
          p.primaryLight,
          'dsr_risk_low'.tr(),
        ),
      DsrRiskLevel.moderate => (
          AppColors.warning,
          p.warningLight,
          'dsr_risk_moderate'.tr(),
        ),
      DsrRiskLevel.high => (
          AppColors.danger,
          p.dangerLight,
          'dsr_risk_high'.tr(),
        ),
    };

    final hasOprStress = res.oprStressPoints.any((p) => p.extraMonthlyPayment > 0);
    final worstOpr = hasOprStress ? res.oprStressPoints.last : null;

    return ListView(
      cacheExtent: 3500,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // Gauge Chart Card
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'dsr_title'.tr(),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: p.textDark,
                      ),
                    ),
                  ),
                  if (_showSyncedBadge)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: p.primaryLight,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'dsr_income_synced'.tr(),
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              SemiCircleGaugeChart(
                dsrPct: res.dsrPct,
                statusLabel: riskLabel,
                statusColor: riskColor,
              ),
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 12,
                runSpacing: 6,
                children: [
                  _LegendPill(
                      color: AppColors.success,
                      text: 'dsr_risk_legend_low'.tr()),
                  _LegendPill(
                      color: AppColors.warning,
                      text: 'dsr_risk_legend_mid'.tr()),
                  _LegendPill(
                      color: AppColors.danger,
                      text: 'dsr_risk_legend_high'.tr()),
                ],
              ),
              const Divider(height: 18, color: AppColors.border),
              Text(
                'dsr_effective_income'.tr(namedArgs: {
                  'amt': formatRm(res.effectiveNetIncome),
                }),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 2),
              KeyValueRow(
                label: 'dsr_total_commitments'.tr(),
                value: formatRm(res.totalCommitments),
                valueColor: riskColor,
                bold: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Reverse Affordability Capacity Card (emerald outline)
        AppCard(
          padding: const EdgeInsets.all(14),
          color: riskBg.withValues(alpha: 0.78),
          border: Border.all(
            color: riskColor.withValues(alpha: 0.55),
            width: 1.2,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.lightbulb_rounded, color: riskColor, size: 18),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'dsr_reverse_title'.tr(namedArgs: {
                        'cap': input.maxDsrThresholdPct.toStringAsFixed(0),
                      }),
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: p.textDark,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                res.remainingCapacityMonthly > 0
                    ? 'dsr_reverse_summary'.tr(namedArgs: {
                        'monthly':
                            formatRm(res.remainingCapacityMonthly, decimals: 0),
                        'loan': formatRm(res.estimatedMaxHomeLoan, decimals: 0),
                        'rate': input.refHomeRatePct.toStringAsFixed(1),
                        'years': '${input.refHomeYears}',
                      })
                    : 'dsr_reverse_full'.tr(namedArgs: {
                        'cap': input.maxDsrThresholdPct.toStringAsFixed(0),
                      }),
                style: TextStyle(
                  fontSize: 12,
                  height: 1.38,
                  fontWeight: FontWeight.w600,
                  color: p.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 2),
                    child: Text(
                      'dsr_cap_label'.tr(),
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  for (final cap in [60.0, 65.0, 70.0])
                    ChoiceChip(
                      label: Text(
                        '${cap.toStringAsFixed(0)}%',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: input.maxDsrThresholdPct == cap
                              ? Colors.white
                              : p.textDark,
                        ),
                      ),
                      selected: input.maxDsrThresholdPct == cap,
                      selectedColor: AppColors.navy,
                      backgroundColor: p.card,
                      showCheckmark: false,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => provider.updateDsr(
                        input.copyWith(maxDsrThresholdPct: cap),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Compact 2-Column Income & Commitments Card
        () {
          final ndi = res.effectiveNetIncome - res.totalCommitments;
          final Color ndiColor;
          final String ndiMsg;
          if (ndi >= 1500) {
            ndiColor = AppColors.primary;
            ndiMsg = 'dsr_ndi_healthy'.tr();
          } else if (ndi >= 1000) {
            ndiColor = AppColors.warning;
            ndiMsg = 'dsr_ndi_tight'.tr();
          } else {
            ndiColor = AppColors.danger;
            ndiMsg = 'dsr_ndi_reject'.tr();
          }
          return AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            border: Border.all(color: ndiColor.withValues(alpha: 0.35)),
            child: Row(
              children: [
                Icon(Icons.account_balance_wallet_outlined,
                    size: 18, color: ndiColor),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${'dsr_ndi_title'.tr()}: ${'unit_per_month'.tr(namedArgs: {
                          'amt': formatRm(ndi, decimals: 0),
                        })}',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: ndiColor,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        ndiMsg,
                        style: TextStyle(
                          fontSize: 10.5,
                          color: p.textMuted,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }(),
        const SizedBox(height: 10),

        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MoneyInputField(
                label: 'dsr_income_label'.tr(),
                controller: _incomeCtrl,
                onChanged: (v) {
                  setState(() => _showSyncedBadge = false);
                  provider.updateDsr(input.copyWith(netMonthlyIncome: v));
                },
              ),
              const Divider(height: 20, color: AppColors.border),
              SectionHeader(title: 'dsr_commitments_title'.tr()),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: MoneyInputField(
                      label: 'dsr_housing'.tr(),
                      controller: _housingCtrl,
                      onChanged: (v) =>
                          provider.updateDsr(input.copyWith(housingLoan: v)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MoneyInputField(
                      label: 'dsr_car'.tr(),
                      controller: _carCtrl,
                      onChanged: (v) =>
                          provider.updateDsr(input.copyWith(carLoan: v)),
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
                      label: 'dsr_personal'.tr(),
                      controller: _personalCtrl,
                      onChanged: (v) =>
                          provider.updateDsr(input.copyWith(personalLoan: v)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MoneyInputField(
                      label: 'dsr_ptptn'.tr(),
                      controller: _ptptnCtrl,
                      onChanged: (v) =>
                          provider.updateDsr(input.copyWith(ptptn: v)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              MoneyInputField(
                label: 'dsr_cc_balance'.tr(),
                controller: _ccBalanceCtrl,
                helperText: 'dsr_cc_min_hint'.tr(namedArgs: {
                  'amt': formatRm(res.creditCardMinPayment),
                }),
                onChanged: (v) =>
                    provider.updateDsr(input.copyWith(creditCardBalance: v)),
              ),
              const SizedBox(height: 10),
              MoneyInputField(
                label: 'dsr_micro_debt'.tr(),
                controller: _microDebtCtrl,
                helperText: 'dsr_micro_debt_hint'.tr(),
                onChanged: (v) =>
                    provider.updateDsr(input.copyWith(microDebt: v)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        QuickJumpBar(
          items: [
            QuickJumpItem('qjump_card'.tr(), _kCard),
            QuickJumpItem('qjump_ptptn'.tr(), _kPtptn),
            QuickJumpItem('qjump_snowball'.tr(), _kSnow),
            QuickJumpItem('qjump_emerg'.tr(), _kEmerg),
            if (hasOprStress && worstOpr != null)
              QuickJumpItem('qjump_opr'.tr(), _kOpr),
          ],
        ),
        const SizedBox(height: 10),

        // Accordion 1: Variable Income Haircut
        AccordionCard(
          icon: Icons.percent_rounded,
          iconColor: AppColors.secondary,
          iconBg: p.secondaryLight,
          title: 'dsr_var_title'.tr(),
          subtitle: 'dsr_var_sub'.tr(),
          badgeText: res.recognizedVariableIncome > 0
              ? '+${formatRm(res.recognizedVariableIncome, decimals: 0)}'
              : null,
          badgeColor: AppColors.secondary,
          badgeBgColor: p.secondaryLight,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              MoneyInputField(
                label: 'dsr_var_income_label'.tr(),
                controller: _varIncomeCtrl,
                onChanged: (v) => provider
                    .updateDsr(input.copyWith(variableIncomeMonthly: v)),
              ),
              const SizedBox(height: 8),
              Text(
                'dsr_var_haircut_label'.tr(),
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [50.0, 60.0, 70.0, 80.0, 100.0].map((pct) {
                  final selected = input.variableHaircutPct == pct;
                  return ChoiceChip(
                    label: Text(
                      '${pct.toStringAsFixed(0)}%',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? Colors.white : p.textDark,
                      ),
                    ),
                    selected: selected,
                    selectedColor: AppColors.primary,
                    backgroundColor: p.surfaceInput,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    onSelected: (_) => provider.updateDsr(
                      input.copyWith(variableHaircutPct: pct),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Accordion 2: Joint Application (+ Spouse)
        AccordionCard(
          icon: Icons.group_outlined,
          iconColor: AppColors.teal,
          iconBg: p.primaryLight,
          title: 'dsr_joint_title'.tr(),
          subtitle: 'dsr_joint_sub'.tr(),
          badgeText: input.isJointApplication
              ? '+${formatRm(res.spouseNetIncome, decimals: 0)}'
              : 'dsr_joint_off'.tr(),
          badgeColor:
              input.isJointApplication ? AppColors.primary : p.textMuted,
          badgeBgColor:
              input.isJointApplication ? p.primaryLight : p.surfaceInput,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: Text(
                  'dsr_joint_toggle'.tr(),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                activeTrackColor: AppColors.primary,
                value: input.isJointApplication,
                onChanged: (v) => provider
                    .updateDsr(input.copyWith(isJointApplication: v)),
              ),
              if (input.isJointApplication) ...[
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'dsr_spouse_income'.tr(),
                        controller: _spouseIncomeCtrl,
                        onChanged: (v) => provider
                            .updateDsr(input.copyWith(spouseNetIncome: v)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MoneyInputField(
                        label: 'dsr_spouse_commit'.tr(),
                        controller: _spouseCommitCtrl,
                        onChanged: (v) => provider
                            .updateDsr(input.copyWith(spouseCommitments: v)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'dsr_joint_warn'.tr(),
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textMuted,
                    height: 1.3,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Accordion 3: Credit Card Minimum Payment Trap & 0% Balance Transfer
        () {
          final trap = PayCalculator.calculateCardDebtTrap(
            balance: input.creditCardBalance,
            annualInterestRatePct: _cardApr,
            btMonths: _btMonths,
            btUpfrontFeePct: _btFeePct,
            personalLoanFlatRatePct: _plFlatRatePct,
          );
          final yrs = (trap.minPayMonths / 12.0).toStringAsFixed(1);
          return KeyedSubtree(
            key: _kCard,
            child: AccordionCard(
            icon: Icons.credit_card_off_rounded,
            iconColor: AppColors.danger,
            iconBg: const Color(0xFFFEE2E2),
            title: 'dsr_card_trap_title'.tr(),
            subtitle: 'dsr_card_trap_sub'.tr(),
            badgeText: input.creditCardBalance > 0
                ? formatRm(trap.minPayTotalInterest, decimals: 0)
                : null,
            badgeColor: AppColors.danger,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (input.creditCardBalance <= 0)
                  Text(
                    'dsr_card_empty'.tr(),
                    style: TextStyle(fontSize: 11.5, color: p.textMuted),
                  )
                else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'dsr_card_apr'.tr(),
                          controller: _cardAprCtrl,
                          prefixText: null,
                          suffixText: '%',
                          onChanged: (v) =>
                              setState(() => _cardApr = v.clamp(0, 40)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'dsr_card_bt_months'.tr(),
                          controller: _btMonthsCtrl,
                          prefixText: null,
                          allowDecimal: false,
                          onChanged: (v) =>
                              setState(() => _btMonths = v.round().clamp(1, 60)),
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
                          label: 'dsr_card_bt_fee'.tr(),
                          controller: _btFeeCtrl,
                          prefixText: null,
                          suffixText: '%',
                          onChanged: (v) =>
                              setState(() => _btFeePct = v.clamp(0, 20)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'dsr_card_pl_rate'.tr(),
                          controller: _plFlatCtrl,
                          prefixText: null,
                          suffixText: '%',
                          onChanged: (v) =>
                              setState(() => _plFlatRatePct = v.clamp(0, 20)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  KeyValueRow(
                    label: 'dsr_card_min_time'.tr(),
                    value: trap.hitMaxCap
                        ? 'dsr_card_min_time_cap'.tr()
                        : 'dsr_card_min_time_val'.tr(namedArgs: {
                            'yrs': yrs,
                            'mos': '${trap.minPayMonths}',
                          }),
                    valueColor: AppColors.danger,
                    bold: true,
                  ),
                  KeyValueRow(
                    label: 'dsr_card_min_int'.tr(),
                    value: formatRm(trap.minPayTotalInterest, decimals: 0),
                    valueColor: AppColors.danger,
                    bold: true,
                  ),
                  KeyValueRow(
                    label: 'dsr_card_bt_eir'.tr(),
                    value:
                        '${formatRm(trap.btUpfrontFee, decimals: 0)} • ${trap.btEffectiveRatePct.toStringAsFixed(2)}%',
                  ),
                  KeyValueRow(
                    label: 'dsr_card_bt_save'.tr(),
                    value:
                        '${formatRm(trap.btMonthlyPayment, decimals: 0)} • +${formatRm(trap.btSavingsVsMin, decimals: 0)}',
                    valueColor: AppColors.primary,
                    bold: true,
                  ),
                  KeyValueRow(
                    label: 'dsr_card_pl_save'.tr(),
                    value:
                        '${formatRm(trap.plTotalInterest, decimals: 0)} • +${formatRm(trap.plSavingsVsMin, decimals: 0)}',
                    valueColor: AppColors.secondary,
                  ),
                  () {
                    final plMonths = _btMonths > 0 ? _btMonths : 12;
                    final plTotInt = input.creditCardBalance *
                        (_plFlatRatePct / 100.0) *
                        (plMonths / 12.0);
                    final plMo =
                        (input.creditCardBalance + plTotInt) / plMonths;
                    final plEir = PayCalculator.solveEffectiveInterestRate(
                      principal: input.creditCardBalance,
                      monthlyPayment: plMo,
                      totalMonths: plMonths,
                    );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KeyValueRow(
                          label: 'dsr_card_pl_eir'.tr(),
                          value: '${plEir.toStringAsFixed(2)}% p.a.',
                          valueColor: AppColors.warning,
                          bold: true,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'dsr_card_akpk_tip'.tr(),
                          style: TextStyle(
                            fontSize: 10,
                            color: p.textMuted,
                            height: 1.3,
                          ),
                        ),
                        Divider(height: 14, color: p.border),
                        () {
                          final cb = PayCalculator.calculateCashbackCapTrap(
                            monthlySpend: _cbSpend,
                            advertisedRatePct: _cbRate,
                            monthlyCapMyr: _cbCap,
                            activatedCardCount: _cbCards,
                          );
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'dsr_cb_hdr'.tr(),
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
                                      label: 'dsr_cb_spend'.tr(),
                                      controller: _cbSpendCtrl,
                                      onChanged: (v) =>
                                          setState(() => _cbSpend = v),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: MoneyInputField(
                                      label: 'dsr_cb_rate'.tr(),
                                      controller: _cbRateCtrl,
                                      prefixText: null,
                                      suffixText: '%',
                                      onChanged: (v) =>
                                          setState(() => _cbRate = v),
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
                                      label: 'dsr_cb_cap'.tr(),
                                      controller: _cbCapCtrl,
                                      onChanged: (v) =>
                                          setState(() => _cbCap = v),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: MoneyInputField(
                                      label: 'dsr_cb_cards'.tr(),
                                      controller: _cbCardsCtrl,
                                      prefixText: null,
                                      allowDecimal: false,
                                      onChanged: (v) => setState(() =>
                                          _cbCards = v.round().clamp(0, 20)),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              KeyValueRow(
                                label: 'dsr_cb_eff'.tr(namedArgs: {
                                  'pct': cb.effectiveRatePct.toStringAsFixed(2),
                                }),
                                value: formatRm(cb.actualCashback),
                                valueColor: AppColors.primary,
                                bold: true,
                              ),
                              if (cb.wastedByCap > 0)
                                KeyValueRow(
                                  label: 'dsr_cb_waste'.tr(),
                                  value: '-${formatRm(cb.wastedByCap)}',
                                  valueColor: AppColors.warning,
                                ),
                              KeyValueRow(
                                label: 'dsr_cb_sst'.tr(),
                                value: formatRm(cb.annualSstCost, decimals: 0),
                              ),
                              Divider(height: 14, color: p.border),
                              () {
                                final util =
                                    PayCalculator.calculateCreditUtilization(
                                  monthEndBalance: input.creditCardBalance,
                                  totalCreditLimit: _ccLimit,
                                );
                                final uColor = util.tier == 'good'
                                    ? AppColors.primary
                                    : (util.tier == 'warn'
                                        ? AppColors.warning
                                        : AppColors.danger);
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'dsr_util_hdr'.tr(),
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w800,
                                        color: p.textDark,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    MoneyInputField(
                                      label: 'dsr_util_limit'.tr(),
                                      controller: _ccLimitCtrl,
                                      onChanged: (v) =>
                                          setState(() => _ccLimit = v),
                                    ),
                                    const SizedBox(height: 6),
                                    KeyValueRow(
                                      label: 'dsr_util_pct'.tr(),
                                      value:
                                          '${util.utilizationPct.toStringAsFixed(1)}%',
                                      valueColor: uColor,
                                      bold: true,
                                    ),
                                    const SizedBox(height: 4),
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(999),
                                      child: SizedBox(
                                        height: 9,
                                        child: Row(
                                          children: [
                                            Expanded(
                                              flex: 30,
                                              child: Container(
                                                color: AppColors.primary
                                                    .withValues(
                                                  alpha: util.tier == 'good'
                                                      ? 1.0
                                                      : 0.30,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            Expanded(
                                              flex: 40,
                                              child: Container(
                                                color: AppColors.warning
                                                    .withValues(
                                                  alpha: util.tier == 'warn'
                                                      ? 1.0
                                                      : 0.30,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 2),
                                            Expanded(
                                              flex: 30,
                                              child: Container(
                                                color: AppColors.danger
                                                    .withValues(
                                                  alpha: util.tier == 'high'
                                                      ? 1.0
                                                      : 0.30,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 3),
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text('0%',
                                            style: TextStyle(
                                                fontSize: 9.5,
                                                color: p.textMuted)),
                                        Text('≤30%',
                                            style: TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.primary)),
                                        Text('31–70%',
                                            style: TextStyle(
                                                fontSize: 9.5,
                                                color: p.textMuted)),
                                        Text('>70%',
                                            style: TextStyle(
                                                fontSize: 9.5,
                                                color: p.textMuted)),
                                      ],
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      util.payDownTo30Pct > 0
                                          ? 'dsr_util_pay'.tr(namedArgs: {
                                              'amt': formatRm(
                                                  util.payDownTo30Pct,
                                                  decimals: 0),
                                            })
                                          : 'dsr_util_ok'.tr(),
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        color: uColor,
                                      ),
                                    ),
                                  ],
                                );
                              }(),
                            ],
                          );
                        }(),
                      ],
                    );
                  }(),
                ],
              ],
            ),
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 4: PTPTN 1% Early Pay vs Invest
        () {
          final dec = PayCalculator.calculatePtptnDecision(
            balance: _ptptnBal,
            remainingYears: _ptptnYrs,
            discountPct: _ptptnDiscPct,
            investReturnPct: _ptptnInvPct,
          );
          final payWins = dec.payOffAdvantage >= 0;
          return KeyedSubtree(
            key: _kPtptn,
            child: AccordionCard(
            icon: Icons.school_outlined,
            iconColor: AppColors.primary,
            iconBg: p.primaryLight,
            title: 'dsr_ptptn_title'.tr(),
            subtitle: 'dsr_ptptn_sub'.tr(),
            badgeText: formatRm(dec.payOffAdvantage.abs(), decimals: 0),
            badgeColor: payWins ? AppColors.primary : AppColors.secondary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'dsr_ptptn_bal'.tr(),
                        controller: _ptptnBalCtrl,
                        onChanged: (v) => setState(() => _ptptnBal = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'dsr_ptptn_yrs'.tr(),
                        controller: _ptptnYrsCtrl,
                        prefixText: null,
                        allowDecimal: false,
                        onChanged: (v) =>
                            setState(() => _ptptnYrs = v.round().clamp(1, 30)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('dsr_ptptn_disc'.tr(),
                        style: TextStyle(fontSize: 11, color: p.textMuted)),
                    for (final d in [0.0, 10.0, 15.0, 20.0])
                      ChoiceChip(
                        label: Text(
                          '${d.toStringAsFixed(0)}%',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: _ptptnDiscPct == d
                                ? Colors.white
                                : p.textDark,
                          ),
                        ),
                        selected: _ptptnDiscPct == d,
                        selectedColor: AppColors.primary,
                        backgroundColor: p.surfaceInput,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _ptptnDiscPct = d),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text('loan_pvi_rate_label'.tr(),
                        style: TextStyle(fontSize: 11, color: p.textMuted)),
                    for (final r in [4.0, 5.5, 6.0])
                      ChoiceChip(
                        label: Text(
                          '${r.toStringAsFixed(1)}%',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            color: _ptptnInvPct == r
                                ? Colors.white
                                : p.textDark,
                          ),
                        ),
                        selected: _ptptnInvPct == r,
                        selectedColor: AppColors.secondary,
                        backgroundColor: p.surfaceInput,
                        showCheckmark: false,
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) =>
                            setState(() => _ptptnInvPct = r),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                KeyValueRow(
                  label: 'dsr_ptptn_settle'.tr(),
                  value: formatRm(dec.settlementToday, decimals: 0),
                ),
                KeyValueRow(
                  label: 'dsr_ptptn_pay_end'.tr(),
                  value: formatRm(dec.payOffEndWealth, decimals: 0),
                ),
                KeyValueRow(
                  label: 'dsr_ptptn_inv_end'.tr(),
                  value: formatRm(dec.investEndWealth, decimals: 0),
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: payWins ? p.primaryLight : p.secondaryLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    payWins
                        ? 'dsr_ptptn_pay_wins'.tr(namedArgs: {
                            'amt': formatRm(dec.payOffAdvantage.abs(),
                                decimals: 0),
                          })
                        : 'dsr_ptptn_inv_wins'.tr(namedArgs: {
                            'amt': formatRm(dec.payOffAdvantage.abs(),
                                decimals: 0),
                          }),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: payWins ? AppColors.primary : AppColors.secondary,
                    ),
                  ),
                ),
              ],
            ),
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 5: Debt Snowball vs Avalanche
        () {
          final debts = <DebtItemInput>[
            if (input.creditCardBalance > 0)
              DebtItemInput(
                name: 'Card',
                balance: input.creditCardBalance,
                aprPct: _snowCcApr,
                minPayment: res.creditCardMinPayment < 50
                    ? 50
                    : res.creditCardMinPayment,
              ),
            if (input.personalLoan > 0)
              DebtItemInput(
                name: 'Personal',
                balance: input.personalLoan * 60,
                aprPct: _snowPlApr,
                minPayment: input.personalLoan,
              ),
            if (input.ptptn > 0)
              DebtItemInput(
                name: 'PTPTN',
                balance: _ptptnBal,
                aprPct: _snowPtApr,
                minPayment: input.ptptn,
              ),
            if (input.carLoan > 0)
              DebtItemInput(
                name: 'Car',
                balance: input.carLoan * 60,
                aprPct: 5.2,
                minPayment: input.carLoan,
              ),
          ];
          final cmp = PayCalculator.calculateDebtSnowballVsAvalanche(
            debts: debts,
            extraMonthlyBudget: _snowExtra,
          );
          return KeyedSubtree(
            key: _kSnow,
            child: AccordionCard(
              icon: Icons.format_list_numbered_rounded,
              iconColor: AppColors.secondary,
              iconBg: p.secondaryLight,
              title: 'dsr_snow_title'.tr(),
              subtitle: 'dsr_snow_sub'.tr(),
              badgeText: cmp.interestSavedByAvalanche > 0
                  ? '+${formatRm(cmp.interestSavedByAvalanche, decimals: 0)}'
                  : null,
              badgeColor: AppColors.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (debts.isEmpty)
                    Text(
                      'dsr_snow_empty'.tr(),
                      style: TextStyle(fontSize: 11.5, color: p.textMuted),
                    )
                  else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: MoneyInputField(
                            label: 'dsr_snow_extra'.tr(),
                            controller: _snowExtraCtrl,
                            onChanged: (v) => setState(() => _snowExtra = v),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: MoneyInputField(
                            label: 'dsr_snow_cc_apr'.tr(),
                            controller: _snowCcAprCtrl,
                            prefixText: null,
                            suffixText: '%',
                            onChanged: (v) =>
                                setState(() => _snowCcApr = v.clamp(0, 40)),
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
                            label: 'dsr_snow_pl_apr'.tr(),
                            controller: _snowPlAprCtrl,
                            prefixText: null,
                            suffixText: '%',
                            onChanged: (v) =>
                                setState(() => _snowPlApr = v.clamp(0, 30)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: MoneyInputField(
                            label: 'dsr_snow_ptptn_apr'.tr(),
                            controller: _snowPtAprCtrl,
                            prefixText: null,
                            suffixText: '%',
                            onChanged: (v) =>
                                setState(() => _snowPtApr = v.clamp(0, 15)),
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
                              color: p.secondaryLight,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'dsr_snow_snow'.tr(),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.secondary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${cmp.snowballMonths}m • ${formatRm(cmp.snowballTotalInterest, decimals: 0)}',
                                    style: TextStyle(
                                      fontSize: 13.5,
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
                                  'dsr_snow_aval'.tr(),
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    '${cmp.avalancheMonths}m • ${formatRm(cmp.avalancheTotalInterest, decimals: 0)}',
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w900,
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
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: p.primaryLight,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: KeyValueRow(
                        label: 'dsr_snow_save'.tr(),
                        value:
                            formatRm(cmp.interestSavedByAvalanche, decimals: 0),
                        valueColor: AppColors.primary,
                        bold: true,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 6: Emergency Fund Runway
        () {
          final eis = PayCalculator.calculateRetrenchmentAndEis(
            monthlySalary: provider.salaryResult.grossMonthly,
            yearsOfService: 1,
          ).eisTotal6Months;
          final ef = PayCalculator.calculateEmergencyFund(
            liquidCash: _emCash,
            monthlyEssentialExpenses: res.totalCommitments + _emLiving,
            eisTotal6Mo: eis,
          );
          return KeyedSubtree(
            key: _kEmerg,
            child: AccordionCard(
              icon: Icons.health_and_safety_outlined,
              iconColor: ef.runwayMonths >= 6
                  ? AppColors.primary
                  : AppColors.warning,
              iconBg: ef.runwayMonths >= 6 ? p.primaryLight : p.warningLight,
              title: 'dsr_emerg_title'.tr(),
              subtitle: 'dsr_emerg_sub'.tr(),
              badgeText: 'dsr_emerg_mos'.tr(namedArgs: {
                'm': ef.runwayMonths.toStringAsFixed(1),
              }),
              badgeColor: ef.runwayMonths >= 6
                  ? AppColors.primary
                  : AppColors.warning,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: MoneyInputField(
                          label: 'dsr_emerg_cash'.tr(),
                          controller: _emCashCtrl,
                          onChanged: (v) => setState(() => _emCash = v),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MoneyInputField(
                          label: 'dsr_emerg_living'.tr(),
                          controller: _emLivingCtrl,
                          onChanged: (v) => setState(() => _emLiving = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  KeyValueRow(
                    label: 'dsr_emerg_runway'.tr(),
                    value: 'dsr_emerg_mos'.tr(namedArgs: {
                      'm': ef.runwayMonths.toStringAsFixed(1),
                    }),
                    valueColor: ef.runwayMonths >= 6
                        ? AppColors.primary
                        : AppColors.warning,
                    bold: true,
                  ),
                  KeyValueRow(
                    label: 'dsr_emerg_eis'.tr(),
                    value: 'dsr_emerg_mos'.tr(namedArgs: {
                      'm': ef.runwayWithEisMonths.toStringAsFixed(1),
                    }),
                    valueColor: AppColors.primary,
                  ),
                  KeyValueRow(
                    label: 'dsr_emerg_gap6'.tr(),
                    value: formatRm(ef.gap6Months, decimals: 0),
                  ),
                  KeyValueRow(
                    label: 'dsr_emerg_gap12'.tr(),
                    value: formatRm(ef.gap12Months, decimals: 0),
                  ),
                ],
              ),
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 7: OPR Hike Stress Test
        () {
          final partnerInc = input.isJointApplication &&
                  input.spouseNetIncome > 0
              ? input.spouseNetIncome
              : _splitPartner;
          final sp = PayCalculator.calculateHouseholdSplit(
            yourNet: input.netMonthlyIncome,
            partnerNet: partnerInc,
            sharedBills: _splitBills,
          );
          return AccordionCard(
            icon: Icons.people_outline_rounded,
            iconColor: AppColors.secondary,
            iconBg: p.secondaryLight,
            title: 'dsr_split_title'.tr(),
            subtitle: 'dsr_split_sub'.tr(),
            badgeText: formatRm(sp.yourPropShare, decimals: 0),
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
                        label: 'dsr_split_bills'.tr(),
                        controller: _splitBillsCtrl,
                        onChanged: (v) => setState(() => _splitBills = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'dsr_split_partner'.tr(),
                        controller: _splitPartnerCtrl,
                        onChanged: (v) => setState(() => _splitPartner = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label: 'dsr_split_eq'.tr(),
                  value: formatRm(sp.equalEach, decimals: 0),
                ),
                KeyValueRow(
                  label: 'dsr_split_eq_left'.tr(),
                  value:
                      '${formatRm(sp.yourEqualLeft, decimals: 0)} / ${formatRm(sp.partnerEqualLeft, decimals: 0)}',
                ),
                Divider(height: 12, color: p.border),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: p.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      KeyValueRow(
                        label: 'dsr_split_prop'.tr(namedArgs: {
                          'pct': sp.yourPropPct.toStringAsFixed(0),
                          'p2': (100 - sp.yourPropPct).toStringAsFixed(0),
                        }),
                        value:
                            '${formatRm(sp.yourPropShare, decimals: 0)} / ${formatRm(sp.partnerPropShare, decimals: 0)}',
                        valueColor: AppColors.primary,
                        bold: true,
                      ),
                      KeyValueRow(
                        label: 'dsr_split_prop_left'.tr(),
                        value:
                            '${formatRm(sp.yourPropLeft, decimals: 0)} / ${formatRm(sp.partnerPropLeft, decimals: 0)}',
                        valueColor: AppColors.primary,
                        bold: true,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Accordion 7: OPR Hike Stress Test
        if (hasOprStress && worstOpr != null)
          KeyedSubtree(
            key: _kOpr,
            child: AccordionCard(
            icon: Icons.trending_up_rounded,
            iconColor: AppColors.warning,
            iconBg: p.warningLight,
            title: 'dsr_opr_title'.tr(),
            subtitle: 'dsr_opr_sub'.tr(namedArgs: {
              'loan': formatRm(
                res.oprStressPrincipal > 0
                    ? res.oprStressPrincipal
                    : input.housingLoan,
                decimals: 0,
              ),
              'years': '${input.refHomeYears}',
            }),
            badgeText: 'unit_per_month'.tr(namedArgs: {
              'amt': '+${formatRm(worstOpr.extraMonthlyPayment, decimals: 0)}',
            }),
            badgeColor: worstOpr.stressedDsrPct > input.maxDsrThresholdPct
                ? Colors.white
                : AppColors.warning,
            badgeBgColor: worstOpr.stressedDsrPct > input.maxDsrThresholdPct
                ? AppColors.danger
                : p.warningLight,
            child: Column(
              children: res.oprStressPoints
                  .map(
                    (pt) => KeyValueRow(
                      dotColor: pt.stressedDsrPct > input.maxDsrThresholdPct
                          ? AppColors.danger
                          : AppColors.warning,
                      label: 'dsr_opr_row'.tr(namedArgs: {
                        'delta': pt.deltaRatePct.toStringAsFixed(2),
                        'rate': pt.stressedRatePct.toStringAsFixed(2),
                      }),
                      value: 'dsr_opr_extra'.tr(namedArgs: {
                        'amt': formatRm(pt.extraMonthlyPayment, decimals: 0),
                        'dsr': pt.stressedDsrPct.toStringAsFixed(1),
                      }),
                      valueColor: pt.stressedDsrPct > input.maxDsrThresholdPct
                          ? AppColors.danger
                          : p.textDark,
                      bold: true,
                    ),
                  )
                  .toList(),
            ),
            ),
          ),
      ],
    );
  }
}

class _LegendPill extends StatelessWidget {
  final Color color;
  final String text;

  const _LegendPill({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
