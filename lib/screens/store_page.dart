import '../constants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../themes.dart';
import 'realm_coins_page.dart';

class StorePage extends StatelessWidget {
  const StorePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        iconTheme: const IconThemeData(color: kGold),
        title: const Text(
          'Store',
          style: TextStyle(
              color: kGoldLight, fontWeight: FontWeight.w800, fontSize: 16),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Balance card ──
            _BalanceCard(),
            const SizedBox(height: 28),

            // ── TRADE section ──
            _sectionHeader('🔄', 'TRADE', 'Convert Sheckels into Lunas'),
            const SizedBox(height: 12),
            _TradeSection(),
            const SizedBox(height: 28),

            // ── BUY section ──
            _sectionHeader('✨', 'BUY LUNAS', 'Get Lunas with real money'),
            const SizedBox(height: 12),
            _BuySection(),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String emoji, String title, String subtitle) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(emoji, style: const TextStyle(fontSize: 16)),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                color: Colors.white38,
                fontSize: 10,
                letterSpacing: 2.5,
                fontWeight: FontWeight.w700)),
      ]),
      const SizedBox(height: 3),
      Text(subtitle,
          style: TextStyle(
              color: Colors.white.withValues(alpha: 0.25), fontSize: 11)),
    ]);
  }
}

// ═══════════════════════════════════════════════════════════
//  BALANCE CARD
// ═══════════════════════════════════════════════════════════
class _BalanceCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return const SizedBox();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(me.uid)
          .snapshots(),
      builder: (_, snap) {
        final d = snap.data?.data() ?? {};
        final sheckels = (d['sheckels'] as num?)?.toInt() ??
            (d['coins'] as num?)?.toInt() ??
            0;
        final lunas = (d['lunas'] as num?)?.toInt() ?? 0;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1A1228), Color(0xFF0D0A1A)],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: kGold.withValues(alpha: 0.25)),
            boxShadow: [
              BoxShadow(color: kGold.withValues(alpha: 0.08), blurRadius: 20),
            ],
          ),
          child: Row(
            children: [
              // Sheckels
              Expanded(
                child: Row(children: [
                  Image.asset('assets/images/sheckels.png',
                      width: 32, height: 32),
                  const SizedBox(width: 10),
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$sheckels',
                            style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 22,
                                fontWeight: FontWeight.w800)),
                        const Text('Sheckels',
                            style: TextStyle(
                                color: Colors.white38,
                                fontSize: 11,
                                letterSpacing: 1)),
                      ]),
                ]),
              ),
              Container(
                  width: 1, height: 40, color: kGold.withValues(alpha: 0.15)),
              Expanded(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('$lunas',
                              style: const TextStyle(
                                  color: kGoldLight,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800)),
                          const Text('Lunas',
                              style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 11,
                                  letterSpacing: 1)),
                        ]),
                    const SizedBox(width: 10),
                    Image.asset('assets/images/lunas.png',
                        width: 32, height: 32),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  TRADE SECTION  — Sheckels → Lunas
// ═══════════════════════════════════════════════════════════
class _TradeSection extends StatelessWidget {
  Future<void> _doTrade(BuildContext context, String uid, int sheckels) async {
    if (sheckels < 2000) return;
    final ref = FirebaseFirestore.instance.collection('users').doc(uid);
    await FirebaseFirestore.instance.runTransaction((txn) async {
      final snap = await txn.get(ref);
      final d = snap.data() ?? {};
      final current = (d['sheckels'] as num?)?.toInt() ??
          (d['coins'] as num?)?.toInt() ??
          0;
      if (current < 2000) return;
      txn.update(ref, {
        'sheckels': FieldValue.increment(-2000),
        'coins': FieldValue.increment(-2000),
        'lunas': FieldValue.increment(50),
      });
    });
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('✦ Traded 2000 Sheckels for 50 Lunas!'),
        backgroundColor: kGold.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return const SizedBox();

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(me.uid)
          .snapshots(),
      builder: (_, snap) {
        final d = snap.data?.data() ?? {};
        final sheckels = (d['sheckels'] as num?)?.toInt() ??
            (d['coins'] as num?)?.toInt() ??
            0;
        final canTrade = sheckels >= 2000;

        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: canTrade
                ? kGold.withValues(alpha: 0.06)
                : Colors.white.withValues(alpha: 0.03),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: canTrade
                  ? kGold.withValues(alpha: 0.35)
                  : Colors.white.withValues(alpha: 0.07),
            ),
          ),
          child: Column(children: [
            // ── Rate display ──
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset('assets/images/sheckels.png',
                    width: 36, height: 36),
                const SizedBox(width: 8),
                const Text('2000',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
                const SizedBox(width: 12),
                Icon(Icons.arrow_forward,
                    color: canTrade ? kGold : Colors.white24, size: 20),
                const SizedBox(width: 12),
                const Text('50',
                    style: TextStyle(
                        color: kGoldLight,
                        fontSize: 20,
                        fontWeight: FontWeight.w800)),
                const SizedBox(width: 8),
                Image.asset('assets/images/lunas.png', width: 36, height: 36),
              ],
            ),
            const SizedBox(height: 16),
            // ── Progress bar ──
            if (!canTrade) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: sheckels / 2000,
                  backgroundColor: Colors.white.withValues(alpha: 0.07),
                  valueColor: const AlwaysStoppedAnimation<Color>(kGold),
                  minHeight: 6,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '${2000 - sheckels} more Sheckels needed',
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
              const SizedBox(height: 16),
            ],
            // ── Trade button ──
            GestureDetector(
              onTap:
                  canTrade ? () => _doTrade(context, me.uid, sheckels) : null,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 14),
                decoration: BoxDecoration(
                  gradient: canTrade
                      ? const LinearGradient(colors: [kGold, kGoldLight])
                      : null,
                  color: canTrade ? null : Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: canTrade
                      ? [
                          BoxShadow(
                              color: kGold.withValues(alpha: 0.35),
                              blurRadius: 12)
                        ]
                      : null,
                ),
                child: Center(
                  child: Text(
                    canTrade ? 'Trade Now ✦' : 'Not enough Sheckels',
                    style: TextStyle(
                        color: canTrade ? kNight : Colors.white24,
                        fontSize: 13,
                        fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ),
          ]),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  BUY SECTION  — real money packs
// ═══════════════════════════════════════════════════════════
class _BuySection extends StatelessWidget {
  static const _packs = [
    _Pack(lunas: 50, label: 'Wanderer Pack', price: '\$0.99', bonus: null),
    _Pack(
        lunas: 150,
        label: 'Rebel Pack',
        price: '\$2.49',
        bonus: '+20 bonus',
        popular: true),
    _Pack(lunas: 350, label: 'Realm Pack', price: '\$4.99', bonus: '+50 bonus'),
    _Pack(
        lunas: 1000,
        label: 'Sovereign Pack',
        price: '\$12.99',
        bonus: '+200 bonus'),
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      children: _packs
          .map((p) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _PackTile(
                  pack: p,
                  onBuy: () => _showBuyDialog(context, p),
                ),
              ))
          .toList(),
    );
  }

  void _showBuyDialog(BuildContext context, _Pack pack) {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: kDeep,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: kGold.withValues(alpha: 0.4)),
            boxShadow: [
              BoxShadow(color: kGold.withValues(alpha: 0.2), blurRadius: 40),
            ],
          ),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Image.asset('assets/images/lunas.png', width: 64, height: 64),
            const SizedBox(height: 12),
            Text(pack.label,
                style: const TextStyle(
                    color: kGoldLight,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              '${pack.lunas} Lunas${pack.bonus != null ? " (${pack.bonus})" : ""}',
              style: const TextStyle(color: Colors.white70, fontSize: 14),
            ),
            const SizedBox(height: 20),
            // IAP placeholder
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.amber.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
              ),
              child: const Text(
                '⚠️ Wire up your IAP plugin here\n(in_app_purchase or purchases_flutter)',
                style:
                    TextStyle(color: Colors.amber, fontSize: 11, height: 1.5),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white54,
                    side:
                        BorderSide(color: Colors.white.withValues(alpha: 0.12)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('CANCEL',
                      style: TextStyle(
                          fontSize: 10,
                          letterSpacing: 1.5,
                          fontWeight: FontWeight.w600)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kGold,
                    foregroundColor: kNight,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: Text(pack.price,
                      style: const TextStyle(
                          fontSize: 13,
                          letterSpacing: 0.5,
                          fontWeight: FontWeight.w800)),
                ),
              ),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _Pack {
  final int lunas;
  final String label, price;
  final String? bonus;
  final bool popular;
  const _Pack({
    required this.lunas,
    required this.label,
    required this.price,
    this.bonus,
    this.popular = false,
  });
}

class _PackTile extends StatelessWidget {
  final _Pack pack;
  final VoidCallback onBuy;
  const _PackTile({required this.pack, required this.onBuy});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onBuy,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: pack.popular
              ? kGold.withValues(alpha: 0.08)
              : Colors.white.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: pack.popular
                ? kGold.withValues(alpha: 0.5)
                : Colors.white.withValues(alpha: 0.08),
            width: pack.popular ? 1.5 : 1,
          ),
        ),
        child: Row(children: [
          Image.asset('assets/images/lunas.png', width: 40, height: 40),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text(pack.label,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w700)),
                if (pack.popular) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: kGold.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Text('POPULAR',
                        style: TextStyle(
                            color: kGoldLight,
                            fontSize: 8,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1)),
                  ),
                ],
              ]),
              const SizedBox(height: 2),
              Text(
                '${pack.lunas} Lunas${pack.bonus != null ? " · ${pack.bonus}" : ""}',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [kGold, kGoldLight]),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: kGold.withValues(alpha: 0.3), blurRadius: 8),
              ],
            ),
            child: Text(pack.price,
                style: const TextStyle(
                    color: kNight, fontSize: 13, fontWeight: FontWeight.w800)),
          ),
        ]),
      ),
    );
  }
}

