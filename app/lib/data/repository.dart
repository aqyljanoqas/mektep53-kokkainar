import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../logic/models.dart';

/// Деректер IT-бот жариялайтын репозиторийден алынады.
const rawBase = 'https://raw.githubusercontent.com/aqyljanoqas/mektep53-kokkainar/main/docs/';
const pagesBase = 'https://aqyljanoqas.github.io/mektep53-kokkainar/';

class Repository {
  static const _cacheKey = 'data_json';

  /// Соңғы сақталған деректер; ештеңе болмаса — қосымшаның ішіндегі кесте.
  Future<SchoolData> cached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw != null) return SchoolData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      // Бұзылған кэш — бастапқы кестеге көшеміз.
    }
    final raw = await rootBundle.loadString('assets/default_data.json');
    return SchoolData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  /// Интернеттен жаңарту. Сәтсіз болса — null (ескі деректер қала береді).
  Future<SchoolData?> refresh() async {
    final stamp = DateTime.now().millisecondsSinceEpoch ~/ 60000;
    for (final base in [rawBase, pagesBase]) {
      try {
        final r = await http.get(Uri.parse('${base}data.json?t=$stamp')).timeout(const Duration(seconds: 12));
        if (r.statusCode != 200) continue;
        final body = utf8.decode(r.bodyBytes);
        final json = jsonDecode(body);
        if (json is! Map<String, dynamic>) continue;
        final data = SchoolData.fromJson(json);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, body);
        return data;
      } catch (_) {
        continue;
      }
    }
    return null;
  }

  static String photoUrl(String photo) => '$rawBase$photo';
}
