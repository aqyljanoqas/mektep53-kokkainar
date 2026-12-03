import 'package:flutter_test/flutter_test.dart';
import 'package:mektep53/logic/models.dart';
import 'package:mektep53/logic/timetable.dart';

final tt = SchoolData.fromJson({
  'timetable': [
    {'c': '10А', 'd': 1, 'n': 2, 'sh': '1', 's': 'Информатика', 't': 'Береке Х.', 'g': '', 'r': '1/206'},
    {'c': '5А', 'd': 1, 'n': 3, 'sh': '2', 's': 'Шетел тілі', 't': 'Айдана Б.', 'g': '2-топ', 'r': '2/111'},
    {'c': '5А', 'd': 1, 'n': 3, 'sh': '2', 's': 'Шетел тілі', 't': 'Жадыра С.', 'g': '1-топ', 'r': '2/330'},
    {'c': '5А', 'd': 1, 'n': 1, 'sh': '2', 's': 'Сынып сағаты', 't': 'Береке Х.', 'g': '', 'r': '3/303'},
    {'c': '5Ә', 'd': 2, 'n': 1, 'sh': '2', 's': 'Математика', 't': 'Дидар С.', 'g': '', 'r': '2/210'},
    {'c': 'жоқ', 'd': 9, 'n': 1},
  ],
}).timetable;

void main() {
  test('бұзылған жазба өткізіледі', () => expect(tt.length, 5));

  test('сыныптар сан бойынша сұрыпталады', () {
    expect(classesOf(tt), ['5А', '5Ә', '10А']);
  });

  test('мұғалімдер тізімі', () {
    expect(teachersOf(tt), ['Айдана Б.', 'Береке Х.', 'Дидар С.', 'Жадыра С.']);
  });

  test('сынып кестесі: сабақтар реті, топтар бір жерде', () {
    final slots = forClass(tt, '5А', 1);
    expect(slots.map((s) => s.n).toList(), [1, 3]);
    expect(slots[1].lessons.map((l) => l.group).toList(), ['1-топ', '2-топ']);
    expect(lessonLine(slots[1].lessons.first, teacherView: false), '1-топ · Жадыра С. · 2/330');
  });

  test('мұғалім кестесі екі ауысымды қамтиды, 1-ауысым бірінші', () {
    final slots = forTeacher(tt, 'Береке Х.', 1);
    expect(slots.map((s) => '${s.shift}:${s.n}').toList(), ['1:2', '2:1']);
    expect(lessonLine(slots.first.lessons.first, teacherView: true), '10А · 1/206');
  });

  test('бүгінгі не келесі оқу күні', () {
    final days = daysOf(tt);
    expect(days, [1, 2, 3, 4, 5]);
    expect(defaultDay(DateTime(2026, 12, 3), days), 4); // бейсенбі
    expect(defaultDay(DateTime(2026, 12, 5), days), 1); // сенбі → дүйсенбі
  });

  test('сыныптың ауысымы', () {
    expect(shiftOfClass(tt, '10А'), '1');
    expect(shiftOfClass(tt, '7В'), isNull);
  });

  test('қазақ әліпбиі бойынша', () {
    final l = ['5Ё', '5Ғ', '5Ә', '5А', '5Е', '5Б', '10А'];
    final lessons = [for (final c in l) TtLesson(c, 1, 1, '2', 'М', 'Ақжол Т.', '', '')];
    expect(classesOf(lessons), ['5А', '5Ә', '5Б', '5Ғ', '5Е', '5Ё', '10А']);
    final names = ['Алия С.', 'Ақжол Т.', 'Қамбар К.', 'Курбанбек Е.', 'Әсел А.'];
    expect(names..sort(kzCompare), ['Ақжол Т.', 'Алия С.', 'Әсел А.', 'Курбанбек Е.', 'Қамбар К.']);
  });
}
