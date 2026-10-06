import '../constants.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../themes.dart';
import 'chat_room_page.dart';

// ═══════════════════════════════════════════════════════════
//  PORTALS DESKTOP PAGE  — discovery only, no bottom nav
//  Wrap in Scaffold(body: ...) from your router.
//  Usage in portals_page.dart build():
//    if (MediaQuery.of(context).size.width >= 900)
//      return const PortalsDesktopPage();
// ═══════════════════════════════════════════════════════════
class PortalsDesktopPage extends StatefulWidget {
  const PortalsDesktopPage({super.key});

  @override
  State<PortalsDesktopPage> createState() => _PortalsDesktopPageState();
}

class _PortalsDesktopPageState extends State<PortalsDesktopPage>
    with TickerProviderStateMixin {
  // glow pulse on arch
  late final AnimationController _glowCtrl;
  late final Animation<double> _glowAnim;

  // crossfade between hero portals
  late final AnimationController _fadeCtrl;
  late final Animation<double> _fadeAnim;

  final TextEditingController _searchCtrl = TextEditingController();
  String _searchQuery = '';
  int _selectedIndex = 0;
  int _sidebarTab = 0; // 0 = popular, 1 = my worlds

  // info popout
  bool _showInfo = false;

  // for crossfade — track previous portal data
  Map<String, dynamic>? _prevData;
  String? _prevId;

  @override
  void initState() {
    super.initState();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _glowAnim = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..value = 1.0;
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeInOut);
  }

  @override
  void dispose() {
    _glowCtrl.dispose();
    _fadeCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Color _portalColor(int index) {
    const colors = [
      Color(0xFF7B4DE8),
      Color(0xFF9B59E8),
      Color(0xFFC45018),
      Color(0xFF0F6E56),
      Color(0xFF993556),
      Color(0xFF5B4F9E),
    ];
    return colors[index % colors.length];
  }

  void _selectPortal(
      int index, List<QueryDocumentSnapshot<Map<String, dynamic>>> portals) {
    if (index == _selectedIndex) return;
    // crossfade out → update → crossfade in
    _fadeCtrl.reverse().then((_) {
      if (mounted) {
        setState(() {
          _selectedIndex = index;
          _showInfo = false;
        });
        _fadeCtrl.forward();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;

    return Scaffold(
      // ── NO bottom nav, NO app bar ─────────────────────
      backgroundColor: kNight,
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('portals')
            .where('isPublic', isEqualTo: true)
            .limit(30)
            .snapshots(),
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(
                child: CircularProgressIndicator(color: kRebel));
          }

          final allPortals = snap.data?.docs ?? [];
          final portals = _searchQuery.isEmpty
              ? allPortals
              : allPortals.where((d) {
                  final name =
                      (d.data()['name'] as String? ?? '').toLowerCase();
                  final desc =
                      (d.data()['description'] as String? ?? '').toLowerCase();
                  return name.contains(_searchQuery) ||
                      desc.contains(_searchQuery);
                }).toList();

          final safeIndex =
              _selectedIndex.clamp(0, portals.isEmpty ? 0 : portals.length - 1);
          final featuredDoc = portals.isEmpty ? null : portals[safeIndex];
          final featured = featuredDoc?.data();
          final featuredId = featuredDoc?.id;
          final accent = _portalColor(safeIndex);

          return Row(
            children: [
              // ══════════════════════════════════════
              //  SIDEBAR  (260 px)
              // ══════════════════════════════════════
              SizedBox(
                width: 260,
                child: Container(
                  color: const Color(0xFF0D0818),
                  child: Column(
                    children: [
                      // ── Search ────────────────────
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
                        child: _SearchField(
                          controller: _searchCtrl,
                          query: _searchQuery,
                          onChanged: (v) => setState(() {
                            _searchQuery = v.toLowerCase().trim();
                            _selectedIndex = 0;
                          }),
                          onClear: () {
                            _searchCtrl.clear();
                            setState(() => _searchQuery = '');
                          },
                        ),
                      ),

                      // ── Tabs ──────────────────────
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                        child: Row(
                          children: [
                            _TabChip(
                              label: '🔥 Popular',
                              active: _sidebarTab == 0,
                              onTap: () => setState(() => _sidebarTab = 0),
                            ),
                            const SizedBox(width: 6),
                            _TabChip(
                              label: '📚 My Worlds',
                              active: _sidebarTab == 1,
                              onTap: () => setState(() => _sidebarTab = 1),
                            ),
                          ],
                        ),
                      ),

                      // ── Portal list ───────────────
                      Expanded(
                        child: _sidebarTab == 0
                            ? _PopularList(
                                portals: portals,
                                selectedIndex: safeIndex,
                                onSelect: (i) => _selectPortal(i, portals),
                                portalColor: _portalColor,
                              )
                            : _MyWorldsList(
                                me: me,
                                portalColor: _portalColor,
                              ),
                      ),
                    ],
                  ),
                ),
              ),

              // ══════════════════════════════════════
              //  HERO PANEL
              // ══════════════════════════════════════
              Expanded(
                child: featured == null
                    ? const _EmptyHero()
                    : GestureDetector(
                        // tap anywhere on the arch area to toggle info
                        onTap: () => setState(() => _showInfo = !_showInfo),
                        child: Stack(
                          children: [
                            // ── Full-bleed portaldesktop.png ──
                            Positioned.fill(
                              child: FadeTransition(
                                opacity: _fadeAnim,
                                child: Image.asset(
                                  'assets/images/portaldesktop.png',
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),

                            // ── Dark gradient overlay (bottom heavy) ──
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Colors.black.withValues(alpha: 0.1),
                                      Colors.black.withValues(alpha: 0.2),
                                      kNight.withValues(alpha: 0.85),
                                    ],
                                    stops: const [0, 0.55, 1],
                                  ),
                                ),
                              ),
                            ),

                            // ── Portal name + wanderers (crossfaded) ──
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              top: 0,
                              child: FadeTransition(
                                opacity: _fadeAnim,
                                child: _HeroOverlay(
                                  data: featured,
                                  accentColor: accent,
                                  glowAnim: _glowAnim,
                                ),
                              ),
                            ),

                            // ── Info pop-out panel ────────────────────
                            AnimatedPositioned(
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOutCubic,
                              left: 0,
                              right: 0,
                              bottom: _showInfo ? 0 : -340,
                              child: _InfoPopout(
                                data: featured,
                                portalId: featuredId!,
                                accentColor: accent,
                                me: me,
                                onClose: () =>
                                    setState(() => _showInfo = false),
                              ),
                            ),

                            // ── "tap to discover" hint when no popout ──
                            if (!_showInfo)
                              Positioned(
                                bottom: 28,
                                left: 0,
                                right: 0,
                                child: FadeTransition(
                                  opacity: _fadeAnim,
                                  child: Center(
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 8),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.35),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.1)),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.touch_app_outlined,
                                              color: Colors.white
                                                  .withValues(alpha: 0.4),
                                              size: 14),
                                          const SizedBox(width: 6),
                                          Text(
                                            'tap the portal to discover',
                                            style: TextStyle(
                                              color: Colors.white
                                                  .withValues(alpha: 0.4),
                                              fontSize: 12,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  SIDEBAR HEADER  — logo only, no search row duplicate
// ═══════════════════════════════════════════════════════════
class _SidebarHeader extends StatelessWidget {
  const _SidebarHeader();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)),
        ),
      ),
      child: Row(
        children: [
          // Moon + stars decoration
          SizedBox(
            width: 26,
            height: 30,
            child: Stack(
              children: [
                Positioned(
                  bottom: 2,
                  left: 2,
                  child: Icon(Icons.nightlight_round,
                      color: kGold.withValues(alpha: 0.9), size: 18),
                ),
                Positioned(
                    top: 0,
                    right: 0,
                    child: Icon(Icons.star,
                        color: kGold.withValues(alpha: 0.7), size: 6)),
                Positioned(
                    top: 8,
                    left: 0,
                    child: Icon(Icons.star,
                        color: kGold.withValues(alpha: 0.5), size: 4)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          RichText(
            text: const TextSpan(
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              children: [
                TextSpan(text: 'Mynx', style: TextStyle(color: kGold)),
                TextSpan(
                    text: ' Portals', style: TextStyle(color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  SEARCH FIELD
// ═══════════════════════════════════════════════════════════
class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _SearchField({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(color: Colors.white, fontSize: 12),
        decoration: InputDecoration(
          hintText: 'Search portals...',
          hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.25), fontSize: 12),
          prefixIcon: Icon(Icons.search,
              color: Colors.white.withValues(alpha: 0.3), size: 15),
          suffixIcon: query.isNotEmpty
              ? GestureDetector(
                  onTap: onClear,
                  child: Icon(Icons.close,
                      color: Colors.white.withValues(alpha: 0.3), size: 13),
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 9),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  TAB CHIP
// ═══════════════════════════════════════════════════════════
class _TabChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _TabChip(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: active
                ? kRebel.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: active
                  ? kRebel.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: active ? kRebel : Colors.white38,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  POPULAR LIST
// ═══════════════════════════════════════════════════════════
class _PopularList extends StatelessWidget {
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> portals;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final Color Function(int) portalColor;

  const _PopularList({
    required this.portals,
    required this.selectedIndex,
    required this.onSelect,
    required this.portalColor,
  });

  @override
  Widget build(BuildContext context) {
    if (portals.isEmpty) {
      return Center(
          child: Text('No portals yet',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3), fontSize: 12)));
    }

    final rankColors = [
      const Color(0xFFB8860B),
      const Color(0xFF888888),
      const Color(0xFFC45018),
    ];

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
      physics: const BouncingScrollPhysics(),
      itemCount: portals.length,
      itemBuilder: (_, i) {
        final d = portals[i].data();
        final name = d['name'] as String? ?? 'Portal';
        final owner = d['creatorUsername'] ?? d['ownerName'] ?? 'rebel';
        final views = d['viewCount'] as int? ??
            List<String>.from(d['members'] ?? []).length;
        final bgImageUrl = d['bgImageUrl'] as String?;
        final accent = portalColor(i);
        final rankColor = rankColors[i % rankColors.length];
        final isSelected = i == selectedIndex;

        return GestureDetector(
          onTap: () => onSelect(i),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.only(bottom: 5),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? accent.withValues(alpha: 0.14)
                  : Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: isSelected
                    ? accent.withValues(alpha: 0.45)
                    : Colors.white.withValues(alpha: 0.05),
              ),
            ),
            child: Row(
              children: [
                // Thumbnail
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    color: accent.withValues(alpha: 0.25),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: bgImageUrl != null && bgImageUrl.isNotEmpty
                        ? Image.network(bgImageUrl, fit: BoxFit.cover)
                        : Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [
                                accent.withValues(alpha: 0.6),
                                accent.withValues(alpha: 0.2),
                              ]),
                            ),
                          ),
                  ),
                ),
                const SizedBox(width: 7),
                // Rank
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: rankColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                    border:
                        Border.all(color: rankColor.withValues(alpha: 0.45)),
                  ),
                  child: Center(
                    child: Text('${i + 1}',
                        style: TextStyle(
                            color: rankColor,
                            fontSize: 9,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
                const SizedBox(width: 7),
                // Name + owner
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis),
                      const SizedBox(height: 1),
                      Row(
                        children: [
                          Text('by @$owner',
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.38),
                                  fontSize: 10)),
                          const SizedBox(width: 3),
                          Icon(Icons.verified_rounded, color: accent, size: 9),
                        ],
                      ),
                    ],
                  ),
                ),
                // Views
                Icon(Icons.remove_red_eye_outlined,
                    color: Colors.white.withValues(alpha: 0.28), size: 11),
                const SizedBox(width: 3),
                Text(
                  views >= 1000
                      ? '${(views / 1000).toStringAsFixed(1)}K'
                      : '$views',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.38),
                      fontSize: 10),
                ),
                const SizedBox(width: 6),
                Icon(Icons.bookmark_border_rounded,
                    color: Colors.white.withValues(alpha: 0.28), size: 14),
              ],
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  MY WORLDS LIST
// ═══════════════════════════════════════════════════════════
class _MyWorldsList extends StatefulWidget {
  final User? me;
  final Color Function(int) portalColor;
  const _MyWorldsList({required this.me, required this.portalColor});

  @override
  State<_MyWorldsList> createState() => _MyWorldsListState();
}

class _MyWorldsListState extends State<_MyWorldsList> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final me = widget.me;
    if (me == null) {
      return Center(
          child: Text('Sign in to see your worlds',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3), fontSize: 12)));
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
          child: Row(
            children: [
              _MiniTab(
                  label: 'Joined',
                  active: _tab == 0,
                  onTap: () => setState(() => _tab = 0)),
              const SizedBox(width: 6),
              _MiniTab(
                  label: 'Created',
                  active: _tab == 1,
                  onTap: () => setState(() => _tab = 1)),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _tab == 0
                ? FirebaseFirestore.instance
                    .collection('portals')
                    .where('members', arrayContains: me.uid)
                    .limit(20)
                    .snapshots()
                : FirebaseFirestore.instance
                    .collection('portals')
                    .where('createdBy', isEqualTo: me.uid)
                    .limit(20)
                    .snapshots(),
            builder: (ctx, snap) {
              if (snap.connectionState == ConnectionState.waiting) {
                return const Center(
                    child: CircularProgressIndicator(
                        color: kRebel, strokeWidth: 2));
              }
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return Center(
                  child: Text(
                    _tab == 0
                        ? 'No worlds joined yet'
                        : 'No worlds created yet',
                    style: const TextStyle(color: Colors.white38, fontSize: 11),
                  ),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
                physics: const BouncingScrollPhysics(),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final d = docs[i].data();
                  final name = d['name'] as String? ?? 'Portal';
                  final bgImageUrl = d['bgImageUrl'] as String?;
                  final accent = widget.portalColor(i);
                  final memberCount =
                      List<String>.from(d['members'] ?? []).length;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 5),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: accent.withValues(alpha: 0.18)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [
                              accent.withValues(alpha: 0.9),
                              accent.withValues(alpha: 0.4),
                            ]),
                          ),
                          child: ClipOval(
                            child: bgImageUrl != null && bgImageUrl.isNotEmpty
                                ? Image.network(bgImageUrl, fit: BoxFit.cover)
                                : Center(
                                    child: Text(
                                      name
                                          .substring(0, name.length.clamp(0, 2))
                                          .toUpperCase(),
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w800),
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(name,
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis),
                        ),
                        Text('$memberCount',
                            style: TextStyle(
                                color: accent,
                                fontSize: 10,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(width: 2),
                        Icon(Icons.people_outline, color: accent, size: 10),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _MiniTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  const _MiniTab(
      {required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          padding: const EdgeInsets.symmetric(vertical: 5),
          decoration: BoxDecoration(
            color: active ? kGold.withValues(alpha: 0.12) : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: active
                  ? kGold.withValues(alpha: 0.35)
                  : Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Text(label,
              textAlign: TextAlign.center,
              style: TextStyle(
                  color: active ? kGold : Colors.white38,
                  fontSize: 10,
                  fontWeight: FontWeight.w700)),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  HERO OVERLAY  — name + wanderers centred on top of image
// ═══════════════════════════════════════════════════════════
class _HeroOverlay extends StatelessWidget {
  final Map<String, dynamic> data;
  final Color accentColor;
  final Animation<double> glowAnim;

  const _HeroOverlay({
    required this.data,
    required this.accentColor,
    required this.glowAnim,
  });

  @override
  Widget build(BuildContext context) {
    final name = data['name'] as String? ?? 'Portal';
    final owner = data['creatorUsername'] ?? data['ownerName'] ?? 'rebel';
    final members = List<String>.from(data['members'] ?? []);
    final memberCount = members.length;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // push text down into the arch opening
          const SizedBox(height: 80),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              shadows: [Shadow(blurRadius: 16, color: Colors.black54)],
            ),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text('by @$owner',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.6),
                      fontSize: 12)),
              const SizedBox(width: 4),
              Icon(Icons.verified_rounded, color: accentColor, size: 12),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: glowAnim,
            builder: (_, __) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: accentColor.withValues(alpha: glowAnim.value * 0.6)),
                boxShadow: [
                  BoxShadow(
                    color: accentColor.withValues(alpha: glowAnim.value * 0.25),
                    blurRadius: 12,
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.diamond_outlined, color: accentColor, size: 13),
                  const SizedBox(width: 6),
                  Text(
                    memberCount >= 1000
                        ? '${(memberCount / 1000).toStringAsFixed(1)}K wanderers'
                        : '$memberCount wanderers',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 12,
                        fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  INFO POPOUT  — slides up from bottom on tap
// ═══════════════════════════════════════════════════════════
class _InfoPopout extends StatefulWidget {
  final Map<String, dynamic> data;
  final String portalId;
  final Color accentColor;
  final User? me;
  final VoidCallback onClose;

  const _InfoPopout({
    required this.data,
    required this.portalId,
    required this.accentColor,
    required this.me,
    required this.onClose,
  });

  @override
  State<_InfoPopout> createState() => _InfoPopoutState();
}

class _InfoPopoutState extends State<_InfoPopout> {
  bool _joining = false;
  bool _isMemberLocal = false;

  @override
  void initState() {
    super.initState();
    final me = widget.me;
    if (me != null) {
      _isMemberLocal =
          List<String>.from(widget.data['members'] ?? []).contains(me.uid);
    }
  }

  bool get _isMember => _isMemberLocal;

  Future<void> _join() async {
    final me = widget.me;
    if (me == null || _joining || _isMember) return;
    setState(() => _joining = true);
    await FirebaseFirestore.instance
        .collection('portals')
        .doc(widget.portalId)
        .update({
      'members': FieldValue.arrayUnion([me.uid]),
      'memberNames.${me.uid}': me.displayName ?? 'rebel',
      'memberPhotos.${me.uid}': me.photoURL ?? '',
    });
    if (mounted)
      setState(() {
        _joining = false;
        _isMemberLocal = true; // update locally immediately!
      });
  }

  void _enter(BuildContext context) async {
    final me = widget.me;
    final name = widget.data['name'] as String? ?? 'Portal';
    final bgUrl = widget.data['bgImageUrl'] as String? ?? '';
    final portalId = widget.portalId;

    final snap = await FirebaseFirestore.instance
        .collection('portals')
        .doc(portalId)
        .get();
    final d = snap.data() ?? {};

    final ownerId = d['createdBy'] as String? ?? '';
    final isOwner = me != null && me.uid == ownerId;
    final memberRoles = Map<String, dynamic>.from(d['memberRoles'] ?? {});
    final myRoleIds =
        List<String>.from(me != null ? (memberRoles[me.uid] ?? []) : []);

    final allChannels = List<Map<String, dynamic>>.from(
      (d['channels'] as List?)?.map((e) => Map<String, dynamic>.from(e)) ?? [],
    );

    final accessible = allChannels.where((ch) {
      final rawAllowed = ch['allowedRoles'];
      List<String> allowed;
      if (rawAllowed is List) {
        allowed = List<String>.from(rawAllowed);
      } else if (rawAllowed is String) {
        allowed = [rawAllowed];
      } else {
        allowed = ['everyone'];
      }
      if (allowed.contains('everyone')) return true;
      if (isOwner) return true;
      return myRoleIds.any((id) => allowed.contains(id));
    }).toList();

    if (accessible.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('No accessible channels in this portal.'),
        ));
      }
      return;
    }

    final firstChannel = accessible.first;
    final firstChannelId = firstChannel['id'] as String? ?? '';
    final firstChannelName = firstChannel['name'] as String? ?? 'general';

    if (firstChannelId.isEmpty) return;

    if (context.mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomPage(
            chatId: firstChannelId,
            isGroup: true,
            title: '#$firstChannelName — $name',
            otherUserId: '',
            bgImageUrl: bgUrl,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.data;
    final accent = widget.accentColor;
    final name = data['name'] as String? ?? 'Portal';
    final desc = data['description'] as String? ?? '';
    final tags = List<String>.from(data['tags'] ?? []);
    final members = List<String>.from(data['members'] ?? []);
    final channels = List<dynamic>.from(data['channels'] ?? []);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          height: 340,
          padding: const EdgeInsets.fromLTRB(28, 16, 28, 24),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.55),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: accent.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // drag handle + close
              Row(
                children: [
                  Expanded(
                    child: Center(
                      child: Container(
                        width: 36,
                        height: 3,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: widget.onClose,
                    child: Icon(Icons.close,
                        color: Colors.white.withValues(alpha: 0.35), size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // name + desc
              Text(name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              if (desc.isNotEmpty) ...[
                const SizedBox(height: 5),
                Text(desc,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 13, height: 1.4)),
              ],
              const SizedBox(height: 14),
              // stats
              Row(
                children: [
                  _StatPill(
                    icon: Icons.people_outline,
                    value: members.length >= 1000
                        ? '${(members.length / 1000).toStringAsFixed(1)}K'
                        : '${members.length}',
                    label: 'wanderers',
                    color: accent,
                  ),
                  const SizedBox(width: 10),
                  _StatPill(
                    icon: Icons.chat_bubble_outline,
                    value: '${channels.length}',
                    label: 'channels',
                    color: kGold,
                  ),
                ],
              ),
              if (tags.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tags
                      .take(5)
                      .map((t) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: kGold.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: kGold.withValues(alpha: 0.2)),
                            ),
                            child: Text(t,
                                style: const TextStyle(
                                    color: kGoldLight,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600)),
                          ))
                      .toList(),
                ),
              ],
              const Spacer(),
              // CTA button
              GestureDetector(
                onTap: _joining
                    ? null
                    : _isMember
                        ? () => _enter(context)
                        : _join,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration: BoxDecoration(
                    gradient: _isMember
                        ? const LinearGradient(colors: [kGold, kGoldLight])
                        : LinearGradient(colors: [
                            accent,
                            accent.withValues(alpha: 0.75),
                          ]),
                    borderRadius: BorderRadius.circular(30),
                    boxShadow: [
                      BoxShadow(
                        color: (_isMember ? kGold : accent)
                            .withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _joining
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2),
                          )
                        : Text(
                            _isMember ? 'Enter Portal ✦' : 'Join Portal 🌀',
                            style: const TextStyle(
                                color: kNight,
                                fontWeight: FontWeight.w800,
                                fontSize: 15),
                          ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final IconData icon;
  final String value, label;
  final Color color;
  const _StatPill(
      {required this.icon,
      required this.value,
      required this.label,
      required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: color, size: 14),
          const SizedBox(width: 6),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value,
                  style: TextStyle(
                      color: color, fontSize: 14, fontWeight: FontWeight.w800)),
              Text(label,
                  style: const TextStyle(color: Colors.white38, fontSize: 10)),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  EMPTY HERO
// ═══════════════════════════════════════════════════════════
class _EmptyHero extends StatelessWidget {
  const _EmptyHero();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.explore_outlined,
              color: Colors.white.withValues(alpha: 0.12), size: 52),
          const SizedBox(height: 16),
          Text('No portals open yet.',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3), fontSize: 16)),
        ],
      ),
    );
  }
}

