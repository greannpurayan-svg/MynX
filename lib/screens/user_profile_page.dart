import '../constants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../themes.dart';
import '../helpers/follow_helpers.dart';
import '../helpers/block_helpers.dart';
import '../helpers/snack_helpers.dart';
import 'post_card.dart';
import 'chat_room_page.dart';

// ─────────────────────────────────────────────
//  USER PROFILE PAGE
// ─────────────────────────────────────────────
class UserProfilePage extends StatefulWidget {
  final String userId;
  const UserProfilePage({required this.userId, super.key});

  @override
  State<UserProfilePage> createState() => _UserProfilePageState();
}

class _UserProfilePageState extends State<UserProfilePage> {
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection("users")
            .doc(widget.userId)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          final d = snap.data!.data() ?? {};
          final username = d["username"] as String? ?? "rebel";
          final photo = d["photoUrl"] as String?;
          final bio = d["bio"] as String? ?? "";
          return SafeArea(
            child: CustomScrollView(slivers: [
              SliverAppBar(
                backgroundColor: kDeep,
                elevation: 0,
                pinned: true,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back_ios,
                      size: 16, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
                title: Text("@$username",
                    style: const TextStyle(
                        color: kGoldLight, fontWeight: FontWeight.w700)),
                actions: [
                  if (widget.userId !=
                      FirebaseAuth.instance.currentUser?.uid) ...[
                    _FollowButton(userId: widget.userId),
                    IconButton(
                      icon: const Icon(Icons.send_outlined,
                          color: kGoldLight, size: 20),
                      onPressed: () async {
                        final me = FirebaseAuth.instance.currentUser!;
                        final myUid = me.uid;
                        // Find or create DM
                        final existing = await FirebaseFirestore.instance
                            .collection("dms")
                            .where("members", arrayContains: myUid)
                            .get();
                        String? chatId;
                        for (final doc in existing.docs) {
                          final members =
                              List<String>.from(doc["members"] ?? []);
                          if (members.contains(widget.userId)) {
                            chatId = doc.id;
                            break;
                          }
                        }
                        if (chatId == null) {
                          final ref = await FirebaseFirestore.instance
                              .collection("dms")
                              .add({
                            "members": [myUid, widget.userId],
                            "memberNames": {
                              myUid: me.displayName ?? "rebel",
                              widget.userId: username,
                            },
                            "memberPhotos": {
                              myUid: me.photoURL ?? "",
                              widget.userId: photo ?? "",
                            },
                            "lastMessage": "",
                            "lastAt": FieldValue.serverTimestamp(),
                          });
                          chatId = ref.id;
                        }
                        if (!context.mounted) return;
                        Navigator.push(
                            context,
                            MaterialPageRoute(
                                builder: (_) => ChatRoomPage(
                                    chatId: chatId!,
                                    isGroup: false,
                                    title: "@$username",
                                    bgImageUrl: "",
                                    otherUserId: widget.userId)));
                      },
                    ),
                    _BlockButton(userId: widget.userId),
                  ],
                ],
              ),
              SliverToBoxAdapter(
                child: Column(children: [
                  const SizedBox(height: 20),
                  Container(
                    width: 84,
                    height: 84,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [kGold, kRebel]),
                    ),
                    padding: const EdgeInsets.all(2),
                    child: CircleAvatar(
                      backgroundColor: kNight,
                      backgroundImage:
                          photo != null ? NetworkImage(photo) : null,
                      child: photo == null
                          ? Text(
                              username.isNotEmpty
                                  ? username[0].toUpperCase()
                                  : "?",
                              style: const TextStyle(
                                  color: kGoldLight,
                                  fontSize: 28,
                                  fontWeight: FontWeight.w700))
                          : null,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text("@$username",
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                  if (bio.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 40),
                      child: Text(bio,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                              color: Colors.white54, fontSize: 13)),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Container(height: 0.5, color: Colors.white12),
                ]),
              ),
              SliverToBoxAdapter(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection("posts")
                      .where("authorId", isEqualTo: widget.userId)
                      .orderBy("createdAt", descending: true)
                      .snapshots(),
                  builder: (_, s) {
                    final docs = s.data?.docs ?? [];
                    if (docs.isEmpty) {
                      return const Padding(
                        padding: EdgeInsets.all(32),
                        child: Center(
                          child: Text("No posts yet.",
                              style: TextStyle(color: Colors.white38)),
                        ),
                      );
                    }
                    return Column(
                        children: docs
                            .map((d) => FirestorePostCard(doc: d))
                            .toList());
                  },
                ),
              ),
            ]),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  FOLLOW BUTTON  (stream-based, no race condition)
// ─────────────────────────────────────────────
class _FollowButton extends StatefulWidget {
  final String userId;
  const _FollowButton({required this.userId});
  @override
  State<_FollowButton> createState() => _FollowButtonState();
}

class _FollowButtonState extends State<_FollowButton> {
  bool _loading = false;

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return const SizedBox.shrink();

    final followDocId = '${me.uid}_${widget.userId}';

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('follows')
          .doc(followDocId)
          .snapshots(),
      builder: (context, snap) {
        final isFollowing = snap.data?.exists ?? false;

        if (_loading) {
          return const SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(color: kGold, strokeWidth: 2),
          );
        }

        return GestureDetector(
          onTap: () async {
            setState(() => _loading = true);
            try {
              if (isFollowing) {
                await unfollowUser(widget.userId);
              } else {
                await followUser(widget.userId);
              }
            } finally {
              if (mounted) setState(() => _loading = false);
            }
            // No _check() needed — StreamBuilder updates automatically
          },
          child: Container(
            margin: const EdgeInsets.only(right: 4, top: 8, bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              gradient: isFollowing
                  ? null
                  : const LinearGradient(colors: [kGold, kGoldLight]),
              color: isFollowing ? Colors.white.withValues(alpha: 0.08) : null,
              borderRadius: BorderRadius.circular(20),
              border: isFollowing ? Border.all(color: Colors.white24) : null,
            ),
            child: Text(
              isFollowing ? "Following" : "Follow",
              style: TextStyle(
                color: isFollowing ? Colors.white54 : kNight,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  BLOCK BUTTON
// ─────────────────────────────────────────────
class _BlockButton extends StatefulWidget {
  final String userId;
  const _BlockButton({required this.userId});
  @override
  State<_BlockButton> createState() => _BlockButtonState();
}

class _BlockButtonState extends State<_BlockButton> {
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
    if (_loading)
      return const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(color: kGold, strokeWidth: 2));
    return GestureDetector(
      onTap: () async {
        if (_blocked) {
          setState(() => _loading = true);
          await unblockUser(widget.userId);
          await _check();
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
                  const Text("Block this rebel?",
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Text(
                      "They won't be able to send you RP requests or DMs 🌙",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white38, fontSize: 13)),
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
                                backgroundColor:
                                    Colors.red.withValues(alpha: 0.8),
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(30))),
                            child: const Text("Block"))),
                  ]),
                ]),
              ),
            ),
          );
          if (confirm == true) {
            setState(() => _loading = true);
            await blockUser(widget.userId);
            await _check();
          }
        }
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8, top: 8, bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: _blocked
              ? Colors.red.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
              color: _blocked
                  ? Colors.red.withValues(alpha: 0.4)
                  : Colors.white.withValues(alpha: 0.1)),
        ),
        child: Text(_blocked ? "Unblock" : "Block",
            style: TextStyle(
                color: _blocked ? Colors.redAccent : Colors.white38,
                fontSize: 12,
                fontWeight: FontWeight.w800)),
      ),
    );
  }
}

