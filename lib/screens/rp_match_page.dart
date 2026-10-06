import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../helpers/notification_helpers.dart';
import '../screens/chat_room_page.dart';
import '../constants.dart';

// ═══════════════════════════════════════════════════════════
//  RP MATCH PAGE  — with RP Resume + fixed online matching
// ═══════════════════════════════════════════════════════════

class RpMatchPage extends StatefulWidget {
  const RpMatchPage({super.key});
  @override
  State<RpMatchPage> createState() => _RpMatchPageState();
}

class _RpMatchPageState extends State<RpMatchPage>
    with TickerProviderStateMixin {
  // ── Preferences ──
  String _contentRating = ""; // "SFW" | "NSFW"
  String _partnerGender = "Any";
  RangeValues _ageRange = const RangeValues(18, 50);
  bool _saving = false;
  bool _searching = false;
  bool _loaded = false;
  int _myAge = 0;
  bool _optedOut = false;
  DateTime? _cooldownUntil; // #10

  // ── RP Resume ──
  final _bioCtrl = TextEditingController();
  final _lookingForCtrl = TextEditingController();

  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  static const _genderOpts = ["Any", "Male", "Female", "Other"];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut);
    _loadPrefs();
    _bioCtrl.addListener(() => setState(() {}));
    _lookingForCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    _bioCtrl.dispose();
    _lookingForCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    final doc =
        await FirebaseFirestore.instance.collection("users").doc(me.uid).get();
    final d = doc.data() ?? {};
    final prefs = d["rpMatchPrefs"] as Map<String, dynamic>? ?? {};
    final resume = d["rpResume"] as Map<String, dynamic>? ?? {};

    setState(() {
      _contentRating = prefs["contentRating"] as String? ?? "";
      _partnerGender = prefs["partnerGender"] as String? ?? "Any";
      _ageRange = RangeValues(
        (prefs["ageMin"] as num? ?? 18).toDouble(),
        (prefs["ageMax"] as num? ?? 50).toDouble(),
      );

      _bioCtrl.text = resume["bio"] as String? ?? "";
      _lookingForCtrl.text = resume["lookingFor"] as String? ?? "";

      _myAge = d["age"] as int? ?? 0; // ADD THIS LINE
      _optedOut = d["rpMatchEnabled"] == false; // ADD THIS
      _loaded = true;
    });
  }

  bool get _prefsValid => _contentRating.isNotEmpty;

  Future<void> _saveAll() async {
    if (!_prefsValid) {
      _snack("Fill in your content rating and age preference first 🌙");
      return;
    }
    if (_contentRating == kRatingNSFW && _myAge < 18) {
      _snack("You must be 18+ to use NSFW matching 🔞");
      return;
    }
    setState(() => _saving = true);
    try {
      final me = FirebaseAuth.instance.currentUser!;
      await _persistPrefs();
      _snack("Profile saved! ✨");
    } catch (e) {
      _snack("Failed to save — check your connection 🌙");
    } finally {
      setState(() => _saving = false);
    }
  }

  Future<void> _persistPrefs() async {
    final me = FirebaseAuth.instance.currentUser!;
    await FirebaseFirestore.instance.collection("users").doc(me.uid).update({
      "rpMatchPrefs": {
        "contentRating": _contentRating,
        "partnerGender": _partnerGender,
        "ageMin": _ageRange.start.round(),
        "ageMax": _ageRange.end.round(),
      },
      "rpResume": {
        "bio": _bioCtrl.text.trim(),
        "lookingFor": _lookingForCtrl.text.trim(),
      },
      "lastActiveAt": FieldValue.serverTimestamp(),
      "rpMatchEnabled": true,
    });
  }

  Future<void> _findMatch() async {
    print("=== _findMatch called ===");
    if (_optedOut) return; // #4 guard
    if (!_prefsValid) {
      _snack("Fill in your preferences first 🔮");
      return;
    }
    if (_contentRating == kRatingNSFW && _myAge < 18) {
      _snack("You must be 18+ to use NSFW matching 🔞");
      return;
    }
    if (_cooldownUntil != null && DateTime.now().isBefore(_cooldownUntil!)) {
      _snack("Slow down! Try again in a moment 🌙");
      return;
    }

    setState(() => _searching = true);
    try {
      final me = FirebaseAuth.instance.currentUser!;

      await _persistPrefs(); // #7 — single shared write

      final myGender = (await FirebaseFirestore.instance
                  .collection("users")
                  .doc(me.uid)
                  .get())
              .data()?["gender"] as String? ??
          "";

      final thirtyMinsAgo = Timestamp.fromDate(
          DateTime.now().subtract(const Duration(minutes: 30)));

      final snap = await FirebaseFirestore.instance
          .collection("users")
          .where("rpMatchEnabled", isEqualTo: true)
          .where("lastActiveAt", isGreaterThan: thirtyMinsAgo)
          .get();

      final candidates = snap.docs.where((doc) {
        if (doc.id == me.uid) return false;
        final data = doc.data();
        final prefs = data["rpMatchPrefs"] as Map<String, dynamic>? ?? {};
        final theirAge = data["age"] as int? ?? 0;
        final theirGender = data["gender"] as String? ?? "";
        final theirRating = prefs["contentRating"] as String? ?? "";
        final theirAgeFilter = prefs["ageFilter"] as String? ?? "";
        final theirGenderPref = prefs["partnerGender"] as String? ?? kGenderAny;

        if (_contentRating == kRatingNSFW || theirRating == kRatingNSFW) {
          if (_contentRating != theirRating) return false;
          if (_myAge < 18 || theirAge < 18)
            return false; // use state, not re-fetched
        }
        final theirAgeMin = (prefs["ageMin"] as num? ?? 18).toInt();
        final theirAgeMax = (prefs["ageMax"] as num? ?? 99).toInt();
        if (theirAge < _ageRange.start.round() ||
            theirAge > _ageRange.end.round()) return false;
        if (_myAge < theirAgeMin || _myAge > theirAgeMax) return false;
        if (_partnerGender != kGenderAny && theirGender != _partnerGender)
          return false;
        if (theirGenderPref != kGenderAny && myGender != theirGenderPref)
          return false;

        return true;
      }).toList();

      if (!mounted) return;

      if (candidates.isEmpty) {
        _showNoMatchDialog();
        return;
      }

      _cooldownUntil = DateTime.now().add(const Duration(seconds: 5)); // #10
      candidates.shuffle();
      final matched = candidates.first;
      final matchedData = matched.data();
      final resume = matchedData["rpResume"] as Map<String, dynamic>? ?? {};

      _showMatchFoundDialog(
        matchedUid: matched.id,
        matchedUsername: matchedData["username"] as String? ?? "rebel",
        matchedPhoto: matchedData["photoUrl"] as String? ?? "",
        matchedRating: (matchedData["rpMatchPrefs"] as Map?)?["contentRating"]
                as String? ??
            "",
        matchedBio: resume["bio"] as String? ?? "",
        matchedLookingFor: resume["lookingFor"] as String? ?? "",
      );
    } catch (e, stack) {
      print("=== ERROR: $e ===");
      print("=== STACK: $stack ===");
      if (mounted) _snack(e.toString());
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  void _showMatchFoundDialog({
    required String matchedUid,
    required String matchedUsername,
    required String matchedPhoto,
    required String matchedRating,
    required String matchedBio,
    required String matchedLookingFor,
  }) {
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
            border: Border.all(color: kGold.withValues(alpha: 0.4)),
            boxShadow: [
              BoxShadow(color: kRebel.withValues(alpha: 0.3), blurRadius: 40)
            ],
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1A0F2E), kDeep],
            ),
          ),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text("🔮", style: TextStyle(fontSize: 40)),
              const SizedBox(height: 8),
              const Text("Realm Match Found!",
                  style: TextStyle(
                      color: kGoldLight,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 20),

              // ── Avatar ──
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(colors: [kGold, kRebel]),
                  border: Border.all(color: kGold, width: 2),
                ),
                child: ClipOval(
                    child: matchedPhoto.isNotEmpty
                        ? Image.network(matchedPhoto, fit: BoxFit.cover)
                        : Container(
                            color: const Color(0xFF0F0F1A),
                            child: const Center(
                                child: Text("🌙",
                                    style: TextStyle(fontSize: 28))))),
              ),
              const SizedBox(height: 10),
              Text("@$matchedUsername",
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),

              // Rating badge
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: (matchedRating == "NSFW" ? Colors.red : Colors.green)
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color:
                          (matchedRating == "NSFW" ? Colors.red : Colors.green)
                              .withValues(alpha: 0.5)),
                ),
                child: Text(matchedRating,
                    style: TextStyle(
                        color: matchedRating == "NSFW"
                            ? Colors.redAccent
                            : Colors.greenAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),

              const SizedBox(height: 16),

              // ── Their RP Resume ──
              if (matchedBio.isNotEmpty || matchedLookingFor.isNotEmpty) ...[
                _dialogDivider("📜 Their RP Resume"),
                if (matchedBio.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _dialogCard(
                    icon: "🪪",
                    label: "About",
                    content: matchedBio,
                  ),
                ],
                if (matchedLookingFor.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _dialogCard(
                    icon: "🔍",
                    label: "Looking for",
                    content: matchedLookingFor,
                  ),
                ],
                const SizedBox(height: 12),
              ],

              const Text(
                "Want to start a story together?",
                textAlign: TextAlign.center,
                style:
                    TextStyle(color: Colors.white54, fontSize: 13, height: 1.5),
              ),
              const SizedBox(height: 20),

              Row(children: [
                Expanded(
                    child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context);
                    Future.delayed(
                        const Duration(milliseconds: 300), _findMatch);
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white38,
                    side:
                        BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text("Try Another Match",
                      style: TextStyle(fontWeight: FontWeight.bold)),
                )),
                const SizedBox(width: 12),
                Expanded(
                    child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    final me = FirebaseAuth.instance.currentUser!;

                    // Composite key — sorted so uid order doesn't matter
                    final ids = [me.uid, matchedUid]..sort();
                    final chatId = "dm_${ids[0]}_${ids[1]}";

                    final dmRef = FirebaseFirestore.instance
                        .collection("dms")
                        .doc(chatId);
                    final dmDoc = await dmRef.get();

                    if (!dmDoc.exists) {
                      await dmRef.set({
                        "members": [me.uid, matchedUid],
                        "memberNames": {
                          me.uid: me.displayName ?? "rebel",
                          matchedUid: matchedUsername,
                        },
                        "memberPhotos": {
                          me.uid: me.photoURL ?? "",
                          matchedUid: matchedPhoto,
                        },
                        "lastMessage": "",
                        "lastAt": FieldValue.serverTimestamp(),
                      });
                    }
                    await sendNotification(
                      toUid: matchedUid,
                      type: "rp_match",
                      fromUid: me.uid,
                      fromUsername: me.displayName ?? "rebel",
                      fromPhotoUrl: me.photoURL ?? "",
                      body: "matched with you for RP! 🔮",
                    );
                    if (!mounted) return;
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatRoomPage(
                            chatId: chatId,
                            isGroup: false,
                            title: "@$matchedUsername",
                            bgImageUrl: "",
                            otherUserId: matchedUid,
                          ),
                        ));
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGold.withValues(alpha: 0.15),
                    foregroundColor: kGoldLight,
                    side: BorderSide(color: kGold.withValues(alpha: 0.5)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text("Start RP!",
                      style: TextStyle(fontWeight: FontWeight.bold)),
                )),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  Widget _dialogDivider(String label) => Row(children: [
        Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.08))),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(label,
              style: const TextStyle(
                  color: Colors.white38, fontSize: 10, letterSpacing: 1.2)),
        ),
        Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.08))),
      ]);

  Widget _dialogCard(
          {required String icon,
          required String label,
          required String content}) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("$icon $label",
              style: const TextStyle(
                  color: Colors.white38, fontSize: 10, letterSpacing: 1.2)),
          const SizedBox(height: 4),
          Text(content,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 12, height: 1.4)),
        ]),
      );

  void _showNoMatchDialog() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: kDeep,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: kRebel.withValues(alpha: 0.3)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text("🌙", style: TextStyle(fontSize: 40)),
            const SizedBox(height: 12),
            const Text("No Matches Yet~",
                style: TextStyle(
                    color: kGoldLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text(
              "No rebels are online and match your style right now.\nTry broadening your preferences or check back later!",
              textAlign: TextAlign.center,
              style:
                  TextStyle(color: Colors.white38, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  border: Border.all(color: kGold.withValues(alpha: 0.3)),
                  borderRadius: BorderRadius.circular(30),
                  color: kGold.withValues(alpha: 0.08),
                ),
                child: const Center(
                  child: Text("Got it 🌙",
                      style: TextStyle(
                          color: kGoldLight, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: kRebel.withValues(alpha: 0.9),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  // ─────────────────────────────────────────────────────────
  //  BUILD
  // ─────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_ios, size: 16, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
        title: RichText(
            text: const TextSpan(
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          children: [
            TextSpan(text: "Find RP ", style: TextStyle(color: kGoldLight)),
            TextSpan(text: "Match", style: TextStyle(color: kRebelLight)),
          ],
        )),
        actions: const [],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: kGold))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Hero banner ──
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF1A0F2E), Color(0xFF0D0820)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border:
                            Border.all(color: kGold.withValues(alpha: 0.25)),
                      ),
                      child: Row(children: [
                        AnimatedBuilder(
                          animation: _pulse,
                          builder: (_, __) => Text("🔮",
                              style: TextStyle(fontSize: 36, shadows: [
                                Shadow(
                                    color: kRebelLight.withValues(
                                        alpha: 0.3 + _pulse.value * 0.4),
                                    blurRadius: 20)
                              ])),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                            child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Realm Matchmaking",
                                style: TextStyle(
                                    color: kGoldLight,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800)),
                            SizedBox(height: 4),
                            Text(
                                "Match with rebels who are online right now 🌙",
                                style: TextStyle(
                                    color: Colors.white38,
                                    fontSize: 12,
                                    height: 1.4)),
                          ],
                        )),
                      ]),
                    ),

                    const SizedBox(height: 28),

                    // ══════════════════════════════════════════
                    //  SECTION 1 — MATCH PREFERENCES
                    // ══════════════════════════════════════════
                    _sectionHeader("⚙️", "MATCH PREFERENCES"),
                    const SizedBox(height: 14),

                    // ── Content Rating ──
                    _fieldLabel("Content Rating"),
                    const SizedBox(height: 8),
                    Row(children: [
                      _ratingChip(kRatingSFW, Colors.green, "Safe for work"),
                      const SizedBox(width: 10),
                      _ratingChip(kRatingNSFW, Colors.red, "18+ only"),
                    ]),

                    const SizedBox(height: 16),

                    // ── Age filter ──
                    // ── Age filter ──
                    _fieldLabel("Partner Age"),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          "Between ${_ageRange.start.round()} and ${_ageRange.end.round()}",
                          style: const TextStyle(
                              color: kGoldLight,
                              fontSize: 13,
                              fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    RangeSlider(
                      values: _ageRange,
                      min: 18,
                      max: 99,
                      divisions: 81,
                      activeColor: kGold,
                      inactiveColor: Colors.white12,
                      onChanged: (v) => setState(() => _ageRange = v),
                    ),
                    // Replace with:

                    const SizedBox(height: 16),

                    // ── Gender preference ──
                    _fieldLabel("Partner Gender Preference"),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _genderOpts.map((g) {
                        final sel = _partnerGender == g;
                        return GestureDetector(
                          onTap: () => setState(() => _partnerGender = g),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 8),
                            decoration: BoxDecoration(
                              color: sel
                                  ? kGold.withValues(alpha: 0.15)
                                  : Colors.white.withValues(alpha: 0.04),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: sel ? kGold : Colors.white12,
                                  width: sel ? 1.5 : 1),
                            ),
                            child: Text(g,
                                style: TextStyle(
                                    color: sel ? kGoldLight : Colors.white38,
                                    fontSize: 13,
                                    fontWeight: sel
                                        ? FontWeight.w700
                                        : FontWeight.normal)),
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 28),

                    // ══════════════════════════════════════════
                    //  SECTION 2 — RP RESUME
                    // ══════════════════════════════════════════
                    _sectionHeader("📜", "YOUR RP RESUME"),
                    const SizedBox(height: 4),
                    const Text(
                        "This is shown to your match — tell them about yourself as an RP partner.",
                        style: TextStyle(
                            color: Colors.white38, fontSize: 11, height: 1.5)),
                    const SizedBox(height: 14),

                    _fieldLabel("About You as an RP Partner"),
                    const SizedBox(height: 8),
                    _textArea(
                      controller: _bioCtrl,
                      hint:
                          "e.g. \"I'm a literate writer who loves slow burns and detailed world-building...\"",
                      maxLines: 3,
                    ),

                    const SizedBox(height: 14),

                    _fieldLabel("What You're Looking For"),
                    const SizedBox(height: 8),
                    _textArea(
                      controller: _lookingForCtrl,
                      hint:
                          "e.g. \"Looking for a patient writer who enjoys complex characters and dark themes...\"",
                      maxLines: 3,
                    ),

                    const SizedBox(height: 32),
                    if (_bioCtrl.text.trim().isEmpty &&
                        _lookingForCtrl.text.trim().isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: kGold.withValues(alpha: 0.06),
                            borderRadius: BorderRadius.circular(12),
                            border:
                                Border.all(color: kGold.withValues(alpha: 0.2)),
                          ),
                          child: const Row(children: [
                            Text("✨", style: TextStyle(fontSize: 14)),
                            SizedBox(width: 8),
                            Expanded(
                                child: Text(
                              "Fill your RP Resume so your match knows what to expect!",
                              style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 12,
                                  height: 1.4),
                            )),
                          ]),
                        ),
                      ),

                    const SizedBox(height: 32),
                    // ── Find Match button ──
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (_, __) => GestureDetector(
                        onTap: (_searching || _optedOut) ? null : _findMatch,
                        child: Opacity(
                          opacity: _optedOut ? 0.4 : 1.0,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 18),
                            decoration: BoxDecoration(
                              color: kGold.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                  color: kGold.withValues(alpha: 0.3)),
                              boxShadow: [
                                BoxShadow(
                                    color: kGold.withValues(
                                        alpha: 0.12 + _pulse.value * 0.1),
                                    blurRadius: 10 + _pulse.value * 8)
                              ],
                            ),
                            child: Center(
                                child: _searching
                                    ? const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                            SizedBox(
                                                width: 18,
                                                height: 18,
                                                child:
                                                    CircularProgressIndicator(
                                                        color: kGoldLight,
                                                        strokeWidth: 2)),
                                            SizedBox(width: 12),
                                            Text("Searching the realm...",
                                                style: TextStyle(
                                                    color: kGoldLight,
                                                    fontWeight: FontWeight.w800,
                                                    fontSize: 15)),
                                          ])
                                    : const Text("Find My Match ",
                                        style: TextStyle(
                                            color: kGoldLight,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 16,
                                            letterSpacing: 0.5))),
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 12),

                    Center(
                      child: GestureDetector(
                        onTap: () async {
                          final me = FirebaseAuth.instance.currentUser;
                          if (me == null) return;
                          if (_optedOut) {
                            await FirebaseFirestore.instance
                                .collection("users")
                                .doc(me.uid)
                                .update({"rpMatchEnabled": true});
                            setState(() => _optedOut = false);
                            _snack("You're back in matchmaking! 🔮");
                          } else {
                            final confirm = await showDialog<bool>(
                              context: context,
                              builder: (_) => AlertDialog(
                                backgroundColor: kDeep,
                                title: const Text("Opt out?",
                                    style: TextStyle(color: Colors.white)),
                                content: const Text(
                                  "You won't appear in anyone's matches until you re-enable this.",
                                  style: TextStyle(color: Colors.white54),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text("Cancel",
                                        style:
                                            TextStyle(color: Colors.white38)),
                                  ),
                                  TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    child: const Text("Opt Out",
                                        style:
                                            TextStyle(color: Colors.redAccent)),
                                  ),
                                ],
                              ),
                            );
                            if (confirm != true) return;
                            await FirebaseFirestore.instance
                                .collection("users")
                                .doc(me.uid)
                                .update({"rpMatchEnabled": false});
                            setState(() => _optedOut = true);
                            _snack("You've opted out of matchmaking 🌙");
                          }
                        },
                        child: Text(
                          _optedOut
                              ? "Re-enable matchmaking 🔮"
                              : "Opt out of being matched",
                          style: TextStyle(
                            color: _optedOut ? kGoldLight : Colors.white24,
                            fontSize: 12,
                            decoration: TextDecoration.underline,
                            decorationColor:
                                _optedOut ? kGoldLight : Colors.white24,
                          ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 40),
                  ]),
            ),
    );
  }

  // ─── Helpers ───────────────────────────────────────────

  Widget _sectionHeader(String emoji, String label) => Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Text(label,
            style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
                letterSpacing: 2,
                fontWeight: FontWeight.w700)),
        const SizedBox(width: 10),
        Expanded(child: Divider(color: Colors.white.withValues(alpha: 0.07))),
      ]);

  Widget _fieldLabel(String label) => Text(label,
      style: const TextStyle(
          color: Colors.white60, fontSize: 12, fontWeight: FontWeight.w600));

  Widget _ratingChip(String rating, Color color, String sub) {
    final sel = _contentRating == rating;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _contentRating = rating),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: sel
                ? color.withValues(alpha: 0.15)
                : Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: sel ? color : Colors.white12, width: sel ? 1.5 : 1),
          ),
          child: Column(children: [
            Text(rating,
                style: TextStyle(
                    color: sel ? color : Colors.white38,
                    fontWeight: FontWeight.w800,
                    fontSize: 14)),
            const SizedBox(height: 2),
            Text(sub,
                style: const TextStyle(color: Colors.white24, fontSize: 10)),
          ]),
        ),
      ),
    );
  }

  Widget _textArea(
          {required TextEditingController controller,
          required String hint,
          int maxLines = 3}) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          TextField(
            controller: controller,
            maxLines: maxLines,
            maxLength: 200,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(color: Colors.white24, fontSize: 12),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.04),
              contentPadding: const EdgeInsets.all(14),
              counterText: "",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide:
                    BorderSide(color: Colors.white.withValues(alpha: 0.1)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: kGold.withValues(alpha: 0.5)),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "${controller.text.length}/200",
            style: TextStyle(
              color: controller.text.length >= 180
                  ? Colors.redAccent
                  : Colors.white24,
              fontSize: 11,
            ),
          ),
        ],
      );
}
