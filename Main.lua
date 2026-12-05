local addonName, addon = ...

function addon.RefreshPlayerIcons()
    addon.RefreshNameplates()
    addon.RefreshTargetIcon()
    addon.RefreshMouseoverIcon()
end

function addon.OnEntriesChanged()
    addon.RefreshWindow()
    addon.RefreshPlayerIcons()
end

local function LoadCharacter()
    if addon.InitializeCharacter() then
        addon.RefreshWindow()
    end
end

local function OnLogin()
    LoadCharacter()
    print("|cffffcf70Kill On Site Forever:|r Loaded. Type |cffffcf70/KOSF|r to open the menu")
    print("|cffffcf70Kill On Site Forever:|r Type |cffffcf70/KOSF_mapbutton|r to turn off the minimap icon")
end

local function Initialize()
    addon.InitializeDatabase()
    addon.CreateWindow()
    addon.CreateMinimapButton()
    addon.RegisterNameplateHooks()
    addon.RegisterMenus()
    addon.HookCombatLog()

    SLASH_KOSF1 = "/kosf"
    SlashCmdList.KOSF = addon.ToggleWindow

    SLASH_KOSFMINIMAPICON1 = "/kosf_minimapicon"
    SLASH_KOSFMINIMAPICON2 = "/kosf_mapbutton"
    SlashCmdList.KOSFMINIMAPICON = function()
        local db = addon.db
        db.showMinimapIcon = not db.showMinimapIcon
        if addon.minimapButton then
            addon.minimapButton:SetShown(db.showMinimapIcon)
        end
        addon.Print(db.showMinimapIcon and "Minimap icon shown." or "Minimap icon hidden.")
    end

    if IsLoggedIn and IsLoggedIn() then
        OnLogin()
        addon.RefreshPlayerIcons()
    end
end

local events = CreateFrame("Frame")
local handlers = {
    ADDON_LOADED = function(name)
        if name == addonName then
            Initialize()
        elseif name == "Blizzard_CombatLog" then
            addon.HookCombatLog()
        end
    end,
    PLAYER_LOGIN = OnLogin,
    PLAYER_ENTERING_WORLD = function()
        if not addon.characterKey or not addon.db.characters[addon.characterKey].ruleset then
            LoadCharacter()
        end
        addon.RefreshPlayerIcons()
    end,
    PLAYER_LEAVING_WORLD = function()
        addon.ClearNameplates()
        addon.ClearHUDIcons()
    end,
    PLAYER_REGEN_DISABLED = addon.RefreshPlayerIcons,
    PLAYER_REGEN_ENABLED = addon.RefreshPlayerIcons,
    PLAYER_TARGET_CHANGED = addon.RefreshPlayerIcons,
    UPDATE_MOUSEOVER_UNIT = addon.RefreshMouseoverIcon,
    NAME_PLATE_UNIT_ADDED = addon.OnNameplateAdded,
    NAME_PLATE_UNIT_REMOVED = addon.OnNameplateRemoved,
    UNIT_NAME_UPDATE = addon.OnUnitNameUpdate,
}

for event in pairs(handlers) do
    events:RegisterEvent(event)
end
events:SetScript("OnEvent", function(_, event, ...)
    handlers[event](...)
end)
