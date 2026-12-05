local _, addon = ...

addon.title = "Kill On Site List"
addon.media = "Interface\\AddOns\\KillOnSiteForever\\Media\\"
addon.defaultIcon = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_8"

addon.icons = {
    { label = "Gold target", file = "Icon.tga", reticle = true },
    { label = "White target", file = "icon1.tga", reticle = true },
    { label = "Red target", file = "icon2.tga", reticle = true },
    { label = "Poop emoji", file = "icon3.tga" },
    { label = "Sad face", file = "icon4.tga" },
    { label = "Clown emoji", file = "icon5.tga" },
}
local iconTextures = setmetatable({}, { __mode = "k" })

function addon.IsReadable(value)
    return not issecretvalue or not issecretvalue(value)
end

local function CleanName(value)
    if not addon.IsReadable(value) or type(value) ~= "string" then
        return nil
    end

    value = value:match("^%s*(.-)%s*$")
    if value == "" or #value > 96 or value:find("[%s%c%d<>|]") then
        return nil
    end
    return value
end

local function NameKey(first, surname)
    return first:lower() .. " " .. surname:lower()
end

function addon.DisplayName(entry)
    return entry.first .. " " .. entry.surname
end

function addon.ReadName(first, surname)
    if addon.IsReadable(first) and type(first) == "string" and addon.IsReadable(surname)
        and (surname == nil or surname == "") then
        first, surname = first:match("^%s*(%S+)%s+(%S+)%s*$")
    end
    return CleanName(first), CleanName(surname)
end

function addon.IsPlayerUnit(unit)
    if not addon.IsReadable(unit) or type(unit) ~= "string" then
        return false
    end
    local isPlayer = UnitIsPlayer(unit)
    return addon.IsReadable(isPlayer) and isPlayer == true
end

local function ReadUnitName(read, unit)
    if not read then
        return
    end
    local first, surname = read(unit)
    local cleanFirst, cleanSurname = addon.ReadName(first, surname)
    if cleanFirst and cleanSurname then
        return cleanFirst, cleanSurname
    end
    return addon.ReadName(first)
end

function addon.UnitIdentity(unit)
    if not addon.IsPlayerUnit(unit) then
        return
    end
    local first, surname = ReadUnitName(UnitNameUnmodified, unit)
    if first and surname then
        return first, surname
    end
    first, surname = ReadUnitName(UnitName, unit)
    if first and surname then
        return first, surname
    end
    local fullName = GetUnitName and GetUnitName(unit, true)
    return addon.ReadName(fullName)
end

function addon.IsOpposingFaction(faction)
    local ownFaction = UnitFactionGroup("player")
    if not addon.IsReadable(ownFaction) or not addon.IsReadable(faction) then
        return false
    end
    return (ownFaction == "Alliance" and faction == "Horde")
        or (ownFaction == "Horde" and faction == "Alliance")
end

function addon.IsOpposingPlayer(unit)
    return addon.IsPlayerUnit(unit) and addon.IsOpposingFaction(UnitFactionGroup(unit))
end

local function FindEntry(entries, first, surname)
    local key = NameKey(first, surname)
    if entries[key] then
        return key, entries[key]
    end

    -- The usual lookup is a hash. WoW's UTF-8 comparison also handles non-ASCII case.
    if strcmputf8i and key:find("[\128-\255]") then
        for existing, entry in pairs(entries) do
            if strcmputf8i(key, existing) == 0 then
                return existing, entry
            end
        end
    end
    return key
end

function addon.Find(first, surname)
    return FindEntry(addon.entries, first, surname)
end

function addon.GetMarkedUnitKey(unit)
    if not addon.db.showOverheadIcon or not next(addon.entries) then
        return nil
    end
    local first, surname = addon.UnitIdentity(unit)
    if first and surname then
        local key, entry = addon.Find(first, surname)
        if entry then
            return key
        end
    end
end

local function InsertEntry(entries, first, surname)
    local key, existing = FindEntry(entries, first, surname)
    if existing then
        return false
    end
    entries[key] = { first = first, surname = surname }
    return true
end

local function NormalizeEntries(source)
    local entries = {}
    if type(source) == "table" then
        for _, entry in pairs(source) do
            if type(entry) == "table" then
                local first, surname = addon.ReadName(entry.first, entry.surname)
                if first and surname then
                    InsertEntry(entries, first, surname)
                end
            end
        end
    end
    return entries
end

local function CurrentRuleset()
    local rules = Enum and Enum.GameRule
    local isActive = C_GameRules and C_GameRules.IsGameRuleActive
    if not rules or not isActive or not rules.HardcoreRuleset or not rules.RPRuleset or not rules.PvPRuleset then
        return
    end
    local hardcore, rp, pvp = isActive(rules.HardcoreRuleset), isActive(rules.RPRuleset), isActive(rules.PvPRuleset)
    if not addon.IsReadable(hardcore) or not addon.IsReadable(rp) or not addon.IsReadable(pvp)
        or type(hardcore) ~= "boolean" or type(rp) ~= "boolean" or type(pvp) ~= "boolean" then
        return
    end
    if hardcore then return "Hardcore" end
    if rp then return pvp and "RP-PvP" or "RP" end
    return pvp and "PvP" or "PvE"
end

function addon.InitializeCharacter()
    local guid = UnitGUID("player")
    if not addon.IsReadable(guid) or type(guid) ~= "string" or not guid:match("^Player%-") then
        return false
    end
    local first, surname = addon.UnitIdentity("player")
    local label = first and surname and (first .. " " .. surname) or UnitName("player")
    if not addon.IsReadable(label) or type(label) ~= "string" or label == "" or label == UNKNOWNOBJECT then
        return false
    end

    local db = addon.db
    local profile = db.characters[guid]
    if type(profile) ~= "table" then
        -- Each character starts with a copy of the old account-wide list.
        profile = { entries = NormalizeEntries(db.legacyEntries) }
        db.characters[guid] = profile
    elseif addon.characterKey ~= guid then
        profile.entries = NormalizeEntries(profile.entries)
    end
    local region = GetCurrentRegion and GetCurrentRegion()
    if not addon.IsReadable(region) or type(region) ~= "number" or region <= 0 then
        region = nil
    end
    profile.label = label
    profile.region = region
    profile.ruleset = CurrentRuleset()
    addon.characterKey = guid
    addon.entries = profile.entries
    return true
end

function addon.InitializeDatabase()
    if type(KillOnSiteForeverDB) ~= "table" then
        KillOnSiteForeverDB = {}
    end

    local db = KillOnSiteForeverDB
    addon.db = db
    addon.characterKey = nil
    addon.entries = {}
    if type(db.characters) ~= "table" then
        db.characters = {}
    end
    if type(db.entries) == "table" then
        db.legacyEntries = NormalizeEntries(db.entries)
        db.entries = nil
    end

    if type(db.showOverheadIcon) ~= "boolean" then
        db.showOverheadIcon = true
    end
    if type(db.showMinimapIcon) ~= "boolean" then
        db.showMinimapIcon = true
    end
    if not addon.icons[db.iconIndex] then
        db.iconIndex = 1
    end
    local minimapAngle = db.minimapAngle
    if type(minimapAngle) ~= "number" or minimapAngle ~= minimapAngle or math.abs(minimapAngle) == math.huge then
        minimapAngle = 220
    end
    db.minimapAngle = minimapAngle % 360
    if type(db.hideNameplateVisuals) ~= "boolean" then
        db.hideNameplateVisuals = false
    end

    local opacity = db.backgroundOpacity
    if type(opacity) ~= "number" or opacity ~= opacity then
        opacity = 92
    end
    db.backgroundOpacity = math.floor(math.max(0, math.min(opacity, 100)) + 0.5)
end

function addon.Add(first, surname)
    if not addon.characterKey then
        return false, "Your character's list is still loading."
    end
    first, surname = addon.ReadName(first, surname)
    if not first or not surname then
        return false, "Enter both the first name and surname."
    end

    local name = first .. " " .. surname
    if not InsertEntry(addon.entries, first, surname) then
        return false, name .. " is already on the list."
    end

    addon.OnEntriesChanged()
    return true, name .. " added."
end

function addon.Remove(key)
    local entry = addon.entries[key]
    if not entry then
        return
    end
    addon.entries[key] = nil
    addon.OnEntriesChanged()
    return addon.DisplayName(entry) .. " removed."
end

function addon.MergeEntries(source)
    if not addon.characterKey then
        return false, "Your character's list is still loading."
    end
    local added, duplicates = 0, 0
    for _, entry in pairs(source) do
        if type(entry) == "table" then
            local first, surname = addon.ReadName(entry.first, entry.surname)
            if first and surname then
                if InsertEntry(addon.entries, first, surname) then
                    added = added + 1
                else
                    duplicates = duplicates + 1
                end
            end
        end
    end
    if added > 0 then
        addon.OnEntriesChanged()
    end
    return true, ("%d added, %d already on the list."):format(added, duplicates)
end

local function ApplyIcon(texture, index, onChange)
    local icon = addon.icons[index]
    texture:SetTexture(addon.media .. icon.file)
    -- SetTexture can report success even when the optional file is missing.
    if index ~= 1 and not texture:GetTexture() then
        icon = addon.icons[1]
        texture:SetTexture(addon.media .. icon.file)
    end
    local loaded = texture:GetTexture()
    if not loaded then
        texture:SetTexture(addon.defaultIcon)
    end
    if onChange then
        onChange(texture, loaded and icon.reticle == true)
    end
end

function addon.SetIcon(texture, onChange)
    iconTextures[texture] = onChange or false
    ApplyIcon(texture, addon.db.iconIndex, onChange)
end

function addon.SelectIcon(index)
    if not addon.icons[index] or addon.db.iconIndex == index then
        return
    end
    addon.db.iconIndex = index
    for texture, onChange in pairs(iconTextures) do
        ApplyIcon(texture, index, onChange)
    end
end

function addon.Print(message)
    local chat = DEFAULT_CHAT_FRAME
    if chat then
        chat:AddMessage("|cffffcf70Kill On Site Forever|r  " .. message)
    end
end
