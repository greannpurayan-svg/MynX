import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

Future<void> sendNotification({
  required String toUid,
  required String type,
  required String fromUid,
  required String fromUsername,
  required String fromPhotoUrl,
  required String body,
  String? postId,
  String? ocId,
}) async {
  if (toUid == fromUid) return;

  await FirebaseFirestore.instance
      .collection("notifications")
      .doc(toUid)
      .collection("userNotifications")
      .add({
    "toUid": toUid,
    "type": type,
    "fromUid": fromUid,
    "fromUsername": fromUsername,
    "fromPhotoUrl": fromPhotoUrl,
    "body": body,
    "postId": postId,
    "chatId": postId,
    "chatTitle": "@$fromUsername",
    "ocId": ocId,
    "read": false,
    "createdAt": FieldValue.serverTimestamp(),
  });
}
