import 'package:flutter_test/flutter_test.dart';
import 'package:mektep53/logic/models.dart';
import 'package:mektep53/logic/schedule.dart';

final shift1 = [
  Bell.parse('07:30', '08:10'),
  Bell.parse('08:15', '08:55'),
  Bell.parse('09:00', '09:40'),
];
const weekdays = {1, 2, 3, 4, 5};

// 2026-12-03 — бейсенбі
DateTime at(int h, int m, [int s = 0]) => DateTime(2026, 12, 3, h, m, s);

void main() {
  test('сабақ үстінде: қоңырауға дейінгі уақыт және күйлер', () {
    final st = dayStatus(at(8, 30), shift1, schoolDays: weekdays);
    expect(st.phase, Phase.lesson);
    expect(st.lesson, 2);
    expect(st.left, const Duration(minutes: 25));
    expect(st.progress, closeTo(15 / 40, 1e-9));
    expect(st.states, [LessonState.past, LessonState.now, LessonState.next]);
    expect(st.bellAt, 8 * 60 + 55);
  });

  test('үзіліс: келесі сабақ басталуына дейін', () {
    final st = dayStatus(at(8, 12), shift1, schoolDays: weekdays);
    expect(st.phase, Phase.pause);
    expect(st.lesson, 2);
    expect(st.left, const Duration(minutes: 3));
    expect(st.states, [LessonState.past, LessonState.next, LessonState.future]);
  });

  test('сабақ басталмай тұрып', () {
    final st = dayStatus(at(7, 10), shift1, schoolDays: weekdays);
    expect(st.phase, Phase.before);
    expect(st.lesson, 1);
    expect(st.left, const Duration(minutes: 20));
  });

  test('сабақ біткен соң — ертең кездескенше', () {
    final st = dayStatus(at(10, 0), shift1, schoolDays: weekdays);
    expect(st.phase, Phase.after);
    expect(st.goodbye, 'Ертең кездескенше!');
    expect(st.states.every((s) => s == LessonState.past), isTrue);
  });

  test('қоңырау соғылған сәтте келесі күйге өтеді', () {
    expect(dayStatus(at(8, 10), shift1, schoolDays: weekdays).phase, Phase.pause);
    expect(dayStatus(at(8, 15), shift1, schoolDays: weekdays).phase, Phase.lesson);
  });

  test('секундтар ескеріледі', () {
    final st = dayStatus(at(8, 54, 30), shift1, schoolDays: weekdays);
    expect(st.left, const Duration(seconds: 30));
  });

  test('сенбі — демалыс, дүйсенбіде кездескенше', () {
    final st = dayStatus(DateTime(2026, 12, 5, 9), shift1, schoolDays: weekdays);
    expect(st.phase, Phase.weekend);
    expect(st.goodbye, 'Дүйсенбіде кездескенше!');
  });

  test('мереке күні', () {
    final hol = [Holiday(DateTime(2026, 12, 16), DateTime(2026, 12, 18), 'Тәуелсіздік күні')];
    final st = dayStatus(DateTime(2026, 12, 16, 9), shift1, schoolDays: weekdays, holidays: hol);
    expect(st.phase, Phase.holiday);
    expect(st.holidayName, 'Тәуелсіздік күні');
    expect(st.goodbye, 'Дүйсенбіде кездескенше!'); // 16–18 желтоқсан: сәр–жұма
  });

  test('ұзақ каникулдан кейін — күні мен айы', () {
    final hol = [Holiday(DateTime(2026, 12, 29), DateTime(2027, 1, 7), 'Қысқы каникул')];
    final st = dayStatus(DateTime(2026, 12, 29, 9), shift1, schoolDays: weekdays, holidays: hol);
    expect(st.goodbye, '8 қаңтарда кездескенше!');
  });

  test('кесте бос', () {
    expect(dayStatus(at(9, 0), const [], schoolDays: weekdays).phase, Phase.none);
  });

  test('келесі мереке және оған дейінгі күн', () {
    final hol = [
      Holiday(DateTime(2027, 3, 21), DateTime(2027, 3, 23), 'Наурыз'),
      Holiday(DateTime(2026, 12, 16), DateTime(2026, 12, 16), 'Тәуелсіздік күні'),
      Holiday(DateTime(2026, 11, 1), DateTime(2026, 11, 2), 'Өткен'),
    ];
    final up = upcomingHolidays(DateTime(2026, 12, 3, 15), hol);
    expect(up.map((h) => h.name).toList(), ['Тәуелсіздік күні', 'Наурыз']);
    expect(daysUntil(DateTime(2026, 12, 3, 15), up.first.from), 13);
  });
}
