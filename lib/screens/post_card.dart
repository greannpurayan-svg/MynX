import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../constants.dart';
import '../helpers/snack_helpers.dart';
import 'view_profile_page.dart';
import 'comments_page.dart';
import 'view_profile_page_mobile.dart';
import 'realm_coins_page.dart';

class FirestorePostCard extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const FirestorePostCard({required this.doc});
  @override
  State<FirestorePostCard> createState() => _FirestorePostCardState();
}

class _FirestorePostCardState extends State<FirestorePostCard>
    with SingleTickerProviderStateMixin {
  bool _liked = false;
  late AnimationController _heartCtrl;
  late Animation<double> _heartScale;
  bool _toggling = false;

  static const _catColors = {
    "Originals": kCatOC,
    "Plotcraft": kCatPlot,
    "Artboard": kCatArt,
    "Chaosboard": kCatMemes,
  };

  @override
  void initState() {
    super.initState();
    _heartCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 250));
    _heartScale = Tween<double>(begin: 1.0, end: 1.5)
        .animate(CurvedAnimation(parent: _heartCtrl, curve: Curves.elasticOut));
    final rawLikes = widget.doc.data()["likes"];
    final likes = rawLikes is List ? List<String>.from(rawLikes) : <String>[];
    _liked = likes.contains(FirebaseAuth.instance.currentUser?.uid);
  }

  @override
  void dispose() {
    _heartCtrl.dispose();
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
        FirebaseFirestore.instance.collection("posts").doc(widget.doc.id);
    try {
      if (_liked) {
        await ref.update({
          "likes": FieldValue.arrayUnion([uid]),
          "likeCount": FieldValue.increment(1),
        });
        // ── Send like notification (only when liking, not unliking) ──
        final postData = widget.doc.data();
        final authorId = postData["authorId"] as String?;
        if (authorId != null && authorId != uid) {
          final userDoc = await FirebaseFirestore.instance
              .collection("users")
              .doc(uid)
              .get();
          final photoUrl = userDoc.data()?["photoUrl"] as String? ?? "";
          // ── Spam guard: check if we already notified this user for this post ──
          final existing = await FirebaseFirestore.instance
              .collection("notifications")
              .doc(authorId)
              .collection("userNotifications")
              .where("type", isEqualTo: "like_post")
              .where("fromUid", isEqualTo: uid)
              .where("postId", isEqualTo: widget.doc.id)
              .limit(1)
              .get();
          if (existing.docs.isEmpty) {
            await FirebaseFirestore.instance
                .collection("notifications")
                .doc(authorId)
                .collection("userNotifications")
                .add({
              "toUid": authorId,
              "type": "like_post",
              "fromUid": uid,
              "fromUsername":
                  FirebaseAuth.instance.currentUser?.displayName ?? "rebel",
              "fromPhotoUrl": photoUrl,
              "body": "liked your post ❤️",
              "postId": widget.doc.id,
              "read": false,
              "createdAt": FieldValue.serverTimestamp(),
            });
          }
        }
      } else {
        await FirebaseFirestore.instance.runTransaction((txn) async {
          final snap = await txn.get(ref);
          final current = (snap.data()?['likeCount'] ?? 0) as int;
          if (current > 0) {
            txn.update(ref, {
              "likes": FieldValue.arrayRemove([uid]),
              "likeCount": FieldValue.increment(-1),
            });
          } else {
            txn.update(ref, {
              "likes": FieldValue.arrayRemove([uid])
            });
          }
        });
      }
    } catch (e) {
      // Roll back the optimistic toggle if Firestore failed
      if (mounted) setState(() => _liked = !_liked);
      debugPrint("Like toggle failed: $e");
    } finally {
      _toggling = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.doc.data();
    final body = d["body"] as String? ?? "";
    final username = d["username"] as String? ?? "rebel";
    final avatar = d["avatar"] as String? ?? "🌙";
    final category = d["category"] as String?;
    final photoUrl = d["authorPhotoUrl"] as String?;
    final rawLikes = d["likes"];
    final likes = rawLikes is List ? List<String>.from(rawLikes) : <String>[];
    final comments = d["commentCount"] as int? ?? 0;
    final hashtags = List<String>.from(d["hashtags"] ?? []);
    final catColor = _catColors[category ?? ""] ?? kGold;
    DateTime? createdAtDate;
    final rawTs = d["createdAt"];
    if (rawTs is Timestamp) {
      createdAtDate = rawTs.toDate();
    } else if (rawTs is int) {
      createdAtDate = DateTime.fromMillisecondsSinceEpoch(rawTs);
    }
    final timeStr = createdAtDate != null ? _timeAgo(createdAtDate) : "now";
    final imageUrl = d["imageUrl"] as String?;

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => CommentsPage(postId: widget.doc.id))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Image on top ──
          if (imageUrl != null)
            ClipRRect(
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(18)),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                width: double.infinity,
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Avatar + username + time ──
                Row(children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => kIsWeb
                                ? ViewProfilePage(userId: d["authorId"] ?? "")
                                : ViewProfilePageMobile(
                                    userId: d["authorId"] ?? ""))),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(colors: [
                          kRebel.withValues(alpha: 0.6),
                          kGold.withValues(alpha: 0.6)
                        ]),
                      ),
                      child: photoUrl != null
                          ? ClipOval(
                              child: Image.network(photoUrl, fit: BoxFit.cover))
                          : Center(
                              child: Text(avatar,
                                  style: const TextStyle(fontSize: 12))),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => kIsWeb
                                  ? ViewProfilePage(userId: d["authorId"] ?? "")
                                  : ViewProfilePageMobile(
                                      userId: d["authorId"] ?? ""))),
                      child: Text(username,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 11),
                          overflow: TextOverflow.ellipsis,
                          maxLines: 1),
                    ),
                  ),
                  Text(timeStr,
                      style:
                          const TextStyle(color: Colors.white24, fontSize: 9)),
                ]),

                // ── Category badge ──
                if (category != null) ...[
                  const SizedBox(height: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: catColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: catColor.withValues(alpha: 0.3)),
                    ),
                    child: Text(category,
                        style: TextStyle(
                            color: catColor, fontSize: 9, letterSpacing: 1)),
                  ),
                ],

                // ── Body text ──
                const SizedBox(height: 6),
                Text(
                  body,
                  style: const TextStyle(
                      color: Color(0xDDFFFFFF), fontSize: 12, height: 1.45),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                ),

                // ── Hashtags ──
                if (hashtags.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 4,
                    runSpacing: 2,
                    children: hashtags
                        .take(3)
                        .map((h) => Text("#$h",
                            style: const TextStyle(
                                color: kRebelLight,
                                fontSize: 10,
                                fontWeight: FontWeight.w600)))
                        .toList(),
                  ),
                ],

                // ── Action row ──
                const SizedBox(height: 8),
                Row(children: [
                  Row(children: [
                    const Icon(Icons.chat_bubble_outline,
                        color: Colors.white38, size: 13),
                    const SizedBox(width: 3),
                    Text("$comments",
                        style: const TextStyle(
                            color: Colors.white38, fontSize: 11)),
                  ]),
                  const SizedBox(width: 12),
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: _toggleLike,
                    child: ScaleTransition(
                      scale: _heartScale,
                      child: Row(children: [
                        Icon(
                          _liked ? Icons.favorite : Icons.favorite_border,
                          color: _liked ? kCatMischief : Colors.white38,
                          size: 13,
                        ),
                        const SizedBox(width: 3),
                        Text("${likes.length}",
                            style: TextStyle(
                                color: _liked ? kCatMischief : Colors.white38,
                                fontSize: 11)),
                      ]),
                    ),
                  ),
                  const Spacer(),
                  if (d["authorId"] == FirebaseAuth.instance.currentUser?.uid)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () async {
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
                              child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Text("Delete Post?",
                                        style: TextStyle(
                                            color: Colors.redAccent,
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800)),
                                    const SizedBox(height: 12),
                                    const Text("This can't be undone.",
                                        style: TextStyle(
                                            color: Colors.white54,
                                            fontSize: 13)),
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
                                                      BorderRadius.circular(
                                                          20))),
                                          child: const Text("Cancel"),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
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
                                                          20))),
                                          child: const Text("Delete",
                                              style: TextStyle(
                                                  fontWeight: FontWeight.bold)),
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
                              .doc(widget.doc.id)
                              .delete();
                        }
                      },
                      child: const Icon(Icons.delete_outline,
                          color: Colors.white24, size: 13),
                    )
                  else
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => _showReportDialog(context, widget.doc.id),
                      child: const Icon(Icons.flag_outlined,
                          color: Colors.white24, size: 13),
                    ),
                ]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _showReportDialog(BuildContext context, String postId) {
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
                      ))
                  .toList(),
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
                        child: const Text("Cancel"))),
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
                            "targetId": postId,
                            "reason": selectedReason,
                            "createdAt": FieldValue.serverTimestamp(),
                          });
                          if (context.mounted) {
                            showRealmSnack(context,
                                "Report submitted.\nThank you for keeping the realm safe 🌙");
                          }
                        },
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.withValues(alpha: 0.8),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20))),
                        child: const Text("Report",
                            style: TextStyle(fontWeight: FontWeight.bold)))),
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
}

class SkeletonCard extends StatefulWidget {
  const SkeletonCard({super.key});
  @override
  State<SkeletonCard> createState() => _SkeletonCardState();
}

class _SkeletonCardState extends State<SkeletonCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1000))
      ..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 0.7)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _box(double w, double h) => AnimatedBuilder(
        animation: _anim,
        builder: (_, __) => Container(
          width: w,
          height: h,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: _anim.value),
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kGold.withValues(alpha: 0.08)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          AnimatedBuilder(
            animation: _anim,
            builder: (_, __) => Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: _anim.value),
              ),
            ),
          ),
          const SizedBox(width: 6),
          _box(80, 10),
          const Spacer(),
          _box(24, 8),
        ]),
        const SizedBox(height: 10),
        _box(double.infinity, 10),
        const SizedBox(height: 6),
        _box(120, 10),
        const SizedBox(height: 12),
        Row(children: [
          _box(24, 8),
          const SizedBox(width: 12),
          _box(24, 8),
        ]),
      ]),
    );
  }
}

// ─────────────────────────────────────────────
//  RICH POST BODY
// ─────────────────────────────────────────────
class RichPostBody extends StatelessWidget {
  final String body;
  const RichPostBody({required this.body});

  @override
  Widget build(BuildContext context) {
    final spans = <InlineSpan>[];
    final regex = RegExp(r'(#\w+|@\w+)');
    int last = 0;
    for (final m in regex.allMatches(body)) {
      if (m.start > last) {
        spans.add(TextSpan(
            text: body.substring(last, m.start),
            style: const TextStyle(
                color: Color(0xDDFFFFFF), fontSize: 14, height: 1.55)));
      }
      final word = m.group(0)!;
      final isTag = word.startsWith("#");
      spans.add(WidgetSpan(
        child: GestureDetector(
          onTap: () {
            if (isTag) {
              Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => HashtagPage(tag: word.substring(1))));
            }
          },
          child: Text(word,
              style: TextStyle(
                  color: isTag ? kRebelLight : kGoldLight,
                  fontSize: 14,
                  height: 1.55,
                  fontWeight: FontWeight.w600)),
        ),
      ));
      last = m.end;
    }
    if (last < body.length) {
      spans.add(TextSpan(
          text: body.substring(last),
          style: const TextStyle(
              color: Color(0xDDFFFFFF), fontSize: 14, height: 1.55)));
    }
    return RichText(text: TextSpan(children: spans));
  }
}

// ─────────────────────────────────────────────
//  HASHTAG PAGE
// ─────────────────────────────────────────────
class HashtagPage extends StatelessWidget {
  final String tag;
  const HashtagPage({required this.tag, super.key});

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
        title: Text("#$tag",
            style: const TextStyle(
                color: kRebelLight, fontWeight: FontWeight.w700)),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection("posts")
            .where("hashtags", arrayContains: tag)
            .orderBy("createdAt", descending: true)
            .snapshots(),
        builder: (_, snap) {
          final docs = snap.data?.docs ?? [];
          if (docs.isEmpty) {
            return const Center(
              child: Text("No posts with this hashtag yet.",
                  style: TextStyle(color: Colors.white38)),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.only(bottom: 20),
            itemCount: docs.length,
            separatorBuilder: (_, __) => Container(
                height: 0.5, color: Colors.white.withValues(alpha: 0.06)),
            itemBuilder: (_, i) => FirestorePostCard(doc: docs[i]),
          );
        },
      ),
    );
  }
}
