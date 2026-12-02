import '../models/app_user.dart';
import '../models/cafe.dart';
import '../services/auth_service.dart';
import '../services/db.dart';
import '../utils/formatters.dart';
import 'box_notifier.dart';

/// Authentication + role management + profile editing.
class AuthProvider extends BoxNotifier {
  AuthProvider() : super([Db.users]);

  List<AppUser> _users = [];
  AppUser? _current;

  AppUser? get currentUser => _current;
  bool get isLoggedIn => _current != null;
  bool get isOwner => _current?.isOwner ?? false;

  @override
  void load() {
    _users = readAll(Db.users, AppUser.fromMap);
    final sessionId = Db.box(Db.session).get('userId') as String?;
    _current = sessionId == null
        ? null
        : _users.where((u) => u.id == sessionId).firstOrNull;
  }

  AppUser? userById(String id) => _users.where((u) => u.id == id).firstOrNull;

  /// Returns null on success, or an error message.
  Future<String?> login(String email, String password) async {
    await Future.delayed(const Duration(milliseconds: 600)); // feel of a real request
    final e = email.trim().toLowerCase();
    final user = _users.where((u) => u.email.toLowerCase() == e).firstOrNull;
    if (user == null || !AuthService.verify(password, user.salt, user.passwordHash)) {
      return 'Incorrect email or password';
    }
    await Db.box(Db.session).put('userId', user.id);
    load();
    notifyListeners();
    return null;
  }

  Future<String?> signUp({
    required String name,
    required String email,
    required String phone,
    required String password,
    required UserRole role,
    String? cafeName,
    String? area,
  }) async {
    await Future.delayed(const Duration(milliseconds: 600));
    final e = email.trim().toLowerCase();
    if (_users.any((u) => u.email.toLowerCase() == e)) {
      return 'An account with this email already exists';
    }
    final salt = AuthService.newSalt();
    final user = AppUser(
      id: newId('u'),
      role: role,
      name: name.trim(),
      email: e,
      phone: phone.trim(),
      salt: salt,
      passwordHash: AuthService.hash(password, salt),
    );

    // Owners get their own cafe branch right away.
    if (role == UserRole.owner) {
      final cafe = Cafe(
        id: newId('cafe'),
        ownerId: user.id,
        name: (cafeName ?? '').trim().isEmpty ? '${user.name}\'s Cafe' : cafeName!.trim(),
        area: area ?? CafeOptions.areas.first,
        coverIndex: DateTime.now().millisecond % 8,
      );
      user.cafeId = cafe.id;
      await Db.box(Db.cafes).put(cafe.id, cafe.toMap());
    }
    await Db.box(Db.users).put(user.id, user.toMap());
    await Db.box(Db.session).put('userId', user.id);
    load();
    notifyListeners();
    return null;
  }

  Future<void> logout() async {
    await Db.box(Db.session).delete('userId');
    _current = null;
    notifyListeners();
  }

  Future<void> saveUser(AppUser user) async {
    await Db.box(Db.users).put(user.id, user.toMap());
  }

  Future<String?> changePassword(String oldPw, String newPw) async {
    final u = _current;
    if (u == null) return 'Not signed in';
    if (!AuthService.verify(oldPw, u.salt, u.passwordHash)) {
      return 'Current password is incorrect';
    }
    u.salt = AuthService.newSalt();
    u.passwordHash = AuthService.hash(newPw, u.salt);
    await saveUser(u);
    return null;
  }

  bool isFavorite(String cafeId) =>
      _current?.favoriteCafeIds.contains(cafeId) ?? false;

  Future<void> toggleFavorite(String cafeId) async {
    final u = _current;
    if (u == null) return;
    if (u.favoriteCafeIds.contains(cafeId)) {
      u.favoriteCafeIds.remove(cafeId);
    } else {
      u.favoriteCafeIds.add(cafeId);
    }
    await saveUser(u);
  }
}
