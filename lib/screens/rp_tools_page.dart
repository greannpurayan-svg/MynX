import '../constants.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'lore_intro_screen.dart';
import 'edit_profile_page.dart';
import 'post_card.dart';
import '../helpers/image_helpers.dart';
import '../themes.dart';
import 'store_page.dart';
import 'book_page.dart';
import 'bio_editor_page.dart';
import 'oc_lore_page.dart';

// ── Local palette ────────────────────────────────────────────
const _kSidebarBg = Color(0xFF12093A);
const _kSidebarBg2 = Color(0xFF0A0816);
const _kPurpleRing = Color(0xFF5A32A0);
const _kPurple2 = Color(0xFF7040C0);
const _kMuted = Color(0xFF8A7BAA);
const _kBannerH =
    200.0; // taller banner so tabs sit inside it like the web version
const _kSidebarW = 252.0;
const _kNavH = 65.0;

// ────────────────────────────────────────────────────────────
//  PROFILE PAGE
// ────────────────────────────────────────────────────────────
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});
  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  bool _uploading = false;
  String _tab = 'BIO';
  bool _pulled = false;

  OverlayEntry? _toastEntry;

  @override
  void initState() {
    super.initState();
    _setupPresence();
  }

  void _setupPresence() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set({'isOnline': true}, SetOptions(merge: true));
  }

  void _showToast(String msg) {
    _toastEntry?.remove();
    _toastEntry = OverlayEntry(builder: (_) => _ToastWidget(message: msg));
    Overlay.of(context).insert(_toastEntry!);
    Future.delayed(const Duration(milliseconds: 2600), () {
      _toastEntry?.remove();
      _toastEntry = null;
    });
  }

  Future<void> _changeAvatar() async {
    final f = await pickImage();
    if (f == null) return;
    setState(() => _uploading = true);
    final user = FirebaseAuth.instance.currentUser!;
    final url = await uploadImage(f, 'avatars/${user.uid}.jpg');
    if (url != null) {
      await user.updatePhotoURL(url);
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {
          'photoUrl': url,
          'username': user.displayName ?? 'rebel',
          'uid': user.uid
        },
        SetOptions(merge: true),
      );
      if (mounted) _showToast('✦ Avatar updated');
    }
    if (mounted) setState(() => _uploading = false);
  }

  Future<void> _changeBanner() async {
    final f = await pickImage();
    if (f == null) return;
    final user = FirebaseAuth.instance.currentUser!;
    final url = await uploadImage(f, 'banners/${user.uid}.jpg');
    if (url != null) {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({'bannerUrl': url}, SetOptions(merge: true));
      if (mounted) _showToast('✦ Banner updated');
    }
  }

  void _toggleDangle() {
    setState(() => _pulled = !_pulled);
    if (_pulled) _showSettingsDrawer(context);
  }

  void _showSettingsDrawer(BuildContext ctx) {
    showModalBottomSheet(
      context: ctx,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _SettingsDrawer(
        ctx: ctx,
        onLogout: () => _showLogoutDialog(ctx),
        onEditProfile: () {
          Navigator.pop(ctx);
          Navigator.push(ctx,
                  MaterialPageRoute(builder: (_) => const EditProfilePage()))
              .then((_) {
            if (mounted) _showToast('✦ Profile updated');
          });
        },
      ),
    ).whenComplete(() {
      if (mounted) setState(() => _pulled = false);
    });
  }

  void _showLogoutDialog(BuildContext ctx) {
    showDialog(
      context: ctx,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: _kSidebarBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.red.withValues(alpha: 0.25)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Leave the Realm?',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('You sure you wanna log out?',
                style: TextStyle(color: Colors.white54)),
            const SizedBox(height: 22),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white54,
                    side:
                        BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('CANCEL',
                      style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(ctx);
                    await FirebaseAuth.instance.signOut();
                    if (ctx.mounted) {
                      Navigator.of(ctx).pushAndRemoveUntil(
                        MaterialPageRoute(
                            builder: (_) => const LoreIntroScreen()),
                        (r) => false,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red.withValues(alpha: 0.8),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('LOG OUT',
                      style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  void _showAchievements() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => const _AchievementsDrawer(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? 'nanami';
    final photoUrl = user?.photoURL;

    return Scaffold(
      backgroundColor: kNight,
      body: Stack(
        clipBehavior: Clip.none,
        children: [
          Column(
            children: [
              Expanded(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ════════════════════════
                    //  LEFT SIDEBAR
                    // ════════════════════════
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
                            _SidebarHeader(
                              photoUrl: photoUrl,
                              displayName: displayName,
                              uploading: _uploading,
                              pulled: _pulled,
                              onAvatarTap: _changeAvatar,
                              onDangleTap: _toggleDangle,
                            ),
                            Expanded(
                              child: SingleChildScrollView(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 16, 16, 32),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _LevelCard(user: user),
                                    _StatsRow(user: user),
                                    _GoldDivider(),
                                    _SidebarInfo(
                                      user: user,
                                      onViewAchievements: _showAchievements,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // ════════════════════════
                    //  RIGHT COLUMN
                    // ════════════════════════
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _BannerArea(
                            tab: _tab,
                            onTap: (t) => setState(() => _tab = t),
                            onChangeBanner: _changeBanner,
                            onArchives: () =>
                                _showToast('✦ Archives coming soon...'),
                          ),
                          Expanded(
                            child: ColoredBox(
                              color: kNight,
                              child: _buildTabContent(user),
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
          // ── Signpost ──
          Positioned(
            bottom: 65,
            right: 0,
            child: _SignpostWidget(
              onStoreTap: () => Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const StorePage())),
              onBookTap: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const BookPage())),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabContent(User? user) {
    if (_tab == 'OC') {
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: user == null
            ? null
            : FirebaseFirestore.instance
                .collection('ocs')
                .where('authorId', isEqualTo: user.uid)
                .where('type', isEqualTo: 'character')
                .orderBy('createdAt', descending: true)
                .snapshots(),
        builder: (_, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: kGold, strokeWidth: 2));
          }
          final docs = (snap.data?.docs ?? [])
              .where(
                  (d) => (d.data()['name'] as String? ?? '').trim().isNotEmpty)
              .toList();
          if (docs.isEmpty) {
            return const _EmptyTab(
                emoji: '📖',
                text: 'No OCs added yet — build your first character!');
          }
          return ListView.builder(
            padding: EdgeInsets.zero,
            itemCount: docs.length,
            itemBuilder: (_, i) => _OcListTile(doc: docs[i]),
          );
        },
      );
    }

    if (_tab == 'BIO') {
      return BioCanvasViewer(uid: user?.uid ?? '');
    }
    if (_tab == 'RP CARD') {
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: user == null
            ? null
            : FirebaseFirestore.instance
                .collection('rp_cards')
                .where('authorId', isEqualTo: user.uid)
                .orderBy('createdAt', descending: true)
                .snapshots(),
        builder: (_, snap) {
          final docs = (snap.data?.docs ?? [])
              .where((d) => (d.data()['status'] as String?) != 'Closed')
              .toList();
          if (docs.isEmpty) {
            return const _EmptyTab(
                emoji: '📖', text: 'No RP plots yet — post your first plot!');
          }
          return ListView.builder(
            padding: EdgeInsets.zero,
            itemCount: docs.length,
            itemBuilder: (_, i) => _RpCardProfileTile(doc: docs[i]),
          );
        },
      );
    }
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: user == null
          ? null
          : FirebaseFirestore.instance
              .collection('posts')
              .where('authorId', isEqualTo: user.uid)
              .orderBy('createdAt', descending: true)
              .snapshots(),
      builder: (_, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const _EmptyTab(
              emoji: '🌙', text: 'no posts yet — share your mischief!');
        }
        return ListView(
          padding: EdgeInsets.zero,
          children: docs.map((d) => FirestorePostCard(doc: d)).toList(),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  SIDEBAR HEADER  (avatar + dangles, no separate banner)
// ─────────────────────────────────────────────
class _SidebarHeader extends StatelessWidget {
  final String? photoUrl;
  final String displayName;
  final bool uploading;
  final bool pulled;
  final VoidCallback onAvatarTap;
  final VoidCallback onDangleTap;

  const _SidebarHeader({
    required this.photoUrl,
    required this.displayName,
    required this.uploading,
    required this.pulled,
    required this.onAvatarTap,
    required this.onDangleTap,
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
      padding: const EdgeInsets.fromLTRB(0, 0, 16, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _WebMoonTrigger(pulled: pulled, onTap: onDangleTap),
            ),
          ),

          // Avatar + name/title — Flexible so it never overflows sidebar width
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 4),
                AvatarSection(
                  photoUrl: photoUrl,
                  displayName: displayName,
                  uploading: uploading,
                  onTap: onAvatarTap,
                ),
                const SizedBox(height: 10),
                Text(displayName,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w300,
                        letterSpacing: 1.0)),
                const SizedBox(height: 2),
                const Text('ARCHITECT OF DREAMS',
                    style: TextStyle(
                        color: kGold,
                        fontSize: 7.5,
                        letterSpacing: 2.5,
                        fontWeight: FontWeight.w500)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  AVATAR SECTION
// ─────────────────────────────────────────────
class AvatarSection extends StatelessWidget {
  final String? photoUrl;
  final String displayName;
  final bool uploading;
  final VoidCallback onTap;

  const AvatarSection({
    required this.photoUrl,
    required this.displayName,
    required this.uploading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(alignment: Alignment.center, children: [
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
            child: uploading
                ? const Center(
                    child:
                        CircularProgressIndicator(color: kGold, strokeWidth: 2))
                : ClipOval(
                    child: photoUrl != null
                        ? Image.network(photoUrl!, fit: BoxFit.cover)
                        : Center(
                            child: Text(
                              displayName.isNotEmpty
                                  ? displayName[0].toUpperCase()
                                  : 'N',
                              style: const TextStyle(
                                  color: kGoldLight,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w300),
                            ),
                          ),
                  ),
          ),
        ),
        // Online dot — Discord style on avatar frame
        Positioned(
          bottom: 1,
          right: 1,
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseAuth.instance.currentUser == null
                ? null
                : FirebaseFirestore.instance
                    .collection('users')
                    .doc(FirebaseAuth.instance.currentUser!.uid)
                    .snapshots(),
            builder: (_, snap) {
              final isOnline = snap.data?.data()?['isOnline'] as bool? ?? false;
              return Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isOnline
                      ? const Color(0xFF86EFAC)
                      : const Color(0xFF6B6B8A),
                  border: Border.all(color: kNight, width: 2.5),
                ),
              );
            },
          ),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────
//  CORNER RUNE
// ─────────────────────────────────────────────
class CornerRune extends StatelessWidget {
  final bool flip, flipY;
  const CornerRune({required this.flip, required this.flipY});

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
//  BANNER AREA  (full-width, tabs inside)
// ─────────────────────────────────────────────
class _BannerArea extends StatelessWidget {
  final String tab;
  final ValueChanged<String> onTap;
  final VoidCallback onChangeBanner;
  final VoidCallback onArchives;

  const _BannerArea({
    required this.tab,
    required this.onTap,
    required this.onChangeBanner,
    required this.onArchives,
  });

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: user == null
          ? null
          : FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .snapshots(),
      builder: (_, snap) {
        final bannerUrl = snap.data?.data()?['bannerUrl'] as String?;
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
                    child: Image.network(bannerUrl, fit: BoxFit.cover)),
              if (bannerUrl != null)
                Positioned.fill(
                    child:
                        Container(color: Colors.black.withValues(alpha: 0.35))),
              // "Change Banner" hint when no image
              if (bannerUrl == null)
                const Center(
                  child: Text('CHANGE BANNER',
                      style: TextStyle(
                          color: Colors.white24,
                          fontSize: 9,
                          letterSpacing: 3)),
                ),
              // Gold shimmer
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
              // Corner runes (top-right, bottom-right only on banner)
              const Positioned(
                  top: 0,
                  right: 0,
                  child: CornerRune(flip: true, flipY: false)),
              const Positioned(
                  bottom: 44,
                  right: 0,
                  child: CornerRune(flip: true, flipY: true)),
              // Tap to change banner
              Positioned.fill(
                child: GestureDetector(
                  onTap: onChangeBanner,
                  behavior: HitTestBehavior.translucent,
                  child: const SizedBox.expand(),
                ),
              ),

              // Tab bar at bottom of banner (same look as web)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: _TabBar(
                  current: tab,
                  onTap: (t) {
                    onTap(t);
                  },
                  onArchives: onArchives,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  TAB BAR  (glassmorphic, sits at banner bottom)
// ─────────────────────────────────────────────
class _TabBar extends StatelessWidget {
  final String current;
  final ValueChanged<String> onTap;
  final VoidCallback onArchives;

  const _TabBar(
      {required this.current, required this.onTap, required this.onArchives});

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
          ...['BIO', 'POSTS', 'OC', 'RP CARD'].map((t) {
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
          GestureDetector(
            onTap: onArchives,
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white.withValues(alpha: 0.09)),
                borderRadius: BorderRadius.circular(7),
              ),
              child: const Text('ARCHIVES',
                  style: TextStyle(
                      color: Colors.white38, fontSize: 9.5, letterSpacing: 2)),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  TOAST
// ─────────────────────────────────────────────
class _ToastWidget extends StatelessWidget {
  final String message;
  const _ToastWidget({required this.message});

  @override
  Widget build(BuildContext context) {
    return Positioned(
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
          child: Text(message,
              style: const TextStyle(
                  color: kGoldLight, fontSize: 10.5, letterSpacing: 2)),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  ACHIEVEMENTS DRAWER
// ─────────────────────────────────────────────
const _kAchievements = [
  ('🌟', 'First Light', 'Your first post'),
  ('🌙', 'Night Wanderer', 'Posted after midnight'),
  ('✦', 'Dream Architect', 'Created 3+ posts'),
  ('🦋', 'Social Butterfly', 'Gained 100 followers'),
  ('📖', 'Lore Keeper', 'Added your first lore'),
  ('🎨', 'Artisan', 'Shared original art'),
];

class _AchievementsDrawer extends StatelessWidget {
  const _AchievementsDrawer();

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
        border: Border(top: BorderSide(color: Color(0x38C9A84C))),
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
            children: _kAchievements.map((a) {
              return Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.025),
                  border: Border.all(color: kGold.withValues(alpha: 0.12)),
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
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  SIGNPOST
// ─────────────────────────────────────────────
class _SignpostWidget extends StatelessWidget {
  final VoidCallback onStoreTap;
  final VoidCallback onBookTap;
  const _SignpostWidget({required this.onStoreTap, required this.onBookTap});

  @override
  Widget build(BuildContext context) {
    const double w = 170.0;
    const double h = w * (1160 / 930);
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        children: [
          Positioned.fill(
              child:
                  Image.asset('assets/icons/signpost.png', fit: BoxFit.fill)),
          Positioned(
            top: h * 0.02,
            left: 0,
            width: w * 0.72,
            height: h * 0.26,
            child: GestureDetector(
                onTap: onStoreTap,
                behavior: HitTestBehavior.opaque,
                child: const SizedBox.expand()),
          ),
          Positioned(
            top: h * 0.28,
            left: w * 0.05,
            width: w * 0.60,
            height: h * 0.15,
            child: GestureDetector(
                onTap: onBookTap,
                behavior: HitTestBehavior.opaque,
                child: const SizedBox.expand()),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  LEVEL CARD
// ─────────────────────────────────────────────
class _LevelCard extends StatelessWidget {
  final User? user;
  const _LevelCard({required this.user});

  @override
  Widget build(BuildContext context) {
    if (user == null) return const SizedBox();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .snapshots(),
      builder: (_, snap) {
        final xp = (snap.data?.data()?['xp'] as num?)?.toInt() ?? 0;
        const xpPerLevel = 500;
        final level = (xp / xpPerLevel).floor() + 1;
        final xpInLevel = xp % xpPerLevel;
        final progress = xpInLevel / xpPerLevel;

        return Container(
          padding: const EdgeInsets.all(13),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.025),
            border: Border.all(color: kGold.withValues(alpha: 0.14)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text('Lv. $level  ✦',
                  style: const TextStyle(
                      color: kGoldLight,
                      fontSize: 10.5,
                      letterSpacing: 1,
                      fontWeight: FontWeight.w600)),
              Text('$xpInLevel / $xpPerLevel XP',
                  style: const TextStyle(color: Colors.white38, fontSize: 9.5)),
            ]),
            const SizedBox(height: 9),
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
      },
    );
  }
}

// ─────────────────────────────────────────────
//  STATS ROW
// ─────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  final User? user;
  const _StatsRow({required this.user});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        border: Border.all(color: kGold.withValues(alpha: 0.11)),
        borderRadius: BorderRadius.circular(14),
        color: Colors.white.withValues(alpha: 0.02),
      ),
      child: Row(children: [
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('follows')
              .where('followerId', isEqualTo: user!.uid)
              .snapshots(),
          builder: (_, s) => _StatBlock(
              value: '${s.data?.docs.length ?? 0}', label: 'FOLLOWING'),
        ),
        _vDivider(),
        StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('follows')
              .where('followingId', isEqualTo: user!.uid)
              .snapshots(),
          builder: (_, s) => _StatBlock(
              value: '${s.data?.docs.length ?? 0}', label: 'FOLLOWERS'),
        ),
        _vDivider(),
        if (user != null)
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('posts')
                .where('authorId', isEqualTo: user!.uid)
                .snapshots(),
            builder: (_, s) => _StatBlock(
                value: '${s.data?.docs.length ?? 0}', label: 'POSTS'),
          )
        else
          const _StatBlock(value: '0', label: 'POSTS'),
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
                  fontSize: 19,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 3),
          Text(label,
              style: const TextStyle(
                  color: Colors.white38, fontSize: 8, letterSpacing: 1.2)),
        ]),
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
      margin: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.transparent, Color(0x38C9A84C), Colors.transparent],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  SIDEBAR INFO
// ─────────────────────────────────────────────
class _SidebarInfo extends StatelessWidget {
  final User? user;
  final VoidCallback onViewAchievements;
  const _SidebarInfo({required this.user, required this.onViewAchievements});

  @override
  Widget build(BuildContext context) {
    if (user == null) return const SizedBox();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user!.uid)
          .snapshots(),
      builder: (_, snap) {
        final d = snap.data?.data() ?? {};
        final age = d['age']?.toString() ?? '—';
        final pronouns = d['pronouns'] as String? ?? '—';
        final timezone = d['timezone'] as String? ?? '—';
        final visitors = <Map<String, dynamic>>[];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _irow('🎂', 'Age', age),
            _irow('🏷️', 'Pronouns', pronouns),
            _irow('🕐', 'Timezone', timezone),
            _irow('📅', 'Joined', 'Apr 2024'),
            _GoldDivider(),
            const Text(':: Recent Visits',
                style:
                    TextStyle(color: _kMuted, fontSize: 8, letterSpacing: 2.5)),
            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(user!.uid)
                  .collection('visitors')
                  .orderBy('visitedAt', descending: true)
                  .limit(4)
                  .snapshots(),
              builder: (_, snap) {
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) return const SizedBox();
                return SizedBox(
                  height: 70,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, i) {
                      final v = docs[i].data();
                      final name = v['username'] as String? ?? '?';
                      final photo = v['photoUrl'] as String?;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(colors: [
                                kRebel.withValues(alpha: 0.5),
                                kGold.withValues(alpha: 0.5),
                              ]),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.1)),
                            ),
                            child: (photo != null && photo.isNotEmpty)
                                ? ClipOval(
                                    child:
                                        Image.network(photo, fit: BoxFit.cover))
                                : Center(
                                    child: Text(
                                      name.isNotEmpty
                                          ? name[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                          color: kGoldLight,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600),
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 5),
                          SizedBox(
                            width: 42,
                            child: Text(name,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: Colors.white70, fontSize: 9.5)),
                          ),
                        ],
                      );
                    },
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: onViewAchievements,
              child: Text('✦ View Achievements',
                  style: TextStyle(
                      color: kGold.withValues(alpha: 0.65),
                      fontSize: 10.5,
                      letterSpacing: 0.5)),
            ),
          ],
        );
      },
    );
  }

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

  Widget _visitorRow(
      String initial, String name, String time, Color fg, Color bg) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
      child: Row(children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: bg,
              border: Border.all(color: Colors.white.withValues(alpha: 0.1))),
          child: Center(
            child: Text(initial,
                style: TextStyle(
                    color: fg, fontSize: 11, fontWeight: FontWeight.w600)),
          ),
        ),
        const SizedBox(width: 9),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(color: Colors.white, fontSize: 11)),
          Text(time,
              style: const TextStyle(color: Colors.white38, fontSize: 9.5)),
        ]),
      ]),
    );
  }
}

// ─────────────────────────────────────────────
//  WEB MOON TRIGGER
// ─────────────────────────────────────────────
class _WebMoonTrigger extends StatefulWidget {
  final bool pulled;
  final VoidCallback onTap;
  const _WebMoonTrigger({required this.pulled, required this.onTap});
  @override
  State<_WebMoonTrigger> createState() => _WebMoonTriggerState();
}

class _WebMoonTriggerState extends State<_WebMoonTrigger>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _slideAnim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 350));
    _slideAnim = Tween<double>(begin: 0, end: 32)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void didUpdateWidget(_WebMoonTrigger old) {
    super.didUpdateWidget(old);
    if (widget.pulled && !old.pulled) {
      _ctrl.forward();
    } else if (!widget.pulled && old.pulled) {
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
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _slideAnim,
        builder: (_, __) {
          final heightFactor = 0.5 + (_slideAnim.value / 32.0) * 0.3;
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
//  SETTINGS DRAWER
// ─────────────────────────────────────────────
class _SettingsDrawer extends StatelessWidget {
  final BuildContext ctx;
  final VoidCallback onLogout;
  final VoidCallback onEditProfile;
  const _SettingsDrawer(
      {required this.ctx, required this.onLogout, required this.onEditProfile});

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
        border: Border(top: BorderSide(color: Color(0x38C9A84C))),
      ),
      padding: EdgeInsets.fromLTRB(
          22, 22, 22, MediaQuery.of(ctx).padding.bottom + 36),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 38,
            height: 3,
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 20),
        const Text('SETTINGS',
            style:
                TextStyle(color: kGoldLight, fontSize: 10, letterSpacing: 4.5)),
        const SizedBox(height: 18),
        _srow('✏️', 'Edit Profile', const Color(0xFFC9A84C), onEditProfile),
        _srow('🔔', 'Notifications', const Color(0xFFC9A84C),
            () => Navigator.pop(context)),
        _srow('🔒', 'Privacy', const Color(0xFFC9A84C),
            () => Navigator.pop(context)),
        _srow('🎨', 'Appearance', const Color(0xFFC9A84C),
            () => Navigator.pop(context)),
        _srow('🛡️', 'Account', const Color(0xFFC9A84C),
            () => Navigator.pop(context)),
        _srow('🚪', 'Log Out', const Color(0xFFF87171), () {
          Navigator.pop(context);
          onLogout();
        }),
      ]),
    );
  }

  Widget _srow(String icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(13)),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 15)),
          const SizedBox(width: 13),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 13.5, fontWeight: FontWeight.w300)),
          const Spacer(),
          Text('›',
              style: TextStyle(
                  color: color.withValues(alpha: 0.25), fontSize: 15)),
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

class _RpCardProfileTile extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _RpCardProfileTile({required this.doc});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final title = d['title'] as String? ?? 'Untitled Plot';
    final description = d['description'] as String? ?? '';
    final tags = List<String>.from(d['tags'] ?? []);
    final status = d['status'] as String? ?? 'Available Now';
    final ocImageUrl = d['ocImageUrl'] as String?;
    final ocName = d['ocName'] as String? ?? '?';

    final statusColor = status == 'Available On' ? kGold : kCatMemes;
    final statusLabel =
        status == 'Available On' ? '📅 Scheduled' : '✦ Available Now';

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => RpCardDetailPage(doc: doc)),
      ),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF2A1F4E).withValues(alpha: 0.85),
              const Color(0xFF1A1035).withValues(alpha: 0.9),
            ],
          ),
          border: Border.all(color: kGold.withValues(alpha: 0.18), width: 1),
          boxShadow: [
            BoxShadow(
              color: kRebel.withValues(alpha: 0.15),
              blurRadius: 12,
              offset: const Offset(0, 3),
            ),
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
            child: ocImageUrl != null
                ? ClipOval(child: Image.network(ocImageUrl, fit: BoxFit.cover))
                : const Center(
                    child: Text('📖', style: TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                    border:
                        Border.all(color: statusColor.withValues(alpha: 0.35)),
                  ),
                  child: Text(statusLabel,
                      style: TextStyle(
                          color: statusColor,
                          fontSize: 8,
                          fontWeight: FontWeight.w700)),
                ),
              ]),
              if (ocName != '?') ...[
                const SizedBox(height: 2),
                Text('as $ocName',
                    style: TextStyle(
                        color: kGold.withValues(alpha: 0.6),
                        fontSize: 10,
                        fontWeight: FontWeight.w600)),
              ],
              if (description.isNotEmpty) ...[
                const SizedBox(height: 3),
                Text(description,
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

