import 'package:shared_preferences/shared_preferences.dart';

class AppSettings {
  final String shift;
  final bool notifyBell;
  final bool notifyHoliday;
  const AppSettings({this.shift = '1', this.notifyBell = true, this.notifyHoliday = true});

  AppSettings copyWith({String? shift, bool? notifyBell, bool? notifyHoliday}) => AppSettings(
        shift: shift ?? this.shift,
        notifyBell: notifyBell ?? this.notifyBell,
        notifyHoliday: notifyHoliday ?? this.notifyHoliday,
      );

  static Future<AppSettings> load() async {
    final p = await SharedPreferences.getInstance();
    return AppSettings(
      shift: p.getString('shift') ?? '1',
      notifyBell: p.getBool('notify_bell') ?? true,
      notifyHoliday: p.getBool('notify_holiday') ?? true,
    );
  }

  Future<void> save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('shift', shift);
    await p.setBool('notify_bell', notifyBell);
    await p.setBool('notify_holiday', notifyHoliday);
  }
}
