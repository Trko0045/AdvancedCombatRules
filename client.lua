--[[
    AdvancedCombatRules - client

    Replaces three resources (original scripts by cmdrGreen):
        StopHit / stopHitwR   -> melee block            (frame thread, ON: proven on the server)
        stopTargetPlayer      -> global targeting rules (rules thread, OFF: were unreliable)
        new                   -> players-only targeting block + PvP crossfire damage (rules thread)

    Layout:  1. settings   2. melee   3. rules loop   4. cleanup
    All behaviour is switched in config.lua.
]]

local RESOURCE <const> = GetCurrentResourceName()
local UNARMED <const> = `WEAPON_UNARMED`

---------------------------------------------------------------------------
-- 1. Settings (config values are validated once; bad values fall back)
---------------------------------------------------------------------------
local function warn(key)
    print(('^3[%s]^7 config "%s" is missing or invalid - using default'):format(RESOURCE, key))
end

local function readBool(key, value, default)
    if type(value) == 'boolean' then return value end
    warn(key)
    return default
end

local function readNumber(key, value, default, min, max)
    if type(value) == 'number' and value == value then -- value == value rejects NaN
        return math.min(math.max(value, min), max)
    end
    warn(key)
    return default
end

local function readIntList(key, value, default)
    if type(value) ~= 'table' then
        warn(key)
        return default
    end

    local list = {}
    for i = 1, #value do
        local n = type(value[i]) == 'number' and math.tointeger(value[i])
        if n and n >= 0 then
            list[#list + 1] = n
        else
            warn(('%s[%d]'):format(key, i))
        end
    end
    return list
end

local function readSection(name)
    if type(Config) == 'table' and type(Config[name]) == 'table' then
        return Config[name]
    end
    warn(name)
    return {}
end

local root <const> = type(Config) == 'table' and Config or {}
local pvp <const> = readSection('Pvp')
local targeting <const> = readSection('Targeting')
local melee <const> = readSection('Melee')

local S <const> = {
    interval        = readNumber('TickInterval', root.TickInterval, 250, 50, 5000),

    friendlyFire    = readBool('Pvp.FriendlyFire', pvp.FriendlyFire, true),

    protectPlayers  = readBool('Targeting.PlayersUntargetable', targeting.PlayersUntargetable, true),
    scanInterval    = readNumber('Targeting.PlayerScanInterval', targeting.PlayerScanInterval, 1000, 250, 10000),
    forceFreeAim    = readBool('Targeting.ForceFreeAim', targeting.ForceFreeAim, false),
    freeAimMode     = math.floor(readNumber('Targeting.FreeAimMode', targeting.FreeAimMode, 3, 0, 3)),
    disableLockOn   = readBool('Targeting.DisableLockOn', targeting.DisableLockOn, false),
    lockOnFlag      = math.floor(readNumber('Targeting.LockOnPedConfigFlag', targeting.LockOnPedConfigFlag, 43, 0, 1000)),
    lockOnThreshold = readNumber('Targeting.LockOnRangeThreshold', targeting.LockOnRangeThreshold, 500.0, 0.0, 100000.0),

    meleeDisable    = readBool('Melee.Disable', melee.Disable, true),
    meleeGroups     = readIntList('Melee.InputGroups', melee.InputGroups, { 0 }),
    meleeControls   = readIntList('Melee.Controls', melee.Controls, { 140, 141, 142 }),
    blockGestures   = readBool('Melee.BlockGesturesWhenUnarmed', melee.BlockGesturesWhenUnarmed, true),
}

---------------------------------------------------------------------------
-- 2. Melee: controls only stay disabled for the frame they are set in,
--    so this is the one loop that has to run every frame. Nothing else in it.
---------------------------------------------------------------------------
if S.meleeDisable and #S.meleeGroups > 0 and #S.meleeControls > 0 then
    CreateThread(function()
        local groups, controls = S.meleeGroups, S.meleeControls
        local groupCount, controlCount = #groups, #controls

        while true do
            for g = 1, groupCount do
                local group = groups[g]
                for c = 1, controlCount do
                    DisableControlAction(group, controls[c], true)
                end
            end
            Wait(0)
        end
    end)
end

---------------------------------------------------------------------------
-- 3. Rules loop: PvP + targeting + gestures. Everything here is an idempotent
--    "set", so it simply re-applies each tick (survives respawns, ped model
--    changes and other resources resetting state) with no change tracking.
---------------------------------------------------------------------------
local lockOnSuppressed = false

-- Other players' peds are marked untargetable for the local player. Only players are
-- touched (never NPCs). Peds are re-marked on a slower scan because a respawn or model
-- change creates a new ped.
local function setPlayersTargetable(player, targetable)
    local players = GetActivePlayers()
    for i = 1, #players do
        local other = players[i]
        if other ~= player then
            local otherPed = GetPlayerPed(other)
            if otherPed ~= 0 then
                SetPedCanBeTargetted(otherPed, targetable)
                SetPedCanBeTargettedByPlayer(otherPed, player, targetable)
            end
        end
    end
end

if S.friendlyFire or S.protectPlayers or S.forceFreeAim or S.disableLockOn or S.blockGestures then
    CreateThread(function()
        local player = PlayerId()
        local nextScan = 0

        while true do
            local ped = PlayerPedId()

            -- Targeting (scoped): players only, NPCs untouched.
            if S.protectPlayers then
                local now = GetGameTimer()
                if now >= nextScan then
                    nextScan = now + S.scanInterval
                    setPlayersTargetable(player, false)
                end
            end

            -- PvP: players can still hurt each other (crossfire).
            if S.friendlyFire then
                NetworkSetFriendlyFireOption(true)
                SetCanAttackFriendly(ped, true, false)
            end

            -- Targeting: free aim only, so nobody can lock on to anybody.
            if S.forceFreeAim and NetworkGetTargetingMode() ~= S.freeAimMode then
                SetPlayerTargetingMode(S.freeAimMode)
            end

            local weapon = GetSelectedPedWeapon(ped)

            -- Lock-on: ped flag always, SetPlayerLockon only for extreme-range weapons.
            if S.disableLockOn then
                SetPedConfigFlag(ped, S.lockOnFlag, true)

                local extremeRange = weapon ~= 0 and weapon ~= UNARMED
                    and GetLockonDistanceOfCurrentPedWeapon(ped) > S.lockOnThreshold

                if extremeRange then
                    SetPlayerLockon(player, false)
                    SetPlayerLockonRangeOverride(player, -1.0)
                    lockOnSuppressed = true
                elseif lockOnSuppressed then
                    SetPlayerLockon(player, true) -- weapon changed: give lock-on back
                    lockOnSuppressed = false
                end
            end

            -- Gestures: off while unarmed, on otherwise.
            if S.blockGestures then
                SetPedCanPlayGestureAnims(ped, weapon ~= UNARMED)
            end

            Wait(S.interval)
        end
    end)
end

---------------------------------------------------------------------------
-- 4. Cleanup: don't leave state behind when the resource is stopped/restarted.
---------------------------------------------------------------------------
AddEventHandler('onClientResourceStop', function(resourceName)
    if resourceName ~= RESOURCE then return end

    if S.protectPlayers then
        setPlayersTargetable(PlayerId(), true)
    end
    if lockOnSuppressed then
        SetPlayerLockon(PlayerId(), true)
    end
    if S.blockGestures then
        SetPedCanPlayGestureAnims(PlayerPedId(), true)
    end
end)
