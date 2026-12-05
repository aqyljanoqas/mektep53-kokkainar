import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../data/settings.dart';
import '../logic/models.dart';
import '../logic/plan.dart';

class Notifier {
  // Веб-нұсқада (iPhone) жергілікті хабарлама жоқ — плагин мүлде жасалмайды.
  final FlutterLocalNotificationsPlugin? _p = kIsWeb ? null : FlutterLocalNotificationsPlugin();
  FlutterLocalNotificationsPlugin get _plugin => _p!;
  bool _ready = false;

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _p?.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  Future<void> init() async {
    if (_p == null) return;
    try {
      tzdata.initializeTimeZones();
      tz.setLocalLocation(tz.getLocation('Asia/Almaty'));
      await _plugin.initialize(
        const InitializationSettings(android: AndroidInitializationSettings('@drawable/ic_stat_bell')),
      );
      await _android?.createNotificationChannel(const AndroidNotificationChannel(
        'alerts',
        'Шұғыл хабарлама',
        description: 'Мектептен келетін шұғыл хабарламалар',
        importance: Importance.max,
      ));
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> requestPermission() async {
    try {
      await _android?.requestNotificationsPermission();
    } catch (_) {}
  }

  static const _bellChannel = AndroidNotificationDetails(
    'bells',
    'Қоңырау',
    channelDescription: 'Сабақ аяқталуына 5 минут қалғанда',
    importance: Importance.high,
    priority: Priority.high,
  );
  static const _holidayChannel = AndroidNotificationDetails(
    'holidays',
    'Мерекелер мен каникулдар',
    channelDescription: 'Сабақ болмайтын күннің алдындағы кеш',
  );

  /// Қосымша ашық тұрғанда келген шұғыл хабарламаны көрсету (Firebase оны өзі көрсетпейді).
  Future<void> showAlert(int id, String text) async {
    if (!_ready) return;
    try {
      await _plugin.show(
        3000 + id % 1000,
        '🚨 №53 мектеп',
        text,
        const NotificationDetails(
          android: AndroidNotificationDetails('alerts', 'Шұғыл хабарлама',
              importance: Importance.max, priority: Priority.max,
              styleInformation: BigTextStyleInformation('')),
        ),
      );
    } catch (_) {}
  }

  /// Барлық хабарламаны алдағы 7 күнге қайта қояды.
  Future<void> reschedule(SchoolData data, AppSettings s) async {
    if (!_ready) return;
    try {
      await _plugin.cancelAll();
      final notes = planNotes(DateTime.now(), data,
          shift: s.shift, bells: s.notifyBell, holidays: s.notifyHoliday);
      if (notes.isEmpty) return;
      final exact = await _android?.canScheduleExactNotifications() ?? false;
      final mode = exact ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
      for (final n in notes) {
        await _plugin.zonedSchedule(
          n.id,
          n.title,
          n.body,
          tz.TZDateTime.from(n.at, tz.local),
          NotificationDetails(android: n.holiday ? _holidayChannel : _bellChannel),
          androidScheduleMode: mode,
        );
      }
    } catch (_) {
      // Хабарлама қойылмаса да қосымша жұмыс істей береді.
    }
  }
}
