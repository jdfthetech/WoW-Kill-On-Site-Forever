local _, addon = ...

local targetIcon
local mouseoverIcon
local mouseoverElapsed = 0

local function CreateBadge(name, parent)
    local badge = CreateFrame("Frame", name, parent)
    badge:SetSize(24, 24)
    badge:EnableMouse(false)
    badge:Hide()

    local background = badge:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetTexture(addon.media .. "MinimapBezel.tga")

    local icon = badge:CreateTexture(nil, "ARTWORK")
    icon:SetSize(19, 19)
    icon:SetPoint("CENTER")
    addon.SetIcon(icon)
    return badge
end

function addon.RefreshTargetIcon()
    if not addon.GetMarkedUnitKey("target") then
        if targetIcon then
            targetIcon:Hide()
        end
        return
    end

    if not targetIcon then
        if not TargetFrame or TargetFrame:IsForbidden() then
            return
        end
        local portrait = TargetFrame.GetPortrait and TargetFrame:GetPortrait()
        targetIcon = CreateBadge("KOSFTargetIcon", TargetFrame)
        targetIcon:SetPoint("TOPLEFT", portrait or TargetFrame, "TOPLEFT", -4, 4)
        targetIcon:SetFrameLevel(TargetFrame:GetFrameLevel() + 20)
    end
    targetIcon:Show()
end

local function PositionCursorIcon()
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    x, y = x / scale, y / scale
    local dx = x > UIParent:GetWidth() - 32 and -20 or 20
    local dy = y > UIParent:GetHeight() - 32 and -20 or 20
    mouseoverIcon:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x + dx, y + dy)
end

local function UpdateCursorIcon(self, elapsed)
    -- Mouseover changes to empty space do not always fire an event.
    mouseoverElapsed = mouseoverElapsed + elapsed
    if mouseoverElapsed >= 0.10 then
        mouseoverElapsed = 0
        addon.RefreshMouseoverIcon()
    end
    if self:IsShown() then
        PositionCursorIcon()
    end
end

function addon.RefreshMouseoverIcon()
    local key = addon.GetMarkedUnitKey("mouseover")
    if not key or addon.HasVisibleNameplateMarker(key) then
        if mouseoverIcon then
            mouseoverIcon:Hide()
        end
        return
    end

    if not mouseoverIcon then
        mouseoverIcon = CreateBadge("KOSFMouseoverIcon", UIParent)
        mouseoverIcon:SetFrameStrata("TOOLTIP")
        mouseoverIcon:SetScript("OnUpdate", UpdateCursorIcon)
    end
    if not mouseoverIcon:IsShown() then
        mouseoverElapsed = 0
        PositionCursorIcon()
        mouseoverIcon:Show()
    end
end

function addon.ClearHUDIcons()
    if targetIcon then
        targetIcon:Hide()
    end
    if mouseoverIcon then
        mouseoverIcon:Hide()
    end
end
