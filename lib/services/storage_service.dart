import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/stanza_locale.dart';

class StorageService {
  static const _key = 'stanza_locale_v1';

  Future<StanzaLocale?> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return null;
    try {
      return StanzaLocale.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> save(StanzaLocale stanza) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(stanza.toJson()));
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
  }
}