/// Боттың data.json файлынан алынатын деректер.
library;

String hm(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

int? _parseHm(Object? v) {
  if (v is! String) return null;
  final m = RegExp(r'^(\d{1,2})[:.](\d{2})$').firstMatch(v.trim());
  if (m == null) return null;
  final h = int.parse(m.group(1)!), mm = int.parse(m.group(2)!);
  if (h > 23 || mm > 59) return null;
  return h * 60 + mm;
}

DateTime? parseDay(Object? v) {
  if (v is! String) return null;
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(v.trim());
  if (m == null) return null;
  return DateTime(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
}

DateTime dateOnly(DateTime t) => DateTime(t.year, t.month, t.day);

/// Екі күннің арасындағы күн саны (жазғы уақытқа ауысу әсер етпейді).
int dayDiff(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day).difference(DateTime.utc(from.year, from.month, from.day)).inDays;

/// Бір сабақ: басталуы мен аяқталуы (түн ортасынан бергі минут).
class Bell {
  final int start;
  final int end;
  const Bell(this.start, this.end);

  factory Bell.parse(String start, String end) => Bell(_parseHm(start)!, _parseHm(end)!);

  String get startText => hm(start);
  String get endText => hm(end);
  String get text => '$startText–$endText';

  static Bell? fromJson(Object? v) {
    if (v is! List || v.length != 2) return null;
    final s = _parseHm(v[0]), e = _parseHm(v[1]);
    if (s == null || e == null || e <= s) return null;
    return Bell(s, e);
  }
}

class Holiday {
  final DateTime from;
  final DateTime to;
  final String name;
  const Holiday(this.from, this.to, this.name);

  bool contains(DateTime day) {
    final d = dateOnly(day);
    return !d.isBefore(from) && !d.isAfter(to);
  }

  static Holiday? fromJson(Object? v) {
    if (v is! Map) return null;
    final f = parseDay(v['from']), t = parseDay(v['to']);
    if (f == null || t == null || t.isBefore(f)) return null;
    final name = v['name'] is String && (v['name'] as String).trim().isNotEmpty
        ? (v['name'] as String).trim()
        : 'Мереке күні';
    return Holiday(f, t, name);
  }
}

class NewsItem {
  final int id;
  final String kind;
  final String text;
  final DateTime? until;
  final String? photo;
  const NewsItem(this.id, this.kind, this.text, this.until, this.photo);

  bool get isCongrats => kind == 'congrats';

  static NewsItem? fromJson(Object? v) {
    if (v is! Map || v['text'] is! String || v['id'] is! int) return null;
    final photo = v['photo'];
    return NewsItem(
      v['id'] as int,
      v['kind'] is String ? v['kind'] as String : 'announce',
      (v['text'] as String).trim(),
      parseDay(v['until']),
      photo is String && photo.isNotEmpty ? photo : null,
    );
  }
}

List<Object?> _list(Object? v) => v is List ? v : const [];

/// Сабақ кестесіндегі бір жазба (бір сынып, бір күн, бір сабақ, бір топ).
class TtLesson {
  final String cls;
  final int day; // 1 = дүйсенбі
  final int n; // сабақ нөмірі
  final String shift;
  final String subject;
  final String teacher;
  final String group;
  final String room;
  const TtLesson(this.cls, this.day, this.n, this.shift, this.subject, this.teacher, this.group, this.room);

  static TtLesson? fromJson(Object? v) {
    if (v is! Map) return null;
    final c = v['c'], d = v['d'], n = v['n'];
    if (c is! String || d is! int || n is! int || d < 1 || d > 7 || n < 1) return null;
    String str(Object? x) => x is String ? x : '';
    return TtLesson(c, d, n, str(v['sh']).isEmpty ? '1' : str(v['sh']), str(v['s']), str(v['t']), str(v['g']),
        str(v['r']));
  }
}

/// Шұғыл хабарлама — күн соңына дейін басты бетте қызыл жолақ болып тұрады.
class SchoolAlert {
  final int id;
  final String text;
  final DateTime until;
  const SchoolAlert(this.id, this.text, this.until);

  bool activeOn(DateTime now) => text.isNotEmpty && !until.isBefore(dateOnly(now));

  static SchoolAlert? fromJson(Object? v) {
    if (v is! Map) return null;
    final id = v['id'], text = v['text'], until = parseDay(v['until']);
    final n = id is int ? id : int.tryParse('$id');
    if (n == null || text is! String || text.trim().isEmpty || until == null) return null;
    return SchoolAlert(n, text.trim(), until);
  }
}

class SchoolData {
  final String schoolName;
  final String schoolPlace;
  final Set<int> schoolDays; // 1 = дүйсенбі ... 7 = жексенбі
  final Map<String, List<Bell>> shifts;
  final List<Holiday> holidays;
  final List<NewsItem> items;
  final List<TtLesson> timetable;
  final SchoolAlert? alert;
  final DateTime? updated;

  const SchoolData({
    required this.schoolName,
    required this.schoolPlace,
    required this.schoolDays,
    required this.shifts,
    required this.holidays,
    required this.items,
    this.timetable = const [],
    this.alert,
    this.updated,
  });

  List<String> get shiftKeys => shifts.keys.toList()..sort();

  List<Bell> bellsFor(String shift) => shifts[shift] ?? shifts[shiftKeys.firstOrNull] ?? const [];

  List<NewsItem> activeItems(DateTime now) {
    final today = dateOnly(now);
    return items.where((i) => i.until == null || !i.until!.isBefore(today)).toList();
  }

  factory SchoolData.fromJson(Map<String, dynamic> j) {
    final school = j['school'] is Map ? j['school'] as Map : const {};
    final days = <int>{
      for (final d in _list(j['school_days']))
        if (d is int && d >= 1 && d <= 7) d,
    };
    final shifts = <String, List<Bell>>{};
    if (j['shifts'] is Map) {
      (j['shifts'] as Map).forEach((k, v) {
        final bells = (v is List ? v : const []).map(Bell.fromJson).whereType<Bell>().toList();
        if (bells.isNotEmpty) shifts['$k'] = bells;
      });
    }
    return SchoolData(
      schoolName: school['name'] is String ? school['name'] as String : '№53 орта мектеп',
      schoolPlace: school['place'] is String ? school['place'] as String : '',
      schoolDays: days.isEmpty ? {1, 2, 3, 4, 5} : days,
      shifts: shifts,
      holidays: _list(j['holidays']).map(Holiday.fromJson).whereType<Holiday>().toList(),
      items: _list(j['items']).map(NewsItem.fromJson).whereType<NewsItem>().toList(),
      timetable: _list(j['timetable']).map(TtLesson.fromJson).whereType<TtLesson>().toList(),
      alert: SchoolAlert.fromJson(j['alert']),
      updated: j['updated'] is String ? DateTime.tryParse(j['updated'] as String) : null,
    );
  }
}
