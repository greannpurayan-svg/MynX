import '../constants.dart';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../themes.dart';

class RelationshipWebWidget extends StatelessWidget {
  final String ocId;
  final String ocName;
  final String? ocImageUrl;
  final bool isOwn;

  const RelationshipWebWidget({
    super.key,
    required this.ocId,
    required this.ocName,
    required this.ocImageUrl,
    required this.isOwn,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('ocs')
          .doc(ocId)
          .collection('relationships')
          .orderBy('createdAt')
          .snapshots(),
      builder: (_, snap) {
        final rels = snap.data?.docs ?? [];
        final canAdd = isOwn && rels.length < 5;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.04),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: kRebel.withValues(alpha: 0.2)),
          ),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // ── Header ──
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Row(children: [
                Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    color: kRebel.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: const Center(
                      child: Icon(Icons.hub_outlined, color: kRebel, size: 12)),
                ),
                const SizedBox(width: 7),
                Text('RELATIONSHIP WEB',
                    style: TextStyle(
                        color: kRebel.withValues(alpha: 0.85),
                        fontSize: 8,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w700)),
              ]),
              if (rels.isNotEmpty)
                GestureDetector(
                  onTap: () => _showAllRelationships(context, rels),
                  child: Text('View All >',
                      style: TextStyle(
                          color: kGoldLight.withValues(alpha: 0.6),
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ),
            ]),
            const SizedBox(height: 16),

            // ── Web or empty ──
            if (rels.isEmpty)
              _EmptyWeb(
                  canAdd: canAdd,
                  ocId: ocId,
                  ocName: ocName,
                  ocImageUrl: ocImageUrl)
            else
              _HexRelationshipWeb(
                ocId: ocId,
                ocName: ocName,
                ocImageUrl: ocImageUrl,
                relationships: rels,
              ),

            // ── Add button ──
            if (canAdd) ...[
              const SizedBox(height: 14),
              GestureDetector(
                onTap: () => _showAddRelationshipSheet(
                    context, ocId, ocName, ocImageUrl, rels.length),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                  decoration: BoxDecoration(
                    color: kRebel.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kRebel.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add,
                            color: kRebelLight.withValues(alpha: 0.7),
                            size: 16),
                        const SizedBox(width: 6),
                        Text('Add connection  (${rels.length}/5)',
                            style: TextStyle(
                                color: kRebelLight.withValues(alpha: 0.7),
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ]),
                ),
              ),
            ],
          ]),
        );
      },
    );
  }

  void _showAllRelationships(BuildContext context,
      List<QueryDocumentSnapshot<Map<String, dynamic>>> rels) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AllRelationshipsSheet(
          ocId: ocId,
          ocName: ocName,
          ocImageUrl: ocImageUrl,
          relationships: rels,
          isOwn: isOwn),
    );
  }

  void _showAddRelationshipSheet(BuildContext context, String ocId,
      String ocName, String? ocImageUrl, int currentCount) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _AddRelationshipSheet(
          ocId: ocId, ocName: ocName, ocImageUrl: ocImageUrl),
    );
  }
}

// ── Hexagon relationship web ──
class _HexRelationshipWeb extends StatelessWidget {
  final String ocId, ocName;
  final String? ocImageUrl;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> relationships;

  const _HexRelationshipWeb({
    required this.ocId,
    required this.ocName,
    required this.ocImageUrl,
    required this.relationships,
  });

  @override
  Widget build(BuildContext context) {
    final count = relationships.length;
    // Medium canvas size
    const canvasSize = 220.0;
    const centerX = canvasSize / 2;
    const centerY = canvasSize / 2;
    const orbitRadius = 78.0;

    final positions = List.generate(count, (i) {
      final angle = (2 * math.pi / count) * i - math.pi / 2;
      return Offset(
        centerX + orbitRadius * math.cos(angle),
        centerY + orbitRadius * math.sin(angle),
      );
    });

    return Center(
      child: SizedBox(
        width: canvasSize,
        height: canvasSize,
        child: Stack(children: [
          // ── Lines ──
          Positioned.fill(
            child: CustomPaint(
              painter: _HexLinePainter(
                center: const Offset(centerX, centerY),
                positions: positions,
              ),
            ),
          ),

          // ── Connected OCs (outer) ──
          ...List.generate(count, (i) {
            final pos = positions[i];
            final rel = relationships[i].data();
            final imageUrl = rel['relatedOcImageUrl'] as String?;
            final role = rel['role'] as String? ?? '';
            return Positioned(
              left: pos.dx - 26,
              top: pos.dy - 26,
              child: GestureDetector(
                onTap: () => _showOcPopup(context, rel),
                child: _HexAvatar(
                  imageUrl: imageUrl,
                  size: 52,
                  isCenter: false,
                  borderColor: _roleColor(role),
                ),
              ),
            );
          }),

          // ── Center OC ──
          Positioned(
            left: centerX - 32,
            top: centerY - 32,
            child: _HexAvatar(
              imageUrl: ocImageUrl,
              size: 64,
              isCenter: true,
              borderColor: kGold,
            ),
          ),
        ]),
      ),
    );
  }

  Color _roleColor(String role) {
    final r = role.toLowerCase();
    if (r.contains('rival') || r.contains('enemy')) return Colors.redAccent;
    if (r.contains('lover') || r.contains('crush')) return kRebel;
    if (r.contains('friend') || r.contains('best')) return kCatMemes;
    if (r.contains('mentor') || r.contains('partner')) return kGold;
    return kRebel;
  }

  void _showOcPopup(BuildContext context, Map<String, dynamic> rel) {
    final name = rel['relatedOcName'] as String? ?? '?';
    final imageUrl = rel['relatedOcImageUrl'] as String?;
    final role = rel['role'] as String? ?? '';
    final desc = rel['description'] as String? ?? '';

    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          decoration: BoxDecoration(
            color: kDeep,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: kGold.withValues(alpha: 0.25)),
            boxShadow: [
              BoxShadow(
                  color: kRebel.withValues(alpha: 0.2),
                  blurRadius: 30,
                  spreadRadius: 2),
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // ── Top bar ──
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Row(children: [
                // Avatar
                _HexAvatar(
                  imageUrl: imageUrl,
                  size: 52,
                  isCenter: false,
                  borderColor: kGold,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(name,
                            style: const TextStyle(
                                color: kGoldLight,
                                fontSize: 16,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 2),
                        Text('Tap to view OC',
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.35),
                                fontSize: 11)),
                      ]),
                ),
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Icon(Icons.close,
                      color: Colors.white.withValues(alpha: 0.35), size: 18),
                ),
              ]),
            ),

            const SizedBox(height: 14),
            Container(height: 0.5, color: Colors.white12),
            const SizedBox(height: 14),

            // ── Relationship row ──
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // Left OC chip (viewer's OC — we show the connected OC's name since this is from their POV)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: kNight,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(color: kGold.withValues(alpha: 0.3)),
                    ),
                    child: Row(mainAxisSize: MainAxisSize.min, children: [
                      if (imageUrl != null)
                        ClipOval(
                          child: Image.network(imageUrl,
                              width: 20, height: 20, fit: BoxFit.cover),
                        )
                      else
                        const Text('✦', style: TextStyle(fontSize: 14)),
                      const SizedBox(width: 6),
                      Text(name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(Icons.swap_horiz,
                        color: Colors.white.withValues(alpha: 0.4), size: 18),
                  ),
                  // Role chip
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                          color: Colors.white.withValues(alpha: 0.15)),
                    ),
                    child: Text(role.isEmpty ? '—' : role,
                        style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 12,
                            fontWeight: FontWeight.w600)),
                  ),
                ],
              ),
            ),

            // ── Description ──
            if (desc.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.08)),
                ),
                child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.description_outlined,
                          color: Colors.white.withValues(alpha: 0.3), size: 14),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(desc,
                            style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.65),
                                fontSize: 12,
                                height: 1.5,
                                fontStyle: FontStyle.italic)),
                      ),
                    ]),
              ),
            ],

            const SizedBox(height: 18),
          ]),
        ),
      ),
    );
  }
}

// ── Hexagon avatar widget ──
class _HexAvatar extends StatelessWidget {
  final String? imageUrl;
  final double size;
  final bool isCenter;
  final Color borderColor;

  const _HexAvatar({
    required this.imageUrl,
    required this.size,
    required this.isCenter,
    required this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: ClipPath(
        clipper: _HexClipper(),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              kRebel.withValues(alpha: 0.5),
              kGold.withValues(alpha: 0.5),
            ]),
          ),
          child: Stack(children: [
            if (imageUrl != null)
              Positioned.fill(
                child: Image.network(imageUrl!, fit: BoxFit.cover),
              )
            else
              Center(
                child: Text(
                  isCenter ? '🌙' : '✦',
                  style: TextStyle(fontSize: isCenter ? 24 : 16),
                ),
              ),
            Positioned.fill(
              child: CustomPaint(
                painter: _HexBorderPainter(color: borderColor),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// ── Hexagon clipper ──
class _HexClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(cx, cy);
    for (int i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 6;
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldReclip(_) => false;
}

// ── Hexagon border painter ──
class _HexBorderPainter extends CustomPainter {
  final Color color;
  const _HexBorderPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withOpacity(0.6)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(cx, cy) - 1;
    final path = Path();
    for (int i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 6;
      final x = cx + r * math.cos(angle);
      final y = cy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_) => false;
}

// ── Line painter ──
class _HexLinePainter extends CustomPainter {
  final Offset center;
  final List<Offset> positions;

  const _HexLinePainter({required this.center, required this.positions});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF9B59B6).withOpacity(0.4)
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (final pos in positions) {
      final dx = pos.dx - center.dx;
      final dy = pos.dy - center.dy;
      final dist = math.sqrt(dx * dx + dy * dy);
      final nx = dx / dist;
      final ny = dy / dist;

      final startX = center.dx + nx * 33;
      final startY = center.dy + ny * 33;
      final endX = pos.dx - nx * 27;
      final endY = pos.dy - ny * 27;

      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), paint);
    }
  }

  @override
  bool shouldRepaint(_HexLinePainter old) =>
      old.positions != positions || old.center != center;
}

// ── Empty state ──
class _EmptyWeb extends StatelessWidget {
  final bool canAdd;
  final String ocId, ocName;
  final String? ocImageUrl;
  const _EmptyWeb(
      {required this.canAdd,
      required this.ocId,
      required this.ocName,
      required this.ocImageUrl});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('🕸️', style: TextStyle(fontSize: 36)),
        const SizedBox(height: 8),
        Text(
            canAdd ? 'Add up to 5 connected characters' : 'No connections yet~',
            style: const TextStyle(
                color: Colors.white24,
                fontSize: 12,
                fontStyle: FontStyle.italic)),
      ]),
    );
  }
}

// ── All relationships sheet ──
class _AllRelationshipsSheet extends StatelessWidget {
  final String ocId, ocName;
  final String? ocImageUrl;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> relationships;
  final bool isOwn;

  const _AllRelationshipsSheet({
    required this.ocId,
    required this.ocName,
    required this.ocImageUrl,
    required this.relationships,
    required this.isOwn,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints:
          BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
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
        Text("${ocName}'s Web",
            style: const TextStyle(
                color: kGoldLight, fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        Container(height: 0.5, color: Colors.white12),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: relationships.length,
            itemBuilder: (_, i) {
              final rel = relationships[i].data();
              final name = rel['relatedOcName'] as String? ?? '?';
              final imageUrl = rel['relatedOcImageUrl'] as String?;
              final role = rel['role'] as String? ?? '';
              final desc = rel['description'] as String? ?? '';
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.04),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kRebel.withValues(alpha: 0.2)),
                ),
                child: Row(children: [
                  _HexAvatar(
                    imageUrl: imageUrl,
                    size: 48,
                    isCenter: false,
                    borderColor: kRebel,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        Text(name,
                            style: const TextStyle(
                                color: kGoldLight,
                                fontSize: 14,
                                fontWeight: FontWeight.w700)),
                        const SizedBox(height: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: kRebel.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: kRebel.withValues(alpha: 0.3)),
                          ),
                          child: Text(role,
                              style: const TextStyle(
                                  color: kRebelLight,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600)),
                        ),
                        if (desc.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(desc,
                              style: const TextStyle(
                                  color: Colors.white54,
                                  fontSize: 11,
                                  fontStyle: FontStyle.italic)),
                        ],
                      ])),
                  if (isOwn)
                    GestureDetector(
                      onTap: () async {
                        await FirebaseFirestore.instance
                            .collection('ocs')
                            .doc(ocId)
                            .collection('relationships')
                            .doc(relationships[i].id)
                            .delete();
                      },
                      child: Icon(Icons.delete_outline,
                          color: Colors.red.withValues(alpha: 0.5), size: 18),
                    ),
                ]),
              );
            },
          ),
        ),
      ]),
    );
  }
}

// ── Add relationship sheet ──
class _AddRelationshipSheet extends StatefulWidget {
  final String ocId, ocName;
  final String? ocImageUrl;
  const _AddRelationshipSheet(
      {required this.ocId, required this.ocName, required this.ocImageUrl});
  @override
  State<_AddRelationshipSheet> createState() => _AddRelationshipSheetState();
}

class _AddRelationshipSheetState extends State<_AddRelationshipSheet> {
  int _step = 1;
  String? _selectedOcId, _selectedOcName, _selectedOcImageUrl;
  String _role = '';
  String _customRole = '';
  final _descCtrl = TextEditingController();
  final _customRoleCtrl = TextEditingController();
  bool _saving = false;

  static const _rolePresets = [
    'Sister',
    'Brother',
    'Rival',
    'Best friend',
    'Lover',
    'Enemy',
    'Mentor',
    'Childhood friend',
    'Confidant',
    'Lab partner',
    'Close friend',
    'Custom...',
  ];

  @override
  void dispose() {
    _descCtrl.dispose();
    _customRoleCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final finalRole =
        _role == 'Custom...' ? _customRoleCtrl.text.trim() : _role;
    if (finalRole.isEmpty || _selectedOcId == null) return;
    setState(() => _saving = true);

    await FirebaseFirestore.instance
        .collection('ocs')
        .doc(widget.ocId)
        .collection('relationships')
        .add({
      'relatedOcId': _selectedOcId,
      'relatedOcName': _selectedOcName,
      'relatedOcImageUrl': _selectedOcImageUrl,
      'role': finalRole,
      'description': _descCtrl.text.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    });

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding:
          EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.85),
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: kGold.withValues(alpha: 0.2)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        child: _step == 1 ? _buildStep1() : _buildStep2(),
      ),
    );
  }

  Widget _buildStep1() {
    final me = FirebaseAuth.instance.currentUser!;
    return Column(mainAxisSize: MainAxisSize.min, children: [
      _handle(),
      const SizedBox(height: 16),
      const Text('🕸️ Add a connection',
          style: TextStyle(
              color: kGoldLight, fontSize: 17, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text('Which OC is connected to ${widget.ocName}?',
          style: const TextStyle(color: Colors.white38, fontSize: 12)),
      const SizedBox(height: 16),
      Flexible(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('ocs')
              .where('authorId', isEqualTo: me.uid)
              .where('type', isEqualTo: 'character')
              .snapshots(),
          builder: (_, snap) {
            final docs = (snap.data?.docs ?? [])
                .where((d) => d.id != widget.ocId)
                .toList();
            if (docs.isEmpty) {
              return const Center(
                  child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('You need at least 2 OCs to add connections!',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white38)),
              ));
            }
            return GridView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 0.8),
              itemCount: docs.length,
              itemBuilder: (_, i) {
                final d = docs[i].data();
                final name = d['name'] as String? ?? '?';
                final imageUrl = d['imageUrl'] as String?;
                final isSelected = _selectedOcId == docs[i].id;
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedOcId = docs[i].id;
                    _selectedOcName = name;
                    _selectedOcImageUrl = imageUrl;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      color: isSelected
                          ? kRebel.withValues(alpha: 0.2)
                          : Colors.white.withValues(alpha: 0.04),
                      border: Border.all(
                          color: isSelected ? kRebel : Colors.white12,
                          width: isSelected ? 2 : 1),
                    ),
                    child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _HexAvatar(
                            imageUrl: imageUrl,
                            size: 52,
                            isCenter: false,
                            borderColor: isSelected ? kRebel : Colors.white24,
                          ),
                          const SizedBox(height: 6),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: Text(name,
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color:
                                      isSelected ? kRebelLight : Colors.white70,
                                  fontSize: 11,
                                  fontWeight: isSelected
                                      ? FontWeight.w700
                                      : FontWeight.normal,
                                )),
                          ),
                        ]),
                  ),
                );
              },
            );
          },
        ),
      ),
      const SizedBox(height: 16),
      _goldBtn(
        label: _selectedOcId == null ? 'Pick an OC first' : 'Next  →',
        enabled: _selectedOcId != null,
        onTap: () => setState(() => _step = 2),
      ),
    ]);
  }

  Widget _buildStep2() {
    final finalRole =
        _role == 'Custom...' ? _customRoleCtrl.text.trim() : _role;
    final canSave = finalRole.isNotEmpty;
    return SingleChildScrollView(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        _handle(),
        const SizedBox(height: 16),
        Row(children: [
          GestureDetector(
            onTap: () => setState(() => _step = 1),
            child: const Icon(Icons.arrow_back_ios_new,
                color: Colors.white38, size: 16),
          ),
          const SizedBox(width: 12),
          _HexAvatar(
            imageUrl: _selectedOcImageUrl,
            size: 40,
            isCenter: false,
            borderColor: kRebel,
          ),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_selectedOcName ?? '',
                style: const TextStyle(
                    color: kGoldLight,
                    fontSize: 14,
                    fontWeight: FontWeight.w700)),
            Text('connected to ${widget.ocName}',
                style: const TextStyle(color: Colors.white38, fontSize: 11)),
          ]),
        ]),
        const SizedBox(height: 20),
        Align(
            alignment: Alignment.centerLeft,
            child: Text('WHAT IS THEIR RELATIONSHIP?',
                style: TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w600))),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _rolePresets.map((preset) {
            final isActive = _role == preset;
            return GestureDetector(
              onTap: () => setState(() => _role = preset),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: isActive
                      ? kRebel.withValues(alpha: 0.2)
                      : Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                      color: isActive
                          ? kRebel.withValues(alpha: 0.7)
                          : Colors.white12),
                ),
                child: Text(preset,
                    style: TextStyle(
                      color: isActive ? kRebelLight : Colors.white54,
                      fontSize: 12,
                      fontWeight:
                          isActive ? FontWeight.w700 : FontWeight.normal,
                    )),
              ),
            );
          }).toList(),
        ),
        if (_role == 'Custom...') ...[
          const SizedBox(height: 12),
          TextField(
            controller: _customRoleCtrl,
            onChanged: (_) => setState(() {}),
            style: const TextStyle(color: Colors.white, fontSize: 13),
            decoration: InputDecoration(
              hintText: 'e.g. older sister, nemesis, secret crush...',
              hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25)),
              filled: true,
              fillColor: Colors.white.withValues(alpha: 0.04),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: kRebel.withValues(alpha: 0.3))),
              focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: kRebel)),
            ),
          ),
        ],
        const SizedBox(height: 14),
        Align(
            alignment: Alignment.centerLeft,
            child: Text('SHORT DESCRIPTION (optional)',
                style: TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                    letterSpacing: 2,
                    fontWeight: FontWeight.w600))),
        const SizedBox(height: 8),
        TextField(
          controller: _descCtrl,
          maxLines: 2,
          maxLength: 100,
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            hintText: 'e.g. They grew up together but drifted apart...',
            hintStyle: TextStyle(color: Colors.white.withValues(alpha: 0.25)),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.04),
            counterStyle: const TextStyle(color: Colors.white24, fontSize: 10),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: kRebel.withValues(alpha: 0.25))),
            focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: kRebel)),
          ),
        ),
        const SizedBox(height: 20),
        _goldBtn(
          label: _saving ? '' : 'Add to web  🕸️',
          enabled: canSave && !_saving,
          loading: _saving,
          onTap: _save,
        ),
      ]),
    );
  }

  Widget _handle() => Container(
      width: 40,
      height: 4,
      decoration: BoxDecoration(
          color: Colors.white24, borderRadius: BorderRadius.circular(2)));

  Widget _goldBtn(
          {required String label,
          required bool enabled,
          required VoidCallback onTap,
          bool loading = false}) =>
      GestureDetector(
        onTap: enabled ? onTap : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 15),
          decoration: BoxDecoration(
            gradient: enabled
                ? const LinearGradient(
                    colors: [Color(0xFFB8860B), kGold, kGoldLight])
                : null,
            color: !enabled ? Colors.white.withValues(alpha: 0.06) : null,
            borderRadius: BorderRadius.circular(30),
            boxShadow: enabled
                ? [
                    BoxShadow(
                        color: kGold.withValues(alpha: 0.35), blurRadius: 16)
                  ]
                : [],
          ),
          child: Center(
              child: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          color: kNight, strokeWidth: 2))
                  : Text(label,
                      style: TextStyle(
                          color: enabled ? kNight : Colors.white24,
                          fontWeight: FontWeight.w800,
                          fontSize: 14))),
        ),
      );
}

