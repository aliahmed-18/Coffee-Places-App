import '../models/app_user.dart';
import '../models/coffee_pass.dart';
import '../models/finance.dart';
import '../services/db.dart';
import '../utils/formatters.dart';
import 'box_notifier.dart';

/// Coffee Pass plans (CRUD) and customer subscriptions with the monthly
/// cup counter and automatic monthly renewal (recurring subscription).
class PassProvider extends BoxNotifier {
  PassProvider() : super([Db.passPlans, Db.subscriptions]) {
    _renewDuePasses();
  }

  List<PassPlan> _plans = [];
  List<PassSubscription> _subs = [];

  @override
  void load() {
    _plans = readAll(Db.passPlans, PassPlan.fromMap)
      ..sort((a, b) => a.cupsPerMonth.compareTo(b.cupsPerMonth));
    _subs = readAll(Db.subscriptions, PassSubscription.fromMap)
      ..sort((a, b) => b.periodStart.compareTo(a.periodStart));
  }

  PassPlan? planById(String id) => _plans.where((p) => p.id == id).firstOrNull;

  List<PassPlan> plansFor(String cafeId, {bool activeOnly = false}) =>
      _plans.where((p) => p.cafeId == cafeId && (!activeOnly || p.active)).toList();

  List<PassSubscription> subsForCafe(String cafeId, {bool activeOnly = true}) =>
      _subs.where((s) => s.cafeId == cafeId && (!activeOnly || s.isActive)).toList();

  List<PassSubscription> subsForCustomer(String userId) =>
      _subs.where((s) => s.customerId == userId).toList();

  PassSubscription? activeSub(String userId, String cafeId) => _subs
      .where((s) => s.customerId == userId && s.cafeId == cafeId && s.isActive)
      .firstOrNull;

  int subscriberCount(String planId) =>
      _subs.where((s) => s.planId == planId && s.isActive).length;

  /// Cups redeemed at a cafe today (owner dashboard).
  int cupsToday(String cafeId) {
    final now = DateTime.now();
    return _subs
        .where((s) => s.cafeId == cafeId)
        .expand((s) => s.redemptions)
        .where((d) => sameDay(d, now))
        .length;
  }

  // ------------------------------------------------------------ plan CRUD
  Future<void> savePlan(PassPlan p) => Db.box(Db.passPlans).put(p.id, p.toMap());
  Future<void> deletePlan(String id) => Db.box(Db.passPlans).delete(id);

  // ------------------------------------------------------------ subscriptions
  Future<String?> subscribe(PassPlan plan, AppUser user) async {
    if (activeSub(user.id, plan.cafeId) != null) {
      return 'You already have an active pass at this cafe';
    }
    final today = dateOnly(DateTime.now());
    final s = PassSubscription(
      id: newId('sub'),
      planId: plan.id,
      cafeId: plan.cafeId,
      customerId: user.id,
      customerName: user.name,
      planName: plan.name,
      cupsPerMonth: plan.cupsPerMonth,
      price: plan.price,
      startDate: today,
      periodStart: today,
    );
    await Db.box(Db.subscriptions).put(s.id, s.toMap());
    await _logIncome(s, 'New Coffee Pass – ${s.planName} (${s.customerName})');
    return null;
  }

  /// Barista scans/redeems one cup: increments the monthly counter.
  Future<String?> redeemCup(PassSubscription s) async {
    if (!s.isActive) return 'This pass is not active';
    if (s.cupsLeft <= 0) return 'No cups left this month';
    s.cupsUsed++;
    s.totalRedeemed++;
    s.redemptions.add(DateTime.now());
    await Db.box(Db.subscriptions).put(s.id, s.toMap());
    return null;
  }

  Future<void> undoRedeem(PassSubscription s) async {
    if (s.cupsUsed <= 0) return;
    s.cupsUsed--;
    s.totalRedeemed--;
    if (s.redemptions.isNotEmpty) s.redemptions.removeLast();
    await Db.box(Db.subscriptions).put(s.id, s.toMap());
  }

  Future<void> cancelSub(PassSubscription s) async {
    s.status = 'Cancelled';
    await Db.box(Db.subscriptions).put(s.id, s.toMap());
  }

  Future<void> reactivate(PassSubscription s) async {
    s.status = 'Active';
    s.periodStart = dateOnly(DateTime.now());
    s.cupsUsed = 0;
    s.renewals++;
    await Db.box(Db.subscriptions).put(s.id, s.toMap());
    await _logIncome(s, 'Pass renewal – ${s.planName} (${s.customerName})');
  }

  /// Recurring lifecycle: every 30 days an active pass renews, the cup
  /// counter resets and the payment is logged as cafe income.
  Future<void> _renewDuePasses() async {
    final now = DateTime.now();
    for (final s in _subs.where((s) => s.isActive)) {
      var changed = false;
      while (!now.isBefore(s.periodEnd)) {
        s.periodStart = s.periodEnd;
        s.cupsUsed = 0;
        s.renewals++;
        changed = true;
        await _logIncome(s, 'Auto-renewal – ${s.planName} (${s.customerName})', date: s.periodStart);
      }
      if (changed) await Db.box(Db.subscriptions).put(s.id, s.toMap());
    }
  }

  Future<void> _logIncome(PassSubscription s, String title, {DateTime? date}) async {
    final t = CafeTransaction(
      id: newId('tx'),
      cafeId: s.cafeId,
      isIncome: true,
      category: 'Coffee Pass',
      title: title,
      amount: s.price,
      date: date ?? DateTime.now(),
    );
    await Db.box(Db.transactions).put(t.id, t.toMap());
  }
}
