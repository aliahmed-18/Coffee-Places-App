// ITCS444 - Assignment 2: UI Design, Authentication & Profiles
// Project: Development of a Mobile App for Comparing Coffee Places
//          & Managing Cafe Experiences  (app name: Coffee Places)
//
// Single-file Flutter app (main.dart only, no extra packages).
//  1. Authentication & role management: login / sign-up with validation,
//     Customer (Coffee Explorer) vs Cafe Owner / Barista.
//  2. Profile & cafe branch management: view and edit customer profile
//     and cafe branch profile (specs, amenities, photos).
//  3. Role-based dashboards & navigation: different home screens and
//     navigation bars for each role.
//
// Demo accounts (password: Coffee123)
//   Customer:   sara@brew.bh
//   Cafe Owner: owner@brew.bh

import 'package:flutter/material.dart';

void main() => runApp(const CoffeePlacesApp());

// =====================================================================
// Colours
// =====================================================================
const kEspresso = Color(0xFF2B1A12);
const kCoffee = Color(0xFF6F4E37);
const kCaramel = Color(0xFFC8925A);
const kLatte = Color(0xFFE8D5C0);
const kCream = Color(0xFFFAF6F1);
const kMint = Color(0xFF2E9E78);
const kMuted = Color(0xFF8A7B70);

// =====================================================================
// Models
// =====================================================================
enum UserRole { customer, owner }

class AppUser {
  String name;
  String email;
  String phone;
  String password;
  UserRole role;
  String photoUrl;
  String preferredRoast;
  String brewStyle;
  List<String> favoriteDrinkPhotos;
  Cafe? cafe; // only for owners

  AppUser({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    required this.role,
    this.photoUrl = '',
    this.preferredRoast = 'Medium',
    this.brewStyle = 'V60',
    List<String>? favoriteDrinkPhotos,
    this.cafe,
  }) : favoriteDrinkPhotos = favoriteDrinkPhotos ?? [];

  bool get isOwner => role == UserRole.owner;
}

class Cafe {
  String name;
  String area;
  int capacity;
  TimeOfDay opens;
  TimeOfDay closes;
  String wifiTier;
  String outlets;
  double avgPrice; // BHD
  List<String> photos;
  List<String> tags;

  Cafe({
    required this.name,
    required this.area,
    this.capacity = 30,
    this.opens = const TimeOfDay(hour: 7, minute: 0),
    this.closes = const TimeOfDay(hour: 23, minute: 0),
    this.wifiTier = 'Fast',
    this.outlets = 'Limited',
    this.avgPrice = 1.800,
    List<String>? photos,
    List<String>? tags,
  })  : photos = photos ?? [],
        tags = tags ?? [];

  /// Open after midnight (closing time between 12 AM and 5 AM) or tagged 'Open Late'.
  bool get isOpenLate => closes.hour < 5 || tags.contains('Open Late');

  /// How complete the branch profile is (shown on the owner dashboard).
  double get profileStatus {
    var done = 0;
    if (name.isNotEmpty) done++;
    if (capacity > 0) done++;
    if (avgPrice > 0) done++;
    if (photos.isNotEmpty) done++;
    if (photos.length >= 3) done++;
    if (tags.isNotEmpty) done++;
    return done / 6;
  }
}

class Options {
  static const areas = ['Seef', 'Adliya', 'Saar', 'Zallaq', 'Juffair', 'Muharraq', 'Riffa'];
  static const wifiTiers = ['No Wi-Fi', 'Basic', 'Fast', 'Ultra'];
  static const outlets = ['None', 'Limited', 'Plenty'];
  static const roasts = ['Light', 'Medium', 'Dark'];
  static const brewStyles = ['Espresso', 'V60', 'Cold Brew', 'French Press', 'Latte'];
  static const tags = ['Best for Study', 'Specialty V60', 'Open Late', 'Quiet Zone', 'Family Friendly'];

  /// Sample photo gallery (used instead of the camera in this single-file version).
  static List<String> gallery(String prefix) =>
      List.generate(9, (i) => 'https://picsum.photos/seed/$prefix$i/400/300');
}

// =====================================================================
// Local "database" + authentication (local validated auth)
// =====================================================================
class AppData {
  static AppUser? currentUser;

  static final List<Cafe> cafes = [
    Cafe(
      name: 'Seef Study House', area: 'Seef', capacity: 60, wifiTier: 'Ultra', outlets: 'Plenty',
      avgPrice: 1.833, closes: const TimeOfDay(hour: 1, minute: 0),
      photos: Options.gallery('seef').take(2).toList(),
      tags: ['Best for Study', 'Quiet Zone', 'Open Late'],
    ),
    Cafe(
      name: 'Adliya Roastery', area: 'Adliya', capacity: 40, wifiTier: 'Fast', outlets: 'Limited',
      avgPrice: 2.100, photos: Options.gallery('adliya').take(1).toList(), tags: ['Specialty V60'],
    ),
    Cafe(
      name: 'Saar Garden Cafe', area: 'Saar', capacity: 50, wifiTier: 'Basic', outlets: 'Limited',
      avgPrice: 1.600, photos: Options.gallery('saar').take(1).toList(), tags: ['Family Friendly'],
    ),
    Cafe(
      name: 'Night Owl Juffair', area: 'Juffair', capacity: 35, wifiTier: 'Fast', outlets: 'Plenty',
      avgPrice: 1.900, closes: const TimeOfDay(hour: 3, minute: 0), tags: ['Open Late', 'Best for Study'],
    ),
  ];

  static final List<AppUser> users = [
    AppUser(
      name: 'Sara Ahmed', email: 'sara@brew.bh', phone: '+973 3344 5566', password: 'Coffee123',
      role: UserRole.customer, preferredRoast: 'Light', brewStyle: 'V60',
    ),
    AppUser(
      name: 'Ali Hasan', email: 'owner@brew.bh', phone: '+973 3900 1122', password: 'Coffee123',
      role: UserRole.owner, cafe: cafes[0],
    ),
  ];

  /// Returns null on success, otherwise an error message.
  static String? login(String email, String password) {
    for (final u in users) {
      if (u.email == email.trim().toLowerCase() && u.password == password) {
        currentUser = u;
        return null;
      }
    }
    return 'Incorrect email or password';
  }

  static String? signUp(AppUser user) {
    if (users.any((u) => u.email == user.email)) {
      return 'An account with this email already exists';
    }
    if (user.isOwner && user.cafe != null) cafes.add(user.cafe!);
    users.add(user);
    currentUser = user;
    return null;
  }

  static void logout() => currentUser = null;
}

// =====================================================================
// Validators (Form validation)
// =====================================================================
class Validators {
  static String? name(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your name';
    if (v.trim().length < 3) return 'Name must be at least 3 characters';
    return null;
  }

  static String? email(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your email';
    if (!RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$').hasMatch(v.trim())) return 'Enter a valid email';
    return null;
  }

  static String? phone(String? v) {
    if (v == null || v.trim().isEmpty) return 'Please enter your phone';
    final digits = v.replaceAll(RegExp(r'[\s+-]'), '');
    if (!RegExp(r'^\d{8,12}$').hasMatch(digits)) return 'Enter a valid phone (8-12 digits)';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Please enter a password';
    if (v.length < 6) return 'Use at least 6 characters';
    if (!RegExp(r'[A-Za-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v)) return 'Use letters and numbers';
    return null;
  }

  static String? required(String? v) => (v == null || v.trim().isEmpty) ? 'Required' : null;
}

// =====================================================================
// App + named routes
// =====================================================================
class CoffeePlacesApp extends StatelessWidget {
  const CoffeePlacesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Coffee Places',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        colorScheme: ColorScheme.fromSeed(seedColor: kCoffee, primary: kCoffee, secondary: kCaramel),
        scaffoldBackgroundColor: kCream,
        appBarTheme: const AppBarTheme(backgroundColor: kCream, foregroundColor: kEspresso),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: kCoffee,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: kLatte),
          ),
        ),
      ),
      initialRoute: '/login',
      routes: {
        '/login': (_) => const LoginScreen(),
        '/signup': (_) => const SignupScreen(),
        '/customer': (_) => const CustomerShell(),
        '/owner': (_) => const OwnerShell(),
        '/edit-profile': (_) => const EditProfileScreen(),
        '/edit-cafe': (_) => const EditCafeScreen(),
      },
      onGenerateRoute: (settings) {
        if (settings.name == '/cafe') {
          return MaterialPageRoute(builder: (_) => CafeDetailsScreen(cafe: settings.arguments as Cafe));
        }
        return null;
      },
    );
  }
}

/// Sends the signed-in user to the dashboard of their role.
void goHome(BuildContext context) {
  final route = AppData.currentUser!.isOwner ? '/owner' : '/customer';
  Navigator.pushNamedAndRemoveUntil(context, route, (_) => false);
}

void showMessage(BuildContext context, String text, {Color color = kEspresso}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text), backgroundColor: color, behavior: SnackBarBehavior.floating),
  );
}

// =====================================================================
// 1. AUTHENTICATION
// =====================================================================
class AuthHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  const AuthHeader({super.key, required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 60, 24, 30),
      decoration: const BoxDecoration(
        gradient: LinearGradient(colors: [kEspresso, kCoffee]),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(32)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: kCream, borderRadius: BorderRadius.circular(18)),
          child: const Icon(Icons.coffee, color: kCoffee, size: 34),
        ),
        const SizedBox(height: 18),
        Text(title, style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(subtitle, style: const TextStyle(color: kLatte)),
      ]),
    );
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _hidePassword = true;
  String? _error;

  void _login() {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    final error = AppData.login(_email.text, _password.text);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    goHome(context);
  }

  void _fillDemo(String email) {
    _email.text = email;
    _password.text = 'Coffee123';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: ListView(children: [
        const AuthHeader(title: 'Welcome back', subtitle: 'Sign in to compare the best coffee places in Bahrain.'),
        Padding(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(children: [
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email)),
                validator: Validators.email,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _password,
                obscureText: _hidePassword,
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(_hidePassword ? Icons.visibility : Icons.visibility_off),
                    onPressed: () => setState(() => _hidePassword = !_hidePassword),
                  ),
                ),
                validator: (v) => (v == null || v.isEmpty) ? 'Please enter your password' : null,
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_error!, style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                ),
              const SizedBox(height: 22),
              ElevatedButton(onPressed: _login, child: const Text('Sign in')),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, '/signup'),
                child: const Text('New here? Create an account'),
              ),
              const SizedBox(height: 10),
              const Text('Quick demo login', style: TextStyle(color: kMuted)),
              const SizedBox(height: 8),
              Row(children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _fillDemo('sara@brew.bh'),
                    icon: const Icon(Icons.explore),
                    label: const Text('Customer'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => _fillDemo('owner@brew.bh'),
                    icon: const Icon(Icons.storefront),
                    label: const Text('Cafe Owner'),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ]),
    );
  }
}

class SignupScreen extends StatefulWidget {
  const SignupScreen({super.key});

  @override
  State<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends State<SignupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _cafeName = TextEditingController();
  UserRole _role = UserRole.customer;
  String _area = Options.areas.first;

  void _signUp() {
    if (!_formKey.currentState!.validate()) return;
    final user = AppUser(
      name: _name.text.trim(),
      email: _email.text.trim().toLowerCase(),
      phone: _phone.text.trim(),
      password: _password.text,
      role: _role,
      cafe: _role == UserRole.owner ? Cafe(name: _cafeName.text.trim(), area: _area) : null,
    );
    final error = AppData.signUp(user);
    if (error != null) {
      showMessage(context, error, color: Colors.red);
      return;
    }
    showMessage(context, 'Welcome to Coffee Places, ${user.name}!');
    goHome(context);
  }

  Widget _roleCard(UserRole role, IconData icon, String title, String subtitle) {
    final selected = _role == role;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _role = role),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? kCoffee : Colors.white,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: selected ? kCoffee : kLatte),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: selected ? Colors.white : kCoffee),
            const SizedBox(height: 8),
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: selected ? Colors.white : kEspresso)),
            Text(subtitle, style: TextStyle(fontSize: 12, color: selected ? kLatte : kMuted)),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          const Text('I am a...', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 10),
          Row(children: [
            _roleCard(UserRole.customer, Icons.explore, 'Coffee Explorer', 'Compare, book & rate'),
            const SizedBox(width: 12),
            _roleCard(UserRole.owner, Icons.storefront, 'Cafe Owner', 'Manage my cafe'),
          ]),
          const SizedBox(height: 18),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person)),
            validator: Validators.name,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _email,
            decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email)),
            validator: Validators.email,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone', prefixIcon: Icon(Icons.phone)),
            validator: Validators.phone,
          ),
          if (_role == UserRole.owner) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _cafeName,
              decoration: const InputDecoration(labelText: 'Cafe name', prefixIcon: Icon(Icons.local_cafe)),
              validator: Validators.required,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _area,
              decoration: const InputDecoration(labelText: 'Area', prefixIcon: Icon(Icons.place)),
              items: Options.areas.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
              onChanged: (v) => setState(() => _area = v!),
            ),
          ],
          const SizedBox(height: 12),
          TextFormField(
            controller: _password,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Password', prefixIcon: Icon(Icons.lock)),
            validator: Validators.password,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _confirm,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Confirm password', prefixIcon: Icon(Icons.lock_outline)),
            validator: (v) => v != _password.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 22),
          ElevatedButton(
            onPressed: _signUp,
            child: Text(_role == UserRole.owner ? 'Create owner account' : 'Create customer account'),
          ),
        ]),
      ),
    );
  }
}

// =====================================================================
// Shared widgets
// =====================================================================
class PhotoBox extends StatelessWidget {
  final String url;
  final double width;
  final double height;
  const PhotoBox({super.key, required this.url, this.width = 110, this.height = 85});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: width,
        height: height,
        color: kLatte,
        child: url.isEmpty
            ? const Icon(Icons.local_cafe, color: kCoffee, size: 36)
            : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(Icons.image, color: kCoffee),
              ),
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  final AppUser user;
  final double radius;
  const Avatar({super.key, required this.user, this.radius = 30});

  @override
  Widget build(BuildContext context) {
    final initials = user.name.split(' ').where((p) => p.isNotEmpty).map((p) => p[0]).take(2).join();
    return CircleAvatar(
      radius: radius,
      backgroundColor: kLatte,
      foregroundImage: user.photoUrl.isEmpty ? null : NetworkImage(user.photoUrl),
      child: Text(initials, style: const TextStyle(color: kCoffee, fontWeight: FontWeight.bold)),
    );
  }
}

/// Lets the user choose a photo from the sample gallery.
Future<String?> pickPhoto(BuildContext context, String prefix) {
  final photos = Options.gallery(prefix);
  return showModalBottomSheet<String>(
    context: context,
    builder: (context) => GridView.count(
      padding: const EdgeInsets.all(16),
      crossAxisCount: 3,
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      children: [
        for (final p in photos)
          GestureDetector(onTap: () => Navigator.pop(context, p), child: PhotoBox(url: p)),
      ],
    ),
  );
}

class InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const InfoRow(this.icon, this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      leading: Icon(icon, color: kCaramel),
      title: Text(label),
      trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }
}

class SummaryCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;
  const SummaryCard({super.key, required this.icon, required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Icon(icon, color: color),
            const SizedBox(height: 8),
            Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text(label, style: const TextStyle(color: kMuted)),
          ]),
        ),
      ),
    );
  }
}

// =====================================================================
// 3. CUSTOMER DASHBOARD + NAVIGATION
// =====================================================================
class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});

  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [const CustomerHomeScreen(), const ProfileScreen()];
    return Scaffold(
      body: SafeArea(child: pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class CustomerHomeScreen extends StatefulWidget {
  const CustomerHomeScreen({super.key});

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  String? _category;

  List<Cafe> get _cafes {
    if (_category == null) return AppData.cafes;
    if (_category == 'Open Late') return AppData.cafes.where((c) => c.isOpenLate).toList();
    return AppData.cafes.where((c) => c.tags.contains(_category)).toList();
  }

  @override
  Widget build(BuildContext context) {
    final user = AppData.currentUser!;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Hello, ${user.name.split(' ').first}', style: const TextStyle(color: kMuted, fontSize: 16)),
      const Text('Find your coffee spot', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
      const SizedBox(height: 16),
      // Shortcut to the comparison tool (built in Assignment 3)
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [kEspresso, kCoffee]),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(children: [
          const Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Side-by-Side Compare',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(height: 4),
              Text('Compare 2-3 cafes by price, Wi-Fi and vibe.', style: TextStyle(color: kLatte)),
            ]),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kCaramel),
            onPressed: () => showMessage(context, 'The comparison tool is part of Assignment 3'),
            child: const Text('Compare'),
          ),
        ]),
      ),
      const SizedBox(height: 18),
      // Quick category chips
      Wrap(spacing: 8, children: [
        for (final c in ['Best for Study', 'Specialty V60', 'Open Late'])
          ChoiceChip(
            label: Text(c),
            selected: _category == c,
            onSelected: (s) => setState(() => _category = s ? c : null),
          ),
      ]),
      const SizedBox(height: 14),
      const Text('Featured local cafes', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      if (_cafes.isEmpty) const Text('No cafes in this category yet.', style: TextStyle(color: kMuted)),
      for (final cafe in _cafes)
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: ListTile(
            contentPadding: const EdgeInsets.all(10),
            leading: PhotoBox(url: cafe.photos.isEmpty ? '' : cafe.photos.first, width: 70, height: 60),
            title: Text(cafe.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text('${cafe.area} · Wi-Fi ${cafe.wifiTier} · BHD ${cafe.avgPrice.toStringAsFixed(3)}'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, '/cafe', arguments: cafe),
          ),
        ),
    ]);
  }
}

class CafeDetailsScreen extends StatelessWidget {
  final Cafe cafe;
  const CafeDetailsScreen({super.key, required this.cafe});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(cafe.name)),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        CafeProfileCard(cafe: cafe),
      ]),
    );
  }
}

/// Cafe branch profile (used by the owner and the customer view).
class CafeProfileCard extends StatelessWidget {
  final Cafe cafe;
  const CafeProfileCard({super.key, required this.cafe});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(
        height: 120,
        child: cafe.photos.isEmpty
            ? const PhotoBox(url: '', width: double.infinity, height: 120)
            : ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: cafe.photos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (_, i) => PhotoBox(url: cafe.photos[i], width: 160, height: 120),
              ),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 6, runSpacing: 6, children: [for (final t in cafe.tags) Chip(label: Text(t))]),
      const SizedBox(height: 8),
      Card(
        child: Column(children: [
          InfoRow(Icons.place, 'Area', cafe.area),
          InfoRow(Icons.event_seat, 'Seating capacity', '${cafe.capacity} seats'),
          InfoRow(Icons.schedule, 'Opening hours',
              '${cafe.opens.format(context)} - ${cafe.closes.format(context)}'),
          InfoRow(Icons.wifi, 'Wi-Fi speed', cafe.wifiTier),
          InfoRow(Icons.power, 'Power outlets', cafe.outlets),
          InfoRow(Icons.payments, 'Average drink price', 'BHD ${cafe.avgPrice.toStringAsFixed(3)}'),
        ]),
      ),
    ]);
  }
}

// =====================================================================
// 3. OWNER DASHBOARD + NAVIGATION
// =====================================================================
class OwnerShell extends StatefulWidget {
  const OwnerShell({super.key});

  @override
  State<OwnerShell> createState() => _OwnerShellState();
}

class _OwnerShellState extends State<OwnerShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final pages = [const OwnerDashboardScreen(), const MyCafeScreen(), const ProfileScreen()];
    return Scaffold(
      body: SafeArea(child: pages[_index]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Dashboard'),
          NavigationDestination(icon: Icon(Icons.storefront), label: 'My Cafe'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    );
  }
}

class OwnerDashboardScreen extends StatelessWidget {
  const OwnerDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AppData.currentUser!;
    final cafe = user.cafe!;
    final status = cafe.profileStatus;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Hello, ${user.name.split(' ').first}', style: const TextStyle(color: kMuted, fontSize: 16)),
      Text(cafe.name, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
      const SizedBox(height: 16),
      const Row(children: [
        SummaryCard(icon: Icons.event_available, value: '6', label: "Today's bookings", color: Colors.blue),
        SizedBox(width: 10),
        SummaryCard(icon: Icons.local_cafe, value: '4', label: 'Active coffee passes', color: kCaramel),
      ]),
      const SizedBox(height: 10),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(children: [
            SizedBox(
              width: 64,
              height: 64,
              child: Stack(alignment: Alignment.center, children: [
                CircularProgressIndicator(value: status, strokeWidth: 7, color: kMint, backgroundColor: kLatte),
                Text('${(status * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.bold)),
              ]),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Branch profile status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(status == 1 ? 'Your profile is complete' : 'Add photos and tags to complete it',
                    style: const TextStyle(color: kMuted)),
              ]),
            ),
          ]),
        ),
      ),
      const SizedBox(height: 10),
      ElevatedButton.icon(
        onPressed: () => Navigator.pushNamed(context, '/edit-cafe'),
        icon: const Icon(Icons.edit),
        label: const Text('Edit branch profile'),
      ),
    ]);
  }
}

class MyCafeScreen extends StatefulWidget {
  const MyCafeScreen({super.key});

  @override
  State<MyCafeScreen> createState() => _MyCafeScreenState();
}

class _MyCafeScreenState extends State<MyCafeScreen> {
  @override
  Widget build(BuildContext context) {
    final cafe = AppData.currentUser!.cafe!;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Row(children: [
        Expanded(child: Text(cafe.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold))),
        FilledButton.icon(
          onPressed: () async {
            await Navigator.pushNamed(context, '/edit-cafe');
            setState(() {}); // refresh after editing
          },
          icon: const Icon(Icons.edit),
          label: const Text('Edit'),
        ),
      ]),
      const SizedBox(height: 14),
      CafeProfileCard(cafe: cafe),
    ]);
  }
}

// =====================================================================
// 2. CAFE BRANCH PROFILE - EDIT
// =====================================================================
class EditCafeScreen extends StatefulWidget {
  const EditCafeScreen({super.key});

  @override
  State<EditCafeScreen> createState() => _EditCafeScreenState();
}

class _EditCafeScreenState extends State<EditCafeScreen> {
  final _formKey = GlobalKey<FormState>();
  final Cafe _cafe = AppData.currentUser!.cafe!;
  late final _name = TextEditingController(text: _cafe.name);
  late final _capacity = TextEditingController(text: '${_cafe.capacity}');
  late final _price = TextEditingController(text: _cafe.avgPrice.toStringAsFixed(3));
  late String _area = _cafe.area;
  late String _wifi = _cafe.wifiTier;
  late String _outlets = _cafe.outlets;
  late TimeOfDay _opens = _cafe.opens;
  late TimeOfDay _closes = _cafe.closes;
  late final List<String> _photos = [..._cafe.photos];
  late final Set<String> _tags = {..._cafe.tags};

  Future<void> _pickTime(bool opening) async {
    final time = await showTimePicker(context: context, initialTime: opening ? _opens : _closes);
    if (time != null) setState(() => opening ? _opens = time : _closes = time);
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    _cafe
      ..name = _name.text.trim()
      ..area = _area
      ..capacity = int.parse(_capacity.text)
      ..avgPrice = double.parse(_price.text)
      ..wifiTier = _wifi
      ..outlets = _outlets
      ..opens = _opens
      ..closes = _closes
      ..photos = _photos
      ..tags = _tags.toList();
    showMessage(context, 'Cafe profile saved', color: kMint);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit cafe branch')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Cafe name', prefixIcon: Icon(Icons.storefront)),
            validator: Validators.required,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _area,
            decoration: const InputDecoration(labelText: 'Neighborhood / area', prefixIcon: Icon(Icons.place)),
            items: Options.areas.map((a) => DropdownMenuItem(value: a, child: Text(a))).toList(),
            onChanged: (v) => setState(() => _area = v!),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: TextFormField(
                controller: _capacity,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Seating capacity'),
                validator: (v) {
                  final n = int.tryParse(v ?? '');
                  return (n == null || n < 1 || n > 500) ? 'Enter 1 - 500' : null;
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextFormField(
                controller: _price,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Avg. drink price (BHD)'),
                validator: (v) {
                  final p = double.tryParse(v ?? '');
                  return (p == null || p <= 0 || p > 20) ? 'Enter 0.1 - 20' : null;
                },
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickTime(true),
                icon: const Icon(Icons.wb_sunny),
                label: Text('Opens ${_opens.format(context)}'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _pickTime(false),
                icon: const Icon(Icons.nightlight),
                label: Text('Closes ${_closes.format(context)}'),
              ),
            ),
          ]),
          const SizedBox(height: 18),
          const Text('Wi-Fi speed tier', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: [for (final w in Options.wifiTiers) ButtonSegment(value: w, label: Text(w))],
            selected: {_wifi},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _wifi = s.first),
          ),
          const SizedBox(height: 16),
          const Text('Power outlets', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SegmentedButton<String>(
            segments: [for (final o in Options.outlets) ButtonSegment(value: o, label: Text(o))],
            selected: {_outlets},
            showSelectedIcon: false,
            onSelectionChanged: (s) => setState(() => _outlets = s.first),
          ),
          const SizedBox(height: 16),
          const Text('Amenities / tags', style: TextStyle(fontWeight: FontWeight.bold)),
          Wrap(spacing: 8, children: [
            for (final t in Options.tags)
              FilterChip(
                label: Text(t),
                selected: _tags.contains(t),
                onSelected: (s) => setState(() => s ? _tags.add(t) : _tags.remove(t)),
              ),
          ]),
          const SizedBox(height: 16),
          const Text('Interior & menu photos', style: TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Wrap(spacing: 10, runSpacing: 10, children: [
            for (var i = 0; i < _photos.length; i++)
              Stack(children: [
                PhotoBox(url: _photos[i]),
                Positioned(
                  right: 2,
                  top: 2,
                  child: GestureDetector(
                    onTap: () => setState(() => _photos.removeAt(i)),
                    child: const CircleAvatar(radius: 12, backgroundColor: Colors.white,
                        child: Icon(Icons.close, size: 16, color: Colors.red)),
                  ),
                ),
              ]),
            GestureDetector(
              onTap: () async {
                final photo = await pickPhoto(context, 'cafe');
                if (photo != null) setState(() => _photos.add(photo));
              },
              child: Container(
                width: 110,
                height: 85,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kCaramel),
                ),
                child: const Icon(Icons.add_a_photo, color: kCoffee),
              ),
            ),
          ]),
          const SizedBox(height: 24),
          ElevatedButton(onPressed: _save, child: const Text('Save cafe profile')),
        ]),
      ),
    );
  }
}

// =====================================================================
// 2. USER PROFILE (both roles) - VIEW + EDIT
// =====================================================================
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final user = AppData.currentUser!;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Center(child: Avatar(user: user, radius: 46)),
      const SizedBox(height: 10),
      Center(child: Text(user.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
      Center(
        child: Chip(
          avatar: Icon(user.isOwner ? Icons.storefront : Icons.explore, size: 18),
          label: Text(user.isOwner ? 'Cafe Owner / Barista' : 'Coffee Explorer'),
        ),
      ),
      Card(
        child: Column(children: [
          InfoRow(Icons.email, 'Email', user.email),
          InfoRow(Icons.phone, 'Phone', user.phone),
          if (!user.isOwner) ...[
            InfoRow(Icons.local_fire_department, 'Preferred roast', user.preferredRoast),
            InfoRow(Icons.coffee_maker, 'Brew style', user.brewStyle),
          ],
        ]),
      ),
      if (!user.isOwner) ...[
        const SizedBox(height: 14),
        const Text('Favorite drinks', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        if (user.favoriteDrinkPhotos.isEmpty)
          const Text('No favorite drink photos yet.', style: TextStyle(color: kMuted)),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final p in user.favoriteDrinkPhotos) PhotoBox(url: p),
        ]),
      ],
      const SizedBox(height: 20),
      ElevatedButton.icon(
        onPressed: () async {
          await Navigator.pushNamed(context, '/edit-profile');
          setState(() {}); // refresh after editing
        },
        icon: const Icon(Icons.edit),
        label: const Text('Edit profile'),
      ),
      const SizedBox(height: 10),
      OutlinedButton.icon(
        onPressed: () {
          AppData.logout();
          Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
        },
        icon: const Icon(Icons.logout, color: Colors.red),
        label: const Text('Sign out', style: TextStyle(color: Colors.red)),
      ),
    ]);
  }
}

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final AppUser _user = AppData.currentUser!;
  late final _name = TextEditingController(text: _user.name);
  late final _phone = TextEditingController(text: _user.phone);
  late String _photo = _user.photoUrl;
  late String _roast = _user.preferredRoast;
  late String _brew = _user.brewStyle;
  late final List<String> _drinks = [..._user.favoriteDrinkPhotos];

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    _user
      ..name = _name.text.trim()
      ..phone = _phone.text.trim()
      ..photoUrl = _photo
      ..preferredRoast = _roast
      ..brewStyle = _brew
      ..favoriteDrinkPhotos = _drinks;
    showMessage(context, 'Profile saved', color: kMint);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Edit profile')),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Center(
            child: GestureDetector(
              onTap: () async {
                final photo = await pickPhoto(context, 'face');
                if (photo != null) setState(() => _photo = photo);
              },
              child: Column(children: [
                CircleAvatar(
                  radius: 46,
                  backgroundColor: kLatte,
                  foregroundImage: _photo.isEmpty ? null : NetworkImage(_photo),
                  child: const Icon(Icons.camera_alt, color: kCoffee),
                ),
                const SizedBox(height: 6),
                const Text('Change profile picture', style: TextStyle(color: kCoffee)),
              ]),
            ),
          ),
          const SizedBox(height: 18),
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person)),
            validator: Validators.name,
          ),
          const SizedBox(height: 12),
          TextFormField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Phone', prefixIcon: Icon(Icons.phone)),
            validator: Validators.phone,
          ),
          if (!_user.isOwner) ...[
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _roast,
              decoration: const InputDecoration(labelText: 'Preferred roast'),
              items: Options.roasts.map((r) => DropdownMenuItem(value: r, child: Text(r))).toList(),
              onChanged: (v) => setState(() => _roast = v!),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: _brew,
              decoration: const InputDecoration(labelText: 'Brew style'),
              items: Options.brewStyles.map((b) => DropdownMenuItem(value: b, child: Text(b))).toList(),
              onChanged: (v) => setState(() => _brew = v!),
            ),
            const SizedBox(height: 16),
            const Text('Favorite drink photos', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (var i = 0; i < _drinks.length; i++)
                GestureDetector(
                  onLongPress: () => setState(() => _drinks.removeAt(i)),
                  child: PhotoBox(url: _drinks[i]),
                ),
              GestureDetector(
                onTap: () async {
                  final photo = await pickPhoto(context, 'drink');
                  if (photo != null) setState(() => _drinks.add(photo));
                },
                child: Container(
                  width: 110,
                  height: 85,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kCaramel),
                  ),
                  child: const Icon(Icons.add_a_photo, color: kCoffee),
                ),
              ),
            ]),
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Long-press a photo to remove it.', style: TextStyle(color: kMuted, fontSize: 12)),
            ),
          ],
          const SizedBox(height: 24),
          ElevatedButton(onPressed: _save, child: const Text('Save profile')),
        ]),
      ),
    );
  }
}
