import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../constants.dart';
import 'portals_desktop_page.dart';
import 'chat_room_page.dart';
import 'chat_feed_page.dart';

// ═══════════════════════════════════════════════════════════
//  PORTALS PAGE  — full-screen swipe discovery
// ═══════════════════════════════════════════════════════════
class PortalsPage extends StatefulWidget {
  final void Function(int count, List<Map<String, String>> notifications)?
      onNotificationsUpdated;
  const PortalsPage({super.key, this.onNotificationsUpdated});
  @override
  State<PortalsPage> createState() => _PortalsPageState();
}

class _PortalsPageState extends State<PortalsPage>
    with TickerProviderStateMixin {
  late final AnimationController _particleCtrl;
  late final AnimationController _glowCtrl;
  late final Animation<double> _glowAnim;
  final PageController _pageCtrl = PageController();
  final TextEditingController _searchCtrl = TextEditingController();
  final _pageNotifier = ValueNotifier<int>(0);
  int get _currentPage => _pageNotifier.value;
  set _currentPage(int v) => _pageNotifier.value = v;
  String _searchQuery = '';
  bool _showLibrary = false;
  bool _showFilters = false;
  List<String> _prevTopPortalIds = [];
  bool _initialLoadDone = false;

  @override
  void initState() {
    super.initState();
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat();
    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _glowAnim = Tween<double>(begin: 0.3, end: 1.0).animate(
      CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut),
    );
  }

  void _showPortalSheet(
    BuildContext context,
    Map<String, dynamic> data,
    String portalId,
    User? me,
    Color accent,
  ) {
    final members = List<String>.from(data['members'] ?? []);
    final isMember = me != null && members.contains(me.uid);
    final channels = List<dynamic>.from(data['channels'] ?? []);

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _PortalDetailSheet(
        name: data['name'] as String? ?? 'Portal',
        desc: data['description'] as String? ?? '',
        portalId: portalId,
        memberCount: members.length,
        channelCount: channels.length,
        tags: List<String>.from(data['tags'] ?? []),
        isMember: isMember,
        accentColor: accent,
        onJoin: () async {
          await _joinPortal(portalId, members);
          if (context.mounted) Navigator.pop(context);
        },
        onEnter: () {
          Navigator.pop(context);
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ChatFeedPage(initialPortalId: portalId),
            ),
          );
        },
        onClose: () => Navigator.pop(context),
      ),
    );
  }

  @override
  void dispose() {
    _particleCtrl.dispose();
    _glowCtrl.dispose();
    _pageCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _joinPortal(String portalId, List<String> currentMembers) async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    if (currentMembers.contains(me.uid)) return;

    await FirebaseFirestore.instance
        .collection('portals')
        .doc(portalId)
        .update({
      'members': FieldValue.arrayUnion([me.uid]),
      'memberNames.${me.uid}': me.displayName ?? 'rebel',
      'memberPhotos.${me.uid}': me.photoURL ?? '',
    });
  }

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.of(context).size.width >= 900) {
      return const PortalsDesktopPage();
    }
    final me = FirebaseAuth.instance.currentUser;
    final size = MediaQuery.of(context).size;

    return Scaffold(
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
              child: CircularProgressIndicator(color: kRebel),
            );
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

          // Clamp page index so it never goes out of bounds after deletion
          if (_pageNotifier.value >= portals.length && portals.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _pageNotifier.value = portals.length - 1;
            });
          }

          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            final sorted = [...allPortals]..sort((a, b) {
                final aCount =
                    List<String>.from(a.data()['members'] ?? []).length;
                final bCount =
                    List<String>.from(b.data()['members'] ?? []).length;
                return bCount.compareTo(aCount);
              });
            final newTopIds = sorted.map((d) => d.id).toList();
            if (_initialLoadDone &&
                newTopIds.isNotEmpty &&
                _prevTopPortalIds.isNotEmpty &&
                newTopIds.first != _prevTopPortalIds.first) {
              final topName =
                  sorted.first.data()['name'] as String? ?? 'Portal';
              widget.onNotificationsUpdated?.call(
                1,
                [
                  {'emoji': '🔥', 'message': '"$topName" just took #1!'}
                ],
              );
            }
            _prevTopPortalIds = newTopIds;
            _initialLoadDone = true;
          });

          if (allPortals.isEmpty) {
            return _EmptyPortals(particleCtrl: _particleCtrl);
          }

          return Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                bottom: -55,
                child: Column(
                  children: [
                    // ── Search bar + filter + library ─────────────

                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                      child: Row(
                        children: [
                          // Search bar — darker background, thinner height
                          Expanded(
                            child: Container(
                              height: 38, // ← thinner
                              decoration: BoxDecoration(
                                color: Colors.white
                                    .withValues(alpha: 0.04), // ← darker
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                    color:
                                        Colors.white.withValues(alpha: 0.08)),
                              ),
                              child: TextField(
                                controller: _searchCtrl,
                                textAlign: TextAlign.left,
                                onChanged: (v) => setState(() {
                                  _searchQuery = v.toLowerCase().trim();
                                  _pageNotifier.value = 0;
                                }),
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 12),
                                decoration: InputDecoration(
                                  hintText: 'Search portals...',
                                  hintStyle: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.25),
                                      fontSize: 12),
                                  prefixIcon: Icon(Icons.search,
                                      color:
                                          Colors.white.withValues(alpha: 0.3),
                                      size: 16),
                                  suffixIcon: _searchQuery.isNotEmpty
                                      ? GestureDetector(
                                          onTap: () {
                                            _searchCtrl.clear();
                                            setState(() => _searchQuery = '');
                                          },
                                          child: Icon(Icons.close,
                                              color: Colors.white
                                                  .withValues(alpha: 0.3),
                                              size: 14),
                                        )
                                      : null,
                                  border: InputBorder.none,
                                  contentPadding:
                                      const EdgeInsets.symmetric(vertical: 10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // ── Filter button ─────────────────────────
                          GestureDetector(
                            onTap: () =>
                                setState(() => _showFilters = !_showFilters),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: _showFilters
                                    ? kRebel.withValues(alpha: 0.2)
                                    : Colors.white.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: _showFilters
                                      ? kRebel.withValues(alpha: 0.6)
                                      : Colors.white.withValues(alpha: 0.08),
                                ),
                              ),
                              child: Icon(
                                Icons.tune_rounded,
                                color: _showFilters
                                    ? kRebel
                                    : Colors.white.withValues(alpha: 0.4),
                                size: 16,
                              ),
                            ),
                          ),

                          const SizedBox(width: 8),

                          // ── Library button ────────────────────────
                          GestureDetector(
                            onTap: () =>
                                setState(() => _showLibrary = !_showLibrary),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: _showLibrary
                                    ? kGold.withValues(alpha: 0.2)
                                    : Colors.white.withValues(alpha: 0.04),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: _showLibrary
                                      ? kGold.withValues(alpha: 0.6)
                                      : Colors.white.withValues(alpha: 0.08),
                                ),
                              ),
                              child: Icon(
                                Icons.bookmarks_outlined,
                                color: _showLibrary
                                    ? kGold
                                    : Colors.white.withValues(alpha: 0.4),
                                size: 16,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ── Portal arch + info overlaid inside ──
                    if (portals.isEmpty)
                      Center(
                        child: Text(
                          'No portals match "$_searchQuery"',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.4),
                              fontSize: 13),
                        ),
                      )
                    else
                      // Keep just:
                      GestureDetector(
                        onHorizontalDragEnd: (details) {
                          if (details.primaryVelocity == null) return;
                          if (details.primaryVelocity! < -200 &&
                              _currentPage < portals.length - 1) {
                            _pageNotifier.value++;
                          } else if (details.primaryVelocity! > 200 &&
                              _currentPage > 0) {
                            _pageNotifier.value--;
                          }
                        },
                        child: ClipRect(
                          child: SizedBox(
                            width: size.width,
                            height: size.width * 1.2,
                            child: Stack(
                              children: [
                                // Static arch with bg image
                                Positioned.fill(
                                  child: ValueListenableBuilder<int>(
                                    valueListenable: _pageNotifier,
                                    builder: (_, page, __) => _PortalArchStatic(
                                      bgImageUrl: portals[
                                              page.clamp(0, portals.length - 1)]
                                          .data()['bgImageUrl'] as String?,
                                      accentColor: _portalColor(page),
                                      glowAnim: _glowAnim,
                                      size: size,
                                    ),
                                  ),
                                ),

                                // Info overlaid at bottom inside arch
                                Positioned(
                                  left: size.width * 0.22,
                                  right: size.width * 0.22,
                                  bottom: size.width * 0.28,
                                  child: ValueListenableBuilder<int>(
                                    valueListenable: _pageNotifier,
                                    builder: (_, page, __) => AnimatedSwitcher(
                                      duration:
                                          const Duration(milliseconds: 450),
                                      switchInCurve: Curves.easeOut,
                                      switchOutCurve: Curves.easeIn,
                                      layoutBuilder:
                                          (currentChild, previousChildren) =>
                                              Stack(
                                        alignment: Alignment.topCenter,
                                        children: <Widget>[
                                          ...previousChildren,
                                          if (currentChild != null)
                                            currentChild,
                                        ],
                                      ),
                                      transitionBuilder: (child, anim) =>
                                          FadeTransition(
                                        opacity: anim,
                                        child: child,
                                      ),
                                      child: GestureDetector(
                                        // ← ADD THIS
                                        key: ValueKey(_currentPage),
                                        onTap: () => _showPortalSheet(
                                          context,
                                          portals[_currentPage.clamp(
                                                  0, portals.length - 1)]
                                              .data(),
                                          portals[_currentPage.clamp(
                                                  0, portals.length - 1)]
                                              .id,
                                          me,
                                          _portalColor(_currentPage),
                                        ),
                                        child: SizedBox(
                                          // ← key moves here
                                          child: _buildPortalInfo(
                                            portals[_currentPage.clamp(
                                                    0, portals.length - 1)]
                                                .data(),
                                            portals[_currentPage.clamp(
                                                    0, portals.length - 1)]
                                                .id,
                                            me,
                                            _portalColor(_currentPage),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // ── Most Popular Worlds ──────────────────────

                    Expanded(
                      child: Container(
                        color: kNight,
                        transform: Matrix4.translationValues(0, -55, 0),
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Row(
                                  children: [
                                    Text('🔥', style: TextStyle(fontSize: 16)),
                                    SizedBox(width: 6),
                                    Text(
                                      'Most Popular Worlds',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                GestureDetector(
                                  onTap: () {},
                                  child: Row(
                                    children: [
                                      Text(
                                        'See all',
                                        style: TextStyle(
                                          color: kRebel.withValues(alpha: 0.85),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(Icons.arrow_forward,
                                          color: kRebel.withValues(alpha: 0.85),
                                          size: 13),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Expanded(
                              child: StreamBuilder<
                                  QuerySnapshot<Map<String, dynamic>>>(
                                stream: FirebaseFirestore.instance
                                    .collection('portals')
                                    .where('isPublic', isEqualTo: true)
                                    .limit(10)
                                    .snapshots(),
                                builder: (context, snap) {
                                  final docs = snap.data?.docs ?? [];
                                  if (docs.isEmpty)
                                    return const SizedBox.shrink();
                                  return ListView.builder(
                                    physics: const BouncingScrollPhysics(),
                                    padding: const EdgeInsets.only(bottom: 55),
                                    itemCount: docs.length,
                                    itemBuilder: (context, i) {
                                      final d = docs[i].data();
                                      final pName =
                                          d['name'] as String? ?? 'Portal';
                                      final owner = d['creatorUsername'] ??
                                          d['ownerName'] ??
                                          'rebel';
                                      final views = d['viewCount'] as int? ??
                                          List<String>.from(d['members'] ?? [])
                                              .length;
                                      final bgImageUrl =
                                          d['bgImageUrl'] as String?;
                                      final rankColors = [
                                        const Color(0xFFB8860B),
                                        const Color(0xFF888888),
                                        const Color(0xFFC45018),
                                      ];
                                      final rankColor =
                                          rankColors[i % rankColors.length];
                                      final accentColor = _portalColor(i);

                                      return GestureDetector(
                                        onTap: () => _showPortalSheet(
                                          context,
                                          d,
                                          docs[i].id,
                                          me,
                                          accentColor,
                                        ),
                                        child: Container(
                                          margin:
                                              const EdgeInsets.only(bottom: 6),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: Colors.white
                                                .withValues(alpha: 0.04),
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            border: Border.all(
                                                color: Colors.white
                                                    .withValues(alpha: 0.07)),
                                          ),
                                          child: Row(
                                            children: [
                                              // Thumbnail
                                              Container(
                                                width: 36,
                                                height: 36,
                                                decoration: BoxDecoration(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  color: accentColor.withValues(
                                                      alpha: 0.3),
                                                ),
                                                child: ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  child:
                                                      bgImageUrl != null &&
                                                              bgImageUrl
                                                                  .isNotEmpty
                                                          ? Image.network(
                                                              bgImageUrl,
                                                              fit: BoxFit.cover)
                                                          : Container(
                                                              decoration:
                                                                  BoxDecoration(
                                                                gradient:
                                                                    LinearGradient(
                                                                        colors: [
                                                                      accentColor.withValues(
                                                                          alpha:
                                                                              0.6),
                                                                      accentColor.withValues(
                                                                          alpha:
                                                                              0.2),
                                                                    ]),
                                                              ),
                                                            ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              // Rank badge
                                              Container(
                                                width: 26,
                                                height: 26,
                                                decoration: BoxDecoration(
                                                  color: rankColor.withValues(
                                                      alpha: 0.15),
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                      color:
                                                          rankColor.withValues(
                                                              alpha: 0.5)),
                                                ),
                                                child: Center(
                                                  child: Text(
                                                    '${i + 1}',
                                                    style: TextStyle(
                                                      color: rankColor,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              // Name + owner
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      pName,
                                                      style: const TextStyle(
                                                        color: Colors.white,
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                      ),
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Row(
                                                      children: [
                                                        Text(
                                                          'by @$owner',
                                                          style: TextStyle(
                                                            color: Colors.white
                                                                .withValues(
                                                                    alpha: 0.4),
                                                            fontSize: 11,
                                                          ),
                                                        ),
                                                        const SizedBox(
                                                            width: 4),
                                                        Icon(
                                                            Icons
                                                                .verified_rounded,
                                                            color: accentColor,
                                                            size: 10),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              // View count
                                              Row(
                                                children: [
                                                  Icon(
                                                      Icons
                                                          .remove_red_eye_outlined,
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.35),
                                                      size: 13),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    views >= 1000
                                                        ? '${(views / 1000).toStringAsFixed(1)}K'
                                                        : '$views',
                                                    style: TextStyle(
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.5),
                                                      fontSize: 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                              const SizedBox(width: 10),
                                              // Bookmark
                                              Icon(
                                                  Icons.bookmark_border_rounded,
                                                  color: Colors.white
                                                      .withValues(alpha: 0.35),
                                                  size: 18),
                                            ],
                                          ),
                                        ),
                                      );
                                    },
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // ── Filter panel ──────────────────────────────
              if (_showFilters)
                _FilterPanel(
                  onClose: () => setState(() => _showFilters = false),
                ),

              // ── Library overlay ───────────────────────────
              if (_showLibrary)
                _LibraryPanel(
                  me: me,
                  onClose: () => setState(() => _showLibrary = false),
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildPortalInfo(
    Map<String, dynamic> data,
    String portalId,
    User? me,
    Color accent,
  ) {
    final name = data['name'] as String? ?? 'Portal';
    final owner = data['creatorUsername'] ?? data['ownerName'] ?? 'rebel';
    final tags = List<String>.from(data['tags'] ?? []);
    final desc = data['description'] as String? ?? '';
    final members = List<String>.from(data['members'] ?? []);
    final memberCount = members.length;
    final memberPhotos = Map<String, dynamic>.from(data['memberPhotos'] ?? {});

    return Container(
      decoration: const BoxDecoration(),
      padding: const EdgeInsets.fromLTRB(12, 20, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 3),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'by @$owner',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.55),
                  fontSize: 11,
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.verified_rounded, color: accent, size: 11),
            ],
          ),
          const SizedBox(height: 8),
          if (tags.isNotEmpty)
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 5,
              runSpacing: 5,
              children: tags
                  .take(3)
                  .map((t) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                              color: Colors.white.withValues(alpha: 0.2)),
                        ),
                        child: Text(t,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.8),
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                            )),
                      ))
                  .toList(),
            ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              desc.length > 20 ? '${desc.substring(0, 20)}...' : desc,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ],
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (memberPhotos.isNotEmpty)
                SizedBox(
                  width: (memberPhotos.values.take(3).length * 20 + 8)
                      .toDouble()
                      .clamp(0, 72),
                  height: 26,
                  child: Stack(
                    children: memberPhotos.values
                        .take(3)
                        .toList()
                        .asMap()
                        .entries
                        .map((e) => Positioned(
                              left: e.key * 20.0,
                              child: Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: kNight, width: 1.5),
                                  color: accent.withValues(alpha: 0.4),
                                ),
                                child: ClipOval(
                                  child: e.value is String &&
                                          (e.value as String).isNotEmpty
                                      ? Image.network(e.value,
                                          fit: BoxFit.cover)
                                      : const SizedBox(),
                                ),
                              ),
                            ))
                        .toList(),
                  ),
                ),
              if (memberPhotos.isNotEmpty) const SizedBox(width: 8),
              Text(
                memberCount >= 1000
                    ? '${(memberCount / 1000).toStringAsFixed(1)}K wanderers'
                    : '$memberCount wanderers',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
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
}

// ═══════════════════════════════════════════════════════════
//  MYNX DECORATION
// ═══════════════════════════════════════════════════════════
class _MynXDecoration extends StatelessWidget {
  const _MynXDecoration();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 32,
      height: 36,
      child: Stack(
        children: [
          Positioned(
            bottom: 2,
            left: 2,
            child: Icon(Icons.nightlight_round,
                color: kGold.withValues(alpha: 0.9), size: 22),
          ),
          Positioned(
            top: 0,
            right: 0,
            child:
                Icon(Icons.star, color: kGold.withValues(alpha: 0.7), size: 7),
          ),
          Positioned(
            top: 8,
            left: 0,
            child:
                Icon(Icons.star, color: kGold.withValues(alpha: 0.5), size: 5),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  NOTIFICATION BELL
// ═══════════════════════════════════════════════════════════
class _NotificationBell extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onTap;

  const _NotificationBell({required this.unreadCount, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Icon(
              Icons.notifications_outlined,
              color: Colors.white.withValues(alpha: 0.75),
              size: 20,
            ),
          ),
          if (unreadCount > 0)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                  color: kRebel,
                  shape: BoxShape.circle,
                  border: Border.all(color: kNight, width: 1.5),
                ),
                child: Center(
                  child: Text(
                    unreadCount > 9 ? '9+' : '$unreadCount',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  FILTER PANEL
// ═══════════════════════════════════════════════════════════
class _FilterPanel extends StatefulWidget {
  final VoidCallback onClose;
  const _FilterPanel({required this.onClose});

  @override
  State<_FilterPanel> createState() => _FilterPanelState();
}

class _FilterPanelState extends State<_FilterPanel> {
  final List<String> _selectedTags = [];
  String _sortBy = 'Popular';

  static const _tags = [
    'Fantasy',
    'Mystery',
    'Adventure',
    'Sci-Fi',
    'Horror',
    'Romance',
    'Comedy',
    'Drama',
    'Thriller',
    'History',
  ];

  static const _sortOptions = ['Popular', 'Newest', 'Active', 'Smallest'];

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: GestureDetector(
        onTap: widget.onClose,
        child: Container(
          color: Colors.black.withValues(alpha: 0.55),
          child: GestureDetector(
            onTap: () {},
            child: Align(
              alignment: Alignment.topCenter,
              child: SafeArea(
                bottom: false,
                child: Container(
                  margin: EdgeInsets.fromLTRB(
                    12,
                    MediaQuery.of(context).padding.top + 120,
                    12,
                    0,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A0D2E).withValues(alpha: 0.97),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: kRebel.withValues(alpha: 0.25)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 12, 0),
                        child: Row(
                          children: [
                            Icon(Icons.tune_rounded, color: kRebel, size: 16),
                            const SizedBox(width: 8),
                            const Text('Filter Portals',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5)),
                            const Spacer(),
                            GestureDetector(
                              onTap: widget.onClose,
                              child: Icon(Icons.close,
                                  color: Colors.white.withValues(alpha: 0.35),
                                  size: 18),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text('Sort by',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 11,
                                letterSpacing: 0.8)),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Wrap(
                          spacing: 6,
                          children: _sortOptions
                              .map((s) => GestureDetector(
                                    onTap: () => setState(() => _sortBy = s),
                                    child: AnimatedContainer(
                                      duration:
                                          const Duration(milliseconds: 180),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: _sortBy == s
                                            ? kRebel.withValues(alpha: 0.2)
                                            : Colors.white
                                                .withValues(alpha: 0.05),
                                        borderRadius: BorderRadius.circular(20),
                                        border: Border.all(
                                          color: _sortBy == s
                                              ? kRebel.withValues(alpha: 0.6)
                                              : Colors.white
                                                  .withValues(alpha: 0.1),
                                        ),
                                      ),
                                      child: Text(s,
                                          style: TextStyle(
                                              color: _sortBy == s
                                                  ? kRebel
                                                  : Colors.white38,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600)),
                                    ),
                                  ))
                              .toList(),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Text('Tags',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 11,
                                letterSpacing: 0.8)),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: _tags.map((t) {
                            final sel = _selectedTags.contains(t);
                            return GestureDetector(
                              onTap: () => setState(() => sel
                                  ? _selectedTags.remove(t)
                                  : _selectedTags.add(t)),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: sel
                                      ? kGold.withValues(alpha: 0.15)
                                      : Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: sel
                                        ? kGold.withValues(alpha: 0.5)
                                        : Colors.white.withValues(alpha: 0.1),
                                  ),
                                ),
                                child: Text(t,
                                    style: TextStyle(
                                        color:
                                            sel ? kGoldLight : Colors.white38,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600)),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  LIBRARY PANEL
// ═══════════════════════════════════════════════════════════
class _LibraryPanel extends StatefulWidget {
  final User? me;
  final VoidCallback onClose;
  const _LibraryPanel({required this.me, required this.onClose});

  @override
  State<_LibraryPanel> createState() => _LibraryPanelState();
}

class _LibraryPanelState extends State<_LibraryPanel> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final me = widget.me;
    if (me == null) return const SizedBox.shrink();

    return Positioned.fill(
      child: GestureDetector(
        onTap: widget.onClose,
        child: Container(
          color: Colors.black.withValues(alpha: 0.55),
          child: GestureDetector(
            onTap: () {},
            child: Align(
              alignment: Alignment.topCenter,
              child: SafeArea(
                bottom: false,
                child: Container(
                  margin: EdgeInsets.fromLTRB(
                    12,
                    MediaQuery.of(context).padding.top + 120,
                    12,
                    0,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A0D2E).withValues(alpha: 0.97),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: kGold.withValues(alpha: 0.25)),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.4),
                        blurRadius: 24,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 12, 0),
                        child: Row(
                          children: [
                            const Icon(Icons.bookmarks_outlined,
                                color: kGold, size: 16),
                            const SizedBox(width: 8),
                            const Text('My Library',
                                style: TextStyle(
                                    color: kGold,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5)),
                            const Spacer(),
                            GestureDetector(
                              onTap: widget.onClose,
                              child: Icon(Icons.close,
                                  color: Colors.white.withValues(alpha: 0.35),
                                  size: 18),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            _tabBtn('Worlds I\'m In', 0),
                            const SizedBox(width: 8),
                            _tabBtn('Worlds I Created', 1),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        height: 300,
                        child:
                            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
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
                            if (snap.connectionState ==
                                ConnectionState.waiting) {
                              return const Center(
                                child: CircularProgressIndicator(
                                    color: kRebel, strokeWidth: 2),
                              );
                            }
                            final docs = snap.data?.docs ?? [];
                            if (docs.isEmpty) {
                              return Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _tab == 0
                                          ? Icons.explore_outlined
                                          : Icons.add_circle_outline,
                                      color: Colors.white24,
                                      size: 32,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      _tab == 0
                                          ? 'No worlds joined yet'
                                          : 'No worlds created yet',
                                      style: const TextStyle(
                                          color: Colors.white38, fontSize: 12),
                                    ),
                                  ],
                                ),
                              );
                            }
                            return ListView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                              itemCount: docs.length,
                              itemBuilder: (_, i) {
                                final data = docs[i].data();
                                final name =
                                    data['name'] as String? ?? 'Portal';
                                final desc =
                                    data['description'] as String? ?? '';
                                final memberCount =
                                    List<String>.from(data['members'] ?? [])
                                        .length;
                                final photoUrl = data['photoUrl'] as String?;
                                final bgImageUrl =
                                    data['bgImageUrl'] as String?;
                                final colors = [
                                  const Color(0xFF7B4DE8),
                                  const Color(0xFF9B59E8),
                                  const Color(0xFFC45018),
                                  const Color(0xFF0F6E56),
                                  const Color(0xFF993556),
                                  const Color(0xFF5B4F9E),
                                ];
                                final accent =
                                    colors[name.hashCode.abs() % colors.length];

                                return Container(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.08),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                        color: accent.withValues(alpha: 0.2)),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(colors: [
                                            accent.withValues(alpha: 0.9),
                                            accent.withValues(alpha: 0.5),
                                          ]),
                                          border: Border.all(
                                              color: accent.withValues(
                                                  alpha: 0.5)),
                                        ),
                                        child: ClipOval(
                                          child: bgImageUrl != null &&
                                                  bgImageUrl.isNotEmpty
                                              ? Image.network(bgImageUrl,
                                                  fit: BoxFit.cover)
                                              : photoUrl != null &&
                                                      photoUrl.isNotEmpty
                                                  ? Image.network(photoUrl,
                                                      fit: BoxFit.cover)
                                                  : Center(
                                                      child: Text(
                                                        name
                                                            .substring(
                                                                0,
                                                                name.length
                                                                    .clamp(
                                                                        0, 2))
                                                            .toUpperCase(),
                                                        style: const TextStyle(
                                                          color: Colors.white,
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                        ),
                                                      ),
                                                    ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(name,
                                                style: const TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 13,
                                                    fontWeight:
                                                        FontWeight.w700)),
                                            if (desc.isNotEmpty)
                                              Text(desc,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                      color: Colors.white
                                                          .withValues(
                                                              alpha: 0.45),
                                                      fontSize: 11)),
                                          ],
                                        ),
                                      ),
                                      Column(
                                        children: [
                                          Icon(Icons.people_outline,
                                              color: accent, size: 12),
                                          Text('$memberCount',
                                              style: TextStyle(
                                                  color: accent,
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w700)),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _tabBtn(String label, int index) => GestureDetector(
        onTap: () => setState(() => _tab = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: _tab == index
                ? kGold.withValues(alpha: 0.15)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _tab == index
                  ? kGold.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.1),
            ),
          ),
          child: Text(label,
              style: TextStyle(
                  color: _tab == index ? kGold : Colors.white38,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ),
      );
}

// ═══════════════════════════════════════════════════════════
//  SINGLE PORTAL SLIDE
// ═══════════════════════════════════════════════════════════
class _PortalSlide extends StatefulWidget {
  final String portalId;
  final Map<String, dynamic> data;
  final bool isMember;
  final AnimationController particleCtrl;
  final Animation<double> glowAnim;
  final Color accentColor;
  final Future<void> Function() onJoin;
  final VoidCallback onEnter;

  const _PortalSlide({
    required this.portalId,
    required this.data,
    required this.isMember,
    required this.particleCtrl,
    required this.glowAnim,
    required this.accentColor,
    required this.onJoin,
    required this.onEnter,
  });

  @override
  State<_PortalSlide> createState() => _PortalSlideState();
}

class _PortalSlideState extends State<_PortalSlide>
    with TickerProviderStateMixin {
  bool _showDetail = false;
  late AnimationController _detailCtrl;
  late Animation<double> _detailAnim;
  late AnimationController _enterCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _detailCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 380));
    _detailAnim =
        CurvedAnimation(parent: _detailCtrl, curve: Curves.easeOutCubic);
    _enterCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _fadeAnim = CurvedAnimation(parent: _enterCtrl, curve: Curves.easeOut);
    _enterCtrl.forward();
  }

  @override
  void dispose() {
    _detailCtrl.dispose();
    _enterCtrl.dispose();
    super.dispose();
  }

  void _toggleDetail() {
    setState(() => _showDetail = !_showDetail);
    _showDetail ? _detailCtrl.forward() : _detailCtrl.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final name = widget.data['name'] as String? ?? 'Portal';
    final desc = widget.data['description'] as String? ?? '';
    final tags = List<String>.from(widget.data['tags'] ?? []);
    final memberCount = List<String>.from(widget.data['members'] ?? []).length;
    final bgImageUrl = widget.data['bgImageUrl'] as String?;
    final channels = List<dynamic>.from(widget.data['channels'] ?? []);
    final memberPhotos =
        Map<String, dynamic>.from(widget.data['memberPhotos'] ?? {});
    final color = widget.accentColor;
    final owner =
        widget.data['creatorUsername'] ?? widget.data['ownerName'] ?? 'rebel';

    final portalImgWidth = size.width;
    final portalImgHeight = portalImgWidth * (860 / 577);

    final openLeft = portalImgWidth * 0.18;
    final openWidth = portalImgWidth * 0.64;
    final openTop = portalImgHeight * 0.18; // push down past the stone top
    final openHeight = portalImgHeight * 0.57; // reduce height to compensate
    return GestureDetector(
      onTap: _showDetail ? _toggleDetail : null,
      child: Stack(
        children: [
          Column(
            children: [
              // ── Portal image ──
              GestureDetector(
                onTap: _toggleDetail,
                child: SizedBox(
                  width: portalImgWidth,
                  height: portalImgHeight,
                  child: Stack(
                    children: [
                      // Background image inside arch — creator's image, no glow effect
                      Positioned(
                        top: openTop,
                        left: openLeft,
                        width: openWidth,
                        height: openHeight,
                        child: ClipPath(
                          clipper: _ArchClipper(),
                          child: bgImageUrl != null && bgImageUrl.isNotEmpty
                              ? Image.network(
                                  bgImageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) =>
                                      _PortalDefaultBg(color: color),
                                )
                              : _PortalDefaultBg(color: color),
                        ),
                      ),
                      // Arch glow outline (just the border, no background fill)
                      Positioned(
                        top: openTop,
                        left: openLeft,
                        width: openWidth,
                        height: openHeight,
                        child: AnimatedBuilder(
                          animation: widget.glowAnim,
                          builder: (_, __) => CustomPaint(
                            painter: _ArchGlowPainter(color),
                          ),
                        ),
                      ),
                      // Portal frame image on top
                      Image.asset(
                        'assets/images/portal.png',
                        width: portalImgWidth,
                        height: portalImgHeight,
                        fit: BoxFit.fill,
                      ),
                    ],
                  ),
                ),
              ),

              // ── Portal info below ──
              FadeTransition(
                opacity: _fadeAnim,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                  child: Column(
                    children: [
                      // Name
                      Text(
                        name,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Owner
                      Text(
                        'by @$owner',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.5),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 10),
                      // Tags
                      if (tags.isNotEmpty)
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: 6,
                          runSpacing: 6,
                          children: tags
                              .take(3)
                              .map((t) => Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 4),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.07),
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.15)),
                                    ),
                                    child: Text(t,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.75),
                                          fontSize: 12,
                                          fontWeight: FontWeight.w500,
                                        )),
                                  ))
                              .toList(),
                        ),
                      const SizedBox(height: 12),
                      // Description
                      if (desc.isNotEmpty)
                        Text(
                          desc,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      const SizedBox(height: 12),
                      // Member avatars + count
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (memberPhotos.isNotEmpty)
                            SizedBox(
                              width:
                                  (memberPhotos.values.take(3).length * 22 + 8)
                                      .toDouble()
                                      .clamp(0, 80),
                              height: 30,
                              child: Stack(
                                children: memberPhotos.values
                                    .take(3)
                                    .toList()
                                    .asMap()
                                    .entries
                                    .map((e) => Positioned(
                                          left: e.key * 22.0,
                                          child: Container(
                                            width: 30,
                                            height: 30,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                  color: kNight, width: 1.5),
                                              color:
                                                  color.withValues(alpha: 0.4),
                                            ),
                                            child: ClipOval(
                                              child: e.value is String &&
                                                      (e.value as String)
                                                          .isNotEmpty
                                                  ? Image.network(e.value,
                                                      fit: BoxFit.cover)
                                                  : const SizedBox(),
                                            ),
                                          ),
                                        ))
                                    .toList(),
                              ),
                            ),
                          if (memberPhotos.isNotEmpty)
                            const SizedBox(width: 10),
                          Text(
                            memberCount >= 1000
                                ? '${(memberCount / 1000).toStringAsFixed(1)}K wanderers'
                                : '$memberCount wanderers',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.75),
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Tap hint
                      GestureDetector(
                        onTap: _toggleDetail,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.touch_app_outlined,
                                color: Colors.white.withValues(alpha: 0.35),
                                size: 15),
                            const SizedBox(width: 6),
                            Text(
                              'tap the portal to enter',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.3),
                                fontSize: 12,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 30),
                    ],
                  ),
                ),
              ),
            ],
          ),

          // ── Detail sheet ──
          AnimatedBuilder(
            animation: _detailAnim,
            builder: (_, child) => Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: size.height * 0.55 * _detailAnim.value,
              child: Opacity(opacity: _detailAnim.value, child: child),
            ),
            child: _PortalDetailSheet(
              name: name,
              desc: desc,
              portalId: widget.portalId,
              memberCount: memberCount,
              channelCount: channels.length,
              tags: tags,
              isMember: widget.isMember,
              accentColor: color,
              onJoin: () async {
                await widget.onJoin();
                if (mounted) _toggleDetail();
              },
              onEnter: widget.onEnter,
              onClose: _toggleDetail,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  ARCH CLIPPER
// ═══════════════════════════════════════════════════════════
class _ArchClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final w = size.width;
    final h = size.height;
    path.moveTo(0, h * 0.42);
    path.cubicTo(0, h * 0.18, w * 0.10, h * 0.10, w * 0.5, h * 0.10);
    path.cubicTo(w * 0.90, h * 0.10, w, h * 0.18, w, h * 0.42);
    path.lineTo(w, h);
    path.lineTo(0, h);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(_ArchClipper old) => false;
}

// ═══════════════════════════════════════════════════════════
//  ARCH GLOW PAINTER
// ═══════════════════════════════════════════════════════════
class _ArchGlowPainter extends CustomPainter {
  final Color color;
  _ArchGlowPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final path = Path();
    path.moveTo(0, h * 0.35);
    path.cubicTo(0, h * 0.08, w * 0.08, 0, w * 0.5, 0);
    path.cubicTo(w * 0.92, 0, w, h * 0.08, w, h * 0.35);
    path.lineTo(w, h);
    path.lineTo(0, h);
    path.close();

    final paint = Paint()
      ..color = color.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawPath(path, paint);

    final paint2 = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawPath(path, paint2);
  }

  @override
  bool shouldRepaint(_ArchGlowPainter old) => old.color != color;
}

// ═══════════════════════════════════════════════════════════
//  DEFAULT PORTAL BACKGROUND
// ═══════════════════════════════════════════════════════════
class _PortalDefaultBg extends StatelessWidget {
  final Color color;
  const _PortalDefaultBg({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -0.3),
          radius: 1.2,
          colors: [
            color.withValues(alpha: 0.6),
            color.withValues(alpha: 0.2),
            Colors.black,
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  PORTAL DETAIL SHEET
// ═══════════════════════════════════════════════════════════
class _PortalDetailSheet extends StatelessWidget {
  final String name, desc, portalId;
  final int memberCount, channelCount;
  final List<String> tags;
  final bool isMember;
  final Color accentColor;
  final Future<void> Function() onJoin;
  final VoidCallback onEnter;
  final VoidCallback onClose;

  const _PortalDetailSheet({
    required this.name,
    required this.desc,
    required this.portalId,
    required this.memberCount,
    required this.channelCount,
    required this.tags,
    required this.isMember,
    required this.accentColor,
    required this.onJoin,
    required this.onEnter,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.45),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: accentColor.withValues(alpha: 0.3)),
          ),
          padding: EdgeInsets.fromLTRB(
              24, 16, 24, MediaQuery.of(context).padding.bottom + 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
                    onTap: onClose,
                    child: Icon(Icons.close,
                        color: Colors.white.withValues(alpha: 0.3), size: 18),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(name,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              if (desc.isNotEmpty)
                Text(desc,
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 13, height: 1.5)),
              const SizedBox(height: 16),
              Row(
                children: [
                  _statChip(Icons.people_outline, '$memberCount', 'wanderers',
                      accentColor),
                  const SizedBox(width: 10),
                  _statChip(Icons.chat_bubble_outline, '$channelCount',
                      'channels', kGold),
                ],
              ),
              const SizedBox(height: 14),
              if (tags.isNotEmpty)
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: tags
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
              const Spacer(),
              GestureDetector(
                onTap: isMember ? onEnter : onJoin,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: isMember
                        ? const LinearGradient(colors: [kGold, kGoldLight])
                        : LinearGradient(colors: [
                            accentColor,
                            accentColor.withValues(alpha: 0.7)
                          ]),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: Center(
                    child: Text(
                      isMember ? 'Enter Portal ✦' : 'Join Portal 🌀',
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

  Widget _statChip(IconData icon, String value, String label, Color color) =>
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 15),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: TextStyle(
                        color: color,
                        fontSize: 15,
                        fontWeight: FontWeight.w800)),
                Text(label,
                    style:
                        const TextStyle(color: Colors.white38, fontSize: 10)),
              ],
            ),
          ],
        ),
      );
}

// ═══════════════════════════════════════════════════════════
//  EMPTY STATE
// ═══════════════════════════════════════════════════════════
class _EmptyPortals extends StatelessWidget {
  final AnimationController particleCtrl;
  const _EmptyPortals({required this.particleCtrl});

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    return SizedBox.expand(
      child: Stack(
        alignment: Alignment(0, 0.4),
        children: [
          AnimatedBuilder(
            animation: particleCtrl,
            builder: (_, __) => CustomPaint(
              size: Size(size.width, size.height),
              painter: _PortalParticlePainter(particleCtrl.value, kRebel),
            ),
          ),
          Image.asset(
            'assets/images/portal.png',
            width: size.width * 1.48,
            fit: BoxFit.contain,
          ),
          Positioned(
            bottom: size.height * 0.18,
            child: const Column(children: [
              Text('No portals open yet.',
                  style: TextStyle(color: Colors.white38, fontSize: 14)),
              SizedBox(height: 4),
              Text('Be the first to open one!',
                  style: TextStyle(color: Colors.white24, fontSize: 11)),
            ]),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  PARTICLE PAINTER — kept for empty state only
// ═══════════════════════════════════════════════════════════
class _PortalParticlePainter extends CustomPainter {
  final double t;
  final Color color;
  _PortalParticlePainter(this.t, this.color);

  static final _rng = Random(36);
  static final _particles = List.generate(38, (i) {
    return _Particle(
      angle: _rng.nextDouble() * 2 * pi,
      radius: 40 + _rng.nextDouble() * 72,
      speed: 0.18 + _rng.nextDouble() * 0.55,
      size: 2.0 + _rng.nextDouble() * 4.5,
      phase: _rng.nextDouble(),
    );
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    for (final p in _particles) {
      final progress = ((t * p.speed + p.phase) % 1.0);
      final r = p.radius * (1.0 - progress);
      final angle = p.angle + progress * pi * 3;
      final pos = center + Offset(cos(angle) * r, sin(angle) * r * 0.45);

      final opacity = progress < 0.15
          ? progress / 0.15
          : progress > 0.75
              ? (1.0 - progress) / 0.25
              : 1.0;

      final paint = Paint()
        ..color = color.withValues(alpha: opacity * 0.7)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);

      canvas.drawCircle(pos, p.size * (1.0 - progress * 0.5), paint);
    }

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.25), Colors.transparent],
      ).createShader(Rect.fromCircle(center: center, radius: 90));
    canvas.drawCircle(center, 90, glowPaint);
  }

  @override
  bool shouldRepaint(_PortalParticlePainter old) =>
      old.t != t || old.color != color;
}

class _Particle {
  final double angle, radius, speed, size, phase;
  const _Particle({
    required this.angle,
    required this.radius,
    required this.speed,
    required this.size,
    required this.phase,
  });
}

// ═══════════════════════════════════════════════════════════
//  STATIC PORTAL ARCH — never swipes, bg updates on page change
// ═══════════════════════════════════════════════════════════
class _PortalArchStatic extends StatelessWidget {
  final String? bgImageUrl;
  final Color accentColor;
  final Animation<double> glowAnim;
  final Size size;

  const _PortalArchStatic({
    required this.bgImageUrl,
    required this.accentColor,
    required this.glowAnim,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final portalImgWidth = size.width;
    final portalImgHeight = portalImgWidth * (860 / 577);
    final openLeft = portalImgWidth * 0.18;
    final openWidth = portalImgWidth * 0.64;
    final openTop = portalImgHeight * 0.18;
    final openHeight = portalImgHeight * 0.57;

    return SizedBox(
        width: portalImgWidth,
        height: portalImgWidth * 1.2, // show more of portal image
        child: OverflowBox(
          alignment: Alignment(0, 0.4),
          maxHeight: portalImgHeight,
          minHeight: 0,
          child: SizedBox(
            width: portalImgWidth,
            height: portalImgHeight,
            child: Stack(
              children: [
                Positioned(
                  top: openTop,
                  left: openLeft,
                  width: openWidth,
                  height: openHeight,
                  child: ClipPath(
                    clipper: _ArchClipper(),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      child: bgImageUrl != null && bgImageUrl!.isNotEmpty
                          ? Image.network(
                              bgImageUrl!,
                              key: ValueKey(bgImageUrl),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  _PortalDefaultBg(color: accentColor),
                            )
                          : _PortalDefaultBg(
                              key: ValueKey(accentColor),
                              color: accentColor,
                            ),
                    ),
                  ),
                ),
                Positioned(
                  top: openTop,
                  left: openLeft,
                  width: openWidth,
                  height: openHeight,
                  child: AnimatedBuilder(
                    animation: glowAnim,
                    builder: (_, __) => CustomPaint(
                      painter: _ArchGlowPainter(accentColor),
                    ),
                  ),
                ),
                Image.asset(
                  'assets/images/portal.png',
                  width: portalImgWidth,
                  height: portalImgHeight,
                  fit: BoxFit.fill,
                ),
              ],
            ),
          ),
        ));
  }
}

// ═══════════════════════════════════════════════════════════
//  PORTAL INFO ONLY — this is what swipes
// ═══════════════════════════════════════════════════════════
class _PortalInfoOnly extends StatelessWidget {
  final String portalId;
  final Map<String, dynamic> data;
  final bool isMember;
  final Color accentColor;
  final Future<void> Function() onJoin;
  final VoidCallback onEnter;

  const _PortalInfoOnly({
    required this.portalId,
    required this.data,
    required this.isMember,
    required this.accentColor,
    required this.onJoin,
    required this.onEnter,
  });

  @override
  Widget build(BuildContext context) {
    final name = data['name'] as String? ?? 'Portal';
    final desc = data['description'] as String? ?? '';
    final tags = List<String>.from(data['tags'] ?? []);
    final memberCount = List<String>.from(data['members'] ?? []).length;
    final memberPhotos = Map<String, dynamic>.from(data['memberPhotos'] ?? {});
    final owner = data['creatorUsername'] ?? data['ownerName'] ?? 'rebel';

    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.55),
            Colors.black.withValues(alpha: 0.85),
          ],
        ),
      ),
      child: SingleChildScrollView(
        physics: const NeverScrollableScrollPhysics(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
          child: Column(
            children: [
              Text(
                name,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'by @$owner',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.5),
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 10),
              if (tags.isNotEmpty)
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: tags
                      .take(3)
                      .map((t) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.15)),
                            ),
                            child: Text(t,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                )),
                          ))
                      .toList(),
                ),
              const SizedBox(height: 12),
              if (desc.isNotEmpty)
                Text(
                  desc,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (memberPhotos.isNotEmpty)
                    SizedBox(
                      width: (memberPhotos.values.take(3).length * 22 + 8)
                          .toDouble()
                          .clamp(0, 80),
                      height: 30,
                      child: Stack(
                        children: memberPhotos.values
                            .take(3)
                            .toList()
                            .asMap()
                            .entries
                            .map((e) => Positioned(
                                  left: e.key * 22.0,
                                  child: Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border:
                                          Border.all(color: kNight, width: 1.5),
                                      color: accentColor.withValues(alpha: 0.4),
                                    ),
                                    child: ClipOval(
                                      child: e.value is String &&
                                              (e.value as String).isNotEmpty
                                          ? Image.network(e.value,
                                              fit: BoxFit.cover)
                                          : const SizedBox(),
                                    ),
                                  ),
                                ))
                            .toList(),
                      ),
                    ),
                  if (memberPhotos.isNotEmpty) const SizedBox(width: 10),
                  Text(
                    memberCount >= 1000
                        ? '${(memberCount / 1000).toStringAsFixed(1)}K wanderers'
                        : '$memberCount wanderers',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.75),
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
