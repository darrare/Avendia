> **Summary:** Defines the per-character `ItemBag`/gold vs. Account Bank split, universal Sort & Slot-Locking (`50` base stack limit), static always-sorted Material Storage, Auto-Potion Belt, and flat-HP Healing Draughts; read this when modifying inventory, banking, materials, or potions.
> **Code Touchpoints:** `res://data/models/AccountData.gd`, `res://data/models/CharacterData.gd`, `res://data/models/MaterialStorage.gd`, `res://data/models/PotionBeltSlot.gd`, `res://systems/items/potion_belt_rules.gd`, `res://ui/inventory/`, `res://ui/town/` (`BankPanel`, `BankRules`)

# Bank, Inventory, Material Storage & Potions

*Canonical material/potion IDs and the 11-category `MaterialStorage` sort order live in [`../data_ids.md`](../data_ids.md).*

## 1. Core Rules & Formulas

### Economy Containers & Stack Limits (`SAVE_VERSION = 4`)
| Container | Owner / Scope | Capacity | Stack Limit | Access & Sort Rules |
| :--- | :--- | :--- | :--- | :--- |
| **`ItemBag`** | **Per-Character** | **`48` slots** | **`50`** | Manual placement + **Sort** button + per-slot **Lock** toggles. `AccountData.bag` / `gold` proxy the **active** character. |
| **Gold (Wallet)** | **Per-Character** | Unlimited | — | Spent by the active character on Crafting Bench, Anvil, Cauldron, and vendor costs. |
| **Account Bank (`AccountData.bank`)** | **Account-Wide** | **`96` slots** | **Unlimited** *(64-bit `int`)* | Mirrors `ItemBag` (manual placement, **Sort**, per-slot **Lock**) + **`bank_gold`**. Accessed via **Banker Odell**. |
| **Material Storage Bank** | **Account-Wide** | Unlimited types | **Unlimited** | Static **materials-only** grid (including Uncut Gems, Catalysts, Zone Essences). **Always auto-sorted** by `Category -> Tier` ([`../data_ids.md`](../data_ids.md)). |

* **Universal Sort Rule:** Pressing **Sort** on `ItemBag` or `AccountData.bank` leaves all **locked** slots untouched and sorts remaining items deterministically by `Category -> Slot/Tier -> Rarity -> ID`, merging stacks up to the account's current stack limit (`50` base).
* **Pickup & Deposit Flow:** Looted materials land briefly in `ItemBag` for pickup visibility until the player clicks **"Deposit All Materials"** to move them straight into `MaterialStorage`. Unsocketed gems from the Anvil go directly into `MaterialStorage`.
* **No Soulbound Gear:** Any gear placed into `AccountData.bank` can be withdrawn by any character on the roster.

### Auto-Potion Belt (`2` Free Slots, `3rd` Unlockable)
* Each character equips stackable buff potions ([`cauldron.md`](cauldron.md)) into dedicated Auto-Potion Belt slots (**unrestricted Rank stacking** — Rank I & II of the same family stack freely).
* When a potion's duration expires (manual play, Auto Mode, or `GameClock.gd` offline `60s` chunks), the next potion in the stack is **consumed automatically** (pulling directly from `AccountData.bank` once **Alchemy Mastery Lv. 11** is unlocked).
* The `3rd` slot unlocks via Zone 1 Yellow side progression (`quest_z1_y2`, [`../Zones/zone_1.md`](../Zones/zone_1.md)).

### Flat-HP Healing Draughts (Dedicated `HEAL` Belt Slot)
All healing potions recover **flat HP** (never percentages):

| Potion ID | Name | Recovery | Cooldown | Vendor Cost | Source |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `pot_heal_t1` | **Minor Healing Draught** | **`+60` flat HP** | `3.0s` | **`50 Gold`** | Apothecary Mira Vendor & Zone 0/1 mob drops |
| `pot_heal_t2` | **Greater Healing Draught** | **`+180` flat HP** | `3.0s` | **`250 Gold`** | Apothecary Mira Vendor & Alchemy `Lv. 4` Cauldron ([`cauldron.md`](cauldron.md)) |

* **Auto-Drink Threshold:** Configurable on the `HEAL` slot (default **`40%` Max HP**); manual hotkey is **`H`**.

## 2. UI Layout & Interaction Flow
* **Inventory Panel:** `48`-slot `ItemBag`, per-character gold, stack-cap display, **Sort** button, per-slot **Lock** toggles, and **1-click "Deposit All Materials"**.
* **Bank Panel (`BankPanel` / `BankRules`):** Opened via **Banker Odell** in Greenhollow Village. Mirrors `ItemBag` controls (transfers, `bank_gold`, **Sort**, per-slot **Lock**).
* **Material Storage Tab:** Familiar **bank-style grid** with unlimited stack size, materials-only filter, and static always-sorted `Category -> Tier` layout ([`../data_ids.md`](../data_ids.md)).
* **Bottom-Center HUD Belt:** Displays the `HEAL` slot (with auto-drink % setting) alongside the `2–3` Auto-Potion Belt slots with stack counts and duration timers.

## 3. Data & Save Persistence
* **`CharacterData` (`to_dict()` / `from_dict()`):**
  * `bag` (`ItemBag`, `48` slots, `locked_slots: Array[int]`)
  * `gold: int`
  * `potion_belt` (`Array[PotionBeltSlot]`, `heal_slot_id`, `heal_slot_count`, `auto_heal_threshold: float`)
* **`AccountData` / `AccountSaveData` (`to_dict()` / `from_dict()`):**
  * `bank` (`96` slots, **unlimited stack size**, `locked_slots: Array[int]`)
  * `bank_gold: int`
  * `stack_limit: int` (`ItemBag` only; fixed `50` for now)
  * `material_storage` (`MaterialStorage` typed dictionary counts)
  * `AccountData.bag` and `AccountData.gold` act **strictly as proxies** for the currently active `CharacterData`.

## 4. Cross-System Hooks
* **Crafting Bench, Anvil & Cauldrons:** Spend materials directly from `MaterialStorage` and gold from active character wallet ([`crafting_bench.md`](crafting_bench.md), [`anvil.md`](anvil.md), [`cauldron.md`](cauldron.md)).
* **Quick-Salvage / Auto-Salvage:** Respects `ItemBag.locked_slots` ([`anvil.md`](anvil.md)).
* **Offline Simulator:** `GameClock.gd` decrements equipped Auto-Potion Belt stacks accurately across `60s` offline chunks ([`roster_and_idle.md`](roster_and_idle.md)).

## 5. Edge Cases & Acceptance Criteria
* Switching characters swaps the active `ItemBag` and `gold`, while `bank`, `bank_gold`, `stack_limit`, and `MaterialStorage` remain shared.
* Sorting `ItemBag` or `AccountData.bank` never moves items in `locked_slots` and never overflows `stack_limit`.
* `MaterialStorage` refuses non-material items and always renders in the exact `Category -> Tier` order from [`../data_ids.md`](../data_ids.md).
* Healing Draughts heal exact flat HP (`+60` / `+180`) clamped to `max_hp` and respect the `3.0s` cooldown.
