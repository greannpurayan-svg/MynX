import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'notification_helpers.dart';

Future<void> followUser(String targetUid) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null || me.uid == targetUid) return;

  final followId = '${me.uid}_$targetUid';
  final batch = FirebaseFirestore.instance.batch();

  // 1. Write to follows collection
  batch.set(
    FirebaseFirestore.instance.collection('follows').doc(followId),
    {
      'followerId': me.uid,
      'followingId': targetUid,
      'createdAt': FieldValue.serverTimestamp(),
    },
  );

  // 2. Update target's followers array
  batch.set(
    FirebaseFirestore.instance.collection('users').doc(targetUid),
    {
      'followers': FieldValue.arrayUnion([me.uid])
    },
    SetOptions(merge: true),
  );

// 3. Update my following array
  batch.set(
    FirebaseFirestore.instance.collection('users').doc(me.uid),
    {
      'following': FieldValue.arrayUnion([targetUid])
    },
    SetOptions(merge: true),
  );
  await batch.commit();

  // Notification after batch (non-critical, don't await in main flow)
  sendNotification(
    toUid: targetUid,
    type: 'new_follower',
    fromUid: me.uid,
    fromUsername: me.displayName ?? 'rebel',
    fromPhotoUrl: me.photoURL ?? '',
    body: 'started following you 🌙',
  ).catchError((_) {});
}

Future<void> unfollowUser(String targetUid) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return;

  final followId = '${me.uid}_$targetUid';
  final batch = FirebaseFirestore.instance.batch();

  // 1. Delete from follows collection
  batch.delete(
    FirebaseFirestore.instance.collection('follows').doc(followId),
  );

  batch.set(
    FirebaseFirestore.instance.collection('users').doc(targetUid),
    {
      'followers': FieldValue.arrayRemove([me.uid])
    },
    SetOptions(merge: true),
  );
  batch.set(
    FirebaseFirestore.instance.collection('users').doc(me.uid),
    {
      'following': FieldValue.arrayRemove([targetUid])
    },
    SetOptions(merge: true),
  );
  await batch.commit();
}

Future<bool> isFollowing(String targetUid) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return false;
  final followId = '${me.uid}_$targetUid';
  final doc = await FirebaseFirestore.instance
      .collection('follows')
      .doc(followId)
      .get();
  return doc.exists;
}
