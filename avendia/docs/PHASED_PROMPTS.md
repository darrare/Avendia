# 9-Phase Vertical-Slice Implementation Plan (`PHASED_PROMPTS.md`)

**Instructions**: All specs live in `docs/`. Run each prompt below **one phase at a time**, testing each playable build in Godot before moving to the next phase. Feed the modular `docs/CONTENT_*.md` packs only in the phases indicated. **Phases 1, 2A, 2B, 3, 4A, and 4B are already implemented**; next up is **Phase 5A**.

---

## Phase 1 — Core Movement, Combat & Graybox Sandbox *(Done)*
> Read `docs/MASTER_SPEC.md`. Set up the project folder architecture (`autoloads/`, `data/defs/`, `data/models/`, `entities/`, `systems/`, `ui/`), `InputMap`, and `1920x1080` landscape scaling (`canvas_items` + `expand`). Build Phase 1: a multi-tiered training map with one-way platforms, a ladder, safe-platform gather node placeholders, a `Player` scene using a clean state machine (`Idle`, `Run`, `Jump`, `Fall`, `Climb`, `Attack`) and isolated graybox `Polygon2D` `Visuals`, crisp *MapleStory*-style movement (run, jump, double/flash-jump, `Down + Jump` platform drop-through using `position.y += 2.0` + `0.15s` mask timer), melee/ranged hitboxes, floating damage/crit/mega-crit numbers, and respawning training dummies.

---

## Phase 2A — Clean 2-Line Universal Stats, Combat Math & Vertical-Slice Classes (Warrior & Mage) *(Done)*
> Read `docs/MASTER_SPEC.md` and `docs/CONTENT_CLASSES.md`. Build Phase 2A: implement `CombatCalculator.gd` with the 5 clean 2-line universal core stats (`STR` physical damage/armor + gather yield, `DEX` attack/cast speed + gather speed, `INT` magical damage/crit chance + rare drop chance, `WIS` resource regen/haste + bonus gather proc, `VIT` pure max HP), multiplicative Armor/Res/Haste/DR caps, the incoming damage formula, and >100% Overcrit/Mega-Crit (`+100%` flat crit damage bonus). Create immutable `ClassJobDef`, `SkillDef`, and `SkillNodeDef` resources plus runtime `CharacterData` models (with `to_dict()` / `from_dict()` serialization) for **Warrior (Rage)** and **Mage (Mana)** with 1 basic attack + 4 active skills each, and build the ergonomic HUD with collapsible top-bar icons and `TouchScreenButton` 5-button thumb-arc controls (96x96 px minimum, PC debug toggle).

---

## Phase 2B — Compact 12-Node Cluster Skill Tree UI *(Done)*
> Read `docs/MASTER_SPEC.md` and `docs/CONTENT_CLASSES.md`. Build Phase 2B: implement the **12-Node Compact Cluster Skill Tree UI** for **Warrior** and **Mage** supporting 4 core ability clusters per class with **2 mutually exclusive Modifier Nodes** per ability (picking 1 locks out the other) plus 4 shared bridge passive nodes (designed using `SkillNodeDef` so expanding to 26 nodes later requires zero UI code changes). Include anywhere free respecs outside boss fights and **2 free Spec Loadout Slots** persisted in `CharacterData`.

---

## Phase 3 — 10-Slot Gear, GW2 Material Storage, Auto-Potion Belt, Masterworking & Salvage *(Done)*
> Read `docs/MASTER_SPEC.md` and `docs/CONTENT_ITEMS_AFFIXES.md`. Build Phase 3: implement immutable `ItemDef`, `AffixDef`, and `PotionDef` resources plus mutable `ItemInstance` models (with explicit `to_dict()` / `from_dict()` JSON serialization) inside `AccountManager`. Add physical ground drops rolling base stats on a Luck-adjusted right-skewed bell curve plus up to 5 stat affixes and 1 drop-only Legendary Efficiency Affix. Build the symmetrical 10-slot Character Paper-Doll (`4 Left / 4 Right / 2 Bottom`), the **2-slot Auto-Potion Belt** (with 3rd unlockable slot), Shared Account Bag with a **1-click "Deposit All Materials"** button into a categorized **Material Storage Bank**, the unified Crafting Anvil (capped at 75th percentile until Boss Crafting Augments raise the ceiling to 100th), exponential Masterworking (`+1` to `+20` with `+5/+10/+15/+20` affix spikes using `cat_verdant_essence` and milestone reassignment), and 75%–100% base-material Salvage refunds.

---

## Phase 4A — Fast Roster Switching & JSON Save Persistence *(Done)*
> Read `docs/MASTER_SPEC.md`. Build Phase 4A: implement `SaveManager.gd` for clean JSON serialization (`save_data.json`) using `to_dict()` and `from_dict()` on all account-bound inventories, Material Storage, Auto-Potion Belts, currencies, and per-character `CharacterData`. Implement multi-character roster creation (**1 slot unlocked by default**, every additional slot unlocked via progression/quests; Warrior and Mage playable in the vertical slice, structured for future classes) and the collapsible **1-click Quick-Swap Roster Bar** so players can switch seamlessly between characters while sharing stash, materials, and gear.

---

## Phase 4B — Rule-Evaluator Auto-AI & Offline Login Loot Fountain *(Done)*
> Read `docs/MASTER_SPEC.md`. Build Phase 4B: implement the modular `Condition -> Action` Rule-Evaluator AI (~75% efficiency, auto-hides mobile `TouchScreenButton` controls when active) with class default presets and a **last-activity focus** (Combat vs. Gather follows what the character last did manually; no toggle; endless *IdleOn*-style harvesting on safe-platform nodes). Implement `GameClock.gd` offline AFK progression (`10%` base rate, 24h cap, `last_verified_utc` clamping, and 60-second chunked simulation that also auto-consumes equipped Auto-Potion Belt stacks) that triggers a physical **Loot Fountain** drop burst and summary banner whenever logging into a character with banked offline time.

---

## Phase 5A — Zone 1: Greenhollow Meadows, Deterministic Anvil Catalysts & Cauldrons
> Read `docs/MASTER_SPEC.md`, `docs/CONTENT_ITEMS_AFFIXES.md`, and `docs/CONTENT_ZONE1.md`. Build Phase 5A:
> 1. **Zone 1 World & Quests**: Implement **Zone 1: Greenhollow Meadows** (`Greenhollow Village Town -> Maps 1..5`: Sunlit Pasture, Whispering Orchard, Dewcap Glade, Bramblewood Hollow, Amber Hive Overlook) with World Map Quick-Teleport, the diegetic Lv. 1–10 linear onboarding quest chain (gradually unlocking HUD features, Tier I Monster Catalyst synthesis, and roster slot 2 via `quest_z1_o5`), **Orange/Yellow/Blue quests**, **Overkill / Multi-Kill** drop scaling, and safe-platform Herbalism & Logging nodes (`node_z1_sunpetal`, `node_z1_orchard`, `node_z1_dewcap`).
> 2. **Individual Per-Cauldron Exponential Upgrades**: Implement **Greenhollow Brewing Cauldrons** in town (`3` bays) where **each individual Cauldron bay** has its own independent 5-rank exponential upgrade ladder (`10 -> 100 -> 1,000 -> 10,000 -> 100,000` materials) unlocking Rank II potions, upward material transmutation, Mastery EXP bonuses, and auto-refill.
> 3. **Deterministic Anvil Crafting, 5-Tier Catalysts & Craftsmanship Mastery**: Extend the Unified Anvil (`Lv. 1–5`) to synthesize **5-Tier Monster Catalysts** (`10 -> 100 -> 1,000 -> 10,000 -> 100,000` raw monster drops) and slot up to **3 Catalysts per craft** (`1x`, `2x`, and `5x` escalating Catalyst costs) to deterministically target affixes, raise roll floors, and apply `catalyst_power_mult` (`1.0x–3.0x`). Add **deterministic Masterwork milestone affix selection** (`+5/+10/+15/+20`), the **Gem Socketing** framework (`ItemInstance.socketed_gem_ids` + free swapping), and the linear account-wide **Craftsmanship Mastery** bar (`Lv. 1–20+`), persisting all new progression fields cleanly in `AccountSaveData` (`to_dict()` / `from_dict()`).

---

## Phase 5B — Visual & UI Art Skinning Pass (Greenhollow & HUD)
> Read `docs/MASTER_SPEC.md` and `ORGANIZED_ASSETS/ASSETS_GUIDE.md`. Treat `ORGANIZED_ASSETS/` as a **read-only raw library** (ignored by Godot via `.gdignore`; never reference `ORGANIZED_ASSETS/` paths directly in `.tscn` or `.tres` files):
> 1. **Catalog & Curate Assets**: Use `ORGANIZED_ASSETS/ASSETS_GUIDE.md` to pick the best matching pixel-art assets for the wooden UI, grassy meadow tileset/parallax backgrounds/trees, Warrior & Mage character animations and spell VFX, Zone 1 monster stand-ins (Slime, Shroomling, Stumpkin, Sprite, Hornet), gather nodes, and RPG gear/potion/skill icons, and **copy only those chosen files** into `res://assets/` (`backgrounds/`, `tilesets/`, `props/`, `characters/`, `enemies/`, `icons/`, `ui/`, `vfx/`). Set `TEXTURE_FILTER_NEAREST` on all imported pixel art.
> 2. **Skin the HUD & Menus**: Slice `ui/medieval_ui_sheet_16x16.png` using the **UI Atlas Cell Map** in `ORGANIZED_ASSETS/ASSETS_GUIDE.md` into Godot `AtlasTexture` and 9-slice `StyleBoxTexture` resources and build a custom `Theme` (top-left portrait + HP/Resource bars, top-right collapsible quick buttons, centered 10-slot Equipment Paper-Doll, bottom-center Auto-Potion Belt + Quick-Swap Roster bar, and bottom-right 5-button skill thumb-arc). *(No UI mockup image currently exists in the repo; ask the user if you need a visual target.)*
> 3. **Swap Graybox `Visuals` & Tile Greenhollow Maps**: Replace the placeholder `Polygon2D` nodes inside each entity's `Visuals` child node (`Player`, Zone 1 enemies, and safe-platform gather nodes) with properly scaled `AnimatedSprite2D` frames without altering collision shapes or gameplay scripts (note `death/` frames are `256x256` vs. `128x128` for other character anims). Skin `Greenhollow Village` and `Maps 1–5` with `TileMapLayer` grassy terrain, wooden one-way platforms, ladders, props, and parallax sky/hill backgrounds. Verify zero console errors or warnings.

---

## Phase 5C — Zone 1 Core Gatekeeper Boss: Sylvanus & Vertical Slice Polish
> Read `docs/MASTER_SPEC.md` and `docs/CONTENT_ZONE1.md`. Build Phase 5C: implement Zone 1's **Core Gatekeeper Boss: Sylvanus, Corrupted Grove Guardian** at the end of Map 5 (`boss_z1_core`) using curated pixel-art sprites inside its `Visuals` node, telegraphed 2D platformer mechanics (*Overgrowth Surge*, *Sunbeam Sweep*, *Heartwood Exposed* `<30%` HP phase), curated target-farm loot table, **Zone 1 Crafting Augment** drop (`aug_zone1_greenhollow`, raising the Anvil ceiling from 75th to 100th percentile), and the Zone 2 Mountain Pass unlock flag. Verify end-to-end playthrough from Lv. 1 tutorial to defeating Sylvanus across both Warrior and Mage.
