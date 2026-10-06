import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

// ─────────────────────────────────────────────
//  GOOGLE SIGN-IN
// ─────────────────────────────────────────────
Future<UserCredential> signInWithGoogle() async {
  if (kIsWeb) {
    final p = GoogleAuthProvider()
      ..setCustomParameters({"prompt": "select_account"});
    return await FirebaseAuth.instance.signInWithPopup(p);
  }
  final gs = GoogleSignIn();
  final acc = await gs.signIn();
  if (acc == null) throw Exception("Sign in aborted");
  final a = await acc.authentication;
  return await FirebaseAuth.instance.signInWithCredential(
    GoogleAuthProvider.credential(
      accessToken: a.accessToken,
      idToken: a.idToken,
    ),
  );
}
