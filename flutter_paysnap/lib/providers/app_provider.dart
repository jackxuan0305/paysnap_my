import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paysnap_my/core/config.dart';
import 'package:paysnap_my/models/calc_models.dart';
import 'package:paysnap_my/services/draft_storage.dart';
import 'package:paysnap_my/services/pay_calculator.dart';
import 'package:paysnap_my/services/scenario_storage.dart';

class AppProvider extends ChangeNotifier {
  final ScenarioStorage _storage;
  final DraftStorage _draftStorage;

  AppProvider({ScenarioStorage? storage, DraftStorage? draftStorage})
      : _storage = storage ?? ScenarioStorage(),
        _draftStorage = draftStorage ?? DraftStorage() {
    _recomputeAll();
  }

  int _draftMutationEpoch = 0;
  Timer? _draftSaveTimer;
  int _salarySyncRevision = 0;
  int get salarySyncRevision => _salarySyncRevision;
  int _loanSyncRevision = 0;
  int get loanSyncRevision => _loanSyncRevision;

  int _currentTab = 0;
  int get currentTab => _currentTab;

  // Tab 1: Salary (supports Gross -> Net and reverse Net -> Gross!)
  SalaryCalcMode _salaryMode = SalaryCalcMode.grossToNet;
  double _targetNetSalary = 5000;
  SalaryInput _salaryInput = const SalaryInput();
  late SalaryResult _salaryResult;
  SalaryCalcMode get salaryMode => _salaryMode;
  double get targetNetSalary => _targetNetSalary;
  SalaryInput get salaryInput => _salaryInput;
  SalaryResult get salaryResult => _salaryResult;

  // Tab 2: DSR
  DsrInput _dsrInput = const DsrInput(
    netMonthlyIncome: 4200,
    carLoan: 750,
    ptptn: 200,
    creditCardBalance: 2000,
  );
  late DsrResult _dsrResult;
  DsrInput get dsrInput => _dsrInput;
  DsrResult get dsrResult => _dsrResult;
  int _dsrSyncRevision = 0;
  int get dsrSyncRevision => _dsrSyncRevision;
  bool _dsrSyncedFromSalary = false;
  bool get dsrSyncedFromSalary => _dsrSyncedFromSalary;

  // Tab 3: Loan (separate state preserved per toggle!)
  LoanType _activeLoanType = LoanType.homeLoan;
  LoanType get activeLoanType => _activeLoanType;

  LoanInput _homeLoanInput = const LoanInput(
    type: LoanType.homeLoan,
    price: 500000,
    downPaymentMode: DownPaymentMode.percent,
    downPaymentValue: 10,
    annualRatePct: 4.2,
    tenureYears: 35,
  );
  late LoanResult _homeLoanResult;

  LoanInput _carLoanInput = const LoanInput(
    type: LoanType.carLoan,
    price: 90000,
    downPaymentMode: DownPaymentMode.percent,
    downPaymentValue: 10,
    annualRatePct: 2.9,
    tenureYears: 9,
  );
  late LoanResult _carLoanResult;

  LoanInput get homeLoanInput => _homeLoanInput;
  LoanResult get homeLoanResult => _homeLoanResult;
  LoanInput get carLoanInput => _carLoanInput;
  LoanResult get carLoanResult => _carLoanResult;
  LoanResult get activeLoanResult =>
      _activeLoanType == LoanType.homeLoan ? _homeLoanResult : _carLoanResult;
  CarAffordabilityCheck get carAffordability =>
      PayCalculator.evaluateCarAffordability(
        carLoan: _carLoanResult,
        salary: _salaryResult,
      );

  // Tab 4: Saved scenarios for comparison
  List<SavedScenario> _scenarios = [];
  int _scenariosMutationEpoch = 0;
  int _scenarioSeq = 0;
  Future<void> _saveQueue = Future.value();
  List<SavedScenario> get scenarios => List.unmodifiable(_scenarios);

  // Rewarded ad temporary pass (allows 1 PDF export or extra compare slot in session)
  bool _hasOneTimeExportPass = false;
  bool get hasOneTimeExportPass => _hasOneTimeExportPass;

  // Rewarded ad 24-hour ad-free pass (pauses banner & interstitials)
  static const String _adFreeUntilKey = 'paysnap_ad_free_until_ms';
  DateTime? _adFreeUntil;
  int _adFreeMutationEpoch = 0;
  bool _disposed = false;
  DateTime? get adFreeUntil => _adFreeUntil;

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  bool isAdFreePassActive({DateTime? now}) {
    final until = _adFreeUntil;
    if (until == null) return false;
    return (now ?? DateTime.now()).isBefore(until);
  }

  Duration adFreeRemaining({DateTime? now}) {
    final until = _adFreeUntil;
    if (until == null) return Duration.zero;
    final diff = until.difference(now ?? DateTime.now());
    return diff.isNegative ? Duration.zero : diff;
  }

  Future<void> loadAdFreePass() async {
    final epochBefore = _adFreeMutationEpoch;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_disposed || epochBefore != _adFreeMutationEpoch) return;
      final ms = prefs.getInt(_adFreeUntilKey);
      _adFreeUntil = ms != null ? DateTime.fromMillisecondsSinceEpoch(ms) : null;
      _safeNotify();
    } catch (_) {
      // Keep in-memory state if preferences read fails.
    }
  }

  Future<void> grantAdFreePass({
    Duration duration = AppConfig.adFreePassDuration,
    DateTime? now,
  }) async {
    _adFreeMutationEpoch += 1;
    final expiry = (now ?? DateTime.now()).add(duration);
    _adFreeUntil = expiry;
    _safeNotify();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_adFreeUntilKey, expiry.millisecondsSinceEpoch);
    } catch (_) {
      // Keep in-memory pass active for current session.
    }
  }

  void _recomputeSalary() {
    if (_salaryMode == SalaryCalcMode.grossToNet) {
      _salaryResult = PayCalculator.calculateSalary(_salaryInput);
    } else {
      _salaryResult = PayCalculator.solveGrossFromNet(
        targetNetMonthly: _targetNetSalary,
        baseInput: _salaryInput,
      );
    }
  }

  void _recomputeAll() {
    _recomputeSalary();
    _dsrResult = PayCalculator.calculateDsr(_dsrInput);
    _homeLoanResult = PayCalculator.calculateLoan(_homeLoanInput);
    _carLoanResult = PayCalculator.calculateLoan(_carLoanInput);
  }

  void _scheduleDraftSave() {
    _draftMutationEpoch += 1;
    _draftSaveTimer?.cancel();
    final snapshot = _buildDraftSnapshot();
    _draftSaveTimer = Timer(const Duration(milliseconds: 300), () {
      _draftStorage.save(snapshot).catchError((Object e) {
        debugPrint('[PaySnap][Draft] save failed: $e');
      });
    });
  }

  Map<String, dynamic> _buildDraftSnapshot() => {
        'currentTab': _currentTab,
        'salaryMode': _salaryMode.name,
        'targetNetSalary': _targetNetSalary,
        'salaryInput': DraftStorage.salaryToJson(_salaryInput),
        'dsrInput': DraftStorage.dsrToJson(_dsrInput),
        'activeLoanType': _activeLoanType.name,
        'homeLoanInput': DraftStorage.loanToJson(_homeLoanInput),
        'carLoanInput': DraftStorage.loanToJson(_carLoanInput),
      };

  Future<void> loadDraft() async {
    if (_draftMutationEpoch != 0) return;
    final epochBefore = _draftMutationEpoch;
    final data = await _draftStorage.load();
    if (_disposed || data == null || epochBefore != _draftMutationEpoch) return;
    try {
      final tab = data['currentTab'];
      if (tab is num && tab.toDouble().isFinite) {
        _currentTab = tab.round().clamp(0, 3);
      }
      final modeStr = data['salaryMode'];
      if (modeStr == SalaryCalcMode.netToGross.name) {
        _salaryMode = SalaryCalcMode.netToGross;
      } else if (modeStr == SalaryCalcMode.grossToNet.name) {
        _salaryMode = SalaryCalcMode.grossToNet;
      }
      final tNet = data['targetNetSalary'];
      if (tNet is num && tNet.toDouble().isFinite && tNet >= 0) {
        _targetNetSalary = tNet.toDouble();
      }
      if (data['salaryInput'] is Map<String, dynamic>) {
        _salaryInput =
            DraftStorage.salaryFromJson(data['salaryInput'] as Map<String, dynamic>);
      }
      if (data['dsrInput'] is Map<String, dynamic>) {
        _dsrInput =
            DraftStorage.dsrFromJson(data['dsrInput'] as Map<String, dynamic>);
      }
      final loanStr = data['activeLoanType'];
      if (loanStr == LoanType.carLoan.name) {
        _activeLoanType = LoanType.carLoan;
      } else if (loanStr == LoanType.homeLoan.name) {
        _activeLoanType = LoanType.homeLoan;
      }
      if (data['homeLoanInput'] is Map<String, dynamic>) {
        _homeLoanInput = DraftStorage.loanFromJson(
          data['homeLoanInput'] as Map<String, dynamic>,
          fallbackType: LoanType.homeLoan,
        );
      }
      if (data['carLoanInput'] is Map<String, dynamic>) {
        _carLoanInput = DraftStorage.loanFromJson(
          data['carLoanInput'] as Map<String, dynamic>,
          fallbackType: LoanType.carLoan,
        );
      }
      _recomputeAll();
      _salarySyncRevision += 1;
      _dsrSyncRevision += 1;
      _loanSyncRevision += 1;
      _safeNotify();
    } catch (e) {
      debugPrint('[PaySnap][Draft] load parse failed: $e');
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _draftSaveTimer?.cancel();
    super.dispose();
  }

  Future<void> loadSavedScenarios() async {
    final epochBefore = _scenariosMutationEpoch;
    final loaded = await _storage.loadAll();
    if (_disposed || epochBefore != _scenariosMutationEpoch) return;
    _scenarios = loaded;
    _safeNotify();
  }

  void setTab(int index) {
    if (_currentTab == index) return;
    _currentTab = index.clamp(0, 3);
    _scheduleDraftSave();
    notifyListeners();
  }

  void setSalaryMode(SalaryCalcMode mode) {
    if (_salaryMode == mode) return;
    _salaryMode = mode;
    if (mode == SalaryCalcMode.netToGross && _salaryResult.netMonthly > 0) {
      _targetNetSalary = _salaryResult.netMonthly.roundToDouble();
    } else if (mode == SalaryCalcMode.grossToNet) {
      _salaryInput = _salaryInput.copyWith(
        monthlyGross: _salaryResult.grossMonthly,
        monthlyBonusOrAllowance: 0,
      );
    }
    _recomputeSalary();
    _scheduleDraftSave();
    notifyListeners();
  }

  void updateTargetNetSalary(double netMonthly) {
    _targetNetSalary = netMonthly < 0 ? 0 : netMonthly;
    _recomputeSalary();
    _scheduleDraftSave();
    notifyListeners();
  }

  void updateSalary(SalaryInput next) {
    final yearChanged = next.taxYear != _salaryInput.taxYear;
    _salaryInput = next;
    _recomputeSalary();
    if (yearChanged) {
      final y = next.taxYear >= 2027 ? 2027 : 2026;
      _homeLoanInput = _homeLoanInput.copyWith(taxYear: y);
      _carLoanInput = _carLoanInput.copyWith(taxYear: y);
      _homeLoanResult = PayCalculator.calculateLoan(_homeLoanInput);
      _carLoanResult = PayCalculator.calculateLoan(_carLoanInput);
    }
    _scheduleDraftSave();
    notifyListeners();
  }

  /// Switches the active Malaysia tax year (2026 or 2027) across Salary & Loans.
  void setTaxYear(int year) {
    final normalized = year >= 2027 ? 2027 : 2026;
    if (_salaryInput.taxYear == normalized &&
        _homeLoanInput.taxYear == normalized &&
        _carLoanInput.taxYear == normalized) {
      return;
    }
    _salaryInput = _salaryInput.copyWith(taxYear: normalized);
    _homeLoanInput = _homeLoanInput.copyWith(taxYear: normalized);
    _carLoanInput = _carLoanInput.copyWith(taxYear: normalized);
    _recomputeAll();
    _scheduleDraftSave();
    notifyListeners();
  }

  /// Core handoff CTA from Tab 1 -> Tab 2:
  /// copies Net Monthly Salary straight into DSR Check and switches tabs.
  void sendNetSalaryToDsr() {
    _dsrInput = _dsrInput.copyWith(netMonthlyIncome: _salaryResult.netMonthly);
    _dsrResult = PayCalculator.calculateDsr(_dsrInput);
    _dsrSyncedFromSalary = true;
    _dsrSyncRevision += 1;
    _currentTab = 1;
    _scheduleDraftSave();
    notifyListeners();
  }

  void updateDsr(DsrInput next) {
    _dsrInput = next;
    _dsrResult = PayCalculator.calculateDsr(_dsrInput);
    _scheduleDraftSave();
    notifyListeners();
  }

  /// Applies a loan instalment from Tab 3 to Tab 2 and bumps sync revision
  /// so mounted DsrTab text controllers update immediately.
  void applyLoanToDsr(LoanResult loan) {
    _dsrInput = loan.type == LoanType.homeLoan
        ? _dsrInput.copyWith(housingLoan: loan.monthlyPayment)
        : _dsrInput.copyWith(carLoan: loan.monthlyPayment);
    _dsrResult = PayCalculator.calculateDsr(_dsrInput);
    _dsrSyncedFromSalary = false;
    _dsrSyncRevision += 1;
    _scheduleDraftSave();
    notifyListeners();
  }

  void setLoanType(LoanType type) {
    if (_activeLoanType == type) return;
    _activeLoanType = type;
    _scheduleDraftSave();
    notifyListeners();
  }

  void updateHomeLoan(LoanInput next) {
    _homeLoanInput = next;
    _homeLoanResult = PayCalculator.calculateLoan(_homeLoanInput);
    _scheduleDraftSave();
    notifyListeners();
  }

  void updateCarLoan(LoanInput next) {
    _carLoanInput = next;
    _carLoanResult = PayCalculator.calculateLoan(_carLoanInput);
    _scheduleDraftSave();
    notifyListeners();
  }

  void grantOneTimeExportPass() {
    _hasOneTimeExportPass = true;
    notifyListeners();
  }

  void consumeOneTimeExportPass() {
    if (!_hasOneTimeExportPass) return;
    _hasOneTimeExportPass = false;
    notifyListeners();
  }

  /// Exports current calculator drafts & saved scenarios as a local JSON backup string.
  String exportBackupJson() {
    return const JsonEncoder.withIndent('  ').convert({
      'app': 'PaySnap MY',
      'version': 1,
      'exportedAt': DateTime.now().toIso8601String(),
      'draft': _buildDraftSnapshot(),
      'scenarios': _scenarios.map((s) => s.toJson()).toList(),
    });
  }

  /// Restores drafts & saved scenarios from a JSON backup string.
  /// Returns true on success, false if JSON is invalid.
  Future<bool> importBackupJson(String raw) async {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return false;

      // Stage all parsed updates before mutating state so malformed backups fail atomically.
      SalaryInput? nextSalary;
      SalaryCalcMode? nextSalaryMode;
      double? nextTargetNet;
      DsrInput? nextDsr;
      LoanInput? nextHome;
      LoanInput? nextCar;
      LoanType? nextLoanType;
      var hasDraft = false;

      final draft = decoded['draft'];
      if (draft is Map<String, dynamic>) {
        hasDraft = true;
        if (draft['salaryInput'] is Map) {
          nextSalary = DraftStorage.salaryFromJson(
            Map<String, dynamic>.from(draft['salaryInput'] as Map),
          );
        }
        if (draft['salaryMode'] is String) {
          nextSalaryMode = SalaryCalcMode.values.firstWhere(
            (m) => m.name == draft['salaryMode'],
            orElse: () => SalaryCalcMode.grossToNet,
          );
        }
        final tn = draft['targetNetSalary'];
        if (tn is num && tn.toDouble().isFinite && tn > 0) {
          nextTargetNet = tn.toDouble();
        }
        if (draft['dsrInput'] is Map) {
          nextDsr = DraftStorage.dsrFromJson(
            Map<String, dynamic>.from(draft['dsrInput'] as Map),
          );
        }
        if (draft['homeLoanInput'] is Map) {
          nextHome = DraftStorage.loanFromJson(
            Map<String, dynamic>.from(draft['homeLoanInput'] as Map),
            fallbackType: LoanType.homeLoan,
          );
        }
        if (draft['carLoanInput'] is Map) {
          nextCar = DraftStorage.loanFromJson(
            Map<String, dynamic>.from(draft['carLoanInput'] as Map),
            fallbackType: LoanType.carLoan,
          );
        }
        if (draft['activeLoanType'] is String) {
          nextLoanType = LoanType.values.firstWhere(
            (t) => t.name == draft['activeLoanType'],
            orElse: () => LoanType.homeLoan,
          );
        }
      }

      List<SavedScenario>? restoredScenarios;
      final rawScenarios = decoded['scenarios'];
      if (rawScenarios is List) {
        final restored = <SavedScenario>[];
        for (final item in rawScenarios) {
          if (item is Map) {
            restored.add(
              SavedScenario.fromJson(Map<String, dynamic>.from(item)),
            );
          }
        }
        restoredScenarios = restored;
      }

      if (hasDraft) {
        if (nextSalary != null) _salaryInput = nextSalary;
        if (nextSalaryMode != null) _salaryMode = nextSalaryMode;
        if (nextTargetNet != null) _targetNetSalary = nextTargetNet;
        if (nextDsr != null) _dsrInput = nextDsr;
        if (nextHome != null) _homeLoanInput = nextHome;
        if (nextCar != null) _carLoanInput = nextCar;
        if (nextLoanType != null) _activeLoanType = nextLoanType;
        _salarySyncRevision += 1;
        _dsrSyncRevision += 1;
        _loanSyncRevision += 1;
        _recomputeAll();
        _scheduleDraftSave();
      }
      if (restoredScenarios != null) {
        _scenariosMutationEpoch += 1;
        _scenarios = restoredScenarios;
        await _enqueueSave();
      }
      _safeNotify();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Resets all calculator inputs back to clean default Malaysian presets.
  void resetAllInputs() {
    _salaryMode = SalaryCalcMode.grossToNet;
    _targetNetSalary = 5000;
    _salaryInput = const SalaryInput();
    _dsrInput = const DsrInput(
      netMonthlyIncome: 4200,
      carLoan: 750,
      ptptn: 200,
      creditCardBalance: 2000,
    );
    _activeLoanType = LoanType.homeLoan;
    _homeLoanInput = const LoanInput(
      type: LoanType.homeLoan,
      price: 500000,
      downPaymentMode: DownPaymentMode.percent,
      downPaymentValue: 10,
      annualRatePct: 4.2,
      tenureYears: 35,
    );
    _carLoanInput = const LoanInput(
      type: LoanType.carLoan,
      price: 90000,
      downPaymentMode: DownPaymentMode.percent,
      downPaymentValue: 10,
      annualRatePct: 2.9,
      tenureYears: 9,
    );
    _dsrSyncedFromSalary = false;
    _salarySyncRevision += 1;
    _dsrSyncRevision += 1;
    _loanSyncRevision += 1;
    _recomputeAll();
    _scheduleDraftSave();
    notifyListeners();
  }

  /// Generates a clean plain-text summary suitable for WhatsApp/Telegram clipboard sharing.
  String buildTextSummary() {
    final s = _salaryResult;
    final d = _dsrResult;
    final h = _homeLoanResult;
    final c = _carLoanResult;
    final b = StringBuffer()
      ..writeln('PaySnap MY — Summary (100% Offline)')
      ..writeln('----------------------------')
      ..writeln('Gross Salary: RM ${s.grossMonthly.toStringAsFixed(2)}/mo')
      ..writeln('Net Take-Home: RM ${s.netMonthly.toStringAsFixed(2)}/mo')
      ..writeln('  EPF (${s.epfEmployeeRatePct.toStringAsFixed(1)}%): -RM ${s.epfEmployee.toStringAsFixed(2)}')
      ..writeln('  SOCSO: -RM ${s.socsoEmployee.toStringAsFixed(2)} | EIS: -RM ${s.eisEmployee.toStringAsFixed(2)}');
    if (s.lindung24JamEmployee > 0) {
      b.writeln('  LINDUNG 24 Jam: -RM ${s.lindung24JamEmployee.toStringAsFixed(2)}');
    }
    b
      ..writeln('  Est. PCB: -RM ${s.pcbMonthly.toStringAsFixed(2)} (Eff ${s.effectiveTaxRatePct.toStringAsFixed(1)}%)')
      ..writeln('  Employer Bonus: +RM ${s.totalEmployerBonus.toStringAsFixed(2)}')
      ..writeln('----------------------------')
      ..writeln('DSR Score: ${d.dsrPct.toStringAsFixed(1)}% (Cap ${d.maxDsrThresholdPct.toStringAsFixed(0)}%)')
      ..writeln('Commitments: RM ${d.totalCommitments.toStringAsFixed(2)}/mo')
      ..writeln('Max Home Loan Est.: RM ${d.estimatedMaxHomeLoan.toStringAsFixed(0)}')
      ..writeln('----------------------------')
      ..writeln('Home Loan (${h.annualRatePct.toStringAsFixed(2)}%, ${h.tenureYears}y): RM ${h.monthlyPayment.toStringAsFixed(2)}/mo')
      ..writeln('Car Loan (${c.annualRatePct.toStringAsFixed(2)}%, ${c.tenureYears}y): RM ${c.monthlyPayment.toStringAsFixed(2)}/mo (EIR ${c.effectiveInterestRatePct.toStringAsFixed(2)}%)')
      ..writeln('Calculated locally with PaySnap MY.');
    return b.toString().trim();
  }

  Future<void> _enqueueSave() {
    final snapshot = List<SavedScenario>.from(_scenarios);
    _saveQueue = _saveQueue.then((_) async {
      try {
        await _storage.saveAll(snapshot);
      } catch (e) {
        debugPrint('[PaySnap][Storage] saveAll failed: $e');
      }
    });
    return _saveQueue;
  }

  Future<void> addScenario(SavedScenario scenario) {
    _scenariosMutationEpoch += 1;
    _scenarios = [scenario, ..._scenarios];
    notifyListeners();
    return _enqueueSave();
  }

  Future<void> removeScenario(String id) {
    _scenariosMutationEpoch += 1;
    _scenarios = _scenarios.where((s) => s.id != id).toList();
    notifyListeners();
    return _enqueueSave();
  }

  Future<void> clearScenarios() {
    _scenariosMutationEpoch += 1;
    _scenarios = [];
    notifyListeners();
    return _enqueueSave();
  }

  SavedScenario buildSalaryScenario(String title) {
    final s = _salaryResult;
    return SavedScenario(
      id: 'sal_${DateTime.now().microsecondsSinceEpoch}_${_scenarioSeq++}',
      title: title,
      kind: ScenarioKind.salary,
      createdAt: DateTime.now(),
      primaryValue: s.netMonthly,
      secondaryValue: s.grossMonthly,
      tertiaryValue: s.totalDeductions,
      quaternaryValue: s.totalEmployerBonus,
      details: {
        'EPF (${s.epfEmployeeRatePct.toStringAsFixed(1)}%)':
            'RM ${s.epfEmployee.toStringAsFixed(2)}',
        'SOCSO': 'RM ${s.socsoEmployee.toStringAsFixed(2)}',
        'EIS': 'RM ${s.eisEmployee.toStringAsFixed(2)}',
        'Est. PCB': 'RM ${s.pcbMonthly.toStringAsFixed(2)}',
        'Employer EPF': '${s.epfEmployerRatePct.toStringAsFixed(0)}%',
      },
    );
  }

  SavedScenario buildLoanScenario(String title, LoanResult loan) {
    return SavedScenario(
      id: 'loan_${DateTime.now().microsecondsSinceEpoch}_${_scenarioSeq++}',
      title: title,
      kind: loan.type == LoanType.homeLoan
          ? ScenarioKind.homeLoan
          : ScenarioKind.carLoan,
      createdAt: DateTime.now(),
      primaryValue: loan.monthlyPayment,
      secondaryValue: loan.totalInterest,
      tertiaryValue: loan.principal,
      quaternaryValue: loan.downPaymentAmount,
      details: {
        'Rate': '${loan.annualRatePct.toStringAsFixed(2)}% p.a.',
        'Tenure': '${loan.tenureYears} yrs',
        'Price': 'RM ${loan.price.toStringAsFixed(0)}',
        'Down': '${loan.downPaymentPercent.toStringAsFixed(1)}%',
      },
    );
  }
}
