import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  final String shift;
  final bool notifyBell;
  final bool notifyHoliday;

  /// '' — әлі таңдалмаған, 'teacher' — мұғалім, 'student' — оқушы не ата-ана.
  final String role;

  /// Мұғалімнің аты (кестедегідей) не сынып (5А).
  final String me;

  const AppSettings({
    this.shift = '1',
    this.notifyBell = true,
    this.notifyHoliday = true,
    this.role = '',
    this.me = '',
  });

  bool get isTeacher => role == 'teacher' && me.isNotEmpty;
  bool get isStudent => role == 'student' && me.isNotEmpty;

  AppSettings copyWith({String? shift, bool? notifyBell, bool? notifyHoliday, String? role, String? me}) =>
      AppSettings(
        shift: shift ?? this.shift,
        notifyBell: notifyBell ?? this.notifyBell,
        notifyHoliday: notifyHoliday ?? this.notifyHoliday,
        role: role ?? this.role,
        me: me ?? this.me,
      );

  static Future<AppSettings> load() async {
    final p = await SharedPreferences.getInstance();
    return AppSettings(
      shift: p.getString('shift') ?? '1',
      notifyBell: p.getBool('notify_bell') ?? true,
      notifyHoliday: p.getBool('notify_holiday') ?? true,
      role: p.getString('role') ?? '',
      me: p.getString('me') ?? '',
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('shift', shift);
    await p.setBool('notify_bell', notifyBell);
    await p.setBool('notify_holiday', notifyHoliday);
    await p.setString('role', role);
    await p.setString('me', me);
  }
}
