import '../constants.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../themes.dart';

const _phOffset = Duration(hours: 8);

bool _isYesterday(Timestamp? ts) {
  if (ts == null) return true;
  final now = DateTime.now().toUtc().add(_phOffset);
  final taskTime = ts.toDate().toUtc().add(_phOffset);
  return taskTime.year != now.year ||
      taskTime.month != now.month ||
      taskTime.day != now.day;
}

class RealmCoinsPage extends StatelessWidget {
  const RealmCoinsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;
    if (me == null) return const SizedBox();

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
          'Daily Tasks',
          style: TextStyle(
              color: kGoldLight, fontWeight: FontWeight.w800, fontSize: 16),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(28),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Resets at midnight Philippines time 🌙',
              style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.35), fontSize: 11),
            ),
          ),
        ),
      ),
      body: _DailyTasksBody(me: me),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  DAILY TASKS BODY
// ═══════════════════════════════════════════════════════════
class _DailyTasksBody extends StatelessWidget {
  final User me;
  const _DailyTasksBody({required this.me});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(me.uid)
          .snapshots(),
      builder: (_, snap) {
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator(color: kGold));
        }
        final d = snap.data!.data() ?? {};
        final sheckels = (d['sheckels'] as num?)?.toInt() ??
            (d['coins'] as num?)?.toInt() ??
            0;
        final tasks = Map<String, dynamic>.from(d['tasks'] ?? {});

        final openAppTask = Map<String, dynamic>.from(tasks['openApp'] ?? {});
        final likeTask = Map<String, dynamic>.from(tasks['likePost'] ?? {});
        final commentTask =
            Map<String, dynamic>.from(tasks['commentPost'] ?? {});

        final openAppCompleted = openAppTask['completed'] == true;
        final likeCompleted = likeTask['completed'] == true;
        final commentCompleted = commentTask['completed'] == true;

        // Claimed = claimed today (claimedAt is today)
        final openAppClaimed = openAppTask['claimed'] == true &&
            !_isYesterday(openAppTask['claimedAt'] as Timestamp?);
        final likeClaimed = likeTask['claimed'] == true &&
            !_isYesterday(likeTask['claimedAt'] as Timestamp?);
        final commentClaimed = commentTask['claimed'] == true &&
            !_isYesterday(commentTask['claimedAt'] as Timestamp?);

        // Completed today = completedAt is today
        final openAppDoneToday = openAppCompleted &&
            !_isYesterday(openAppTask['completedAt'] as Timestamp?);
        final likeDoneToday = likeCompleted &&
            !_isYesterday(likeTask['completedAt'] as Timestamp?);
        final commentDoneToday = commentCompleted &&
            !_isYesterday(commentTask['completedAt'] as Timestamp?);

        return SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Sheckels balance mini chip ──
              Row(children: [
                Image.asset('assets/images/sheckels.png',
                    width: 20, height: 20),
                const SizedBox(width: 8),
                Text('$sheckels Sheckels',
                    style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                        fontWeight: FontWeight.w700)),
                const Spacer(),
                Text('Earn up to 30 today',
                    style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.3),
                        fontSize: 11)),
              ]),
              const SizedBox(height: 16),

              _TaskTile(
                imageAsset: 'assets/images/sheckels.png',
                title: 'Open the App',
                subtitle: 'Just show up — we see you',
                coins: 10,
                completed: openAppDoneToday,
                claimed: openAppClaimed,
                onClaim: () => _claimTask(context, me.uid, 'openApp'),
              ),
              const SizedBox(height: 10),
              _TaskTile(
                imageAsset: 'assets/images/sheckels.png',
                title: 'Like a Post',
                subtitle: 'Spread some love in the realm',
                coins: 10,
                completed: likeDoneToday,
                claimed: likeClaimed,
                onClaim: () => _claimTask(context, me.uid, 'likePost'),
              ),
              const SizedBox(height: 10),
              _TaskTile(
                imageAsset: 'assets/images/sheckels.png',
                title: 'Comment on a Post',
                subtitle: 'Drop some mischief in the comments',
                coins: 10,
                completed: commentDoneToday,
                claimed: commentClaimed,
                onClaim: () => _claimTask(context, me.uid, 'commentPost'),
              ),

              const SizedBox(height: 24),

              // ── Info note ──
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.03),
                  borderRadius: BorderRadius.circular(14),
                  border:
                      Border.all(color: Colors.white.withValues(alpha: 0.07)),
                ),
                child: Row(children: [
                  const Text('⚠️', style: TextStyle(fontSize: 14)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Unclaimed Sheckels expire at midnight. Complete tasks and claim before reset!',
                      style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.4),
                          fontSize: 11,
                          height: 1.5),
                    ),
                  ),
                ]),
              ),
              const SizedBox(height: 40),
            ],
          ),
        );
      },
    );
  }

  Future<void> _claimTask(
      BuildContext context, String uid, String taskKey) async {
    final ref = FirebaseFirestore.instance.collection('users').doc(uid);
    bool claimed = false;
    await FirebaseFirestore.instance.runTransaction((txn) async {
      final snap = await txn.get(ref);
      final d = snap.data() ?? {};
      final tasks = Map<String, dynamic>.from(d['tasks'] ?? {});
      final task = Map<String, dynamic>.from(tasks[taskKey] ?? {});

      // Must be completed TODAY
      final completedAt = task['completedAt'] as Timestamp?;
      if (_isYesterday(completedAt)) return;
      if (task['completed'] != true) return;

      // Must not be already claimed today
      final claimedAt = task['claimedAt'] as Timestamp?;
      if (task['claimed'] == true && !_isYesterday(claimedAt)) return;

      tasks[taskKey] = {
        ...task,
        'claimed': true,
        'claimedAt': FieldValue.serverTimestamp(),
      };
      txn.update(ref, {
        'tasks': tasks,
        'sheckels': FieldValue.increment(10),
        'coins': FieldValue.increment(10),
      });
      claimed = true;
    });
    if (claimed && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: const Text('✦ +10 Sheckels claimed!'),
        backgroundColor: kGold.withValues(alpha: 0.9),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ));
    }
  }
}

// ═══════════════════════════════════════════════════════════
//  TASK TILE
// ═══════════════════════════════════════════════════════════
class _TaskTile extends StatelessWidget {
  final String imageAsset, title, subtitle;
  final int coins;
  final bool completed, claimed;
  final VoidCallback onClaim;

  const _TaskTile({
    required this.imageAsset,
    required this.title,
    required this.subtitle,
    required this.coins,
    required this.completed,
    required this.claimed,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final canClaim = completed && !claimed;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: claimed
            ? kGold.withValues(alpha: 0.06)
            : canClaim
                ? kGold.withValues(alpha: 0.10)
                : Colors.white.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: claimed
              ? kGold.withValues(alpha: 0.3)
              : canClaim
                  ? kGold.withValues(alpha: 0.5)
                  : Colors.white.withValues(alpha: 0.07),
        ),
      ),
      child: Row(children: [
        Image.asset(imageAsset, width: 32, height: 32),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title,
                style: TextStyle(
                    color: claimed ? Colors.white54 : Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700)),
            Text(subtitle,
                style: const TextStyle(color: Colors.white38, fontSize: 11)),
          ]),
        ),
        const SizedBox(width: 10),
        if (claimed)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: kGold.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: kGold.withValues(alpha: 0.2)),
            ),
            child: const Text('✓ Claimed',
                style: TextStyle(
                    color: kGoldLight,
                    fontSize: 11,
                    fontWeight: FontWeight.w600)),
          )
        else if (canClaim)
          GestureDetector(
            onTap: onClaim,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [Color(0xFFB8860B), kGold, kGoldLight]),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: kGold.withValues(alpha: 0.4), blurRadius: 10),
                ],
              ),
              child: Text('+$coins',
                  style: const TextStyle(
                      color: kNight,
                      fontSize: 12,
                      fontWeight: FontWeight.w800)),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
            ),
            child: Text('+$coins',
                style: const TextStyle(
                    color: Colors.white24,
                    fontSize: 11,
                    fontWeight: FontWeight.w600)),
          ),
      ]),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  HELPERS — exported for other files
// ═══════════════════════════════════════════════════════════

Future<void> markOpenAppTask() async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return;
  final ref = FirebaseFirestore.instance.collection('users').doc(me.uid);
  final snap = await ref.get();
  final d = snap.data() ?? {};
  final tasks = Map<String, dynamic>.from(d['tasks'] ?? {});
  final task = Map<String, dynamic>.from(tasks['openApp'] ?? {});
  final completedAt = task['completedAt'] as Timestamp?;
  // Only mark if not already completed TODAY
  if (_isYesterday(completedAt)) {
    tasks['openApp'] = {
      'completed': true,
      'completedAt': FieldValue.serverTimestamp(),
      'claimed': false,
    };
    await ref.update({'tasks': tasks});
  }
}

Future<void> markLikeTask() async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return;
  final ref = FirebaseFirestore.instance.collection('users').doc(me.uid);
  final snap = await ref.get();
  final d = snap.data() ?? {};
  final tasks = Map<String, dynamic>.from(d['tasks'] ?? {});
  final task = Map<String, dynamic>.from(tasks['likePost'] ?? {});
  final completedAt = task['completedAt'] as Timestamp?;
  // Only mark if not already completed TODAY
  if (_isYesterday(completedAt)) {
    tasks['likePost'] = {
      'completed': true,
      'completedAt': FieldValue.serverTimestamp(),
      'claimed': false,
    };
    await ref.update({'tasks': tasks});
  }
}

Future<void> markCommentTask() async {
  final me = FirebaseAuth.instance.currentUser;
  if (me == null) return;
  final ref = FirebaseFirestore.instance.collection('users').doc(me.uid);
  final snap = await ref.get();
  final d = snap.data() ?? {};
  final tasks = Map<String, dynamic>.from(d['tasks'] ?? {});
  final task = Map<String, dynamic>.from(tasks['commentPost'] ?? {});
  final completedAt = task['completedAt'] as Timestamp?;
  // Only mark if not already completed TODAY
  if (_isYesterday(completedAt)) {
    tasks['commentPost'] = {
      'completed': true,
      'completedAt': FieldValue.serverTimestamp(),
      'claimed': false,
    };
    await ref.update({'tasks': tasks});
  }
}

Future<bool> tryUnlockWorldWithSheckels(
    BuildContext context, String uid) async {
  final ref = FirebaseFirestore.instance.collection('users').doc(uid);
  bool success = false;
  await FirebaseFirestore.instance.runTransaction((txn) async {
    final snap = await txn.get(ref);
    final d = snap.data() ?? {};
    final sheckels =
        (d['sheckels'] as num?)?.toInt() ?? (d['coins'] as num?)?.toInt() ?? 0;
    final worldSlots = (d['worldSlots'] as num?)?.toInt() ?? 2;
    final worldCount = (d['worldCount'] as num?)?.toInt() ?? 0;
    if (worldCount < worldSlots) {
      txn.update(ref, {'worldCount': FieldValue.increment(1)});
      success = true;
      return;
    }
    if (sheckels >= 2000) {
      txn.update(ref, {
        'sheckels': FieldValue.increment(-2000),
        'coins': FieldValue.increment(-2000),
        'worldSlots': FieldValue.increment(1),
        'worldCount': FieldValue.increment(1),
      });
      success = true;
    }
  });
  if (!success && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text(
          'Need 2000 Sheckels or 50 Lunas to unlock a new world slot 🌙'),
      backgroundColor: kRebel.withValues(alpha: 0.9),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }
  return success;
}

Future<bool> tryUnlockWorldWithLunas(BuildContext context, String uid) async {
  final ref = FirebaseFirestore.instance.collection('users').doc(uid);
  bool success = false;
  await FirebaseFirestore.instance.runTransaction((txn) async {
    final snap = await txn.get(ref);
    final d = snap.data() ?? {};
    final lunas = (d['lunas'] as num?)?.toInt() ?? 0;
    if (lunas >= 50) {
      txn.update(ref, {
        'lunas': FieldValue.increment(-50),
        'worldSlots': FieldValue.increment(1),
        'worldCount': FieldValue.increment(1),
      });
      success = true;
    }
  });
  if (!success && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('Need 50 Lunas to unlock a new world slot 🌙'),
      backgroundColor: kRebel.withValues(alpha: 0.9),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ));
  }
  return success;
}

