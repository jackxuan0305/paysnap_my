import 'dart:io';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:paysnap_my/core/formatters.dart';
import 'package:paysnap_my/models/calc_models.dart';

/// Offline PDF Summary exporter styled after the Stitch single-page A4 report.
/// Reuses bundled Roboto & NotoSC fonts from TaxSnap MY for EN/BM/ZH rendering.
class PdfExportService {
  static ({Uint8List regular, Uint8List bold, Uint8List cjk})? _cachedFontBytes;

  static Future<Uint8List> _loadAssetOrDiskFont(String filename) async {
    final assetKey = 'assets/fonts/$filename';
    try {
      final bd = await rootBundle.load(assetKey);
      return bd.buffer.asUint8List(bd.offsetInBytes, bd.lengthInBytes);
    } catch (_) {
      final diskFile = File(p.join('assets', 'fonts', filename));
      return diskFile.readAsBytes();
    }
  }

  static Future<({Uint8List regular, Uint8List bold, Uint8List cjk})>
      _getFontBytes() async {
    if (_cachedFontBytes != null) return _cachedFontBytes!;
    final loaded = await Future.wait([
      _loadAssetOrDiskFont('Roboto-Regular.ttf'),
      _loadAssetOrDiskFont('Roboto-Bold.ttf'),
      _loadAssetOrDiskFont('TaxSnap-NotoSC-Regular.ttf'),
    ]);
    _cachedFontBytes = (regular: loaded[0], bold: loaded[1], cjk: loaded[2]);
    return _cachedFontBytes!;
  }

  Future<File> exportSummaryPdf({
    required SalaryResult salary,
    required DsrResult dsr,
    required LoanResult activeLoan,
    CarAffordabilityCheck? carAffordability,
    required List<SavedScenario> scenarios,
  }) async {
    final fonts = await _getFontBytes();
    final baseFont = pw.Font.ttf(ByteData.sublistView(fonts.regular));
    final boldFont = pw.Font.ttf(ByteData.sublistView(fonts.bold));
    final cjkFont = pw.Font.ttf(ByteData.sublistView(fonts.cjk));

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: baseFont,
        bold: boldFont,
        fontFallback: [cjkFont],
      ),
    );

    final navy = PdfColor.fromHex('#0B1220');
    final emerald = PdfColor.fromHex('#059669');
    final emeraldLight = PdfColor.fromHex('#ECFDF5');
    final emeraldBorder = PdfColor.fromHex('#A7F3D0');
    final muted = PdfColor.fromHex('#64748B');
    final border = PdfColor.fromHex('#E5E7EB');
    final surface = PdfColor.fromHex('#F8FAFC');
    final warning = PdfColor.fromHex('#D97706');
    final warningLight = PdfColor.fromHex('#FEF3C7');
    final danger = PdfColor.fromHex('#DC2626');
    final dangerLight = PdfColor.fromHex('#FEE2E2');
    final nowStr = DateTime.now().toIso8601String().substring(0, 10);

    final (PdfColor riskColor, PdfColor riskBg, String riskShort) =
        switch (dsr.riskLevel) {
      DsrRiskLevel.low => (emerald, emeraldLight, 'Healthy'),
      DsrRiskLevel.moderate => (warning, warningLight, 'Moderate'),
      DsrRiskLevel.high => (danger, dangerLight, 'High Risk'),
    };

    pw.Widget kvLine(
      String label,
      String value, {
      bool bold = false,
      PdfColor? valueColor,
      bool dividerAfter = true,
    }) {
      return pw.Column(
        children: [
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(vertical: 4),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Expanded(
                  flex: 5,
                  child: pw.Text(
                    label,
                    style: pw.TextStyle(fontSize: 8.5, color: muted),
                  ),
                ),
                pw.SizedBox(width: 6),
                pw.Expanded(
                  flex: 6,
                  child: pw.Text(
                    value,
                    textAlign: pw.TextAlign.right,
                    style: pw.TextStyle(
                      fontSize: 8.5,
                      fontWeight:
                          bold ? pw.FontWeight.bold : pw.FontWeight.normal,
                      color: valueColor ?? navy,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (dividerAfter) pw.Divider(height: 1, color: border, thickness: 0.5),
        ],
      );
    }

    pw.Widget pill(String text, {required PdfColor bg, required PdfColor fg}) {
      return pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: pw.BoxDecoration(
          color: bg,
          borderRadius: pw.BorderRadius.circular(999),
        ),
        child: pw.Text(
          text,
          style: pw.TextStyle(
            fontSize: 8,
            fontWeight: pw.FontWeight.bold,
            color: fg,
          ),
        ),
      );
    }

    pw.Widget card({required pw.Widget child}) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(14),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.circular(12),
          border: pw.Border.all(color: border, width: 0.7),
        ),
        child: child,
      );
    }

    pw.Widget miniInfoBox(String title, String body) {
      return pw.Container(
        padding: const pw.EdgeInsets.all(9),
        decoration: pw.BoxDecoration(
          color: surface,
          borderRadius: pw.BorderRadius.circular(8),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              title,
              style: pw.TextStyle(
                fontSize: 7.8,
                color: muted,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 3),
            pw.Text(
              body,
              style: pw.TextStyle(
                fontSize: 8.2,
                color: navy,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      );
    }

    final splitTitle = salary.epfAccountSplit.isAkaunEmas
        ? 'EPF Allocation (Age 60+ Akaun Emas)'
        : 'EPF 3-Account Split (75 / 15 / 10)';
    final splitBody = salary.epfAccountSplit.isAkaunEmas
        ? 'Akaun Emas 100%: ${formatRm(salary.epfAccountSplit.totalMonthlyEpf)}'
        : 'Persaraan ${formatRm(salary.epfAccountSplit.persaraan75, decimals: 0)} • Sejahtera ${formatRm(salary.epfAccountSplit.sejahtera15, decimals: 0)} • Fleksibel ${formatRm(salary.epfAccountSplit.fleksibel10, decimals: 0)}';

    final bonusRaiseParts = <String>[];
    if (salary.bonusMonth != null) {
      bonusRaiseParts.add(
        'Bonus net +${formatRm(salary.bonusMonth!.bonusNet, decimals: 0)} (PCB -${formatRm(salary.bonusMonth!.bonusPcb, decimals: 0)})',
      );
    }
    if (salary.raiseComparison != null) {
      bonusRaiseParts.add(
        salary.raiseComparison!.beatsInflation
            ? 'Raise ${salary.raiseComparison!.grossPctChange.toStringAsFixed(1)}% • Beats 3% inflation'
            : 'Raise ${salary.raiseComparison!.grossPctChange.toStringAsFixed(1)}% • Below 3% inflation',
      );
    }
    if (salary.annualZakatRebate > 0) {
      bonusRaiseParts.add(
        'Zakat rebate ${formatRm(salary.annualZakatRebate, decimals: 0)}/yr',
      );
    }
    if (salary.annualExtraTaxRelief > 0) {
      bonusRaiseParts.add(
        'Extra relief ${formatRm(salary.annualExtraTaxRelief, decimals: 0)}/yr',
      );
    }
    if (bonusRaiseParts.isEmpty) {
      bonusRaiseParts.add(
        'Annual Gross ${formatRm(salary.annualGross, decimals: 0)} • Est. Tax ${formatRm(salary.annualTaxEstimated, decimals: 0)}/yr',
      );
    }

    final ltvRaw = (activeLoan.price > 0 && activeLoan.principal.isFinite)
        ? (activeLoan.principal / activeLoan.price) * 100
        : 0.0;
    final ltvPct = ltvRaw.isFinite ? ltvRaw.round() : 0;

    final stressSummary = dsr.oprStressPoints
        .where((pt) => pt.extraMonthlyPayment > 0)
        .map((pt) =>
            '+${formatRm(pt.extraMonthlyPayment, decimals: 0)} (${pt.stressedDsrPct.toStringAsFixed(1)}%)')
        .join(' • ');

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          // Header Banner
          pw.Container(
            padding:
                const pw.EdgeInsets.symmetric(horizontal: 18, vertical: 14),
            decoration: pw.BoxDecoration(
              color: navy,
              borderRadius: pw.BorderRadius.circular(14),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'PaySnap MY',
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 17,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 2),
                    pw.Text(
                      'Malaysia Salary, DSR & Loan Financial Summary',
                      style: pw.TextStyle(
                        color: PdfColor.fromHex('#CBD5E1'),
                        fontSize: 8.8,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      nowStr,
                      style: pw.TextStyle(
                        color: PdfColors.white,
                        fontSize: 9,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.SizedBox(height: 1),
                    pw.Text(
                      '100% Offline Report',
                      style: pw.TextStyle(
                        color: PdfColor.fromHex('#94A3B8'),
                        fontSize: 8,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),

          // Card 1: Monthly Net Salary Breakdown (2-column compact grid)
          card(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      '1. Monthly Net Salary Breakdown',
                      style: pw.TextStyle(
                        fontSize: 11.5,
                        fontWeight: pw.FontWeight.bold,
                        color: navy,
                      ),
                    ),
                    pw.Text(
                      'EPF ${formatRatePct(salary.epfEmployeeRatePct)}% • Marginal Tax ${salary.marginalTaxRatePct.toStringAsFixed(0)}%',
                      style: pw.TextStyle(fontSize: 8, color: muted),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: pw.BoxDecoration(
                    color: emeraldLight,
                    borderRadius: pw.BorderRadius.circular(10),
                    border: pw.Border.all(color: emeraldBorder, width: 0.7),
                  ),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        'Estimated Take-Home Pay',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: navy,
                        ),
                      ),
                      pw.Text(
                        '${formatRm(salary.netMonthly)} / month',
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                          color: emerald,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Expanded(
                      child: pw.Column(
                        children: [
                          kvLine('Gross Monthly Salary',
                              formatRm(salary.grossMonthly)),
                          kvLine('SOCSO (PERKESO)',
                              '-${formatRm(salary.socsoEmployee)}'),
                          kvLine(
                            'Est. Monthly PCB*',
                            '-${formatRm(salary.pcbMonthly)}',
                            dividerAfter: salary.exemptAllowance > 0,
                          ),
                          if (salary.exemptAllowance > 0)
                            kvLine(
                              'Exempt Allowance',
                              '+${formatRm(salary.exemptAllowance)}',
                              valueColor: emerald,
                              dividerAfter: false,
                            ),
                        ],
                      ),
                    ),
                    pw.SizedBox(width: 18),
                    pw.Expanded(
                      child: pw.Column(
                        children: [
                          kvLine(
                            'Employee EPF (${salary.epfEmployeeRatePct.toStringAsFixed(1)}%)',
                            '-${formatRm(salary.epfEmployee)}',
                          ),
                          kvLine('EIS (SIP)',
                              '-${formatRm(salary.eisEmployee)}'),
                          kvLine(
                            'Employer Bonus (EPF+SOCSO+EIS)',
                            '+${formatRm(salary.totalEmployerBonus)}',
                            valueColor: emerald,
                            bold: true,
                            dividerAfter: false,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                pw.SizedBox(height: 8),
                pw.Row(
                  children: [
                    pw.Expanded(child: miniInfoBox(splitTitle, splitBody)),
                    pw.SizedBox(width: 10),
                    pw.Expanded(
                      child: miniInfoBox(
                        'Bonus & Tax Snapshot',
                        bonusRaiseParts.join(' • '),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 12),

          // Cards 2 & 3 Side-by-Side
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Card 2: DSR
              pw.Expanded(
                child: card(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            dsr.isJointApplication
                                ? '2. Joint DSR'
                                : '2. Bank DSR',
                            style: pw.TextStyle(
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          pill(
                            '${formatPercent(dsr.dsrPct)} $riskShort',
                            bg: riskBg,
                            fg: riskColor,
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 8),
                      kvLine('Effective Income',
                          formatRm(dsr.effectiveNetIncome)),
                      if (dsr.isJointApplication)
                        kvLine('Spouse Net / Debts',
                            '+${formatRm(dsr.spouseNetIncome, decimals: 0)} / ${formatRm(dsr.spouseCommitments, decimals: 0)}'),
                      kvLine('Total Commitments',
                          formatRm(dsr.totalCommitments)),
                      kvLine(
                        'Capacity (${dsr.maxDsrThresholdPct.toStringAsFixed(0)}% cap)',
                        '+${formatRm(dsr.remainingCapacityMonthly, decimals: 0)}/mo',
                        valueColor: emerald,
                        bold: true,
                      ),
                      kvLine(
                        'Max Add\'l Home Loan',
                        formatRm(dsr.estimatedMaxHomeLoan, decimals: 0),
                        dividerAfter: stressSummary.isNotEmpty,
                      ),
                      if (stressSummary.isNotEmpty)
                        kvLine(
                          'OPR +0.25% / +0.50%',
                          stressSummary,
                          valueColor: danger,
                          dividerAfter: false,
                        ),
                    ],
                  ),
                ),
              ),
              pw.SizedBox(width: 12),

              // Card 3: Active Loan
              pw.Expanded(
                child: card(
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(
                            '3. Active Loan',
                            style: pw.TextStyle(
                              fontSize: 11,
                              fontWeight: pw.FontWeight.bold,
                              color: navy,
                            ),
                          ),
                          pill(
                            '${activeLoan.type == LoanType.homeLoan ? 'Home' : 'Car'} • ${activeLoan.tenureYears} yrs',
                            bg: surface,
                            fg: muted,
                          ),
                        ],
                      ),
                      pw.SizedBox(height: 8),
                      kvLine(
                        'Loan Principal ($ltvPct% LTV)',
                        formatRm(activeLoan.principal, decimals: 0),
                      ),
                      kvLine(
                        'Instalment (${activeLoan.annualRatePct.toStringAsFixed(2)}%)',
                        formatRm(activeLoan.monthlyPayment),
                        bold: true,
                      ),
                      kvLine(
                        'Total Interest',
                        formatRm(activeLoan.totalInterest),
                        dividerAfter: activeLoan.homeUpfrontCost != null ||
                            activeLoan.type == LoanType.carLoan ||
                            activeLoan.extraPaymentSavings != null,
                      ),
                      if (activeLoan.homeUpfrontCost != null)
                        kvLine(
                          activeLoan.homeUpfrontCost!.legalSst8Pct > 0
                              ? 'Cash Needed (incl. 8% SST)'
                              : 'Cash Needed (incl. down)',
                          formatRm(activeLoan.homeUpfrontCost!.totalCashNeeded,
                              decimals: 0),
                          bold: true,
                          dividerAfter: activeLoan.mrtaAmount > 0 ||
                              activeLoan.extraPaymentSavings != null ||
                              (activeLoan.refinanceEstimate != null &&
                                  activeLoan.refinanceEstimate!.monthlySavings >
                                      0),
                        ),
                      if (activeLoan.mrtaAmount > 0)
                        kvLine(
                          'MRTA Rolled-In Extra Int.',
                          '+${formatRm(activeLoan.mrtaExtraInterest, decimals: 0)}',
                          valueColor: danger,
                          dividerAfter: activeLoan.extraPaymentSavings != null ||
                              (activeLoan.refinanceEstimate != null &&
                                  activeLoan.refinanceEstimate!.monthlySavings >
                                      0),
                        ),
                      if (activeLoan.extraPaymentSavings != null)
                        kvLine(
                          'Extra Pay Savings',
                          '-${activeLoan.extraPaymentSavings!.yearsSaved.toStringAsFixed(1)}y • ${formatRm(activeLoan.extraPaymentSavings!.interestSaved, decimals: 0)}',
                          valueColor: emerald,
                          dividerAfter: activeLoan.refinanceEstimate != null &&
                              activeLoan.refinanceEstimate!.monthlySavings > 0,
                        ),
                      if (activeLoan.refinanceEstimate != null &&
                          activeLoan.refinanceEstimate!.monthlySavings > 0)
                        kvLine(
                          'Refinance Break-Even',
                          '${activeLoan.refinanceEstimate!.breakEvenMonths} mos',
                          valueColor: emerald,
                          dividerAfter: false,
                        ),
                      if (activeLoan.type == LoanType.carLoan) ...[
                        kvLine(
                          'True EIR',
                          '${activeLoan.effectiveInterestRatePct.toStringAsFixed(2)}% p.a.',
                          valueColor:
                              activeLoan.carLoanMethod == CarLoanMethod.flatRate
                                  ? warning
                                  : emerald,
                          bold: true,
                          dividerAfter: carAffordability != null,
                        ),
                        if (carAffordability != null)
                          kvLine(
                            '12m Rule / True Cost',
                            '${carAffordability.priceInSalaryMonths.toStringAsFixed(1)}m • ${formatRm(carAffordability.trueMonthlyCost, decimals: 0)}/mo',
                            valueColor: carAffordability.passes12MonthRule
                                ? emerald
                                : warning,
                            dividerAfter: false,
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),

          // Card 4: Saved Comparison Scenarios
          if (scenarios.isNotEmpty) ...[
            pw.SizedBox(height: 12),
            ...() {
              final headerRow = pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    '4. Saved Comparison Scenarios',
                    style: pw.TextStyle(
                      fontSize: 11.5,
                      fontWeight: pw.FontWeight.bold,
                      color: navy,
                    ),
                  ),
                  if (scenarios.length >= 2 &&
                      scenarios[0].kind == ScenarioKind.salary &&
                      scenarios[1].kind == ScenarioKind.salary &&
                      scenarios[1].secondaryValue > 0) ...[
                    () {
                      final older = scenarios[1];
                      final newer = scenarios[0];
                      final pct =
                          (newer.secondaryValue - older.secondaryValue) /
                              older.secondaryValue;
                      final beats = pct >= 0.03;
                      return pill(
                        beats ? 'Beats 3% inflation' : 'Below 3% inflation',
                        bg: beats ? emeraldLight : warningLight,
                        fg: beats ? emerald : warning,
                      );
                    }(),
                  ],
                ],
              );

              final scenariosTable = pw.Table(
                border: pw.TableBorder(
                  horizontalInside: pw.BorderSide(color: border, width: 0.5),
                ),
                columnWidths: {
                  0: const pw.FlexColumnWidth(2.4),
                  1: const pw.FlexColumnWidth(1.2),
                  2: const pw.FlexColumnWidth(1.5),
                  3: const pw.FlexColumnWidth(1.5),
                },
                children: [
                  pw.TableRow(
                    children: [
                      _hdrCell('Scenario', muted),
                      _hdrCell('Type', muted),
                      _hdrCell('Primary', muted, alignRight: true),
                      _hdrCell('Secondary', muted, alignRight: true),
                    ],
                  ),
                  ...scenarios.map((s) {
                    final kindLabel = switch (s.kind) {
                      ScenarioKind.salary => 'Salary',
                      ScenarioKind.homeLoan => 'Home Loan',
                      ScenarioKind.carLoan => 'Car Loan',
                    };
                    final primaryLabel = s.kind == ScenarioKind.salary
                        ? 'Net ${formatRm(s.primaryValue)}'
                        : '${formatRm(s.primaryValue)}/mo';
                    final secondaryLabel = s.kind == ScenarioKind.salary
                        ? 'Gross ${formatRm(s.secondaryValue, decimals: 0)}'
                        : 'Int ${formatRm(s.secondaryValue, decimals: 0)}';
                    return pw.TableRow(
                      children: [
                        _bodyCell(s.title, navy, bold: true),
                        _bodyCell(kindLabel, muted),
                        _bodyCell(primaryLabel, emerald,
                            bold: true, alignRight: true),
                        _bodyCell(secondaryLabel, navy, alignRight: true),
                      ],
                    );
                  }),
                ],
              );

              // Keep single-card frame for typical reports; emit header &
              // spanning Table directly in MultiPage for large PRO exports.
              if (scenarios.length <= 12) {
                return <pw.Widget>[
                  card(
                    child: pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        headerRow,
                        pw.SizedBox(height: 8),
                        scenariosTable,
                      ],
                    ),
                  ),
                ];
              }
              return <pw.Widget>[
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                      horizontal: 14, vertical: 10),
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(10),
                    border: pw.Border.all(color: border, width: 0.7),
                  ),
                  child: headerRow,
                ),
                pw.SizedBox(height: 6),
                scenariosTable,
              ];
            }(),
          ],

          pw.SizedBox(height: 14),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Expanded(
                child: pw.Text(
                  '*Estimates for personal planning only (SOCSO/EIS RM6,000 ceiling & basic LHDN PCB reliefs). Not official bank or tax advice.',
                  style: pw.TextStyle(fontSize: 7.5, color: muted),
                ),
              ),
              pw.SizedBox(width: 12),
              pw.Text(
                'Track LHDN receipts with TaxSnap MY',
                style: pw.TextStyle(
                  fontSize: 8,
                  fontWeight: pw.FontWeight.bold,
                  color: emerald,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final filename =
        'PaySnap_MY_Summary_${nowStr}_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final file = File(p.join(dir.path, filename));
    await file.writeAsBytes(await pdf.save());
    return file;
  }

  pw.Widget _hdrCell(String text, PdfColor color, {bool alignRight = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5),
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 8,
          fontWeight: pw.FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  pw.Widget _bodyCell(
    String text,
    PdfColor color, {
    bool bold = false,
    bool alignRight = false,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 6),
      child: pw.Text(
        text,
        textAlign: alignRight ? pw.TextAlign.right : pw.TextAlign.left,
        style: pw.TextStyle(
          fontSize: 8.6,
          fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal,
          color: color,
        ),
      ),
    );
  }
}
