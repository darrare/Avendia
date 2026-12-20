> **Summary:** Defines multi-character roster slots, Quick-Swap bar, click-to-walk navigation, Rule-Evaluator Auto-AI (`~75%` efficiency), and `GameClock.gd` offline gains with login Loot Fountain; read this when modifying character switching, Auto Mode, or AFK simulation.
> **Code Touchpoints:** `res://autoloads/GameClock.gd`, `res://data/models/RosterData.gd`, `res://systems/ai_workflow/`, `res://systems/offline_gains/`, `res://ui/roster/`

# Roster, Auto-AI & Offline Gains

## 1. Core Rules & Formulas

### Roster Slots & Switching
* **Slot Unlocking (`8` Total Slots — `1` Starter + `7` Level Milestones):** Fresh accounts start with **`1` unlocked roster slot** (`RosterData.DEFAULT_SLOTS_UNLOCKED = 1`). Additional slots unlock account-wide whenever **any single character** reaches **Lv. `10`, `20`, `30`, `40`, `50`, `60`, and `70`** (`1` slot per job branch across Warrior, Mage, Rogue, and Archer; there is **no hard level cap** — `Lv. 60` is simply the end of Zones 1–4 content).
* **No Character Hotkeys:** Direct keyboard hotkeys for switching characters are **removed**. Players switch exclusively via the **1-click Quick-Swap Roster Bar** (collapsible into a single portrait button during combat).
* **Shared Progression:** Account Bank, `bank_gold`, Material Storage, Crafting Bench upgrades, Craftsmanship Mastery, Town Facility upgrades, Bestiary Monolith bonuses, and **Orange** `legacy_skill_points` are shared account-wide.

### Click-to-Walk Interaction (Post-5A)
* World NPCs, portals, and town stations use `Interactable` + `InteractWalker` backed by `AutoNavigator`, allowing players to click an object/NPC to pathfind across platforms and interact automatically on arrival.

### Rule-Evaluator Auto-AI (`~75%` Efficiency)
* **Default State (Round 3):** **Auto Mode always starts OFF** on login and character switch.
* **Last-Activity Focus (No Manual Toggle):** Auto Mode and offline gains automatically continue whatever the character last did manually:
  * Casting combat skills -> **Combat Focus** (`100%` monster hunting / EXP).
  * Harvesting a gather node -> **Gather Focus** (`100%` endless harvesting on safe platforms).
  * Auto play never switches its own focus.
* **Platform Rule (Round 3):** In Combat Focus, Auto **only attacks from the target's platform** (prevents whiffing across disconnected vertical tiers).
* **Architecture:** Array of `Condition -> Action` rules (`AutoCondition`, `AutoAction`, `AutoRule`, `AutoWorkflow`, `AutoPresets`). Class default presets ship ready to use; JSON export/import for player-shared workflows arrives in a future update.
* **Mobile Controls:** Enabling Auto Mode automatically hides on-screen `TouchScreenButton` controls.

### Offline / AFK Gains (`GameClock.gd` — `10%` Base Rate)
* **Timestamp Clamping:** Measured per character via UTC (`Time.get_unix_time_from_system()`), clamped to **`[0, max_offline_cap_seconds]`** against a `last_verified_utc` high-water mark to prevent clock-rollback exploits.
* **Anti-Chore Cap:** **`24` hours** base (`86,400s`), expandable up to `7` days via future account upgrades.
* **60-Second Chunked Simulation:** `OfflineSimulator` steps in `60s` chunks so EXP level-ups, drops, active Auto-Potion Belt consumption, and `48`-slot `ItemBag` limits resolve accurately without freezing the main thread.
* **Unrestricted Loot Pool:** Rare/Epic/Legendary gear remains eligible offline (filtered to the character's class).
* **Per-Character Login Loot Fountain:** Switching to a character with banked offline time triggers a physical loot-fountain burst on screen alongside an `OfflineReport` summary banner.

## 2. UI Layout & Interaction Flow
* **Quick-Swap Roster Bar:** Collapsible bar (`res://ui/roster/`) displaying character portraits, class badge, level, and active highlight.
* **Auto Toggle Button:** Visible HUD toggle showing current status (`OFF` / `AUTO: COMBAT` / `AUTO: GATHER`).
* **Offline Summary Banner:** Non-blocking banner displayed when returning to a character with simulated offline gains (elapsed time, EXP, Gold, kills/gathers, potions consumed, items earned).

## 3. Data & Save Persistence
* **`RosterData` (`to_dict()` / `from_dict()`):** `unlocked_slots: int` (default `1`, max `8`), `active_character_index: int`, character list.
* **`CharacterData` (`to_dict()` / `from_dict()`):**
  * `last_activity_focus` (`COMBAT` / `GATHER`)
  * `last_active_utc: int` / `last_verified_utc: int`
  * `auto_workflow` (`AutoWorkflow` serialized rules)
  * `legacy_skill_points` contribution applied dynamically from account Orange skill-point chain unlocks.
* **Runtime Ephemeral:** `auto_mode_enabled` is **never** persisted as `true` on load—always starts `false` (Round 3).

## 4. Cross-System Hooks
* **Bank & Inventory:** Switching characters swaps active `ItemBag` and `gold` proxies ([`bank_and_potions.md`](bank_and_potions.md)).
* **Auto-Potion Belt:** `OfflineSimulator` consumes equipped belt potions on expiration during `60s` chunks ([`bank_and_potions.md`](bank_and_potions.md)).
* **Cauldrons / Town Timers:** Advance independently via real-world elapsed UTC ([`cauldron.md`](cauldron.md)).
* **Loot Drops:** Offline/Auto combat drops follow the same class-filtered, character-driven Drop Rarity rules ([`items_and_loot.md`](items_and_loot.md)).

## 5. Edge Cases & Acceptance Criteria
* Logging in or switching characters **always** initializes Auto Mode to `OFF` and restores mobile touch buttons if enabled.
* Setting the system clock backward does not grant negative time or bypass `last_verified_utc`.
* Offline simulation exceeding `24h` clamps cleanly to the base cap.
* Auto-AI Combat mode never attacks enemies on a different vertical platform tier without navigating onto their platform first.
* Character switching hotkeys are unbound/removed.
