import 'package:flutter/foundation.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../services/db.dart';

/// Base class for our Providers (ChangeNotifier – Slide 11).
///
/// It listens to one or more Hive boxes using `box.listenable()`
/// (Slide 09, "Listening to Changes"). Whenever any box changes – even
/// when another provider writes to it – the data is reloaded and every
/// `Consumer` / `context.watch` rebuilds automatically.
abstract class BoxNotifier extends ChangeNotifier {
  final List<ValueListenable<Box>> _listenables = [];

  BoxNotifier(List<String> boxNames) {
    for (final name in boxNames) {
      final l = Db.box(name).listenable();
      l.addListener(_onBoxChanged);
      _listenables.add(l);
    }
    load();
  }

  /// Read the boxes into typed lists.
  void load();

  void _onBoxChanged() {
    load();
    notifyListeners();
  }

  /// Helper: read every map in a box and convert with [fromMap].
  List<T> readAll<T>(String box, T Function(Map<String, dynamic>) fromMap) =>
      Db.box(box)
          .values
          .map((v) => fromMap(Map<String, dynamic>.from(v as Map)))
          .toList();

  @override
  void dispose() {
    for (final l in _listenables) {
      l.removeListener(_onBoxChanged);
    }
    super.dispose();
  }
}
