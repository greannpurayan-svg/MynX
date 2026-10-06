import '../constants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../themes.dart';

// ═══════════════════════════════════════════════════════════
//  ROLES SETTINGS PAGE
// ═══════════════════════════════════════════════════════════
class RolesSettingsPage extends StatelessWidget {
  final String portalId;
  const RolesSettingsPage({required this.portalId, super.key});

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
        title: const Text('Roles',
            style: TextStyle(
                color: kGoldLight, fontWeight: FontWeight.w800, fontSize: 16)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: GestureDetector(
              onTap: () => _showCreateRoleSheet(context),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: kGold.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kGold.withValues(alpha: 0.4)),
                ),
                child: const Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.add, color: kGoldLight, size: 14),
                  SizedBox(width: 4),
                  Text('New Role',
                      style: TextStyle(
                          color: kGoldLight,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('portals')
            .doc(portalId)
            .snapshots(),
        builder: (_, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: kGold));
          }
          final d = snap.data!.data() ?? {};
          final roles = List<Map<String, dynamic>>.from(
              (d['roles'] as List?)?.map((e) => Map<String, dynamic>.from(e)) ??
                  []);
          final memberCount = List<String>.from(d['members'] ?? []).length;
          final memberRoles = Map<String, dynamic>.from(d['memberRoles'] ?? {});

          return ListView(
            padding: const EdgeInsets.all(14),
            children: [
              // ── Everyone role (built-in, not deletable) ──
              _EveryoneRoleTile(memberCount: memberCount),
              const SizedBox(height: 8),

              if (roles.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('🎭', style: const TextStyle(fontSize: 32)),
                      const SizedBox(height: 8),
                      const Text('No custom roles yet',
                          style:
                              TextStyle(color: Colors.white38, fontSize: 13)),
                      const SizedBox(height: 4),
                      const Text('Tap "New Role" to create one',
                          style:
                              TextStyle(color: Colors.white24, fontSize: 11)),
                    ]),
                  ),
                )
              else
                ...roles.asMap().entries.map((entry) {
                  final role = entry.value;
                  final roleId = role['id'] as String? ?? '';
                  // Count members with this role
                  final count = memberRoles.values
                      .where((v) => List<String>.from(v ?? []).contains(roleId))
                      .length;
                  return _RoleTile(
                    role: role,
                    memberCount: count,
                    onEdit: () => _showEditRoleSheet(context, role, roles),
                    onDelete: () async {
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
                                  Text('Delete "${role['name']}"?',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w700)),
                                  const SizedBox(height: 8),
                                  Text(
                                      count > 0
                                          ? 'This will remove the role from $count member${count == 1 ? '' : 's'}.'
                                          : 'This cannot be undone.',
                                      style: const TextStyle(
                                          color: Colors.white54, fontSize: 13),
                                      textAlign: TextAlign.center),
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
                                                        .withValues(
                                                            alpha: 0.1)),
                                                shape: RoundedRectangleBorder(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            30))),
                                            child: const Text('Cancel'))),
                                    const SizedBox(width: 12),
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
                                                            30))),
                                            child: const Text('Delete'))),
                                  ]),
                                ]),
                          ),
                        ),
                      );
                      if (confirm == true) _deleteRole(roleId, roles);
                    },
                  );
                }),
            ],
          );
        },
      ),
    );
  }

  Future<void> _deleteRole(
      String roleId, List<Map<String, dynamic>> roles) async {
    final portalRef =
        FirebaseFirestore.instance.collection('portals').doc(portalId);

    final snap = await portalRef.get();
    final d = snap.data() ?? {};

    final updatedRoles = roles.where((r) => r['id'] != roleId).toList();

    final rawMemberRoles = Map<String, dynamic>.from(d['memberRoles'] ?? {});
    final updatedMemberRoles = rawMemberRoles.map((uid, roleList) {
      final cleaned = List<String>.from(roleList ?? [])..remove(roleId);
      return MapEntry(uid, cleaned);
    });

    await portalRef.update({
      'roles': updatedRoles,
      'memberRoles': updatedMemberRoles,
    });
  }

  void _showCreateRoleSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RoleFormSheet(
        portalId: portalId,
        existingRole: null,
        allRoles: const [],
      ),
    );
  }

  void _showEditRoleSheet(BuildContext context, Map<String, dynamic> role,
      List<Map<String, dynamic>> allRoles) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _RoleFormSheet(
        portalId: portalId,
        existingRole: role,
        allRoles: allRoles,
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  Everyone built-in tile
// ─────────────────────────────────────────────
class _EveryoneRoleTile extends StatelessWidget {
  final int memberCount;
  const _EveryoneRoleTile({required this.memberCount});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(children: [
        Container(
          width: 12,
          height: 12,
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white54,
          ),
        ),
        const SizedBox(width: 12),
        const Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Everyone',
                style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            Text('Default role — all members',
                style: TextStyle(color: Colors.white38, fontSize: 11)),
          ]),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text('$memberCount members',
              style: const TextStyle(color: Colors.white38, fontSize: 10)),
        ),
        const SizedBox(width: 8),
        const Icon(Icons.lock_outline, color: Colors.white24, size: 14),
      ]),
    );
  }
}

// ─────────────────────────────────────────────
//  Role tile
// ─────────────────────────────────────────────
class _RoleTile extends StatelessWidget {
  final Map<String, dynamic> role;
  final int memberCount;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _RoleTile({
    required this.role,
    required this.memberCount,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final name = role['name'] as String? ?? 'Role';
    final colorHex = role['color'] as String? ?? '#7B4DE8';
    final color = _hexToColor(colorHex);

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Row(children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(name,
                style: TextStyle(
                    color: color, fontSize: 13, fontWeight: FontWeight.w700)),
            Text('$memberCount member${memberCount == 1 ? '' : 's'}',
                style: const TextStyle(color: Colors.white38, fontSize: 11)),
          ]),
        ),
        GestureDetector(
          onTap: onEdit,
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(Icons.edit_outlined, color: color, size: 14),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: onDelete,
          child: Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: Colors.red.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(Icons.delete_outline,
                color: Colors.redAccent, size: 14),
          ),
        ),
      ]),
    );
  }
}

// ─────────────────────────────────────────────
//  Create / Edit Role Sheet
// ─────────────────────────────────────────────
class _RoleFormSheet extends StatefulWidget {
  final String portalId;
  final Map<String, dynamic>? existingRole;
  final List<Map<String, dynamic>> allRoles;

  const _RoleFormSheet({
    required this.portalId,
    required this.existingRole,
    required this.allRoles,
  });

  @override
  State<_RoleFormSheet> createState() => _RoleFormSheetState();
}

class _RoleFormSheetState extends State<_RoleFormSheet> {
  final _nameCtrl = TextEditingController();
  String _selectedColor = '#7B4DE8';
  bool _saving = false;

  // Permissions
  bool _canKick = false;
  bool _canBlock = false;
  bool _canDeleteMessages = false;
  bool _canManageChannels = false;
  bool _canCreateChannels = false;
  bool _canPinMessages = false;
  bool _canAssignRoles = false;
  bool _canMuteMembers = false;
  bool _canEditWorldInfo = false;

  static const _swatches = [
    '#7B4DE8',
    '#9B59E8',
    '#C45018',
    '#0F6E56',
    '#993556',
    '#5B4F9E',
    '#B8860B',
    '#2E86AB',
    '#E84393',
    '#3CB371',
    '#FF6B35',
    '#8B0000',
  ];

  bool get _isEditing => widget.existingRole != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final r = widget.existingRole!;
      _nameCtrl.text = r['name'] as String? ?? '';
      _selectedColor = r['color'] as String? ?? '#7B4DE8';
      final perms = Map<String, dynamic>.from(r['permissions'] ?? {});
      _canKick = perms['canKick'] == true;
      _canBlock = perms['canBlock'] == true;
      _canDeleteMessages = perms['canDeleteMessages'] == true;
      _canManageChannels = perms['canManageChannels'] == true;
      _canCreateChannels = perms['canCreateChannels'] == true;
      _canPinMessages = perms['canPinMessages'] == true;
      _canAssignRoles = perms['canAssignRoles'] == true;
      _canMuteMembers = perms['canMuteMembers'] == true;
      _canEditWorldInfo = perms['canEditWorldInfo'] == true;
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Role name cannot be empty'),
          backgroundColor: kRebel.withValues(alpha: 0.8),
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }
    setState(() => _saving = true);

    final roleData = {
      'id': _isEditing
          ? (widget.existingRole!['id'] as String)
          : FirebaseFirestore.instance.collection('_').doc().id,
      'name': name,
      'color': _selectedColor,
      'permissions': {
        'canKick': _canKick,
        'canBlock': _canBlock,
        'canDeleteMessages': _canDeleteMessages,
        'canManageChannels': _canManageChannels,
        'canCreateChannels': _canCreateChannels,
        'canPinMessages': _canPinMessages,
        'canAssignRoles': _canAssignRoles,
        'canMuteMembers': _canMuteMembers,
        'canEditWorldInfo': _canEditWorldInfo,
      },
    };

    List<Map<String, dynamic>> updatedRoles;
    if (_isEditing) {
      updatedRoles = widget.allRoles
          .map((r) => r['id'] == roleData['id'] ? roleData : r)
          .toList();
    } else {
      updatedRoles = [...widget.allRoles, roleData];
    }

    await FirebaseFirestore.instance
        .collection('portals')
        .doc(widget.portalId)
        .update({'roles': updatedRoles});

    if (!mounted) return;
    setState(() => _saving = false);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final accent = _hexToColor(_selectedColor);

    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.88),
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: accent.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Container(
                width: 38,
                height: 3,
                decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(2)),
              ),
            ),
            const SizedBox(height: 12),

            // Title
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration:
                      BoxDecoration(shape: BoxShape.circle, color: accent),
                ),
                const SizedBox(width: 10),
                Text(
                  _isEditing ? 'Edit Role' : 'Create Role',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800),
                ),
              ]),
            ),
            const SizedBox(height: 16),

            // Scrollable content
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Name field
                    _label('ROLE NAME'),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _nameCtrl,
                      maxLength: 30,
                      style: const TextStyle(color: Colors.white, fontSize: 14),
                      decoration: InputDecoration(
                        hintText: 'e.g. Moderator, VIP, Lore Keeper...',
                        hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.25),
                            fontSize: 13),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.05),
                        counterStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.2),
                            fontSize: 10),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide:
                              BorderSide(color: accent.withValues(alpha: 0.3)),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: accent),
                        ),
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Color picker
                    _label('ROLE COLOR'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: _swatches.map((hex) {
                        final c = _hexToColor(hex);
                        final isSelected = _selectedColor == hex;
                        return GestureDetector(
                          onTap: () => setState(() => _selectedColor = hex),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: c,
                              border: isSelected
                                  ? Border.all(color: Colors.white, width: 2.5)
                                  : Border.all(
                                      color: Colors.transparent, width: 2.5),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                          color: c.withValues(alpha: 0.6),
                                          blurRadius: 8)
                                    ]
                                  : null,
                            ),
                            child: isSelected
                                ? const Icon(Icons.check,
                                    color: Colors.white, size: 16)
                                : null,
                          ),
                        );
                      }).toList(),
                    ),

                    const SizedBox(height: 20),

                    // Permissions
                    _label('PERMISSIONS'),
                    const SizedBox(height: 10),

                    _permSection('ORDER PERMISSIONS', [
                      _PermRow(
                        icon: '👟',
                        label: 'Kick Members',
                        subtitle: 'Remove members from the world',
                        value: _canKick,
                        onChanged: (v) => setState(() => _canKick = v),
                        color: accent,
                      ),
                      _PermRow(
                        icon: '🚫',
                        label: 'Block Members',
                        subtitle: 'Permanently ban members',
                        value: _canBlock,
                        onChanged: (v) => setState(() => _canBlock = v),
                        color: accent,
                      ),
                      _PermRow(
                        icon: '🔇',
                        label: 'Mute Members',
                        subtitle: 'Temporarily silence a member',
                        value: _canMuteMembers,
                        onChanged: (v) => setState(() => _canMuteMembers = v),
                        color: accent,
                      ),
                      _PermRow(
                        icon: '🗑',
                        label: 'Delete Others\' Messages',
                        subtitle: 'Remove messages in any channel',
                        value: _canDeleteMessages,
                        onChanged: (v) =>
                            setState(() => _canDeleteMessages = v),
                        color: accent,
                      ),
                    ]),

                    const SizedBox(height: 12),

                    _permSection('CHANNEL PERMISSIONS', [
                      _PermRow(
                        icon: '#',
                        label: 'Create Channels',
                        subtitle: 'Add new channels to the world',
                        value: _canCreateChannels,
                        onChanged: (v) =>
                            setState(() => _canCreateChannels = v),
                        color: accent,
                      ),
                      _PermRow(
                        icon: '⚙️',
                        label: 'Manage Channels',
                        subtitle: 'Edit or delete existing channels',
                        value: _canManageChannels,
                        onChanged: (v) =>
                            setState(() => _canManageChannels = v),
                        color: accent,
                      ),
                      _PermRow(
                        icon: '📌',
                        label: 'Pin Messages',
                        subtitle: 'Pin important messages in channels',
                        value: _canPinMessages,
                        onChanged: (v) => setState(() => _canPinMessages = v),
                        color: accent,
                      ),
                    ]),

                    const SizedBox(height: 12),

                    _permSection('WORLD PERMISSIONS', [
                      _PermRow(
                        icon: '🎭',
                        label: 'Assign Roles',
                        subtitle: 'Give or remove roles from members',
                        value: _canAssignRoles,
                        onChanged: (v) => setState(() => _canAssignRoles = v),
                        color: accent,
                      ),
                      _PermRow(
                        icon: '✏️',
                        label: 'Edit World Info',
                        subtitle: 'Change name, banner, description',
                        value: _canEditWorldInfo,
                        onChanged: (v) => setState(() => _canEditWorldInfo = v),
                        color: accent,
                      ),
                    ]),

                    const SizedBox(height: 20),

                    // Save button
                    GestureDetector(
                      onTap: _saving ? null : _save,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                              colors: [accent.withValues(alpha: 0.8), accent]),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Center(
                          child: _saving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                      color: Colors.white, strokeWidth: 2))
                              : Text(
                                  _isEditing ? 'Save Changes' : 'Create Role',
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text,
      style: const TextStyle(
          color: Colors.white38,
          fontSize: 10,
          letterSpacing: 1.5,
          fontWeight: FontWeight.w700));

  Widget _permSection(String title, List<Widget> rows) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.25),
                  fontSize: 9,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Column(
              children: rows.asMap().entries.map((e) {
                final isLast = e.key == rows.length - 1;
                return Column(children: [
                  e.value,
                  if (!isLast)
                    Divider(
                        height: 1,
                        color: Colors.white.withValues(alpha: 0.05),
                        indent: 14,
                        endIndent: 14),
                ]);
              }).toList(),
            ),
          ),
        ],
      );
}

class _PermRow extends StatelessWidget {
  final String icon, label, subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final Color color;

  const _PermRow({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(children: [
        Text(icon, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: TextStyle(
                    color: value ? Colors.white : Colors.white60,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            Text(subtitle,
                style: const TextStyle(color: Colors.white38, fontSize: 10)),
          ]),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          thumbColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected) ? color : Colors.white38),
          trackColor: WidgetStateProperty.resolveWith((states) =>
              states.contains(WidgetState.selected)
                  ? color.withValues(alpha: 0.35)
                  : Colors.white.withValues(alpha: 0.08)),
        ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  ASSIGN ROLES SHEET  — shown from members tab
// ═══════════════════════════════════════════════════════════
class AssignRolesSheet extends StatefulWidget {
  final String portalId;
  final String targetUid;
  final String targetName;

  const AssignRolesSheet({
    required this.portalId,
    required this.targetUid,
    required this.targetName,
    super.key,
  });

  @override
  State<AssignRolesSheet> createState() => _AssignRolesSheetState();
}

class _AssignRolesSheetState extends State<AssignRolesSheet> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('portals')
          .doc(widget.portalId)
          .snapshots(),
      builder: (_, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator(color: kGold));
        }
        final d = snap.data!.data() ?? {};
        final roles = List<Map<String, dynamic>>.from(
            (d['roles'] as List?)?.map((e) => Map<String, dynamic>.from(e)) ??
                []);
        final memberRoles = Map<String, dynamic>.from(d['memberRoles'] ?? {});
        final currentRoles =
            List<String>.from(memberRoles[widget.targetUid] ?? []);

        return Container(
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
            const SizedBox(height: 14),
            Text('Roles for @${widget.targetName}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Tap to toggle roles',
                style: TextStyle(color: Colors.white38, fontSize: 11)),
            const SizedBox(height: 16),

            // Everyone (always on, not toggleable)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
              ),
              child: Row(children: [
                Container(
                    width: 10,
                    height: 10,
                    decoration: const BoxDecoration(
                        shape: BoxShape.circle, color: Colors.white54)),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text('Everyone',
                      style: TextStyle(
                          color: Colors.white54,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ),
                const Icon(Icons.check_circle, color: Colors.white38, size: 16),
                const SizedBox(width: 4),
                const Text('Default',
                    style: TextStyle(color: Colors.white24, fontSize: 10)),
              ]),
            ),

            if (roles.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 16),
                child: Text('No custom roles created yet',
                    style: TextStyle(color: Colors.white38, fontSize: 12)),
              )
            else
              ...roles.map((role) {
                final roleId = role['id'] as String? ?? '';
                final name = role['name'] as String? ?? 'Role';
                final colorHex = role['color'] as String? ?? '#7B4DE8';
                final color = _hexToColor(colorHex);
                final hasRole = currentRoles.contains(roleId);

                return GestureDetector(
                  onTap: () async {
                    setState(() => _saving = true);
                    final updated = List<String>.from(currentRoles);
                    if (hasRole) {
                      updated.remove(roleId);
                    } else {
                      updated.add(roleId);
                    }
                    await FirebaseFirestore.instance
                        .collection('portals')
                        .doc(widget.portalId)
                        .update({'memberRoles.${widget.targetUid}': updated});
                    setState(() => _saving = false);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: hasRole
                          ? color.withValues(alpha: 0.12)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: hasRole
                            ? color.withValues(alpha: 0.4)
                            : Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                    child: Row(children: [
                      Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                              shape: BoxShape.circle, color: color)),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(name,
                            style: TextStyle(
                                color: hasRole ? color : Colors.white60,
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                      ),
                      if (hasRole)
                        Icon(Icons.check_circle, color: color, size: 16)
                      else
                        Icon(Icons.radio_button_unchecked,
                            color: Colors.white24, size: 16),
                    ]),
                  ),
                );
              }),

            const SizedBox(height: 8),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: kGold.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kGold.withValues(alpha: 0.3)),
                ),
                child: const Center(
                  child: Text('Done',
                      style: TextStyle(
                          color: kGoldLight,
                          fontSize: 13,
                          fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ]),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────
//  Helper: hex string → Color
// ─────────────────────────────────────────────
Color _hexToColor(String hex) {
  try {
    final h = hex.replaceAll('#', '');
    return Color(int.parse('FF$h', radix: 16));
  } catch (_) {
    return kRebel;
  }
}

// ─────────────────────────────────────────────
//  Helper: get all permissions for a uid
//  (merges permissions from all assigned roles)
// ─────────────────────────────────────────────
Map<String, bool> getMemberPermissions({
  required String uid,
  required Map<String, dynamic> memberRoles,
  required List<Map<String, dynamic>> roles,
  required bool isOwner,
}) {
  if (isOwner) {
    return {
      'canKick': true,
      'canBlock': true,
      'canDeleteMessages': true,
      'canManageChannels': true,
      'canCreateChannels': true,
      'canPinMessages': true,
      'canAssignRoles': true,
      'canMuteMembers': true,
      'canEditWorldInfo': true,
    };
  }

  final assignedRoleIds = List<String>.from(memberRoles[uid] ?? []);
  final merged = <String, bool>{};

  for (final roleId in assignedRoleIds) {
    final role = roles.firstWhere(
      (r) => r['id'] == roleId,
      orElse: () => {},
    );
    if (role.isEmpty) continue;
    final perms = Map<String, dynamic>.from(role['permissions'] ?? {});
    perms.forEach((key, value) {
      if (value == true) merged[key] = true;
    });
  }

  return merged;
}

