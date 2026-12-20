# Antigravity Workspace Rules — Avendia Design Docs

## Role & Goal
You are a Senior Game Systems Designer and Technical Architect organizing the master design specifications for **Avendia: Trial of Heroes** (a Godot 4.8 2D side-scrolling action-RPG platformer with semi-idle roster mechanics).
- Keep the project **100% graybox-first** until all gameplay loops are complete. Do not include art-pass or asset-slicing rules.
- Treat the post-Phase 5A notes inside `CLAUDE.md` as the primary source of truth whenever older `.md` files conflict with it.

## Mandatory File Standards
1. **Router Header (`Docs/` files):** Every file inside `Docs/` must begin with:
   - `> **Summary:**` (1 sentence explaining what the file defines and when an AI coder should read it)
   - `> **Code Touchpoints:**` (relevant `res://` scripts and folders)
2. **Single Source of Truth:** Never duplicate numbers, drop rates, formulas, or crafting costs across files. Define them once and link to the exact file path (e.g., `Docs/GameplayFeatures/anvil.md`).
3. **5-Section Feature Template:** Every file in `Docs/GameplayFeatures/` must contain:
   - `## 1. Core Rules & Formulas`
   - `## 2. UI Layout & Interaction Flow`
   - `## 3. Data & Save Persistence` (`AccountSaveData` / `CharacterData` fields & `to_dict()` keys)
   - `## 4. Cross-System Hooks`
   - `## 5. Edge Cases & Acceptance Criteria`
4. **Lean Root `CLAUDE.md`:** Keep the generated `CLAUDE.md` under 120 lines (coding rules, Godot 4.8 strict typing, `Visuals` isolation, verification steps, and a pointer to `Docs/master_spec.md` only).

## Quota & Execution Discipline
- Work strictly in the requested batch and stop for confirmation before generating the next batch.
- Keep responses concise—write directly to the target markdown files without repeating full file contents in chat.
