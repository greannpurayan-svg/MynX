import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../constants.dart';
import '../helpers/follow_helpers.dart';
import '../helpers/block_helpers.dart';
import 'post_card.dart';
import 'chat_room_page.dart';
import 'oc_lore_page.dart';

// ── Local palette ─────────────────────────────────────────
const _kBg = Color(0xFF0A0816);
const _kCardBg = Color(0xFF12093A);
const _kPurpleRing = Color(0xFF5A32A0);
const _kPurple2 = Color(0xFF7040C0);
const _kMuted = Color(0xFF8A7BAA);
const _kDivider = Color(0x38C9A84C);

// ─────────────────────────────────────────────────────────────────────────────
//  VIEW PROFILE PAGE MOBILE
// ─────────────────────────────────────────────────────────────────────────────
class ViewProfilePageMobile extends StatefulWidget {
  final String userId;
  const ViewProfilePageMobile({required this.userId, super.key});

  @override
  State<ViewProfilePageMobile> createState() => _ViewProfilePageMobileState();
}

class _ViewProfilePageMobileState extends State<ViewProfilePageMobile> {
  int _tabIndex = 0; // 0=BIO 1=POSTS 2=OC 3=LORE
  bool _followLoading = false;
  bool _dmLoading = false;
  OverlayEntry? _toastEntry;

  @override
  void initState() {
    super.initState();
    _logVisit();
  }

  Future<void> _logVisit() async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null || me.uid == widget.userId) return;
    final meDoc =
        await FirebaseFirestore.instance.collection('users').doc(me.uid).get();
    final myName = meDoc.data()?['username'] ?? 'unknown';
    final myPhoto = meDoc.data()?['photoUrl'] ?? '';
    await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.userId)
        .collection('visitors')
        .doc(me.uid)
        .set({
      'uid': me.uid,
      'username': myName,
      'photoUrl': myPhoto,
      'visitedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> _toggleFollow(bool isFollowing) async {
    setState(() => _followLoading = true);
    try {
      if (isFollowing) {
        await unfollowUser(widget.userId);
      } else {
        await followUser(widget.userId);
      }
    } finally {
      if (mounted) setState(() => _followLoading = false);
    }
  }

  Future<void> _openDm(String username, String? photo) async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    setState(() => _dmLoading = true);
    try {
      final ids = [me.uid, widget.userId]..sort();
      final dmId = '${ids[0]}_${ids[1]}';
      final dmRef = FirebaseFirestore.instance.collection('dms').doc(dmId);
      await FirebaseFirestore.instance.runTransaction((txn) async {
        final snap = await txn.get(dmRef);
        if (!snap.exists) {
          txn.set(dmRef, {
            'members': [me.uid, widget.userId],
            'memberNames': {
              me.uid: me.displayName ?? 'rebel',
              widget.userId: username,
            },
            'memberPhotos': {
              me.uid: me.photoURL ?? '',
              widget.userId: photo ?? '',
            },
            'lastMessage': '',
            'lastAt': FieldValue.serverTimestamp(),
          });
        }
      });
      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomPage(
            chatId: dmId,
            isGroup: false,
            title: '@$username',
            bgImageUrl: '',
            otherUserId: widget.userId,
          ),
        ),
      );
    } catch (_) {
      _showToast('✦ Could not open DM.');
    } finally {
      if (mounted) setState(() => _dmLoading = false);
    }
  }

  void _showAchievementsSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF12093A), Color(0xFF0A0816)],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: Color(0x38C9A84C))),
        ),
        padding: EdgeInsets.fromLTRB(
            22, 22, 22, MediaQuery.of(context).padding.bottom + 36),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 38,
              height: 3,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          const Text('ACHIEVEMENTS',
              style: TextStyle(
                  color: kGoldLight, fontSize: 10, letterSpacing: 4.5)),
          const SizedBox(height: 16),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.6,
            children: [
              ('🌟', 'First Light', 'Your first post'),
              ('🌙', 'Night Wanderer', 'Posted after midnight'),
              ('✦', 'Dream Architect', 'Created 3+ posts'),
              ('🦋', 'Social Butterfly', 'Gained 100 followers'),
              ('📖', 'Lore Keeper', 'Added your first lore'),
              ('🎨', 'Artisan', 'Shared original art'),
            ]
                .map((a) => Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.025),
                        border:
                            Border.all(color: kGold.withValues(alpha: 0.12)),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(a.$1, style: const TextStyle(fontSize: 22)),
                            const SizedBox(height: 5),
                            Text(a.$2,
                                style: const TextStyle(
                                    color: kGoldLight,
                                    fontSize: 9,
                                    letterSpacing: 1.5)),
                            const SizedBox(height: 2),
                            Text(a.$3,
                                style: const TextStyle(
                                    color: Colors.white38, fontSize: 10),
                                textAlign: TextAlign.center),
                          ]),
                    ))
                .toList(),
          ),
        ]),
      ),
    );
  }

  void _showToast(String msg) {
    _toastEntry?.remove();
    _toastEntry = OverlayEntry(
      builder: (_) => Positioned(
        bottom: 90,
        left: 0,
        right: 0,
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xF712093A),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: kGold.withValues(alpha: 0.35)),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withValues(alpha: 0.4), blurRadius: 20)
              ],
            ),
            child: Text(msg,
                style: const TextStyle(
                    color: kGoldLight, fontSize: 10.5, letterSpacing: 2)),
          ),
        ),
      ),
    );
    Overlay.of(context).insert(_toastEntry!);
    Future.delayed(const Duration(milliseconds: 2600), () {
      _toastEntry?.remove();
      _toastEntry = null;
    });
  }

  void _showMenu(BuildContext context, String username) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _MenuSheet(
        userId: widget.userId,
        username: username,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    final followDocId = '${me?.uid}_${widget.userId}';

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(widget.userId)
          .snapshots(),
      builder: (_, snap) {
        final data = snap.data?.data() ?? {};
        final username = data['username'] as String? ?? 'wanderer';
        final photoUrl = data['photoUrl'] as String?;
        final bannerUrl = data['bannerUrl'] as String?;
        final clan = data['clan'] as String? ?? 'WANDERER OF REALMS';
        final isOnline = data['isOnline'] as bool? ?? false;
        final age = data['age']?.toString() ?? '—';
        final pronouns = data['pronouns'] as String? ?? '—';
        final timezone = data['timezone'] as String? ?? '—';
        final bio = data['bio'] as String? ?? '';
        final xp = (data['xp'] as num?)?.toInt() ?? 0;
        const xpPerLevel = 500;
        final level = (xp / xpPerLevel).floor() + 1;
        final xpInLevel = xp % xpPerLevel;

        return Scaffold(
          backgroundColor: _kBg,
          body: Column(
            children: [
              // ── Banner ──────────────────────────────────────────────────
              _Banner(
                bannerUrl: bannerUrl,
                photoUrl: photoUrl,
                username: username,
                clan: clan,
                isOnline: isOnline,
                userId: widget.userId,
                onBack: () => Navigator.pop(context),
                onMenu: () => _showMenu(context, username),
              ),

              // ── Scrollable body ─────────────────────────────────────────
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 10),

                      // ── Stats row (VIEW ACHIEVE | POSTS | FOLLOWERS | FOLLOWING) ──
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _StatsRow(
                          userId: widget.userId,
                          onViewAchievements: () => _showAchievementsSheet(),
                        ),
                      ),
                      const SizedBox(height: 10),

                      // ── FOLLOW + DM REQUEST buttons ──
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: StreamBuilder<DocumentSnapshot>(
                          stream: FirebaseFirestore.instance
                              .collection('follows')
                              .doc(followDocId)
                              .snapshots(),
                          builder: (_, snap) {
                            final isFollowing = snap.data?.exists ?? false;
                            return _ActionButtons(
                              isFollowing: isFollowing,
                              followLoading: _followLoading,
                              dmLoading: _dmLoading,
                              onFollow: () => _toggleFollow(isFollowing),
                              onDm: () => _openDm(username, photoUrl),
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 10),

                      // ── Info cards 2×2 grid ──
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _InfoGrid(
                          age: age,
                          pronouns: pronouns,
                          timezone: timezone,
                        ),
                      ),
                      const SizedBox(height: 10),

                      // ── Tab bar ──
                      _TabBar(
                        currentIndex: _tabIndex,
                        onTap: (i) => setState(() => _tabIndex = i),
                      ),

                      // ── Tab content ──
                      _buildTabContent(bio),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildTabContent(String bio) {
    switch (_tabIndex) {
      case 0:
        if (bio.isEmpty) {
          return const _EmptyTab(emoji: '🌙', text: 'No bio written yet.');
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kGold.withValues(alpha: 0.15)),
            ),
            child: Text(bio,
                style: const TextStyle(
                    color: Colors.white70, fontSize: 13, height: 1.75)),
          ),
        );

      case 1:
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('posts')
              .where('authorId', isEqualTo: widget.userId)
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (_, snap) {
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) {
              return const _EmptyTab(emoji: '🌙', text: 'No posts yet.');
            }
            return Column(
              children: docs.map((d) => FirestorePostCard(doc: d)).toList(),
            );
          },
        );

      case 2:
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('ocs')
              .where('authorId', isEqualTo: widget.userId)
              .where('type', isEqualTo: 'character')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (_, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator(color: kGold)),
              );
            }
            final docs = (snap.data?.docs ?? [])
                .where((d) =>
                    (d.data()['name'] as String? ?? '').trim().isNotEmpty)
                .toList();
            if (docs.isEmpty) {
              return const _EmptyTab(emoji: '📖', text: 'No OCs yet.');
            }
            return Column(
              children: docs.map((d) => _OcListTile(doc: d)).toList(),
            );
          },
        );

      case 3:
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('ocs')
              .where('authorId', isEqualTo: widget.userId)
              .where('type', isEqualTo: 'lore')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (_, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator(color: kGold)),
              );
            }
            final docs = (snap.data?.docs ?? [])
                .where((d) =>
                    (d.data()['name'] as String? ?? '').trim().isNotEmpty)
                .toList();
            if (docs.isEmpty) {
              return const _EmptyTab(emoji: '✨', text: 'No lore yet.');
            }
            return Column(
              children: docs.map((d) => _OcListTile(doc: d)).toList(),
            );
          },
        );

      default:
        return const SizedBox();
    }
  }
}

// ─────────────────────────────────────────────
//  BANNER  (matches ProfilePageMobile style)
// ─────────────────────────────────────────────
class _Banner extends StatelessWidget {
  final String? bannerUrl, photoUrl;
  final String username, clan, userId;
  final bool isOnline;
  final VoidCallback onBack, onMenu;

  const _Banner({
    required this.bannerUrl,
    required this.photoUrl,
    required this.username,
    required this.clan,
    required this.isOnline,
    required this.userId,
    required this.onBack,
    required this.onMenu,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return SizedBox(
      height: 110 + topPad,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // ── Banner background ──
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color(0xFF1C1038),
                    Color(0xFF0E0720),
                    Color(0xFF1A1035)
                  ],
                ),
              ),
              child: bannerUrl != null
                  ? Stack(children: [
                      Positioned.fill(
                          child: Image.network(bannerUrl!, fit: BoxFit.cover)),
                      Positioned.fill(
                          child: Container(
                              color: Colors.black.withValues(alpha: 0.4))),
                    ])
                  : null,
            ),
          ),
          // ── Purple radial overlay ──
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(-0.6, 0.3),
                    radius: 0.8,
                    colors: [
                      const Color(0xFF50289B).withValues(alpha: 0.3),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          // ── Back button ──
          Positioned(
            top: topPad + 8,
            left: 12,
            child: GestureDetector(
              onTap: onBack,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.15)),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.arrow_back_ios_new,
                      color: Colors.white70, size: 13),
                  SizedBox(width: 4),
                  Text('Back',
                      style: TextStyle(color: Colors.white70, fontSize: 12)),
                ]),
              ),
            ),
          ),
          // ── Menu button ──
          Positioned(
            top: topPad + 8,
            right: 12,
            child: GestureDetector(
              onTap: onMenu,
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withValues(alpha: 0.4),
                  shape: BoxShape.circle,
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.15)),
                ),
                child: const Icon(Icons.more_vert,
                    color: Colors.white70, size: 18),
              ),
            ),
          ),
          // ── Avatar overlapping bottom ──
          Positioned(
            bottom: -36,
            left: 16,
            child: Stack(
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [kGold, _kPurpleRing, kGold],
                    ),
                  ),
                  padding: const EdgeInsets.all(2.5),
                  child: Container(
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Color(0xFF0C0A1A)),
                    child: ClipOval(
                      child: photoUrl != null
                          ? Image.network(photoUrl!, fit: BoxFit.cover)
                          : Center(
                              child: Text(
                                username.isNotEmpty
                                    ? username[0].toUpperCase()
                                    : '?',
                                style: const TextStyle(
                                    color: kGoldLight,
                                    fontSize: 24,
                                    fontWeight: FontWeight.w300),
                              ),
                            ),
                    ),
                  ),
                ),
                // Online dot
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    width: 13,
                    height: 13,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: isOnline
                          ? const Color(0xFF86EFAC)
                          : const Color(0xFF6B6B8A),
                      border:
                          Border.all(color: const Color(0xFF0C0A1A), width: 2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // ── Name + clan + visitor bubbles (right of avatar) ──
          Positioned(
            bottom: 4,
            left: 110,
            right: 16,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Text(username,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 20,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.5)),
                        const SizedBox(width: 6),
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isOnline
                                ? const Color(0xFF86EFAC)
                                : const Color(0xFF6B6B8A),
                          ),
                        ),
                      ]),
                      const SizedBox(height: 2),
                      Text(clan.toUpperCase(),
                          style: const TextStyle(
                              color: _kMuted,
                              fontSize: 8,
                              letterSpacing: 2.5,
                              fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
                // Visitor bubbles
                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(userId)
                      .collection('visitors')
                      .orderBy('visitedAt', descending: true)
                      .limit(4)
                      .snapshots(),
                  builder: (_, snap) {
                    final docs = snap.data?.docs ?? [];
                    if (docs.isEmpty) return const SizedBox();
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        SizedBox(
                          height: 26,
                          width: docs.length * 18.0 + 8,
                          child: Stack(
                            children: List.generate(docs.length, (i) {
                              final v = docs[i].data();
                              final name = v['username'] as String? ?? '?';
                              final photo = v['photoUrl'] as String?;
                              return Positioned(
                                left: i * 18.0,
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(colors: [
                                      kRebel.withValues(alpha: 0.5),
                                      kGold.withValues(alpha: 0.5),
                                    ]),
                                    border: Border.all(
                                        color: const Color(0xFF0A0816),
                                        width: 1.5),
                                  ),
                                  child: (photo != null && photo.isNotEmpty)
                                      ? ClipOval(
                                          child: Image.network(photo,
                                              fit: BoxFit.cover))
                                      : Center(
                                          child: Text(
                                            name.isNotEmpty
                                                ? name[0].toUpperCase()
                                                : '?',
                                            style: const TextStyle(
                                                color: kGoldLight,
                                                fontSize: 9,
                                                fontWeight: FontWeight.w600),
                                          ),
                                        ),
                                ),
                              );
                            }),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text('visitors',
                            style: TextStyle(
                                color: kGold.withValues(alpha: 0.5),
                                fontSize: 7,
                                letterSpacing: 1.2)),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  STATS ROW  — replace the entire _StatsRow class with this
// ─────────────────────────────────────────────
class _StatsRow extends StatefulWidget {
  final String userId;
  final VoidCallback onViewAchievements;
  const _StatsRow({required this.userId, required this.onViewAchievements});

  @override
  State<_StatsRow> createState() => _StatsRowState();
}

class _StatsRowState extends State<_StatsRow>
    with SingleTickerProviderStateMixin {
  late AnimationController _glowCtrl;
  late Animation<double> _glowAnim;
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _glowAnim = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeOut),
    );
  }

  @override
  void dispose() {
    _glowCtrl.dispose();
    super.dispose();
  }

  void _onTap() {
    // Trigger glow burst then fade
    _glowCtrl.forward(from: 0.0).then((_) => _glowCtrl.reverse());
    widget.onViewAchievements();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        border: Border.all(color: kGold.withValues(alpha: 0.11)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        // ── VIEW ACHIEVEMENTS block — full area tappable with glow ──
        Expanded(
          flex: 2,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque, // ← whole area tappable
            onTap: _onTap,
            child: AnimatedBuilder(
              animation: _glowAnim,
              builder: (_, child) => Container(
                padding: const EdgeInsets.symmetric(vertical: 18),
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(14),
                    bottomLeft: Radius.circular(14),
                  ),
                  // Glow bg that fades in/out on tap
                  color: kGold.withValues(alpha: _glowAnim.value * 0.12),
                  boxShadow: _glowAnim.value > 0.05
                      ? [
                          BoxShadow(
                            color:
                                kGold.withValues(alpha: _glowAnim.value * 0.45),
                            blurRadius: 16 * _glowAnim.value,
                            spreadRadius: 2 * _glowAnim.value,
                          ),
                        ]
                      : null,
                ),
                child: child,
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Star icon that glows too
                    AnimatedBuilder(
                      animation: _glowAnim,
                      builder: (_, __) => Text(
                        '✦',
                        style: TextStyle(
                          color: kGold.withValues(
                              alpha: 0.5 + _glowAnim.value * 0.5),
                          fontSize: 14 + _glowAnim.value * 4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    AnimatedBuilder(
                      animation: _glowAnim,
                      builder: (_, __) => Text(
                        'VIEW\nACHIEVEMENTS',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: kGold.withValues(
                              alpha: 0.55 + _glowAnim.value * 0.45),
                          fontSize: 6.5,
                          letterSpacing: 1.2,
                          fontWeight: FontWeight.w600,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        _vDivider(),

        // POSTS
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('posts')
              .where('authorId', isEqualTo: widget.userId)
              .snapshots(),
          builder: (_, s) =>
              _StatBlock(value: '${s.data?.docs.length ?? 0}', label: 'POSTS'),
        ),
        _vDivider(),
        // FOLLOWERS
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('follows')
              .where('followingId', isEqualTo: widget.userId)
              .snapshots(),
          builder: (_, s) => _StatBlock(
              value: '${s.data?.docs.length ?? 0}', label: 'FOLLOWERS'),
        ),
        _vDivider(),
        // FOLLOWING
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('follows')
              .where('followerId', isEqualTo: widget.userId)
              .snapshots(),
          builder: (_, s) => _StatBlock(
              value: '${s.data?.docs.length ?? 0}', label: 'FOLLOWING'),
        ),
      ]),
    );
  }

  Widget _vDivider() =>
      Container(width: 1, height: 38, color: kGold.withValues(alpha: 0.08));
}

class _StatBlock extends StatelessWidget {
  final String value, label;
  const _StatBlock({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(label,
              style: const TextStyle(
                  color: Colors.white38, fontSize: 7.5, letterSpacing: 1.1)),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  ACTION BUTTONS  (FOLLOW + DM REQUEST side by side)
// ─────────────────────────────────────────────
class _ActionButtons extends StatelessWidget {
  final bool isFollowing, followLoading, dmLoading;
  final VoidCallback onFollow, onDm;

  const _ActionButtons({
    required this.isFollowing,
    required this.followLoading,
    required this.dmLoading,
    required this.onFollow,
    required this.onDm,
  });

  @override
  Widget build(BuildContext context) {
    return Row(children: [
      // FOLLOW button
      Expanded(
        child: GestureDetector(
          onTap: followLoading ? null : onFollow,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(
              gradient: isFollowing
                  ? null
                  : const LinearGradient(
                      colors: [Color(0xFF8A6A2A), kGold, kGoldLight]),
              color: isFollowing ? Colors.white.withValues(alpha: 0.05) : null,
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: isFollowing
                    ? kGold.withValues(alpha: 0.3)
                    : Colors.transparent,
              ),
            ),
            child: Center(
              child: followLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: kGold, strokeWidth: 2))
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isFollowing
                              ? Icons.person_remove_outlined
                              : Icons.person_add_outlined,
                          color: isFollowing ? kGoldLight : kNight,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isFollowing ? 'FOLLOWING' : 'FOLLOW',
                          style: TextStyle(
                            color: isFollowing ? kGoldLight : kNight,
                            fontSize: 11,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
      const SizedBox(width: 10),
      // DM REQUEST button
      Expanded(
        child: GestureDetector(
          onTap: dmLoading ? null : onDm,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            padding: const EdgeInsets.symmetric(vertical: 13),
            decoration: BoxDecoration(
              color: const Color(0xFF1a0f3a),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: const Color(0xFF5A32A0).withValues(alpha: 0.6),
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF5A32A0).withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                )
              ],
            ),
            child: Center(
              child: dmLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: kRebelLight, strokeWidth: 2))
                  : const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.mail_outline,
                            color: Color(0xFFB08FE8), size: 14),
                        SizedBox(width: 6),
                        Text(
                          'DM REQUEST',
                          style: TextStyle(
                            color: Color(0xFFB08FE8),
                            fontSize: 11,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    ]);
  }
}

// ─────────────────────────────────────────────
//  INFO GRID  (2×2: AGE, PRONOUNS, TIMEZONE, JOINED)
// ─────────────────────────────────────────────
class _InfoGrid extends StatelessWidget {
  final String age, pronouns, timezone;
  const _InfoGrid(
      {required this.age, required this.pronouns, required this.timezone});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Row(children: [
        _InfoCard(emoji: '🎂', label: 'AGE', value: age),
        const SizedBox(width: 8),
        _InfoCard(emoji: '🏷️', label: 'PRONOUNS', value: pronouns),
      ]),
      const SizedBox(height: 8),
      Row(children: [
        _InfoCard(emoji: '🕐', label: 'TIMEZONE', value: timezone),
        const SizedBox(width: 8),
        const _InfoCard(emoji: '📅', label: 'JOINED', value: '—'),
      ]),
    ]);
  }
}

class _InfoCard extends StatelessWidget {
  final String emoji, label, value;
  const _InfoCard(
      {required this.emoji, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.025),
          border: Border.all(color: kGold.withValues(alpha: 0.10)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(
                  color: _kMuted, fontSize: 8, letterSpacing: 1.2)),
          const SizedBox(height: 6),
          Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 14)),
            const SizedBox(width: 6),
            Expanded(
              child: Text(value,
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                  overflow: TextOverflow.ellipsis),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  TAB BAR
// ─────────────────────────────────────────────
class _TabBar extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  static const _tabs = ['BIO', 'POSTS', 'OC', 'LORE'];

  const _TabBar({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xEE0A0816),
        border: Border(
          top: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
        ),
      ),
      child: Row(
        children: [
          ..._tabs.asMap().entries.map((e) {
            final active = e.key == currentIndex;
            return GestureDetector(
              onTap: () => onTap(e.key),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(
                        color: active ? kGold : Colors.transparent, width: 2),
                  ),
                ),
                child: Text(e.value,
                    style: TextStyle(
                        color: active ? kGoldLight : Colors.white38,
                        fontSize: 10.5,
                        fontWeight:
                            active ? FontWeight.w700 : FontWeight.normal,
                        letterSpacing: 2.2)),
              ),
            );
          }),
          const Spacer(),
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
              borderRadius: BorderRadius.circular(7),
            ),
            child: const Text('ARCHIVES',
                style: TextStyle(
                    color: Colors.white38, fontSize: 9, letterSpacing: 2)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  MENU SHEET
// ─────────────────────────────────────────────
class _MenuSheet extends StatelessWidget {
  final String userId, username;
  const _MenuSheet({required this.userId, required this.username});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF12093A), Color(0xFF0A0816)],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: _kDivider)),
      ),
      padding: EdgeInsets.fromLTRB(
          22, 16, 22, MediaQuery.of(context).padding.bottom + 28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 38,
            height: 3,
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        _menuItem(
          context,
          icon: Icons.flag_outlined,
          color: kGold,
          label: 'Report @$username',
          subtitle: 'Flag this user for review',
          onTap: () => Navigator.pop(context),
        ),
        const SizedBox(height: 10),
        _BlockMenuItem(userId: userId, username: username),
      ]),
    );
  }

  Widget _menuItem(BuildContext context,
      {required IconData icon,
      required Color color,
      required String label,
      required String subtitle,
      required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 13, fontWeight: FontWeight.w700)),
            Text(subtitle,
                style: const TextStyle(color: Colors.white38, fontSize: 11)),
          ]),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  BLOCK MENU ITEM
// ─────────────────────────────────────────────
class _BlockMenuItem extends StatefulWidget {
  final String userId, username;
  const _BlockMenuItem({required this.userId, required this.username});
  @override
  State<_BlockMenuItem> createState() => _BlockMenuItemState();
}

class _BlockMenuItemState extends State<_BlockMenuItem> {
  bool _blocked = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    final result = await isBlocked(widget.userId);
    if (mounted)
      setState(() {
        _blocked = result;
        _loading = false;
      });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: kGold, strokeWidth: 2));
    }
    return GestureDetector(
      onTap: () async {
        Navigator.pop(context);
        if (_blocked) {
          await unblockUser(widget.userId);
        } else {
          final confirm = await showDialog<bool>(
            context: context,
            builder: (_) => Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                    color: kDeep,
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: Colors.red.withValues(alpha: 0.3))),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text('Block @${widget.username}?',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Text("You won't see their content anymore.",
                      style: TextStyle(color: Colors.white38),
                      textAlign: TextAlign.center),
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
                            child: const Text('Cancel'))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: ElevatedButton(
                            onPressed: () => Navigator.pop(context, true),
                            style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    Colors.red.withValues(alpha: 0.8),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30))),
                            child: const Text('Block'))),
                  ]),
                ]),
              ),
            ),
          );
          if (confirm == true) await blockUser(widget.userId);
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.red.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.red.withValues(alpha: 0.2)),
        ),
        child: Row(children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
                color: Colors.red.withValues(alpha: 0.15),
                shape: BoxShape.circle),
            child: Icon(_blocked ? Icons.lock_open_outlined : Icons.block,
                color: Colors.redAccent, size: 18),
          ),
          const SizedBox(width: 12),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                _blocked
                    ? 'Unblock @${widget.username}'
                    : 'Block @${widget.username}',
                style: const TextStyle(
                    color: Colors.redAccent,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            Text(
                _blocked
                    ? 'Allow them to interact again'
                    : "You won't see their content anymore",
                style: const TextStyle(color: Colors.white38, fontSize: 11)),
          ]),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  OC LIST TILE
// ─────────────────────────────────────────────
class _OcListTile extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _OcListTile({required this.doc});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final name = d['name'] as String? ?? 'Unnamed';
    final desc = d['description'] as String? ?? '';
    final type = d['type'] as String? ?? 'character';
    final imageUrl = d['imageUrl'] as String?;
    final tags = List<String>.from(d['tags'] ?? []);
    final typeIcon = type == 'lore' ? '📖' : '🌙';
    final typeLabel = type == 'lore' ? 'LORE' : 'OC';
    final typeColor = type == 'lore' ? kCatPlot : kCatOC;

    return GestureDetector(
      onTap: () => Navigator.push(
          context, MaterialPageRoute(builder: (_) => OcDetailPage(doc: doc))),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: Colors.white.withValues(alpha: 0.04),
          border: Border.all(color: kGold.withValues(alpha: 0.15), width: 1),
          boxShadow: [
            BoxShadow(
                color: kRebel.withValues(alpha: 0.12),
                blurRadius: 12,
                offset: const Offset(0, 3)),
          ],
        ),
        child: Row(children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [
                kRebel.withValues(alpha: 0.5),
                kGold.withValues(alpha: 0.5),
              ]),
              border: Border.all(color: kGold.withValues(alpha: 0.3), width: 1),
            ),
            child: imageUrl != null
                ? ClipOval(child: Image.network(imageUrl, fit: BoxFit.cover))
                : Center(
                    child:
                        Text(typeIcon, style: const TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(name,
                    style: const TextStyle(
                        color: kGoldLight,
                        fontWeight: FontWeight.w700,
                        fontSize: 14)),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: typeColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: typeColor.withValues(alpha: 0.35)),
                  ),
                  child: Text(typeLabel,
                      style: TextStyle(
                          color: typeColor,
                          fontSize: 8,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w700)),
                ),
              ]),
              if (desc.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(desc,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white38,
                        fontSize: 11,
                        fontStyle: FontStyle.italic)),
              ],
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 5),
                Wrap(
                    spacing: 5,
                    children: tags
                        .take(3)
                        .map((t) => Text('#$t',
                            style: const TextStyle(
                                color: kRebelLight,
                                fontSize: 10,
                                fontWeight: FontWeight.w600)))
                        .toList()),
              ],
            ]),
          ),
          const Icon(Icons.chevron_right, color: Colors.white12, size: 16),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  EMPTY TAB
// ─────────────────────────────────────────────
class _EmptyTab extends StatelessWidget {
  final String emoji, text;
  const _EmptyTab({required this.emoji, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(emoji, style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 14),
          Text(text,
              style: const TextStyle(
                  color: Colors.white38,
                  fontSize: 14,
                  fontStyle: FontStyle.italic),
              textAlign: TextAlign.center),
        ]),
      ),
    );
  }
}
