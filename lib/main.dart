import 'dart:convert';

import 'auth.dart';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const ink = Color(0xFF302A25);
const green = Color(0xFF345440);
const mint = Color(0xFFE6E8DA);
const paper = Color(0xFFF5EFE4);
const muted = Color(0xFF7A7066);
const amber = Color(0xFFC58A45);
const terracotta = Color(0xFFA4563F);
const stone = Color(0xFFD1C1A7);

void main() => runApp(const BambikeApp());

class BambikeApp extends StatefulWidget {
  const BambikeApp({super.key});

  @override
  State<BambikeApp> createState() => _BambikeAppState();
}

class _BambikeAppState extends State<BambikeApp> {
  final auth = LocalAuthService();
  AppUser? user;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    auth.ensureDemoStaffAccount().then((_) => auth.restoreSession()).then((
      value,
    ) {
      if (!mounted) return;
      setState(() {
        user = value;
        loading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Bambike Go · Intramuros',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: paper,
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        primary: green,
        secondary: amber,
        surface: paper,
      ),
      fontFamily: 'serif',
      appBarTheme: const AppBarTheme(
        backgroundColor: paper,
        foregroundColor: ink,
        elevation: 0,
        centerTitle: false,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    home: loading
        ? const Scaffold(body: Center(child: CircularProgressIndicator()))
        : user == null
        ? AuthPage(
            auth: auth,
            onAuthenticated: (value) => setState(() => user = value),
          )
        : AppShell(
            user: user!,
            onSignOut: () async {
              await auth.signOut();
              if (mounted) setState(() => user = null);
            },
          ),
  );
}

enum BikeStatus { available, reserved, rented, service }

class Bike {
  Bike({
    required this.id,
    required this.name,
    required this.type,
    required this.rate,
    this.status = BikeStatus.available,
    this.rider = '',
    this.riderEmail = '',
  });
  final String id;
  String name;
  String type;
  int rate;
  BikeStatus status;
  String rider;
  String riderEmail;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'rate': rate,
    'status': status.name,
    'rider': rider,
    'riderEmail': riderEmail,
  };
  factory Bike.fromJson(Map<String, dynamic> json) => Bike(
    id: json['id'] as String,
    name: json['name'] as String,
    type: json['type'] as String? ?? 'Classic bamboo',
    rate: json['rate'] as int? ?? 250,
    status: BikeStatus.values.firstWhere(
      (s) => s.name == json['status'],
      orElse: () => BikeStatus.available,
    ),
    rider: json['rider'] as String? ?? '',
    riderEmail: json['riderEmail'] as String? ?? '',
  );
}

class ActivityItem {
  ActivityItem(this.text, this.time);
  final String text;
  final DateTime time;
  Map<String, dynamic> toJson() => {
    'text': text,
    'time': time.toIso8601String(),
  };
  factory ActivityItem.fromJson(Map<String, dynamic> json) => ActivityItem(
    json['text'] as String,
    DateTime.parse(json['time'] as String),
  );
}

class BikeStore extends ChangeNotifier {
  static const _bikeKey = 'bambike_bikes_v1';
  static const _activityKey = 'bambike_activity_v1';
  final List<Bike> bikes = [];
  final List<ActivityItem> activity = [];
  bool ready = false;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final savedBikes = prefs.getString(_bikeKey);
    if (savedBikes == null) {
      bikes.addAll([
        Bike(
          id: 'BM-014',
          name: 'Intramuros Classic',
          type: 'Classic bamboo',
          rate: 250,
        ),
        Bike(
          id: 'BM-021',
          name: 'Fort Santiago',
          type: 'Classic bamboo',
          rate: 250,
        ),
        Bike(
          id: 'BM-033',
          name: 'Plaza San Luis',
          type: 'Touring bamboo',
          rate: 300,
          status: BikeStatus.reserved,
          rider: 'Alex',
        ),
        Bike(
          id: 'BM-047',
          name: 'Casa Manila',
          type: 'Classic bamboo',
          rate: 250,
        ),
        Bike(
          id: 'BM-052',
          name: 'Baluarte de San Diego',
          type: 'Touring bamboo',
          rate: 300,
          status: BikeStatus.rented,
          rider: 'Jamie',
        ),
        Bike(
          id: 'BM-060',
          name: 'Puerta Real',
          type: 'Classic bamboo',
          rate: 250,
        ),
      ]);
      await _save();
      activity.insert(
        0,
        ActivityItem('Fleet is ready for today', DateTime.now()),
      );
    } else {
      bikes.addAll(
        (jsonDecode(savedBikes) as List).map(
          (e) => Bike.fromJson(Map<String, dynamic>.from(e as Map)),
        ),
      );
    }
    final savedActivity = prefs.getString(_activityKey);
    if (savedActivity != null) {
      activity
        ..clear()
        ..addAll(
          (jsonDecode(savedActivity) as List).map(
            (e) => ActivityItem.fromJson(Map<String, dynamic>.from(e as Map)),
          ),
        );
    }
    ready = true;
    notifyListeners();
  }

  int get available =>
      bikes.where((b) => b.status == BikeStatus.available).length;
  int get total => bikes.length;

  Future<void> reserve(Bike bike, String name, String email) async {
    bike.status = BikeStatus.reserved;
    bike.rider = name;
    bike.riderEmail = email;
    await _record('${bike.name} reserved by $name');
  }

  Future<void> cancel(Bike bike) async {
    final name = bike.name;
    bike.status = BikeStatus.available;
    bike.rider = '';
    bike.riderEmail = '';
    await _record('Reservation cancelled · $name');
  }

  Future<void> checkout(Bike bike, String name) async {
    bike.status = BikeStatus.rented;
    bike.rider = name;
    await _record('${bike.name} checked out to $name');
  }

  Future<void> returnBike(Bike bike) async {
    final name = bike.name;
    bike.status = BikeStatus.available;
    bike.rider = '';
    bike.riderEmail = '';
    await _record('$name returned to the station');
  }

  Future<void> updateBike(
    Bike bike, {
    required String name,
    required String type,
    required int rate,
  }) async {
    bike.name = name;
    bike.type = type;
    bike.rate = rate;
    await _record('${bike.id} details updated');
  }

  Future<void> addBike(Bike bike) async {
    bikes.insert(0, bike);
    await _record('${bike.name} added to the fleet');
  }

  Future<void> removeBike(Bike bike) async {
    bikes.remove(bike);
    await _record('${bike.name} removed from the fleet');
  }

  Future<void> setService(Bike bike) async {
    bike.status = BikeStatus.service;
    bike.rider = '';
    bike.riderEmail = '';
    await _record('${bike.name} marked for maintenance');
  }

  Future<void> _record(String text) async {
    activity.insert(0, ActivityItem(text, DateTime.now()));
    if (activity.length > 60) activity.removeLast();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _bikeKey,
      jsonEncode(bikes.map((b) => b.toJson()).toList()),
    );
    await prefs.setString(
      _activityKey,
      jsonEncode(activity.map((a) => a.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _bikeKey,
      jsonEncode(bikes.map((b) => b.toJson()).toList()),
    );
  }
}

class AuthPage extends StatefulWidget {
  const AuthPage({
    super.key,
    required this.auth,
    required this.onAuthenticated,
  });
  final LocalAuthService auth;
  final ValueChanged<AppUser> onAuthenticated;

  @override
  State<AuthPage> createState() => _AuthPageState();
}

class _AuthPageState extends State<AuthPage> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();
  AccountRole role = AccountRole.rider;
  bool creating = false;
  bool busy = false;
  String? error;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    setState(() {
      error = null;
      busy = true;
    });
    try {
      if (creating) {
        if (name.text.trim().isEmpty || !email.text.trim().contains('@')) {
          throw const AuthFailure('Enter your name and a valid email address.');
        }
        if (password.text.length < 6) {
          throw const AuthFailure('Use a password with at least 6 characters.');
        }
        if (password.text != confirmPassword.text) {
          throw const AuthFailure('The passwords do not match.');
        }
        final result = await widget.auth.createAccount(
          name: name.text,
          email: email.text,
          password: password.text,
          role: role,
        );
        widget.onAuthenticated(result);
      } else {
        if (!email.text.trim().contains('@') || password.text.isEmpty) {
          throw const AuthFailure('Enter your email and password.');
        }
        final result = await widget.auth.signIn(
          email: email.text,
          password: password.text,
          role: role,
        );
        widget.onAuthenticated(result);
      }
    } on AuthFailure catch (failure) {
      setState(() => error = failure.message);
    } catch (_) {
      setState(() => error = 'Could not save this account. Please try again.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: paper,
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          Expanded(
            flex: 43,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/homepage_photo.jpg',
                  fit: BoxFit.cover,
                ),
                const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x3318100B), Color(0xDD18100B)],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 18, 24, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(
                              color: amber,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.pedal_bike,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'BAMBIKE GO',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              letterSpacing: 2.2,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      Text(
                        creating
                            ? 'Your ride\nstarts here.'
                            : 'Ride the\nwalled city.',
                        style: const TextStyle(
                          fontSize: 39,
                          height: 1.02,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 9),
                      const Text(
                        'Bamboo bikes. Historic streets. Your own pace.',
                        style: TextStyle(
                          color: Color(0xFFF2E9D9),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 57,
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: paper,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 22, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      creating
                          ? 'Create your account'
                          : 'Welcome to Intramuros',
                      style: const TextStyle(
                        fontSize: 24,
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      creating
                          ? 'Choose your account type to get started.'
                          : 'Sign in to check the bikes before you head out.',
                      style: const TextStyle(color: muted, fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    SegmentedButton<AccountRole>(
                      segments: const [
                        ButtonSegment(
                          value: AccountRole.rider,
                          label: Text('Rider'),
                          icon: Icon(Icons.explore_outlined),
                        ),
                        ButtonSegment(
                          value: AccountRole.staff,
                          label: Text('Staff'),
                          icon: Icon(Icons.storefront_outlined),
                        ),
                      ],
                      selected: {role},
                      onSelectionChanged: (value) => setState(() {
                        role = value.first;
                        error = null;
                      }),
                      showSelectedIcon: false,
                    ),
                    if (role == AccountRole.staff && !creating) ...[
                      const SizedBox(height: 9),
                      const Text(
                        'Staff demo: staff@gmail.com  ·  Password: Staff2026',
                        style: TextStyle(color: muted, fontSize: 11),
                      ),
                    ],
                    const SizedBox(height: 13),
                    if (creating) ...[
                      _AuthField(
                        controller: name,
                        label: 'Full name',
                        icon: Icons.person_outline,
                        textCapitalization: TextCapitalization.words,
                      ),
                      const SizedBox(height: 10),
                    ],
                    _AuthField(
                      controller: email,
                      label: 'Email address',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 10),
                    _AuthField(
                      controller: password,
                      label: 'Password',
                      icon: Icons.lock_outline,
                      obscureText: true,
                    ),
                    if (creating) ...[
                      const SizedBox(height: 10),
                      _AuthField(
                        controller: confirmPassword,
                        label: 'Confirm password',
                        icon: Icons.lock_reset_outlined,
                        obscureText: true,
                      ),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        error!,
                        style: const TextStyle(color: terracotta, fontSize: 12),
                      ),
                    ],
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton(
                        onPressed: busy ? null : submit,
                        style: FilledButton.styleFrom(
                          backgroundColor: green,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                        ),
                        child: busy
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(creating ? 'Create account' : 'Sign in'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: TextButton(
                        onPressed: () => setState(() {
                          creating = !creating;
                          error = null;
                        }),
                        child: Text(
                          creating
                              ? 'Already have an account? Sign in'
                              : 'New to Bambike? Create an account',
                          style: const TextStyle(color: terracotta),
                        ),
                      ),
                    ),
                    const Center(
                      child: Text(
                        'Prototype only · don’t reuse a real password',
                        style: TextStyle(color: muted, fontSize: 10),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class _AuthField extends StatelessWidget {
  const _AuthField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.obscureText = false,
    this.textCapitalization = TextCapitalization.none,
  });
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final bool obscureText;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) => TextField(
    controller: controller,
    keyboardType: keyboardType,
    obscureText: obscureText,
    textCapitalization: textCapitalization,
    decoration: InputDecoration(
      labelText: label,
      prefixIcon: Icon(icon, color: muted, size: 19),
      filled: true,
      fillColor: Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      contentPadding: const EdgeInsets.symmetric(vertical: 14),
    ),
  );
}

class AppShell extends StatefulWidget {
  const AppShell({super.key, required this.user, required this.onSignOut});
  final AppUser user;
  final VoidCallback onSignOut;
  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final store = BikeStore();
  int tab = 0;

  @override
  void initState() {
    super.initState();
    store.load();
  }

  @override
  void dispose() {
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) {
      if (!store.ready) {
        return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: green)),
        );
      }
      final pages = [
        if (widget.user.role == AccountRole.staff) ...[
          StaffOverviewPage(
            store: store,
            onOpenFleet: () => setState(() => tab = 1),
          ),
          FleetPage(store: store),
          ActivityPage(store: store),
        ] else ...[
          HomePage(store: store, user: widget.user),
          MyRidesPage(store: store, user: widget.user),
          ExplorePage(),
        ],
      ];
      return Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: green,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.pedal_bike,
                  color: Colors.white,
                  size: 21,
                ),
              ),
              const SizedBox(width: 9),
              const Text(
                'BAMBIKE GO',
                style: TextStyle(
                  fontSize: 13,
                  letterSpacing: 1.8,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: mint,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    widget.user.role == AccountRole.staff ? 'STAFF' : 'RIDER',
                    style: const TextStyle(
                      color: green,
                      fontSize: 9,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              tooltip: 'Sign out',
              onPressed: widget.onSignOut,
              icon: const Icon(Icons.logout, size: 20),
            ),
          ],
        ),
        body: SafeArea(
          child: IndexedStack(index: tab, children: pages),
        ),
        bottomNavigationBar: NavigationBar(
          height: 70,
          backgroundColor: Colors.white,
          indicatorColor: mint,
          selectedIndex: tab,
          onDestinationSelected: (value) => setState(() => tab = value),
          destinations: widget.user.role == AccountRole.staff
              ? const [
                  NavigationDestination(
                    icon: Icon(Icons.dashboard_outlined),
                    selectedIcon: Icon(Icons.dashboard),
                    label: 'Overview',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.pedal_bike_outlined),
                    selectedIcon: Icon(Icons.pedal_bike),
                    label: 'Fleet',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.receipt_long_outlined),
                    selectedIcon: Icon(Icons.receipt_long),
                    label: 'Activity',
                  ),
                ]
              : const [
                  NavigationDestination(
                    icon: Icon(Icons.explore_outlined),
                    selectedIcon: Icon(Icons.explore),
                    label: 'Discover',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.bookmark_border),
                    selectedIcon: Icon(Icons.bookmark),
                    label: 'My rides',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.account_balance_outlined),
                    selectedIcon: Icon(Icons.account_balance),
                    label: 'Explore',
                  ),
                ],
        ),
      );
    },
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.store, required this.user});
  final BikeStore store;
  final AppUser user;
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String query = '';
  String filter = 'All bikes';

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final bikes = store.bikes.where((bike) {
      final matchesFilter =
          filter == 'All bikes' ||
          (filter == 'Available'
              ? bike.status == BikeStatus.available
              : bike.type.toLowerCase().contains('touring'));
      final matchesQuery = '${bike.name} ${bike.id} ${bike.type}'
          .toLowerCase()
          .contains(query.toLowerCase());
      return matchesFilter && matchesQuery;
    }).toList();

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 22),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              ClipRRect(
                borderRadius: BorderRadius.circular(24),
                child: SizedBox(
                  height: 200,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        'assets/images/bambike_station.jpg',
                        fit: BoxFit.cover,
                      ),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [Color(0xDD211912), Color(0x1A211912)],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            const Text(
                              'INTRAMUROS · MANILA',
                              style: TextStyle(
                                color: Color(0xFFF2D9B4),
                                fontSize: 10,
                                letterSpacing: 1.8,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 7),
                            const Text(
                              'Ride the walled city.',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 27,
                                fontWeight: FontWeight.w700,
                                height: 1.05,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Text(
                              '${store.available} bamboo bikes ready for your day',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0E6D5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, color: terracotta, size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Demo availability · local to this device',
                        style: TextStyle(
                          color: muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  Expanded(
                    child: StatPill(
                      icon: Icons.pedal_bike,
                      value: '${store.available}',
                      label: 'Available',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatPill(
                      icon: Icons.bookmark_border,
                      value:
                          '${store.bikes.where((b) => b.status == BikeStatus.reserved).length}',
                      label: 'Reserved',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: StatPill(
                      icon: Icons.directions_bike,
                      value:
                          '${store.bikes.where((b) => b.status == BikeStatus.rented).length}',
                      label: 'On ride',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Choose your ride',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                  ),
                  Text(
                    '${store.total} bikes',
                    style: const TextStyle(color: muted, fontSize: 12),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              TextField(
                onChanged: (value) => setState(() => query = value),
                decoration: InputDecoration(
                  hintText: 'Search by bike or number',
                  prefixIcon: const Icon(Icons.search, color: muted),
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(15),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: ['All bikes', 'Available', 'Touring']
                    .map(
                      (label) => ChoiceChip(
                        label: Text(label),
                        selected: filter == label,
                        onSelected: (_) => setState(() => filter = label),
                        selectedColor: mint,
                        backgroundColor: Colors.white,
                        side: BorderSide.none,
                        labelStyle: TextStyle(
                          color: filter == label ? green : muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
            ]),
          ),
        ),
        if (bikes.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.search_off,
              title: 'No bikes found',
              message: 'Try another search or filter.',
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final bike = bikes[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BikeCard(
                  bike: bike,
                  customer: true,
                  imageAsset: bikePhoto(bike),
                  canCancel:
                      bike.status == BikeStatus.reserved &&
                      bike.riderEmail == widget.user.email,
                  onAction: () => _reserveOrCancel(bike),
                ),
              );
            }, childCount: bikes.length),
          ),
        ),
      ],
    );
  }

  Future<void> _reserveOrCancel(Bike bike) async {
    final store = widget.store;
    if (bike.status == BikeStatus.reserved &&
        bike.riderEmail == widget.user.email) {
      await store.cancel(bike);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Your reservation was cancelled.')),
        );
      }
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reserve this Bambike?'),
        content: Text(
          '${bike.name} will be held under ${widget.user.name}. The sample app saves this on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not now'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reserve bike'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await store.reserve(bike, widget.user.name, widget.user.email);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${bike.name} is reserved for you.')),
      );
    }
  }
}

class MyRidesPage extends StatelessWidget {
  const MyRidesPage({super.key, required this.store, required this.user});
  final BikeStore store;
  final AppUser user;

  @override
  Widget build(BuildContext context) {
    final rides = store.bikes
        .where(
          (bike) =>
              bike.riderEmail == user.email &&
              (bike.status == BikeStatus.reserved ||
                  bike.status == BikeStatus.rented),
        )
        .toList();
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'YOUR RIDES',
                  style: TextStyle(
                    color: terracotta,
                    fontSize: 10,
                    letterSpacing: 1.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Hello, ${user.name.split(' ').first}.',
                  style: const TextStyle(
                    color: ink,
                    fontSize: 25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Your Bambike plans, all in one place.',
                  style: TextStyle(color: muted, fontSize: 13),
                ),
              ],
            ),
          ),
        ),
        if (rides.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.bookmark_border,
              title: 'No rides yet',
              message: 'Reserve a bike from Discover and it will appear here.',
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final bike = rides[index];
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      height: 150,
                      width: double.infinity,
                      child: Image.asset(
                        'assets/images/bambike_detail.jpg',
                        fit: BoxFit.cover,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(15),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  bike.name,
                                  style: const TextStyle(
                                    fontSize: 17,
                                    color: ink,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${bike.id} · ${bike.type}',
                                  style: const TextStyle(
                                    color: muted,
                                    fontSize: 12,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                StatusBadge(status: bike.status),
                              ],
                            ),
                          ),
                          if (bike.status == BikeStatus.reserved)
                            OutlinedButton(
                              onPressed: () async {
                                await store.cancel(bike);
                              },
                              child: const Text('Cancel reservation'),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }, childCount: rides.length),
          ),
        ),
      ],
    );
  }
}

class ExplorePage extends StatelessWidget {
  const ExplorePage({super.key});
  final locations = const [
    _Location(
      'Fort Santiago',
      'Walk the storied citadel and its leafy ramparts.',
      'assets/images/fort_santiago.jpg',
      Icons.account_balance,
    ),
    _Location(
      'Plaza San Luis',
      'Spanish-era houses, shaded lanes, and quiet courtyards.',
      'assets/images/plaza_san_luis.jpg',
      Icons.museum_outlined,
    ),
    _Location(
      'Casa Manila',
      'A glimpse into a grand stone-and-wood home.',
      'assets/images/casa_manila.jpg',
      Icons.house_outlined,
    ),
    _Location(
      'Puerta Real',
      'Green open space alongside the old city walls.',
      'assets/images/puerto_real.jpg',
      Icons.park_outlined,
    ),
  ];

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 15),
        sliver: SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'MAKE A DAY OF IT',
                style: TextStyle(
                  color: terracotta,
                  fontSize: 10,
                  letterSpacing: 1.6,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Explore Intramuros',
                style: TextStyle(
                  color: ink,
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Historic stops worth slowing down for.',
                style: TextStyle(color: muted, fontSize: 13),
              ),
            ],
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 22),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final place = locations[index];
            return Container(
              height: 205,
              margin: const EdgeInsets.only(bottom: 13),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                color: stone,
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.asset(place.image, fit: BoxFit.cover),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0xCC1D1712)],
                      ),
                    ),
                  ),
                  Positioned(
                    left: 16,
                    right: 16,
                    bottom: 16,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                place.name,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                place.description,
                                style: const TextStyle(
                                  color: Color(0xFFF5EFE4),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          place.icon,
                          color: const Color(0xFFF2D9B4),
                          size: 25,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }, childCount: locations.length),
        ),
      ),
    ],
  );
}

class _Location {
  const _Location(this.name, this.description, this.image, this.icon);
  final String name;
  final String description;
  final String image;
  final IconData icon;
}

class StaffOverviewPage extends StatelessWidget {
  const StaffOverviewPage({
    super.key,
    required this.store,
    required this.onOpenFleet,
  });
  final BikeStore store;
  final VoidCallback onOpenFleet;

  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: SizedBox(
                height: 190,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(
                      'assets/images/bambike_station.jpg',
                      fit: BoxFit.cover,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [Color(0xDD211912), Color(0x1A211912)],
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.all(19),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          Text(
                            'STAFF STATION',
                            style: TextStyle(
                              color: Color(0xFFF2D9B4),
                              fontSize: 10,
                              letterSpacing: 1.7,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Good day, team.',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 27,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'A quick view of the bikes on your watch.',
                            style: TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: StatPill(
                    icon: Icons.pedal_bike,
                    value: '${store.available}',
                    label: 'Available',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatPill(
                    icon: Icons.bookmark_border,
                    value:
                        '${store.bikes.where((b) => b.status == BikeStatus.reserved).length}',
                    label: 'Reserved',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: StatPill(
                    icon: Icons.directions_bike,
                    value:
                        '${store.bikes.where((b) => b.status == BikeStatus.rented).length}',
                    label: 'On ride',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Station actions',
              style: TextStyle(
                fontSize: 21,
                color: ink,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Keep every Bambike accounted for.',
              style: TextStyle(color: muted, fontSize: 13),
            ),
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: onOpenFleet,
              icon: const Icon(Icons.inventory_2_outlined),
              label: const Text('Open fleet manager'),
              style: FilledButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sync_problem_outlined, color: terracotta),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      'Local demo mode · this device only',
                      style: const TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Text(
                    '${store.total} bikes',
                    style: const TextStyle(color: muted, fontSize: 11),
                  ),
                ],
              ),
            ),
          ]),
        ),
      ),
    ],
  );
}

class FleetPage extends StatelessWidget {
  const FleetPage({super.key, required this.store});
  final BikeStore store;
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: paper,
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _edit(context),
      backgroundColor: green,
      foregroundColor: Colors.white,
      icon: const Icon(Icons.add),
      label: const Text('Add bike'),
    ),
    body: CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              const Text(
                'STAFF TOOLS',
                style: TextStyle(
                  letterSpacing: 1.6,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: green,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Fleet overview',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(height: 5),
              const Text(
                'Keep every bamboo bike accounted for.',
                style: TextStyle(color: muted),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: green,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.inventory_2_outlined,
                      color: Colors.white,
                      size: 24,
                    ),
                    const SizedBox(width: 13),
                    Expanded(
                      child: Text(
                        '${store.available} available  ·  ${store.total} total bikes',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.check_circle_outline,
                      color: Color(0xFFBDE6C7),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'ALL BIKES',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 1.3,
                  fontWeight: FontWeight.w800,
                  color: muted,
                ),
              ),
              const SizedBox(height: 10),
            ]),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 92),
          sliver: SliverList(
            delegate: SliverChildBuilderDelegate((context, index) {
              final bike = store.bikes[index];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BikeCard(
                  bike: bike,
                  customer: false,
                  imageAsset: bikePhoto(bike),
                  onAction: () => _action(context, bike),
                  onEdit: () => _edit(context, bike),
                  onDelete: () => _delete(context, bike),
                  onService: () => bike.status == BikeStatus.service
                      ? store.returnBike(bike)
                      : store.setService(bike),
                ),
              );
            }, childCount: store.bikes.length),
          ),
        ),
      ],
    ),
  );

  Future<void> _action(BuildContext context, Bike bike) async {
    if (bike.status == BikeStatus.rented ||
        bike.status == BikeStatus.reserved) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(
            bike.status == BikeStatus.rented
                ? 'Record return?'
                : 'Cancel reservation?',
          ),
          content: Text('Update ${bike.id} to available?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Keep as is'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Confirm'),
            ),
          ],
        ),
      );
      if (confirm == true) {
        bike.status == BikeStatus.rented
            ? await store.returnBike(bike)
            : await store.cancel(bike);
      }
    } else if (bike.status == BikeStatus.available) {
      final name = await showDialog<String>(
        context: context,
        builder: (context) => const NameInputDialog(
          title: 'Check out this bike',
          button: 'Confirm checkout',
        ),
      );
      if (name != null && name.trim().isNotEmpty) {
        await store.checkout(bike, name.trim());
      }
    } else {
      await store.returnBike(bike);
    }
  }

  Future<void> _edit(BuildContext context, [Bike? bike]) async {
    final result = await showDialog<Bike>(
      context: context,
      builder: (context) => BikeEditDialog(bike: bike),
    );
    if (result == null) return;
    if (bike == null) {
      await store.addBike(result);
    } else {
      await store.updateBike(
        bike,
        name: result.name,
        type: result.type,
        rate: result.rate,
      );
    }
  }

  Future<void> _delete(BuildContext context, Bike bike) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove bike?'),
        content: Text('Remove ${bike.name} (${bike.id}) from the fleet?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (yes == true) await store.removeBike(bike);
  }
}

class ActivityPage extends StatelessWidget {
  const ActivityPage({super.key, required this.store});
  final BikeStore store;
  @override
  Widget build(BuildContext context) => CustomScrollView(
    slivers: [
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(22, 18, 22, 20),
        sliver: SliverList(
          delegate: SliverChildListDelegate([
            const Text(
              'STATION LOG',
              style: TextStyle(
                letterSpacing: 1.6,
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: green,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Recent activity',
              style: TextStyle(
                fontSize: 27,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Reservations, checkouts and returns.',
              style: TextStyle(color: muted),
            ),
            const SizedBox(height: 18),
          ]),
        ),
      ),
      if (store.activity.isEmpty)
        const SliverToBoxAdapter(
          child: EmptyState(
            icon: Icons.receipt_long,
            title: 'No activity yet',
            message: 'Bike activity will show up here.',
          ),
        ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 20),
        sliver: SliverList(
          delegate: SliverChildBuilderDelegate((context, i) {
            final item = store.activity[i];
            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(17),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: mint,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(_icon(item.text), color: green, size: 19),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.text,
                          style: const TextStyle(
                            color: ink,
                            fontWeight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _time(item.time),
                          style: const TextStyle(color: muted, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }, childCount: store.activity.length),
        ),
      ),
    ],
  );
}

class BikeCard extends StatelessWidget {
  const BikeCard({
    super.key,
    required this.bike,
    required this.customer,
    required this.onAction,
    this.imageAsset = 'assets/images/bambike_detail.jpg',
    this.canCancel = false,
    this.onEdit,
    this.onDelete,
    this.onService,
  });
  final Bike bike;
  final bool customer;
  final VoidCallback onAction;
  final String imageAsset;
  final bool canCancel;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onService;
  @override
  Widget build(BuildContext context) {
    final available = bike.status == BikeStatus.available;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Image.asset(
              imageAsset,
              width: 58,
              height: 58,
              fit: BoxFit.cover,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  bike.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ink,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${bike.id}  ·  ${bike.type}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: muted, fontSize: 11),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    StatusBadge(status: bike.status),
                    if (bike.rider.isNotEmpty) ...[
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          bike.rider,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, color: muted),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 7),
          if (customer)
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₱${bike.rate}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: ink,
                    fontSize: 13,
                  ),
                ),
                const Text(
                  '/hour',
                  style: TextStyle(color: muted, fontSize: 10),
                ),
                const SizedBox(height: 5),
                SizedBox(
                  height: 30,
                  child: FilledButton(
                    onPressed: available || canCancel ? onAction : null,
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      textStyle: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    child: Text(
                      canCancel
                          ? 'Cancel'
                          : available
                          ? 'Reserve'
                          : 'Taken',
                    ),
                  ),
                ),
              ],
            ),
          if (!customer)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') {
                  onEdit?.call();
                } else if (v == 'delete') {
                  onDelete?.call();
                } else if (v == 'service') {
                  onService?.call();
                } else {
                  onAction();
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'action',
                  child: Text(
                    bike.status == BikeStatus.rented
                        ? 'Record return'
                        : bike.status == BikeStatus.reserved
                        ? 'Clear reservation'
                        : bike.status == BikeStatus.service
                        ? 'Mark available'
                        : 'Check out',
                  ),
                ),
                if (bike.status == BikeStatus.available ||
                    bike.status == BikeStatus.service)
                  PopupMenuItem(
                    value: 'service',
                    child: Text(
                      bike.status == BikeStatus.service
                          ? 'Remove from maintenance'
                          : 'Mark for maintenance',
                    ),
                  ),
                const PopupMenuItem(value: 'edit', child: Text('Edit details')),
                const PopupMenuItem(
                  value: 'delete',
                  child: Text('Remove bike'),
                ),
              ],
              child: const Icon(Icons.more_vert, color: muted),
            ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.status});
  final BikeStatus status;
  @override
  Widget build(BuildContext context) {
    final (label, color, bg) = switch (status) {
      BikeStatus.available => ('AVAILABLE', green, mint),
      BikeStatus.reserved => (
        'RESERVED',
        const Color(0xFF9A6416),
        const Color(0xFFFFF0D6),
      ),
      BikeStatus.rented => (
        'ON RIDE',
        const Color(0xFF45628F),
        const Color(0xFFEAF0FB),
      ),
      BikeStatus.service => (
        'SERVICE',
        const Color(0xFF9F4D3C),
        const Color(0xFFFBEAE5),
      ),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 8,
          letterSpacing: .4,
          color: color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class StatPill extends StatelessWidget {
  const StatPill({
    super.key,
    required this.icon,
    required this.value,
    required this.label,
  });
  final IconData icon;
  final String value;
  final String label;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Row(
      children: [
        Icon(icon, size: 15, color: green),
        const SizedBox(width: 6),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                color: ink,
                fontSize: 14,
              ),
            ),
            Text(label, style: const TextStyle(color: muted, fontSize: 9)),
          ],
        ),
      ],
    ),
  );
}

class NameInputDialog extends StatefulWidget {
  const NameInputDialog({super.key, required this.title, required this.button});
  final String title;
  final String button;
  @override
  State<NameInputDialog> createState() => _NameInputDialogState();
}

class _NameInputDialogState extends State<NameInputDialog> {
  final controller = TextEditingController();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.title),
    content: TextField(
      controller: controller,
      autofocus: true,
      onChanged: (_) => setState(() {}),
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(
        labelText: 'Rider name',
        hintText: 'e.g. Alex Santos',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: controller.text.trim().isEmpty
            ? null
            : () => Navigator.pop(context, controller.text.trim()),
        child: Text(widget.button),
      ),
    ],
  );
}

class BikeEditDialog extends StatefulWidget {
  const BikeEditDialog({super.key, this.bike});
  final Bike? bike;
  @override
  State<BikeEditDialog> createState() => _BikeEditDialogState();
}

class _BikeEditDialogState extends State<BikeEditDialog> {
  late final name = TextEditingController(text: widget.bike?.name ?? '');
  late final type = TextEditingController(
    text: widget.bike?.type ?? 'Classic bamboo',
  );
  late final rate = TextEditingController(text: '${widget.bike?.rate ?? 250}');
  @override
  void dispose() {
    name.dispose();
    type.dispose();
    rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.bike == null ? 'Add a bike' : 'Edit bike'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Bike name'),
          ),
          TextField(
            controller: type,
            decoration: const InputDecoration(labelText: 'Bike type'),
          ),
          TextField(
            controller: rate,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Hourly rate (₱)'),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          final n = name.text.trim();
          final r = int.tryParse(rate.text.trim());
          if (n.isEmpty || r == null || r < 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  'Enter a bike name and a valid nonnegative rate.',
                ),
              ),
            );
            return;
          }
          final bike =
              widget.bike ??
              Bike(
                id: 'BM-${DateTime.now().millisecondsSinceEpoch % 900 + 100}',
                name: n,
                type: type.text.trim().isEmpty
                    ? 'Classic bamboo'
                    : type.text.trim(),
                rate: r,
              );
          bike.name = n;
          bike.type = type.text.trim().isEmpty
              ? 'Classic bamboo'
              : type.text.trim();
          bike.rate = r;
          Navigator.pop(context, bike);
        },
        child: Text(widget.bike == null ? 'Add bike' : 'Save changes'),
      ),
    ],
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });
  final IconData icon;
  final String title;
  final String message;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 35, horizontal: 20),
    child: Column(
      children: [
        Icon(icon, size: 36, color: muted),
        const SizedBox(height: 10),
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w800, color: ink),
        ),
        const SizedBox(height: 4),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: muted),
        ),
      ],
    ),
  );
}

String bikePhoto(Bike bike) {
  return switch (bike.name.toLowerCase()) {
    'fort santiago' => 'assets/images/fort_santiago.jpg',
    'plaza san luis' => 'assets/images/plaza_san_luis.jpg',
    'casa manila' => 'assets/images/casa_manila.jpg',
    'puerta real' => 'assets/images/puerto_real.jpg',
    'baluarte de san diego' => 'assets/images/fort_santiago_gate.jpg',
    _ => 'assets/images/bambike_detail.jpg',
  };
}

IconData _icon(String text) => text.contains('return')
    ? Icons.assignment_return_outlined
    : text.contains('reserved')
    ? Icons.bookmark_added_outlined
    : text.contains('added')
    ? Icons.add_circle_outline
    : text.contains('removed')
    ? Icons.delete_outline
    : Icons.pedal_bike;
String _time(DateTime time) {
  final d = DateTime.now().difference(time);
  if (d.inMinutes < 1) return 'Just now';
  if (d.inHours < 1) return '${d.inMinutes} min ago';
  if (d.inDays < 1) return '${d.inHours} hr ago';
  return '${time.month}/${time.day}/${time.year}';
}
