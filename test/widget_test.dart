import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mynx/main.dart';
import 'package:mynx/screens/profile_setup_screen.dart' show LoginScreen;
import 'package:mynx/screens/splash_screen.dart';

void main() {
  // Builds SplashGate on a phone-sized screen with a fake auth.
  Future<void> pumpGate(WidgetTester tester, MockFirebaseAuth auth) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(MaterialApp(home: SplashGate(auth: auth)));
  }

  testWidgets('shows SplashScreen first, before the 500ms delay',
      (tester) async {
    await pumpGate(tester, MockFirebaseAuth());

    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(LoginScreen), findsNothing);

    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump();
  });

  testWidgets('shows LoginScreen when nobody is signed in', (tester) async {
    await pumpGate(tester, MockFirebaseAuth()); // signed out by default

    await tester.pump(const Duration(milliseconds: 600)); // gate delay
    await tester.pump(); // auth stream emits "no user"

    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.byType(SplashScreen), findsNothing);
  });
}
