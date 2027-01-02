import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:paysnap_my/core/config.dart';
import 'package:paysnap_my/core/formatters.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/ad_service.dart';
import 'package:paysnap_my/services/billing_service.dart';
import 'package:paysnap_my/services/pay_calculator.dart';
import 'package:paysnap_my/services/pdf_export_service.dart';
import 'package:paysnap_my/views/widgets/accordion_card.dart';
import 'package:paysnap_my/views/widgets/common_widgets.dart';
import 'package:paysnap_my/views/widgets/share_summary_card.dart';
import 'package:paysnap_my/views/widgets/unlock_sheet.dart';

class CrossPromoApp {
  final String id;
  final String url;
  final String titleKey;
  final String subKey;
  final IconData icon;

  const CrossPromoApp({
    required this.id,
    required this.url,
    required this.titleKey,
    required this.subKey,
    required this.icon,
  });
}

/// Returns only ecosystem apps that have a real, non-empty store URL configured.
/// Never fabricates placeholder store links.
List<CrossPromoApp> visibleCrossPromoApps({
  String taxSnapUrl = AppConfig.taxSnapPlayStoreUrl,
  String idSnapUrl = AppConfig.idSnapStoreUrl,
  String speakSpmUrl = AppConfig.speakSpmStoreUrl,
}) {
  final candidates = [
    CrossPromoApp(
      id: 'taxsnap',
      url: taxSnapUrl.trim(),
      titleKey: 'compare_taxsnap_title',
      subKey: 'compare_taxsnap_sub',
      icon: Icons.receipt_long_rounded,
    ),
    CrossPromoApp(
      id: 'idsnap',
      url: idSnapUrl.trim(),
      titleKey: 'compare_idsnap_title',
      subKey: 'compare_idsnap_sub',
      icon: Icons.badge_outlined,
    ),
    CrossPromoApp(
      id: 'speakspm',
      url: speakSpmUrl.trim(),
      titleKey: 'compare_speakspm_title',
      subKey: 'compare_speakspm_sub',
      icon: Icons.record_voice_over_outlined,
    ),
  ];
  return candidates.where((app) => app.url.isNotEmpty).toList();
}

class CompareTab extends StatefulWidget {
  const CompareTab({super.key});

  @override
  State<CompareTab> createState() => _CompareTabState();
}

class _CompareTabState extends State<CompareTab> {
  final PdfExportService _pdfService = PdfExportService();
  final GlobalKey _summaryCardKey = GlobalKey();
  final List<String> _selectedIds = [];
  bool _exporting = false;
  bool _sharingImage = false;
  bool _restoring = false;
  bool _claimingAdFree = false;
  late final TextEditingController _utInitCtrl;
  late final TextEditingController _utMoCtrl;
  late final TextEditingController _utYrsCtrl;
  late final TextEditingController _utRetCtrl;
  late final TextEditingController _utScCtrl;
  late final TextEditingController _utMerCtrl;
  late final TextEditingController _fdTotCtrl;
  late final TextEditingController _fdCapCtrl;
  late final TextEditingController _fdPromoCtrl;
  late final TextEditingController _fdBaseCtrl;
  late final TextEditingController _tcABasicCtrl;
  late final TextEditingController _tcAFixedCtrl;
  late final TextEditingController _tcABonusCtrl;
  late final TextEditingController _tcAEpfCtrl;
  late final TextEditingController _tcACommCtrl;
  late final TextEditingController _tcAHrsCtrl;
  late final TextEditingController _tcBBasicCtrl;
  late final TextEditingController _tcBFixedCtrl;
  late final TextEditingController _tcBBonusCtrl;
  late final TextEditingController _tcBEpfCtrl;
  late final TextEditingController _tcBCommCtrl;
  late final TextEditingController _tcBHrsCtrl;
  late final TextEditingController _asbfLoanCtrl;
  late final TextEditingController _asbfRateCtrl;
  late final TextEditingController _asbfTenureCtrl;
  late final TextEditingController _asbfDivCtrl;
  late final TextEditingController _asbfHoldCtrl;
  late final TextEditingController _medCurCtrl;
  late final TextEditingController _medInfCtrl;
  late final TextEditingController _medYrsCtrl;
  late final TextEditingController _medDiscCtrl;
  late final TextEditingController _medDedCtrl;
  late final TextEditingController _brsValCtrl;
  late final TextEditingController _brsRateCtrl;
  late final TextEditingController _brsMinCtrl;
  late final TextEditingController _brsPlatCtrl;
  late final TextEditingController _etfAmtCtrl;
  late final TextEditingController _etfDivCtrl;
  late final TextEditingController _etfTotCtrl;
  late final TextEditingController _etfYrsCtrl;
  late final TextEditingController _reitYieldCtrl;
  double _reitYield = 6.0;
  double _etfAmt = 100000;
  double _etfDiv = 1.5;
  double _etfTot = 8.0;
  int _etfYrs = 20;
  double _brsVal = 2000;
  double _brsRate = 0.08;
  double _brsMin = 8;
  double _brsPlat = 3;
  double _medCur = 250;
  double _medInf = 12;
  int _medYrs = 15;
  double _medDisc = 20;
  double _medDed = 5000;
  double _asbfLoan = 100000;
  double _asbfRate = 4.70;
  int _asbfTenure = 30;
  double _asbfDiv = 5.25;
  int _asbfHold = 5;
  double _utInit = 20000;
  double _utMo = 500;
  int _utYrs = 15;
  double _utRet = 7.0;
  double _utSc = 5.0;
  double _utMer = 1.5;
  double _fdTot = 100000;
  double _fdCap = 50000;
  double _fdPromo = 4.5;
  double _fdBase = 2.0;
  double _tcABasic = 6000;
  double _tcAFixed = 13;
  double _tcABonus = 1;
  double _tcAEpf = 12;
  double _tcAComm = 0;
  double _tcAHrs = 40;
  double _tcBBasic = 7000;
  double _tcBFixed = 12;
  double _tcBBonus = 0;
  double _tcBEpf = 12;
  double _tcBComm = 600;
  double _tcBHrs = 50;

  @override
  void initState() {
    super.initState();
    _utInitCtrl = TextEditingController(text: '20000');
    _utMoCtrl = TextEditingController(text: '500');
    _utYrsCtrl = TextEditingController(text: '15');
    _utRetCtrl = TextEditingController(text: '7.0');
    _utScCtrl = TextEditingController(text: '5.0');
    _utMerCtrl = TextEditingController(text: '1.5');
    _fdTotCtrl = TextEditingController(text: '100000');
    _fdCapCtrl = TextEditingController(text: '50000');
    _fdPromoCtrl = TextEditingController(text: '4.5');
    _fdBaseCtrl = TextEditingController(text: '2.0');
    _tcABasicCtrl = TextEditingController(text: '6000');
    _tcAFixedCtrl = TextEditingController(text: '13');
    _tcABonusCtrl = TextEditingController(text: '1');
    _tcAEpfCtrl = TextEditingController(text: '12');
    _tcACommCtrl = TextEditingController(text: '0');
    _tcAHrsCtrl = TextEditingController(text: '40');
    _tcBBasicCtrl = TextEditingController(text: '7000');
    _tcBFixedCtrl = TextEditingController(text: '12');
    _tcBBonusCtrl = TextEditingController(text: '0');
    _tcBEpfCtrl = TextEditingController(text: '12');
    _tcBCommCtrl = TextEditingController(text: '600');
    _tcBHrsCtrl = TextEditingController(text: '50');
    _asbfLoanCtrl = TextEditingController(text: '100000');
    _asbfRateCtrl = TextEditingController(text: '4.70');
    _asbfTenureCtrl = TextEditingController(text: '30');
    _asbfDivCtrl = TextEditingController(text: '5.25');
    _asbfHoldCtrl = TextEditingController(text: '5');
    _medCurCtrl = TextEditingController(text: '250');
    _medInfCtrl = TextEditingController(text: '12');
    _medYrsCtrl = TextEditingController(text: '15');
    _medDiscCtrl = TextEditingController(text: '20');
    _medDedCtrl = TextEditingController(text: '5000');
    _brsValCtrl = TextEditingController(text: '2000');
    _brsRateCtrl = TextEditingController(text: '0.08');
    _brsMinCtrl = TextEditingController(text: '8');
    _brsPlatCtrl = TextEditingController(text: '3');
    _etfAmtCtrl = TextEditingController(text: '100000');
    _etfDivCtrl = TextEditingController(text: '1.5');
    _etfTotCtrl = TextEditingController(text: '8.0');
    _etfYrsCtrl = TextEditingController(text: '20');
    _reitYieldCtrl = TextEditingController(text: '6.0');
  }

  @override
  void dispose() {
    _utInitCtrl.dispose();
    _utMoCtrl.dispose();
    _utYrsCtrl.dispose();
    _utRetCtrl.dispose();
    _utScCtrl.dispose();
    _utMerCtrl.dispose();
    _fdTotCtrl.dispose();
    _fdCapCtrl.dispose();
    _fdPromoCtrl.dispose();
    _fdBaseCtrl.dispose();
    _tcABasicCtrl.dispose();
    _tcAFixedCtrl.dispose();
    _tcABonusCtrl.dispose();
    _tcAEpfCtrl.dispose();
    _tcACommCtrl.dispose();
    _tcAHrsCtrl.dispose();
    _tcBBasicCtrl.dispose();
    _tcBFixedCtrl.dispose();
    _tcBBonusCtrl.dispose();
    _tcBEpfCtrl.dispose();
    _tcBCommCtrl.dispose();
    _tcBHrsCtrl.dispose();
    _asbfLoanCtrl.dispose();
    _asbfRateCtrl.dispose();
    _asbfTenureCtrl.dispose();
    _asbfDivCtrl.dispose();
    _asbfHoldCtrl.dispose();
    _medCurCtrl.dispose();
    _medInfCtrl.dispose();
    _medYrsCtrl.dispose();
    _medDiscCtrl.dispose();
    _medDedCtrl.dispose();
    _brsValCtrl.dispose();
    _brsRateCtrl.dispose();
    _brsMinCtrl.dispose();
    _brsPlatCtrl.dispose();
    _etfAmtCtrl.dispose();
    _etfDivCtrl.dispose();
    _etfTotCtrl.dispose();
    _etfYrsCtrl.dispose();
    _reitYieldCtrl.dispose();
    super.dispose();
  }

  Future<void> _quickSave(AppProvider provider, ScenarioKind kind) async {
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

    final countOfKind =
        provider.scenarios.where((s) => s.kind == kind).length + 1;
    final defaultTitle = switch (kind) {
      ScenarioKind.salary => 'Offer $countOfKind',
      ScenarioKind.homeLoan => 'Home $countOfKind',
      ScenarioKind.carLoan => 'Car $countOfKind',
    };

    final title = await showScenarioTitleDialog(
      context,
      title: 'compare_dialog_title'.tr(),
      hint: 'compare_dialog_hint'.tr(),
      initialValue: defaultTitle,
      cancelLabel: 'compare_cancel'.tr(),
      saveLabel: 'compare_save'.tr(),
    );
    if (title == null || !mounted) return;

    final scenario = switch (kind) {
      ScenarioKind.salary => provider.buildSalaryScenario(title),
      ScenarioKind.homeLoan =>
        provider.buildLoanScenario(title, provider.homeLoanResult),
      ScenarioKind.carLoan =>
        provider.buildLoanScenario(title, provider.carLoanResult),
    };
    await provider.addScenario(scenario);
    if (!billing.isPro && needsUnlock && provider.hasOneTimeExportPass) {
      provider.consumeOneTimeExportPass();
    }
    if (mounted) {
      setState(() {
        if (_selectedIds.length < 2) _selectedIds.add(scenario.id);
      });
    }
  }

  Rect _shareOrigin() {
    final box = context.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize && box.size.width > 0 && box.size.height > 0) {
      return box.localToGlobal(Offset.zero) & box.size;
    }
    final size = MediaQuery.of(context).size;
    return Rect.fromCenter(
      center: Offset(size.width / 2, size.height / 2),
      width: 1,
      height: 1,
    );
  }

  Future<void> _exportPdf(AppProvider provider) async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final billing = context.read<BillingService>();
      if (!billing.isPro && !provider.hasOneTimeExportPass) {
        final outcome = await showUnlockSheet(
          context,
          reason: UnlockReason.pdfExport,
        );
        if (outcome == UnlockOutcome.cancelled || !mounted) return;
        if (outcome == UnlockOutcome.watchedAd) {
          provider.grantOneTimeExportPass();
        }
      }

      final file = await _pdfService.exportSummaryPdf(
        salary: provider.salaryResult,
        dsr: provider.dsrResult,
        activeLoan: provider.activeLoanResult,
        carAffordability: provider.carAffordability,
        scenarios: provider.scenarios,
      );
      if (!billing.isPro) {
        provider.consumeOneTimeExportPass();
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('compare_export_success'.tr()),
          backgroundColor: AppColors.primary,
        ),
      );
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'GajiMate Summary',
        sharePositionOrigin: _shareOrigin(),
      );
      if (mounted) {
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
          content: Text('compare_export_failed'.tr(namedArgs: {
            'err': friendlyErrorMessage(e),
          })),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _shareSummaryImage(AppProvider provider) async {
    if (_sharingImage) return;
    setState(() => _sharingImage = true);
    OverlayEntry? offscreenEntry;
    try {
      await WidgetsBinding.instance.endOfFrame;
      RenderRepaintBoundary? boundary =
          _summaryCardKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;

      // If the preview card is below the ListView fold, render it temporarily
      // offscreen so Share Image always works without requiring scrolling.
      if (boundary == null && mounted) {
        final captureKey = GlobalKey();
        final overlay = Overlay.of(context);
        final captureWidth =
            (MediaQuery.sizeOf(context).width - 32).clamp(280.0, 420.0);
        offscreenEntry = OverlayEntry(
          builder: (_) => Positioned(
            left: -10000,
            top: 0,
            width: captureWidth,
            child: IgnorePointer(
              child: Material(
                type: MaterialType.transparency,
                child: RepaintBoundary(
                  key: captureKey,
                  child: ShareSummaryCard(
                    salary: provider.salaryResult,
                    dsr: provider.dsrResult,
                    activeLoan: provider.activeLoanResult,
                    carAffordability: provider.carAffordability,
                  ),
                ),
              ),
            ),
          ),
        );
        overlay.insert(offscreenEntry);
        await WidgetsBinding.instance.endOfFrame;
        await WidgetsBinding.instance.endOfFrame;
        boundary = captureKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
      }

      if (!mounted) return;
      if (boundary == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('compare_export_failed'.tr(namedArgs: {
                'err': 'compare_render_card_err'.tr(),
              })),
              backgroundColor: AppColors.danger,
            ),
          );
        }
        return;
      }

      final image = await boundary.toImage(pixelRatio: 3.0);
      if (offscreenEntry != null && offscreenEntry.mounted) {
        offscreenEntry.remove();
        offscreenEntry = null;
      }
      final ByteData? byteData;
      try {
        byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      } finally {
        image.dispose();
      }
      if (byteData == null) return;
      final dir = await getTemporaryDirectory();
      final file = File(
        p.join(dir.path, 'GajiMate_Summary_${DateTime.now().millisecondsSinceEpoch}.png'),
      );
      await file.writeAsBytes(byteData.buffer.asUint8List());
      if (!mounted) return;
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'GajiMate — Offline Salary, DSR & Loan Summary',
        sharePositionOrigin: _shareOrigin(),
      );
      if (mounted) {
        final billing = context.read<BillingService>();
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
          content: Text(friendlyErrorMessage(e)),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (offscreenEntry != null && offscreenEntry.mounted) {
        offscreenEntry.remove();
      }
      if (mounted) setState(() => _sharingImage = false);
    }
  }

  Future<void> _restorePurchase() async {
    if (_restoring) return;
    setState(() => _restoring = true);
    try {
      final ok = await context.read<BillingService>().restorePurchases();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            ok ? 'compare_restored_ok'.tr() : 'compare_restored_none'.tr(),
          ),
          backgroundColor: ok ? AppColors.primary : AppColors.navy,
        ),
      );
    } on BillingException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.messageKey.tr()),
          backgroundColor: AppColors.danger,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('billing_err_generic'.tr()),
          backgroundColor: AppColors.danger,
        ),
      );
    } finally {
      if (mounted) setState(() => _restoring = false);
    }
  }

  Future<void> _claimAdFree24h(AppProvider provider) async {
    if (_claimingAdFree) return;
    setState(() => _claimingAdFree = true);
    try {
      final earned = await context.read<AdService>().showRewardedAd(
            isCancelled: () => !mounted,
          );
      if (!mounted) return;
      if (earned) {
        await provider.grantAdFreePass();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('unlock_ad_free_24h_done'.tr()),
            backgroundColor: AppColors.primary,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('unlock_ad_failed'.tr()),
            backgroundColor: AppColors.navy,
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('unlock_ad_failed'.tr()),
          backgroundColor: AppColors.navy,
        ),
      );
    } finally {
      if (mounted) setState(() => _claimingAdFree = false);
    }
  }

  Future<void> _openStoreUrl(String rawUrl) async {
    final trimmed = rawUrl.trim();
    if (trimmed.isEmpty) return;
    var launched = false;
    try {
      final uri = Uri.tryParse(trimmed);
      if (uri != null && (uri.scheme == 'https' || uri.scheme == 'http')) {
        launched = await canLaunchUrl(uri) &&
            await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      launched = false;
    }
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(trimmed),
          backgroundColor: AppColors.navy,
        ),
      );
    }
  }

  void _toggleSelected(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else if (_selectedIds.length < 2) {
        _selectedIds.add(id);
      } else {
        _selectedIds.removeAt(0);
        _selectedIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Subscribe to EasyLocalization locale changes so all .tr() strings rebuild.
    context.locale;
    final p = AppPalette.of(context);
    final provider = context.read<AppProvider>();
    final billing = context.read<BillingService>();
    final scenarios = context.select<
        AppProvider,
        (
          List<SavedScenario>,
          SalaryResult,
          DsrResult,
          LoanResult,
          LoanResult,
          LoanResult,
          DateTime?,
          bool,
          bool,
        )>(
      (ap) => (
        ap.scenarios,
        ap.salaryResult,
        ap.dsrResult,
        ap.homeLoanResult,
        ap.carLoanResult,
        ap.activeLoanResult,
        ap.adFreeUntil,
        ap.hasOneTimeExportPass,
        ap.salaryInput.isTaxResident,
      ),
    ).$1;
    context.select<BillingService, (bool, String)>(
      (b) => (b.isPro, b.lifetimePriceLabel),
    );

    _selectedIds.removeWhere((id) => !scenarios.any((s) => s.id == id));
    final pair = _selectedIds.length == 2
        ? (
            scenarios.firstWhere((s) => s.id == _selectedIds[0]),
            scenarios.firstWhere((s) => s.id == _selectedIds[1]),
          )
        : (scenarios.length >= 2 ? (scenarios[1], scenarios[0]) : null);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      children: [
        // Quick Save Card
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'compare_title'.tr(),
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: p.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'compare_sub'.tr(),
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textMuted,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _QuickSaveChip(
                    icon: Icons.payments_outlined,
                    label: 'compare_save_salary'.tr(),
                    onTap: () => _quickSave(provider, ScenarioKind.salary),
                  ),
                  _QuickSaveChip(
                    icon: Icons.home_outlined,
                    label: 'compare_save_home'.tr(),
                    onTap: () => _quickSave(provider, ScenarioKind.homeLoan),
                  ),
                  _QuickSaveChip(
                    icon: Icons.directions_car_outlined,
                    label: 'compare_save_car'.tr(),
                    onTap: () => _quickSave(provider, ScenarioKind.carLoan),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Dual Action Row: PDF Summary + WhatsApp Image Card
        Row(
          children: [
            Expanded(
              flex: 3,
              child: ElevatedButton.icon(
                onPressed: _exporting ? null : () => _exportPdf(provider),
                icon: _exporting
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(
                        Icons.picture_as_pdf_rounded,
                        color: Color(0xFF6EE7B7),
                        size: 19,
                      ),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'compare_export_pdf'.tr(),
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.navy,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 14),
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 2,
              child: OutlinedButton.icon(
                onPressed: _sharingImage ? null : () => _shareSummaryImage(provider),
                icon: _sharingImage
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.share_rounded, size: 18),
                label: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    'compare_share_img'.tr(),
                    maxLines: 1,
                    style: const TextStyle(
                        fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  backgroundColor: p.card,
                  side: const BorderSide(color: AppColors.primary, width: 1.2),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: () async {
            final text = provider.buildTextSummary();
            await Clipboard.setData(ClipboardData(text: text));
            if (!context.mounted) return;
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('tools_copied_toast'.tr()),
                backgroundColor: AppColors.primary,
              ),
            );
          },
          icon: const Icon(Icons.content_copy_rounded, size: 15),
          label: Text(
            'tools_copy_text'.tr(),
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: p.textDark,
            backgroundColor: p.card,
            side: BorderSide(color: p.border),
            padding: const EdgeInsets.symmetric(vertical: 10),
            shape: const StadiumBorder(),
          ),
        ),
        const SizedBox(height: 10),

        // Side-by-side Comparison Card
        if (pair != null) ...[
          _SideBySideCard(a: pair.$1, b: pair.$2),
          const SizedBox(height: 10),
        ],

        // Saved Scenarios List
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: billing.isPro
                    ? 'compare_slots_pro'.tr(namedArgs: {
                        'count': '${scenarios.length}',
                      })
                    : 'compare_slots_info'.tr(namedArgs: {
                        'count': '${scenarios.length}',
                        'limit': '${AppConfig.freeCompareSlots}',
                      }),
                trailing: scenarios.isNotEmpty
                    ? TextButton(
                        onPressed: provider.clearScenarios,
                        child: Text(
                          'compare_clear_all'.tr(),
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.danger,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : null,
              ),
              const SizedBox(height: 6),
              if (scenarios.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Column(
                    children: [
                      const _EmptyCompareIllustration(),
                      const SizedBox(height: 12),
                      Text(
                        'compare_empty_title'.tr(),
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: p.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'compare_empty_sub'.tr(),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: p.textMuted,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                if (scenarios.length >= 2)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      'compare_select_hint'.tr(),
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                ...scenarios.map((s) {
                  final selected = _selectedIds.contains(s.id);
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: p.card,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? AppColors.primary : p.border,
                        width: selected ? 1.4 : 1,
                      ),
                    ),
                    child: ListTile(
                      dense: true,
                      onTap: () => _toggleSelected(s.id),
                      leading: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? AppColors.primary
                                : AppColors.textMuted.withValues(alpha: 0.45),
                            width: selected ? 6 : 1.6,
                          ),
                        ),
                      ),
                      title: Text(
                        s.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: p.textDark,
                        ),
                      ),
                      subtitle: Text(
                        s.kind == ScenarioKind.salary
                            ? 'compare_sub_salary'.tr(namedArgs: {
                                'net': formatRm(s.primaryValue),
                              })
                            : 'compare_sub_loan'.tr(namedArgs: {
                                'mo': formatRm(s.primaryValue),
                                'int': formatRm(s.secondaryValue, decimals: 0),
                              }),
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      trailing: IconButton(
                        icon:
                            const Icon(Icons.delete_outline_rounded, size: 19),
                        color: AppColors.textMuted,
                        onPressed: () {
                          setState(() => _selectedIds.remove(s.id));
                          provider.removeScenario(s.id);
                        },
                      ),
                    ),
                  );
                }),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Shareable WhatsApp Summary Preview Card (captured via RepaintBoundary)
        Center(
          child: RepaintBoundary(
            key: _summaryCardKey,
            child: ShareSummaryCard(
              salary: provider.salaryResult,
              dsr: provider.dsrResult,
              activeLoan: provider.activeLoanResult,
              carAffordability: provider.carAffordability,
            ),
          ),
        ),
        const SizedBox(height: 10),

        // Total Compensation Offer Compare (Offer A vs Offer B)
        () {
          final a = PayCalculator.calculateTotalComp(
            monthlyBasic: _tcABasic,
            fixedMonths: _tcAFixed,
            variableBonusMonths: _tcABonus,
            employerEpfPct: _tcAEpf,
            monthlyCommuteCost: _tcAComm,
            weeklyHours: _tcAHrs,
          );
          final b = PayCalculator.calculateTotalComp(
            monthlyBasic: _tcBBasic,
            fixedMonths: _tcBFixed,
            variableBonusMonths: _tcBBonus,
            employerEpfPct: _tcBEpf,
            monthlyCommuteCost: _tcBComm,
            weeklyHours: _tcBHrs,
          );
          final diff = a.adjustedAnnualTotal - b.adjustedAnnualTotal;
          final aWins = diff >= 0;
          return AccordionCard(
            icon: Icons.work_history_outlined,
            iconColor: AppColors.primary,
            iconBg: p.primaryLight,
            title: 'cmp_tc_title'.tr(),
            subtitle: 'cmp_tc_sub'.tr(),
            badgeText: aWins ? 'A' : 'B',
            badgeColor: AppColors.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('cmp_tc_a'.tr(),
                          style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: p.textDark)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text('cmp_tc_b'.tr(),
                          style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary)),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_basic'.tr(),
                        controller: _tcABasicCtrl,
                        onChanged: (v) => setState(() => _tcABasic = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_basic'.tr(),
                        controller: _tcBBasicCtrl,
                        onChanged: (v) => setState(() => _tcBBasic = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_months'.tr(),
                        controller: _tcAFixedCtrl,
                        prefixText: null,
                        onChanged: (v) => setState(() => _tcAFixed = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_months'.tr(),
                        controller: _tcBFixedCtrl,
                        prefixText: null,
                        onChanged: (v) => setState(() => _tcBFixed = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_bonus'.tr(),
                        controller: _tcABonusCtrl,
                        prefixText: null,
                        onChanged: (v) => setState(() => _tcABonus = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_bonus'.tr(),
                        controller: _tcBBonusCtrl,
                        prefixText: null,
                        onChanged: (v) => setState(() => _tcBBonus = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_epf'.tr(),
                        controller: _tcAEpfCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) => setState(() => _tcAEpf = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_epf'.tr(),
                        controller: _tcBEpfCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) => setState(() => _tcBEpf = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_commute'.tr(),
                        controller: _tcACommCtrl,
                        onChanged: (v) => setState(() => _tcAComm = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_commute'.tr(),
                        controller: _tcBCommCtrl,
                        onChanged: (v) => setState(() => _tcBComm = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_hours'.tr(),
                        controller: _tcAHrsCtrl,
                        prefixText: null,
                        onChanged: (v) => setState(() => _tcAHrs = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_tc_hours'.tr(),
                        controller: _tcBHrsCtrl,
                        prefixText: null,
                        onChanged: (v) => setState(() => _tcBHrs = v),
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
                          color: aWins ? p.primaryLight : p.surfaceInput,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: aWins
                                ? AppColors.primary.withValues(alpha: 0.35)
                                : p.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'cmp_tc_a'.tr(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: aWins ? AppColors.primary : p.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'unit_per_year'.tr(namedArgs: {
                                  'amt': formatRm(a.adjustedAnnualTotal, decimals: 0),
                                }),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color: aWins ? AppColors.primary : p.textDark,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'unit_per_hour'.tr(namedArgs: {
                                'amt': formatRm(a.effectiveHourlyRate),
                              }),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: aWins ? AppColors.primary : p.textMuted,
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
                          color: !aWins ? p.primaryLight : p.surfaceInput,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: !aWins
                                ? AppColors.primary.withValues(alpha: 0.35)
                                : p.border,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'cmp_tc_b'.tr(),
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: !aWins ? AppColors.primary : p.textMuted,
                              ),
                            ),
                            const SizedBox(height: 2),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'unit_per_year'.tr(namedArgs: {
                                  'amt': formatRm(b.adjustedAnnualTotal, decimals: 0),
                                }),
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                  color:
                                      !aWins ? AppColors.primary : p.textDark,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'unit_per_hour'.tr(namedArgs: {
                                'amt': formatRm(b.effectiveHourlyRate),
                              }),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color:
                                    !aWins ? AppColors.primary : p.textMuted,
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
                    color: p.primaryLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'cmp_tc_winner'.tr(namedArgs: {
                      'name': aWins ? 'cmp_tc_a'.tr() : 'cmp_tc_b'.tr(),
                      'amt': formatRm(diff.abs(), decimals: 0),
                    }),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Unit Trust Fee Drag Checker
        () {
          final ut = PayCalculator.calculateUnitTrustDrag(
            initialLumpSum: _utInit,
            monthlyContribution: _utMo,
            years: _utYrs,
            grossAnnualReturnPct: _utRet,
            salesChargePct: _utSc,
            annualMerPct: _utMer,
          );
          return AccordionCard(
            icon: Icons.pie_chart_outline_rounded,
            iconColor: AppColors.warning,
            iconBg: p.warningLight,
            title: 'cmp_ut_title'.tr(),
            subtitle: 'cmp_ut_sub'.tr(),
            badgeText: formatRm(ut.feeDragTotal, decimals: 0),
            badgeColor: AppColors.danger,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_ut_init'.tr(),
                        controller: _utInitCtrl,
                        onChanged: (v) => setState(() => _utInit = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_ut_mo'.tr(),
                        controller: _utMoCtrl,
                        onChanged: (v) => setState(() => _utMo = v),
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
                        label: 'cmp_ut_yrs'.tr(),
                        controller: _utYrsCtrl,
                        prefixText: null,
                        allowDecimal: false,
                        onChanged: (v) =>
                            setState(() => _utYrs = v.round().clamp(1, 45)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_ut_ret'.tr(),
                        controller: _utRetCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _utRet = v.clamp(0, 25)),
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
                        label: 'cmp_ut_sc'.tr(),
                        controller: _utScCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _utSc = v.clamp(0, 10)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_ut_mer'.tr(),
                        controller: _utMerCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _utMer = v.clamp(0, 5)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label: 'cmp_ut_high'.tr(),
                  value: formatRm(ut.highFeeEndValue, decimals: 0),
                ),
                KeyValueRow(
                  label: 'cmp_ut_low'.tr(),
                  value: formatRm(ut.lowFeeEndValue, decimals: 0),
                  valueColor: AppColors.primary,
                ),
                Divider(height: 12, color: p.border),
                KeyValueRow(
                  label: 'cmp_ut_drag'.tr(),
                  value: '-${formatRm(ut.feeDragTotal, decimals: 0)}',
                  valueColor: AppColors.danger,
                  bold: true,
                ),
                const SizedBox(height: 4),
                Text(
                  'cmp_ut_tip'.tr(),
                  style: TextStyle(fontSize: 10.5, color: p.textMuted),
                ),
              ],
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Blended Promo FD / HYSA Effective Rate
        () {
          final fd = PayCalculator.calculateBlendedFd(
            totalDeposit: _fdTot,
            promoCap: _fdCap,
            promoRatePct: _fdPromo,
            baseRatePct: _fdBase,
          );
          return AccordionCard(
            icon: Icons.account_balance_wallet_outlined,
            iconColor: AppColors.secondary,
            iconBg: p.secondaryLight,
            title: 'cmp_fd_title'.tr(),
            subtitle: 'cmp_fd_sub'.tr(),
            badgeText: '${fd.blendedRatePct.toStringAsFixed(2)}%',
            badgeColor: AppColors.secondary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_fd_total'.tr(),
                        controller: _fdTotCtrl,
                        onChanged: (v) => setState(() => _fdTot = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_fd_cap'.tr(),
                        controller: _fdCapCtrl,
                        onChanged: (v) => setState(() => _fdCap = v),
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
                        label: 'cmp_fd_promo'.tr(),
                        controller: _fdPromoCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _fdPromo = v.clamp(0, 20)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_fd_base'.tr(),
                        controller: _fdBaseCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _fdBase = v.clamp(0, 20)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Divider(height: 12, color: p.border),
                KeyValueRow(
                  label: 'cmp_fd_eff'.tr(),
                  value: '${fd.blendedRatePct.toStringAsFixed(2)}% p.a.',
                  valueColor: AppColors.secondary,
                  bold: true,
                ),
                KeyValueRow(
                  label: 'cmp_fd_mo'.tr(),
                  value: formatRm(fd.monthlyInterest),
                  valueColor: AppColors.primary,
                  bold: true,
                ),
              ],
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Lifetime PRO Card / Restore Purchase
        () {
          final asbf = PayCalculator.calculateAsbfVsDca(
            loanAmount: _asbfLoan,
            financingRatePct: _asbfRate,
            tenureYears: _asbfTenure,
            dividendRatePct: _asbfDiv,
            holdYears: _asbfHold,
          );
          final asbfWins = asbf.asbfAdvantage >= 0;
          return AccordionCard(
            icon: Icons.trending_up_rounded,
            iconColor: AppColors.primary,
            iconBg: p.primaryLight,
            title: 'cmp_asbf_title'.tr(),
            subtitle: 'cmp_asbf_sub'.tr(),
            badgeText: formatRm(asbf.asbfNetProfit, decimals: 0),
            badgeColor: asbf.asbfNetProfit >= 0
                ? AppColors.primary
                : AppColors.danger,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_asbf_loan'.tr(),
                        controller: _asbfLoanCtrl,
                        onChanged: (v) => setState(() => _asbfLoan = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_asbf_rate'.tr(),
                        controller: _asbfRateCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _asbfRate = v.clamp(0, 20)),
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
                        label: 'cmp_asbf_tenure'.tr(),
                        controller: _asbfTenureCtrl,
                        prefixText: null,
                        allowDecimal: false,
                        onChanged: (v) => setState(
                            () => _asbfTenure = v.round().clamp(1, 40)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_asbf_div'.tr(),
                        controller: _asbfDivCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _asbfDiv = v.clamp(0, 20)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                MoneyInputField(
                  label: 'cmp_asbf_hold'.tr(),
                  controller: _asbfHoldCtrl,
                  prefixText: null,
                  allowDecimal: false,
                  onChanged: (v) =>
                      setState(() => _asbfHold = v.round().clamp(1, 40)),
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label: 'cmp_asbf_mo'.tr(),
                  value: formatRm(asbf.monthlyInstalment),
                ),
                KeyValueRow(
                  label: 'cmp_asbf_divs'.tr(),
                  value: formatRm(asbf.totalDividends, decimals: 0),
                ),
                KeyValueRow(
                  label: 'cmp_asbf_surr'.tr(),
                  value: formatRm(asbf.surrenderValue, decimals: 0),
                ),
                Divider(height: 12, color: p.border),
                KeyValueRow(
                  label: 'cmp_asbf_net'.tr(),
                  value: formatRm(asbf.asbfNetProfit, decimals: 0),
                  valueColor: asbfWins ? AppColors.primary : p.textDark,
                  bold: true,
                ),
                KeyValueRow(
                  label: 'cmp_asbf_dca'.tr(),
                  value: formatRm(asbf.dcaNetProfit, decimals: 0),
                  valueColor: !asbfWins ? AppColors.primary : p.textDark,
                  bold: true,
                ),
                const SizedBox(height: 4),
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  decoration: BoxDecoration(
                    color: asbfWins ? p.primaryLight : p.warningLight,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    asbfWins
                        ? 'cmp_asbf_win'.tr(namedArgs: {
                            'amt': formatRm(asbf.asbfAdvantage.abs(),
                                decimals: 0),
                          })
                        : 'cmp_asbf_lose'.tr(namedArgs: {
                            'amt': formatRm(asbf.asbfAdvantage.abs(),
                                decimals: 0),
                          }),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: asbfWins ? AppColors.primary : AppColors.warning,
                    ),
                  ),
                ),
              ],
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Lifetime PRO Card / Restore Purchase
        () {
          final med = PayCalculator.calculateMedicalRepricing(
            currentMonthlyPremium: _medCur,
            annualInflationPct: _medInf,
            years: _medYrs,
            coPayDiscountPct: _medDisc,
            deductibleAmount: _medDed,
          );
          return AccordionCard(
            icon: Icons.medical_services_outlined,
            iconColor: AppColors.danger,
            iconBg: p.warningLight,
            title: 'cmp_med_title'.tr(),
            subtitle: 'cmp_med_sub'.tr(),
            badgeText: 'unit_per_month'.tr(namedArgs: {
              'amt': formatRm(med.endMonthly, decimals: 0),
            }),
            badgeColor: AppColors.danger,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_med_cur'.tr(),
                        controller: _medCurCtrl,
                        onChanged: (v) => setState(() => _medCur = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_med_inf'.tr(),
                        controller: _medInfCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _medInf = v.clamp(0, 40)),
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
                        label: 'cmp_med_yrs'.tr(),
                        controller: _medYrsCtrl,
                        prefixText: null,
                        allowDecimal: false,
                        onChanged: (v) =>
                            setState(() => _medYrs = v.round().clamp(1, 35)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_med_disc'.tr(),
                        controller: _medDiscCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _medDisc = v.clamp(0, 70)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                MoneyInputField(
                  label: 'cmp_med_ded'.tr(),
                  controller: _medDedCtrl,
                  onChanged: (v) => setState(() => _medDed = v),
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label: 'cmp_med_y5'.tr(),
                  value: formatRm(med.year5Monthly, decimals: 0),
                ),
                KeyValueRow(
                  label: 'cmp_med_y10'.tr(),
                  value: formatRm(med.year10Monthly, decimals: 0),
                  valueColor: AppColors.warning,
                ),
                KeyValueRow(
                  label: 'cmp_med_yend'.tr(namedArgs: {'y': '$_medYrs'}),
                  value: formatRm(med.endMonthly, decimals: 0),
                  valueColor: AppColors.danger,
                  bold: true,
                ),
                Divider(height: 12, color: p.border),
                KeyValueRow(
                  label: 'cmp_med_save'.tr(),
                  value: formatRm(med.premiumSavedTotal, decimals: 0),
                  valueColor: AppColors.primary,
                  bold: true,
                ),
                KeyValueRow(
                  label: 'cmp_med_buf'.tr(),
                  value: formatRm(med.recommendedDeductibleFund, decimals: 0),
                ),
                const SizedBox(height: 6),
                Text(
                  'cmp_med_2027_note'.tr(),
                  style: TextStyle(
                    fontSize: 9.8,
                    color: p.textMuted,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Lifetime PRO Card / Restore Purchase
        () {
          final brs = PayCalculator.calculateBursaTradeCost(
            tradeValue: _brsVal,
            brokerageRatePct: _brsRate,
            minBrokerageMyr: _brsMin,
            platformFeeMyr: _brsPlat,
          );
          return AccordionCard(
            icon: Icons.candlestick_chart_rounded,
            iconColor: AppColors.teal,
            iconBg: p.primaryLight,
            title: 'cmp_brs_title'.tr(),
            subtitle: 'cmp_brs_sub'.tr(),
            badgeText: '${brs.breakEvenMovePct.toStringAsFixed(2)}%',
            badgeColor: AppColors.warning,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_brs_val'.tr(),
                        controller: _brsValCtrl,
                        onChanged: (v) => setState(() => _brsVal = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_brs_rate'.tr(),
                        controller: _brsRateCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _brsRate = v.clamp(0, 5)),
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
                        label: 'cmp_brs_min'.tr(),
                        controller: _brsMinCtrl,
                        onChanged: (v) => setState(() => _brsMin = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_brs_plat'.tr(),
                        controller: _brsPlatCtrl,
                        onChanged: (v) => setState(() => _brsPlat = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label: 'cmp_brs_clear'.tr(),
                  value: formatRm(brs.clearingFee),
                ),
                KeyValueRow(
                  label: 'cmp_brs_stamp'.tr(),
                  value: formatRm(brs.stampDuty, decimals: 0),
                ),
                KeyValueRow(
                  label: 'cmp_brs_one'.tr(namedArgs: {
                    'pct': brs.feeDragPctOneWay.toStringAsFixed(2),
                  }),
                  value: formatRm(brs.totalOneWayFee),
                  bold: true,
                ),
                const SizedBox(height: 4),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.warningLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: KeyValueRow(
                    label: 'cmp_brs_be'.tr(),
                    value:
                        '+${brs.breakEvenMovePct.toStringAsFixed(2)}% (${formatRm(brs.roundTripFee)})',
                    valueColor: AppColors.warning,
                    bold: true,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'cmp_brs_note'.tr(),
                  style: TextStyle(fontSize: 10, color: p.textMuted),
                ),
              ],
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Lifetime PRO Card / Restore Purchase
        () {
          final etf = PayCalculator.calculateEtfWhtComparison(
            portfolioMyr: _etfAmt,
            dividendYieldPct: _etfDiv,
            totalAnnualReturnPct: _etfTot,
            years: _etfYrs,
          );
          return AccordionCard(
            icon: Icons.public_rounded,
            iconColor: AppColors.secondary,
            iconBg: p.secondaryLight,
            title: 'cmp_etf_title'.tr(),
            subtitle: 'cmp_etf_sub'.tr(),
            badgeText: '+${formatRm(etf.taxDragSavedByIrish, decimals: 0)}',
            badgeColor: AppColors.primary,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_etf_amt'.tr(),
                        controller: _etfAmtCtrl,
                        onChanged: (v) => setState(() => _etfAmt = v),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_etf_div'.tr(),
                        controller: _etfDivCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _etfDiv = v.clamp(0, 20)),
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
                        label: 'cmp_etf_tot'.tr(),
                        controller: _etfTotCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _etfTot = v.clamp(0, 30)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: MoneyInputField(
                        label: 'cmp_etf_yrs'.tr(),
                        controller: _etfYrsCtrl,
                        prefixText: null,
                        allowDecimal: false,
                        onChanged: (v) =>
                            setState(() => _etfYrs = v.round().clamp(1, 50)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                KeyValueRow(
                  label: 'cmp_etf_us'.tr(),
                  value: formatRm(etf.endValueUs30, decimals: 0),
                ),
                KeyValueRow(
                  label: 'cmp_etf_ir'.tr(),
                  value: formatRm(etf.endValueIrish15, decimals: 0),
                  valueColor: AppColors.primary,
                ),
                KeyValueRow(
                  label: 'cmp_etf_save'.tr(),
                  value: '+${formatRm(etf.taxDragSavedByIrish, decimals: 0)}',
                  valueColor: AppColors.primary,
                  bold: true,
                ),
                KeyValueRow(
                  label: 'cmp_etf_r72'.tr(),
                  value: 'unit_years_short'.tr(namedArgs: {
                    'val': etf.ruleOf72DoublingYears.toStringAsFixed(1),
                  }),
                  bold: true,
                ),
                if (etf.exceedsUsEstateTax60k)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(
                      'cmp_etf_estate'.tr(),
                      style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: AppColors.warning,
                      ),
                    ),
                  ),
                Divider(height: 16, color: p.border),
                () {
                  final effRate = provider.salaryInput.isTaxResident
                      ? provider.salaryResult.marginalTaxRatePct
                      : 30.0;
                  final reit = PayCalculator.calculateMreitTax2026(
                    portfolioMyr: _etfAmt,
                    grossYieldPct: _reitYield,
                    effectiveTaxRatePct: effRate,
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'cmp_reit_hdr'.tr(),
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: p.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      MoneyInputField(
                        label: 'cmp_reit_yield'.tr(),
                        controller: _reitYieldCtrl,
                        prefixText: null,
                        suffixText: '%',
                        onChanged: (v) =>
                            setState(() => _reitYield = v.clamp(0, 25)),
                      ),
                      const SizedBox(height: 6),
                      KeyValueRow(
                        label: 'cmp_reit_old'.tr(),
                        value:
                            '${'unit_per_year'.tr(namedArgs: {'amt': formatRm(reit.oldNet10Pct, decimals: 0)})} (${reit.oldYieldPct.toStringAsFixed(2)}%)',
                      ),
                      KeyValueRow(
                        label: 'cmp_reit_new'.tr(namedArgs: {
                          'y': reit.newYieldPct.toStringAsFixed(2),
                        }),
                        value: 'unit_per_year'.tr(namedArgs: {
                          'amt': formatRm(reit.newNetMarginal, decimals: 0),
                        }),
                        valueColor: reit.annualDiff >= 0
                            ? AppColors.primary
                            : AppColors.warning,
                        bold: true,
                      ),
                      Text(
                        'cmp_reit_note'.tr(),
                        style: TextStyle(fontSize: 10, color: p.textMuted),
                      ),
                    ],
                  );
                }(),
              ],
            ),
          );
        }(),
        const SizedBox(height: 10),

        // Lifetime PRO Card / Restore Purchase
        if (billing.isPro)
          AppCard(
            padding: const EdgeInsets.all(14),
            color: p.primaryLight,
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
            child: Row(
              children: [
                const Icon(Icons.verified_rounded, color: AppColors.primary),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'compare_pro_active'.tr(),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          AppCard(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => showUnlockSheet(
                    context,
                    reason: UnlockReason.proUpgrade,
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: p.secondaryLight,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.workspace_premium_rounded,
                          color: AppColors.secondary,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'compare_unlock_pro'.tr(),
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: p.textDark,
                              ),
                            ),
                            Text(
                              'compare_unlock_pro_sub'.tr(namedArgs: {
                                'price': billing.lifetimePriceLabel,
                              }),
                              style: const TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right_rounded,
                          color: AppColors.textMuted),
                    ],
                  ),
                ),
                const Divider(height: 14, color: AppColors.border),
                Builder(
                  builder: (_) {
                    final adFreeActive = provider.isAdFreePassActive();
                    final rem = provider.adFreeRemaining();
                    if (adFreeActive) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(
                              Icons.timer_outlined,
                              size: 14,
                              color: AppColors.primary,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'unlock_ad_free_24h_active'.tr(namedArgs: {
                                  'hours': '${rem.inHours}',
                                  'mins': '${rem.inMinutes.remainder(60)}',
                                }),
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return OutlinedButton.icon(
                      key: const Key('claim_ad_free_24h_btn'),
                      onPressed: _claimingAdFree
                          ? null
                          : () => _claimAdFree24h(provider),
                      icon: _claimingAdFree
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.play_circle_outline_rounded,
                              size: 16),
                      label: Text(
                        _claimingAdFree
                            ? 'unlock_watching_ad'.tr()
                            : 'unlock_ad_free_24h'.tr(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.primary,
                        side: BorderSide(
                          color: AppColors.primary.withValues(alpha: 0.45),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        shape: const StadiumBorder(),
                      ),
                    );
                  },
                ),
                const Divider(height: 14, color: AppColors.border),
                TextButton(
                  onPressed: _restoring ? null : _restorePurchase,
                  style: TextButton.styleFrom(
                    minimumSize: Size.zero,
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(
                    _restoring ? '...' : 'compare_restore'.tr(),
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),

        // Ecosystem cross-promotion (only renders apps with a non-empty URL)
        ...visibleCrossPromoApps().map(
          (app) => Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              key: Key('cross_promo_${app.id}'),
              onTap: () => _openStoreUrl(app.url),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: p.primaryLight,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        app.icon,
                        color: AppColors.primary,
                        size: 17,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            app.titleKey.tr(),
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: p.textDark,
                            ),
                          ),
                          Text(
                            app.subKey.tr(),
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      'compare_taxsnap_cta'.tr(),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded,
                        size: 11, color: AppColors.primary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickSaveChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickSaveChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // Subscribe to EasyLocalization locale changes so all .tr() strings rebuild.
    context.locale;
    final p = AppPalette.of(context);
    return ActionChip(
      avatar: Icon(icon, size: 15, color: AppColors.primary),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: p.textDark,
        ),
      ),
      visualDensity: VisualDensity.compact,
      backgroundColor: p.primaryLight,
      side: BorderSide(color: AppColors.primary.withValues(alpha: 0.25)),
      onPressed: onTap,
    );
  }
}

class _SideBySideCard extends StatelessWidget {
  final SavedScenario a;
  final SavedScenario b;

  const _SideBySideCard({required this.a, required this.b});

  @override
  Widget build(BuildContext context) {
    final isSalaryPair =
        a.kind == ScenarioKind.salary && b.kind == ScenarioKind.salary;
    final isLoanPair =
        a.kind != ScenarioKind.salary && b.kind != ScenarioKind.salary;
    final p = AppPalette.of(context);
    if (!isSalaryPair && !isLoanPair) {
      return AppCard(
        padding: const EdgeInsets.all(14),
        color: p.warningLight,
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
        child: Row(
          children: [
            const Icon(Icons.info_outline_rounded, color: AppColors.warning),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'compare_mixed_title'.tr(),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: p.textDark,
                    ),
                  ),
                  Text(
                    'compare_mixed_sub'.tr(),
                    style: TextStyle(
                      fontSize: 11,
                      color: p.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }
    final rows = <(String, String, String)>[
      if (isSalaryPair) ...[
        (
          'compare_net_monthly'.tr(),
          formatRm(a.primaryValue),
          formatRm(b.primaryValue)
        ),
        (
          'compare_gross_monthly'.tr(),
          formatRm(a.secondaryValue, decimals: 0),
          formatRm(b.secondaryValue, decimals: 0)
        ),
        (
          'compare_deductions'.tr(),
          formatRm(a.tertiaryValue),
          formatRm(b.tertiaryValue)
        ),
        (
          'compare_employer_bonus'.tr(),
          formatRm(a.quaternaryValue),
          formatRm(b.quaternaryValue)
        ),
      ] else ...[
        (
          'compare_monthly_inst'.tr(),
          formatRm(a.primaryValue),
          formatRm(b.primaryValue)
        ),
        (
          'compare_total_int'.tr(),
          formatRm(a.secondaryValue, decimals: 0),
          formatRm(b.secondaryValue, decimals: 0)
        ),
        (
          'compare_principal'.tr(),
          formatRm(a.tertiaryValue, decimals: 0),
          formatRm(b.tertiaryValue, decimals: 0)
        ),
        (
          'compare_down_pay'.tr(),
          formatRm(a.quaternaryValue, decimals: 0),
          formatRm(b.quaternaryValue, decimals: 0)
        ),
      ],
    ];
    final diff = b.primaryValue - a.primaryValue;
    final grossPct = (isSalaryPair && a.secondaryValue > 0)
        ? ((b.secondaryValue - a.secondaryValue) / a.secondaryValue) * 100.0
        : null;

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'compare_side_by_side'.tr(),
            trailing: grossPct != null
                ? Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                    decoration: BoxDecoration(
                      color: grossPct >= 3.0
                          ? AppPalette.of(context).primaryLight
                          : AppPalette.of(context).warningLight,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      grossPct >= 3.0
                          ? 'compare_inflation_beats'.tr()
                          : 'compare_inflation_below'.tr(),
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: grossPct >= 3.0
                            ? AppColors.primary
                            : AppColors.warning,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Expanded(flex: 2, child: SizedBox()),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: Text(
                  a.title,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Text(
                  b.title,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 12, color: AppColors.border),
          ...rows.map(
            (r) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3.5),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      r.$1,
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: Text(
                      r.$2,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: Text(
                      r.$3,
                      textAlign: TextAlign.right,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 12, color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'compare_diff_label'.tr(),
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              Text(
                'unit_per_month'.tr(namedArgs: {
                  'amt': '${diff >= 0 ? '+' : ''}${formatRm(diff)}',
                }),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                  color: diff == 0
                      ? AppColors.textMuted
                      : (isSalaryPair
                          ? (diff > 0 ? AppColors.primary : AppColors.danger)
                          : (diff < 0 ? AppColors.primary : AppColors.warning)),
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _EmptyCompareIllustration extends StatelessWidget {
  const _EmptyCompareIllustration();

  @override
  Widget build(BuildContext context) {
    // Subscribe to EasyLocalization locale changes so all .tr() strings rebuild.
    context.locale;
    final p = AppPalette.of(context);
    Widget miniCard({required Color topBar, required Color border}) {
      return Container(
        width: 34,
        height: 44,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: p.card,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 4,
              width: 18,
              decoration: BoxDecoration(
                color: topBar,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Spacer(),
            Container(
              height: 3,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 4),
            Container(
              height: 3,
              width: 14,
              decoration: BoxDecoration(
                color: p.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: p.primaryLight,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          miniCard(topBar: p.textDark, border: p.border),
          const SizedBox(width: 8),
          miniCard(topBar: AppColors.primary, border: AppColors.primary),
        ],
      ),
    );
  }
}
