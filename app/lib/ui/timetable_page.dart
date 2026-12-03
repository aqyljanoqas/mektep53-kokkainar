import 'package:flutter/material.dart';

import '../logic/kz.dart';
import '../logic/models.dart';
import '../logic/timetable.dart';
import '../state.dart';
import 'theme.dart';

const _dayShort = ['Дс', 'Сс', 'Ср', 'Бс', 'Жм', 'Сб', 'Жс'];

/// Тізімнен бір атауды таңдату (сынып не мұғалім). Ұзын тізімде іздеу өрісі бар.
Future<String?> pickFrom(BuildContext context, String title, List<String> items, {String? current}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    builder: (_) => _PickerSheet(title: title, items: items, current: current),
  );
}

class _PickerSheet extends StatefulWidget {
  final String title;
  final List<String> items;
  final String? current;
  const _PickerSheet({required this.title, required this.items, this.current});

  @override
  State<_PickerSheet> createState() => _PickerSheetState();
}

class _PickerSheetState extends State<_PickerSheet> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final q = _q.trim().toLowerCase();
    final shown = q.isEmpty ? widget.items : widget.items.where((i) => i.toLowerCase().contains(q)).toList();
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.75,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Align(alignment: Alignment.centerLeft, child: Text(widget.title, style: head(20))),
          ),
          if (widget.items.length > 12)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: TextField(
                onChanged: (v) => setState(() => _q = v),
                decoration: InputDecoration(
                  hintText: 'Іздеу',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: C.bg,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                ),
              ),
            ),
          Expanded(
            child: ListView.builder(
              itemCount: shown.length,
              itemBuilder: (_, i) => ListTile(
                title: Text(shown[i], style: body(16, weight: FontWeight.w600)),
                trailing: shown[i] == widget.current ? const Icon(Icons.check, color: C.blue) : null,
                onTap: () => Navigator.pop(context, shown[i]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// «Сіз кімсіз?» — бір рет таңдалады, Баптаулардан өзгертуге болады.
Future<void> chooseWhoAmI(BuildContext context, AppState state, String role) async {
  final tt = state.data.timetable;
  final teacher = role == 'teacher';
  final picked = await pickFrom(
    context,
    teacher ? 'Өзіңізді таңдаңыз' : 'Сыныбыңызды таңдаңыз',
    teacher ? teachersOf(tt) : classesOf(tt),
  );
  if (picked == null) return;
  var s = state.settings.copyWith(role: role, me: picked);
  if (!teacher) {
    final sh = shiftOfClass(tt, picked);
    if (sh != null && state.data.shifts.containsKey(sh)) s = s.copyWith(shift: sh);
  }
  await state.updateSettings(s);
}

class TimetablePage extends StatefulWidget {
  final AppState state;
  const TimetablePage({super.key, required this.state});

  @override
  State<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends State<TimetablePage> {
  int _mode = 0; // 0 — менің, 1 — сынып, 2 — мұғалім
  String? _cls;
  String? _teacher;
  int? _day;

  AppState get s => widget.state;

  @override
  Widget build(BuildContext context) {
    final tt = s.data.timetable;
    final now = DateTime.now();
    final days = daysOf(tt);
    final day = _day ?? defaultDay(now, days);
    final children = <Widget>[
      const PageTitle('Сабақ кестесі'),
    ];
    if (tt.isEmpty) {
      children.add(Padding(
        padding: const EdgeInsets.fromLTRB(32, 48, 32, 0),
        child: Column(children: [
          const Icon(Icons.table_chart_outlined, size: 48, color: C.faint),
          const SizedBox(height: 12),
          Text('Сабақ кестесі әлі жүктелмеген', textAlign: TextAlign.center, style: body(15, color: C.muted)),
        ]),
      ));
    } else {
      children.add(Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
        child: Segmented(
          labels: const ['Менің', 'Сынып', 'Мұғалім'],
          index: _mode,
          onChanged: (i) => setState(() => _mode = i),
        ),
      ));
      children.addAll(_body(context, tt, days, day, now));
    }
    return RefreshIndicator(
      onRefresh: () => s.refresh(force: true),
      child: ListView(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top, bottom: 24),
        children: children,
      ),
    );
  }

  List<Widget> _body(BuildContext context, List<TtLesson> tt, List<int> days, int day, DateTime now) {
    String? who;
    bool teacherView;
    switch (_mode) {
      case 0:
        final st = s.settings;
        if (!st.isTeacher && !st.isStudent) return [_WhoAmI(state: s)];
        who = st.me;
        teacherView = st.isTeacher;
      case 1:
        who = _cls ?? (s.settings.isStudent ? s.settings.me : classesOf(tt).firstOrNull);
        teacherView = false;
      default:
        who = _teacher ?? (s.settings.isTeacher ? s.settings.me : teachersOf(tt).firstOrNull);
        teacherView = true;
    }
    if (who == null) return const [];
    final name = who, tv = teacherView;
    final slots = tv ? forTeacher(tt, name, day) : forClass(tt, name, day);
    final today = now.weekday == day;
    return [
      _WhoRow(
        label: _mode == 0 ? (tv ? 'Менің кестем' : 'Менің сыныбым') : (tv ? 'Мұғалім' : 'Сынып'),
        value: name,
        onTap: () async {
          if (_mode == 0) {
            await chooseWhoAmI(context, s, s.settings.role);
            return;
          }
          final items = tv ? teachersOf(tt) : classesOf(tt);
          final picked = await pickFrom(context, tv ? 'Мұғалімді таңдаңыз' : 'Сыныпты таңдаңыз', items,
              current: name);
          if (picked == null) return;
          setState(() {
            if (tv) {
              _teacher = picked;
            } else {
              _cls = picked;
            }
          });
        },
      ),
      _DayChips(days: days, value: day, today: now.weekday, onChanged: (d) => setState(() => _day = d)),
      if (slots.isEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(32, 32, 32, 0),
          child: Text(day == 6 || day == 7 ? 'Демалыс күні' : 'Бұл күні сабақ жоқ',
              textAlign: TextAlign.center, style: body(15, color: C.muted)),
        ),
      for (final slot in slots)
        _SlotCard(
          slot: slot,
          bell: _bell(slot),
          teacherView: tv,
          now: today && _isNow(slot, now),
        ),
    ];
  }

  Bell? _bell(TtSlot slot) {
    final bells = s.data.shifts[slot.shift] ?? const <Bell>[];
    return slot.n <= bells.length ? bells[slot.n - 1] : null;
  }

  bool _isNow(TtSlot slot, DateTime now) {
    final b = _bell(slot);
    if (b == null) return false;
    final m = now.hour * 60 + now.minute;
    return m >= b.start && m < b.end;
  }
}

class _WhoAmI extends StatelessWidget {
  final AppState state;
  const _WhoAmI({required this.state});

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, String text, String role) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                backgroundColor: Colors.white,
                side: const BorderSide(color: C.line, width: 1.5),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.symmetric(horizontal: 18),
              ),
              onPressed: () => chooseWhoAmI(context, state, role),
              icon: Icon(icon, color: C.blue),
              label: Text(text, style: body(16, weight: FontWeight.w600)),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Сіз кімсіз?', style: head(20)),
          const SizedBox(height: 4),
          Text('Бір рет таңдасаңыз, осы жерде бірден өз кестеңіз ашылады.', style: body(14, color: C.muted)),
          const SizedBox(height: 6),
          btn(Icons.school_outlined, 'Мұғаліммін', 'teacher'),
          btn(Icons.backpack_outlined, 'Оқушымын не ата-анамын', 'student'),
        ],
      ),
    );
  }
}

class _WhoRow extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  const _WhoRow({required this.label, required this.value, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: C.line)),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: body(12, color: C.muted)),
                      Text(value, style: head(18)),
                    ],
                  ),
                ),
                Text('Өзгерту', style: body(13, weight: FontWeight.w700, color: C.blue)),
                const Icon(Icons.expand_more, color: C.blue),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DayChips extends StatelessWidget {
  final List<int> days;
  final int value;
  final int today;
  final ValueChanged<int> onChanged;
  const _DayChips({required this.days, required this.value, required this.today, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Row(
        children: [
          for (final d in days)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Semantics(
                  button: true,
                  selected: d == value,
                  label: weekdays[d - 1],
                  child: GestureDetector(
                    onTap: () => onChanged(d),
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: d == value ? C.blue : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: d == value ? C.blue : (d == today ? C.yellow : C.line), width: 1.5),
                      ),
                      child: Text(_dayShort[d - 1],
                          style: head(14, weight: FontWeight.w800, color: d == value ? Colors.white : C.ink)),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _SlotCard extends StatelessWidget {
  final TtSlot slot;
  final Bell? bell;
  final bool teacherView;
  final bool now;
  const _SlotCard({required this.slot, required this.bell, required this.teacherView, required this.now});

  @override
  Widget build(BuildContext context) {
    final subjects = slot.lessons.map((l) => l.subject).toSet();
    final fg = now ? C.onYellow : C.ink;
    final sub = now ? const Color(0xFF4D3E00) : C.muted;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 4, 16, 4),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: now ? C.yellow : Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: now ? C.yellow : C.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 64,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${slot.n}', style: head(20, color: fg)),
                if (bell != null) Text(bell!.startText, style: body(12, weight: FontWeight.w600, color: sub)),
                if (bell != null) Text(bell!.endText, style: body(12, color: sub)),
                if (teacherView) Text('${slot.shift}-ауыс.', style: body(11, color: sub)),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final subj in subjects) Text(subj, style: head(16, color: fg).copyWith(height: 1.25)),
                const SizedBox(height: 4),
                for (final l in slot.lessons)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subjects.length > 1 ? '${l.subject}: ${lessonLine(l, teacherView: teacherView)}' : lessonLine(l, teacherView: teacherView),
                      style: body(14, color: sub),
                    ),
                  ),
              ],
            ),
          ),
          if (now)
            Text('ҚАЗІР', style: body(11, weight: FontWeight.w700, color: C.onYellow).copyWith(letterSpacing: 0.5)),
        ],
      ),
    );
  }
}

/// Басты беттегі қысқа жол: «5А · Математика · 2/210» (мұғалімге) не «Математика · Дидар С. · 2/210».
String? myLessonLine(AppState s, int day, int n, String shift) {
  final st = s.settings;
  if (!st.isTeacher && !st.isStudent) return null;
  final tt = s.data.timetable;
  final slots = st.isTeacher ? forTeacher(tt, st.me, day) : forClass(tt, st.me, day);
  final slot = slots.where((x) => x.n == n && x.shift == shift).firstOrNull;
  if (slot == null) return st.isTeacher ? 'Бұл сабақта бос уақытыңыз' : null;
  final l = slot.lessons.first;
  if (st.isTeacher) return '${l.cls}${l.group.isNotEmpty ? ' (${l.group})' : ''} · ${l.subject}${l.room.isNotEmpty ? ' · ${l.room}' : ''}';
  final subj = slot.lessons.map((x) => x.subject).toSet().join(' / ');
  final rooms = slot.lessons.map((x) => x.room).where((r) => r.isNotEmpty).toSet().join(', ');
  return rooms.isEmpty ? subj : '$subj · $rooms';
}
