class_name EfficiencyRates
extends RefCounted
## The Anti-Chore Efficiency Pyramid (docs/MASTER_SPEC.md §2) in one place:
## Manual play 100% -> Auto Mode ~75% -> Offline / AFK 10%.

const MANUAL: float = 1.0
const AUTO: float = 0.75
const OFFLINE: float = 0.10

## Offline progression is simulated in fixed 60-second chunks (GameClock).
const OFFLINE_CHUNK_SECONDS: int = 60
## Anti-chore cap: 24 hours now, expandable to 7 days via future account upgrades.
const BASE_OFFLINE_CAP_SECONDS: int = 86400
const MAX_OFFLINE_CAP_SECONDS: int = 604800
## Less banked time than this is not worth a Loot Fountain (just restamp).
const MIN_OFFLINE_SECONDS: int = 60
