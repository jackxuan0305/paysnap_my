import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/services/pay_calculator.dart';
import 'package:paysnap_my/services/pdf_export_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('gajimate_pdf_test_');
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      if (call.method == 'getTemporaryDirectory') {
        return tempDir.path;
      }
      return null;
    });
  });

  tearDownAll(() async {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  test(
      'exports valid A4 PDF for default salary, DSR, home loan and 2 salary offers',
      () async {
    final service = PdfExportService();
    final salary = PayCalculator.calculateSalary(
      const SalaryInput(monthlyGross: 5000),
    );
    final homeLoan = PayCalculator.calculateLoan(
      const LoanInput(
        type: LoanType.homeLoan,
        price: 500000,
        downPaymentValue: 10,
        downPaymentMode: DownPaymentMode.percent,
        annualRatePct: 4.2,
        tenureYears: 35,
      ),
    );
    final dsr = PayCalculator.calculateDsr(
      DsrInput(
        netMonthlyIncome: 4305,
        carLoan: 700,
        ptptn: 200,
        creditCardBalance: 3000,
        refHomeRatePct: homeLoan.annualRatePct,
        refHomeYears: homeLoan.tenureYears,
      ),
    );

    final scenarios = <SavedScenario>[
      SavedScenario(
        id: 'new',
        title: 'Offer B (新工作 薪资方案)',
        kind: ScenarioKind.salary,
        createdAt: DateTime(2026, 12, 29, 2, 0),
        primaryValue: 5155.35,
        secondaryValue: 6200.0,
        tertiaryValue: 1044.65,
        quaternaryValue: 908.60,
        details: const {'epf': '11%'},
      ),
      SavedScenario(
        id: 'old',
        title: 'Offer A (Current)',
        kind: ScenarioKind.salary,
        createdAt: DateTime(2026, 12, 29, 1, 0),
        primaryValue: 4305.35,
        secondaryValue: 5000.0,
        tertiaryValue: 694.65,
        quaternaryValue: 746.55,
        details: const {'epf': '11%'},
      ),
    ];

    final file = await service.exportSummaryPdf(
      salary: salary,
      dsr: dsr,
      activeLoan: homeLoan,
      scenarios: scenarios,
    );

    expect(file.existsSync(), true);
    final bytes = await file.readAsBytes();
    expect(bytes.length, greaterThan(5000));
    expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
  });

  test(
      'exports valid PDF for Age 60+, Joint DSR, Bonus, Car Flat Rate EIR & CJK/BM text',
      () async {
    final service = PdfExportService();
    final salary = PayCalculator.calculateSalary(
      const SalaryInput(
        monthlyGross: 6000,
        monthlyExemptAllowance: 500,
        previousGrossMonthly: 5900,
        oneOffBonusAmount: 6000,
        isAge60OrAbove: true,
      ),
    );
    final carLoan = PayCalculator.calculateLoan(
      const LoanInput(
        type: LoanType.carLoan,
        carLoanMethod: CarLoanMethod.flatRate,
        price: 90000,
        downPaymentValue: 10,
        downPaymentMode: DownPaymentMode.percent,
        annualRatePct: 2.9,
        tenureYears: 9,
        carRunningCostMonthly: 450,
      ),
    );
    final carCheck = PayCalculator.evaluateCarAffordability(
      carLoan: carLoan,
      salary: salary,
    );
    final dsr = PayCalculator.calculateDsr(
      const DsrInput(
        netMonthlyIncome: 6200,
        variableIncomeMonthly: 1000,
        variableHaircutPct: 70,
        isJointApplication: true,
        spouseNetIncome: 3800,
        spouseCommitments: 900,
        carLoan: 970.50,
        housingLoan: 1500,
      ),
    );
    final scenarios = <SavedScenario>[
      SavedScenario(
        id: 'c2',
        title: 'Perodua Myvi • 2026 车贷',
        kind: ScenarioKind.carLoan,
        createdAt: DateTime(2026, 12, 29, 2, 0),
        primaryValue: carLoan.monthlyPayment,
        secondaryValue: carLoan.totalInterest,
        tertiaryValue: carLoan.principal,
        quaternaryValue: carLoan.downPaymentAmount,
        details: const {'rate': '2.9%'},
      ),
      SavedScenario(
        id: 'c1',
        title: 'Tawaran Kereta Lama',
        kind: ScenarioKind.carLoan,
        createdAt: DateTime(2026, 12, 29, 1, 0),
        primaryValue: 880.0,
        secondaryValue: 18500.0,
        tertiaryValue: 75000.0,
        quaternaryValue: 8000.0,
        details: const {'rate': '3.1%'},
      ),
    ];

    final file = await service.exportSummaryPdf(
      salary: salary,
      dsr: dsr,
      activeLoan: carLoan,
      carAffordability: carCheck,
      scenarios: scenarios,
    );

    expect(file.existsSync(), true);
    final bytes = await file.readAsBytes();
    expect(bytes.length, greaterThan(5000));
    expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
    expect(p.extension(file.path), '.pdf');
  });

  test(
      'exports valid PDF with empty scenarios and home refinance/extra payment',
      () async {
    final service = PdfExportService();
    final salary = PayCalculator.calculateSalary(
      const SalaryInput(monthlyGross: 8500),
    );
    final homeLoan = PayCalculator.calculateLoan(
      const LoanInput(
        type: LoanType.homeLoan,
        price: 480000,
        downPaymentValue: 10,
        downPaymentMode: DownPaymentMode.percent,
        annualRatePct: 4.5,
        tenureYears: 30,
        isFirstTimeHomeBuyer: true,
        extraMonthlyPayment: 400,
        refinanceNewRatePct: 3.9,
        refinanceFees: 8000,
      ),
    );
    final dsr = PayCalculator.calculateDsr(
      DsrInput(
        netMonthlyIncome: 6500,
        housingLoan: 2188,
        refHomeRatePct: homeLoan.annualRatePct,
        refHomeYears: homeLoan.tenureYears,
      ),
    );

    final file = await service.exportSummaryPdf(
      salary: salary,
      dsr: dsr,
      activeLoan: homeLoan,
      scenarios: const [],
    );

    expect(file.existsSync(), true);
    final bytes = await file.readAsBytes();
    expect(bytes.length, greaterThan(5000));
    expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
  });

  test('exports valid multi-page PDF with 45 saved scenarios without crashing',
      () async {
    final service = PdfExportService();
    final salary = PayCalculator.calculateSalary(
      const SalaryInput(monthlyGross: 5000),
    );
    final homeLoan = PayCalculator.calculateLoan(
      const LoanInput(
        type: LoanType.homeLoan,
        price: 500000,
        downPaymentValue: 10,
        annualRatePct: 4.2,
        tenureYears: 35,
      ),
    );
    final dsr = PayCalculator.calculateDsr(
      const DsrInput(netMonthlyIncome: 4305),
    );
    final scenarios = List<SavedScenario>.generate(
      45,
      (i) => SavedScenario(
        id: 's_$i',
        title: 'Scenario #$i — Offer / Property Quote',
        kind: i.isEven ? ScenarioKind.salary : ScenarioKind.homeLoan,
        createdAt: DateTime(2026, 12, 30, 0, i % 60),
        primaryValue: 4000.0 + i * 100,
        secondaryValue: 5000.0 + i * 120,
        tertiaryValue: 900.0,
        quaternaryValue: 700.0,
        details: const {},
      ),
    );

    final file = await service.exportSummaryPdf(
      salary: salary,
      dsr: dsr,
      activeLoan: homeLoan,
      scenarios: scenarios,
    );
    expect(file.existsSync(), true);
    final bytes = await file.readAsBytes();
    expect(String.fromCharCodes(bytes.sublist(0, 5)), '%PDF-');
  });
}
