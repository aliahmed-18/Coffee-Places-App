import 'dart:typed_data';

import 'map_utils.dart';

/// A coffee menu offering managed by the cafe owner (Menu CRUD).
class MenuItem {
  static const categories = [
    'Hot Coffee', 'Iced Coffee', 'Brew Bar', 'Non-Coffee', 'Desserts'
  ];

  final String id;
  String cafeId;
  String name;
  String category;
  double price;
  String description;
  Uint8List? photo;
  bool available;
  bool signature;

  MenuItem({
    required this.id,
    required this.cafeId,
    required this.name,
    required this.category,
    required this.price,
    this.description = '',
    this.photo,
    this.available = true,
    this.signature = false,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'cafeId': cafeId,
        'name': name,
        'category': category,
        'price': price,
        'description': description,
        'photo': photo,
        'available': available,
        'signature': signature,
      };

  factory MenuItem.fromMap(Map<String, dynamic> m) => MenuItem(
        id: m['id'],
        cafeId: m['cafeId'],
        name: m['name'] ?? '',
        category: m['category'] ?? categories.first,
        price: asDouble(m['price']),
        description: m['description'] ?? '',
        photo: asBytes(m['photo']),
        available: m['available'] != false,
        signature: m['signature'] == true,
      );
}
