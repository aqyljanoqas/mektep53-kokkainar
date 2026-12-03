import 'dart:convert';

import 'package:flutter/services.dart';

import '../logic/models.dart';

/// Телефонның басты экранындағы виджетке кестені жібереді (Android, Kotlin жағы: LessonWidget).
class HomeWidget {
  static const _channel = MethodChannel('kz.kokkainar.mektep53/widget');

  static String payload(SchoolData d, String shift) => jsonEncode({
        'shift': '$shift-ауысым',
        'bells': [
          for (final b in d.bellsFor(shift)) [b.start, b.end],
        ],
        'days': d.schoolDays.toList()..sort(),
        'holidays': [
          for (final h in d.holidays)
            [
              '${h.from.year}-${h.from.month}-${h.from.day}',
              '${h.to.year}-${h.to.month}-${h.to.day}',
              h.name,
            ],
        ],
      });

  static Future<void> push(SchoolData d, String shift) async {
    try {
      await _channel.invokeMethod('update', {'json': payload(d, shift)});
    } catch (_) {
      // Виджет жоқ платформа (тест) — елемеуге болады.
    }
  }
}
