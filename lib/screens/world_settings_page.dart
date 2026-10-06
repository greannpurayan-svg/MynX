import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../constants.dart';
import '../helpers/image_helpers.dart';
import 'roles_settings_page.dart';
import 'portal_channels_view.dart';

// ═══════════════════════════════════════════════════════════
//  WORLD SETTINGS PAGE  — permission-based single panel
//  Changes:
//  • Settings gear always visible; content gated by permissions
//  • No-role member: sees world preview (read-only) + Leave World only
//  • Permissioned role: sees unlocked rows matching their perms
//  • Owner: sees everything
// ═══════════════════════════════════════════════════════════
class WorldSettingsPage extends StatelessWidget {
  final String portalId;
  const WorldSettingsPage({required this.portalId, super.key});

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!;

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('portals')
          .doc(portalId)
          .snapshots(),
      builder: (_, snap) {
        if (!snap.hasData) {
          return const Scaffold(
            backgroundColor: kNight,
            body: Center(child: CircularProgressIndicator(color: kGold)),
          );
        }

        final d = snap.data!.data() ?? {};
        final ownerId = d['createdBy'] as String? ?? '';
        final isOwner = me.uid == ownerId;
        final name = d['name'] as String? ?? 'Portal';
        final bannerUrl = d['bannerUrl'] as String?;
        final photoUrl = d['photoUrl'] as String?;
        final memberCount = List<String>.from(d['members'] ?? []).length;
        final roles = List<Map<String, dynamic>>.from(
            (d['roles'] as List?)?.map((e) => Map<String, dynamic>.from(e)) ??
                []);
        final memberRoles = Map<String, dynamic>.from(d['memberRoles'] ?? {});

        // Get this user's merged permissions
        final perms = getMemberPermissions(
          uid: me.uid,
          memberRoles: memberRoles,
          roles: roles,
          isOwner: isOwner,
        );

        final canEditWorldInfo = perms['canEditWorldInfo'] == true;
        final canManageChannels = perms['canManageChannels'] == true ||
            perms['canCreateChannels'] == true;
        final canManageMembers = perms['canManageMembers'] == true ||
            perms['canKick'] == true ||
            perms['canBlock'] == true;
        final canManageRoles = perms['canManageRoles'] == true;
        final canAssignRoles = perms['canAssignRoles'] == true;

        // Does this user have ANY elevated permission?
        final hasAnyPerm = canEditWorldInfo ||
            canManageChannels ||
            canManageMembers ||
            canManageRoles ||
            canAssignRoles ||
            isOwner;

        return Scaffold(
          backgroundColor: kNight,
          body: CustomScrollView(
            slivers: [
              // ── Banner + header ──
              // NOTE: avatar/banner taps only active if canEditWorldInfo || isOwner
              SliverToBoxAdapter(
                child: _WorldHeader(
                  name: name,
                  bannerUrl: bannerUrl,
                  photoUrl: photoUrl,
                  memberCount: memberCount,
                  isOwner: isOwner,
                  canEdit: canEditWorldInfo || isOwner,
                  portalId: portalId,
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 36, 16, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── READ-ONLY PREVIEW for no-role members ──
                      if (!hasAnyPerm) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.07)),
                          ),
                          child: Row(children: [
                            Container(
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(colors: [
                                  kRebel.withValues(alpha: 0.6),
                                  kGold.withValues(alpha: 0.4),
                                ]),
                              ),
                              child: photoUrl != null && photoUrl.isNotEmpty
                                  ? ClipOval(
                                      child: Image.network(photoUrl,
                                          fit: BoxFit.cover))
                                  : Center(
                                      child: Text(
                                        name
                                            .substring(
                                                0, name.length.clamp(0, 2))
                                            .toUpperCase(),
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w800),
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(name,
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 3),
                                  Text('$memberCount members',
                                      style: const TextStyle(
                                          color: Colors.white38, fontSize: 12)),
                                ],
                              ),
                            ),
                            const Icon(Icons.lock_outline,
                                color: Colors.white24, size: 16),
                          ]),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'You don\'t have edit permissions for this world.',
                          style: TextStyle(color: Colors.white24, fontSize: 11),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 32),
                      ],

                      // ── SETTINGS section ──
                      if (hasAnyPerm) ...[
                        _sectionLabel('Settings'),
                        const SizedBox(height: 8),
                      ],

                      if (canEditWorldInfo)
                        _SettingsRow(
                          icon: Icons.info_outline_rounded,
                          label: 'Information',
                          subtitle: 'Name, banner, description, tags',
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    _EditWorldPage(portalId: portalId),
                              )),
                        ),

                      if (isOwner)
                        _SettingsRow(
                          icon: Icons.tune_rounded,
                          label: 'World Manage',
                          subtitle: 'Visibility, join settings',
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    _WorldManagePage(portalId: portalId),
                              )),
                        ),

                      if (canManageChannels)
                        _SettingsRow(
                          icon: Icons.tag_rounded,
                          label: 'Channels',
                          subtitle: 'Add, edit or delete channels',
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    _ChannelsSettingsPage(portalId: portalId),
                              )),
                        ),

                      // ── USER MANAGEMENT section ──
                      if (canManageMembers ||
                          canManageRoles ||
                          canAssignRoles ||
                          isOwner) ...[
                        const SizedBox(height: 20),
                        _sectionLabel('User Management'),
                        const SizedBox(height: 8),
                      ],

                      if (canManageMembers || canAssignRoles || isOwner)
                        _SettingsRow(
                          icon: Icons.people_outline_rounded,
                          label: 'Members',
                          subtitle: '$memberCount members',
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => _MembersPage(
                                  portalId: portalId,
                                  canManageMembers: canManageMembers,
                                  canAssignRoles: canAssignRoles,
                                  isOwner: isOwner,
                                ),
                              )),
                        ),

                      if (canManageRoles || isOwner)
                        _SettingsRow(
                          icon: Icons.local_offer_outlined,
                          label: 'Roles',
                          subtitle: '${roles.length} custom roles',
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    RolesSettingsPage(portalId: portalId),
                              )),
                        ),

                      if (isOwner)
                        _SettingsRow(
                          icon: Icons.block_outlined,
                          label: 'Block List',
                          subtitle: 'Blocked members',
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    _BlockListPage(portalId: portalId),
                              )),
                        ),

                      // ── LEAVE / DELETE ──
                      const SizedBox(height: 32),

                      if (!isOwner)
                        _DangerButton(
                          label: 'Leave World',
                          icon: Icons.exit_to_app_rounded,
                          color: Colors.redAccent,
                          onTap: () => _confirmLeave(context, portalId, me.uid),
                        ),

                      if (isOwner)
                        _DangerButton(
                          label: 'Delete World',
                          icon: Icons.delete_forever_rounded,
                          color: Colors.red,
                          onTap: () => _confirmDelete(context, portalId, d),
                        ),

                      const SizedBox(height: 48),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _sectionLabel(String text) => Text(
        text,
        style: const TextStyle(
          color: Colors.white38,
          fontSize: 11,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700,
        ),
      );

  Future<void> _confirmLeave(
      BuildContext context, String portalId, String uid) async {
    final confirm = await _showConfirmDialog(
      context,
      title: 'Leave World?',
      body: 'You can rejoin later if the world is public.',
      confirmLabel: 'Leave',
      confirmColor: Colors.redAccent,
    );
    if (confirm != true) return;
    await FirebaseFirestore.instance
        .collection('portals')
        .doc(portalId)
        .update({
      'members': FieldValue.arrayRemove([uid]),
      'memberNames.$uid': FieldValue.delete(),
      'memberPhotos.$uid': FieldValue.delete(),
    });
    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _confirmDelete(
      BuildContext context, String portalId, Map<String, dynamic> d) async {
    final confirm = await _showConfirmDialog(
      context,
      title: 'Delete World?',
      body:
          'This permanently deletes the world and all its channels. This cannot be undone.',
      confirmLabel: 'Delete',
      confirmColor: Colors.red,
    );
    if (confirm != true) return;

    final portalRef =
        FirebaseFirestore.instance.collection('portals').doc(portalId);
    final channels = List<Map<String, dynamic>>.from(
        (d['channels'] as List?)?.map((e) => Map<String, dynamic>.from(e)) ??
            []);
    for (final ch in channels) {
      final chId = ch['id'] as String? ?? '';
      if (chId.isEmpty) continue;
      final msgs = await FirebaseFirestore.instance
          .collection('portals')
          .doc(portalId)
          .collection('channels')
          .doc(chId)
          .collection('messages')
          .get();
      final batch = FirebaseFirestore.instance.batch();
      for (final m in msgs.docs) batch.delete(m.reference);
      await batch.commit();
    }
    await portalRef.delete();
    if (context.mounted) Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<bool?> _showConfirmDialog(
    BuildContext context, {
    required String title,
    required String body,
    required String confirmLabel,
    required Color confirmColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: kDeep,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: confirmColor.withValues(alpha: 0.3)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(title,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(body,
                style: const TextStyle(
                    color: Colors.white54, fontSize: 13, height: 1.5),
                textAlign: TextAlign.center),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white38,
                    side:
                        BorderSide(color: Colors.white.withValues(alpha: 0.1)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context, true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: confirmColor.withValues(alpha: 0.85),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  child: Text(confirmLabel),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  World Header
//  • canEdit=true  → tapping avatar or banner opens image picker
//  • canEdit=false → taps do nothing (read-only for regular members)
// ─────────────────────────────────────────────
class _WorldHeader extends StatelessWidget {
  final String name, portalId;
  final String? bannerUrl, photoUrl;
  final int memberCount;
  final bool isOwner;
  final bool canEdit;

  const _WorldHeader({
    required this.name,
    required this.portalId,
    required this.bannerUrl,
    required this.photoUrl,
    required this.memberCount,
    required this.isOwner,
    required this.canEdit,
  });

  Future<void> _pickAndUploadBanner(BuildContext context) async {
    final f = await pickImage();
    if (f == null) return;
    final url = await uploadImage(
        f, 'portals/banner_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await FirebaseFirestore.instance
        .collection('portals')
        .doc(portalId)
        .update({'bannerUrl': url});
  }

  Future<void> _pickAndUploadPhoto(BuildContext context) async {
    final f = await pickImage();
    if (f == null) return;
    final url = await uploadImage(
        f, 'portals/photo_${DateTime.now().millisecondsSinceEpoch}.jpg');
    await FirebaseFirestore.instance
        .collection('portals')
        .doc(portalId)
        .update({'photoUrl': url});
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Banner — tappable only when canEdit
        GestureDetector(
          onTap: canEdit ? () => _pickAndUploadBanner(context) : null,
          child: Container(
            height: 160,
            width: double.infinity,
            decoration: BoxDecoration(
              color: kDeep,
              image: bannerUrl != null
                  ? DecorationImage(
                      image: NetworkImage(bannerUrl!),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                          Colors.black.withValues(alpha: 0.35),
                          BlendMode.darken),
                    )
                  : null,
            ),
            child: Stack(
              children: [
                if (bannerUrl == null)
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        kRebel.withValues(alpha: 0.3),
                        kGold.withValues(alpha: 0.15),
                      ]),
                    ),
                  ),
                // Edit hint overlay
                if (canEdit)
                  Positioned(
                    right: 12,
                    bottom: 68,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.5),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child:
                          const Row(mainAxisSize: MainAxisSize.min, children: [
                        Icon(Icons.camera_alt_outlined,
                            color: Colors.white60, size: 12),
                        SizedBox(width: 4),
                        Text('Change cover',
                            style:
                                TextStyle(color: Colors.white60, fontSize: 10)),
                      ]),
                    ),
                  ),
              ],
            ),
          ),
        ),

        // Back button
        Positioned(
          top: MediaQuery.of(context).padding.top + 8,
          left: 12,
          child: GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: 0.4),
              ),
              child: const Icon(Icons.arrow_back_ios_new,
                  color: Colors.white70, size: 16),
            ),
          ),
        ),

        // Title
        Positioned(
          top: MediaQuery.of(context).padding.top + 16,
          left: 0,
          right: 0,
          child: const Center(
            child: Text('World Setting',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
          ),
        ),

        // Avatar — tappable only when canEdit
        Positioned(
          bottom: -28,
          left: 0,
          right: 0,
          child: Column(children: [
            GestureDetector(
              onTap: canEdit ? () => _pickAndUploadPhoto(context) : null,
              child: Stack(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: kNight, width: 3),
                      gradient: LinearGradient(colors: [
                        kRebel.withValues(alpha: 0.6),
                        kGold.withValues(alpha: 0.4),
                      ]),
                    ),
                    child: photoUrl != null && photoUrl!.isNotEmpty
                        ? ClipOval(
                            child: Image.network(photoUrl!, fit: BoxFit.cover))
                        : Center(
                            child: Text(
                              name
                                  .substring(0, name.length.clamp(0, 2))
                                  .toUpperCase(),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800),
                            ),
                          ),
                  ),
                  // Camera badge when editable
                  if (canEdit)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: kGold,
                          shape: BoxShape.circle,
                          border: Border.all(color: kNight, width: 1.5),
                        ),
                        child: const Icon(Icons.camera_alt,
                            color: kNight, size: 12),
                      ),
                    ),
                ],
              ),
            ),
          ]),
        ),

        // Height filler
        const SizedBox(height: 160),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  Settings Row (unchanged)
// ─────────────────────────────────────────────
class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String label, subtitle;
  final VoidCallback onTap;

  const _SettingsRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
        ),
        child: Row(children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: Colors.white70, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(subtitle,
                  style: const TextStyle(color: Colors.white38, fontSize: 11)),
            ]),
          ),
          const Icon(Icons.chevron_right, color: Colors.white24, size: 18),
        ]),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Danger Button (unchanged)
// ─────────────────────────────────────────────
class _DangerButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _DangerButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 14, fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  EDIT WORLD PAGE (unchanged)
// ═══════════════════════════════════════════════════════════
class _EditWorldPage extends StatefulWidget {
  final String portalId;
  const _EditWorldPage({required this.portalId});
  @override
  State<_EditWorldPage> createState() => _EditWorldPageState();
}

class _EditWorldPageState extends State<_EditWorldPage> {
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _tagsCtrl = TextEditingController();
  File? _photo;
  File? _banner;
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _tagsCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    if (_loaded) return;
    final snap = await FirebaseFirestore.instance
        .collection('portals')
        .doc(widget.portalId)
        .get();
    final d = snap.data() ?? {};
    _nameCtrl.text = d['name'] as String? ?? '';
    _descCtrl.text = d['description'] as String? ?? '';
    final tags = List<String>.from(d['tags'] ?? []);
    _tagsCtrl.text = tags.join(', ');
    setState(() => _loaded = true);
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);

    String? photoUrl, bannerUrl;
    if (_photo != null)
      photoUrl = await uploadImage(_photo!,
          'portals/photo_${DateTime.now().millisecondsSinceEpoch}.jpg');
    if (_banner != null)
      bannerUrl = await uploadImage(_banner!,
          'portals/banner_${DateTime.now().millisecondsSinceEpoch}.jpg');

    final rawTags = _tagsCtrl.text.trim();
    final tags = rawTags.isEmpty
        ? <String>[]
        : rawTags
            .split(',')
            .map((t) => t.trim())
            .where((t) => t.isNotEmpty)
            .toList();

    final updates = <String, dynamic>{
      'name': name,
      'description': _descCtrl.text.trim(),
      'tags': tags
    };
    if (photoUrl != null) updates['photoUrl'] = photoUrl;
    if (bannerUrl != null) updates['bannerUrl'] = bannerUrl;

    await FirebaseFirestore.instance
        .collection('portals')
        .doc(widget.portalId)
        .update(updates);
    setState(() => _saving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('World updated ✨'),
        backgroundColor: kGold.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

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
        title: const Text('Information',
            style: TextStyle(
                color: kGoldLight, fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: FutureBuilder(
          future: _load(),
          builder: (_, __) => !_loaded
              ? const Center(child: CircularProgressIndicator(color: kGold))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Banner
                        GestureDetector(
                          onTap: () async {
                            final f = await pickImage();
                            if (f != null) setState(() => _banner = f);
                          },
                          child: Container(
                            height: 120,
                            width: double.infinity,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              color: Colors.white.withValues(alpha: 0.04),
                              border: Border.all(
                                  color: kRebel.withValues(alpha: 0.25)),
                              image: _banner != null
                                  ? DecorationImage(
                                      image: FileImage(_banner!),
                                      fit: BoxFit.cover)
                                  : null,
                            ),
                            child: _banner == null
                                ? const Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                        Icon(Icons.panorama_outlined,
                                            color: kRebelLight, size: 26),
                                        SizedBox(height: 4),
                                        Text('Change cover',
                                            style: TextStyle(
                                                color: Colors.white38,
                                                fontSize: 12)),
                                      ])
                                : Container(
                                    decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        color: Colors.black38),
                                    child: const Center(
                                        child: Text('Tap to change',
                                            style: TextStyle(
                                                color: Colors.white60,
                                                fontSize: 12)))),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Icon
                        Row(children: [
                          GestureDetector(
                            onTap: () async {
                              final f = await pickImage();
                              if (f != null) setState(() => _photo = f);
                            },
                            child: Container(
                              width: 64,
                              height: 64,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                gradient: LinearGradient(colors: [
                                  kRebel.withValues(alpha: 0.5),
                                  kGold.withValues(alpha: 0.3)
                                ]),
                                border: Border.all(
                                    color: kGold.withValues(alpha: 0.3)),
                              ),
                              child: _photo != null
                                  ? ClipRRect(
                                      borderRadius: BorderRadius.circular(16),
                                      child: Image.file(_photo!,
                                          fit: BoxFit.cover))
                                  : const Center(
                                      child: Icon(Icons.camera_alt_outlined,
                                          color: Colors.white54, size: 22)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Text('World Icon',
                              style: TextStyle(
                                  color: Colors.white54, fontSize: 13)),
                        ]),
                        const SizedBox(height: 20),

                        _label('WORLD NAME'),
                        const SizedBox(height: 6),
                        _field(
                            controller: _nameCtrl,
                            hint: 'World name...',
                            maxLength: 60),
                        const SizedBox(height: 16),

                        _label('DESCRIPTION'),
                        const SizedBox(height: 6),
                        _field(
                            controller: _descCtrl,
                            hint: 'Describe your world...',
                            maxLines: 4,
                            maxLength: 500),
                        const SizedBox(height: 16),

                        _label('TAGS'),
                        const SizedBox(height: 6),
                        _field(
                            controller: _tagsCtrl,
                            hint: 'Fantasy, Mystery...',
                            maxLength: 200),
                        const SizedBox(height: 24),

                        GestureDetector(
                          onTap: _saving ? null : _save,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 15),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [
                                Color(0xFFB8860B),
                                kGold,
                                kGoldLight
                              ]),
                              borderRadius: BorderRadius.circular(30),
                            ),
                            child: Center(
                                child: _saving
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(
                                            color: kNight, strokeWidth: 2))
                                    : const Text('Save Changes',
                                        style: TextStyle(
                                            color: kNight,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15))),
                          ),
                        ),
                        const SizedBox(height: 40),
                      ]),
                )),
    );
  }

  Widget _label(String text) => Text(text,
      style: const TextStyle(
          color: Colors.white38,
          fontSize: 10,
          letterSpacing: 1.5,
          fontWeight: FontWeight.w700));

  Widget _field(
          {required TextEditingController controller,
          required String hint,
          int maxLines = 1,
          int? maxLength}) =>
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
              borderSide: BorderSide(color: kRebel.withValues(alpha: 0.2))),
          focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: const BorderSide(color: kRebel)),
        ),
      );
}

// ═══════════════════════════════════════════════════════════
//  WORLD MANAGE PAGE (unchanged)
// ═══════════════════════════════════════════════════════════
class _WorldManagePage extends StatelessWidget {
  final String portalId;
  const _WorldManagePage({required this.portalId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios,
                size: 16, color: Colors.white70),
            onPressed: () => Navigator.pop(context)),
        title: const Text('World Manage',
            style: TextStyle(
                color: kGoldLight, fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('portals')
            .doc(portalId)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator(color: kGold));
          final d = snap.data!.data() ?? {};
          final isPublic = d['isPublic'] as bool? ?? true;

          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              _sectionHeader('Join'),
              const SizedBox(height: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(16),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.07)),
                ),
                child: Row(children: [
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        const Text('Public',
                            style: TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text('World will be recommended in main board',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.4),
                                fontSize: 11)),
                      ])),
                  Switch(
                    value: isPublic,
                    onChanged: (v) => FirebaseFirestore.instance
                        .collection('portals')
                        .doc(portalId)
                        .update({'isPublic': v}),
                    activeColor: kGold,
                    activeTrackColor: kGold.withValues(alpha: 0.3),
                    inactiveTrackColor: Colors.white.withValues(alpha: 0.08),
                    inactiveThumbColor: Colors.white38,
                  ),
                ]),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionHeader(String text) => Text(text,
      style: const TextStyle(
          color: Colors.white38,
          fontSize: 11,
          letterSpacing: 1.2,
          fontWeight: FontWeight.w700));
}

// ═══════════════════════════════════════════════════════════
//  CHANNELS SETTINGS PAGE
//  Change: "Who can chat" now loads custom roles dynamically
// ═══════════════════════════════════════════════════════════
class _ChannelsSettingsPage extends StatelessWidget {
  final String portalId;
  const _ChannelsSettingsPage({required this.portalId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios,
                size: 16, color: Colors.white70),
            onPressed: () => Navigator.pop(context)),
        title: const Text('Channels',
            style: TextStyle(
                color: kGoldLight, fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('portals')
            .doc(portalId)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator(color: kGold));
          final d = snap.data!.data() ?? {};
          final channels = List<Map<String, dynamic>>.from(
              (d['channels'] as List?)
                      ?.map((e) => Map<String, dynamic>.from(e)) ??
                  []);
          // Pass roles so the channel sheet can show them
          final roles = List<Map<String, dynamic>>.from(
              (d['roles'] as List?)?.map((e) => Map<String, dynamic>.from(e)) ??
                  []);

          return Column(children: [
            Expanded(
              child: channels.isEmpty
                  ? const Center(
                      child: Text('No channels yet',
                          style: TextStyle(color: Colors.white38)))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 80),
                      itemCount: channels.length,
                      itemBuilder: (_, i) {
                        final ch = channels[i];
                        final chName = ch['name'] as String? ?? 'channel';
                        final isLocked = ch['locked'] == true;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.04),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: Colors.white.withValues(alpha: 0.08)),
                          ),
                          child: Row(children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.06)),
                              child: const Center(
                                  child: Text('#',
                                      style: TextStyle(
                                          color: Colors.white54,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700))),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(chName,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600))),
                            if (isLocked)
                              const Icon(Icons.lock_outline,
                                  color: Colors.white24, size: 14),
                            const SizedBox(width: 8),
                            GestureDetector(
                              onTap: () => _showEditChannel(
                                  context, portalId, channels, i, roles),
                              child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                      color: kGold.withValues(alpha: 0.1),
                                      borderRadius: BorderRadius.circular(8)),
                                  child: const Icon(Icons.edit_outlined,
                                      color: kGoldLight, size: 14)),
                            ),
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () async {
                                final updated =
                                    List<Map<String, dynamic>>.from(channels)
                                      ..removeAt(i);
                                await FirebaseFirestore.instance
                                    .collection('portals')
                                    .doc(portalId)
                                    .update({'channels': updated});
                              },
                              child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(8)),
                                  child: const Icon(Icons.delete_outline,
                                      color: Colors.redAccent, size: 14)),
                            ),
                          ]),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
              child: GestureDetector(
                onTap: channels.length >= 10
                    ? null
                    : () => _showAddChannel(context, portalId, channels, roles),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: channels.length >= 10 ? 0.35 : 1.0,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: kGold.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: kGold.withValues(alpha: 0.25)),
                    ),
                    child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.add,
                              color: kGoldLight.withValues(alpha: 0.8),
                              size: 16),
                          const SizedBox(width: 6),
                          Text(
                            channels.length >= 10
                                ? 'Channel limit reached (10)'
                                : 'Add Channel',
                            style: TextStyle(
                                color: kGoldLight.withValues(alpha: 0.8),
                                fontSize: 13,
                                fontWeight: FontWeight.w700),
                          ),
                        ]),
                  ),
                ),
              ),
            ),
          ]);
        },
      ),
    );
  }

  void _showAddChannel(BuildContext context, String portalId,
      List<Map<String, dynamic>> existing, List<Map<String, dynamic>> roles) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddChannelSheet(
          portalId: portalId, existing: existing, roles: roles),
    );
  }

  void _showEditChannel(
      BuildContext context,
      String portalId,
      List<Map<String, dynamic>> channels,
      int index,
      List<Map<String, dynamic>> roles) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddChannelSheet(
          portalId: portalId,
          existing: channels,
          editIndex: index,
          editData: channels[index],
          roles: roles),
    );
  }
}

// ─────────────────────────────────────────────
//  Add / Edit Channel Sheet
//  Change: "Who can chat" shows custom roles from the portal
// ─────────────────────────────────────────────
class _AddChannelSheet extends StatefulWidget {
  final String portalId;
  final List<Map<String, dynamic>> existing;
  final List<Map<String, dynamic>> roles; // <-- NEW: custom roles
  final int? editIndex;
  final Map<String, dynamic>? editData;
  const _AddChannelSheet(
      {required this.portalId,
      required this.existing,
      required this.roles,
      this.editIndex,
      this.editData});
  @override
  State<_AddChannelSheet> createState() => _AddChannelSheetState();
}

class _AddChannelSheetState extends State<_AddChannelSheet> {
  final _nameCtrl = TextEditingController();
  bool _locked = false;
  // allowedRoles stores a role id OR 'everyone'
  String _allowedRoles = 'everyone';
  bool _saving = false;

  bool get _isEditing => widget.editIndex != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing && widget.editData != null) {
      _nameCtrl.text = widget.editData!['name'] as String? ?? '';
      _locked = widget.editData!['locked'] == true;
      _allowedRoles = widget.editData!['allowedRoles'] as String? ?? 'everyone';
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;
    setState(() => _saving = true);

    final channels = List<Map<String, dynamic>>.from(widget.existing);
    final channelData = {
      'id': _isEditing
          ? (widget.editData!['id'] as String? ??
              DateTime.now().millisecondsSinceEpoch.toString())
          : DateTime.now().millisecondsSinceEpoch.toString(),
      'name': name,
      'locked': _locked,
      'allowedRoles': _allowedRoles,
    };

    if (_isEditing)
      channels[widget.editIndex!] = channelData;
    else
      channels.add(channelData);

    await FirebaseFirestore.instance
        .collection('portals')
        .doc(widget.portalId)
        .update({'channels': channels});
    setState(() => _saving = false);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, MediaQuery.of(context).padding.bottom + 28),
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 38,
              height: 3,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Text(_isEditing ? '✏️ Edit Channel' : '# New Channel',
              style: const TextStyle(
                  color: kGoldLight,
                  fontSize: 15,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          TextField(
            controller: _nameCtrl,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Channel name...',
              hintStyle: TextStyle(
                  color: Colors.white.withValues(alpha: 0.3), fontSize: 13),
              prefixText: '#  ',
              prefixStyle: const TextStyle(color: kGoldLight, fontSize: 14),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.05),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: kGold.withValues(alpha: 0.2))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: kGold)),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(14),
                border:
                    Border.all(color: Colors.white.withValues(alpha: 0.08))),
            child: Row(children: [
              const Icon(Icons.lock_outline, color: Colors.white38, size: 16),
              const SizedBox(width: 10),
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    const Text('Read Only (Locked)',
                        style: TextStyle(
                            color: Colors.white70,
                            fontSize: 13,
                            fontWeight: FontWeight.w600)),
                    Text('Nobody can send messages',
                        style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.3),
                            fontSize: 11)),
                  ])),
              Switch(
                  value: _locked,
                  onChanged: (v) => setState(() => _locked = v),
                  activeColor: kGold,
                  activeTrackColor: kGold.withValues(alpha: 0.3),
                  inactiveTrackColor: Colors.white.withValues(alpha: 0.08),
                  inactiveThumbColor: Colors.white38),
            ]),
          ),
          const SizedBox(height: 12),
          const Align(
              alignment: Alignment.centerLeft,
              child: Text('WHO CAN CHAT',
                  style: TextStyle(
                      color: Colors.white38,
                      fontSize: 10,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700))),
          const SizedBox(height: 8),
          // Dynamic role chips: "Everyone" always pinned, then custom roles
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                // Everyone always first
                _roleChip('Everyone', 'everyone', null),
                // Custom roles
                ...widget.roles.map((r) {
                  final id = r['id'] as String? ?? '';
                  final label = r['name'] as String? ?? 'Role';
                  final colorHex = r['color'] as String? ?? '#7B4DE8';
                  final color = _hexToColor(colorHex);
                  return Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: _roleChip(label, id, color),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 20),
          GestureDetector(
            onTap: _saving ? null : _save,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFB8860B), kGold, kGoldLight]),
                borderRadius: BorderRadius.circular(30),
              ),
              child: Center(
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              color: kNight, strokeWidth: 2))
                      : Text(_isEditing ? 'Save Changes' : 'Create Channel',
                          style: const TextStyle(
                              color: kNight,
                              fontWeight: FontWeight.w800,
                              fontSize: 14))),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _roleChip(String label, String value, Color? accentColor) {
    final isSelected = _allowedRoles == value;
    final color = accentColor ?? kRebel;
    return GestureDetector(
      onTap: () => setState(() => _allowedRoles = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: isSelected
              ? color.withValues(alpha: 0.2)
              : Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: isSelected
                  ? color.withValues(alpha: 0.6)
                  : Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (accentColor != null) ...[
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? color : Colors.white24),
            ),
            const SizedBox(width: 5),
          ],
          Text(label,
              style: TextStyle(
                  color: isSelected ? color : Colors.white38,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
        ]),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  MEMBERS PAGE  (permission-aware)
//  Change: member rows show colored role badges
// ═══════════════════════════════════════════════════════════
class _MembersPage extends StatefulWidget {
  final String portalId;
  final bool canManageMembers, canAssignRoles, isOwner;
  const _MembersPage(
      {required this.portalId,
      required this.canManageMembers,
      required this.canAssignRoles,
      required this.isOwner});
  @override
  State<_MembersPage> createState() => _MembersPageState();
}

class _MembersPageState extends State<_MembersPage> {
  String _filter = 'everyone';
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser!;

    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios,
                size: 16, color: Colors.white70),
            onPressed: () => Navigator.pop(context)),
        title: const Text('Members',
            style: TextStyle(
                color: kGoldLight, fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('portals')
            .doc(widget.portalId)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator(color: kGold));
          final d = snap.data!.data() ?? {};
          final members = List<String>.from(d['members'] ?? []);
          final memberNames = Map<String, dynamic>.from(d['memberNames'] ?? {});
          final memberPhotos =
              Map<String, dynamic>.from(d['memberPhotos'] ?? {});
          final ownerId = d['createdBy'] as String? ?? '';
          final roles = List<Map<String, dynamic>>.from(
              (d['roles'] as List?)?.map((e) => Map<String, dynamic>.from(e)) ??
                  []);
          final memberRoles = Map<String, dynamic>.from(d['memberRoles'] ?? {});

          var filtered = members.where((uid) {
            if (_filter == 'everyone') return true;
            final assignedRoleIds = List<String>.from(memberRoles[uid] ?? []);
            return assignedRoleIds.contains(_filter);
          }).where((uid) {
            if (_search.isEmpty) return true;
            final name = (memberNames[uid] as String? ?? '').toLowerCase();
            return name.contains(_search.toLowerCase());
          }).toList();

          return Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
              child: Column(children: [
                // Search
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white12)),
                  child: Row(children: [
                    const Icon(Icons.search, color: Colors.white24, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        style:
                            const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: const InputDecoration(
                            hintText: 'Search members...',
                            hintStyle:
                                TextStyle(color: Colors.white24, fontSize: 13),
                            border: InputBorder.none,
                            isDense: true,
                            contentPadding: EdgeInsets.zero),
                        onChanged: (v) => setState(() => _search = v),
                      ),
                    ),
                  ]),
                ),
                const SizedBox(height: 10),
                // Role filter pills
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(children: [
                    _filterChip('Everyone', 'everyone'),
                    ...roles.map((r) {
                      final roleId = r['id'] as String? ?? '';
                      final roleName = r['name'] as String? ?? '';
                      return Row(mainAxisSize: MainAxisSize.min, children: [
                        const SizedBox(width: 8),
                        _filterChip(roleName, roleId),
                      ]);
                    }),
                  ]),
                ),
              ]),
            ),

            // Member count header
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 8),
              child: Row(children: [
                Text('Members(${members.length})',
                    style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
              ]),
            ),

            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
                itemCount: filtered.length,
                itemBuilder: (_, i) {
                  final uid = filtered[i];
                  final name = memberNames[uid] as String? ?? 'rebel';
                  final photo = memberPhotos[uid] as String?;
                  final isThisOwner = uid == ownerId;
                  final assignedRoleIds =
                      List<String>.from(memberRoles[uid] ?? []);
                  final assignedRoles = roles
                      .where((r) => assignedRoleIds.contains(r['id']))
                      .toList();

                  final canManageThisMember =
                      (widget.canManageMembers || widget.isOwner) &&
                          uid != me.uid &&
                          !isThisOwner;
                  final canAssignToThisMember =
                      (widget.canAssignRoles || widget.isOwner) && !isThisOwner;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.03),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.06)),
                    ),
                    child: Row(children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: LinearGradient(colors: [
                              kRebel.withValues(alpha: 0.5),
                              kGold.withValues(alpha: 0.4)
                            ])),
                        child: photo != null && photo.isNotEmpty
                            ? ClipOval(
                                child: Image.network(photo, fit: BoxFit.cover))
                            : const Center(
                                child:
                                    Text('🌙', style: TextStyle(fontSize: 16))),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(children: [
                                Text('@$name',
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700)),
                                if (isThisOwner) ...[
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                        color: kGold.withValues(alpha: 0.15),
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(
                                            color:
                                                kGold.withValues(alpha: 0.4))),
                                    child: const Text('👑 Owner',
                                        style: TextStyle(
                                            color: kGoldLight,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w700)),
                                  ),
                                ],
                              ]),
                              // Role badges — colored with the role's color
                              if (assignedRoles.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Wrap(
                                    spacing: 4,
                                    runSpacing: 4,
                                    children: assignedRoles.map((r) {
                                      final color = _hexToColor(
                                          r['color'] as String? ?? '#7B4DE8');
                                      final roleName =
                                          r['name'] as String? ?? '';
                                      return Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                            color:
                                                color.withValues(alpha: 0.15),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                            border: Border.all(
                                                color: color.withValues(
                                                    alpha: 0.3))),
                                        child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                  width: 6,
                                                  height: 6,
                                                  decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: color)),
                                              const SizedBox(width: 4),
                                              Text(roleName,
                                                  style: TextStyle(
                                                      // Use the role's color for text too
                                                      color: color,
                                                      fontSize: 9,
                                                      fontWeight:
                                                          FontWeight.w600)),
                                            ]),
                                      );
                                    }).toList()),
                              ],
                            ]),
                      ),
                      if (canManageThisMember || canAssignToThisMember)
                        GestureDetector(
                          onTap: () => _showMemberMenu(
                              context,
                              uid,
                              name,
                              photo,
                              canManageThisMember,
                              canAssignToThisMember),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(8)),
                            child: const Icon(Icons.more_vert,
                                color: Colors.white38, size: 18),
                          ),
                        ),
                    ]),
                  );
                },
              ),
            ),
          ]);
        },
      ),
    );
  }

  void _showMemberMenu(BuildContext context, String uid, String name,
      String? photo, bool canManage, bool canAssign) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, MediaQuery.of(context).padding.bottom + 28),
        decoration: BoxDecoration(
            color: kDeep,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border.all(color: kGold.withValues(alpha: 0.2))),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 38,
              height: 3,
              decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Row(children: [
            Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(colors: [
                      kRebel.withValues(alpha: 0.5),
                      kGold.withValues(alpha: 0.4)
                    ])),
                child: photo != null && photo.isNotEmpty
                    ? ClipOval(child: Image.network(photo, fit: BoxFit.cover))
                    : const Center(
                        child: Text('🌙', style: TextStyle(fontSize: 14)))),
            const SizedBox(width: 10),
            Text('@$name',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 16),
          if (canAssign)
            _menuAction(
                icon: Icons.local_offer_outlined,
                color: kGoldLight,
                label: 'Assign Roles',
                onTap: () {
                  Navigator.pop(context);
                  showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.transparent,
                      isScrollControlled: true,
                      builder: (_) => AssignRolesSheet(
                          portalId: widget.portalId,
                          targetUid: uid,
                          targetName: name));
                }),
          if (canManage) ...[
            const SizedBox(height: 8),
            _menuAction(
                icon: Icons.exit_to_app,
                color: kRebelLight,
                label: 'Kick from World',
                onTap: () {
                  Navigator.pop(context);
                  FirebaseFirestore.instance
                      .collection('portals')
                      .doc(widget.portalId)
                      .update({
                    'members': FieldValue.arrayRemove([uid]),
                    'memberNames.$uid': FieldValue.delete(),
                    'memberPhotos.$uid': FieldValue.delete(),
                  });
                }),
            const SizedBox(height: 8),
            _menuAction(
                icon: Icons.block,
                color: Colors.redAccent,
                label: 'Block from World',
                onTap: () {
                  Navigator.pop(context);
                  FirebaseFirestore.instance
                      .collection('portals')
                      .doc(widget.portalId)
                      .update({
                    'members': FieldValue.arrayRemove([uid]),
                    'memberNames.$uid': FieldValue.delete(),
                    'memberPhotos.$uid': FieldValue.delete(),
                    'blockedMembers': FieldValue.arrayUnion([uid]),
                  });
                }),
          ],
        ]),
      ),
    );
  }

  Widget _filterChip(String label, String value) => GestureDetector(
        onTap: () => setState(() => _filter = value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: _filter == value
                ? kGold.withValues(alpha: 0.15)
                : Colors.white.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: _filter == value
                    ? kGold.withValues(alpha: 0.5)
                    : Colors.white.withValues(alpha: 0.1)),
          ),
          child: Text(label,
              style: TextStyle(
                  color: _filter == value ? kGoldLight : Colors.white38,
                  fontSize: 12,
                  fontWeight: FontWeight.w600)),
        ),
      );

  Widget _menuAction(
          {required IconData icon,
          required Color color,
          required String label,
          required VoidCallback onTap}) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.2))),
          child: Row(children: [
            Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 16)),
            const SizedBox(width: 12),
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 13, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

// ═══════════════════════════════════════════════════════════
//  BLOCK LIST PAGE (unchanged)
// ═══════════════════════════════════════════════════════════
class _BlockListPage extends StatelessWidget {
  final String portalId;
  const _BlockListPage({required this.portalId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios,
                size: 16, color: Colors.white70),
            onPressed: () => Navigator.pop(context)),
        title: const Text('Block List',
            style: TextStyle(
                color: kGoldLight, fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('portals')
            .doc(portalId)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData)
            return const Center(child: CircularProgressIndicator(color: kGold));
          final d = snap.data!.data() ?? {};
          final blocked = List<String>.from(d['blockedMembers'] ?? []);

          if (blocked.isEmpty)
            return const Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text('🚫', style: TextStyle(fontSize: 32)),
              SizedBox(height: 8),
              Text('No blocked members',
                  style: TextStyle(color: Colors.white38, fontSize: 13)),
            ]));

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 80),
            itemCount: blocked.length,
            itemBuilder: (_, i) {
              final uid = blocked[i];
              return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                future: FirebaseFirestore.instance
                    .collection('users')
                    .doc(uid)
                    .get(),
                builder: (_, uSnap) {
                  final ud = uSnap.data?.data() ?? {};
                  final name = ud['username'] as String? ?? 'rebel';
                  final photo = ud['photoUrl'] as String?;
                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                        color: Colors.red.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: Colors.red.withValues(alpha: 0.12))),
                    child: Row(children: [
                      Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.06)),
                          child: photo != null && photo.isNotEmpty
                              ? ClipOval(
                                  child: ColorFiltered(
                                      colorFilter: const ColorFilter.matrix([
                                        0.2126,
                                        0.7152,
                                        0.0722,
                                        0,
                                        0,
                                        0.2126,
                                        0.7152,
                                        0.0722,
                                        0,
                                        0,
                                        0.2126,
                                        0.7152,
                                        0.0722,
                                        0,
                                        0,
                                        0,
                                        0,
                                        0,
                                        1,
                                        0
                                      ]),
                                      child: Image.network(photo,
                                          fit: BoxFit.cover)))
                              : const Center(
                                  child: Text('🚫',
                                      style: TextStyle(fontSize: 16)))),
                      const SizedBox(width: 10),
                      Expanded(
                          child: Text('@$name',
                              style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700))),
                      GestureDetector(
                        onTap: () => FirebaseFirestore.instance
                            .collection('portals')
                            .doc(portalId)
                            .update({
                          'blockedMembers': FieldValue.arrayRemove([uid])
                        }),
                        child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.05),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.white12)),
                            child: const Text('Unblock',
                                style: TextStyle(
                                    color: Colors.white38,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700))),
                      ),
                    ]),
                  );
                },
              );
            },
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Helper
// ─────────────────────────────────────────────
Color _hexToColor(String hex) {
  try {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  } catch (_) {
    return kRebel;
  }
}
