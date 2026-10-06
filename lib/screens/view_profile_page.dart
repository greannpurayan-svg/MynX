import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../constants.dart';
import 'post_card.dart';
import 'oc_lore_page.dart';
import 'chat_room_page.dart';
import '../helpers/follow_helpers.dart';

// ── Layout constants (matches profile_page_mobile.dart) ──
const _kSidebarBg = Color(0xFF12093A);
const _kMuted = Color(0xFF8A7BAA);
const _kPurpleRing = Color(0xFF5A32A0);
const _kPurple2 = Color(0xFF7040C0);
const _kDivider = Color(0x38C9A84C);
const _kSidebarW = 252.0;
const _kBannerH = 200.0;

// ─────────────────────────────────────────────────────────────────────────────
//  VIEW PROFILE PAGE  (what other users see when they tap a profile)
// ─────────────────────────────────────────────────────────────────────────────
class ViewProfilePage extends StatefulWidget {
  final String userId;
  const ViewProfilePage({super.key, required this.userId});

  @override
  State<ViewProfilePage> createState() => _ViewProfilePageState();
}

class _ViewProfilePageState extends State<ViewProfilePage> {
  String _tab = 'BIO';
  bool _followLoading = false;
  bool _dmLoading = false;

  @override
  void initState() {
    super.initState();
    _logVisit();
  }

  // ── Log visit ──────────────────────────────────────────────────────────────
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

  // ── Toggle follow ──────────────────────────────────────────────────────────
  Future<void> _toggleFollow(bool isFollowing) async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    setState(() => _followLoading = true);
    try {
      if (isFollowing) {
        await unfollowUser(widget.userId);
      } else {
        await followUser(widget.userId);
      }
    } catch (e) {
      debugPrint('Follow error: $e');
    } finally {
      if (mounted) setState(() => _followLoading = false);
    }
  }

  // ── Open or create DM ──────────────────────────────────────────────────────
  Future<void> _openDm(String username, String? photo) async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    setState(() => _dmLoading = true);

    try {
      // Check blocks both ways
      final blockChecks = await Future.wait([
        FirebaseFirestore.instance
            .collection('blocks')
            .doc('${widget.userId}_${me.uid}')
            .get(),
        FirebaseFirestore.instance
            .collection('blocks')
            .doc('${me.uid}_${widget.userId}')
            .get(),
      ]);
      if (blockChecks.any((d) => d.exists)) {
        _showToast('✦ You can\'t message this rebel.');
        setState(() => _dmLoading = false);
        return;
      }

      // Deterministic DM id — same as chat_feed_page.dart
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

  // ── Toast ──────────────────────────────────────────────────────────────────
  OverlayEntry? _toastEntry;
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

  // ── Build ──────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;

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
        final bio = data['bio'] as String? ?? '';
        final age = data['age']?.toString() ?? '—';
        final pronouns = data['pronouns'] as String? ?? '—';
        final timezone = data['timezone'] as String? ?? '—';
        final clan = data['clan'] as String? ?? 'WANDERER OF REALMS';
        final isOnline = data['isOnline'] as bool? ?? false;

        // XP / level
        final xp = (data['xp'] as num?)?.toInt() ?? 0;
        const xpPerLevel = 500;
        final level = (xp / xpPerLevel).floor() + 1;
        final xpInLevel = xp % xpPerLevel;

        final followers = (data['followers'] as List?)?.length ?? 0;
        final following = (data['following'] as List?)?.length ?? 0;

        return Scaffold(
          backgroundColor: const Color(0xFF0A0816),
          body: Column(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ════════════════════════════════════
                    //  LEFT SIDEBAR
                    // ════════════════════════════════════
                    SizedBox(
                      width: _kSidebarW,
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0xFF12093A), Color(0xFF0A0816)],
                          ),
                          border: Border(
                            right: BorderSide(
                                color: kGold.withValues(alpha: 0.08)),
                          ),
                        ),
                        child: Column(
                          children: [
                            // ── Sidebar header (avatar + name) ──
                            _SidebarHeader(
                              photoUrl: photoUrl,
                              username: username,
                              clan: clan,
                              isOnline: isOnline,
                            ),
                            // ── Sidebar body ──
                            Expanded(
                              child: SingleChildScrollView(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 12, 16, 32),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // XP bar
                                    _XpBar(
                                        level: level,
                                        xpInLevel: xpInLevel,
                                        xpPerLevel: xpPerLevel),
                                    const SizedBox(height: 12),
                                    // Stats
                                    _StatsRow(
                                      followers: followers,
                                      following: following,
                                      userId: widget.userId,
                                    ),
                                    _GoldDivider(),
                                    // Info rows
                                    _irow('🎂', 'Age', age),
                                    _irow('🏷️', 'Pronouns', pronouns),
                                    _irow('🕐', 'Timezone', timezone),
                                    _GoldDivider(),
// Action buttons
                                    StreamBuilder<DocumentSnapshot>(
                                      stream: FirebaseFirestore.instance
                                          .collection('follows')
                                          .doc(
                                              '${FirebaseAuth.instance.currentUser?.uid}_${widget.userId}')
                                          .snapshots(),
                                      builder: (_, snap) {
                                        final following =
                                            snap.data?.exists ?? false;
                                        return _ActionButtons(
                                          isFollowing: following,
                                          followLoading: _followLoading,
                                          dmLoading: _dmLoading,
                                          onFollow: () =>
                                              _toggleFollow(following),
                                          onDm: () =>
                                              _openDm(username, photoUrl),
                                        );
                                      },
                                    ),

                                    const SizedBox(height: 16),
                                    // Recent visitors
                                    _RecentVisitorsMini(
                                      userId: widget.userId,
                                      onViewAchievements: () =>
                                          _showAchievementsSheet(),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ════════════════════════════════════
                    //  RIGHT COLUMN
                    // ════════════════════════════════════
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Banner + tabs ──
                          _BannerArea(
                            bannerUrl: bannerUrl,
                            tab: _tab,
                            onTabTap: (t) => setState(() => _tab = t),
                          ),
                          // ── Tab content ──
                          Expanded(
                            child: ColoredBox(
                              color: const Color(0xFF0A0816),
                              child: _buildTabContent(bio),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ── Info row helper ────────────────────────────────────────────────────────
  Widget _irow(String emoji, String label, String value) {
    return Container(
      margin: const EdgeInsets.only(bottom: 1),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 11)),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(color: _kMuted, fontSize: 10.5)),
        const Spacer(),
        Text(value,
            style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
      ]),
    );
  }

  // ── Tab content ───────────────────────────────────────────────────────────
  Widget _buildTabContent(String bio) {
    switch (_tab) {
      case 'BIO':
        if (bio.isEmpty) {
          return const _EmptyTab(emoji: '🌙', text: 'No bio written yet.');
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Text(bio,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 13, height: 1.7)),
        );

      case 'POSTS':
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
            return ListView(
              padding: EdgeInsets.zero,
              children: docs.map((d) => FirestorePostCard(doc: d)).toList(),
            );
          },
        );

      case 'OC':
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('ocs')
              .where('authorId', isEqualTo: widget.userId)
              .where('type', isEqualTo: 'character')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (_, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: kGold, strokeWidth: 2),
              );
            }
            final docs = (snap.data?.docs ?? [])
                .where((d) =>
                    (d.data()['name'] as String? ?? '').trim().isNotEmpty)
                .toList();
            if (docs.isEmpty) {
              return const _EmptyTab(emoji: '📖', text: 'No OCs added yet.');
            }
            return ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: docs.length,
              itemBuilder: (_, i) => _OcListTile(doc: docs[i]),
            );
          },
        );

      case 'LORE':
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('ocs')
              .where('authorId', isEqualTo: widget.userId)
              .where('type', isEqualTo: 'lore')
              .orderBy('createdAt', descending: true)
              .snapshots(),
          builder: (_, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: kGold, strokeWidth: 2),
              );
            }
            final docs = (snap.data?.docs ?? [])
                .where((d) =>
                    (d.data()['name'] as String? ?? '').trim().isNotEmpty)
                .toList();
            if (docs.isEmpty) {
              return const _EmptyTab(emoji: '✨', text: 'No lore written yet.');
            }
            return ListView.builder(
              padding: EdgeInsets.zero,
              itemCount: docs.length,
              itemBuilder: (_, i) => _OcListTile(doc: docs[i]),
            );
          },
        );

      default:
        return const SizedBox();
    }
  }
}

// ─────────────────────────────────────────────
//  SIDEBAR HEADER  (avatar + name + clan + online dot)
// ─────────────────────────────────────────────
class _SidebarHeader extends StatelessWidget {
  final String? photoUrl;
  final String username;
  final String clan;
  final bool isOnline;

  const _SidebarHeader({
    required this.photoUrl,
    required this.username,
    required this.clan,
    required this.isOnline,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1a1036), Color(0xFF0d071e), Color(0xFF181032)],
        ),
        border: Border(
          bottom: BorderSide(color: kGold.withValues(alpha: 0.10)),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Back button
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.arrow_back_ios,
                    color: kGold.withValues(alpha: 0.6), size: 13),
                const SizedBox(width: 4),
                Text('Back',
                    style: TextStyle(
                        color: kGold.withValues(alpha: 0.6),
                        fontSize: 11,
                        letterSpacing: 1.5)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Avatar
          Center(
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [kGold, _kPurpleRing, kGold],
                    ),
                  ),
                  padding: const EdgeInsets.all(2),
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
                                    fontSize: 28,
                                    fontWeight: FontWeight.w300),
                              ),
                            ),
                    ),
                  ),
                ),
                // Online indicator
                Positioned(
                  bottom: 2,
                  right: 2,
                  child: Container(
                    width: 14,
                    height: 14,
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
          const SizedBox(height: 12),
          // Username + clan
          Center(
            child: Column(children: [
              Text(username,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w300,
                      letterSpacing: 1.0)),
              const SizedBox(height: 3),
              Text(clan.toUpperCase(),
                  style: const TextStyle(
                      color: kGold,
                      fontSize: 7.5,
                      letterSpacing: 2.5,
                      fontWeight: FontWeight.w500)),
            ]),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  XP BAR
// ─────────────────────────────────────────────
class _XpBar extends StatelessWidget {
  final int level, xpInLevel, xpPerLevel;
  const _XpBar(
      {required this.level, required this.xpInLevel, required this.xpPerLevel});

  @override
  Widget build(BuildContext context) {
    final progress = xpInLevel / xpPerLevel;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        border: Border.all(color: kGold.withValues(alpha: 0.11)),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('LV. $level ✦',
                style: const TextStyle(
                    color: kGoldLight,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
            Text('$xpInLevel / $xpPerLevel XP',
                style: const TextStyle(color: Colors.white38, fontSize: 9.5)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: Container(
            height: 3,
            color: Colors.white.withValues(alpha: 0.07),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress.clamp(0.0, 1.0),
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                      colors: [Color(0xFF8A6A2A), kGold, kGoldLight]),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────
//  STATS ROW
// ─────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final int followers, following;
  final String userId;

  const _StatsRow({
    required this.followers,
    required this.following,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        border: Border.all(color: kGold.withValues(alpha: 0.11)),
        borderRadius: BorderRadius.circular(14),
        color: Colors.white.withValues(alpha: 0.02),
      ),
      child: Row(children: [
        _StatBlock(value: '$following', label: 'FOLLOWING'),
        _vDivider(),
        _StatBlock(value: '$followers', label: 'FOLLOWERS'),
        _vDivider(),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('posts')
              .where('authorId', isEqualTo: userId)
              .snapshots(),
          builder: (_, s) =>
              _StatBlock(value: '${s.data?.docs.length ?? 0}', label: 'POSTS'),
        ),
      ]),
    );
  }

  Widget _vDivider() =>
      Container(width: 1, height: 44, color: kGold.withValues(alpha: 0.08));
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
                  fontSize: 17,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(label,
              style: const TextStyle(
                  color: Colors.white38, fontSize: 7.5, letterSpacing: 1.2)),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  ACTION BUTTONS  (Follow + Message)
// ─────────────────────────────────────────────
class _ActionButtons extends StatelessWidget {
  final bool isFollowing;
  final bool followLoading;
  final bool dmLoading;
  final VoidCallback onFollow;
  final VoidCallback onDm;

  const _ActionButtons({
    required this.isFollowing,
    required this.followLoading,
    required this.dmLoading,
    required this.onFollow,
    required this.onDm,
  });

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // Follow button
      GestureDetector(
        onTap: followLoading ? null : onFollow,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            gradient: isFollowing
                ? null
                : const LinearGradient(
                    colors: [Color(0xFF8A6A2A), kGold, kGoldLight],
                  ),
            color: isFollowing ? Colors.white.withValues(alpha: 0.05) : null,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isFollowing
                  ? kGold.withValues(alpha: 0.25)
                  : Colors.transparent,
            ),
          ),
          child: Center(
            child: followLoading
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child:
                        CircularProgressIndicator(color: kGold, strokeWidth: 2))
                : Text(
                    isFollowing ? 'FOLLOWING ✦' : 'FOLLOW',
                    style: TextStyle(
                      color: isFollowing ? kGoldLight : const Color(0xFF12093A),
                      fontSize: 10,
                      letterSpacing: 2.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      // Message button
      GestureDetector(
        onTap: dmLoading ? null : onDm,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 11),
          decoration: BoxDecoration(
            color: const Color(0xFF1a0f3a),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: const Color(0xFF5A32A0).withValues(alpha: 0.6),
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF5A32A0).withValues(alpha: 0.3),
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
                          fontSize: 10,
                          letterSpacing: 2.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    ]);
  }
}

// ─────────────────────────────────────────────
//  RECENT VISITORS MINI (sidebar)
// ─────────────────────────────────────────────
class _RecentVisitorsMini extends StatelessWidget {
  final String userId;
  final VoidCallback onViewAchievements;
  const _RecentVisitorsMini(
      {required this.userId, required this.onViewAchievements});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(':: RECENT VISITS',
                style: TextStyle(
                    color: _kMuted.withValues(alpha: 0.6),
                    fontSize: 8,
                    letterSpacing: 2.5)),
            const SizedBox(height: 10),
            Row(
              children: docs.map((d) {
                final data = d.data();
                final name = data['username'] as String? ?? '?';
                final photo = data['photoUrl'] as String?;
                return Padding(
                  padding: const EdgeInsets.only(right: 10),
                  child: Column(children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [
                          kRebel.withValues(alpha: 0.5),
                          kGold.withValues(alpha: 0.5),
                        ]),
                      ),
                      child: (photo != null && photo.isNotEmpty)
                          ? ClipOval(
                              child: Image.network(photo, fit: BoxFit.cover))
                          : Center(
                              child: Text(
                                name.isNotEmpty ? name[0].toUpperCase() : '?',
                                style: const TextStyle(
                                    color: kGoldLight,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600),
                              ),
                            ),
                    ),
                    const SizedBox(height: 3),
                    SizedBox(
                      width: 34,
                      child: Text(name,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 8)),
                    ),
                  ]),
                );
              }).toList(),
            ),
            const SizedBox(height: 10), // ← add this
            GestureDetector(
              onTap: onViewAchievements,
              child: Text('✦ View Achievements',
                  style: TextStyle(
                      // ← add this
                      color: kGold.withValues(alpha: 0.65), // ← add this
                      fontSize: 10.5, // ← add this
                      letterSpacing: 0.5)), // ← add this
            ), // ← add this
          ],
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  BANNER AREA
// ─────────────────────────────────────────────
class _BannerArea extends StatelessWidget {
  final String? bannerUrl;
  final String tab;
  final ValueChanged<String> onTabTap;

  const _BannerArea({
    required this.bannerUrl,
    required this.tab,
    required this.onTabTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _kBannerH,
      width: double.infinity,
      child: Stack(
        children: [
          // Background gradient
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
            ),
          ),
          // Purple radial overlay
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(-0.6, 0.3),
                  radius: 0.8,
                  colors: [
                    const Color(0xFF50289B).withValues(alpha: 0.3),
                    Colors.transparent
                  ],
                ),
              ),
            ),
          ),
          // Banner image
          if (bannerUrl != null)
            Positioned.fill(
                child: Image.network(bannerUrl!, fit: BoxFit.cover)),
          if (bannerUrl != null)
            Positioned.fill(
                child: Container(color: Colors.black.withValues(alpha: 0.35))),
          // Gold shimmer overlay
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                    Colors.transparent,
                    kGold.withValues(alpha: 0.05),
                    Colors.transparent,
                  ]),
                ),
              ),
            ),
          ),
          // Corner runes
          Positioned(
              top: 0, right: 0, child: _CornerRune(flip: true, flipY: false)),
          Positioned(
              bottom: 44,
              right: 0,
              child: _CornerRune(flip: true, flipY: true)),

          // Tab bar
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: _TabBar(current: tab, onTap: onTabTap),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  TAB BAR
// ─────────────────────────────────────────────
class _TabBar extends StatelessWidget {
  final String current;
  final ValueChanged<String> onTap;

  const _TabBar({required this.current, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xB5090714),
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.055)),
        ),
      ),
      child: Row(
        children: [
          ...['BIO', 'POSTS', 'OC', 'LORE'].map((t) {
            final active = current == t;
            return GestureDetector(
              onTap: () => onTap(t),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  border: Border(
                    bottom: BorderSide(
                      color: active ? kGold : Colors.transparent,
                      width: 2,
                    ),
                  ),
                ),
                child: Text(t,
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
          // Archives button (view-only, non-functional placeholder)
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
//  OC LIST TILE  (shared with original file)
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

    final typeIcon = type == 'lore'
        ? '📖'
        : type == 'collection'
            ? '📦'
            : '🌙';
    final typeLabel = type == 'lore'
        ? 'LORE'
        : type == 'collection'
            ? 'COLLECTION'
            : 'OC';
    final typeColor = type == 'lore'
        ? kCatPlot
        : type == 'collection'
            ? kCatArt
            : kCatOC;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OcDetailPage(doc: doc)),
      ),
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
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(children: [
          // Circle avatar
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
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                        .toList(),
                  ),
                ],
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: Colors.white12, size: 16),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  CORNER RUNE
// ─────────────────────────────────────────────
class _CornerRune extends StatelessWidget {
  final bool flip, flipY;
  const _CornerRune({required this.flip, required this.flipY});

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scaleX: flip ? -1 : 1,
      scaleY: flipY ? -1 : 1,
      child: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: kGold.withValues(alpha: 0.28), width: 1),
            left: BorderSide(color: kGold.withValues(alpha: 0.28), width: 1),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  GOLD DIVIDER
// ─────────────────────────────────────────────
class _GoldDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.transparent, _kDivider, Colors.transparent],
        ),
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
    return Center(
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
    );
  }
}
