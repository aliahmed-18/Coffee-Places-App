import 'dart:typed_data';

import 'map_utils.dart';

/// The two roles supported by the app.
enum UserRole { customer, owner }

extension UserRoleX on UserRole {
  String get label =>
      this == UserRole.customer ? 'Coffee Explorer' : 'Cafe Owner / Barista';
  String get key => name;
  static UserRole fromKey(String? k) =>
      k == 'owner' ? UserRole.owner : UserRole.customer;
}

class AppUser {
  final String id;
  UserRole role;
  String name;
  String email;
  String phone;
  String passwordHash;
  String salt;
  Uint8List? photo;
  String preferredRoast; // Light / Medium / Dark
  String brewStyle; // V60, Espresso, Cold Brew ...
  String favoriteDrink;
  List<Uint8List> favoriteDrinkPhotos;
  List<String> favoriteCafeIds;
  String? cafeId; // owners manage one branch
  int completedSessions;
  DateTime createdAt;

  AppUser({
    required this.id,
    required this.role,
    required this.name,
    required this.email,
    required this.phone,
    required this.passwordHash,
    required this.salt,
    this.photo,
    this.preferredRoast = 'Medium',
    this.brewStyle = 'V60 Pour-over',
    this.favoriteDrink = 'Spanish Latte',
    List<Uint8List>? favoriteDrinkPhotos,
    List<String>? favoriteCafeIds,
    this.cafeId,
    this.completedSessions = 0,
    DateTime? createdAt,
  })  : favoriteDrinkPhotos = favoriteDrinkPhotos ?? [],
        favoriteCafeIds = favoriteCafeIds ?? [],
        createdAt = createdAt ?? DateTime.now();

  bool get isOwner => role == UserRole.owner;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'role': role.key,
        'name': name,
        'email': email,
        'phone': phone,
        'passwordHash': passwordHash,
        'salt': salt,
        'photo': photo,
        'preferredRoast': preferredRoast,
        'brewStyle': brewStyle,
        'favoriteDrink': favoriteDrink,
        'favoriteDrinkPhotos': favoriteDrinkPhotos,
        'favoriteCafeIds': favoriteCafeIds,
        'cafeId': cafeId,
        'completedSessions': completedSessions,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  factory AppUser.fromMap(Map<String, dynamic> m) => AppUser(
        id: m['id'],
        role: UserRoleX.fromKey(m['role']),
        name: m['name'] ?? '',
        email: m['email'] ?? '',
        phone: m['phone'] ?? '',
        passwordHash: m['passwordHash'] ?? '',
        salt: m['salt'] ?? '',
        photo: asBytes(m['photo']),
        preferredRoast: m['preferredRoast'] ?? 'Medium',
        brewStyle: m['brewStyle'] ?? 'V60 Pour-over',
        favoriteDrink: m['favoriteDrink'] ?? 'Spanish Latte',
        favoriteDrinkPhotos: asBytesList(m['favoriteDrinkPhotos']),
        favoriteCafeIds: asStringList(m['favoriteCafeIds']),
        cafeId: m['cafeId'],
        completedSessions: asInt(m['completedSessions']),
        createdAt: asDate(m['createdAt']),
      );
}
