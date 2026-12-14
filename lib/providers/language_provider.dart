import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider extends ChangeNotifier {
  static const String _prefLanguageKey = 'hemeroteca_language_code';

  String? _languageCode;
  String? get languageCode => _languageCode;

  Locale? get locale {
    if (_languageCode == null || _languageCode!.isEmpty) return null;
    return Locale(_languageCode!);
  }

  Future<void> loadSavedLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefLanguageKey)?.trim();
    _languageCode = (saved == null || saved.isEmpty) ? null : saved;
    notifyListeners();
  }

  Future<void> setLanguage(String? code) async {
    final prefs = await SharedPreferences.getInstance();
    if (code == null || code.isEmpty) {
      _languageCode = null;
      await prefs.remove(_prefLanguageKey);
    } else {
      _languageCode = code;
      await prefs.setString(_prefLanguageKey, code);
    }
    notifyListeners();
  }
}
