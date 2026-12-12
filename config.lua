--[[
    AdvancedCombatRules - config

    Every rule has its own switch. If something misbehaves, turn rules off one at a
    time to find the culprit - no need to touch client.lua.
]]

Config = {}

-- How often (ms) the PvP + targeting rules are re-applied. Re-applying keeps them in
-- force when another resource (or the game) resets them. Allowed range: 50 - 5000.
-- Melee blocking is not affected by this: it has to run every frame.
Config.TickInterval = 250

---------------------------------------------------------------------------
-- PvP
---------------------------------------------------------------------------
Config.Pvp = {
    -- Players can hurt each other with bullets/explosions, so crossfire stays real.
    -- This does NOT allow targeting players; that is blocked by Config.Targeting.
    -- (If another resource, e.g. vMenu or a safe-zone script, turns PvP damage off,
    -- the two will fight over it - this rule re-applies itself every tick.)
    FriendlyFire = true,
}

---------------------------------------------------------------------------
-- Targeting   (was: stopTargetPlayer)
---------------------------------------------------------------------------
Config.Targeting = {
    -- SCOPED RULE (recommended, still needs in-game testing): other PLAYERS' peds are
    -- flagged as "cannot be targeted" for you. NPCs are never touched, so NPC interactions
    -- have nothing to break. Shots still land, so crossfire damage is unaffected.
    PlayersUntargetable = true,
    PlayerScanInterval  = 1000, -- ms between scans for new/respawned player peds (250 - 10000)

    -- GLOBAL RULES from stopTargetPlayer. They were switched off on the live server because
    -- they were unreliable, so they default to OFF. They change targeting for everything
    -- (NPCs included), which is why they are the likely cause of the old NPC problems.
    --
    -- Forces "Free Aim": no aim assist or lock-on onto anything.
    ForceFreeAim = false,
    FreeAimMode  = 3,           -- 3 = Free Aim

    -- Extra lock-on suppression, as the original script did it:
    --  * flag LockOnPedConfigFlag is set on the local ped
    --  * weapons whose lock-on range is above LockOnRangeThreshold get SetPlayerLockon(false).
    --    Lock-on is restored as soon as such a weapon is no longer selected.
    -- SetPlayerLockon(false) on normal weapons has been reported to break
    -- IsPlayerFreeAiming, so keep the threshold HIGH.
    DisableLockOn        = false,
    LockOnPedConfigFlag  = 43,
    LockOnRangeThreshold = 500.0,
}

---------------------------------------------------------------------------
-- Melee   (was: StopHit 0.1.0 - the one rule that worked reliably on the server)
---------------------------------------------------------------------------
Config.Melee = {
    -- Blocks punching/bashing with every weapon, every frame. Identical to StopHit.
    Disable = true,

    -- Input groups the controls are disabled in. 0 = normal gameplay controls.
    InputGroups = { 0 },

    -- 140 = melee light (R)   141 = melee heavy (Q)   142 = melee alternate (LMB)
    Controls = { 140, 141, 142 },

    -- While unarmed, stop the ped from playing gesture animations
    -- (SetPedCanPlayGestureAnims). Re-enabled as soon as a weapon is selected.
    BlockGesturesWhenUnarmed = true,
}
