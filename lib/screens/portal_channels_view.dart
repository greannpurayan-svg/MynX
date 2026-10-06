import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../constants.dart';
import 'chat_room_page.dart';
import 'world_settings_page.dart';
import '../helpers/world_invite_helper.dart';

// ═══════════════════════════════════════════════════════════
//  PORTAL CHANNELS VIEW  — full rewrite
//  Shows world header + channel list + permission enforcement
// ═══════════════════════════════════════════════════════════
class PortalChannelsView extends StatelessWidget {
  final String portalId;
  final String myUid;
  final VoidCallback? onDeleted;

  const PortalChannelsView({
    required this.portalId,
    required this.myUid,
    this.onDeleted,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('portals')
          .doc(portalId)
          .snapshots(),
      builder: (_, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator(color: kGold));
        }

        final d = snap.data!.data();
        if (d == null) {
          // Portal was deleted
          WidgetsBinding.instance.addPostFrameCallback((_) {
            onDeleted?.call();
          });
          return const SizedBox.shrink();
        }

        // ── Block check ──
        final blockedMembers = List<String>.from(d['blockedMembers'] ?? []);
        if (blockedMembers.contains(myUid)) {
          return _BlockedView();
        }

        final name = d['name'] as String? ?? 'Portal';
        final bannerUrl = d['bannerUrl'] as String?;
        final description = d['description'] as String? ?? '';
        final tags = List<String>.from(d['tags'] ?? []);
        final memberCount = List<String>.from(d['members'] ?? []).length;
        final ownerId = d['createdBy'] as String? ?? '';
        final moderators = List<String>.from(d['moderators'] ?? []);
        final modPerms =
            Map<String, dynamic>.from(d['moderatorPermissions'] ?? {});
        final isOwner = myUid == ownerId;
        final isMod = moderators.contains(myUid);
        final myModPerms = Map<String, dynamic>.from(modPerms[myUid] ?? {});
        final canManageChannels =
            isOwner || myModPerms['canManageChannels'] == true;

        final allRoles = List<Map<String, dynamic>>.from(
            (d['roles'] as List?)?.map((e) => Map<String, dynamic>.from(e)) ??
                []);
        final memberRoles = Map<String, dynamic>.from(d['memberRoles'] ?? {});
        final myRoleIds = List<String>.from(memberRoles[myUid] ?? []);

        final allChannels = List<Map<String, dynamic>>.from(
            (d['channels'] as List?)
                    ?.map((e) => Map<String, dynamic>.from(e)) ??
                []);

        // Filter channels by role visibility (like Discord)
        final channels = allChannels.where((ch) {
          final rawAllowed = ch['allowedRoles'];
          List<String> allowed;
          if (rawAllowed is List) {
            allowed = List<String>.from(rawAllowed);
          } else if (rawAllowed is String) {
            allowed = [rawAllowed];
          } else {
            allowed = ['everyone'];
          }
          if (allowed.contains('everyone')) return true;
          if (isOwner) return true;
          return myRoleIds.any((id) => allowed.contains(id));
        }).toList();

        return Column(
          children: [
            // ── World header ──
            _WorldHeader(
              name: name,
              bannerUrl: bannerUrl,
              memberCount: memberCount,
              portalId: portalId,
              myUid: myUid,
              isOwner: isOwner,
              description: description,
              tags: tags,
            ),

            // ── Channel list ──
            Expanded(
              child: allChannels.isEmpty
                  ? Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text('No channels yet.',
                            style:
                                TextStyle(color: Colors.white38, fontSize: 13)),
                        if (canManageChannels) ...[
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: () =>
                                _showAddChannel(context, portalId, allChannels),
                            child: const Text('+ Add one',
                                style:
                                    TextStyle(color: kGoldLight, fontSize: 12)),
                          ),
                        ],
                      ]),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.only(top: 4, bottom: 100),
                      itemCount: channels.length,
                      itemBuilder: (_, i) {
                        final ch = channels[i];
                        return _ChannelTile(
                          channel: ch,
                          portalData: d,
                          portalId: portalId,
                          myUid: myUid,
                          isOwner: isOwner,
                          isMod: isMod,
                          members: List<String>.from(d['members'] ?? []),
                          onEdit: canManageChannels
                              ? () => _showEditChannel(
                                  context, portalId, allChannels, ch)
                              : null,
                          onDelete: canManageChannels
                              ? () async {
                                  final channelId = ch['id'] as String?;
                                  if (channelId == null) return;
                                  final updated =
                                      List<Map<String, dynamic>>.from(
                                              allChannels)
                                          .where((c) => c['id'] != channelId)
                                          .toList();
                                  await FirebaseFirestore.instance
                                      .collection('portals')
                                      .doc(portalId)
                                      .update({'channels': updated});
                                }
                              : null,
                        );
                      },
                    ),
            ),

            // ── Add Channel button at bottom ──
            if (canManageChannels)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: GestureDetector(
                  onTap: allChannels.length >= 10
                      ? null
                      : () => _showAddChannel(context, portalId, allChannels),
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: allChannels.length >= 10 ? 0.35 : 1.0,
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: kGold.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border:
                            Border.all(color: kGold.withValues(alpha: 0.25)),
                      ),
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add,
                                color: kGoldLight.withValues(alpha: 0.8),
                                size: 16),
                            const SizedBox(width: 6),
                            Text(
                              allChannels.length >= 10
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
          ],
        );
      },
    );
  }

  void _showAddChannel(BuildContext context, String portalId,
      List<Map<String, dynamic>> existing) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddChannelSheet(
        portalId: portalId,
        existing: existing,
      ),
    );
  }

  void _showEditChannel(
      BuildContext context,
      String portalId,
      List<Map<String, dynamic>> allChannels,
      Map<String, dynamic> channelData) {
    final realIndex = allChannels.indexWhere(
      (c) => c['id'] == channelData['id'],
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddChannelSheet(
        portalId: portalId,
        existing: allChannels,
        editIndex: realIndex == -1 ? null : realIndex,
        editData: channelData,
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  World Header
// ─────────────────────────────────────────────
class _WorldHeader extends StatelessWidget {
  final String name, portalId, myUid;
  final String? bannerUrl;
  final int memberCount;
  final bool isOwner;
  final String description;
  final List<String> tags;

  const _WorldHeader({
    required this.name,
    required this.portalId,
    required this.myUid,
    required this.memberCount,
    required this.isOwner,
    required this.description,
    required this.tags,
    this.bannerUrl,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => _showWorldInfo(context),
      child: Stack(
        children: [
          // Banner
          Container(
            height: 110,
            width: double.infinity,
            decoration: BoxDecoration(
              color: kDeep,
              image: bannerUrl != null
                  ? DecorationImage(
                      image: NetworkImage(bannerUrl!),
                      fit: BoxFit.cover,
                      colorFilter: ColorFilter.mode(
                          Colors.black.withValues(alpha: 0.4),
                          BlendMode.darken),
                    )
                  : null,
            ),
            child: bannerUrl == null
                ? Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          kRebel.withValues(alpha: 0.3),
                          kGold.withValues(alpha: 0.15),
                        ],
                      ),
                    ),
                  )
                : null,
          ),

          // Overlay info
          Positioned(
            bottom: 10,
            left: 12,
            right: 44,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  shadows: [Shadow(color: Colors.black54, blurRadius: 8)],
                ),
              ),
              const SizedBox(height: 4),
              Row(children: [
                _pill(
                  icon: Icons.people_outline,
                  label: '$memberCount members',
                  color: Colors.white,
                ),
                const SizedBox(width: 6),
                _pill(
                  icon: Icons.info_outline,
                  label: 'Info',
                  color: kGoldLight,
                  isGold: true,
                ),
              ]),
            ]),
          ),

          // Settings gear (owner only)
          Positioned(
            top: 10,
            right: 48,
            child: GestureDetector(
              onTap: () => showInviteSheet(context, portalId, name),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.45),
                  border: Border.all(color: kRebel.withValues(alpha: 0.4)),
                ),
                child: const Icon(Icons.link_outlined,
                    color: kRebelLight, size: 16),
              ),
            ),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: GestureDetector(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => WorldSettingsPage(portalId: portalId),
                ),
              ),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.black.withValues(alpha: 0.45),
                  border: Border.all(color: kGold.withValues(alpha: 0.4)),
                ),
                child: const Icon(Icons.settings_outlined,
                    color: kGoldLight, size: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showWorldInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (_) => Container(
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
          Text(name,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.people_outline, color: Colors.white38, size: 14),
            const SizedBox(width: 4),
            Text('$memberCount members',
                style: const TextStyle(color: Colors.white38, fontSize: 12)),
          ]),
          if (description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(description,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Colors.white54, fontSize: 13, height: 1.5)),
          ],
          if (tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: tags
                  .map((t) => Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: kGold.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border:
                              Border.all(color: kGold.withValues(alpha: 0.2)),
                        ),
                        child: Text(t,
                            style: const TextStyle(
                                color: kGoldLight,
                                fontSize: 11,
                                fontWeight: FontWeight.w600)),
                      ))
                  .toList(),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _pill({
    required IconData icon,
    required String label,
    required Color color,
    bool isGold = false,
    VoidCallback? onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: isGold
                ? kGold.withValues(alpha: 0.15)
                : Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isGold
                  ? kGold.withValues(alpha: 0.3)
                  : Colors.white.withValues(alpha: 0.15),
            ),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: color, size: 11),
            const SizedBox(width: 4),
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 10, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

// ─────────────────────────────────────────────
//  Channel Tile (with long-press edit menu)
// ─────────────────────────────────────────────
class _ChannelTile extends StatelessWidget {
  final Map<String, dynamic> channel;
  final Map<String, dynamic> portalData;
  final String portalId, myUid;
  final bool isOwner, isMod;
  final List<String> members;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const _ChannelTile({
    required this.channel,
    required this.portalData,
    required this.portalId,
    required this.myUid,
    required this.isOwner,
    required this.isMod,
    required this.members,
    this.onEdit,
    this.onDelete,
  });

  bool _canSend() {
    final locked = channel['locked'] == true;
    if (locked) return false;
    final raw = channel['allowedRoles'];
    final allowed =
        raw is List ? List<String>.from(raw) : [raw as String? ?? 'everyone'];
    if (allowed.contains('everyone')) return true;
    if (isOwner) return true;
    if (allowed.contains('moderators') && isMod) return true;
    if (allowed.contains('members') && members.contains(myUid)) return true;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final channelId = channel['id'] as String? ?? '';
    final channelName = channel['name'] as String? ?? 'channel';
    final isLocked = channel['locked'] == true;
    final allowedRoles = channel['allowedRoles'] as String? ?? 'everyone';
    final canSend = _canSend();
    final unreadKey = 'unread_${myUid}_$channelId';
    final unread = (portalData[unreadKey] as int?) ?? 0;

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => _PortalChatRoom(
            portalId: portalId,
            channelId: channelId,
            channelName: channelName,
            canSend: canSend,
            isLocked: isLocked,
            allowedRoles: allowedRoles,
            myUid: myUid,
            isOwner: isOwner,
            isMod: isMod,
          ),
        ),
      ),
      onLongPress: (onEdit != null || onDelete != null)
          ? () => _showChannelMenu(context, channelName)
          : null,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          // Channel icon
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.06),
            ),
            child: Center(
              child: Text(
                '#',
                style: TextStyle(
                  color: canSend
                      ? Colors.white.withValues(alpha: 0.5)
                      : Colors.white.withValues(alpha: 0.2),
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),

          // Channel name
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(
                channelName,
                style: TextStyle(
                  color: unread > 0
                      ? Colors.white.withValues(alpha: 0.95)
                      : canSend
                          ? Colors.white.withValues(alpha: 0.55)
                          : Colors.white.withValues(alpha: 0.25),
                  fontSize: 13,
                  fontWeight: unread > 0 ? FontWeight.w800 : FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
              if (!canSend && !isLocked)
                Text(
                  allowedRoles == 'moderators'
                      ? 'Moderators only'
                      : 'Members only',
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.2), fontSize: 10),
                ),
            ]),
          ),

          // Right side indicators
          Row(mainAxisSize: MainAxisSize.min, children: [
            if (isLocked)
              Icon(Icons.lock_outline,
                  color: Colors.white.withValues(alpha: 0.25), size: 13),
            if (!isLocked && allowedRoles == 'moderators')
              Icon(Icons.shield_outlined,
                  color: kGold.withValues(alpha: 0.4), size: 13),
            if (unread > 0) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: kCatMischief,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('$unread',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.w800)),
              ),
            ],
          ]),
        ]),
      ),
    );
  }

  void _showChannelMenu(BuildContext context, String channelName) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: EdgeInsets.fromLTRB(
            20, 16, 20, MediaQuery.of(context).padding.bottom + 24),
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
          const SizedBox(height: 14),
          Text('#$channelName',
              style: const TextStyle(
                  color: kGoldLight,
                  fontSize: 14,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          if (onEdit != null)
            _menuBtn(
              icon: Icons.edit_outlined,
              color: kGoldLight,
              label: 'Edit Channel',
              onTap: () {
                Navigator.pop(context);
                onEdit!();
              },
            ),
          if (onDelete != null) ...[
            const SizedBox(height: 8),
            _menuBtn(
              icon: Icons.delete_outline,
              color: Colors.redAccent,
              label: 'Delete Channel',
              onTap: () {
                Navigator.pop(context);
                onDelete!();
              },
            ),
          ],
        ]),
      ),
    );
  }

  Widget _menuBtn({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onTap,
  }) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.07),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: color.withValues(alpha: 0.2)),
          ),
          child: Row(children: [
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
              child: Icon(icon, color: color, size: 16),
            ),
            const SizedBox(width: 12),
            Text(label,
                style: TextStyle(
                    color: color, fontSize: 13, fontWeight: FontWeight.w700)),
          ]),
        ),
      );
}

// ─────────────────────────────────────────────
//  Add / Edit Channel Sheet
// ─────────────────────────────────────────────
class _AddChannelSheet extends StatefulWidget {
  final String portalId;
  final List<Map<String, dynamic>> existing;
  final int? editIndex;
  final Map<String, dynamic>? editData;

  const _AddChannelSheet({
    required this.portalId,
    required this.existing,
    this.editIndex,
    this.editData,
  });

  @override
  State<_AddChannelSheet> createState() => _AddChannelSheetState();
}

class _AddChannelSheetState extends State<_AddChannelSheet> {
  final _nameCtrl = TextEditingController();
  bool _locked = false;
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
              FirebaseFirestore.instance.collection('_').doc().id)
          : FirebaseFirestore.instance.collection('_').doc().id,
      'name': name,
      'locked': _locked,
      'allowedRoles': _allowedRoles,
    };

    if (_isEditing) {
      channels[widget.editIndex!] = channelData;
    } else {
      channels.add(channelData);
    }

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

          Text(
            _isEditing ? '✏️ Edit Channel' : '# New Channel',
            style: const TextStyle(
                color: kGoldLight, fontSize: 15, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 16),

          // Name field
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
                borderSide: BorderSide(color: kGold.withValues(alpha: 0.2)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: kGold),
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Locked toggle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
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
                      const SizedBox(height: 1),
                      Text('Nobody can send messages',
                          style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.3),
                              fontSize: 11)),
                    ]),
              ),
              Switch(
                value: _locked,
                onChanged: (v) => setState(() => _locked = v),
                activeColor: kGold,
                activeTrackColor: kGold.withValues(alpha: 0.3),
                inactiveTrackColor: Colors.white.withValues(alpha: 0.08),
                inactiveThumbColor: Colors.white38,
              ),
            ]),
          ),

          const SizedBox(height: 12),

          // Who can chat
          const Align(
            alignment: Alignment.centerLeft,
            child: Text('WHO CAN CHAT',
                style: TextStyle(
                    color: Colors.white38,
                    fontSize: 10,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w700)),
          ),
          const SizedBox(height: 8),
          Row(children: [
            _roleChip('Everyone', 'everyone'),
            const SizedBox(width: 8),
            _roleChip('Members', 'members'),
            const SizedBox(width: 8),
            _roleChip('Mods Only', 'moderators'),
          ]),

          const SizedBox(height: 20),

          // Save button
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
                            fontSize: 14)),
              ),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _roleChip(String label, String value) => Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _allowedRoles = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 9),
            decoration: BoxDecoration(
              color: _allowedRoles == value
                  ? kRebel.withValues(alpha: 0.2)
                  : Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _allowedRoles == value
                    ? kRebel.withValues(alpha: 0.6)
                    : Colors.white.withValues(alpha: 0.08),
              ),
            ),
            child: Center(
              child: Text(
                label,
                style: TextStyle(
                  color: _allowedRoles == value ? kRebelLight : Colors.white38,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      );
}

// ─────────────────────────────────────────────
//  Portal Chat Room — wraps ChatRoomPage with
//  channel permission enforcement
// ─────────────────────────────────────────────
class _PortalChatRoom extends StatelessWidget {
  final String portalId, channelId, channelName, myUid, allowedRoles;
  final bool canSend, isLocked, isOwner, isMod;

  const _PortalChatRoom({
    required this.portalId,
    required this.channelId,
    required this.channelName,
    required this.canSend,
    required this.isLocked,
    required this.allowedRoles,
    required this.myUid,
    required this.isOwner,
    required this.isMod,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        ChatRoomPage(
          chatId: 'portals/$portalId/channels/$channelId',
          isGroup: true,
          title: '#$channelName',
          bgImageUrl: '',
          otherUserId: '',
          readOnly: !canSend,
        ),

        // Read-only banner overlay
        if (!canSend)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
              color: kDeep.withValues(alpha: 0.95),
              child:
                  Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icon(
                  isLocked ? Icons.lock_outline : Icons.shield_outlined,
                  color: isLocked ? Colors.white38 : kGoldLight,
                  size: 15,
                ),
                const SizedBox(width: 8),
                Text(
                  isLocked
                      ? 'This channel is read-only'
                      : allowedRoles == 'moderators'
                          ? 'Only moderators can send messages here'
                          : 'Only members can send messages here',
                  style: TextStyle(
                    color: isLocked ? Colors.white38 : kGoldLight,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ]),
            ),
          ),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  Blocked view
// ─────────────────────────────────────────────
class _BlockedView extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      color: kNight,
      child: Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.red.withValues(alpha: 0.1),
              border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
            ),
            child: const Center(
              child: Text('🚫', style: TextStyle(fontSize: 28)),
            ),
          ),
          const SizedBox(height: 16),
          const Text('You are not allowed in this world.',
              style: TextStyle(
                  color: Colors.white70,
                  fontSize: 14,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          const Text('Contact the world owner to appeal.',
              style: TextStyle(color: Colors.white38, fontSize: 12)),
        ]),
      ),
    );
  }
}
