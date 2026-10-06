import '../constants.dart';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../themes.dart';
import '../helpers/image_helpers.dart';
import '../helpers/snack_helpers.dart';
import 'chat_room_page.dart';
import 'portal_add_page.dart';
import 'portals_page.dart';
import 'dart:math';
import 'create_world_page.dart';
import 'world_settings_page.dart';
import 'portal_channels_view.dart';

// ═══════════════════════════════════════════════════════════
//  CHAT FEED PAGE  — Full-width header + Portal Rail below
// ═══════════════════════════════════════════════════════════
class ChatFeedPage extends StatefulWidget {
  final String? initialPortalId;
  const ChatFeedPage({this.initialPortalId, super.key});
  @override
  State<ChatFeedPage> createState() => _ChatFeedPageState();
}

class _ChatFeedPageState extends State<ChatFeedPage> {
  int _tab = 1;

  // null = DMs view, otherwise a portal doc ID
  String? _activePortalId;

  @override
  void initState() {
    super.initState();
    _activePortalId = widget.initialPortalId;
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid ?? "";

    return Scaffold(
      backgroundColor: kNight,
      body: Column(
        children: [
          // ── FULL-WIDTH HEADER (moon + logo + tabs) ────────
          _ChatHeader(
            me: me,
            tab: _tab,
            activePortalId: _activePortalId,
            onTabChange: (t) => setState(() => _tab = t),
            onCreatePortal: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => PortalAddPage()),
            ),
          ),

          // ── BELOW HEADER: rail left + content right ───────
          Expanded(
            child: Row(
              children: [
                // Left portal rail
                _PortalRail(
                  myUid: me,
                  currentTab: _tab,
                  activePortalId: _activePortalId,
                  onSelectDMs: () => setState(() {
                    _activePortalId = null;
                    _tab = 1;
                  }),
                  onSelectRequests: () => setState(() {
                    _activePortalId = null;
                    _tab = 0;
                  }),
                  onSelectPortal: (id) => setState(() => _activePortalId = id),
                  onCreatePortal: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => PortalAddPage()),
                  ),
                ),

                // Main content
                Expanded(
                  child: _activePortalId != null
                      ? PortalChannelsView(
                          portalId: _activePortalId!,
                          myUid: me,
                          onDeleted: () =>
                              setState(() => _activePortalId = null),
                        )
                      : _DMsBody(
                          me: me,
                          tab: _tab,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  FULL-WIDTH HEADER
//  Contains: moon asset, MynX Chat logo, action buttons, tabs
// ═══════════════════════════════════════════════════════════
class _ChatHeader extends StatelessWidget {
  final String me;
  final int tab;
  final String? activePortalId;
  final ValueChanged<int> onTabChange;
  final VoidCallback onCreatePortal;

  const _ChatHeader({
    required this.me,
    required this.tab,
    required this.activePortalId,
    required this.onTabChange,
    required this.onCreatePortal,
  });

  @override
  Widget build(BuildContext context) {
    // When a portal is active, header shows portal name instead of DM tabs
    return Stack(
      children: [
        // ── Column: safe area + logo row + tabs ──
        SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Logo + action buttons
              Padding(
                padding: EdgeInsets.fromLTRB(
                  kIsWeb ? 72 : 20, // extra left clearance on web
                  16, 20, 0,
                ),
                child: Row(
                  children: [
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5),
                        children: [
                          TextSpan(
                              text: "Myn",
                              style: TextStyle(color: kGoldLight, shadows: [
                                Shadow(color: kGold, blurRadius: 20)
                              ])),
                          TextSpan(
                              text: "X ",
                              style: TextStyle(color: kRebelLight, shadows: [
                                Shadow(color: kRebel, blurRadius: 20)
                              ])),
                          TextSpan(
                              text: "Chat",
                              style: TextStyle(color: Colors.white70)),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        GestureDetector(
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => PeopleAndRequestsPage(myUid: me),
                            ),
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: kRebel.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                  color: kRebel.withValues(alpha: 0.2)),
                            ),
                            child: const Icon(Icons.group_add_outlined,
                                color: kRebelLight, size: 18),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const SizedBox(height: 8),
              Container(height: 0.5, color: Colors.white12),
            ],
          ),
        ),

        Positioned(
          top: 0,
          left: kIsWeb ? 8 : -20,
          child: _ChatMoonTrigger(
            onTap: () => _showChatSidePanel(context, me),
          ),
        ),
      ],
    );
  }

  Widget _headerBtn({
    required BuildContext context,
    required Color color,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Icon(icon, color: iconColor, size: 18),
        ),
      );
  void _showChatSidePanel(BuildContext context, String myUid) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => _ChatSidePanel(myUid: myUid),
    );
  }

  Widget _chatTab(
          String label, int idx, int current, ValueChanged<int> onChange) =>
      GestureDetector(
        onTap: () => onChange(idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 7),
          decoration: BoxDecoration(
            color: current == idx
                ? kRebel.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: current == idx ? kRebel : Colors.white12),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: current == idx ? kRebelLight : Colors.white38,
              fontWeight: current == idx ? FontWeight.w700 : FontWeight.normal,
              fontSize: 13,
            ),
          ),
        ),
      );
}

// ═══════════════════════════════════════════════════════════
//  PORTAL RAIL  (sits below the header, left side)
// ═══════════════════════════════════════════════════════════
class _PortalRail extends StatelessWidget {
  final String myUid;
  final String? activePortalId;
  final int currentTab;
  final VoidCallback onSelectDMs;

  final VoidCallback onSelectRequests;
  final ValueChanged<String> onSelectPortal;
  final VoidCallback onCreatePortal;

  const _PortalRail({
    required this.myUid,
    required this.activePortalId,
    required this.currentTab,
    required this.onSelectDMs,
    required this.onSelectRequests,
    required this.onSelectPortal,
    required this.onCreatePortal,
  });

  @override
  Widget build(BuildContext context) {
    final isDMs = activePortalId == null && currentTab == 1;
    final isRequests = activePortalId == null && currentTab == 0;

    return Container(
      width: 58,
      color: kDeep,
      child: Column(
        children: [
          const SizedBox(height: 4),
          _railDivider(),

// ── DMs icon ──
          _RailPortal(
            isActive: isDMs,
            showPip: true,
            onTap: onSelectDMs,
            child: Container(
              color: kRebel.withValues(alpha: isDMs ? 0.25 : 0.12),
              child: Center(
                child: Icon(
                  Icons.people_alt_rounded,
                  color: isDMs ? kRebelLight : Colors.white54,
                  size: 22,
                ),
              ),
            ),
          ),

          // ── Joined portals ──
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection("portals")
                .where("members", arrayContains: myUid)
                .snapshots(),
            builder: (_, snap) {
              final docs = snap.data?.docs ?? [];
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: docs.map((doc) {
                  final d = doc.data();
                  final portalId = doc.id;
                  final photo = d["photoUrl"] as String?;
                  final name = d["name"] as String? ?? "Portal";
                  final unread = (d["unread_$myUid"] as int?) ?? 0;
                  final isActive = activePortalId == portalId;
                  return _RailPortal(
                    isActive: isActive,
                    showPip: true,
                    onTap: () => onSelectPortal(portalId),
                    badge: unread > 0
                        ? Text(
                            unread > 99 ? "99+" : "$unread",
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 8,
                                fontWeight: FontWeight.w800),
                          )
                        : null,
                    child: _avatarWidget(
                        photo,
                        name
                            .substring(0, name.length.clamp(0, 2))
                            .toUpperCase(),
                        kRebel),
                  );
                }).toList(),
              );
            },
          ),

          _railDivider(),

          // ── Open Portals Discovery ──
          _RailPortal(
            isActive: false,
            showPip: false,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateWorldPage()),
            ),
            child: Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: kRebel.withValues(alpha: 0.4), width: 1.5),
                color: kRebel.withValues(alpha: 0.1),
              ),
              child: const Center(
                child: Icon(Icons.add, color: kRebelLight, size: 20),
              ),
            ),
          ),

          const SizedBox(height: 12),
        ],
      ),
    );
  }

  Widget _railDivider() => Container(
        width: 26,
        height: 1,
        margin: const EdgeInsets.symmetric(vertical: 6),
        color: kSurface,
      );

  Widget _avatarWidget(
      String? photoUrl, String fallbackText, Color fallbackColor) {
    if (photoUrl != null && photoUrl.isNotEmpty) {
      return ClipOval(
        child: Image.network(
          photoUrl,
          fit: BoxFit.cover,
          width: 40,
          height: 40,
          errorBuilder: (_, __, ___) => _fallback(fallbackText, fallbackColor),
        ),
      );
    }
    return _fallback(fallbackText, fallbackColor);
  }

  Widget _fallback(String text, Color color) => Center(
        child: Text(
          text,
          style: TextStyle(
            color: color,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      );

  Widget _dmUnreadBadge(String uid) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection("dms")
          .where("members", arrayContains: uid)
          .snapshots(),
      builder: (_, snap) {
        final total = (snap.data?.docs ?? []).fold<int>(
            0, (sum, d) => sum + ((d.data()["unread_$uid"] as int?) ?? 0));
        if (total == 0) return const SizedBox.shrink();
        return Text(
          total > 99 ? "99+" : "$total",
          style: const TextStyle(
              color: Colors.white, fontSize: 8, fontWeight: FontWeight.w800),
        );
      },
    );
  }
}

// ── Single portal icon in the rail ───────────
class _RailPortal extends StatelessWidget {
  final bool isActive;
  final bool showPip;
  final VoidCallback? onTap;
  final Widget child;
  final Widget? badge;

  const _RailPortal({
    required this.isActive,
    required this.showPip,
    required this.child,
    this.onTap,
    this.badge,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        width: 58,
        height: 46,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Active pip on left edge
            if (showPip)
              Positioned(
                left: 0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 4,
                  height: isActive ? 30 : 0, // ← 0 = hidden when not active
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(
                        alpha: isActive ? 1.0 : 0.0), // also fade it
                    borderRadius: const BorderRadius.only(
                      topRight: Radius.circular(3),
                      bottomRight: Radius.circular(3),
                    ),
                  ),
                ),
              ),

            // Portal icon
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(isActive ? 14 : 20),
                border: isActive
                    ? Border.all(
                        color: Colors.white.withValues(alpha: 0.12), width: 1.5)
                    : null,
              ),
              clipBehavior: Clip.antiAlias,
              child: child,
            ),

            // Notification badge
            if (badge != null)
              Positioned(
                top: 4,
                right: 4,
                child: Container(
                  constraints:
                      const BoxConstraints(minWidth: 14, minHeight: 14),
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: kCatMischief,
                    borderRadius: BorderRadius.circular(7),
                    border: Border.all(color: kDeep, width: 1.5),
                  ),
                  child: badge,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  DMs BODY  (message requests banner + DMlist)
//  This is the scrollable area to the right of the rail
// ═══════════════════════════════════════════════════════════
class _DMsBody extends StatelessWidget {
  final String me;
  final int tab;

  const _DMsBody({required this.me, required this.tab});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: tab == 0
              ? _RequestsBody(myUid: me)
              : tab == 1
                  ? _DMList(myUid: me)
                  : const SizedBox(),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  MESSAGE REQUESTS BANNER
// ═══════════════════════════════════════════════════════════
class _MessageRequestsBanner extends StatelessWidget {
  final String myUid;
  const _MessageRequestsBanner({required this.myUid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection("dmRequests")
          .where("toUid", isEqualTo: myUid)
          .where("status", isEqualTo: "pending")
          .snapshots(),
      builder: (_, snap) {
        final count = snap.data?.docs.length ?? 0;
        if (count == 0) return const SizedBox.shrink();

        final docs = snap.data!.docs.take(3).toList();

        return GestureDetector(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(
                builder: (_) => MessageRequestsPage(myUid: myUid)),
          ),
          child: Container(
            margin: const EdgeInsets.fromLTRB(10, 10, 10, 0),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            decoration: BoxDecoration(
              color: kRebel.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kRebel.withValues(alpha: 0.2)),
            ),
            child: Row(children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: kRebel.withValues(alpha: 0.2),
                ),
                child: const Icon(Icons.notifications_outlined,
                    color: kRebelLight, size: 17),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Message Requests",
                        style: TextStyle(
                            color: Color(0xFFC8C0F8),
                            fontSize: 12,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(
                      "$count new request${count == 1 ? '' : 's'} pending",
                      style: const TextStyle(
                          color: Color(0xFF5A5280), fontSize: 10),
                    ),
                  ],
                ),
              ),
              // Mini avatar stack
              SizedBox(
                width: docs.length * 14.0 + 6,
                height: 22,
                child: Stack(
                  children: docs.asMap().entries.map((e) {
                    final photo = e.value.data()["fromPhoto"] as String?;
                    return Positioned(
                      left: e.key * 14.0,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: kNight, width: 1.5),
                          color: kRebel.withValues(alpha: 0.3),
                        ),
                        child: photo != null && photo.isNotEmpty
                            ? ClipOval(
                                child: Image.network(photo, fit: BoxFit.cover))
                            : const Center(
                                child:
                                    Text("🌙", style: TextStyle(fontSize: 9))),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right,
                  color: Color(0xFF5A5280), size: 16),
            ]),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  REQUESTS BODY
// ═══════════════════════════════════════════════════════════
class _RequestsBody extends StatelessWidget {
  final String myUid;
  const _RequestsBody({required this.myUid});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.only(top: 8, bottom: 80),
      children: [
        _RequestSection(
          myUid: myUid,
          title: "Message Requests",
          emoji: "💬",
          collection: "dmRequests",
          emptyText: "No message requests yet",
        ),
      ],
    );
  }
}

class _RequestSection extends StatelessWidget {
  final String myUid, title, emoji, collection, emptyText;
  const _RequestSection({
    required this.myUid,
    required this.title,
    required this.emoji,
    required this.collection,
    required this.emptyText,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection(collection)
          .where("toUid", isEqualTo: myUid)
          .where("status", isEqualTo: "pending")
          .snapshots(),
      builder: (_, snap) {
        final docs = snap.data?.docs ?? [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
              child: Row(children: [
                Text(emoji, style: const TextStyle(fontSize: 13)),
                const SizedBox(width: 6),
                Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                      color: Colors.white38,
                      fontSize: 9,
                      letterSpacing: 2,
                      fontWeight: FontWeight.w700),
                ),
                if (docs.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: kRebel,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      "${docs.length}",
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ]),
            ),
            if (docs.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: Text(emptyText,
                    style:
                        const TextStyle(color: Colors.white24, fontSize: 12)),
              )
            else
              ...docs.map((doc) => _RequestTile(
                    doc: doc,
                    myUid: myUid,
                    collection: collection,
                  )),
            Container(
                height: 0.5,
                margin: const EdgeInsets.symmetric(horizontal: 14),
                color: Colors.white.withValues(alpha: 0.06)),
            const SizedBox(height: 4),
          ],
        );
      },
    );
  }
}

class _RequestTile extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final String myUid, collection;
  const _RequestTile(
      {required this.doc, required this.myUid, required this.collection});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final fromName =
        d["fromName"] as String? ?? d["fromUsername"] as String? ?? "rebel";
    final fromPhoto = d["fromPhoto"] as String? ?? d["fromPhotoUrl"] as String?;
    final fromUid = d["fromUid"] as String? ?? "";
    final isDM = collection == "dmRequests";
    final subtitle = "wants to message you";

    return Container(
      margin: const EdgeInsets.fromLTRB(10, 0, 10, 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: kRebel.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kRebel.withValues(alpha: 0.15)),
      ),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(colors: [
              kRebel.withValues(alpha: 0.5),
              kGold.withValues(alpha: 0.5),
            ]),
          ),
          child: fromPhoto != null && fromPhoto.isNotEmpty
              ? ClipOval(child: Image.network(fromPhoto, fit: BoxFit.cover))
              : const Center(child: Text("🌙", style: TextStyle(fontSize: 18))),
        ),
        const SizedBox(width: 10),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text("@$fromName",
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13)),
            const SizedBox(height: 2),
            Text(subtitle,
                style: const TextStyle(color: Colors.white38, fontSize: 11)),
          ]),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () async {
            await doc.reference.update({"status": "accepted"});
            if (!context.mounted) return;
            if (isDM) {
              final me = FirebaseAuth.instance.currentUser!;
              final ids = [myUid, fromUid]..sort();
              final dmId = "${ids[0]}_${ids[1]}";
              final dmRef =
                  FirebaseFirestore.instance.collection("dms").doc(dmId);
              await FirebaseFirestore.instance.runTransaction((txn) async {
                final snap = await txn.get(dmRef);
                if (!snap.exists) {
                  txn.set(dmRef, {
                    "members": [myUid, fromUid],
                    "memberNames": {
                      myUid: me.displayName ?? "rebel",
                      fromUid: fromName,
                    },
                    "memberPhotos": {
                      myUid: me.photoURL ?? "",
                      fromUid: fromPhoto ?? "",
                    },
                    "lastMessage": "",
                    "lastAt": FieldValue.serverTimestamp(),
                  });
                }
              });
            }
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: kRebel.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kRebel.withValues(alpha: 0.4)),
            ),
            child: const Text("Accept",
                style: TextStyle(
                    color: kRebelLight,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ),
        ),
        const SizedBox(width: 6),
        GestureDetector(
          onTap: () => doc.reference.update({"status": "declined"}),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white12),
            ),
            child: const Text("Decline",
                style: TextStyle(
                    color: Colors.white38,
                    fontSize: 11,
                    fontWeight: FontWeight.w700)),
          ),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  DM LIST
// ═══════════════════════════════════════════════════════════
class _DMList extends StatefulWidget {
  final String myUid;
  const _DMList({required this.myUid});
  @override
  State<_DMList> createState() => _DMListState();
}

class _DMListState extends State<_DMList> {
  String _search = "";
  String _pill = "Friends"; // "Friends" | "RP Chats"

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ── Pill filter row ──
        Container(
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: Colors.white.withValues(alpha: 0.06)),
            ),
          ),
          child: Row(
            children: ["Friends", "RP Chats"].map((label) {
              final isActive = _pill == label;
              final color = label == "RP Chats" ? kRebel : kGold;
              final icon = label == "RP Chats" ? "⚔️" : "🌙";
              return GestureDetector(
                onTap: () => setState(() => _pill = label),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  decoration: BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: isActive ? color : Colors.transparent,
                        width: 2,
                      ),
                    ),
                  ),
                  child: Text(
                    "$icon  $label",
                    style: TextStyle(
                      color: isActive ? color : Colors.white38,
                      fontSize: 11,
                      fontWeight:
                          isActive ? FontWeight.w700 : FontWeight.normal,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        // ── DM list (DMs + groups together) ──
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection("dms")
                .where("members", arrayContains: widget.myUid)
                .orderBy("lastAt", descending: true)
                .snapshots(),
            builder: (_, dmSnap) {
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection("groups")
                    .where("members", arrayContains: widget.myUid)
                    .snapshots(),
                builder: (_, groupSnap) {
                  if (dmSnap.connectionState == ConnectionState.waiting) {
                    return const SizedBox.shrink();
                  }
                  var docs = dmSnap.data?.docs ?? [];

                  if (_pill == "RP Chats") {
                    docs = docs
                        .where((d) => d.data()["type"] == "roleplay")
                        .toList();
                  } else {
                    docs = docs
                        .where((d) => d.data()["type"] != "roleplay")
                        .toList();
                  }

                  // Groups only appear under Friends
                  final groupDocs = _pill == "Friends"
                      ? (groupSnap.data?.docs ?? [])
                      : <QueryDocumentSnapshot<Map<String, dynamic>>>[];
                  final groupIds = groupDocs.map((d) => d.id).toSet();

                  var all = <QueryDocumentSnapshot<Map<String, dynamic>>>[
                    ...docs,
                    ...groupDocs
                  ];
                  final seen = <String>{};
                  all = all.where((d) => seen.add(d.id)).toList();

                  int ts(QueryDocumentSnapshot<Map<String, dynamic>> d) =>
                      (d.data()["lastAt"] as Timestamp?)
                          ?.millisecondsSinceEpoch ??
                      DateTime.now().millisecondsSinceEpoch;
                  all.sort((a, b) => ts(b).compareTo(ts(a)));

                  if (_search.isNotEmpty) {
                    all = all.where((doc) {
                      final d = doc.data();
                      final names =
                          Map<String, dynamic>.from(d["memberNames"] ?? {});
                      final label =
                          (d["contextLabel"] as String? ?? "").toLowerCase();
                      final gName =
                          (d["groupName"] as String? ?? "").toLowerCase();
                      return names.values.any((n) =>
                              n.toString().toLowerCase().contains(_search)) ||
                          label.contains(_search) ||
                          gName.contains(_search);
                    }).toList();
                  }

                  if (all.isEmpty) {
                    return Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        _pill == "RP Chats"
                            ? const Text("⚔️", style: TextStyle(fontSize: 36))
                            : const Icon(Icons.people_alt_outlined,
                                size: 40, color: Colors.white24),
                        const SizedBox(height: 8),
                        Text(
                          _pill == "RP Chats"
                              ? "No RP chats yet.\nAccept an RP request to start one!"
                              : _search.isEmpty
                                  ? "No direct messages yet."
                                  : "No results for \"$_search\"",
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white38),
                        ),
                      ]),
                    );
                  }

                  return ListView.separated(
                    padding: const EdgeInsets.only(top: 4, bottom: 80),
                    itemCount: all.length,
                    separatorBuilder: (_, __) => Container(
                        height: 0.5,
                        margin: const EdgeInsets.only(left: 72),
                        color: Colors.white.withValues(alpha: 0.05)),
                    itemBuilder: (_, i) {
                      final doc = all[i];
                      if (groupIds.contains(doc.id)) {
                        return _GroupTile(doc: doc, myUid: widget.myUid);
                      }
                      final isRp = doc.data()["type"] == "roleplay";
                      return isRp
                          ? _RpDMTile(doc: doc, myUid: widget.myUid)
                          : _DMTile(doc: doc, myUid: widget.myUid);
                    },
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

class _RpDMTile extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final String myUid;
  const _RpDMTile({required this.doc, required this.myUid});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final members = List<String>.from(d["members"] ?? []);
    final otherId = members.firstWhere((m) => m != myUid, orElse: () => myUid);
    final names = Map<String, dynamic>.from(d["memberNames"] ?? {});
    final photos = Map<String, dynamic>.from(d["memberPhotos"] ?? {});
    final name = names[otherId] as String? ?? "rebel";
    final photo = photos[otherId] as String?;
    final contextLabel = d["contextLabel"] as String? ?? "RP";
// Sum all per-channel unread keys for this user
    final allKeys = d.keys.where((k) => k.startsWith('unread_${myUid}_'));
    final unread =
        allKeys.fold<int>(0, (sum, k) => sum + ((d[k] as int?) ?? 0));
    final isOwner = d["ownerId"] == myUid; // whoever accepted is owner

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomPage(
            chatId: doc.id,
            isGroup: false,
            title: "⚔️ $contextLabel",
            otherUserId: otherId,
            // The requester (not owner) is read-only if RP is ended
            readOnly: false,
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          border: Border(
            left: BorderSide(color: kRebel.withValues(alpha: 0.5), width: 3),
          ),
        ),
        child: Row(children: [
          Stack(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [
                  kRebel.withValues(alpha: 0.6),
                  kGold.withValues(alpha: 0.4),
                ]),
              ),
              child: (photo != null && photo.isNotEmpty)
                  ? ClipOval(child: Image.network(photo, fit: BoxFit.cover))
                  : const Center(
                      child: Text("⚔️", style: TextStyle(fontSize: 18))),
            ),
            if (unread > 0)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 15,
                  height: 15,
                  decoration: const BoxDecoration(
                      shape: BoxShape.circle, color: kRebel),
                  child: Center(
                      child: Text("$unread",
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold))),
                ),
              ),
          ]),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: kRebel.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: kRebel.withValues(alpha: 0.35)),
                  ),
                  child: const Text("RP",
                      style: TextStyle(
                          color: kRebelLight,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1)),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "@$name",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight:
                          unread > 0 ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 14,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ]),
              const SizedBox(height: 3),
              Text(
                contextLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: unread > 0 ? kRebelLight : Colors.white38,
                    fontSize: 12,
                    fontStyle: FontStyle.italic),
              ),
            ]),
          ),
          // ── End RP (owner only) ──
          if (isOwner)
            GestureDetector(
              onTap: () => _confirmEndRp(context),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.25)),
                ),
                child: const Text("End RP",
                    style: TextStyle(
                        color: Colors.redAccent,
                        fontSize: 11,
                        fontWeight: FontWeight.w700)),
              ),
            ),
        ]),
      ),
    );
  }

  Future<void> _confirmEndRp(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
              color: kDeep,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.red.withValues(alpha: 0.3))),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text("End this RP?",
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text(
                "The other person will need to send a new request to message you again.",
                style: TextStyle(color: Colors.white54, fontSize: 13),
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
                      child: const Text("End RP"))),
            ]),
          ]),
        ),
      ),
    );

    if (confirm == true) {
      // Mark chat as ended — requester loses write access
      await FirebaseFirestore.instance
          .collection("dms")
          .doc(doc.id)
          .update({"rpEnded": true, "rpEndedAt": FieldValue.serverTimestamp()});
    }
  }
}

class _DMTile extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final String myUid;
  const _DMTile({required this.doc, required this.myUid});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final members = List<String>.from(d["members"] ?? []);
    final otherId = members.firstWhere((m) => m != myUid, orElse: () => myUid);
    final names = Map<String, dynamic>.from(d["memberNames"] ?? {});
    final photos = Map<String, dynamic>.from(d["memberPhotos"] ?? {});
    final name = names[otherId] as String? ?? "rebel";
    final photo = photos[otherId] as String?;
    final last = d["lastMessage"] as String? ?? "";
    final unread = (d["unread_$myUid"] as int?) ?? 0;
    final bgUrl = d["bgImageUrl"] as String?;

    return GestureDetector(
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatRoomPage(
              chatId: doc.id,
              isGroup: false,
              title: "@$name",
              bgImageUrl: bgUrl ?? "",
              otherUserId: otherId,
            ),
          )),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Stack(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [
                  kRebel.withValues(alpha: 0.5),
                  kGold.withValues(alpha: 0.5),
                ]),
              ),
              child: (photo != null && photo.isNotEmpty)
                  ? ClipOval(child: Image.network(photo, fit: BoxFit.cover))
                  : const Center(
                      child: Text("🌙", style: TextStyle(fontSize: 20))),
            ),
            if (unread > 0)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 15,
                  height: 15,
                  decoration:
                      const BoxDecoration(shape: BoxShape.circle, color: kGold),
                  child: Center(
                      child: Text("$unread",
                          style: const TextStyle(
                              color: kNight,
                              fontSize: 8,
                              fontWeight: FontWeight.bold))),
                ),
              ),
          ]),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text("@$name",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight:
                          unread > 0 ? FontWeight.w700 : FontWeight.w500,
                      fontSize: 14,
                    )),
                const SizedBox(height: 3),
                Text(last,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        color: unread > 0 ? Colors.white60 : Colors.white30,
                        fontSize: 12)),
              ])),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  NEW DM PAGE
// ═══════════════════════════════════════════════════════════
class NewDMPage extends StatefulWidget {
  const NewDMPage({super.key});
  @override
  State<NewDMPage> createState() => _NewDMPageState();
}

class _NewDMPageState extends State<NewDMPage> {
  final _ctrl = TextEditingController();
  String _query = "";

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid ?? "";
    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white54),
          onPressed: () => Navigator.pop(context),
        ),
        title: TextField(
          controller: _ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            hintText: "Search for a rebel...",
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
            border: InputBorder.none,
          ),
          onChanged: (v) => setState(() => _query = v.trim()),
        ),
      ),
      body: _query.isEmpty
          ? const Center(
              child: Text("Type a username to find someone",
                  style: TextStyle(color: Colors.white38)))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection("users")
                  .where("username", isGreaterThanOrEqualTo: _query)
                  .where("username", isLessThanOrEqualTo: "$_query\uf8ff")
                  .limit(20)
                  .snapshots(),
              builder: (_, snap) {
                final docs = snap.data?.docs ?? [];
                final filtered = docs.where((d) => d.id != me).toList();
                if (filtered.isEmpty) {
                  return const Center(
                      child: Text("No rebels found.",
                          style: TextStyle(color: Colors.white38)));
                }
                return ListView.builder(
                  itemCount: filtered.length,
                  itemBuilder: (_, i) {
                    final d = filtered[i].data();
                    final uid = filtered[i].id;
                    final name = d["username"] as String? ?? "rebel";
                    final photo = d["photoUrl"] as String?;
                    return ListTile(
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: [
                            kRebel.withValues(alpha: 0.5),
                            kGold.withValues(alpha: 0.5),
                          ]),
                        ),
                        child: photo != null
                            ? ClipOval(
                                child: Image.network(photo, fit: BoxFit.cover))
                            : const Center(
                                child:
                                    Text("🌙", style: TextStyle(fontSize: 18))),
                      ),
                      title: Text("@$name",
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                      subtitle: Text(d["bio"] as String? ?? "",
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12)),
                      onTap: () async {
                        try {
                          final chatId =
                              await _getOrCreateDM(me, uid, name, photo);
                          if (!context.mounted) return;
                          Navigator.pushReplacement(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatRoomPage(
                                chatId: chatId,
                                isGroup: false,
                                title: "@$name",
                                bgImageUrl: "",
                                otherUserId: uid,
                              ),
                            ),
                          );
                        } catch (e) {
                          if (context.mounted) {
                            showRealmSnack(
                                context, "You can't message\nthis rebel.",
                                isError: true);
                          }
                        }
                      },
                    );
                  },
                );
              },
            ),
    );
  }

  Future<String> _getOrCreateDM(String myUid, String otherUid, String otherName,
      String? otherPhoto) async {
    final blockChecks = await Future.wait([
      FirebaseFirestore.instance
          .collection("blocks")
          .doc("${otherUid}_$myUid")
          .get(),
      FirebaseFirestore.instance
          .collection("blocks")
          .doc("${myUid}_$otherUid")
          .get(),
    ]);
    if (blockChecks.any((doc) => doc.exists)) throw Exception("blocked");

    final me = FirebaseAuth.instance.currentUser!;
    final myName = me.displayName ?? "rebel";
    final ids = [myUid, otherUid]..sort();
    final dmId = "${ids[0]}_${ids[1]}";
    final dmRef = FirebaseFirestore.instance.collection("dms").doc(dmId);

    await FirebaseFirestore.instance.runTransaction((txn) async {
      final snap = await txn.get(dmRef);
      if (!snap.exists) {
        txn.set(dmRef, {
          "members": [myUid, otherUid],
          "memberNames": {myUid: myName, otherUid: otherName},
          "memberPhotos": {
            myUid: me.photoURL ?? "",
            otherUid: otherPhoto ?? "",
          },
          "lastMessage": "",
          "lastAt": FieldValue.serverTimestamp(),
        });
      }
    });
    return dmId;
  }
}

// ═══════════════════════════════════════════════════════════
//  MESSAGE REQUESTS PAGE
// ═══════════════════════════════════════════════════════════
class MessageRequestsPage extends StatelessWidget {
  final String myUid;
  const MessageRequestsPage({required this.myUid, super.key});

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
        title: const Text("Message Requests",
            style: TextStyle(color: kGoldLight, fontWeight: FontWeight.w700)),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection("dmRequests")
            .where("toUid", isEqualTo: myUid)
            .where("status", isEqualTo: "pending")
            .snapshots(),
        builder: (_, snap) {
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
                child: Text("No pending requests",
                    style: TextStyle(color: Colors.white38)));
          }
          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (_, i) {
              final d = docs[i].data();
              final fromName = d["fromName"] as String? ?? "rebel";
              final fromPhoto = d["fromPhoto"] as String?;
              final fromUid = d["fromUid"] as String? ?? "";

              return ListTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [
                      kRebel.withValues(alpha: 0.5),
                      kGold.withValues(alpha: 0.5),
                    ]),
                  ),
                  child: fromPhoto != null
                      ? ClipOval(
                          child: Image.network(fromPhoto, fit: BoxFit.cover))
                      : const Center(
                          child: Text("🌙", style: TextStyle(fontSize: 18))),
                ),
                title: Text("@$fromName",
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
                subtitle: const Text("wants to message you",
                    style: TextStyle(color: Colors.white38, fontSize: 12)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  GestureDetector(
                    onTap: () async {
                      await docs[i].reference.update({"status": "accepted"});
                      if (!context.mounted) return;
                      final me = FirebaseAuth.instance.currentUser!;
                      // REPLACE WITH
                      final chatId = await _getOrCreateDMStatic(
                          me.uid, fromUid, fromName, fromPhoto);
                      if (!context.mounted) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatRoomPage(
                            chatId: chatId,
                            isGroup: false,
                            title: "@$fromName",
                            bgImageUrl: "",
                            otherUserId: fromUid,
                          ),
                        ),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: kRebel.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border:
                            Border.all(color: kRebel.withValues(alpha: 0.3)),
                      ),
                      child: const Text("Accept",
                          style: TextStyle(
                              color: kRebelLight,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: () =>
                        docs[i].reference.update({"status": "declined"}),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: const Text("Decline",
                          style: TextStyle(
                              color: Colors.white38,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ),
                  ),
                ]),
              );
            },
          );
        },
      ),
    );
  }
}

Future<String> _getOrCreateDMStatic(
    String myUid, String otherUid, String otherName, String? otherPhoto) async {
  final me = FirebaseAuth.instance.currentUser!;
  final ids = [myUid, otherUid]..sort();
  final dmId = "${ids[0]}_${ids[1]}";
  final dmRef = FirebaseFirestore.instance.collection("dms").doc(dmId);
  await FirebaseFirestore.instance.runTransaction((txn) async {
    final snap = await txn.get(dmRef);
    if (!snap.exists) {
      txn.set(dmRef, {
        "members": [myUid, otherUid],
        "memberNames": {myUid: me.displayName ?? "rebel", otherUid: otherName},
        "memberPhotos": {myUid: me.photoURL ?? "", otherUid: otherPhoto ?? ""},
        "lastMessage": "",
        "lastAt": FieldValue.serverTimestamp(),
      });
    }
  });
  return dmId;
}

// ═══════════════════════════════════════════════════════════
//  CREATE PORTAL PAGE
// ═══════════════════════════════════════════════════════════
class CreatePortalPage extends StatefulWidget {
  const CreatePortalPage({super.key});
  @override
  State<CreatePortalPage> createState() => _CreatePortalPageState();
}

class _CreatePortalPageState extends State<CreatePortalPage> {
  final _nameCtrl = TextEditingController();
  File? _photo;
  File? _banner;
  bool _creating = false;
  String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rng = Random();
    return List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
  }

  Future<void> _create() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _creating = true);

    final user = FirebaseAuth.instance.currentUser!;
    String? photoUrl, bannerUrl;

    if (_photo != null) {
      photoUrl = await uploadImage(_photo!,
          "portals/photo_${DateTime.now().millisecondsSinceEpoch}.jpg");
    }
    if (_banner != null) {
      bannerUrl = await uploadImage(_banner!,
          "portals/banner_${DateTime.now().millisecondsSinceEpoch}.jpg");
    }

    await FirebaseFirestore.instance.collection("portals").add({
      "name": name,
      "photoUrl": photoUrl,
      "bannerUrl": bannerUrl,
      "isPublic": true,
      "inviteCode": _generateCode(),
      "members": [user.uid],
      "memberNames": {user.uid: user.displayName ?? "rebel"},
      "memberPhotos": {user.uid: user.photoURL ?? ""},
      "createdBy": user.uid,
      "createdAt": FieldValue.serverTimestamp(),
      "channels": [
        {"id": "general", "name": "General Chat", "type": "chat"},
        {
          "id": "announcements",
          "name": "Announcements",
          "type": "chat",
          "locked": false
        },
      ],
    });

    setState(() => _creating = false);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: false,
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white54),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Create Portal",
            style: TextStyle(color: kGoldLight, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _creating ? null : _create,
              style: TextButton.styleFrom(
                backgroundColor: kGold,
                foregroundColor: kNight,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              ),
              child: _creating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: kNight, strokeWidth: 2))
                  : const Text("Create",
                      style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(children: [
          GestureDetector(
            onTap: () async {
              final f = await pickImage();
              if (f != null) setState(() => _photo = f);
            },
            child: Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                gradient:
                    const LinearGradient(colors: [kRebel, Color(0xFF5B4F9E)]),
              ),
              child: _photo != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(22),
                      child: Image.file(_photo!, fit: BoxFit.cover))
                  : const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                          Icon(Icons.camera_alt_outlined,
                              color: Colors.white70, size: 24),
                          SizedBox(height: 4),
                          Text("Icon",
                              style: TextStyle(
                                  color: Colors.white38, fontSize: 10)),
                        ]),
            ),
          ),
          const SizedBox(height: 8),
          const Text("Portal icon",
              style: TextStyle(color: Colors.white38, fontSize: 12)),
          const SizedBox(height: 24),
          TextField(
            controller: _nameCtrl,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: "Portal name",
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: kGold.withValues(alpha: 0.2))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: kGold)),
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: () async {
              final f = await pickImage();
              if (f != null) setState(() => _banner = f);
            },
            child: Container(
              height: 120,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                color: Colors.white.withValues(alpha: 0.04),
                border: Border.all(color: kRebel.withValues(alpha: 0.3)),
                image: _banner != null
                    ? DecorationImage(
                        image: FileImage(_banner!), fit: BoxFit.cover)
                    : null,
              ),
              child: _banner == null
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                          Icon(Icons.wallpaper, color: kRebelLight, size: 28),
                          SizedBox(height: 6),
                          Text("Portal banner image",
                              style:
                                  TextStyle(color: kRebelLight, fontSize: 13)),
                          SizedBox(height: 2),
                          Text("Optional",
                              style: TextStyle(
                                  color: Colors.white38, fontSize: 11)),
                        ])
                  : Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        color: Colors.black38,
                      ),
                      child: const Center(
                        child: Text("Tap to change",
                            style:
                                TextStyle(color: Colors.white70, fontSize: 12)),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: kGold.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: kGold.withValues(alpha: 0.15)),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline, color: kGoldLight, size: 16),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  "Portals can have up to 200 members. You can add channels and invite rebels after creating.",
                  style: TextStyle(
                      color: Colors.white38, fontSize: 11, height: 1.5),
                ),
              ),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  NEW MESSAGE PAGE  (search + group chat option)
// ═══════════════════════════════════════════════════════════
class NewMessagePage extends StatefulWidget {
  const NewMessagePage({super.key});
  @override
  State<NewMessagePage> createState() => _NewMessagePageState();
}

class _NewMessagePageState extends State<NewMessagePage> {
  final _ctrl = TextEditingController();
  String _query = "";

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid ?? "";
    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kNight,
        elevation: 0,
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_ios, size: 16, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("New message",
            style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 18)),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Search bar
          Container(
            margin: const EdgeInsets.fromLTRB(14, 8, 14, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(children: [
              const Text("To: ",
                  style: TextStyle(color: Colors.white38, fontSize: 14)),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  autofocus: true,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: "Search",
                    hintStyle: TextStyle(color: Colors.white24),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (v) => setState(() => _query = v.trim()),
                ),
              ),
            ]),
          ),

          const SizedBox(height: 12),

          // Suggested label (when not searching)
          if (_query.isEmpty)
            const Padding(
              padding: EdgeInsets.fromLTRB(14, 4, 14, 8),
              child: Text("Suggested",
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
            ),

          // Results
          Expanded(
            child: _query.isEmpty
                ? _SuggestedUsers(me: me)
                : _SearchResults(me: me, query: _query),
          ),
        ],
      ),
    );
  }
}

class _SuggestedUsers extends StatelessWidget {
  final String me;
  const _SuggestedUsers({required this.me});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection("dms")
          .where("members", arrayContains: me)
          .orderBy("lastAt", descending: true)
          .limit(10)
          .snapshots(),
      builder: (_, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
              child: Text("No suggestions yet",
                  style: TextStyle(color: Colors.white38)));
        }
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final d = docs[i].data();
            final members = List<String>.from(d["members"] ?? []);
            final otherId =
                members.firstWhere((m) => m != me, orElse: () => me);
            final names = Map<String, dynamic>.from(d["memberNames"] ?? {});
            final photos = Map<String, dynamic>.from(d["memberPhotos"] ?? {});
            final name = names[otherId] as String? ?? "rebel";
            final photo = photos[otherId] as String?;
            return _UserTile(
              name: name,
              photo: photo,
              uid: otherId,
              dmId: docs[i].id,
              me: me,
            );
          },
        );
      },
    );
  }
}

class _SearchResults extends StatelessWidget {
  final String me, query;
  const _SearchResults({required this.me, required this.query});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection("users")
          .where("username", isGreaterThanOrEqualTo: query)
          .where("username", isLessThanOrEqualTo: "$query\uf8ff")
          .limit(20)
          .snapshots(),
      builder: (_, snap) {
        final docs = (snap.data?.docs ?? []).where((d) => d.id != me).toList();
        if (docs.isEmpty) {
          return const Center(
              child: Text("No rebels found",
                  style: TextStyle(color: Colors.white38)));
        }
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final d = docs[i].data();
            final uid = docs[i].id;
            final name = d["username"] as String? ?? "rebel";
            final photo = d["photoUrl"] as String?;
            final ids = [me, uid]..sort();
            final dmId = "${ids[0]}_${ids[1]}";
            return _UserTile(
                name: name, photo: photo, uid: uid, dmId: dmId, me: me);
          },
        );
      },
    );
  }
}

class _UserTile extends StatelessWidget {
  final String name, uid, dmId, me;
  final String? photo;
  const _UserTile({
    required this.name,
    required this.photo,
    required this.uid,
    required this.dmId,
    required this.me,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      leading: Container(
        width: 52,
        height: 52,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(colors: [
            kRebel.withValues(alpha: 0.5),
            kGold.withValues(alpha: 0.5),
          ]),
        ),
        child: photo != null && photo!.isNotEmpty
            ? ClipOval(child: Image.network(photo!, fit: BoxFit.cover))
            : const Center(child: Text("🌙", style: TextStyle(fontSize: 20))),
      ),
      title: Text(name,
          style: const TextStyle(
              color: Colors.white, fontWeight: FontWeight.w600, fontSize: 15)),
      subtitle: Text("@$name",
          style: const TextStyle(color: Colors.white38, fontSize: 12)),
      trailing: const Icon(Icons.close, color: Colors.white24, size: 18),
      onTap: () async {
        final meUser = FirebaseAuth.instance.currentUser!;
        final dmRef = FirebaseFirestore.instance.collection("dms").doc(dmId);
        await FirebaseFirestore.instance.runTransaction((txn) async {
          final snap = await txn.get(dmRef);
          if (!snap.exists) {
            txn.set(dmRef, {
              "members": [me, uid],
              "memberNames": {me: meUser.displayName ?? "rebel", uid: name},
              "memberPhotos": {me: meUser.photoURL ?? "", uid: photo ?? ""},
              "lastMessage": "",
              "lastAt": FieldValue.serverTimestamp(),
            });
          }
        });
        if (!context.mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => ChatRoomPage(
              chatId: dmId,
              isGroup: false,
              title: "@$name",
              bgImageUrl: "",
              otherUserId: uid,
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  ANIMATED MOON TRIGGER
// ═══════════════════════════════════════════════════════════
class _ChatMoonTrigger extends StatefulWidget {
  final VoidCallback onTap;
  const _ChatMoonTrigger({required this.onTap});
  @override
  State<_ChatMoonTrigger> createState() => _ChatMoonTriggerState();
}

class _ChatMoonTriggerState extends State<_ChatMoonTrigger>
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

class _ChatSidePanel extends StatelessWidget {
  final String myUid;
  const _ChatSidePanel({required this.myUid});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [kSurface, kDeep],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: kGold.withValues(alpha: 0.2)),
      ),
      padding: EdgeInsets.fromLTRB(
          22, 22, 22, MediaQuery.of(context).padding.bottom + 36),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        // Handle bar
        Container(
          width: 38,
          height: 3,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 20),
        const Text('CHAT SETTINGS',
            style:
                TextStyle(color: kGoldLight, fontSize: 10, letterSpacing: 4.5)),
        const SizedBox(height: 18),
        _panelSection(
          icon: '👥',
          title: 'New Group',
          subtitle: 'Chat with several friends at once',
          color: kRebelLight,
          onTap: () {
            Navigator.pop(context);
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateGroupPage()),
            );
          },
        ),
        const SizedBox(height: 8),
        // ── Friends ──
        _panelSection(
          icon: '🌙',
          title: 'Friends',
          subtitle: 'Rebels you follow back',
          color: kGoldLight,
          onTap: () {
            Navigator.pop(context);
            showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              isScrollControlled: true,
              builder: (_) => _FriendsSheet(myUid: myUid),
            );
          },
        ),
        const SizedBox(height: 8),

        // ── Blocked ──
        _panelSection(
          icon: '🚫',
          title: 'Blocked Rebels',
          subtitle: 'Manage who you\'ve blocked',
          color: kRebelLight,
          onTap: () {
            Navigator.pop(context);
            showModalBottomSheet(
              context: context,
              backgroundColor: Colors.transparent,
              isScrollControlled: true,
              builder: (_) => _BlockedSheet(myUid: myUid),
            );
          },
        ),
        const SizedBox(height: 8),

        // ── Message Settings ──
        _panelSection(
          icon: '⚙️',
          title: 'Message Settings',
          subtitle: 'Notifications, privacy & more',
          color: Colors.white70,
          onTap: () => Navigator.pop(context),
        ),
      ]),
    );
  }

  Widget _panelSection({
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
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: TextStyle(
                            color: color,
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 11)),
                  ]),
            ),
            Text('›',
                style: TextStyle(
                    color: color.withValues(alpha: 0.4), fontSize: 20)),
          ]),
        ),
      );
}

// ═══════════════════════════════════════════════════════════
//  FRIENDS SHEET
// ═══════════════════════════════════════════════════════════
class _FriendsSheet extends StatelessWidget {
  final String myUid;
  const _FriendsSheet({required this.myUid});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: kDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: kGold.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        const SizedBox(height: 16),
        Container(
          width: 38,
          height: 3,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 16),
        const Text('🌙  FRIENDS',
            style:
                TextStyle(color: kGoldLight, fontSize: 10, letterSpacing: 4)),
        const SizedBox(height: 12),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('follows')
                .where('followerId', isEqualTo: myUid)
                .snapshots(),
            builder: (_, followSnap) {
              final followingIds = (followSnap.data?.docs ?? [])
                  .map((d) => d['followingId'] as String)
                  .toList();
              if (followingIds.isEmpty) {
                return const Center(
                  child: Text('No friends yet — follow some rebels!',
                      style: TextStyle(color: Colors.white38)),
                );
              }
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('follows')
                    .where('followingId', isEqualTo: myUid)
                    .snapshots(),
                builder: (_, followerSnap) {
                  final followerIds = (followerSnap.data?.docs ?? [])
                      .map((d) => d['followerId'] as String)
                      .toSet();
                  // mutual = people I follow who also follow me
                  final mutualIds = followingIds
                      .where((id) => followerIds.contains(id))
                      .toList();
                  if (mutualIds.isEmpty) {
                    return const Center(
                      child: Text('No mutual follows yet~',
                          style: TextStyle(color: Colors.white38)),
                    );
                  }
                  return ListView.builder(
                    padding: const EdgeInsets.only(bottom: 40),
                    itemCount: mutualIds.length,
                    itemBuilder: (_, i) =>
                        _FriendTile(uid: mutualIds[i], myUid: myUid),
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _FriendTile extends StatelessWidget {
  final String uid, myUid;
  const _FriendTile({required this.uid, required this.myUid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (_, snap) {
        final d = snap.data?.data() ?? {};
        final name = d['username'] as String? ?? 'rebel';
        final photo = d['photoUrl'] as String?;
        final isOnline = d['isOnline'] as bool? ?? false;
        return ListTile(
          leading: Stack(children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [
                  kRebel.withValues(alpha: 0.5),
                  kGold.withValues(alpha: 0.5),
                ]),
              ),
              child: photo != null && photo.isNotEmpty
                  ? ClipOval(child: Image.network(photo, fit: BoxFit.cover))
                  : const Center(
                      child: Text('🌙', style: TextStyle(fontSize: 18))),
            ),
            Positioned(
              bottom: 0,
              right: 0,
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isOnline ? const Color(0xFF86EFAC) : Colors.white24,
                  border: Border.all(color: kDeep, width: 1.5),
                ),
              ),
            ),
          ]),
          title: Text('@$name',
              style: const TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w700)),
          subtitle: Text(isOnline ? 'Online' : 'Offline',
              style: TextStyle(
                  color: isOnline ? const Color(0xFF86EFAC) : Colors.white38,
                  fontSize: 11)),
          trailing: GestureDetector(
            onTap: () {
              final ids = [myUid, uid]..sort();
              final dmId = '${ids[0]}_${ids[1]}';
              Navigator.pop(context);
              Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatRoomPage(
                      chatId: dmId,
                      isGroup: false,
                      title: '@$name',
                      bgImageUrl: '',
                      otherUserId: uid,
                    ),
                  ));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: kGold.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: kGold.withValues(alpha: 0.3)),
              ),
              child: const Text('DM',
                  style: TextStyle(
                      color: kGoldLight,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  BLOCKED SHEET
// ═══════════════════════════════════════════════════════════
class _BlockedSheet extends StatelessWidget {
  final String myUid;
  const _BlockedSheet({required this.myUid});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: BoxDecoration(
        color: kDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: kRebel.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        const SizedBox(height: 16),
        Container(
          width: 38,
          height: 3,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(height: 16),
        const Text('🚫  BLOCKED',
            style:
                TextStyle(color: kRebelLight, fontSize: 10, letterSpacing: 4)),
        const SizedBox(height: 12),
        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('blocks')
                .where('blockerId', isEqualTo: myUid)
                .snapshots(),
            builder: (_, snap) {
              final docs = snap.data?.docs ?? [];
              if (docs.isEmpty) {
                return const Center(
                  child: Text('No blocked rebels 🌙',
                      style: TextStyle(color: Colors.white38)),
                );
              }
              return ListView.builder(
                padding: const EdgeInsets.only(bottom: 40),
                itemCount: docs.length,
                itemBuilder: (_, i) {
                  final blockedId =
                      docs[i].data()['blockedId'] as String? ?? '';
                  return _BlockedTile(
                    blockedId: blockedId,
                    blockDocId: docs[i].id,
                  );
                },
              );
            },
          ),
        ),
      ]),
    );
  }
}

class _BlockedTile extends StatelessWidget {
  final String blockedId, blockDocId;
  const _BlockedTile({required this.blockedId, required this.blockDocId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(blockedId)
          .snapshots(),
      builder: (_, snap) {
        final d = snap.data?.data() ?? {};
        final name = d['username'] as String? ?? 'rebel';
        final photo = d['photoUrl'] as String?;
        return ListTile(
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.06),
            ),
            child: photo != null && photo.isNotEmpty
                ? ClipOval(
                    child: ColorFiltered(
                      colorFilter: const ColorFilter.matrix([
                        0.2126,
                        0.7152,
                        0.0722,
                        0,
                        0,
                        0.2126,
                        0.7152,
                        0.0722,
                        0,
                        0,
                        0.2126,
                        0.7152,
                        0.0722,
                        0,
                        0,
                        0,
                        0,
                        0,
                        1,
                        0,
                      ]),
                      child: Image.network(photo, fit: BoxFit.cover),
                    ),
                  )
                : const Center(
                    child: Text('🚫', style: TextStyle(fontSize: 18))),
          ),
          title: Text('@$name',
              style: const TextStyle(
                  color: Colors.white54, fontWeight: FontWeight.w700)),
          subtitle: const Text('Blocked',
              style: TextStyle(color: Colors.white24, fontSize: 11)),
          trailing: GestureDetector(
            onTap: () async {
              await FirebaseFirestore.instance
                  .collection('blocks')
                  .doc(blockDocId)
                  .delete();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.05),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white12),
              ),
              child: const Text('Unblock',
                  style: TextStyle(
                      color: Colors.white38,
                      fontSize: 11,
                      fontWeight: FontWeight.w700)),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  CHAT SEARCH DELEGATE
// ═══════════════════════════════════════════════════════════
class _ChatSearchDelegate extends SearchDelegate<String> {
  @override
  String get searchFieldLabel => "Search conversations...";

  @override
  ThemeData appBarTheme(BuildContext context) => Theme.of(context).copyWith(
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0E0B1E)),
        inputDecorationTheme: const InputDecorationTheme(
          border: InputBorder.none,
          hintStyle: TextStyle(color: Colors.white38),
        ),
      );

  @override
  List<Widget> buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white54),
            onPressed: () => query = "",
          ),
      ];

  @override
  Widget buildLeading(BuildContext context) => IconButton(
        icon: const Icon(Icons.arrow_back_ios, color: Colors.white54, size: 16),
        onPressed: () => close(context, ""),
      );

  @override
  Widget buildResults(BuildContext context) => _buildList(context);

  @override
  Widget buildSuggestions(BuildContext context) => _buildList(context);

  Widget _buildList(BuildContext context) {
    if (query.isEmpty) return Container(color: const Color(0xFF0E0B1E));
    final me = FirebaseAuth.instance.currentUser?.uid ?? "";
    final q = query.trim().toLowerCase();

    return Container(
      color: const Color(0xFF0E0B1E),
      child: ListView(
        children: [
          // ── DMs ──
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection("dms")
                .where("members", arrayContains: me)
                .snapshots(),
            builder: (_, snap) {
              final docs = (snap.data?.docs ?? []).where((doc) {
                final names =
                    Map<String, dynamic>.from(doc.data()["memberNames"] ?? {});
                return names.values
                    .any((n) => n.toString().toLowerCase().contains(q));
              }).toList();
              if (docs.isEmpty) return const SizedBox.shrink();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.fromLTRB(14, 12, 14, 6),
                    child: Text("DIRECT MESSAGES",
                        style: TextStyle(
                            color: Colors.white38,
                            fontSize: 9,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w700)),
                  ),
                  ...docs.map((doc) {
                    final d = doc.data();
                    final members = List<String>.from(d["members"] ?? []);
                    final otherId =
                        members.firstWhere((m) => m != me, orElse: () => me);
                    final names =
                        Map<String, dynamic>.from(d["memberNames"] ?? {});
                    final photos =
                        Map<String, dynamic>.from(d["memberPhotos"] ?? {});
                    final name = names[otherId] as String? ?? "rebel";
                    final photo = photos[otherId] as String?;
                    return ListTile(
                      leading: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: [
                            kRebel.withValues(alpha: 0.5),
                            kGold.withValues(alpha: 0.5),
                          ]),
                        ),
                        child: photo != null && photo.isNotEmpty
                            ? ClipOval(
                                child: Image.network(photo, fit: BoxFit.cover))
                            : const Center(
                                child:
                                    Text("🌙", style: TextStyle(fontSize: 18))),
                      ),
                      title: Text("@$name",
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700)),
                      subtitle: Text(d["lastMessage"] as String? ?? "",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Colors.white38, fontSize: 12)),
                      onTap: () {
                        close(context, "");
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ChatRoomPage(
                              chatId: doc.id,
                              isGroup: false,
                              title: "@$name",
                              bgImageUrl: d["bgImageUrl"] as String? ?? "",
                              otherUserId: otherId,
                            ),
                          ),
                        );
                      },
                    );
                  }),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  PEOPLE & REQUESTS PAGE
//  Top: search bar to find users
//  Below: message requests
// ═══════════════════════════════════════════════════════════
class PeopleAndRequestsPage extends StatefulWidget {
  final String myUid;
  const PeopleAndRequestsPage({required this.myUid, super.key});
  @override
  State<PeopleAndRequestsPage> createState() => _PeopleAndRequestsPageState();
}

class _PeopleAndRequestsPageState extends State<PeopleAndRequestsPage> {
  final _ctrl = TextEditingController();
  String _query = "";

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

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
        title: const Text(
          "People & Requests",
          style: TextStyle(color: kGoldLight, fontWeight: FontWeight.w700),
        ),
      ),
      body: Column(
        children: [
          // ── Search bar ──
          Container(
            margin: const EdgeInsets.fromLTRB(14, 12, 14, 0),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(children: [
              const Icon(Icons.search, color: Colors.white38, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _ctrl,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: const InputDecoration(
                    hintText: "Search for a rebel...",
                    hintStyle: TextStyle(color: Colors.white24),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: EdgeInsets.zero,
                  ),
                  onChanged: (v) => setState(() => _query = v.trim()),
                ),
              ),
              if (_query.isNotEmpty)
                GestureDetector(
                  onTap: () {
                    _ctrl.clear();
                    setState(() => _query = "");
                  },
                  child:
                      const Icon(Icons.close, color: Colors.white38, size: 16),
                ),
            ]),
          ),

          const SizedBox(height: 8),

          // ── Results or Requests ──
          Expanded(
            child: _query.isNotEmpty
                ? _PeopleSearchResults(me: widget.myUid, query: _query)
                : _RequestsBody(myUid: widget.myUid),
          ),
        ],
      ),
    );
  }
}

// Reuses the same search logic as NewMessagePage's _SearchResults
// but navigates differently (no replacement, just push)
class _PeopleSearchResults extends StatelessWidget {
  final String me, query;
  const _PeopleSearchResults({required this.me, required this.query});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection("users")
          .where("username", isGreaterThanOrEqualTo: query)
          .where("username", isLessThanOrEqualTo: "$query\uf8ff")
          .limit(20)
          .snapshots(),
      builder: (_, snap) {
        final docs = (snap.data?.docs ?? []).where((d) => d.id != me).toList();
        if (docs.isEmpty) {
          return const Center(
            child: Text("No rebels found",
                style: TextStyle(color: Colors.white38)),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.only(top: 8, bottom: 80),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final d = docs[i].data();
            final uid = docs[i].id;
            final name = d["username"] as String? ?? "rebel";
            final photo = d["photoUrl"] as String?;
            final ids = [me, uid]..sort();
            final dmId = "${ids[0]}_${ids[1]}";
            return _UserTile(
              name: name,
              photo: photo,
              uid: uid,
              dmId: dmId,
              me: me,
            );
          },
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  GROUP TILE
// ═══════════════════════════════════════════════════════════
class _GroupTile extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final String myUid;
  const _GroupTile({required this.doc, required this.myUid});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final name = d["groupName"] as String? ?? "Group chat";
    final photo = d["groupPhoto"] as String?;
    final lastText = d["lastMessage"] as String? ?? "";
    final lastSender = d["lastSenderName"] as String? ?? "";
    final last = lastText.isEmpty
        ? ""
        : (lastSender.isEmpty ? lastText : "$lastSender: $lastText");
    final unread = (d["unread_$myUid"] as int?) ?? 0;
    final bgUrl = d["bgImageUrl"] as String?;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatRoomPage(
            chatId: doc.id,
            isGroup: true,
            title: name,
            bgImageUrl: bgUrl ?? "",
            otherUserId: "",
          ),
        ),
      ),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Stack(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(colors: [
                  kRebel.withValues(alpha: 0.5),
                  kGold.withValues(alpha: 0.5),
                ]),
              ),
              child: (photo != null && photo.isNotEmpty)
                  ? ClipOval(child: Image.network(photo, fit: BoxFit.cover))
                  : const Center(
                      child: Icon(Icons.groups_rounded,
                          color: Colors.white70, size: 24)),
            ),
            if (unread > 0)
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 15,
                  height: 15,
                  decoration:
                      const BoxDecoration(shape: BoxShape.circle, color: kGold),
                  child: Center(
                      child: Text("$unread",
                          style: const TextStyle(
                              color: kNight,
                              fontSize: 8,
                              fontWeight: FontWeight.bold))),
                ),
              ),
          ]),
          const SizedBox(width: 12),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: unread > 0 ? FontWeight.w700 : FontWeight.w500,
                    fontSize: 14,
                  )),
              const SizedBox(height: 3),
              Text(last,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: unread > 0 ? Colors.white60 : Colors.white30,
                      fontSize: 12)),
            ]),
          ),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  CREATE GROUP PAGE  (pick from mutual follows)
// ═══════════════════════════════════════════════════════════
class CreateGroupPage extends StatefulWidget {
  const CreateGroupPage({super.key});
  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final _nameCtrl = TextEditingController();
  final Map<String, Map<String, dynamic>> _friends = {}; // uid -> user data
  final Set<String> _selected = {};
  bool _loading = true;
  bool _creating = false;

  @override
  void initState() {
    super.initState();
    _loadFriends();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadFriends() async {
    final me = FirebaseAuth.instance.currentUser!.uid;
    final db = FirebaseFirestore.instance;
    final results = await Future.wait([
      db.collection('follows').where('followerId', isEqualTo: me).get(),
      db.collection('follows').where('followingId', isEqualTo: me).get(),
    ]);
    final following =
        results[0].docs.map((d) => d['followingId'] as String).toSet();
    final followers =
        results[1].docs.map((d) => d['followerId'] as String).toSet();
    final mutual = following.intersection(followers);

    final users = await Future.wait(
        mutual.map((uid) => db.collection('users').doc(uid).get()));
    for (final u in users) {
      if (u.exists) _friends[u.id] = u.data() ?? {};
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _create() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty || _selected.length < 2) return;
    setState(() => _creating = true);

    final me = FirebaseAuth.instance.currentUser!;
    final members = [me.uid, ..._selected];
    final memberNames = <String, String>{me.uid: me.displayName ?? "rebel"};
    final memberPhotos = <String, String>{me.uid: me.photoURL ?? ""};
    for (final uid in _selected) {
      memberNames[uid] = _friends[uid]?['username'] as String? ?? "rebel";
      memberPhotos[uid] = _friends[uid]?['photoUrl'] as String? ?? "";
    }

    final ref = await FirebaseFirestore.instance.collection("groups").add({
      "type": "group",
      "groupName": name,
      "members": members,
      "memberNames": memberNames,
      "memberPhotos": memberPhotos,
      "ownerId": me.uid,
      "createdBy": me.uid,
      "lastMessage": "",
      "lastAt": FieldValue.serverTimestamp(),
      "createdAt": FieldValue.serverTimestamp(),
    });

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => ChatRoomPage(
          chatId: ref.id,
          isGroup: true,
          title: name,
          bgImageUrl: "",
          otherUserId: "",
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canCreate =
        _nameCtrl.text.trim().isNotEmpty && _selected.length >= 2 && !_creating;
    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white54),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("New Group",
            style: TextStyle(color: kGoldLight, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: canCreate ? _create : null,
              style: TextButton.styleFrom(
                backgroundColor: canCreate ? kGold : Colors.white12,
                foregroundColor: kNight,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              ),
              child: _creating
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: kNight, strokeWidth: 2))
                  : const Text("Create",
                      style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 6),
          child: TextField(
            controller: _nameCtrl,
            maxLength: 30,
            style: const TextStyle(color: Colors.white),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: "Group name",
              counterText: "",
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.3)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: kGold.withValues(alpha: 0.2))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: kGold)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "PICK AT LEAST 2 FRIENDS  ·  ${_selected.length} selected",
              style: const TextStyle(
                  color: Colors.white38, fontSize: 9, letterSpacing: 2),
            ),
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator(color: kGold))
              : _friends.isEmpty
                  ? const Center(
                      child: Text("No mutual follows yet~",
                          style: TextStyle(color: Colors.white38)))
                  : ListView(
                      children: _friends.entries.map((e) {
                        final name = e.value['username'] as String? ?? 'rebel';
                        final photo = e.value['photoUrl'] as String?;
                        final picked = _selected.contains(e.key);
                        return ListTile(
                          onTap: () => setState(() {
                            picked
                                ? _selected.remove(e.key)
                                : _selected.add(e.key);
                          }),
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(colors: [
                                kRebel.withValues(alpha: 0.5),
                                kGold.withValues(alpha: 0.5),
                              ]),
                            ),
                            child: photo != null && photo.isNotEmpty
                                ? ClipOval(
                                    child:
                                        Image.network(photo, fit: BoxFit.cover))
                                : const Center(
                                    child: Text("🌙",
                                        style: TextStyle(fontSize: 18))),
                          ),
                          title: Text("@$name",
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700)),
                          trailing: Icon(
                            picked
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            color: picked ? kGold : Colors.white24,
                          ),
                        );
                      }).toList(),
                    ),
        ),
      ]),
    );
  }
}
