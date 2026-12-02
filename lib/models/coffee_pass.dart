import 'map_utils.dart';

/// A monthly Coffee Pass plan offered by a cafe (Pass CRUD).
class PassPlan {
  final String id;
  String cafeId;
  String name;
  int cupsPerMonth;
  double price;
  String description;
  bool active;
  int colorIndex;

  PassPlan({
    required this.id,
    required this.cafeId,
    required this.name,
    required this.cupsPerMonth,
    required this.price,
    this.description = '',
    this.active = true,
    this.colorIndex = 0,
  });

  double get pricePerCup => cupsPerMonth == 0 ? 0 : price / cupsPerMonth;

  Map<String, dynamic> toMap() => {
        'id': id,
        'cafeId': cafeId,
        'name': name,
        'cupsPerMonth': cupsPerMonth,
        'price': price,
        'description': description,
        'active': active,
        'colorIndex': colorIndex,
      };

  factory PassPlan.fromMap(Map<String, dynamic> m) => PassPlan(
        id: m['id'],
        cafeId: m['cafeId'],
        name: m['name'] ?? '',
        cupsPerMonth: asInt(m['cupsPerMonth'], 10),
        price: asDouble(m['price']),
        description: m['description'] ?? '',
        active: m['active'] != false,
        colorIndex: asInt(m['colorIndex']),
      );
}

/// A customer's subscription to a pass, with its monthly cup counter.
class PassSubscription {
  static const periodDays = 30;

  final String id;
  String planId;
  String cafeId;
  String customerId;
  String customerName;
  String planName;
  int cupsPerMonth;
  double price;
  DateTime startDate;
  DateTime periodStart;
  int cupsUsed;
  int totalRedeemed;
  int renewals;
  String status; // Active / Cancelled
  List<DateTime> redemptions;

  PassSubscription({
    required this.id,
    required this.planId,
    required this.cafeId,
    required this.customerId,
    required this.customerName,
    required this.planName,
    required this.cupsPerMonth,
    required this.price,
    required this.startDate,
    required this.periodStart,
    this.cupsUsed = 0,
    this.totalRedeemed = 0,
    this.renewals = 0,
    this.status = 'Active',
    List<DateTime>? redemptions,
  }) : redemptions = redemptions ?? [];

  bool get isActive => status == 'Active';
  int get cupsLeft => (cupsPerMonth - cupsUsed).clamp(0, cupsPerMonth);
  double get progress => cupsPerMonth == 0 ? 0 : cupsUsed / cupsPerMonth;
  DateTime get periodEnd => periodStart.add(const Duration(days: periodDays));
  int get daysLeft =>
      periodEnd.difference(DateTime.now()).inDays.clamp(0, periodDays);

  Map<String, dynamic> toMap() => {
        'id': id,
        'planId': planId,
        'cafeId': cafeId,
        'customerId': customerId,
        'customerName': customerName,
        'planName': planName,
        'cupsPerMonth': cupsPerMonth,
        'price': price,
        'startDate': startDate.millisecondsSinceEpoch,
        'periodStart': periodStart.millisecondsSinceEpoch,
        'cupsUsed': cupsUsed,
        'totalRedeemed': totalRedeemed,
        'renewals': renewals,
        'status': status,
        'redemptions': redemptions.map((e) => e.millisecondsSinceEpoch).toList(),
      };

  factory PassSubscription.fromMap(Map<String, dynamic> m) => PassSubscription(
        id: m['id'],
        planId: m['planId'],
        cafeId: m['cafeId'],
        customerId: m['customerId'],
        customerName: m['customerName'] ?? '',
        planName: m['planName'] ?? '',
        cupsPerMonth: asInt(m['cupsPerMonth'], 10),
        price: asDouble(m['price']),
        startDate: asDate(m['startDate']),
        periodStart: asDate(m['periodStart']),
        cupsUsed: asInt(m['cupsUsed']),
        totalRedeemed: asInt(m['totalRedeemed']),
        renewals: asInt(m['renewals']),
        status: m['status'] ?? 'Active',
        redemptions:
            ((m['redemptions'] as List?) ?? []).map((e) => asDate(e)).toList(),
      );
}
