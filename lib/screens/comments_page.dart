import '../constants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../themes.dart';
import '../helpers/notification_helpers.dart';
import '../helpers/block_helpers.dart';
import '../screens/view_profile_page_mobile.dart';
import 'post_card.dart' show RichPostBody;

class CommentsPage extends StatefulWidget {
  final String postId;
  const CommentsPage({required this.postId, super.key});
  @override
  State<CommentsPage> createState() => _CommentsPageState();
}

class _CommentsPageState extends State<CommentsPage>
    with SingleTickerProviderStateMixin {
  final _ctrl = TextEditingController();
  final _focusNode = FocusNode();
  bool _sortNewest = true;
  bool _liked = false;
  bool _toggling = false;
  bool _showEmojis = false;
  String? _replyToCommentId;
  String? _replyToUsername;
  late AnimationController _heartCtrl;
  late Animation<double> _heartScale;

  static const _quickEmojis = [
    '🌙',
    '✨',
    '🔥',
    '💫',
    '👀',
    '💀',
    '🥺',
    '😭',
    '❤️',
    '💜',
    '🫶',
    '😍',
    '🤭',
    '💬',
    '🌟',
    '🎭',
  ];

  @override
  void initState() {
    super.initState();
    _heartCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 250));
    _heartScale = Tween<double>(begin: 1.0, end: 1.5)
        .animate(CurvedAnimation(parent: _heartCtrl, curve: Curves.elasticOut));
    FirebaseFirestore.instance
        .collection("posts")
        .doc(widget.postId)
        .get()
        .then((snap) {
      final rawLikes = snap.data()?["likes"];
      final likes = rawLikes is List ? List<String>.from(rawLikes) : <String>[];
      if (mounted) {
        setState(() =>
            _liked = likes.contains(FirebaseAuth.instance.currentUser?.uid));
      }
    });
  }

  @override
  void dispose() {
    _heartCtrl.dispose();
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<void> _toggleLike() async {
    if (_toggling) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _toggling = true;
    setState(() => _liked = !_liked);
    if (_liked) {
      _heartCtrl.forward().then((_) => _heartCtrl.reverse());
    }
    final ref =
        FirebaseFirestore.instance.collection("posts").doc(widget.postId);
    try {
      if (_liked) {
        await ref.update({
          "likes": FieldValue.arrayUnion([uid]),
          "likeCount": FieldValue.increment(1),
        });
      } else {
        await FirebaseFirestore.instance.runTransaction((txn) async {
          final snap = await txn.get(ref);
          final current = (snap.data()?['likeCount'] ?? 0) as int;
          txn.update(ref, {
            "likes": FieldValue.arrayRemove([uid]),
            "likeCount": FieldValue.increment(current > 0 ? -1 : 0),
          });
        });
      }
    } catch (e) {
      if (mounted) setState(() => _liked = !_liked);
      debugPrint("Like toggle failed: $e");
    } finally {
      _toggling = false;
    }
  }

  Future<void> _sendComment() async {
    final text = _ctrl.text.trim();
    if (text.isEmpty) return;
    final user = FirebaseAuth.instance.currentUser!;
    final userDoc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();
    final lastCommentAt =
        (userDoc.data()?["lastCommentAt"] as num?)?.toInt() ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - lastCommentAt < 8000) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content:
              const Text("Slow down rebel! Wait 8 seconds between comments 🌙"),
          backgroundColor: kRebel.withValues(alpha: 0.8),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
      return;
    }
    final postDoc = await FirebaseFirestore.instance
        .collection("posts")
        .doc(widget.postId)
        .get();
    final authorId = postDoc.data()?['authorId'] as String?;
    final handle = userDoc.data()?["handle"] as String?;
    final batch = FirebaseFirestore.instance.batch();
    final ref = FirebaseFirestore.instance
        .collection("posts")
        .doc(widget.postId)
        .collection("comments")
        .doc();

    batch.set(ref, {
      "text": text,
      "authorId": user.uid,
      "username": user.displayName ?? "rebel",
      "handle": handle,
      "photoUrl": user.photoURL,
      "createdAt": Timestamp.fromDate(DateTime.now()),
      "replyToCommentId": _replyToCommentId,
      "replyToUsername": _replyToUsername,
    });
    batch.update(
      FirebaseFirestore.instance.collection("posts").doc(widget.postId),
      {"commentCount": FieldValue.increment(1)},
    );
    try {
      await batch.commit();
      await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .update({"lastCommentAt": DateTime.now().millisecondsSinceEpoch});
    } catch (e) {
      debugPrint("Comment batch failed: $e");
      return;
    }
    _ctrl.clear();
    setState(() {
      _showEmojis = false;
      _replyToCommentId = null;
      _replyToUsername = null;
    });

    if (authorId != null && authorId != user.uid) {
      await sendNotification(
        toUid: authorId,
        type: "new_comment",
        fromUid: user.uid,
        fromUsername: user.displayName ?? "rebel",
        fromPhotoUrl: user.photoURL ?? "",
        body: _replyToCommentId != null
            ? "replied to your comment 💬"
            : "commented on your post 💬",
        postId: widget.postId,
      );
    }
  }

  void _showPostMenu(BuildContext context, String? authorId) {
    final me = FirebaseAuth.instance.currentUser;
    final isMyPost = me?.uid == authorId;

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

          // ── Report Post ──
          if (!isMyPost)
            _menuTile(
              icon: Icons.flag_outlined,
              color: kGold,
              label: "Report Post",
              subtitle: "Flag this post for review",
              onTap: () {
                Navigator.pop(context);
                _showReportDialog(context);
              },
            ),

          if (!isMyPost) const SizedBox(height: 10),

          // ── Block Creator ──
          if (!isMyPost && authorId != null)
            _menuTile(
              icon: Icons.block,
              color: Colors.redAccent,
              label: "Block Creator",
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
                            color: Colors.red.withValues(alpha: 0.3)),
                      ),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text("Block this rebel?",
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 8),
                        const Text(
                            "You won't see each other's content anymore.",
                            style:
                                TextStyle(color: Colors.white54, fontSize: 13),
                            textAlign: TextAlign.center),
                        const SizedBox(height: 20),
                        Row(children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context, false),
                              style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white38,
                                  side: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.1)),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30))),
                              child: const Text("Cancel"),
                            ),
                          ),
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
                              child: const Text("Block"),
                            ),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                );
                if (confirm == true) {
                  await blockUser(authorId);
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),

          if (!isMyPost && authorId != null) const SizedBox(height: 10),
          if (!isMyPost && authorId != null)
            _menuTile(
              icon: Icons.volume_off_outlined,
              color: Colors.white54,
              label: "Mute User",
              subtitle: "Hide their posts from your feed silently",
              onTap: () async {
                Navigator.pop(context);
                await muteUser(authorId!);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                    content: const Text(
                        "User muted 🔇 You won't see their posts anymore"),
                    backgroundColor: kRebel.withValues(alpha: 0.8),
                    behavior: SnackBarBehavior.floating,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ));
                }
              },
            ),

          // ── Delete Post (own posts) ──
          if (isMyPost) ...[
            _menuTile(
              icon: Icons.delete_outline,
              color: Colors.redAccent,
              label: "Delete Post",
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
                            color: Colors.red.withValues(alpha: 0.3)),
                      ),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text("Delete Post?",
                            style: TextStyle(
                                color: Colors.redAccent,
                                fontSize: 18,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        const Text("This can't be undone.",
                            style:
                                TextStyle(color: Colors.white54, fontSize: 13)),
                        const SizedBox(height: 20),
                        Row(children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context, false),
                              style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white38,
                                  side: BorderSide(
                                      color:
                                          Colors.white.withValues(alpha: 0.1)),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20))),
                              child: const Text("Cancel"),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: ElevatedButton.styleFrom(
                                  backgroundColor:
                                      Colors.red.withValues(alpha: 0.8),
                                  foregroundColor: Colors.white,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20))),
                              child: const Text("Delete",
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                );
                if (confirm == true) {
                  await FirebaseFirestore.instance
                      .collection("posts")
                      .doc(widget.postId)
                      .delete();
                  if (context.mounted) Navigator.pop(context);
                }
              },
            ),
          ],
        ]),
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
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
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

  void _showReportDialog(BuildContext context) {
    String selectedReason = "spam";
    showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setS) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: kDeep,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text("🚩 Report Post",
                  style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              ...["spam", "harassment", "inappropriate", "misinformation"]
                  .map((r) => GestureDetector(
                        onTap: () => setS(() => selectedReason = r),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: selectedReason == r
                                ? Colors.red.withValues(alpha: 0.15)
                                : Colors.white.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                                color: selectedReason == r
                                    ? Colors.red.withValues(alpha: 0.5)
                                    : Colors.white12),
                          ),
                          child: Row(children: [
                            Icon(Icons.circle,
                                size: 8,
                                color: selectedReason == r
                                    ? Colors.redAccent
                                    : Colors.white24),
                            const SizedBox(width: 10),
                            Text(r[0].toUpperCase() + r.substring(1),
                                style: TextStyle(
                                    color: selectedReason == r
                                        ? Colors.redAccent
                                        : Colors.white54)),
                          ]),
                        ),
                      )),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(ctx),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white38,
                        side: BorderSide(
                            color: Colors.white.withValues(alpha: 0.1)),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20))),
                    child: const Text("Cancel"),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      Navigator.pop(ctx);
                      final me = FirebaseAuth.instance.currentUser;
                      if (me == null) return;
                      await FirebaseFirestore.instance
                          .collection("reports")
                          .add({
                        "reportedBy": me.uid,
                        "type": "post",
                        "targetId": widget.postId,
                        "reason": selectedReason,
                        "createdAt": FieldValue.serverTimestamp(),
                      });
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
                          content: const Text(
                              "Report submitted. Thank you for keeping the realm safe 🌙"),
                          backgroundColor: kRebel.withValues(alpha: 0.8),
                          behavior: SnackBarBehavior.floating,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ));
                      }
                    },
                    style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red.withValues(alpha: 0.8),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20))),
                    child: const Text("Report",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 5) return "Just now";
    if (diff.inSeconds < 60) return "${diff.inSeconds}s";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m";
    if (diff.inHours < 24) return "${diff.inHours}h";
    return "${diff.inDays}d";
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: kNight,
      body: Column(children: [
        Expanded(
          child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection("posts")
                .doc(widget.postId)
                .snapshots(),
            builder: (_, postSnap) {
              final post = postSnap.data?.data() ?? {};
              final body = post["body"] as String? ?? "";
              final username = post["username"] as String? ?? "rebel";
              final photoUrl = post["authorPhotoUrl"] as String?;
              final avatar = post["avatar"] as String? ?? "🌙";
              final imageUrl = post["imageUrl"] as String?;
              final hashtags = List<String>.from(post["hashtags"] ?? []);
              final rawLikes = post["likes"];
              final likes =
                  rawLikes is List ? List<String>.from(rawLikes) : <String>[];
              final commentCount = post["commentCount"] as int? ?? 0;
              final authorId = post["authorId"] as String?;
              final rawTs = post["createdAt"];
              DateTime? createdAt;
              if (rawTs is Timestamp) createdAt = rawTs.toDate();
              final timeStr = createdAt != null ? _timeAgo(createdAt) : "";

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection("posts")
                    .doc(widget.postId)
                    .collection("comments")
                    .orderBy("createdAt", descending: _sortNewest)
                    .snapshots(),
                builder: (_, snap) {
                  final comments = snap.data?.docs ?? [];
                  return RefreshIndicator(
                      color: kGold,
                      backgroundColor: kDeep,
                      onRefresh: () async {
                        setState(() {});
                      },
                      child: CustomScrollView(
                        slivers: [
                          // ── App Bar ──
                          SliverAppBar(
                            backgroundColor: kNight,
                            elevation: 0,
                            pinned: true,
                            leading: GestureDetector(
                              onTap: () => Navigator.pop(context),
                              child: const Icon(Icons.arrow_back_ios,
                                  size: 16, color: Colors.white70),
                            ),
                            title: const Text("Post",
                                style: TextStyle(
                                    color: kGoldLight,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 16)),
                            centerTitle: true,
                            bottom: PreferredSize(
                              preferredSize: const Size.fromHeight(0.5),
                              child: Container(
                                  height: 0.5,
                                  color: Colors.white.withValues(alpha: 0.08)),
                            ),
                          ),

                          // ── Post Card ──
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: kDeep,
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(
                                      color:
                                          Colors.white.withValues(alpha: 0.07)),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Avatar + username + time + 3dots
                                    Row(children: [
                                      GestureDetector(
                                        onTap: () {
                                          if (authorId != null) {
                                            Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                    builder: (_) =>
                                                        ViewProfilePageMobile(
                                                            userId: authorId)));
                                          }
                                        },
                                        child: Container(
                                          width: 40,
                                          height: 40,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(colors: [
                                              kRebel.withValues(alpha: 0.6),
                                              kGold.withValues(alpha: 0.6),
                                            ]),
                                          ),
                                          child: photoUrl != null
                                              ? ClipOval(
                                                  child: Image.network(photoUrl,
                                                      fit: BoxFit.cover))
                                              : Center(
                                                  child: Text(avatar,
                                                      style: const TextStyle(
                                                          fontSize: 18))),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(username,
                                                  style: const TextStyle(
                                                      color: Colors.white,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 14)),
                                              StreamBuilder<
                                                  DocumentSnapshot<
                                                      Map<String, dynamic>>>(
                                                stream: FirebaseFirestore
                                                    .instance
                                                    .collection("users")
                                                    .doc(authorId)
                                                    .snapshots(),
                                                builder: (_, snap) {
                                                  final handle =
                                                      snap.data?.data()?[
                                                                  "handle"]
                                                              as String? ??
                                                          "";
                                                  return Text(
                                                    handle.isNotEmpty
                                                        ? "@$handle"
                                                        : "",
                                                    style: const TextStyle(
                                                        color: Colors.white38,
                                                        fontSize: 11),
                                                  );
                                                },
                                              ),
                                            ]),
                                      ),
                                      GestureDetector(
                                        onTap: () =>
                                            _showPostMenu(context, authorId),
                                        child: const Icon(Icons.more_horiz,
                                            color: Colors.white38, size: 20),
                                      ),
                                    ]),

                                    // Image
                                    if (imageUrl != null) ...[
                                      const SizedBox(height: 12),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(imageUrl,
                                            fit: BoxFit.cover,
                                            width: double.infinity),
                                      ),
                                    ],

                                    // Body + hashtags
                                    const SizedBox(height: 12),
                                    RichPostBody(body: body),
                                    if (hashtags.isNotEmpty) ...[
                                      const SizedBox(height: 8),
                                      Wrap(
                                          spacing: 6,
                                          children: hashtags
                                              .map((h) => Text("#$h",
                                                  style: const TextStyle(
                                                      color: kRebelLight,
                                                      fontSize: 12,
                                                      fontWeight:
                                                          FontWeight.w600)))
                                              .toList()),
                                    ],

                                    // Divider
                                    const SizedBox(height: 12),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Divider(
                                              color: Colors.white
                                                  .withValues(alpha: 0.07),
                                              height: 1),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(timeStr,
                                            style: const TextStyle(
                                                color: Colors.white24,
                                                fontSize: 10)),
                                      ],
                                    ),
                                    const SizedBox(height: 10),

                                    // Action row
                                    Row(children: [
                                      GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onTap: _toggleLike,
                                        child: ScaleTransition(
                                          scale: _heartScale,
                                          child: Row(children: [
                                            Icon(
                                                _liked
                                                    ? Icons.favorite
                                                    : Icons.favorite_border,
                                                color: _liked
                                                    ? kCatMischief
                                                    : Colors.white38,
                                                size: 20),
                                            const SizedBox(width: 5),
                                            Text("${likes.length}",
                                                style: TextStyle(
                                                    color: _liked
                                                        ? kCatMischief
                                                        : Colors.white54,
                                                    fontSize: 13)),
                                          ]),
                                        ),
                                      ),
                                      const SizedBox(width: 20),
                                      Row(children: [
                                        const Icon(Icons.chat_bubble_outline,
                                            color: Colors.white38, size: 20),
                                        const SizedBox(width: 5),
                                        Text("$commentCount",
                                            style: const TextStyle(
                                                color: Colors.white54,
                                                fontSize: 13)),
                                      ]),
                                      const Spacer(),
                                      const Icon(Icons.bookmark_border,
                                          color: Colors.white38, size: 20),
                                    ]),
                                  ],
                                ),
                              ),
                            ),
                          ),

// ── Comments header with Newest button ──
                          SliverToBoxAdapter(
                            child: Padding(
                              padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
                              child: Row(children: [
                                Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text("Comments (${comments.length})",
                                          style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.5)),
                                      const SizedBox(height: 4),
                                      Container(
                                          width: 32,
                                          height: 2,
                                          decoration: BoxDecoration(
                                              color: kGold,
                                              borderRadius:
                                                  BorderRadius.circular(2))),
                                    ]),
                                const Spacer(),
                                GestureDetector(
                                  onTap: () => setState(
                                      () => _sortNewest = !_sortNewest),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                          color: _sortNewest
                                              ? kGold.withValues(alpha: 0.4)
                                              : Colors.white
                                                  .withValues(alpha: 0.15)),
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Row(children: [
                                      Text(_sortNewest ? "Newest" : "Oldest",
                                          style: TextStyle(
                                              color: _sortNewest
                                                  ? kGoldLight
                                                  : Colors.white70,
                                              fontSize: 12)),
                                      const SizedBox(width: 4),
                                      Icon(
                                          _sortNewest
                                              ? Icons.keyboard_arrow_down
                                              : Icons.keyboard_arrow_up,
                                          color: _sortNewest
                                              ? kGoldLight
                                              : Colors.white54,
                                          size: 16),
                                    ]),
                                  ),
                                ),
                              ]),
                            ),
                          ),
                          // ── Aesthetic empty state ──
                          if (snap.hasData && comments.isEmpty)
                            SliverToBoxAdapter(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 32),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Image.asset(
                                      'assets/images/no_comments.png',
                                      width: 220,
                                      fit: BoxFit.contain,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          // ── Comments list ──
                          SliverList(
                            delegate: SliverChildBuilderDelegate(
                              (_, i) {
                                final d = comments[i].data();
                                final ts = d["createdAt"] as Timestamp?;
                                final time =
                                    ts != null ? _timeAgo(ts.toDate()) : "";
                                final isReply = d["replyToCommentId"] != null;
                                final replyToUsername =
                                    d["replyToUsername"] as String?;

                                return Padding(
                                  padding: EdgeInsets.fromLTRB(
                                      isReply ? 42 : 16, 0, 16, 12),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // reply line indicator
                                      if (isReply)
                                        Container(
                                          width: 2,
                                          height: 32,
                                          margin:
                                              const EdgeInsets.only(right: 8),
                                          decoration: BoxDecoration(
                                            color:
                                                kRebel.withValues(alpha: 0.4),
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        ),
                                      GestureDetector(
                                        onTap: () {
                                          final uid = d["authorId"] as String?;
                                          if (uid != null) {
                                            Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                    builder: (_) =>
                                                        ViewProfilePageMobile(
                                                            userId: uid)));
                                          }
                                        },
                                        child: Container(
                                          width: 32,
                                          height: 32,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: LinearGradient(colors: [
                                              kRebel.withValues(alpha: 0.5),
                                              kGold.withValues(alpha: 0.5),
                                            ]),
                                          ),
                                          child: d["photoUrl"] != null
                                              ? ClipOval(
                                                  child: Image.network(
                                                      d["photoUrl"],
                                                      fit: BoxFit.cover))
                                              : const Center(
                                                  child: Text("🌙",
                                                      style: TextStyle(
                                                          fontSize: 12))),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Row(children: [
                                              GestureDetector(
                                                onTap: () {
                                                  final uid =
                                                      d["authorId"] as String?;
                                                  if (uid != null) {
                                                    Navigator.push(
                                                        context,
                                                        MaterialPageRoute(
                                                            builder: (_) =>
                                                                ViewProfilePageMobile(
                                                                    userId:
                                                                        uid)));
                                                  }
                                                },
                                                child: Text(
                                                  d['username'] ?? 'rebel',
                                                  style: const TextStyle(
                                                      color: kGoldLight,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontSize: 12),
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Text(time,
                                                  style: const TextStyle(
                                                      color: Colors.white24,
                                                      fontSize: 10)),
                                            ]),
                                            if (replyToUsername != null) ...[
                                              const SizedBox(height: 2),
                                              Text(
                                                  "replying to @$replyToUsername",
                                                  style: TextStyle(
                                                      color: kRebelLight
                                                          .withValues(
                                                              alpha: 0.7),
                                                      fontSize: 10)),
                                            ],
                                            const SizedBox(height: 4),
                                            RichPostBody(body: d["text"] ?? ""),
                                            const SizedBox(height: 4),
                                            // ── Reply + Like row ──
                                            Row(children: [
                                              GestureDetector(
                                                onTap: () {
                                                  setState(() {
                                                    _replyToCommentId =
                                                        comments[i].id;
                                                    _replyToUsername =
                                                        d["username"] ??
                                                            "rebel";
                                                    _ctrl.text = "";
                                                  });
                                                  _focusNode.requestFocus();
                                                },
                                                child: Text("Reply",
                                                    style: TextStyle(
                                                        color: kRebelLight
                                                            .withValues(
                                                                alpha: 0.7),
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w600)),
                                              ),
                                              const SizedBox(width: 14),
                                              _CommentLikeButton(
                                                commentRef: FirebaseFirestore
                                                    .instance
                                                    .collection("posts")
                                                    .doc(widget.postId)
                                                    .collection("comments")
                                                    .doc(comments[i].id),
                                                likes: List<String>.from(
                                                    d["likes"] ?? []),
                                              ),
                                            ]),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                              childCount: comments.length,
                            ),
                          ),

                          const SliverToBoxAdapter(child: SizedBox(height: 16)),
                        ],
                      ));
                },
              );
            },
          ),
        ),

        // ── Comment input ──
        Container(
          decoration: BoxDecoration(
            color: kDeep,
            border: Border(
                top: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
          ),
          child: SafeArea(
            top: false,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              // ── Emoji quick-pick row ──
              AnimatedCrossFade(
                firstChild: const SizedBox.shrink(),
                secondChild: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _quickEmojis.length,
                    itemBuilder: (_, i) => GestureDetector(
                      onTap: () {
                        final pos = _ctrl.selection.base.offset
                            .clamp(0, _ctrl.text.length);
                        final newText = _ctrl.text.substring(0, pos) +
                            _quickEmojis[i] +
                            _ctrl.text.substring(pos);
                        _ctrl.value = TextEditingValue(
                          text: newText,
                          selection: TextSelection.collapsed(
                              offset: pos + _quickEmojis[i].length),
                        );
                        setState(() {});
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 4),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: kRebel.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border:
                              Border.all(color: kRebel.withValues(alpha: 0.2)),
                        ),
                        child: Text(_quickEmojis[i],
                            style: const TextStyle(fontSize: 18)),
                      ),
                    ),
                  ),
                ),
                crossFadeState: _showEmojis
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 200),
              ),
// ── Reply indicator ──
              if (_replyToUsername != null)
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: Row(children: [
                    Icon(Icons.reply, color: kRebelLight, size: 14),
                    const SizedBox(width: 6),
                    Text("Replying to @$_replyToUsername",
                        style: TextStyle(
                            color: kRebelLight.withValues(alpha: 0.8),
                            fontSize: 12)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => setState(() {
                        _replyToCommentId = null;
                        _replyToUsername = null;
                        _ctrl.clear();
                      }),
                      child: const Icon(Icons.close,
                          color: Colors.white38, size: 16),
                    ),
                  ]),
                ),
              // ── Input row ──
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      focusNode: _focusNode,
                      maxLength: 200,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: "Write a comment...",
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
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _sendComment(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _sendComment,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.transparent,
                        border: Border.all(
                            color: kRebel.withValues(alpha: 0.6), width: 1.5),
                      ),
                      child: const Icon(Icons.send_rounded,
                          color: kRebelLight, size: 18),
                    ),
                  ),
                ]),
              ),

              // ── Char counter ──
              if (_ctrl.text.isNotEmpty)
                Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding:
                        const EdgeInsets.only(top: 4, right: 62, bottom: 4),
                    child: _CharCounter(current: _ctrl.text.length, max: 200),
                  ),
                )
              else
                const SizedBox(height: 8),
            ]),
          ),
        ),
      ]),
    );
  }
}

class _CharCounter extends StatelessWidget {
  final int current;
  final int max;
  const _CharCounter({required this.current, required this.max});

  @override
  Widget build(BuildContext context) {
    final double pct = current / max;
    final Color color = pct >= 1.0
        ? kCatMischief
        : pct >= 0.85
            ? kCatArt
            : Colors.white24;
    return Text(
      "$current/$max",
      style: TextStyle(
        color: color,
        fontSize: 10,
        fontWeight: pct >= 0.85 ? FontWeight.w700 : FontWeight.normal,
        letterSpacing: 0.5,
      ),
    );
  }
}

class _CommentLikeButton extends StatefulWidget {
  final DocumentReference commentRef;
  final List<String> likes;
  const _CommentLikeButton({required this.commentRef, required this.likes});

  @override
  State<_CommentLikeButton> createState() => _CommentLikeButtonState();
}

class _CommentLikeButtonState extends State<_CommentLikeButton> {
  late bool _liked;
  late int _count;
  bool _toggling = false;

  @override
  void initState() {
    super.initState();
    final uid = FirebaseAuth.instance.currentUser?.uid ?? "";
    _liked = widget.likes.contains(uid);
    _count = widget.likes.length;
  }

  Future<void> _toggle() async {
    if (_toggling) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _toggling = true;
    setState(() {
      _liked = !_liked;
      _count += _liked ? 1 : -1;
    });
    try {
      if (_liked) {
        await widget.commentRef.update({
          "likes": FieldValue.arrayUnion([uid]),
        });
      } else {
        await widget.commentRef.update({
          "likes": FieldValue.arrayRemove([uid]),
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _liked = !_liked;
          _count += _liked ? 1 : -1;
        });
      }
    } finally {
      _toggling = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _toggle,
      child: Row(children: [
        Icon(
          _liked ? Icons.favorite : Icons.favorite_border,
          color: _liked ? kCatMischief : Colors.white24,
          size: 12,
        ),
        if (_count > 0) ...[
          const SizedBox(width: 3),
          Text("$_count",
              style: TextStyle(
                  color: _liked ? kCatMischief : Colors.white24, fontSize: 11)),
        ],
      ]),
    );
  }
}

