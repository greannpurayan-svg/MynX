from pathlib import Path
text_path = Path(r'c:\Users\angel\mynx\lib\main.dart')
text = text_path.read_text(encoding='utf-8')
start_marker = 'class RpMatchPage extends StatefulWidget {'
start = text.find(start_marker)
if start == -1:
    raise RuntimeError('start marker not found')
brace = 0
in_string = False
escape = False
end = None
for i in range(start, len(text)):
    c = text[i]
    if c == '\\' and not escape:
        escape = True
        continue
    if c in ('"', "'") and not escape:
        if in_string == c:
            in_string = False
        elif not in_string:
            in_string = c
    if not in_string:
        if c == '{':
            brace += 1
        elif c == '}':
            brace -= 1
            if brace == 0:
                end = i + 1
                break
    escape = False
if end is None:
    raise RuntimeError('matching closing brace not found')
new_block = '''// ═══════════════════════════════════════════════════════════
//  RP MATCH PREFERENCES PAGE  — single "Find My Match" button
// ═══════════════════════════════════════════════════════════
class RpMatchPage extends StatefulWidget {
  const RpMatchPage({super.key});
  @override
  State<RpMatchPage> createState() => _RpMatchPageState();
}

class _RpMatchPageState extends State<RpMatchPage>
    with TickerProviderStateMixin {
  String _litStyle      = "";
  List<String> _genres  = [];
  String _partnerGender = "Any";
  String _ageRange      = "Any";
  bool   _searching     = false;
  bool   _loaded        = false;

  late AnimationController _pulseCtrl;
  late Animation<double>   _pulse;

  static const _litStyles = ["Literate", "Mid-Lit", "Casual"];
  static const _genreList = [
    "Fantasy", "Romance", "Slice of Life", "Action",
    "Adventure", "Horror", "Mystery", "Dark & Dramatic",
    "Sci-Fi", "Comedy", "Historical", "Any",
  ];
  static const _genderOpts   = ["Any", "Male", "Female", "Non-binary", "Other"];
  static const _ageRangeOpts = ["Any", "13-17", "18+"];

  static const _genreColors = {
    "Fantasy":         Color(0xFF8B5CF6),
    "Romance":         Color(0xFFEC4899),
    "Slice of Life":   Color(0xFF10B981),
    "Action":          Color(0xFFEF4444),
    "Adventure":       Color(0xFFF59E0B),
    "Horror":          Color(0xFF6B7280),
    "Mystery":         Color(0xFF3B82F6),
    "Dark & Dramatic": Color(0xFF7C3AED),
    "Sci-Fi":          Color(0xFF06B6D4),
    "Comedy":          Color(0xFFF59E0B),
    "Historical":      Color(0xFFC9A84C),
    "Any":             Color(0xFF888888),
  };

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1800))
      ..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut);
    _loadPrefs();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPrefs() async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    final doc = await FirebaseFirestore.instance
        .collection("users").doc(me.uid).get();
    final d = doc.data() ?? {};
    final prefs = d["rpMatchPrefs"] as Map<String, dynamic>? ?? {};
    setState(() {
      _litStyle      = prefs["litStyle"]      as String? ?? "";
      _genres        = List<String>.from(prefs["genres"] ?? []);
      _partnerGender = prefs["partnerGender"] as String? ?? "Any";
      _ageRange      = prefs["ageRange"]      as String? ?? "Any";
      _loaded        = true;
    });
  }

  // ── Single entry point: saves prefs then searches ──
  Future<void> _findMatch() async {
    if (_litStyle.isEmpty) {
      _snack("Pick your writing style first 🌙");
      return;
    }
    if (_genres.isEmpty) {
      _snack("Pick at least one genre 🌙");
      return;
    }
    setState(() => _searching = true);

    final me = FirebaseAuth.instance.currentUser!;

    // Save prefs + mark active
    await FirebaseFirestore.instance
        .collection("users").doc(me.uid)
        .update({
      "rpMatchPrefs": {
        "litStyle":      _litStyle,
        "genres":        _genres,
        "partnerGender": _partnerGender,
        "ageRange":      _ageRange,
      },
      "lastActiveAt":   FieldValue.serverTimestamp(),
      "rpMatchEnabled": true,
    });

    // Query compatible users active within last 7 days
    final sevenDaysAgo = Timestamp.fromDate(
        DateTime.now().subtract(const Duration(days: 7)));

    final snap = await FirebaseFirestore.instance
        .collection("users")
        .where("rpMatchEnabled", isEqualTo: true)
        .where("lastActiveAt", isGreaterThan: sevenDaysAgo)
        .where("isShadowBanned", isEqualTo: false)
        .get();

    final candidates = snap.docs.where((doc) {
      if (doc.id == me.uid) return false;
      final prefs        = doc.data()["rpMatchPrefs"] as Map<String, dynamic>? ?? {};
      final theirStyle   = prefs["litStyle"]  as String? ?? "";
      final theirGenres  = List<String>.from(prefs["genres"] ?? []);
      final theirGender  = doc.data()["gender"] as String? ?? "";
      final theirAge     = doc.data()["age"]    as int?   ?? 0;

      if (theirStyle != _litStyle) return false;

      final overlap = _genres.any((g) =>
          theirGenres.contains(g) || g == "Any" || theirGenres.contains("Any"));
      if (!overlap) return false;

      if (_partnerGender != "Any" && theirGender != _partnerGender) return false;
      if (_ageRange == "13-17" && theirAge > 17) return false;
      if (_ageRange == "18+" && theirAge < 18) return false;

      return true;
    }).toList();

    setState(() => _searching = false);
    if (!mounted) return;

    if (candidates.isEmpty) {
      _showNoMatchDialog();
      return;
    }

    candidates.shuffle();
    final matched     = candidates.first;
    final matchedData = matched.data();
    _showMatchFoundDialog(
      matchedUid:      matched.id,
      matchedUsername: matchedData["username"] as String? ?? "rebel",
      matchedPhoto:    matchedData["photoUrl"]  as String? ?? "",
      matchedStyle:    (matchedData["rpMatchPrefs"] as Map?)?["litStyle"] as String? ?? "",
      matchedGenres:   List<String>.from(
                           (matchedData["rpMatchPrefs"] as Map?)?["genres"] ?? []),
    );
  }

  void _showMatchFoundDialog({
    required String matchedUid,
    required String matchedUsername,
    required String matchedPhoto,
    required String matchedStyle,
    required List<String> matchedGenres,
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
            border: Border.all(color: kGold.withOpacity(0.4)),
            boxShadow: [BoxShadow(color: kRebel.withOpacity(0.3), blurRadius: 40)],
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1A0F2E), kDeep],
            ),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text("🔮", style: TextStyle(fontSize: 40)),
            const SizedBox(height: 8),
            const Text("Realm Match Found!",
                style: TextStyle(color: kGoldLight,
                    fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            Container(
              width: 72, height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [kGold, kRebel]),
                border: Border.all(color: kGold, width: 2),
              ),
              child: ClipOval(
                child: matchedPhoto.isNotEmpty
                    ? Image.network(matchedPhoto, fit: BoxFit.cover)
                    : Container(color: kSurface,
                        child: const Center(
                            child: Text("🌙", style: TextStyle(fontSize: 28))))),
            ),
            const SizedBox(height: 10),
            Text("@${matchedUsername}",
                style: const TextStyle(color: Colors.white,
                    fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: kRebel.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kRebel.withOpacity(0.4)),
              ),
              child: Text(matchedStyle,
                  style: const TextStyle(color: kRebelLight,
                      fontSize: 12, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 8),
            if (matchedGenres.isNotEmpty)
              Wrap(
                spacing: 6, runSpacing: 6,
                alignment: WrapAlignment.center,
                children: matchedGenres.take(3).map((g) => Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (_genreColors[g] ?? kGold).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                        color: (_genreColors[g] ?? kGold).withOpacity(0.4)),
                  ),
                  child: Text(g,
                      style: TextStyle(
                          color: _genreColors[g] ?? kGoldLight, fontSize: 11)),
                )).toList(),
              ),
            const SizedBox(height: 20),
            const Text(
              "Your writing styles and genres align!\nWant to start a story together?",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white38,
                  side: BorderSide(color: Colors.white.withOpacity(0.1)),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
                child: const Text("Pass"),
              )),
              const SizedBox(width: 12),
              Expanded(child: ElevatedButton(
                onPressed: () async {
                  Navigator.pop(context);
                  final me = FirebaseAuth.instance.currentUser!;
                  final existing = await FirebaseFirestore.instance
                      .collection("dms")
                      .where("members", arrayContains: me.uid)
                      .get();
                  String? chatId;
                  for (final doc in existing.docs) {
                    final members = List[String].from(doc["members"] ?? []);
                    if (members.contains(matchedUid)) {
                      chatId = doc.id;
                      break;
                    }
                  }
                  if (chatId == null) {
                    final ref = await FirebaseFirestore.instance
                        .collection("dms").add({
                      "members":      [me.uid, matchedUid],
                      "memberNames":  {
                        me.uid:     me.displayName ?? "rebel",
                        matchedUid: matchedUsername,
                      },
                      "memberPhotos": {
                        me.uid:     me.photoURL ?? "",
                        matchedUid: matchedPhoto,
                      },
                      "lastMessage": "",
                      "lastAt":      FieldValue.serverTimestamp(),
                    });
                    chatId = ref.id;
                  }
                  await _sendNotification(
                    toUid:        matchedUid,
                    type:         "rp_match",
                    fromUid:      me.uid,
                    fromUsername: me.displayName ?? "rebel",
                    fromPhotoUrl: me.photoURL ?? "",
                    body:         "matched with you for RP! 🔮",
                  );
                  if (!mounted) return;
                  Navigator.push(context, MaterialPageRoute(
                    builder: (_) => ChatRoomPage(
                      chatId:      chatId!,
                      isGroup:     false,
                      title:       "@${matchedUsername}",
                      bgImageUrl:  "",
                      otherUserId: matchedUid,
                    ),
                  ));
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: kGold,
                  foregroundColor: kNight,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30)),
                ),
                child: const Text("Start RP! 🔮",
                    style: TextStyle(fontWeight: FontWeight.bold)),
              )),
            ]),
          ]),
        ),
      ),
    );
  }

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
            border: Border.all(color: kRebel.withOpacity(0.3)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text("🌙", style: TextStyle(fontSize: 40)),
            const SizedBox(height: 12),
            const Text("No Matches Yet~",
                style: TextStyle(color: kGoldLight,
                    fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text(
              "No active rebels match your style right now.\nTry broadening your preferences or check back later!",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white38, fontSize: 13, height: 1.5),
            ),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  border: Border.all(color: kGold.withOpacity(0.3)),
                  borderRadius: BorderRadius.circular(30),
                  color: kGold.withOpacity(0.08),
                ),
                child: const Center(
                  child: Text("Got it 🌙",
                      style: TextStyle(color: kGoldLight,
                          fontWeight: FontWeight.w700)),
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
      backgroundColor: kRebel.withOpacity(0.9),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      // ── No Save button in AppBar anymore ──
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, size: 16, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
        title: RichText(text: const TextSpan(
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          children: [
            TextSpan(text: "Find RP ", style: TextStyle(color: kGoldLight)),
            TextSpan(text: "Match",   style: TextStyle(color: kRebelLight)),
          ],
        )),
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: kGold))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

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
                    border: Border.all(color: kGold.withOpacity(0.25)),
                  ),
                  child: Row(children: [
                    AnimatedBuilder(
                      animation: _pulse,
                      builder: (_, __) => Text("🔮",
                          style: TextStyle(fontSize: 36,
                              shadows: [Shadow(
                                  color: kRebelLight.withOpacity(
                                      0.3 + _pulse.value * 0.4),
                                  blurRadius: 20)])),
                    ),
                    const SizedBox(width: 14),
                    const Expanded(child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Realm Matchmaking",
                            style: TextStyle(color: kGoldLight,
                                fontSize: 16, fontWeight: FontWeight.w800)),
                        SizedBox(height: 4),
                        Text("Set your style & tap Find — preferences save automatically 🌙",
                            style: TextStyle(color: Colors.white38,
                                fontSize: 12, height: 1.4)),
                      ],
                    )),
                  ]),
                ),

                const SizedBox(height: 24),

                // ── Writing style ──
                _sectionLabel("✍️", "YOUR WRITING STYLE"),
                const SizedBox(height: 10),
                ..._litStyles.map((style) {
                  final sel  = _litStyle == style;
                  final desc = style == "Literate"
                      ? "Detailed multi-paragraph posts"
                      : style == "Mid-Lit"
                          ? "A few sentences to a paragraph"
                          : "Short snappy replies";
                  return GestureDetector(
                    onTap: () => setState(() => _litStyle = style),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: sel
                            ? kRebel.withOpacity(0.15)
                            : Colors.white.withOpacity(0.04),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: sel ? kRebelLight : Colors.white12,
                            width: sel ? 1.5 : 1),
                      ),
                      child: Row(children: [
                        Container(
                          width: 20, height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: sel ? kRebel : Colors.transparent,
                            border: Border.all(
                                color: sel ? kRebelLight : Colors.white24,
                                width: 2),
                          ),
                          child: sel
                              ? const Icon(Icons.check, size: 12, color: Colors.white)
                              : null,
                        ),
                        const SizedBox(width: 12),
                        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(style, style: TextStyle(
                              color: sel ? kRebelLight : Colors.white,
                              fontWeight: FontWeight.w700, fontSize: 14)),
                          Text(desc, style: const TextStyle(
                              color: Colors.white38, fontSize: 11)),
                        ]),
                      ]),
                    ),
                  );
                }),

                const SizedBox(height: 20),

                // ── Genres ──
                _sectionLabel("🎭", "YOUR RP GENRES"),
                const SizedBox(height: 4),
                const Text("Pick all that apply",
                    style: TextStyle(color: Colors.white24, fontSize: 11)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8, runSpacing: 8,
                  children: _genreList.map((g) {
                    final sel   = _genres.contains(g);
                    final color = _genreColors[g] ?? kGold;
                    return GestureDetector(
                      onTap: () => setState(() {
                        if (sel) _genres.remove(g);
                        else _genres.add(g);
                      }),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: sel
                              ? color.withOpacity(0.18)
                              : Colors.white.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: sel ? color : Colors.white12,
                              width: sel ? 1.5 : 1),
                        ),
                        child: Text(g,
                            style: TextStyle(
                                color: sel ? color : Colors.white38,
                                fontSize: 13,
                                fontWeight: sel
                                    ? FontWeight.w700
                                    : FontWeight.normal)),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 20),

                // ── Partner gender ──
                _sectionLabel("🌸", "PARTNER GENDER PREFERENCE"),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: _genderOpts.map((g) {
                    final sel = _partnerGender == g;
                    return GestureDetector(
                      onTap: () => setState(() => _partnerGender = g),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: sel
                              ? kGold.withOpacity(0.15)
                              : Colors.white.withOpacity(0.04),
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

                const SizedBox(height: 20),

                // ── Age range ──
                _sectionLabel("🔢", "PARTNER AGE RANGE"),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: _ageRangeOpts.map((a) {
                    final sel = _ageRange == a;
                    return GestureDetector(
                      onTap: () => setState(() => _ageRange = a),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: sel
                              ? kRebel.withOpacity(0.15)
                              : Colors.white.withOpacity(0.04),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: sel ? kRebel : Colors.white12,
                              width: sel ? 1.5 : 1),
                        ),
                        child: Text(a,
                            style: TextStyle(
                                color: sel ? kRebelLight : Colors.white38,
                                fontSize: 13,
                                fontWeight: sel
                                    ? FontWeight.w700
                                    : FontWeight.normal)),
                      ),
                    );
                  }).toList(),
                ),

                const SizedBox(height: 32),

                // ── Single "Find My Match" button ──
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (_, __) => GestureDetector(
                    onTap: _searching ? null : _findMatch,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      decoration: BoxDecoration(
                        gradient: _searching
                            ? null
                            : const LinearGradient(
                                colors: [Color(0xFFB8860B), kGold, kGoldLight]),
                        color: _searching ? kDeep : null,
                        borderRadius: BorderRadius.circular(30),
                        border: _searching
                            ? Border.all(color: kGold.withOpacity(0.3))
                            : null,
                        boxShadow: _searching
                            ? []
                            : [BoxShadow(
                                color: kGold.withOpacity(
                                    0.3 + _pulse.value * 0.25),
                                blurRadius: 16 + _pulse.value * 14)],
                      ),
                      child: Center(
                        child: _searching
                            ? const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 18, height: 18,
                                    child: CircularProgressIndicator(
                                        color: kGold, strokeWidth: 2),
                                  ),
                                  SizedBox(width: 12),
                                  Text("Searching the realm...",
                                      style: TextStyle(color: kGoldLight,
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15)),
                                ])
                            : const Text("Find My Match 🔮",
                                style: TextStyle(
                                    color: kNight,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                    letterSpacing: 0.5)),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 12),

                // Opt out
                Center(
                  child: GestureDetector(
                    onTap: () async {
                      final me = FirebaseAuth.instance.currentUser;
                      if (me == null) return;
                      await FirebaseFirestore.instance
                          .collection("users").doc(me.uid)
                          .update({"rpMatchEnabled": false});
                      _snack("You've opted out of matchmaking 🌙");
                    },
                    child: const Text("Opt out of being matched",
                        style: TextStyle(
                            color: Colors.white24,
                            fontSize: 12,
                            decoration: TextDecoration.underline,
                            decorationColor: Colors.white24)),
                  ),
                ),

                const SizedBox(height: 40),
              ]),
            ),
    );
  }

  Widget _sectionLabel(String emoji, String label) => Row(children: [
    Text(emoji, style: const TextStyle(fontSize: 16)),
    const SizedBox(width: 8),
    Text(label, style: const TextStyle(
        color: Colors.white38, fontSize: 11, letterSpacing: 2)),
  ]);
}
'''
updated = text[:start] + new_block + text[end:]
text_path.write_text(updated, encoding='utf-8')
print('Replaced RpMatchPage class successfully')
'@ | python