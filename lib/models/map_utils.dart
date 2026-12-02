import 'dart:typed_data';

/// Hive returns `Map<dynamic, dynamic>` and `List<dynamic>` when we read
/// plain maps back from a box. These helpers convert them safely into
/// typed Dart values for our model classes.
Map<String, dynamic> asMap(dynamic v) =>
    v == null ? <String, dynamic>{} : Map<String, dynamic>.from(v as Map);

List<String> asStringList(dynamic v) =>
    v == null ? <String>[] : List<String>.from((v as List).map((e) => '$e'));

List<Uint8List> asBytesList(dynamic v) {
  if (v == null) return <Uint8List>[];
  return (v as List)
      .whereType<List<int>>()
      .map((e) => e is Uint8List ? e : Uint8List.fromList(e))
      .toList();
}

Uint8List? asBytes(dynamic v) {
  if (v == null) return null;
  if (v is Uint8List) return v;
  if (v is List<int>) return Uint8List.fromList(v);
  return null;
}

double asDouble(dynamic v, [double fallback = 0]) =>
    v == null ? fallback : (v as num).toDouble();

int asInt(dynamic v, [int fallback = 0]) =>
    v == null ? fallback : (v as num).toInt();

DateTime asDate(dynamic v) => v is DateTime
    ? v
    : DateTime.fromMillisecondsSinceEpoch(asInt(v, 0));

DateTime? asDateOrNull(dynamic v) => v == null ? null : asDate(v);
