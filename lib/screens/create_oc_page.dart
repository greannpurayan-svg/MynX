import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../constants.dart';
import '../helpers/image_helpers.dart';
import '../widgets/oc_image_picker.dart'; // ← NEW

class CreateOcPage extends StatefulWidget {
  const CreateOcPage({super.key});
  @override
  State<CreateOcPage> createState() => _CreateOcPageState();
}

class _CreateOcPageState extends State<CreateOcPage> {
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _quoteCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  String _rpStatus = "Published";
  bool _saving = false;

  // ── CHANGED: multi-image instead of single File? _image ──
  final List<File> _newImageFiles = [];
  final List<String> _existingUrls = []; // always empty on create
  int? _activeIndex;

  static const _rpOptions = ["Published", "Archived"];

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _quoteCtrl.dispose();
    _bioCtrl.dispose();
    _tagsCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);
    try {
      final user = FirebaseAuth.instance.currentUser!;

      // ── CHANGED: upload all picked images ──
      final List<String> uploadedUrls = [];
      for (final f in _newImageFiles) {
        final url = await uploadImage(
          f,
          "ocs/${user.uid}/${DateTime.now().millisecondsSinceEpoch}.jpg",
        );
        if (url != null) uploadedUrls.add(url);
      }
      // Keep imageUrl for backwards compat (gacha cards, etc.)
      String? mainUrl;
      if (uploadedUrls.isNotEmpty) {
        final idx = (_activeIndex ?? 0).clamp(0, uploadedUrls.length - 1);
        mainUrl = uploadedUrls[idx];
      }

      final tags = _tagsCtrl.text
          .split(",")
          .map((t) => t.trim().replaceAll('#', ''))
          .where((t) => t.isNotEmpty)
          .toList();

      await FirebaseFirestore.instance.collection("ocs").add({
        "name": name,
        "age": _ageCtrl.text.trim(),
        "quote": _quoteCtrl.text.trim(),
        "bio": _bioCtrl.text.trim(),
        "rpStatus": _rpStatus,
        "type": "character",
        "tags": tags,
        "images": uploadedUrls, // ← NEW
        "imageUrl": mainUrl, // legacy — kept for compat
        "activeImageIndex": _activeIndex ?? 0, // ← NEW
        "authorId": user.uid,
        "username": user.displayName ?? "rebel",
        "photoUrl": user.photoURL ?? "",
        "createdAt": FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance.collection("users").doc(user.uid).set({
        "uid": user.uid,
        "username": user.displayName ?? "rebel",
        "photoUrl": user.photoURL ?? "",
      }, SetOptions(merge: true));

      if (mounted) Navigator.pop(context);
    } catch (e) {
      setState(() => _saving = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text("Failed to save: $e"),
          backgroundColor: Colors.red.withValues(alpha: 0.8),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ));
      }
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
            maxHeight: MediaQuery.of(context).size.height * 0.92),
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // drag handle
            Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 16),
            const Text("🌙 New Character",
                style: TextStyle(
                    color: kGoldLight,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 20),

            // ── CHANGED: multi-image picker replaces single image box ──
            OcImagePicker(
              existingUrls: _existingUrls,
              activeIndex: _activeIndex,
              onChange: (urls, newFiles, activeIdx) {
                setState(() {
                  _newImageFiles
                    ..clear()
                    ..addAll(newFiles);
                  _activeIndex = activeIdx;
                });
              },
            ),
            const SizedBox(height: 14),

            // ── Name ──
            _fieldWithLimit(_nameCtrl, "Character name *",
                maxLength: 20, onChanged: () => setState(() {})),
            const SizedBox(height: 10),

            // ── Age ──
            _fieldWithLimit(_ageCtrl, "OC age (e.g. 19, Ancient, Unknown)",
                maxLength: 6),
            const SizedBox(height: 10),

            // ── Quote ──
            _fieldWithLimit(_quoteCtrl, "Character quote or bio ✨",
                maxLength: 20),
            const SizedBox(height: 10),

            // ── Bio ──
            _fieldWithLimit(
                _bioCtrl, "Bio — lore, personality, rp prefs, anything...",
                maxLines: null, maxLength: 2000),
            const SizedBox(height: 10),

            // ── Tags ──
            _fieldWithLimit(
                _tagsCtrl, "Tags (comma separated, e.g. fantasy, villain)",
                maxLength: 100, onChanged: () => setState(() {})),
            const SizedBox(height: 16),

            // ── RP Status ──
            _sectionLabel("VISIBILITY"),
            const SizedBox(height: 8),
            Row(
              children: _rpOptions.map((s) {
                final isActive = _rpStatus == s;
                final color = s == "Archived" ? Colors.redAccent : kCatMemes;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _rpStatus = s),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin:
                          EdgeInsets.only(right: s != _rpOptions.last ? 8 : 0),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isActive
                            ? color.withValues(alpha: 0.18)
                            : Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: isActive
                                ? color.withValues(alpha: 0.6)
                                : Colors.white12),
                      ),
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
                            canSave
                                ? "Create Character ✦"
                                : "Add a name first 🌙",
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

  Widget _sectionLabel(String label) => Align(
      alignment: Alignment.centerLeft,
      child: Text(label,
          style: const TextStyle(
              color: Colors.white38,
              fontSize: 9,
              letterSpacing: 2,
              fontWeight: FontWeight.w600)));

  // ── your original _field() kept exactly ──
  Widget _field(TextEditingController ctrl, String hint,
          {int maxLines = 1, VoidCallback? onChanged}) =>
      TextField(
        controller: ctrl,
        maxLines: maxLines,
        onChanged: onChanged != null ? (_) => onChanged() : null,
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

// ── your original _fieldWithLimit() kept exactly ──
Widget _fieldWithLimit(TextEditingController ctrl, String hint,
        {required int maxLength, int? maxLines = 1, VoidCallback? onChanged}) =>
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
          hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25)),
          filled: true,
          fillColor: Colors.white.withValues(alpha: 0.04),
          counterStyle: TextStyle(
              color:
                  ctrl.text.length >= maxLength ? kCatMischief : Colors.white24,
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
