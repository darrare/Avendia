> **Summary:** Defines the 3-color quest system (Orange account-wide, Yellow per-character, Blue repeatable), organic NPC `!`/`?` discovery, and contextual tutorial/UX hooks; read this when modifying quest logic, NPC quest givers, or `QuestLog` persistence.
> **Code Touchpoints:** `res://data/defs/QuestDef.gd`, `res://data/defs/QuestObjectiveDef.gd`, `res://data/models/QuestLog.gd`, `res://data/models/QuestProgressStore.gd`, `res://systems/progression/quest_rules.gd`, `res://systems/progression/quest_giver_rules.gd`, `res://systems/progression/quest_catalog.gd`, `res://systems/progression/tutorial_rules.gd`, `res://ui/quest/`, `res://ui/quest_log/`

# Quests & Organic NPC Onboarding

## 1. Core Rules & Formulas

### Quest Color Scope (`3` Colors)
| Color | Type | Persistence Scope | Purpose |
| :--- | :--- | :--- | :--- |
| **Orange** | Account-Wide | **Account-wide** | Mainline zone progression, town facility unlock/repair tutorials (`CAULDRON_TUTORIAL_DONE`, `CRAFTING_BENCH`, `ANVIL`), boss access, and **non-mainline account skill-point chains** (`1` chain per zone across Zones 1–4 = **`4` total `legacy_skill_points`** for every hero). |
| **Yellow** | Side Quest | **Per-character** | One-off adventures and character-specific rewards (e.g., 3rd Auto-Potion Belt slot). |
| **Blue** | Repeatable | **Repeatable** | Fast turn-in loops for EXP, gold, and materials. |

### Organic NPC Discovery
* Quests are discovered organically from town and field NPCs (no global auto-accept board).
* `QuestGiverRules` evaluates available/completable quests per NPC and drives floating **`!`** (available) and **`?`** (ready to turn in) `QuestIndicator` sprites.
* Clicking an NPC or pressing Interact (`E`) triggers click-to-walk (`Interactable` + `InteractWalker`) and opens `QuestDialog`.

### Contextual Tutorials & UX Hooks
* **Tutorial Tips (`TutorialRules` / `TutorialDirector`):** Non-blocking, once-per-account contextual popups triggered on first-time events.
* **Zone 1 Town Facility Tutorials:** Entering **Greenhollow Village** starts small **Orange** gather/repair quests gating the **Brewing Cauldron** (gather starter mats before brewing; `UNLOCK_CAULDRON_TUTORIAL_DONE`), **Crafting Bench** (`UNLOCK_CRAFTING_BENCH`), and **Anvil** (repair the broken Anvil; `UNLOCK_ANVIL`).
* **Death Popup:** Reaching `0` HP opens a non-punishing death popup and returns the player to town at full HP.
* **Developer Debug Panel:** `F4` toggles the debug panel for testing quest states, map unlocks, and items.

## 2. UI Layout & Interaction Flow
* **`QuestDialog` (`res://ui/quest/`):** Displays NPC dialogue, objective summary, color-coded reward preview (**Orange / Yellow / Blue**), and Accept / Complete buttons.
* **`QuestLogPanel` (`res://ui/quest_log/`, hotkey `L`):** Lists active/completed quests and pins up to `5` quests to the on-screen **Quest Tracker** (`res://ui/hud/quest_tracker.gd`).
* **World Indicators:** NPCs show `!` or `?` above their `Visuals` node based on active character and account quest state.

## 3. Data & Save Persistence
* **Templates (`.tres`, read-only):** `QuestDef.gd` (ID, color/scope, `is_mainline: bool`, prerequisites, `QuestObjectiveDef` list, rewards, `UnlockFlags` granted), `QuestObjectiveDef.gd`.
* **Runtime Models (`to_dict()` / `from_dict()`):**
  * **Account-Wide (`AccountData` / `QuestProgressStore`):** Completed/active **Orange** quests, `legacy_skill_points`, and `UnlockFlags`.
  * **Per-Character (`CharacterData.quest_log` / `QuestLog`):** Active/completed **Yellow** one-offs and **Blue** repeatable counts.

## 4. Cross-System Hooks
* **Zone Content:** Each zone spec lists its specific NPCs and quests ([`../Zones/zone_0.md`](../Zones/zone_0.md), [`../Zones/zone_1.md`](../Zones/zone_1.md)).
* **Skill Points:** Each zone's `1` non-mainline **Orange** skill-point chain increments `legacy_skill_points` for all roster characters ([`../Classes/class_rules.md`](../Classes/class_rules.md)).
* **Auto-Potion Belt:** Zone 1 Yellow side progression unlocks the `3rd` Auto-Potion Belt slot ([`bank_and_potions.md`](bank_and_potions.md)).

## 5. Edge Cases & Acceptance Criteria
* Completing an **Orange** quest on Character A marks it complete account-wide; switching characters never re-awards `UnlockFlags` or duplicate `legacy_skill_points`.
* Completing a **Yellow** quest on Character A leaves it available for Character B.
* **Blue** repeatables reset cleanly upon turn-in without inflating `legacy_skill_points` or `UnlockFlags`.
* Quest progress persists cleanly across map transitions and `save_data.json` (`SAVE_VERSION = 4`) reloads.
