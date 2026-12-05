local _, addon = ...

-- this file handles the nameplate stuff.  we deal with hiding the nameplates, changing the colors etc

local active = {}
local overlays = {}
local visualsByPlate = {}
local hiddenVisuals = {}
local hookedVisuals = {}
local redNames = {}
local hookedNames = {}
local enemyColor = { 1, 0.1, 0.1 }

local function GetStockName(visual)
    if not visual or visual:IsForbidden() then
        return
    end
    local name = visual.name
    if name and not name:IsForbidden() then
        return name
    end
end

local function RestoreStockName(state)
    local name = state.preservedName
    if name and not name:IsForbidden() then
        name:SetIgnoreParentAlpha(false)
    end
    state.preservedName = nil
end

local function PreserveStockName(visual, state, keepName)
    local name = keepName and GetStockName(visual) or nil
    if name == state.preservedName then
        return
    end
    RestoreStockName(state)
    if name and not name:IsIgnoringParentAlpha() then
        name:SetIgnoreParentAlpha(true)
        state.preservedName = name
    end
end

local function ColorEnemyName(name)
    local color = redNames[name]
    if not color or color.updating or name:IsForbidden() then
        return
    end

-- Keep the latest stock tint so it can be restored after a nameplate update.
    local r, g, b, a = name:GetVertexColor()
    color.original = nil
    if not addon.IsReadable(r) or not addon.IsReadable(g) or not addon.IsReadable(b) or not addon.IsReadable(a)
        or type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" or type(a) ~= "number" then
        return
    end
    color.original = { r, g, b, a }
    color.updating = true
    name:SetVertexColor(enemyColor[1], enemyColor[2], enemyColor[3], a)
    color.updating = false
end

local function UpdateEnemyName(state, name)
    local previous = state.redName
    if previous == name then
        return
    end
    if previous then
        local color = redNames[previous]
        redNames[previous] = nil
        if color and color.original and not previous:IsForbidden() then
            previous:SetVertexColor(unpack(color.original))
        end
    end
    state.redName = name
    if name then
        redNames[name] = {}
        if not hookedNames[name] then
            hooksecurefunc(name, "SetVertexColor", ColorEnemyName)
            hookedNames[name] = true
        end
        ColorEnemyName(name)
    end
end

local function MakeTransparent(visual, state)
    state.updating = true
    visual:SetAlpha(0)
    state.updating = false
end

local function OnVisualAlphaChanged(visual, alpha)
    local state = hiddenVisuals[visual]
    if not state or state.updating or visual:IsForbidden()
        or not addon.IsReadable(alpha) or type(alpha) ~= "number" then
        return
    end

    state.alpha = math.max(0, math.min(1, alpha))
    if state.alpha > 0 then
        MakeTransparent(visual, state)
    end
end

local function RestorePlateVisuals(plate)
    local visual = visualsByPlate[plate]
    if not visual then
        return
    end
    visualsByPlate[plate] = nil
    local state = hiddenVisuals[visual]
    hiddenVisuals[visual] = nil
    if state then
        UpdateEnemyName(state)
        RestoreStockName(state)
    end
    if state and not visual:IsForbidden() then
        local alpha = visual:GetAlpha()
        if addon.IsReadable(alpha) and alpha == 0 and state.alpha ~= 0 then
            visual:SetAlpha(state.alpha)
        end
    end
end

local function RefreshPlateVisuals(plate, unit, isPlayer, isEnemy)
    local visual = addon.db.hideNameplateVisuals and plate.UnitFrame or nil
    local previous = visualsByPlate[plate]
    if previous ~= visual then
        RestorePlateVisuals(plate)
    end
    if not visual or visual:IsForbidden() then
        return
    end

    -- Follow Blizzard's nameplate grouping so attackable neutral NPCs keep their names too.
    local friendly = not isPlayer and UnitIsFriend("player", unit)
    local keepName = isPlayer or isEnemy or (addon.IsReadable(friendly) and friendly == false)
    local state = hiddenVisuals[visual]
    if state then
        if state.plate ~= plate then
            visualsByPlate[state.plate] = nil
            state.plate = plate
        end
        PreserveStockName(visual, state, keepName)
    else
        local alpha = visual:GetAlpha()
        if not addon.IsReadable(alpha) or type(alpha) ~= "number" then
            return
        end
        state = { plate = plate, alpha = alpha }
        hiddenVisuals[visual] = state
        PreserveStockName(visual, state, keepName)
        if not hookedVisuals[visual] then
            hooksecurefunc(visual, "SetAlpha", OnVisualAlphaChanged)
            hookedVisuals[visual] = true
        end
        if alpha ~= 0 then
            MakeTransparent(visual, state)
        end
    end
    UpdateEnemyName(state, isEnemy and GetStockName(visual) or nil)
    visualsByPlate[plate] = visual
end

local function CreatePlateOverlay(plate)
    local overlay = CreateFrame("Frame", nil, plate)
    overlay:SetSize(1, 1)
    overlay:SetPoint("BOTTOM", plate, "TOP", 0, 2)
    overlay:SetFrameLevel(plate:GetFrameLevel() + 20)
    overlay:SetIgnoreParentAlpha(true)
    overlay:EnableMouse(false)

    local name = overlay:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    name:SetPoint("BOTTOM", overlay, "TOP")
    local icon = overlay:CreateTexture(nil, "OVERLAY")
    icon:SetSize(25, 25)
    addon.SetIcon(icon)
    overlay.name = name
    overlay.icon = icon
    overlays[plate] = overlay
    return overlay
end

local function ReleasePlate(plate)
    if plate then
        RestorePlateVisuals(plate)
        if overlays[plate] then
            overlays[plate]:Hide()
        end
    end
end

local function GetFallbackName(unit)
    local first, surname = addon.UnitIdentity(unit)
    if first and surname then
        return first .. " " .. surname
    end
    local name = UnitName and UnitName(unit)
    if addon.IsReadable(name) and type(name) == "string" and name ~= "" and name ~= UNKNOWNOBJECT then
        return name
    end
end

local function RefreshPlate(unit, plate)
    local isPlayer = addon.IsPlayerUnit(unit)
    local enemy = addon.db.hideNameplateVisuals and UnitIsEnemy("player", unit)
    local isEnemy = addon.IsReadable(enemy) and enemy == true
    RefreshPlateVisuals(plate, unit, isPlayer, isEnemy)
    local key = isPlayer and addon.GetMarkedUnitKey(unit)
    local stockName = isPlayer and GetStockName(plate.UnitFrame)
    if stockName and not stockName:IsShown() then
        stockName = nil
    end
    local fallbackName
    if isPlayer and addon.db.hideNameplateVisuals and not stockName and visualsByPlate[plate] then
        fallbackName = GetFallbackName(unit)
    end

    local overlay = overlays[plate]
    if not key and not fallbackName then
        if overlay then
            overlay:Hide()
        end
        return
    end

    overlay = overlay or CreatePlateOverlay(plate)
    overlay.name:SetText(fallbackName)
    overlay.name:SetShown(fallbackName ~= nil)
    if fallbackName then
        if isEnemy then
            overlay.name:SetTextColor(unpack(enemyColor))
        else
            overlay.name:SetTextColor(1, 1, 1)
        end
    end
    local iconAnchor = stockName or (fallbackName and overlay.name) or overlay
    if key and overlay.iconAnchor ~= iconAnchor then
        overlay.icon:ClearAllPoints()
        overlay.icon:SetPoint("BOTTOM", iconAnchor, "TOP", 0, 3)
        overlay.iconAnchor = iconAnchor
    end
    overlay.entryKey = key
    overlay.icon:SetShown(not not key)
    overlay:Show()
end

function addon.RegisterNameplateHooks()
    if type(CompactUnitFrame_UpdateName) == "function" then
        hooksecurefunc("CompactUnitFrame_UpdateName", function(visual)
            if visual:IsForbidden() then
                return
            end
            local unit = visual.unit
            if not addon.IsReadable(unit) or type(unit) ~= "string" then
                return
            end
            local plate = active[unit]
            if plate and not plate:IsForbidden() and plate.UnitFrame == visual then
                RefreshPlate(unit, plate)
            end
        end)
    end
end

function addon.HasVisibleNameplateMarker(key)
    for _, plate in pairs(active) do
        local overlay = overlays[plate]
        if overlay and overlay.entryKey == key and overlay.icon:IsShown() and overlay:IsVisible() then
            return true
        end
    end
    return false
end

function addon.ClearNameplates()
    for _, plate in pairs(active) do
        ReleasePlate(plate)
    end
    wipe(active)
end

function addon.RefreshNameplates()
    if not C_NamePlate then
        return
    end

    local previous = active
    active = {}
    for _, plate in pairs(C_NamePlate.GetNamePlates()) do
        if not plate:IsForbidden() and plate.GetUnit then
            local unit = plate:GetUnit()
            if addon.IsReadable(unit) and type(unit) == "string" and unit:match("^nameplate%d+$") then
                active[unit] = plate
            end
        end
    end
    for unit, plate in pairs(previous) do
        if active[unit] ~= plate then
            ReleasePlate(plate)
        end
    end
    for unit, plate in pairs(active) do
        RefreshPlate(unit, plate)
    end
end

function addon.OnNameplateAdded(unit)
    if not addon.IsReadable(unit) or type(unit) ~= "string" or not unit:match("^nameplate%d+$") then
        return
    end
    local plate = C_NamePlate.GetNamePlateForUnit(unit, false)
    if plate and not plate:IsForbidden() then
        local previous = active[unit]
        if previous ~= plate then
            ReleasePlate(previous)
        end
        active[unit] = plate
        RefreshPlate(unit, plate)
        -- The stock driver may acquire its pooled frame or populate the name after this event.
        C_Timer.After(0, function()
            if active[unit] == plate and not plate:IsForbidden() then
                RefreshPlate(unit, plate)
                addon.RefreshMouseoverIcon()
            end
        end)
        addon.RefreshMouseoverIcon()
    end
end

function addon.OnNameplateRemoved(unit)
    if not addon.IsReadable(unit) or type(unit) ~= "string" then
        return
    end
    ReleasePlate(active[unit])
    active[unit] = nil
    addon.RefreshMouseoverIcon()
end

function addon.OnUnitNameUpdate(unit)
    if not addon.IsReadable(unit) or type(unit) ~= "string" then
        return
    end
    if active[unit] then
        RefreshPlate(unit, active[unit])
    elseif unit == "target" or unit == "focus" or unit == "mouseover" then
        addon.RefreshNameplates()
    else
        return
    end
    if unit == "target" then
        addon.RefreshTargetIcon()
    end
    addon.RefreshMouseoverIcon()
end

function addon.VisibleFactionForGUID(guid)
    local function SamePlayer(unit)
        local ok, unitGUID = pcall(UnitGUID, unit)
        return ok and addon.IsReadable(unitGUID) and unitGUID == guid
    end
    for _, unit in ipairs({ "player", "target", "mouseover", "focus" }) do
        if SamePlayer(unit) then
            return UnitFactionGroup(unit)
        end
    end
    for unit in pairs(active) do
        if SamePlayer(unit) then
            return UnitFactionGroup(unit)
        end
    end
end
