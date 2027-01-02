import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/providers/app_provider.dart';
import 'package:paysnap_my/services/ad_service.dart';
import 'package:paysnap_my/services/billing_service.dart';
import 'package:paysnap_my/views/home_shell.dart';
import 'package:paysnap_my/views/loan/loan_tab.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  required AppProvider provider,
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
        ChangeNotifierProvider<AppProvider>.value(value: provider),
      ],
      child: Builder(
        builder: (context) => MaterialApp(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          theme: ThemeData(useMaterial3: true),
          home: const HomeShell(),
        ),
      ),
    ),
  );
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

  testWidgets('SalaryTab YA 2026 -> YA 2027 toggle, LINDUNG dedup & checklist',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final provider = AppProvider();
    addTearDown(provider.dispose);
    await tester.pumpWidget(_buildTestApp(provider: provider));
    await tester.pumpAndSettle();

    // Expand EPF & Tax Profile section
    final epfHeader = find.text('EPF & Tax Profile');
    await tester.scrollUntilVisible(
      epfHeader,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(epfHeader);
    await tester.pumpAndSettle();

    // Toggle YA 2027 pill segment
    final ya27Chip = find.byKey(const ValueKey('tax_year_2027'));
    await tester.scrollUntilVisible(
      ya27Chip,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(ya27Chip);
    await tester.pumpAndSettle();

    expect(provider.salaryInput.taxYear, 2027);
    expect(provider.homeLoanInput.taxYear, 2027);
    expect(provider.carLoanInput.taxYear, 2027);

    // Check LINDUNG 24 Jam (RM150) chip & tap Apply to PCB before turning switch ON
    final lindungChip = find.widgetWithText(FilterChip, 'LINDUNG 24 Jam (RM150)');
    await tester.scrollUntilVisible(
      lindungChip,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('YA 2027 Quick Relief Checklist'), findsOneWidget);
    expect(find.textContaining('Postnatal care'), findsOneWidget);
    await tester.tap(lindungChip);
    await tester.pumpAndSettle();

    final applyBtn = find.widgetWithText(TextButton, 'Apply to PCB');
    await tester.scrollUntilVisible(
      applyBtn,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(applyBtn);
    await tester.pumpAndSettle();
    expect(provider.salaryInput.annualExtraTaxRelief, 150.0);

    // Scroll back up to PERKESO LINDUNG 24 Jam (0.75%) switch -> MUST dedup RM150!
    final lindungSwitch = find.widgetWithText(
      SwitchListTile,
      'PERKESO LINDUNG 24 Jam (0.75%)',
    );
    await tester.scrollUntilVisible(
      lindungSwitch,
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(lindungSwitch);
    await tester.pumpAndSettle();
    await tester.tap(lindungSwitch);
    await tester.pumpAndSettle();

    expect(provider.salaryInput.includeLindung24Jam, true);
    expect(provider.salaryInput.annualExtraTaxRelief, 0.0);
    expect(provider.salaryResult.lindung24JamRelief, 150.0);
    expect(provider.salaryResult.lindung24JamEmployee, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Foreign worker YA 2027 locks LINDUNG 24 Jam mandatory ON',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final provider = AppProvider();
    addTearDown(provider.dispose);
    provider.updateSalary(
      const SalaryInput(
        monthlyGross: 8000,
        epfScheme: EpfScheme.foreign2,
        taxYear: 2027,
      ),
    );
    await tester.pumpWidget(_buildTestApp(provider: provider));
    await tester.pumpAndSettle();

    expect(provider.salaryResult.lindung24JamEmployee, 45.0);
    expect(provider.salaryResult.lindung24JamRelief, 0.0);
    expect(find.textContaining('LINDUNG 24 Jam (0.75%)'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 350));
  });

  testWidgets('LoanTab YA 2027 FTB RM750k shows partial exemption & saved note',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final provider = AppProvider();
    addTearDown(provider.dispose);
    provider.setTaxYear(2027);
    provider.updateHomeLoan(
      const LoanInput(
        type: LoanType.homeLoan,
        price: 750000,
        downPaymentMode: DownPaymentMode.percent,
        downPaymentValue: 10,
        annualRatePct: 4.2,
        tenureYears: 35,
        isFirstTimeHomeBuyer: true,
        taxYear: 2027,
      ),
    );
    provider.setTab(2);
    await tester.pumpWidget(_buildTestApp(provider: provider));
    await tester.pumpAndSettle();

    // Expand Hidden Upfront Cash Costs accordion on LoanTab
    final loanScrollable = find.descendant(
      of: find.byType(LoanTab),
      matching: find.byType(Scrollable),
    );
    final upfrontHeader = find.text('Hidden Upfront Cash Costs');
    await tester.scrollUntilVisible(
      upfrontHeader,
      250,
      scrollable: loanScrollable.first,
    );
    await tester.tap(upfrontHeader);
    await tester.pumpAndSettle();

    expect(find.text('Partial FTB Relief'), findsWidgets);
    expect(find.textContaining('First-time homebuyer (≤RM750k)'), findsOneWidget);
    expect(find.textContaining('Budget 2027 FTB stamp duty saved'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Narrow 360px zero overflow across EN / MS / ZH in YA 2027',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    for (final locale in const [Locale('en'), Locale('ms'), Locale('zh')]) {
      final provider = AppProvider();
      provider.setTaxYear(2027);
      provider.updateSalary(
        provider.salaryInput.copyWith(includeLindung24Jam: true),
      );
      await tester.pumpWidget(
        _buildTestApp(provider: provider, startLocale: locale),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: 'Overflow on SalaryTab ($locale, YA 2027)');

      provider.setTab(2);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: 'Overflow on LoanTab Home ($locale, YA 2027)');

      provider.setLoanType(LoanType.carLoan);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: 'Overflow on LoanTab Car ($locale, YA 2027)');

      provider.setTab(3);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull,
          reason: 'Overflow on CompareTab ($locale, YA 2027)');

      provider.dispose();
    }
  });
}
