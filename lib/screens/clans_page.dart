import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math' as math;
import '../constants.dart';
import '../helpers/snack_helpers.dart';

// ═══════════════════════════════════════════════════════════
//  CLANS PAGE  — scroll banner gacha swipe
// ═══════════════════════════════════════════════════════════
class ClansPage extends StatefulWidget {
  const ClansPage({super.key});
  @override
  State<ClansPage> createState() => _ClansPageState();
}

class _ClansPageState extends State<ClansPage> {
  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return const SizedBox();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(me.uid)
          .snapshots(),
      builder: (_, userSnap) {
        final userData = userSnap.data?.data();
        final myClanId = userData?['clanId'] as String?;

        if (myClanId != null) {
          return _MyClanView(clanId: myClanId);
        }
        return _ClanBrowseView();
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  BROWSE VIEW  — swipe through scroll banners
// ═══════════════════════════════════════════════════════════
class _ClanBrowseView extends StatefulWidget {
  @override
  State<_ClanBrowseView> createState() => _ClanBrowseViewState();
}

class _ClanBrowseViewState extends State<_ClanBrowseView>
    with SingleTickerProviderStateMixin {
  late PageController _pageCtrl;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(viewportFraction: 0.62);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('clans')
          .orderBy('resonance', descending: true)
          .limit(30)
          .snapshots(),
      builder: (_, snap) {
        final docs = snap.data?.docs ?? [];

        return Column(children: [
          // ── Header ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text("⚔️  MynX Clans",
                      style: TextStyle(
                          color: kGoldLight,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5)),
                  Text("Find your crew",
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.35),
                          fontSize: 11)),
                ]),
                GestureDetector(
                  onTap: () => _showCreateClanSheet(context),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                          colors: [Color(0xFFB8860B), kGold, kGoldLight]),
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                            color: kGold.withValues(alpha: 0.35),
                            blurRadius: 12)
                      ],
                    ),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Text("⚔️", style: TextStyle(fontSize: 12)),
                      SizedBox(width: 5),
                      Text("Create",
                          style: TextStyle(
                              color: kNight,
                              fontSize: 12,
                              fontWeight: FontWeight.w800)),
                    ]),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (docs.isEmpty) ...[
            Expanded(
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text("⚔️", style: TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  const Text("No clans yet",
                      style: TextStyle(
                          color: kGoldLight,
                          fontSize: 17,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  const Text("Be the first to raise a banner! ✨",
                      style: TextStyle(color: Colors.white38, fontSize: 13)),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () => _showCreateClanSheet(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [Color(0xFFB8860B), kGold, kGoldLight]),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text("Found a Clan ⚔️",
                          style: TextStyle(
                              color: kNight,
                              fontWeight: FontWeight.w800,
                              fontSize: 14)),
                    ),
                  ),
                ]),
              ),
            ),
          ] else ...[
            // ── Scroll banner swipe ──
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                onPageChanged: (i) => setState(() => _currentIndex = i),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final distance = (i - _currentIndex).abs();
                  final scale = distance == 0 ? 1.0 : 0.82;
                  final opacity = distance == 0 ? 1.0 : 0.38;
                  return AnimatedScale(
                    scale: scale,
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOut,
                    child: AnimatedOpacity(
                      opacity: opacity,
                      duration: const Duration(milliseconds: 300),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: _ClanScrollBanner(
                          doc: docs[i],
                          isCenter: distance == 0,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            // ── Dot indicator ──
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                docs.length.clamp(0, 8),
                (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  width: i == _currentIndex ? 18 : 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: i == _currentIndex
                        ? kGold
                        : Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ]);
      },
    );
  }

  void _showCreateClanSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreateClanSheet(),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  CLAN SCROLL BANNER  — the rolled flag card
// ═══════════════════════════════════════════════════════════
class _ClanScrollBanner extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final bool isCenter;
  const _ClanScrollBanner({required this.doc, required this.isCenter});
  @override
  State<_ClanScrollBanner> createState() => _ClanScrollBannerState();
}

class _ClanScrollBannerState extends State<_ClanScrollBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _unrollCtrl;
  late Animation<double> _unrollAnim;
  bool _isUnrolled = false;
  bool _joining = false;

  @override
  void initState() {
    super.initState();
    _unrollCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 700));
    _unrollAnim =
        CurvedAnimation(parent: _unrollCtrl, curve: Curves.easeInOutCubic);
  }

  @override
  void dispose() {
    _unrollCtrl.dispose();
    super.dispose();
  }

  void _onTap() {
    if (!widget.isCenter) return;
    if (!_isUnrolled) {
      setState(() => _isUnrolled = true);
      _unrollCtrl.forward();
    } else {
      _unrollCtrl.reverse().then((_) {
        if (mounted) setState(() => _isUnrolled = false);
      });
    }
  }

  @override
  void didUpdateWidget(_ClanScrollBanner old) {
    super.didUpdateWidget(old);
    if (!widget.isCenter && _isUnrolled) {
      _unrollCtrl.reverse().then((_) {
        if (mounted) setState(() => _isUnrolled = false);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.doc.data();
    final name = d['name'] as String? ?? 'Unknown';
    final emblemEmoji = d['emblemEmoji'] as String? ?? '⚔️';
    final colorHex = d['colorHex'] as int? ?? 0xFF7C3AED;
    final resonance = d['resonance'] as int? ?? 0;
    final memberCount = d['memberCount'] as int? ?? 0;
    final petLvReq = d['petLvRequired'] as int? ?? 0;
    final tagline = d['tagline'] as String? ?? '';
    final clanColor = Color(colorHex);

    return GestureDetector(
      onTap: _onTap,
      child: AnimatedBuilder(
        animation: _unrollAnim,
        builder: (_, __) {
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // ── Rod ──
              _ClanRod(color: clanColor),
              // ── Banner body ──
              Expanded(
                child: CustomPaint(
                  painter: _ScrollBannerPainter(
                      color: clanColor, unroll: _unrollAnim.value),
                  child: ClipPath(
                    clipper: _ScrollClipper(unroll: _unrollAnim.value),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            clanColor.withValues(alpha: 0.95),
                            Color.lerp(clanColor, Colors.black, 0.35)!
                                .withValues(alpha: 0.98),
                          ],
                        ),
                      ),
                      child: Stack(children: [
                        // ── Texture overlay ──
                        Positioned.fill(
                          child: CustomPaint(
                              painter: _BannerTexturePainter(color: clanColor)),
                        ),

                        // ── Rolled top (always visible) ──
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: _RolledTop(color: clanColor),
                        ),

                        // ── ROLLED state: Emblem only ──
                        if (_unrollAnim.value < 0.5)
                          Opacity(
                            opacity: (1.0 - _unrollAnim.value * 2).clamp(0, 1),
                            child: Padding(
                              padding: const EdgeInsets.only(top: 56),
                              child: Center(
                                child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _ClanEmblem(
                                          emoji: emblemEmoji,
                                          color: clanColor,
                                          size: 90),
                                      const SizedBox(height: 14),
                                      Text(name,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                              color:
                                                  clanColor.computeLuminance() >
                                                          0.4
                                                      ? Colors.black87
                                                      : Colors.white,
                                              fontSize: 22,
                                              fontWeight: FontWeight.w900,
                                              letterSpacing: 0.5,
                                              shadows: const [
                                                Shadow(
                                                    color: Colors.black38,
                                                    blurRadius: 8)
                                              ])),
                                      const SizedBox(height: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: Colors.black26,
                                          borderRadius:
                                              BorderRadius.circular(20),
                                          border:
                                              Border.all(color: Colors.white24),
                                        ),
                                        child: const Text("TAP TO REVEAL",
                                            style: TextStyle(
                                                color: Colors.white70,
                                                fontSize: 9,
                                                letterSpacing: 2,
                                                fontWeight: FontWeight.w700)),
                                      ),
                                    ]),
                              ),
                            ),
                          ),

                        // ── UNROLLED state: Full info ──
                        if (_unrollAnim.value > 0.3)
                          Opacity(
                            opacity:
                                ((_unrollAnim.value - 0.3) / 0.7).clamp(0, 1),
                            child: Padding(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 60, 20, 20),
                              child: Column(children: [
                                // ── Title with flowers ──
                                Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text("🌸",
                                          style: const TextStyle(fontSize: 14)),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(name,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                                color: clanColor
                                                            .computeLuminance() >
                                                        0.4
                                                    ? Colors.black87
                                                    : Colors.white,
                                                fontSize: 20,
                                                fontWeight: FontWeight.w900,
                                                letterSpacing: 0.3,
                                                shadows: const [
                                                  Shadow(
                                                      color: Colors.black38,
                                                      blurRadius: 8)
                                                ])),
                                      ),
                                      const SizedBox(width: 6),
                                      Text("🌸",
                                          style: const TextStyle(fontSize: 14)),
                                    ]),
                                const SizedBox(height: 10),

                                // ── Gold divider ──
                                Container(
                                    height: 1,
                                    decoration: const BoxDecoration(
                                        gradient: LinearGradient(colors: [
                                      Colors.transparent,
                                      Color(0xFFD4AF37),
                                      Colors.transparent
                                    ]))),
                                const SizedBox(height: 14),

                                // ── Emblem ──
                                _ClanEmblem(
                                    emoji: emblemEmoji,
                                    color: clanColor,
                                    size: 72),
                                const SizedBox(height: 14),

                                // ── Stats ──
                                _statRow(
                                    "✦", "Resonance", resonance.toString()),
                                const SizedBox(height: 8),
                                _statRow(
                                    "🌸", "Members", "$memberCount Members"),
                                const SizedBox(height: 8),
                                _statRow("🐾", "Pet Lv. Required",
                                    "Lv. $petLvReq Required"),

                                if (tagline.isNotEmpty) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                      height: 0.5,
                                      decoration: const BoxDecoration(
                                          gradient: LinearGradient(colors: [
                                        Colors.transparent,
                                        Color(0xFFD4AF37),
                                        Colors.transparent
                                      ]))),
                                  const SizedBox(height: 10),
                                  Text('"$tagline"',
                                      textAlign: TextAlign.center,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 11,
                                          fontStyle: FontStyle.italic,
                                          height: 1.5)),
                                ],

                                const SizedBox(height: 14),
                                Container(
                                    height: 0.5,
                                    decoration: const BoxDecoration(
                                        gradient: LinearGradient(colors: [
                                      Colors.transparent,
                                      Color(0xFFD4AF37),
                                      Colors.transparent
                                    ]))),
                                const SizedBox(height: 14),

                                // ── Join button ──
                                GestureDetector(
                                  onTap: _joining
                                      ? null
                                      : () => _joinClan(context),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 32, vertical: 12),
                                    decoration: BoxDecoration(
                                      gradient: const LinearGradient(colors: [
                                        Color(0xFF8B6914),
                                        Color(0xFFD4AF37),
                                        Color(0xFFEDD97A),
                                      ]),
                                      borderRadius: BorderRadius.circular(4),
                                      border: Border.all(
                                          color: const Color(0xFFD4AF37),
                                          width: 1.5),
                                      boxShadow: [
                                        BoxShadow(
                                            color: const Color(0xFFD4AF37)
                                                .withValues(alpha: 0.4),
                                            blurRadius: 12)
                                      ],
                                    ),
                                    child: _joining
                                        ? const SizedBox(
                                            width: 16,
                                            height: 16,
                                            child: CircularProgressIndicator(
                                                color: kNight, strokeWidth: 2))
                                        : const Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                                Text("◇",
                                                    style: TextStyle(
                                                        color: kNight,
                                                        fontSize: 11)),
                                                SizedBox(width: 8),
                                                Text("Join",
                                                    style: TextStyle(
                                                        color: kNight,
                                                        fontSize: 15,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        letterSpacing: 1.5)),
                                                SizedBox(width: 8),
                                                Text("◇",
                                                    style: TextStyle(
                                                        color: kNight,
                                                        fontSize: 11)),
                                              ]),
                                  ),
                                ),
                              ]),
                            ),
                          ),

                        // ── Bottom pointed tip ──
                        Positioned(
                          bottom: 0,
                          left: 0,
                          right: 0,
                          child: CustomPaint(
                            painter: _BottomTipPainter(color: clanColor),
                            size: const Size(double.infinity, 48),
                          ),
                        ),

                        // ── Gold border overlay ──
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _GoldBorderPainter(
                                unroll: _unrollAnim.value, color: clanColor),
                          ),
                        ),
                      ]),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _statRow(String icon, String label, String value) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(8),
          border:
              Border.all(color: const Color(0xFFD4AF37).withValues(alpha: 0.3)),
        ),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(value,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        ]),
      );

  Future<void> _joinClan(BuildContext context) async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;

    // Check if already in a clan
    final userDoc =
        await FirebaseFirestore.instance.collection('users').doc(me.uid).get();
    if ((userDoc.data()?['clanId'] as String?) != null) {
      if (context.mounted)
        showRealmSnack(context, "You're already in a clan 🌙");
      return;
    }

    setState(() => _joining = true);

    final batch = FirebaseFirestore.instance.batch();
    final clanRef =
        FirebaseFirestore.instance.collection('clans').doc(widget.doc.id);
    final userRef = FirebaseFirestore.instance.collection('users').doc(me.uid);

    batch.update(clanRef, {
      'memberCount': FieldValue.increment(1),
      'members': FieldValue.arrayUnion([me.uid]),
    });
    batch.update(userRef, {'clanId': widget.doc.id});

    await batch.commit();

    if (mounted) setState(() => _joining = false);
    if (context.mounted)
      showRealmSnack(context,
          'Welcome to ${widget.doc.data()['name'] ?? 'the clan'}! ⚔️✨');
  }
}

// ═══════════════════════════════════════════════════════════
//  MY CLAN VIEW  — when user is already in a clan
// ═══════════════════════════════════════════════════════════
class _MyClanView extends StatefulWidget {
  final String clanId;
  const _MyClanView({required this.clanId});
  @override
  State<_MyClanView> createState() => _MyClanViewState();
}

class _MyClanViewState extends State<_MyClanView> {
  bool _leaving = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('clans')
          .doc(widget.clanId)
          .snapshots(),
      builder: (_, snap) {
        final d = snap.data?.data();
        if (d == null) return const SizedBox();

        final name = d['name'] as String? ?? 'Unknown';
        final emblemEmoji = d['emblemEmoji'] as String? ?? '⚔️';
        final colorHex = d['colorHex'] as int? ?? 0xFF7C3AED;
        final resonance = d['resonance'] as int? ?? 0;
        final memberCount = d['memberCount'] as int? ?? 0;
        final petLvReq = d['petLvRequired'] as int? ?? 0;
        final tagline = d['tagline'] as String? ?? '';
        final announcement = d['announcement'] as String? ?? '';
        final clanColor = Color(colorHex);
        final me = FirebaseAuth.instance.currentUser;
        final isLeader = d['leaderId'] == me?.uid;

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Banner card ──
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    clanColor.withValues(alpha: 0.3),
                    clanColor.withValues(alpha: 0.08),
                  ],
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                    color: clanColor.withValues(alpha: 0.5), width: 1.5),
                boxShadow: [
                  BoxShadow(
                      color: clanColor.withValues(alpha: 0.25),
                      blurRadius: 24,
                      spreadRadius: 2)
                ],
              ),
              child: Column(children: [
                if (isLeader)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: kGold.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: kGold.withValues(alpha: 0.4)),
                    ),
                    child: const Row(mainAxisSize: MainAxisSize.min, children: [
                      Text("👑", style: TextStyle(fontSize: 10)),
                      SizedBox(width: 5),
                      Text("CLAN LEADER",
                          style: TextStyle(
                              color: kGoldLight,
                              fontSize: 9,
                              letterSpacing: 2,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ),
                _ClanEmblem(emoji: emblemEmoji, color: clanColor, size: 80),
                const SizedBox(height: 12),
                Text(name,
                    style: const TextStyle(
                        color: kGoldLight,
                        fontSize: 26,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5,
                        shadows: [Shadow(color: kGold, blurRadius: 20)])),
                if (tagline.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('"$tagline"',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white38,
                          fontSize: 12,
                          fontStyle: FontStyle.italic)),
                ],
                const SizedBox(height: 18),
                Container(
                    height: 0.5,
                    decoration: BoxDecoration(
                        gradient: LinearGradient(colors: [
                      Colors.transparent,
                      clanColor.withValues(alpha: 0.6),
                      Colors.transparent
                    ]))),
                const SizedBox(height: 18),

                // ── Stats row ──
                Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _statCell("✦", "$resonance", "Resonance"),
                      _vDivider(),
                      _statCell("🌸", "$memberCount", "Members"),
                      _vDivider(),
                      _statCell("🐾", "Lv.$petLvReq", "Min Pet"),
                    ]),
              ]),
            ),
            const SizedBox(height: 16),

            // ── Announcement ──
            if (announcement.isNotEmpty) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kGold.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kGold.withValues(alpha: 0.2)),
                ),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text("📢  ANNOUNCEMENT",
                          style: TextStyle(
                              color: kGoldLight,
                              fontSize: 9,
                              letterSpacing: 2.5,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 8),
                      Text(announcement,
                          style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                              height: 1.6)),
                    ]),
              ),
              const SizedBox(height: 16),
            ],

            // ── Members list ──
            const Text("⚔️  MEMBERS",
                style: TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .where('clanId', isEqualTo: widget.clanId)
                  .limit(20)
                  .snapshots(),
              builder: (_, mSnap) {
                final members = mSnap.data?.docs ?? [];
                return Column(
                  children: members.map((m) {
                    final md = m.data();
                    final uname = md['username'] as String? ?? 'rebel';
                    final photo = md['photoUrl'] as String?;
                    final isML = d['leaderId'] == m.id;
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: isML
                                ? kGold.withValues(alpha: 0.3)
                                : Colors.white.withValues(alpha: 0.07)),
                      ),
                      child: Row(children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(colors: [
                                clanColor.withValues(alpha: 0.5),
                                kGold.withValues(alpha: 0.4)
                              ])),
                          child: photo != null
                              ? ClipOval(
                                  child:
                                      Image.network(photo, fit: BoxFit.cover))
                              : const Center(
                                  child: Text("🌙",
                                      style: TextStyle(fontSize: 16))),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text("@$uname",
                              style: const TextStyle(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                        ),
                        if (isML)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: kGold.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: kGold.withValues(alpha: 0.4)),
                            ),
                            child: const Text("👑 LEADER",
                                style: TextStyle(
                                    color: kGoldLight,
                                    fontSize: 9,
                                    fontWeight: FontWeight.w700)),
                          ),
                      ]),
                    );
                  }).toList(),
                );
              },
            ),

            const SizedBox(height: 20),

            // ── Leader actions ──
            if (isLeader) ...[
              GestureDetector(
                onTap: () => _showEditSheet(context, d),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  decoration: BoxDecoration(
                    color: kGold.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: kGold.withValues(alpha: 0.35)),
                  ),
                  child: const Center(
                      child: Text("✏️  Edit Clan",
                          style: TextStyle(
                              color: kGoldLight,
                              fontWeight: FontWeight.w700,
                              fontSize: 14))),
                ),
              ),
              const SizedBox(height: 10),
            ],

            // ── Leave button ──
            GestureDetector(
              onTap: _leaving ? null : () => _leaveClan(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 13),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.25)),
                ),
                child: Center(
                    child: _leaving
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                                color: Colors.redAccent, strokeWidth: 2))
                        : const Text("🚪  Leave Clan",
                            style: TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w700,
                                fontSize: 14))),
              ),
            ),
          ]),
        );
      },
    );
  }

  Widget _statCell(String icon, String value, String label) => Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: kGoldLight,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
          Text(label,
              style: const TextStyle(color: Colors.white38, fontSize: 10)),
        ],
      );

  Widget _vDivider() => Container(
      width: 0.5, height: 40, color: Colors.white.withValues(alpha: 0.1));

  void _showEditSheet(BuildContext context, Map<String, dynamic> clanData) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EditClanSheet(clanId: widget.clanId, data: clanData),
    );
  }

  Future<void> _leaveClan(BuildContext context) async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;

    final snap = await FirebaseFirestore.instance
        .collection('clans')
        .doc(widget.clanId)
        .get();
    final d = snap.data();
    if (d == null) return;

    // Leader can't leave if there are other members
    if (d['leaderId'] == me.uid) {
      final members = List<String>.from(d['members'] ?? []);
      if (members.length > 1) {
        if (context.mounted)
          showRealmSnack(context, "Transfer leadership before leaving 🌙");
        return;
      }
    }

    final confirm = await showDialog<bool>(
        context: context,
        builder: (_) => _ConfirmDialog(
            title: "Leave clan?",
            body: "You can join another clan after this 🌙",
            confirmLabel: "Leave",
            confirmColor: Colors.redAccent));
    if (confirm != true) return;

    setState(() => _leaving = true);

    final batch = FirebaseFirestore.instance.batch();
    final clanRef =
        FirebaseFirestore.instance.collection('clans').doc(widget.clanId);
    final userRef = FirebaseFirestore.instance.collection('users').doc(me.uid);

    final members = List<String>.from(d['members'] ?? []);
    if (members.length <= 1) {
      // Last member — dissolve the clan
      batch.delete(clanRef);
    } else {
      batch.update(clanRef, {
        'memberCount': FieldValue.increment(-1),
        'members': FieldValue.arrayRemove([me.uid]),
      });
    }
    batch.update(userRef, {'clanId': FieldValue.delete()});

    await batch.commit();
    if (mounted) setState(() => _leaving = false);
    if (context.mounted) showRealmSnack(context, "You've left the clan 🌙");
  }
}

// ═══════════════════════════════════════════════════════════
//  CREATE CLAN SHEET
// ═══════════════════════════════════════════════════════════
class _CreateClanSheet extends StatefulWidget {
  const _CreateClanSheet();
  @override
  State<_CreateClanSheet> createState() => _CreateClanSheetState();
}

class _CreateClanSheetState extends State<_CreateClanSheet> {
  final _nameCtrl = TextEditingController();
  final _taglineCtrl = TextEditingController();
  String _emblemEmoji = '⚔️';
  int _colorHex = 0xFF7C3AED;
  int _petLvReq = 0;
  bool _saving = false;

  static const _emojiOptions = [
    '⚔️',
    '🌸',
    '🐉',
    '🌙',
    '🔮',
    '🦋',
    '🌿',
    '🔥',
    '❄️',
    '🌊',
    '⚡',
    '🎭',
    '🗡️',
    '🛡️',
    '🌺',
    '🐺',
  ];
  static const _colorOptions = [
    0xFF7C3AED, // Purple
    0xFFB8860B, // Gold
    0xFFDC143C, // Crimson
    0xFF006994, // Ocean
    0xFF228B22, // Forest
    0xFFFF69B4, // Pink
    0xFF8B4513, // Brown
    0xFF2F4F4F, // Dark teal
  ];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _taglineCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;

    // Check if already in a clan
    final userDoc =
        await FirebaseFirestore.instance.collection('users').doc(me.uid).get();
    if ((userDoc.data()?['clanId'] as String?) != null) {
      if (context.mounted)
        showRealmSnack(context, "Leave your current clan first 🌙");
      return;
    }

    setState(() => _saving = true);

    final clanRef = FirebaseFirestore.instance.collection('clans').doc();
    final batch = FirebaseFirestore.instance.batch();

    batch.set(clanRef, {
      'name': name,
      'tagline': _taglineCtrl.text.trim(),
      'emblemEmoji': _emblemEmoji,
      'colorHex': _colorHex,
      'leaderId': me.uid,
      'leaderUsername': me.displayName ?? 'rebel',
      'members': [me.uid],
      'memberCount': 1,
      'petLvRequired': _petLvReq,
      'resonance': 0,
      'announcement': '',
      'createdAt': FieldValue.serverTimestamp(),
    });

    batch.update(FirebaseFirestore.instance.collection('users').doc(me.uid),
        {'clanId': clanRef.id});

    await batch.commit();

    if (mounted) setState(() => _saving = false);
    if (context.mounted) {
      Navigator.pop(context);
      showRealmSnack(context, 'Clan "$name" founded! ⚔️✨');
    }
  }

  @override
  Widget build(BuildContext context) {
    final clanColor = Color(_colorHex);
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            const Text("⚔️  Found a Clan",
                style: TextStyle(
                    color: kGoldLight,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text("You may only be in one clan at a time",
                style: TextStyle(color: Colors.white38, fontSize: 11)),
            const SizedBox(height: 20),

            // ── Preview emblem ──
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [
                  clanColor.withValues(alpha: 0.6),
                  clanColor.withValues(alpha: 0.2),
                ]),
                border: Border.all(
                    color: clanColor.withValues(alpha: 0.7), width: 2),
                boxShadow: [
                  BoxShadow(
                      color: clanColor.withValues(alpha: 0.4), blurRadius: 20)
                ],
              ),
              child: Center(
                  child:
                      Text(_emblemEmoji, style: const TextStyle(fontSize: 36))),
            ),
            const SizedBox(height: 16),

            // ── Name field ──
            _field(_nameCtrl, "Clan name *", maxLines: 1, maxLength: 24),
            const SizedBox(height: 10),
            _field(_taglineCtrl, "Tagline / motto (optional)",
                maxLines: 1, maxLength: 60),
            const SizedBox(height: 16),

            // ── Emblem picker ──
            _sectionLabel("Choose Emblem"),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _emojiOptions.map((e) {
                final isSelected = _emblemEmoji == e;
                return GestureDetector(
                  onTap: () => setState(() => _emblemEmoji = e),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSelected
                          ? clanColor.withValues(alpha: 0.25)
                          : Colors.white.withValues(alpha: 0.05),
                      border: Border.all(
                          color: isSelected
                              ? clanColor.withValues(alpha: 0.8)
                              : Colors.white12,
                          width: isSelected ? 2 : 1),
                    ),
                    child: Center(
                        child: Text(e, style: const TextStyle(fontSize: 20))),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // ── Color picker ──
            _sectionLabel("Banner Color"),
            const SizedBox(height: 8),
            Row(
              children: _colorOptions.map((c) {
                final isSelected = _colorHex == c;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _colorHex = c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 32,
                      decoration: BoxDecoration(
                        color: Color(c),
                        borderRadius: BorderRadius.circular(8),
                        border: isSelected
                            ? Border.all(color: Colors.white, width: 2)
                            : null,
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                    color: Color(c).withValues(alpha: 0.5),
                                    blurRadius: 8)
                              ]
                            : [],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            // ── Pet level requirement ──
            _sectionLabel("Min Pet Level Required"),
            const SizedBox(height: 8),
            Row(children: [
              GestureDetector(
                onTap: () =>
                    setState(() => _petLvReq = math.max(0, _petLvReq - 5)),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: const Center(
                      child: Text("−",
                          style: TextStyle(
                              color: Colors.white70,
                              fontSize: 20,
                              fontWeight: FontWeight.w300))),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text("Level $_petLvReq",
                      style: const TextStyle(
                          color: kGoldLight,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                ),
              ),
              GestureDetector(
                onTap: () =>
                    setState(() => _petLvReq = math.min(100, _petLvReq + 5)),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: kGold.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: kGold.withValues(alpha: 0.3)),
                  ),
                  child: const Center(
                      child: Text("+",
                          style: TextStyle(
                              color: kGoldLight,
                              fontSize: 20,
                              fontWeight: FontWeight.w300))),
                ),
              ),
            ]),
            const SizedBox(height: 20),

            // ── Submit ──
            GestureDetector(
              onTap:
                  (_saving || _nameCtrl.text.trim().isEmpty) ? null : _create,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: _nameCtrl.text.trim().isNotEmpty
                      ? const LinearGradient(
                          colors: [Color(0xFFB8860B), kGold, kGoldLight])
                      : null,
                  color: _nameCtrl.text.trim().isEmpty
                      ? Colors.white.withValues(alpha: 0.06)
                      : null,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: _nameCtrl.text.trim().isNotEmpty
                      ? [
                          BoxShadow(
                              color: kGold.withValues(alpha: 0.35),
                              blurRadius: 16)
                        ]
                      : [],
                ),
                child: Center(
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: kNight, strokeWidth: 2))
                        : Text(
                            _nameCtrl.text.trim().isEmpty
                                ? "Add a clan name first"
                                : "Found Clan ⚔️",
                            style: TextStyle(
                                color: _nameCtrl.text.trim().isNotEmpty
                                    ? kNight
                                    : Colors.white24,
                                fontWeight: FontWeight.w800,
                                fontSize: 14))),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) => Align(
      alignment: Alignment.centerLeft,
      child: Text(label.toUpperCase(),
          style: const TextStyle(
              color: Colors.white38,
              fontSize: 9,
              letterSpacing: 2,
              fontWeight: FontWeight.w600)));

  Widget _field(TextEditingController ctrl, String hint,
          {int maxLines = 1, int? maxLength}) =>
      StatefulBuilder(
        builder: (_, setI) => TextField(
          controller: ctrl,
          maxLines: maxLines,
          maxLength: maxLength,
          onChanged: (_) => setI(() {}),
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25)),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.04),
            counterStyle: const TextStyle(color: Colors.white24, fontSize: 9),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: kRebel.withValues(alpha: 0.25))),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: kRebel)),
          ),
        ),
      );
}

// ═══════════════════════════════════════════════════════════
//  EDIT CLAN SHEET  (leader only)
// ═══════════════════════════════════════════════════════════
class _EditClanSheet extends StatefulWidget {
  final String clanId;
  final Map<String, dynamic> data;
  const _EditClanSheet({required this.clanId, required this.data});
  @override
  State<_EditClanSheet> createState() => _EditClanSheetState();
}

class _EditClanSheetState extends State<_EditClanSheet> {
  late final TextEditingController _taglineCtrl, _announcementCtrl;
  late String _emblemEmoji;
  late int _colorHex;
  late int _petLvReq;
  bool _saving = false;

  static const _emojiOptions = [
    '⚔️',
    '🌸',
    '🐉',
    '🌙',
    '🔮',
    '🦋',
    '🌿',
    '🔥',
    '❄️',
    '🌊',
    '⚡',
    '🎭',
    '🗡️',
    '🛡️',
    '🌺',
    '🐺',
  ];
  static const _colorOptions = [
    0xFF7C3AED,
    0xFFB8860B,
    0xFFDC143C,
    0xFF006994,
    0xFF228B22,
    0xFFFF69B4,
    0xFF8B4513,
    0xFF2F4F4F,
  ];

  @override
  void initState() {
    super.initState();
    _taglineCtrl = TextEditingController(text: widget.data['tagline'] ?? '');
    _announcementCtrl =
        TextEditingController(text: widget.data['announcement'] ?? '');
    _emblemEmoji = widget.data['emblemEmoji'] as String? ?? '⚔️';
    _colorHex = widget.data['colorHex'] as int? ?? 0xFF7C3AED;
    _petLvReq = widget.data['petLvRequired'] as int? ?? 0;
  }

  @override
  void dispose() {
    _taglineCtrl.dispose();
    _announcementCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await FirebaseFirestore.instance
        .collection('clans')
        .doc(widget.clanId)
        .update({
      'tagline': _taglineCtrl.text.trim(),
      'announcement': _announcementCtrl.text.trim(),
      'emblemEmoji': _emblemEmoji,
      'colorHex': _colorHex,
      'petLvRequired': _petLvReq,
    });
    if (mounted) {
      setState(() => _saving = false);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final clanColor = Color(_colorHex);
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            const Text("✏️  Edit Clan",
                style: TextStyle(
                    color: kGoldLight,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            _field(_taglineCtrl, "Tagline / motto", maxLines: 1),
            const SizedBox(height: 10),
            _field(_announcementCtrl, "Announcement for members...",
                maxLines: 3),
            const SizedBox(height: 16),
            _sectionLabel("Emblem"),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _emojiOptions.map((e) {
                final isSel = _emblemEmoji == e;
                return GestureDetector(
                  onTap: () => setState(() => _emblemEmoji = e),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isSel
                          ? clanColor.withValues(alpha: 0.25)
                          : Colors.white.withValues(alpha: 0.05),
                      border: Border.all(
                          color: isSel
                              ? clanColor.withValues(alpha: 0.8)
                              : Colors.white12,
                          width: isSel ? 2 : 1),
                    ),
                    child: Center(
                        child: Text(e, style: const TextStyle(fontSize: 20))),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            _sectionLabel("Banner Color"),
            const SizedBox(height: 8),
            Row(
              children: _colorOptions.map((c) {
                final isSel = _colorHex == c;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _colorHex = c),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      height: 32,
                      decoration: BoxDecoration(
                        color: Color(c),
                        borderRadius: BorderRadius.circular(8),
                        border: isSel
                            ? Border.all(color: Colors.white, width: 2)
                            : null,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            _sectionLabel("Min Pet Level"),
            const SizedBox(height: 8),
            Row(children: [
              GestureDetector(
                onTap: () =>
                    setState(() => _petLvReq = math.max(0, _petLvReq - 5)),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12)),
                  child: const Center(
                      child: Text("−",
                          style:
                              TextStyle(color: Colors.white70, fontSize: 20))),
                ),
              ),
              Expanded(
                child: Center(
                  child: Text("Level $_petLvReq",
                      style: const TextStyle(
                          color: kGoldLight,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                ),
              ),
              GestureDetector(
                onTap: () =>
                    setState(() => _petLvReq = math.min(100, _petLvReq + 5)),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: kGold.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: kGold.withValues(alpha: 0.3))),
                  child: const Center(
                      child: Text("+",
                          style: TextStyle(color: kGoldLight, fontSize: 20))),
                ),
              ),
            ]),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: _saving ? null : _save,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                    gradient: const LinearGradient(
                        colors: [Color(0xFFB8860B), kGold, kGoldLight]),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                          color: kGold.withValues(alpha: 0.35), blurRadius: 16)
                    ]),
                child: Center(
                    child: _saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: kNight, strokeWidth: 2))
                        : const Text("Save Changes ✨",
                            style: TextStyle(
                                color: kNight,
                                fontWeight: FontWeight.w800,
                                fontSize: 14))),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) => Align(
      alignment: Alignment.centerLeft,
      child: Text(label.toUpperCase(),
          style: const TextStyle(
              color: Colors.white38,
              fontSize: 9,
              letterSpacing: 2,
              fontWeight: FontWeight.w600)));

  Widget _field(TextEditingController ctrl, String hint, {int maxLines = 1}) =>
      TextField(
        controller: ctrl,
        maxLines: maxLines,
        style: const TextStyle(color: Colors.white, fontSize: 13),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25)),
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.04),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide(color: kRebel.withValues(alpha: 0.25))),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: kRebel)),
        ),
      );
}

// ═══════════════════════════════════════════════════════════
//  SHARED WIDGETS & PAINTERS
// ═══════════════════════════════════════════════════════════

class _ClanEmblem extends StatelessWidget {
  final String emoji;
  final Color color;
  final double size;
  const _ClanEmblem(
      {required this.emoji, required this.color, required this.size});

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [
            color.withValues(alpha: 0.5),
            color.withValues(alpha: 0.15),
          ]),
          border: Border.all(
              color: const Color(0xFFD4AF37).withValues(alpha: 0.7), width: 2),
          boxShadow: [
            BoxShadow(
                color: color.withValues(alpha: 0.4), blurRadius: size * 0.3),
            BoxShadow(
                color: const Color(0xFFD4AF37).withValues(alpha: 0.2),
                blurRadius: size * 0.5),
          ],
        ),
        child:
            Center(child: Text(emoji, style: TextStyle(fontSize: size * 0.45))),
      );
}

// ── Rod at top of banner ──
class _ClanRod extends StatelessWidget {
  final Color color;
  const _ClanRod({required this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 28,
        child: Stack(alignment: Alignment.center, children: [
          Container(
            height: 10,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                const Color(0xFF8B6914),
                const Color(0xFFD4AF37),
                const Color(0xFFEDD97A),
                const Color(0xFFD4AF37),
                const Color(0xFF8B6914),
              ]),
              borderRadius: BorderRadius.circular(5),
              boxShadow: [
                BoxShadow(
                    color: const Color(0xFFD4AF37).withValues(alpha: 0.4),
                    blurRadius: 8)
              ],
            ),
          ),
          // Star tips
          Positioned(
            left: 0,
            child: _StarTip(),
          ),
          Positioned(
            right: 0,
            child: _StarTip(),
          ),
        ]),
      );
}

class _StarTip extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Container(
        width: 24,
        height: 24,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            colors: [Color(0xFFD4AF37), Color(0xFF8B6914)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(color: Color(0xFFD4AF37), blurRadius: 6, spreadRadius: -2)
          ],
        ),
        child: const Center(
          child: Text("✦",
              style: TextStyle(color: Color(0xFFEDD97A), fontSize: 10)),
        ),
      );
}

class _RolledTop extends StatelessWidget {
  final Color color;
  const _RolledTop({required this.color});

  @override
  Widget build(BuildContext context) => Container(
        height: 36,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(color, Colors.black, 0.5)!,
              color,
            ],
          ),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(4),
            topRight: Radius.circular(4),
          ),
        ),
        child: Center(
          child: Container(
            height: 10,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.3),
                  Color.lerp(color, Colors.white, 0.3)!.withValues(alpha: 0.5),
                  color.withValues(alpha: 0.3),
                ],
              ),
              borderRadius: BorderRadius.circular(5),
            ),
          ),
        ),
      );
}

// ── Scroll banner shape painter ──
class _ScrollBannerPainter extends CustomPainter {
  final Color color;
  final double unroll;
  const _ScrollBannerPainter({required this.color, required this.unroll});

  @override
  void paint(Canvas canvas, Size size) {
    // Gold border
    final borderPaint = Paint()
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final path = _buildPath(size);
    canvas.drawPath(path, borderPaint);
  }

  Path _buildPath(Size size) {
    final w = size.width;
    final h = size.height;
    final tip = 40.0;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h - tip)
      ..lineTo(w / 2, h)
      ..lineTo(0, h - tip)
      ..close();
    return path;
  }

  @override
  bool shouldRepaint(_ScrollBannerPainter old) =>
      old.unroll != unroll || old.color != color;
}

class _ScrollClipper extends CustomClipper<Path> {
  final double unroll;
  const _ScrollClipper({required this.unroll});

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    const tip = 40.0;
    return Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h - tip)
      ..lineTo(w / 2, h)
      ..lineTo(0, h - tip)
      ..close();
  }

  @override
  bool shouldReclip(_ScrollClipper old) => old.unroll != unroll;
}

class _BottomTipPainter extends CustomPainter {
  final Color color;
  const _BottomTipPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    // Bottom decorative elements
    final paint = Paint()
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;

    // Small diamond at very bottom
    final diamond = Path()
      ..moveTo(size.width / 2, size.height - 4)
      ..lineTo(size.width / 2 - 6, size.height - 10)
      ..lineTo(size.width / 2, size.height - 16)
      ..lineTo(size.width / 2 + 6, size.height - 10)
      ..close();
    canvas.drawPath(
        diamond, paint..color = const Color(0xFFD4AF37).withValues(alpha: 0.6));
  }

  @override
  bool shouldRepaint(_) => false;
}

class _GoldBorderPainter extends CustomPainter {
  final double unroll;
  final Color color;
  const _GoldBorderPainter({required this.unroll, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const tip = 40.0;

    final paint = Paint()
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h - tip)
      ..lineTo(w / 2, h)
      ..lineTo(0, h - tip)
      ..close();
    canvas.drawPath(path, paint);

    // Inner border
    const inset = 8.0;
    final innerPaint = Paint()
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8;
    final innerPath = Path()
      ..moveTo(inset, inset)
      ..lineTo(w - inset, inset)
      ..lineTo(w - inset, h - tip - inset * 0.5)
      ..lineTo(w / 2, h - inset)
      ..lineTo(inset, h - tip - inset * 0.5)
      ..close();
    canvas.drawPath(innerPath, innerPaint);

    // Corner ornaments
    _drawCornerOrnament(canvas, const Offset(inset, inset), 0);
    _drawCornerOrnament(canvas, Offset(w - inset, inset), math.pi / 2);
  }

  void _drawCornerOrnament(Canvas canvas, Offset pos, double angle) {
    final paint = Paint()
      ..color = const Color(0xFFD4AF37).withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.save();
    canvas.translate(pos.dx, pos.dy);
    canvas.rotate(angle);
    canvas.drawLine(Offset.zero, const Offset(12, 0), paint);
    canvas.drawLine(Offset.zero, const Offset(0, 12), paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_GoldBorderPainter old) =>
      old.unroll != unroll || old.color != color;
}

class _BannerTexturePainter extends CustomPainter {
  final Color color;
  const _BannerTexturePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 0.5
      ..style = PaintingStyle.stroke;

    // Subtle horizontal lines for fabric texture
    for (double y = 20; y < size.height; y += 12) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Confirm dialog ──
class _ConfirmDialog extends StatelessWidget {
  final String title, body, confirmLabel;
  final Color confirmColor;
  const _ConfirmDialog(
      {required this.title,
      required this.body,
      required this.confirmLabel,
      required this.confirmColor});

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
              color: kDeep,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: confirmColor.withValues(alpha: 0.3))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(color: Colors.white38)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                  child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white38,
                          side: BorderSide(
                              color: Colors.white.withValues(alpha: 0.1)),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30))),
                      child: const Text("Cancel"))),
              const SizedBox(width: 12),
              Expanded(
                  child: ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: confirmColor.withValues(alpha: 0.8),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30))),
                      child: Text(confirmLabel))),
            ]),
          ]),
        ),
      );
}
