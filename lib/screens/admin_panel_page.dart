import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../themes.dart';

// ── Calm admin palette ──
const _kAdminBg = Color(0xFF090C14);
const _kAdminCard = Color(0xFF0F1420);
const _kAdminBorder = Color(0xFF1E2535);
const _kSlate = Color(0xFF8A95B0);
const _kAccent = Color(0xFF4A6FA5);
const _kDanger = Color(0xFFE05C5C);
const _kSuccess = Color(0xFF4CAF7D);
const _kWarn = Color(0xFFD4A843);

// ═══════════════════════════════════════════════════════════
//  ADMIN PANEL PAGE
// ═══════════════════════════════════════════════════════════
class AdminPanelPage extends StatefulWidget {
  const AdminPanelPage({super.key});
  @override
  State<AdminPanelPage> createState() => _AdminPanelPageState();
}

class _AdminPanelPageState extends State<AdminPanelPage> {
  int _tab = 0;
  bool _isAdmin = false;
  bool _isModerator = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRole();
  }

  Future<void> _loadRole() async {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return;
    final doc =
        await FirebaseFirestore.instance.collection('users').doc(me.uid).get();
    final d = doc.data() ?? {};
    setState(() {
      _isAdmin = d['isAdmin'] == true;
      _isModerator = d['isModerator'] == true;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        backgroundColor: _kAdminBg,
        body: Center(child: CircularProgressIndicator(color: _kAccent)),
      );
    }

    if (!_isAdmin && !_isModerator) {
      return Scaffold(
        backgroundColor: _kAdminBg,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('🛡️', style: TextStyle(fontSize: 48)),
            const SizedBox(height: 12),
            const Text('Access Denied',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 6),
            const Text('You do not have permission to view this.',
                style: TextStyle(color: Colors.white38, fontSize: 13)),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Go back',
                  style: TextStyle(color: _kAccent, fontSize: 14)),
            ),
          ]),
        ),
      );
    }

    final tabs =
        _isAdmin ? ['Reports', 'Users', 'Content', 'Moderators'] : ['Reports'];

    return Scaffold(
      backgroundColor: _kAdminBg,
      body: SafeArea(
        child: Column(children: [
          // ── Header ──
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(children: [
              GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _kAdminCard,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: _kAdminBorder),
                  ),
                  child: const Icon(Icons.arrow_back_ios_new,
                      color: _kSlate, size: 14),
                ),
              ),
              const SizedBox(width: 14),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Admin Panel',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                Text(
                  _isAdmin ? '🛡️ Administrator' : '🔍 Moderator',
                  style: TextStyle(
                      color: _isAdmin ? _kWarn : _kAccent,
                      fontSize: 11,
                      fontWeight: FontWeight.w600),
                ),
              ]),
              const Spacer(),
              // Live reports badge
              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('reports')
                    .where('status', isEqualTo: 'pending')
                    .snapshots(),
                builder: (_, snap) {
                  final count = snap.data?.docs.length ?? 0;
                  if (count == 0) return const SizedBox();
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _kDanger.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: _kDanger.withValues(alpha: 0.4)),
                    ),
                    child: Text('$count pending',
                        style: const TextStyle(
                            color: _kDanger,
                            fontSize: 11,
                            fontWeight: FontWeight.w700)),
                  );
                },
              ),
            ]),
          ),
          const SizedBox(height: 16),

          // ── Tab bar ──
          if (tabs.length > 1)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _kAdminCard,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: _kAdminBorder),
                ),
                child: Row(
                  children: tabs.asMap().entries.map((e) {
                    final isActive = _tab == e.key;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _tab = e.key),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          padding: const EdgeInsets.symmetric(vertical: 9),
                          decoration: BoxDecoration(
                            color: isActive
                                ? _kAccent.withValues(alpha: 0.2)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: isActive
                                ? Border.all(
                                    color: _kAccent.withValues(alpha: 0.5))
                                : null,
                          ),
                          child: Center(
                            child: Text(e.value,
                                style: TextStyle(
                                    color: isActive ? _kAccent : _kSlate,
                                    fontSize: 11,
                                    fontWeight: isActive
                                        ? FontWeight.w700
                                        : FontWeight.normal)),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          const SizedBox(height: 12),

          // ── Content ──
          Expanded(
            child: _buildTab(tabs.length > 1 ? _tab : 0),
          ),
        ]),
      ),
    );
  }

  Widget _buildTab(int tab) {
    switch (tab) {
      case 0:
        return _ReportsTab(isAdmin: _isAdmin);
      case 1:
        return _UsersTab();
      case 2:
        return _ContentTab();
      case 3:
        return _ModeratorsTab();
      default:
        return _ReportsTab(isAdmin: _isAdmin);
    }
  }
}

// ═══════════════════════════════════════════════════════════
//  REPORTS TAB
// ═══════════════════════════════════════════════════════════
class _ReportsTab extends StatefulWidget {
  final bool isAdmin;
  const _ReportsTab({required this.isAdmin});
  @override
  State<_ReportsTab> createState() => _ReportsTabState();
}

class _ReportsTabState extends State<_ReportsTab> {
  String _filter = 'pending';

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      // ── Filter chips ──
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: ['pending', 'reviewed', 'dismissed'].map((f) {
              final isActive = _filter == f;
              final color = f == 'pending'
                  ? _kDanger
                  : f == 'reviewed'
                      ? _kSuccess
                      : _kSlate;
              return GestureDetector(
                onTap: () => setState(() => _filter = f),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  margin: const EdgeInsets.only(right: 8),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: isActive
                        ? color.withValues(alpha: 0.15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: isActive
                            ? color.withValues(alpha: 0.5)
                            : _kAdminBorder),
                  ),
                  child: Text(f.toUpperCase(),
                      style: TextStyle(
                          color: isActive ? color : _kSlate,
                          fontSize: 10,
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.normal,
                          letterSpacing: 1)),
                ),
              );
            }).toList(),
          ),
        ),
      ),
      const SizedBox(height: 12),

      // ── Reports list ──
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('reports')
              .where('status', isEqualTo: _filter)
              .orderBy('reportedAt', descending: true)
              .limit(50)
              .snapshots(),
          builder: (_, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: CircularProgressIndicator(color: _kAccent));
            }
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) {
              return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_filter == 'pending' ? '✅' : '📋',
                      style: const TextStyle(fontSize: 40)),
                  const SizedBox(height: 12),
                  Text(
                    _filter == 'pending'
                        ? 'No pending reports!'
                        : 'Nothing here yet.',
                    style: const TextStyle(color: _kSlate, fontSize: 14),
                  ),
                ]),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
              itemCount: docs.length,
              itemBuilder: (_, i) => _ReportCard(
                doc: docs[i],
                isAdmin: widget.isAdmin,
                onAction: () => setState(() {}),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

class _ReportCard extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final bool isAdmin;
  final VoidCallback onAction;
  const _ReportCard(
      {required this.doc, required this.isAdmin, required this.onAction});
  @override
  State<_ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends State<_ReportCard> {
  bool _expanded = false;
  final _noteCtrl = TextEditingController();

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _updateStatus(String status) async {
    final me = FirebaseAuth.instance.currentUser;
    await widget.doc.reference.update({
      'status': status,
      'reviewedBy': me?.uid ?? '',
      'reviewedAt': FieldValue.serverTimestamp(),
      'modNote': _noteCtrl.text.trim(),
    });
    widget.onAction();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.doc.data();
    final type = d['type'] as String? ?? 'unknown';
    final reason = d['reason'] as String? ?? d['modNote'] as String? ?? '—';
    final targetId = d['targetId'] as String? ?? '';
    final reportedBy = d['reportedBy'] as String? ?? '—';
    final status = d['status'] as String? ?? 'pending';
    final targetTitle = d['targetTitle'] as String? ?? '';
    final reportedAt = d['reportedAt'] as Timestamp?;

    final statusColor = status == 'pending'
        ? _kDanger
        : status == 'reviewed'
            ? _kSuccess
            : _kSlate;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: _kAdminCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color: status == 'pending'
                ? _kDanger.withValues(alpha: 0.3)
                : _kAdminBorder),
      ),
      child: Column(children: [
        // ── Header row ──
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              // Type icon
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _kAdminBg,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: _kAdminBorder),
                ),
                child: Center(
                  child: Text(
                    type == 'rp_card'
                        ? '📖'
                        : type == 'post'
                            ? '📝'
                            : type == 'user'
                                ? '👤'
                                : '🚩',
                    style: const TextStyle(fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: statusColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: statusColor.withValues(alpha: 0.4)),
                          ),
                          child: Text(status.toUpperCase(),
                              style: TextStyle(
                                  color: statusColor,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1)),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: _kAccent.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(type.replaceAll('_', ' ').toUpperCase(),
                              style: const TextStyle(
                                  color: _kAccent,
                                  fontSize: 8,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 1)),
                        ),
                      ]),
                      const SizedBox(height: 4),
                      Text(
                        targetTitle.isNotEmpty ? targetTitle : targetId,
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w600),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(reason,
                          style: const TextStyle(color: _kSlate, fontSize: 11)),
                    ]),
              ),
              const SizedBox(width: 8),
              Icon(
                _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                color: _kSlate,
                size: 18,
              ),
            ]),
          ),
        ),

        // ── Expanded actions ──
        if (_expanded) ...[
          Container(height: 0.5, color: _kAdminBorder),
          Padding(
            padding: const EdgeInsets.all(14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Reporter info
              Row(children: [
                const Icon(Icons.person_outline, color: _kSlate, size: 13),
                const SizedBox(width: 6),
                Text('Reported by: $reportedBy',
                    style: const TextStyle(color: _kSlate, fontSize: 11)),
                const Spacer(),
                if (reportedAt != null)
                  Text(
                    _formatDate(reportedAt.toDate()),
                    style: const TextStyle(color: _kSlate, fontSize: 10),
                  ),
              ]),
              const SizedBox(height: 12),

              // Mod note field
              if (status == 'pending') ...[
                TextField(
                  controller: _noteCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                  maxLines: 2,
                  decoration: InputDecoration(
                    hintText: 'Add a mod note (optional)...',
                    hintStyle: TextStyle(
                        color: Colors.white.withValues(alpha: 0.25),
                        fontSize: 12),
                    filled: true,
                    fillColor: _kAdminBg,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide(color: _kAdminBorder)),
                    focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: const BorderSide(color: _kAccent)),
                  ),
                ),
                const SizedBox(height: 12),

                // Action buttons
                Row(children: [
                  Expanded(
                    child: _ActionBtn(
                      label: 'Dismiss',
                      color: _kSlate,
                      onTap: () => _updateStatus('dismissed'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _ActionBtn(
                      label: 'Mark Reviewed',
                      color: _kSuccess,
                      onTap: () => _updateStatus('reviewed'),
                    ),
                  ),
                  if (widget.isAdmin) ...[
                    const SizedBox(width: 8),
                    Expanded(
                      child: _ActionBtn(
                        label: 'Delete Content',
                        color: _kDanger,
                        onTap: () =>
                            _showDeleteConfirm(context, type, targetId),
                      ),
                    ),
                  ],
                ]),
              ] else ...[
                // Already reviewed — show note
                if ((d['modNote'] as String? ?? '').isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _kAdminBg,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _kAdminBorder),
                    ),
                    child: Text('Note: ${d['modNote']}',
                        style: const TextStyle(
                            color: _kSlate,
                            fontSize: 11,
                            fontStyle: FontStyle.italic)),
                  ),
                  const SizedBox(height: 8),
                ],
                _ActionBtn(
                  label: 'Reopen as Pending',
                  color: _kWarn,
                  onTap: () => _updateStatus('pending'),
                ),
              ],
            ]),
          ),
        ],
      ]),
    );
  }

  void _showDeleteConfirm(BuildContext context, String type, String targetId) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _kAdminCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kDanger.withValues(alpha: 0.4)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Delete this content?',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('This will permanently delete the reported content.',
                style: TextStyle(color: _kSlate), textAlign: TextAlign.center),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kSlate,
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
                  onPressed: () async {
                    Navigator.pop(context);
                    await _deleteContent(type, targetId);
                    await _updateStatus('reviewed');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kDanger,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text('Delete'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  Future<void> _deleteContent(String type, String targetId) async {
    final col = type == 'rp_card'
        ? 'rp_cards'
        : type == 'post'
            ? 'posts'
            : type == 'oc'
                ? 'ocs'
                : null;
    if (col == null) return;
    await FirebaseFirestore.instance.collection(col).doc(targetId).delete();
  }

  String _formatDate(DateTime dt) {
    return '${dt.month}/${dt.day}/${dt.year}';
  }
}

// ═══════════════════════════════════════════════════════════
//  USERS TAB  (admin only)
// ═══════════════════════════════════════════════════════════
class _UsersTab extends StatefulWidget {
  @override
  State<_UsersTab> createState() => _UsersTabState();
}

class _UsersTabState extends State<_UsersTab> {
  final _searchCtrl = TextEditingController();
  String _search = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: TextField(
          controller: _searchCtrl,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          onChanged: (v) => setState(() => _search = v.toLowerCase()),
          decoration: InputDecoration(
            hintText: 'Search users...',
            hintStyle: TextStyle(
                color: Colors.white.withValues(alpha: 0.25), fontSize: 13),
            prefixIcon: const Icon(Icons.search, color: _kSlate, size: 18),
            suffixIcon: _search.isNotEmpty
                ? GestureDetector(
                    onTap: () {
                      _searchCtrl.clear();
                      setState(() => _search = '');
                    },
                    child: const Icon(Icons.close, color: _kSlate, size: 16))
                : null,
            filled: true,
            fillColor: _kAdminCard,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: _kAdminBorder)),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: _kAccent)),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .orderBy('username')
              .limit(100)
              .snapshots(),
          builder: (_, snap) {
            var docs = snap.data?.docs ?? [];
            if (_search.isNotEmpty) {
              docs = docs
                  .where((d) => (d.data()['username'] as String? ?? '')
                      .toLowerCase()
                      .contains(_search))
                  .toList();
            }
            if (docs.isEmpty) {
              return const Center(
                  child:
                      Text('No users found', style: TextStyle(color: _kSlate)));
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
              itemCount: docs.length,
              itemBuilder: (_, i) => _UserAdminCard(doc: docs[i]),
            );
          },
        ),
      ),
    ]);
  }
}

class _UserAdminCard extends StatefulWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  const _UserAdminCard({required this.doc});
  @override
  State<_UserAdminCard> createState() => _UserAdminCardState();
}

class _UserAdminCardState extends State<_UserAdminCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.doc.data();
    final username = d['username'] as String? ?? 'unknown';
    final photoUrl = d['photoUrl'] as String?;
    final isBanned = d['isShadowBanned'] == true;
    final isMod = d['isModerator'] == true;
    final isAdmin = d['isAdmin'] == true;
    final me = FirebaseAuth.instance.currentUser;
    final isSelf = me?.uid == widget.doc.id;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: _kAdminCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
            color: isBanned ? _kDanger.withValues(alpha: 0.3) : _kAdminBorder),
      ),
      child: Column(children: [
        GestureDetector(
          onTap: () => setState(() => _expanded = !_expanded),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _kAdminBg,
                  border: Border.all(color: _kAdminBorder),
                ),
                child: photoUrl != null
                    ? ClipOval(
                        child: Image.network(photoUrl, fit: BoxFit.cover))
                    : Center(
                        child: Text(
                          username.isNotEmpty ? username[0].toUpperCase() : '?',
                          style: const TextStyle(
                              color: _kAccent,
                              fontSize: 16,
                              fontWeight: FontWeight.w600),
                        ),
                      ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('@$username',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      Row(children: [
                        if (isAdmin) _roleBadge('ADMIN', _kWarn),
                        if (isMod) _roleBadge('MOD', _kAccent),
                        if (isBanned) _roleBadge('BANNED', _kDanger),
                        if (isSelf) _roleBadge('YOU', _kSuccess),
                      ]),
                    ]),
              ),
              Icon(
                _expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
                color: _kSlate,
                size: 18,
              ),
            ]),
          ),
        ),
        if (_expanded && !isSelf && !isAdmin) ...[
          Container(height: 0.5, color: _kAdminBorder),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(children: [
              // Ban / Unban
              Expanded(
                child: _ActionBtn(
                  label: isBanned ? 'Unban' : 'Shadow Ban',
                  color: isBanned ? _kSuccess : _kDanger,
                  onTap: () => _toggleBan(isBanned),
                ),
              ),
              const SizedBox(width: 8),
              // Promote / Demote mod
              Expanded(
                child: _ActionBtn(
                  label: isMod ? 'Remove Mod' : 'Make Mod',
                  color: isMod ? _kSlate : _kAccent,
                  onTap: () => _toggleMod(isMod),
                ),
              ),
            ]),
          ),
        ],
      ]),
    );
  }

  Future<void> _toggleBan(bool currentlyBanned) async {
    await widget.doc.reference.update({'isShadowBanned': !currentlyBanned});
  }

  Future<void> _toggleMod(bool currentlyMod) async {
    await widget.doc.reference.update({'isModerator': !currentlyMod});
  }

  Widget _roleBadge(String label, Color color) => Container(
        margin: const EdgeInsets.only(right: 4),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color.withValues(alpha: 0.4)),
        ),
        child: Text(label,
            style: TextStyle(
                color: color,
                fontSize: 8,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8)),
      );
}

// ═══════════════════════════════════════════════════════════
//  CONTENT TAB  (admin only)
// ═══════════════════════════════════════════════════════════
class _ContentTab extends StatefulWidget {
  @override
  State<_ContentTab> createState() => _ContentTabState();
}

class _ContentTabState extends State<_ContentTab> {
  String _type = 'posts';

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: ['posts', 'ocs', 'rp_cards'].map((t) {
            final isActive = _type == t;
            return GestureDetector(
              onTap: () => setState(() => _type = t),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                margin: const EdgeInsets.only(right: 8),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: isActive
                      ? _kAccent.withValues(alpha: 0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: isActive
                          ? _kAccent.withValues(alpha: 0.5)
                          : _kAdminBorder),
                ),
                child: Text(
                    t == 'rp_cards'
                        ? 'RP Cards'
                        : t[0].toUpperCase() + t.substring(1),
                    style: TextStyle(
                        color: isActive ? _kAccent : _kSlate,
                        fontSize: 11,
                        fontWeight:
                            isActive ? FontWeight.w700 : FontWeight.normal)),
              ),
            );
          }).toList(),
        ),
      ),
      const SizedBox(height: 12),
      Expanded(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection(_type)
              .orderBy('createdAt', descending: true)
              .limit(50)
              .snapshots(),
          builder: (_, snap) {
            final docs = snap.data?.docs ?? [];
            if (docs.isEmpty) {
              return const Center(
                  child: Text('Nothing here yet',
                      style: TextStyle(color: _kSlate)));
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
              itemCount: docs.length,
              itemBuilder: (_, i) =>
                  _ContentAdminCard(doc: docs[i], type: _type),
            );
          },
        ),
      ),
    ]);
  }
}

class _ContentAdminCard extends StatelessWidget {
  final QueryDocumentSnapshot<Map<String, dynamic>> doc;
  final String type;
  const _ContentAdminCard({required this.doc, required this.type});

  @override
  Widget build(BuildContext context) {
    final d = doc.data();
    final title = d['title'] as String? ??
        d['name'] as String? ??
        d['body'] as String? ??
        'Untitled';
    final author = d['authorUsername'] as String? ??
        d['username'] as String? ??
        d['authorId'] as String? ??
        '?';
    final createdAt = d['createdAt'] as Timestamp?;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _kAdminCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _kAdminBorder),
      ),
      child: Row(children: [
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 3),
            Text(
              '@$author${createdAt != null ? '  ·  ${_fmt(createdAt.toDate())}' : ''}',
              style: const TextStyle(color: _kSlate, fontSize: 10),
            ),
          ]),
        ),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: () => _confirmDelete(context),
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _kDanger.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: _kDanger.withValues(alpha: 0.3)),
            ),
            child: const Icon(Icons.delete_outline, color: _kDanger, size: 16),
          ),
        ),
      ]),
    );
  }

  void _confirmDelete(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _kAdminCard,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _kDanger.withValues(alpha: 0.4)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Delete content?',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('This cannot be undone.',
                style: TextStyle(color: _kSlate)),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _kSlate,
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
                  onPressed: () async {
                    Navigator.pop(context);
                    await doc.reference.delete();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _kDanger,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text('Delete'),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }

  String _fmt(DateTime dt) => '${dt.month}/${dt.day}/${dt.year}';
}

// ═══════════════════════════════════════════════════════════
//  MODERATORS TAB  (admin only)
// ═══════════════════════════════════════════════════════════
class _ModeratorsTab extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('isModerator', isEqualTo: true)
          .snapshots(),
      builder: (_, snap) {
        final docs = snap.data?.docs ?? [];
        if (docs.isEmpty) {
          return Center(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('👤', style: TextStyle(fontSize: 40)),
              const SizedBox(height: 12),
              const Text('No moderators yet',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text('Go to Users tab to promote someone',
                  style: TextStyle(color: _kSlate, fontSize: 12)),
            ]),
          );
        }
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 80),
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final d = docs[i].data();
            final username = d['username'] as String? ?? '?';
            final photoUrl = d['photoUrl'] as String?;
            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _kAdminCard,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _kAccent.withValues(alpha: 0.3)),
              ),
              child: Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _kAdminBg,
                    border: Border.all(color: _kAccent.withValues(alpha: 0.4)),
                  ),
                  child: photoUrl != null
                      ? ClipOval(
                          child: Image.network(photoUrl, fit: BoxFit.cover))
                      : Center(
                          child: Text(
                            username[0].toUpperCase(),
                            style: const TextStyle(
                                color: _kAccent,
                                fontSize: 16,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('@$username',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w600)),
                        const Text('Moderator',
                            style: TextStyle(color: _kAccent, fontSize: 11)),
                      ]),
                ),
                GestureDetector(
                  onTap: () async {
                    await docs[i].reference.update({'isModerator': false});
                  },
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: _kDanger.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                      border:
                          Border.all(color: _kDanger.withValues(alpha: 0.3)),
                    ),
                    child: const Text('Remove',
                        style: TextStyle(
                            color: _kDanger,
                            fontSize: 11,
                            fontWeight: FontWeight.w600)),
                  ),
                ),
              ]),
            );
          },
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  SHARED WIDGETS
// ═══════════════════════════════════════════════════════════
class _ActionBtn extends StatelessWidget {
  final String label;
  final Color color;
  final VoidCallback onTap;
  const _ActionBtn(
      {required this.label, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: color.withValues(alpha: 0.4)),
          ),
          child: Center(
            child: Text(label,
                style: TextStyle(
                    color: color, fontSize: 11, fontWeight: FontWeight.w700)),
          ),
        ),
      );
}
