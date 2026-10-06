import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../constants.dart';
import '../helpers/notification_helpers.dart';

// ─────────────────────────────────────────────
//  _sendRpRequest — top-level shared function
// ─────────────────────────────────────────────
void showRealmSnack(BuildContext context, String message,
    {bool isError = false}) {
  showDialog(
    context: context,
    barrierDismissible: true,
    barrierColor: Colors.black.withValues(alpha: 0.4),
    builder: (_) => Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        decoration: BoxDecoration(
          color: kDeep,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isError
                ? Colors.red.withValues(alpha: 0.35)
                : kGold.withValues(alpha: 0.3),
          ),
          boxShadow: [
            BoxShadow(
              color: isError
                  ? Colors.red.withValues(alpha: 0.15)
                  : kGold.withValues(alpha: 0.15),
              blurRadius: 30,
            ),
          ],
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              isError
                  ? Colors.red.withValues(alpha: 0.08)
                  : kRebel.withValues(alpha: 0.08),
              kDeep,
            ],
          ),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isError
                  ? Colors.red.withValues(alpha: 0.12)
                  : kGold.withValues(alpha: 0.12),
              border: Border.all(
                color: isError
                    ? Colors.red.withValues(alpha: 0.4)
                    : kGold.withValues(alpha: 0.4),
              ),
            ),
            child: Icon(
              isError ? Icons.block_outlined : Icons.auto_awesome,
              color: isError ? Colors.redAccent : kGoldLight,
              size: 16,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isError ? Colors.white70 : Colors.white,
              fontSize: 13,
              height: 1.55,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 16),
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(30),
                border: Border.all(
                  color: isError
                      ? Colors.red.withValues(alpha: 0.3)
                      : kGold.withValues(alpha: 0.3),
                ),
                color: isError
                    ? Colors.red.withValues(alpha: 0.08)
                    : kGold.withValues(alpha: 0.08),
              ),
              child: Text(
                "Understood",
                style: TextStyle(
                  color: isError ? Colors.redAccent : kGoldLight,
                  fontSize: 12,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ]),
      ),
    ),
  );
}

Future<void> sendRpRequest(BuildContext context,
    QueryDocumentSnapshot<Map<String, dynamic>> doc) async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return;
  final d = doc.data();
  final toUid = d["authorId"] as String? ?? "";
  final ocName = d["name"] as String? ?? "?";

  // ── Rate limit: max 1 RP request to same OC per 24 hours ──
  final existing = await FirebaseFirestore.instance
      .collection("rp_requests")
      .where("fromUid", isEqualTo: me.uid)
      .where("ocId", isEqualTo: doc.id)
      .where("createdAt",
          isGreaterThan: Timestamp.fromDate(
              DateTime.now().subtract(const Duration(hours: 24))))
      .get();
  if (existing.docs.isNotEmpty) {
    if (context.mounted) {
      showRealmSnack(
          context, "You already sent a request\nfor this OC recently.");
    }
    return;
  }

  if (toUid == me.uid) {
    showRealmSnack(
        context, "That's your own character.\nYou can't request yourself.",
        isError: true);
    return;
  }

  String msg = "";
  final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => Dialog(
          backgroundColor: Colors.transparent,
          child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                  color: kDeep,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kGold.withValues(alpha: 0.25)),
                  boxShadow: [
                    BoxShadow(
                        color: kRebel.withValues(alpha: 0.2), blurRadius: 30)
                  ]),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text("📩 RP Request",
                    style: TextStyle(
                        color: kGoldLight,
                        fontSize: 18,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Text('Send a request to RP with "$ocName"?',
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(color: Colors.white54, fontSize: 13)),
                const SizedBox(height: 14),
                TextField(
                    autofocus: true,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    decoration: InputDecoration(
                        hintText: "Leave a message (optional)...",
                        hintStyle: TextStyle(
                            color: Colors.white.withValues(alpha: 0.25)),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.05),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                                color: kRebel.withValues(alpha: 0.3))),
                        focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(color: kRebel))),
                    onChanged: (v) => msg = v),
                const SizedBox(height: 16),
                Row(children: [
                  Expanded(
                      child: OutlinedButton(
                          onPressed: () => Navigator.pop(context, false),
                          style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white38,
                              side: BorderSide(
                                  color: Colors.white.withValues(alpha: 0.1)),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20))),
                          child: const Text("Cancel"))),
                  const SizedBox(width: 10),
                  Expanded(
                      child: ElevatedButton(
                          onPressed: () => Navigator.pop(context, true),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: kGold,
                              foregroundColor: kNight,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(20))),
                          child: const Text("Send 📩",
                              style: TextStyle(fontWeight: FontWeight.bold)))),
                ]),
              ]))));

  if (confirmed != true) return;

  await FirebaseFirestore.instance.collection("rp_requests").add({
    "fromUid": me.uid,
    "fromUsername": me.displayName ?? "rebel",
    "fromPhotoUrl": me.photoURL ?? "",
    "toUid": toUid,
    "ocId": doc.id,
    "ocName": ocName,
    "message": msg.trim(),
    "status": "pending",
    "ocType": d["type"] as String? ?? "character",
    "createdAt": FieldValue.serverTimestamp(),
  });
  await sendNotification(
    toUid: toUid,
    type: "rp_request",
    fromUid: me.uid,
    fromUsername: me.displayName ?? "rebel",
    fromPhotoUrl: me.photoURL ?? "",
    body: 'wants to RP with "$ocName" 📩',
  );

  if (context.mounted) {
    showRealmSnack(
        context, 'Your request has been sent.\n"$ocName" awaits your story.');
  }
}
