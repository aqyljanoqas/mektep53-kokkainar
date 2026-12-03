import 'dart:convert';

import 'package:http/http.dart' as http;

/// Көкқайнар ауылының ауа райы (Open-Meteo, тегін, кілтсіз).
class Weather {
  final int temp;
  final String text;
  final int code;
  final int tomorrowMin;
  final int tomorrowMax;
  const Weather(this.temp, this.text, this.code, this.tomorrowMin, this.tomorrowMax);
}

String describeWeather(int code) {
  if (code == 0) return 'ашық';
  if (code <= 2) return 'аздап бұлтты';
  if (code == 3) return 'бұлтты';
  if (code == 45 || code == 48) return 'тұман';
  if (code >= 51 && code <= 57) return 'сіркіреген жаңбыр';
  if ((code >= 61 && code <= 67) || (code >= 80 && code <= 82)) return 'жаңбыр';
  if ((code >= 71 && code <= 77) || code == 85 || code == 86) return 'қар';
  if (code >= 95) return 'найзағай';
  return 'бұлтты';
}

Future<Weather?> fetchWeather() async {
  final uri = Uri.https('api.open-meteo.com', '/v1/forecast', {
    'latitude': '43.4533',
    'longitude': '76.945',
    'current': 'temperature_2m,weather_code',
    'daily': 'temperature_2m_max,temperature_2m_min',
    'timezone': 'auto',
    'forecast_days': '2',
  });
  try {
    final r = await http.get(uri).timeout(const Duration(seconds: 10));
    if (r.statusCode != 200) return null;
    final j = jsonDecode(r.body) as Map<String, dynamic>;
    final cur = j['current'] as Map<String, dynamic>, daily = j['daily'] as Map<String, dynamic>;
    final code = (cur['weather_code'] as num).toInt();
    return Weather(
      (cur['temperature_2m'] as num).round(),
      describeWeather(code),
      code,
      ((daily['temperature_2m_min'] as List)[1] as num).round(),
      ((daily['temperature_2m_max'] as List)[1] as num).round(),
    );
  } catch (_) {
    return null;
  }
}

/// «−5°» (дұрыс минус белгісімен)
String deg(int t) => t < 0 ? '−${-t}°' : '$t°';
