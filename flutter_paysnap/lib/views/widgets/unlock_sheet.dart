import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:paysnap_my/core/config.dart';
import 'package:paysnap_my/services/ad_service.dart';
import 'package:paysnap_my/services/billing_service.dart';

enum UnlockReason { pdfExport, extraCompare, proUpgrade }

enum UnlockOutcome { cancelled, watchedAd, purchasedPro }

Future<UnlockOutcome> showUnlockSheet(
  BuildContext context, {
  UnlockReason reason = UnlockReason.pdfExport,
}) async {
  final result = await showModalBottomSheet<UnlockOutcome>(
    context: context,
    isScrollControlled: true,
    barrierColor: AppColors.navy.withValues(alpha: 0.60),
    backgroundColor: AppPalette.of(context).card,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => _UnlockSheetBody(reason: reason),
  );
  return result ?? UnlockOutcome.cancelled;
}

class _UnlockSheetBody extends StatefulWidget {
  final UnlockReason reason;

  const _UnlockSheetBody({required this.reason});

  @override
  State<_UnlockSheetBody> createState() => _UnlockSheetBodyState();
}

class _UnlockSheetBodyState extends State<_UnlockSheetBody> {
  bool _loadingAd = false;
  bool _buyingPro = false;
  bool _restoring = false;
  bool _dismissed = false;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final billing = context.read<BillingService>();
      if (!billing.isPro) {
        context.read<AdService>().preloadRewardedAd();
        billing.refreshStorePrices();
      }
    });
  }

  @override
  void dispose() {
    _dismissed = true;
    super.dispose();
  }

  Future<void> _watchAd() async {
    if (_loadingAd || _buyingPro || _restoring) return;
    setState(() {
      _loadingAd = true;
      _errorText = null;
    });
    final adService = context.read<AdService>();
    var earned = false;
    try {
      earned = await adService.showRewardedAd(isCancelled: () => _dismissed);
    } catch (_) {
      earned = false;
    }
    if (!mounted) return;
    if (earned) {
      Navigator.pop(context, UnlockOutcome.watchedAd);
      return;
    }
    setState(() {
      _loadingAd = false;
      _errorText = 'unlock_ad_failed'.tr();
    });
  }

  Future<void> _buyPro() async {
    if (_loadingAd || _buyingPro || _restoring) return;
    setState(() {
      _buyingPro = true;
      _errorText = null;
    });
    try {
      final ok = await context.read<BillingService>().purchaseLifetimePro();
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context, UnlockOutcome.purchasedPro);
      } else {
        setState(() => _buyingPro = false);
      }
    } on BillingException catch (e) {
      if (!mounted) return;
      setState(() {
        _buyingPro = false;
        _errorText = e.messageKey.tr();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _buyingPro = false;
        _errorText = 'billing_err_generic'.tr();
      });
    }
  }

  Future<void> _restorePro() async {
    if (_loadingAd || _buyingPro || _restoring) return;
    setState(() {
      _restoring = true;
      _errorText = null;
    });
    try {
      final ok = await context.read<BillingService>().restorePurchases();
      if (!mounted) return;
      if (ok) {
        Navigator.pop(context, UnlockOutcome.purchasedPro);
      } else {
        setState(() {
          _restoring = false;
          _errorText = 'compare_restored_none'.tr();
        });
      }
    } on BillingException catch (e) {
      if (!mounted) return;
      setState(() {
        _restoring = false;
        _errorText = e.messageKey.tr();
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _restoring = false;
        _errorText = 'billing_err_generic'.tr();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = AppPalette.of(context);
    final billing = context.watch<BillingService>();
    final showAdOption = widget.reason != UnlockReason.proUpgrade;
    final title = switch (widget.reason) {
      UnlockReason.extraCompare => 'unlock_title_compare'.tr(),
      UnlockReason.proUpgrade => 'compare_unlock_pro'.tr(),
      UnlockReason.pdfExport => 'unlock_title_pdf'.tr(),
    };
    final sub = switch (widget.reason) {
      UnlockReason.extraCompare => 'unlock_sub_compare'.tr(),
      UnlockReason.proUpgrade => 'compare_unlock_pro_sub'.tr(
          namedArgs: {'price': billing.lifetimePriceLabel},
        ),
      UnlockReason.pdfExport => 'unlock_sub_pdf'.tr(),
    };

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: p.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: p.primaryLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.workspace_premium_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: p.textDark,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        sub,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.surfaceInput,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.border),
              ),
              child: Column(
                children: [
                  _PerkRow(text: 'unlock_pro_perk_1'.tr()),
                  const SizedBox(height: 8),
                  _PerkRow(text: 'unlock_pro_perk_2'.tr()),
                  const SizedBox(height: 8),
                  _PerkRow(text: 'unlock_pro_perk_3'.tr()),
                ],
              ),
            ),
            if (_errorText != null) ...[
              const SizedBox(height: 10),
              Text(
                _errorText!,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: (_buyingPro || _loadingAd || _restoring) ? null : _buyPro,
              icon: _buyingPro
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.lock_open_rounded, size: 18),
              label: Text(
                'unlock_buy_pro'.tr(namedArgs: {'price': billing.lifetimePriceLabel}),
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: const StadiumBorder(),
              ),
            ),
            if (showAdOption) ...[
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: (_loadingAd || _buyingPro || _restoring) ? null : _watchAd,
                icon: _loadingAd
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.play_circle_rounded, size: 18),
                label: Text(
                  _loadingAd
                      ? 'unlock_watching_ad'.tr()
                      : 'unlock_watch_ad'.tr(),
                  style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: p.textDark,
                  side: BorderSide(color: p.textDark, width: 1.2),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: const StadiumBorder(),
                ),
              ),
            ],
            const SizedBox(height: 6),
            TextButton(
              onPressed: (_restoring || _buyingPro || _loadingAd) ? null : _restorePro,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(vertical: 6),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                _restoring ? '...' : 'compare_restore'.tr(),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PerkRow extends StatelessWidget {
  final String text;

  const _PerkRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.check_circle_rounded, color: AppColors.primary, size: 18),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppPalette.of(context).textDark,
            ),
          ),
        ),
      ],
    );
  }
}
