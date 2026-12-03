/// Сабақ кестесін сынып және мұғалім бойынша көрсетуге дайындау.
library;

import 'models.dart';

const _kzAbc = 'АӘБВГҒДЕЁЖЗИЙКҚЛМНҢОӨПРСТУҰҮФХҺЦЧШЩЪЫІЬЭЮЯ';

/// Қазақ әліпбиінің реті бойынша салыстыру (Ә — А-дан кейін, Қ — К-дан кейін т.с.с.).
int kzCompare(String a, String b) {
  int code(String ch) {
    final i = _kzAbc.indexOf(ch.toUpperCase());
    return i >= 0 ? i : 1000 + ch.codeUnitAt(0);
  }

  final n = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < n; i++) {
    final c = code(a[i]).compareTo(code(b[i]));
    if (c != 0) return c;
  }
  return a.length.compareTo(b.length);
}

int _grade(String cls) => int.tryParse(RegExp(r'^\d+').stringMatch(cls) ?? '') ?? 99;

/// 5А, 5Ә, 5Б, ..., 10А, 11Б — сан бойынша, сосын қазақ әліпбиі бойынша.
List<String> classesOf(List<TtLesson> tt) {
  final set = tt.map((l) => l.cls).toSet().toList();
  set.sort((a, b) {
    final g = _grade(a).compareTo(_grade(b));
    return g != 0 ? g : kzCompare(a, b);
  });
  return set;
}

List<String> teachersOf(List<TtLesson> tt) =>
    (tt.map((l) => l.teacher).where((t) => t.isNotEmpty).toSet().toList())..sort(kzCompare);

/// Кестеде сабағы бар күндер (дүйсенбі..сенбі).
List<int> daysOf(List<TtLesson> tt) {
  final d = tt.map((l) => l.day).toSet();
  return [for (var i = 1; i <= 5; i++) i, if (d.contains(6)) 6];
}

/// Бүгін сабақ болса — бүгін, әйтпесе келесі оқу күні.
int defaultDay(DateTime now, List<int> days) {
  for (var i = 0; i < 7; i++) {
    final wd = (now.weekday - 1 + i) % 7 + 1;
    if (days.contains(wd)) return wd;
  }
  return 1;
}

/// Бір сабақ уақыты (бір не бірнеше топ).
class TtSlot {
  final int n;
  final String shift;
  final List<TtLesson> lessons;
  const TtSlot(this.n, this.shift, this.lessons);
}

List<TtSlot> _slots(Iterable<TtLesson> ls) {
  final map = <String, List<TtLesson>>{};
  for (final l in ls) {
    map.putIfAbsent('${l.shift}|${l.n.toString().padLeft(2, '0')}', () => []).add(l);
  }
  final keys = map.keys.toList()..sort();
  return [
    for (final k in keys)
      TtSlot(map[k]!.first.n, map[k]!.first.shift, map[k]!..sort((a, b) => a.group.compareTo(b.group))),
  ];
}

List<TtSlot> forClass(List<TtLesson> tt, String cls, int day) =>
    _slots(tt.where((l) => l.cls == cls && l.day == day));

List<TtSlot> forTeacher(List<TtLesson> tt, String teacher, int day) =>
    _slots(tt.where((l) => l.teacher == teacher && l.day == day));

/// Сыныптың ауысымы (оқушы өз сыныбын таңдағанда басты беттегі ауысым соған ауысады).
String? shiftOfClass(List<TtLesson> tt, String cls) {
  for (final l in tt) {
    if (l.cls == cls) return l.shift;
  }
  return null;
}

/// «1-топ · Жадыра С. · 2/330»
String lessonLine(TtLesson l, {required bool teacherView}) {
  final parts = <String>[
    if (teacherView) l.cls,
    if (l.group.isNotEmpty) l.group,
    if (!teacherView && l.teacher.isNotEmpty) l.teacher,
    if (l.room.isNotEmpty) l.room,
  ];
  return parts.join(' · ');
}
