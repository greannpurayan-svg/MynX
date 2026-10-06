import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

const _chars = 'abcdefghijklmnopqrstuvwxyz0123456789';

String generateHandle(String username) {
  final rand = Random();
  final suffix =
      List.generate(4, (_) => _chars[rand.nextInt(_chars.length)]).join();
  // sanitize: lowercase, strip spaces/specials, max 15 chars
  final base = username
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9_]'), '')
      .substring(0, username.length.clamp(0, 15));
  return '${base}_$suffix';
}

Future<void> ensureHandle(String uid, String username) async {
  final ref = FirebaseFirestore.instance.collection('users').doc(uid);
  final snap = await ref.get();
  final existing = snap.data()?['handle'] as String?;
  if (existing != null && existing.isNotEmpty) return; // already has one
  final handle = generateHandle(username);
  await ref.update({'handle': handle});
}
