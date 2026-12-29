import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/career_state.dart';

class SaveService {
  static const String _careerKey = 'distrital_fc_career_v1';

  Future<bool> hasSavedCareer() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.containsKey(_careerKey);
  }

  Future<void> saveCareer(CareerState state) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_careerKey, jsonEncode(state.toJson()));
  }

  Future<CareerState?> loadCareer() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_careerKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return CareerState.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteCareer() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_careerKey);
  }
}
