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
import 'oc_lore_page.dart';
import 'bio_editor_page.dart';
import 'admin_panel_page.dart';
import 'realm_coins_page.dart';
import 'achievements_system.dart';

// ── Shared palette (matches web version exactly) ──────────────────────────────
const _kBg = kNight;
const _kCardBg = kDeep;
const _kPurpleRing = kRebel;
const _kPurple2 = kRebelLight;
const _kMuted = Color(0xFF8A7BAA);
const _kDivider = Color(0x38C9A84C);

// ─────────────────────────────────────────────────────────────────────────────
//  MOBILE PROFILE PAGE  (Android-optimised, single-column scroll)
// ─────────────────────────────────────────────────────────────────────────────
class ProfilePageMobile extends StatefulWidget {
  const ProfilePageMobile({super.key});
  @override
  State<ProfilePageMobile> createState() => _ProfilePageMobileState();
}

class _ProfilePageMobileState extends State<ProfilePageMobile>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool _uploading = false;
  int _tabIndex = 0; // 0=BIO 1=POSTS 2=OC 3=LORE

  OverlayEntry? _toastEntry;

  @override
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setupPresence();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (state == AppLifecycleState.resumed) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({'isOnline': true}, SetOptions(merge: true));
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .set({'isOnline': false}, SetOptions(merge: true));
    }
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

  void _showMediaMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        decoration: const BoxDecoration(
          color: kDeep,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: _kDivider)),
        ),
        padding: const EdgeInsets.fromLTRB(22, 16, 22, 36),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 38,
              height: 3,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),
          ListTile(
            leading:
                const Icon(Icons.account_circle_outlined, color: kGoldLight),
            title: const Text("Change Avatar",
                style: TextStyle(color: Colors.white, fontSize: 14)),
            onTap: () {
              Navigator.pop(context);
              _changeAvatar();
            },
          ),
          ListTile(
            leading: const Icon(Icons.image_outlined, color: kGoldLight),
            title: const Text("Change Banner",
                style: TextStyle(color: Colors.white, fontSize: 14)),
            onTap: () {
              Navigator.pop(context);
              _changeBanner();
            },
          ),
        ]),
      ),
    );
  }

  Future<void> _changeAvatar() async {
    final f = await pickImage();
    if (f == null) return;
    setState(() => _uploading = true);
    final user = FirebaseAuth.instance.currentUser!;
    final url = await uploadImage(f, 'avatars/${user.uid}.jpg');
    if (url != null) {
      await user.updatePhotoURL(url);
      await user.reload();
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set(
        {
          'photoUrl': url,
          'username': user.displayName ?? 'rebel',
          'uid': user.uid
        },
        SetOptions(merge: true),
      );
      if (mounted) _showToast('✦ Avatar updated');
      AchievementService.evaluate(user.uid);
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
      AchievementService.evaluate(user.uid);
    }
  }

  void _openSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _SettingsSheet(
        onLogout: () => _confirmLogout(),
        onEditProfile: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const EditProfilePage()),
          ).then((saved) {
            if (!mounted) return;
            setState(() {});
            if (saved == true) _showToast('✦ Profile updated');
          });
        },
      ),
    );
  }

  void _confirmLogout() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: _kCardBg,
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
                  onPressed: () => Navigator.pop(context),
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
                    Navigator.pop(context);
                    final u = FirebaseAuth.instance.currentUser;
                    if (u != null) {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(u.uid)
                          .set({'isOnline': false}, SetOptions(merge: true));
                    }
                    await FirebaseAuth.instance.signOut();
                    if (mounted) {
                      Navigator.of(context).pushAndRemoveUntil(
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
      builder: (_) => const AchievementsSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final displayName = user?.displayName ?? 'nanami';
    final photoUrl = user?.photoURL;

    return Scaffold(
      backgroundColor: _kBg,
      body: Stack(
        children: [
          // ── Main content ──
          Column(
            children: [
              _MobileBanner(
                photoUrl: photoUrl,
                displayName: displayName,
                uploading: _uploading,
                onAvatarTap: _showMediaMenu,
                onBannerTap: () {},
                onSettingsTap: _openSettings,
                user: user,
              ),
              _IdentityBlock(displayName: displayName, user: user),
              _MobileStatsRow(
                  user: user, onViewAchievements: _showAchievements),
              _InfoCardsRow(user: user),
              _GoldDivider(),
              _TabBarHeader(
                currentIndex: _tabIndex,
                onTap: (i) => setState(() => _tabIndex = i),
              ),
              Expanded(
                child: _buildTabBody(user),
              ),
            ],
          ),

          // ── Signpost ──
          Positioned(
            bottom: MediaQuery.of(context).padding.bottom + -3,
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

  Widget _buildTabBody(User? user) {
    switch (_tabIndex) {
      case 2:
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
            if (snap.hasError) {
              return Center(
                  child: Text('Error: ${snap.error}',
                      style: const TextStyle(color: Colors.red)));
            }
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: CircularProgressIndicator(color: kGold));
            }
            final docs = (snap.data?.docs ?? [])
                .where((d) =>
                    (d.data()['name'] as String? ?? '').trim().isNotEmpty)
                .toList();
            if (docs.isEmpty)
              return const _EmptyTab(
                  emoji: '📖',
                  text: 'No OCs yet — build your first character!');
            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: docs.length,
              itemBuilder: (_, i) => _OcListTile(doc: docs[i]),
            );
          },
        );
      case 3:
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
            if (docs.isEmpty)
              return const _EmptyTab(
                  emoji: '📖', text: 'No RP plots yet — post your first plot!');
            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 80),
              itemCount: docs.length,
              itemBuilder: (_, i) => _RpCardProfileTile(doc: docs[i]),
            );
          },
        );
      case 0:
        return BioCanvasViewer(uid: user?.uid ?? '');
      default:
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
            return ListView.builder(
              padding: const EdgeInsets.only(bottom: 80),
              physics: const BouncingScrollPhysics(),
              itemCount: docs.length,
              itemBuilder: (_, i) => FirestorePostCard(doc: docs[i]),
            );
          },
        );
    }
  }
}

// ─────────────────────────────────────────────
//  MOBILE BANNER  (banner image + avatar overlap at bottom-left)
// ─────────────────────────────────────────────
class _MobileBanner extends StatelessWidget {
  final String? photoUrl;
  final String displayName;
  final bool uploading;
  final VoidCallback onAvatarTap, onBannerTap, onSettingsTap;
  final User? user;

  const _MobileBanner({
    required this.photoUrl,
    required this.displayName,
    required this.uploading,
    required this.onAvatarTap,
    required this.onBannerTap,
    required this.onSettingsTap,
    required this.user,
  });

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: user == null
          ? null
          : FirebaseFirestore.instance
              .collection('users')
              .doc(user!.uid)
              .snapshots(),
      builder: (_, snap) {
        final bannerUrl = snap.data?.data()?['bannerUrl'] as String?;
        return SizedBox(
          height: 110 + topPad,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Banner background
              Positioned.fill(
                child: GestureDetector(
                  onTap: onBannerTap,
                  child: Container(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          kSurface,
                          kNight,
                          kDeep,
                        ],
                      ),
                    ),
                    child: bannerUrl != null
                        ? Stack(children: [
                            Positioned.fill(
                                child: Image.network(bannerUrl,
                                    fit: BoxFit.cover)),
                            Positioned.fill(
                                child: Container(
                                    color:
                                        Colors.black.withValues(alpha: 0.35))),
                          ])
                        : const SizedBox.expand(),
                  ),
                ),
              ),
              // Purple radial overlay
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
              // Moon & stars image (top-right) — tapping opens settings
              Positioned(
                top: 0,
                left: -20,
                child: _MoonSettingsTrigger(onTap: onSettingsTap),
              ),

              Positioned(
                bottom: -36,
                left: 8,
                child: _MobileAvatar(
                  photoUrl: photoUrl,
                  displayName: displayName,
                  uploading: uploading,
                  onTap: onAvatarTap,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MoonSettingsTrigger extends StatefulWidget {
  final VoidCallback onTap;
  const _MoonSettingsTrigger({required this.onTap});
  @override
  State<_MoonSettingsTrigger> createState() => _MoonSettingsTriggerState();
}

class _MoonSettingsTriggerState extends State<_MoonSettingsTrigger>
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
//  MOBILE AVATAR
// ─────────────────────────────────────────────
class _MobileAvatar extends StatelessWidget {
  final String? photoUrl;
  final String displayName;
  final bool uploading;
  final VoidCallback onTap;

  const _MobileAvatar({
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
            decoration:
                const BoxDecoration(shape: BoxShape.circle, color: kNight),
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
                                  fontSize: 24,
                                  fontWeight: FontWeight.w300),
                            ),
                          ),
                  ),
          ),
        ),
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
                width: 16,
                height: 16,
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
//  IDENTITY BLOCK  (name + title, sits right of avatar)
// ─────────────────────────────────────────────
class _IdentityBlock extends StatelessWidget {
  final String displayName;
  final User? user;
  const _IdentityBlock({
    required this.displayName,
    required this.user,
  });

  static const _visitors = <(String, Color, Color)>[];

  @override
  Widget build(BuildContext context) {
    return Padding(
      // FIND THIS:
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const SizedBox(width: 80), // avatar space
          // Name + clan
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Flexible(
                    child: Text(displayName,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.5)),
                  ),
                  const SizedBox(width: 8),
                  StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    stream: user == null
                        ? null
                        : FirebaseFirestore.instance
                            .collection('users')
                            .doc(user!.uid)
                            .snapshots(),
                    builder: (_, snap) {
                      final coins =
                          (snap.data?.data()?['sheckels'] as num?)?.toInt() ??
                              (snap.data?.data()?['coins'] as num?)?.toInt() ??
                              0;
                      final lunas =
                          (snap.data?.data()?['lunas'] as num?)?.toInt() ?? 0;
                      return GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const RealmCoinsPage()),
                        ),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: kGold.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                            border:
                                Border.all(color: kGold.withValues(alpha: 0.3)),
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Image.asset('assets/images/sheckels.png',
                                width: 13, height: 13),
                            const SizedBox(width: 4),
                            Text('$coins',
                                style: const TextStyle(
                                    color: Colors.white70,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(width: 8),
                            Image.asset('assets/images/lunas.png',
                                width: 13, height: 13),
                            const SizedBox(width: 4),
                            Text('$lunas',
                                style: const TextStyle(
                                    color: kGoldLight,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700)),
                          ]),
                        ),
                      );
                    },
                  ),
                ]),
                const SizedBox(height: 2),
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: user == null
                      ? null
                      : FirebaseFirestore.instance
                          .collection('users')
                          .doc(user!.uid)
                          .snapshots(),
                  builder: (_, snap) {
                    final clan =
                        snap.data?.data()?['clan'] as String? ?? 'CLAN NAME';
                    return Text(clan,
                        style: const TextStyle(
                            color: _kMuted,
                            fontSize: 9,
                            letterSpacing: 2.5,
                            fontWeight: FontWeight.w500));
                  },
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Visitor bubbles (right side) — real Firestore data
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: user == null
                ? null
                : FirebaseFirestore.instance
                    .collection('users')
                    .doc(user!.uid)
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
                              border: Border.all(color: _kBg, width: 1.5),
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
    );
  }
}

// ─────────────────────────────────────────────
//  MOBILE STATS ROW
// ─────────────────────────────────────────────
class _MobileStatsRow extends StatelessWidget {
  final User? user;
  final VoidCallback onViewAchievements;
  const _MobileStatsRow({required this.user, required this.onViewAchievements});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 0),
      constraints: const BoxConstraints(maxWidth: double.infinity),
      padding: const EdgeInsets.symmetric(vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.02),
        border: Border.all(color: kGold.withValues(alpha: 0.11)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(children: [
        // Level block
        Expanded(
          flex: 2,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(children: [
              const SizedBox(height: 5),
              GestureDetector(
                onTap: onViewAchievements,
                child: Text('VIEW ACHIEVEMENTS',
                    style: TextStyle(
                        color: kGold.withValues(alpha: 0.55),
                        fontSize: 6.5,
                        letterSpacing: 1.2)),
              ),
            ]),
          ),
        ),
        _vDivider(),
        _StatBlock(label: 'POSTS', streamUser: user),

        _vDivider(),
        StreamBuilder<QuerySnapshot>(
          stream: user == null
              ? null
              : FirebaseFirestore.instance
                  .collection('follows')
                  .where('followingId', isEqualTo: user!.uid)
                  .snapshots(),
          builder: (_, s) => _StatValue(
              value: '${s.data?.docs.length ?? 0}', label: 'FOLLOWERS'),
        ),
        _vDivider(),
        StreamBuilder<QuerySnapshot>(
          stream: user == null
              ? null
              : FirebaseFirestore.instance
                  .collection('follows')
                  .where('followerId', isEqualTo: user!.uid)
                  .snapshots(),
          builder: (_, s) => _StatValue(
              value: '${s.data?.docs.length ?? 0}', label: 'FOLLOWING'),
        ),
      ]),
    );
  }

  Widget _xpBar() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(2),
      child: Container(
        width: 48,
        height: 3,
        color: Colors.white.withValues(alpha: 0.07),
        child: const FractionallySizedBox(
          alignment: Alignment.centerLeft,
          widthFactor: 0.0,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  colors: [Color(0xFF8A6A2A), kGold, kGoldLight]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _vDivider() =>
      Container(width: 1, height: 38, color: kGold.withValues(alpha: 0.08));
}

class _StatBlock extends StatelessWidget {
  final String label;
  final User? streamUser;
  const _StatBlock({required this.label, required this.streamUser});

  @override
  Widget build(BuildContext context) {
    if (streamUser == null) return const _StatValue(value: '0', label: 'POSTS');
    return Expanded(
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('posts')
            .where('authorId', isEqualTo: streamUser!.uid)
            .snapshots(),
        builder: (_, s) => _StatValue(
          value: '${s.data?.docs.length ?? 0}',
          label: label,
        ),
      ),
    );
  }
}

class _StatValue extends StatelessWidget {
  final String value, label;
  const _StatValue({required this.value, required this.label});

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
//  INFO CARDS ROW  (Age / Pronouns / Timezone / Joined)
// ─────────────────────────────────────────────
class _InfoCardsRow extends StatelessWidget {
  final User? user;
  const _InfoCardsRow({required this.user});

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
        final timezone = d['timezone'] as String? ?? 'UTC+8';
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            _InfoCard(emoji: '🎂', label: 'AGE', value: age),
            const SizedBox(width: 8),
            _InfoCard(emoji: '🏷️', label: 'PRONOUNS', value: pronouns),
            const SizedBox(width: 8),
            _InfoCard(emoji: '🕐', label: 'TIMEZONE', value: timezone),
            const SizedBox(width: 8),
            const _InfoCard(emoji: '📅', label: 'DATE JOINED', value: '—'),
          ]),
        );
      },
    );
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
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.025),
          border: Border.all(color: kGold.withValues(alpha: 0.10)),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(
                  color: _kMuted, fontSize: 8, letterSpacing: 1.2),
              overflow: TextOverflow.ellipsis),
          const SizedBox(height: 5),
          Row(children: [
            Text(emoji, style: const TextStyle(fontSize: 11)),
            const SizedBox(width: 5),
            Expanded(
              child: Text(value,
                  style: const TextStyle(color: Colors.white70, fontSize: 10.5),
                  overflow: TextOverflow.ellipsis),
            ),
          ]),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  RECENT VISITORS
// ─────────────────────────────────────────────
class _RecentVisitors extends StatelessWidget {
  final VoidCallback onViewAchievements;
  const _RecentVisitors({required this.onViewAchievements});

  static const _visitors = <(String, String, String, Color, Color)>[];
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Text('RECENT VISITORS',
              style:
                  TextStyle(color: _kMuted, fontSize: 8, letterSpacing: 2.5)),
          const Spacer(),
          GestureDetector(
            onTap: onViewAchievements,
            child: Text('VIEW ACHIEVEMENTS',
                style: TextStyle(
                    color: kGold.withValues(alpha: 0.65),
                    fontSize: 8,
                    letterSpacing: 1.5)),
          ),
        ]),
        const SizedBox(height: 12),
        Row(
          children: _visitors.map((v) {
            return Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Column(children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: v.$5,
                    border:
                        Border.all(color: Colors.white.withValues(alpha: 0.1)),
                  ),
                  child: Center(
                    child: Text(v.$1,
                        style: TextStyle(
                            color: v.$4,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(height: 4),
                Text(v.$2,
                    style:
                        const TextStyle(color: Colors.white70, fontSize: 9.5)),
                Text(v.$3,
                    style:
                        const TextStyle(color: Colors.white38, fontSize: 8.5)),
              ]),
            );
          }).toList(),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────
//  STICKY TAB BAR DELEGATE
// ─────────────────────────────────────────────
class _TabBarHeader extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  static const _tabs = ['BIO', 'POSTS', 'OC', 'RP CARD'];
  const _TabBarHeader({required this.currentIndex, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: kNight.withValues(alpha: 0.93),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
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
            Container(
              margin: const EdgeInsets.only(left: 8, right: 12),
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
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  SETTINGS SHEET
// ─────────────────────────────────────────────
class _SettingsSheet extends StatelessWidget {
  final VoidCallback onLogout, onEditProfile;
  const _SettingsSheet({required this.onLogout, required this.onEditProfile});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kDeep, kNight],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: _kDivider)),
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
        const Text('SETTINGS',
            style:
                TextStyle(color: kGoldLight, fontSize: 10, letterSpacing: 4.5)),
        const SizedBox(height: 18),
        _srow(context, '✏️', 'Edit Profile', kGoldLight, onEditProfile),
        _srow(context, '🔔', 'Notifications', kGoldLight,
            () => Navigator.pop(context)),
        _srow(
            context, '🔒', 'Privacy', kGoldLight, () => Navigator.pop(context)),
        _srow(context, '🎨', 'Appearance', kGoldLight,
            () => Navigator.pop(context)),
        _srow(context, '🛡️', 'Account', kGoldLight,
            () => Navigator.pop(context)),
        // ── Hidden admin entry ──
        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: FirebaseAuth.instance.currentUser == null
              ? null
              : FirebaseFirestore.instance
                  .collection('users')
                  .doc(FirebaseAuth.instance.currentUser!.uid)
                  .snapshots(),
          builder: (_, snap) {
            final d = snap.data?.data() ?? {};
            final isAdmin = d['isAdmin'] == true;
            final isMod = d['isModerator'] == true;
            if (!isAdmin && !isMod) return const SizedBox();
            return _srow(
              context,
              '🔧',
              'System',
              isAdmin ? const Color(0xFFD4A843) : const Color(0xFF4A6FA5),
              () {
                Navigator.pop(context);
                Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const AdminPanelPage()));
              },
            );
          },
        ),
        _srow(context, '🚪', 'Log Out', const Color(0xFFF87171), () {
          Navigator.pop(context);
          onLogout();
        }),
      ]),
    );
  }

  Widget _srow(BuildContext ctx, String icon, String label, Color color,
      VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(13)),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 16)),
          const SizedBox(width: 13),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 14, fontWeight: FontWeight.w300)),
          const Spacer(),
          Text('›',
              style:
                  TextStyle(color: color.withValues(alpha: 0.3), fontSize: 16)),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  ACHIEVEMENTS SHEET
// ─────────────────────────────────────────────
const _kAchievements = [
  ('🌟', 'First Light', 'Your first post'),
  ('🌙', 'Night Wanderer', 'Posted after midnight'),
  ('✦', 'Dream Architect', 'Created 3+ posts'),
  ('🦋', 'Social Butterfly', 'Gained 100 followers'),
  ('📖', 'Lore Keeper', 'Added your first lore'),
  ('🎨', 'Artisan', 'Shared original art'),
];

class _AchievementsSheet extends StatelessWidget {
  const _AchievementsSheet();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kDeep, kNight],
        ),
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: _kDivider)),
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
            style:
                TextStyle(color: kGoldLight, fontSize: 10, letterSpacing: 4.5)),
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
      ]),
    );
  }
}

// ─────────────────────────────────────────────
//  SIGNPOST
// ─────────────────────────────────────────────
class _SignpostWidget extends StatelessWidget {
  final VoidCallback onStoreTap, onBookTap;
  const _SignpostWidget({required this.onStoreTap, required this.onBookTap});

  @override
  Widget build(BuildContext context) {
    const double w = 90.0;
    const double h = w * (1160 / 930);
    return SizedBox(
      width: w,
      height: h,
      child: Stack(children: [
        Positioned.fill(
            child: Image.asset('assets/icons/signpost.png', fit: BoxFit.fill)),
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
      ]),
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
      margin: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.transparent, _kDivider, Colors.transparent],
        ),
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
      bottom: 100,
      left: 0,
      right: 0,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
          decoration: BoxDecoration(
            color: kDeep.withValues(alpha: 0.97),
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
//  EMPTY TAB
// ─────────────────────────────────────────────
class _EmptyTab extends StatelessWidget {
  final String emoji, text;
  const _EmptyTab({required this.emoji, required this.text});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.only(left: 24, right: 24, bottom: 120),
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
              kSurface.withValues(alpha: 0.85),
              kDeep.withValues(alpha: 0.9),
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
