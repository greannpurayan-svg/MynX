import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../constants.dart';
import '../helpers/image_helpers.dart';

// ─────────────────────────────────────────────
//  BIO ELEMENT MODEL
// ─────────────────────────────────────────────
enum BioElementType { text, image }

class BioElement {
  final String id;
  BioElementType type;
  double x, y;

  // Text props
  String text;
  double fontSize;
  Color color;
  bool bold;
  bool italic;

  // Image props
  String imageUrl;
  double width;
  double height;

  BioElement({
    required this.id,
    required this.type,
    required this.x,
    required this.y,
    this.text = '',
    this.fontSize = 16,
    this.color = Colors.white,
    this.bold = false,
    this.italic = false,
    this.imageUrl = '',
    this.width = 120,
    this.height = 120,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'x': x,
        'y': y,
        'text': text,
        'fontSize': fontSize,
        'color': color.value,
        'bold': bold,
        'italic': italic,
        'imageUrl': imageUrl,
        'width': width,
        'height': height,
      };

  factory BioElement.fromJson(Map<String, dynamic> j) => BioElement(
        id: j['id'] ?? '',
        type: j['type'] == 'image' ? BioElementType.image : BioElementType.text,
        x: (j['x'] as num).toDouble(),
        y: (j['y'] as num).toDouble(),
        text: j['text'] ?? '',
        fontSize: (j['fontSize'] as num?)?.toDouble() ?? 16,
        color: Color(j['color'] as int? ?? 0xFFFFFFFF),
        bold: j['bold'] ?? false,
        italic: j['italic'] ?? false,
        imageUrl: j['imageUrl'] ?? '',
        width: (j['width'] as num?)?.toDouble() ?? 120,
        height: (j['height'] as num?)?.toDouble() ?? 120,
      );
}

// ─────────────────────────────────────────────
//  BIO EDITOR PAGE
// ─────────────────────────────────────────────
class BioEditorPage extends StatefulWidget {
  const BioEditorPage({super.key});
  @override
  State<BioEditorPage> createState() => _BioEditorPageState();
}

class _BioEditorPageState extends State<BioEditorPage> {
  final List<BioElement> _elements = [];
  String? _selectedId;
  bool _saving = false;
  bool _loaded = false;

  // For dragging
  Offset _dragStart = Offset.zero;
  double _elemStartX = 0;
  double _elemStartY = 0;

  static const _kCanvasBg = Color(0xFF0A0816);

  final _colorOptions = [
    Colors.white,
    const Color(0xFFC9A84C), // gold
    const Color(0xFFAA8FCC), // purple
    const Color(0xFF7BBFCC), // blue
    const Color(0xFF86EFAC), // green
    const Color(0xFFF87171), // red
    const Color(0xFFFBBF24), // yellow
    const Color(0xFFEC4899), // pink
  ];

  @override
  void initState() {
    super.initState();
    _loadBio();
  }

  Future<void> _loadBio() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .get();
    final raw = doc.data()?['bioCanvas'] as String?;
    if (raw != null && raw.isNotEmpty) {
      final list = jsonDecode(raw) as List;
      setState(() {
        _elements.addAll(list.map((e) => BioElement.fromJson(e)));
      });
    }
    setState(() => _loaded = true);
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;
    final json = jsonEncode(_elements.map((e) => e.toJson()).toList());
    await FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .set({'bioCanvas': json}, SetOptions(merge: true));
    setState(() => _saving = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('Bio saved! ✨'),
        backgroundColor: kRebel.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
      Navigator.pop(context);
    }
  }

  void _addText() {
    final el = BioElement(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: BioElementType.text,
      x: 40,
      y: 80 + _elements.length * 40,
      text: 'Tap to edit',
      fontSize: 16,
      color: Colors.white,
    );
    setState(() {
      _elements.add(el);
      _selectedId = el.id;
    });
    _editText(el);
  }

  Future<void> _addImage() async {
    final f = await pickImage();
    if (f == null) return;
    final user = FirebaseAuth.instance.currentUser!;
    final url = await uploadImage(f,
        'bio_images/${user.uid}_${DateTime.now().millisecondsSinceEpoch}.jpg');
    if (url == null) return;
    final el = BioElement(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      type: BioElementType.image,
      x: 40,
      y: 80 + _elements.length * 30,
      imageUrl: url,
      width: 150,
      height: 150,
    );
    setState(() {
      _elements.add(el);
      _selectedId = el.id;
    });
  }

  void _editText(BioElement el) {
    final ctrl = TextEditingController(text: el.text);
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF12093A),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kGold.withValues(alpha: 0.3)),
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('EDIT TEXT',
                style: TextStyle(
                    color: kGoldLight, fontSize: 10, letterSpacing: 3)),
            const SizedBox(height: 16),
            TextField(
              controller: ctrl,
              maxLines: 4,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Write something...',
                hintStyle:
                    TextStyle(color: Colors.white.withValues(alpha: 0.3)),
                filled: true,
                fillColor: Colors.white.withValues(alpha: 0.05),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: kGold.withValues(alpha: 0.2)),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: kGold.withValues(alpha: 0.2)),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: kGold),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                setState(() => el.text = ctrl.text);
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: kGold,
                foregroundColor: kNight,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
              ),
              child: const Text('Done',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ]),
        ),
      ),
    );
  }

  void _deleteSelected() {
    if (_selectedId == null) return;
    setState(() {
      _elements.removeWhere((e) => e.id == _selectedId);
      _selectedId = null;
    });
  }

  BioElement? get _selected => _selectedId == null
      ? null
      : _elements
          .cast<BioElement?>()
          .firstWhere((e) => e?.id == _selectedId, orElse: () => null);

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final canvasH =
        size.height - kToolbarHeight - MediaQuery.of(context).padding.top - 120;

    return Scaffold(
      backgroundColor: _kCanvasBg,
      appBar: AppBar(
        backgroundColor: const Color(0xFF12093A),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white54),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('BIO CANVAS',
            style:
                TextStyle(color: kGoldLight, fontSize: 12, letterSpacing: 3)),
        actions: [
          if (_selectedId != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Color(0xFFF87171)),
              onPressed: _deleteSelected,
            ),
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
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                          color: kNight, strokeWidth: 2))
                  : const Text('Save',
                      style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator(color: kGold))
          : Column(
              children: [
                // ── Toolbar ──
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  color: const Color(0xFF0D0820),
                  child: Row(children: [
                    _toolBtn(Icons.text_fields, 'Text', _addText),
                    const SizedBox(width: 10),
                    _toolBtn(Icons.image_outlined, 'Image', _addImage),
                    const SizedBox(width: 10),
                    _toolBtn(Icons.delete_sweep_outlined, 'Clear All', () {
                      setState(() {
                        _elements.clear();
                        _selectedId = null;
                      });
                    }),
                    const Spacer(),
                    const Flexible(
                      child: Text('Drag to move',
                          overflow: TextOverflow.ellipsis,
                          style:
                              TextStyle(color: Colors.white24, fontSize: 9.5)),
                    ),
                  ]),
                ),

                // ── Selected element controls ──
                if (_selected != null) _buildControlBar(_selected!),

                // ── Canvas ──
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedId = null),
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: _kCanvasBg,
                        border:
                            Border.all(color: kGold.withValues(alpha: 0.08)),
                      ),
                      child: Stack(
                        clipBehavior: Clip.hardEdge,
                        children: [
                          // Grid hint
                          Positioned.fill(
                            child: CustomPaint(painter: _GridPainter()),
                          ),
                          // Elements
                          ..._elements.map((el) => _buildElement(el)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _toolBtn(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kGold.withValues(alpha: 0.15)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: kGoldLight, size: 15),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(color: kGoldLight, fontSize: 11)),
        ]),
      ),
    );
  }

  Widget _buildControlBar(BioElement el) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      color: const Color(0xFF100830),
      child: el.type == BioElementType.text
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                // Edit text
                _ctrlBtn(Icons.edit, () => _editText(el)),
                const SizedBox(width: 8),
                // Bold
                _ctrlToggle(Icons.format_bold, el.bold,
                    () => setState(() => el.bold = !el.bold)),
                const SizedBox(width: 8),
                // Italic
                _ctrlToggle(Icons.format_italic, el.italic,
                    () => setState(() => el.italic = !el.italic)),
                const SizedBox(width: 8),
                // Font size down
                _ctrlBtn(
                    Icons.text_decrease,
                    () => setState(
                        () => el.fontSize = (el.fontSize - 2).clamp(10, 48))),
                const SizedBox(width: 4),
                Text('${el.fontSize.toInt()}',
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 11)),
                // Font size up
                _ctrlBtn(
                    Icons.text_increase,
                    () => setState(
                        () => el.fontSize = (el.fontSize + 2).clamp(10, 48))),
                const SizedBox(width: 8),
                // Colors
                ..._colorOptions.map((c) => GestureDetector(
                      onTap: () => setState(() => el.color = c),
                      child: Container(
                        margin: const EdgeInsets.only(right: 6),
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: el.color == c
                                ? Colors.white
                                : Colors.transparent,
                            width: 2,
                          ),
                        ),
                      ),
                    )),
              ]),
            )
          : SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(children: [
                const Text('Image size:',
                    style: TextStyle(color: Colors.white38, fontSize: 11)),
                const SizedBox(width: 8),
                _ctrlBtn(
                    Icons.remove,
                    () => setState(() {
                          el.width = (el.width - 20).clamp(60, 400);
                          el.height = (el.height - 20).clamp(60, 400);
                        })),
                const SizedBox(width: 4),
                Text('${el.width.toInt()}px',
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 11)),
                _ctrlBtn(
                    Icons.add,
                    () => setState(() {
                          el.width = (el.width + 20).clamp(60, 400);
                          el.height = (el.height + 20).clamp(60, 400);
                        })),
              ]),
            ),
    );
  }

  Widget _ctrlBtn(IconData icon, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: Colors.white70, size: 16),
        ),
      );

  Widget _ctrlToggle(IconData icon, bool active, VoidCallback onTap) =>
      GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: active
                ? kGold.withValues(alpha: 0.2)
                : Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: active ? kGold : Colors.transparent),
          ),
          child:
              Icon(icon, color: active ? kGoldLight : Colors.white70, size: 16),
        ),
      );

  Widget _buildElement(BioElement el) {
    final isSelected = _selectedId == el.id;

    Widget child;
    if (el.type == BioElementType.text) {
      child = Text(
        el.text,
        style: TextStyle(
          color: el.color,
          fontSize: el.fontSize,
          fontWeight: el.bold ? FontWeight.bold : FontWeight.normal,
          fontStyle: el.italic ? FontStyle.italic : FontStyle.normal,
        ),
      );
    } else {
      child = ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.network(
          el.imageUrl,
          width: el.width,
          height: el.height,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            width: el.width,
            height: el.height,
            color: Colors.white12,
            child: const Icon(Icons.broken_image, color: Colors.white38),
          ),
        ),
      );
    }

    return Positioned(
      left: el.x,
      top: el.y,
      child: GestureDetector(
        onTap: () => setState(() => _selectedId = el.id),
        onDoubleTap:
            el.type == BioElementType.text ? () => _editText(el) : null,
        onPanStart: (d) {
          setState(() => _selectedId = el.id);
          _dragStart = d.globalPosition;
          _elemStartX = el.x;
          _elemStartY = el.y;
        },
        onPanUpdate: (d) {
          final dx = d.globalPosition.dx - _dragStart.dx;
          final dy = d.globalPosition.dy - _dragStart.dy;
          setState(() {
            final size = MediaQuery.of(context).size;
            el.x = (_elemStartX + dx).clamp(0, size.width - 50);
            el.y = (_elemStartY + dy).clamp(0, size.height - 100);
          });
        },
        child: Container(
          decoration: isSelected
              ? BoxDecoration(
                  border: Border.all(
                      color: kGold.withValues(alpha: 0.7), width: 1.5),
                  borderRadius: BorderRadius.circular(4),
                )
              : null,
          padding: const EdgeInsets.all(4),
          child: child,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  GRID PAINTER
// ─────────────────────────────────────────────
class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.03)
      ..strokeWidth = 0.5;
    const step = 40.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(_) => false;
}

// ─────────────────────────────────────────────
//  BIO CANVAS VIEWER (used in profile BIO tab)
// ─────────────────────────────────────────────
class BioCanvasViewer extends StatelessWidget {
  final String uid;
  const BioCanvasViewer({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream:
          FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
      builder: (_, snap) {
        final raw = snap.data?.data()?['bioCanvas'] as String?;
        if (raw == null || raw.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.only(left: 24, right: 24, bottom: 120),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('🌙', style: TextStyle(fontSize: 40)),
                SizedBox(height: 14),
                Text('Add a bio on your edit profile page!',
                    style: TextStyle(
                        color: Colors.white38,
                        fontSize: 14,
                        fontStyle: FontStyle.italic),
                    textAlign: TextAlign.center),
              ]),
            ),
          );
        }

        final list = jsonDecode(raw) as List;
        final elements = list.map((e) => BioElement.fromJson(e)).toList();

        return SizedBox.expand(
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: elements.map((el) {
              Widget child;
              if (el.type == BioElementType.text) {
                child = Text(
                  el.text,
                  style: TextStyle(
                    color: el.color,
                    fontSize: el.fontSize,
                    fontWeight: el.bold ? FontWeight.bold : FontWeight.normal,
                    fontStyle: el.italic ? FontStyle.italic : FontStyle.normal,
                  ),
                );
              } else {
                child = ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    el.imageUrl,
                    width: el.width,
                    height: el.height,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(),
                  ),
                );
              }
              return Positioned(left: el.x, top: el.y, child: child);
            }).toList(),
          ),
        );
      },
    );
  }
}
