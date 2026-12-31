import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:paysnap_my/core/config.dart';
import 'package:paysnap_my/core/formatters.dart';
import 'package:paysnap_my/models/calc_models.dart';

/// Compact horizontal dark navy WhatsApp-ready snapshot card matching Stitch design.
class ShareSummaryCard extends StatelessWidget {
  final SalaryResult salary;
  final DsrResult dsr;
  final LoanResult activeLoan;
  final CarAffordabilityCheck carAffordability;

  const ShareSummaryCard({
    super.key,
    required this.salary,
    required this.dsr,
    required this.activeLoan,
    required this.carAffordability,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 360),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.navy, AppColors.navySoft],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF34D399).withValues(alpha: 0.35),
        ),
        boxShadow: [
          ...AppShadows.hero,
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                margin: const EdgeInsets.only(right: 8),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.22),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.payments_rounded,
                  color: Color(0xFF6EE7B7),
                  size: 16,
                ),
              ),
              Expanded(
                child: Text(
                  'share_card_title'.tr(),
                  style: const TextStyle(
                    color: Color(0xFFCBD5E1),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: const Color(0xFF34D399),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFF34D399).withValues(alpha: 0.22),
                      blurRadius: 12,
                    ),
                  ],
                ),
                child: Text(
                  'share_card_badge'.tr(),
                  style: const TextStyle(
                    color: Color(0xFF6EE7B7),
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.only(top: 12),
            decoration: BoxDecoration(
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.10),
                ),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _MetricCol(
                    label: 'share_card_net'.tr(),
                    value: formatRm(salary.netMonthly, decimals: 0),
                  ),
                ),
                Expanded(
                  child: _MetricCol(
                    label: dsr.isJointApplication
                        ? 'share_card_joint_dsr'.tr()
                        : 'share_card_dsr'.tr(),
                    value: formatPercent(dsr.dsrPct),
                    valueColor: const Color(0xFF6EE7B7),
                  ),
                ),
                Expanded(
                  child: _MetricCol(
                    label: activeLoan.type == LoanType.homeLoan
                        ? 'share_card_home_mo'.tr()
                        : 'share_card_car_mo'.tr(),
                    value: formatRm(activeLoan.monthlyPayment, decimals: 0),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricCol extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _MetricCol({
    required this.label,
    required this.value,
    this.valueColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.62),
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 2),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: valueColor,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
