# Changelog

## 1.0.0
* Merged StopHit, stopHitwR and stopTargetPlayer into one resource with a single config.
* Defaults match what worked on the live server: melee block ON (identical to StopHit 0.1.0),
  stopTargetPlayer's global rules OFF.
* New: players-only targeting block (`Targeting.PlayersUntargetable`). NPCs are never touched.
* New: crossfire damage between players (`Pvp.FriendlyFire`).
* Four threads (5 ms, every frame, 1.2 s, 2.5 s) reduced to two: a frame loop for melee only,
  and one 250 ms rules loop.
* Lock-on is given back when a long-range weapon is deselected. The original never restored it.
* stopHitwR dropped: it only disabled control 140 in input group 1, which StopHit covers in group 0.
* Config values are validated at start; invalid values fall back to defaults with a warning.
* Rules are cleaned up on resource stop.
