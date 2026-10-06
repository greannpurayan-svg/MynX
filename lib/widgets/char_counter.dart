import 'package:flutter/material.dart';
import '../constants.dart';

class CharCounter extends StatelessWidget {
  final int current;
  final int max;
  const CharCounter({required this.current, required this.max});

  @override
  Widget build(BuildContext context) {
    final double pct = current / max;
    final Color color = pct >= 1.0
        ? kCatMischief
        : pct >= 0.85
            ? kCatArt
            : Colors.white24;
    return Text("$current/$max",
        style: TextStyle(
            color: color,
            fontSize: 10,
            fontWeight: pct >= 0.85 ? FontWeight.w700 : FontWeight.normal,
            letterSpacing: 0.5));
  }
}
