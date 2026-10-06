import '../constants.dart';
import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import '../themes.dart';

class NoInternetScreen extends StatefulWidget {
  final Widget child;
  const NoInternetScreen({super.key, required this.child});

  @override
  State<NoInternetScreen> createState() => _NoInternetScreenState();
}

class _NoInternetScreenState extends State<NoInternetScreen>
    with SingleTickerProviderStateMixin {
  bool _offline = false;
  late StreamSubscription<List<ConnectivityResult>> _sub;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1600))
      ..repeat(reverse: true);
    _pulse = CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut);

    _sub = Connectivity().onConnectivityChanged.listen((results) {
      final offline = results.every((r) => r == ConnectivityResult.none);
      if (mounted && offline != _offline) setState(() => _offline = offline);
    });

    // Check immediately on launch
    Connectivity().checkConnectivity().then((results) {
      final offline = results.every((r) => r == ConnectivityResult.none);
      if (mounted && offline != _offline) setState(() => _offline = offline);
    });
  }

  @override
  void dispose() {
    _sub.cancel();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_offline) return widget.child;

    return Scaffold(
      backgroundColor: kNight,
      body: Stack(children: [
        // Top purple glow
        Positioned(
          top: -60,
          left: 0,
          right: 0,
          child: Container(
            height: 280,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [kRebel.withValues(alpha: 0.12), Colors.transparent],
                radius: 0.9,
              ),
            ),
          ),
        ),
        // Bottom gold glow
        Positioned(
          bottom: -40,
          left: 0,
          right: 0,
          child: Container(
            height: 200,
            decoration: BoxDecoration(
              gradient: RadialGradient(
                colors: [kGold.withValues(alpha: 0.07), Colors.transparent],
                radius: 0.8,
              ),
            ),
          ),
        ),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            // Icon circle
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: kGold.withValues(alpha: 0.08 + _pulse.value * 0.04),
                  border: Border.all(
                    color: kGold.withValues(alpha: 0.18 + _pulse.value * 0.12),
                    width: 1.5,
                  ),
                ),
                child: const Icon(Icons.wifi_off_rounded,
                    color: kGoldLight, size: 42),
              ),
            ),
            const SizedBox(height: 28),
            const Text(
              "No Connection",
              style: TextStyle(
                color: kGoldLight,
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.5,
              ),
            ),
            const SizedBox(height: 10),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 48),
              child: Text(
                "You seem to be offline. Check your Wi-Fi or mobile data and we'll reconnect automatically.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 13,
                  height: 1.7,
                ),
              ),
            ),
            const SizedBox(height: 36),
            // Pulsing pill
            AnimatedBuilder(
              animation: _pulse,
              builder: (_, __) => Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                decoration: BoxDecoration(
                  color: kGold.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(40),
                  border: Border.all(
                    color: kGold.withValues(alpha: 0.25 + _pulse.value * 0.3),
                  ),
                ),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.sync_rounded,
                      color: kGoldLight.withValues(
                          alpha: 0.5 + _pulse.value * 0.5),
                      size: 15),
                  const SizedBox(width: 8),
                  Text(
                    "Checking connection...",
                    style: TextStyle(
                      color: kGoldLight.withValues(
                          alpha: 0.5 + _pulse.value * 0.5),
                      fontSize: 13,
                      letterSpacing: 0.5,
                    ),
                  ),
                ]),
              ),
            ),
          ]),
        ),
      ]),
    );
  }
}

