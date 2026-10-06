import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../services/cloudinary_service.dart';

// ─────────────────────────────────────────────
//  IMAGE HELPERS
// ─────────────────────────────────────────────

/// Opens the device image picker and returns the chosen [File], or `null`.
///
/// Set [gallery] to `false` to open the camera instead.
Future<File?> pickImage({bool gallery = true}) async {
  try {
    final p = ImagePicker();
    final x = await p.pickImage(
      source: gallery ? ImageSource.gallery : ImageSource.camera,
      imageQuality: 75,
    );
    return x != null ? File(x.path) : null;
  } catch (e) {
    debugPrint('Pick image error: $e');
    return null;
  }
}

/// Uploads [file] to Cloudinary at the given [path] and returns the
/// secure URL, or `null` on failure.
///
/// [path] follows the original Firebase-style convention so every
/// existing call-site works without modification:
///
///   `'avatars/uid.jpg'`      →  folder `avatars`
///   `'banners/uid.jpg'`      →  folder `banners`
///   `'chat_heads/uid.jpg'`   →  folder `chat_heads`
///   `'portal/uid.jpg'`       →  folder `portal`
///   `'bio_images/uid.jpg'`   →  folder `bio_images`
///
/// The filename after the final `/` is dropped — Cloudinary assigns
/// its own public_id.  Only the folder portion is forwarded.
Future<String?> uploadImage(File file, String path) async {
  final folder = _folderFrom(path);
  return CloudinaryService.instance.uploadImage(file, folder: folder);
}

// ── Private ──────────────────────────────────────────────────────────────────

/// Strips the filename from [path] and returns the folder segment(s).
///
/// `'avatars/uid.jpg'`        →  `'avatars'`
/// `'chat_heads/uid.jpg'`     →  `'chat_heads'`
/// `'a/b/c.jpg'`              →  `'a/b'`   (nested paths preserved)
/// `'bare_file.jpg'`          →  `''`      (no folder — Cloudinary root)
String _folderFrom(String path) {
  final lastSlash = path.lastIndexOf('/');
  if (lastSlash <= 0) return '';
  return path.substring(0, lastSlash);
}
