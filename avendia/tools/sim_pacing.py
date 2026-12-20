"""Active-play pacing simulator for Zone 1 (no Godot needed).

Reads ExperienceRules.EXP_TABLE and the monster/quest EXP from the content generator
source, then prints the minute each level is reached under an assumed kill rate.
Targets (Milestone A6): Lv.4 ~5 min, Lv.7 ~15 min, Lv.10 ~30 min.

Usage: python tools/sim_pacing.py [kills_per_minute_multiplier]
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
rules = (ROOT / "systems/progression/experience_rules.gd").read_text(encoding="utf-8")
table = [int(x) for x in re.search(r"EXP_TABLE: Array\[int\] = \[([^\]]*)\]", rules).group(1).split(",")]
gen = (ROOT / "tools/gen_zone1_content.py").read_text(encoding="utf-8")
enemy_exp = {m.group(1): int(m.group(2)) for m in re.finditer(r'id="(enemy_z1_\w+)".*?exp=(\d+)', gen, re.S)}
quest_exp = {m.group(1): int(m.group(2)) for m in re.finditer(r'id="(quest_z1_o\d)".*?exp=(\d+)', gen, re.S)}

# (min level, enemy, kills per minute while fighting there incl. walking/respawn/gathering)
BRACKETS = [(1, "enemy_z1_slime", 11), (4, "enemy_z1_shroom", 10), (7, "enemy_z1_stump", 9), (11, "enemy_z1_sprite", 8), (15, "enemy_z1_hornet", 7)]
mult = float(sys.argv[1]) if len(sys.argv) > 1 else 1.0
# Orange quests pay out when their level gate is reached (approximation).
QUEST_AT_LEVEL = {"quest_z1_o1": 1, "quest_z1_o2": 3, "quest_z1_o3": 5, "quest_z1_o4": 6, "quest_z1_o5": 8}

level, xp, minute = 1, 0.0, 0.0
paid = set()
reached = {1: 0.0}
while level < 20 and minute < 600:
    enemy, rate = [(e, r) for (lv, e, r) in BRACKETS if level >= lv][-1][0], [r for (lv, e, r) in BRACKETS if level >= lv][-1]
    per_min = enemy_exp[enemy] * rate * mult
    minute += 0.05
    xp += per_min * 0.05
    for q, lv in QUEST_AT_LEVEL.items():
        if level >= lv and q not in paid:
            paid.add(q)
            xp += quest_exp[q]
    while level < 20 and xp >= table[min(level - 1, len(table) - 1)]:
        xp -= table[min(level - 1, len(table) - 1)]
        level += 1
        reached[level] = round(minute, 1)
for lv in sorted(reached):
    print(f"Lv.{lv:2d} at {reached[lv]:6.1f} min")
