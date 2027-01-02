import 'dart:convert';
import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/ad_service.dart';
import 'package:paysnap_my/services/billing_service.dart';
import 'package:paysnap_my/views/home_shell.dart';
import 'package:paysnap_my/views/splash/splash_screen.dart';

class _MemoryAssetLoader extends AssetLoader {
  final Map<String, Map<String, dynamic>> translations;

  const _MemoryAssetLoader(this.translations);

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) {
    return Future.value(translations[locale.languageCode]);
  }
}

late Map<String, Map<String, dynamic>> _loadedTranslations;

Widget _buildTestApp({
  required Widget home,
  AppProvider? provider,
  Locale startLocale = const Locale('en'),
}) {
  return EasyLocalization(
    supportedLocales: const [Locale('en'), Locale('ms'), Locale('zh')],
    path: 'assets/lang',
    fallbackLocale: const Locale('en'),
    startLocale: startLocale,
    saveLocale: false,
    assetLoader: _MemoryAssetLoader(_loadedTranslations),
    child: MultiProvider(
      providers: [
        Provider<AdService>(
          create: (_) => AdService(),
          dispose: (_, service) => service.dispose(),
        ),
        ChangeNotifierProvider<BillingService>(
          create: (_) => BillingService(),
        ),
        ChangeNotifierProvider<AppProvider>(
          create: (_) => provider ?? AppProvider(),
        ),
      ],
      child: Builder(
        builder: (context) => MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          theme: ThemeData(useMaterial3: true),
          home: home,
        ),
      ),
    ),
  );
}

void _assertNoFlutterError(WidgetTester tester, String step) {
  final err = tester.takeException();
  expect(err, isNull, reason: 'Unexpected Flutter error at [$step]: $err');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _loadedTranslations = {
      for (final code in ['en', 'ms', 'zh'])
        code: jsonDecode(File('assets/lang/$code.json').readAsStringSync())
            as Map<String, dynamic>,
    };
    await EasyLocalization.ensureInitialized();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('SplashScreen transitions cleanly to HomeShell', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_buildTestApp(home: const SplashScreen()));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('GajiMate'), findsOneWidget);
    _assertNoFlutterError(tester, 'splash visible');

    // Wait past splash timer (1150ms) + fade transition (350ms)
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();
    expect(find.byType(HomeShell), findsOneWidget);
    _assertNoFlutterError(tester, 'after splash transition');
  });

  testWidgets('All 4 tabs render with zero overflow on narrow 360px phone',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final provider = AppProvider();
    await tester.pumpWidget(
      _buildTestApp(home: const HomeShell(), provider: provider),
    );
    await tester.pumpAndSettle();
    _assertNoFlutterError(tester, 'Salary tab initial');

    // Switch to DSR Check tab
    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();
    expect(find.text('Bank DSR Assessment'), findsOneWidget);
    _assertNoFlutterError(tester, 'DSR tab');

    // Switch to Loan tab (Home Loan)
    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();
    expect(find.text('Home Loan'), findsOneWidget);
    _assertNoFlutterError(tester, 'Loan tab (Home)');

    // Toggle to Car Loan
    await tester.tap(find.text('Car Loan'));
    await tester.pumpAndSettle();
    expect(find.text('Flat Rate (Old)'), findsAtLeastNWidgets(1));
    _assertNoFlutterError(tester, 'Loan tab (Car Flat)');

    // Toggle to 2026 Reducing Balance
    await tester.tap(find.text('Reducing Bal (2026)'));
    await tester.pumpAndSettle();
    _assertNoFlutterError(tester, 'Loan tab (Car Reducing)');

    // Switch to Compare tab (Empty state)
    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();
    expect(find.text('No saved scenarios yet'), findsOneWidget);
    _assertNoFlutterError(tester, 'Compare tab empty');
  });

  testWidgets('Language switch EN -> MS -> ZH renders without overflow at 360px',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_buildTestApp(home: const HomeShell()));
    await tester.pumpAndSettle();

    // Open language sheet -> Bahasa Melayu
    await tester.tap(find.byIcon(Icons.translate_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bahasa Melayu'));
    await tester.pumpAndSettle();
    expect(find.text('100% Luar Talian'), findsOneWidget);
    expect(find.text('Anggaran Gaji Bersih'), findsOneWidget);
    _assertNoFlutterError(tester, 'MS Salary tab');

    // Check all tabs in MS
    for (final tabIdx in [1, 2, 3]) {
      await tester.tap(find.byType(NavigationDestination).at(tabIdx));
      await tester.pumpAndSettle();
      _assertNoFlutterError(tester, 'MS tab $tabIdx');
    }

    // Open language sheet -> Chinese
    await tester.tap(find.byIcon(Icons.translate_rounded));
    await tester.pumpAndSettle();
    await tester.tap(find.text('中文'));
    await tester.pumpAndSettle();
    expect(find.text('纯离线秒算'), findsOneWidget);
    expect(find.text('方案对比与导出'), findsOneWidget);
    _assertNoFlutterError(tester, 'ZH Compare tab');

    // Check all tabs in ZH
    await tester.tap(find.byType(NavigationDestination).at(0));
    await tester.pumpAndSettle();
    expect(find.text('每月实领净薪资'), findsOneWidget);
    expect(find.text('每月扣除拆解'), findsOneWidget);
    _assertNoFlutterError(tester, 'ZH tab 0');

    await tester.tap(find.byType(NavigationDestination).at(1));
    await tester.pumpAndSettle();
    expect(find.text('银行 DSR 贷款资格评估'), findsOneWidget);
    _assertNoFlutterError(tester, 'ZH tab 1');

    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();
    expect(find.text('房贷 Home Loan'), findsOneWidget);
    _assertNoFlutterError(tester, 'ZH tab 2');
  });

  testWidgets(
      'Salary Gross<->Net, Salary->DSR, Loan->DSR and Compare mixed/pair flows',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final provider = AppProvider();
    await tester.pumpWidget(
      _buildTestApp(home: const HomeShell(), provider: provider),
    );
    await tester.pumpAndSettle();

    // Salary Net -> Gross -> Net toggle
    await tester.tap(find.text('Net → Gross'));
    await tester.pumpAndSettle();
    expect(find.text('Required Gross Salary'), findsOneWidget);
    _assertNoFlutterError(tester, 'Salary reverse mode');

    await tester.tap(find.text('Gross → Net'));
    await tester.pumpAndSettle();
    expect(find.text('Estimated Take-Home Pay'), findsOneWidget);

    // Send net salary to DSR
    final useForDsrBtn = find.text('Use this income for DSR Check');
    await tester.scrollUntilVisible(
      useForDsrBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(useForDsrBtn);
    await tester.pumpAndSettle();
    await tester.tap(useForDsrBtn);
    await tester.pumpAndSettle();
    expect(provider.currentTab, 1);
    expect(find.text('Synced from Salary tab'), findsOneWidget);
    _assertNoFlutterError(tester, 'Salary synced to DSR');

    // Loan tab -> Add to DSR Check
    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();
    final addDsrBtn = find.text('Add to DSR Check');
    await tester.scrollUntilVisible(
      addDsrBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(addDsrBtn);
    await tester.pumpAndSettle();
    await tester.tap(addDsrBtn);
    await tester.pumpAndSettle();
    expect(
        provider.dsrInput.housingLoan, provider.homeLoanResult.monthlyPayment);
    _assertNoFlutterError(tester, 'Loan added to DSR');

    // Compare tab: add 1 Salary + 1 Loan -> mixed warning shown
    await provider.addScenario(provider.buildSalaryScenario('Offer A'));
    await provider.addScenario(
      provider.buildLoanScenario('Home A', provider.homeLoanResult),
    );
    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();
    expect(find.text('Select 2 matching scenarios'), findsOneWidget);
    _assertNoFlutterError(tester, 'Compare mixed scenario guard');

    // Clear and add 2 Salary scenarios -> side-by-side comparison renders
    await provider.clearScenarios();
    provider.updateSalary(const SalaryInput(monthlyGross: 5000));
    await provider.addScenario(provider.buildSalaryScenario('Offer A'));
    provider.updateSalary(const SalaryInput(monthlyGross: 6200));
    await provider.addScenario(provider.buildSalaryScenario('Offer B'));
    await tester.pumpAndSettle();
    expect(find.text('Side-by-Side Comparison'), findsOneWidget);
    expect(find.text('Beats 3% inflation'), findsOneWidget);
    _assertNoFlutterError(tester, 'Compare 2 salary offers');
  });

  testWidgets('Free-slot quick save does not consume one-time export pass',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final provider = AppProvider();
    provider.grantOneTimeExportPass();
    await tester.pumpWidget(
      _buildTestApp(home: const HomeShell(), provider: provider),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(NavigationDestination).at(3));
    await tester.pumpAndSettle();
    await tester.tap(find.text('+ Salary'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(provider.scenarios.length, 1);
    expect(provider.hasOneTimeExportPass, isTrue);
    _assertNoFlutterError(tester, 'Free-slot save keeps one-time pass');
  });

  testWidgets('Pass 10 regressions: mode double-tap, RM->%, Salary/Loan pass',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final provider = AppProvider();
    provider.grantOneTimeExportPass();
    provider.updateSalary(const SalaryInput(
      monthlyGross: 5000,
      monthlyBonusOrAllowance: 1000,
    ));
    provider.updateHomeLoan(const LoanInput(
      type: LoanType.homeLoan,
      price: 500000,
      downPaymentMode: DownPaymentMode.amount,
      downPaymentValue: 62500,
      annualRatePct: 4.2,
      tenureYears: 35,
    ));
    await tester.pumpWidget(
      _buildTestApp(home: const HomeShell(), provider: provider),
    );
    await tester.pumpAndSettle();

    // Active Gross -> Net double-tap must not merge/clear fields
    await tester.tap(find.text('Gross → Net'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '5000'), findsOneWidget);
    expect(find.widgetWithText(TextField, '1000'), findsOneWidget);

    // SalaryTab free-slot save must preserve one-time export pass
    await tester.tap(find.text('Save as Offer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(provider.scenarios.length, 1);
    expect(provider.hasOneTimeExportPass, isTrue);

    // LoanTab RM -> % must preserve 12.5 decimal and keep one-time pass on save
    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('%').first);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '12.5'), findsOneWidget);

    final saveBtn = find.text('Save for Comparison');
    for (int i = 0; i < 8 && saveBtn.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).first, const Offset(0, -450));
      await tester.pumpAndSettle();
    }
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await tester.tap(find.text('Save for Comparison'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(provider.scenarios.length, 2);
    expect(provider.hasOneTimeExportPass, isTrue);
    _assertNoFlutterError(tester, 'Pass 10 regressions');
  });

  testWidgets(
      'Quick Tool Finder, Settings, Formulas 5 cards, Backup & Reset flows',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final provider = AppProvider();
    provider.updateHomeLoan(const LoanInput(
      type: LoanType.homeLoan,
      price: 500000,
      downPaymentMode: DownPaymentMode.percent,
      downPaymentValue: 12.5,
      annualRatePct: 4.2,
      tenureYears: 35,
    ));
    await tester.pumpWidget(
      _buildTestApp(home: const HomeShell(), provider: provider),
    );
    await tester.pumpAndSettle();

    // 1. LoanTab initState keeps fractional 12.5% instead of rounding to 13
    await tester.tap(find.byType(NavigationDestination).at(2));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, '12.5'), findsOneWidget);
    _assertNoFlutterError(tester, 'LoanTab fractional percent initState');

    // 2. Quick Tool Finder searches 'etf' and jumps directly to Compare tab
    await tester.tap(find.byIcon(Icons.search_rounded).first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'etf');
    await tester.pumpAndSettle();
    expect(find.textContaining('ETF'), findsWidgets);
    await tester.tap(find.textContaining('US/Irish ETF').first);
    await tester.pumpAndSettle();
    expect(provider.currentTab, 3);
    _assertNoFlutterError(tester, 'Quick Tool Finder jump to Compare');

    // 3. Language & Settings: open 5-card Formulas sheet (no Dark Mode toggle)
    await tester.tap(find.byIcon(Icons.translate_rounded).first);
    await tester.pumpAndSettle();
    expect(find.text('Dark'), findsNothing);
    await tester.tap(find.text('How Is This Calculated?'));
    await tester.pumpAndSettle();
    expect(find.text('EPF (KWSP)'), findsOneWidget);
    expect(find.text('SOCSO & EIS'), findsOneWidget);
    expect(find.text('PCB / Income Tax'), findsOneWidget);
    expect(find.text('DSR & Loans'), findsOneWidget);
    expect(find.text('Road Tax & Stamp Duty'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.close_rounded).last);
    await tester.pumpAndSettle();
    _assertNoFlutterError(tester, 'Formulas 5-card sheet');

    // 4. Restore JSON Backup invalid input shows error SnackBar without crashing
    await tester.tap(find.byIcon(Icons.translate_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Restore Backup (JSON)'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '{invalid-json');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    _assertNoFlutterError(tester, 'Restore invalid JSON dialog');

    // 5. Reset All Inputs confirm resets homeLoan back to 10%
    await tester.tap(find.byIcon(Icons.translate_rounded).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset All Inputs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Reset All Inputs').last);
    await tester.pumpAndSettle();
    expect(provider.homeLoanInput.downPaymentValue, 10.0);
    _assertNoFlutterError(tester, 'Reset All Inputs flow');
  });
}
