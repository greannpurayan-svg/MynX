import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../constants.dart';
import '../helpers/notification_helpers.dart';
import '../helpers/image_helpers.dart';
import '../widgets/oc_avatar_switcher.dart';

// ─────────────────────────────────────────────
//  CHAT ROOM  — real-time messages
// ─────────────────────────────────────────────
class ChatRoomPage extends StatefulWidget {
  final String chatId, title, otherUserId, bgImageUrl;
  final bool isGroup;
  final bool readOnly;
  const ChatRoomPage({
    required this.chatId,
    required this.isGroup,
    required this.title,
    required this.otherUserId,
    this.bgImageUrl = "",
    this.readOnly = false,
    super.key,
  });
  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final _ctrl = TextEditingController();
  final _scroll = ScrollController();
  String? _bgUrl;
  String? _activeOcImageUrl;

  String get _collection => widget.isGroup ? "groups" : "dms";

  bool get _isPortalChannel => widget.chatId.startsWith('portals/');

  DocumentReference get _chatDocRef => _isPortalChannel
      ? FirebaseFirestore.instance.doc(widget.chatId)
      : FirebaseFirestore.instance.collection(_collection).doc(widget.chatId);

  CollectionReference get _messagesRef => _chatDocRef.collection('messages');

  bool _showRpTools = false;

  @override
  void initState() {
    super.initState();
    _bgUrl = widget.bgImageUrl.isNotEmpty ? widget.bgImageUrl : null;
    _activeOcImageUrl = FirebaseAuth.instance.currentUser?.photoURL;
    _clearUnread();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.jumpTo(_scroll.position.maxScrollExtent);
      }
    });
  }

  @override
  void dispose() {
    _setOnline(false);
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _setOnline(bool online) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {'isOnline': online, 'lastSeenAt': FieldValue.serverTimestamp()});
  }

  Future<void> _clearUnread() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    // For portal channels the unread key on the portal doc is
    // unread_{uid}_{channelId}. For DMs/groups it is unread_{uid}.
    if (_isPortalChannel) {
      // chatId for portal channels is the channelId passed in directly.
      // The portal doc is one level up — we need the portalId.
      // portalId is extracted from the chatId passed as widget.chatId
      // but since _PortalChatRoom passes only channelId we store portalId
      // separately. For now clear both key formats safely with a try/catch.
      try {
        await _chatDocRef.update({"unread_${user.uid}": 0});
      } catch (_) {}
    } else {
      await _chatDocRef.update({"unread_${user.uid}": 0});
    }
  }

  Future<void> _send() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    final user = FirebaseAuth.instance.currentUser!;

    // Rate limit: 1 second between messages
    final userDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();
    final lastMessageAt = userDoc.data()?["lastMessageAt"] as int? ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - lastMessageAt < 1000) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text("Easy there, little mynx 🌙"),
          backgroundColor: kRebel.withValues(alpha: 0.8),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      return;
    }

    await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .update({"lastMessageAt": now});
    _ctrl.clear();
    final msgRef = _messagesRef.doc();
    final batch = FirebaseFirestore.instance.batch();
    batch.set(msgRef, {
      "text": text,
      "senderId": user.uid,
      "senderName": user.displayName ?? "rebel",
      "senderPhoto": _activeOcImageUrl ?? user.photoURL,
      "createdAt": FieldValue.serverTimestamp(),
    });
    final chatRef = _chatDocRef;
    final updates = {
      "lastMessage": text,
      "lastSenderName": user.displayName ?? "rebel",
      "lastAt": FieldValue.serverTimestamp(),
      "lastMessageAt": FieldValue.serverTimestamp(),
    };
    if (!widget.isGroup && widget.otherUserId.isNotEmpty) {
      updates["unread_${widget.otherUserId}"] = FieldValue.increment(1);
    } else if (widget.isGroup) {
      final chatSnap = await chatRef.get();
      final members = List<String>.from(
          (chatSnap.data() as Map<String, dynamic>?)?['members'] ?? []);
      for (final member in members) {
        if (member != user.uid) {
          updates["unread_$member"] = FieldValue.increment(1);
        }
      }
    }
    batch.update(chatRef, updates);
    await batch.commit();
    // Notify the other person
    if (!widget.isGroup && widget.otherUserId.isNotEmpty) {
      final user = FirebaseAuth.instance.currentUser!;
      await sendNotification(
        toUid: widget.otherUserId,
        type: "new_message",
        fromUid: user.uid,
        fromUsername: user.displayName ?? "rebel",
        fromPhotoUrl: user.photoURL ?? "",
        body: "sent you a message 💬",
        postId: widget.chatId,
      );
    }
    await Future.delayed(const Duration(milliseconds: 100));
    if (_scroll.hasClients) {
      _scroll.animateTo(_scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
    }
  }

  void _onTyping() {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || widget.isGroup) return;
    FirebaseFirestore.instance
        .collection('dms')
        .doc(widget.chatId)
        .update({'typing_${user.uid}': true});
    Future.delayed(const Duration(seconds: 3), () {
      FirebaseFirestore.instance
          .collection('dms')
          .doc(widget.chatId)
          .update({'typing_${user.uid}': false});
    });
  }

  Future<void> _changeBg() async {
    final f = await pickImage();
    if (f == null) return;
    final url = await uploadImage(f,
        "$_collection/${widget.chatId}/bg_${DateTime.now().millisecondsSinceEpoch}.jpg");
    if (url == null) return;
    await FirebaseFirestore.instance
        .collection(_collection)
        .doc(widget.chatId)
        .update({"bgImageUrl": url});
    setState(() => _bgUrl = url);
  }

  void _showMoreMenu(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!;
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
              width: 38,
              height: 3,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 20),

          // ── Report User ──
          if (!widget.isGroup && widget.otherUserId.isNotEmpty)
            _menuTile(
              icon: Icons.flag_outlined,
              color: kGold,
              label: "Report User",
              subtitle: "Flag this rebel for review",
              onTap: () async {
                Navigator.pop(context);
                await _showReportSheet(context);
              },
            ),
          const SizedBox(height: 10),

          // ── Block User ──
          if (!widget.isGroup && widget.otherUserId.isNotEmpty)
            _menuTile(
              icon: Icons.block,
              color: Colors.redAccent,
              label: "Block User",
              subtitle: "They won't be able to reach you",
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
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text("Block ${widget.title}?",
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        const Text("You won't see each other's content.",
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
                                              .withValues(alpha: 0.1)),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(30))),
                                  child: const Text("Cancel"))),
                          const SizedBox(width: 12),
                          Expanded(
                              child: ElevatedButton(
                                  onPressed: () => Navigator.pop(context, true),
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          Colors.red.withValues(alpha: 0.8),
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(30))),
                                  child: const Text("Block"))),
                        ]),
                      ]),
                    ),
                  ),
                );
                if (confirm == true) {
                  await FirebaseFirestore.instance
                      .collection("blocks")
                      .doc("${me.uid}_${widget.otherUserId}")
                      .set({
                    "blockerId": me.uid,
                    "blockedId": widget.otherUserId,
                    "createdAt": FieldValue.serverTimestamp(),
                  });
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
          const SizedBox(height: 10),
          if (widget.isGroup)
            _menuTile(
              icon: Icons.logout,
              color: Colors.redAccent,
              label: "Leave Group",
              subtitle: "You won't get messages from this group",
              onTap: () async {
                Navigator.pop(context);
                await FirebaseFirestore.instance
                    .collection("groups")
                    .doc(widget.chatId)
                    .update({
                  "members": FieldValue.arrayRemove([me.uid])
                });
                if (context.mounted) Navigator.pop(context);
              },
            ),
          // ── Delete Chat ──
          _menuTile(
            icon: Icons.delete_outline,
            color: Colors.redAccent,
            label: "Delete Chat",
            subtitle: "Remove this conversation for you",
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
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text("Delete this chat?",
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
                                        color: Colors.white
                                            .withValues(alpha: 0.1)),
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(30))),
                                child: const Text("Cancel"))),
                        const SizedBox(width: 12),
                        Expanded(
                            child: ElevatedButton(
                                onPressed: () => Navigator.pop(context, true),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor:
                                        Colors.red.withValues(alpha: 0.8),
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(30))),
                                child: const Text("Delete"))),
                      ]),
                    ]),
                  ),
                ),
              );
              if (confirm == true) {
                // Delete all messages then the chat doc
                final msgSnap = await FirebaseFirestore.instance
                    .collection(_collection)
                    .doc(widget.chatId)
                    .collection("messages")
                    .get();
                final batch = FirebaseFirestore.instance.batch();
                for (final doc in msgSnap.docs) {
                  batch.delete(doc.reference);
                }
                await batch.commit();
                if (context.mounted) Navigator.pop(context);
              }
            },
          ),
        ]),
      ),
    );
  }

  Future<void> _showReportSheet(BuildContext context) async {
    final reasons = [
      "Inappropriate content",
      "Harassment or hate",
      "Spam or misleading",
      "Underage content",
      "Other",
    ];
    String? selected;
    final me = FirebaseAuth.instance.currentUser!;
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
            const Text("🚩 Report User",
                style: TextStyle(
                    color: kGoldLight,
                    fontSize: 15,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text("Why are you reporting this rebel?",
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
                      await FirebaseFirestore.instance
                          .collection("reports")
                          .add({
                        "type": "user",
                        "targetId": widget.otherUserId,
                        "reason": selected,
                        "reportedBy": me.uid,
                        "reportedAt": FieldValue.serverTimestamp(),
                      });
                      if (ctx.mounted) Navigator.pop(ctx);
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

  Widget _menuTile({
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
  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser?.uid ?? "";
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        titleSpacing: 0,
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_ios, size: 16, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
          padding: EdgeInsets.zero,
        ),
        title: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: widget.otherUserId.isNotEmpty
              ? FirebaseFirestore.instance
                  .collection('users')
                  .doc(widget.otherUserId)
                  .snapshots()
              : null,
          builder: (_, snap) {
            final photoUrl = snap.data?.data()?["photoUrl"] as String?;
            return GestureDetector(
              onTap: widget.otherUserId.isNotEmpty
                  ? () => Navigator.pushNamed(
                        context,
                        '/profile',
                        arguments: widget.otherUserId,
                      )
                  : null,
              child: Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [
                      kRebel.withValues(alpha: 0.5),
                      kGold.withValues(alpha: 0.5),
                    ]),
                    border: Border.all(color: kGold.withValues(alpha: 0.4)),
                  ),
                  child: photoUrl != null && photoUrl.isNotEmpty
                      ? ClipOval(
                          child: Image.network(photoUrl, fit: BoxFit.cover))
                      : const Center(
                          child: Text("🌙", style: TextStyle(fontSize: 14))),
                ),
                Text(widget.title,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700)),
              ]),
            );
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.wallpaper, color: Colors.white38),
            tooltip: "Change background",
            onPressed: _changeBg,
          ),
          IconButton(
            icon: const Icon(Icons.more_vert, color: Colors.white38),
            onPressed: () => _showMoreMenu(context),
          ),
        ],
      ),
      body: Stack(children: [
        if (_bgUrl != null)
          Positioned.fill(
            child: Stack(children: [
              Image.network(_bgUrl!,
                  fit: BoxFit.cover,
                  width: double.infinity,
                  height: double.infinity),
              Container(color: Colors.black.withValues(alpha: 0.6)),
            ]),
          )
        else
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF0A0515), kNight, Color(0xFF050308)],
              ),
            ),
          ),
        Column(children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: (_messagesRef as Query<Map<String, dynamic>>)
                  .orderBy("createdAt")
                  .snapshots(),
              builder: (_, snap) {
                final docs = snap.data?.docs ?? [];
                return ListView.builder(
                  controller: _scroll,
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final d = docs[i].data();
                    final isMe = d["senderId"] == me;
                    final isSystem = d["isSystem"] == true;
                    if (isSystem) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Center(
                            child: Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 20),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                    color: kGold.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                        color: kGold.withValues(alpha: 0.25))),
                                child: Text(d["text"] ?? "",
                                    style: const TextStyle(
                                        color: kGoldLight, fontSize: 12),
                                    textAlign: TextAlign.center))),
                      );
                    }
                    return _MsgBubble(
                      text: d["text"] ?? "",
                      isMe: isMe,
                      senderName: d["senderName"] ?? "",
                      senderPhoto: d["senderPhoto"],
                      showName: widget.isGroup && !isMe,
                    );
                  },
                );
              },
            ),
          ),
          if (!widget.readOnly)
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
              decoration: BoxDecoration(
                color: kDeep.withValues(alpha: _bgUrl != null ? 0.85 : 1.0),
                border: Border(
                    top: BorderSide(
                        color: Colors.white.withValues(alpha: 0.06))),
              ),
              child: SafeArea(
                top: false,
                bottom: true,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  // RP Tools bar — slides in when dice tapped
                  AnimatedCrossFade(
                    firstChild: const SizedBox.shrink(),
                    secondChild: _RpQuickBar(onResult: (text) async {
                      final user = FirebaseAuth.instance.currentUser!;
                      final msgRef = _messagesRef.doc();
                      final batch = FirebaseFirestore.instance.batch();
                      batch.set(msgRef, {
                        "text": text,
                        "senderId": user.uid,
                        "senderName": user.displayName ?? "rebel",
                        "senderPhoto": _activeOcImageUrl ?? user.photoURL,
                        "isSystem": true,
                        "createdAt": Timestamp.fromDate(DateTime.now()),
                      });
                      final chatRef = _chatDocRef;
                      final updates = {
                        "lastMessage": text,
                        "lastAt": FieldValue.serverTimestamp(),
                        "lastMessageAt": FieldValue.serverTimestamp(),
                      };
                      if (!widget.isGroup && widget.otherUserId.isNotEmpty) {
                        updates["unread_${widget.otherUserId}"] =
                            FieldValue.increment(1);
                      } else if (widget.isGroup) {
                        final chatSnap = await chatRef.get();
                        final members = List<String>.from((chatSnap.data()
                                as Map<String, dynamic>?)?['members'] ??
                            []);
                        for (final member in members) {
                          if (member != user.uid) {
                            updates["unread_$member"] = FieldValue.increment(1);
                          }
                        }
                      }
                      batch.update(chatRef, updates);
                      await batch.commit();
                    }),
                    crossFadeState: _showRpTools
                        ? CrossFadeState.showSecond
                        : CrossFadeState.showFirst,
                    duration: const Duration(milliseconds: 250),
                  ),
                  Row(children: [
                    // OC Avatar button
                    GestureDetector(
                      onLongPress: () {
                        final me = FirebaseAuth.instance.currentUser;
                        if (me != null)
                          Navigator.pushNamed(context, '/profile',
                              arguments: me.uid);
                      },
                      onTap: () async {
                        final chosen = await showOcAvatarSwitcher(context);
                        if (chosen != null && mounted) {
                          setState(() => _activeOcImageUrl = chosen);
                        }
                      },
                      child: Container(
                        width: 36,
                        height: 36,
                        margin: const EdgeInsets.only(right: 6),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _activeOcImageUrl != null
                                ? kGold.withValues(alpha: 0.6)
                                : Colors.white12,
                            width: 1.5,
                          ),
                        ),
                        child: ClipOval(
                          child: _activeOcImageUrl != null
                              ? Image.network(_activeOcImageUrl!,
                                  fit: BoxFit.cover)
                              : Icon(Icons.face_outlined,
                                  color: Colors.white.withValues(alpha: 0.3),
                                  size: 18),
                        ),
                      ),
                    ),
                    // Dice toggle button
                    GestureDetector(
                      onTap: () => setState(() => _showRpTools = !_showRpTools),
                      child: Container(
                          width: 36,
                          height: 36,
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _showRpTools
                                  ? kRebel.withValues(alpha: 0.3)
                                  : Colors.white.withValues(alpha: 0.05),
                              border: Border.all(
                                  color:
                                      _showRpTools ? kRebel : Colors.white12)),
                          child: const Icon(Icons.casino_outlined,
                              color: kRebelLight, size: 16)),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          TextField(
                            controller: _ctrl,
                            maxLength: 1000,
                            style: const TextStyle(
                                color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              hintText: "Say something mischievous...",
                              hintStyle: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.2),
                                  fontSize: 13),
                              filled: true,
                              fillColor: Colors.white.withValues(alpha: 0.05),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 10),
                              counterText: "",
                              enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: BorderSide(
                                      color: kRebel.withValues(alpha: 0.2))),
                              focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(24),
                                  borderSide: const BorderSide(color: kRebel)),
                            ),
                            onChanged: (_) {
                              setState(() {});
                              _onTyping();
                            },
                            onSubmitted: (_) => _send(),
                          ),
                          if (_ctrl.text.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 2, right: 4),
                              child: CharCounter(
                                  current: _ctrl.text.length, max: 1000),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: _send,
                      child: Container(
                          width: 42,
                          height: 42,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            gradient:
                                LinearGradient(colors: [kGold, kGoldLight]),
                          ),
                          child: const Icon(Icons.send_rounded,
                              color: kNight, size: 18)),
                    ),
                  ]),
                ]),
              ),
            ),
        ]),
      ]),
    );
  }
}

class _MsgBubble extends StatelessWidget {
  final String text, senderName;
  final String? senderPhoto;
  final bool isMe, showName;
  const _MsgBubble({
    required this.text,
    required this.isMe,
    required this.senderName,
    this.senderPhoto,
    this.showName = false,
  });

  @override
  Widget build(BuildContext context) {
    final avatar = Container(
      width: 32,
      height: 32,
      margin: EdgeInsets.only(
        right: isMe ? 0 : 6,
        left: isMe ? 6 : 0,
        bottom: 2,
      ),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [
          kRebel.withValues(alpha: 0.5),
          kGold.withValues(alpha: 0.5),
        ]),
      ),
      child: (senderPhoto != null && senderPhoto!.isNotEmpty)
          ? ClipOval(child: Image.network(senderPhoto!, fit: BoxFit.cover))
          : const Center(child: Text("🌙", style: TextStyle(fontSize: 12))),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) avatar,
          Flexible(
            child: Column(
              crossAxisAlignment:
                  isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                if (showName && !isMe)
                  Padding(
                    padding: const EdgeInsets.only(left: 4, bottom: 3),
                    child: Text(senderName,
                        style: const TextStyle(
                            color: kGoldLight,
                            fontSize: 10,
                            fontWeight: FontWeight.w700)),
                  ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.65),
                  decoration: BoxDecoration(
                    gradient: isMe
                        ? const LinearGradient(
                            colors: [kRebel, Color(0xFF6D28D9)])
                        : null,
                    color: isMe ? null : Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: Radius.circular(isMe ? 18 : 4),
                      bottomRight: Radius.circular(isMe ? 4 : 18),
                    ),
                  ),
                  child: Text(text,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 14, height: 1.4)),
                ),
              ],
            ),
          ),
          if (isMe) avatar,
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  RP QUICK BAR
// ═══════════════════════════════════════════════════════════
class _RpQuickBar extends StatefulWidget {
  final Function(String) onResult;
  const _RpQuickBar({required this.onResult});
  @override
  State<_RpQuickBar> createState() => _RpQuickBarState();
}

class _RpQuickBarState extends State<_RpQuickBar> {
  final _rng = Random();

  static const _prompts = [
    "A letter arrives from someone who died three years ago.",
    "Two strangers meet during a storm with no shelter in sight.",
    "Your character discovers they've been lied to their whole life.",
    "A forbidden secret slips out at the worst possible moment.",
    "The villain asks your character for help. Genuinely.",
    "Magic fails at the critical moment.",
    "Someone from the past returns. The timing couldn't be worse.",
  ];
  static const _personalities = [
    "Reckless",
    "Calculating",
    "Gentle",
    "Cold",
    "Charismatic",
    "Paranoid",
    "Loyal",
    "Deceptive"
  ];
  static const _flaws = [
    "Trusts too easily",
    "Lies habitually",
    "Can't ask for help",
    "Holds grudges",
    "Overconfident"
  ];
  static const _motivations = [
    "Revenge",
    "Redemption",
    "Power",
    "Love",
    "Freedom",
    "Knowledge",
    "Survival",
    "Belonging"
  ];

  void _roll(int max, int count) {
    final results = List.generate(count, (_) => _rng.nextInt(max) + 1);
    final total = results.fold(0, (a, b) => a + b);
    widget.onResult(count == 1
        ? "🎲 rolled ${count}d$max → $total"
        : "🎲 rolled ${count}d$max → ${results.join(' + ')} = $total");
  }

  @override
  Widget build(BuildContext context) {
    return Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
        decoration: BoxDecoration(
            color: kDeep,
            border:
                Border(top: BorderSide(color: kRebel.withValues(alpha: 0.2)))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                const Text("Roll:",
                    style: TextStyle(color: Colors.white38, fontSize: 11)),
                const SizedBox(width: 8),
                ...[4, 6, 8, 10, 20]
                    .map((d) => GestureDetector(
                        onTap: () => _roll(d, 1),
                        child: Container(
                            margin: const EdgeInsets.only(right: 6),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                                color: kRebel.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                    color: kRebel.withValues(alpha: 0.3))),
                            child: Text("d$d",
                                style: const TextStyle(
                                    color: kRebelLight,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700)))))
                    .toList(),
              ])),
          const SizedBox(height: 8),
          SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                _rpBtn(
                    "🪙 Coin",
                    () => widget.onResult(
                        "🪙 coin flip → ${_rng.nextBool() ? 'Heads ☀️' : 'Tails 🌙'}")),
                _rpBtn(
                    "✨ Plot Spark",
                    () => widget.onResult(
                        "✨ Plot Spark: \"${_prompts[_rng.nextInt(_prompts.length)]}\"")),
                _rpBtn("🎴 Trait Draw", () {
                  final p = _personalities[_rng.nextInt(_personalities.length)];
                  final f = _flaws[_rng.nextInt(_flaws.length)];
                  final m = _motivations[_rng.nextInt(_motivations.length)];
                  widget.onResult(
                      "🎴 Traits drawn — Personality: $p | Flaw: $f | Drive: $m");
                }),
                _rpBtn("🎲 2d6", () => _roll(6, 2)),
                _rpBtn("🎲 2d20", () => _roll(20, 2)),
              ])),
        ]));
  }

  Widget _rpBtn(String label, VoidCallback onTap) => GestureDetector(
      onTap: onTap,
      child: Container(
          margin: const EdgeInsets.only(right: 8),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
              color: kGold.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kGold.withValues(alpha: 0.3))),
          child: Text(label,
              style: const TextStyle(
                  color: kGoldLight,
                  fontSize: 11,
                  fontWeight: FontWeight.w600))));
}

class CharCounter extends StatelessWidget {
  final int current;
  final int max;
  const CharCounter({required this.current, required this.max});

  @override
  Widget build(BuildContext context) {
    final double pct = current / max;
    final Color color = pct >= 1.0
        ? kCatMischief
        : pct >= 0.85
            ? kCatArt
            : Colors.white24;
    return Text("$current/$max",
        style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: pct >= 0.85 ? FontWeight.w700 : FontWeight.normal,
            letterSpacing: 0.5));
  }
}
