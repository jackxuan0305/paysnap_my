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
import 'package:paysnap_my/services/pay_calculator.dart';
import 'package:paysnap_my/services/scenario_storage.dart';
import 'package:paysnap_my/views/home_shell.dart';
import 'package:paysnap_my/views/widgets/charts.dart';
import 'package:paysnap_my/views/widgets/share_summary_card.dart';
import 'package:paysnap_my/views/widgets/unlock_sheet.dart';

class _MemoryAssetLoader extends AssetLoader {
  final Map<String, Map<String, dynamic>> translations;

  const _MemoryAssetLoader(this.translations);

  @override
  Future<Map<String, dynamic>?> load(String path, Locale locale) {
    return Future.value(translations[locale.languageCode]);
  }
}

late Map<String, Map<String, dynamic>> _translations;

Widget _wrap({
  required Widget home,
  required AppProvider provider,
  Locale locale = const Locale('en'),
}) {
  return EasyLocalization(
    supportedLocales: const [Locale('en'), Locale('ms'), Locale('zh')],
    path: 'assets/lang',
    fallbackLocale: const Locale('en'),
    startLocale: locale,
    saveLocale: false,
    assetLoader: _MemoryAssetLoader(_translations),
    child: MultiProvider(
      providers: [
        Provider<AdService>(
          create: (_) => AdService(),
          dispose: (_, s) => s.dispose(),
        ),
        ChangeNotifierProvider<BillingService>(
          create: (_) => BillingService(),
        ),
        ChangeNotifierProvider<AppProvider>.value(value: provider),
      ],
      child: Builder(
        builder: (context) => MaterialApp(
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          theme: ThemeData(brightness: Brightness.light, useMaterial3: true),
          home: home,
        ),
      ),
    ),
  );
}

void _assertClean(WidgetTester tester, String label) {
  final ex = tester.takeException();
  expect(ex, isNull, reason: 'Unexpected Flutter exception in $label: $ex');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    _translations = {
      for (final code in ['en', 'ms', 'zh'])
        code: jsonDecode(File('assets/lang/$code.json').readAsStringSync())
            as Map<String, dynamic>,
    };
    await EasyLocalization.ensureInitialized();
  });

  group('QA Pass 3: Charts & Storage resilience', () {
    testWidgets('Charts handle 0, negative, NaN, Infinity, >100% safely',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  DonutChart(
                    slices: [
                      ChartSlice(
                        value: double.nan,
                        color: Colors.green,
                        label: 'NaN',
                      ),
                      ChartSlice(
                        value: double.infinity,
                        color: Colors.blue,
                        label: 'Inf',
                      ),
                      ChartSlice(
                        value: -50,
                        color: Colors.red,
                        label: 'Neg',
                      ),
                    ],
                    centerTitle: '0%',
                    centerSubtitle: 'Net',
                  ),
                  SemiCircleGaugeChart(
                    dsrPct: double.nan,
                    statusLabel: 'Safe',
                    statusColor: Colors.green,
                  ),
                  SemiCircleGaugeChart(
                    dsrPct: 185.4,
                    statusLabel: 'High',
                    statusColor: Colors.red,
                  ),
                  StackedRatioBar(
                    firstRatio: double.nan,
                    firstColor: Colors.green,
                    secondColor: Colors.orange,
                  ),
                  StackedRatioBar(
                    firstRatio: double.infinity,
                    firstColor: Colors.green,
                    secondColor: Colors.orange,
                  ),
                  StackedRatioBar(
                    firstRatio: -0.5,
                    firstColor: Colors.green,
                    secondColor: Colors.orange,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('0.0%'), findsOneWidget);
      expect(find.text('185.4%'), findsOneWidget);
      _assertClean(tester, 'Charts NaN/Infinity/negative');
    });

    test('ScenarioStorage skips malformed items and survives corrupt JSON',
        () async {
      final storage = ScenarioStorage();

      // Corrupt raw JSON
      SharedPreferences.setMockInitialValues({
        'paysnap_saved_scenarios_v1': '{not-valid-json',
      });
      expect(await storage.loadAll(), isEmpty);

      // Non-list JSON
      SharedPreferences.setMockInitialValues({
        'paysnap_saved_scenarios_v1': '{"hello":"world"}',
      });
      expect(await storage.loadAll(), isEmpty);

      // Mixed healthy + malformed scenario items
      final healthy = SavedScenario(
        id: 'ok-1',
        title: 'Healthy Offer',
        kind: ScenarioKind.salary,
        createdAt: DateTime(2026, 1, 1),
        primaryValue: 4500,
        secondaryValue: 5200,
        tertiaryValue: 700,
        quaternaryValue: 780,
        details: const {'Gross': 'RM 5,200'},
      );
      SharedPreferences.setMockInitialValues({
        'paysnap_saved_scenarios_v1': jsonEncode([
          'not-a-map',
          {'id': 'bad-nan', 'primaryValue': 'NaN'},
          healthy.toJson(),
        ]),
      });
      final loaded = await storage.loadAll();
      expect(loaded.length, 1);
      expect(loaded.first.id, 'ok-1');
    });
  });

  group('QA Pass 3: l10n key & placeholder integrity', () {
    test('en/ms/zh share identical keys and {placeholders}, no missing .tr()',
        () {
      final enKeys = _translations['en']!.keys.toSet();
      final msKeys = _translations['ms']!.keys.toSet();
      final zhKeys = _translations['zh']!.keys.toSet();

      expect(msKeys, enKeys, reason: 'ms.json keys diverge from en.json');
      expect(zhKeys, enKeys, reason: 'zh.json keys diverge from en.json');

      final placeholderRe = RegExp(r'\{[a-zA-Z0-9_]+\}');
      for (final key in enKeys) {
        final enPh = placeholderRe
            .allMatches(_translations['en']![key] as String)
            .map((m) => m.group(0))
            .toSet();
        final msPh = placeholderRe
            .allMatches(_translations['ms']![key] as String)
            .map((m) => m.group(0))
            .toSet();
        final zhPh = placeholderRe
            .allMatches(_translations['zh']![key] as String)
            .map((m) => m.group(0))
            .toSet();
        expect(msPh, enPh, reason: 'Placeholder mismatch in ms.json key: $key');
        expect(zhPh, enPh, reason: 'Placeholder mismatch in zh.json key: $key');
      }

      // Scan lib/ for literal string keys followed by .tr(
      final trCallRe = RegExp(r"'([a-zA-Z0-9_]+)'\.tr\(");
      final missing = <String>{};
      for (final entity in Directory('lib').listSync(recursive: true)) {
        if (entity is! File || !entity.path.endsWith('.dart')) continue;
        final content = entity.readAsStringSync();
        for (final m in trCallRe.allMatches(content)) {
          final k = m.group(1)!;
          if (!enKeys.contains(k)) missing.add(k);
        }
      }
      expect(missing, isEmpty, reason: 'Missing l10n keys referenced: $missing');
    });
  });

  group('QA Pass 3: HomeShell dialogs & MS/ZH narrow-screen flows', () {
    testWidgets('Quick Tool Finder empty state, Valid Restore JSON & Reset All',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final provider = AppProvider();
      provider.updateSalary(const SalaryInput(monthlyGross: 9200));
      final backupJson = provider.exportBackupJson();
      provider.updateSalary(const SalaryInput(monthlyGross: 3000));

      await tester.pumpWidget(
        _wrap(home: const HomeShell(), provider: provider),
      );
      await tester.pumpAndSettle();

      // 1. Search non-matching query -> empty state cleanly
      await tester.tap(find.byIcon(Icons.search_rounded).first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'zzzz_nonexistent');
      await tester.pumpAndSettle();
      _assertClean(tester, 'Quick Tool Finder empty query');
      await tester.tap(find.byIcon(Icons.close_rounded).first);
      await tester.pumpAndSettle();

      // 2. Restore valid JSON backup -> salary returns to 9200
      await tester.tap(find.byIcon(Icons.translate_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore Backup (JSON)'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, backupJson);
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(provider.salaryInput.monthlyGross, 9200);
      _assertClean(tester, 'Restore valid JSON backup');

      // 3. Reset All Inputs -> resets salary back to default 5000 & loan to 500000
      await tester.tap(find.byIcon(Icons.translate_rounded).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset All Inputs'));
      await tester.pumpAndSettle();
      // Confirm button in AlertDialog
      await tester.tap(find.widgetWithText(ElevatedButton, 'Reset All Inputs'));
      await tester.pumpAndSettle();
      expect(provider.salaryInput.monthlyGross, 5000);
      expect(provider.homeLoanInput.price, 500000);
      expect(provider.dsrInput.netMonthlyIncome, 4200);
      _assertClean(tester, 'Reset All Inputs confirm');

      provider.dispose();
    });

    testWidgets('MS & ZH modals render with zero overflow at 360px',
        (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final sal = PayCalculator.calculateSalary(
        const SalaryInput(monthlyGross: 6500),
      );
      final dsr = PayCalculator.calculateDsr(
        const DsrInput(netMonthlyIncome: 5200, carLoan: 800),
      );
      final loan = PayCalculator.calculateLoan(
        const LoanInput(
          type: LoanType.homeLoan,
          price: 500000,
          downPaymentValue: 10,
          annualRatePct: 4.2,
          tenureYears: 35,
        ),
      );

      final aff = PayCalculator.evaluateCarAffordability(
        carLoan: loan,
        salary: sal,
      );

      for (final loc in [const Locale('ms'), const Locale('zh')]) {
        final p = AppProvider();
        await tester.pumpWidget(
          _wrap(
            locale: loc,
            provider: p,
            home: Builder(
              builder: (ctx) => Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    children: [
                      ShareSummaryCard(
                        salary: sal,
                        dsr: dsr,
                        activeLoan: loan,
                        carAffordability: aff,
                      ),
                      TextButton(
                        onPressed: () => showUnlockSheet(
                          ctx,
                          reason: UnlockReason.proUpgrade,
                        ),
                        child: const Text('open_unlock'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        _assertClean(tester, 'ShareSummaryCard ${loc.languageCode} 360px');

        await tester.tap(find.text('open_unlock'));
        await tester.pumpAndSettle();
        _assertClean(tester, 'UnlockSheet ${loc.languageCode} 360px');
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        p.dispose();
      }
    });
  });
}
