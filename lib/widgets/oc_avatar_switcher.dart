// oc_avatar_switcher.dart
// Two-step picker: first choose an OC, then choose which image of that OC.
// Call showOcAvatarSwitcher() from ChatRoomPage.

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../constants.dart';

Future<String?> showOcAvatarSwitcher(BuildContext context) {
  return showModalBottomSheet<String>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => const _OcAvatarSwitcherSheet(),
  );
}

class _OcAvatarSwitcherSheet extends StatefulWidget {
  const _OcAvatarSwitcherSheet();
  @override
  State<_OcAvatarSwitcherSheet> createState() => _OcAvatarSwitcherSheetState();
}

class _OcAvatarSwitcherSheetState extends State<_OcAvatarSwitcherSheet> {
  // Step 1: which OC is selected
  QueryDocumentSnapshot<Map<String, dynamic>>? _selectedOc;
  // Step 2: which image of that OC
  String? _selectedImageUrl;

  /// All images for the currently selected OC
  List<String> get _ocImages {
    if (_selectedOc == null) return [];
    final d = _selectedOc!.data();
    final images = List<String>.from(d["images"] ?? []);
    if (images.isEmpty) {
      final legacy = d["imageUrl"] as String?;
      if (legacy != null) images.add(legacy);
    }
    return images;
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!;
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.82),
      decoration: BoxDecoration(
        color: kDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: kGold.withValues(alpha: 0.2)),
      ),
      child: Column(children: [
        const SizedBox(height: 12),
        Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),

        // ── Title ──
        const Text("🌙 Switch OC Image",
            style: TextStyle(
                color: kGoldLight, fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(
          _selectedOc == null
              ? "Pick an OC first"
              : "Now choose which image to use",
          style: TextStyle(
              color: Colors.white.withValues(alpha: 0.35), fontSize: 12),
        ),
        const SizedBox(height: 16),
        Container(height: 0.5, color: Colors.white12),

        Expanded(
          child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection("ocs")
                .where("authorId", isEqualTo: me.uid)
                .where("type", isEqualTo: "character")
                .snapshots(),
            builder: (_, snap) {
              final ocs = snap.data?.docs ?? [];
              if (ocs.isEmpty) {
                return const Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text("🌙", style: TextStyle(fontSize: 36)),
                    SizedBox(height: 8),
                    Text("No characters yet",
                        style: TextStyle(color: Colors.white38)),
                  ]),
                );
              }

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Step 1: OC grid ──
                    Text("YOUR OCS",
                        style: TextStyle(
                            color: kGold.withValues(alpha: 0.7),
                            fontSize: 9,
                            letterSpacing: 2.5,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 4,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.78,
                      ),
                      itemCount: ocs.length,
                      itemBuilder: (_, i) {
                        final d = ocs[i].data();
                        final name = d["name"] as String? ?? "?";
                        final imageUrl = d["imageUrl"] as String?;
                        final isSelected = _selectedOc?.id == ocs[i].id;
                        return GestureDetector(
                          onTap: () => setState(() {
                            _selectedOc = ocs[i];
                            _selectedImageUrl = null; // reset image choice
                          }),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? kGold
                                    : Colors.white.withValues(alpha: 0.1),
                                width: isSelected ? 2 : 1,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                          color: kGold.withValues(alpha: 0.3),
                                          blurRadius: 8)
                                    ]
                                  : [],
                            ),
                            child: Stack(children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(11),
                                child: SizedBox.expand(
                                  child: imageUrl != null
                                      ? Image.network(imageUrl,
                                          fit: BoxFit.cover)
                                      : Container(
                                          color: kRebel.withValues(alpha: 0.2),
                                          child: const Center(
                                              child: Text("🌙",
                                                  style: TextStyle(
                                                      fontSize: 20)))),
                                ),
                              ),
                              // dark gradient + name
                              Positioned.fill(
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(11),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                        colors: [
                                          Colors.transparent,
                                          kNight.withValues(alpha: 0.85),
                                        ],
                                        stops: const [0.5, 1.0],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 5,
                                left: 4,
                                right: 4,
                                child: Text(
                                  name,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isSelected
                                        ? kGoldLight
                                        : Colors.white70,
                                    fontSize: 8,
                                    fontWeight: isSelected
                                        ? FontWeight.w800
                                        : FontWeight.normal,
                                  ),
                                ),
                              ),
                              if (isSelected)
                                Positioned(
                                  top: 4,
                                  right: 4,
                                  child: Container(
                                    width: 16,
                                    height: 16,
                                    decoration: const BoxDecoration(
                                        color: kGold, shape: BoxShape.circle),
                                    child: const Icon(Icons.check,
                                        color: kNight, size: 10),
                                  ),
                                ),
                            ]),
                          ),
                        );
                      },
                    ),

                    // ── Step 2: Images of selected OC ──
                    if (_selectedOc != null) ...[
                      const SizedBox(height: 20),
                      Container(
                          height: 0.5,
                          decoration: BoxDecoration(
                              gradient: LinearGradient(colors: [
                            Colors.transparent,
                            kGold.withValues(alpha: 0.3),
                            Colors.transparent,
                          ]))),
                      const SizedBox(height: 14),
                      Row(children: [
                        Text(
                          "${(_selectedOc!.data()["name"] as String? ?? "OC").toUpperCase()} IMAGES",
                          style: TextStyle(
                              color: kRebel.withValues(alpha: 0.8),
                              fontSize: 9,
                              letterSpacing: 2.5,
                              fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          "(${_ocImages.length}/8)",
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.3),
                              fontSize: 9),
                        ),
                      ]),
                      const SizedBox(height: 10),
                      if (_ocImages.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: const Center(
                            child: Text(
                              "No images added to this OC yet.\nEdit the OC to add some! 🌙",
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: Colors.white38, fontSize: 12),
                            ),
                          ),
                        )
                      else
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 4,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                            childAspectRatio: 0.85,
                          ),
                          itemCount: _ocImages.length,
                          itemBuilder: (_, i) {
                            final url = _ocImages[i];
                            final isChosen = _selectedImageUrl == url;
                            return GestureDetector(
                              onTap: () =>
                                  setState(() => _selectedImageUrl = url),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 150),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: isChosen
                                        ? kRebel
                                        : Colors.white.withValues(alpha: 0.1),
                                    width: isChosen ? 2 : 1,
                                  ),
                                  boxShadow: isChosen
                                      ? [
                                          BoxShadow(
                                              color:
                                                  kRebel.withValues(alpha: 0.4),
                                              blurRadius: 10)
                                        ]
                                      : [],
                                ),
                                child: Stack(children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(11),
                                    child: SizedBox.expand(
                                      child:
                                          Image.network(url, fit: BoxFit.cover),
                                    ),
                                  ),
                                  if (isChosen)
                                    Positioned(
                                      top: 4,
                                      right: 4,
                                      child: Container(
                                        width: 18,
                                        height: 18,
                                        decoration: BoxDecoration(
                                          color: kRebel,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                                color: kRebel.withValues(
                                                    alpha: 0.5),
                                                blurRadius: 6)
                                          ],
                                        ),
                                        child: const Icon(Icons.check,
                                            color: Colors.white, size: 11),
                                      ),
                                    ),
                                  // "active" badge on image 0 (default)
                                  if (i == 0 && !isChosen)
                                    Positioned(
                                      bottom: 4,
                                      left: 0,
                                      right: 0,
                                      child: Center(
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 5, vertical: 2),
                                          decoration: BoxDecoration(
                                            color:
                                                kGold.withValues(alpha: 0.75),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: const Text("default",
                                              style: TextStyle(
                                                  color: kNight,
                                                  fontSize: 7,
                                                  fontWeight: FontWeight.w800)),
                                        ),
                                      ),
                                    ),
                                ]),
                              ),
                            );
                          },
                        ),
                    ],
                    const SizedBox(height: 80), // space for confirm button
                  ],
                ),
              );
            },
          ),
        ),

        // ── Confirm button ──
        Padding(
          padding: EdgeInsets.fromLTRB(
              16, 8, 16, MediaQuery.of(context).padding.bottom + 16),
          child: GestureDetector(
            onTap: _selectedImageUrl == null
                ? null
                : () => Navigator.pop(context, _selectedImageUrl),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 15),
              decoration: BoxDecoration(
                gradient: _selectedImageUrl != null
                    ? const LinearGradient(
                        colors: [Color(0xFFB8860B), kGold, kGoldLight])
                    : null,
                color: _selectedImageUrl == null
                    ? Colors.white.withValues(alpha: 0.06)
                    : null,
                borderRadius: BorderRadius.circular(30),
                boxShadow: _selectedImageUrl != null
                    ? [
                        BoxShadow(
                            color: kGold.withValues(alpha: 0.35),
                            blurRadius: 16)
                      ]
                    : [],
              ),
              child: Center(
                child: Text(
                  _selectedOc == null
                      ? "Select an OC first 🌙"
                      : _selectedImageUrl == null
                          ? "Now pick an image ✦"
                          : "Use this image ✦",
                  style: TextStyle(
                    color: _selectedImageUrl != null ? kNight : Colors.white24,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}
