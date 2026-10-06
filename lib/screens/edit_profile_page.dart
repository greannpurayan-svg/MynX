import '../constants.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:io';
import '../themes.dart';
import '../helpers/image_helpers.dart';
import '../widgets/char_counter.dart';
import 'bio_editor_page.dart';
import 'package:flutter/services.dart';

// ═══════════════════════════════════════════════════════════
//  EDIT PROFILE PAGE
// ═══════════════════════════════════════════════════════════
class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});
  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage>
    with TickerProviderStateMixin {
  final _usernameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _pronounsCtrl = TextEditingController();
  final _timezoneCtrl = TextEditingController();
  File? _newAvatar;
  File? _newBanner;
  String? _existingBannerUrl;
  bool _saving = false;
  int _ageEditCount = 0;
  bool _loaded = false;

  late AnimationController _shimmerCtrl;

  @override
  void initState() {
    super.initState();
    _shimmerCtrl =
        AnimationController(vsync: this, duration: const Duration(seconds: 3))
          ..repeat();
    _loadProfile();
  }

  @override
  void dispose() {
    _shimmerCtrl.dispose();
    _usernameCtrl.dispose();
    _bioCtrl.dispose();
    _ageCtrl.dispose();
    _pronounsCtrl.dispose();
    _timezoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();
    final data = doc.data() ?? {};
    final existingHandle = data['handle'] as String?;
    if (existingHandle == null || existingHandle.isEmpty) {
      final base = (data['username'] as String? ?? user.displayName ?? 'rebel')
          .toLowerCase()
          .replaceAll(' ', '_');
      final suffix =
          (1000 + DateTime.now().millisecondsSinceEpoch % 9000).toString();
      final newHandle = '${base}_$suffix';
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .update({'handle': newHandle});
    }
    setState(() {
      _usernameCtrl.text = data["username"] ?? user.displayName ?? "";
      _bioCtrl.text = data["bio"] ?? "";
      _ageCtrl.text = "${data["age"] ?? ""}";
      _pronounsCtrl.text = data["pronouns"] ?? "";
      _timezoneCtrl.text = data["timezone"] ?? "";
      _ageEditCount = data["ageEditCount"] ?? 0;
      _existingBannerUrl = data["bannerUrl"] as String?;
      _loaded = true;
    });
  }

  Future<void> _save() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final username = _usernameCtrl.text.trim();
    if (username.isEmpty) {
      _snack("Username can't be empty 🌙");
      return;
    }
    const bannedNames = [
      'fuck',
      'shit',
      'rape',
      'nigga',
      'nigger',
      'cunt',
      'slut',
      'whore',
      'dick',
      'pussy',
      'cock'
    ];
    for (final w in bannedNames) {
      if (username.toLowerCase().contains(w)) {
        _snack("That username isn't allowed in this realm 🌙");
        return;
      }
    }

    // ── Check if username is taken ──
    final existing = await FirebaseFirestore.instance
        .collection("users")
        .where("username", isEqualTo: username)
        .get();
    final isTaken = existing.docs.any((d) => d.id != user.uid);
    if (isTaken) {
      _snack("That username is already taken 🌙");
      return;
    }

    final newAge = int.tryParse(_ageCtrl.text.trim());
    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();
    final oldAge = doc.data()?["age"] as int?;
    final oldUsername = doc.data()?["username"] as String? ?? "";
    final ageChanged = newAge != null && newAge != oldAge;
    final usernameChanged = username != oldUsername;

    if (ageChanged && _ageEditCount >= 2) {
      _snack("You can only change your age twice 🔮");
      return;
    }
    if (newAge != null && newAge < 13) {
      _snack("Must be 13+ to enter the realm 🚫");
      return;
    }

    setState(() => _saving = true);
    try {
      String? photoUrl;
      if (_newAvatar != null) {
        photoUrl = await uploadImage(_newAvatar!, "avatars/${user.uid}.jpg");
        if (photoUrl != null) await user.updatePhotoURL(photoUrl);
      }
      if (_newBanner != null) {
        final bannerUrl =
            await uploadImage(_newBanner!, "banners/${user.uid}.jpg");
        if (bannerUrl != null) {
          await FirebaseFirestore.instance
              .collection("users")
              .doc(user.uid)
              .update({"bannerUrl": bannerUrl});
          _existingBannerUrl = bannerUrl;
        }
      }
      await user.updateDisplayName(username);

      final updates = <String, dynamic>{
        "username": username,
        "bio": _bioCtrl.text.trim(),
        "pronouns": _pronounsCtrl.text.trim(),
        "timezone": _timezoneCtrl.text.trim(),
        "photoUrl": photoUrl ?? user.photoURL ?? "",
      };
      if (newAge != null) {
        updates["age"] = newAge;
        if (ageChanged) updates["ageEditCount"] = _ageEditCount + 1;
      }

      await FirebaseFirestore.instance
          .collection("users")
          .doc(user.uid)
          .update(updates);

      // ── Update username on all posts ──
      if (usernameChanged) {
        final posts = await FirebaseFirestore.instance
            .collection("posts")
            .where("authorId", isEqualTo: user.uid)
            .get();
        final postBatch = FirebaseFirestore.instance.batch();
        for (final p in posts.docs) {
          postBatch.update(p.reference, {"username": username});
        }
        await postBatch.commit();

        // ── Update username on all comments ──
        for (final p in posts.docs) {
          final comments = await FirebaseFirestore.instance
              .collection("posts")
              .doc(p.id)
              .collection("comments")
              .where("authorId", isEqualTo: user.uid)
              .get();
          final commentBatch = FirebaseFirestore.instance.batch();
          for (final c in comments.docs) {
            commentBatch.update(c.reference, {"username": username});
          }
          await commentBatch.commit();
        }
      }

      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint("Edit profile error: $e");
      _snack("Failed to save 😭 Try again");
    }
    setState(() => _saving = false);
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: kRebel.withValues(alpha: 0.9),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final photoUrl = user?.photoURL;

    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white54),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text("Edit Profile",
            style: TextStyle(color: kGoldLight, fontWeight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: TextButton(
              onPressed: _saving ? null : _save,
              style: TextButton.styleFrom(
                backgroundColor: kGold,
                foregroundColor: kNight,
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              ),
              child: _saving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                          color: kNight, strokeWidth: 2))
                  : const Text("Save",
                      style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: kGold))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                // ── Banner + Avatar ──
                SizedBox(
                  height: 160,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // Banner
                      GestureDetector(
                        onTap: () async {
                          final f = await pickImage();
                          if (f != null) setState(() => _newBanner = f);
                        },
                        child: Container(
                          height: 120,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: kDeep,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: _newBanner != null
                                ? Image.file(_newBanner!, fit: BoxFit.cover)
                                : (_existingBannerUrl != null
                                    ? Image.network(_existingBannerUrl!,
                                        fit: BoxFit.cover)
                                    : Container(
                                        color: kSurface,
                                        child: const Center(
                                          child: Column(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(Icons.image_outlined,
                                                  color: Colors.white24,
                                                  size: 28),
                                              SizedBox(height: 6),
                                              Text("Tap to set banner",
                                                  style: TextStyle(
                                                      color: Colors.white24,
                                                      fontSize: 11,
                                                      letterSpacing: 1)),
                                            ],
                                          ),
                                        ),
                                      )),
                          ),
                        ),
                      ),
                      // Banner edit icon
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.5),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.edit,
                              color: Colors.white70, size: 14),
                        ),
                      ),
                      // Avatar overlapping banner
                      Positioned(
                        bottom: 0,
                        left: 16,
                        child: GestureDetector(
                          onTap: () async {
                            final f = await pickImage();
                            if (f != null) setState(() => _newAvatar = f);
                          },
                          child: Stack(alignment: Alignment.center, children: [
                            AnimatedBuilder(
                              animation: _shimmerCtrl,
                              builder: (_, __) => Container(
                                width: 80,
                                height: 80,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: SweepGradient(
                                    startAngle: _shimmerCtrl.value * 6.28,
                                    colors: [
                                      kGold,
                                      kRebel,
                                      kGoldLight,
                                      kRebel,
                                      kGold
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Container(
                                width: 74,
                                height: 74,
                                decoration: const BoxDecoration(
                                    shape: BoxShape.circle, color: kDeep)),
                            Container(
                              width: 68,
                              height: 68,
                              decoration:
                                  const BoxDecoration(shape: BoxShape.circle),
                              child: ClipOval(
                                child: _newAvatar != null
                                    ? Image.file(_newAvatar!, fit: BoxFit.cover)
                                    : (photoUrl != null
                                        ? Image.network(photoUrl,
                                            fit: BoxFit.cover)
                                        : Container(
                                            color: kSurface,
                                            child: const Center(
                                                child: Text("🌙",
                                                    style: TextStyle(
                                                        fontSize: 28))))),
                              ),
                            ),
                            Positioned(
                              bottom: 1,
                              right: 1,
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: kGold,
                                    border:
                                        Border.all(color: kNight, width: 2)),
                                child: const Icon(Icons.camera_alt,
                                    color: kNight, size: 11),
                              ),
                            ),
                          ]),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // ── Username ──
                _label("USERNAME / NICKNAME"),
                const SizedBox(height: 8),
                _field(_usernameCtrl, "Your username", maxLen: 30),
                const SizedBox(height: 16),

// ── Handle ──
                _label("YOUR UNIQUE ID"),
                const SizedBox(height: 8),
                StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection("users")
                      .doc(user!.uid)
                      .snapshots(),
                  builder: (_, snap) {
                    final handle =
                        snap.data?.data()?["handle"] as String? ?? "";
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.02),
                        borderRadius: BorderRadius.circular(16),
                        border:
                            Border.all(color: kGold.withValues(alpha: 0.08)),
                      ),
                      child: Row(children: [
                        Text("@$handle",
                            style: const TextStyle(
                                color: Colors.white54, fontSize: 14)),
                        const Spacer(),
                        GestureDetector(
                          onTap: () {
                            if (handle.isEmpty) return;

                            Clipboard.setData(ClipboardData(text: "@$handle"));
                            _snack("Copied @$handle to clipboard! 📋");
                          },
                          child: const Icon(Icons.copy,
                              color: Colors.white38, size: 18),
                        ),
                      ]),
                    );
                  },
                ),
                const SizedBox(height: 16),

                // ── Bio ──
                _label("BIO"),
                const SizedBox(height: 8),
                _field(_bioCtrl, "Tell the realm about yourself...",
                    maxLines: 3, maxLen: 200),
                const SizedBox(height: 16),

                // ── Pronouns ──
                _label("PRONOUNS"),
                const SizedBox(height: 8),
                _field(_pronounsCtrl, "e.g. she/her, they/them", maxLen: 30),
                const SizedBox(height: 16),

                // ── Time zone ──
                _label("TIME ZONE"),
                const SizedBox(height: 8),
                _field(_timezoneCtrl, "e.g. GMT+8, EST, PST", maxLen: 30),
                const SizedBox(height: 16),

                // ── Age ──
                _label("AGE  (${2 - _ageEditCount} changes remaining)"),
                const SizedBox(height: 8),
                _field(_ageCtrl, "Your age",
                    keyboardType: TextInputType.number,
                    enabled: _ageEditCount < 2),
                if (_ageEditCount >= 2)
                  Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text("You've used all your age changes 🔮",
                          style: TextStyle(
                              color: Colors.white38.withValues(alpha: 0.6),
                              fontSize: 11,
                              fontStyle: FontStyle.italic))),

                const SizedBox(height: 32),
                // ── Edit Bio ──
                GestureDetector(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const BioEditorPage()),
                  ),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.03),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: kGold.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.palette_outlined,
                              color: kGoldLight, size: 18),
                          const SizedBox(width: 10),
                          const Text('✦ Edit Bio Canvas',
                              style: TextStyle(
                                  color: kGoldLight,
                                  fontSize: 13,
                                  letterSpacing: 1.5,
                                  fontWeight: FontWeight.w600)),
                        ]),
                  ),
                ),
                const SizedBox(height: 16),
              ]),
            ),
    );
  }

  Widget _label(String text) => Align(
        alignment: Alignment.centerLeft,
        child: Text(text,
            style: const TextStyle(
                color: Colors.white38, fontSize: 11, letterSpacing: 2)),
      );

  Widget _field(
    TextEditingController ctrl,
    String hint, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
    bool enabled = true,
    int? maxLen,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          decoration: BoxDecoration(
            color: enabled
                ? Colors.white.withValues(alpha: 0.04)
                : Colors.white.withValues(alpha: 0.02),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
                color: kGold.withValues(alpha: enabled ? 0.18 : 0.08)),
          ),
          child: TextField(
            controller: ctrl,
            maxLines: maxLines,
            keyboardType: keyboardType,
            enabled: enabled,
            maxLength: maxLen,
            style: TextStyle(color: enabled ? Colors.white : Colors.white38),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.22)),
              border: InputBorder.none,
              counterText: "",
              contentPadding:
                  const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
        if (maxLen != null) ...[
          const SizedBox(height: 4),
          CharCounter(current: ctrl.text.length, max: maxLen),
        ],
      ],
    );
  }
}

