import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cafe.dart';
import '../../models/coffee_pass.dart';
import '../../models/menu_item.dart';
import '../../providers/cafe_provider.dart';
import '../../providers/pass_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/common.dart';
import '../../widgets/photo_widgets.dart';
import 'owner_shell.dart';

/// Service & Coffee Pass management: Menu CRUD, Pass plan CRUD and the
/// members list with the monthly cup counter.
class OfferingsScreen extends StatelessWidget {
  const OfferingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Builder(builder: (context) {
        final cafe = ownerCafe(context)!;
        return Scaffold(
          floatingActionButton: _Fab(cafe: cafe),
          body: SafeArea(
            child: Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Offerings', style: Theme.of(context).textTheme.headlineMedium),
                ),
              ),
              const TabBar(
                labelStyle: TextStyle(fontWeight: FontWeight.w800),
                indicatorSize: TabBarIndicatorSize.label,
                tabs: [
                  Tab(text: 'Menu', icon: Icon(Icons.restaurant_menu_rounded)),
                  Tab(text: 'Pass plans', icon: Icon(Icons.card_membership_rounded)),
                  Tab(text: 'Members', icon: Icon(Icons.groups_rounded)),
                ],
              ),
              Expanded(
                child: TabBarView(children: [
                  _MenuTab(cafe: cafe),
                  _PlansTab(cafe: cafe),
                  _MembersTab(cafe: cafe),
                ]),
              ),
            ]),
          ),
        );
      }),
    );
  }
}

/// FAB changes with the selected tab.
class _Fab extends StatefulWidget {
  final Cafe cafe;
  const _Fab({required this.cafe});

  @override
  State<_Fab> createState() => _FabState();
}

class _FabState extends State<_Fab> {
  TabController? _tc;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tc?.removeListener(_onTab);
    _tc = DefaultTabController.of(context)..addListener(_onTab);
  }

  void _onTab() => setState(() {});

  @override
  void dispose() {
    _tc?.removeListener(_onTab);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final i = _tc?.index ?? 0;
    return AnimatedScale(
      scale: i == 2 ? 0 : 1,
      duration: const Duration(milliseconds: 220),
      child: FloatingActionButton.extended(
        heroTag: 'offerings-fab',
        onPressed: () => i == 0 ? editMenuItem(context, widget.cafe) : editPlan(context, widget.cafe),
        icon: const Icon(Icons.add_rounded),
        label: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          child: Text(i == 0 ? 'Add item' : 'New pass', key: ValueKey(i)),
        ),
      ),
    );
  }
}

// ============================================================== MENU
Future<void> editMenuItem(BuildContext context, Cafe cafe, [MenuItem? item]) async {
  final result = await showModalBottomSheet<MenuItem>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _MenuItemForm(cafe: cafe, item: item),
  );
  if (result == null || !context.mounted) return;
  await context.read<CafeProvider>().saveMenuItem(result);
  if (context.mounted) showSnack(context, item == null ? '${result.name} added to menu' : 'Menu item updated');
}

class _MenuTab extends StatelessWidget {
  final Cafe cafe;
  const _MenuTab({required this.cafe});

  @override
  Widget build(BuildContext context) {
    final items = context.watch<CafeProvider>().menuFor(cafe.id);
    if (items.isEmpty) {
      return const EmptyState(
          icon: Icons.restaurant_menu_rounded, title: 'Empty menu', message: 'Add your first drink with the + button.');
    }
    final byCat = <String, List<MenuItem>>{};
    for (final m in items) {
      byCat.putIfAbsent(m.category, () => []).add(m);
    }
    var idx = 0;
    return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 100), children: [
      for (final entry in byCat.entries) ...[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 0, 8),
          child: Text('${entry.key} (${entry.value.length})',
              style: const TextStyle(fontWeight: FontWeight.w900, color: AppColors.mocha)),
        ),
        for (final m in entry.value)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: FadeSlideIn(
              index: idx++,
              child: Dismissible(
                key: ValueKey(m.id),
                direction: DismissDirection.endToStart,
                confirmDismiss: (_) => confirmDialog(context,
                    title: 'Delete ${m.name}?', message: 'It will be removed from your menu.', confirm: 'Delete', danger: true),
                onDismissed: (_) => context.read<CafeProvider>().deleteMenuItem(m.id),
                background: Container(
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  decoration: BoxDecoration(color: AppColors.berry, borderRadius: BorderRadius.circular(20)),
                  child: const Icon(Icons.delete_rounded, color: Colors.white),
                ),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 250),
                  opacity: m.available ? 1 : 0.55,
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                      onTap: () => editMenuItem(context, cafe, m),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: m.photo != null
                            ? Image.memory(m.photo!, width: 52, height: 52, fit: BoxFit.cover)
                            : Container(
                                width: 52,
                                height: 52,
                                color: AppColors.latte,
                                child: const Icon(Icons.local_cafe_rounded, color: AppColors.coffee),
                              ),
                      ),
                      title: Row(children: [
                        Flexible(child: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w800))),
                        if (m.signature) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.verified_rounded, color: AppColors.caramel, size: 16),
                        ],
                      ]),
                      subtitle: Text('${Fmt.bhd(m.price)}${m.available ? '' : ' · Sold out'}',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      trailing: Switch(
                        value: m.available,
                        onChanged: (v) {
                          m.available = v;
                          context.read<CafeProvider>().saveMenuItem(m);
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
      const Center(
        child: Text('Tip: swipe left to delete · tap to edit',
            style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
      ),
    ]);
  }
}

class _MenuItemForm extends StatefulWidget {
  final Cafe cafe;
  final MenuItem? item;
  const _MenuItemForm({required this.cafe, this.item});

  @override
  State<_MenuItemForm> createState() => _MenuItemFormState();
}

class _MenuItemFormState extends State<_MenuItemForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.item?.name ?? '');
  late final _price = TextEditingController(text: widget.item?.price.toStringAsFixed(3) ?? '');
  late final _desc = TextEditingController(text: widget.item?.description ?? '');
  late String _category = widget.item?.category ?? MenuItem.categories.first;
  late bool _available = widget.item?.available ?? true;
  late bool _signature = widget.item?.signature ?? false;
  late Uint8List? _photo = widget.item?.photo;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.item == null ? 'New menu item' : 'Edit menu item',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            Center(
              child: GestureDetector(
                onTap: () async {
                  final b = await pickPhoto(context);
                  if (b != null) setState(() => _photo = b);
                },
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    width: 120,
                    height: 120,
                    color: AppColors.latte,
                    child: _photo != null
                        ? Image.memory(_photo!, fit: BoxFit.cover)
                        : const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                            Icon(Icons.add_a_photo_rounded, color: AppColors.coffee, size: 30),
                            SizedBox(height: 6),
                            Text('Photo', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.coffee)),
                          ]),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name', prefixIcon: Icon(Icons.local_cafe_rounded)),
              validator: (v) => (v == null || v.trim().length < 2) ? 'Enter a name' : null,
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: DropdownButtonFormField<String>(
                  initialValue: _category,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: MenuItem.categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
                  onChanged: (v) => setState(() => _category = v ?? _category),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Price (BHD)'),
                  validator: (v) {
                    final p = double.tryParse(v ?? '');
                    if (p == null || p <= 0) return 'Invalid price';
                    if (p > 50) return 'Too high';
                    return null;
                  },
                ),
              ),
            ]),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Available', style: TextStyle(fontWeight: FontWeight.w700)),
              value: _available,
              onChanged: (v) => setState(() => _available = v),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Signature drink', style: TextStyle(fontWeight: FontWeight.w700)),
              value: _signature,
              onChanged: (v) => setState(() => _signature = v),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                Navigator.pop(
                  context,
                  MenuItem(
                    id: widget.item?.id ?? newId('menu'),
                    cafeId: widget.cafe.id,
                    name: _name.text.trim(),
                    category: _category,
                    price: double.parse(double.parse(_price.text).toStringAsFixed(3)),
                    description: _desc.text.trim(),
                    photo: _photo,
                    available: _available,
                    signature: _signature,
                  ),
                );
              },
              child: Text(widget.item == null ? 'Add to menu' : 'Save changes'),
            ),
          ]),
        ),
      ),
    );
  }
}

// ============================================================== PASS PLANS
Future<void> editPlan(BuildContext context, Cafe cafe, [PassPlan? plan]) async {
  final result = await showModalBottomSheet<PassPlan>(
    context: context,
    isScrollControlled: true,
    builder: (_) => _PlanForm(cafe: cafe, plan: plan),
  );
  if (result == null || !context.mounted) return;
  await context.read<PassProvider>().savePlan(result);
  if (context.mounted) showSnack(context, plan == null ? '${result.name} created' : 'Pass updated');
}

class _PlansTab extends StatelessWidget {
  final Cafe cafe;
  const _PlansTab({required this.cafe});

  @override
  Widget build(BuildContext context) {
    final pp = context.watch<PassProvider>();
    final plans = pp.plansFor(cafe.id);
    if (plans.isEmpty) {
      return const EmptyState(
          icon: Icons.card_membership_rounded,
          title: 'No pass plans',
          message: 'Create a monthly Coffee Pass so regulars can subscribe.');
    }
    return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 100), children: [
      for (var i = 0; i < plans.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: FadeSlideIn(
            index: i,
            child: Opacity(
              opacity: plans[i].active ? 1 : 0.6,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: AppColors.gradientFor(plans[i].colorIndex + 1)),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                      child: Text(plans[i].name,
                          style: const TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w900)),
                    ),
                    if (!plans[i].active) const Pill('Hidden', color: Colors.white, background: Colors.black26),
                    PopupMenuButton<String>(
                      iconColor: Colors.white,
                      onSelected: (v) async {
                        final p = plans[i];
                        if (v == 'edit') {
                          editPlan(context, cafe, p);
                        } else if (v == 'toggle') {
                          p.active = !p.active;
                          await context.read<PassProvider>().savePlan(p);
                        } else if (v == 'delete') {
                          final ok = await confirmDialog(context,
                              title: 'Delete ${p.name}?',
                              message: 'Existing members keep their current pass until they cancel.',
                              confirm: 'Delete',
                              danger: true);
                          if (ok && context.mounted) await context.read<PassProvider>().deletePlan(p.id);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'toggle', child: Text(plans[i].active ? 'Hide from customers' : 'Show to customers')),
                        const PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                  ]),
                  Text(plans[i].description, style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 14),
                  Row(children: [
                    _planStat(Fmt.bhd(plans[i].price), 'per month'),
                    _planStat('${plans[i].cupsPerMonth}', 'cups'),
                    _planStat(plans[i].pricePerCup.toStringAsFixed(3), 'per cup'),
                    _planStat('${pp.subscriberCount(plans[i].id)}', 'members'),
                  ]),
                ]),
              ),
            ),
          ),
        ),
    ]);
  }

  Widget _planStat(String v, String l) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(v, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 15)),
          Text(l, style: const TextStyle(color: Colors.white70, fontSize: 11.5)),
        ]),
      );
}

class _PlanForm extends StatefulWidget {
  final Cafe cafe;
  final PassPlan? plan;
  const _PlanForm({required this.cafe, this.plan});

  @override
  State<_PlanForm> createState() => _PlanFormState();
}

class _PlanFormState extends State<_PlanForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.plan?.name ?? '');
  late final _price = TextEditingController(text: widget.plan?.price.toStringAsFixed(3) ?? '');
  late final _desc = TextEditingController(text: widget.plan?.description ?? '');
  late double _cups = (widget.plan?.cupsPerMonth ?? 10).toDouble();
  late int _color = widget.plan?.colorIndex ?? 0;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    _desc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final price = double.tryParse(_price.text) ?? 0;
    final retail = widget.cafe.priceSpanishLatte * _cups;
    final saving = retail <= 0 || price <= 0 ? 0 : ((1 - price / retail) * 100);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.plan == null ? 'New Coffee Pass' : 'Edit Coffee Pass',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            // live preview card
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: AppColors.gradientFor(_color + 1)),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(children: [
                const Icon(Icons.card_membership_rounded, color: Colors.white, size: 30),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(_name.text.isEmpty ? 'Pass name' : _name.text,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17)),
                    Text('${_cups.round()} cups / month · ${price > 0 ? Fmt.bhd(price) : '—'}',
                        style: const TextStyle(color: Colors.white70)),
                  ]),
                ),
                if (saving > 0) Pill('Save ${saving.round()}%', color: Colors.white, background: Colors.black26),
              ]),
            ),
            const SizedBox(height: 12),
            Wrap(spacing: 8, children: [
              for (var i = 0; i < 6; i++)
                GestureDetector(
                  onTap: () => setState(() => _color = i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: AppColors.gradientFor(i + 1)),
                      shape: BoxShape.circle,
                      border: Border.all(color: _color == i ? AppColors.espresso : Colors.transparent, width: 3),
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 14),
            TextFormField(
              controller: _name,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(labelText: 'Pass name', hintText: 'e.g. Daily Grind'),
              validator: (v) => (v == null || v.trim().length < 3) ? 'Enter a name' : null,
            ),
            const SizedBox(height: 14),
            Text('Cups per month: ${_cups.round()}', style: const TextStyle(fontWeight: FontWeight.w800)),
            Slider(
              value: _cups,
              min: 4,
              max: 60,
              divisions: 56,
              label: '${_cups.round()}',
              onChanged: (v) => setState(() => _cups = v),
            ),
            TextFormField(
              controller: _price,
              onChanged: (_) => setState(() {}),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Monthly price (BHD)',
                helperText: 'Retail value ≈ ${Fmt.bhd(retail)} (Spanish Latte × cups)',
              ),
              validator: (v) {
                final p = double.tryParse(v ?? '');
                if (p == null || p <= 0) return 'Enter a valid price';
                return null;
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desc,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description / perks'),
            ),
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                Navigator.pop(
                  context,
                  PassPlan(
                    id: widget.plan?.id ?? newId('plan'),
                    cafeId: widget.cafe.id,
                    name: _name.text.trim(),
                    cupsPerMonth: _cups.round(),
                    price: double.parse(double.parse(_price.text).toStringAsFixed(3)),
                    description: _desc.text.trim(),
                    active: widget.plan?.active ?? true,
                    colorIndex: _color,
                  ),
                );
              },
              child: Text(widget.plan == null ? 'Create pass' : 'Save changes'),
            ),
          ]),
        ),
      ),
    );
  }
}

// ============================================================== MEMBERS
class _MembersTab extends StatefulWidget {
  final Cafe cafe;
  const _MembersTab({required this.cafe});

  @override
  State<_MembersTab> createState() => _MembersTabState();
}

class _MembersTabState extends State<_MembersTab> {
  String _q = '';

  @override
  Widget build(BuildContext context) {
    final pp = context.watch<PassProvider>();
    final subs = pp
        .subsForCafe(widget.cafe.id)
        .where((s) => s.customerName.toLowerCase().contains(_q.toLowerCase()))
        .toList();
    final cupsMonth = pp.subsForCafe(widget.cafe.id).fold<int>(0, (s, x) => s + x.cupsUsed);

    return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 40), children: [
      Row(children: [
        Expanded(
          child: StatCard(
              label: 'Active members',
              value: pp.subsForCafe(widget.cafe.id).length,
              icon: Icons.groups_rounded,
              color: AppColors.caramel),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: StatCard(
              label: 'Cups this cycle', value: cupsMonth, icon: Icons.local_cafe_rounded, color: AppColors.mint),
        ),
      ]),
      const SizedBox(height: 14),
      TextField(
        onChanged: (v) => setState(() => _q = v),
        decoration: const InputDecoration(hintText: 'Search member…', prefixIcon: Icon(Icons.search_rounded)),
      ),
      const SizedBox(height: 14),
      if (subs.isEmpty)
        const EmptyState(icon: Icons.groups_rounded, title: 'No members', message: 'Active subscribers appear here.'),
      for (var i = 0; i < subs.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: FadeSlideIn(index: i, child: _MemberTile(sub: subs[i])),
        ),
    ]);
  }
}

class _MemberTile extends StatelessWidget {
  final PassSubscription sub;
  const _MemberTile({required this.sub});

  @override
  Widget build(BuildContext context) {
    final s = sub;
    final low = s.cupsLeft <= 2;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          ProgressRing(
            progress: s.progress,
            size: 60,
            stroke: 7,
            color: low ? AppColors.berry : AppColors.caramel,
            center: Text('${s.cupsUsed}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.customerName, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 15)),
              Text('${s.planName} · ${s.cupsUsed}/${s.cupsPerMonth} cups', style: const TextStyle(color: AppColors.textMuted)),
              Text('Renews ${Fmt.dayMonth(s.periodEnd)} · ${s.totalRedeemed} all-time',
                  style: const TextStyle(color: AppColors.textMuted, fontSize: 12)),
            ]),
          ),
          Column(children: [
            FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 38), padding: const EdgeInsets.symmetric(horizontal: 12)),
              onPressed: s.cupsLeft == 0
                  ? null
                  : () async {
                      final err = await context.read<PassProvider>().redeemCup(s);
                      if (context.mounted) {
                        showSnack(context, err ?? 'Cup redeemed for ${s.customerName} · ${s.cupsLeft} left',
                            icon: err == null ? Icons.local_cafe_rounded : Icons.error_rounded);
                      }
                    },
              child: const Text('+1 cup'),
            ),
            TextButton(
              onPressed: s.cupsUsed == 0 ? null : () => context.read<PassProvider>().undoRedeem(s),
              child: const Text('Undo', style: TextStyle(fontSize: 12)),
            ),
          ]),
        ]),
      ),
    );
  }
}
