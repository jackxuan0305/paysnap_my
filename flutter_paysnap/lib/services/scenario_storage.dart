import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:paysnap_my/models/calc_models.dart';

/// Pure local persistence for saved comparison scenarios (no backend/SQLite needed).
class ScenarioStorage {
  static const _key = 'paysnap_saved_scenarios_v1';

  Future<List<SavedScenario>> loadAll() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      final results = <SavedScenario>[];
      for (final item in decoded) {
        if (item is Map<String, dynamic>) {
          try {
            results.add(SavedScenario.fromJson(item));
          } catch (_) {
            // Skip malformed item without dropping healthy saved scenarios.
          }
        }
      }
      return results;
    } catch (_) {
      return [];
    }
  }

  Future<void> saveAll(List<SavedScenario> scenarios) async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(scenarios.map((e) => e.toJson()).toList());
    await prefs.setString(_key, encoded);
  }
}
