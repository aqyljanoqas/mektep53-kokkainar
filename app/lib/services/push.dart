import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:firebase_messaging/firebase_messaging.dart';

import '../logic/models.dart';

/// Firebase арқылы келетін шұғыл хабарламалар («all» тақырыбы).
/// Firebase бапталмаған құрастыруда (google-services.json жоқ) үнсіз өшірулі қалады.
class Push {
  bool ready = false;

  Future<void> init({
    required void Function(SchoolAlert alert, {required bool foreground}) onAlert,
  }) async {
    if (kIsWeb) return; // веб-нұсқа шұғыл хабарламаны сайт ашылғанда қызыл жолақпен көрсетеді
    try {
      await Firebase.initializeApp();
      final fm = FirebaseMessaging.instance;
      await fm.subscribeToTopic('all');
      FirebaseMessaging.onMessage.listen((m) => _handle(m, onAlert, foreground: true));
      FirebaseMessaging.onMessageOpenedApp.listen((m) => _handle(m, onAlert, foreground: false));
      final first = await fm.getInitialMessage();
      if (first != null) _handle(first, onAlert, foreground: false);
      ready = true;
    } catch (_) {
      ready = false;
    }
  }

  void _handle(RemoteMessage m, void Function(SchoolAlert, {required bool foreground}) onAlert,
      {required bool foreground}) {
    if (m.data['kind'] != 'alert') return;
    final a = SchoolAlert.fromJson(m.data);
    if (a != null) onAlert(a, foreground: foreground);
  }
}
