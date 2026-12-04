import 'package:flutter/material.dart';

class C {
  static const blue = Color(0xFF0A6E9E);
  static const navy = Color(0xFF064A6B);
  static const yellow = Color(0xFFFEC50C);
  static const onYellow = Color(0xFF2A2000);
  static const bg = Color(0xFFF3F6F9);
  static const ink = Color(0xFF10202E);
  static const muted = Color(0xFF4A5D70);
  static const faint = Color(0xFF6B7D8F);
  static const line = Color(0xFFE3EBF2);
  static const paleBlue = Color(0xFFE3F1F8);
}

TextStyle head(double size, {FontWeight weight = FontWeight.w800, Color color = C.ink}) =>
    TextStyle(fontFamily: 'Montserrat', fontSize: size, fontWeight: weight, color: color, height: 1.15);

TextStyle body(double size, {FontWeight weight = FontWeight.w400, Color color = C.ink}) =>
    TextStyle(fontFamily: 'Golos', fontSize: size, fontWeight: weight, color: color, height: 1.35);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: C.blue, primary: C.blue, surface: Colors.white);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: C.bg,
    fontFamily: 'Golos',
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: C.paleBlue,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => body(12, weight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? C.blue : C.faint),
      ),
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(color: s.contains(WidgetState.selected) ? C.blue : C.faint),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? C.blue : const Color(0xFFC9D5DF)),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
  );
}

/// Бірнеше нұсқаның бірін таңдау (ауысым, Менің/Сынып/Мұғалім).
class Segmented extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;
  const Segmented({super.key, required this.labels, required this.index, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: i == index,
                button: true,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: i == index ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: i == index
                          ? const [BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1))]
                          : null,
                    ),
                    child: Text(labels[i],
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: head(14,
                            weight: i == index ? FontWeight.w800 : FontWeight.w700,
                            color: i == index ? C.navy : C.muted)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Ауысым ауыстырғыш (1-ауысым / 2-ауысым)
class ShiftSwitch extends StatelessWidget {
  final List<String> keys;
  final String value;
  final ValueChanged<String> onChanged;
  const ShiftSwitch({super.key, required this.keys, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) => Segmented(
        labels: [for (final k in keys) '$k-ауысым'],
        index: keys.indexOf(value).clamp(0, keys.length - 1).toInt(),
        onChanged: (i) => onChanged(keys[i]),
      );
}

class PageTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  const PageTitle(this.title, {super.key, this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: head(24)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: body(13, color: C.muted)),
          ],
        ],
      ),
    );
  }
}

/// Мектеп логотипі (assets/logo.png). Файл жоқ болса — «53» белгісі.
class SchoolLogo extends StatelessWidget {
  final double size;
  const SchoolLogo({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) {
    final badge = Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.yellow, width: 2)),
      child: Text('53', style: head(size * 0.38, weight: FontWeight.w900, color: C.yellow)),
    );
    return ClipOval(
      child: Container(
        width: size,
        height: size,
        color: Colors.white,
        padding: EdgeInsets.all(size * 0.06),
        child: Image.asset('assets/logo.png', fit: BoxFit.contain, errorBuilder: (_, __, ___) => badge),
      ),
    );
  }
}

/// Шұғыл хабарламаның қызыл жолағы.
class AlertBanner extends StatelessWidget {
  final String text;
  const AlertBanner(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        padding: const EdgeInsets.fromLTRB(14, 12, 16, 14),
        decoration: BoxDecoration(color: const Color(0xFFC62828), borderRadius: BorderRadius.circular(18)),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Icon(Icons.campaign, color: Colors.white, size: 26),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('ШҰҒЫЛ ХАБАРЛАМА',
                      style: head(11, color: const Color(0xFFFFE0E0)).copyWith(letterSpacing: 1.2)),
                  const SizedBox(height: 4),
                  Text(text, style: body(16, weight: FontWeight.w700, color: Colors.white)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
