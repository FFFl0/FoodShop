import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/plan.dart';
import '../models/recipe.dart';

class Settings {
  static const _kCity = 'city';
  static const _kAutoUpdate = 'auto_update';
  static const _kInterval = 'update_interval_days';
  static const _kWifiOnly = 'wifi_only';
  static const _kLastRequest = 'last_request';

  final SharedPreferences _prefs;
  Settings(this._prefs);

  static Future<Settings> load() async => Settings(await SharedPreferences.getInstance());

  String get cityId => _prefs.getString(_kCity) ?? 'msk';
  set cityId(String v) => _prefs.setString(_kCity, v);

  bool get autoUpdate => _prefs.getBool(_kAutoUpdate) ?? true;
  set autoUpdate(bool v) => _prefs.setBool(_kAutoUpdate, v);

  /// How often to refresh prices from the sites (days).
  int get intervalDays => _prefs.getInt(_kInterval) ?? 3;
  set intervalDays(int v) => _prefs.setInt(_kInterval, v);

  bool get wifiOnly => _prefs.getBool(_kWifiOnly) ?? true;
  set wifiOnly(bool v) => _prefs.setBool(_kWifiOnly, v);

  PlanRequest get lastRequest {
    final raw = _prefs.getString(_kLastRequest);
    if (raw != null) {
      try {
        return PlanRequest.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      } catch (_) {}
    }
    return const PlanRequest(
      budget: 5000,
      people: 2,
      days: 7,
      meals: {MealType.breakfast, MealType.lunch, MealType.dinner},
    );
  }

  set lastRequest(PlanRequest r) => _prefs.setString(_kLastRequest, jsonEncode(r.toJson()));
}
