import 'package:flutter/material.dart';
import '../constants.dart';
import 'chat_feed_page.dart';
import 'portals_page.dart';

class PortalAddPage extends StatelessWidget {
  const PortalAddPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kNight,
      appBar: AppBar(
        backgroundColor: kDeep,
        elevation: 0,
        leading: IconButton(
          icon:
              const Icon(Icons.arrow_back_ios, size: 16, color: Colors.white70),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Add a Portal',
          style: TextStyle(
              color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'What would you like to do?',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.45),
                  fontSize: 12,
                  letterSpacing: 0.8),
            ),
            const SizedBox(height: 14),

            // ── Create ──
            _ChoiceTile(
              icon: Icons.auto_awesome,
              iconColor: kRebel,
              iconBg: kRebel.withValues(alpha: 0.15),
              title: 'Create a portal',
              subtitle:
                  'Build your own world with channels, tags & a custom look',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PortalsPage(
                    onNotificationsUpdated: (_, __) {},
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Row(children: [
                Expanded(
                    child:
                        Divider(color: Colors.white.withValues(alpha: 0.08))),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text('or',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.3),
                          fontSize: 12)),
                ),
                Expanded(
                    child:
                        Divider(color: Colors.white.withValues(alpha: 0.08))),
              ]),
            ),

            // ── Discover ──
            _ChoiceTile(
              icon: Icons.explore_outlined,
              iconColor: kGold,
              iconBg: kGold.withValues(alpha: 0.15),
              title: 'Find & join a portal',
              subtitle: 'Discover public worlds and wander into them',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PortalsPage()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChoiceTile extends StatelessWidget {
  final IconData icon;
  final Color iconColor, iconBg;
  final String title, subtitle;
  final VoidCallback onTap;

  const _ChoiceTile({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
        ),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
                color: iconBg, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: iconColor, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(subtitle,
                  style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.45),
                      fontSize: 12,
                      height: 1.4)),
            ]),
          ),
          Icon(Icons.chevron_right,
              color: Colors.white.withValues(alpha: 0.25), size: 20),
        ]),
      ),
    );
  }
}
