import 'package:flutter/material.dart';
import 'profile_setup_screen.dart' show LoginScreen;

class LoreIntroScreen extends StatefulWidget {
  const LoreIntroScreen({super.key});

  @override
  State<LoreIntroScreen> createState() => _LoreIntroScreenState();
}

class _LoreIntroScreenState extends State<LoreIntroScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        PageRouteBuilder(
          pageBuilder: (_, __, ___) => const LoginScreen(),
          transitionsBuilder: (_, anim, __, child) =>
              FadeTransition(opacity: anim, child: child),
          transitionDuration: const Duration(milliseconds: 800),
        ),
        (route) => false,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}
