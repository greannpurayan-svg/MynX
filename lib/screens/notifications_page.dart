import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants.dart';
import '../screens/chat_room_page.dart';
import 'package:flutter/foundation.dart';
import '../screens/view_profile_page.dart';
import '../screens/view_profile_page_mobile.dart';
import '../main.dart'; // for MainShell
import '../screens/comments_page.dart';

// ═══════════════════════════════════════════════════════════
//  NOTIFICATIONS PAGE
// ═══════════════════════════════════════════════════════════
class NotificationsPage extends StatelessWidget {
  const NotificationsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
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
        title: const Text("Notifications",
            style: TextStyle(color: kGoldLight, fontWeight: FontWeight.w700)),
        actions: [
          TextButton(
            onPressed: () async {
              final batch = FirebaseFirestore.instance.batch();
              final snap = await FirebaseFirestore.instance
                  .collection("notifications")
                  .where("toUid", isEqualTo: me!.uid)
                  .where("read", isEqualTo: false)
                  .get();
              for (final doc in snap.docs) {
                batch.update(doc.reference, {"read": true});
              }
              await batch.commit();
            },
            child: const Text("Mark all read",
                style: TextStyle(color: kRebelLight, fontSize: 12)),
          ),
        ],
      ),
      body: me == null
          ? const Center(child: Text("Log in to see notifications"))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection("notifications")
                  .where("toUid", isEqualTo: me.uid)
                  .orderBy("createdAt", descending: true)
                  .limit(50)
                  .snapshots(),
              builder: (_, snap) {
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                    const Text("🔔", style: TextStyle(fontSize: 40)),
                    const SizedBox(height: 12),
                    const Text("No notifications yet~",
                        style: TextStyle(color: Colors.white38)),
                  ]));
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) => Container(
                      height: 0.5, color: Colors.white.withValues(alpha: 0.06)),
                  itemBuilder: (_, i) => _NotifTile(doc: docs[i]),
                );
              },
            ),
    );
  }
}

class _NotifTile extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _NotifTile({required this.doc});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final type = d["type"] as String? ?? "";
    final fromName = d["fromUsername"] as String? ?? "rebel";
    final fromPhoto = d["fromPhotoUrl"] as String?;
    final body = d["body"] as String? ?? "";
    final read = d["read"] as bool? ?? false;
    final ts = d["createdAt"] as Timestamp?;
    final timeStr = ts != null ? _timeAgo(ts.toDate()) : "now";

    final icon = type == "rp_request"
        ? "📩"
        : type == "new_message"
            ? "💬"
            : type == "new_follower"
                ? "🌙"
                : "🔔";

    return GestureDetector(
      onTap: () async {
        await doc.reference.update({"read": true});
        if (!context.mounted) return;
        if (type == "rp_request") {
          Navigator.push(
              context, MaterialPageRoute(builder: (_) => const MainShell()));
        } else if (type == "new_message") {
          final chatId = d["chatId"] as String?;
          final chatTitle = d["chatTitle"] as String? ?? fromName;
          if (chatId != null) {
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => ChatRoomPage(
                        chatId: chatId,
                        isGroup: false,
                        title: chatTitle,
                        bgImageUrl: "",
                        otherUserId: d["fromUid"] ?? "")));
          }
        } else if (type == "new_follower") {
          Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => kIsWeb
                      ? ViewProfilePage(userId: d["fromUid"] ?? "")
                      : ViewProfilePageMobile(userId: d["fromUid"] ?? "")));
        } else if (type == "new_comment" || type == "like_post") {
          final postId = d["postId"] as String?;
          if (postId != null) {
            Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => CommentsPage(postId: postId)));
          }
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: read ? Colors.transparent : kRebel.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(colors: [
                    kRebel.withValues(alpha: 0.5),
                    kGold.withValues(alpha: 0.5)
                  ])),
              child: (fromPhoto != null && fromPhoto.isNotEmpty)
                  ? ClipOval(child: Image.network(fromPhoto, fit: BoxFit.cover))
                  : Center(
                      child: Text(icon, style: const TextStyle(fontSize: 18)))),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                RichText(
                    text: TextSpan(
                  style: const TextStyle(fontSize: 13, height: 1.5),
                  children: [
                    TextSpan(
                        text: "@$fromName ",
                        style: const TextStyle(
                            color: kGoldLight, fontWeight: FontWeight.w700)),
                    TextSpan(
                        text: body,
                        style: const TextStyle(color: Colors.white70)),
                  ],
                )),
                const SizedBox(height: 2),
                Text(timeStr,
                    style:
                        const TextStyle(color: Colors.white38, fontSize: 11)),
              ])),
          if (!read)
            Container(
                width: 8,
                height: 8,
                decoration:
                    const BoxDecoration(shape: BoxShape.circle, color: kGold)),
        ]),
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return "${diff.inSeconds}s";
    if (diff.inMinutes < 60) return "${diff.inMinutes}m";
    if (diff.inHours < 24) return "${diff.inHours}h";
    return "${diff.inDays}d";
  }
}
