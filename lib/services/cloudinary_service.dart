import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Centralised Cloudinary upload service.
///
/// All Cloudinary credentials and HTTP multipart logic live here.
/// Nothing else in the project should construct its own upload request.
class CloudinaryService {
  // ── Credentials ─────────────────────────────────────────────────────────────
  static const _cloudName = 'djnwhxai2';
  static const _uploadPreset = 'Mynx-preset';

  static const _uploadUrl =
      'https://api.cloudinary.com/v1_1/$_cloudName/image/upload';

  // ── Singleton ────────────────────────────────────────────────────────────────
  CloudinaryService._();
  static final CloudinaryService instance = CloudinaryService._();

  // ── Public API ───────────────────────────────────────────────────────────────

  /// Uploads [file] to Cloudinary inside [folder] and returns the secure URL,
  /// or `null` on any failure.
  ///
  /// [folder] may be a simple name (`'avatars'`) or a nested path
  /// (`'avatars/subfolder'`) — Cloudinary accepts both.
  ///
  /// Supported folders (non-exhaustive):
  ///   avatars · banners · chat_heads · portal · bio_images
  Future<String?> uploadImage(
    File file, {
    required String folder,
  }) async {
    try {
      final request = http.MultipartRequest('POST', Uri.parse(_uploadUrl))
        ..fields['upload_preset'] = _uploadPreset;

      if (folder.isNotEmpty) {
        request.fields['folder'] = folder;
      }

      request.files.add(
        await http.MultipartFile.fromPath('file', file.path),
      );

      final streamed = await request.send();

      if (streamed.statusCode == 200) {
        final body = await streamed.stream.bytesToString();
        final json = jsonDecode(body) as Map<String, dynamic>;
        final url = json['secure_url'] as String?;
        if (url != null && url.isNotEmpty) return url;
        debugPrint('[CloudinaryService] Upload OK but secure_url missing.');
        return null;
      }

      debugPrint('[CloudinaryService] Upload failed (${streamed.statusCode}).');
      return null;
    } catch (e) {
      debugPrint('[CloudinaryService] Upload error: $e');
      return null;
    }
  }
}
