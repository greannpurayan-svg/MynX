import '../constants.dart';
// ─────────────────────────────────────────────────────────────────────────────
//  ACHIEVEMENT SYSTEM  — drop-in replacement for the static _AchievementsSheet
//  and the helper that writes achievements to Firestore.
//
//  HOW TO USE:
//  1. Call `AchievementService.evaluate(uid)` after any action that could
//     unlock something (new post, new follower, profile edit, etc.).
//  2. Replace `_AchievementsSheet` in profile_page_mobile.dart with
//     `AchievementsSheet` (exported below).
//  3. Add the import at the top of profile_page_mobile.dart:
//        import 'achievements_system.dart';
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../themes.dart';

// ─── Palette (mirrors profile page) ─────────────────────────────────────────

const _kGoldLight = kGoldLight;

const _kDivider = Color(0x38C9A84C);
// ─────────────────────────────────────────────────────────────────────────────
//  ACHIEVEMENT DEFINITIONS
// ─────────────────────────────────────────────────────────────────────────────

enum AchievementTier { bronze, silver, gold, realm }

class AchievementDef {
  final String id;
  final String emoji; // placeholder until real badge art is added
  final String name;
  final String description;
  final AchievementTier tier;
  final String category; // 'social' | 'content' | 'lore' | 'realm'

  const AchievementDef({
    required this.id,
    required this.emoji,
    required this.name,
    required this.description,
    required this.tier,
    required this.category,
  });
}

const List<AchievementDef> kAllAchievements = [
  // ── CONTENT ───────────────────────────────────────────────────────────────
  AchievementDef(
    id: 'first_post',
    emoji: '🌟',
    name: 'First Light',
    description: 'Share your first post with the realm.',
    tier: AchievementTier.bronze,
    category: 'content',
  ),
  AchievementDef(
    id: 'posts_5',
    emoji: '✨',
    name: 'Rising Voice',
    description: 'Post 5 times.',
    tier: AchievementTier.bronze,
    category: 'content',
  ),
  AchievementDef(
    id: 'posts_25',
    emoji: '🔥',
    name: 'Flame Keeper',
    description: 'Post 25 times.',
    tier: AchievementTier.silver,
    category: 'content',
  ),
  AchievementDef(
    id: 'posts_100',
    emoji: '💫',
    name: 'Chronicle Weaver',
    description: 'Post 100 times. A true storyteller.',
    tier: AchievementTier.gold,
    category: 'content',
  ),
  AchievementDef(
    id: 'night_post',
    emoji: '🌙',
    name: 'Night Wanderer',
    description: 'Post something after midnight.',
    tier: AchievementTier.bronze,
    category: 'content',
  ),

  // ── SOCIAL ────────────────────────────────────────────────────────────────
  AchievementDef(
    id: 'followers_10',
    emoji: '🦋',
    name: 'Noticed',
    description: 'Gain your first 10 followers.',
    tier: AchievementTier.bronze,
    category: 'social',
  ),
  AchievementDef(
    id: 'followers_50',
    emoji: '🌸',
    name: 'Social Butterfly',
    description: 'Gain 50 followers.',
    tier: AchievementTier.silver,
    category: 'social',
  ),
  AchievementDef(
    id: 'followers_100',
    emoji: '👑',
    name: 'Realm Icon',
    description: 'Gain 100 followers.',
    tier: AchievementTier.gold,
    category: 'social',
  ),
  AchievementDef(
    id: 'following_first',
    emoji: '🤝',
    name: 'Seeker',
    description: 'Follow your first person.',
    tier: AchievementTier.bronze,
    category: 'social',
  ),
  AchievementDef(
    id: 'visitors_5',
    emoji: '👁️',
    name: 'Being Watched',
    description: '5 unique users visited your profile.',
    tier: AchievementTier.bronze,
    category: 'social',
  ),
  AchievementDef(
    id: 'visitors_25',
    emoji: '🔮',
    name: 'Of Interest',
    description: '25 unique profile visitors.',
    tier: AchievementTier.silver,
    category: 'social',
  ),

  // ── LORE / OC ─────────────────────────────────────────────────────────────
  AchievementDef(
    id: 'first_oc',
    emoji: '📖',
    name: 'Lore Keeper',
    description: 'Create your first original character.',
    tier: AchievementTier.bronze,
    category: 'lore',
  ),
  AchievementDef(
    id: 'ocs_5',
    emoji: '🌐',
    name: 'World Builder',
    description: 'Create 5 original characters.',
    tier: AchievementTier.silver,
    category: 'lore',
  ),
  AchievementDef(
    id: 'first_rp',
    emoji: '🎭',
    name: 'Plot Thickens',
    description: 'Post your first RP card.',
    tier: AchievementTier.bronze,
    category: 'lore',
  ),
  AchievementDef(
    id: 'bio_written',
    emoji: '✒️',
    name: 'The Author',
    description: 'Write something in your bio canvas.',
    tier: AchievementTier.bronze,
    category: 'lore',
  ),

  // ── REALM (special) ───────────────────────────────────────────────────────
  AchievementDef(
    id: 'profile_complete',
    emoji: '🪄',
    name: 'Realm Ready',
    description: 'Fill in your age, pronouns, timezone, and clan.',
    tier: AchievementTier.silver,
    category: 'realm',
  ),
  AchievementDef(
    id: 'avatar_set',
    emoji: '🖼️',
    name: 'Face of the Realm',
    description: 'Upload a profile avatar.',
    tier: AchievementTier.bronze,
    category: 'realm',
  ),
  AchievementDef(
    id: 'banner_set',
    emoji: '🎑',
    name: 'Banner Lord',
    description: 'Upload a profile banner.',
    tier: AchievementTier.bronze,
    category: 'realm',
  ),
  AchievementDef(
    id: 'coins_100',
    emoji: '🪙',
    name: 'Coin Collector',
    description: 'Accumulate 100 Realm Coins.',
    tier: AchievementTier.silver,
    category: 'realm',
  ),
  AchievementDef(
    id: 'early_adopter',
    emoji: '⚡',
    name: 'Early Adopter',
    description: 'One of the first 100 to join the Realm.',
    tier: AchievementTier.realm,
    category: 'realm',
  ),
];

// ─────────────────────────────────────────────────────────────────────────────
//  ACHIEVEMENT SERVICE  — call this to evaluate & unlock badges
// ─────────────────────────────────────────────────────────────────────────────

class AchievementService {
  static final _db = FirebaseFirestore.instance;

  /// Call after any action. Checks all rules and writes newly unlocked badges.
  static Future<void> evaluate(String uid) async {
    final userRef = _db.collection('users').doc(uid);
    final achievementsRef = userRef.collection('achievements');

    // Fetch already-unlocked IDs
    final existing = await achievementsRef.get();
    final unlockedIds = existing.docs.map((d) => d.id).toSet();

    // Fetch data we need for checks
    final userSnap = await userRef.get();
    final userData = userSnap.data() ?? {};

    final postsSnap =
        await _db.collection('posts').where('authorId', isEqualTo: uid).get();
    final postCount = postsSnap.docs.length;

    final followersSnap = await _db
        .collection('follows')
        .where('followingId', isEqualTo: uid)
        .get();
    final followerCount = followersSnap.docs.length;

    final followingSnap = await _db
        .collection('follows')
        .where('followerId', isEqualTo: uid)
        .get();
    final followingCount = followingSnap.docs.length;

    final ocsSnap = await _db
        .collection('ocs')
        .where('authorId', isEqualTo: uid)
        .where('type', isEqualTo: 'character')
        .get();
    final ocCount = ocsSnap.docs.length;

    final rpSnap = await _db
        .collection('rp_cards')
        .where('authorId', isEqualTo: uid)
        .get();

    final visitorsSnap = await userRef.collection('visitors').get();
    final visitorCount = visitorsSnap.docs.length;

    final coins = (userData['coins'] as num?)?.toInt() ?? 0;

    // Night post check: any post created between 00:00–04:00 local
    bool hasNightPost = false;
    for (final doc in postsSnap.docs) {
      final ts = doc.data()['createdAt'];
      if (ts is Timestamp) {
        final hour = ts.toDate().toLocal().hour;
        if (hour >= 0 && hour < 4) {
          hasNightPost = true;
          break;
        }
      }
    }

    final Map<String, bool> checks = {
      'first_post': postCount >= 1,
      'posts_5': postCount >= 5,
      'posts_25': postCount >= 25,
      'posts_100': postCount >= 100,
      'night_post': hasNightPost,
      'followers_10': followerCount >= 10,
      'followers_50': followerCount >= 50,
      'followers_100': followerCount >= 100,
      'following_first': followingCount >= 1,
      'visitors_5': visitorCount >= 5,
      'visitors_25': visitorCount >= 25,
      'first_oc': ocCount >= 1,
      'ocs_5': ocCount >= 5,
      'first_rp': rpSnap.docs.isNotEmpty,
      'bio_written': (userData['bioContent'] as String? ?? '').isNotEmpty,
      'profile_complete': _isProfileComplete(userData),
      'avatar_set': (userData['photoUrl'] as String? ?? '').isNotEmpty,
      'banner_set': (userData['bannerUrl'] as String? ?? '').isNotEmpty,
      'coins_100': coins >= 100,
      // early_adopter is granted manually by admin; skip auto-check
    };

    final batch = _db.batch();
    bool anyNew = false;

    for (final def in kAllAchievements) {
      if (unlockedIds.contains(def.id)) continue;
      final earned = checks[def.id] ?? false;
      if (earned) {
        batch.set(achievementsRef.doc(def.id), {
          'unlockedAt': FieldValue.serverTimestamp(),
          'tier': def.tier.name,
          'category': def.category,
        });
        anyNew = true;
      }
    }

    if (anyNew) await batch.commit();
  }

  static bool _isProfileComplete(Map<String, dynamic> d) {
    return (d['age']?.toString() ?? '').isNotEmpty &&
        (d['pronouns'] as String? ?? '').isNotEmpty &&
        (d['timezone'] as String? ?? '').isNotEmpty &&
        (d['clan'] as String? ?? '').isNotEmpty;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
//  ACHIEVEMENTS SHEET  — replaces _AchievementsSheet in profile_page_mobile.dart
// ─────────────────────────────────────────────────────────────────────────────

class AchievementsSheet extends StatelessWidget {
  const AchievementsSheet({super.key});

  Color _tierColor(AchievementTier t) => switch (t) {
        AchievementTier.bronze => const Color(0xFFCD7F32),
        AchievementTier.silver => const Color(0xFFC0C0C0),
        AchievementTier.gold => kGold,
        AchievementTier.realm => const Color(0xFFB57BFF),
      };

  String _tierLabel(AchievementTier t) => switch (t) {
        AchievementTier.bronze => 'BRONZE',
        AchievementTier.silver => 'SILVER',
        AchievementTier.gold => 'GOLD',
        AchievementTier.realm => 'REALM',
      };

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.88,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (_, controller) => Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [kDeep, kNight],
          ),
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: _kDivider)),
        ),
        child: Column(
          children: [
            // Handle + header
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 16, 22, 0),
              child: Column(
                children: [
                  Container(
                    width: 38,
                    height: 3,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ACHIEVEMENTS',
                    style: TextStyle(
                      color: _kGoldLight,
                      fontSize: 10,
                      letterSpacing: 4.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (uid != null)
                    StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid)
                          .collection('achievements')
                          .snapshots(),
                      builder: (_, snap) {
                        final count = snap.data?.docs.length ?? 0;
                        return Text(
                          '$count / ${kAllAchievements.length} unlocked',
                          style: TextStyle(
                            color: _kGoldLight.withValues(alpha: 0.45),
                            fontSize: 10,
                            letterSpacing: 1.5,
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 14),
                ],
              ),
            ),
            // Badge grid
            Expanded(
              child: uid == null
                  ? const Center(
                      child: Text(
                        'Sign in to view achievements',
                        style: TextStyle(color: Colors.white38),
                      ),
                    )
                  : StreamBuilder<QuerySnapshot>(
                      stream: FirebaseFirestore.instance
                          .collection('users')
                          .doc(uid)
                          .collection('achievements')
                          .snapshots(),
                      builder: (_, snap) {
                        final unlockedIds =
                            (snap.data?.docs ?? []).map((d) => d.id).toSet();
                        final categories = [
                          'content',
                          'social',
                          'lore',
                          'realm',
                        ];
                        return ListView(
                          controller: controller,
                          padding: EdgeInsets.fromLTRB(
                            16,
                            4,
                            16,
                            MediaQuery.of(context).padding.bottom + 32,
                          ),
                          children: categories.map((cat) {
                            final defs = kAllAchievements
                                .where((a) => a.category == cat)
                                .toList();
                            return _CategorySection(
                              category: cat,
                              defs: defs,
                              unlockedIds: unlockedIds,
                              tierColor: _tierColor,
                              tierLabel: _tierLabel,
                            );
                          }).toList(),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategorySection extends StatelessWidget {
  final String category;
  final List<AchievementDef> defs;
  final Set<String> unlockedIds;
  final Color Function(AchievementTier) tierColor;
  final String Function(AchievementTier) tierLabel;

  const _CategorySection({
    required this.category,
    required this.defs,
    required this.unlockedIds,
    required this.tierColor,
    required this.tierLabel,
  });

  String get _catLabel => switch (category) {
        'content' => '✦ CONTENT',
        'social' => '🤝 SOCIAL',
        'lore' => '📖 LORE & OC',
        'realm' => '🌙 REALM',
        _ => category.toUpperCase(),
      };

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 16, 4, 10),
          child: Text(
            _catLabel,
            style: TextStyle(
              color: kGold.withValues(alpha: 0.6),
              fontSize: 9,
              letterSpacing: 2.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.55,
          ),
          itemCount: defs.length,
          itemBuilder: (_, i) {
            final def = defs[i];
            final unlocked = unlockedIds.contains(def.id);
            return _BadgeTile(
              def: def,
              unlocked: unlocked,
              color: tierColor(def.tier),
              label: tierLabel(def.tier),
            );
          },
        ),
        const SizedBox(height: 4),
      ],
    );
  }
}

class _BadgeTile extends StatelessWidget {
  final AchievementDef def;
  final bool unlocked;
  final Color color;
  final String label;

  const _BadgeTile({
    required this.def,
    required this.unlocked,
    required this.color,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: unlocked
            ? color.withValues(alpha: 0.08)
            : Colors.white.withValues(alpha: 0.015),
        border: Border.all(
          color: unlocked
              ? color.withValues(alpha: 0.4)
              : Colors.white.withValues(alpha: 0.06),
          width: unlocked ? 1.2 : 1,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: unlocked
            ? [
                BoxShadow(
                  color: color.withValues(alpha: 0.15),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                )
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            // Badge icon — greyed out if locked
            Text(
              def.emoji,
              style: TextStyle(
                fontSize: 22,
                color: unlocked ? null : const Color(0xFF333355),
              ),
            ),
            const Spacer(),
            // Tier pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color:
                    (unlocked ? color : Colors.white).withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: (unlocked ? color : Colors.white)
                      .withValues(alpha: unlocked ? 0.3 : 0.07),
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  color: unlocked ? color : Colors.white24,
                  fontSize: 6.5,
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ]),
          const SizedBox(height: 6),
          Text(
            def.name,
            style: TextStyle(
              color: unlocked ? _kGoldLight : Colors.white24,
              fontSize: 10,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 2),
          Expanded(
            child: Text(
              def.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: unlocked
                    ? Colors.white38
                    : Colors.white.withValues(alpha: 0.12),
                fontSize: 9.5,
              ),
            ),
          ),
          if (unlocked)
            Align(
              alignment: Alignment.bottomRight,
              child: Text(
                '✓ UNLOCKED',
                style: TextStyle(
                  color: color.withValues(alpha: 0.7),
                  fontSize: 7,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

