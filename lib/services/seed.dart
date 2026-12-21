import 'dart:math';

import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/cafe.dart';
import '../models/coffee_pass.dart';
import '../models/finance.dart';
import '../models/menu_item.dart';
import '../models/review.dart';
import '../utils/formatters.dart';
import 'auth_service.dart';
import 'db.dart';

/// Fills the local database with realistic demo data the first time the
/// app runs, so every screen has something to show during the demo.
///
/// Demo accounts (password for all: Coffee123)
///   Customer : sara@brew.bh
///   Owner    : owner@brew.bh   (manages "Seef Study House")
class Seed {
  static const demoPassword = 'Coffee123';
  static const customerEmail = 'sara@brew.bh';
  static const ownerEmail = 'owner@brew.bh';

  static Future<void> runIfEmpty() async {
    if (Db.box(Db.users).isNotEmpty) return;
    await run();
  }

  static AppUser _user(String id, UserRole role, String name, String email,
      String phone, {String? cafeId, String roast = 'Medium', String brew = 'V60 Pour-over'}) {
    final salt = AuthService.newSalt();
    return AppUser(
      id: id,
      role: role,
      name: name,
      email: email,
      phone: phone,
      salt: salt,
      passwordHash: AuthService.hash(demoPassword, salt),
      cafeId: cafeId,
      preferredRoast: roast,
      brewStyle: brew,
      createdAt: DateTime.now().subtract(const Duration(days: 200)),
    );
  }

  static Future<void> run() async {
    final rnd = Random(7);
    final now = DateTime.now();
    final today = dateOnly(now);

    // ------------------------------------------------------------------ cafes
    final cafes = <Cafe>[
      Cafe(
        id: 'cafe_seef', ownerId: 'u_owner', name: 'Seef Study House', area: 'Seef',
        description: 'A calm, bright study café with long communal tables, a '
            'dedicated quiet zone and fibre Wi-Fi. Specialty single-origin beans '
            'roasted weekly.',
        capacity: 60, tables: 14, wifiMbps: 180, outlets: 'Plenty', noise: 'Quiet',
        seatingComfort: 5, parking: true, outdoorSeating: false,
        priceSpanishLatte: 1.900, priceEspresso: 1.200, priceV60: 2.400,
        tags: ['Best for Study', 'Specialty V60', 'Quiet Zone', 'Open Late'],
        workingHours: Cafe.defaultHours(7, 25), coverIndex: 0, featured: true,
        completedSessions: 42,
      ),
      Cafe(
        id: 'cafe_adliya', ownerId: 'u_owner2', name: 'Block 338 Brew Lab', area: 'Adliya',
        description: 'Industrial-style brew bar in the heart of Block 338 with a '
            'rotating guest-roaster menu and lively weekend vibes.',
        capacity: 45, tables: 10, wifiMbps: 70, outlets: 'Limited', noise: 'Lively',
        seatingComfort: 4, parking: false, outdoorSeating: true,
        priceSpanishLatte: 2.200, priceEspresso: 1.400, priceV60: 2.800,
        tags: ['Specialty V60', 'Open Late', 'Desserts'],
        workingHours: Cafe.defaultHours(8, 26), coverIndex: 3, featured: true,
        completedSessions: 31,
      ),
      Cafe(
        id: 'cafe_saar', ownerId: 'u_owner3', name: 'Saar Roasters', area: 'Saar',
        description: 'Neighbourhood micro-roastery. Watch beans roast while you '
            'work; family seating upstairs and plenty of parking.',
        capacity: 40, tables: 9, wifiMbps: 95, outlets: 'Plenty', noise: 'Moderate',
        seatingComfort: 4, parking: true, outdoorSeating: true,
        priceSpanishLatte: 1.700, priceEspresso: 1.100, priceV60: 2.100,
        tags: ['Roastery', 'Specialty V60', 'Family Friendly', 'Best for Study'],
        workingHours: Cafe.defaultHours(6.5, 23), coverIndex: 2, featured: true,
        completedSessions: 27,
      ),
      Cafe(
        id: 'cafe_zallaq', ownerId: 'u_owner4', name: 'Zallaq Shore Coffee', area: 'Zallaq',
        description: 'Beach-front terrace coffee with sunset views. Great for a '
            'relaxed catch-up, less ideal for heavy laptop work.',
        capacity: 70, tables: 16, wifiMbps: 20, outlets: 'None', noise: 'Moderate',
        seatingComfort: 4, parking: true, outdoorSeating: true,
        priceSpanishLatte: 2.500, priceEspresso: 1.600, priceV60: 3.000,
        tags: ['Family Friendly', 'Pet Friendly', 'Desserts'],
        workingHours: Cafe.defaultHours(9, 24), coverIndex: 5,
        completedSessions: 12,
      ),
      Cafe(
        id: 'cafe_juffair', ownerId: 'u_owner5', name: 'Night Owl Juffair', area: 'Juffair',
        description: 'Open until 2 AM for night owls cramming before exams. '
            'Booths with outlets at every seat.',
        capacity: 50, tables: 12, wifiMbps: 120, outlets: 'Plenty', noise: 'Moderate',
        seatingComfort: 3, parking: false, outdoorSeating: false,
        priceSpanishLatte: 1.800, priceEspresso: 1.200, priceV60: 2.300,
        tags: ['Open Late', 'Best for Study'],
        workingHours: Cafe.defaultHours(12, 26), coverIndex: 4, featured: true,
        completedSessions: 38,
      ),
      Cafe(
        id: 'cafe_muharraq', ownerId: 'u_owner6', name: 'Heritage Qahwa House', area: 'Muharraq',
        description: 'Traditional Bahraini house turned specialty café, serving '
            'Arabic coffee alongside modern pour-overs in a courtyard.',
        capacity: 35, tables: 8, wifiMbps: 40, outlets: 'Limited', noise: 'Quiet',
        seatingComfort: 4, parking: false, outdoorSeating: true,
        priceSpanishLatte: 1.600, priceEspresso: 1.000, priceV60: 2.000,
        tags: ['Quiet Zone', 'Desserts', 'Specialty V60'],
        workingHours: Cafe.defaultHours(8, 22), coverIndex: 6,
        completedSessions: 19,
      ),
      Cafe(
        id: 'cafe_amwaj', ownerId: 'u_owner7', name: 'Amwaj Tide Coffee', area: 'Amwaj',
        description: 'Marina-side café with comfy sofas and a strong cold-brew '
            'programme. Lively in the evenings.',
        capacity: 55, tables: 12, wifiMbps: 60, outlets: 'Limited', noise: 'Lively',
        seatingComfort: 5, parking: true, outdoorSeating: true,
        priceSpanishLatte: 2.300, priceEspresso: 1.500, priceV60: 2.700,
        tags: ['Pet Friendly', 'Desserts', 'Open Late'],
        workingHours: Cafe.defaultHours(7, 24), coverIndex: 1,
        completedSessions: 22,
      ),
      Cafe(
        id: 'cafe_riffa', ownerId: 'u_owner8', name: 'Riffa Pour-Over Club', area: 'Riffa',
        description: 'Tiny 12-seat brew bar for pour-over purists. Quiet, '
            'focused and fast Wi-Fi.',
        capacity: 12, tables: 4, wifiMbps: 150, outlets: 'Plenty', noise: 'Quiet',
        seatingComfort: 3, parking: true, outdoorSeating: false,
        priceSpanishLatte: 2.000, priceEspresso: 1.300, priceV60: 2.600,
        tags: ['Specialty V60', 'Best for Study', 'Quiet Zone'],
        workingHours: Cafe.defaultHours(7, 21), coverIndex: 7,
        completedSessions: 15,
      ),
    ];
    // Friday hours differ (later opening) for realism
    for (final c in cafes) {
      c.workingHours[4] = WorkingDay(open: c.workingHours[4].open + 4, close: c.workingHours[4].close);
    }
    cafes[0].blockedSlots.add(BlockedSlot(
      id: 'blk_1',
      date: today.add(const Duration(days: 2)),
      startHour: 18,
      endHour: 21,
      reason: 'Private event – Uni study group',
    ));

    // ------------------------------------------------------------------ users
    final users = <AppUser>[
      _user('u_sara', UserRole.customer, 'Sara Ahmed', customerEmail, '+973 3344 5566',
          roast: 'Light', brew: 'V60 Pour-over')
        ..favoriteDrink = 'Iced Spanish Latte'
        ..favoriteCafeIds = ['cafe_seef', 'cafe_saar']
        ..completedSessions = 6,
      _user('u_owner', UserRole.owner, 'Ali Hasan', ownerEmail, '+973 3900 1122',
          cafeId: 'cafe_seef'),
      _user('u_owner2', UserRole.owner, 'Mariam Isa', 'mariam@brew.bh', '+973 3611 2233', cafeId: 'cafe_adliya'),
      _user('u_owner3', UserRole.owner, 'Yousif Jaffar', 'yousif@brew.bh', '+973 3622 3344', cafeId: 'cafe_saar'),
      _user('u_owner4', UserRole.owner, 'Noor Khalil', 'noor@brew.bh', '+973 3633 4455', cafeId: 'cafe_zallaq'),
      _user('u_owner5', UserRole.owner, 'Hamad Saleh', 'hamad@brew.bh', '+973 3644 5566', cafeId: 'cafe_juffair'),
      _user('u_owner6', UserRole.owner, 'Fatima Ali', 'fatima@brew.bh', '+973 3655 6677', cafeId: 'cafe_muharraq'),
      _user('u_owner7', UserRole.owner, 'Khalid Omar', 'khalid@brew.bh', '+973 3666 7788', cafeId: 'cafe_amwaj'),
      _user('u_owner8', UserRole.owner, 'Layla Nasser', 'layla@brew.bh', '+973 3677 8899', cafeId: 'cafe_riffa'),
      _user('u_c2', UserRole.customer, 'Ahmed Yusuf', 'ahmed@brew.bh', '+973 3200 1111'),
      _user('u_c3', UserRole.customer, 'Zainab Mahdi', 'zainab@brew.bh', '+973 3200 2222'),
      _user('u_c4', UserRole.customer, 'Omar Faisal', 'omar@brew.bh', '+973 3200 3333'),
      _user('u_c5', UserRole.customer, 'Huda Rashid', 'huda@brew.bh', '+973 3200 4444'),
    ];
    final customers = users.where((u) => !u.isOwner).toList();

    // ------------------------------------------------------------------ menu
    final menu = <MenuItem>[];
    for (final c in cafes) {
      final base = c.priceEspresso;
      final items = [
        ['Espresso', 'Hot Coffee', c.priceEspresso, 'Double shot, chocolatey and bright.', true],
        ['Spanish Latte', 'Hot Coffee', c.priceSpanishLatte, 'Espresso, steamed milk & condensed milk.', true],
        ['V60 Pour-over', 'Brew Bar', c.priceV60, 'Single-origin, hand-brewed to order.', true],
        ['Iced Spanish Latte', 'Iced Coffee', c.priceSpanishLatte + 0.2, 'Our best seller over ice.', false],
        ['Flat White', 'Hot Coffee', base + 0.5, 'Velvety micro-foam, double ristretto.', false],
        ['Cold Brew', 'Iced Coffee', base + 0.8, '18-hour steeped, smooth and low-acid.', false],
        ['Matcha Latte', 'Non-Coffee', base + 0.7, 'Ceremonial-grade matcha with oat milk.', false],
        ['Pistachio Cake', 'Desserts', 2.200, 'House-made, light and nutty.', false],
      ];
      for (var i = 0; i < items.length; i++) {
        final it = items[i];
        menu.add(MenuItem(
          id: 'menu_${c.id}_$i',
          cafeId: c.id,
          name: it[0] as String,
          category: it[1] as String,
          price: double.parse((it[2] as double).toStringAsFixed(3)),
          description: it[3] as String,
          signature: it[4] as bool,
          available: !(i == 6 && c.id == 'cafe_seef'),
        ));
      }
    }

    // ------------------------------------------------------------- pass plans
    final plans = <PassPlan>[];
    for (final c in cafes) {
      plans.addAll([
        PassPlan(
          id: 'plan_${c.id}_s', cafeId: c.id, name: 'Starter Pass', cupsPerMonth: 10,
          price: double.parse((c.priceSpanishLatte * 10 * 0.85).toStringAsFixed(3)),
          description: '10 drinks a month · any hot coffee · save 15%', colorIndex: 0,
        ),
        PassPlan(
          id: 'plan_${c.id}_d', cafeId: c.id, name: 'Daily Grind', cupsPerMonth: 30,
          price: double.parse((c.priceSpanishLatte * 30 * 0.7).toStringAsFixed(3)),
          description: 'One coffee every day · includes V60 · save 30%', colorIndex: 1,
        ),
      ]);
    }
    plans.add(PassPlan(
      id: 'plan_cafe_seef_x', cafeId: 'cafe_seef', name: 'Exam Season Pass', cupsPerMonth: 20,
      price: 25.000, description: '20 drinks + priority study table booking', colorIndex: 2,
    ));

    // ---------------------------------------------------------- subscriptions
    final subs = <PassSubscription>[];
    PassSubscription sub(String id, PassPlan p, AppUser u, int used, int daysAgo) {
      final start = today.subtract(Duration(days: daysAgo));
      return PassSubscription(
        id: id, planId: p.id, cafeId: p.cafeId, customerId: u.id, customerName: u.name,
        planName: p.name, cupsPerMonth: p.cupsPerMonth, price: p.price,
        startDate: start.subtract(const Duration(days: 60)), periodStart: start,
        cupsUsed: used, totalRedeemed: used + p.cupsPerMonth * 2 - 3, renewals: 2,
        redemptions: List.generate(used, (i) => start.add(Duration(days: i, hours: 9 + i % 6))),
      );
    }
    final seefPlans = plans.where((p) => p.cafeId == 'cafe_seef').toList();
    subs.addAll([
      sub('sub_1', seefPlans[0], customers[0], 6, 12),
      sub('sub_2', plans.firstWhere((p) => p.cafeId == 'cafe_saar'), customers[0], 2, 5),
      sub('sub_3', seefPlans[1], customers[1], 14, 18),
      sub('sub_4', seefPlans[2], customers[2], 9, 9),
      sub('sub_5', seefPlans[0], customers[3], 3, 4),
    ]);

    // --------------------------------------------------------------- bookings
    final bookings = <Booking>[];
    var bId = 0;
    void book(Cafe c, AppUser u, int dayOffset, double hour, String status,
        {int party = 2, double dur = 2, String note = '', String? group}) {
      bookings.add(Booking(
        id: 'bk_${bId++}', cafeId: c.id, cafeName: c.name, customerId: u.id,
        customerName: u.name, date: today.add(Duration(days: dayOffset)),
        startHour: hour, duration: dur, partySize: party, note: note, status: status,
        recurringGroupId: group,
        completedAt: status == BookingStatus.completed
            ? today.add(Duration(days: dayOffset, hours: (hour + dur).floor()))
            : null,
      ));
    }
    final seef = cafes[0];
    // Sara's bookings
    book(seef, customers[0], -6, 16, BookingStatus.completed, note: 'Window table please');
    book(seef, customers[0], -2, 10, BookingStatus.completed, party: 3);
    book(seef, customers[0], 1, 17, BookingStatus.scheduled, party: 4, note: 'Group study – need outlets', group: 'grp_sara');
    book(seef, customers[0], 8, 17, BookingStatus.scheduled, party: 4, note: 'Group study – need outlets', group: 'grp_sara');
    book(cafes[2], customers[0], 3, 9, BookingStatus.scheduled);
    book(cafes[1], customers[0], -9, 19, BookingStatus.completed);
    // Today's bookings at Seef (owner dashboard)
    book(seef, customers[1], 0, 9, BookingStatus.completed, party: 1);
    book(seef, customers[2], 0, now.hour.clamp(8, 22).toDouble(), BookingStatus.inProgress, party: 2);
    book(seef, customers[3], 0, (now.hour + 2).clamp(9, 23).toDouble(), BookingStatus.scheduled, party: 5, note: 'Birthday – small cake?');
    book(seef, customers[4], 0, (now.hour + 3).clamp(10, 23).toDouble(), BookingStatus.scheduled, party: 2);
    // Rest of the week
    for (var d = -5; d <= 12; d++) {
      if (d == 0) continue;
      final n = 1 + rnd.nextInt(3);
      for (var k = 0; k < n; k++) {
        final c = customers[1 + rnd.nextInt(customers.length - 1)];
        final h = 8.0 + rnd.nextInt(12);
        book(seef, c, d, h, d < 0
            ? (rnd.nextInt(6) == 0 ? BookingStatus.cancelled : BookingStatus.completed)
            : BookingStatus.scheduled, party: 1 + rnd.nextInt(4));
      }
    }

    // ---------------------------------------------------------------- reviews
    final reviews = <Review>[];
    const comments = [
      'Perfect for long study sessions, Wi-Fi never dropped once.',
      'Their V60 is on another level – fruity Ethiopian beans.',
      'Lovely staff, a bit noisy on weekends but great coffee.',
      'Prices are fair for the quality. Spanish latte is a must.',
      'Plenty of outlets and comfy chairs. My go-to exam spot.',
      'Beautiful interior, came for the vibe and stayed for the cake.',
      'Wi-Fi was slow in the evening but the coffee made up for it.',
      'Quiet in the mornings, ideal before lectures.',
    ];
    var rId = 0;
    for (final c in cafes) {
      final count = 3 + rnd.nextInt(4);
      for (var i = 0; i < count; i++) {
        final u = customers[(i + c.coverIndex) % customers.length];
        int score(double base) => (base + rnd.nextInt(2) - (rnd.nextInt(4) == 0 ? 1 : 0)).clamp(1, 5).toInt();
        reviews.add(Review(
          id: 'rv_${rId++}', cafeId: c.id, customerId: u.id, customerName: u.name,
          coffeeQuality: score(c.tags.contains('Specialty V60') ? 4 : 3),
          wifiReliability: score(c.wifiRating.roundToDouble() - 0.5),
          studyVibe: score(c.studyScore / 22),
          valueForMoney: score(c.avgPrice < 1.8 ? 4 : 3),
          comment: comments[(i + rId) % comments.length],
          createdAt: now.subtract(Duration(days: 2 + i * 9 + rnd.nextInt(5))),
          ownerReply: i == 0 && c.id == 'cafe_seef' ? 'Thank you Sara! See you at exam season!' : null,
        ));
      }
    }

    // ----------------------------------------------------------- transactions
    final txns = <CafeTransaction>[];
    var tId = 0;
    for (final c in cafes) {
      final scale = c.capacity / 50;
      for (var m = 5; m >= 0; m--) {
        final monthStart = DateTime(now.year, now.month - m, 1);
        final growth = 1 + (5 - m) * 0.06;
        void add(bool income, String cat, String title, double amount, int day,
            {String status = TxnStatus.paid, int? dueIn}) {
          // The current month is spread over the days that have passed, so the
          // demo shows a full month's activity on any day of the month.
          var d = day.clamp(1, 28);
          if (m == 0) d = 1 + ((d - 1) * (now.day - 1) / 27).round();
          final date = DateTime(monthStart.year, monthStart.month, d);
          if (date.isAfter(now)) return;
          txns.add(CafeTransaction(
            id: 'tx_${tId++}', cafeId: c.id, isIncome: income, category: cat,
            title: title, amount: double.parse(amount.toStringAsFixed(3)), date: date,
            dueDate: dueIn == null ? null : date.add(Duration(days: dueIn)), status: status,
          ));
        }
        final r = 0.85 + rnd.nextDouble() * 0.3;
        add(true, 'Menu Sales', 'Counter sales – week 1', 820 * scale * growth * r, 7);
        add(true, 'Menu Sales', 'Counter sales – week 2', 760 * scale * growth * r, 14);
        add(true, 'Menu Sales', 'Counter sales – week 3', 880 * scale * growth * r, 21);
        add(true, 'Coffee Pass', 'Coffee Pass subscriptions', 310 * scale * growth, 2);
        add(true, 'Table Bookings', 'Reserved table deposits', 140 * scale * growth * r, 25);
        add(false, 'Rent', 'Monthly shop rent', 650 * scale, 1);
        add(false, 'Coffee Beans', 'Specialty beans – 12 kg', 290 * scale * r, 5,
            status: m == 0 ? TxnStatus.pending : TxnStatus.paid, dueIn: 30);
        add(false, 'Milk', 'Fresh & oat milk supply', 180 * scale * r, 10,
            status: m == 0 ? TxnStatus.pending : TxnStatus.paid, dueIn: m == 0 ? -12 : 14);
        add(false, 'Packaging', 'Cups, lids & sleeves', 75 * scale, 15);
        add(false, 'Staff', 'Barista wages', 900 * scale, 27);
        add(false, 'Utilities', 'Electricity & water', 120 * scale * r, 20,
            status: m == 0 ? TxnStatus.pending : TxnStatus.paid, dueIn: 21);
      }
    }

    // ------------------------------------------------------------ saved lists
    final saved = [
      SavedList(id: 'sl_1', customerId: 'u_sara', name: 'Exam Study Spots',
          cafeIds: ['cafe_seef', 'cafe_juffair', 'cafe_riffa'], iconIndex: 0),
      SavedList(id: 'sl_2', customerId: 'u_sara', name: 'Weekend Hangouts',
          cafeIds: ['cafe_adliya', 'cafe_zallaq'], iconIndex: 1),
    ];

    // ------------------------------------------------------------- write all
    await Db.box(Db.users).putAll({for (final u in users) u.id: u.toMap()});
    await Db.box(Db.cafes).putAll({for (final c in cafes) c.id: c.toMap()});
    await Db.box(Db.menu).putAll({for (final m in menu) m.id: m.toMap()});
    await Db.box(Db.passPlans).putAll({for (final p in plans) p.id: p.toMap()});
    await Db.box(Db.subscriptions).putAll({for (final s in subs) s.id: s.toMap()});
    await Db.box(Db.bookings).putAll({for (final b in bookings) b.id: b.toMap()});
    await Db.box(Db.reviews).putAll({for (final r in reviews) r.id: r.toMap()});
    await Db.box(Db.transactions).putAll({for (final t in txns) t.id: t.toMap()});
    await Db.box(Db.savedLists).putAll({for (final s in saved) s.id: s.toMap()});
  }
}
