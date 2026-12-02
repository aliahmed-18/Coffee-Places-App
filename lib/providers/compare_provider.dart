import 'package:flutter/foundation.dart';

/// Holds the 2–3 cafes the explorer picked for side-by-side comparison.
/// This is shared app state: cafe cards, details pages and the compare
/// screen all read/update it.
class CompareProvider with ChangeNotifier {
  static const maxCafes = 3;
  final List<String> _ids = [];

  List<String> get ids => List.unmodifiable(_ids);
  int get count => _ids.length;
  bool get canCompare => _ids.length >= 2;
  bool get isFull => _ids.length >= maxCafes;
  bool contains(String id) => _ids.contains(id);

  /// Returns false if the selection is already full.
  bool toggle(String id) {
    if (_ids.contains(id)) {
      _ids.remove(id);
    } else {
      if (isFull) return false;
      _ids.add(id);
    }
    notifyListeners();
    return true;
  }

  void setAll(List<String> ids) {
    _ids
      ..clear()
      ..addAll(ids.take(maxCafes));
    notifyListeners();
  }

  void clear() {
    _ids.clear();
    notifyListeners();
  }
}
