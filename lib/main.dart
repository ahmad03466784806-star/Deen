import 'dart:async';
import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:cryptography/cryptography.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:flutter/services.dart';
import 'quran_audio_handler.dart';
import 'pdf_preview_page.dart';
import 'package:cross_file/cross_file.dart';
import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:true_compass/true_compass.dart';
import 'personal_file_storage.dart';
import 'prayer_times_service.dart';
import 'prayer_alarm_service.dart';
import 'home_clock_card.dart';
import 'personal_alarms_page.dart';
import 'personal_alarm_service.dart';
import 'app_navigation.dart';
import 'kalimaat_page.dart';
import 'quran_page.dart';
import 'prayer_times_page.dart';
import 'islamic_calendar_page.dart';
import 'janaza_page.dart';
import 'duas_page.dart';
import 'deen_khazana_page.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Show a Flutter-owned startup screen immediately. Firebase or media
  // initialization failures must never leave users on the native splash.
  runApp(const DeenBootstrap());
}

class DeenBootstrap extends StatefulWidget {
  const DeenBootstrap({super.key});

  @override
  State<DeenBootstrap> createState() => _DeenBootstrapState();
}

class _DeenBootstrapState extends State<DeenBootstrap> {
  bool _ready = false;
  bool _starting = false;
  bool _firebaseReady = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    if (_starting) return;
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      final Future<FirebaseApp> firebaseInit = Firebase.apps.isEmpty
          ? Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform)
          : Future<FirebaseApp>.value(Firebase.app());
      unawaited(firebaseInit.then<void>((_) {
        if (mounted) setState(() => _firebaseReady = true);
      }).catchError((Object error, StackTrace stack) {
        debugPrint('DEEN Firebase unavailable; continuing offline: $error');
        debugPrintStack(stackTrace: stack);
      }));
      try {
        await firebaseInit.timeout(const Duration(seconds: 3));
        _firebaseReady = true;
      } on TimeoutException {
        debugPrint('DEEN Firebase timed out; opening offline mode.');
      }
    } catch (error, stack) {
      debugPrint('DEEN Firebase unavailable; opening offline mode: $error');
      debugPrintStack(stackTrace: stack);
    }
    if (!mounted) return;
    setState(() { _ready = true; _starting = false; });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(initializeQuranAudio().catchError((Object error, StackTrace stack) {
        debugPrint('DEEN Quran audio initialization failed: $error');
        debugPrintStack(stackTrace: stack);
      }));
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_ready) return DeenApp(firebaseReady: _firebaseReady);
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(),
      home: Scaffold(
        backgroundColor: const Color(0xFF062F2D),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.mosque_outlined, color: Color(0xFFD9B66F), size: 64),
                  const SizedBox(height: 16),
                  const Text('DEEN', style: TextStyle(
                    color: Color(0xFFD9B66F), fontSize: 28,
                    fontWeight: FontWeight.bold, letterSpacing: 3,
                  )),
                  const SizedBox(height: 18),
                  const CircularProgressIndicator(color: Color(0xFFD9B66F)),
                  const SizedBox(height: 12),
                  const Text('Starting DEEN…', style: TextStyle(color: Colors.white70)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const Color deep = Color(0xFF062F2D);
const Color deep2 = Color(0xFF0A403B);
const Color emerald = Color(0xFF146B5D);
const Color gold = Color(0xFFD9B66F);
const Color cream = Color(0xFFF4F0E6);

class DeenApp extends StatelessWidget {
  final Widget? home;
  final bool firebaseReady;
  const DeenApp({super.key, this.home, this.firebaseReady = true});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'DEEN',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: deep,
        colorScheme: ColorScheme.fromSeed(seedColor: emerald, brightness: Brightness.dark,
          primary: gold, secondary: emerald, surface: deep2),
        fontFamily: 'Roboto',
        appBarTheme: const AppBarTheme(backgroundColor: deep, foregroundColor: cream, elevation: 0),
        inputDecorationTheme: InputDecorationTheme(
          filled: true, fillColor: Colors.white.withOpacity(.06),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          hintStyle: TextStyle(color: cream.withOpacity(.5)),
        ),
      ),
      home: home ?? MainShell(firebaseReady: firebaseReady),
    );
  }
}

class DeenAuthGate extends StatelessWidget {
  const DeenAuthGate({super.key});

  Future<void> _ensureProfile(User user) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final snapshot = await ref.get();
    if (!snapshot.exists) {
      final name = (user.displayName ?? '').trim();
      await ref.set({
        'displayName': name.isEmpty ? (user.email?.split('@').first ?? 'DEEN Member') : name,
        'photoUrl': user.photoURL,
        'bio': '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: deep,
            body: Center(child: CircularProgressIndicator(color: gold)),
          );
        }
        final user = snapshot.data;
        if (user == null) return const DeenSignInPage();
        return FutureBuilder<void>(
          future: _ensureProfile(user),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.hasError) {
              return Scaffold(
                backgroundColor: deep,
                body: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Could not load your DEEN profile. Check your internet connection and try again.\n${profileSnapshot.error}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: cream),
                    ),
                  ),
                ),
              );
            }
            if (profileSnapshot.connectionState != ConnectionState.done) {
              return const Scaffold(
                backgroundColor: deep,
                body: Center(child: CircularProgressIndicator(color: gold)),
              );
            }
            return const MainShell();
          },
        );
      },
    );
  }
}

class DeenSignInPage extends StatefulWidget {
  const DeenSignInPage({super.key});
  @override
  State<DeenSignInPage> createState() => _DeenSignInPageState();
}

class _DeenSignInPageState extends State<DeenSignInPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _register = false;
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _email.text.trim();
    final password = _password.text;
    if (email.isEmpty || !email.contains('@') || password.length < 6) {
      setState(() => _error = 'Enter a valid email and password (at least 6 characters).');
      return;
    }
    if (_register && _name.text.trim().length < 2) {
      setState(() => _error = 'Please enter your name (at least 2 characters).');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      final auth = FirebaseAuth.instance;
      UserCredential credential;
      if (_register) {
        credential = await auth.createUserWithEmailAndPassword(email: email, password: password);
        await credential.user!.updateDisplayName(_name.text.trim());
        await FirebaseFirestore.instance.collection('users').doc(credential.user!.uid).set({
          'displayName': _name.text.trim(),
          'photoUrl': null,
          'bio': '',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      } else {
        credential = await auth.signInWithEmailAndPassword(email: email, password: password);
      }
      if (mounted) Navigator.of(context).maybePop();
    } on FirebaseAuthException catch (e) {
      setState(() => _error = switch (e.code) {
        'email-already-in-use' => 'This email is already registered. Please sign in.',
        'invalid-email' => 'Email address is not valid.',
        'weak-password' => 'Choose a stronger password.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'Email or password is incorrect.',
        'network-request-failed' => 'Network error. Check your internet connection.',
        _ => e.message ?? 'Sign-in failed. Please try again.',
      });
    } catch (e) {
      setState(() => _error = 'Could not create your profile. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _googleSignIn() async {
    setState(() { _busy = true; _error = null; });
    try {
      final provider = GoogleAuthProvider()
        ..addScope('email')
        ..setCustomParameters({'prompt': 'select_account'});
      if (kIsWeb) {
        await FirebaseAuth.instance.signInWithPopup(provider);
      } else {
        await FirebaseAuth.instance.signInWithProvider(provider);
      }
      if (mounted) Navigator.of(context).maybePop();
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? 'Google sign-in failed. Please try email sign-in.');
    } catch (e) {
      setState(() => _error = 'Google sign-in is unavailable on this device. Try email sign-in.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DeenBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: DeenCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Icon(Icons.mosque_outlined, color: gold, size: 54),
                    const SizedBox(height: 10),
                    const Text('DEEN', textAlign: TextAlign.center,
                      style: TextStyle(color: gold, fontSize: 27, fontWeight: FontWeight.w900, letterSpacing: 3)),
                    const SizedBox(height: 4),
                    Text(_register ? 'Create your account' : 'Welcome back',
                      textAlign: TextAlign.center, style: const TextStyle(color: cream, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 22),
                    if (_register) ...[
                      TextField(controller: _name, textCapitalization: TextCapitalization.words,
                        decoration: const InputDecoration(labelText: 'Full name', prefixIcon: Icon(Icons.person_outline))),
                      const SizedBox(height: 12),
                    ],
                    TextField(controller: _email, keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined))),
                    const SizedBox(height: 12),
                    TextField(controller: _password, obscureText: _obscure,
                      autofillHints: _register ? const [AutofillHints.newPassword] : const [AutofillHints.password],
                      decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(onPressed: () => setState(() => _obscure = !_obscure),
                          icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off))),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(_error!, style: const TextStyle(color: Colors.redAccent)),
                    ],
                    const SizedBox(height: 18),
                    FilledButton(
                      onPressed: _busy ? null : _submit,
                      style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: deep, padding: const EdgeInsets.symmetric(vertical: 14)),
                      child: _busy ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_register ? 'Create account' : 'Sign in'),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: _busy ? null : _googleSignIn,
                      icon: const Icon(Icons.account_circle_outlined),
                      label: const Text('Continue with Google'),
                    ),
                    TextButton(
                      onPressed: _busy ? null : () => setState(() { _register = !_register; _error = null; }),
                      child: Text(_register ? 'Already have an account? Sign in' : 'New to DEEN? Create account'),
                    ),
                    const SizedBox(height: 4),
                    const Text('Your account lets you share posts and interact with the DEEN community.',
                      textAlign: TextAlign.center, style: TextStyle(color: Colors.white60, fontSize: 11)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class MainShell extends StatefulWidget {
  final bool initializeServices;
  final bool firebaseReady;
  const MainShell({super.key, this.initializeServices = true, this.firebaseReady = true});
  @override
  State<MainShell> createState() => _MainShellState();
}
class _MainShellState extends State<MainShell> {
  @override
  void initState() {
    super.initState();
    if (widget.initializeServices) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _preparePrayerNotifications();
      });
    }
  }

  Future<void> _preparePrayerNotifications() async {
    try {
      // Notification and location services are optional startup tasks. Their
      // failure must not interrupt the main app experience.
      await PersonalAlarmService.instance.initialize();
      final prayerService = PrayerTimesService.instance;
      final alarmService = PrayerAlarmService.instance;
      await prayerService.initialize();
      await alarmService.initialize();
      final enabled = await alarmService.enabledPrayers();
      if (enabled.isNotEmpty && prayerService.timings != null) {
        await alarmService.scheduleEnabledPrayers(
          todayTimings: prayerService.timings!,
        );
      }
    } catch (error, stack) {
      debugPrint('DEEN alarm setup failed: $error');
      debugPrintStack(stackTrace: stack);
    }
  }

  int index = 0;

  // Keep widget tests isolated from Firebase and device plugins. The real
  // pages are used unchanged in the running application.
  List<Widget> get pages => widget.initializeServices
      ? [
          const HomePage(),
          const FilesPage(),
          CommunityPage(firebaseReady: widget.firebaseReady),
          const MorePage(),
        ]
      : [
          const _NavigationTestPage(title: 'Home'),
          const FilesPage(initializeStorage: false),
          const _NavigationTestPage(title: 'Community'),
          const _NavigationTestPage(title: 'More'),
        ];
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(child: IndexedStack(index: index, children: pages)),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF041F20),
        indicatorColor: gold.withOpacity(.18),
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() => index = v),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.folder_outlined), selectedIcon: Icon(Icons.folder), label: 'Files'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Community'),
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.grid_view), label: 'More'),
        ],
      ),
    );
  }
}

class _NavigationTestPage extends StatelessWidget {
  final String title;
  const _NavigationTestPage({required this.title});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: Text(title)),
      );
}

class DeenBackground extends StatelessWidget {
  final Widget child;
  const DeenBackground({super.key, required this.child});
  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [deep2, deep, Color(0xFF031E20)]),
    ),
    child: Stack(children: [
      Positioned(top: -65, right: -55, child: Icon(Icons.auto_awesome, size: 230, color: gold.withOpacity(.035))),
      Positioned(bottom: 90, left: -80, child: Icon(Icons.mosque_outlined, size: 220, color: gold.withOpacity(.035))),
      child,
    ]),
  );
}

class PageHeader extends StatelessWidget {
  final String title, subtitle;
  final Widget? trailing;
  const PageHeader(this.title, {super.key, this.subtitle = 'Your Islamic Digital World', this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w800, color: cream)),
        const SizedBox(height: 3), Text(subtitle, style: TextStyle(color: cream.withOpacity(.62), fontSize: 12)),
      ])),
      if (trailing != null) trailing!,
    ]),
  );
}

class DeenCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final bool transparent;
  const DeenCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.transparent = false});
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: transparent ? Colors.transparent : Colors.white.withOpacity(.065),
      borderRadius: BorderRadius.circular(22),
      border: Border.all(color: gold.withOpacity(transparent ? .28 : .18)),
      boxShadow: transparent
          ? const []
          : [BoxShadow(color: Colors.black.withOpacity(.12), blurRadius: 16, offset: const Offset(0, 7))],
    ),
    child: Material(color: Colors.transparent, child: InkWell(
      borderRadius: BorderRadius.circular(22), onTap: onTap,
      child: Padding(padding: padding, child: child),
    )),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => DeenBackground(
    child: CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 12),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Row(
                children: [
                  Container(
                    width: 46, height: 46,
                    decoration: BoxDecoration(
                      color: gold.withOpacity(.14),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: gold.withOpacity(.35)),
                    ),
                    child: const Icon(Icons.mosque_outlined, color: gold, size: 27),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('DEEN', style: TextStyle(color: gold, fontSize: 12, letterSpacing: 2.4, fontWeight: FontWeight.w800)),
                      SizedBox(height: 2),
                      Text('بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ', textDirection: TextDirection.rtl, style: TextStyle(color: cream, fontSize: 19, fontWeight: FontWeight.w700)),
                    ],
                  )),
                  IconButton(
                    tooltip: 'Notifications',
                    onPressed: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => const PrayerTimesPage(),
                    )),
                    icon: const Icon(Icons.notifications_none_rounded, color: cream),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFF176B5B), Color(0xFF083A36), Color(0xFF062B2B)],
                  ),
                  border: Border.all(color: gold.withOpacity(.38)),
                ),
                child: const Text(
                  'صَلَّى ٱللَّٰهُ عَلَيْهِ وَسَلَّمَ',
                  textDirection: TextDirection.rtl,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: gold, fontSize: 17, height: 1.45),
                ),
              ),
              const SizedBox(height: 9),
              const HomeClockCard(),
              const SizedBox(height: 5),
              const HomeTasbihWidget(),
              const SizedBox(height: 5),
              Row(children: [
                const Expanded(child: SectionTitle('Prayer times')),
                TextButton.icon(
                  onPressed: () => Navigator.push(context, MaterialPageRoute(
                    builder: (_) => const PrayerTimesPage(),
                  )),
                  icon: const Icon(Icons.tune, size: 18, color: gold),
                  label: const Text('Setup', style: TextStyle(color: gold, fontSize: 14)),
                ),
              ]),
              AnimatedBuilder(
                animation: PrayerTimesService.instance,
                builder: (context, _) {
                  final prayerService = PrayerTimesService.instance;
                  final times = prayerService.timings;
                  return DeenCard(
                    transparent: true,
                    padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
                    child: Column(children: [
                      PrayerRow('Fajr', times?['Fajr']?.toString() ?? '—:—', Icons.nights_stay_outlined),
                      const Divider(color: Colors.white12, height: 1),
                      PrayerRow('Dhuhr', times?['Dhuhr']?.toString() ?? '—:—', Icons.wb_sunny_outlined),
                      const Divider(color: Colors.white12, height: 1),
                      PrayerRow('Asr', times?['Asr']?.toString() ?? '—:—', Icons.sunny),
                      const Divider(color: Colors.white12, height: 1),
                      PrayerRow('Maghrib', times?['Maghrib']?.toString() ?? '—:—', Icons.wb_twilight),
                      const Divider(color: Colors.white12, height: 1),
                      PrayerRow('Isha', times?['Isha']?.toString() ?? '—:—', Icons.dark_mode_outlined),
                      const SizedBox(height: 8),
                      if (prayerService.loading)
                        const LinearProgressIndicator(minHeight: 2, color: gold, backgroundColor: Colors.white12),
                      if (prayerService.errorMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 7),
                          child: Text(prayerService.errorMessage!, style: TextStyle(color: cream.withOpacity(.65), fontSize: 11)),
                        )
                      else
                        Text(
                          prayerService.timings == null
                              ? 'Allow location access or open Setup to enter your city.'
                              : '${prayerService.locationLabel} • Hanafi Asr setting',
                          style: TextStyle(color: cream.withOpacity(.58), fontSize: 11, height: 1.4),
                        ),
                    ]),
                  );
                },
              ),
              const SizedBox(height: 5),
              const SectionTitle('Worship & learning'),
              LayoutBuilder(builder: (context, constraints) {
                final columns = constraints.maxWidth >= 900 ? 4 : (constraints.maxWidth >= 330 ? 3 : 2);
                final items = <_HomeAction>[
                  _HomeAction('Quran', Icons.menu_book_rounded, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QuranPage()))),
                  _HomeAction('Bukhari Shareef & Sahih Muslim', Icons.auto_stories_rounded, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DeenKhazanaPage()))),
                  _HomeAction('6 Kalimas + Ayatul Kursi + Darood', Icons.auto_stories_rounded, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const KalimaatPage()))),
                  _HomeAction('Duas', Icons.volunteer_activism_outlined, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DuasPage()))),
                  _HomeAction('Janaza', Icons.mosque_outlined, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const JanazaPage()))),
                  _HomeAction('Qibla', Icons.explore_outlined, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const QiblaPage()))),
                  _HomeAction('Zakat', Icons.account_balance_wallet_outlined, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ZakatPage()))),
                  _HomeAction('Calendar', Icons.calendar_month_outlined, () => Navigator.push(context, MaterialPageRoute(builder: (_) => const IslamicCalendarPage()))),
                ];
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns, crossAxisSpacing: 7, mainAxisSpacing: 7,
                    mainAxisExtent: 104,
                  ),
                  itemBuilder: (context, index) => _HomeActionTile(action: items[index]),
                );
              }),
              const SizedBox(height: 20),
              DeenCard(
                transparent: true,
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const JanazaPage())),
                child: Row(children: [
                  const Icon(Icons.menu_book_outlined, color: gold, size: 30),
                  const SizedBox(width: 13),
                  const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Learn step by step', style: TextStyle(color: cream, fontWeight: FontWeight.bold, fontSize: 15)),
                    SizedBox(height: 4),
                    Text('Janaza guide and essential duas', style: TextStyle(color: cream, fontSize: 12)),
                  ])),
                  const Icon(Icons.arrow_forward_ios_rounded, color: gold, size: 16),
                ]),
              ),
            ]),
          ),
        ),
      ],
    ),
  );
}

class HomeTasbihWidget extends StatefulWidget {
  const HomeTasbihWidget({super.key});
  @override
  State<HomeTasbihWidget> createState() => _HomeTasbihWidgetState();
}

class _HomeTasbihWidgetState extends State<HomeTasbihWidget> {
  int count = 0;
  int target = 33;
  int dailyCount = 0;
  String zikr = 'SubhanAllah';
  bool ready = false;

  String get todayKey {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final savedDate = prefs.getString('tasbih_daily_date') ?? todayKey;
    setState(() {
      count = prefs.getInt('tasbih_count') ?? 0;
      target = prefs.getInt('tasbih_target') ?? 33;
      dailyCount = savedDate == todayKey ? (prefs.getInt('tasbih_daily_count') ?? 0) : 0;
      zikr = prefs.getString('tasbih_zikr') ?? 'SubhanAllah';
      ready = true;
    });
  }

  Future<void> _tap() async {
    setState(() { count++; dailyCount++; });
    HapticFeedback.selectionClick();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbih_count', count);
    await prefs.setInt('tasbih_daily_count', dailyCount);
    await prefs.setString('tasbih_daily_date', todayKey);
    if (count == target && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Alhamdulillah! $target zikr complete.')),
      );
    }
  }

  Future<void> _reset() async {
    setState(() => count = 0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbih_count', 0);
  }

  @override
  Widget build(BuildContext context) => DeenCard(
    transparent: true,
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.touch_app_rounded, color: gold, size: 22),
          const SizedBox(width: 7),
          const Text('Digital Tasbih', style: TextStyle(color: cream, fontSize: 14, fontWeight: FontWeight.bold)),
          const SizedBox(width: 8),
          Text(ready ? '$count / $target' : '—',
            style: const TextStyle(color: gold, fontSize: 17, fontWeight: FontWeight.bold)),
          IconButton(
            tooltip: 'Reset count',
            visualDensity: VisualDensity.compact,
            onPressed: ready ? _reset : null,
            icon: const Icon(Icons.refresh, color: cream, size: 19),
          ),
        ]),
        Text(ready ? '$zikr  •  Today: $dailyCount' : 'Loading…',
          maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(color: cream.withOpacity(.7), fontSize: 11)),
        const SizedBox(height: 8),
        SizedBox(
          width: 54, height: 54,
          child: FilledButton(
            onPressed: ready ? _tap : null,
            style: FilledButton.styleFrom(
              backgroundColor: emerald, foregroundColor: gold,
              padding: EdgeInsets.zero, shape: const CircleBorder(),
              side: const BorderSide(color: gold, width: 1.7),
            ),
            child: const Icon(Icons.add, size: 30),
          ),
        ),
      ],
    ),
  );
}

class _HomeAction {
  final String title;
  final IconData icon;
  final VoidCallback onTap;
  const _HomeAction(this.title, this.icon, this.onTap);
}

class _HomeActionTile extends StatelessWidget {
  final _HomeAction action;
  const _HomeActionTile({required this.action});
  @override
  Widget build(BuildContext context) => DeenCard(
    transparent: true,
    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
    onTap: action.onTap,
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(action.icon, color: gold, size: 27),
      const SizedBox(height: 5),
      Text(action.title, textAlign: TextAlign.center,
        maxLines: 2, overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: cream, fontSize: 11, fontWeight: FontWeight.w700)),
    ]),
  );
}

class PrayerRow extends StatelessWidget {
  final String name, time; final IconData icon;
  const PrayerRow(this.name, this.time, this.icon, {super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(children: [
    Icon(icon, color: gold, size: 20), const SizedBox(width: 12),
    Expanded(child: Text(name, style: const TextStyle(color: cream, fontWeight: FontWeight.w600))),
    Text(time, style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
  ]));
}
class SectionTitle extends StatelessWidget {
  final String title; const SectionTitle(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Padding(padding: const EdgeInsets.fromLTRB(8, 7, 8, 4),
    child: Text(title, style: const TextStyle(color: gold, fontSize: 17, fontWeight: FontWeight.bold)));
}
class QuickTile extends StatelessWidget {
  final String title; final IconData icon; final VoidCallback onTap;
  const QuickTile(this.title, this.icon, this.onTap, {super.key});
  @override
  Widget build(BuildContext context) => SizedBox(width: 104, height: 92, child: DeenCard(
    padding: const EdgeInsets.all(10), onTap: onTap,
    child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: gold, size: 27), const SizedBox(height: 8),
      Text(title, style: const TextStyle(color: cream, fontSize: 14, fontWeight: FontWeight.w700)),
    ]),
  ));
}

class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});
  @override
  State<TasbihPage> createState() => _TasbihPageState();
}
class _TasbihPageState extends State<TasbihPage> {
  int count = 0;
  int target = 33;
  int completedRounds = 0;
  int dailyCount = 0;
  String dailyDate = '';
  String zikr = 'SubhanAllah';
  bool _ready = false;

  String get _todayKey {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  void initState() {
    super.initState();
    _loadProgress();
  }

  Future<void> _loadProgress() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      count = prefs.getInt('tasbih_count') ?? 0;
      target = prefs.getInt('tasbih_target') ?? 33;
      completedRounds = prefs.getInt('tasbih_completed_rounds') ?? 0;
      dailyDate = prefs.getString('tasbih_daily_date') ?? _todayKey;
      dailyCount = dailyDate == _todayKey
          ? (prefs.getInt('tasbih_daily_count') ?? 0)
          : 0;
      dailyDate = _todayKey;
      zikr = prefs.getString('tasbih_zikr') ?? 'SubhanAllah';
      _ready = true;
    });
  }

  Future<void> _saveProgress() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('tasbih_count', count);
    await prefs.setInt('tasbih_target', target);
    await prefs.setInt('tasbih_completed_rounds', completedRounds);
    await prefs.setInt('tasbih_daily_count', dailyCount);
    await prefs.setString('tasbih_daily_date', dailyDate);
    await prefs.setString('tasbih_zikr', zikr);
  }

  void _increment() {
    setState(() {
      count++;
      dailyCount++;
      dailyDate = _todayKey;
    });
    HapticFeedback.selectionClick();
    _saveProgress();
    if (count == target && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Alhamdulillah! $target zikr complete.')),
      );
    }
  }

  void _reset() {
    setState(() => count = 0);
    _saveProgress();
  }

  void _newRound() {
    if (count == 0) return;
    setState(() {
      if (count >= target) completedRounds++;
      count = 0;
    });
    _saveProgress();
  }

  @override
  Widget build(BuildContext context) => DeenBackground(child: Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(title: const Text('Digital Tasbih'), backgroundColor: Colors.transparent),
    body: !_ready
      ? const Center(child: CircularProgressIndicator(color: gold))
      : Center(child: Padding(padding: const EdgeInsets.all(22), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      DropdownButtonFormField<String>(value: zikr, dropdownColor: deep2, decoration: const InputDecoration(labelText: 'Select Zikr'),
        items: const ['SubhanAllah', 'Alhamdulillah', 'Allahu Akbar', 'Astaghfirullah', 'La ilaha illallah'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
        onChanged: (v) { if (v == null) return; setState(() { zikr = v; count = 0; }); _saveProgress(); }),
      const SizedBox(height: 34),
      DropdownButtonFormField<int>(
        value: target,
        dropdownColor: deep2,
        decoration: const InputDecoration(labelText: 'Round target'),
        items: const [33, 99, 100, 500].map((v) => DropdownMenuItem(value: v, child: Text('$v'))).toList(),
        onChanged: (v) { if (v == null) return; setState(() { target = v; count = 0; }); _saveProgress(); },
      ),
      const SizedBox(height: 14),
      Text(zikr, style: const TextStyle(fontSize: 22, color: gold, fontWeight: FontWeight.bold)),
      const SizedBox(height: 20),
      Text('$count', style: const TextStyle(fontSize: 76, color: cream, fontWeight: FontWeight.w300)),
      Text('Target: $target  •  Completed rounds: $completedRounds', style: TextStyle(color: cream.withOpacity(.65))),
      const SizedBox(height: 6),
      Text("Today's zikr: $dailyCount", style: const TextStyle(color: gold, fontSize: 13)),
      const SizedBox(height: 28),
      GestureDetector(onTap: _increment, child: Container(
        width: 190, height: 190, decoration: BoxDecoration(shape: BoxShape.circle,
          gradient: const LinearGradient(colors: [emerald, deep2]), border: Border.all(color: gold, width: 3),
          boxShadow: [BoxShadow(color: gold.withOpacity(.13), blurRadius: 25)]),
        child: const Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.touch_app, color: gold, size: 45), SizedBox(height: 8),
          Text('TAP', style: TextStyle(color: cream, fontSize: 20, fontWeight: FontWeight.bold)),
        ]),
      )),
      const SizedBox(height: 24),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        OutlinedButton.icon(onPressed: _reset, icon: const Icon(Icons.refresh), label: const Text('Reset')),
        const SizedBox(width: 12),
        OutlinedButton.icon(onPressed: _newRound, icon: const Icon(Icons.restart_alt), label: const Text('New round')),
      ]),
      const SizedBox(height: 12),
      Text('Your count is saved on this device.', style: TextStyle(color: cream.withOpacity(.55), fontSize: 11)),
    ]))),
  ));
}

/// Calculates the initial great-circle bearing from a location to the Kaaba,
/// measured clockwise from true north.
double calculateQiblaBearing(double latitude, double longitude) {
  if (!latitude.isFinite || !longitude.isFinite ||
      latitude < -90 || latitude > 90 ||
      longitude < -180 || longitude > 180) {
    throw ArgumentError('Coordinates are outside valid latitude/longitude ranges.');
  }
  const kaabaLat = 21.4225;
  const kaabaLon = 39.8262;
  final phi1 = latitude * math.pi / 180;
  final phi2 = kaabaLat * math.pi / 180;
  final deltaLon = (kaabaLon - longitude) * math.pi / 180;
  final y = math.sin(deltaLon) * math.cos(phi2);
  final x = math.cos(phi1) * math.sin(phi2) -
      math.sin(phi1) * math.cos(phi2) * math.cos(deltaLon);
  return (math.atan2(y, x) * 180 / math.pi + 360) % 360;
}

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});
  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  double? _bearing;
  String? _error;
  bool _locating = false;
  TrueCompass? _compass;
  StreamSubscription<CompassHeading>? _compassSubscription;
  double? _trueHeading;
  bool _needsCalibration = false;
  String? _compassStatus;

  @override
  void initState() {
    super.initState();
    _restoreLastLocation();
  }

  Future<void> _restoreLastLocation() async {
    final prefs = await SharedPreferences.getInstance();
    final lat = prefs.getDouble('qibla_last_latitude');
    final lon = prefs.getDouble('qibla_last_longitude');
    if (!mounted || lat == null || lon == null) return;
    _latitude.text = lat.toStringAsFixed(6);
    _longitude.text = lon.toStringAsFixed(6);
    _calculate();
  }

  Future<void> _useCurrentLocation() async {
    setState(() { _locating = true; _error = null; });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) throw Exception('Location services band hain. GPS on karein.');
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        throw Exception('Location permission allow karein, ya coordinates manually enter karein.');
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      if (!mounted) return;
      _latitude.text = position.latitude.toStringAsFixed(6);
      _longitude.text = position.longitude.toStringAsFixed(6);
      _calculate();
    } catch (e) {
      if (mounted) setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _startLiveCompass(double latitude, double longitude) async {
    await _compassSubscription?.cancel();
    await _compass?.dispose();
    if (!mounted) return;
    setState(() {
      _trueHeading = null;
      _needsCalibration = false;
      _compassStatus = 'Checking compass sensor…';
    });
    final compass = TrueCompass(
      options: CompassOptions(
        location: CompassLocation(latitude: latitude, longitude: longitude),
        smoothing: CompassSmoothing.circularAverage(window: 8),
      ),
    );
    _compass = compass;
    try {
      var availability = await compass.checkAvailability();
      if (availability == CompassAvailability.permissionRequired) {
        if (mounted) {
          setState(() => _compassStatus =
              'Compass permission is required. Tap Enable live compass.');
        }
        return;
      }
      if (availability != CompassAvailability.available) {
        if (mounted) setState(() =>
            _compassStatus = 'Live compass is not available on this device.');
        return;
      }
      _compassSubscription = compass.headings.listen(
        (sample) {
          if (!mounted) return;
          setState(() {
            _trueHeading = sample.trueHeading;
            _needsCalibration = sample.needsCalibration;
            _compassStatus = sample.trueHeading == null
                ? 'True-north correction is unavailable; showing bearing only.'
                : 'Live true-north compass • accuracy: ${sample.accuracy.name}';
          });
        },
        onError: (Object error) {
          if (mounted) setState(() =>
              _compassStatus = 'Compass sensor error. Use the bearing value below.');
        },
      );
    } catch (error) {
      if (mounted) setState(() =>
          _compassStatus = 'Live compass unavailable: $error');
    }
  }

  Future<void> _enableLiveCompass() async {
    final lat = double.tryParse(_latitude.text.trim());
    final lon = double.tryParse(_longitude.text.trim());
    if (lat == null || lon == null) return;
    try {
      final compass = _compass ?? TrueCompass(
        options: CompassOptions(
          location: CompassLocation(latitude: lat, longitude: lon),
          smoothing: CompassSmoothing.circularAverage(window: 8),
        ),
      );
      _compass = compass;
      await compass.requestPermission();
      await _startLiveCompass(lat, lon);
    } catch (error) {
      if (mounted) setState(() =>
          _compassStatus = 'Compass permission was not granted: $error');
    }
  }

  void _calculate() {
    final lat = double.tryParse(_latitude.text.trim());
    final lon = double.tryParse(_longitude.text.trim());
    if (lat == null || lon == null || lat < -90 || lat > 90 || lon < -180 || lon > 180) {
      setState(() { _error = 'Valid latitude (-90 to 90) and longitude (-180 to 180) enter karein.'; _bearing = null; });
      return;
    }
    final degrees = calculateQiblaBearing(lat, lon);
    setState(() { _bearing = degrees; _error = null; });
    SharedPreferences.getInstance().then((prefs) async {
      await prefs.setDouble('qibla_last_latitude', lat);
      await prefs.setDouble('qibla_last_longitude', lon);
    });
    _startLiveCompass(lat, lon);
  }

  @override
  void dispose() {
    _compassSubscription?.cancel();
    _compass?.dispose();
    _latitude.dispose();
    _longitude.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DeenBackground(child: Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(title: const Text('Qibla Direction'), backgroundColor: Colors.transparent),
    body: ListView(padding: const EdgeInsets.all(22), children: [
      const Text('Qibla bearing calculator', style: TextStyle(color: gold, fontSize: 22, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Text('Current location GPS se hasil karein ya latitude aur longitude manually enter karein. App Kaaba (21.4225° N, 39.8262° E) ki taraf true-north se bearing calculate karegi.',
        style: TextStyle(color: cream.withOpacity(.72), height: 1.5)),
      const SizedBox(height: 18),
      FilledButton.icon(onPressed: _locating ? null : _useCurrentLocation,
        icon: _locating ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location),
        label: Text(_locating ? 'Finding location…' : 'Use my current location'),
        style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: deep)),
      const SizedBox(height: 12),
      const Center(child: Text('Or enter coordinates manually', style: TextStyle(color: cream))),
      const SizedBox(height: 12),
      TextField(controller: _latitude, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        decoration: const InputDecoration(labelText: 'Latitude', hintText: 'e.g. 31.5204')),
      const SizedBox(height: 10),
      TextField(controller: _longitude, keyboardType: const TextInputType.numberWithOptions(decimal: true, signed: true),
        decoration: const InputDecoration(labelText: 'Longitude', hintText: 'e.g. 74.3587')),
      const SizedBox(height: 14),
      FilledButton.icon(onPressed: _calculate, icon: const Icon(Icons.explore), label: const Text('Calculate Qibla direction'),
        style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: deep)),
      if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: const TextStyle(color: Colors.orangeAccent))),
      if (_bearing != null) ...[
        const SizedBox(height: 28),
        Center(child: SizedBox(width: 210, height: 210, child: Stack(alignment: Alignment.center, children: [
          Container(decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: gold, width: 2), color: deep2)),
          Positioned(
            top: 12,
            child: Transform.rotate(
              angle: -(_trueHeading ?? 0) * math.pi / 180,
              child: const Text('N', style: TextStyle(color: gold, fontWeight: FontWeight.bold, fontSize: 18)),
            ),
          ),
          Transform.rotate(
            angle: (_bearing! - (_trueHeading ?? 0)) * math.pi / 180,
            child: const Icon(Icons.navigation, color: gold, size: 112),
          ),
          Positioned(
            bottom: 12,
            child: Text(_trueHeading == null ? 'Bearing only' : 'Live compass',
              style: const TextStyle(color: cream, fontSize: 10)),
          ),
        ]))),
        const SizedBox(height: 18),
        Center(child: Text('${_bearing!.toStringAsFixed(1)}°', style: const TextStyle(color: gold, fontSize: 34, fontWeight: FontWeight.bold))),
        const Center(child: Text('Clockwise from true north', style: TextStyle(color: cream))),
        if (_compassStatus != null) ...[
          const SizedBox(height: 12),
          Center(child: Text(_compassStatus!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: cream, fontSize: 12))),
          if (_compassStatus!.contains('Tap Enable'))
            TextButton.icon(
              onPressed: _enableLiveCompass,
              icon: const Icon(Icons.explore, color: gold),
              label: const Text('Enable live compass'),
            ),
          if (_needsCalibration)
            const Text('Compass calibration needed: move your phone in a figure-eight motion.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.orangeAccent, fontSize: 12)),
          if (_trueHeading != null)
            Center(child: Text('Phone heading: ${_trueHeading!.toStringAsFixed(1)}° true north',
              style: const TextStyle(color: gold, fontSize: 12))),
        ],
      ],
      const SizedBox(height: 18),
      Text('Live direction uses the phone sensor and an offline World Magnetic Model true-north correction. Nearby magnets, metal, phone cases and poor calibration can still affect readings. If no sensor is available, use the calculated bearing only. Confirm direction with a trusted local source before prayer.',
        style: TextStyle(color: cream.withOpacity(.62), fontSize: 11, height: 1.5)),
    ]),
  ));
}

class FilesPage extends StatefulWidget {
  final bool initializeStorage;
  const FilesPage({super.key, this.initializeStorage = true});
  @override
  State<FilesPage> createState() => _FilesPageState();
}

class _FilesPageState extends State<FilesPage> {
  static const _legacyKey = 'deen_personal_files_v1';
  static const _maxFileBytes = 100 * 1024 * 1024;
  final List<Map<String, dynamic>> _files = [];
  bool _loading = true;
  String _query = '';
  final Set<String> _folders = {'General'};
  String _selectedFolder = 'All';

  @override
  void initState() {
    super.initState();
    if (widget.initializeStorage) {
      _load();
    } else {
      _loading = false;
    }
  }

  Future<void> _load() async {
    try {
      await PersonalFileStorage.initialize();
      final prefs = await SharedPreferences.getInstance();
      _folders.addAll(prefs.getStringList('deen_personal_folders_v1') ?? const <String>[]);

      // One-time migration from the old SharedPreferences/base64 store.
      final legacy = prefs.getString(_legacyKey);
      if (legacy != null) {
        final oldFiles = (jsonDecode(legacy) as List)
            .map((e) => Map<String, dynamic>.from(e as Map));
        for (final old in oldFiles) {
          final id = old['id'] as String;
          final encoded = old.remove('data') as String?;
          if (encoded == null) continue;
          final bytes = Uint8List.fromList(base64Decode(encoded));
          await PersonalFileStorage.putFile(id, old, bytes);
        }
        await prefs.remove(_legacyKey);
      }

      _files.addAll(PersonalFileStorage.listFiles());
      for (final file in _files) {
        _folders.add((file['folder'] as String?) ?? 'General');
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not open local file storage: $error')),
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _save() async {
    for (final file in _files) {
      await PersonalFileStorage.updateMetadata(file);
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('deen_personal_folders_v1', _folders.toList());
  }

  Future<String?> _requestBackupPassword({required bool confirm}) async {
    final passwordController = TextEditingController();
    final confirmController = TextEditingController();
    String? errorText;
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) => AlertDialog(
        backgroundColor: deep2,
        title: Text(confirm ? 'Protect backup' : 'Unlock backup'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text(
            'Use at least 8 characters. This password cannot be recovered by DEEN. Keep it safe.',
            style: TextStyle(color: cream),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: passwordController,
            obscureText: true,
            decoration: const InputDecoration(labelText: 'Backup password'),
          ),
          if (confirm) ...[
            const SizedBox(height: 8),
            TextField(
              controller: confirmController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirm password'),
            ),
          ],
          if (errorText != null) ...[
            const SizedBox(height: 8),
            Text(errorText!, style: const TextStyle(color: Colors.redAccent)),
          ],
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final password = passwordController.text;
              if (password.length < 8) {
                refresh(() => errorText = 'Password must be at least 8 characters.');
                return;
              }
              if (confirm && password != confirmController.text) {
                refresh(() => errorText = 'Passwords do not match.');
                return;
              }
              Navigator.pop(ctx, password);
            },
            child: Text(confirm ? 'Encrypt backup' : 'Unlock'),
          ),
        ],
      )),
    );
    passwordController.dispose();
    confirmController.dispose();
    return result;
  }

  Future<Uint8List> _encryptBackup(List<int> plainBytes, String password) async {
    const iterations = 210000;
    final random = math.Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final algorithm = Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: iterations,
      bits: 256,
    );
    final key = await algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(password)),
      nonce: salt,
    );
    final nonce = List<int>.generate(12, (_) => random.nextInt(256));
    final box = await AesGcm.with256bits().encrypt(
      plainBytes,
      secretKey: key,
      nonce: nonce,
    );
    final envelope = <String, dynamic>{
      'app': 'DEEN',
      'schemaVersion': 2,
      'cipher': 'AES-256-GCM',
      'kdf': 'PBKDF2-HMAC-SHA256',
      'iterations': iterations,
      'salt': base64Encode(salt),
      'nonce': base64Encode(nonce),
      'ciphertext': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    };
    return Uint8List.fromList(utf8.encode(const JsonEncoder.withIndent('  ').convert(envelope)));
  }

  Future<Uint8List> _decryptBackup(Map<String, dynamic> envelope, String password) async {
    if (envelope['cipher'] != 'AES-256-GCM' ||
        envelope['kdf'] != 'PBKDF2-HMAC-SHA256' ||
        envelope['iterations'] != 210000) {
      throw const FormatException('Unsupported encrypted backup format.');
    }
    final salt = base64Decode(envelope['salt'] as String);
    final nonce = base64Decode(envelope['nonce'] as String);
    final ciphertext = base64Decode(envelope['ciphertext'] as String);
    final mac = base64Decode(envelope['mac'] as String);
    if (salt.length != 16 || nonce.length != 12 || mac.length != 16 ||
        ciphertext.isEmpty || ciphertext.length > 250 * 1024 * 1024) {
      throw const FormatException('Encrypted backup is damaged or too large.');
    }
    final key = await Pbkdf2(
      macAlgorithm: Hmac.sha256(),
      iterations: 210000,
      bits: 256,
    ).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
    final clearBytes = await AesGcm.with256bits().decrypt(
      SecretBox(ciphertext, nonce: nonce, mac: Mac(mac)),
      secretKey: key,
    );
    return Uint8List.fromList(clearBytes);
  }

  Future<void> _exportBackup() async {
    try {
      final password = await _requestBackupPassword(confirm: true);
      if (password == null || !mounted) return;
      final backupFiles = <Map<String, dynamic>>[];
      for (final file in _files) {
        final bytes = PersonalFileStorage.readBytes(file['id'] as String);
        if (bytes == null) continue;
        backupFiles.add({...file, 'data': base64Encode(bytes)});
      }
      final payload = <String, dynamic>{
        'app': 'DEEN',
        'schemaVersion': 1,
        'createdAt': DateTime.now().toUtc().toIso8601String(),
        'folders': _folders.toList(),
        'files': backupFiles,
      };
      final plainBytes = utf8.encode(const JsonEncoder.withIndent('  ').convert(payload));
      final encryptedBytes = await _encryptBackup(plainBytes, password);
      await SharePlus.instance.share(ShareParams(
        text: 'DEEN password-protected Personal Files backup. Keep your password safe; it cannot be recovered.',
        files: [XFile.fromData(encryptedBytes, name: 'deen_personal_files_backup.json', mimeType: 'application/json')],
      ));
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Backup export failed: $error')),
        );
      }
    }
  }

  Future<void> _importBackup() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json'],
        withData: true,
      );
      if (result == null || result.files.isEmpty || !mounted) return;
      final bytes = result.files.single.bytes;
      if (bytes == null || bytes.isEmpty || bytes.length > 250 * 1024 * 1024) {
        throw const FormatException('Backup file is empty or too large.');
      }
      final fileEnvelope = jsonDecode(utf8.decode(bytes));
      if (fileEnvelope is! Map<String, dynamic> || fileEnvelope['app'] != 'DEEN') {
        throw const FormatException('This is not a supported DEEN backup.');
      }

      dynamic decoded = fileEnvelope;
      if (fileEnvelope['schemaVersion'] == 2) {
        final password = await _requestBackupPassword(confirm: false);
        if (password == null || !mounted) return;
        final clearBytes = await _decryptBackup(fileEnvelope, password);
        decoded = jsonDecode(utf8.decode(clearBytes));
      }
      // Version 1 remains supported for backups made by older DEEN versions.
      if (decoded is! Map<String, dynamic> ||
          decoded['app'] != 'DEEN' ||
          decoded['schemaVersion'] != 1 ||
          decoded['files'] is! List) {
        throw const FormatException('This is not a supported DEEN backup.');
      }

      final imported = <Map<String, dynamic>>[];
      final folders = <String>{'General'};
      final rawFolders = decoded['folders'];
      if (rawFolders is List) {
        for (final value in rawFolders) {
          if (value is String && value.trim().isNotEmpty && value.length <= 32 &&
              !value.contains('/') && !value.contains(String.fromCharCode(92))) {
            folders.add(value.trim());
          }
        }
      }

      for (final item in decoded['files'] as List) {
        if (item is! Map) throw const FormatException('Backup contains an invalid file entry.');
        final file = Map<String, dynamic>.from(item);
        final name = file['name'];
        final data = file['data'];
        final extension = file['extension'];
        final folder = file['folder'];
        if (name is! String || name.trim().isEmpty || name.length > 255 ||
            data is! String || extension is! String || extension.length > 12 ||
            folder is! String || folder.trim().isEmpty || folder.length > 32 ||
            folder.contains('/') || folder.contains(String.fromCharCode(92))) {
          throw const FormatException('Backup contains incomplete file information.');
        }
        final content = base64Decode(data);
        if (content.isEmpty || content.length > _maxFileBytes ||
            file['size'] != content.length) {
          throw const FormatException('A backup file exceeds the supported size or is damaged.');
        }
        folders.add(folder);
        imported.add({
          'id': DateTime.now().microsecondsSinceEpoch.toString() + '_${imported.length}',
          'name': name,
          'extension': extension.toLowerCase(),
          'size': content.length,
          'folder': folder,
          'data': data,
        });
      }

      final replace = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: deep2,
          title: const Text('Restore DEEN backup?'),
          content: Text(
            'Restore ${imported.length} file(s). This will replace the files and folders currently in this DEEN library. Export a backup first if you want to keep them.',
            style: const TextStyle(color: cream),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Replace & restore')),
          ],
        ),
      );
      if (replace != true) return;

      final restoredMetadata = <Map<String, dynamic>>[];
      final restoreRecords = <Map<String, dynamic>>[];
      for (final file in imported) {
        final metadata = Map<String, dynamic>.from(file)..remove('data');
        final content = Uint8List.fromList(base64Decode(file['data'] as String));
        restoreRecords.add({...metadata, 'bytes': content});
        restoredMetadata.add(metadata);
      }
      await PersonalFileStorage.replaceAllFiles(restoreRecords);
      setState(() {
        _files..clear()..addAll(restoredMetadata);
        _folders..clear()..addAll(folders);
        _selectedFolder = 'All';
      });
      await _save();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Restored ${imported.length} file(s) successfully.')),
        );
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not restore backup: $error')),
        );
      }
    }
  }

  int get _used => _files.fold<int>(0, (sum, f) => sum + (f['size'] as int));

  Future<void> _createFolder() async {
    final controller = TextEditingController();
    final name = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: deep2,
      title: const Text('Create folder'),
      content: TextField(controller: controller, autofocus: true,
        textCapitalization: TextCapitalization.words,
        decoration: const InputDecoration(hintText: 'e.g. Documents, Family, Work')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, controller.text.trim()),
          child: const Text('Create')),
      ],
    ));
    controller.dispose();
    if (name == null || name.isEmpty) return;
    if (name.length > 32 || name.contains('/') || name.contains(String.fromCharCode(92))) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Folder name must be 1–32 characters and cannot contain slashes.')));
      return;
    }
    if (_folders.any((folder) => folder.toLowerCase() == name.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('A folder with this name already exists.')));
      return;
    }
    setState(() {
      _folders.add(name);
      _selectedFolder = name;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList('deen_personal_folders_v1', _folders.toList());
  }

  Future<void> _scanDocument() async {
    final scannedPages = <Uint8List>[];
    try {
      final picker = ImagePicker();
      while (scannedPages.length < 30) {
        final image = await picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 90,
          maxWidth: 2200,
          maxHeight: 3000,
        );
        if (image == null) break;
        final cropped = await ImageCropper().cropImage(
          sourcePath: image.path,
          maxWidth: 2200,
          maxHeight: 3000,
          compressFormat: ImageCompressFormat.jpg,
          compressQuality: 90,
          uiSettings: [
            AndroidUiSettings(
              toolbarTitle: 'Crop document page',
              toolbarColor: const Color(0xFF062F2D),
              toolbarWidgetColor: const Color(0xFFF4F0E6),
              activeControlsWidgetColor: const Color(0xFFD9B66F),
              dimmedLayerColor: const Color(0xCC062F2D),
              cropFrameColor: const Color(0xFFD9B66F),
              cropGridColor: const Color(0xFFD9B66F),
              showCropGrid: true,
              lockAspectRatio: false,
              freeStyleCropEnabled: true,
              aspectRatioPresets: [
                CropAspectRatioPreset.original,
                CropAspectRatioPreset.ratio4x3,
                CropAspectRatioPreset.ratio3x2,
                CropAspectRatioPreset.ratio16x9,
              ],
            ),
            WebUiSettings(
              context: context,
              viewMode: WebViewMode.mode_1,
              dragMode: WebDragMode.move,
              background: false,
              guides: true,
              center: true,
              cropBoxMovable: true,
              cropBoxResizable: true,
            ),
          ],
        );
        if (cropped == null) break;
        final bytes = await cropped.readAsBytes();
        if (bytes.isEmpty || bytes.length > _maxFileBytes) {
          throw const FormatException('Cropped page is empty or larger than 100 MB.');
        }
        scannedPages.add(bytes);
        if (!mounted) return;
        if (scannedPages.length >= 30) break;
        final addAnother = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            backgroundColor: deep2,
            title: Text('Page ${scannedPages.length} captured'),
            content: const Text('Would you like to scan another page into this PDF?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Finish PDF'),
              ),
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.add_a_photo_outlined),
                label: const Text('Add page'),
              ),
            ],
          ),
        );
        if (addAnother != true) break;
      }

      if (scannedPages.isEmpty) return;
      final document = pw.Document();
      for (final pageBytes in scannedPages) {
        document.addPage(pw.Page(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(24),
          build: (_) => pw.Center(
            child: pw.Image(
              pw.MemoryImage(pageBytes),
              fit: pw.BoxFit.contain,
            ),
          ),
        ));
      }
      final pdfBytes = Uint8List.fromList(await document.save());
      if (pdfBytes.isEmpty || pdfBytes.length > _maxFileBytes) {
        throw const FormatException('Generated PDF is empty or larger than 100 MB.');
      }
      final now = DateTime.now();
      final stamp = '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
      final metadata = <String, dynamic>{
        'id': now.microsecondsSinceEpoch.toString(),
        'name': 'DEEN_Scan_$stamp.pdf',
        'extension': 'pdf',
        'size': pdfBytes.length,
        'folder': _selectedFolder == 'All' ? 'General' : _selectedFolder,
        'pages': scannedPages.length,
      };
      await PersonalFileStorage.putFile(metadata['id'] as String, metadata, pdfBytes);
      if (!mounted) return;
      setState(() => _files.add(metadata));
      await _save();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('Scanned ${scannedPages.length} page(s) saved as a secure PDF.'),
        ));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Document scan failed: $error')),
        );
      }
    }
  }

  Future<void> _pick() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true, withData: true, type: FileType.any,
      );
      if (result == null) return;
      var added = 0;
      var skipped = 0;
      for (final f in result.files) {
        final bytes = f.bytes;
        if (bytes == null || bytes.isEmpty || bytes.length > _maxFileBytes) {
          skipped++;
          continue;
        }
        if (_files.any((x) => x['name'] == f.name && x['size'] == bytes.length)) continue;
        final id = DateTime.now().microsecondsSinceEpoch.toString() + '_' + added.toString();
        final metadata = <String, dynamic>{
          'id': id,
          'name': f.name,
          'extension': (f.extension ?? '').toLowerCase(),
          'size': bytes.length,
          'folder': _selectedFolder == 'All' ? 'General' : _selectedFolder,
        };
        await PersonalFileStorage.putFile(id, metadata, bytes);
        _files.add(metadata);
        added++;
      }
      await _save();
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text('$added file(s) added. $skipped skipped. Maximum per file: 100 MB.'),
        ));
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not add files: ' + e.toString())),
      );
    }
  }

  Future<void> _share(Map<String, dynamic> f) async {
    final bytes = PersonalFileStorage.readBytes(f['id'] as String);
    if (bytes == null) throw StateError('File data is missing from local storage.');
    final ext = f['extension'] as String;
    final mime = ext == 'pdf' ? 'application/pdf'
        : (ext == 'png' ? 'image/png'
        : ((ext == 'jpg' || ext == 'jpeg') ? 'image/jpeg' : 'application/octet-stream'));
    await SharePlus.instance.share(ShareParams(
      text: 'Shared from DEEN',
      files: [XFile.fromData(bytes, name: f['name'] as String, mimeType: mime)],
    ));
  }

  Future<void> _preview(Map<String, dynamic> f) async {
    final ext = f['extension'] as String;
    final bytes = PersonalFileStorage.readBytes(f['id'] as String);
    if (bytes == null) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('This file is missing from local storage.')),
      );
      return;
    }
    if (ext == 'pdf') {
      Navigator.push(context, MaterialPageRoute(
        builder: (_) => PdfPreviewPage(
          fileName: f['name'] as String,
          bytes: bytes,
        ),
      ));
      return;
    }
    final image = ['png', 'jpg', 'jpeg', 'gif', 'webp', 'bmp'].contains(ext);
    showDialog(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: deep2,
      title: Text(f['name'] as String, style: const TextStyle(color: cream)),
      content: SizedBox(width: 360, child: image
        ? InteractiveViewer(child: Image.memory(bytes, fit: BoxFit.contain))
        : Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(Icons.insert_drive_file, color: gold, size: 58),
            const SizedBox(height: 12),
            const Text('This file is saved locally. Use Share / Open to send it to a compatible app.',
              style: TextStyle(color: cream)),
          ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        FilledButton.icon(onPressed: () {
          Navigator.pop(ctx);
          _share(f);
        }, icon: const Icon(Icons.share), label: const Text('Share / Open')),
      ],
    ));
  }

  Future<void> _rename(Map<String, dynamic> f) async {
    final c = TextEditingController(text: f['name'] as String);
    final value = await showDialog<String>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: deep2,
      title: const Text('Rename file'),
      content: TextField(controller: c),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save')),
      ],
    ));
    c.dispose();
    if (value == null || value.isEmpty) return;
    setState(() => f['name'] = value);
    await _save();
  }

  Future<void> _moveToFolder(Map<String, dynamic> f) async {
    final current = (f['folder'] as String?) ?? 'General';
    var destination = current;
    final selected = await showDialog<String>(context: context, builder: (ctx) =>
      StatefulBuilder(builder: (ctx, refresh) => AlertDialog(
        backgroundColor: deep2,
        title: const Text('Move file to folder'),
        content: DropdownButtonFormField<String>(
          value: destination,
          dropdownColor: deep2,
          items: _folders.map((folder) =>
            DropdownMenuItem(value: folder, child: Text(folder))).toList(),
          onChanged: (value) {
            if (value != null) refresh(() => destination = value);
          },
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, destination),
            child: const Text('Move')),
        ],
      )));
    if (selected == null || selected == current) return;
    setState(() => f['folder'] = selected);
    await _save();
  }

  Future<void> _delete(Map<String, dynamic> f) async {
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      backgroundColor: deep2,
      title: const Text('Delete file?'),
      content: Text('Remove ' + (f['name'] as String) + ' from this device?'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
      ],
    ));
    if (ok != true) return;
    await PersonalFileStorage.deleteFile(f['id'] as String);
    setState(() => _files.removeWhere((x) => x['id'] == f['id']));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final visible = _files.where((f) =>
      (f['name'] as String).toLowerCase().contains(_query.toLowerCase()) &&
      (_selectedFolder == 'All' ||
       ((f['folder'] as String?) ?? 'General') == _selectedFolder)).toList();
    return DeenBackground(child: Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: gold, foregroundColor: deep, onPressed: _loading ? null : _pick,
        icon: const Icon(Icons.upload_file), label: const Text('Add files'),
      ),
      body: Column(children: [
        const PageHeader('Personal Files', subtitle: 'On-device document library'),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
          child: Row(children: [
            Expanded(child: OutlinedButton.icon(
              onPressed: _loading ? null : _exportBackup,
              icon: const Icon(Icons.download_outlined, color: gold),
              label: const Text('Export backup'),
            )),
            const SizedBox(width: 9),
            Expanded(child: OutlinedButton.icon(
              onPressed: _loading ? null : _importBackup,
              icon: const Icon(Icons.restore_outlined, color: gold),
              label: const Text('Restore backup'),
            )),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _loading ? null : _scanDocument,
              icon: const Icon(Icons.document_scanner_outlined, color: gold),
              label: const Text('Scan & crop multi-page PDF'),
            ),
          ),
        ),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: TextField(
          onChanged: (v) => setState(() => _query = v),
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search files'),
        )),
        Padding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 2), child: Row(children: [
          Expanded(child: DropdownButtonFormField<String>(
            value: _selectedFolder,
            dropdownColor: deep2,
            decoration: const InputDecoration(labelText: 'Folder', prefixIcon: Icon(Icons.folder_outlined)),
            items: [
              const DropdownMenuItem(value: 'All', child: Text('All folders')),
              ..._folders.map((folder) => DropdownMenuItem(value: folder, child: Text(folder))),
            ],
            onChanged: (value) => setState(() => _selectedFolder = value ?? 'All'),
          )),
          const SizedBox(width: 8),
          IconButton.filledTonal(tooltip: 'Create folder', onPressed: _createFolder,
            icon: const Icon(Icons.create_new_folder_outlined, color: gold)),
        ])),
        Padding(padding: const EdgeInsets.fromLTRB(20, 10, 20, 4), child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(child: Text(
                '${_files.length} files • ${(_used / (1024 * 1024)).toStringAsFixed(1)} MB stored',
                style: TextStyle(color: cream.withOpacity(.72), fontSize: 11),
              )),
              const Text('Local storage', style: TextStyle(color: gold, fontSize: 11)),
            ]),
          ],
        )),
        Expanded(child: _loading
          ? const Center(child: CircularProgressIndicator(color: gold))
          : visible.isEmpty
            ? SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 120),
                  child: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.folder_open, color: gold, size: 42),
                    const SizedBox(height: 8),
                    Text(_files.isEmpty ? 'Your library is empty' : 'No matching files',
                      style: const TextStyle(color: cream, fontSize: 16, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text('Add a PDF, image or document from your device.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: cream.withOpacity(.65), fontSize: 12)),
                    ),
                  ])),
                ),
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(18, 8, 18, 90),
                itemCount: visible.length,
                itemBuilder: (_, i) {
                  final f = visible[i];
                  final ext = f['extension'] as String;
                  final icon = ext == 'pdf' ? Icons.picture_as_pdf
                    : (['png', 'jpg', 'jpeg', 'gif', 'webp'].contains(ext)
                      ? Icons.image_outlined : Icons.insert_drive_file_outlined);
                  return Padding(padding: const EdgeInsets.only(bottom: 10),
                    child: DeenCard(child: Row(children: [
                      Icon(icon, color: gold, size: 30),
                      const SizedBox(width: 12),
                      Expanded(child: InkWell(onTap: () => _preview(f), child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(f['name'] as String, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: cream, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 3),
                          Text('${((f['size'] as int) / 1024).toStringAsFixed(1)} KB • ${(f['folder'] as String?) ?? 'General'} • Tap to preview',
                            style: TextStyle(color: cream.withOpacity(.55), fontSize: 11)),
                        ],
                      ))),
                      IconButton(tooltip: 'Share', onPressed: () => _share(f),
                        icon: const Icon(Icons.share_outlined, color: gold)),
                      PopupMenuButton<String>(
                        onSelected: (v) {
                          if (v == 'Rename') _rename(f);
                          if (v == 'Move') _moveToFolder(f);
                          if (v == 'Delete') _delete(f);
                        },
                        itemBuilder: (_) => const [
                          PopupMenuItem(value: 'Rename', child: Text('Rename')),
                          PopupMenuItem(value: 'Move', child: Text('Move to folder')),
                          PopupMenuItem(value: 'Delete', child: Text('Delete')),
                        ],
                      ),
                    ])),
                  );
                },
              )),
        Padding(padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
          child: Text('Files are encrypted on this device. Exported backups are password-protected with AES-256-GCM encryption. Keep your password safe; it cannot be recovered. Maximum 100 MB per file; actual device/browser storage quota applies.',
            textAlign: TextAlign.center, style: TextStyle(color: cream.withOpacity(.48), fontSize: 10))),
      ]),
    ));
  }
}

class CommunityPage extends StatefulWidget {
  final bool firebaseReady;
  const CommunityPage({super.key, this.firebaseReady = true});
  @override
  State<CommunityPage> createState() => _CommunityPageState();
}

class _CommunityPageState extends State<CommunityPage> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  CollectionReference<Map<String, dynamic>> get _posts => FirebaseFirestore.instance.collection('posts');

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _compose() async {
    final controller = TextEditingController();
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: deep2,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(sheetContext).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Create a post', style: TextStyle(color: cream, fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(controller: controller, autofocus: true, maxLines: 5, maxLength: 5000,
            decoration: const InputDecoration(hintText: 'Share a beneficial reminder…')),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () async {
              final text = controller.text.trim();
              final user = FirebaseAuth.instance.currentUser;
              if (text.isEmpty || user == null) return;
              try {
                final profile = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                final name = (profile.data()?['displayName'] as String?) ?? 'DEEN Member';
                await _posts.add({
                  'authorId': user.uid,
                  'authorName': name,
                  'text': text,
                  'mediaPath': null,
                  'createdAt': FieldValue.serverTimestamp(),
                  'updatedAt': FieldValue.serverTimestamp(),
                });
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Could not publish post: $e')),
                );
              }
            },
            child: const Text('Publish'),
          ),
        ]),
      ),
    );
    controller.dispose();
  }

  Future<void> _editPost(String postId, String currentText) async {
    final controller = TextEditingController(text: currentText);
    await showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: deep2,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(sheetContext).viewInsets.bottom + 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Edit post', style: TextStyle(color: cream, fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          TextField(controller: controller, maxLines: 5, maxLength: 5000),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () async {
              final value = controller.text.trim();
              if (value.isEmpty) return;
              try {
                await _posts.doc(postId).update({'text': value, 'updatedAt': FieldValue.serverTimestamp()});
                if (sheetContext.mounted) Navigator.pop(sheetContext);
              } catch (e) {
                if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update post: $e')));
              }
            },
            child: const Text('Save changes'),
          ),
        ]),
      ),
    );
    controller.dispose();
  }

  Future<void> _deletePost(String postId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: deep2,
        title: const Text('Delete post?', style: TextStyle(color: cream)),
        content: const Text('This post will be removed from the community.', style: TextStyle(color: cream)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _posts.doc(postId).delete();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not delete post: $e')));
    }
  }

  Future<void> _reportPost(String postId) async {
    final reasonController = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: deep2,
        title: const Text('Report post', style: TextStyle(color: cream)),
        content: TextField(
          controller: reasonController,
          autofocus: true,
          maxLength: 500,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Tell us why this post should be reviewed…',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, reasonController.text.trim()),
            child: const Text('Submit report'),
          ),
        ],
      ),
    );
    reasonController.dispose();
    if (reason == null || reason.isEmpty) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      await FirebaseFirestore.instance.collection('reports').add({
        'reporterId': user.uid,
        'postId': postId,
        'reason': reason,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report submitted for review.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not submit report: $e')),
        );
      }
    }
  }

  Future<void> _toggleLike(String postId, bool alreadyLiked) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final ref = _posts.doc(postId).collection('likes').doc(user.uid);
    try {
      if (alreadyLiked) {
        await ref.delete();
      } else {
        await ref.set({'userId': user.uid, 'createdAt': FieldValue.serverTimestamp()});
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not update like: $e')));
    }
  }

  Future<void> _openComments(String postId) async {
    final input = TextEditingController();
    await showModalBottomSheet(
      context: context, isScrollControlled: true, backgroundColor: deep2,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, refreshSheet) => Padding(
          padding: EdgeInsets.fromLTRB(18, 18, 18, MediaQuery.of(sheetContext).viewInsets.bottom + 18),
          child: SizedBox(
            height: MediaQuery.of(sheetContext).size.height * .62,
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              const Text('Comments', style: TextStyle(color: cream, fontSize: 19, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _posts.doc(postId).collection('comments').orderBy('createdAt').snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.hasError) return const Center(child: Text('Could not load comments.', style: TextStyle(color: cream)));
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: gold));
                    if (snapshot.data!.docs.isEmpty) return const Center(child: Text('Abhi koi comment nahi. Pehla comment karein.', style: TextStyle(color: cream)));
                    return ListView(
                      children: snapshot.data!.docs.map((doc) {
                        final data = doc.data();
                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const CircleAvatar(backgroundColor: emerald, child: Icon(Icons.person, color: cream)),
                          title: Text((data['authorName'] as String?) ?? 'DEEN Member', style: const TextStyle(color: gold, fontWeight: FontWeight.bold)),
                          subtitle: Text((data['text'] as String?) ?? '', style: const TextStyle(color: cream)),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),
              Row(children: [
                Expanded(child: TextField(controller: input, maxLength: 1000, maxLines: 2,
                  decoration: const InputDecoration(hintText: 'Write a respectful comment…'))),
                IconButton(
                  onPressed: () async {
                    final value = input.text.trim();
                    final user = FirebaseAuth.instance.currentUser;
                    if (value.isEmpty || user == null) return;
                    try {
                      final profile = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
                      final name = (profile.data()?['displayName'] as String?) ?? 'DEEN Member';
                      await _posts.doc(postId).collection('comments').add({
                        'authorId': user.uid,
                        'authorName': name,
                        'text': value,
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                      input.clear();
                      refreshSheet(() {});
                    } catch (e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not add comment: $e')));
                    }
                  },
                  icon: const Icon(Icons.send_rounded, color: gold),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
    input.dispose();
  }

  Future<void> _sharePost(String post) async {
    try {
      await SharePlus.instance.share(ShareParams(text: '$post\n\nShared from DEEN — Your Islamic Digital World'));
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not share post: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.firebaseReady) {
      return DeenBackground(child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: DeenCard(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_outlined, color: gold, size: 48),
            const SizedBox(height: 12),
            const Text('Community is offline', style: TextStyle(color: cream, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Internet connection ke baghair Community available nahi. Home, Quran, Tasbih aur saved content offline use karein.', textAlign: TextAlign.center, style: TextStyle(color: cream)),
          ])),
        )),
      ));
    }
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: gold));
        }
        if (authSnapshot.data == null) {
          return DeenBackground(
            child: Scaffold(
              backgroundColor: Colors.transparent,
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: DeenCard(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.people_outline, color: gold, size: 54),
                        const SizedBox(height: 14),
                        const Text('DEEN Community', style: TextStyle(
                          color: cream, fontSize: 21, fontWeight: FontWeight.bold,
                        )),
                        const SizedBox(height: 8),
                        const Text(
                          'Community posts, likes and comments ke liye sign in karein. Baqi DEEN app bina account ke use hoti rahegi.',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: cream),
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const DeenSignInPage())),
                          icon: const Icon(Icons.login),
                          label: const Text('Sign in to Community'),
                          style: FilledButton.styleFrom(backgroundColor: gold, foregroundColor: deep),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }
        return _buildCommunityContent(context);
      },
    );
  }

  Widget _buildCommunityContent(BuildContext context) => DeenBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      floatingActionButton: FloatingActionButton(
        backgroundColor: gold, foregroundColor: deep, onPressed: _compose,
        child: const Icon(Icons.edit),
      ),
      body: Column(children: [
        const PageHeader('Islamic Community', subtitle: 'Shared posts • live community'),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
          child: TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search community posts…',
              prefixIcon: const Icon(Icons.search, color: gold),
              suffixIcon: _searchQuery.isEmpty ? null : IconButton(
                onPressed: () { _searchController.clear(); setState(() => _searchQuery = ''); },
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _posts.orderBy('createdAt', descending: true).limit(100).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return const Center(child: Text('Could not load community. Check Firestore rules and internet.', style: TextStyle(color: cream), textAlign: TextAlign.center));
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: gold));
              final docs = snapshot.data!.docs.where((doc) {
                final value = (doc.data()['text'] as String?) ?? '';
                return value.toLowerCase().contains(_searchQuery.trim().toLowerCase());
              }).toList();
              if (docs.isEmpty) return Center(child: Text(_searchQuery.isEmpty ? 'Abhi koi post nahi. Pehli beneficial reminder share karein.' : 'No posts match your search.', style: const TextStyle(color: cream)));
              final uid = FirebaseAuth.instance.currentUser?.uid;
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 80),
                itemCount: docs.length,
                itemBuilder: (context, index) {
                  final doc = docs[index];
                  final data = doc.data();
                  final authorId = (data['authorId'] as String?) ?? '';
                  final authorName = (data['authorName'] as String?) ?? 'DEEN Member';
                  final postText = (data['text'] as String?) ?? '';
                  final isOwner = uid == authorId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: DeenCard(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Row(children: [
                          const CircleAvatar(backgroundColor: emerald, child: Icon(Icons.person, color: cream)),
                          const SizedBox(width: 10),
                          Expanded(child: Text(authorName, style: const TextStyle(color: cream, fontWeight: FontWeight.bold))),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_horiz, color: cream),
                            color: deep2,
                            onSelected: (v) {
                              if (v == 'edit') _editPost(doc.id, postText);
                              if (v == 'delete') _deletePost(doc.id);
                              if (v == 'report') _reportPost(doc.id);
                            },
                            itemBuilder: (_) => [
                              if (isOwner) ...[
                                const PopupMenuItem(value: 'edit', child: Text('Edit post')),
                                const PopupMenuItem(value: 'delete', child: Text('Delete post')),
                              ] else
                                const PopupMenuItem(value: 'report', child: Text('Report post')),
                            ],
                          ),
                        ]),
                        const SizedBox(height: 14),
                        Text(postText, style: const TextStyle(color: cream, fontSize: 15)),
                        const Divider(height: 24, color: Colors.white24),
                        Row(children: [
                          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                            stream: uid == null ? null : _posts.doc(doc.id).collection('likes').doc(uid).snapshots(),
                            builder: (context, likeSnapshot) {
                              final liked = likeSnapshot.data?.exists ?? false;
                              return TextButton.icon(
                                onPressed: uid == null ? null : () => _toggleLike(doc.id, liked),
                                icon: Icon(liked ? Icons.favorite : Icons.favorite_border, color: liked ? Colors.pinkAccent : gold),
                                label: Text(liked ? 'Liked' : 'Like'),
                              );
                            },
                          ),
                          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: _posts.doc(doc.id).collection('likes').snapshots(),
                            builder: (context, countSnapshot) => Text(
                              '${countSnapshot.data?.docs.length ?? 0}',
                              style: const TextStyle(color: cream),
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () => _openComments(doc.id),
                            icon: const Icon(Icons.comment_outlined, color: gold),
                            label: const Text('Comment'),
                          ),
                          IconButton(onPressed: () => _sharePost(postText), icon: const Icon(Icons.share_outlined, color: gold)),
                        ]),
                      ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ]),
    ),
  );
}

class MorePage extends StatelessWidget {
  const MorePage({super.key});
  @override
  Widget build(BuildContext context) => DeenBackground(child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
    const PageHeader('More', subtitle: 'DEEN tools and settings'),
    ...[
      ('Qibla Direction', Icons.explore, const QiblaPage()),
      ('Digital Tasbih', Icons.touch_app, const TasbihPage()),
      ('6 Kalimas, Ayatul Kursi & Darood', Icons.auto_stories, const KalimaatPage()),
      ('Quran', Icons.menu_book, const QuranPage()),
      ('Duas & Azkar', Icons.volunteer_activism, const DuasPage()),
      ('My Alarms', Icons.alarm, const PersonalAlarmsPage()),
      ('Prayer Times', Icons.access_time, const PrayerTimesPage()),
      ('Islamic Calendar', Icons.calendar_month, const IslamicCalendarPage()),
      ('Zakat Calculator', Icons.account_balance_wallet, const ZakatPage()),
      ('Janaza ka tariqa', Icons.mosque_outlined, const JanazaPage()),
      ('Settings & Privacy', Icons.settings, const SettingsPage()),
      ('About DEEN', Icons.info_outline, const SimpleInfoPage(title: 'About DEEN', icon: Icons.info_outline, detail: 'Your Islamic Digital World.')),
    ].map((item) => Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5), child: DeenCard(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => item.$3)),
      child: Row(children: [Icon(item.$2, color: gold), const SizedBox(width: 14), Expanded(child: Text(item.$1, style: const TextStyle(color: cream, fontWeight: FontWeight.w600))), const Icon(Icons.chevron_right, color: cream)]),
    ))),
  ]));
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  void _showPrivacyInfo(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: deep2,
        title: const Text('Your data & privacy'),
        content: const Text(
          'Personal Files are stored locally in an encrypted Hive database. The encryption key is kept in platform secure storage. '
          'They are not synced to a DEEN cloud account. Exported backups are password-protected with AES-256-GCM encryption; keep your password safe because it cannot be recovered. '
          'Community profile details, text posts, likes and comments are stored in Firebase Firestore and are shared with signed-in DEEN community members. '
          'Community media uploads are not enabled yet. Personal Files are never uploaded or synced to the community cloud. '
          'Device-level access protection is still important; anyone with access to an unlocked device and app may view its files.',
          style: TextStyle(color: cream, height: 1.45),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
    child: Text(title, style: const TextStyle(
      color: gold, fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: .5,
    )),
  );

  Widget _action(BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: DeenCard(
      transparent: true,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
      onTap: onTap,
      child: Row(children: [
        Container(
          width: 40, height: 40,
          decoration: BoxDecoration(
            color: gold.withOpacity(.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: gold, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(color: cream, fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 3),
            Text(subtitle, style: TextStyle(color: cream.withOpacity(.62), fontSize: 11)),
          ],
        )),
        const Icon(Icons.chevron_right_rounded, color: gold),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) => DeenBackground(
    child: Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('Settings & Privacy'),
        backgroundColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          DeenCard(
            transparent: true,
            child: Row(children: [
              Container(
                width: 48, height: 48,
                decoration: BoxDecoration(
                  color: gold.withOpacity(.12),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: gold.withOpacity(.35)),
                ),
                child: const Icon(Icons.mosque_outlined, color: gold, size: 27),
              ),
              const SizedBox(width: 13),
              const Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('DEEN', style: TextStyle(color: gold, fontWeight: FontWeight.w800, letterSpacing: 2)),
                  SizedBox(height: 3),
                  Text('Your Islamic Digital World', style: TextStyle(color: cream, fontSize: 12)),
                ],
              )),
              const Icon(Icons.verified_user_outlined, color: gold),
            ]),
          ),
          _sectionTitle('WORSHIP & NOTIFICATIONS'),
          _action(context,
            icon: Icons.access_time_rounded,
            title: 'Prayer times & calculation',
            subtitle: 'Location, Hanafi Asr and calculation settings',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrayerTimesPage())),
          ),
          _action(context,
            icon: Icons.notifications_active_outlined,
            title: 'Prayer alarms',
            subtitle: 'Manage prayer notifications and alarm options',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrayerTimesPage())),
          ),
          _action(context,
            icon: Icons.alarm_rounded,
            title: 'Personal alarms',
            subtitle: 'Create, edit and manage your alarms',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PersonalAlarmsPage())),
          ),
          _sectionTitle('DATA & PRIVACY'),
          _action(context,
            icon: Icons.privacy_tip_outlined,
            title: 'Data storage & privacy',
            subtitle: 'See where files and community data are stored',
            onTap: () => _showPrivacyInfo(context),
          ),
          _action(context,
            icon: Icons.folder_open_outlined,
            title: 'Personal Files',
            subtitle: 'Open your on-device document library',
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const FilesPage())),
          ),
          _action(context,
            icon: Icons.logout_rounded,
            title: 'Sign out',
            subtitle: 'Sign out of your DEEN community account on this device',
            onTap: () async {
              try {
                await FirebaseAuth.instance.signOut();
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Could not sign out: $e')),
                  );
                }
              }
            },
          ),
          _sectionTitle('ABOUT'),
          _action(context,
            icon: Icons.info_outline_rounded,
            title: 'About DEEN',
            subtitle: 'App information and current development status',
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'DEEN',
              applicationVersion: '1.0.0',
              applicationLegalese: 'Your Islamic Digital World',
              children: const [
                SizedBox(height: 12),
                Text('DEEN brings Quran, prayer tools and Islamic learning together. Some online, cloud and security features are still under development.'),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'DEEN • Built with care',
            textAlign: TextAlign.center,
            style: TextStyle(color: cream.withOpacity(.42), fontSize: 10, letterSpacing: 1),
          ),
        ],
      ),
    ),
  );
}

class SimpleInfoPage extends StatelessWidget {
  final String title, detail; final IconData icon;
  const SimpleInfoPage({super.key, required this.title, required this.icon, required this.detail});
  @override
  Widget build(BuildContext context) => DeenBackground(child: Scaffold(backgroundColor: Colors.transparent,
    appBar: AppBar(title: Text(title), backgroundColor: Colors.transparent),
    body: Center(child: Padding(padding: const EdgeInsets.all(28), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      Icon(icon, color: gold, size: 85), const SizedBox(height: 20),
      Text(title, style: const TextStyle(color: cream, fontSize: 25, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10), Text(detail, textAlign: TextAlign.center, style: TextStyle(color: cream.withOpacity(.7))),
      const SizedBox(height: 22), const Text('Coming in the next development phase', style: TextStyle(color: gold)),
    ]))),
  ));
}

class ZakatPage extends StatefulWidget {
  const ZakatPage({super.key});
  @override
  State<ZakatPage> createState() => _ZakatPageState();
}
class _ZakatPageState extends State<ZakatPage> {
  final cash = TextEditingController(), goldValue = TextEditingController(), silverValue = TextEditingController(), investments = TextEditingController(), debts = TextEditingController();
  double get total {
    double v(String s) => double.tryParse(s) ?? 0;
    return (v(cash.text) + v(goldValue.text) + v(silverValue.text) + v(investments.text) - v(debts.text)).clamp(0, double.infinity);
  }
  @override
  void dispose() {
    cash.dispose();
    goldValue.dispose();
    silverValue.dispose();
    investments.dispose();
    debts.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DeenBackground(child: Scaffold(backgroundColor: Colors.transparent,
    appBar: AppBar(title: const Text('Zakat Calculator'), backgroundColor: Colors.transparent),
    body: ListView(padding: const EdgeInsets.all(20), children: [
      const Text('Enter your assets (PKR)', style: TextStyle(color: gold, fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 14),
      for (final item in [('Cash & bank', cash), ('Gold value', goldValue), ('Silver value', silverValue), ('Investments / business', investments), ('Due debts', debts)])
        Padding(padding: const EdgeInsets.only(bottom: 10), child: TextField(controller: item.$2, keyboardType: TextInputType.number, onChanged: (_) => setState(() {}),
          decoration: InputDecoration(labelText: item.$1, prefixText: 'Rs. '))),
      DeenCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Estimated zakatable amount', style: TextStyle(color: cream)),
        const SizedBox(height: 6), Text('Rs. ${total.toStringAsFixed(2)}', style: const TextStyle(color: gold, fontSize: 25, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8), Text('Illustrative 2.5% estimate: Rs. ${(total * .025).toStringAsFixed(2)}', style: const TextStyle(color: cream)),
        const SizedBox(height: 8), Text('Please verify nisab, lunar-year conditions and applicable rulings with a qualified scholar.', style: TextStyle(color: cream.withOpacity(.65), fontSize: 11)),
      ])),
    ]),
  ));
}
