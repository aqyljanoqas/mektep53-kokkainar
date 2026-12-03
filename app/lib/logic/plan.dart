/// Алдағы хабарламалардың тізімі (қашан, не деп). Телефонға қою — services/notifications.dart.
library;

import 'kz.dart';
import 'models.dart';
import 'schedule.dart';

class PlannedNote {
  final int id;
  final DateTime at;
  final String title;
  final String body;
  final bool holiday;
  const PlannedNote(this.id, this.at, this.title, this.body, {this.holiday = false});
}

const bellLead = Duration(minutes: 5);

List<PlannedNote> planNotes(
  DateTime now,
  SchoolData data, {
  required String shift,
  required bool bells,
  required bool holidays,
  int days = 7,
}) {
  final out = <PlannedNote>[];
  final today = dateOnly(now);
  if (bells) {
    final list = data.bellsFor(shift);
    for (var i = 0; i < days; i++) {
      final day = DateTime(today.year, today.month, today.day + i);
      if (!isSchoolDay(day, data.schoolDays, data.holidays)) continue;
      for (var n = 0; n < list.length; n++) {
        final at = day.add(Duration(minutes: list[n].end)).subtract(bellLead);
        if (!at.isAfter(now)) continue;
        out.add(PlannedNote(
          1000 + i * 20 + n,
          at,
          '5 минуттан кейін қоңырау',
          '${n + 1}-сабақ аяқталады · қоңырау ${list[n].endText}',
        ));
      }
    }
  }
  if (holidays) {
    final up = upcomingHolidays(now, data.holidays);
    for (var i = 0; i < up.length && i < 20; i++) {
      final h = up[i];
      final eve = DateTime(h.from.year, h.from.month, h.from.day - 1, 19);
      if (!eve.isAfter(now) || dayDiff(now, eve) > 60) continue;
      out.add(PlannedNote(2000 + i, eve, 'Ертең сабақ жоқ', '${h.name} · ${kzRange(h.from, h.to)}', holiday: true));
    }
  }
  return out;
}
