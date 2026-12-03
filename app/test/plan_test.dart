import 'package:flutter_test/flutter_test.dart';
import 'package:mektep53/logic/models.dart';
import 'package:mektep53/logic/plan.dart';

SchoolData data({List<Holiday> holidays = const []}) => SchoolData(
      schoolName: '№53',
      schoolPlace: '',
      schoolDays: {1, 2, 3, 4, 5},
      shifts: {
        '1': [Bell.parse('07:30', '08:10'), Bell.parse('08:15', '08:55')],
        '2': [Bell.parse('13:10', '13:50')],
      },
      holidays: holidays,
      items: const [],
    );

void main() {
  // 2026-12-03 бейсенбі, 08:30
  final now = DateTime(2026, 12, 3, 8, 30);

  test('өтіп кеткен қоңыраулар қосылмайды, демалыс күндері өткізіледі', () {
    final notes = planNotes(now, data(), shift: '1', bells: true, holidays: false, days: 4);
    expect(notes.map((n) => n.at).toList(), [
      DateTime(2026, 12, 3, 8, 50), // бүгін 2-сабақ
      DateTime(2026, 12, 4, 8, 5), // жұма
      DateTime(2026, 12, 4, 8, 50),
      // сенбі, жексенбі — жоқ
    ]);
    expect(notes.first.body, '2-сабақ аяқталады · қоңырау 08:55');
    expect(notes.map((n) => n.id).toSet().length, notes.length);
  });

  test('ауысым таңдалады', () {
    final notes = planNotes(now, data(), shift: '2', bells: true, holidays: false, days: 1);
    expect(notes.single.at, DateTime(2026, 12, 3, 13, 45));
  });

  test('мереке алдындағы кеш 19:00 және мереке күндері қоңырау жоқ', () {
    final hol = [Holiday(DateTime(2026, 12, 4), DateTime(2026, 12, 4), 'Демалыс')];
    final notes = planNotes(now, data(holidays: hol), shift: '1', bells: true, holidays: true, days: 2);
    expect(notes.where((n) => n.at.day == 4 && !n.holiday), isEmpty);
    final eve = notes.singleWhere((n) => n.holiday);
    expect(eve.at, DateTime(2026, 12, 3, 19));
    expect(eve.body, 'Демалыс · 4 желтоқсан');
  });

  test('бәрі өшірулі — бос', () {
    expect(planNotes(now, data(), shift: '1', bells: false, holidays: false), isEmpty);
  });
}
