import '../constants.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../themes.dart';

// ── Color constants (match your themes.dart) ──
// These reference your existing kGold, kRebel etc — adjust imports as needed

// ═══════════════════════════════════════════════════════════
//  SKILL PICKER SHEET
//  Usage: call _showSkillPicker(context, docRef) from the
//  "add skill" pill's onTap in _HeroAttrBars
// ═══════════════════════════════════════════════════════════

const kRpSkills = [
  // Combat
  {
    'key': 'strength',
    'label': 'Strength',
    'emoji': '⚔️',
    'category': 'Combat',
    'icon': 'assets/skills/strength.png'
  },
  {
    'key': 'defense',
    'label': 'Defense',
    'emoji': '🛡️',
    'category': 'Combat',
    'icon': 'assets/skills/defense.png'
  },
  {
    'key': 'speed',
    'label': 'Speed',
    'emoji': '⚡',
    'category': 'Combat',
    'icon': 'assets/skills/speed.png'
  },
  {
    'key': 'agility',
    'label': 'Agility',
    'emoji': '🌀',
    'category': 'Combat',
    'icon': 'assets/skills/agility.png'
  },
  // Magic
  {
    'key': 'magic',
    'label': 'Magic',
    'emoji': '✨',
    'category': 'Magic',
    'icon': 'assets/skills/magic.png'
  },
  {
    'key': 'healing',
    'label': 'Healing',
    'emoji': '💚',
    'category': 'Magic',
    'icon': 'assets/skills/healing.png'
  },
  {
    'key': 'curse',
    'label': 'Curse',
    'emoji': '🌑',
    'category': 'Magic',
    'icon': 'assets/skills/curse.png'
  },
  {
    'key': 'summoning',
    'label': 'Summoning',
    'emoji': '🔮',
    'category': 'Magic',
    'icon': 'assets/skills/summoning.png'
  },
  // Mind
  {
    'key': 'intelligence',
    'label': 'Intelligence',
    'emoji': '🧠',
    'category': 'Mind',
    'icon': 'assets/skills/intelligence.png'
  },
  {
    'key': 'charisma',
    'label': 'Charisma',
    'emoji': '💬',
    'category': 'Mind',
    'icon': 'assets/skills/charisma.png'
  },
  {
    'key': 'deception',
    'label': 'Deception',
    'emoji': '🎭',
    'category': 'Mind',
    'icon': 'assets/skills/deception.png'
  },
  {
    'key': 'willpower',
    'label': 'Willpower',
    'emoji': '🔥',
    'category': 'Mind',
    'icon': 'assets/skills/willpower.png'
  },
  // Stealth
  {
    'key': 'stealth',
    'label': 'Stealth',
    'emoji': '🌙',
    'category': 'Stealth',
    'icon': 'assets/skills/stealth.png'
  },
  {
    'key': 'perception',
    'label': 'Perception',
    'emoji': '👁️',
    'category': 'Stealth',
    'icon': 'assets/skills/perception.png'
  },
  {
    'key': 'lockpicking',
    'label': 'Lockpicking',
    'emoji': '🗝️',
    'category': 'Stealth',
    'icon': 'assets/skills/lockpicking.png'
  },
  {
    'key': 'tracking',
    'label': 'Tracking',
    'emoji': '🐾',
    'category': 'Stealth',
    'icon': 'assets/skills/tracking.png'
  },
  // Social
  {
    'key': 'empathy',
    'label': 'Empathy',
    'emoji': '🫀',
    'category': 'Social',
    'icon': 'assets/skills/empathy.png'
  },
  {
    'key': 'leadership',
    'label': 'Leadership',
    'emoji': '👑',
    'category': 'Social',
    'icon': 'assets/skills/leadership.png'
  },
  {
    'key': 'luck',
    'label': 'Luck',
    'emoji': '🍀',
    'category': 'Social',
    'icon': 'assets/skills/luck.png'
  },
  {
    'key': 'craft',
    'label': 'Craft',
    'emoji': '🔧',
    'category': 'Social',
    'icon': 'assets/skills/craft.png'
  },
];

const kCategoryColors = {
  'Combat': Color(0xFFFF6B9D),
  'Magic': Color(0xFFB47FFF),
  'Mind': Color(0xFF9B6FEA),
  'Stealth': Color(0xFF6B8FFF),
  'Social': Color(0xFFFFD700),
};

void showSkillPicker(
  BuildContext context,
  DocumentReference docRef,
  Map<String, dynamic> currentData,
) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SkillPickerSheet(
      docRef: docRef,
      currentData: currentData,
    ),
  );
}

class _SkillPickerSheet extends StatefulWidget {
  final DocumentReference docRef;
  final Map<String, dynamic> currentData;
  const _SkillPickerSheet({required this.docRef, required this.currentData});

  @override
  State<_SkillPickerSheet> createState() => _SkillPickerSheetState();
}

class _SkillPickerSheetState extends State<_SkillPickerSheet> {
  Map<String, dynamic>? _selectedSkill;
  double _sliderValue = 50;
  bool _saving = false;
  String _activeCategory = 'Combat';

  static const _categories = ['Combat', 'Magic', 'Mind', 'Stealth', 'Social'];

  @override
  Widget build(BuildContext context) {
    final color = _selectedSkill != null
        ? (kCategoryColors[_selectedSkill!['category']] ??
            const Color(0xFFFFD700))
        : const Color(0xFFFFD700);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.88,
      ),
      decoration: BoxDecoration(
        color: kSkillBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border:
            Border.all(color: const Color(0xFFFFD700).withValues(alpha: 0.2)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Handle ──
          const SizedBox(height: 12),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 16),

          // ── Header ──
          const Text(
            "✦ Add Skill",
            style: TextStyle(
              color: Color(0xFFFFD700),
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Pick a skill and set the level",
            style: TextStyle(
                color: Colors.white.withValues(alpha: 0.35), fontSize: 12),
          ),
          const SizedBox(height: 16),

          // ── Category tabs ──
          SizedBox(
            height: 32,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _categories.length,
              itemBuilder: (_, i) {
                final cat = _categories[i];
                final catColor = kCategoryColors[cat]!;
                final isActive = _activeCategory == cat;
                return GestureDetector(
                  onTap: () => setState(() => _activeCategory = cat),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    margin: const EdgeInsets.only(right: 8),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: isActive
                          ? catColor.withValues(alpha: 0.18)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isActive
                            ? catColor.withValues(alpha: 0.6)
                            : Colors.white12,
                      ),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(
                        color: isActive ? catColor : Colors.white38,
                        fontSize: 11,
                        fontWeight:
                            isActive ? FontWeight.w700 : FontWeight.normal,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),

          // ── Skill grid ──
          Flexible(
            child: GridView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              shrinkWrap: true,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.9,
              ),
              itemCount: kRpSkills
                  .where((s) => s['category'] == _activeCategory)
                  .length,
              itemBuilder: (_, i) {
                final skill = kRpSkills
                    .where((s) => s['category'] == _activeCategory)
                    .toList()[i];
                final catColor = kCategoryColors[skill['category']]!;
                final isSelected = _selectedSkill?['key'] == skill['key'];
                final currentVal = widget.currentData[skill['key']];
                final alreadySet =
                    currentVal != null && (currentVal as num) > 0;

                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedSkill = skill;
                    _sliderValue =
                        alreadySet ? (currentVal as num).toDouble() : 50;
                  }),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? catColor.withValues(alpha: 0.18)
                          : Colors.white.withValues(alpha: 0.04),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? catColor.withValues(alpha: 0.7)
                            : Colors.white12,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        skill['icon'] != null
                            ? Image.asset(skill['icon'] as String,
                                width: 26, height: 26)
                            : Text(skill['emoji'] as String,
                                style: const TextStyle(fontSize: 22)),
                        const SizedBox(height: 5),
                        Text(
                          skill['label'] as String,
                          style: TextStyle(
                            color: isSelected ? catColor : Colors.white54,
                            fontSize: 9,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.normal,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (alreadySet) ...[
                          const SizedBox(height: 3),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 5, vertical: 1),
                            decoration: BoxDecoration(
                              color: catColor.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              "${(currentVal as num).toInt()}",
                              style: TextStyle(
                                color: catColor,
                                fontSize: 8,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // ── Slider section (only when skill selected) ──
          AnimatedSize(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOut,
            child: _selectedSkill == null
                ? const SizedBox(height: 16)
                : Padding(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                    child: Column(
                      children: [
                        Container(
                          height: 0.5,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(colors: [
                              Colors.transparent,
                              color.withValues(alpha: 0.3),
                              Colors.transparent,
                            ]),
                          ),
                        ),
                        const SizedBox(height: 14),

                        // skill name + value
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(children: [
                              Text(
                                _selectedSkill!['emoji'] as String,
                                style: const TextStyle(fontSize: 18),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _selectedSkill!['label'] as String,
                                style: TextStyle(
                                  color: color,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ]),
                            // value pill
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: color.withValues(alpha: 0.4)),
                              ),
                              child: Text(
                                "${_sliderValue.round()}",
                                style: TextStyle(
                                  color: color,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),

                        // progress preview
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: Stack(
                            alignment: Alignment.centerLeft,
                            children: [
                              Container(
                                height: 8,
                                color: Colors.white.withValues(alpha: 0.07),
                              ),
                              FractionallySizedBox(
                                widthFactor: _sliderValue / 100,
                                child: Container(
                                  height: 8,
                                  decoration: BoxDecoration(
                                    color: color,
                                    borderRadius: BorderRadius.circular(6),
                                    boxShadow: [
                                      BoxShadow(
                                        color: color.withValues(alpha: 0.5),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),

                        // slider
                        SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            activeTrackColor: Colors.transparent,
                            inactiveTrackColor: Colors.transparent,
                            thumbColor: color,
                            thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 10),
                            overlayColor: color.withValues(alpha: 0.2),
                            trackHeight: 0,
                          ),
                          child: Slider(
                            value: _sliderValue,
                            min: 1,
                            max: 100,
                            divisions: 99,
                            onChanged: (v) => setState(() => _sliderValue = v),
                          ),
                        ),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text("1",
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    fontSize: 10)),
                            Text("50",
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    fontSize: 10)),
                            Text("100",
                                style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    fontSize: 10)),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),

          // ── Save button ──
          Padding(
            padding: EdgeInsets.fromLTRB(
                20, 14, 20, MediaQuery.of(context).padding.bottom + 20),
            child: GestureDetector(
              onTap: (_selectedSkill == null || _saving) ? null : _save,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 15),
                decoration: BoxDecoration(
                  gradient: _selectedSkill != null
                      ? LinearGradient(colors: [
                          color.withValues(alpha: 0.8),
                          color,
                          color.withValues(alpha: 0.9),
                        ])
                      : null,
                  color: _selectedSkill == null
                      ? Colors.white.withValues(alpha: 0.06)
                      : null,
                  borderRadius: BorderRadius.circular(30),
                  boxShadow: _selectedSkill != null
                      ? [
                          BoxShadow(
                              color: color.withValues(alpha: 0.35),
                              blurRadius: 16)
                        ]
                      : [],
                ),
                child: Center(
                  child: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2),
                        )
                      : Text(
                          _selectedSkill == null
                              ? "Pick a skill first 🌙"
                              : "Save Skill ✦",
                          style: TextStyle(
                            color: _selectedSkill != null
                                ? Colors.white
                                : Colors.white24,
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _save() async {
    if (_selectedSkill == null) return;
    setState(() => _saving = true);
    await widget.docRef.update({
      _selectedSkill!['key'] as String: _sliderValue.round(),
    });
    if (mounted) {
      setState(() => _saving = false);
      Navigator.pop(context);
    }
  }
}

