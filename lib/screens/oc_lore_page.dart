import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../constants.dart';
import '../widgets/particlebackground.dart';
import '../helpers/notification_helpers.dart';
import 'create_oc_page.dart';
import 'chat_room_page.dart';
import '../helpers/snack_helpers.dart';
import 'package:flutter/foundation.dart';
import 'dart:math' as math;
import 'portals_page.dart';
import 'clans_page.dart';
import '../screens/relationship_web_widget.dart';
import 'package:flutter/services.dart';
import 'skill_picker_sheet.dart';
import 'dart:io';
import '../helpers/image_helpers.dart';
import '../widgets/oc_image_picker.dart';

// ═══════════════════════════════════════════════════════════
//  OC & LORE PAGE  — gacha-style swipe cards
// ═══════════════════════════════════════════════════════════
class OcLorePage extends StatefulWidget {
  const OcLorePage({super.key});
  @override
  State<OcLorePage> createState() => _OcLorePageState();
}

class _OcLorePageState extends State<OcLorePage> {
  String _tab = "Characters";
  String _wanderSection = "Deck";
  int _unreadNotifications = 0;
  final List<Map<String, String>> _notifications = [];
  void _showNotificationsSheet(BuildContext context) {
    setState(() => _unreadNotifications = 0);
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, MediaQuery.of(context).padding.bottom + 24),
        decoration: BoxDecoration(
          color: const Color(0xFF1A0D2E),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border.all(color: kRebel.withValues(alpha: 0.25)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
                width: 36,
                height: 3,
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 14),
            Row(children: [
              const Icon(Icons.notifications_outlined, color: kRebel, size: 16),
              const SizedBox(width: 8),
              const Text('Notifications',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
              const Spacer(),
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Icon(Icons.close,
                    color: Colors.white.withValues(alpha: 0.35), size: 18),
              ),
            ]),
            const SizedBox(height: 16),
            if (_notifications.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.notifications_none,
                      color: Colors.white.withValues(alpha: 0.15), size: 40),
                  const SizedBox(height: 8),
                  Text('No notifications yet',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.3),
                          fontSize: 13)),
                ]),
              )
            else
              ...(_notifications.map((n) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.07)),
                    ),
                    child: Row(children: [
                      Text(n['emoji']!, style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text(n['message']!,
                              style: const TextStyle(
                                  color: Colors.white70, fontSize: 12))),
                    ]),
                  ))).toList(),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Positioned(
            top: 0,
            left: kIsWeb ? 8 : -20,
            child: _WanderMoonTrigger(
              onTap: () => _showWanderSidePanel(context, (section) {
                setState(() => _wanderSection = section);
              }),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: 220,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color(0xFF6C3FC4).withValues(alpha: 0.08),
                      Color(0xFF6C3FC4).withValues(alpha: 0.00),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(
            child: Column(children: [
              // ── Header ──
              Padding(
                padding: EdgeInsets.fromLTRB(kIsWeb ? 72 : 20, 16, 20, 0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    RichText(
                        text: TextSpan(
                      style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5),
                      children: [
                        const TextSpan(
                            text: "Myn",
                            style: TextStyle(color: kGoldLight, shadows: [
                              Shadow(color: kGold, blurRadius: 20)
                            ])),
                        const TextSpan(
                            text: "X ",
                            style: TextStyle(color: kRebelLight, shadows: [
                              Shadow(color: kRebel, blurRadius: 20)
                            ])),
                        TextSpan(
                            text: _wanderSection,
                            style: const TextStyle(color: Colors.white70)),
                      ],
                    )),
                    // ── RIGHT SIDE BUTTONS ──
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_wanderSection == 'Portals') ...[
                          _NotificationBell(
                            unreadCount: _unreadNotifications,
                            onTap: () {
                              setState(() => _unreadNotifications = 0);
                              showModalBottomSheet(
                                context: context,
                                backgroundColor: Colors.transparent,
                                builder: (_) => Container(
                                  padding: EdgeInsets.fromLTRB(
                                      20,
                                      16,
                                      20,
                                      MediaQuery.of(context).padding.bottom +
                                          24),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF1A0D2E),
                                    borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(24)),
                                    border: Border.all(
                                        color: kRebel.withValues(alpha: 0.25)),
                                  ),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Container(
                                          width: 36,
                                          height: 3,
                                          decoration: BoxDecoration(
                                              color: Colors.white
                                                  .withValues(alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(2))),
                                      const SizedBox(height: 14),
                                      Row(children: [
                                        const Icon(Icons.notifications_outlined,
                                            color: kRebel, size: 16),
                                        const SizedBox(width: 8),
                                        const Text('Notifications',
                                            style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w700)),
                                        const Spacer(),
                                        GestureDetector(
                                          onTap: () => Navigator.pop(context),
                                          child: Icon(Icons.close,
                                              color: Colors.white
                                                  .withValues(alpha: 0.35),
                                              size: 18),
                                        ),
                                      ]),
                                      const SizedBox(height: 16),
                                      if (_notifications.isEmpty)
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              vertical: 24),
                                          child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.notifications_none,
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.15),
                                                    size: 40),
                                                const SizedBox(height: 8),
                                                Text('No notifications yet',
                                                    style: TextStyle(
                                                        color: Colors.white
                                                            .withValues(
                                                                alpha: 0.3),
                                                        fontSize: 13)),
                                              ]),
                                        )
                                      else
                                        ...(_notifications.map((n) => Container(
                                              margin: const EdgeInsets.only(
                                                  bottom: 8),
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: Colors.white
                                                    .withValues(alpha: 0.04),
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.07)),
                                              ),
                                              child: Row(children: [
                                                Text(n['emoji']!,
                                                    style: const TextStyle(
                                                        fontSize: 18)),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                    child: Text(n['message']!,
                                                        style: const TextStyle(
                                                            color:
                                                                Colors.white70,
                                                            fontSize: 12))),
                                              ]),
                                            ))).toList(),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ] else if (_wanderSection == 'Deck') ...[
                          // Library button
                          GestureDetector(
                            onTap: () => showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (_) => const _LibrarySheet()),
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.12),
                                    width: 0.5),
                              ),
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              child: const Icon(
                                  Icons.collections_bookmark_outlined,
                                  color: Colors.white54,
                                  size: 16),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // RP Inbox button
                          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                            stream: FirebaseFirestore.instance
                                .collection("rp_requests")
                                .where("toUid",
                                    isEqualTo:
                                        FirebaseAuth.instance.currentUser?.uid)
                                .where("status", isEqualTo: "pending")
                                .snapshots(),
                            builder: (_, snap) {
                              final count = snap.data?.docs.length ?? 0;
                              return GestureDetector(
                                onTap: () => showModalBottomSheet(
                                    context: context,
                                    isScrollControlled: true,
                                    backgroundColor: Colors.transparent,
                                    builder: (_) => const _RpInboxSheet()),
                                child: Stack(
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      decoration: BoxDecoration(
                                        color: count > 0
                                            ? kRebel.withValues(alpha: 0.12)
                                            : Colors.white
                                                .withValues(alpha: 0.06),
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: count > 0
                                                ? kRebel.withValues(alpha: 0.4)
                                                : Colors.white
                                                    .withValues(alpha: 0.12),
                                            width: 0.5),
                                      ),
                                      width: 34,
                                      height: 34,
                                      alignment: Alignment.center,
                                      child: Icon(Icons.mail_outline_rounded,
                                          color: count > 0
                                              ? kRebelLight
                                              : Colors.white54,
                                          size: 16),
                                    ),
                                    if (count > 0)
                                      Positioned(
                                        top: -4,
                                        right: -4,
                                        child: Container(
                                          width: 14,
                                          height: 14,
                                          decoration: BoxDecoration(
                                            color: kRebel,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                                color: kNight, width: 1.5),
                                          ),
                                          child: Center(
                                            child: Text(
                                              count > 9 ? '9+' : '$count',
                                              style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 7,
                                                  fontWeight: FontWeight.w800),
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 8),
                          // Add button
                          if (_tab == "Characters")
                            GestureDetector(
                              onTap: () => showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (_) => const CreateOcPage()),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: kGold.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: kGold.withValues(alpha: 0.2),
                                      width: 0.5),
                                ),
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                child: const Text("+",
                                    style: TextStyle(
                                        color: kGoldLight, fontSize: 16)),
                              ),
                            )
                          else if (_tab == "RP Cards")
                            GestureDetector(
                              onTap: () => _showCreateRpCard(context),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: kRebel.withValues(alpha: 0.10),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                      color: kRebel.withValues(alpha: 0.2),
                                      width: 0.5),
                                ),
                                width: 34,
                                height: 34,
                                alignment: Alignment.center,
                                child: const Text("+",
                                    style: TextStyle(
                                        color: kRebelLight, fontSize: 16)),
                              ),
                            ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),

              if (_wanderSection != 'Portals') const SizedBox(height: 16),

// ── Tab chips ──
              // ── Tab chips ──
              if (_wanderSection == 'Deck') ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: ["Characters", "RP Cards"]
                          .map((t) => GestureDetector(
                                onTap: () => setState(() => _tab = t),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  margin: const EdgeInsets.only(right: 8),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: _tab == t
                                        ? kGold.withValues(alpha: 0.15)
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color:
                                            _tab == t ? kGold : Colors.white12),
                                  ),
                                  child: Text(t,
                                      style: TextStyle(
                                        color:
                                            _tab == t ? kGold : Colors.white38,
                                        fontSize: 12,
                                        fontWeight: _tab == t
                                            ? FontWeight.w700
                                            : FontWeight.normal,
                                      )),
                                ),
                              ))
                          .toList(),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],

              // ── Content area ──
              Expanded(
                // AFTER
                child: _wanderSection == 'Portals'
                    ? PortalsPage(
                        onNotificationsUpdated: (count, notifs) {
                          setState(() {
                            _unreadNotifications += count;
                            _notifications.insertAll(0, notifs);
                          });
                        },
                      )
                    : _wanderSection == 'Clans'
                        ? const ClansPage()
                        : _tab == "RP Cards"
                            ? _RpCardsGachaTab()
                            : _OcGachaTab(type: "character"),
              ),
            ]),
          ),
        ],
      ),
    );
  }

  void _showCreateRpCard(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreateRpCardSheet(),
    );
  }
}

void _showWanderSidePanel(
    BuildContext context, void Function(String) onSelect) {
  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kDeep, kNight],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: kGold.withValues(alpha: 0.2)),
      ),
      padding: EdgeInsets.fromLTRB(
          22, 22, 22, MediaQuery.of(context).padding.bottom + 36),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 38,
          height: 3,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 20),
        const Text('WANDER SETTINGS',
            style:
                TextStyle(color: kGoldLight, fontSize: 10, letterSpacing: 4.5)),
        const SizedBox(height: 18),
        _wanderPanelItem(
          icon: '🧭',
          title: 'MynX Deck',
          subtitle: 'Browse characters & RP cards',
          color: kGoldLight,
          onTap: () {
            Navigator.pop(context);
            onSelect('Deck'); // ADD THIS
          },
        ),
        const SizedBox(height: 8),
        _wanderPanelItem(
          icon: '🌀',
          title: 'MynX Portals',
          subtitle: 'Join community spaces',
          color: kRebelLight,
          onTap: () {
            Navigator.pop(context);
            onSelect('Portals'); // ADD THIS
          },
        ),
        const SizedBox(height: 8),
        _wanderPanelItem(
          icon: '⚔️',
          title: 'MynX Clans',
          subtitle: 'Find your crew',
          color: kGoldLight,
          onTap: () {
            Navigator.pop(context);
            onSelect('Clans'); // ADD THIS
          },
        ),
        const SizedBox(height: 16),
      ]),
    ),
  );
}

Widget _wanderPanelItem({
  required String icon,
  required String title,
  required String subtitle,
  required Color color,
  required VoidCallback onTap,
}) =>
    GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.15)),
        ),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(
                      color: color, fontSize: 14, fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: const TextStyle(color: Colors.white38, fontSize: 11)),
            ]),
          ),
          Text('›',
              style:
                  TextStyle(color: color.withValues(alpha: 0.4), fontSize: 20)),
        ]),
      ),
    );

// ═══════════════════════════════════════════════════════════
//  OC GACHA TAB
// ═══════════════════════════════════════════════════════════
class _OcGachaTab extends StatefulWidget {
  final String type;
  const _OcGachaTab({required this.type});
  @override
  State<_OcGachaTab> createState() => _OcGachaTabState();
}

class _OcGachaTabState extends State<_OcGachaTab>
    with SingleTickerProviderStateMixin {
  late PageController _pageCtrl;

  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(viewportFraction: 0.72);
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection("ocs")
          .where("type", isEqualTo: widget.type)
          .limit(30)
          .snapshots(),
      builder: (_, snap) {
        final docs = snap.data?.docs ?? [];
        final sorted = [...docs]..sort((a, b) {
            final aTime =
                (a["createdAt"] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
            final bTime =
                (b["createdAt"] as Timestamp?)?.millisecondsSinceEpoch ?? 0;
            return bTime.compareTo(aTime);
          });

        if (sorted.isEmpty) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text("🌙", style: TextStyle(fontSize: 48)),
              const SizedBox(height: 12),
              Text(
                "No ${widget.type == 'lore' ? 'lore' : 'characters'} yet\nbe first! ✨",
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white38, fontSize: 14, height: 1.6),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => const CreateOcPage()),
                child: const Text("Create one ›",
                    style: TextStyle(color: kGold, fontSize: 15)),
              ),
            ]),
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final cardHeight = constraints.maxHeight - 40;
            return Column(children: [
              Expanded(
                child: PageView.builder(
                  controller: _pageCtrl,
                  onPageChanged: (i) => setState(() => _currentIndex = i),
                  itemCount: sorted.length,
                  itemBuilder: (_, i) {
                    final distance = (i - _currentIndex).abs();
                    final scale = distance == 0 ? 1.0 : 0.85;
                    final opacity = distance == 0 ? 1.0 : 0.45;
                    return AnimatedScale(
                      scale: scale,
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                      child: AnimatedOpacity(
                        opacity: opacity,
                        duration: const Duration(milliseconds: 300),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 24),
                          child: AspectRatio(
                            aspectRatio: 0.72,
                            child: _OcFlipCard(
                                doc: sorted[i], isCenter: distance == 0),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  sorted.length.clamp(0, 8),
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
              const SizedBox(height: 8),
            ]);
          },
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  RP CARDS GACHA TAB
// ═══════════════════════════════════════════════════════════
class _RpCardsGachaTab extends StatefulWidget {
  @override
  State<_RpCardsGachaTab> createState() => _RpCardsGachaTabState();
}

class _RpCardsGachaTabState extends State<_RpCardsGachaTab> {
  late PageController _pageCtrl;
  int _currentIndex = 0;
  String? _statusFilter;

  static const _statusOptions = ["Available Now", "Available On"];
  static const _statusEmoji = {"Available Now": "✦", "Available On": "📅"};
  static const _statusColors = {
    "Available Now": kCatMemes,
    "Available On": kGold
  };

  @override
  void initState() {
    super.initState();
    _pageCtrl = PageController(viewportFraction: 0.72);
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _setFilter(String? filter) {
    if (_statusFilter == filter) return;
    final old = _pageCtrl;
    setState(() {
      _statusFilter = filter;
      _currentIndex = 0;
      _pageCtrl = PageController(viewportFraction: 0.72);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
          ),
          child: Row(children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _setFilter(null),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(26),
                    color: _statusFilter == null
                        ? kRebel.withValues(alpha: 0.25)
                        : Colors.transparent,
                    border: _statusFilter == null
                        ? Border.all(color: kRebel.withValues(alpha: 0.5))
                        : null,
                  ),
                  child: Center(
                    child: Text("✶  ALL",
                        style: TextStyle(
                          color: _statusFilter == null
                              ? kRebelLight
                              : Colors.white24,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                        )),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            ..._statusOptions.map((s) {
              final isActive = _statusFilter == s;
              final color = _statusColors[s]!;
              final emoji = _statusEmoji[s]!;
              return Expanded(
                child: GestureDetector(
                  onTap: () => _setFilter(isActive ? null : s),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.only(left: 4),
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(26),
                      color: isActive
                          ? color.withValues(alpha: 0.2)
                          : Colors.transparent,
                      border: isActive
                          ? Border.all(color: color.withValues(alpha: 0.6))
                          : null,
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(emoji,
                          style: TextStyle(
                              color: isActive ? color : Colors.white24,
                              fontSize: 11,
                              fontWeight: FontWeight.w900)),
                      const SizedBox(height: 1),
                      Text(s == "Available On" ? "AVAIL ON" : "AVAIL NOW",
                          style: TextStyle(
                              color: isActive ? color : Colors.white24,
                              fontSize: 7,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.8)),
                    ]),
                  ),
                ),
              );
            }),
          ]),
        ),
      ),
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _statusFilter == null
              ? FirebaseFirestore.instance
                  .collection("rp_cards")
                  .orderBy("createdAt", descending: true)
                  .limit(50)
                  .snapshots()
              : FirebaseFirestore.instance
                  .collection("rp_cards")
                  .where("status", isEqualTo: _statusFilter)
                  .limit(50)
                  .snapshots(),
          builder: (_, snap) {
            final docs = (snap.data?.docs ?? [])
                .where((d) => (d.data()["status"] as String?) != "Closed")
                .toList();

            if (docs.isEmpty) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_statusFilter != null ? "🔍" : "📖",
                      style: const TextStyle(fontSize: 48)),
                  const SizedBox(height: 12),
                  Text(
                    _statusFilter != null
                        ? "No \"$_statusFilter\" plots found~"
                        : "No RP plots yet\nbe first! ✨",
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: Colors.white38, fontSize: 14, height: 1.6),
                  ),
                  if (_statusFilter == null) ...[
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () => _showCreateRpCard(context),
                      child: const Text("Post a plot ›",
                          style: TextStyle(color: kGold, fontSize: 15)),
                    ),
                  ],
                ]),
              );
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                return Column(children: [
                  Expanded(
                    child: KeyedSubtree(
                      key: ValueKey(_statusFilter),
                      child: PageView.builder(
                        controller: _pageCtrl,
                        onPageChanged: (i) => setState(() => _currentIndex = i),
                        itemCount: docs.length,
                        itemBuilder: (_, i) {
                          final distance = (i - _currentIndex).abs();
                          final scale = distance == 0 ? 1.0 : 0.85;
                          final opacity = distance == 0 ? 1.0 : 0.45;
                          return AnimatedScale(
                            scale: scale,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOut,
                            child: AnimatedOpacity(
                              opacity: opacity,
                              duration: const Duration(milliseconds: 300),
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 6),
                                child: AspectRatio(
                                  aspectRatio: 0.72,
                                  child: _RpCardGachaCard(
                                      doc: docs[i], isCenter: distance == 0),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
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
                  const SizedBox(height: 8),
                ]);
              },
            );
          },
        ),
      ),
    ]);
  }

  void _showCreateRpCard(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _CreateRpCardSheet(),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  OC FLIP CARD (gacha sized)
// ═══════════════════════════════════════════════════════════
class _OcFlipCard extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final bool isCenter;
  const _OcFlipCard({required this.doc, required this.isCenter});
  @override
  State<_OcFlipCard> createState() => _OcFlipCardState();
}

class _OcFlipCardState extends State<_OcFlipCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _flipCtrl;
  late Animation<double> _flipAnim;
  bool _showBack = false;
  bool _expanding = false;

  @override
  void initState() {
    super.initState();
    _flipCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 480));
    _flipAnim = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _flipCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _flipCtrl.dispose();
    super.dispose();
  }

  void _onTap() {
    if (!widget.isCenter) return;
    if (_expanding) return;
    if (!_showBack) {
      setState(() => _showBack = true);
      _flipCtrl.forward();
    } else {
      setState(() => _expanding = true);
      Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => OcDetailPage(doc: widget.doc),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(
            opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.88, end: 1.0).animate(
                  CurvedAnimation(parent: anim, curve: Curves.easeOut)),
              child: child,
            ),
          ),
          transitionDuration: const Duration(milliseconds: 400),
        ),
      ).then((_) {
        if (mounted) {
          _flipCtrl.reverse().then((_) {
            if (mounted)
              setState(() {
                _showBack = false;
                _expanding = false;
              });
          });
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _flipAnim,
      builder: (_, __) {
        final angle = _flipAnim.value * 3.14159;
        final showingBack = angle > 1.5708;
        return GestureDetector(
          onTap: _onTap,
          child: Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.001)
              ..rotateY(angle),
            child: showingBack
                ? Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()..rotateY(3.14159),
                    child: _OcCardBack(doc: widget.doc),
                  )
                : _OcCardFront(
                    doc: widget.doc,
                    onRequestRp: () => sendRpRequest(context, widget.doc)),
          ),
        );
      },
    );
  }
}

// ── OC Card Front (gacha sized) ──
class _OcCardFront extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final VoidCallback onRequestRp;
  const _OcCardFront({required this.doc, required this.onRequestRp});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final name = d["name"] as String? ?? "Unnamed";
    final type = d["type"] as String? ?? "character";
    final imageUrl = d["imageUrl"] as String?;
    final authorName = d["username"] as String? ?? "rebel";
    final typeIcon = type == "lore" ? "📖" : "🌙";
    final typeLabel = type == "lore" ? "LORE" : "OC";

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1A0F2E), Color(0xFF0D0820)],
        ),
        border: Border.all(color: kGold.withValues(alpha: 0.45), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: kRebel.withValues(alpha: 0.3),
              blurRadius: 30,
              spreadRadius: 2),
          BoxShadow(color: kGold.withValues(alpha: 0.15), blurRadius: 40),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Stack(children: [
          // ── Full image ──
          Positioned.fill(
            child: imageUrl != null
                ? Image.network(imageUrl, fit: BoxFit.cover)
                : Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          kRebel.withValues(alpha: 0.3),
                          const Color(0xFF1A0F2E)
                        ],
                      ),
                    ),
                    child: Center(
                        child: Text(typeIcon,
                            style: const TextStyle(fontSize: 80))),
                  ),
          ),
          // ── Gradient overlay ──
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.transparent,
                    kNight.withValues(alpha: 0.85),
                    kNight
                  ],
                  stops: const [0.0, 0.45, 0.75, 1.0],
                ),
              ),
            ),
          ),
          // ── Top badge (like button) ──
          Positioned(
            top: 16,
            left: 16,
            child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection("ocs")
                  .doc(doc.id)
                  .snapshots(),
              builder: (_, snap) {
                final me = FirebaseAuth.instance.currentUser;
                final likedBy =
                    List<String>.from(snap.data?.data()?["likedBy"] ?? []);
                final isLiked = me != null && likedBy.contains(me.uid);
                final likeCount =
                    (snap.data?.data()?["likeCount"] as int?) ?? 0;
                return GestureDetector(
                  onTap: () async {
                    if (me == null) return;
                    final ref = FirebaseFirestore.instance
                        .collection("ocs")
                        .doc(doc.id);
                    if (isLiked) {
                      await ref.update({
                        "likedBy": FieldValue.arrayRemove([me.uid]),
                        "likeCount": FieldValue.increment(-1),
                      });
                    } else {
                      await ref.update({
                        "likedBy": FieldValue.arrayUnion([me.uid]),
                        "likeCount": FieldValue.increment(1),
                      });
                    }
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isLiked
                          ? kRebel.withValues(alpha: 0.25)
                          : kNight.withValues(alpha: 0.7),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: isLiked
                              ? kRebel.withValues(alpha: 0.6)
                              : kGold.withValues(alpha: 0.4)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      Icon(
                        isLiked
                            ? Icons.favorite_rounded
                            : Icons.favorite_border_rounded,
                        color: isLiked ? kRebel : kGoldLight,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Text("$likeCount",
                          style: TextStyle(
                              color: isLiked ? kRebelLight : kGoldLight,
                              fontSize: 9,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ),
                );
              },
            ),
          ),

          // ── Bottom info ──
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.toUpperCase(),
                      style: const TextStyle(
                          color: kGoldLight,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.5,
                          shadows: [Shadow(color: kGold, blurRadius: 20)]),
                    ),
                    const SizedBox(height: 4),
                    // Gold divider
                    Container(
                        height: 0.5,
                        decoration: const BoxDecoration(
                            gradient: LinearGradient(colors: [
                          Colors.transparent,
                          kGold,
                          Colors.transparent
                        ]))),
                    const SizedBox(height: 8),
                    // Quote
                    Builder(builder: (_) {
                      final quote = d["quote"] as String?;
                      final hasQuote = quote != null && quote.trim().isNotEmpty;
                      return Text(
                        hasQuote
                            ? '"${quote.trim()}"'
                            : '"just figuring it out..."',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 11,
                          fontStyle: FontStyle.italic,
                        ),
                      );
                    }),

                    const SizedBox(height: 10),
                    // Creator row — right aligned, tappable
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.pushNamed(
                            context,
                            '/profile',
                            arguments: d["authorId"] as String? ?? "",
                          ),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Text(
                              "@$authorName",
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.5),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(colors: [
                                  kRebel.withValues(alpha: 0.5),
                                  kGold.withValues(alpha: 0.5),
                                ]),
                                border: Border.all(
                                    color: kGold.withValues(alpha: 0.4),
                                    width: 1),
                              ),
                              child: d["photoUrl"] != null
                                  ? ClipOval(
                                      child: Image.network(d["photoUrl"]!,
                                          fit: BoxFit.cover))
                                  : const Center(
                                      child: Text("🌙",
                                          style: TextStyle(fontSize: 10))),
                            ),
                          ]),
                        ),
                      ],
                    ),
                  ]),
            ),
          ),
          // ── Corner decos ──
          Positioned(top: 10, left: 10, child: _cornerDeco()),
          Positioned(
              top: 10,
              right: 10,
              child: Transform.rotate(angle: 1.5708, child: _cornerDeco())),
          Positioned(
              bottom: 10,
              left: 10,
              child: Transform.rotate(angle: -1.5708, child: _cornerDeco())),
          Positioned(
              bottom: 10,
              right: 10,
              child: Transform.rotate(angle: 3.14159, child: _cornerDeco())),
        ]),
      ),
    );
  }

  Widget _cornerDeco() => SizedBox(
      width: 16, height: 16, child: CustomPaint(painter: _CornerDecoPainter()));
}

// ── OC Card Back (gacha sized) ──
class _OcCardBack extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _OcCardBack({required this.doc});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final name = d["name"] as String? ?? "Unnamed";
    final desc = d["description"] as String? ?? "";
    final tags = List<String>.from(d["tags"] ?? []);
    final type = d["type"] as String? ?? "character";
    final typeIcon = type == "lore" ? "📖" : "🌙";

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF110820), Color(0xFF07050F)],
        ),
        border: Border.all(color: kGold.withValues(alpha: 0.45), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: kRebel.withValues(alpha: 0.35),
              blurRadius: 30,
              spreadRadius: 2),
          BoxShadow(color: kGold.withValues(alpha: 0.18), blurRadius: 40),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(27),
        child: Stack(children: [
          Positioned(top: 10, left: 10, child: _cornerDeco()),
          Positioned(
              top: 10,
              right: 10,
              child: Transform.rotate(angle: 1.5708, child: _cornerDeco())),
          Positioned(
              bottom: 10,
              left: 10,
              child: Transform.rotate(angle: -1.5708, child: _cornerDeco())),
          Positioned(
              bottom: 10,
              right: 10,
              child: Transform.rotate(angle: 3.14159, child: _cornerDeco())),
          Padding(
            padding: const EdgeInsets.all(28),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(
                  child: Text("CHARACTER LORE",
                      style: TextStyle(
                          color: kGold.withValues(alpha: 0.6),
                          fontSize: 9,
                          letterSpacing: 3,
                          fontWeight: FontWeight.w700))),
              const SizedBox(height: 6),
              Center(
                  child: Container(
                      height: 0.5,
                      width: 100,
                      decoration: const BoxDecoration(
                          gradient: LinearGradient(colors: [
                        Colors.transparent,
                        kGold,
                        Colors.transparent
                      ])))),
              const SizedBox(height: 20),
              Center(
                child: Container(
                  width: 72,
                  height: 72,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [
                      kRebel.withValues(alpha: 0.4),
                      kGold.withValues(alpha: 0.4),
                    ]),
                    border: Border.all(
                        color: kGold.withValues(alpha: 0.5), width: 1.5),
                    boxShadow: [
                      BoxShadow(
                          color: kGold.withValues(alpha: 0.25), blurRadius: 16),
                    ],
                  ),
                  child: d["imageUrl"] != null
                      ? ClipOval(
                          child:
                              Image.network(d["imageUrl"]!, fit: BoxFit.cover))
                      : Center(
                          child: Text(typeIcon,
                              style: const TextStyle(fontSize: 28))),
                ),
              ),
              const SizedBox(height: 10),
              Center(
                child: Text(name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        color: kGoldLight,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(height: 16),
              Container(
                  height: 0.5,
                  decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                    Colors.transparent,
                    kRebel.withValues(alpha: 0.5),
                    Colors.transparent
                  ]))),
              const SizedBox(height: 16),
              Expanded(
                child: SingleChildScrollView(
                  child: Text(
                    desc.isEmpty ? "No lore written yet..." : desc,
                    style: TextStyle(
                      color: desc.isEmpty ? Colors.white24 : Colors.white70,
                      fontSize: 13,
                      height: 1.8,
                      fontStyle:
                          desc.isEmpty ? FontStyle.italic : FontStyle.normal,
                    ),
                  ),
                ),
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
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: kRebel.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: kRebel.withValues(alpha: 0.3)),
                            ),
                            child: Text("#$t",
                                style: const TextStyle(
                                    color: kRebelLight, fontSize: 10)),
                          ))
                      .toList(),
                ),
              ],
              const SizedBox(height: 16),
              Container(
                  height: 0.5,
                  decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                    Colors.transparent,
                    kGold.withValues(alpha: 0.5),
                    Colors.transparent
                  ]))),
              const SizedBox(height: 10),
              Center(
                child: Text("TAP AGAIN TO EXPAND",
                    style: TextStyle(
                        color: kGoldLight.withValues(alpha: 0.5),
                        fontSize: 8,
                        letterSpacing: 2)),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _cornerDeco() => SizedBox(
      width: 16, height: 16, child: CustomPaint(painter: _CornerDecoPainter()));
}

// ── RP Card Gacha Card ──────────────────────
class _RpCardGachaCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final bool isCenter;
  const _RpCardGachaCard({required this.doc, required this.isCenter});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final title = d["title"] as String? ?? "Untitled Plot";
    final description = d["description"] as String? ?? "";
    final requirements = d["requirements"] as String? ?? "";
    final tags = List<String>.from(d["tags"] ?? []);
    final authorName = d["authorUsername"] as String? ?? "rebel";
    final status = d["status"] as String? ?? "Available Now";
    final ageRating = d["ageRating"] as String? ?? "Any";
    final ocImageUrl = d["ocImageUrl"] as String?;
    final ocName = d["ocName"] as String? ?? "?";
    final me = FirebaseAuth.instance.currentUser;
    final isOwn = me?.uid == d["authorId"];
    final statusColor = status == "Available On" ? kGold : kCatMemes;
    final ageColor = ageRating == "18+"
        ? Colors.redAccent
        : ageRating == "13 - 17"
            ? kGold
            : kCatMemes;

    return GestureDetector(
      onTap: isCenter ? () => _onTapCard(context) : null,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(28),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF2A1F4E).withValues(alpha: 0.95),
              const Color(0xFF1A1035),
              const Color(0xFF0D0820),
            ],
          ),
          border: Border.all(color: kGold.withValues(alpha: 0.25), width: 1),
          boxShadow: [
            BoxShadow(
                color: kRebel.withValues(alpha: 0.2),
                blurRadius: 30,
                spreadRadius: 2),
            BoxShadow(color: kGold.withValues(alpha: 0.1), blurRadius: 40),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(27),
          child: Stack(children: [
            // ── Top shimmer line ──
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                  height: 1,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [
                      Colors.transparent,
                      kGold.withValues(alpha: 0.4),
                      Colors.transparent
                    ]),
                  )),
            ),
            // ── Corner decos ──
            Positioned(top: 10, left: 10, child: _cornerDeco()),
            Positioned(
                top: 10,
                right: 10,
                child: Transform.rotate(angle: 1.5708, child: _cornerDeco())),
            Positioned(
                bottom: 10,
                left: 10,
                child: Transform.rotate(angle: -1.5708, child: _cornerDeco())),
            Positioned(
                bottom: 10,
                right: 10,
                child: Transform.rotate(angle: 3.14159, child: _cornerDeco())),

            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── OC row ──
                    Row(children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: [
                            kRebel.withValues(alpha: 0.5),
                            kGold.withValues(alpha: 0.5)
                          ]),
                          border: Border.all(
                              color: kGold.withValues(alpha: 0.4), width: 1.5),
                        ),
                        child: ocImageUrl != null
                            ? ClipOval(
                                child: Image.network(ocImageUrl,
                                    fit: BoxFit.cover))
                            : const Center(
                                child:
                                    Text("🌙", style: TextStyle(fontSize: 22))),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                            Text(ocName,
                                style: const TextStyle(
                                    color: kGoldLight,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700)),
                            Text("@$authorName",
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.4),
                                    fontSize: 11)),
                          ])),
                      GestureDetector(
                        onTap: () => isOwn
                            ? _showOwnerMenu(context)
                            : _showGuestMenu(context),
                        child: Icon(Icons.more_vert,
                            color: Colors.white.withValues(alpha: 0.3),
                            size: 20),
                      ),
                    ]),
                    const SizedBox(height: 16),
                    Container(
                        height: 0.5,
                        decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                          Colors.transparent,
                          kGold.withValues(alpha: 0.3),
                          Colors.transparent
                        ]))),
                    const SizedBox(height: 16),

                    // ── Title ──
                    Text(title,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            height: 1.2),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 10),

                    // ── Badges ──
                    Row(children: [
                      _badge(
                          status == "Available On"
                              ? "Scheduled"
                              : "Available Now",
                          statusColor),
                      const SizedBox(width: 6),
                      _badge(ageRating, ageColor),
                    ]),
                    const SizedBox(height: 12),

                    // ── Description ──
                    if (description.isNotEmpty) ...[
                      Expanded(
                        child: SingleChildScrollView(
                          child: Text(description,
                              style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.6),
                                  fontSize: 13,
                                  height: 1.65,
                                  fontStyle: FontStyle.italic),
                              maxLines: 6,
                              overflow: TextOverflow.ellipsis),
                        ),
                      ),
                    ] else
                      const Spacer(),

                    // ── Requirements ──
                    if (requirements.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: kGold.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border:
                              Border.all(color: kGold.withValues(alpha: 0.2)),
                        ),
                        child: Row(children: [
                          const Text("✦",
                              style: TextStyle(color: kGold, fontSize: 10)),
                          const SizedBox(width: 6),
                          Expanded(
                              child: Text(requirements,
                                  style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.5),
                                      fontSize: 11),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis)),
                        ]),
                      ),
                    ],

                    // ── Tags ──
                    if (tags.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(spacing: 6, runSpacing: 6, children: [
                        ...tags.take(3).map((t) => Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: kRebel.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: kRebel.withValues(alpha: 0.3)),
                              ),
                              child: Text("#$t",
                                  style: const TextStyle(
                                      color: kRebelLight, fontSize: 10)),
                            )),
                        if (tags.length > 3)
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(10)),
                            child: Text("+${tags.length - 3}",
                                style: TextStyle(
                                    color: Colors.white38, fontSize: 10)),
                          ),
                      ]),
                    ],

                    const SizedBox(height: 16),
                    // ── Tap hint ──
                    Center(
                        child: Text("TAP TO VIEW FULL PLOT",
                            style: TextStyle(
                                color: kGoldLight.withValues(alpha: 0.4),
                                fontSize: 8,
                                letterSpacing: 2))),
                  ]),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _badge(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Text(label,
            style: TextStyle(
                color: color, fontSize: 9, fontWeight: FontWeight.w700)),
      );

  Widget _cornerDeco() => SizedBox(
      width: 14, height: 14, child: CustomPaint(painter: _CornerDecoPainter()));

  void _onTapCard(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    Navigator.push(
        context,
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => RpCardDetailPage(doc: doc),
          transitionsBuilder: (_, anim, __, child) => FadeTransition(
            opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(
                  CurvedAnimation(parent: anim, curve: Curves.easeOut)),
              child: child,
            ),
          ),
          transitionDuration: const Duration(milliseconds: 350),
        ));
  }

  void _showOwnerMenu(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text("Manage Plot",
              style: TextStyle(
                  color: kGoldLight,
                  fontSize: 15,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          _menuItem(
              icon: Icons.edit_outlined,
              color: kGold,
              label: "Edit RP Card",
              subtitle: "Change title, description or tags",
              onTap: () {
                Navigator.pop(context);
                showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => _EditRpCardSheet(doc: doc));
              }),
          const SizedBox(height: 10),
          _menuItem(
              icon: Icons.delete_outline,
              color: Colors.redAccent,
              label: "Delete RP Card",
              subtitle: "This can't be undone",
              onTap: () async {
                Navigator.pop(context);
                final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => Dialog(
                          backgroundColor: Colors.transparent,
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                                color: kDeep,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.red.withValues(alpha: 0.3))),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Text("Delete this plot?",
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 8),
                                  const Text("This can't be undone 🌙",
                                      style: TextStyle(color: Colors.white38)),
                                  const SizedBox(height: 20),
                                  Row(children: [
                                    Expanded(
                                        child: OutlinedButton(
                                            onPressed: () =>
                                                Navigator.pop(context, false),
                                            style: OutlinedButton.styleFrom(
                                                foregroundColor: Colors.white38,
                                                side: BorderSide(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.1)),
                                                shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            30))),
                                            child: const Text("Cancel"))),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: ElevatedButton(
                                            onPressed: () =>
                                                Navigator.pop(context, true),
                                            style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.red
                                                    .withValues(alpha: 0.8),
                                                foregroundColor: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            30))),
                                            child: const Text("Delete"))),
                                  ]),
                                ]),
                          ),
                        ));
                if (confirm == true) await doc.reference.delete();
              }),
        ]),
      ),
    );
  }

  void _showGuestMenu(BuildContext context) {
    final d = doc.data();
    final authorId = d["authorId"] as String? ?? "";
    final authorName = d["authorUsername"] as String? ?? "rebel";
    final me = FirebaseAuth.instance.currentUser;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text("More Options",
              style: TextStyle(
                  color: kGoldLight,
                  fontSize: 15,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          _menuItem(
              icon: Icons.flag_outlined,
              color: kGold,
              label: "Report RP Card",
              subtitle: "Flag this plot for review",
              onTap: () async {
                Navigator.pop(context);
                await _showReportSheet(context);
              }),
          const SizedBox(height: 10),
          _menuItem(
              icon: Icons.block,
              color: Colors.redAccent,
              label: "Block @$authorName",
              subtitle: "You won't see their content anymore",
              onTap: () async {
                Navigator.pop(context);
                final confirm = await showDialog<bool>(
                    context: context,
                    builder: (_) => Dialog(
                          backgroundColor: Colors.transparent,
                          child: Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                                color: kDeep,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: Colors.red.withValues(alpha: 0.3))),
                            child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text("Block @$authorName?",
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 8),
                                  const Text(
                                      "You won't see their posts or cards anymore.",
                                      style: TextStyle(color: Colors.white38),
                                      textAlign: TextAlign.center),
                                  const SizedBox(height: 20),
                                  Row(children: [
                                    Expanded(
                                        child: OutlinedButton(
                                            onPressed: () =>
                                                Navigator.pop(context, false),
                                            style: OutlinedButton.styleFrom(
                                                foregroundColor: Colors.white38,
                                                side: BorderSide(
                                                    color: Colors.white
                                                        .withValues(
                                                            alpha: 0.1)),
                                                shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            30))),
                                            child: const Text("Cancel"))),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: ElevatedButton(
                                            onPressed: () =>
                                                Navigator.pop(context, true),
                                            style: ElevatedButton.styleFrom(
                                                backgroundColor: Colors.red
                                                    .withValues(alpha: 0.8),
                                                foregroundColor: Colors.white,
                                                shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            30))),
                                            child: const Text("Block"))),
                                  ]),
                                ]),
                          ),
                        ));
                if (confirm == true && me != null) {
                  await FirebaseFirestore.instance
                      .collection("users")
                      .doc(me.uid)
                      .update({
                    "blockedUsers": FieldValue.arrayUnion([authorId])
                  });
                  if (context.mounted)
                    showRealmSnack(context, "@$authorName has been blocked 🌙");
                }
              }),
        ]),
      ),
    );
  }

  Future<void> _showReportSheet(BuildContext context) async {
    final reasons = [
      "Inappropriate content",
      "Spam or misleading",
      "Harassment or hate",
      "Underage content",
      "Other"
    ];
    String? selected;
    final me = FirebaseAuth.instance.currentUser;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Container(
          padding: EdgeInsets.fromLTRB(
              20, 16, 20, MediaQuery.of(ctx).viewInsets.bottom + 28),
          decoration: BoxDecoration(
              color: kDeep,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border.all(color: kGold.withValues(alpha: 0.2))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            const Text("🚩 Report Plot",
                style: TextStyle(
                    color: kGoldLight,
                    fontSize: 15,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text("Why are you reporting this?",
                style: TextStyle(color: Colors.white38, fontSize: 12)),
            const SizedBox(height: 16),
            ...reasons.map((r) => GestureDetector(
                  onTap: () => setS(() => selected = r),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      color: selected == r
                          ? kRebel.withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: selected == r
                              ? kRebel.withValues(alpha: 0.6)
                              : Colors.white12),
                    ),
                    child: Row(children: [
                      Icon(
                          selected == r
                              ? Icons.radio_button_checked
                              : Icons.radio_button_off,
                          color: selected == r ? kRebelLight : Colors.white38,
                          size: 16),
                      const SizedBox(width: 10),
                      Text(r,
                          style: TextStyle(
                              color:
                                  selected == r ? kRebelLight : Colors.white60,
                              fontSize: 13,
                              fontWeight: selected == r
                                  ? FontWeight.w700
                                  : FontWeight.normal)),
                    ]),
                  ),
                )),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: selected == null
                  ? null
                  : () async {
                      if (me == null) return;
                      await FirebaseFirestore.instance
                          .collection("reports")
                          .add({
                        "type": "rp_card",
                        "targetId": doc.id,
                        "targetTitle": doc.data()["title"] ?? "",
                        "reason": selected,
                        "reportedBy": me.uid,
                        "reportedAt": FieldValue.serverTimestamp(),
                      });
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted)
                        showRealmSnack(context,
                            "Report submitted 🌙 We'll review it soon.");
                    },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: selected != null
                      ? const LinearGradient(
                          colors: [Color(0xFFB8860B), kGold, kGoldLight])
                      : null,
                  color: selected == null
                      ? Colors.white.withValues(alpha: 0.06)
                      : null,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: selected != null
                      ? [
                          BoxShadow(
                              color: kGold.withValues(alpha: 0.35),
                              blurRadius: 16)
                        ]
                      : [],
                ),
                child: Center(
                    child: Text("Submit Report",
                        style: TextStyle(
                            color: selected != null ? kNight : Colors.white24,
                            fontWeight: FontWeight.w800,
                            fontSize: 14))),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  static Widget _menuItem(
          {required IconData icon,
          required Color color,
          required String label,
          required String subtitle,
          required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: color.withValues(alpha: 0.2))),
          child: Row(children: [
            Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 18)),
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

class _CornerDecoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = kGold.withValues(alpha: 0.4)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset.zero, Offset(size.width, 0), p);
    canvas.drawLine(Offset.zero, Offset(0, size.height), p);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── OC Selector Sheet ────────────────────────
class _OcSelectorSheet extends StatefulWidget {
  final void Function(String id, String name, String? imageUrl) onSelected;
  const _OcSelectorSheet({required this.onSelected});
  @override
  State<_OcSelectorSheet> createState() => _OcSelectorSheetState();
}

class _OcSelectorSheetState extends State<_OcSelectorSheet> {
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!;
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.75),
      decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2))),
      child: Column(children: [
        const SizedBox(height: 12),
        Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        const Text("✦ Choose your OC",
            style: TextStyle(
                color: kGoldLight, fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text("Which character represents you in this plot?",
            style: TextStyle(color: Colors.white38, fontSize: 12)),
        const SizedBox(height: 16),
        Container(height: 0.5, color: Colors.white12),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection("ocs")
                .where("authorId", isEqualTo: me.uid)
                .where("type", isEqualTo: "character")
                .snapshots(),
            builder: (_, snap) {
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return const Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text("🌙", style: TextStyle(fontSize: 32)),
                  SizedBox(height: 8),
                  Text("You have no characters yet!",
                      style: TextStyle(color: Colors.white38)),
                ]));
              }
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.8),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final d = docs[i].data();
                  final name = d["name"] as String? ?? "?";
                  final imageUrl = d["imageUrl"] as String?;
                  final isSelected = _selectedId == docs[i].id;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedId = docs[i].id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: isSelected
                            ? kRebel.withValues(alpha: 0.2)
                            : Colors.white.withValues(alpha: 0.04),
                        border: Border.all(
                            color: isSelected ? kRebel : Colors.white12,
                            width: isSelected ? 2 : 1),
                        boxShadow: isSelected
                            ? [
                                BoxShadow(
                                    color: kRebel.withValues(alpha: 0.3),
                                    blurRadius: 12)
                              ]
                            : [],
                      ),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 56,
                              height: 56,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: LinearGradient(colors: [
                                    kRebel.withValues(alpha: 0.4),
                                    kGold.withValues(alpha: 0.4)
                                  ]),
                                  border: isSelected
                                      ? Border.all(color: kRebel, width: 2)
                                      : null),
                              child: imageUrl != null
                                  ? ClipOval(
                                      child: Image.network(imageUrl,
                                          fit: BoxFit.cover))
                                  : const Center(
                                      child: Text("🌙",
                                          style: TextStyle(fontSize: 22))),
                            ),
                            const SizedBox(height: 8),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 4),
                              child: Text(name,
                                  textAlign: TextAlign.center,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                      color: isSelected
                                          ? kRebelLight
                                          : Colors.white70,
                                      fontSize: 11,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.normal)),
                            ),
                          ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, 8, 16, MediaQuery.of(context).padding.bottom + 16),
          child: GestureDetector(
            onTap: _selectedId == null
                ? null
                : () {
                    FirebaseFirestore.instance
                        .collection("ocs")
                        .doc(_selectedId)
                        .get()
                        .then((snap) {
                      final d = snap.data();
                      if (d != null) {
                        widget.onSelected(
                            _selectedId!, d["name"] ?? "?", d["imageUrl"]);
                        Navigator.pop(context);
                      }
                    });
                  },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                gradient: _selectedId != null
                    ? const LinearGradient(
                        colors: [Color(0xFFB8860B), kGold, kGoldLight])
                    : null,
                color: _selectedId == null
                    ? Colors.white.withValues(alpha: 0.06)
                    : null,
                borderRadius: BorderRadius.circular(30),
                boxShadow: _selectedId != null
                    ? [
                        BoxShadow(
                            color: kGold.withValues(alpha: 0.35),
                            blurRadius: 16)
                      ]
                    : [],
              ),
              child: Center(
                  child: Text(
                _selectedId == null ? "Select a character first" : "Confirm ✦",
                style: TextStyle(
                    color: _selectedId != null ? kNight : Colors.white24,
                    fontWeight: FontWeight.w800,
                    fontSize: 14),
              )),
            ),
          ),
        ),
      ]),
    );
  }
}

// ── RP Card Detail Page ──────────────────────
class RpCardDetailPage extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const RpCardDetailPage({required this.doc, super.key});
  @override
  State<RpCardDetailPage> createState() => _RpCardDetailPageState();
}

class _RpCardDetailPageState extends State<RpCardDetailPage>
    with TickerProviderStateMixin {
  late AnimationController _entryCtrl, _pulseCtrl, _sparkleCtrl;
  late Animation<double> _fadeAnim, _slideAnim, _pulse, _sparkle;

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: kNight,
      statusBarIconBrightness: Brightness.light,
    ));
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500))
      ..repeat(reverse: true);
    _sparkleCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500))
      ..repeat(reverse: true);
    _fadeAnim = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<double>(begin: 40, end: 0)
        .animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut));
    _pulse = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut);
    _sparkle = CurvedAnimation(parent: _sparkleCtrl, curve: Curves.easeInOut);
    _entryCtrl.forward();
  }

  void _showOptionsMenu(BuildContext context, bool isOwn) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, MediaQuery.of(context).padding.bottom + 28),
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          // ── Save / Unsave ──
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection("ocs")
                .doc(widget.doc.id)
                .snapshots(),
            builder: (_, snap) {
              final me = FirebaseAuth.instance.currentUser;
              final savedBy =
                  List<String>.from(snap.data?.data()?["savedBy"] ?? []);
              final isSaved = me != null && savedBy.contains(me.uid);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _optionTile(
                  icon: isSaved
                      ? Icons.bookmark_rounded
                      : Icons.bookmark_border_rounded,
                  color: kGold,
                  label: isSaved ? "Unsave Character" : "Save Character",
                  subtitle: isSaved
                      ? "Remove from your saved OCs"
                      : "Add this OC to your saved list",
                  onTap: () async {
                    if (me == null) return;
                    final ref = FirebaseFirestore.instance
                        .collection("ocs")
                        .doc(widget.doc.id);
                    if (isSaved) {
                      await ref.update({
                        "savedBy": FieldValue.arrayRemove([me.uid]),
                      });
                    } else {
                      await ref.update({
                        "savedBy": FieldValue.arrayUnion([me.uid]),
                      });
                    }
                    if (context.mounted) Navigator.pop(context);
                  },
                ),
              );
            },
          ),
          if (isOwn) ...[
            _optionTile(
                icon: Icons.edit_outlined,
                color: kGold,
                label: "Edit Character",
                subtitle: "Update your OC's info",
                onTap: () {
                  Navigator.pop(context);
                  showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => _EditOcSheet(doc: widget.doc));
                }),
            const SizedBox(height: 10),
            _optionTile(
                icon: Icons.delete_outline,
                color: Colors.redAccent,
                label: "Delete Character",
                subtitle: "This can't be undone",
                onTap: () async {
                  Navigator.pop(context);
                  final confirm = await showDialog<bool>(
                      context: context, builder: (_) => _DeleteDialog());
                  if (confirm == true && context.mounted) {
                    await FirebaseFirestore.instance
                        .collection("ocs")
                        .doc(widget.doc.id)
                        .delete();
                    if (context.mounted) Navigator.pop(context);
                  }
                }),
          ] else ...[
            _optionTile(
                icon: Icons.mail_outline_rounded,
                color: kRebel,
                label: "Send RP Request",
                subtitle: "Request to RP with this character",
                onTap: () {
                  Navigator.pop(context);
                  sendRpRequest(context, widget.doc);
                }),
            const SizedBox(height: 10),
            _optionTile(
                icon: Icons.flag_outlined,
                color: Colors.white54,
                label: "Report Character",
                subtitle: "Flag this OC for review",
                onTap: () {
                  Navigator.pop(context);
                }),
          ],
        ]),
      ),
    );
  }

  Widget _optionTile(
          {required IconData icon,
          required Color color,
          required String label,
          required String subtitle,
          required VoidCallback onTap}) =>
      GestureDetector(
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
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 18)),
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
  @override
  void dispose() {
    _entryCtrl.dispose();

    super.dispose();
  }

  Widget _badge(String label, Color color) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: color.withValues(alpha: 0.4))),
        child: Text(label,
            style: TextStyle(
                color: color, fontSize: 10, fontWeight: FontWeight.w700)),
      );

  Widget _sectionBox(String label, String content, Color accentColor) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: accentColor.withValues(alpha: 0.2))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(
                  color: accentColor.withValues(alpha: 0.7),
                  fontSize: 9,
                  letterSpacing: 2,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(content,
              style: const TextStyle(
                  color: Color(0xDDFFFFFF),
                  fontSize: 14,
                  height: 1.65,
                  fontStyle: FontStyle.italic)),
        ]),
      );

  void _onPressJoin(BuildContext context) {
    showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _OcPickerSheet(rpCardDoc: widget.doc));
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.doc.data();
    final title = d["title"] as String? ?? "Untitled Plot";
    final description = d["description"] as String? ?? "";
    final requirements = d["requirements"] as String? ?? "";
    final tags = List<String>.from(d["tags"] ?? []);
    final authorName = d["authorUsername"] as String? ?? "rebel";
    final ocName = d["ocName"] as String? ?? "?";
    final ocImageUrl = d["ocImageUrl"] as String?;
    final status = d["status"] as String? ?? "Available Now";
    final ageRating = d["ageRating"] as String? ?? "Any";
    final joinedCount = d["joinedCount"] as int? ?? 0;
    final me = FirebaseAuth.instance.currentUser;
    final isOwn = me?.uid == d["authorId"];
    final ageColor = ageRating == "18+"
        ? Colors.redAccent
        : ageRating == "13 - 17"
            ? kGold
            : kCatMemes;
    final statusColor = status == "Available On" ? kGold : kCatMemes;

    return Scaffold(
      backgroundColor: kNight,
      body: Stack(children: [
        Container(
            decoration: const BoxDecoration(
                gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
              Color(0xFF1A0F2E),
              Color(0xFF110820),
              Color(0xFF07050F)
            ],
                    stops: [
              0.0,
              0.5,
              1.0
            ]))),
        Positioned(
          top: -60,
          left: 0,
          right: 0,
          child: AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => Container(
                  height: 200,
                  decoration: BoxDecoration(
                      gradient: RadialGradient(colors: [
                    kRebel.withValues(alpha: 0.15 + _pulse.value * 0.08),
                    Colors.transparent
                  ])))),
        ),
        const ParticleBackground(),
        SafeArea(
          child: FadeTransition(
            opacity: _fadeAnim,
            child: AnimatedBuilder(
              animation: _slideAnim,
              builder: (_, child) => Transform.translate(
                  offset: Offset(0, _slideAnim.value), child: child),
              child: Column(children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(children: [
                    GestureDetector(
                      onTap: () => Navigator.pop(context),
                      child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                              color: kDeep.withValues(alpha: 0.85),
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: kGold.withValues(alpha: 0.3))),
                          child: const Icon(Icons.arrow_back_ios_new,
                              color: kGoldLight, size: 14)),
                    ),
                    const SizedBox(width: 12),
                    const Text("RP Plot",
                        style: TextStyle(
                            color: Colors.white38,
                            fontSize: 13,
                            letterSpacing: 2)),
                  ]),
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                    child: Column(children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 28, horizontal: 20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(28),
                          gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                const Color(0xFF2A1F4E).withValues(alpha: 0.9),
                                const Color(0xFF1A1035).withValues(alpha: 0.95)
                              ]),
                          border:
                              Border.all(color: kGold.withValues(alpha: 0.2)),
                          boxShadow: [
                            BoxShadow(
                                color: kRebel.withValues(alpha: 0.2),
                                blurRadius: 30,
                                spreadRadius: -5)
                          ],
                        ),
                        child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              Column(children: [
                                AnimatedBuilder(
                                    animation: _pulse,
                                    builder: (_, __) => Container(
                                          width: 90,
                                          height: 90,
                                          decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              gradient: LinearGradient(colors: [
                                                kRebel.withValues(alpha: 0.5),
                                                kGold.withValues(alpha: 0.5)
                                              ]),
                                              border: Border.all(
                                                  color: kGold.withValues(
                                                      alpha: 0.4 +
                                                          _pulse.value * 0.2),
                                                  width: 2),
                                              boxShadow: [
                                                BoxShadow(
                                                    color: kGold.withValues(
                                                        alpha: 0.2 +
                                                            _pulse.value *
                                                                0.15),
                                                    blurRadius: 20)
                                              ]),
                                          child: ocImageUrl != null
                                              ? ClipOval(
                                                  child: Image.network(
                                                      ocImageUrl,
                                                      fit: BoxFit.cover))
                                              : const Center(
                                                  child: Text("🌙",
                                                      style: TextStyle(
                                                          fontSize: 32))),
                                        )),
                                const SizedBox(height: 10),
                                Text(ocName,
                                    style: const TextStyle(
                                        color: kGoldLight,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700)),
                                Text("@$authorName",
                                    style: TextStyle(
                                        color: Colors.white
                                            .withValues(alpha: 0.35),
                                        fontSize: 10)),
                              ]),
                              Column(children: [
                                AnimatedBuilder(
                                    animation: _sparkle,
                                    builder: (_, __) => Transform.scale(
                                          scale: 0.9 + _sparkle.value * 0.2,
                                          child: Text("✦",
                                              style: TextStyle(
                                                  color: kGold.withValues(
                                                      alpha: 0.5 +
                                                          _sparkle.value * 0.4),
                                                  fontSize: 28,
                                                  shadows: [
                                                    Shadow(
                                                        color: kGold.withValues(
                                                            alpha: 0.5),
                                                        blurRadius: 20)
                                                  ])),
                                        )),
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                      color:
                                          statusColor.withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                          color: statusColor.withValues(
                                              alpha: 0.3))),
                                  child: Text(
                                      joinedCount >= 2 ? "FULL" : "OPEN",
                                      style: TextStyle(
                                          color: joinedCount >= 2
                                              ? Colors.redAccent
                                              : kCatMemes,
                                          fontSize: 8,
                                          letterSpacing: 1.5,
                                          fontWeight: FontWeight.w800)),
                                ),
                              ]),
                              Column(children: [
                                GestureDetector(
                                  onTap: isOwn || joinedCount >= 2
                                      ? null
                                      : () => _onPressJoin(context),
                                  child: AnimatedBuilder(
                                      animation: _pulse,
                                      builder: (_, __) => Container(
                                            width: 90,
                                            height: 90,
                                            decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: const Color(0xFF1A1035),
                                                border: Border.all(
                                                    color: isOwn
                                                        ? Colors.white12
                                                        : joinedCount >= 2
                                                            ? Colors.white12
                                                            : kRebel.withValues(
                                                                alpha: 0.4 +
                                                                    _pulse.value *
                                                                        0.3),
                                                    width: 2,
                                                    strokeAlign: BorderSide
                                                        .strokeAlignOutside),
                                                boxShadow:
                                                    isOwn || joinedCount >= 2
                                                        ? []
                                                        : [
                                                            BoxShadow(
                                                                color: kRebel.withValues(
                                                                    alpha: 0.15 +
                                                                        _pulse.value *
                                                                            0.15),
                                                                blurRadius: 20)
                                                          ]),
                                            child: Center(
                                                child: joinedCount >= 2
                                                    ? Text("✦",
                                                        style: TextStyle(
                                                            color: kGold
                                                                .withValues(
                                                                    alpha: 0.5),
                                                            fontSize: 20,
                                                            fontWeight:
                                                                FontWeight
                                                                    .w300))
                                                    : isOwn
                                                        ? Text("?",
                                                            style: TextStyle(
                                                                color: Colors
                                                                    .white
                                                                    .withValues(
                                                                        alpha:
                                                                            0.2),
                                                                fontSize: 28,
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w300))
                                                        : Column(
                                                            mainAxisSize:
                                                                MainAxisSize
                                                                    .min,
                                                            children: [
                                                                Text("?",
                                                                    style: TextStyle(
                                                                        color: kRebelLight.withValues(
                                                                            alpha:
                                                                                0.8),
                                                                        fontSize:
                                                                            24,
                                                                        fontWeight:
                                                                            FontWeight.w300)),
                                                                Text("tap me",
                                                                    style: TextStyle(
                                                                        color: kRebel.withValues(
                                                                            alpha:
                                                                                0.7),
                                                                        fontSize:
                                                                            7,
                                                                        letterSpacing:
                                                                            0.5,
                                                                        fontWeight:
                                                                            FontWeight.w600)),
                                                              ])),
                                          )),
                                ),
                                const SizedBox(height: 10),
                                if (joinedCount >= 2)
                                  Text("Taken",
                                      style: TextStyle(
                                          color: Colors.white38,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700))
                                else if (!isOwn)
                                  Text("Your turn",
                                      style: TextStyle(
                                          color: kRebelLight,
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700))
                                else
                                  const SizedBox(height: 22),
                              ]),
                            ]),
                      ),
                      const SizedBox(height: 24),
                      Row(children: [
                        _badge(ageRating, ageColor),
                        const SizedBox(width: 8),
                        _badge(
                            status == "Available On"
                                ? "Scheduled"
                                : "Available Now",
                            statusColor),
                      ]),
                      const SizedBox(height: 20),
                      Align(
                          alignment: Alignment.centerLeft,
                          child: Text(title,
                              style: const TextStyle(
                                  color: kGoldLight,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                  shadows: [
                                    Shadow(color: kGold, blurRadius: 20)
                                  ]))),
                      const SizedBox(height: 20),
                      if (description.isNotEmpty) ...[
                        _sectionBox("SCENARIO", description, kCatOC),
                        const SizedBox(height: 14)
                      ],
                      if (requirements.isNotEmpty) ...[
                        _sectionBox("REQUIREMENTS", requirements, kGold),
                        const SizedBox(height: 14)
                      ],
                      if (tags.isNotEmpty) ...[
                        Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: tags
                                    .map((t) => Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 5),
                                          decoration: BoxDecoration(
                                              color:
                                                  kRebel.withValues(alpha: 0.1),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                              border: Border.all(
                                                  color: kRebel.withValues(
                                                      alpha: 0.3))),
                                          child: Text("#$t",
                                              style: const TextStyle(
                                                  color: kRebelLight,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600)),
                                        ))
                                    .toList())),
                        const SizedBox(height: 14),
                      ],
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
        if (!isOwn && joinedCount < 2)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                  20, 16, 20, MediaQuery.of(context).padding.bottom + 16),
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                    Colors.transparent,
                    kNight.withValues(alpha: 0.98)
                  ])),
              child: GestureDetector(
                onTap: () => _onPressJoin(context),
                child: AnimatedBuilder(
                    animation: _pulse,
                    builder: (_, __) => Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(colors: [
                              Color(0xFF6B21A8),
                              kRebel,
                              Color(0xFF9333EA)
                            ]),
                            borderRadius: BorderRadius.circular(30),
                            boxShadow: [
                              BoxShadow(
                                  color: kRebel.withValues(
                                      alpha: 0.35 + _pulse.value * 0.2),
                                  blurRadius: 20 + _pulse.value * 10)
                            ],
                          ),
                          child: const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text("📩", style: TextStyle(fontSize: 18)),
                                SizedBox(width: 10),
                                Text("Request RP",
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 16,
                                        letterSpacing: 0.5)),
                              ]),
                        )),
              ),
            ),
          ),
        if (joinedCount >= 2 && !isOwn)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: EdgeInsets.fromLTRB(
                  20, 16, 20, MediaQuery.of(context).padding.bottom + 16),
              decoration: BoxDecoration(
                  gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                    Colors.transparent,
                    kNight.withValues(alpha: 0.98)
                  ])),
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 16),
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(color: Colors.white12)),
                child: const Center(
                    child: Text("This plot is full 🌙",
                        style: TextStyle(
                            color: Colors.white38,
                            fontWeight: FontWeight.w700,
                            fontSize: 15))),
              ),
            ),
          ),
      ]),
    );
  }
}

// ── OC Picker Bottom Sheet ───────────────────
class _OcPickerSheet extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> rpCardDoc;
  const _OcPickerSheet({required this.rpCardDoc});
  @override
  State<_OcPickerSheet> createState() => _OcPickerSheetState();
}

class _OcPickerSheetState extends State<_OcPickerSheet> {
  String? _selectedOcId;
  String _search = "";
  final _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!;
    final plotTitle =
        widget.rpCardDoc.data()["title"] as String? ?? "this plot";
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.8),
      decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2))),
      child: Column(children: [
        const SizedBox(height: 12),
        Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(children: [
              const Text("📖 Choose your character",
                  style: TextStyle(
                      color: kGoldLight,
                      fontSize: 16,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Who will join "$plotTitle"?',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white38, fontSize: 12)),
            ])),
        const SizedBox(height: 14),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kRebel.withValues(alpha: 0.3))),
              child: TextField(
                controller: _searchCtrl,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                onChanged: (v) => setState(() => _search = v.toLowerCase()),
                decoration: InputDecoration(
                  hintText: "Search your characters...",
                  hintStyle:
                      TextStyle(color: Colors.white.withValues(alpha: 0.25)),
                  prefixIcon: Icon(Icons.search,
                      color: kRebel.withValues(alpha: 0.6), size: 18),
                  suffixIcon: _search.isNotEmpty
                      ? GestureDetector(
                          onTap: () {
                            _searchCtrl.clear();
                            setState(() => _search = "");
                          },
                          child: Icon(Icons.close,
                              color: Colors.white38, size: 16))
                      : null,
                  border: InputBorder.none,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                ),
              ),
            )),
        const SizedBox(height: 12),
        Container(height: 0.5, color: Colors.white12),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection("ocs")
                .where("authorId", isEqualTo: me.uid)
                .where("type", isEqualTo: "character")
                .snapshots(),
            builder: (_, snap) {
              final allDocs = snap.data?.docs ?? [];
              final docs = _search.isEmpty
                  ? allDocs
                  : allDocs
                      .where((d) => (d["name"] as String? ?? "")
                          .toLowerCase()
                          .contains(_search))
                      .toList();
              if (allDocs.isEmpty)
                return const Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text("🌙", style: TextStyle(fontSize: 32)),
                  SizedBox(height: 8),
                  Text("You have no characters yet!",
                      style: TextStyle(color: Colors.white38))
                ]));
              if (docs.isEmpty)
                return Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text("🔍", style: TextStyle(fontSize: 32)),
                  const SizedBox(height: 8),
                  Text('No characters match "$_search"',
                      style: const TextStyle(color: Colors.white38))
                ]));
              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.8),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final d = docs[i].data();
                  final name = d["name"] as String? ?? "?";
                  final imageUrl = d["imageUrl"] as String?;
                  final isSelected = _selectedOcId == docs[i].id;
                  return GestureDetector(
                    onTap: () => setState(() => _selectedOcId = docs[i].id),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          color: isSelected
                              ? kRebel.withValues(alpha: 0.2)
                              : Colors.white.withValues(alpha: 0.04),
                          border: Border.all(
                              color: isSelected ? kRebel : Colors.white12,
                              width: isSelected ? 2 : 1),
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                      color: kRebel.withValues(alpha: 0.3),
                                      blurRadius: 12)
                                ]
                              : []),
                      child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    gradient: LinearGradient(colors: [
                                      kRebel.withValues(alpha: 0.4),
                                      kGold.withValues(alpha: 0.4)
                                    ]),
                                    border: isSelected
                                        ? Border.all(color: kRebel, width: 2)
                                        : null),
                                child: imageUrl != null
                                    ? ClipOval(
                                        child: Image.network(imageUrl,
                                            fit: BoxFit.cover))
                                    : const Center(
                                        child: Text("🌙",
                                            style: TextStyle(fontSize: 22)))),
                            const SizedBox(height: 8),
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 4),
                                child: Text(name,
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: isSelected
                                            ? kRebelLight
                                            : Colors.white70,
                                        fontSize: 11,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.normal))),
                          ]),
                    ),
                  );
                },
              );
            },
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, 8, 16, MediaQuery.of(context).padding.bottom + 16),
          child: GestureDetector(
            onTap: _selectedOcId == null ? null : () => _sendRequest(context),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                gradient: _selectedOcId != null
                    ? const LinearGradient(
                        colors: [Color(0xFFB8860B), kGold, kGoldLight])
                    : null,
                color: _selectedOcId == null
                    ? Colors.white.withValues(alpha: 0.06)
                    : null,
                borderRadius: BorderRadius.circular(30),
                boxShadow: _selectedOcId != null
                    ? [
                        BoxShadow(
                            color: kGold.withValues(alpha: 0.35),
                            blurRadius: 16)
                      ]
                    : [],
              ),
              child: Center(
                  child: Text(
                      _selectedOcId == null
                          ? "Select a character first"
                          : "Send RP Request 📩",
                      style: TextStyle(
                          color:
                              _selectedOcId != null ? kNight : Colors.white24,
                          fontWeight: FontWeight.w800,
                          fontSize: 14))),
            ),
          ),
        ),
      ]),
    );
  }

  Future<void> _sendRequest(BuildContext context) async {
    final rpData = widget.rpCardDoc.data();
    final toUid = rpData["authorId"] as String? ?? "";
    final toUsername = rpData["authorUsername"] as String? ?? "rebel";
    final plotTitle = rpData["title"] as String? ?? "this plot";
    final ocSnap = await FirebaseFirestore.instance
        .collection("ocs")
        .doc(_selectedOcId)
        .get();
    final ocName = ocSnap.data()?["name"] as String? ?? "my character";

    if (!context.mounted) return;
    Navigator.pop(context); // close OC picker
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RpRequestSheet(
        toUid: toUid,
        toUsername: toUsername,
        contextLabel: plotTitle,
        ocId: _selectedOcId,
        ocName: ocName,
        rpCardId: widget.rpCardDoc.id,
        rpCardTitle: plotTitle,
      ),
    );
  }
}

// ── Edit RP Card Sheet ───────────────────────
class _EditRpCardSheet extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _EditRpCardSheet({required this.doc});
  @override
  State<_EditRpCardSheet> createState() => _EditRpCardSheetState();
}

class _EditRpCardSheetState extends State<_EditRpCardSheet> {
  late final TextEditingController _titleCtrl,
      _descCtrl,
      _tagsCtrl,
      _fromCtrl,
      _untilCtrl;
  late String _status;
  bool _saving = false;

  static const _statusColors = {
    "Available Now": kCatMemes,
    "Available On": kGold
  };
  static const _statusEmoji = {"Available Now": "✦", "Available On": "📅"};

  @override
  void initState() {
    super.initState();
    final d = widget.doc.data();
    _titleCtrl = TextEditingController(text: d["title"] ?? "");
    _descCtrl = TextEditingController(text: d["description"] ?? "");
    _tagsCtrl = TextEditingController(
        text: List<String>.from(d["tags"] ?? []).join(", "));
    _status = d["status"] ?? "Available Now";
    _fromCtrl = TextEditingController(text: d["availableFrom"] ?? "");
    _untilCtrl = TextEditingController(text: d["availableUntil"] ?? "");
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _tagsCtrl.dispose();
    _fromCtrl.dispose();
    _untilCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty) return;
    setState(() => _saving = true);
    final rawTags = _tagsCtrl.text
        .split(',')
        .map((t) => t.trim().replaceAll('#', ''))
        .where((t) => t.isNotEmpty)
        .take(5)
        .toList();
    await widget.doc.reference.update({
      "title": title,
      "description": _descCtrl.text.trim(),
      "tags": rawTags,
      "status": _status,
      "availableFrom": _status == "Available On"
          ? _fromCtrl.text.trim()
          : FieldValue.delete(),
      "availableUntil": _status == "Available On"
          ? _untilCtrl.text.trim()
          : FieldValue.delete(),
    });
    if (mounted) {
      setState(() => _saving = false);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
            color: kDeep,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: kGold.withValues(alpha: 0.2))),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text("✏️ Edit RP Plot",
              style: TextStyle(
                  color: kGoldLight,
                  fontSize: 17,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          _field(_titleCtrl, "Plot title *", maxLines: 1),
          const SizedBox(height: 10),
          _field(_descCtrl, "Describe the plot...", maxLines: 3),
          const SizedBox(height: 10),
          _field(_tagsCtrl, "Tags (comma separated)", maxLines: 1),
          const SizedBox(height: 12),
          Row(children: [
            Text("Status  ",
                style: TextStyle(
                    color: Colors.white38, fontSize: 11, letterSpacing: 1)),
            ...["Available Now", "Available On"].map((s) {
              final isActive = _status == s;
              final color = _statusColors[s]!;
              return GestureDetector(
                onTap: () => setState(() => _status = s),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.only(left: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                      color: isActive
                          ? color.withValues(alpha: 0.18)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                          color: isActive
                              ? color.withValues(alpha: 0.6)
                              : Colors.white12)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(_statusEmoji[s]!,
                        style: TextStyle(
                            color: isActive ? color : Colors.white24,
                            fontSize: 10)),
                    const SizedBox(width: 4),
                    Text(s == "Available On" ? "AVAIL ON" : "AVAIL NOW",
                        style: TextStyle(
                            color: isActive ? color : Colors.white38,
                            fontSize: 10,
                            fontWeight: isActive
                                ? FontWeight.w700
                                : FontWeight.normal)),
                  ]),
                ),
              );
            }),
          ]),
          if (_status == "Available On") ...[
            const SizedBox(height: 12),
            Row(children: [
              Expanded(child: _field(_fromCtrl, "From date", maxLines: 1)),
              const SizedBox(width: 10),
              Expanded(child: _field(_untilCtrl, "Until date", maxLines: 1))
            ]),
          ],
          const SizedBox(height: 16),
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
    );
  }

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

// ── Create RP Card Sheet ─────────────────────
class _CreateRpCardSheet extends StatefulWidget {
  const _CreateRpCardSheet();
  @override
  State<_CreateRpCardSheet> createState() => _CreateRpCardSheetState();
}

class _CreateRpCardSheetState extends State<_CreateRpCardSheet> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  final _reqCtrl = TextEditingController();
  final _fromCtrl = TextEditingController();
  final _untilCtrl = TextEditingController();
  String _status = "Available Now";
  String _ageRating = "Any";
  bool _saving = false;
  String? _selectedOcId, _selectedOcName, _selectedOcImageUrl;

  static const _statuses = ["Available Now", "Available On"];
  static const _statusEmoji = {"Available Now": "✦", "Available On": "📅"};
  static const _statusColors = {
    "Available Now": kCatMemes,
    "Available On": kGold
  };
  static const _ageOptions = ["Any", "13 - 17", "18+"];

  @override
  void dispose() {
    _titleCtrl.dispose();
    _descCtrl.dispose();
    _tagsCtrl.dispose();
    _reqCtrl.dispose();
    _fromCtrl.dispose();
    _untilCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickOc() async {
    if (FirebaseAuth.instance.currentUser == null) return;
    await showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (_) => _OcSelectorSheet(
            onSelected: (id, name, imageUrl) => setState(() {
                  _selectedOcId = id;
                  _selectedOcName = name;
                  _selectedOcImageUrl = imageUrl;
                })));
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty || _selectedOcId == null) return;
    final me = FirebaseAuth.instance.currentUser!;
    setState(() => _saving = true);
    final rawTags = _tagsCtrl.text
        .split(',')
        .map((t) => t.trim().replaceAll('#', ''))
        .where((t) => t.isNotEmpty)
        .take(5)
        .toList();
    await FirebaseFirestore.instance.collection("rp_cards").add({
      "title": title,
      "description": _descCtrl.text.trim(),
      "requirements": _reqCtrl.text.trim(),
      "tags": rawTags,
      "authorId": me.uid,
      "authorUsername": me.displayName ?? "rebel",
      "authorPhotoUrl": me.photoURL ?? "",
      "ocId": _selectedOcId,
      "ocName": _selectedOcName,
      "ocImageUrl": _selectedOcImageUrl,
      "status": _status,
      "ageRating": _ageRating,
      "contentType": "SFW",
      "joinedCount": 0,
      if (_status == "Available On" && _fromCtrl.text.trim().isNotEmpty)
        "availableFrom": _fromCtrl.text.trim(),
      if (_status == "Available On" && _untilCtrl.text.trim().isNotEmpty)
        "availableUntil": _untilCtrl.text.trim(),
      "createdAt": FieldValue.serverTimestamp(),
    });
    if (mounted) {
      setState(() => _saving = false);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canPost = _selectedOcId != null && _titleCtrl.text.trim().isNotEmpty;
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
            color: kDeep,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: kGold.withValues(alpha: 0.2))),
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
            const Text("📖 New RP Plot",
                style: TextStyle(
                    color: kGoldLight,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: _pickOc,
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: _selectedOcId != null
                      ? kRebel.withValues(alpha: 0.1)
                      : Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                      color: _selectedOcId != null
                          ? kRebel.withValues(alpha: 0.5)
                          : Colors.orange.withValues(alpha: 0.4),
                      width: _selectedOcId == null ? 1.5 : 1),
                ),
                child: Row(children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [
                          kRebel.withValues(alpha: 0.4),
                          kGold.withValues(alpha: 0.4)
                        ]),
                        border: Border.all(
                            color: _selectedOcId != null
                                ? kRebel
                                : Colors.orange.withValues(alpha: 0.5),
                            width: 1.5)),
                    child: _selectedOcImageUrl != null
                        ? ClipOval(
                            child: Image.network(_selectedOcImageUrl!,
                                fit: BoxFit.cover))
                        : const Center(
                            child: Text("🌙", style: TextStyle(fontSize: 22))),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(
                            _selectedOcId != null
                                ? "YOUR OC"
                                : "CHOOSE YOUR OC  *required",
                            style: TextStyle(
                                color: _selectedOcId != null
                                    ? kRebel.withValues(alpha: 0.7)
                                    : Colors.orange.withValues(alpha: 0.7),
                                fontSize: 9,
                                letterSpacing: 2,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(
                            _selectedOcId != null
                                ? (_selectedOcName ?? "Unknown")
                                : "Tap to pick which OC joins this plot",
                            style: TextStyle(
                                color: _selectedOcId != null
                                    ? Colors.white
                                    : Colors.white38,
                                fontSize: 13,
                                fontWeight: _selectedOcId != null
                                    ? FontWeight.w700
                                    : FontWeight.normal)),
                      ])),
                  Icon(Icons.chevron_right,
                      color: _selectedOcId != null ? kRebel : Colors.white24,
                      size: 20),
                ]),
              ),
            ),
            const SizedBox(height: 14),
            _fieldWithLimit(_titleCtrl, "Plot title *", maxLength: 20),
            const SizedBox(height: 10),
            _field(_descCtrl, "Describe the plot / scenario...", maxLines: 3),
            const SizedBox(height: 10),
            _field(
                _reqCtrl, "Requirements (e.g. must be detailed, no one-liners)",
                maxLines: 2),
            const SizedBox(height: 10),
            _field(_tagsCtrl, "Tags (comma separated, e.g. fantasy, sfw)",
                maxLines: 1),
            const SizedBox(height: 14),
            _sectionLabel("Age Rating"),
            const SizedBox(height: 8),
            Row(
                children: _ageOptions.map((a) {
              final isActive = _ageRating == a;
              final color = a == "18+"
                  ? Colors.redAccent
                  : a == "13 - 17"
                      ? kGold
                      : kCatMemes;
              return Expanded(
                  child: GestureDetector(
                onTap: () => setState(() => _ageRating = a),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: EdgeInsets.only(right: a != "Any" ? 8 : 0),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                      color: isActive
                          ? color.withValues(alpha: 0.18)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: isActive
                              ? color.withValues(alpha: 0.6)
                              : Colors.white12)),
                  child: Center(
                      child: Text(a,
                          style: TextStyle(
                              color: isActive ? color : Colors.white38,
                              fontSize: 12,
                              fontWeight: isActive
                                  ? FontWeight.w700
                                  : FontWeight.normal))),
                ),
              ));
            }).toList()),
            const SizedBox(height: 14),
            _sectionLabel("Availability"),
            const SizedBox(height: 8),
            Row(
                children: _statuses.map((s) {
              final isActive = _status == s;
              final color = _statusColors[s]!;
              return Expanded(
                  child: GestureDetector(
                onTap: () => setState(() => _status = s),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: s == "Available Now"
                      ? const EdgeInsets.only(right: 8)
                      : EdgeInsets.zero,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                      color: isActive
                          ? color.withValues(alpha: 0.18)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: isActive
                              ? color.withValues(alpha: 0.6)
                              : Colors.white12)),
                  child: Center(
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Text(_statusEmoji[s]!,
                        style: TextStyle(
                            color: isActive ? color : Colors.white24,
                            fontSize: 11)),
                    const SizedBox(width: 5),
                    Text(s == "Available On" ? "Avail On" : "Avail Now",
                        style: TextStyle(
                            color: isActive ? color : Colors.white38,
                            fontSize: 11,
                            fontWeight: isActive
                                ? FontWeight.w700
                                : FontWeight.normal)),
                  ])),
                ),
              ));
            }).toList()),
            if (_status == "Available On") ...[
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                              context: context,
                              initialDate: DateTime.now(),
                              firstDate: DateTime.now(),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 365)),
                              builder: (ctx, child) => Theme(
                                  data: ThemeData.dark().copyWith(
                                      colorScheme: const ColorScheme.dark(
                                          primary: kGold,
                                          onPrimary: kNight,
                                          surface: kDeep,
                                          onSurface: Colors.white)),
                                  child: child!));
                          if (picked != null)
                            setState(() => _fromCtrl.text =
                                "${picked.month}/${picked.day}/${picked.year}");
                        },
                        child: AbsorbPointer(
                            child: _field(_fromCtrl, "From date")))),
                const SizedBox(width: 10),
                Expanded(
                    child: GestureDetector(
                        onTap: () async {
                          final picked = await showDatePicker(
                              context: context,
                              initialDate:
                                  DateTime.now().add(const Duration(days: 1)),
                              firstDate: DateTime.now(),
                              lastDate:
                                  DateTime.now().add(const Duration(days: 365)),
                              builder: (ctx, child) => Theme(
                                  data: ThemeData.dark().copyWith(
                                      colorScheme: const ColorScheme.dark(
                                          primary: kGold,
                                          onPrimary: kNight,
                                          surface: kDeep,
                                          onSurface: Colors.white)),
                                  child: child!));
                          if (picked != null)
                            setState(() => _untilCtrl.text =
                                "${picked.month}/${picked.day}/${picked.year}");
                        },
                        child: AbsorbPointer(
                            child: _field(_untilCtrl, "Until date")))),
              ]),
            ],
            const SizedBox(height: 20),
            GestureDetector(
              onTap: (_saving || !canPost) ? null : _save,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: canPost
                      ? const LinearGradient(
                          colors: [Color(0xFFB8860B), kGold, kGoldLight])
                      : null,
                  color: !canPost ? Colors.white.withValues(alpha: 0.06) : null,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: canPost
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
                            canPost
                                ? "Post Plot ✨"
                                : _selectedOcId == null
                                    ? "Pick an OC first 🌙"
                                    : "Add a title first",
                            style: TextStyle(
                                color: canPost ? kNight : Colors.white24,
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

  Widget _fieldWithLimit(TextEditingController ctrl, String hint,
          {required int maxLength}) =>
      StatefulBuilder(
        builder: (_, setInner) => TextField(
          controller: ctrl,
          maxLines: 1,
          maxLength: maxLength,
          onChanged: (_) => setInner(() {}),
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25)),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.04),
            counterStyle: TextStyle(
                color: ctrl.text.length >= maxLength
                    ? kCatMischief
                    : Colors.white24,
                fontSize: 10),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                    color: ctrl.text.length >= maxLength
                        ? kCatMischief.withValues(alpha: 0.5)
                        : kRebel.withValues(alpha: 0.25))),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                    color:
                        ctrl.text.length >= maxLength ? kCatMischief : kRebel)),
          ),
        ),
      );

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

//// ── OC Detail Page ───────────────────────────
// Drop-in replacement for OcDetailPage in oc_lore_page.dart
// Matches the Visily mockup style while staying in theme.

class OcDetailPage extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const OcDetailPage({required this.doc, super.key});
  @override
  State<OcDetailPage> createState() => _OcDetailPageState();
}

class _OcDetailPageState extends State<OcDetailPage>
    with TickerProviderStateMixin {
  late AnimationController _entryCtrl, _pulseCtrl;
  late Animation<double> _fadeAnim, _slideAnim, _pulse;
  final ScrollController _scrollCtrl = ScrollController();
  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: kNight,
      statusBarIconBrightness: Brightness.light,
    ));
    _entryCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 500));
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 2000))
      ..repeat(reverse: true);
    _fadeAnim = CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut);
    _slideAnim = Tween<double>(begin: 30, end: 0)
        .animate(CurvedAnimation(parent: _entryCtrl, curve: Curves.easeOut));
    _pulse = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut);
    _entryCtrl.forward();
    _scrollCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _entryCtrl.dispose();
    _scrollCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _showOptionsMenu(BuildContext context, bool isOwn) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, MediaQuery.of(context).padding.bottom + 28),
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          if (isOwn) ...[
            _optionTile(
                icon: Icons.edit_outlined,
                color: kGold,
                label: "Edit Character",
                subtitle: "Update your OC's info",
                onTap: () {
                  Navigator.pop(context);
                  showModalBottomSheet(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => _EditOcSheet(doc: widget.doc));
                }),
            const SizedBox(height: 10),
            _optionTile(
                icon: Icons.delete_outline,
                color: Colors.redAccent,
                label: "Delete Character",
                subtitle: "This can't be undone",
                onTap: () async {
                  Navigator.pop(context);
                  final confirm = await showDialog<bool>(
                      context: context, builder: (_) => _DeleteDialog());
                  if (confirm == true && context.mounted) {
                    await FirebaseFirestore.instance
                        .collection("ocs")
                        .doc(widget.doc.id)
                        .delete();
                    if (context.mounted) Navigator.pop(context);
                  }
                }),
          ] else ...[
            _optionTile(
                icon: Icons.mail_outline_rounded,
                color: kRebel,
                label: "Send RP Request",
                subtitle: "Request to RP with this character",
                onTap: () {
                  Navigator.pop(context);
                  sendRpRequest(context, widget.doc);
                }),
            const SizedBox(height: 10),
            _optionTile(
                icon: Icons.flag_outlined,
                color: Colors.white54,
                label: "Report Character",
                subtitle: "Flag this OC for review",
                onTap: () => Navigator.pop(context)),
          ],
        ]),
      ),
    );
  }

  Widget _optionTile({
    required IconData icon,
    required Color color,
    required String label,
    required String subtitle,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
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
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 18)),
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
  @override
  Widget build(BuildContext context) {
    final _initialD = widget.doc.data();
    final me = FirebaseAuth.instance.currentUser;
    // Use initial data for things outside the StreamBuilder
    final imageUrl = _initialD["imageUrl"] as String?;
    final authorId = _initialD["authorId"] as String? ?? "";
    final isOwn = me?.uid == authorId;
    final name = _initialD["name"] as String? ?? "Unnamed";

    return Scaffold(
      backgroundColor: kNight,
      body: Stack(
        children: [
          // ── Background ──
          if (imageUrl != null)
            Positioned.fill(
              child: Stack(children: [
                Image.network(imageUrl,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity),
                Container(
                    decoration: const BoxDecoration(
                        gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Color(0x88050508), Color(0xFF050508)],
                            stops: [0.0, 0.55]))),
              ]),
            )
          else
            Container(
                decoration: const BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                  Color(0xFF1A0F2E),
                  Color(0xFF110820),
                  Color(0xFF07050F),
                ],
                        stops: [
                  0.0,
                  0.5,
                  1.0
                ]))),

          const ParticleBackground(),

          SafeArea(
            child: FadeTransition(
              opacity: _fadeAnim,
              child: AnimatedBuilder(
                animation: _slideAnim,
                builder: (_, child) => Transform.translate(
                    offset: Offset(0, _slideAnim.value), child: child),
                child: CustomScrollView(controller: _scrollCtrl, slivers: [
                  // ── SliverAppBar with hero image ──
                  SliverAppBar(
                    backgroundColor: Colors.transparent,
                    forceMaterialTransparency: true,
                    elevation: 0,
                    pinned: true,
                    expandedHeight: 0,
                    automaticallyImplyLeading: false,
                    flexibleSpace: null,
                    title: AnimatedBuilder(
                      animation: _scrollCtrl,
                      builder: (_, __) {
                        final scrolled =
                            _scrollCtrl.hasClients && _scrollCtrl.offset > 60;
                        return Row(children: [
                          GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Container(
                              padding: const EdgeInsets.all(9),
                              decoration: BoxDecoration(
                                  color: scrolled
                                      ? Colors.white.withValues(alpha: 0.1)
                                      : kDeep.withValues(alpha: 0.85),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                      color: kGold.withValues(alpha: 0.3))),
                              child: const Icon(Icons.arrow_back_ios_new,
                                  color: kGoldLight, size: 14),
                            ),
                          ),
                          if (scrolled) ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(name,
                                  style: const TextStyle(
                                      color: kGoldLight,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.3),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ],
                        ]);
                      },
                    ),
                    actions: [
                      GestureDetector(
                        onTap: () => _showOptionsMenu(context, isOwn),
                        child: Container(
                          margin: const EdgeInsets.only(
                              right: 12, top: 8, bottom: 8),
                          padding: const EdgeInsets.all(9),
                          decoration: BoxDecoration(
                            color: kDeep.withValues(alpha: 0.85),
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: kGold.withValues(alpha: 0.3)),
                          ),
                          child: const Icon(Icons.more_vert,
                              color: kGoldLight, size: 16),
                        ),
                      ),
                    ],
                  ),
                  // ── Main content ──
                  SliverToBoxAdapter(
                    child:
                        StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection("ocs")
                          .doc(widget.doc.id)
                          .snapshots(),
                      builder: (_, liveSnap) {
                        final d = liveSnap.data?.data() ?? widget.doc.data();
                        final name = d["name"] as String? ?? "Unnamed";
                        final tags = List<String>.from(d["tags"] ?? []);
                        final username = d["username"] as String? ?? "rebel";
                        final photoUrl = d["photoUrl"] as String?;
                        final imageUrl = d["imageUrl"] as String?;
                        final type = d["type"] as String? ?? "character";
                        final authorId = d["authorId"] as String? ?? "";
                        final age = d["age"] as String? ?? "";
                        final rpStatus =
                            d["rpStatus"] as String? ?? "Published";
                        final typeIcon = type == "lore" ? "📖" : "🌙";
                        final typeColor = type == "lore" ? kCatPlot : kCatOC;
                        final isOwn = me?.uid == authorId;
                        final statusColor = rpStatus == "Archived"
                            ? Colors.redAccent
                            : kCatMemes;
                        return Padding(
                          padding: const EdgeInsets.fromLTRB(22, 16, 22, 40),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // ══════════════════════════════════════
// HERO CARD
// ══════════════════════════════════════
                                Container(
                                  padding: const EdgeInsets.all(16),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.04),
                                    borderRadius: BorderRadius.circular(24),
                                    border: Border.all(
                                        color: kGold.withValues(alpha: 0.2)),
                                    boxShadow: [
                                      BoxShadow(
                                        color: kRebel.withValues(alpha: 0.15),
                                        blurRadius: 24,
                                        spreadRadius: -4,
                                      ),
                                    ],
                                  ),
                                  child: Column(children: [
                                    // ── Row: pfp (left) + attributes grid (right) ──
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        // ── LEFT: pfp + badges ──
                                        Column(
                                          children: [
                                            Container(
                                              width: 90,
                                              height: 90,
                                              decoration: BoxDecoration(
                                                borderRadius:
                                                    BorderRadius.circular(18),
                                                gradient:
                                                    LinearGradient(colors: [
                                                  kRebel.withValues(alpha: 0.4),
                                                  kGold.withValues(alpha: 0.4),
                                                ]),
                                                border: Border.all(
                                                    color: kGold.withValues(
                                                        alpha: 0.4),
                                                    width: 1.5),
                                                boxShadow: [
                                                  BoxShadow(
                                                      color: kGold.withValues(
                                                          alpha: 0.2),
                                                      blurRadius: 12),
                                                ],
                                              ),
                                              child: imageUrl != null
                                                  ? ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              17),
                                                      child: Image.network(
                                                        imageUrl,
                                                        fit: BoxFit.cover,
                                                        errorBuilder:
                                                            (_, __, ___) =>
                                                                Center(
                                                          child: Text(typeIcon,
                                                              style:
                                                                  const TextStyle(
                                                                      fontSize:
                                                                          36)),
                                                        ),
                                                      ),
                                                    )
                                                  : Center(
                                                      child: Text(typeIcon,
                                                          style:
                                                              const TextStyle(
                                                                  fontSize:
                                                                      36))),
                                            ),
                                            const SizedBox(height: 8),
                                            // age + status in one row
                                            Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                if (age.isNotEmpty) ...[
                                                  _miniChip("🎂 $age",
                                                      Colors.white24),
                                                  const SizedBox(width: 4),
                                                ],
                                                _miniChip(
                                                    "✦ $rpStatus", statusColor),
                                              ],
                                            ),
                                          ],
                                        ),

                                        const SizedBox(width: 14),

                                        // ── RIGHT: name + attribute bars ──
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              // hero name
                                              RichText(
                                                text: TextSpan(
                                                  children: [
                                                    TextSpan(
                                                      text: name.toLowerCase(),
                                                      style: const TextStyle(
                                                        color: kGoldLight,
                                                        fontSize: 24,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                        letterSpacing: -0.5,
                                                        height: 1.0,
                                                        shadows: [
                                                          Shadow(
                                                              color: Color(
                                                                  0x40FFD700),
                                                              blurRadius: 3)
                                                        ],
                                                      ),
                                                    ),
                                                    TextSpan(
                                                      text: ".",
                                                      style: TextStyle(
                                                        color: typeColor,
                                                        fontSize: 24,
                                                        fontWeight:
                                                            FontWeight.w900,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              const SizedBox(height: 10),
                                              // attribute bars (inline, compact)
                                              _HeroAttrBars(
                                                  doc: widget.doc,
                                                  isOwn: isOwn),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),

                                    // ── Divider ──
                                    const SizedBox(height: 14),
                                    Container(
                                      height: 0.5,
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(colors: [
                                          Colors.transparent,
                                          kGold.withValues(alpha: 0.3),
                                          Colors.transparent,
                                        ]),
                                      ),
                                    ),
                                    const SizedBox(height: 12),

                                    // ── Quote ──
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        (d["quote"] as String? ?? "").isNotEmpty
                                            ? '"${d["quote"]}"'
                                            : '"just figuring it out"',
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color: Colors.white
                                              .withValues(alpha: 0.45),
                                          fontSize: 11,
                                          fontStyle: FontStyle.italic,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ]),
                                ),
// ══════════════════════════════════════
// END HERO CARD
// ══════════════════════════════════════

                                const SizedBox(height: 16),
                                // ── Custom info card ──
                                Builder(builder: (_) {
                                  final bio = d["bio"] as String? ?? "";
                                  if (bio.isEmpty)
                                    return const SizedBox.shrink();
                                  return Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.white.withValues(alpha: 0.04),
                                      borderRadius: BorderRadius.circular(24),
                                      border: Border.all(
                                          color: kGold.withValues(alpha: 0.2)),
                                      boxShadow: [
                                        BoxShadow(
                                          color: kRebel.withValues(alpha: 0.1),
                                          blurRadius: 20,
                                          spreadRadius: -4,
                                        ),
                                      ],
                                    ),
                                    child: Text(
                                      bio,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 13,
                                        height: 1.7,
                                      ),
                                    ),
                                  );
                                }),
                                const SizedBox(height: 20),

                                RelationshipWebWidget(
                                  ocId: widget.doc.id,
                                  ocName: name,
                                  ocImageUrl: imageUrl,
                                  isOwn: isOwn,
                                ),
                                const SizedBox(height: 20),

                                // ── Tags ──
                                if (tags.isNotEmpty) ...[
                                  const Text("CHARACTER TAGS",
                                      style: TextStyle(
                                          color: Colors.white38,
                                          fontSize: 10,
                                          letterSpacing: 3,
                                          fontWeight: FontWeight.w600)),
                                  const SizedBox(height: 10),
                                  Wrap(
                                      spacing: 8,
                                      runSpacing: 8,
                                      children: tags
                                          .map((t) => Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 6),
                                                decoration: BoxDecoration(
                                                    color: kRebel.withValues(
                                                        alpha: 0.12),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            20),
                                                    border: Border.all(
                                                        color:
                                                            kRebel.withValues(
                                                                alpha: 0.35))),
                                                child: Text("#$t",
                                                    style: const TextStyle(
                                                        color: kRebelLight,
                                                        fontSize: 13,
                                                        fontWeight:
                                                            FontWeight.w600)),
                                              ))
                                          .toList()),
                                  const SizedBox(height: 24),
                                ],

                                // ── Created By card ──
                                Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                      color: kDeep,
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                          color:
                                              kGold.withValues(alpha: 0.15))),
                                  child: Row(children: [
                                    if (imageUrl != null)
                                      Container(
                                        width: 52,
                                        height: 52,
                                        margin:
                                            const EdgeInsets.only(right: 10),
                                        decoration: BoxDecoration(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                              color:
                                                  kGold.withValues(alpha: 0.35),
                                              width: 1.5),
                                        ),
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(11),
                                          child: Image.network(imageUrl,
                                              fit: BoxFit.cover),
                                        ),
                                      ),
                                    Container(
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: LinearGradient(colors: [
                                            kRebel.withValues(alpha: 0.5),
                                            kGold.withValues(alpha: 0.5)
                                          ])),
                                      child: photoUrl != null
                                          ? ClipOval(
                                              child: Image.network(photoUrl,
                                                  fit: BoxFit.cover))
                                          : const Center(
                                              child: Text("🌙",
                                                  style:
                                                      TextStyle(fontSize: 18))),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                          const Text("CREATED BY",
                                              style: TextStyle(
                                                  color: Colors.white24,
                                                  fontSize: 9,
                                                  letterSpacing: 2)),
                                          Text("@$username",
                                              style: const TextStyle(
                                                  color: kGoldLight,
                                                  fontWeight: FontWeight.w700,
                                                  fontSize: 15)),
                                        ])),
                                    if (!isOwn) ...[
                                      _SmallBtn(label: "Follow", onTap: () {}),
                                      const SizedBox(width: 8),
                                      _SmallBtn(label: "Profile", onTap: () {}),
                                    ],
                                  ]),
                                ),
                              ]),
                        );
                      },
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _miniChip(String label, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color == Colors.white24 ? Colors.white54 : color,
          fontSize: 9,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.5,
        ),
      ),
    );

// ── Reusable: Info Card (age/status row) ──
class _InfoCard extends StatelessWidget {
  final String emoji, label, value;
  final Color valueColor;
  const _InfoCard(
      {required this.emoji,
      required this.label,
      required this.value,
      required this.valueColor});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withValues(alpha: 0.08))),
        child: Row(children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700)),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: valueColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
          ]),
        ]),
      );
}

// ── Reusable: Section Card (lore/personality/rp prefs) ──
class _SectionCard extends StatelessWidget {
  final Widget iconWidget;
  final Color iconColor, borderColor;
  final String label, content;
  const _SectionCard(
      {required this.iconWidget,
      required this.iconColor,
      required this.borderColor,
      required this.label,
      required this.content});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: borderColor.withValues(alpha: 0.2))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8)),
              child: Center(child: iconWidget),
            ),
            const SizedBox(width: 8),
            Text(label,
                style: TextStyle(
                    color: iconColor.withValues(alpha: 0.8),
                    fontSize: 9,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 10),
          Text(content,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  color: Color(0xDDFFFFFF),
                  fontSize: 14,
                  height: 1.7,
                  fontStyle: FontStyle.italic)),
        ]),
      );
}

// ── Reusable: Small button (Follow / Profile) ──
class _SmallBtn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _SmallBtn({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.15))),
          child: Text(label,
              style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w700)),
        ),
      );
}

// ── Delete confirmation dialog ──
class _DeleteDialog extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
              color: kDeep,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.red.withValues(alpha: 0.3))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text("Delete this OC?",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text("This can't be undone 🌙",
                style: TextStyle(color: Colors.white38)),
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
                          backgroundColor: Colors.red.withValues(alpha: 0.8),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30))),
                      child: const Text("Delete"))),
            ]),
          ]),
        ),
      );
}

class _WanderMoonTrigger extends StatefulWidget {
  final VoidCallback onTap;
  const _WanderMoonTrigger({required this.onTap});
  @override
  State<_WanderMoonTrigger> createState() => _WanderMoonTriggerState();
}

class _WanderMoonTriggerState extends State<_WanderMoonTrigger>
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

// ── Library Sheet ────────────────────────────
class _LibrarySheet extends StatefulWidget {
  const _LibrarySheet();
  @override
  State<_LibrarySheet> createState() => _LibrarySheetState();
}

class _LibrarySheetState extends State<_LibrarySheet> {
  int _tab = 0; // 0 = My OCs, 1 = My RP Cards, 2 = Saved OCs
  static const _tabs = ["My OCs", "My RP Cards", "Saved"];

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return const SizedBox();
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.85),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kDeep, kNight],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: kGold.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        const SizedBox(height: 12),
        Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        const Text("✦ MY LIBRARY",
            style:
                TextStyle(color: kGoldLight, fontSize: 11, letterSpacing: 3)),
        const SizedBox(height: 16),
        // ── Tab row ──
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
            ),
            child: Row(
              children: List.generate(_tabs.length, (i) {
                final isActive = _tab == i;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _tab = i),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(26),
                        color: isActive
                            ? kGold.withValues(alpha: 0.18)
                            : Colors.transparent,
                        border: isActive
                            ? Border.all(color: kGold.withValues(alpha: 0.5))
                            : null,
                      ),
                      child: Center(
                        child: Text(_tabs[i],
                            style: TextStyle(
                                color: isActive ? kGold : Colors.white38,
                                fontSize: 11,
                                fontWeight: isActive
                                    ? FontWeight.w700
                                    : FontWeight.normal)),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Container(height: 0.5, color: Colors.white12),
        Expanded(child: _buildContent(me)),
      ]),
    );
  }

  Widget _buildContent(User me) {
    if (_tab == 0) {
      // My OCs
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection("ocs")
            .where("authorId", isEqualTo: me.uid)
            .where("type", isEqualTo: "character")
            .snapshots(),
        builder: (_, snap) {
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return _emptyState(
                "🌙", "No characters yet", "Create your first OC!");
          }
          return _ocGrid(docs, showSavedBadge: false);
        },
      );
    } else if (_tab == 1) {
      // My RP Cards
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection("rp_cards")
            .where("authorId", isEqualTo: me.uid)
            .snapshots(),
        builder: (_, snap) {
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return _emptyState(
                "📖", "No RP plots yet", "Post your first plot!");
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = docs[i].data();
              final title = d["title"] as String? ?? "Untitled";
              final status = d["status"] as String? ?? "Available Now";
              final ocName = d["ocName"] as String? ?? "?";
              final ocImageUrl = d["ocImageUrl"] as String?;
              final statusColor = status == "Available On" ? kGold : kCatMemes;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kGold.withValues(alpha: 0.15)),
                ),
                child: Row(children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [
                        kRebel.withValues(alpha: 0.4),
                        kGold.withValues(alpha: 0.4)
                      ]),
                    ),
                    child: ocImageUrl != null
                        ? ClipOval(
                            child: Image.network(ocImageUrl, fit: BoxFit.cover))
                        : const Center(
                            child: Text("🌙", style: TextStyle(fontSize: 18))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(title,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w700),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis),
                        const SizedBox(height: 3),
                        Text("as $ocName",
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.4),
                                fontSize: 11)),
                      ])),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border:
                          Border.all(color: statusColor.withValues(alpha: 0.4)),
                    ),
                    child: Text(status == "Available On" ? "Scheduled" : "Live",
                        style: TextStyle(
                            color: statusColor,
                            fontSize: 9,
                            fontWeight: FontWeight.w700)),
                  ),
                ]),
              );
            },
          );
        },
      );
    } else {
      // Saved OCs
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection("ocs")
            .where("savedBy", arrayContains: me.uid)
            .snapshots(),
        builder: (_, snap) {
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return _emptyState("🔖", "No saved OCs yet",
                "Tap the bookmark on any card to save it!");
          }
          return _ocGrid(docs, showSavedBadge: true);
        },
      );
    }
  }

  Widget _ocGrid(List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      {required bool showSavedBadge}) {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.75),
      itemCount: docs.length,
      itemBuilder: (_, i) {
        final d = docs[i].data();
        final name = d["name"] as String? ?? "?";
        final imageUrl = d["imageUrl"] as String?;
        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1A0F2E), Color(0xFF0D0820)],
            ),
            border: Border.all(color: kGold.withValues(alpha: 0.3)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: Stack(children: [
              if (imageUrl != null)
                Positioned.fill(
                  child: Image.network(imageUrl, fit: BoxFit.cover),
                ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        kNight.withValues(alpha: 0.9)
                      ],
                      stops: const [0.5, 1.0],
                    ),
                  ),
                ),
              ),
              if (showSavedBadge)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: kNight.withValues(alpha: 0.7),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.bookmark_rounded,
                        color: kGoldLight, size: 10),
                  ),
                ),
              Positioned(
                bottom: 8,
                left: 8,
                right: 8,
                child: Text(name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: kGoldLight,
                        fontSize: 10,
                        fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        );
      },
    );
  }

  Widget _emptyState(String emoji, String title, String subtitle) => Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(emoji, style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 12),
          Text(title,
              style: const TextStyle(
                  color: kGoldLight,
                  fontSize: 15,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(subtitle,
              style: const TextStyle(color: Colors.white38, fontSize: 12)),
        ]),
      );
}

// ── RP Request Sheet ─────────────────────────
class _RpRequestSheet extends StatefulWidget {
  final String toUid;
  final String toUsername;
  final String contextLabel; // e.g. "Kira" or "Lost in the Dark"
  final String? ocId;
  final String? ocName;
  final String? rpCardId;
  final String? rpCardTitle;
  const _RpRequestSheet({
    required this.toUid,
    required this.toUsername,
    required this.contextLabel,
    this.ocId,
    this.ocName,
    this.rpCardId,
    this.rpCardTitle,
  });
  @override
  State<_RpRequestSheet> createState() => _RpRequestSheetState();
}

class _RpRequestSheetState extends State<_RpRequestSheet> {
  final _msgCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    setState(() => _sending = true);

    // Duplicate check
    // Check 1: already has a pending request to this person
    const phOffset = Duration(hours: 8);
    final now = DateTime.now().toUtc().add(phOffset);

    final threeDaysAgo = now.subtract(const Duration(days: 3));
    final existing = await FirebaseFirestore.instance
        .collection("rp_requests")
        .where("fromUid", isEqualTo: me.uid)
        .where("toUid", isEqualTo: widget.toUid)
        .where("status", isEqualTo: "pending")
        .where("createdAt", isGreaterThan: Timestamp.fromDate(threeDaysAgo))
        .get();

    if (existing.docs.isNotEmpty) {
      if (mounted) {
        setState(() => _sending = false);
        Navigator.pop(context);
        showRealmSnack(context,
            "You already have a pending request with this rebel — wait for them to respond or try again in 3 days 🌙");
      }
      return;
    }

    final startOfDay =
        DateTime(now.year, now.month, now.day).toUtc().subtract(phOffset);
    final todayRequests = await FirebaseFirestore.instance
        .collection("rp_requests")
        .where("fromUid", isEqualTo: me.uid)
        .where("createdAt", isGreaterThan: Timestamp.fromDate(startOfDay))
        .get();

    if (todayRequests.docs.length >= 10) {
      if (mounted) {
        setState(() => _sending = false);
        Navigator.pop(context);
        showRealmSnack(context, "You've sent too many requests today 🌙");
      }
      return;
    }

    await FirebaseFirestore.instance.collection("rp_requests").add({
      "fromUid": me.uid,
      "fromUsername": me.displayName ?? "rebel",
      "fromPhotoUrl": me.photoURL ?? "",
      "toUid": widget.toUid,
      "ocId": widget.ocId,
      "ocName": widget.ocName,
      "rpCardId": widget.rpCardId,
      "rpCardTitle": widget.rpCardTitle,
      "contextLabel": widget.contextLabel,
      "message": _msgCtrl.text.trim(),
      "status": "pending",
      "ocType": widget.rpCardId != null ? "rp_card" : "oc",
      "createdAt": FieldValue.serverTimestamp(),
    });

    await sendNotification(
      toUid: widget.toUid,
      type: "rp_request",
      fromUid: me.uid,
      fromUsername: me.displayName ?? "rebel",
      fromPhotoUrl: me.photoURL ?? "",
      body: widget.rpCardId != null
          ? 'wants to join "${widget.rpCardTitle}" as ${widget.ocName} 📩'
          : 'wants to RP with "${widget.contextLabel}" 📩',
    );

    if (mounted) {
      setState(() => _sending = false);
      Navigator.pop(context);
      showRealmSnack(context, "Request sent! 🌙✨");
    }
  }

  @override
  Widget build(BuildContext context) {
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
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          const Text("📩 Send RP Request",
              style: TextStyle(
                  color: kGoldLight,
                  fontSize: 17,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(
            widget.rpCardId != null
                ? 'Joining "${widget.rpCardTitle}" as ${widget.ocName}'
                : 'Requesting RP with "${widget.contextLabel}"',
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white38, fontSize: 12),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _msgCtrl,
            maxLines: 3,
            maxLength: 200,
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: "Write a short note to @${widget.toUsername}...",
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.04),
              counterStyle:
                  const TextStyle(color: Colors.white24, fontSize: 10),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide:
                      BorderSide(color: kRebel.withValues(alpha: 0.25))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: kRebel)),
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: _sending ? null : _send,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFB8860B), kGold, kGoldLight]),
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                      color: kGold.withValues(alpha: 0.35), blurRadius: 16)
                ],
              ),
              child: Center(
                child: _sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: kNight, strokeWidth: 2))
                    : const Text("Send Request ✨",
                        style: TextStyle(
                            color: kNight,
                            fontWeight: FontWeight.w800,
                            fontSize: 14)),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}

// ── RP Inbox Sheet ────────────────────────────
class _RpInboxSheet extends StatelessWidget {
  const _RpInboxSheet();

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return const SizedBox();
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.82),
      decoration: BoxDecoration(
        color: kDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: kGold.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        const SizedBox(height: 12),
        Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        const Text("📩 RP Requests",
            style: TextStyle(
                color: kGoldLight, fontSize: 15, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text("Accept to open a Roleplay chat",
            style: TextStyle(color: Colors.white38, fontSize: 12)),
        const SizedBox(height: 16),
        Container(height: 0.5, color: Colors.white12),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection("rp_requests")
                .where("toUid", isEqualTo: me.uid)
                .where("status", isEqualTo: "pending")
                .snapshots(),
            builder: (_, snap) {
              final docs = [...(snap.data?.docs ?? [])]..sort((a, b) {
                  final aTime =
                      (a["createdAt"] as Timestamp?)?.millisecondsSinceEpoch ??
                          0;
                  final bTime =
                      (b["createdAt"] as Timestamp?)?.millisecondsSinceEpoch ??
                          0;
                  return bTime.compareTo(aTime);
                });
              if (docs.isEmpty) {
                return Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text("📭", style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 12),
                    const Text("No pending requests",
                        style: TextStyle(
                            color: kGoldLight,
                            fontSize: 15,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    const Text("When someone requests RP, they'll show here",
                        style: TextStyle(color: Colors.white38, fontSize: 12)),
                  ]),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: docs.length,
                itemBuilder: (_, i) => _RpRequestTile(doc: docs[i]),
              );
            },
          ),
        ),
      ]),
    );
  }
}

// ── RP Request Tile ───────────────────────────
class _RpRequestTile extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _RpRequestTile({required this.doc});
  @override
  State<_RpRequestTile> createState() => _RpRequestTileState();
}

class _RpRequestTileState extends State<_RpRequestTile> {
  bool _loading = false;

  Future<void> _accept() async {
    if (!mounted) return;
    setState(() => _loading = true);

    try {
      final d = widget.doc.data();
      final me = FirebaseAuth.instance.currentUser!;
      final fromUid = d["fromUid"] as String;
      final fromUsername = d["fromUsername"] as String? ?? "rebel";
      final contextLabel = d["contextLabel"] as String? ?? "RP";

      final chatId = [me.uid, fromUid]..sort();
      final chatDocId = "${chatId[0]}_${chatId[1]}_rp_${widget.doc.id}";
      final chatRef =
          FirebaseFirestore.instance.collection("dms").doc(chatDocId);

      await chatRef.set({
        "members": [me.uid, fromUid],
        "type": "roleplay",
        "ownerId": me.uid,
        "contextLabel": contextLabel,
        "createdAt": FieldValue.serverTimestamp(),
        "lastMessage": "RP started! ✨",
        "lastAt": FieldValue.serverTimestamp(),
        "unread_${me.uid}": 0,
        "unread_$fromUid": 0,
      }, SetOptions(merge: true));

      await chatRef.collection("messages").add({
        "text": "✨ RP started — \"$contextLabel\"",
        "isSystem": true,
        "senderId": "system",
        "senderName": "system",
        "createdAt": FieldValue.serverTimestamp(),
      });

      // THIS is what makes the request disappear from the inbox
      await widget.doc.reference.update({"status": "accepted"});

      await sendNotification(
        toUid: fromUid,
        type: "rp_accepted",
        fromUid: me.uid,
        fromUsername: me.displayName ?? "rebel",
        fromPhotoUrl: me.photoURL ?? "",
        body: 'accepted your RP request for "$contextLabel" 🌙',
      );

      if (!mounted) return;
      setState(() => _loading = false);

      // Pop the inbox sheet first
      Navigator.of(context).pop();
      await Future.delayed(const Duration(milliseconds: 250));

      if (!mounted) return;
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomPage(
            chatId: chatDocId,
            isGroup: false,
            title: "⚔️ $contextLabel RP",
            otherUserId: fromUid,
          ),
        ),
      );
    } catch (e) {
      // Loading was stuck because errors were swallowed silently before
      if (!mounted) return;
      setState(() => _loading = false);
      showRealmSnack(context, "Something went wrong: $e", isError: true);
    }
  }

  Future<void> _decline() async {
    await widget.doc.reference.update({"status": "declined"});
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.doc.data();
    final fromUsername = d["fromUsername"] as String? ?? "rebel";
    final fromPhoto = d["fromPhotoUrl"] as String? ?? "";
    final message = d["message"] as String? ?? "";
    final contextLabel = d["contextLabel"] as String? ?? "RP";
    final ocName = d["ocName"] as String?;
    final isRpCard = d["ocType"] == "rp_card";

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kGold.withValues(alpha: 0.15)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Sender row ──
        Row(children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [
                kRebel.withValues(alpha: 0.5),
                kGold.withValues(alpha: 0.5)
              ]),
            ),
            child: fromPhoto.isNotEmpty
                ? ClipOval(child: Image.network(fromPhoto, fit: BoxFit.cover))
                : const Center(
                    child: Text("🌙", style: TextStyle(fontSize: 18))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("@$fromUsername",
                  style: const TextStyle(
                      color: kGoldLight,
                      fontSize: 13,
                      fontWeight: FontWeight.w700)),
              Text(
                isRpCard
                    ? 'wants to join "$contextLabel"${ocName != null ? " as $ocName" : ""}'
                    : 'wants to RP with "$contextLabel"',
                style: const TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ]),
          ),
        ]),

        // ── Message ──
        if (message.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kRebel.withValues(alpha: 0.2)),
            ),
            child: Text(message,
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontStyle: FontStyle.italic)),
          ),
        ],

        const SizedBox(height: 12),

        // ── Accept / Decline ──
        Row(children: [
          Expanded(
            child: GestureDetector(
              onTap: _loading ? null : _decline,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white12),
                ),
                child: const Center(
                    child: Text("Decline",
                        style: TextStyle(
                            color: Colors.white38,
                            fontWeight: FontWeight.w700,
                            fontSize: 13))),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: GestureDetector(
              onTap: _loading ? null : _accept,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                      colors: [Color(0xFFB8860B), kGold, kGoldLight]),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                        color: kGold.withValues(alpha: 0.3), blurRadius: 10)
                  ],
                ),
                child: Center(
                  child: _loading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              color: kNight, strokeWidth: 2))
                      : const Text("Accept ✨",
                          style: TextStyle(
                              color: kNight,
                              fontWeight: FontWeight.w800,
                              fontSize: 13)),
                ),
              ),
            ),
          ),
        ]),
      ]),
    );
  }
}

void sendRpRequest(
    BuildContext context, QueryDocumentSnapshot<Map<String, dynamic>> doc) {
  final d = doc.data();
  final toUid = d["authorId"] as String? ?? "";
  final toUsername = d["username"] as String? ?? "rebel";
  final name = d["name"] as String? ?? "this character";
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _RpRequestSheet(
      toUid: toUid,
      toUsername: toUsername,
      contextLabel: name,
    ),
  );
}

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
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
            ),
            child: Icon(Icons.notifications_outlined,
                color: Colors.white.withValues(alpha: 0.75), size: 16),
          ),
          if (unreadCount > 0)
            Positioned(
              top: -2,
              right: -2,
              child: Container(
                width: 14,
                height: 14,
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
                        fontSize: 7,
                        fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AttributesSection extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _AttributesSection({required this.doc});

  static const _attrs = [
    {
      'key': 'strength',
      'label': 'STR',
      'emoji': '⚔️',
      'color': Color(0xFFFF6B9D)
    },
    {'key': 'speed', 'label': 'SPD', 'emoji': '⚡', 'color': Color(0xFFB47FFF)},
    {
      'key': 'intelligence',
      'label': 'INT',
      'emoji': '🧠',
      'color': Color(0xFF9B6FEA)
    },
    {
      'key': 'defense',
      'label': 'DEF',
      'emoji': '🛡️',
      'color': Color(0xFF6B8FFF)
    },
    {'key': 'magic', 'label': 'MAG', 'emoji': '✨', 'color': Color(0xFFFFD700)},
  ];

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final hasAny = _attrs.any((a) {
      final v = d[a['key'] as String];
      return v != null && (v as num) > 0;
    });
    if (!hasAny) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 0),
      decoration: const BoxDecoration(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // ── Header ──
        Row(children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: kGold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(7),
            ),
            child: const Center(
                child: Icon(Icons.auto_awesome, color: kGold, size: 12)),
          ),
          const SizedBox(width: 7),
          Text(
            "ATTRIBUTES",
            style: TextStyle(
              color: kGold.withValues(alpha: 0.8),
              fontSize: 9,
              letterSpacing: 2.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ]),
        const SizedBox(height: 14),

        // ── 5 stats side by side (scrollable) ──
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _attrs.map((a) {
              final raw = d[a['key'] as String];
              final value =
                  raw == null ? 0 : (raw as num).clamp(0, 100).toInt();
              final color = a['color'] as Color;
              final label = a['label'] as String;
              final emoji = a['emoji'] as String;
              final iconPath = a['icon'] as String?;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: SizedBox(
                  width: 56,
                  child: Column(children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: color.withValues(alpha: 0.1),
                        border: Border.all(
                            color: color.withValues(alpha: 0.35), width: 1),
                      ),
                      child: Center(
                          child: Text(emoji,
                              style: const TextStyle(fontSize: 14))),
                    ),
                    const SizedBox(height: 6),
                    Text(label,
                        style: TextStyle(
                          color: color,
                          fontSize: 9,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w800,
                        )),
                    const SizedBox(height: 5),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Stack(alignment: Alignment.centerLeft, children: [
                        Container(
                            width: 48,
                            height: 5,
                            color: Colors.white.withValues(alpha: 0.08)),
                        FractionallySizedBox(
                          widthFactor: value / 100,
                          child: Container(
                            width: 48,
                            height: 5,
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(4),
                              boxShadow: [
                                BoxShadow(
                                    color: color.withValues(alpha: 0.5),
                                    blurRadius: 6)
                              ],
                            ),
                          ),
                        ),
                      ]),
                    ),
                    const SizedBox(height: 4),
                    Text("$value",
                        style: TextStyle(
                            color: color,
                            fontSize: 11,
                            fontWeight: FontWeight.w800)),
                  ]),
                ),
              );
            }).toList(),
          ),
        ),
      ]),
    );
  }
}

class _EditOcSheet extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _EditOcSheet({required this.doc});
  @override
  State<_EditOcSheet> createState() => _EditOcSheetState();
}

class _EditOcSheetState extends State<_EditOcSheet> {
  late final TextEditingController _nameCtrl,
      _ageCtrl,
      _quoteCtrl,
      _bioCtrl,
      _tagsCtrl;
  late String _rpStatus;
  bool _saving = false;
  List<String> _existingImageUrls = [];
  List<File> _newImageFiles = [];
  int? _activeImageIndex;

  @override
  void initState() {
    super.initState();
    final d = widget.doc.data();
    _nameCtrl = TextEditingController(text: d["name"] ?? "");
    _ageCtrl = TextEditingController(text: d["age"] ?? "");
    _quoteCtrl = TextEditingController(text: d["quote"] ?? "");
    _bioCtrl = TextEditingController(
        text: d["bio"] ??
            [d["box1"], d["box2"], d["box3"], d["box4"]]
                .where((s) => s != null && s.toString().isNotEmpty)
                .join("\n\n"));
    _tagsCtrl = TextEditingController(
        text: List<String>.from(d["tags"] ?? []).join(", "));
    _rpStatus = d["rpStatus"] ?? "Published";
    _existingImageUrls = List<String>.from(d["images"] ?? []);
    if (_existingImageUrls.isEmpty) {
      final legacy = d["imageUrl"] as String?;
      if (legacy != null) _existingImageUrls = [legacy];
    }
    _activeImageIndex = (d["activeImageIndex"] as int?) ?? 0;
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _ageCtrl,
      _quoteCtrl,
      _bioCtrl,
      _tagsCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);

    String? mainUrl;
    final List<String> allUrls = List.from(_existingImageUrls);
    for (final f in _newImageFiles) {
      final user2 = FirebaseAuth.instance.currentUser!;
      final url = await uploadImage(
        f,
        "ocs/${user2.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg",
      );
      if (url != null) allUrls.add(url);
    }
    if (allUrls.isNotEmpty) {
      final idx = (_activeImageIndex ?? 0).clamp(0, allUrls.length - 1);
      mainUrl = allUrls[idx];
    }

    final tags = _tagsCtrl.text
        .split(',')
        .map((t) => t.trim().replaceAll('#', ''))
        .where((t) => t.isNotEmpty)
        .toList();

    await widget.doc.reference.update({
      "name": name,
      "age": _ageCtrl.text.trim(),
      "quote": _quoteCtrl.text.trim(),
      "bio": _bioCtrl.text.trim(),
      "tags": tags,
      "rpStatus": _rpStatus,
      "images": allUrls,
      "imageUrl": mainUrl ?? FieldValue.delete(),
      "activeImageIndex": _activeImageIndex ?? 0,
    });

    if (mounted) {
      setState(() => _saving = false);
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canSave = _nameCtrl.text.trim().isNotEmpty;

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.95),
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // ── Drag handle ──
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 14),
            const Text("✏️ Edit Character",
                style: TextStyle(
                    color: kGoldLight,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),

            // ── Image picker ──
            OcImagePicker(
              existingUrls: _existingImageUrls,
              activeIndex: _activeImageIndex,
              onChange: (urls, newFiles, activeIdx) {
                setState(() {
                  _existingImageUrls = urls;
                  _newImageFiles
                    ..clear()
                    ..addAll(newFiles);
                  _activeImageIndex = activeIdx;
                });
              },
            ),
            const SizedBox(height: 12),
            // ── Accordion sections ──
            _AccordionSection(
              emoji: "📝",
              label: "Bio",
              child: TextField(
                controller: _bioCtrl,
                maxLines: null,
                maxLength: 2000,
                keyboardType: TextInputType.multiline,
                style: const TextStyle(
                    color: Colors.white, fontSize: 13, height: 1.7),
                decoration: InputDecoration(
                  hintText:
                      "Write your character's story, personality, lore...",
                  hintStyle:
                      TextStyle(color: Colors.white.withValues(alpha: 0.25)),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.04),
                  counterStyle:
                      const TextStyle(color: Colors.white24, fontSize: 10),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide:
                        BorderSide(color: kRebel.withValues(alpha: 0.25)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: kRebel),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 8),
            _AccordionSection(
              emoji: "📩",
              label: "RP Info",
              child: _editField(_tagsCtrl, "Tags (comma separated)",
                  maxLength: 100),
            ),

            const SizedBox(height: 8),
            _AccordionSection(
              emoji: "👁",
              label: "Visibility",
              child: Row(
                children: ["Published", "Archived"].map((s) {
                  final isActive = _rpStatus == s;
                  final color = s == "Archived" ? Colors.redAccent : kCatMemes;
                  return Expanded(
                    child: GestureDetector(
                      onTap: () => setState(() => _rpStatus = s),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        margin: s == "Published"
                            ? const EdgeInsets.only(right: 8)
                            : EdgeInsets.zero,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                            color: isActive
                                ? color.withValues(alpha: 0.18)
                                : Colors.white.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: isActive
                                    ? color.withValues(alpha: 0.6)
                                    : Colors.white12)),
                        child: Center(
                            child: Text(s,
                                style: TextStyle(
                                    color: isActive ? color : Colors.white38,
                                    fontSize: 11,
                                    fontWeight: isActive
                                        ? FontWeight.w700
                                        : FontWeight.normal))),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 8),

            // ── Skills button ──
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
                Future.delayed(const Duration(milliseconds: 300), () {
                  if (context.mounted)
                    showSkillPicker(
                        context, widget.doc.reference, widget.doc.data());
                });
              },
              child: Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
                decoration: BoxDecoration(
                  color: kGold.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kGold.withValues(alpha: 0.25)),
                ),
                child: Row(children: [
                  const Text("✦", style: TextStyle(color: kGold, fontSize: 12)),
                  const SizedBox(width: 8),
                  const Text("Manage Skills",
                      style: TextStyle(
                          color: kGoldLight,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                  const Spacer(),
                  Icon(Icons.chevron_right,
                      color: kGold.withValues(alpha: 0.5), size: 18),
                ]),
              ),
            ),
            const SizedBox(height: 20),

            // ── Save button ──
            GestureDetector(
              onTap: (_saving || !canSave) ? null : _save,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  gradient: canSave
                      ? const LinearGradient(
                          colors: [Color(0xFFB8860B), kGold, kGoldLight])
                      : null,
                  color: !canSave ? Colors.white.withValues(alpha: 0.06) : null,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: canSave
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
                            canSave ? "Save Changes ✦" : "Add a name first 🌙",
                            style: TextStyle(
                                color: canSave ? kNight : Colors.white24,
                                fontWeight: FontWeight.w800,
                                fontSize: 14))),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _sectionHeader(String emoji, String label) => Row(children: [
        Container(
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: kGold.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: kGold.withValues(alpha: 0.25)),
          ),
          child:
              Center(child: Text(emoji, style: const TextStyle(fontSize: 12))),
        ),
        const SizedBox(width: 8),
        Text(label.toUpperCase(),
            style: TextStyle(
                color: kGold.withValues(alpha: 0.7),
                fontSize: 9,
                letterSpacing: 2,
                fontWeight: FontWeight.w700)),
        const SizedBox(width: 8),
        Expanded(
          child: Container(
              height: 0.5,
              decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [
                kGold.withValues(alpha: 0.3),
                Colors.transparent,
              ]))),
        ),
      ]);

  Widget _editField(TextEditingController ctrl, String hint,
          {int maxLines = 1,
          required int maxLength,
          VoidCallback? onChanged}) =>
      StatefulBuilder(
          builder: (_, setInner) => TextField(
                controller: ctrl,
                maxLines: maxLines,
                maxLength: maxLength,
                onChanged: (_) {
                  setInner(() {});
                  onChanged?.call();
                },
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle:
                      TextStyle(color: Colors.white.withValues(alpha: 0.25)),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.04),
                  counterStyle: TextStyle(
                      color: ctrl.text.length >= maxLength
                          ? kCatMischief
                          : Colors.white24,
                      fontSize: 10),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color: ctrl.text.length >= maxLength
                              ? kCatMischief.withValues(alpha: 0.5)
                              : kRebel.withValues(alpha: 0.25))),
                  focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                          color: ctrl.text.length >= maxLength
                              ? kCatMischief
                              : kRebel)),
                ),
              ));
}

// ── Compact attribute bars for hero card ──
class _HeroAttrBars extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final bool isOwn;
  const _HeroAttrBars({required this.doc, this.isOwn = false});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();

    // pull all skills that have a value > 0 from the shared kRpSkills list
    final activeSkills = kRpSkills.where((a) {
      final v = d[a['key'] as String];
      return v != null && (v as num) > 0;
    }).toList();

    if (activeSkills.isEmpty) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(
              color: Colors.white.withValues(alpha: 0.12),
              style: BorderStyle.solid,
              width: 0.8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.add, color: Colors.white.withValues(alpha: 0.3), size: 12),
          const SizedBox(width: 5),
          Text("add skill",
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3), fontSize: 11)),
        ]),
      );
    }

    // cap at 6
    final capped = activeSkills.take(6).toList();
    final left = capped.take(3).toList();
    final right =
        capped.length > 3 ? capped.skip(3).toList() : <Map<String, Object>>[];

    Widget buildBar(Map<String, Object> a) {
      final raw = d[a['key'] as String];
      final value = (raw as num).clamp(0, 100).toInt();
      const color = Color(0xFF7B6FA0);
      final emoji = a['emoji'] as String;
      final iconPath = a['icon'] as String?;
      return Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Row(children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.12),
              border:
                  Border.all(color: color.withValues(alpha: 0.35), width: 0.8),
            ),
            child: Center(
                child: iconPath != null
                    ? Image.asset(iconPath, width: 12, height: 12)
                    : Text(emoji, style: const TextStyle(fontSize: 8))),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: Stack(alignment: Alignment.centerLeft, children: [
                Container(
                    height: 4, color: Colors.white.withValues(alpha: 0.07)),
                FractionallySizedBox(
                  widthFactor: value / 100,
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(4),
                      boxShadow: [
                        BoxShadow(
                            color: color.withValues(alpha: 0.45), blurRadius: 4)
                      ],
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ]),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // left column
            Expanded(
              child: Column(
                children: left.map(buildBar).toList(),
              ),
            ),
            if (right.isNotEmpty || (isOwn && capped.length < 6)) ...[
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...right.map(buildBar).toList(),
                    if (isOwn && capped.length < 6)
                      GestureDetector(
                        onTap: () =>
                            showSkillPicker(context, doc.reference, doc.data()),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  width: 0.8),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child:
                                Row(mainAxisSize: MainAxisSize.min, children: [
                              Icon(Icons.add,
                                  color: Colors.white.withValues(alpha: 0.25),
                                  size: 9),
                              const SizedBox(width: 3),
                              Text("add more",
                                  style: TextStyle(
                                      color:
                                          Colors.white.withValues(alpha: 0.25),
                                      fontSize: 8)),
                            ]),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _AccordionSection extends StatefulWidget {
  final String emoji, label;
  final Widget child;
  const _AccordionSection(
      {required this.emoji, required this.label, required this.child});
  @override
  State<_AccordionSection> createState() => _AccordionSectionState();
}

class _AccordionSectionState extends State<_AccordionSection> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: _open
            ? Colors.white.withValues(alpha: 0.05)
            : Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: _open
              ? kGold.withValues(alpha: 0.3)
              : Colors.white.withValues(alpha: 0.08),
        ),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        GestureDetector(
          onTap: () => setState(() => _open = !_open),
          behavior: HitTestBehavior.opaque,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(children: [
              Container(
                width: 26,
                height: 26,
                decoration: BoxDecoration(
                  color: kGold.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: kGold.withValues(alpha: 0.25)),
                ),
                child: Center(
                    child: Text(widget.emoji,
                        style: const TextStyle(fontSize: 12))),
              ),
              const SizedBox(width: 10),
              Text(widget.label.toUpperCase(),
                  style: TextStyle(
                      color: kGold.withValues(alpha: 0.8),
                      fontSize: 9,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w700)),
              const Spacer(),
              AnimatedRotation(
                turns: _open ? 0.5 : 0,
                duration: const Duration(milliseconds: 200),
                child: Icon(Icons.keyboard_arrow_down,
                    color: kGold.withValues(alpha: 0.5), size: 18),
              ),
            ]),
          ),
        ),
        if (_open) ...[
          Container(height: 0.5, color: kGold.withValues(alpha: 0.15)),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
            child: widget.child,
          ),
        ],
      ]),
    );
  }
}
