import 'package:flutter/foundation.dart';

import 'data/repository.dart';
import 'data/settings.dart';
import 'data/weather.dart';
import 'logic/models.dart';
import 'services/home_widget.dart';
import 'services/notifications.dart';

class AppState extends ChangeNotifier {
  final _repo = Repository();
  final _notifier = Notifier();

  late SchoolData data;
  AppSettings settings = const AppSettings();
  Weather? weather;
  bool loading = false;
  DateTime? _lastRefresh;

  Future<void> init() async {
    data = await _repo.cached();
    settings = await AppSettings.load();
    if (!data.shifts.containsKey(settings.shift) && data.shiftKeys.isNotEmpty) {
      settings = settings.copyWith(shift: data.shiftKeys.first);
    }
    await _notifier.init();
    _sideEffects();
  }

  List<Bell> get bells => data.bellsFor(settings.shift);

  /// Кесте мен ауа райын жаңарту (ашылғанда және 10 минуттан артық өтсе).
  Future<void> refresh({bool force = false}) async {
    final last = _lastRefresh;
    if (!force && last != null && DateTime.now().difference(last) < const Duration(minutes: 10)) return;
    _lastRefresh = DateTime.now();
    loading = true;
    notifyListeners();
    final results = await Future.wait([_repo.refresh(), fetchWeather()]);
    final fresh = results[0] as SchoolData?;
    if (fresh != null) {
      data = fresh;
      _sideEffects();
    }
    weather = (results[1] as Weather?) ?? weather;
    loading = false;
    notifyListeners();
  }

  Future<void> updateSettings(AppSettings s) async {
    final wantsNotes = (s.notifyBell && !settings.notifyBell) || (s.notifyHoliday && !settings.notifyHoliday);
    settings = s;
    notifyListeners();
    await s.save();
    if (wantsNotes) await _notifier.requestPermission();
    _sideEffects();
  }

  Future<void> askPermissionOnce() async {
    if (settings.notifyBell || settings.notifyHoliday) await _notifier.requestPermission();
    _sideEffects();
  }

  void _sideEffects() {
    _notifier.reschedule(data, settings);
    HomeWidget.push(data, settings.shift);
  }
}
