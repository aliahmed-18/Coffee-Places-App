import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/cafe.dart';
import '../../models/finance.dart';
import '../../providers/finance_provider.dart';
import '../../theme/app_theme.dart';
import '../../utils/formatters.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import 'owner_shell.dart';

/// Earnings & financial tracking: income summaries, monthly revenue
/// chart, category breakdown and a transaction log with
/// Paid / Pending / Overdue statuses.
class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  String _filter = 'All';
  static const _filters = ['All', 'Income', 'Expenses', 'Pending', 'Overdue'];

  Future<void> _addTxn(Cafe cafe, [CafeTransaction? t]) async {
    final result = await showModalBottomSheet<CafeTransaction>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _TxnForm(cafe: cafe, txn: t),
    );
    if (result == null || !mounted) return;
    await context.read<FinanceProvider>().save(result);
    if (mounted) showSnack(context, t == null ? 'Transaction logged' : 'Transaction updated');
  }

  @override
  Widget build(BuildContext context) {
    final cafe = ownerCafe(context)!;
    final fp = context.watch<FinanceProvider>();
    final months = fp.monthly(cafe.id);
    final current = months.last;
    final prev = months.length > 1 ? months[months.length - 2] : null;
    final pending = fp.outstanding(cafe.id, TxnStatus.pending);
    final overdue = fp.outstanding(cafe.id, TxnStatus.overdue);
    final incomeBreak = fp.breakdown(cafe.id, current.month, income: true);
    final expenseBreak = fp.breakdown(cafe.id, current.month, income: false);
    final sixMonthIncome = months.fold<double>(0, (s, m) => s + m.income);

    var txns = fp.forCafe(cafe.id);
    switch (_filter) {
      case 'Income':
        txns = txns.where((t) => t.isIncome).toList();
        break;
      case 'Expenses':
        txns = txns.where((t) => !t.isIncome).toList();
        break;
      case 'Pending':
        txns = txns.where((t) => t.effectiveStatus == TxnStatus.pending).toList();
        break;
      case 'Overdue':
        txns = txns.where((t) => t.effectiveStatus == TxnStatus.overdue).toList();
        break;
    }

    String delta(double a, double? b) {
      if (b == null || b == 0) return '';
      final p = (a - b) / b * 100;
      return '${p >= 0 ? '+' : '-'}${p.abs().toStringAsFixed(0)}% vs ${Fmt.months[prev!.month.month - 1]}';
    }

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'earnings-fab',
        onPressed: () => _addTxn(cafe),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log transaction'),
      ),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 100), children: [
          Text('Earnings', style: Theme.of(context).textTheme.headlineMedium),
          Text(Fmt.monthYear(current.month), style: const TextStyle(color: AppColors.textMuted)),
          const SizedBox(height: 14),
          // -------------------------------------------------- hero net card
          FadeSlideIn(
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [AppColors.espresso, AppColors.mocha]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Net profit this month', style: TextStyle(color: AppColors.latte)),
                const SizedBox(height: 4),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: current.net),
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) => Text(Fmt.bhd(v),
                      style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w900)),
                ),
                const SizedBox(height: 4),
                Text(delta(current.net, prev?.net), style: const TextStyle(color: AppColors.caramel, fontWeight: FontWeight.w700)),
                const SizedBox(height: 14),
                Row(children: [
                  _heroStat('Income', current.income, AppColors.mintSoft),
                  _heroStat('Expenses', current.expense, AppColors.latte),
                  _heroStat('6-mo revenue', sixMonthIncome, Colors.white),
                ]),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: StatCard(
                label: 'Pending bills',
                value: pending,
                format: (v) => Fmt.bhd(v.toDouble()),
                icon: Icons.hourglass_top_rounded,
                color: AppColors.amber,
                onTap: () => setState(() => _filter = 'Pending'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                label: 'Overdue bills',
                value: overdue,
                format: (v) => Fmt.bhd(v.toDouble()),
                icon: Icons.warning_amber_rounded,
                color: AppColors.berry,
                onTap: () => setState(() => _filter = 'Overdue'),
              ),
            ),
          ]),
          // -------------------------------------------------- chart
          const SectionHeader('Monthly revenue vs expenses', padding: EdgeInsets.fromLTRB(0, 22, 0, 10)),
          FadeSlideIn(
            index: 1,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 14),
                child: AnimatedBarChart(
                  groups: [for (final m in months) BarGroup(Fmt.months[m.month.month - 1], [m.income, m.expense])],
                  colors: const [AppColors.mint, AppColors.caramel],
                  legend: const ['Income', 'Expenses'],
                ),
              ),
            ),
          ),
          // -------------------------------------------------- breakdown
          const SectionHeader('This month by category', padding: EdgeInsets.fromLTRB(0, 22, 0, 10)),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Income', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.mint)),
                const SizedBox(height: 8),
                ..._breakdownRows(incomeBreak, current.income, AppColors.mint),
                const Divider(height: 26),
                const Text('Expenses', style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.caramel)),
                const SizedBox(height: 8),
                ..._breakdownRows(expenseBreak, current.expense, AppColors.caramel),
              ]),
            ),
          ),
          // -------------------------------------------------- transactions
          const SectionHeader('Transactions', padding: EdgeInsets.fromLTRB(0, 22, 0, 10)),
          SizedBox(
            height: 40,
            child: ListView(scrollDirection: Axis.horizontal, children: [
              for (final f in _filters)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(f),
                    selected: _filter == f,
                    showCheckmark: false,
                    labelStyle:
                        TextStyle(color: _filter == f ? Colors.white : AppColors.textDark, fontWeight: FontWeight.w700),
                    onSelected: (_) => setState(() => _filter = f),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 10),
          if (txns.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Center(child: Text('No transactions', style: TextStyle(color: AppColors.textMuted))),
            ),
          for (var i = 0; i < txns.length && i < 60; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: FadeSlideIn(
                key: ValueKey(txns[i].id),
                index: i,
                child: _TxnTile(txn: txns[i], onEdit: () => _addTxn(cafe, txns[i])),
              ),
            ),
        ]),
      ),
    );
  }

  Widget _heroStat(String label, double v, Color color) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: AppColors.latte, fontSize: 12)),
          Text(Fmt.bhdShort(v), style: TextStyle(color: color, fontWeight: FontWeight.w900, fontSize: 15)),
        ]),
      );

  List<Widget> _breakdownRows(Map<String, double> map, double total, Color color) {
    if (map.isEmpty) return [const Text('Nothing yet', style: TextStyle(color: AppColors.textMuted))];
    return [
      for (final e in map.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(children: [
            Icon(CafeTransaction.iconFor(e.key), size: 18, color: color),
            const SizedBox(width: 8),
            SizedBox(width: 104, child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13))),
            Expanded(child: ScoreBar(value: total == 0 ? 0 : e.value / total, color: color)),
            const SizedBox(width: 8),
            SizedBox(
              width: 74,
              child: Text(Fmt.bhdShort(e.value),
                  textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
            ),
          ]),
        ),
    ];
  }
}

class _TxnTile extends StatelessWidget {
  final CafeTransaction txn;
  final VoidCallback onEdit;
  const _TxnTile({required this.txn, required this.onEdit});

  @override
  Widget build(BuildContext context) {
    final t = txn;
    final status = t.effectiveStatus;
    final color = t.isIncome ? AppColors.mint : AppColors.caramel;
    return Dismissible(
      key: ValueKey('d${t.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => confirmDialog(context,
          title: 'Delete transaction?', message: t.title, confirm: 'Delete', danger: true),
      onDismissed: (_) => context.read<FinanceProvider>().delete(t.id),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(color: AppColors.berry, borderRadius: BorderRadius.circular(20)),
        child: const Icon(Icons.delete_rounded, color: Colors.white),
      ),
      child: Card(
        child: ListTile(
          onTap: onEdit,
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(CafeTransaction.iconFor(t.category), color: color, size: 20),
          ),
          title: Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Row(children: [
            Flexible(
              child: Text('${t.category} · ${Fmt.dayMonth(t.date)}',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)),
            ),
            if (!t.isIncome) ...[
              const SizedBox(width: 6),
              Pill(status, color: TxnStatus.color(status)),
            ],
          ]),
          trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
            Text('${t.isIncome ? '+' : '−'}${t.amount.toStringAsFixed(3)}',
                style: TextStyle(fontWeight: FontWeight.w900, color: t.isIncome ? AppColors.mint : AppColors.textDark)),
            if (!t.isIncome && status != TxnStatus.paid)
              InkWell(
                onTap: () async {
                  await context.read<FinanceProvider>().markPaid(t);
                  if (context.mounted) showSnack(context, 'Marked as paid');
                },
                child: const Text('Mark paid',
                    style: TextStyle(fontSize: 12, color: AppColors.coffee, fontWeight: FontWeight.w800)),
              ),
          ]),
        ),
      ),
    );
  }
}

class _TxnForm extends StatefulWidget {
  final Cafe cafe;
  final CafeTransaction? txn;
  const _TxnForm({required this.cafe, this.txn});

  @override
  State<_TxnForm> createState() => _TxnFormState();
}

class _TxnFormState extends State<_TxnForm> {
  final _formKey = GlobalKey<FormState>();
  late bool _income = widget.txn?.isIncome ?? false;
  late String _category = widget.txn?.category ?? CafeTransaction.expenseCategories.first;
  late final _title = TextEditingController(text: widget.txn?.title ?? '');
  late final _amount = TextEditingController(text: widget.txn?.amount.toStringAsFixed(3) ?? '');
  late DateTime _date = widget.txn?.date ?? DateTime.now();
  late DateTime? _due = widget.txn?.dueDate;
  late String _status = widget.txn?.status ?? TxnStatus.paid;

  List<String> get _cats => _income ? CafeTransaction.incomeCategories : CafeTransaction.expenseCategories;

  @override
  void dispose() {
    _title.dispose();
    _amount.dispose();
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime initial) => showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime(2024),
        lastDate: DateTime.now().add(const Duration(days: 365)),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Form(
          key: _formKey,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(widget.txn == null ? 'Log transaction' : 'Edit transaction',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
            const SizedBox(height: 14),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Expense'), icon: Icon(Icons.arrow_upward_rounded)),
                ButtonSegment(value: true, label: Text('Income'), icon: Icon(Icons.arrow_downward_rounded)),
              ],
              selected: {_income},
              onSelectionChanged: (s) => setState(() {
                _income = s.first;
                _category = _cats.first;
                if (_income) _status = TxnStatus.paid;
              }),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              key: ValueKey(_income),
              initialValue: _cats.contains(_category) ? _category : _cats.first,
              decoration: const InputDecoration(labelText: 'Category'),
              items: [
                for (final c in _cats)
                  DropdownMenuItem(
                    value: c,
                    child: Row(children: [
                      Icon(CafeTransaction.iconFor(c), size: 18, color: AppColors.mocha),
                      const SizedBox(width: 8),
                      Text(c),
                    ]),
                  ),
              ],
              onChanged: (v) => setState(() => _category = v ?? _category),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _title,
              decoration: const InputDecoration(labelText: 'Description', hintText: 'e.g. Ethiopian beans 5kg'),
              validator: (v) => (v == null || v.trim().length < 3) ? 'Enter a description' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (BHD)', prefixIcon: Icon(Icons.payments_rounded)),
              validator: (v) {
                final a = double.tryParse(v ?? '');
                return a == null || a <= 0 ? 'Enter a valid amount' : null;
              },
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final d = await _pick(_date);
                    if (d != null) setState(() => _date = d);
                  },
                  icon: const Icon(Icons.event_rounded, size: 18),
                  label: Text(Fmt.date(_date)),
                ),
              ),
              if (!_income) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final d = await _pick(_due ?? _date.add(const Duration(days: 14)));
                      if (d != null) setState(() => _due = d);
                    },
                    icon: const Icon(Icons.alarm_rounded, size: 18),
                    label: Text(_due == null ? 'Due date' : 'Due ${Fmt.dayMonth(_due!)}'),
                  ),
                ),
              ],
            ]),
            if (!_income) ...[
              const SizedBox(height: 14),
              const Text('Payment status', style: TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                for (final s in [TxnStatus.paid, TxnStatus.pending])
                  ChoiceChip(
                    label: Text(s),
                    selected: _status == s,
                    showCheckmark: false,
                    selectedColor: TxnStatus.color(s),
                    labelStyle: TextStyle(color: _status == s ? Colors.white : AppColors.textDark, fontWeight: FontWeight.w700),
                    onSelected: (_) => setState(() => _status = s),
                  ),
              ]),
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text('Pending bills turn Overdue automatically after the due date.',
                    style: TextStyle(color: AppColors.textMuted, fontSize: 12)),
              ),
            ],
            const SizedBox(height: 18),
            ElevatedButton(
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                Navigator.pop(
                  context,
                  CafeTransaction(
                    id: widget.txn?.id ?? newId('tx'),
                    cafeId: widget.cafe.id,
                    isIncome: _income,
                    category: _category,
                    title: _title.text.trim(),
                    amount: double.parse(double.parse(_amount.text).toStringAsFixed(3)),
                    date: _date,
                    dueDate: _income ? null : _due,
                    status: _income ? TxnStatus.paid : _status,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ]),
        ),
      ),
    );
  }
}
