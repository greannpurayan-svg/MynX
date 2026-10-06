import '../constants.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mynx/constants.dart';
import 'package:mynx/helpers/image_helpers.dart';
import '../widgets/char_counter.dart';

class PostComposerPage extends StatefulWidget {
  const PostComposerPage({super.key});
  @override
  State<PostComposerPage> createState() => _PostComposerPageState();
}

class _PostComposerPageState extends State<PostComposerPage> {
  final _ctrl = TextEditingController();
  File? _image;
  bool _posting = false;

  static const _banned = [
    'fuck',
    'shit',
    'rape',
    'bitch',
    'ass',
    'damn',
    'bastard',
    'crap',
    'dick',
    'pussy',
    'cock',
    'nigga',
    'nigger',
    'slut',
    'whore',
    'cunt'
  ];

  List<String> get _extractedHashtags {
    final regex = RegExp(r'#(\w+)');
    return regex.allMatches(_ctrl.text).map((m) => m.group(1)!).toList();
  }

  Future<void> _post() async {
    debugPrint("🟢 _post() called");
    final body = _ctrl.text.trim();
    final now = DateTime.now();
    final user = FirebaseAuth.instance.currentUser!;

    Map<String, dynamic> userData;
    try {
      final userDocSnap = await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .get();
      userData = userDocSnap.data() ?? {};
    } catch (e) {
      debugPrint("Failed to fetch user doc before posting: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text("Couldn't reach the realm — try again 🌙"),
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
      return;
    }
    final lastPostAt = (userData["lastPostAt"] as num?)?.toInt() ?? 0;
    final createdAt = (userData["createdAt"] as num?)?.toInt() ?? 0;
    debugPrint(
        "🟡 lastPostAt=$lastPostAt createdAt=$createdAt now=${now.millisecondsSinceEpoch}");

    // Only block new accounts (signed up less than 5 minutes ago)
    // If createdAt == 0, the field is missing/old account — skip this check
    if (createdAt > 0 &&
        now.millisecondsSinceEpoch - createdAt < 5 * 60 * 1000) {
      debugPrint("🔴 blocked: new account cooldown");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content:
            const Text("New accounts must wait 5 minutes before posting 🌙"),
        backgroundColor: kRebel.withValues(alpha: 0.8),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      return;
    }

    // 1 minute cooldown between posts for everyone
    if (now.millisecondsSinceEpoch - lastPostAt < 60 * 1000) {
      debugPrint("🔴 blocked: 1 min cooldown");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text("Slow down rebel! Wait 1 minute between posts 🌙"),
        backgroundColor: kRebel.withValues(alpha: 0.8),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      return;
    }

    if (body.isEmpty) {
      debugPrint("🔴 blocked: empty body");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text("Post cannot be empty 🌙"),
        backgroundColor: Colors.red.withValues(alpha: 0.8),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      return;
    }

    if (body.length > 350) {
      debugPrint("🔴 blocked: post too long");
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text("Post too long 🌙"),
        backgroundColor: Colors.red.withValues(alpha: 0.8),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      return;
    }

    final lowerBody = body.toLowerCase();
    for (final word in _banned) {
      if (lowerBody.contains(word)) {
        debugPrint("🔴 blocked: banned word matched '$word'");
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: const Text("Your post contains restricted words 🌙"),
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
        return;
      }
    }
    debugPrint("🟢 passed all checks, about to post");
    setState(() => _posting = true);
    try {
      String? imgUrl;
      if (_image != null) {
        imgUrl = await uploadImage(_image!,
            "posts/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg");
      }
      await FirebaseFirestore.instance.collection("posts").add({
        "body": body,
        "authorId": user.uid,
        "username": user.displayName ?? "rebel",
        "authorPhotoUrl": user.photoURL,
        "avatar": "🌙",
        "hashtags": _extractedHashtags.take(5).toList(),
        "likes": [],
        "likeCount": 0,
        "commentCount": 0,
        "imageUrl": imgUrl,
        "isShadowBanned": false,
        "createdAt": Timestamp.fromDate(now),
      });
      await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .update({"lastPostAt": now.millisecondsSinceEpoch});

      if (mounted) {
        setState(() => _posting = false);
        Navigator.pop(context);
      }
      return;
    } catch (e) {
      debugPrint("Post error: $e");
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Failed to post: ${e.toString()}"),
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
    }
    setState(() => _posting = false);
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white54),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("New Post",
            style: TextStyle(
                color: kGoldLight, fontSize: 16, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _posting ? null : _post,
              style: TextButton.styleFrom(
                backgroundColor: kGold,
                foregroundColor: kNight,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              ),
              child: _posting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: kNight, strokeWidth: 2))
                  : const Text("Post",
                      style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: Stack(children: [
        Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF0D0820), kNight],
            ),
          ),
        ),
        SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 140),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // ── Avatar + username ──
              Row(children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [
                      kRebel.withValues(alpha: 0.6),
                      kGold.withValues(alpha: 0.6)
                    ]),
                  ),
                  child: user?.photoURL != null
                      ? ClipOval(
                          child:
                              Image.network(user!.photoURL!, fit: BoxFit.cover))
                      : const Center(
                          child: Text("🌙", style: TextStyle(fontSize: 18))),
                ),
                const SizedBox(width: 12),
                Text("@${user?.displayName ?? 'rebel'}",
                    style: const TextStyle(
                        color: Colors.white70, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 16),

              // ── Text field ──
              TextField(
                controller: _ctrl,
                maxLines: null,
                maxLength: 350,
                autofocus: true,
                style: const TextStyle(
                    color: Colors.white, fontSize: 16, height: 1.6),
                decoration: InputDecoration(
                  hintText:
                      "What mischief are you up to? Use #hashtags and @mentions...",
                  hintStyle: TextStyle(
                      color: Colors.white.withValues(alpha: 0.25),
                      fontSize: 15),
                  border: InputBorder.none,
                  counterText: "",
                ),
                onChanged: (_) => setState(() {}),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: CharCounter(current: _ctrl.text.length, max: 350),
              ),

              // ── Hashtag previews ──
              if (_extractedHashtags.isNotEmpty)
                Wrap(
                  spacing: 6,
                  children: _extractedHashtags
                      .map((h) => Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: kRebel.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: kRebel.withValues(alpha: 0.3)),
                            ),
                            child: Text("#$h",
                                style: const TextStyle(
                                    color: kRebelLight, fontSize: 12)),
                          ))
                      .toList(),
                ),

              // ── Image preview ──
              if (_image != null) ...[
                const SizedBox(height: 20),
                Stack(children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(_image!,
                        fit: BoxFit.cover, width: double.infinity, height: 200),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: GestureDetector(
                      onTap: () => setState(() => _image = null),
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: const BoxDecoration(
                            color: Colors.black54, shape: BoxShape.circle),
                        child: const Icon(Icons.close,
                            color: Colors.white, size: 16),
                      ),
                    ),
                  ),
                ]),
              ],
            ]),
          ),
        ),

        // ── Bottom toolbar ──
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            decoration: BoxDecoration(
              color: kDeep,
              border: Border(
                  top: BorderSide(color: Colors.white.withValues(alpha: 0.06))),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Action buttons ──
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: Row(children: [
                    _composerAction(Icons.image_outlined, "Photo", () async {
                      final f = await pickImage();
                      if (f != null) setState(() => _image = f);
                    }),
                    const SizedBox(width: 16),
                    _composerAction(Icons.camera_alt_outlined, "Camera",
                        () async {
                      final f = await pickImage(gallery: false);
                      if (f != null) setState(() => _image = f);
                    }),
                    const SizedBox(width: 16),
                    _composerAction(Icons.tag, "Hashtag", () {
                      _ctrl.text += " #";
                      _ctrl.selection =
                          TextSelection.collapsed(offset: _ctrl.text.length);
                    }),
                    const SizedBox(width: 16),
                    _composerAction(Icons.alternate_email, "Mention", () {
                      _ctrl.text += " @";
                      _ctrl.selection =
                          TextSelection.collapsed(offset: _ctrl.text.length);
                    }),
                  ]),
                ),
              ],
            ),
          ),
        ),
      ]),
    );
  }

  Widget _composerAction(IconData icon, String label, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Row(children: [
          Icon(icon, color: kRebelLight, size: 18),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: kRebelLight, fontSize: 12)),
        ]),
      );
}

class _CharCounter extends StatelessWidget {
  final int current;
  final int max;
  const _CharCounter({required this.current, required this.max});

  @override
  Widget build(BuildContext context) {
    final remaining = max - current;
    final color = remaining < 50
        ? Colors.red
        : remaining < 100
            ? Colors.orange
            : Colors.white24;
    return Text("$current / $max",
        style: TextStyle(color: color, fontSize: 11));
  }
}

