import 'package:flutter/material.dart';
import '../constants.dart';

class BookPage extends StatelessWidget {
  const BookPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kNight,
        iconTheme: const IconThemeData(color: kGold),
        title: const Text("Book", style: TextStyle(color: kGold)),
      ),
      body: const Center(
        child: Text("📖 Coming soon!", style: TextStyle(color: Colors.white38)),
      ),
    );
  }
}
