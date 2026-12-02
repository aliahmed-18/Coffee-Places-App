import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cafe.dart';
import '../../providers/cafe_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import 'owner_shell.dart';

/// Barista availability: weekly working hours and blocked slots
/// (e.g. private events). Both feed the booking slot engine.
class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  late List<WorkingDay> _hours;
  bool _dirty = false;

  @override
  void initState() {
    super.initState();
    _hours = ownerCafe(context, listen: false)!.workingHours.map((w) => w.copy()).toList();
  }

  Future<double?> _pickHour(double current, {bool allowNextDay = false}) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.floor() % 24, minute: ((current % 1) * 60).round()),
    );
    if (t == null) return null;
    var h = t.hour + t.minute / 60;
    if (allowNextDay && h < 6) h += 24; // closing after midnight
    return h;
  }

  Future<void> _save() async {
    final cafe = ownerCafe(context, listen: false)!;
    cafe.workingHours = _hours;
    await context.read<CafeProvider>().saveCafe(cafe);
    if (!mounted) return;
    setState(() => _dirty = false);
    showSnack(context, 'Working hours saved');
  }

  Future<void> _addBlock(Cafe cafe) async {
    final result = await showModalBottomSheet<BlockedSlot>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _BlockForm(cafe: cafe),
    );
    if (result == null || !mounted) return;
    await context.read<CafeProvider>().addBlockedSlot(cafe, result);
    if (mounted) showSnack(context, 'Slot blocked – customers can no longer book it');
  }

  @override
  Widget build(BuildContext context) {
    final cafe = ownerCafe(context)!;
    final blocks = [...cafe.blockedSlots]..sort((a, b) => a.date.compareTo(b.date));
    final upcoming = blocks.where((b) => !dateOnly(b.date).isBefore(dateOnly(DateTime.now()))).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Availability')),
      floatingActionButton: AnimatedScale(
        scale: _dirty ? 1 : 0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        child: FloatingActionButton.extended(
          onPressed: _save,
          icon: const Icon(Icons.save_rounded),
          label: const Text('Save hours'),
        ),
      ),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 100), children: [
        const Text('Working hours', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
        const SizedBox(height: 4),
        const Text('Bookings can only be made inside these hours.', style: TextStyle(color: AppColors.textMuted)),
        const SizedBox(height: 12),
        Card(
          child: Column(children: [
            for (var i = 0; i < 7; i++) ...[
              if (i > 0) const Divider(indent: 16, endIndent: 16),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                child: Row(children: [
                  SizedBox(
                    width: 48,
                    child: Text(Fmt.weekdays[i], style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  Expanded(
                    child: _hours[i].closed
                        ? const Text('Closed', style: TextStyle(color: AppColors.berry, fontWeight: FontWeight.w700))
                        : Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [
                            TextButton(
                              onPressed: () async {
                                final h = await _pickHour(_hours[i].open);
                                if (h != null && h < _hours[i].close) {
                                  setState(() {
                                    _hours[i].open = h;
                                    _dirty = true;
                                  });
                                }
                              },
                              child: Text(Fmt.hour(_hours[i].open)),
                            ),
                            const Text('–'),
                            TextButton(
                              onPressed: () async {
                                final h = await _pickHour(_hours[i].close, allowNextDay: true);
                                if (h != null && h > _hours[i].open) {
                                  setState(() {
                                    _hours[i].close = h;
                                    _dirty = true;
                                  });
                                }
                              },
                              child: Text(Fmt.hour(_hours[i].close)),
                            ),
                          ]),
                  ),
                  Switch(
                    value: !_hours[i].closed,
                    onChanged: (v) => setState(() {
                      _hours[i].closed = !v;
                      _dirty = true;
                    }),
                  ),
                ]),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => setState(() {
              for (var i = 1; i < 7; i++) {
                _hours[i] = _hours[0].copy();
              }
              _dirty = true;
            }),
            icon: const Icon(Icons.copy_all_rounded, size: 18),
            label: const Text('Copy Monday to all days'),
          ),
        ),
        const SizedBox(height: 18),
        Row(children: [
          const Expanded(
            child: Text('Blocked slots', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          ),
          FilledButton.icon(
            onPressed: () => _addBlock(cafe),
            icon: const Icon(Icons.block_rounded, size: 18),
            label: const Text('Block time'),
          ),
        ]),
        const SizedBox(height: 4),
        const Text('Private events, maintenance, staff training…', style: TextStyle(color: AppColors.textMuted)),
        const SizedBox(height: 12),
        if (upcoming.isEmpty)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Text('No upcoming blocked slots.', style: TextStyle(color: AppColors.textMuted)),
          ),
        for (var i = 0; i < upcoming.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FadeSlideIn(
              index: i,
              child: Dismissible(
                key: ValueKey(upcoming[i].id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  decoration: BoxDecoration(color: AppColors.berry, borderRadius: BorderRadius.circular(20)),
                  child: const Icon(Icons.delete_rounded, color: Colors.white),
                ),
                onDismissed: (_) {
                  context.read<CafeProvider>().removeBlockedSlot(cafe, upcoming[i].id);
                  showSnack(context, 'Slot unblocked');
                },
                child: Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0x22C0392B),
                      child: Icon(Icons.block_rounded, color: AppColors.berry),
                    ),
                    title: Text(upcoming[i].reason, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text(
                        '${Fmt.weekdayDate(upcoming[i].date)} · ${Fmt.hoursRange(upcoming[i].startHour, upcoming[i].endHour)}'),
                    trailing: const Icon(Icons.swipe_left_rounded, color: AppColors.textMuted, size: 18),
                  ),
                ),
              ),
            ),
          ),
      ]),
    );
  }
}

class _BlockForm extends StatefulWidget {
  final Cafe cafe;
  const _BlockForm({required this.cafe});

  @override
  State<_BlockForm> createState() => _BlockFormState();
}

class _BlockFormState extends State<_BlockForm> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController(text: 'Private event');
  DateTime _date = dateOnly(DateTime.now().add(const Duration(days: 1)));
  late double _start;
  late double _end;

  @override
  void initState() {
    super.initState();
    final wh = widget.cafe.hoursFor(_date);
    _start = (wh.open.ceil() + 2).toDouble();
    _end = _start + 2;
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _time(bool start) async {
    final cur = start ? _start : _end;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay(hour: cur.floor() % 24, minute: ((cur % 1) * 60).round()));
    if (t == null) return;
    var h = t.hour + t.minute / 60;
    if (!start && h <= _start && h < 6) h += 24;
    setState(() => start ? _start = h : _end = h);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _formKey,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Block a time slot', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          const SizedBox(height: 16),
          TextFormField(
            controller: _reason,
            decoration: const InputDecoration(labelText: 'Reason', prefixIcon: Icon(Icons.event_busy_rounded)),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter a reason' : null,
          ),
          const SizedBox(height: 12),
          ListTile(
            tileColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            leading: const Icon(Icons.calendar_today_rounded, color: AppColors.coffee),
            title: Text(Fmt.weekdayDate(_date), style: const TextStyle(fontWeight: FontWeight.w800)),
            trailing: const Icon(Icons.edit_rounded, size: 18),
            onTap: () async {
              final d = await showDatePicker(
                context: context,
                initialDate: _date,
                firstDate: dateOnly(DateTime.now()),
                lastDate: DateTime.now().add(const Duration(days: 180)),
              );
              if (d != null) setState(() => _date = d);
            },
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton(onPressed: () => _time(true), child: Text('From ${Fmt.hour(_start)}')),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton(onPressed: () => _time(false), child: Text('To ${Fmt.hour(_end)}')),
            ),
          ]),
          if (_end <= _start)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('End time must be after start time', style: TextStyle(color: AppColors.berry)),
            ),
          const SizedBox(height: 18),
          ElevatedButton(
            onPressed: () {
              if (!_formKey.currentState!.validate() || _end <= _start) return;
              Navigator.pop(
                context,
                BlockedSlot(id: newId('blk'), date: _date, startHour: _start, endHour: _end, reason: _reason.text.trim()),
              );
            },
            child: const Text('Block slot'),
          ),
        ]),
      ),
    );
  }
}
