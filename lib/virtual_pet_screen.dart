import 'package:flutter/material.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../constants.dart';

class SpellbookScreen extends StatefulWidget {
  final String userId;
  const SpellbookScreen({super.key, required this.userId});

  @override
  State<SpellbookScreen> createState() => _SpellbookScreenState();
}

class _SpellbookScreenState extends State<SpellbookScreen>
    with TickerProviderStateMixin {
  late PageController _pageController;
  List<VirtualPet> _myPets = [];
  bool _hasHatched = false;
  int _coins = 500;
  Timer? _decayTimer;

  // Animation Controllers
  late AnimationController _floatController;
  late AnimationController _shakeController;
  double _dragRotation = 0.0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _setupAnimations();
    _loadUserData();
    _startStatDecay();
  }

  void _setupAnimations() {
    _floatController =
        AnimationController(vsync: this, duration: const Duration(seconds: 2))
          ..repeat(reverse: true);
    _shakeController = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 100));
  }

  void _startStatDecay() {
    _decayTimer = Timer.periodic(const Duration(seconds: 10), (timer) {
      if (_myPets.isEmpty) return;
      setState(() {
        for (var pet in _myPets) {
          pet.happiness = (pet.happiness - 1).clamp(0, 100);
          pet.hunger = (pet.hunger + 1).clamp(0, 100);
          pet.energy = (pet.energy - 0.5).clamp(0, 100);
        }
      });
      _saveToFirestore();
    });
  }

  Future<void> _loadUserData() async {
    var doc = await FirebaseFirestore.instance
        .collection('users')
        .doc(widget.userId)
        .get();
    if (doc.exists) {
      setState(() {
        _hasHatched = doc.data()?['hasHatchedFirstEgg'] ?? false;
        _coins = doc.data()?['coins'] ?? 100;
        var petList = doc.data()?['pets'] as List? ?? [];
        _myPets = petList.map((p) => VirtualPet.fromMap(p)).toList();
      });
    }
  }

  void _saveToFirestore() {
    FirebaseFirestore.instance.collection('users').doc(widget.userId).set({
      'pets': _myPets.map((p) => p.toMap()).toList(),
      'hasHatchedFirstEgg': _hasHatched,
      'coins': _coins,
    }, SetOptions(merge: true));
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasHatched) return _buildHatchingScreen();

    return Scaffold(
      backgroundColor: kDeep,
      appBar: _buildAppBar(),
      body: Column(
        children: [
          Expanded(child: _buildBookView()),
          _buildActionButtons(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // --- SUB-WIDGETS ---

  Widget _buildBookView() {
    return PageView.builder(
      controller: _pageController,
      itemCount: _myPets.length,
      itemBuilder: (context, index) {
        final pet = _myPets[index];
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 20),
          child: Stack(
            children: [
              // The Book UI Container
              Row(
                children: [
                  // LEFT PAGE: Pet Display
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Color(0xFFF5E6CA), // Parchment
                        borderRadius:
                            BorderRadius.horizontal(left: Radius.circular(12)),
                      ),
                      child: _buildPetDisplay(pet),
                    ),
                  ),
                  // SPINE
                  Container(
                      width: 12,
                      color: kGold,
                      decoration: BoxDecoration(
                          border: Border.all(color: Colors.black12))),
                  // RIGHT PAGE: Stats
                  Expanded(
                    child: Container(
                      decoration: const BoxDecoration(
                        color: kRebel,
                        borderRadius:
                            BorderRadius.horizontal(right: Radius.circular(12)),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: _buildPetStats(pet),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPetDisplay(VirtualPet pet) {
    return GestureDetector(
      onPanUpdate: (details) =>
          setState(() => _dragRotation += details.delta.dx * 0.01),
      onPanEnd: (_) => setState(() => _dragRotation = 0),
      onTap: () {
        setState(() {
          pet.happiness = (pet.happiness + 20).clamp(0, 100);
          _coins += 5;
        });
      },
      child: Center(
        child: AnimatedBuilder(
          animation: _floatController,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, _floatController.value * 15),
              child: Transform(
                transform: Matrix4.identity()
                  ..setEntry(3, 2, 0.001)
                  ..rotateY(_dragRotation),
                alignment: Alignment.center,
                child:
                    Image.asset('assets/images/${pet.type}.png', height: 150),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildPetStats(VirtualPet pet) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(pet.name,
            style: const TextStyle(
                color: kGold,
                fontSize: 22,
                fontWeight: FontWeight.bold,
                fontFamily: 'Serif')),
        Text(
            pet.type == 'fox'
                ? '🔥 Fire'
                : pet.type == 'water'
                    ? '💧 Water'
                    : '🌿 Earth',
            style: const TextStyle(color: Colors.white70)),
        const Divider(color: kGoldLight),
        _statBar("Happiness", pet.happiness / 100, Colors.pinkAccent),
        _statBar("Hunger", pet.hunger / 100, Colors.orange),
        _statBar("Energy", pet.energy / 100, Colors.lightBlueAccent),
        const Spacer(),
        Center(
            child: Text(
                "Page ${_pageController.hasClients ? (_pageController.page?.toInt() ?? 0) + 1 : 1} of ${_myPets.length}",
                style: const TextStyle(color: kGold))),
      ],
    );
  }

  Widget _statBar(String label, double value, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white, fontSize: 10)),
        const SizedBox(height: 4),
        LinearProgressIndicator(
            value: value,
            backgroundColor: Colors.black26,
            color: color,
            minHeight: 6),
        const SizedBox(height: 8),
      ],
    );
  }

  // --- HATCHING SEQUENCE ---
  Widget _buildHatchingScreen() {
    return Scaffold(
      backgroundColor: kNight,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Your first companion awaits...",
                style: TextStyle(color: kGoldLight, fontSize: 18)),
            const SizedBox(height: 40),
            GestureDetector(
              onTap: _startHatchSequence,
              child: const Text("🥚",
                  style: TextStyle(
                      fontSize: 100)), // Replace with Egg Image/Animation
            ),
            const SizedBox(height: 20),
            const Text("tap to hatch!",
                style: TextStyle(color: kGold, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  void _startHatchSequence() {
    // 1. Shake Egg
    // 2. Play burst animation
    // 3. Add pet
    setState(() {
      _myPets.add(
          VirtualPet(type: 'fox', name: 'Emberfox')); // Randomize in production
      _hasHatched = true;
    });
    _saveToFirestore();
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      title: Row(
          children: [Text("✨ $_coins", style: const TextStyle(color: kGold))]),
      actions: [
        IconButton(
          icon: const Text("🥚", style: TextStyle(fontSize: 24)),
          onPressed: _openEggShop,
        )
      ],
    );
  }

  void _openEggShop() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: kSurface,
        title: const Text("Mystery Egg Shop", style: TextStyle(color: kGold)),
        content: const Text("Purchase a new egg for 100 coins?",
            style: TextStyle(color: Colors.white)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: kGold),
            onPressed: _coins >= 100
                ? () {
                    setState(() {
                      _coins -= 100;
                    });
                    Navigator.pop(context);
                    _startHatchSequence();
                  }
                : null,
            child: const Text("Buy (100)"),
          )
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _pillButton("Feed 🍎", () => _showFeedMenu()),
        const SizedBox(width: 20),
        _pillButton("Tease 😈", () => _showPrankMenu()),
      ],
    );
  }

  Widget _pillButton(String label, VoidCallback onTap) {
    return ElevatedButton(
      style: ElevatedButton.styleFrom(
        backgroundColor: kGold,
        foregroundColor: kNight,
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
      ),
      onPressed: onTap,
      child: Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
    );
  }

  void _showFeedMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: kSurface,
      shape: const RoundedRectangleBorder(
          side: BorderSide(color: kGold, width: 2),
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) => Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 20,
          children: [
            _foodItem("🍎", "Apple", 5, () => _feedPet(15, -20, 0, 5)),
            _foodItem("🥭", "Mango", 10, () => _feedPet(10, -30, 10, 10)),
            _foodItem("⭐", "G-Berry", 25, () => _feedPet(25, -40, 20, 25)),
          ],
        ),
      ),
    );
  }

  void _feedPet(double hap, double hun, double en, int cost) {
    if (_coins < cost) return;
    setState(() {
      final pet = _myPets[_pageController.page!.toInt()];
      pet.happiness = (pet.happiness + hap).clamp(0, 100);
      pet.hunger = (pet.hunger + hun).clamp(0, 100);
      pet.energy = (pet.energy + en).clamp(0, 100);
      _coins -= cost;
    });
    Navigator.pop(context);
  }

  Widget _foodItem(String icon, String name, int price, VoidCallback onTap) {
    return Column(
      children: [
        IconButton(
            icon: Text(icon, style: const TextStyle(fontSize: 40)),
            onPressed: onTap),
        Text(name, style: const TextStyle(color: Colors.white, fontSize: 12)),
        Text("$price ✨", style: const TextStyle(color: kGold, fontSize: 10)),
      ],
    );
  }

  void _showPrankMenu() {
    // Similar implementation for "Tease" using the provided word list
  }
}

class VirtualPet {
  String type;
  String name;
  double happiness;
  double hunger;
  double energy;

  VirtualPet({
    required this.type,
    required this.name,
    this.happiness = 75,
    this.hunger = 50,
    this.energy = 80,
  });

  factory VirtualPet.fromMap(Map<String, dynamic> map) => VirtualPet(
        type: map['type'] ?? 'fox',
        name: map['name'] ?? 'Pet',
        happiness: (map['happiness'] ?? 75).toDouble(),
        hunger: (map['hunger'] ?? 50).toDouble(),
        energy: (map['energy'] ?? 80).toDouble(),
      );

  Map<String, dynamic> toMap() => {
        'type': type,
        'name': name,
        'happiness': happiness,
        'hunger': hunger,
        'energy': energy,
      };
}
