import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/booking.dart';
import '../../models/cafe.dart';
import '../../providers/booking_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/booking_widgets.dart';
import '../../widgets/common.dart';
import 'booking_actions_sheet.dart';
import 'owner_shell.dart';

enum CalView { day, week, month }

/// Booking calendar with Daily / Weekly / Monthly views, blocked slots,
/// and quick access to availability settings.
class OwnerCalendarScreen extends StatefulWidget {
  const OwnerCalendarScreen({super.key});

  @override
  State<OwnerCalendarScreen> createState() => _OwnerCalendarScreenState();
}

class _OwnerCalendarScreenState extends State<OwnerCalendarScreen> {
  CalView _view = CalView.week;
  DateTime _anchor = dateOnly(DateTime.now());

  void _shift(int dir) {
    setState(() {
      switch (_view) {
        case CalView.day:
          _anchor = _anchor.add(Duration(days: dir));
          break;
        case CalView.week:
          _anchor = _anchor.add(Duration(days: 7 * dir));
          break;
        case CalView.month:
          _anchor = DateTime(_anchor.year, _anchor.month + dir, 1);
          break;
      }
    });
  }

  void _openDay(DateTime d) => setState(() {
        _anchor = d;
        _view = CalView.day;
      });

  String get _title {
    switch (_view) {
      case CalView.day:
        return Fmt.weekdayDate(_anchor);
      case CalView.week:
        final s = startOfWeek(_anchor);
        final e = s.add(const Duration(days: 6));
        return '${Fmt.dayMonth(s)} – ${Fmt.dayMonth(e)}';
      case CalView.month:
        return Fmt.monthYear(_anchor);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cafe = ownerCafe(context)!;
    final bp = context.watch<BookingProvider>();

    Widget body;
    switch (_view) {
      case CalView.day:
        body = _DayView(key: ValueKey('d$_anchor'), cafe: cafe, day: _anchor, bookings: bp.onDay(cafe.id, _anchor));
        break;
      case CalView.week:
        body = _WeekView(key: ValueKey('w$_anchor'), cafe: cafe, anchor: _anchor, bp: bp, onDay: _openDay);
        break;
      case CalView.month:
        body = _MonthView(key: ValueKey('m$_anchor'), cafe: cafe, anchor: _anchor, bp: bp, onDay: _openDay);
        break;
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.bookingForm, arguments: BookingArgs(cafe.id)),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New booking'),
      ),
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 0),
            child: Row(children: [
              Expanded(child: Text('Bookings', style: Theme.of(context).textTheme.headlineMedium)),
              TextButton.icon(
                onPressed: () => Navigator.of(context).pushNamed(AppRoutes.availability),
                icon: const Icon(Icons.tune_rounded, size: 18),
                label: const Text('Availability'),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: SegmentedButton<CalView>(
              segments: const [
                ButtonSegment(value: CalView.day, label: Text('Day'), icon: Icon(Icons.view_day_rounded)),
                ButtonSegment(value: CalView.week, label: Text('Week'), icon: Icon(Icons.view_week_rounded)),
                ButtonSegment(value: CalView.month, label: Text('Month'), icon: Icon(Icons.calendar_view_month_rounded)),
              ],
              selected: {_view},
              showSelectedIcon: false,
              onSelectionChanged: (s) => setState(() => _view = s.first),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 6, 8, 0),
            child: Row(children: [
              IconButton(onPressed: () => _shift(-1), icon: const Icon(Icons.chevron_left_rounded)),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: Text(_title,
                      key: ValueKey(_title),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                ),
              ),
              TextButton(
                  onPressed: () => setState(() => _anchor = dateOnly(DateTime.now())), child: const Text('Today')),
              IconButton(onPressed: () => _shift(1), icon: const Icon(Icons.chevron_right_rounded)),
            ]),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              transitionBuilder: (c, a) => FadeTransition(opacity: a, child: c),
              child: body,
            ),
          ),
        ]),
      ),
    );
  }
}

// ============================================================== DAY VIEW
class _DayView extends StatelessWidget {
  final Cafe cafe;
  final DateTime day;
  final List<Booking> bookings;
  const _DayView({super.key, required this.cafe, required this.day, required this.bookings});

  @override
  Widget build(BuildContext context) {
    final hours = cafe.hoursFor(day);
    final blocks = cafe.blockedSlots.where((s) => sameDay(s.date, day)).toList();
    final active = bookings.where((b) => b.status != BookingStatus.cancelled).toList();
    final guests = active.fold<int>(0, (s, b) => s + b.partySize);

    return ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 100), children: [
      Wrap(spacing: 6, runSpacing: 6, children: [
        Pill(hours.closed ? 'Closed' : Fmt.hoursRange(hours.open, hours.close),
            icon: Icons.schedule_rounded, color: hours.closed ? AppColors.berry : AppColors.mocha),
        Pill('${active.length} bookings', icon: Icons.event_seat_rounded, color: AppColors.sky),
        Pill('$guests guests', icon: Icons.group_rounded, color: AppColors.mint),
      ]),
      const SizedBox(height: 14),
      for (final s in blocks)
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.berry.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.berry.withValues(alpha: 0.3)),
            ),
            child: Row(children: [
              const Icon(Icons.block_rounded, color: AppColors.berry),
              const SizedBox(width: 10),
              Expanded(
                child: Text('Blocked ${Fmt.hoursRange(s.startHour, s.endHour)} · ${s.reason}',
                    style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.berry)),
              ),
            ]),
          ),
        ),
      if (bookings.isEmpty)
        const EmptyState(icon: Icons.event_available_rounded, title: 'No bookings', message: 'This day is wide open.'),
      for (var i = 0; i < bookings.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FadeSlideIn(
            index: i,
            child: BookingCard(
              booking: bookings[i],
              showCustomer: true,
              onTap: () => showBookingActions(context, bookings[i]),
            ),
          ),
        ),
    ]);
  }
}

// ============================================================== WEEK VIEW
class _WeekView extends StatelessWidget {
  final Cafe cafe;
  final DateTime anchor;
  final BookingProvider bp;
  final ValueChanged<DateTime> onDay;
  const _WeekView({super.key, required this.cafe, required this.anchor, required this.bp, required this.onDay});

  @override
  Widget build(BuildContext context) {
    final start = startOfWeek(anchor);
    final days = List.generate(7, (i) => start.add(Duration(days: i)));
    final perDay = [for (final d in days) bp.onDay(cafe.id, d, includeCancelled: false)];
    final minOpen = cafe.workingHours.where((w) => !w.closed).map((w) => w.open.floor()).fold<int>(24, (a, b) => b < a ? b : a);
    final maxClose = cafe.workingHours.where((w) => !w.closed).map((w) => w.close.ceil()).fold<int>(0, (a, b) => b > a ? b : a);
    final hours = [for (var h = minOpen; h < maxClose; h++) h];
    final today = DateTime.now();

    return ListView(padding: const EdgeInsets.fromLTRB(12, 4, 12, 100), children: [
      // day headers with counts
      Row(children: [
        const SizedBox(width: 46),
        for (var i = 0; i < 7; i++)
          Expanded(
            child: GestureDetector(
              onTap: () => onDay(days[i]),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2),
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration: BoxDecoration(
                  color: sameDay(days[i], today) ? AppColors.coffee : Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Column(children: [
                  Text(Fmt.weekdays[i].substring(0, 2),
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: sameDay(days[i], today) ? AppColors.latte : AppColors.textMuted)),
                  Text('${days[i].day}',
                      style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: sameDay(days[i], today) ? Colors.white : AppColors.textDark)),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                    decoration: BoxDecoration(
                      color: perDay[i].isEmpty ? Colors.transparent : AppColors.caramel,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(perDay[i].isEmpty ? '–' : '${perDay[i].length}',
                        style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w900,
                            color: perDay[i].isEmpty ? AppColors.textMuted : Colors.white)),
                  ),
                ]),
              ),
            ),
          ),
      ]),
      const SizedBox(height: 8),
      // hour grid
      for (final h in hours)
        SizedBox(
          height: 40,
          child: Row(children: [
            SizedBox(
              width: 46,
              child: Text(Fmt.hour(h.toDouble()).replaceAll(':00', ''),
                  style: const TextStyle(fontSize: 10, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
            ),
            for (var i = 0; i < 7; i++) Expanded(child: _cell(context, days[i], h, perDay[i])),
          ]),
        ),
      const SizedBox(height: 12),
      const Wrap(spacing: 12, runSpacing: 6, children: [
        _Legend(AppColors.sky, 'Scheduled'),
        _Legend(AppColors.amber, 'In progress'),
        _Legend(AppColors.mint, 'Completed'),
        _Legend(AppColors.berry, 'Blocked'),
        _Legend(AppColors.divider, 'Closed'),
      ]),
    ]);
  }

  Widget _cell(BuildContext context, DateTime day, int h, List<Booking> dayBookings) {
    final wh = cafe.hoursFor(day);
    final open = !wh.closed && h >= wh.open.floor() && h < wh.close;
    final blocked = cafe.blockedSlots.any((s) => s.overlaps(day, h.toDouble(), h + 1.0));
    final here = dayBookings.where((b) => b.startHour < h + 1 && b.endHour > h).toList();
    Color bg;
    if (!open) {
      bg = AppColors.divider.withValues(alpha: 0.6);
    } else if (blocked) {
      bg = AppColors.berry.withValues(alpha: 0.25);
    } else if (here.isEmpty) {
      bg = Colors.white;
    } else {
      final status = here.any((b) => b.status == BookingStatus.inProgress)
          ? BookingStatus.inProgress
          : here.every((b) => b.status == BookingStatus.completed)
              ? BookingStatus.completed
              : BookingStatus.scheduled;
      final load = (here.length / cafe.tables).clamp(0.25, 1.0);
      bg = BookingStatus.color(status).withValues(alpha: 0.25 + 0.6 * load);
    }
    return GestureDetector(
      onTap: () => onDay(day),
      child: Container(
        margin: const EdgeInsets.all(1.5),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(6)),
        alignment: Alignment.center,
        child: here.isEmpty
            ? (blocked ? const Icon(Icons.block_rounded, size: 12, color: AppColors.berry) : null)
            : Text('${here.length}',
                style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: Colors.white)),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend(this.color, this.label);

  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 12, height: 12, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
      ]);
}

// ============================================================== MONTH VIEW
class _MonthView extends StatelessWidget {
  final Cafe cafe;
  final DateTime anchor;
  final BookingProvider bp;
  final ValueChanged<DateTime> onDay;
  const _MonthView({super.key, required this.cafe, required this.anchor, required this.bp, required this.onDay});

  @override
  Widget build(BuildContext context) {
    final first = DateTime(anchor.year, anchor.month, 1);
    final daysInMonth = DateTime(anchor.year, anchor.month + 1, 0).day;
    final leading = first.weekday - 1;
    final cells = leading + daysInMonth;
    final today = DateTime.now();
    final monthBookings = bp
        .forCafe(cafe.id)
        .where((b) => b.date.year == anchor.year && b.date.month == anchor.month && b.status != BookingStatus.cancelled)
        .toList();
    final maxPerDay = List.generate(daysInMonth, (i) => monthBookings.where((b) => b.date.day == i + 1).length)
        .fold<int>(1, (a, b) => b > a ? b : a);

    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 100), children: [
      Row(children: [
        for (final w in Fmt.weekdays)
          Expanded(
            child: Center(
              child: Text(w.substring(0, 2),
                  style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textMuted, fontSize: 12)),
            ),
          ),
      ]),
      const SizedBox(height: 6),
      GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, childAspectRatio: 0.82),
        itemCount: (cells / 7).ceil() * 7,
        itemBuilder: (_, i) {
          final dayNum = i - leading + 1;
          if (dayNum < 1 || dayNum > daysInMonth) return const SizedBox();
          final d = DateTime(anchor.year, anchor.month, dayNum);
          final list = monthBookings.where((b) => b.date.day == dayNum).toList();
          final isToday = sameDay(d, today);
          final closed = cafe.hoursFor(d).closed;
          final blocked = cafe.blockedSlots.any((s) => sameDay(s.date, d));
          final intensity = list.length / maxPerDay;
          return GestureDetector(
            onTap: () => onDay(d),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              margin: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                color: list.isEmpty
                    ? (closed ? AppColors.divider : Colors.white)
                    : AppColors.caramel.withValues(alpha: 0.15 + 0.55 * intensity),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: isToday ? AppColors.coffee : Colors.transparent, width: 2),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text('$dayNum', style: TextStyle(fontWeight: isToday ? FontWeight.w900 : FontWeight.w700)),
                const SizedBox(height: 2),
                if (list.isNotEmpty)
                  Text('${list.length}',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.espresso)),
                if (blocked) const Icon(Icons.block_rounded, size: 11, color: AppColors.berry),
              ]),
            ),
          );
        },
      ),
      const SizedBox(height: 16),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            _sum('Bookings', '${monthBookings.length}'),
            _sum('Completed', '${monthBookings.where((b) => b.status == BookingStatus.completed).length}'),
            _sum('Guests', '${monthBookings.fold<int>(0, (s, b) => s + b.partySize)}'),
            _sum('Recurring', '${monthBookings.where((b) => b.isRecurring).length}'),
          ]),
        ),
      ),
    ]);
  }

  Widget _sum(String l, String v) => Expanded(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(children: [
            Text(v, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
            Text(l, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
          ]),
        ),
      );
}
