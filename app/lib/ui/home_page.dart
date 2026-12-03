import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../data/weather.dart';
import '../logic/kz.dart';
import '../logic/models.dart';
import '../logic/schedule.dart';
import '../state.dart';
import 'theme.dart';
import 'timetable_page.dart' show myLessonLine;

class HomePage extends StatefulWidget {
  final AppState state;
  const HomePage({super.key, required this.state});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Timer _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    final bells = s.bells;
    final st = dayStatus(_now, bells, schoolDays: s.data.schoolDays, holidays: s.data.holidays);
    final mine = st.counting && st.lesson != null ? myLessonLine(s, _now.weekday, st.lesson!, s.settings.shift) : null;
    return RefreshIndicator(
      onRefresh: () => s.refresh(force: true),
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            children: [
              _Hero(now: _now),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 112, 16, 0),
                child: _TimerCard(status: st, bells: bells, mine: mine),
              ),
            ],
          ),
          if (s.weather != null) _WeatherRow(w: s.weather!),
          if (s.data.shiftKeys.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: ShiftSwitch(
                keys: s.data.shiftKeys,
                value: s.settings.shift,
                onChanged: (k) => s.updateSettings(s.settings.copyWith(shift: k)),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            child: Column(
              children: [
                for (var i = 0; i < bells.length; i++)
                  _BellRow(n: i + 1, bell: bells[i], state: st.states.length > i ? st.states[i] : LessonState.future),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final DateTime now;
  const _Hero({required this.now});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 176,
      padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 14, 20, 0),
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/school.jpg'),
          fit: BoxFit.cover,
          alignment: Alignment(0, 0.4),
          colorFilter: ColorFilter.mode(Color(0x99031224), BlendMode.srcOver),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: C.yellow, width: 2)),
            child: Text('53', style: head(17, weight: FontWeight.w900, color: C.yellow)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('№53 орта мектеп', style: head(18, color: Colors.white)),
                const SizedBox(height: 2),
                Text(kzHeaderDate(now), style: body(13, color: const Color(0xFFD6E6F2))),
              ],
            ),
          ),
          Text(hm(now.hour * 60 + now.minute), style: head(28, color: Colors.white)),
        ],
      ),
    );
  }
}

String countdown(Duration d) {
  final s = d.inSeconds;
  final h = s ~/ 3600, m = (s % 3600) ~/ 60, sec = s % 60;
  String two(int v) => v.toString().padLeft(2, '0');
  return h > 0 ? '$h:${two(m)}:${two(sec)}' : '${two(m)}:${two(sec)}';
}

class _TimerCard extends StatelessWidget {
  final DayStatus status;
  final List<Bell> bells;
  final String? mine;
  const _TimerCard({required this.status, required this.bells, this.mine});

  @override
  Widget build(BuildContext context) {
    final st = status;
    Widget content;
    if (st.counting) {
      final b = bells[st.lesson! - 1];
      final next = st.lesson! < bells.length ? bells[st.lesson!] : null;
      final label = switch (st.phase) {
        Phase.lesson => 'Қоңырауға дейін',
        Phase.pause => 'Үзіліс · сабаққа дейін',
        _ => 'Сабақ басталуына',
      };
      final String? foot = st.phase == Phase.lesson
          ? (next != null ? 'Келесі: ${st.lesson! + 1}-сабақ ${next.startText}' : 'Бүгінгі соңғы сабақ')
          : null;
      content = Row(
        children: [
          SizedBox(
            width: 104,
            height: 104,
            child: CustomPaint(
              painter: _Ring(st.progress),
              child: Center(child: Text(countdown(st.left), style: head(st.left.inHours > 0 ? 18 : 24))),
            ),
          ),
          const SizedBox(width: 18),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: body(13, weight: FontWeight.w600, color: C.muted)),
                const SizedBox(height: 4),
                Text('${st.lesson}-сабақ', style: head(22)),
                const SizedBox(height: 4),
                Text(b.text, style: head(17, weight: FontWeight.w700, color: C.blue)),
                if (foot != null) ...[
                  const SizedBox(height: 4),
                  Text(foot, style: body(12, color: C.muted)),
                ],
                if (mine != null) ...[
                  const SizedBox(height: 6),
                  Text(mine!, style: body(13, weight: FontWeight.w700, color: C.navy)),
                ],
              ],
            ),
          ),
        ],
      );
    } else {
      final (title, sub) = switch (st.phase) {
        Phase.holiday => (st.holidayName ?? 'Мереке', st.goodbye),
        Phase.weekend => ('Бүгін демалыс', st.goodbye),
        Phase.after => ('Сабақтар аяқталды', st.goodbye),
        _ => ('Кесте әлі енгізілмеген', 'Мектеп кестені қосқанда осында шығады'),
      };
      content = Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: const BoxDecoration(color: C.paleBlue, shape: BoxShape.circle),
            child: Icon(st.phase == Phase.after ? Icons.nights_stay_outlined : Icons.celebration_outlined,
                color: C.blue, size: 30),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: head(20)),
                const SizedBox(height: 6),
                Text(sub, style: body(14, color: C.muted)),
              ],
            ),
          ),
        ],
      );
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: const [BoxShadow(color: Color(0x24062846), blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: content,
    );
  }
}

class _Ring extends CustomPainter {
  final double progress;
  _Ring(this.progress);

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final rect = Offset.zero & size;
    final r = rect.deflate(stroke / 2);
    canvas.drawArc(r, 0, math.pi * 2, false,
        Paint()..color = C.line..style = PaintingStyle.stroke..strokeWidth = stroke);
    canvas.drawArc(
        r,
        -math.pi / 2,
        math.pi * 2 * progress.clamp(0.0, 1.0),
        false,
        Paint()
          ..color = C.yellow
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(_Ring old) => old.progress != progress;
}

class _WeatherRow extends StatelessWidget {
  final Weather w;
  const _WeatherRow({required this.w});

  @override
  Widget build(BuildContext context) {
    final icon = w.code == 0
        ? Icons.wb_sunny_outlined
        : (w.code >= 71 && w.code <= 86)
            ? Icons.ac_unit
            : (w.code >= 51)
                ? Icons.water_drop_outlined
                : Icons.cloud_outlined;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: Row(
        children: [
          Icon(icon, size: 22, color: const Color(0xFFE0A400)),
          const SizedBox(width: 10),
          Text(deg(w.temp), style: body(14, weight: FontWeight.w700)),
          const SizedBox(width: 6),
          Flexible(
            child: Text('${w.text} · ертең ${deg(w.tomorrowMin)} / ${deg(w.tomorrowMax)}',
                style: body(14, color: C.muted), overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }
}

class _BellRow extends StatelessWidget {
  final int n;
  final Bell bell;
  final LessonState state;
  const _BellRow({required this.n, required this.bell, required this.state});

  @override
  Widget build(BuildContext context) {
    final now = state == LessonState.now, next = state == LessonState.next, past = state == LessonState.past;
    final fg = now ? C.onYellow : (past ? const Color(0xFF7D8D9C) : C.ink);
    return Container(
      height: 42,
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: now ? C.yellow : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: now ? C.yellow : (next ? C.blue : C.line), width: 1.5),
      ),
      child: Row(
        children: [
          SizedBox(width: 24, child: Text('$n', style: head(15, color: fg))),
          Expanded(
            child: Text(bell.text,
                style: head(15, weight: now ? FontWeight.w800 : FontWeight.w700, color: fg)),
          ),
          if (now || next)
            Text(now ? 'ҚАЗІР' : 'КЕЛЕСІ',
                style: body(11, weight: FontWeight.w700, color: now ? C.onYellow : C.blue)
                    .copyWith(letterSpacing: 0.5)),
        ],
      ),
    );
  }
}
