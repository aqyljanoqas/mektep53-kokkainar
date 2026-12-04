import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mektep53/logic/kz.dart';
import 'package:mektep53/logic/models.dart';

void main() {
  test('боттың data.json форматын оқиды', () {
    final d = SchoolData.fromJson(jsonDecode('''
    {"schema": 1, "updated": "2026-12-03T19:50:00",
     "school": {"name": "Б.Соқпақбаев атындағы №53 орта мектеп", "place": "Көкқайнар"},
     "school_days": [1, 2, 3, 4, 5],
     "shifts": {"2": [["13:10", "13:50"]], "1": [["07:30", "08:10"], ["08:15", "08:55"]]},
     "holidays": [{"from": "2026-12-16", "to": "2026-12-18", "name": "Тәуелсіздік күні"}],
     "items": [{"id": 3, "kind": "congrats", "text": "Құтты болсын!", "until": "2026-12-17", "photo": "photos/p1.jpg"},
               {"id": 4, "kind": "announce", "text": "Жиналыс", "until": null, "photo": null}]}
    ''') as Map<String, dynamic>);
    expect(d.schoolDays, {1, 2, 3, 4, 5});
    expect(d.shiftKeys, ['1', '2']);
    expect(d.shifts['1']![1].start, 8 * 60 + 15);
    expect(d.shifts['1']![1].text, '08:15–08:55');
    expect(d.holidays.single.to, DateTime(2026, 12, 18));
    expect(d.items.first.isCongrats, isTrue);
    expect(d.items.first.photo, 'photos/p1.jpg');
    expect(d.items.last.until, isNull);
  });

  test('бұзылған жазбаларды өткізіп жібереді, қалғаны оқылады', () {
    final d = SchoolData.fromJson({
      'shifts': {'1': [['07:30', '08:10'], ['xx', '09:00'], ['09:00']]},
      'holidays': [{'from': 'bad', 'to': '2026-12-18', 'name': 'x'}],
      'items': [{'text': 5}, {'id': 1, 'kind': 'announce', 'text': 'ok'}],
    });
    expect(d.shifts['1']!.length, 1);
    expect(d.holidays, isEmpty);
    expect(d.items.single.text, 'ok');
    expect(d.schoolDays, {1, 2, 3, 4, 5});
  });

  test('ескірген хабарландыру көрсетілмейді', () {
    final d = SchoolData.fromJson({
      'items': [
        {'id': 1, 'kind': 'announce', 'text': 'кеше', 'until': '2026-12-02'},
        {'id': 2, 'kind': 'announce', 'text': 'бүгін', 'until': '2026-12-03'},
      ],
    });
    expect(d.activeItems(DateTime(2026, 12, 3, 18)).map((i) => i.text), ['бүгін']);
  });

  test('қосымшадағы бастапқы кесте файлы дұрыс', () {
    final raw = File('assets/default_data.json').readAsStringSync();
    final d = SchoolData.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    expect(d.shifts['1']!.length, 7);
    expect(d.shifts['2']!.last.text, '17:45–18:25');
  });

  test('қазақша күн', () {
    expect(kzHeaderDate(DateTime(2026, 12, 3)), 'Бейсенбі, 3 желтоқсан');
    expect(kzRange(DateTime(2026, 12, 16), DateTime(2026, 12, 18)), '16–18 желтоқсан');
    expect(kzRange(DateTime(2026, 12, 29), DateTime(2027, 1, 7)), '29 желтоқсан – 7 қаңтар');
    expect(kzRange(DateTime(2027, 3, 22), DateTime(2027, 3, 22)), '22 наурыз');
    expect(kzDaysLeft(0), 'бүгін');
    expect(kzDaysLeft(1), 'ертең');
    expect(kzDaysLeft(13), '13 күн');
  });

  test('шұғыл хабарлама тек өз күні көрінеді', () {
    final d = SchoolData.fromJson({
      'alert': {'id': 3, 'text': 'Бүгін сабақ жоқ', 'until': '2026-12-04'},
    });
    expect(d.alert!.id, 3);
    expect(d.alert!.activeOn(DateTime(2026, 12, 4, 23, 59)), isTrue);
    expect(d.alert!.activeOn(DateTime(2026, 12, 5, 0, 1)), isFalse);
    expect(SchoolData.fromJson({'alert': null}).alert, isNull);
    expect(SchoolData.fromJson({'alert': {'id': '4', 'text': ' ', 'until': '2026-12-04'}}).alert, isNull);
    expect(SchoolAlert.fromJson({'id': '7', 'text': 'Push', 'until': '2026-12-04'})!.id, 7);
  });
}
