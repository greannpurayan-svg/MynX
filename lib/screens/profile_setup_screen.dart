import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants.dart';
import '../helpers/image_helpers.dart';
import '../main.dart' show MainShell;
import '../widgets/particlebackground.dart';
import '../widgets/char_counter.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../helpers/google_signin.dart';

// ═══════════════════════════════════════════════════════════
//  PROFILE SETUP SCREEN
// ═══════════════════════════════════════════════════════════
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});
  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen>
    with TickerProviderStateMixin {
  final _usernameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  File? _avatar;
  bool _saving = false;
  int _step = 0;

  late AnimationController _floatCtrl, _shimmerCtrl;
  late Animation<double> _float;
  @override
  void initState() {
    super.initState();
    _floatCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2400))
      ..repeat(reverse: true);
    _shimmerCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..repeat();
    _float = Tween<double>(begin: -10, end: 10)
        .animate(CurvedAnimation(parent: _floatCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _floatCtrl.dispose();
    _shimmerCtrl.dispose();
    _usernameCtrl.dispose();
    _ageCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_step == 0) {
      final username = _usernameCtrl.text.trim();
      if (username.isEmpty) {
        _snack("Choose your realm name first 🌸");
        return;
      }
      const _bannedNames = [
        'fuck',
        'shit',
        'rape',
        'nigga',
        'nigger',
        'cunt',
        'slut',
        'whore',
        'dick',
        'pussy',
        'cock'
      ];
      final lowerName = username.toLowerCase();
      for (final word in _bannedNames) {
        if (lowerName.contains(word)) {
          _snack("That username isn't allowed in this realm 🌙");
          return;
        }
      }
      setState(() => _step = 1);
      return;
    }

    final age = int.tryParse(_ageCtrl.text.trim());
    if (age == null) {
      _snack("Enter a valid age 🔮");
      return;
    }
    if (age < 13) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: kDeep,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Colors.red.withValues(alpha: 0.35)),
              boxShadow: [
                BoxShadow(
                    color: Colors.red.withValues(alpha: 0.2), blurRadius: 40)
              ],
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text("🚫", style: TextStyle(fontSize: 52)),
              const SizedBox(height: 14),
              const Text("The Realm is Sealed",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5)),
              const SizedBox(height: 10),
              Text(
                "You must be at least 13 years old\nto enter this realm.",
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    height: 1.7,
                    fontSize: 13),
              ),
              const SizedBox(height: 22),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 12),
                  decoration: BoxDecoration(
                    border:
                        Border.all(color: Colors.red.withValues(alpha: 0.4)),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text("Turn Back",
                      style:
                          TextStyle(color: Colors.redAccent, letterSpacing: 1)),
                ),
              ),
            ]),
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final user = FirebaseAuth.instance.currentUser!;
      String? photoUrl;
      if (_avatar != null) {
        photoUrl = await uploadImage(_avatar!, "avatars/${user.uid}.jpg");
        if (photoUrl != null) await user.updatePhotoURL(photoUrl);
      }
      final username = _usernameCtrl.text.trim();
      await user.updateDisplayName(username);

// ── Generate unique handle ──
      String handle = username.toLowerCase().replaceAll(' ', '_');
      final handleCheck = await FirebaseFirestore.instance
          .collection("users")
          .where("handle", isEqualTo: handle)
          .get();
      if (handleCheck.docs.isNotEmpty) {
        final suffix =
            (1000 + DateTime.now().millisecondsSinceEpoch % 9000).toString();
        handle = '${handle}_$suffix';
      }

      await FirebaseFirestore.instance.collection("users").doc(user.uid).set({
        "uid": user.uid,
        "username": username,
        "handle": handle,
        "bio": _bioCtrl.text.trim(),
        "age": age,
        "photoUrl": photoUrl ?? user.photoURL ?? "",
        "createdAt": DateTime.now().millisecondsSinceEpoch,
        "lastPostAt": 0,
        "lastCommentAt": 0,
        "lastMessageAt": 0,
        "isShadowBanned": false,
        "spamStrikes": 0,
        "ageEditCount": 0,
      }, SetOptions(merge: true));
      if (!mounted) return;
      setState(() => _saving = false);
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const MainShell()),
        (r) => false,
      );
    } catch (e) {
      debugPrint("❌ Profile save error: $e");
      if (mounted) {
        setState(() => _saving = false);
        _snack("Failed to save profile: ${e.toString()}");
      }
    }
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: kRebel.withValues(alpha: 0.9),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      body: Stack(children: [
        const ParticleBackground(),
        // Mystical bg glow
        Positioned(
          top: -60,
          left: 0,
          right: 0,
          child: Container(
            height: 320,
            decoration: BoxDecoration(
              gradient: RadialGradient(colors: [
                kRebel.withValues(alpha: 0.12),
                Colors.transparent,
              ], radius: 0.8),
            ),
          ),
        ),
        Positioned(
          bottom: -40,
          left: 0,
          right: 0,
          child: Container(
            height: 240,
            decoration: BoxDecoration(
              gradient: RadialGradient(colors: [
                kGold.withValues(alpha: 0.07),
                Colors.transparent,
              ], radius: 0.8),
            ),
          ),
        ),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 16),
            child: Column(children: [
              // ── Floating crystal header ──
              AnimatedBuilder(
                animation: _floatCtrl,
                builder: (_, __) => Transform.translate(
                  offset: Offset(0, _float.value),
                  child: Column(children: [
                    const Text("🔮",
                        style: TextStyle(fontSize: 52, shadows: [
                          Shadow(color: kRebelLight, blurRadius: 30),
                          Shadow(color: kGold, blurRadius: 60),
                        ])),
                    const SizedBox(height: 10),
                    RichText(
                        text: const TextSpan(
                      style: TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -0.5),
                      children: [
                        TextSpan(
                            text: "Your ",
                            style: TextStyle(color: Colors.white60)),
                        TextSpan(
                            text: "Legend",
                            style: TextStyle(color: kGoldLight, shadows: [
                              Shadow(color: kGold, blurRadius: 24)
                            ])),
                        TextSpan(
                            text: " Awaits",
                            style: TextStyle(color: Colors.white60)),
                      ],
                    )),
                    const SizedBox(height: 4),
                    Text(
                      _step == 0
                          ? "Craft your identity in the realm"
                          : "One last enchantment...",
                      style: const TextStyle(
                          color: Colors.white30,
                          fontSize: 12,
                          letterSpacing: 1.5),
                    ),
                  ]),
                ),
              ),

              const SizedBox(height: 24),

              // Step dots
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                _dot(0),
                const SizedBox(width: 8),
                _dot(1),
              ]),

              const SizedBox(height: 28),

              // ── STEP 0 ──
              if (_step == 0) ...[
                // Avatar
                GestureDetector(
                  onTap: () async {
                    final f = await pickImage();
                    if (f != null) setState(() => _avatar = f);
                  },
                  child: Stack(alignment: Alignment.center, children: [
                    // Outer ring glow
                    AnimatedBuilder(
                      animation: _shimmerCtrl,
                      builder: (_, __) => Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: SweepGradient(
                            startAngle: _shimmerCtrl.value * 6.28,
                            colors: [kGold, kRebel, kGoldLight, kRebel, kGold],
                          ),
                        ),
                      ),
                    ),
                    Container(
                      width: 98,
                      height: 98,
                      decoration: const BoxDecoration(
                          shape: BoxShape.circle, color: kDeep),
                    ),
                    Container(
                      width: 92,
                      height: 92,
                      decoration: const BoxDecoration(shape: BoxShape.circle),
                      child: ClipOval(
                          child: _avatar != null
                              ? Image.file(_avatar!, fit: BoxFit.cover)
                              : Container(
                                  color: kSurface,
                                  child: const Center(
                                      child: Text("🌸",
                                          style: TextStyle(fontSize: 34))))),
                    ),
                    Positioned(
                        bottom: 2,
                        right: 2,
                        child: Container(
                            width: 26,
                            height: 26,
                            decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: kGold,
                                border: Border.all(color: kNight, width: 2)),
                            child: const Icon(Icons.camera_alt,
                                color: kNight, size: 13))),
                  ]),
                ),
                const SizedBox(height: 6),
                const Text("Profile image · optional",
                    style: TextStyle(
                        color: Colors.white24,
                        fontSize: 11,
                        letterSpacing: 0.5)),

                _mysticalField(_usernameCtrl, "Realm name / username", "⚔️"),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: CharCounter(
                        current: _usernameCtrl.text.length, max: 30),
                  ),
                ),
                const SizedBox(height: 14),
                _mysticalField(_bioCtrl, "Your lore — bio (optional)", "📜",
                    maxLines: 3),
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: CharCounter(current: _bioCtrl.text.length, max: 200),
                  ),
                ),
              ],

              // ── STEP 1 ──
              if (_step == 1) ...[
                // Age field with lore flavour
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: kRebel.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: kRebel.withValues(alpha: 0.25)),
                  ),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          const Text("🌀", style: TextStyle(fontSize: 18)),
                          const SizedBox(width: 10),
                          const Text("AGE VERIFICATION",
                              style: TextStyle(
                                  color: kRebelLight,
                                  fontSize: 11,
                                  letterSpacing: 2,
                                  fontWeight: FontWeight.w700)),
                        ]),
                        const SizedBox(height: 12),
                        _mysticalField(_ageCtrl, "Your age", "🔢",
                            keyboardType: TextInputType.number, maxLength: 3),
                        const SizedBox(height: 8),
                        Text("Must be 13 or older to enter the realm",
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.25),
                                fontSize: 11,
                                fontStyle: FontStyle.italic)),
                      ]),
                ),
              ],

              const SizedBox(height: 32),

              // Back on step 1
              if (_step == 1)
                GestureDetector(
                  onTap: () => setState(() => _step = 0),
                  child: const Padding(
                    padding: EdgeInsets.only(bottom: 14),
                    child: Text("← back to identity",
                        style: TextStyle(
                            color: Colors.white24,
                            fontSize: 12,
                            letterSpacing: 1)),
                  ),
                ),

              // CTA button
              GestureDetector(
                onTap: _saving ? null : _continue,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 17),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFFB8860B), kGold, kGoldLight]),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                          color: kGold.withValues(alpha: 0.4), blurRadius: 22)
                    ],
                  ),
                  child: Center(
                      child: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  color: kNight, strokeWidth: 2))
                          : Text(
                              _step == 0
                                  ? "Continue  →"
                                  : "Enter the Realm  🔮",
                              style: const TextStyle(
                                  color: kNight,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                  letterSpacing: 1.2),
                            )),
                ),
              ),
              const SizedBox(height: 24),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _dot(int step) {
    final active = _step == step;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      width: active ? 28 : 8,
      height: 8,
      decoration: BoxDecoration(
        gradient:
            active ? const LinearGradient(colors: [kGold, kRebelLight]) : null,
        color: active ? null : Colors.white10,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  Widget _mysticalField(
    TextEditingController ctrl,
    String hint,
    String emoji, {
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    int? maxLength,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kGold.withValues(alpha: 0.18)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(emoji, style: const TextStyle(fontSize: 18)),
        ),
        Container(
            width: 1, height: 28, color: Colors.white.withValues(alpha: 0.08)),
        Expanded(
            child: TextField(
          controller: ctrl,
          keyboardType: keyboardType,
          maxLines: maxLines,
          maxLength: maxLength,
          style: const TextStyle(color: Colors.white, fontSize: 14),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.22), fontSize: 14),
            border: InputBorder.none,
            counterText: "",
            contentPadding:
                const EdgeInsets.symmetric(vertical: 15, horizontal: 14),
          ),
          onChanged: (_) => setState(() {}),
        )),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  MYNX HOME (LOGIN SCREEN)
// ═══════════════════════════════════════════════════════════
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with TickerProviderStateMixin {
  late AnimationController _glow, _shimmer, _entry;
  late Animation<double> _fade;
  late Animation<Offset> _slide;
  Offset _mouse = const Offset(0, 0);
  bool _signingIn = false;

  @override
  void initState() {
    super.initState();
    _glow =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);
    _shimmer =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..repeat();
    _entry = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    _fade = CurvedAnimation(parent: _entry, curve: Curves.easeOut);
    _slide = Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero)
        .animate(CurvedAnimation(parent: _entry, curve: Curves.easeOut));
    _entry.forward();
  }

  @override
  void dispose() {
    _glow.dispose();
    _shimmer.dispose();
    _entry.dispose();
    super.dispose();
  }

  Future<void> _goMain() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => _signingIn = false);
      return;
    }

    try {
      // Try server first, fall back to cache if it fails
      DocumentSnapshot doc;
      try {
        doc = await FirebaseFirestore.instance
            .collection("users")
            .doc(user.uid)
            .get(const GetOptions(source: Source.server));
      } catch (e) {
        debugPrint("⚠️ Server fetch failed, trying cache: $e");
        doc = await FirebaseFirestore.instance
            .collection("users")
            .doc(user.uid)
            .get(const GetOptions(source: Source.cache));
      }

      final data = doc.exists ? doc.data() as Map<String, dynamic>? ?? {} : {};
      final hasProfile =
          (data["username"] as String? ?? "").isNotEmpty && data["age"] != null;

      // Save FCM token — only if user doc already exists
      if (doc.exists) {
        try {
          final fcmToken = await FirebaseMessaging.instance.getToken();
          if (fcmToken != null) {
            await FirebaseFirestore.instance
                .collection("users")
                .doc(user.uid)
                .update({"fcmToken": fcmToken});
          }
        } catch (e) {
          debugPrint("FCM token error: $e");
        }
      }

      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) =>
              hasProfile ? const MainShell() : const ProfileSetupScreen(),
          transitionsBuilder: (_, a, __, c) =>
              FadeTransition(opacity: a, child: c),
          transitionDuration: const Duration(milliseconds: 600),
        ),
        (r) => false,
      );
    } catch (e) {
      debugPrint("❌ _goMain error: $e");
      if (mounted) {
        setState(() => _signingIn = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Login failed: ${e.toString()}"),
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 6),
        ));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: MouseRegion(
          onHover: (e) => setState(() => _mouse = e.position),
          child: Stack(children: [
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0D0820), kNight, Color(0xFF050308)],
                ),
              ),
            ),
            Positioned(
              top: -80,
              left: 0,
              right: 0,
              child: Container(
                height: 280,
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    colors: [
                      kRebel.withValues(alpha: 0.10),
                      Colors.transparent
                    ],
                    radius: 0.9,
                  ),
                ),
              ),
            ),
            Positioned(
              left: _mouse.dx - 60,
              top: _mouse.dy - 60,
              child: IgnorePointer(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                        colors: [Color(0x33C9A84C), Colors.transparent]),
                  ),
                ),
              ),
            ),
            const ParticleBackground(),
            ..._runes(),
            FadeTransition(
              opacity: _fade,
              child: SlideTransition(
                position: _slide,
                child: Center(
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text("🌙",
                            style: TextStyle(fontSize: 32, shadows: [
                              Shadow(color: kRebelLight, blurRadius: 20)
                            ])),
                        const SizedBox(height: 14),
                        AnimatedBuilder(
                          animation: _shimmer,
                          builder: (_, __) =>
                              Stack(alignment: Alignment.center, children: [
                            RichText(
                              text: const TextSpan(
                                style: TextStyle(
                                    fontSize: 64,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 4),
                                children: [
                                  TextSpan(
                                      text: "Myn",
                                      style: TextStyle(
                                          color: kGoldLight,
                                          shadows: [
                                            Shadow(color: kGold, blurRadius: 40)
                                          ])),
                                  TextSpan(
                                      text: "X",
                                      style: TextStyle(
                                          color: kRebelLight,
                                          shadows: [
                                            Shadow(
                                                color: kRebel, blurRadius: 30)
                                          ])),
                                ],
                              ),
                            ),
                            ShaderMask(
                              shaderCallback: (r) => LinearGradient(
                                begin: Alignment(-1 + _shimmer.value * 2, 0),
                                end: Alignment(1 + _shimmer.value * 2, 0),
                                colors: const [
                                  Colors.transparent,
                                  Color(0xFFFFF3B0),
                                  Colors.white,
                                  Color(0xFFFFF3B0),
                                  Colors.transparent,
                                ],
                                stops: const [0.0, 0.35, 0.5, 0.65, 1.0],
                              ).createShader(r),
                              blendMode: BlendMode.srcATop,
                              child: const Text("MynX",
                                  style: TextStyle(
                                      fontSize: 64,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 4,
                                      color: kGoldLight)),
                            ),
                          ]),
                        ),
                        const SizedBox(height: 6),
                        const Text("WHERE MISCHIEF BEGINS",
                            style: TextStyle(
                                fontSize: 11,
                                letterSpacing: 5,
                                color: kRebelLight)),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 24),
                          child: Container(
                            width: 100,
                            height: 1,
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(colors: [
                                Colors.transparent,
                                kGold,
                                kRebelLight,
                                kGold,
                                Colors.transparent,
                              ]),
                            ),
                          ),
                        ),
                        // Google Sign-In button with loading state
                        _signingIn
                            ? Container(
                                width: 270,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF140F23),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: kRebel.withValues(alpha: 0.4)),
                                ),
                                child: const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                          color: kRebelLight, strokeWidth: 2),
                                    ),
                                    SizedBox(width: 12),
                                    Text("Entering the Realm...",
                                        style: TextStyle(
                                            color: kRebelLight, fontSize: 14)),
                                  ],
                                ),
                              )
                            : _btn(
                                Icons.g_mobiledata,
                                "Continue with Google",
                                kRebel.withValues(alpha: 0.4),
                                kRebelLight,
                                const Color(0xFF140F23), () async {
                                setState(() => _signingIn = true);
                                try {
                                  await signInWithGoogle();
                                  await _goMain();
                                } catch (e) {
                                  debugPrint("Sign-in error: $e");
                                } finally {
                                  if (mounted)
                                    setState(() => _signingIn = false);
                                }
                              }),
                        const SizedBox(height: 14),
                        _btn(
                            Icons.gavel_outlined,
                            "Agreement",
                            kGold.withValues(alpha: 0.3),
                            kGoldLight,
                            const Color(0xFF0F0A19),
                            _agreement),
                        const SizedBox(height: 14),
                        _chiefBtn(),
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 40),
                          child: RichText(
                            textAlign: TextAlign.center,
                            text: TextSpan(
                              style: const TextStyle(
                                color: Colors.white24,
                                fontSize: 11,
                                height: 1.6,
                              ),
                              children: [
                                const TextSpan(
                                    text: "By continuing, you agree to our "),
                                WidgetSpan(
                                  child: GestureDetector(
                                    onTap: () async {
                                      final u = Uri.parse(
                                          "https://www.example.com/terms");
                                      if (await canLaunchUrl(u))
                                        launchUrl(u,
                                            mode:
                                                LaunchMode.externalApplication);
                                    },
                                    child: const Text("Terms of Service",
                                        style: TextStyle(
                                            color: kGoldLight,
                                            fontSize: 11,
                                            decoration:
                                                TextDecoration.underline,
                                            decorationColor: kGoldLight)),
                                  ),
                                ),
                                const TextSpan(text: " and "),
                                WidgetSpan(
                                  child: GestureDetector(
                                    onTap: () async {
                                      final u = Uri.parse(
                                          "https://www.example.com/privacy");
                                      if (await canLaunchUrl(u))
                                        launchUrl(u,
                                            mode:
                                                LaunchMode.externalApplication);
                                    },
                                    child: const Text("Privacy Policy",
                                        style: TextStyle(
                                            color: kGoldLight,
                                            fontSize: 11,
                                            decoration:
                                                TextDecoration.underline,
                                            decorationColor: kGoldLight)),
                                  ),
                                ),
                                const TextSpan(text: "."),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        GestureDetector(
                          onTap: _assist,
                          child: const Text("Need Assistance?",
                              style: TextStyle(
                                  color: Color(0x55C4B5FD),
                                  fontSize: 13,
                                  letterSpacing: 2)),
                        ),
                      ]),
                ),
              ),
            ),
          ]),
        ),
      );

  Widget _btn(IconData ic, String lb, Color bc, Color tc, Color bg,
          VoidCallback ot) =>
      GestureDetector(
        onTap: ot,
        child: Container(
          width: 270,
          padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: bc),
            boxShadow: [
              BoxShadow(color: bc.withValues(alpha: 0.12), blurRadius: 20)
            ],
          ),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(ic, color: tc.withValues(alpha: 0.8), size: 20),
            const SizedBox(width: 10),
            Text(lb,
                style: TextStyle(color: tc, fontSize: 15, letterSpacing: 0.5)),
          ]),
        ),
      );

  Widget _chiefBtn() => AnimatedBuilder(
        animation: _glow,
        builder: (_, __) => GestureDetector(
          onTap: _chief,
          child: Container(
            width: 270,
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [Color(0xFFB8860B), kGold, kGoldLight, kGold],
                  stops: [0, 0.4, 0.7, 1]),
              borderRadius: BorderRadius.circular(8),
              boxShadow: [
                BoxShadow(
                    color: const Color(0x66C9A84C),
                    blurRadius: 20 + _glow.value * 25)
              ],
            ),
            child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.mark_email_unread, color: kNight, size: 20),
                  SizedBox(width: 10),
                  Text("Message from Mynx Chief",
                      style: TextStyle(
                          color: kNight,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          letterSpacing: 0.5)),
                ]),
          ),
        ),
      );

  List<Widget> _runes() {
    const c = Color(0x33C9A84C);
    const s = 50.0, w = 1.0;
    return [
      Positioned(
        top: 20,
        left: 20,
        child: Container(
          width: s,
          height: s,
          decoration: const BoxDecoration(
              border: Border(
                  top: BorderSide(color: c, width: w),
                  left: BorderSide(color: c, width: w))),
        ),
      ),
      Positioned(
        top: 20,
        right: 20,
        child: Container(
          width: s,
          height: s,
          decoration: const BoxDecoration(
              border: Border(
                  top: BorderSide(color: c, width: w),
                  right: BorderSide(color: c, width: w))),
        ),
      ),
      Positioned(
        bottom: 20,
        left: 20,
        child: Container(
          width: s,
          height: s,
          decoration: const BoxDecoration(
              border: Border(
                  bottom: BorderSide(color: c, width: w),
                  left: BorderSide(color: c, width: w))),
        ),
      ),
      Positioned(
        bottom: 20,
        right: 20,
        child: Container(
          width: s,
          height: s,
          decoration: const BoxDecoration(
              border: Border(
                  bottom: BorderSide(color: c, width: w),
                  right: BorderSide(color: c, width: w))),
        ),
      ),
    ];
  }

  void _chief() => showDialog(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: kDeep,
              borderRadius: BorderRadius.circular(25),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x66C9A84C), blurRadius: 30, spreadRadius: 2)
              ],
              border: Border.all(color: const Color(0x33C9A84C)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.favorite, color: kGold, size: 40),
              const SizedBox(height: 15),
              const Text("You finally showed up~",
                  style: TextStyle(color: Colors.white, fontSize: 18)),
              const SizedBox(height: 10),
              const Text("Welcome to MynX ✨",
                  style: TextStyle(
                      color: kGoldLight,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      shadows: [Shadow(color: kGold, blurRadius: 20)])),
              const SizedBox(height: 10),
              const Text(
                "You took your time.... I was starting to think you'd never come~.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 20),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Continue", style: TextStyle(color: kGold)),
              ),
            ]),
          ),
        ),
      );

  void _assist() => showDialog(
        context: context,
        builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: kDeep,
              borderRadius: BorderRadius.circular(25),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x66C9A84C), blurRadius: 30, spreadRadius: 2)
              ],
              border: Border.all(color: const Color(0x33C9A84C)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Image.asset("assets/icons/phone.png", height: 40),
              const SizedBox(height: 12),
              const Text("Need Assistance?",
                  style: TextStyle(
                      color: kGoldLight,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              const Text(
                "Join our Discord server and create a support ticket 💬",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kGold,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                ),
                onPressed: () async {
                  final u = Uri.parse("https://discord.gg/3EMDqeYGe");
                  if (await canLaunchUrl(u)) launchUrl(u);
                },
                child: const Text("Open Discord"),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Close",
                    style: TextStyle(color: Colors.white54)),
              ),
            ]),
          ),
        ),
      );

  void _agreement() => showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        builder: (_) => Container(
          decoration: BoxDecoration(
            color: kDeep,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: kGold.withValues(alpha: 0.25)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 36),
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(_).size.height * 0.85,
          ),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 24),
              const Text("⚖️", style: TextStyle(fontSize: 36)),
              const SizedBox(height: 12),
              const Text("Realm Agreement",
                  style: TextStyle(
                      color: kGoldLight,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 20),
              _agreeBtn(
                  Icons.privacy_tip_outlined,
                  "Privacy Policy",
                  "How we handle your realm data",
                  kRebelLight,
                  "https://www.example.com/privacy"),
              const SizedBox(height: 12),
              _agreeBtn(
                  Icons.article_outlined,
                  "Terms of Service",
                  "The rules of the realm",
                  kGoldLight,
                  "https://www.example.com/terms"),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: const Text("Close",
                    style: TextStyle(
                        color: Colors.white38, fontSize: 13, letterSpacing: 1)),
              ),
            ]), // closes Column
          ), // closes SingleChildScrollView
        ), // closes Container
      ); // closes showModalBottomSheet
  Widget _agreeBtn(IconData ic, String lb, String sub, Color col, String url) {
    return GestureDetector(
      onTap: () async {
        final u = Uri.parse(url);
        if (await canLaunchUrl(u)) {
          launchUrl(u, mode: LaunchMode.externalApplication);
        }
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: col.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: col.withValues(alpha: 0.25)),
        ),
        child: Row(children: [
          Icon(ic, color: col, size: 22),
          const SizedBox(width: 14),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(lb,
                style: TextStyle(
                    color: col, fontSize: 14, fontWeight: FontWeight.w700)),
            Text(sub,
                style: const TextStyle(color: Colors.white38, fontSize: 11)),
          ]),
          const Spacer(),
          Icon(Icons.open_in_new, color: col.withValues(alpha: 0.5), size: 16),
        ]),
      ),
    );
  }
}
