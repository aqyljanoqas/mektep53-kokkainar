import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../data/repository.dart';
import '../logic/kz.dart';
import '../logic/models.dart';
import '../logic/schedule.dart';
import '../state.dart';
import 'theme.dart';
import 'timetable_page.dart' show chooseWhoAmI;

const _monthsDat = [
  'қаңтарға', 'ақпанға', 'наурызға', 'сәуірге', 'мамырға', 'маусымға',
  'шілдеге', 'тамызға', 'қыркүйекке', 'қазанға', 'қарашаға', 'желтоқсанға',
];

String untilText(DateTime? d) => d == null ? 'Мерзімсіз' : '${d.day} ${_monthsDat[d.month - 1]} дейін';

class _Empty extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Empty(this.icon, this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(32, 60, 32, 0),
        child: Column(
          children: [
            Icon(icon, size: 48, color: C.faint),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: body(15, color: C.muted)),
          ],
        ),
      );
}

// ---------------- Хабарландырулар ----------------

class NewsPage extends StatelessWidget {
  final AppState state;
  const NewsPage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final items = state.data.activeItems(DateTime.now());
    return RefreshIndicator(
      onRefresh: () => state.refresh(force: true),
      child: ListView(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top, bottom: 24),
        children: [
          const PageTitle('Хабарландырулар', subtitle: 'Фойедегі экранмен бірдей'),
          if (state.alertNow(DateTime.now()) != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: AlertBanner(state.alertNow(DateTime.now())!.text),
            ),
          if (items.isEmpty) const _Empty(Icons.campaign_outlined, 'Әзірге хабарландыру жоқ'),
          for (final i in items)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              child: i.isCongrats ? _CongratsCard(item: i) : _AnnounceCard(item: i),
            ),
        ],
      ),
    );
  }
}

class _CongratsCard extends StatelessWidget {
  final NewsItem item;
  const _CongratsCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: C.yellow, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (item.photo != null)
            Image.network(
              Repository.photoUrl(item.photo!),
              height: 170,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.star_border_rounded, size: 18, color: C.onYellow),
                  const SizedBox(width: 6),
                  Text('ҚҰТТЫҚТАЙМЫЗ!',
                      style: head(12, color: C.onYellow).copyWith(letterSpacing: 1)),
                ]),
                const SizedBox(height: 6),
                Text(item.text, style: head(18, color: C.onYellow).copyWith(height: 1.25)),
                const SizedBox(height: 6),
                Text(untilText(item.until), style: body(12, weight: FontWeight.w600, color: const Color(0xFF5C4A00))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AnnounceCard extends StatelessWidget {
  final NewsItem item;
  const _AnnounceCard({required this.item});

  @override
  Widget build(BuildContext context) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (item.photo != null)
            Image.network(
              Repository.photoUrl(item.photo!),
              height: 170,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  const Icon(Icons.campaign_outlined, size: 18, color: C.blue),
                  const SizedBox(width: 6),
                  Text('ХАБАРЛАНДЫРУ', style: head(12, color: C.blue).copyWith(letterSpacing: 1)),
                ]),
                const SizedBox(height: 6),
                Text(item.text, style: body(16, weight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(untilText(item.until), style: body(12, color: C.muted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Мерекелер ----------------

class HolidaysPage extends StatelessWidget {
  final AppState state;
  const HolidaysPage({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final up = upcomingHolidays(now, state.data.holidays);
    return RefreshIndicator(
      onRefresh: () => state.refresh(force: true),
      child: ListView(
        padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top, bottom: 24),
        children: [
          const PageTitle('Мерекелер мен каникулдар', subtitle: 'Бұл күндері сабақ болмайды'),
          if (up.isEmpty) const _Empty(Icons.event_outlined, 'Мерекелер мен каникулдар әлі енгізілмеген'),
          if (up.isNotEmpty) _NextHoliday(h: up.first, days: daysUntil(now, up.first.from)),
          if (up.length > 1)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
              child: Text('Алдағы', style: head(14, color: C.muted)),
            ),
          for (final h in up.skip(1)) _HolidayRow(h: h, days: daysUntil(now, h.from)),
        ],
      ),
    );
  }
}

String _kind(Holiday h) => h.name.toLowerCase().contains('каникул') ? 'каникул' : 'мереке';

class _NextHoliday extends StatelessWidget {
  final Holiday h;
  final int days;
  const _NextHoliday({required this.h, required this.days});

  @override
  Widget build(BuildContext context) {
    final now = h.contains(DateTime.now());
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
      decoration: BoxDecoration(color: C.blue, borderRadius: BorderRadius.circular(22)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(now ? 'Қазір демалыс' : 'Келесі демалыс', style: body(13, weight: FontWeight.w600, color: const Color(0xFFCFE7F3))),
          const SizedBox(height: 6),
          Text(h.name, style: head(24, color: Colors.white)),
          const SizedBox(height: 10),
          if (now)
            Text(kzRange(h.from, h.to), style: body(16, weight: FontWeight.w600, color: Colors.white))
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(days <= 1 ? kzDaysLeft(days) : '$days', style: head(days <= 1 ? 32 : 44, weight: FontWeight.w900, color: C.yellow)),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(days <= 1 ? kzRange(h.from, h.to) : 'күннен кейін · ${kzRange(h.from, h.to)}',
                      style: body(15, weight: FontWeight.w600, color: Colors.white)),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

class _HolidayRow extends StatelessWidget {
  final Holiday h;
  final int days;
  const _HolidayRow({required this.h, required this.days});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: C.line),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: C.paleBlue, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.calendar_month_outlined, color: C.blue),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(h.name, style: head(16)),
                const SizedBox(height: 3),
                Text('${kzRange(h.from, h.to)} · ${_kind(h)}', style: body(13, color: C.muted)),
              ],
            ),
          ),
          Text(kzDaysLeft(days), style: body(12, weight: FontWeight.w700, color: C.blue)),
        ],
      ),
    );
  }
}

// ---------------- Баптаулар ----------------

class SettingsPage extends StatelessWidget {
  final AppState state;
  const SettingsPage({super.key, required this.state});

  Future<void> _changeWho(BuildContext context) async {
    final role = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.school_outlined, color: C.blue),
              title: Text('Мұғаліммін', style: body(16, weight: FontWeight.w600)),
              onTap: () => Navigator.pop(ctx, 'teacher'),
            ),
            ListTile(
              leading: const Icon(Icons.backpack_outlined, color: C.blue),
              title: Text('Оқушымын не ата-анамын', style: body(16, weight: FontWeight.w600)),
              onTap: () => Navigator.pop(ctx, 'student'),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (role == null || !context.mounted) return;
    await chooseWhoAmI(context, state, role);
  }

  Widget _section(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
        child: Text(t, style: head(13, color: C.muted)),
      );

  @override
  Widget build(BuildContext context) {
    final s = state.settings;
    final upd = state.data.updated;
    return ListView(
      padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top, bottom: 24),
      children: [
        const PageTitle('Баптаулар'),
        if (state.data.shiftKeys.length > 1) ...[
          _section('Менің ауысымым'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: ShiftSwitch(
              keys: state.data.shiftKeys,
              value: s.shift,
              onChanged: (k) => state.updateSettings(s.copyWith(shift: k)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text('Басты бет, виджет және хабарламалар осы ауысым бойынша',
                style: body(12, color: C.muted)),
          ),
        ],
        if (!kIsWeb) ...[
          _section('Хабарламалар'),
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: C.line),
            ),
            child: Column(
              children: [
                SwitchListTile(
                  value: s.notifyBell,
                  onChanged: (v) => state.updateSettings(s.copyWith(notifyBell: v)),
                  title: Text('Қоңырауға 5 минут қалғанда', style: body(15, weight: FontWeight.w600)),
                  subtitle: Text('Әр сабақтың соңында', style: body(12, color: C.muted)),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16, color: C.line),
                SwitchListTile(
                  value: s.notifyHoliday,
                  onChanged: (v) => state.updateSettings(s.copyWith(notifyHoliday: v)),
                  title: Text('Каникул мен мереке алдында', style: body(15, weight: FontWeight.w600)),
                  subtitle: Text('Бір күн бұрын, кешкі 19:00-де', style: body(12, color: C.muted)),
                ),
              ],
            ),
          ),
        ],
        _section('Сабақ кестесі'),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: C.line),
          ),
          child: ListTile(
            title: Text(
              s.isTeacher ? 'Мұғалім' : (s.isStudent ? 'Оқушы / ата-ана' : 'Сіз кімсіз?'),
              style: body(12, color: C.muted),
            ),
            subtitle: Text(
              s.isTeacher || s.isStudent ? s.me : 'Таңдалмаған',
              style: body(16, weight: FontWeight.w600),
            ),
            trailing: state.data.timetable.isEmpty
                ? null
                : TextButton(
                    onPressed: () => _changeWho(context),
                    child: Text(s.isTeacher || s.isStudent ? 'Өзгерту' : 'Таңдау',
                        style: body(14, weight: FontWeight.w700, color: C.blue)),
                  ),
          ),
        ),
        const SizedBox(height: 18),
        Center(
          child: Text(
            upd == null
                ? '№53 мектеп'
                : '№53 мектеп · кесте жаңартылды: ${kzDay(upd)} ${hm(upd.hour * 60 + upd.minute)}',
            style: body(12, color: C.faint),
          ),
        ),
      ],
    );
  }
}
