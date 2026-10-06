// oc_image_picker.dart
// Reusable widget: lets users manage up to 6 OC expression images.
// Existing network URLs + newly picked local Files are kept together.

import 'dart:io';
import 'package:flutter/material.dart';
import '../constants.dart';
import '../helpers/image_helpers.dart';

class OcImagePicker extends StatefulWidget {
  /// Already-saved network URLs (from Firestore).
  final List<String> existingUrls;

  /// Index of the currently "active" image among existingUrls (nullable).
  final int? activeIndex;

  /// Called whenever the list or active index changes.
  /// [urls] = existing network URLs (unchanged ones).
  /// [newFiles] = newly picked files that still need uploading.
  /// [activeIndex] = which position is active (across both lists combined).
  final void Function(
    List<String> urls,
    List<File> newFiles,
    int? activeIndex,
  ) onChange;

  const OcImagePicker({
    super.key,
    required this.existingUrls,
    required this.activeIndex,
    required this.onChange,
  });

  @override
  State<OcImagePicker> createState() => _OcImagePickerState();
}

class _OcImagePickerState extends State<OcImagePicker> {
  late List<String> _urls;
  final List<File> _newFiles = [];
  late int? _activeIndex;

  static const _maxImages = 8;

  @override
  void initState() {
    super.initState();
    _urls = List.from(widget.existingUrls);
    _activeIndex = widget.activeIndex;
  }

  // Total slots filled = saved URLs + newly picked files
  int get _totalCount => _urls.length + _newFiles.length;

  void _notify() {
    widget.onChange(_urls, List.from(_newFiles), _activeIndex);
  }

  Future<void> _pickImage() async {
    if (_totalCount >= _maxImages) return;
    final f = await pickImage();
    if (f == null) return;
    setState(() {
      _newFiles.add(f);
      // If this is the very first image, make it active
      if (_activeIndex == null) _activeIndex = 0;
    });
    _notify();
  }

  void _removeUrl(int urlIndex) {
    setState(() {
      _urls.removeAt(urlIndex);
      // Adjust active index
      if (_activeIndex != null) {
        if (_activeIndex == urlIndex) {
          _activeIndex = _totalCount > 0 ? 0 : null;
        } else if (_activeIndex! > urlIndex) {
          _activeIndex = _activeIndex! - 1;
        }
      }
    });
    _notify();
  }

  void _removeNewFile(int fileIndex) {
    setState(() {
      _newFiles.removeAt(fileIndex);
      final offsetIndex = _urls.length + fileIndex;
      if (_activeIndex != null) {
        if (_activeIndex == offsetIndex) {
          _activeIndex = _totalCount > 0 ? 0 : null;
        } else if (_activeIndex! > offsetIndex) {
          _activeIndex = _activeIndex! - 1;
        }
      }
    });
    _notify();
  }

  void _setActive(int index) {
    setState(() => _activeIndex = index);
    _notify();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(children: [
          Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              color: kGold.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(7),
            ),
            child:
                const Center(child: Text("🖼", style: TextStyle(fontSize: 11))),
          ),
          const SizedBox(width: 8),
          Text(
            "OC IMAGES  ($_totalCount/$_maxImages)",
            style: TextStyle(
              color: kGold.withValues(alpha: 0.8),
              fontSize: 9,
              letterSpacing: 2.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            "· tap to set active",
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.25),
              fontSize: 9,
            ),
          ),
        ]),
        const SizedBox(height: 12),
        SizedBox(
          height: 90,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              // ── Existing network images ──
              ...List.generate(_urls.length, (i) {
                final isActive = _activeIndex == i;
                return _ImageSlot(
                  key: ValueKey('url_$i'),
                  isActive: isActive,
                  onTap: () => _setActive(i),
                  onRemove: () => _removeUrl(i),
                  child: Image.network(_urls[i], fit: BoxFit.cover),
                );
              }),

              // ── Newly picked local files ──
              ...List.generate(_newFiles.length, (i) {
                final globalIndex = _urls.length + i;
                final isActive = _activeIndex == globalIndex;
                return _ImageSlot(
                  key: ValueKey('file_$i'),
                  isActive: isActive,
                  onTap: () => _setActive(globalIndex),
                  onRemove: () => _removeNewFile(i),
                  child: Image.file(_newFiles[i], fit: BoxFit.cover),
                );
              }),

              // ── Add button ──
              if (_totalCount < _maxImages)
                GestureDetector(
                  onTap: _pickImage,
                  child: Container(
                    width: 80,
                    height: 80,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: kGold.withValues(alpha: 0.25),
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_photo_alternate_outlined,
                            color: kGold.withValues(alpha: 0.5), size: 22),
                        const SizedBox(height: 4),
                        Text(
                          "add",
                          style: TextStyle(
                              color: kGold.withValues(alpha: 0.5), fontSize: 9),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (_totalCount > 0) ...[
          const SizedBox(height: 8),
          Text(
            _activeIndex != null
                ? "Image ${_activeIndex! + 1} is your default OC pic"
                : "Tap an image to set it as default",
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.3), fontSize: 10),
          ),
        ],
      ],
    );
  }
}

class _ImageSlot extends StatelessWidget {
  final bool isActive;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final Widget child;

  const _ImageSlot({
    super.key,
    required this.isActive,
    required this.onTap,
    required this.onRemove,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: 80,
        height: 80,
        margin: const EdgeInsets.only(right: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isActive ? kGold : Colors.white.withValues(alpha: 0.12),
            width: isActive ? 2 : 1,
          ),
          boxShadow: isActive
              ? [BoxShadow(color: kGold.withValues(alpha: 0.35), blurRadius: 8)]
              : [],
        ),
        child: Stack(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(13),
            child: SizedBox.expand(child: child),
          ),
          // Active badge
          if (isActive)
            Positioned(
              bottom: 4,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: kGold.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    "active",
                    style: TextStyle(
                        color: kNight,
                        fontSize: 7,
                        fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          // Remove button
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                width: 18,
                height: 18,
                decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    shape: BoxShape.circle),
                child: const Icon(Icons.close, color: Colors.white, size: 11),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
