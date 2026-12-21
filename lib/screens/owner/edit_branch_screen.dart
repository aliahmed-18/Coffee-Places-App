import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cafe.dart';
import '../../providers/cafe_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../../widgets/photo_widgets.dart';
import 'owner_shell.dart';

/// Edit cafe branch profile: name, area, capacity, hours (via
/// availability), Wi-Fi tier, outlets, noise, prices, amenities & photos.
class EditBranchScreen extends StatefulWidget {
  const EditBranchScreen({super.key});

  @override
  State<EditBranchScreen> createState() => _EditBranchScreenState();
}

class _EditBranchScreenState extends State<EditBranchScreen> {
  final _formKey = GlobalKey<FormState>();
  late final Cafe _cafe;
  late final _name = TextEditingController(text: _cafe.name);
  late final _desc = TextEditingController(text: _cafe.description);
  late final _capacity = TextEditingController(text: '${_cafe.capacity}');
  late final _tables = TextEditingController(text: '${_cafe.tables}');
  late final _latte = TextEditingController(text: _cafe.priceSpanishLatte.toStringAsFixed(3));
  late final _espresso = TextEditingController(text: _cafe.priceEspresso.toStringAsFixed(3));
  late final _v60 = TextEditingController(text: _cafe.priceV60.toStringAsFixed(3));
  late String _area = _cafe.area;
  late double _wifi = _cafe.wifiMbps.toDouble();
  late String _outlets = _cafe.outlets;
  late String _noise = _cafe.noise;
  late int _comfort = _cafe.seatingComfort;
  late bool _parking = _cafe.parking;
  late bool _outdoor = _cafe.outdoorSeating;
  late final Set<String> _tags = {..._cafe.tags};
  late final List<Uint8List> _photos = [..._cafe.photos];
  late int _cover = _cafe.coverIndex;
  late double _open = _cafe.workingHours[0].open;
  late double _close = _cafe.workingHours[0].close;

  @override
  void initState() {
    super.initState();
    _cafe = ownerCafe(context, listen: false)!;
  }

  @override
  void dispose() {
    for (final c in [_name, _desc, _capacity, _tables, _latte, _espresso, _v60]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _price(String? v) {
    final p = double.tryParse(v ?? '');
    if (p == null || p <= 0) return 'Invalid';
    if (p > 20) return 'Too high';
    return null;
  }

  String? _int(String? v, {int min = 1, int max = 1000}) {
    final n = int.tryParse(v ?? '');
    if (n == null || n < min || n > max) return '$min–$max';
    return null;
  }

  Future<void> _pickTime(bool open) async {
    final cur = open ? _open : _close;
    final t = await showTimePicker(
        context: context, initialTime: TimeOfDay(hour: cur.floor() % 24, minute: ((cur % 1) * 60).round()));
    if (t == null) return;
    var h = t.hour + t.minute / 60;
    if (!open && h < 6) h += 24;
    setState(() => open ? _open = h : _close = h);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) {
      showSnack(context, 'Please fix the highlighted fields', icon: Icons.error_rounded, color: AppColors.berry);
      return;
    }
    if (_close <= _open) {
      showSnack(context, 'Closing time must be after opening', icon: Icons.error_rounded, color: AppColors.berry);
      return;
    }
    final hoursChanged = _open != _cafe.workingHours[0].open || _close != _cafe.workingHours[0].close;
    _cafe
      ..name = _name.text.trim()
      ..description = _desc.text.trim()
      ..area = _area
      ..capacity = int.parse(_capacity.text)
      ..tables = int.parse(_tables.text)
      ..priceSpanishLatte = double.parse(_latte.text)
      ..priceEspresso = double.parse(_espresso.text)
      ..priceV60 = double.parse(_v60.text)
      ..wifiMbps = _wifi.round()
      ..outlets = _outlets
      ..noise = _noise
      ..seatingComfort = _comfort
      ..parking = _parking
      ..outdoorSeating = _outdoor
      ..tags = _tags.toList()
      ..photos = _photos
      ..coverIndex = _cover;
    if (hoursChanged) {
      for (final d in _cafe.workingHours) {
        d.open = _open;
        d.close = _close;
      }
    }
    await context.read<CafeProvider>().saveCafe(_cafe);
    if (!mounted) return;
    showSnack(context, 'Branch profile saved');
    Navigator.pop(context);
  }

  Widget _title(String t) => Padding(
        padding: const EdgeInsets.fromLTRB(0, 22, 0, 10),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
      );

  @override
  Widget build(BuildContext context) {
    final wifiTier = _wifi <= 0 ? 'No Wi-Fi' : _wifi < 25 ? 'Basic' : _wifi < 75 ? 'Fast' : 'Ultra';
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit branch'),
        actions: [TextButton(onPressed: _save, child: const Text('Save', style: TextStyle(fontWeight: FontWeight.w900)))],
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 40), children: [
          // ------------------------------------------------ photos
          _title('Interior & menu photos'),
          PhotoStrip(
            photos: _photos,
            heroPrefix: 'edit-branch',
            size: 100,
            onAdd: () async {
              final b = await pickPhoto(context);
              if (b != null) setState(() => _photos.add(b));
            },
            onRemove: (i) => setState(() => _photos.removeAt(i)),
          ),
          const SizedBox(height: 8),
          const Text('The first photo is used as the cover. Without photos a colour cover is shown:',
              style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (var i = 0; i < AppColors.coverGradients.length; i++)
              GestureDetector(
                onTap: () => setState(() => _cover = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: AppColors.gradientFor(i)),
                    shape: BoxShape.circle,
                    border: Border.all(color: _cover == i ? AppColors.caramel : Colors.transparent, width: 3),
                  ),
                ),
              ),
          ]),
          // ------------------------------------------------ basics
          _title('Basics'),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Cafe name', prefixIcon: Icon(Icons.storefront_rounded)),
            validator: (v) => (v == null || v.trim().length < 3) ? 'Enter a name' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _area,
            decoration: const InputDecoration(labelText: 'Neighbourhood / area', prefixIcon: Icon(Icons.place_rounded)),
            items: CafeOptions.areas.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
            onChanged: (v) => setState(() => _area = v ?? _area),
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _desc,
            maxLines: 3,
            maxLength: 300,
            decoration: const InputDecoration(labelText: 'Description', alignLabelWithHint: true),
          ),
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: _capacity,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Seating capacity'),
                validator: (v) => _int(v, max: 500),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _tables,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Bookable tables'),
                validator: (v) => _int(v, max: 100),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickTime(true),
                icon: const Icon(Icons.wb_sunny_rounded, size: 18),
                label: Text('Opens ${Fmt.hour(_open)}'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickTime(false),
                icon: const Icon(Icons.nightlight_round, size: 18),
                label: Text('Closes ${Fmt.hour(_close)}'),
              ),
            ),
          ]),
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text('Applies to every day. Set per-day hours in Bookings > Availability.',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
          ),
          // ------------------------------------------------ prices
          _title('Drink prices (BHD)'),
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: _latte,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Spanish Latte'),
                validator: _price,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                controller: _espresso,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'Espresso'),
                validator: _price,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextFormField(
                controller: _v60,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(labelText: 'V60'),
                validator: _price,
              ),
            ),
          ]),
          // ------------------------------------------------ work & study
          _title('Work & study amenities'),
          Row(children: [
            const Icon(Icons.wifi_rounded, color: AppColors.coffee),
            const SizedBox(width: 8),
            Text('Wi-Fi: ${_wifi.round()} Mbps', style: const TextStyle(fontWeight: FontWeight.w800)),
            const Spacer(),
            Pill(wifiTier, color: AppColors.sky),
          ]),
          Slider(
            value: _wifi,
            min: 0,
            max: 300,
            divisions: 30,
            label: '${_wifi.round()} Mbps',
            onChanged: (v) => setState(() => _wifi = v),
          ),
          const Text('Power outlets', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: [for (final o in CafeOptions.outlets) ButtonSegment(value: o, label: Text(o))],
            selected: {_outlets},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _outlets = s.first),
          ),
          const SizedBox(height: 14),
          const Text('Noise level', style: TextStyle(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: [for (final o in CafeOptions.noise) ButtonSegment(value: o, label: Text(o))],
            selected: {_noise},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _noise = s.first),
          ),
          const SizedBox(height: 14),
          Row(children: [
            const Expanded(child: Text('Seating comfort', style: TextStyle(fontWeight: FontWeight.w800))),
            StarInput(value: _comfort, size: 28, onChanged: (v) => setState(() => _comfort = v)),
          ]),
          // ------------------------------------------------ convenience
          _title('Convenience'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.local_parking_rounded, color: AppColors.mocha),
            title: const Text('Parking available', style: TextStyle(fontWeight: FontWeight.w700)),
            value: _parking,
            onChanged: (v) => setState(() => _parking = v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.deck_rounded, color: AppColors.mocha),
            title: const Text('Outdoor seating', style: TextStyle(fontWeight: FontWeight.w700)),
            value: _outdoor,
            onChanged: (v) => setState(() => _outdoor = v),
          ),
          _title('Category tags'),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final t in CafeOptions.tags)
              FilterChip(
                label: Text(t),
                selected: _tags.contains(t),
                labelStyle: TextStyle(color: _tags.contains(t) ? Colors.white : AppColors.textDark, fontWeight: FontWeight.w700),
                onSelected: (v) => setState(() => v ? _tags.add(t) : _tags.remove(t)),
              ),
          ]),
          const SizedBox(height: 28),
          ElevatedButton(onPressed: _save, child: const Text('Save branch profile')),
        ]),
      ),
    );
  }
}
