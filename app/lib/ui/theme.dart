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

/// Ауысым ауыстырғыш (1-ауысым / 2-ауысым)
class ShiftSwitch extends StatelessWidget {
  final List<String> keys;
  final String value;
  final ValueChanged<String> onChanged;
  const ShiftSwitch({super.key, required this.keys, required this.value, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: C.line, borderRadius: BorderRadius.circular(14)),
      child: Row(
        children: [
          for (final k in keys)
            Expanded(
              child: Semantics(
                selected: k == value,
                button: true,
                child: GestureDetector(
                  onTap: () => onChanged(k),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: k == value ? Colors.white : Colors.transparent,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: k == value
                          ? const [BoxShadow(color: Color(0x14000000), blurRadius: 3, offset: Offset(0, 1))]
                          : null,
                    ),
                    child: Text('$k-ауысым',
                        style: head(14,
                            weight: k == value ? FontWeight.w800 : FontWeight.w700,
                            color: k == value ? C.navy : C.muted)),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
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
