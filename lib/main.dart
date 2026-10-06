import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart'; // or wherever OcLorePage lives
import 'firebase_options.dart';
import 'themes.dart';
import 'screens/splash_screen.dart';
import 'screens/post_composer_page.dart';
import 'screens/post_card.dart';
import 'screens/chat_room_page.dart';
import 'screens/profile_setup_screen.dart' show LoginScreen, ProfileSetupScreen;
import 'screens/notifications_page.dart';
import 'screens/search_page.dart';
import 'screens/create_oc_page.dart';
import 'screens/oc_lore_page.dart';
import 'screens/chat_feed_page.dart';
import 'screens/rp_tools_page.dart';
import 'screens/no_internet_screen.dart';
import 'screens/rp_match_page.dart';
import 'screens/profile_page_mobile.dart';
import 'screens/realm_coins_page.dart';
import 'package:firebase_database/firebase_database.dart' as rtdb;
import 'constants.dart';

// ─────────────────────────────────────────────
//  MAIN
// ─────────────────────────────────────────────
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  rtdb.FirebaseDatabase.instance.databaseURL =
      'https://projectmynx2026-default-rtdb.asia-southeast1.firebasedatabase.app';

  await FirebaseAppCheck.instance.activate(
    androidProvider: AndroidProvider.debug,
    appleProvider: AppleProvider.debug,
    webProvider:
        ReCaptchaV3Provider('6LfmqbMsAAAAAKH9pbnMNqoS79kMsL7w0zudG_VW'),
  );

  try {
    final token = await FirebaseAppCheck.instance.getToken(true);
    debugPrint("🔑 APP CHECK TOKEN: $token");
  } catch (e) {
    debugPrint("⚠️ App Check token fetch failed: $e");
  }

  if (kIsWeb) {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }

  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  runApp(const MynxRootApp());
}

// ─────────────────────────────────────────────
//  APP ROOT
// ─────────────────────────────────────────────
class MynxRootApp extends StatelessWidget {
  const MynxRootApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MynxTale',
      debugShowCheckedModeBanner: false,
      builder: (context, child) => child!,
      theme: AppTheme.dark,
      home: const NoInternetScreen(child: SplashGate()),
    );
  }
}

class SplashGate extends StatefulWidget {
  const SplashGate({super.key});
  @override
  State<SplashGate> createState() => _SplashGateState();
}

class _SplashGateState extends State<SplashGate> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) setState(() => _ready = true);
    });
  }

  Future<Map<String, dynamic>> _getUserData(User user) async {
    DocumentSnapshot doc;
    try {
      doc = await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .get(const GetOptions(source: Source.server));
    } catch (e) {
      debugPrint("⚠️ Server fetch failed, trying cache: $e");
      try {
        doc = await FirebaseFirestore.instance
            .collection("users")
            .doc(user.uid)
            .get(const GetOptions(source: Source.cache));
      } catch (e2) {
        debugPrint("⚠️ Cache also failed: $e2");
        rethrow;
      }
    }
    final data = doc.exists
        ? (doc.data() as Map<String, dynamic>?) ?? {}
        : <String, dynamic>{};
    final hasProfile =
        (data["username"] as String? ?? "").isNotEmpty && data["age"] != null;
    if (hasProfile) {
      await FirebaseFirestore.instance.collection("users").doc(user.uid).set({
        "uid": user.uid,
        "username": data["username"] ?? "",
        "photoUrl": data["photoUrl"] ?? user.photoURL ?? "",
        "lastPostAt": data["lastPostAt"] ?? 0,
        "lastCommentAt": data["lastCommentAt"] ?? 0,
        "lastMessageAt": data["lastMessageAt"] ?? 0,
        "isShadowBanned": data["isShadowBanned"] ?? false,
        "ageEditCount": data["ageEditCount"] ?? 0,
        "spamStrikes": data["spamStrikes"] ?? 0,
      }, SetOptions(merge: true));
    }

    return data;
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const SplashScreen();

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (_, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const SplashScreen();
        }
        if (snap.hasData && snap.data != null) {
          return const MainShell();
        }
        return const LoginScreen();
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  MAIN SHELL
// ═══════════════════════════════════════════════════════════
class MainShell extends StatefulWidget {
  const MainShell({super.key});
  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell>
    with SingleTickerProviderStateMixin {
  int _idx = 0;
  late AnimationController _navCtrl;

  final _pages = [
    HomeFeedPage(),
    OcLorePage(),
    ChatFeedPage(),
    defaultTargetPlatform == TargetPlatform.android
        ? const ProfilePageMobile()
        : const ProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    _navCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 300));
    _navCtrl.forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _showNewUserGuide(context);
      _checkProfile(context);
    });
  }

  Future<void> _checkProfile(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    try {
      DocumentSnapshot doc;
      try {
        doc = await FirebaseFirestore.instance
            .collection("users")
            .doc(user.uid)
            .get(const GetOptions(source: Source.cache));
      } catch (_) {
        doc = await FirebaseFirestore.instance
            .collection("users")
            .doc(user.uid)
            .get(const GetOptions(source: Source.server));
      }
      final data = doc.exists
          ? (doc.data() as Map<String, dynamic>? ?? {})
          : <String, dynamic>{};
      final hasProfile =
          (data["username"] as String? ?? "").isNotEmpty && data["age"] != null;
      if (!hasProfile && context.mounted) {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const ProfileSetupScreen()),
          (r) => false,
        );
      } else {
        await markOpenAppTask();
      }
    } catch (_) {
      // offline — stay in MainShell
    }
  }

  @override
  void dispose() {
    _navCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      extendBody: true,
      body: SizedBox.expand(
        child: IndexedStack(index: _idx, children: _pages),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF06060A),
          boxShadow: [
            BoxShadow(
                color: kMidnightAccent.withValues(alpha: 0.04),
                blurRadius: 20,
                offset: const Offset(0, -4))
          ],
          border: Border(
              top: BorderSide(color: kMidnightIcy.withValues(alpha: 0.08))),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _RealmNavItem(
                  current: _idx, onTap: () => setState(() => _idx = 0)),
              _NavItem(
                  icon: Icons.explore_outlined,
                  activeIcon: Icons.explore_rounded,
                  label: "Wander",
                  idx: 1,
                  current: _idx,
                  onTap: () => setState(() => _idx = 1)),
              _RpMatchNavButton(),
              _NavItem(
                  icon: Icons.forum_outlined,
                  activeIcon: Icons.forum,
                  label: "Chats",
                  idx: 2,
                  current: _idx,
                  onTap: () => setState(() => _idx = 2)),
              _NavItem(
                  icon: Icons.person_outline,
                  activeIcon: Icons.person,
                  label: "Profile",
                  idx: 3,
                  current: _idx,
                  onTap: () => setState(() => _idx = 3)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  final IconData icon, activeIcon;
  final String label;
  final int idx, current;
  final VoidCallback onTap;
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.idx,
    required this.current,
    required this.onTap,
  });

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _slide;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 180),
    );
    _slide = Tween<double>(begin: 0, end: -5).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );
    _fade = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeOut),
    );

    if (widget.current == 0) {
      _ctrl.value = 1.0;
    } else {
      _ctrl.value = 0.0; // ← add this
    }
  }

  @override
  void didUpdateWidget(_NavItem old) {
    super.didUpdateWidget(old);
    if (widget.idx == widget.current) {
      _ctrl.forward();
    } else {
      _ctrl.reverse();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.idx == widget.current;
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: 12,
          horizontal: MediaQuery.of(context).size.width < 600 ? 12 : 24,
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => Transform.translate(
            offset: Offset(0, _slide.value),
            child: Opacity(
              opacity: _fade.value,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                widget.idx == 0
                    ? _TempleIcon(active: active)
                    : Icon(
                        active ? widget.activeIcon : widget.icon,
                        color: active ? kSilver : Colors.white24,
                        size: 20,
                      ),
                const SizedBox(height: 4),
                Text(
                  widget.label,
                  style: TextStyle(
                    color: active ? kSilver : Colors.white24,
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: active ? FontWeight.w700 : FontWeight.normal,
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _RpMatchNavButton extends StatefulWidget {
  @override
  State<_RpMatchNavButton> createState() => _RpMatchNavButtonState();
}

class _RpMatchNavButtonState extends State<_RpMatchNavButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _glow;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat(reverse: true);
    _glow = CurvedAnimation(parent: _c, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _glow,
      builder: (_, __) => GestureDetector(
        onTap: () => Navigator.push(context, smoothRoute(const RpMatchPage())),
        child: Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: kMidnightAccent.withValues(alpha: 0.12),
            border: Border.all(
              color: kMidnightAccent.withValues(alpha: 0.35),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                  color: kMidnightAccent.withValues(
                      alpha: 0.06 + _glow.value * 0.05),
                  blurRadius: 8 + _glow.value * 4,
                  spreadRadius: 0)
            ],
          ),
          child: Icon(Icons.add,
              color: kMidnightAccent.withValues(alpha: 0.8), size: 24),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  HOME FEED PAGE
// ═══════════════════════════════════════════════════════════
class HomeFeedPage extends StatefulWidget {
  const HomeFeedPage({super.key});
  @override
  State<HomeFeedPage> createState() => _HomeFeedPageState();
}

class _HomeFeedPageState extends State<HomeFeedPage> {
  String _activeTab = "All";
  List<String> _followingIds = [];
  bool _followingLoaded = false;
  bool _followingFetched = false;

  @override
  void initState() {
    super.initState();
    _loadFollowing();
    _listenForLikes();
  }

  void _listenForLikes() {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    FirebaseFirestore.instance
        .collection("notifications")
        .doc(me.uid)
        .collection("userNotifications")
        .where("type", isEqualTo: "like_post")
        .where("read", isEqualTo: false)
        .snapshots()
        .listen((snap) {
      for (final change in snap.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final d = change.doc.data()!;
          final from = d["fromUsername"] ?? "someone";
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text("❤️ @$from liked your post!"),
              backgroundColor: kRebel.withValues(alpha: 0.9),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 3),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ));
          }
        }
      }
    });
  }

  Future<void> _loadFollowing() async {
    if (_followingFetched) return;
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    final snap = await FirebaseFirestore.instance
        .collection("follows")
        .where("followerId", isEqualTo: me.uid)
        .get();
    if (mounted) {
      setState(() {
        _followingIds =
            snap.docs.map((d) => d["followingId"] as String).toList();
        _followingLoaded = true;
        _followingFetched = true;
      });
    }
  }

  Query<Map<String, dynamic>> get _query {
    if (_activeTab == "Following") {
      if (!_followingLoaded || _followingIds.isEmpty) {
        return FirebaseFirestore.instance
            .collection("posts")
            .where("authorId", isEqualTo: "nobody");
      }
      return FirebaseFirestore.instance
          .collection("posts")
          .where("authorId", whereIn: _followingIds.take(30).toList())
          .orderBy("createdAt", descending: true)
          .limit(40);
    }
    if (_activeTab == "Discover") {
      return FirebaseFirestore.instance
          .collection("posts")
          .orderBy("likeCount", descending: true)
          .limit(40);
    }
    return FirebaseFirestore.instance
        .collection("posts")
        .orderBy("createdAt", descending: true)
        .limit(40);
  }

  Widget _feedTab(String label, Color color) {
    final active = _activeTab == label;
    return GestureDetector(
      onTap: () {
        setState(() => _activeTab = label);
        if (label == "Following") _loadFollowing();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: active ? color.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: active ? color : Colors.white12),
        ),
        child: Text(label,
            style: TextStyle(
                color: active ? color : Colors.white38,
                fontSize: 11,
                fontWeight: active ? FontWeight.w700 : FontWeight.normal)),
      ),
    );
  }

  void _showMoonPanel(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _MoonPanel(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,

      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: -20,
            child: _FeedMoonTrigger(
              onTap: () => _showMoonPanel(context),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 220,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF1B2CC1).withValues(alpha: 0.12),
                      Color(0xFF1B2CC1).withValues(alpha: 0.00),
                    ],
                  ),
                ),
              ),
            ),
          ),

          SafeArea(
            child: Column(children: [
              if (kIsWeb) const SizedBox(height: 8),
              Padding(
                padding: EdgeInsets.fromLTRB(
                    kIsWeb ? 20 : 16, kIsWeb ? 8 : 14, 16, 0),
                child: Column(children: [
                  // ── Row 1: Title + Coins + Notif ──
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      RichText(
                        text: const TextSpan(
                          style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5),
                          children: [
                            TextSpan(
                                text: "Myn",
                                style: TextStyle(color: kGoldLight, shadows: [
                                  Shadow(color: kGold, blurRadius: 20)
                                ])),
                            TextSpan(
                                text: "X ",
                                style: TextStyle(color: kRebelLight, shadows: [
                                  Shadow(color: kRebel, blurRadius: 20)
                                ])),
                            TextSpan(
                                text: "Home",
                                style: TextStyle(color: Colors.white70)),
                          ],
                        ),
                      ),
                      Row(children: [
                        const _NotificationBell(),
                      ]),
                    ],
                  ),
                  const SizedBox(height: 4),
                ]),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(children: [
                  _feedTab("All", kGold),
                  const SizedBox(width: 8),
                  _feedTab("Following", kRebel),
                  const SizedBox(width: 8),
                  _feedTab("Discover", kRebelLight),
                ]),
              ),
              Container(
                  height: 0.5,
                  margin: const EdgeInsets.only(top: 8),
                  color: Colors.white12),
              Expanded(
                child: _activeTab == "Following" &&
                        _followingIds.isEmpty &&
                        _followingLoaded
                    ? Center(
                        child:
                            Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text("🌙", style: TextStyle(fontSize: 40)),
                        const SizedBox(height: 12),
                        const Text(
                            "Follow some rebels to see their posts here!",
                            style: TextStyle(color: Colors.white38),
                            textAlign: TextAlign.center),
                        const SizedBox(height: 8),
                        TextButton(
                            onPressed: () =>
                                setState(() => _activeTab = "Discover"),
                            child: const Text("Discover rebels ›",
                                style: TextStyle(color: kGold))),
                      ]))
                    : RefreshIndicator(
                        color: kGold,
                        backgroundColor: kDeep,
                        onRefresh: () async {
                          setState(() => _followingFetched = false);
                          await _loadFollowing();
                        },
                        child:
                            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                          key: ValueKey(_activeTab),
                          stream: _query.snapshots(),
                          builder: (_, snap) {
                            // ── Skeleton while loading ──
                            if (!snap.hasData) {
                              return SingleChildScrollView(
                                padding:
                                    const EdgeInsets.fromLTRB(10, 8, 10, 90),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        children: List.generate(
                                            3,
                                            (_) => const Padding(
                                                  padding: EdgeInsets.only(
                                                      bottom: 8),
                                                  child: SkeletonCard(),
                                                )),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                        children: List.generate(
                                            3,
                                            (_) => const Padding(
                                                  padding: EdgeInsets.only(
                                                      bottom: 8),
                                                  child: SkeletonCard(),
                                                )),
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }
                            final allDocs = snap.data?.docs ?? [];
                            final docs = allDocs
                                .where(
                                    (d) => d.data()["isShadowBanned"] != true)
                                .toList();
                            if (docs.isEmpty) {
                              return Center(
                                  child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                    const Text("🌙",
                                        style: TextStyle(fontSize: 40)),
                                    const SizedBox(height: 12),
                                    const Text("No posts yet in the realm",
                                        style:
                                            TextStyle(color: Colors.white38)),
                                    const SizedBox(height: 8),
                                    TextButton(
                                        onPressed: () =>
                                            _openPostComposer(context),
                                        child: const Text(
                                            "Be the first to post ›",
                                            style: TextStyle(color: kGold))),
                                  ]));
                            }
                            // Split into two columns
                            final leftDocs =
                                <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                            final rightDocs =
                                <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                            for (int i = 0; i < docs.length; i++) {
                              if (i % 2 == 0) {
                                leftDocs.add(docs[i]);
                              } else {
                                rightDocs.add(docs[i]);
                              }
                            }

                            return SingleChildScrollView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(10, 8, 10, 90),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      children: leftDocs
                                          .map((doc) => Padding(
                                                padding: const EdgeInsets.only(
                                                    bottom: 8),
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.03),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            18),
                                                    border: Border.all(
                                                        color: kGold.withValues(
                                                            alpha: 0.08)),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color:
                                                            kRebel.withValues(
                                                                alpha: 0.06),
                                                        blurRadius: 12,
                                                        offset:
                                                            const Offset(0, 2),
                                                      ),
                                                    ],
                                                  ),
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            18),
                                                    child: FirestorePostCard(
                                                        doc: doc),
                                                  ),
                                                ),
                                              ))
                                          .toList(),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      children: rightDocs
                                          .map((doc) => Padding(
                                                padding: const EdgeInsets.only(
                                                    bottom: 8),
                                                child: Container(
                                                  decoration: BoxDecoration(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.03),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            18),
                                                    border: Border.all(
                                                        color: kGold.withValues(
                                                            alpha: 0.08)),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color:
                                                            kRebel.withValues(
                                                                alpha: 0.06),
                                                        blurRadius: 12,
                                                        offset:
                                                            const Offset(0, 2),
                                                      ),
                                                    ],
                                                  ),
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            18),
                                                    child: FirestorePostCard(
                                                        doc: doc),
                                                  ),
                                                ),
                                              ))
                                          .toList(),
                                    ),
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
              ),
            ]), // closes Column
          ), // closes SafeArea
        ], // closes Stack children
      ), // closes Stack
    ); // closes Scaffold
  }

  void _openPostComposer(BuildContext ctx) {
    Navigator.push(ctx, smoothRoute(const PostComposerPage()));
  }
}

class _MoonPanel extends StatefulWidget {
  @override
  State<_MoonPanel> createState() => _MoonPanelState();
}

class _MoonPanelState extends State<_MoonPanel> {
  final TextEditingController _tagController = TextEditingController();
  String _tagQuery = '';

  @override
  void dispose() {
    _tagController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kSurface, kDeep],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: kGold.withValues(alpha: 0.2)),
      ),
      padding: EdgeInsets.fromLTRB(
          22, 22, 22, MediaQuery.of(context).padding.bottom + 36),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 3,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          const Text('REALM MENU',
              style: TextStyle(
                  color: kGoldLight, fontSize: 10, letterSpacing: 4.5)),
          const SizedBox(height: 20),

          // ── SEARCH SECTION ──
          Align(
            alignment: Alignment.centerLeft,
            child: Text('🔍  SEARCH',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: 9,
                    letterSpacing: 3)),
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kGold.withValues(alpha: 0.2)),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Row(children: [
              const Text('#',
                  style: TextStyle(
                      color: kGoldLight,
                      fontSize: 16,
                      fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _tagController,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'search by tag...',
                    hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.25),
                        fontSize: 13),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                  onChanged: (v) =>
                      setState(() => _tagQuery = v.trim().toLowerCase()),
                  onSubmitted: (v) {
                    if (v.trim().isNotEmpty) {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        smoothRoute(
                            SearchPage(initialTag: v.trim().toLowerCase())),
                      );
                    }
                  },
                ),
              ),
              if (_tagQuery.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                      context,
                      smoothRoute(SearchPage(initialTag: _tagQuery)),
                    );
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: kGold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: kGold.withValues(alpha: 0.4)),
                    ),
                    child: const Text('Go',
                        style: TextStyle(
                            color: kGoldLight,
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                  ),
                ),
            ]),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              for (final tag in [
                'oc',
                'rp',
                'lore',
                'fanfic',
                'art',
                'moodboard'
              ])
                GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(
                        context, smoothRoute(SearchPage(initialTag: tag)));
                  },
                  child: Container(
                    margin: const EdgeInsets.only(right: 6),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: kRebel.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: kRebel.withValues(alpha: 0.25)),
                    ),
                    child: Text('#$tag',
                        style: const TextStyle(
                            color: kRebelLight,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
            ]),
          ),

          const SizedBox(height: 20),
          Container(height: 0.5, color: Colors.white.withValues(alpha: 0.07)),
          const SizedBox(height: 20),

          // ── CREATE SECTION ──
          Align(
            alignment: Alignment.centerLeft,
            child: Text('✏️  CREATE',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: 9,
                    letterSpacing: 3)),
          ),
          const SizedBox(height: 10),
          _moonPanelItem(
            icon: '📝',
            title: 'New Post',
            subtitle: 'Share something to the realm',
            color: kGoldLight,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, smoothRoute(const PostComposerPage()));
            },
          ),

          const SizedBox(height: 20),
          Container(height: 0.5, color: Colors.white.withValues(alpha: 0.07)),
          const SizedBox(height: 20),

          // ── TASKS SECTION ──
          Align(
            alignment: Alignment.centerLeft,
            child: Text('📋  TASKS',
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.35),
                    fontSize: 9,
                    letterSpacing: 3)),
          ),
          const SizedBox(height: 10),
          _moonPanelItem(
            icon: '📋',
            title: 'Daily Tasks',
            subtitle: 'Earn realm coins by completing tasks',
            color: kGoldLight,
            onTap: () {
              Navigator.pop(context);
              Navigator.push(context, smoothRoute(const RealmCoinsPage()));
            },
          ),
        ],
      ),
    );
  }

  Widget _moonPanelItem({
    required String icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.15)),
          ),
          child: Row(children: [
            Text(icon, style: const TextStyle(fontSize: 22)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            color: color,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 11)),
                  ]),
            ),
            Text('›',
                style: TextStyle(
                    color: color.withValues(alpha: 0.4), fontSize: 20)),
          ]),
        ),
      );
}

// ─────────────────────────────────────────────
//  NOTIFICATION BELL
// ─────────────────────────────────────────────
class _NotificationBell extends StatelessWidget {
  const _NotificationBell();

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return const SizedBox();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection("notifications")
          .where("toUid", isEqualTo: me.uid)
          .where("read", isEqualTo: false)
          .snapshots(),
      builder: (_, snap) {
        final unread = snap.data?.docs.length ?? 0;
        return GestureDetector(
          onTap: () =>
              Navigator.push(context, smoothRoute(const NotificationsPage())),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Stack(children: [
              Icon(unread > 0 ? Icons.notifications : Icons.notifications_none,
                  color: unread > 0 ? kGoldLight : Colors.white54, size: 18),
              if (unread > 0)
                Positioned(
                  right: 0,
                  top: 0,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: kCatMischief),
                  ),
                ),
            ]),
          ),
        );
      },
    );
  }
}

class _FeedMoonTrigger extends StatefulWidget {
  final VoidCallback onTap;
  const _FeedMoonTrigger({required this.onTap});
  @override
  State<_FeedMoonTrigger> createState() => _FeedMoonTriggerState();
}

class _FeedMoonTriggerState extends State<_FeedMoonTrigger>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _slideAnim;
  bool _pulled = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _slideAnim = Tween<double>(begin: 0, end: 28)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _onTap() {
    if (!_pulled) {
      _ctrl.forward();
      setState(() => _pulled = true);
      widget.onTap();
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          _ctrl.reverse();
          setState(() => _pulled = false);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      child: AnimatedBuilder(
        animation: _slideAnim,
        builder: (_, __) {
          final heightFactor = 0.5 + (_slideAnim.value / 28.0) * 0.3;
          return ClipRect(
            child: Align(
              alignment: Alignment.bottomCenter,
              heightFactor: heightFactor,
              child: Image.asset(
                'assets/images/moonstars.png',
                width: 70,
                height: 120,
                fit: BoxFit.contain,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  NEW USER GUIDE
// ─────────────────────────────────────────────
Future<void> _showNewUserGuide(BuildContext context) async {
  final prefs = await SharedPreferences.getInstance();
  final seen = prefs.getBool('seen_guide') ?? false;
  if (seen) return;
  await prefs.setBool('seen_guide', true);

  if (!context.mounted) return;
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: kGold.withValues(alpha: 0.3)),
          boxShadow: [
            BoxShadow(color: kRebel.withValues(alpha: 0.2), blurRadius: 40)
          ],
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text("🌙", style: TextStyle(fontSize: 40)),
          const SizedBox(height: 12),
          const Text(
            "Welcome to the Realm!",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: kGoldLight,
              fontSize: 20,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          _GuideRow(
            icon: "⏳",
            title: "5-minute cooldown",
            desc:
                "New accounts must wait 5 minutes before posting, commenting, or creating OCs.",
          ),
          const SizedBox(height: 10),
          _GuideRow(
            icon: "📝",
            title: "Posts",
            desc: "Wait 30 seconds between posts. Max 350 characters.",
          ),
          const SizedBox(height: 10),
          _GuideRow(
            icon: "💬",
            title: "Comments",
            desc: "Wait 8 seconds between comments. Max 200 characters.",
          ),
          const SizedBox(height: 10),
          _GuideRow(
            icon: "📩",
            title: "Messages",
            desc: "Wait 5 seconds between messages.",
          ),
          const SizedBox(height: 10),
          _GuideRow(
            icon: "🚫",
            title: "Be respectful",
            desc:
                "Spam or abuse leads to shadow banning. Keep the realm mischievous but kind~",
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [kGold, kGoldLight],
                ),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: kGold.withValues(alpha: 0.4),
                    blurRadius: 16,
                  )
                ],
              ),
              child: const Center(
                child: Text(
                  "I understand, let's go! 🔮",
                  style: TextStyle(
                    color: kNight,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    ),
  );
}

class _GuideRow extends StatelessWidget {
  final String icon, title, desc;
  const _GuideRow({
    required this.icon,
    required this.title,
    required this.desc,
  });

  @override
  Widget build(BuildContext context) {
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(icon, style: const TextStyle(fontSize: 18)),
      const SizedBox(width: 10),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                color: kGoldLight,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              )),
          const SizedBox(height: 2),
          Text(desc,
              style: const TextStyle(
                color: Colors.white38,
                fontSize: 12,
                height: 1.5,
              )),
        ]),
      ),
    ]);
  }
}

class _TempleIcon extends StatelessWidget {
  final bool active;
  const _TempleIcon({required this.active});

  @override
  Widget build(BuildContext context) {
    return Icon(
      Icons.home_outlined,
      color: active ? kSilver : Colors.white24,
      size: 22,
    );
  }
}

class _TemplePainter extends CustomPainter {
  final bool active;
  const _TemplePainter({required this.active});

  @override
  void paint(Canvas canvas, Size size) {
    final color = active ? kGold : Colors.white24;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final w = size.width;
    final h = size.height;

    // roof triangle
    final roof = Path()
      ..moveTo(w * 0.5, h * 0.05)
      ..lineTo(w * 0.97, h * 0.32)
      ..lineTo(w * 0.03, h * 0.32)
      ..close();
    canvas.drawPath(roof, paint);

    // circle in pediment
    canvas.drawCircle(
      Offset(w * 0.5, h * 0.2),
      w * 0.055,
      Paint()
        ..color = active ? const Color(0xFF1A1A2E) : const Color(0xFF1A1A2E)
        ..style = PaintingStyle.fill,
    );

    // top beam
    canvas.drawRect(
        Rect.fromLTWH(w * 0.03, h * 0.32, w * 0.94, h * 0.1), paint);

    // 3 pillars
    canvas.drawRect(
        Rect.fromLTWH(w * 0.06, h * 0.42, w * 0.18, h * 0.36), paint);
    canvas.drawRect(
        Rect.fromLTWH(w * 0.40, h * 0.42, w * 0.18, h * 0.36), paint);
    canvas.drawRect(
        Rect.fromLTWH(w * 0.74, h * 0.42, w * 0.18, h * 0.36), paint);

    // bottom beam
    canvas.drawRect(
        Rect.fromLTWH(w * 0.03, h * 0.78, w * 0.94, h * 0.1), paint);

    // base
    canvas.drawRect(Rect.fromLTWH(w * 0.0, h * 0.88, w * 1.0, h * 0.1), paint);
  }

  @override
  bool shouldRepaint(_TemplePainter old) => old.active != active;
}

class _RealmNavItem extends StatefulWidget {
  final int current;
  final VoidCallback onTap;
  const _RealmNavItem({required this.current, required this.onTap});

  @override
  State<_RealmNavItem> createState() => _RealmNavItemState();
}

class _RealmNavItemState extends State<_RealmNavItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _slide;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 180));
    _slide = Tween<double>(begin: 0, end: -5)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    _fade = Tween<double>(begin: 0.4, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOut));
    // ✅ correct
    if (widget.current == 0) {
      _ctrl.value = 1.0;
    } else {
      _ctrl.value = 0.0;
    }
  }

  @override
  void didUpdateWidget(_RealmNavItem old) {
    super.didUpdateWidget(old);
    widget.current == 0 ? _ctrl.forward() : _ctrl.reverse();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final active = widget.current == 0;
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: 12,
          horizontal: MediaQuery.of(context).size.width < 600 ? 12 : 24,
        ),
        child: AnimatedBuilder(
          animation: _ctrl,
          builder: (_, __) => Transform.translate(
            offset: Offset(0, _slide.value),
            child: Opacity(
              opacity: _fade.value,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                _TempleIcon(active: active),
                const SizedBox(height: 4),
                Text(
                  "Home",
                  style: TextStyle(
                    color: active ? kSilver : Colors.white24,
                    fontSize: 10,
                    letterSpacing: 1,
                    fontWeight: active ? FontWeight.w700 : FontWeight.normal,
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

class _CoinTaskButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return const SizedBox();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(me.uid)
          .snapshots(),
      builder: (_, snap) {
        final d = snap.data?.data() ?? {};
        final tasks = Map<String, dynamic>.from(d['tasks'] ?? {});

        int unclaimed = 0;
        for (final key in ['openApp', 'likePost', 'commentPost']) {
          final t = Map<String, dynamic>.from(tasks[key] ?? {});
          final completed = t['completed'] == true;
          final claimedAt = t['claimedAt'] as Timestamp?;
          final claimed = t['claimed'] == true && !_isYesterday(claimedAt);
          if (completed && !claimed) unclaimed++;
        }

        return GestureDetector(
          onTap: () => Navigator.push(context,
              MaterialPageRoute(builder: (_) => const RealmCoinsPage())),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: kGold.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: kGold.withValues(alpha: 0.3)),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  const Text('📋', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 5),
                  const Text('Daily Tasks',
                      style: TextStyle(
                          color: kGoldLight,
                          fontSize: 11,
                          fontWeight: FontWeight.w700)),
                ]),
              ),
              if (unclaimed > 0)
                Positioned(
                  top: -4,
                  right: -4,
                  child: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: kRebel,
                      shape: BoxShape.circle,
                      border: Border.all(color: kNight, width: 1.5),
                    ),
                    child: Center(
                      child: Text('$unclaimed',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w800)),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

bool _isYesterday(Timestamp? ts) {
  if (ts == null) return true;
  const phOffset = Duration(hours: 8);
  final now = DateTime.now().toUtc().add(phOffset);
  final taskTime = ts.toDate().toUtc().add(phOffset);
  return taskTime.year != now.year ||
      taskTime.month != now.month ||
      taskTime.day != now.day;
}

Future<void> markOpenAppTask() async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return;
  const phOffset = Duration(hours: 8);
  final now = DateTime.now().toUtc().add(phOffset);
  final userRef = FirebaseFirestore.instance.collection('users').doc(me.uid);
  final snap = await userRef.get();
  final d = snap.data() ?? {};
  final tasks = Map<String, dynamic>.from(d['tasks'] ?? {});
  final task = Map<String, dynamic>.from(tasks['openApp'] ?? {});
  final claimedAt = task['claimedAt'] as Timestamp?;
  final alreadyDoneToday = task['completed'] == true &&
      claimedAt != null &&
      !_isYesterday(claimedAt);
  if (alreadyDoneToday) return;
  await userRef.set({
    'tasks': {
      'openApp': {
        'completed': true,
        'completedAt': Timestamp.now(),
        'claimed': false,
      }
    }
  }, SetOptions(merge: true));
}

// ─────────────────────────────────────────────
//  SMOOTH PAGE ROUTE
// ─────────────────────────────────────────────
PageRouteBuilder<T> smoothRoute<T>(Widget page) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (_, __, ___) => page,
    transitionsBuilder: (_, animation, secondaryAnimation, child) {
      final slide = Tween<Offset>(
        begin: const Offset(1.0, 0),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));

      final fadeOut = Tween<double>(begin: 1.0, end: 0.95).animate(
        CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeInCubic),
      );

      return SlideTransition(
        position: slide,
        child: FadeTransition(opacity: fadeOut, child: child),
      );
    },
  );
}
