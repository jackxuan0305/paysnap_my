import 'dart:async';
import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:paysnap_my/core/config.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/ad_service.dart';
import 'package:paysnap_my/services/billing_service.dart';
import 'package:paysnap_my/views/compare/compare_tab.dart';
import 'package:paysnap_my/views/dsr/dsr_tab.dart';
import 'package:paysnap_my/views/loan/loan_tab.dart';
import 'package:paysnap_my/views/salary/salary_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  BannerAd? _bannerAd;
  bool _bannerLoaded = false;
  final Set<int> _visitedTabs = {0};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      final provider = context.read<AppProvider>();
      final billing = context.read<BillingService>();
      final adService = context.read<AdService>();
      provider.loadDraft();
      provider.loadSavedScenarios();
      await provider.loadAdFreePass();
      if (!mounted) return;
      if (!billing.isPro && !provider.isAdFreePassActive()) {
        unawaited(_loadBanner());
        unawaited(adService.preloadInterstitialAd());
      }
    });
  }

  Future<void> _loadBanner() async {
    final adService = context.read<AdService>();
    final availableWidth = MediaQuery.sizeOf(context).width - 32;
    final ad = await adService.createBannerAd(
      maxWidth: availableWidth,
      onFailed: () {
        if (mounted) setState(() => _bannerLoaded = false);
      },
    );
    if (ad == null) return;
    if (!mounted ||
        context.read<BillingService>().isPro ||
        context.read<AppProvider>().isAdFreePassActive()) {
      ad.dispose();
      return;
    }
    final previous = _bannerAd;
    setState(() {
      _bannerAd = ad;
      _bannerLoaded = true;
    });
    previous?.dispose();
  }

  void _disposeBanner() {
    _bannerAd?.dispose();
    _bannerAd = null;
    _bannerLoaded = false;
  }

  Future<void> _exportBackupJson(AppProvider provider) async {
    try {
      final jsonStr = provider.exportBackupJson();
      final dir = await getTemporaryDirectory();
      final file = File(
        p.join(
          dir.path,
          'GajiMate_Backup_${DateTime.now().millisecondsSinceEpoch}.json',
        ),
      );
      await file.writeAsString(jsonStr);
      if (!mounted) return;
      final box = context.findRenderObject() as RenderBox?;
      final origin = (box != null && box.hasSize && box.size.width > 0)
          ? box.localToGlobal(Offset.zero) & box.size
          : const Rect.fromLTWH(0, 0, 1, 1);
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'GajiMate Local Backup',
        sharePositionOrigin: origin,
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('tools_import_fail'.tr()),
          backgroundColor: AppColors.danger,
        ),
      );
    }
  }

  Future<void> _showRestoreDialog(AppProvider provider) async {
    final raw = await showDialog<String>(
      context: context,
      barrierColor: AppColors.navy.withValues(alpha: 0.65),
      builder: (_) => const _RestoreBackupDialog(),
    );
    if (raw == null || raw.trim().isEmpty || !mounted) return;
    final ok = await provider.importBackupJson(raw.trim());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok ? 'tools_import_ok'.tr() : 'tools_import_fail'.tr()),
        backgroundColor: ok ? AppColors.primary : AppColors.danger,
      ),
    );
  }

  Future<void> _confirmReset(AppProvider provider) async {
    final ok = await showDialog<bool>(
      context: context,
      barrierColor: AppColors.navy.withValues(alpha: 0.65),
      builder: (dCtx) {
        final dp = AppPalette.of(dCtx);
        return AlertDialog(
          backgroundColor: dp.card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: dp.border),
          ),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: AppColors.dangerLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.restart_alt_rounded,
                  color: AppColors.danger,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'tools_reset_title'.tr(),
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: dp.textDark,
                  ),
                ),
              ),
            ],
          ),
          content: Text(
            'tools_reset_body'.tr(),
            style: TextStyle(fontSize: 13.5, color: dp.textMuted),
          ),
          actions: [
            OutlinedButton(
              onPressed: () => Navigator.pop(dCtx, false),
              style: OutlinedButton.styleFrom(
                foregroundColor: dp.textDark,
                side: BorderSide(color: dp.border),
                shape: const StadiumBorder(),
              ),
              child: Text('compare_cancel'.tr()),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dCtx, true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.danger,
                foregroundColor: Colors.white,
                shape: const StadiumBorder(),
              ),
              child: Text('tools_reset_btn'.tr()),
            ),
          ],
        );
      },
    );
    if (ok == true && mounted) {
      provider.resetAllInputs();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('tools_reset_done'.tr()),
          backgroundColor: AppColors.navy,
        ),
      );
    }
  }

  void _showFormulasSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: AppColors.navy.withValues(alpha: 0.60),
      backgroundColor: AppPalette.of(context).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (fCtx) {
        final fp = AppPalette.of(fCtx);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 10),
                    decoration: BoxDecoration(
                      color: fp.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: fp.primaryLight,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.info_outline_rounded,
                        color: AppColors.primary,
                        size: 20,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        'tools_formulas_title'.tr(),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: fp.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(fCtx),
                      icon: Icon(Icons.close_rounded, color: fp.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...[
                  (
                    'formulas_epf_title'.tr(),
                    'formulas_epf_badge'.tr(),
                    'formulas_epf_body'.tr(),
                    fp.primaryLight,
                    AppColors.primary,
                  ),
                  (
                    'formulas_socso_title'.tr(),
                    'formulas_socso_badge'.tr(),
                    'formulas_socso_body'.tr(),
                    fp.card,
                    fp.textDark,
                  ),
                  (
                    'formulas_pcb_title'.tr(),
                    'formulas_pcb_badge'.tr(),
                    'formulas_pcb_body'.tr(),
                    fp.primaryLight,
                    AppColors.primary,
                  ),
                  (
                    'formulas_dsr_title'.tr(),
                    'formulas_dsr_badge'.tr(),
                    'formulas_dsr_body'.tr(),
                    fp.secondaryLight,
                    AppColors.secondary,
                  ),
                  (
                    'formulas_tax_title'.tr(),
                    'formulas_tax_badge'.tr(),
                    'formulas_tax_body'.tr(),
                    fp.warningLight,
                    AppColors.warning,
                  ),
                ].map(
                  (c) => Container(
                    width: double.infinity,
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: fp.surfaceInput,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: fp.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                c.$1,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: fp.textDark,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: c.$4,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: c.$4 == fp.card
                                      ? fp.border
                                      : Colors.transparent,
                                ),
                              ),
                              child: Text(
                                c.$2,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: c.$5,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        Text(
                          c.$3,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.4,
                            color: fp.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Center(
                  child: Text(
                    'formulas_footer'.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: fp.textMuted,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _disposeBanner();
    super.dispose();
  }

  void _showToolSearchSheet() {
    final provider = context.read<AppProvider>();
    final lang = context.locale.languageCode;
    String pick(String en, String ms, String zh) =>
        lang == 'zh' ? zh : (lang == 'ms' ? ms : en);
    final items = <({
      String title,
      String kw,
      int tab,
      LoanType? loanType,
      String badge,
    })>[
      (title: pick('EPF / SOCSO / EIS / PCB Salary', 'Gaji Bersih EPF / SOCSO / EIS / PCB', '薪资净额 EPF / SOCSO / EIS / PCB'), kw: 'salary epf socso eis pcb net gross kwsp perkeso 薪资 公积金', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('YA 2026/27 Relief Checklist & Stamp Duty', 'Semak Pelepasan YA 2026/27 & Duti Setem', 'YA 2026/27 税务减免清单 & 合同印花税'), kw: 'tax relief 2026 2027 lindung ai pet shoes postnatal tuition childcare vaccine sport parent 减免 报税', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('Zakat Pendapatan 2.5% (1:1 Rebate)', 'Zakat Pendapatan 2.5% (Rebat 1:1)', 'Zakat Pendapatan 2.5%（1:1 抵税）'), kw: 'zakat pzb nisab islam rebate 天课', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('Payday Bucket Planner (50/30/20)', 'Agihan Hari Gaji (50/30/20)', '发薪日顶层分配（50/30/20）'), kw: 'payday bucket budget save 50 30 20 发薪 分配', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('Bonus / 13th Month & Raise Check', 'Bonus / Bulan 13 & Semak Kenaikan', '花红 / 第 13 个月 & 加薪实得'), kw: 'bonus 13th raise inflation 奖金 加薪', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('Overtime (÷26), OT Goal & Sec. 18A', 'OT (÷26), Sasaran Jam & Sek. 18A', '加班费 (÷26)、目标工时 & 无薪假 18A'), kw: 'ot overtime 26 minimum wage 1700 2000 unpaid leave 18a 加班 无薪假 最低薪', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('Mid-Year Job Switch / Borang TP3', 'Tukar Kerja / Borang TP3', '年中跳槽 / Borang TP3 模拟器'), kw: 'tp3 job switch mid year 跳槽 补税', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('Sdn Bhd Salary vs Dividend Optimizer', 'Gaji vs Dividen Sdn Bhd', 'Sdn Bhd 薪资 vs 分红优化'), kw: 'sdn bhd dividend sme 2% 公司 分红', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('KWSP 2026/27 RIA & i-Saraan Check', 'KWSP 2026/27 RIA & i-Saraan', 'KWSP 2026/27 RIA 基准 & i-Saraan'), kw: 'kwsp ria i-saraan retirement 2026 2027 100k 300k 退休', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('Freelancer Form B, CP500 & e-Invoice', 'Form B, CP500 & e-Invois v4.8', '自由职业 Form B、CP500 & 电子发票'), kw: 'freelancer form b cp500 e-invoice 3m sst 自由职业 电子发票', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('Retrenchment, Resign Buyout & Leave', 'Pampasan, Tebus Notis & Cuti', '裁员赔偿、辞职买断 & 法定假期'), kw: 'retrenchment layoff eis jsa resign buyout 60e maternity paternity 裁员 辞职 产假 年假', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('Joint vs Separate Tax & PRS / SSPN', 'Cukai Bersama vs Asing & PRS/SSPN', '夫妻合并 vs 分开报税 & PRS/SSPN'), kw: 'joint separate tax prs sspn 夫妻 合并报税', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('SG <-> MY Commuter (IRAS + FX)', 'Ulang-alik SG <-> MY (IRAS + FX)', '新马跨境净薪资（IRAS + 手动汇率）'), kw: 'sg singapore iras fx commute sgd 新加坡 马劳', tab: 0, loanType: null, badge: 'search_badge_salary'.tr()),
      (title: pick('Bank DSR Gauge, NDI Floor & OPR', 'DSR Bank, Paras NDI & OPR', '银行 DSR、NDI 底线 & OPR 压测'), kw: 'dsr ndi opr joint variable 贷款 资格', tab: 1, loanType: null, badge: 'search_badge_dsr'.tr()),
      (title: pick('Card Trap, Cashback Cap & CTOS Util', 'Kad Kredit, Cashback & Had CTOS', '信用卡陷阱、返现封顶 & CTOS 使用率'), kw: 'credit card bt balance transfer cashback cap sst 25 ctos ccris akpk 信用卡 返现', tab: 1, loanType: null, badge: 'search_badge_dsr'.tr()),
      (title: pick('PTPTN 1% Early Pay vs Invest', 'PTPTN 1% Bayar Awal vs Labur', 'PTPTN 1% 提前还 vs 投资'), kw: 'ptptn ujrah discount 学贷', tab: 1, loanType: null, badge: 'search_badge_dsr'.tr()),
      (title: pick('Debt Snowball vs Avalanche', 'Bola Salji vs Runtuhan Hutang', '还债策略：雪球 vs 雪崩'), kw: 'debt snowball avalanche payoff 雪球 雪崩 还债', tab: 1, loanType: null, badge: 'search_badge_dsr'.tr()),
      (title: pick('Emergency Fund Runway (+ EIS)', 'Dana Kecemasan (+ EIS)', '应急金续航（含 EIS 缓冲）'), kw: 'emergency fund runway 应急金', tab: 1, loanType: null, badge: 'search_badge_dsr'.tr()),
      (title: pick('Household Bill Split (50/50 vs %)', 'Bahagi Bil Rumah (50/50 vs %)', '伴侣/室友账单分摊（50/50 vs 比例）'), kw: 'household split couple roommate bills 账单 分摊 伴侣', tab: 1, loanType: null, badge: 'search_badge_dsr'.tr()),
      (title: pick('Home Costs, 8% MOT & 70% LTV', 'Kos Rumah, MOT 8% & LTV 70%', '购房杂费、非公民 8% MOT & 70% LTV'), kw: 'mot stamp duty legal subsale non citizen 8% 70% ltv 3rd sas 房贷 印花税 首付', tab: 2, loanType: LoanType.homeLoan, badge: 'search_badge_home'.tr()),
      (title: pick('EPF Acc 2 Withdraw & Prepay Home', 'KWSP Ak 2 & Bayar Awal Rumah', 'EPF 第二户口提款 & 还房贷对比'), kw: 'epf acc 2 sejahtera withdraw prepay mortgage 公积金 提款 还房贷', tab: 2, loanType: LoanType.homeLoan, badge: 'search_badge_home'.tr()),
      (title: pick('Refinance Break-Even & MRTA/MLTA', 'Pulang Modal Refinance & MRTA', '转贷回本 & MRTA vs MLTA'), kw: 'refinance lock in cash out mrta mlta 转贷 保险', tab: 2, loanType: LoanType.homeLoan, badge: 'search_badge_home'.tr()),
      (title: pick('Rental Yield, Sec 4(d) & LPPSA/Ibra', 'Hasil Sewa, Sek 4(d) & LPPSA', '租金回报、Sec 4(d) & LPPSA/Ibra'), kw: 'yield rental 4d lppsa islamic ibra ceiling 租金 回教房贷', tab: 2, loanType: LoanType.homeLoan, badge: 'search_badge_home'.tr()),
      (title: pick('Rent vs Buy, Stamp & Move-In Cash', 'Sewa vs Beli & Deposit Masuk', '租房 vs 买房、印花税 & 入住押金'), kw: 'rent buy tenancy stamp deposit move in sas 租房 押金', tab: 2, loanType: LoanType.homeLoan, badge: 'search_badge_home'.tr()),
      (title: pick('Progressive Int., HDA LAD & RPGT', 'Faedah Progresif, LAD & RPGT', '渐进利息、迟交屋 LAD & RPGT'), kw: 'progressive lad hda late delivery rpgt 新盘 迟交屋', tab: 2, loanType: LoanType.homeLoan, badge: 'search_badge_home'.tr()),
      (title: pick('Car EIR, Rule of 78 & 5-Yr TCO', 'EIR Kereta, Rule 78 & TCO 5 Thn', '车贷 EIR、Rule of 78 & 5年 TCO'), kw: 'car eir flat reducing rule 78 trade in tco depreciation 车贷 折旧', tab: 2, loanType: LoanType.carLoan, badge: 'search_badge_car'.tr()),
      (title: pick('Road Tax (ICE cc / EV kW) & NCD', 'Cukai Jalan (ICE/EV) & NCD', '路税（燃油 cc / 电动 kW）& NCD'), kw: 'road tax ice cc ev kw ncd sabah sarawak 路税 车险', tab: 2, loanType: LoanType.carLoan, badge: 'search_badge_car'.tr()),
      (title: pick('BUDI95 vs EV & PIAM Betterment', 'BUDI95 vs EV & Betterment', 'BUDI95 vs EV & 零件折旧 Betterment'), kw: 'budi95 1.99 petrol ev charge betterment windscreen 燃油 充电 折旧', tab: 2, loanType: LoanType.carLoan, badge: 'search_badge_car'.tr()),
      (title: pick('Compare Scenarios, PDF & Image', 'Banding Senario, PDF & Imej', '方案对比、PDF 导出 & 长图分享'), kw: 'compare pdf export share copy backup 对比 导出', tab: 3, loanType: null, badge: 'search_badge_compare'.tr()),
      (title: pick('Total Compensation Offer A vs B', 'Banding Jumlah Gaji Tawaran A/B', 'Offer A vs B 总包与时薪对比'), kw: 'total comp offer commute hourly 薪水 对比', tab: 3, loanType: null, badge: 'search_badge_compare'.tr()),
      (title: pick('Unit Trust Fee Drag & Blended FD', 'Caj Unit Amanah & FD Campuran', '基金费率损耗 & 混合定存利率'), kw: 'unit trust mer fd hysa promo 基金 定存', tab: 3, loanType: null, badge: 'search_badge_compare'.tr()),
      (title: pick('ASBF vs Manual DCA', 'ASBF vs DCA Manual', 'ASBF 融资 vs 手动定投 DCA'), kw: 'asbf asb dca dividend surrender', tab: 3, loanType: null, badge: 'search_badge_compare'.tr()),
      (title: pick('Medical Card Repricing & Co-Pay', 'Kenaikan Kad Perubatan & Ko-Bayar', '医疗卡通胀涨价 & 共付额测算'), kw: 'medical card repricing inflation deductible co-payment 医疗卡 涨价', tab: 3, loanType: null, badge: 'search_badge_compare'.tr()),
      (title: pick('Bursa Trade Cost & Break-Even', 'Kos Dagangan Bursa & Pulang Modal', 'Bursa 马股交易成本 & 回本涨幅'), kw: 'bursa stock share brokerage stamp clearing 股票 手续费', tab: 3, loanType: null, badge: 'search_badge_compare'.tr()),
      (title: pick('US/Irish ETF WHT, Rule 72 & M-REIT', 'ETF AS/Ireland, P72 & M-REIT', '美/爱尔兰 ETF、72法则 & M-REIT'), kw: 'etf us irish voo vwra cspx withholding 30 15 rule 72 reit mreit 2026 美股 爱尔兰', tab: 3, loanType: null, badge: 'search_badge_compare'.tr()),
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: AppColors.navy.withValues(alpha: 0.60),
      backgroundColor: AppPalette.of(context).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _ToolSearchSheet(items: items, provider: provider),
    );
  }

  void _showLanguageSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      barrierColor: AppColors.navy.withValues(alpha: 0.60),
      backgroundColor: AppPalette.of(context).card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final p = AppPalette.of(ctx);
        final provider = ctx.read<AppProvider>();
        final locales = [
          (const Locale('en'), 'English', 'Default • Malaysian English'),
          (const Locale('ms'), 'Bahasa Melayu', 'Bahasa Kebangsaan'),
          (const Locale('zh'), '中文', '简体中文'),
        ];
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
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
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'lang_title'.tr(),
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: p.textDark,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: Icon(Icons.close_rounded, color: p.textMuted),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ...locales.map((item) {
                  final selected = context.locale == item.$1;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        context.setLocale(item.$1);
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          color: selected ? p.primaryLight : p.card,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: selected ? AppColors.primary : p.border,
                            width: selected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.$2,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800,
                                      color: p.textDark,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    item.$3,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: p.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (selected)
                              const Icon(Icons.check_circle_rounded,
                                  color: AppColors.primary, size: 22),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 6),
                Text(
                  'tools_section_title'.tr(),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: p.textMuted,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  decoration: BoxDecoration(
                    color: p.surfaceInput,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.border),
                  ),
                  child: Column(
                    children: [
                      ListTile(
                        dense: true,
                        leading: Icon(Icons.info_outline_rounded,
                            size: 19, color: p.textDark),
                        title: Text(
                          'tools_formulas_btn'.tr(),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: p.textDark,
                          ),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded,
                            size: 19, color: p.textMuted),
                        onTap: () {
                          Navigator.pop(ctx);
                          _showFormulasSheet();
                        },
                      ),
                      Divider(height: 1, color: p.border),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.upload_file_rounded,
                            size: 19, color: AppColors.primary),
                        title: Text(
                          'tools_export_backup'.tr(),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: p.textDark,
                          ),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded,
                            size: 19, color: p.textMuted),
                        onTap: () {
                          Navigator.pop(ctx);
                          _exportBackupJson(provider);
                        },
                      ),
                      Divider(height: 1, color: p.border),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.restore_rounded,
                            size: 19, color: AppColors.secondary),
                        title: Text(
                          'tools_import_backup'.tr(),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: p.textDark,
                          ),
                        ),
                        trailing: Icon(Icons.chevron_right_rounded,
                            size: 19, color: p.textMuted),
                        onTap: () {
                          Navigator.pop(ctx);
                          _showRestoreDialog(provider);
                        },
                      ),
                      Divider(height: 1, color: p.border),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.restart_alt_rounded,
                            size: 19, color: AppColors.danger),
                        title: Text(
                          'tools_reset_btn'.tr(),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.danger,
                          ),
                        ),
                        trailing: const Icon(Icons.chevron_right_rounded,
                            size: 19, color: AppColors.danger),
                        onTap: () {
                          Navigator.pop(ctx);
                          _confirmReset(provider);
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // Subscribe to EasyLocalization locale changes so all .tr() strings rebuild.
    context.locale;
    final provider = context.watch<AppProvider>();
    final billing = context.watch<BillingService>();
    final adsSuppressed = billing.isPro || provider.isAdFreePassActive();
    if (adsSuppressed && _bannerAd != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final suppressedNow = context.read<BillingService>().isPro ||
            context.read<AppProvider>().isAdFreePassActive();
        if (suppressedNow) {
          _disposeBanner();
        }
      });
    }
    final showBanner = !adsSuppressed && _bannerLoaded && _bannerAd != null;
    final p = AppPalette.of(context);
    _visitedTabs.add(provider.currentTab);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: p.bg,
        surfaceTintColor: Colors.transparent,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: AppColors.navy,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.4),
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.calculate_rounded,
                color: Color(0xFF10B981),
                size: 20,
              ),
            ),
            const SizedBox(width: 9),
            Flexible(
              flex: 3,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'app_name'.tr(),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: p.textDark,
                    letterSpacing: -0.4,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              flex: 2,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: billing.isPro
                      ? p.secondaryLight
                      : p.primaryLight,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    billing.isPro ? 'pro_badge'.tr() : 'offline_badge'.tr(),
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color:
                          billing.isPro ? AppColors.secondary : AppColors.primary,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: InkWell(
              onTap: _showToolSearchSheet,
              customBorder: const CircleBorder(),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.border),
                ),
                child: Icon(
                  Icons.search_rounded,
                  color: p.textDark,
                  size: 18,
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: InkWell(
              onTap: _showLanguageSheet,
              customBorder: const CircleBorder(),
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.card,
                  shape: BoxShape.circle,
                  border: Border.all(color: p.border),
                ),
                child: Icon(
                  Icons.translate_rounded,
                  color: p.textDark,
                  size: 18,
                ),
              ),
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: provider.currentTab,
        children: [
          _visitedTabs.contains(0) ? const SalaryTab() : const SizedBox.shrink(),
          _visitedTabs.contains(1) ? const DsrTab() : const SizedBox.shrink(),
          _visitedTabs.contains(2) ? const LoanTab() : const SizedBox.shrink(),
          _visitedTabs.contains(3) ? const CompareTab() : const SizedBox.shrink(),
        ],
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showBanner)
            Container(
              width: double.infinity,
              color: p.bg,
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: Container(
                height: _bannerAd!.size.height.toDouble(),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: AdWidget(ad: _bannerAd!),
              ),
            ),
          Container(
            decoration: BoxDecoration(
              color: p.navBg,
              border: Border(top: BorderSide(color: p.border, width: 0.6)),
            ),
            child: NavigationBar(
              selectedIndex: provider.currentTab,
              onDestinationSelected: provider.setTab,
              backgroundColor: p.navBg,
              surfaceTintColor: Colors.transparent,
              indicatorColor: p.primaryLight,
              height: 66,
              destinations: [
                NavigationDestination(
                  icon: const Icon(Icons.payments_outlined),
                  selectedIcon: const Icon(Icons.payments_rounded,
                      color: AppColors.primary),
                  label: 'tab_salary'.tr(),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.speed_outlined),
                  selectedIcon:
                      const Icon(Icons.speed_rounded, color: AppColors.primary),
                  label: 'tab_dsr'.tr(),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.calculate_outlined),
                  selectedIcon: const Icon(Icons.calculate_rounded,
                      color: AppColors.primary),
                  label: 'tab_loan'.tr(),
                ),
                NavigationDestination(
                  icon: const Icon(Icons.compare_arrows_outlined),
                  selectedIcon: const Icon(Icons.compare_arrows_rounded,
                      color: AppColors.primary),
                  label: 'tab_compare'.tr(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RestoreBackupDialog extends StatefulWidget {
  const _RestoreBackupDialog();

  @override
  State<_RestoreBackupDialog> createState() => _RestoreBackupDialogState();
}

class _RestoreBackupDialogState extends State<_RestoreBackupDialog> {
  final _ctrl = TextEditingController();

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dp = AppPalette.of(context);
    return AlertDialog(
      backgroundColor: dp.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: dp.border),
      ),
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: dp.primaryLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.upload_file_rounded,
              color: AppColors.primary,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'tools_import_backup'.tr(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: dp.textDark,
              ),
            ),
          ),
        ],
      ),
      content: TextField(
        controller: _ctrl,
        maxLines: 5,
        style: TextStyle(
          color: dp.textDark,
          fontSize: 12.5,
          fontFamily: 'monospace',
        ),
        decoration: InputDecoration(
          hintText: 'tools_import_hint'.tr(),
          hintStyle: TextStyle(color: dp.textMuted, fontSize: 12),
          filled: true,
          fillColor: dp.surfaceInput,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: dp.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: dp.border),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(
              color: AppColors.primary,
              width: 1.5,
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          style: TextButton.styleFrom(
            foregroundColor: dp.textMuted,
            shape: const StadiumBorder(),
          ),
          child: Text('compare_cancel'.tr()),
        ),
        ElevatedButton(
          onPressed: () => Navigator.pop(context, _ctrl.text),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            shape: const StadiumBorder(),
          ),
          child: Text('compare_save'.tr()),
        ),
      ],
    );
  }
}

class _ToolSearchSheet extends StatefulWidget {
  final List<({
    String title,
    String kw,
    int tab,
    LoanType? loanType,
    String badge,
  })> items;
  final AppProvider provider;

  const _ToolSearchSheet({
    required this.items,
    required this.provider,
  });

  @override
  State<_ToolSearchSheet> createState() => _ToolSearchSheetState();
}

class _ToolSearchSheetState extends State<_ToolSearchSheet> {
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mp = AppPalette.of(context);
    final q = _searchCtrl.text.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.items
        : widget.items
            .where((it) =>
                it.title.toLowerCase().contains(q) ||
                it.kw.toLowerCase().contains(q) ||
                it.badge.toLowerCase().contains(q))
            .toList();
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.74,
      maxChildSize: 0.9,
      minChildSize: 0.45,
      builder: (_, sc) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 10, 16, MediaQuery.of(context).viewInsets.bottom + 12),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: mp.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'search_title'.tr(),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: mp.textDark,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: mp.textMuted),
                ),
              ],
            ),
            TextField(
              controller: _searchCtrl,
              autofocus: true,
              onChanged: (_) => setState(() {}),
              style: TextStyle(color: mp.textDark, fontSize: 13.5),
              decoration: InputDecoration(
                hintText: 'search_hint'.tr(),
                hintStyle: TextStyle(color: mp.textMuted, fontSize: 12.5),
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: AppColors.primary,
                ),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: mp.textMuted,
                        ),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() {});
                        },
                      )
                    : null,
                filled: true,
                fillColor: mp.surfaceInput,
                isDense: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: mp.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: mp.border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(
                    color: AppColors.primary,
                    width: 2,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'search_empty'.tr(),
                        style: TextStyle(color: mp.textMuted, fontSize: 13),
                      ),
                    )
                  : ListView.separated(
                      controller: sc,
                      itemCount: filtered.length,
                      separatorBuilder: (_, _) =>
                          Divider(height: 1, color: mp.border),
                      itemBuilder: (_, idx) {
                        final it = filtered[idx];
                        return ListTile(
                          dense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 4, vertical: 2),
                          title: Text(
                            it.title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: mp.textDark,
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: mp.primaryLight,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              it.badge,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          onTap: () {
                            widget.provider.setTab(it.tab);
                            if (it.loanType != null) {
                              widget.provider.setLoanType(it.loanType!);
                            }
                            Navigator.pop(context);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
