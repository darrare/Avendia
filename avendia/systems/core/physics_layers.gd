class_name PhysicsLayers
extends RefCounted
## Central registry of 2D physics layer bits (mirrors [layer_names] in project.godot).
## Layer numbers are 1-based (for set_collision_mask_value); BIT_* are mask values.

const WORLD_SOLID: int = 1
const ONE_WAY_PLATFORM: int = 2
const PLAYER_BODY: int = 3
const ENEMY_BODY: int = 4
const PLAYER_HURTBOX: int = 5
const ENEMY_HURTBOX: int = 6
const LADDER: int = 7
const GATHER_NODE: int = 8
## Portals, stations and NPCs. Physics picking (mouse/touch clicks) only finds areas whose
## collision_layer is non-zero, so these sit on their own otherwise-unused layer.
const INTERACTABLE: int = 9

const BIT_WORLD_SOLID: int = 1 << (WORLD_SOLID - 1)
const BIT_ONE_WAY_PLATFORM: int = 1 << (ONE_WAY_PLATFORM - 1)
const BIT_PLAYER_BODY: int = 1 << (PLAYER_BODY - 1)
const BIT_ENEMY_HURTBOX: int = 1 << (ENEMY_HURTBOX - 1)
const BIT_LADDER: int = 1 << (LADDER - 1)
const BIT_INTERACTABLE: int = 1 << (INTERACTABLE - 1)
