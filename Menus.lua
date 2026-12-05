local _, addon = ...

local pendingLogPlayer
local combatLogHooked

local function FactionFromGUID(guid)
    local faction = addon.VisibleFactionForGUID(guid)
    if not addon.IsReadable(faction) then
        return nil
    end
    if faction ~= nil or not GetPlayerInfoByGUID or not C_CreatureInfo then
        return faction
    end

    local ok, _, _, _, race = pcall(GetPlayerInfoByGUID, guid)
    if not ok or not addon.IsReadable(race) or type(race) ~= "string" then
        return nil
    end

    -- Forever's eight playable races use the original race IDs.
    for raceID = 1, 8 do
        local raceInfo = C_CreatureInfo.GetRaceInfo(raceID)
        if raceInfo and raceInfo.clientFileString == race then
            local factionInfo = C_CreatureInfo.GetFactionInfo(raceID)
            return factionInfo and factionInfo.groupTag
        end
    end
end

local function AddMenuItem(root, resolveName)
    root:CreateDivider()
    root:CreateButton("Kill On Site", function()
        local first, surname = resolveName()
        if not first or not surname then
            addon.ReportMenuResult(false, "The client hid this player's full name. Add it manually with /KOSF.")
            return
        end
        addon.ReportMenuResult(addon.Add(first, surname))
    end)
end

local function AddUnitMenu(_, root, context)
    if not addon.db or not addon.IsReadable(context) or type(context) ~= "table" then
        return
    end
    local unit = context.unit
    if not addon.IsOpposingPlayer(unit) then
        return
    end
    local first, surname = addon.ReadName(context.name, context.surname)
    if not first or not surname then
        first, surname = addon.UnitIdentity(unit)
    end
    -- Capture the name when the menu opens so a target change cannot add another player.
    AddMenuItem(root, function() return first, surname end)
end

local function AddCombatLogMenu(owner, root)
    local player = pendingLogPlayer
    pendingLogPlayer = nil
    if owner == COMBATLOG and player then
        AddMenuItem(root, function() return player.first, player.surname end)
    end
end

function addon.RegisterMenus()
    if not Menu or not Menu.ModifyMenu then
        return
    end
    for _, kind in ipairs({ "ENEMY_PLAYER", "PLAYER", "TARGET", "FOCUS", "ARENAENEMY" }) do
        Menu.ModifyMenu("MENU_UNIT_" .. kind, AddUnitMenu)
    end
    Menu.ModifyMenu("MENU_COMBAT_LOG", AddCombatLogMenu)
end

function addon.HookCombatLog()
    if combatLogHooked or type(Blizzard_CombatLog_CreateUnitMenu) ~= "function" then
        return
    end
    combatLogHooked = true

    -- The stock right-click handler supplies the clicked link's arguments here.
    -- Combat-log messages and combat events are never registered or parsed.
    hooksecurefunc("Blizzard_CombatLog_CreateUnitMenu", function(name, guid)
        pendingLogPlayer = nil
        if not addon.db or not addon.IsReadable(guid) or type(guid) ~= "string"
            or not guid:match("^Player%-") then
            return
        end

        local first, surname = addon.ReadName(name)
        if (not first or not surname) and UnitNameFromGUID then
            local ok, unitFirst, unitSurname = pcall(UnitNameFromGUID, guid)
            if ok then
                first, surname = addon.ReadName(unitFirst, unitSurname)
            end
        end
        if not first or not surname then
            return
        end

        local faction = FactionFromGUID(guid)
        if not addon.IsOpposingFaction(faction) then
            return
        end

        local player = { first = first, surname = surname }
        pendingLogPlayer = player
        C_Timer.After(0, function()
            if pendingLogPlayer == player then
                pendingLogPlayer = nil
            end
        end)
    end)
end
