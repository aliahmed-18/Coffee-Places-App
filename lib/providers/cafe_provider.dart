import 'package:flutter/material.dart';

import '../models/cafe.dart';
import '../models/finance.dart';
import '../models/menu_item.dart';
import '../models/review.dart';
import '../services/db.dart';
import 'box_notifier.dart';

/// Search & filter parameters (multi-parameter filtering).
class CafeFilter {
  String query;
  Set<String> areas;
  RangeValues priceRange; // average drink price in BHD
  int minWifi; // Mbps
  bool studyFriendly;
  bool outletsOnly;
  bool quietOnly;
  bool openNow;
  bool openLate;
  bool parking;
  bool outdoor;
  String? tag;
  String sort;

  static const maxPrice = 3.5;
  static const sorts = [
    'Recommended', 'Price: Low to High', 'Fastest Wi-Fi', 'Top Rated', 'Study Score'
  ];

  CafeFilter({
    this.query = '',
    Set<String>? areas,
    this.priceRange = const RangeValues(0, maxPrice),
    this.minWifi = 0,
    this.studyFriendly = false,
    this.outletsOnly = false,
    this.quietOnly = false,
    this.openNow = false,
    this.openLate = false,
    this.parking = false,
    this.outdoor = false,
    this.tag,
    this.sort = 'Recommended',
  }) : areas = areas ?? {};

  int get activeCount =>
      areas.length +
      (priceRange.start > 0 || priceRange.end < maxPrice ? 1 : 0) +
      (minWifi > 0 ? 1 : 0) +
      [studyFriendly, outletsOnly, quietOnly, openNow, openLate, parking, outdoor]
          .where((b) => b)
          .length +
      (tag != null ? 1 : 0);

  CafeFilter copy() => CafeFilter(
        query: query,
        areas: {...areas},
        priceRange: priceRange,
        minWifi: minWifi,
        studyFriendly: studyFriendly,
        outletsOnly: outletsOnly,
        quietOnly: quietOnly,
        openNow: openNow,
        openLate: openLate,
        parking: parking,
        outdoor: outdoor,
        tag: tag,
        sort: sort,
      );
}

/// Cafes, menus, reviews and saved comparison lists.
class CafeProvider extends BoxNotifier {
  CafeProvider() : super([Db.cafes, Db.menu, Db.reviews, Db.savedLists]);

  List<Cafe> _cafes = [];
  List<MenuItem> _menu = [];
  List<Review> _reviews = [];
  List<SavedList> _saved = [];
  final Map<String, RatingSummary> _ratings = {};

  CafeFilter filter = CafeFilter();

  List<Cafe> get cafes => _cafes;

  @override
  void load() {
    _cafes = readAll(Db.cafes, Cafe.fromMap)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    _menu = readAll(Db.menu, MenuItem.fromMap);
    _reviews = readAll(Db.reviews, Review.fromMap)
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    _saved = readAll(Db.savedLists, SavedList.fromMap)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    // Dynamic rating sync: recompute every cafe's attribute averages.
    _ratings.clear();
    for (final c in _cafes) {
      _ratings[c.id] = RatingSummary.from(_reviews.where((r) => r.cafeId == c.id).toList());
    }
  }

  Cafe? byId(String? id) => _cafes.where((c) => c.id == id).firstOrNull;

  RatingSummary ratingFor(String cafeId) => _ratings[cafeId] ?? const RatingSummary();

  List<Cafe> get featured {
    final f = _cafes.where((c) => c.featured).toList()
      ..sort((a, b) => ratingFor(b.id).overall.compareTo(ratingFor(a.id).overall));
    return f.isEmpty ? _cafes.take(4).toList() : f;
  }

  List<Cafe> byCategory(String tag) {
    switch (tag) {
      case 'Best for Study':
        return _cafes.where((c) => c.isStudyFriendly || c.tags.contains(tag)).toList()
          ..sort((a, b) => b.studyScore.compareTo(a.studyScore));
      case 'Open Late':
        return _cafes.where((c) => c.isOpenLate).toList();
      default:
        return _cafes.where((c) => c.tags.contains(tag)).toList();
    }
  }

  // ------------------------------------------------------------ search
  List<Cafe> search([CafeFilter? f]) {
    f ??= filter;
    final q = f.query.trim().toLowerCase();
    final result = _cafes.where((c) {
      if (q.isNotEmpty &&
          !c.name.toLowerCase().contains(q) &&
          !c.area.toLowerCase().contains(q) &&
          !c.tags.any((t) => t.toLowerCase().contains(q)) &&
          !c.description.toLowerCase().contains(q)) {
        return false;
      }
      if (f!.areas.isNotEmpty && !f.areas.contains(c.area)) return false;
      if (c.avgPrice < f.priceRange.start || c.avgPrice > f.priceRange.end) return false;
      if (c.wifiMbps < f.minWifi) return false;
      if (f.studyFriendly && !c.isStudyFriendly) return false;
      if (f.outletsOnly && c.outlets != 'Plenty') return false;
      if (f.quietOnly && c.noise != 'Quiet') return false;
      if (f.openNow && !c.isOpenNow) return false;
      if (f.openLate && !c.isOpenLate) return false;
      if (f.parking && !c.parking) return false;
      if (f.outdoor && !c.outdoorSeating) return false;
      if (f.tag != null && !byCategory(f.tag!).contains(c)) return false;
      return true;
    }).toList();

    switch (f.sort) {
      case 'Price: Low to High':
        result.sort((a, b) => a.avgPrice.compareTo(b.avgPrice));
        break;
      case 'Fastest Wi-Fi':
        result.sort((a, b) => b.wifiMbps.compareTo(a.wifiMbps));
        break;
      case 'Top Rated':
        result.sort((a, b) => ratingFor(b.id).overall.compareTo(ratingFor(a.id).overall));
        break;
      case 'Study Score':
        result.sort((a, b) => b.studyScore.compareTo(a.studyScore));
        break;
      default:
        result.sort((a, b) {
          final sa = ratingFor(a.id).overall * 20 + a.studyScore * 0.5 + (a.featured ? 10 : 0);
          final sb = ratingFor(b.id).overall * 20 + b.studyScore * 0.5 + (b.featured ? 10 : 0);
          return sb.compareTo(sa);
        });
    }
    return result;
  }

  void updateFilter(CafeFilter f) {
    filter = f;
    notifyListeners();
  }

  void resetFilter() {
    filter = CafeFilter(query: filter.query);
    notifyListeners();
  }

  // ------------------------------------------------------------ cafe CRUD
  Future<void> saveCafe(Cafe c) => Db.box(Db.cafes).put(c.id, c.toMap());

  Future<void> addBlockedSlot(Cafe c, BlockedSlot s) async {
    c.blockedSlots.add(s);
    await saveCafe(c);
  }

  Future<void> removeBlockedSlot(Cafe c, String slotId) async {
    c.blockedSlots.removeWhere((s) => s.id == slotId);
    await saveCafe(c);
  }

  // ------------------------------------------------------------ menu CRUD
  List<MenuItem> menuFor(String cafeId) => _menu.where((m) => m.cafeId == cafeId).toList()
    ..sort((a, b) {
      final c = MenuItem.categories.indexOf(a.category).compareTo(MenuItem.categories.indexOf(b.category));
      return c != 0 ? c : a.name.compareTo(b.name);
    });

  Future<void> saveMenuItem(MenuItem m) => Db.box(Db.menu).put(m.id, m.toMap());
  Future<void> deleteMenuItem(String id) => Db.box(Db.menu).delete(id);

  // ------------------------------------------------------------ reviews
  List<Review> reviewsFor(String cafeId) => _reviews.where((r) => r.cafeId == cafeId).toList();
  List<Review> reviewsBy(String userId) => _reviews.where((r) => r.customerId == userId).toList();

  Future<void> saveReview(Review r) => Db.box(Db.reviews).put(r.id, r.toMap());
  Future<void> deleteReview(String id) => Db.box(Db.reviews).delete(id);

  // ------------------------------------------------------------ saved lists
  List<SavedList> savedListsFor(String userId) =>
      _saved.where((s) => s.customerId == userId).toList();

  Future<void> saveList(SavedList s) => Db.box(Db.savedLists).put(s.id, s.toMap());
  Future<void> deleteList(String id) => Db.box(Db.savedLists).delete(id);
}
