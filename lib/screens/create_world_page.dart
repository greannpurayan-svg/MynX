import '../constants.dart';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../themes.dart';
import '../helpers/image_helpers.dart';
import 'realm_coins_page.dart';

// ═══════════════════════════════════════════════════════════
//  CREATE WORLD PAGE  — replaces PortalAddPage for the + btn
// ═══════════════════════════════════════════════════════════
class CreateWorldPage extends StatefulWidget {
  const CreateWorldPage({super.key});
  @override
  State<CreateWorldPage> createState() => _CreateWorldPageState();
}

class _CreateWorldPageState extends State<CreateWorldPage> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  File? _photo;
  File? _banner;
  bool _creating = false;
  bool _isPublic = true;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _tagsCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('World name is required 🌙'),
        backgroundColor: kRebel.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      return;
    }

    final me = FirebaseAuth.instance.currentUser!;

    // Check world limit
    final existing = await FirebaseFirestore.instance
        .collection('portals')
        .where('createdBy', isEqualTo: me.uid)
        .get();
    final worldCount = existing.docs.length;

    if (worldCount >= 2) {
      final userSnap = await FirebaseFirestore.instance
          .collection('users')
          .doc(me.uid)
          .get();
      final coins = (userSnap.data()?['coins'] as num?)?.toInt() ?? 0;

      if (coins < 2000) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (_) => Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: kDeep,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kGold.withValues(alpha: 0.3)),
                ),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  const Text('🪙', style: TextStyle(fontSize: 36)),
                  const SizedBox(height: 12),
                  const Text('Need More Coins!',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(
                    'You already have $worldCount worlds. Creating another costs 2000 Realm Coins 🪙\n\nYou have $coins coins.',
                    style: const TextStyle(
                        color: Colors.white54, fontSize: 13, height: 1.5),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 20),
                  GestureDetector(
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const RealmCoinsPage()));
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                            colors: [Color(0xFFB8860B), kGold, kGoldLight]),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Center(
                        child: Text('Earn Coins 🪙',
                            style: TextStyle(
                                color: kNight,
                                fontWeight: FontWeight.w800,
                                fontSize: 14)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Maybe later',
                        style: TextStyle(color: Colors.white38)),
                  ),
                ]),
              ),
            ),
          );
        }
        return;
      }

      // Deduct 2000 coins
      await FirebaseFirestore.instance
          .collection('users')
          .doc(me.uid)
          .update({'coins': FieldValue.increment(-2000)});
    }

    setState(() => _creating = true);
    String? photoUrl, bannerUrl;

    if (_photo != null) {
      photoUrl = await uploadImage(_photo!,
          'portals/photo_${DateTime.now().millisecondsSinceEpoch}.jpg');
    }
    if (_banner != null) {
      bannerUrl = await uploadImage(_banner!,
          'portals/banner_${DateTime.now().millisecondsSinceEpoch}.jpg');
    }

    final rawTags = _tagsCtrl.text.trim();
    final tags = rawTags.isEmpty
        ? <String>[]
        : rawTags
            .split(',')
            .map((t) => t.trim())
            .where((t) => t.isNotEmpty)
            .toList();

    await FirebaseFirestore.instance.collection('portals').add({
      'name': name,
      'photoUrl': photoUrl,
      'bannerUrl': bannerUrl,
      'description': _descCtrl.text.trim(),
      'tags': tags,
      'createdBy': me.uid,
      'creatorUsername': me.displayName ?? 'rebel',
      'members': [me.uid],
      'memberNames': {me.uid: me.displayName ?? 'rebel'},
      'memberPhotos': {me.uid: me.photoURL ?? ''},
      'blockedMembers': [],
      'moderators': [],
      'moderatorPermissions': {},
      'isPublic': _isPublic,
      'createdAt': FieldValue.serverTimestamp(),
      'channels': [
        {
          'id': 'general',
          'name': 'General',
          'locked': false,
          'allowedRoles': 'everyone',
        }
      ],
    });

    setState(() => _creating = false);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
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
        title: const Text(
          'Create World',
          style: TextStyle(
              color: kGoldLight, fontWeight: FontWeight.w800, fontSize: 16),
        ),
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
                  : const Text('Create',
                      style: TextStyle(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Banner picker ──
            GestureDetector(
              onTap: () async {
                final f = await pickImage();
                if (f != null) setState(() => _banner = f);
              },
              child: Container(
                height: 140,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  color: Colors.white.withValues(alpha: 0.04),
                  border: Border.all(color: kRebel.withValues(alpha: 0.3)),
                  image: _banner != null
                      ? DecorationImage(
                          image: FileImage(_banner!), fit: BoxFit.cover)
                      : null,
                ),
                child: _banner == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                            Icon(Icons.panorama_outlined,
                                color: kRebelLight.withValues(alpha: 0.7),
                                size: 30),
                            const SizedBox(height: 6),
                            const Text('Banner Image',
                                style: TextStyle(
                                    color: kRebelLight,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            const Text('Tap to upload (optional)',
                                style: TextStyle(
                                    color: Colors.white38, fontSize: 11)),
                          ])
                    : Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          color: Colors.black38,
                        ),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 7),
                            decoration: BoxDecoration(
                              color: Colors.black54,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: const Text('Tap to change',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 12)),
                          ),
                        ),
                      ),
              ),
            ),

            const SizedBox(height: 16),

            // ── World icon + name row ──
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Photo picker
                GestureDetector(
                  onTap: () async {
                    final f = await pickImage();
                    if (f != null) setState(() => _photo = f);
                  },
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(colors: [
                        kRebel.withValues(alpha: 0.6),
                        kGold.withValues(alpha: 0.4),
                      ]),
                      border: Border.all(color: kGold.withValues(alpha: 0.3)),
                    ),
                    child: _photo != null
                        ? ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Image.file(_photo!, fit: BoxFit.cover))
                        : Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.camera_alt_outlined,
                                  color: Colors.white.withValues(alpha: 0.7),
                                  size: 22),
                              const SizedBox(height: 3),
                              const Text('Icon',
                                  style: TextStyle(
                                      color: Colors.white38, fontSize: 10)),
                            ],
                          ),
                  ),
                ),

                const SizedBox(width: 14),

                // Name field
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('WORLD NAME',
                          style: TextStyle(
                              color: Colors.white38,
                              fontSize: 10,
                              letterSpacing: 1.5)),
                      const SizedBox(height: 6),
                      _inputField(
                        controller: _nameCtrl,
                        hint: 'Enter world name...',
                        maxLength: 60,
                      ),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // ── Description ──
            _sectionLabel('DESCRIPTION'),
            const SizedBox(height: 6),
            _inputField(
              controller: _descCtrl,
              hint: 'Describe your world...',
              maxLines: 4,
              maxLength: 500,
            ),

            const SizedBox(height: 20),

            // ── Tags ──
            _sectionLabel('TAGS'),
            const SizedBox(height: 4),
            Text(
              'Comma separated, e.g. Fantasy, Mystery, Romance',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3), fontSize: 11),
            ),
            const SizedBox(height: 6),
            _inputField(
              controller: _tagsCtrl,
              hint: 'Fantasy, Adventure, Mystery...',
              maxLength: 200,
            ),

            const SizedBox(height: 16),
            _sectionLabel('WORLD PRIVACY'),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isPublic = true),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _isPublic
                          ? kGold.withValues(alpha: 0.15)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: _isPublic
                            ? kGold.withValues(alpha: 0.5)
                            : Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Column(children: [
                      const Text('🌍', style: TextStyle(fontSize: 18)),
                      const SizedBox(height: 4),
                      Text('Public',
                          style: TextStyle(
                              color: _isPublic ? kGoldLight : Colors.white38,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                      Text('Anyone can discover & join',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.3),
                              fontSize: 9)),
                    ]),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isPublic = false),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: !_isPublic
                          ? kRebel.withValues(alpha: 0.15)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: !_isPublic
                            ? kRebel.withValues(alpha: 0.5)
                            : Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Column(children: [
                      const Text('🔒', style: TextStyle(fontSize: 18)),
                      const SizedBox(height: 4),
                      Text('Private',
                          style: TextStyle(
                              color: !_isPublic ? kRebelLight : Colors.white38,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                      Text('Invite-only, hidden from search',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.3),
                              fontSize: 9)),
                    ]),
                  ),
                ),
              ),
            ]),

            const SizedBox(height: 24),

            // ── Info box ──
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kGold.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kGold.withValues(alpha: 0.15)),
              ),
              child: Row(children: [
                const Icon(Icons.auto_awesome, color: kGold, size: 16),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Your world starts with a General channel. You can add up to 10 channels after creating.',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.5),
                        fontSize: 11,
                        height: 1.5),
                  ),
                ),
              ]),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _sectionLabel(String label) => Text(
        label,
        style: const TextStyle(
            color: Colors.white38,
            fontSize: 10,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w700),
      );

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    int maxLines = 1,
    int? maxLength,
  }) =>
      TextField(
        controller: controller,
        maxLines: maxLines,
        maxLength: maxLength,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.25), fontSize: 13),
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.05),
          counterStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.2), fontSize: 10),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(color: kRebel.withValues(alpha: 0.2)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kRebel),
          ),
        ),
      );
}

