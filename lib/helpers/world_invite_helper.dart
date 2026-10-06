import '../constants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../themes.dart';

// ═══════════════════════════════════════════════════════════
//  WORLD INVITE HELPER
//  Deep link format: mynx://world/{portalId}
//  When app opens with this link, it navigates to that world.
//  For now we generate the link and let user share it via
//  the system share sheet.
// ═══════════════════════════════════════════════════════════

String buildWorldInviteLink(String portalId) {
  return 'mynx://world/$portalId';
}

/// Shows a bottom sheet with the invite link + copy/share button
void showInviteSheet(BuildContext context, String portalId, String worldName) {
  final link = buildWorldInviteLink(portalId);

  showModalBottomSheet(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) =>
        _InviteSheet(portalId: portalId, worldName: worldName, link: link),
  );
}

class _InviteSheet extends StatefulWidget {
  final String portalId, worldName, link;
  const _InviteSheet(
      {required this.portalId, required this.worldName, required this.link});

  @override
  State<_InviteSheet> createState() => _InviteSheetState();
}

class _InviteSheetState extends State<_InviteSheet> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
          20, 16, 20, MediaQuery.of(context).padding.bottom + 28),
      decoration: BoxDecoration(
        color: kDeep,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: kGold.withValues(alpha: 0.25)),
      ),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 38,
            height: 3,
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),

        // Title
        Row(children: [
          const Text('🔗', style: TextStyle(fontSize: 18)),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Invite to World',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800)),
              Text('Share this link to invite rebels to ${widget.worldName}',
                  style: const TextStyle(color: Colors.white38, fontSize: 11)),
            ]),
          ),
        ]),

        const SizedBox(height: 20),

        // Link display
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kGold.withValues(alpha: 0.2)),
          ),
          child: Row(children: [
            Expanded(
              child: Text(
                widget.link,
                style: const TextStyle(
                    color: kGoldLight, fontSize: 12, fontFamily: 'monospace'),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ]),
        ),

        const SizedBox(height: 14),

        // Copy button
        GestureDetector(
          onTap: () async {
            await Clipboard.setData(ClipboardData(text: widget.link));
            setState(() => _copied = true);
            Future.delayed(const Duration(seconds: 2),
                () => setState(() => _copied = false));
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              gradient: _copied
                  ? null
                  : const LinearGradient(
                      colors: [Color(0xFFB8860B), kGold, kGoldLight]),
              color: _copied ? kGold.withValues(alpha: 0.15) : null,
              borderRadius: BorderRadius.circular(30),
              border: _copied
                  ? Border.all(color: kGold.withValues(alpha: 0.4))
                  : null,
            ),
            child: Center(
              child: Text(
                _copied ? '✓ Link Copied!' : '📋 Copy Invite Link',
                style: TextStyle(
                    color: _copied ? kGoldLight : kNight,
                    fontWeight: FontWeight.w800,
                    fontSize: 14),
              ),
            ),
          ),
        ),

        const SizedBox(height: 10),

        // Info note
        Text(
          'Anyone with this link can join even if the world is private 🔒',
          style: TextStyle(
              color: Colors.white.withValues(alpha: 0.3), fontSize: 11),
          textAlign: TextAlign.center,
        ),
      ]),
    );
  }
}

/// Call this when the app receives a deep link — handles joining the world
Future<void> handleWorldInviteLink(
    BuildContext context, String portalId) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return;

  final ref = FirebaseFirestore.instance.collection('portals').doc(portalId);
  final snap = await ref.get();
  if (!snap.exists) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('This world no longer exists 🌙'),
        backgroundColor: Colors.red,
      ));
    }
    return;
  }

  final d = snap.data()!;
  final members = List<String>.from(d['members'] ?? []);
  final blocked = List<String>.from(d['blockedMembers'] ?? []);
  final worldName = d['name'] as String? ?? 'World';

  if (blocked.contains(me.uid)) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('You have been blocked from this world 🚫'),
        backgroundColor: Colors.red,
      ));
    }
    return;
  }

  if (!members.contains(me.uid)) {
    await ref.update({
      'members': FieldValue.arrayUnion([me.uid]),
      'memberNames.${me.uid}': me.displayName ?? 'rebel',
      'memberPhotos.${me.uid}': me.photoURL ?? '',
    });

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('You joined $worldName! 🌍'),
        backgroundColor: kGold.withValues(alpha: 0.9),
      ));
    }
  }
}

