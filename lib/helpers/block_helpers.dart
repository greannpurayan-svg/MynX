import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

// ─────────────────────────────────────────────
//  BLOCK HELPERS
// ─────────────────────────────────────────────
Future<void> blockUser(String targetUid) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null || me.uid == targetUid) return;
  final blockId = "${me.uid}_$targetUid";
  await FirebaseFirestore.instance.collection("blocks").doc(blockId).set({
    "blockerId": me.uid,
    "blockedId": targetUid,
    "createdAt": FieldValue.serverTimestamp(),
  });
}

Future<void> unblockUser(String targetUid) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return;
  final blockId = "${me.uid}_$targetUid";
  await FirebaseFirestore.instance.collection("blocks").doc(blockId).delete();
}

Future<bool> isBlocked(String targetUid) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return false;
  final blockId = "${me.uid}_$targetUid";
  final doc =
      await FirebaseFirestore.instance.collection("blocks").doc(blockId).get();
  return doc.exists;
}

Future<void> muteUser(String targetUid) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null || me.uid == targetUid) return;
  await FirebaseFirestore.instance.collection('users').doc(me.uid).set({
    'mutedUsers': FieldValue.arrayUnion([targetUid])
  }, SetOptions(merge: true));
}

Future<void> unmuteUser(String targetUid) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return;
  await FirebaseFirestore.instance.collection('users').doc(me.uid).set({
    'mutedUsers': FieldValue.arrayRemove([targetUid])
  }, SetOptions(merge: true));
}

Future<bool> isMuted(String targetUid) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return false;
  final doc =
      await FirebaseFirestore.instance.collection('users').doc(me.uid).get();
  final muted = List<String>.from(doc.data()?['mutedUsers'] ?? []);
  return muted.contains(targetUid);
}
