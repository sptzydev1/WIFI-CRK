import 'package:shared_preferences/shared_preferences.dart';
import '../models/wifi_target.dart';

class SavedWifiService {
  static const _storageKey = 'wifi_crk_saved_profiles_v1';

  static String _keyOf(WifiTarget t) =>
      '${t.ssid.trim().toLowerCase()}|${t.bssid.trim().toLowerCase()}';

  static Future<List<WifiTarget>> loadProfiles() async {
    final prefs = await SharedPreferences.getInstance();
    final rawList = prefs.getStringList(_storageKey) ?? const [];
    final profiles = rawList
        .map((item) {
          try {
            return WifiTarget.fromJson(item);
          } catch (_) {
            return null;
          }
        })
        .whereType<WifiTarget>()
        .toList();

    profiles.sort((a, b) {
      final ta = a.connectedAt?.millisecondsSinceEpoch ?? 0;
      final tb = b.connectedAt?.millisecondsSinceEpoch ?? 0;
      return tb.compareTo(ta);
    });
    return profiles;
  }

  static Future<List<WifiTarget>> saveProfile(WifiTarget target) async {
    final current = await loadProfiles();
    final existingIndex =
        current.indexWhere((item) => _keyOf(item) == _keyOf(target));
    final existing = existingIndex >= 0 ? current[existingIndex] : null;

    final merged = target.copyWith(
      password: (target.password != null && target.password!.isNotEmpty)
          ? target.password
          : existing?.password,
      connectedAt: target.connectedAt ?? DateTime.now(),
    );

    final updated = [
      merged,
      ...current.where((item) => _keyOf(item) != _keyOf(merged)),
    ];

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _storageKey,
      updated.map((e) => e.toJson()).toList(),
    );
    return updated;
  }

  static Future<List<WifiTarget>> removeProfile(WifiTarget target) async {
    final current = await loadProfiles();
    final updated =
        current.where((item) => _keyOf(item) != _keyOf(target)).toList();

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      _storageKey,
      updated.map((e) => e.toJson()).toList(),
    );
    return updated;
  }
}
