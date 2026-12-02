import '../models/finance.dart';
import '../services/db.dart';
import 'box_notifier.dart';

class MonthTotals {
  final DateTime month;
  final double income;
  final double expense;
  const MonthTotals(this.month, this.income, this.expense);
  double get net => income - expense;
}

/// Earnings & expense tracking for the owner's financial dashboard.
class FinanceProvider extends BoxNotifier {
  FinanceProvider() : super([Db.transactions]);

  List<CafeTransaction> _txns = [];

  @override
  void load() {
    _txns = readAll(Db.transactions, CafeTransaction.fromMap)
      ..sort((a, b) => b.date.compareTo(a.date));
  }

  List<CafeTransaction> forCafe(String cafeId) =>
      _txns.where((t) => t.cafeId == cafeId).toList();

  bool _inMonth(DateTime d, DateTime m) => d.year == m.year && d.month == m.month;

  /// Income / expense totals for the last [months] months (oldest first).
  List<MonthTotals> monthly(String cafeId, {int months = 6}) {
    final now = DateTime.now();
    final list = forCafe(cafeId);
    return List.generate(months, (i) {
      final m = DateTime(now.year, now.month - (months - 1 - i), 1);
      final inMonth = list.where((t) => _inMonth(t.date, m));
      final inc = inMonth.where((t) => t.isIncome).fold(0.0, (s, t) => s + t.amount);
      final exp = inMonth.where((t) => !t.isIncome).fold(0.0, (s, t) => s + t.amount);
      return MonthTotals(m, inc, exp);
    });
  }

  MonthTotals thisMonth(String cafeId) => monthly(cafeId, months: 1).first;

  MonthTotals lastMonth(String cafeId) => monthly(cafeId, months: 2).first;

  /// Breakdown by category for a month (income or expense).
  Map<String, double> breakdown(String cafeId, DateTime month, {required bool income}) {
    final map = <String, double>{};
    for (final t in forCafe(cafeId).where((t) => t.isIncome == income && _inMonth(t.date, month))) {
      map[t.category] = (map[t.category] ?? 0) + t.amount;
    }
    final entries = map.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(entries);
  }

  double outstanding(String cafeId, String status) => forCafe(cafeId)
      .where((t) => !t.isIncome && t.effectiveStatus == status)
      .fold(0.0, (s, t) => s + t.amount);

  Future<void> save(CafeTransaction t) => Db.box(Db.transactions).put(t.id, t.toMap());
  Future<void> delete(String id) => Db.box(Db.transactions).delete(id);

  Future<void> markPaid(CafeTransaction t) async {
    t.status = TxnStatus.paid;
    await save(t);
  }
}
