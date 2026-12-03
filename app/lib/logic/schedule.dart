/// «Қазір қай сабақ, қоңырауға дейін қанша» — фойе экранындағы есептің көшірмесі.
library;

import 'kz.dart';
import 'models.dart';

enum Phase { holiday, weekend, none, before, lesson, pause, after }

enum LessonState { past, now, next, future }

class DayStatus {
  final Phase phase;

  /// lesson — қазіргі сабақ; before/pause — басталатын сабақ (1-ден бастап).
  final int? lesson;

  /// Келесі қоңырауға дейін.
  final Duration left;

  /// Қоңырауға дейінгі аралықтың қанша бөлігі өтті (0..1).
  final double progress;

  /// Келесі қоңырау (түн ортасынан бергі минут).
  final int? bellAt;
  final String? holidayName;
  final String goodbye;
  final List<LessonState> states;

  const DayStatus({
    required this.phase,
    this.lesson,
    this.left = Duration.zero,
    this.progress = 0,
    this.bellAt,
    this.holidayName,
    this.goodbye = '',
    this.states = const [],
  });

  bool get counting => phase == Phase.before || phase == Phase.lesson || phase == Phase.pause;
}

DateTime _at(DateTime day, int minutes) => DateTime(day.year, day.month, day.day).add(Duration(minutes: minutes));

String? holidayOn(DateTime day, List<Holiday> holidays) {
  for (final h in holidays) {
    if (h.contains(day)) return h.name;
  }
  return null;
}

bool isSchoolDay(DateTime day, Set<int> schoolDays, List<Holiday> holidays) =>
    schoolDays.contains(day.weekday) && holidayOn(day, holidays) == null;

DateTime? nextSchoolDay(DateTime today, Set<int> schoolDays, List<Holiday> holidays) {
  var d = dateOnly(today);
  for (var i = 0; i < 400; i++) {
    d = DateTime(d.year, d.month, d.day + 1);
    if (isSchoolDay(d, schoolDays, holidays)) return d;
  }
  return null;
}

String goodbye(DateTime today, DateTime? next) {
  if (next == null) return 'Сау болыңыздар!';
  final delta = dayDiff(today, next);
  if (delta == 1) return 'Ертең кездескенше!';
  if (delta <= 6) return '${weekdaysLoc[next.weekday - 1]} кездескенше!';
  return '${next.day} ${monthsLoc[next.month - 1]} кездескенше!';
}

List<LessonState> _states(DateTime now, List<Bell> bells, {int? current, int? upcoming}) => [
      for (var i = 0; i < bells.length; i++)
        if (i + 1 == current)
          LessonState.now
        else if (i + 1 == upcoming)
          LessonState.next
        else if (!_at(now, bells[i].end).isAfter(now))
          LessonState.past
        else
          LessonState.future,
    ];

double _part(DateTime from, DateTime now, DateTime to) {
  final total = to.difference(from).inMilliseconds;
  if (total <= 0) return 1;
  return (now.difference(from).inMilliseconds / total).clamp(0.0, 1.0).toDouble();
}

/// Бір ауысымның бүгінгі күйі.
DayStatus dayStatus(DateTime now, List<Bell> bells,
    {required Set<int> schoolDays, List<Holiday> holidays = const []}) {
  final bye = goodbye(now, nextSchoolDay(now, schoolDays, holidays));
  final hol = holidayOn(now, holidays);
  if (hol != null) return DayStatus(phase: Phase.holiday, holidayName: hol, goodbye: bye);
  if (!schoolDays.contains(now.weekday)) return DayStatus(phase: Phase.weekend, goodbye: bye);
  if (bells.isEmpty) return const DayStatus(phase: Phase.none);

  final first = _at(now, bells.first.start);
  if (now.isBefore(first)) {
    return DayStatus(
      phase: Phase.before,
      lesson: 1,
      left: first.difference(now),
      progress: _part(first.subtract(const Duration(minutes: 30)), now, first),
      bellAt: bells.first.start,
      states: _states(now, bells, upcoming: 1),
    );
  }
  for (var i = 0; i < bells.length; i++) {
    final start = _at(now, bells[i].start), end = _at(now, bells[i].end);
    if (!now.isBefore(start) && now.isBefore(end)) {
      return DayStatus(
        phase: Phase.lesson,
        lesson: i + 1,
        left: end.difference(now),
        progress: _part(start, now, end),
        bellAt: bells[i].end,
        states: _states(now, bells, current: i + 1, upcoming: i + 2),
      );
    }
    if (now.isBefore(start)) {
      final prev = _at(now, bells[i - 1].end);
      return DayStatus(
        phase: Phase.pause,
        lesson: i + 1,
        left: start.difference(now),
        progress: _part(prev, now, start),
        bellAt: bells[i].start,
        states: _states(now, bells, upcoming: i + 1),
      );
    }
  }
  return DayStatus(phase: Phase.after, goodbye: bye, states: _states(now, bells));
}

/// Әлі өтпеген мерекелер, жақынынан бастап.
List<Holiday> upcomingHolidays(DateTime now, List<Holiday> holidays) {
  final today = dateOnly(now);
  return holidays.where((h) => !h.to.isBefore(today)).toList()..sort((a, b) => a.from.compareTo(b.from));
}

int daysUntil(DateTime now, DateTime day) {
  final d = dayDiff(now, day);
  return d < 0 ? 0 : d;
}
