import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/app_user.dart';
import '../../models/booking.dart';
import '../../providers/auth_provider.dart';
import '../../providers/booking_provider.dart';
import '../../providers/cafe_provider.dart';
import '../../routes.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/cafe_widgets.dart';
import '../../widgets/common.dart';

/// Create a table reservation (customer or barista) or reschedule an
/// existing one. Only slots inside working hours, not blocked by the
/// barista and with free tables can be picked.
class BookingFormScreen extends StatefulWidget {
  final BookingArgs args;
  const BookingFormScreen({super.key, required this.args});

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _note = TextEditingController();
  final _guestName = TextEditingController();
  DateTime _day = dateOnly(DateTime.now());
  double? _hour;
  double _duration = 2;
  int _party = 2;
  int _repeatWeeks = 0;
  bool _saving = false;
  Booking? _existing;

  bool get _isReschedule => widget.args.rescheduleBookingId != null;

  @override
  void initState() {
    super.initState();
    if (_isReschedule) {
      _existing = context.read<BookingProvider>().byId(widget.args.rescheduleBookingId!);
      if (_existing != null) {
        _day = _existing!.date.isBefore(dateOnly(DateTime.now())) ? dateOnly(DateTime.now()) : _existing!.date;
        _duration = _existing!.duration;
        _party = _existing!.partySize;
        _note.text = _existing!.note;
      }
    }
  }

  @override
  void dispose() {
    _note.dispose();
    _guestName.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _day,
      firstDate: dateOnly(DateTime.now()),
      lastDate: DateTime.now().add(const Duration(days: 120)),
    );
    if (d != null) {
      setState(() {
        _day = d;
        _hour = null;
      });
    }
  }

  Future<void> _submit() async {
    final user = context.read<AuthProvider>().currentUser!;
    final cafe = context.read<CafeProvider>().byId(widget.args.cafeId)!;
    final bookings = context.read<BookingProvider>();
    if (!_formKey.currentState!.validate()) return;
    if (_hour == null) {
      showSnack(context, 'Please pick a time slot', icon: Icons.info_rounded);
      return;
    }
    setState(() => _saving = true);

    if (_isReschedule && _existing != null) {
      final err = await bookings.reschedule(_existing!, cafe, _day, _hour!);
      if (!mounted) return;
      setState(() => _saving = false);
      if (err != null) {
        showSnack(context, err, icon: Icons.error_rounded, color: AppColors.berry);
        return;
      }
      await _showSuccess('Booking rescheduled', '${Fmt.weekdayDate(_day)} at ${Fmt.hour(_hour!)}');
      return;
    }

    // Owners book on behalf of a walk-in / phone guest.
    final customer = user.isOwner
        ? AppUser(
            id: 'walkin_${_guestName.text.trim().toLowerCase().replaceAll(' ', '_')}',
            role: UserRole.customer,
            name: _guestName.text.trim(),
            email: '',
            phone: '',
            passwordHash: '',
            salt: '',
          )
        : user;
    final r = await bookings.create(
      cafe: cafe,
      customer: customer,
      day: _day,
      hour: _hour!,
      duration: _duration,
      partySize: _party,
      note: _note.text.trim(),
      createdBy: user.isOwner ? 'owner' : 'customer',
      repeatWeeks: _repeatWeeks,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (r.created == 0) {
      showSnack(context, 'That slot was just taken – pick another', icon: Icons.error_rounded, color: AppColors.berry);
      return;
    }
    final extra = r.skipped.isEmpty
        ? ''
        : '\n${r.skipped.length} week(s) skipped (unavailable): ${r.skipped.map(Fmt.dayMonth).join(', ')}';
    await _showSuccess(
      r.created > 1 ? '${r.created} weekly bookings confirmed' : 'Table booked!',
      '${cafe.name}\n${Fmt.weekdayDate(_day)} · ${Fmt.hoursRange(_hour!, _hour! + _duration)} · $_party guests$extra',
    );
  }

  Future<void> _showSuccess(String title, String msg) async {
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 700),
            curve: Curves.elasticOut,
            builder: (_, v, child) => Transform.scale(scale: v, child: child),
            child: Container(
              width: 84,
              height: 84,
              decoration: const BoxDecoration(color: AppColors.mintSoft, shape: BoxShape.circle),
              child: const Icon(Icons.check_rounded, color: AppColors.mint, size: 52),
            ),
          ),
          const SizedBox(height: 16),
          Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.textMuted, height: 1.4)),
        ]),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Done')),
        ],
      ),
    );
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final cafe = context.watch<CafeProvider>().byId(widget.args.cafeId);
    final bookings = context.watch<BookingProvider>();
    final isOwner = context.watch<AuthProvider>().isOwner;
    if (cafe == null) return const Scaffold();
    final slots = bookings.slotsFor(cafe, _day, _duration, ignoreBookingId: _existing?.id);
    if (_hour != null && !slots.any((s) => s.hour == _hour && s.available)) _hour = null;
    final days = List.generate(21, (i) => dateOnly(DateTime.now()).add(Duration(days: i)));

    return Scaffold(
      appBar: AppBar(title: Text(_isReschedule ? 'Reschedule booking' : 'Book a table')),
      body: Form(
        key: _formKey,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 30), children: [
          // cafe summary
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                SizedBox(width: 64, child: CafeCover(cafe: cafe, height: 64, borderRadius: BorderRadius.circular(14))),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(cafe.name, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                    Text('${cafe.area} · ${cafe.tables} tables · ${cafe.capacity} seats',
                        style: const TextStyle(color: AppColors.textMuted)),
                  ]),
                ),
              ]),
            ),
          ),
          if (_isReschedule && _existing != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.latte.withValues(alpha: 0.4), borderRadius: BorderRadius.circular(14)),
                child: Text(
                    'Currently: ${Fmt.weekdayDate(_existing!.date)} at ${Fmt.hour(_existing!.startHour)} · ${_existing!.customerName}',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ),
          if (isOwner && !_isReschedule) ...[
            const SizedBox(height: 16),
            TextFormField(
              controller: _guestName,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Guest name', prefixIcon: Icon(Icons.person_rounded)),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter the guest\'s name' : null,
            ),
          ],
          // ------------------------------------------------ date
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
            child: Row(children: [
              const Expanded(child: Text('Date', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16))),
              TextButton.icon(
                onPressed: _pickDate,
                icon: const Icon(Icons.calendar_month_rounded, size: 18),
                label: Text(Fmt.monthYear(_day)),
              ),
            ]),
          ),
          SizedBox(
            height: 78,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: days.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final d = days[i];
                final sel = sameDay(d, _day);
                final closed = cafe.hoursFor(d).closed;
                return GestureDetector(
                  onTap: () => setState(() {
                    _day = d;
                    _hour = null;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    width: 58,
                    decoration: BoxDecoration(
                      color: sel ? AppColors.coffee : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: sel ? AppColors.coffee : AppColors.divider),
                    ),
                    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Text(i == 0 ? 'Today' : Fmt.weekdays[d.weekday - 1],
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: sel ? AppColors.latte : AppColors.textMuted)),
                      const SizedBox(height: 2),
                      Text('${d.day}',
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              color: sel ? Colors.white : (closed ? AppColors.textMuted : AppColors.textDark))),
                    ]),
                  ),
                );
              },
            ),
          ),
          // ------------------------------------------------ duration & party
          const SizedBox(height: 20),
          Row(children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Duration', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                const SizedBox(height: 8),
                SegmentedButton<double>(
                  segments: const [
                    ButtonSegment(value: 1, label: Text('1h')),
                    ButtonSegment(value: 2, label: Text('2h')),
                    ButtonSegment(value: 3, label: Text('3h')),
                  ],
                  selected: {_duration},
                  onSelectionChanged: _isReschedule
                      ? null
                      : (s) => setState(() {
                            _duration = s.first;
                            _hour = null;
                          }),
                  showSelectedIcon: false,
                ),
              ]),
            ),
            const SizedBox(width: 16),
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Guests', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.divider)),
                child: Row(children: [
                  IconButton(
                    onPressed: _party > 1 && !_isReschedule ? () => setState(() => _party--) : null,
                    icon: const Icon(Icons.remove_rounded),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                    child: Text('$_party',
                        key: ValueKey(_party), style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                  ),
                  IconButton(
                    onPressed: _party < 8 && !_isReschedule ? () => setState(() => _party++) : null,
                    icon: const Icon(Icons.add_rounded),
                  ),
                ]),
              ),
            ]),
          ]),
          // ------------------------------------------------ slots
          Padding(
            padding: const EdgeInsets.fromLTRB(0, 20, 0, 10),
            child: Row(children: [
              const Expanded(
                child: Text('Available times', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
              ),
              Text(Fmt.weekdayDate(_day), style: const TextStyle(color: AppColors.textMuted)),
            ]),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: slots.isEmpty
                ? Container(
                    key: const ValueKey('closed'),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(color: AppColors.berry.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
                    child: const Text('The cafe is closed on this day.',
                        style: TextStyle(color: AppColors.berry, fontWeight: FontWeight.w700)),
                  )
                : Wrap(
                    key: ValueKey('${_day.toIso8601String()}-$_duration'),
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final s in slots)
                        Tooltip(
                          message: s.available ? '${s.tablesLeft} tables left' : (s.reason ?? 'Unavailable'),
                          child: ChoiceChip(
                            label: Column(mainAxisSize: MainAxisSize.min, children: [
                              Text(Fmt.hour(s.hour),
                                  style: TextStyle(
                                    decoration: s.available ? null : TextDecoration.lineThrough,
                                    fontWeight: FontWeight.w800,
                                    color: _hour == s.hour
                                        ? Colors.white
                                        : s.available
                                            ? AppColors.textDark
                                            : AppColors.textMuted,
                                  )),
                              if (!s.available && s.reason != null && s.reason!.startsWith('Blocked'))
                                const Text('blocked', style: TextStyle(fontSize: 10, color: AppColors.berry)),
                              if (!s.available && s.reason == 'Fully booked')
                                const Text('full', style: TextStyle(fontSize: 10, color: AppColors.berry)),
                            ]),
                            selected: _hour == s.hour,
                            showCheckmark: false,
                            onSelected: s.available ? (_) => setState(() => _hour = s.hour) : null,
                          ),
                        ),
                    ],
                  ),
          ),
          // ------------------------------------------------ recurring
          if (!_isReschedule) ...[
            const SizedBox(height: 20),
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(children: [
                  const Icon(Icons.repeat_rounded, color: AppColors.coffee),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Repeat weekly', style: TextStyle(fontWeight: FontWeight.w800)),
                      Text('Great for regular study sessions', style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
                    ]),
                  ),
                  DropdownButton<int>(
                    value: _repeatWeeks,
                    underline: const SizedBox(),
                    items: [
                      for (final w in [0, 1, 2, 3, 4])
                        DropdownMenuItem(value: w, child: Text(w == 0 ? 'No' : '+$w weeks')),
                    ],
                    onChanged: (v) => setState(() => _repeatWeeks = v ?? 0),
                  ),
                ]),
              ),
            ),
          ],
          const SizedBox(height: 16),
          TextFormField(
            controller: _note,
            maxLines: 2,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Note for the barista (optional)',
              hintText: 'e.g. near a power outlet, quiet corner…',
              prefixIcon: Icon(Icons.sticky_note_2_rounded),
            ),
          ),
          const SizedBox(height: 8),
          ElevatedButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                : Text(_hour == null
                    ? 'Pick a time'
                    : _isReschedule
                        ? 'Move to ${Fmt.hour(_hour!)}'
                        : 'Confirm · ${Fmt.hour(_hour!)}'),
          ),
        ]),
      ),
    );
  }
}
