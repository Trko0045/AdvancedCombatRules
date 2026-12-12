# AdvancedCombatRules

One client resource for weapon rules and player-vs-player interaction. It replaces
**StopHit**, **stopHitwR** and **stopTargetPlayer** (originals by cmdrGreen).

Goal: players cannot punch or target each other, bullets still hurt (crossfire stays real),
and NPC interactions are left alone.

## Defaults (what is on out of the box)

| Rule | Config | Default | Notes |
|---|---|---|---|
| No punching/bashing | `Melee.Disable` | **on** | Same as StopHit 0.1.0, the one that worked on the live server |
| No gestures while unarmed | `Melee.BlockGesturesWhenUnarmed` | **on** | Same as StopHit |
| Other players' peds untargetable | `Targeting.PlayersUntargetable` | **on** | New, scoped to players only. Needs in-game testing |
| Crossfire damage between players | `Pvp.FriendlyFire` | **on** | New |
| Force free aim (global) | `Targeting.ForceFreeAim` | off | From stopTargetPlayer. Affects NPCs too |
| Lock-on suppression (global) | `Targeting.DisableLockOn` | off | From stopTargetPlayer. Was unreliable |

## Install

1. Stop and remove `StopHit`, `stopHitwR` and `stopTargetPlayer`.
2. Put `AdvancedCombatRules` in `resources` and add `ensure AdvancedCombatRules` to `server.cfg`.
3. Edit `config.lua`. Every rule has its own switch.

## Why targeting is scoped to players

stopTargetPlayer changed targeting for everything (free aim, lock-on flags). That is the likely
source of the old NPC problems. `SetPlayerLockon(false)` on normal weapons has also been reported
to break `IsPlayerFreeAiming`, which NPC interaction scripts use.

`PlayersUntargetable` instead marks only other players' peds with `SetPedCanBeTargetted(false)` and
`SetPedCanBeTargettedByPlayer(false)`. NPC handles are never passed to those natives, and shots
still land, so crossfire damage is not affected. Players are re-scanned every
`PlayerScanInterval` ms so respawns and model changes are picked up.

## Testing checklist (in game, two players)

1. Punch with R / Q / left click (unarmed and armed): nothing happens.
2. Controller or assisted-aim user aims at the other player: no lock-on or sticky aim.
3. Shoot the other player: damage lands.
4. Aim at an NPC: your usual NPC interaction still triggers.
5. Respawn or change model, then repeat 2.

If step 2 fails, `PlayersUntargetable` is not enough on its own for that targeting mode. Enable
`Targeting.ForceFreeAim` next (global), and retest step 4.

## Adding a rule

* Needs to run every frame (a control disable)? Add it to the melee loop in `client.lua`.
* Everything else: add a switch in `config.lua`, read it in the settings block, and add the call
  to the rules loop. Keep calls idempotent so no change-tracking is needed.

## Troubleshooting

* Players cannot hurt each other: another resource (vMenu permissions, safe zone, god mode) is
  turning PvP damage off. This resource re-applies its setting every tick.
* Invalid config values print a warning to the F8 console and fall back to the defaults.
