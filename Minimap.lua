local _, addon = ...

local atan2 = math.atan2 or math.atan
local outlineColor = { 0.71, 0.525, 0.063 }
local shapes = {
    SQUARE = { true, true, true, true },
    ["CORNER-TOPLEFT"] = { false, true, true, true },
    ["CORNER-TOPRIGHT"] = { true, false, true, true },
    ["CORNER-BOTTOMLEFT"] = { true, true, false, true },
    ["CORNER-BOTTOMRIGHT"] = { true, true, true, false },
    ["SIDE-LEFT"] = { false, true, false, true },
    ["SIDE-RIGHT"] = { true, false, true, false },
    ["SIDE-TOP"] = { false, false, true, true },
    ["SIDE-BOTTOM"] = { true, true, false, false },
    ["TRICORNER-TOPLEFT"] = { false, false, false, true },
    ["TRICORNER-TOPRIGHT"] = { false, false, true, false },
    ["TRICORNER-BOTTOMLEFT"] = { false, true, false, false },
    ["TRICORNER-BOTTOMRIGHT"] = { true, false, false, false },
}

local function MinimapShape()
    return GetMinimapShape and GetMinimapShape() or "ROUND"
end

local function SquareCorner(shape, x, y)
    local corners = shapes[shape]
    local quadrant = (y >= 0 and 0 or 2) + (x < 0 and 1 or 2)
    return corners and corners[quadrant]
end

local function RoundTexture(frame, layer, size)
    local texture = frame:CreateTexture(nil, layer)
    texture:SetPoint("CENTER")
    texture:SetSize(size, size)
    texture:SetTexelSnappingBias(0)
    texture:SetSnapToPixelGrid(false)
    local mask = frame:CreateMaskTexture()
    mask:SetAllPoints(texture)
    mask:SetTexture("Interface\\CharacterFrame\\TempPortraitAlphaMask", "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    texture:AddMaskTexture(mask)
    return texture
end

local function PlaceButton(button)
    local angle = math.rad(addon.db.minimapAngle)
    local x, y = math.cos(angle), math.sin(angle)
    local factor = SquareCorner(MinimapShape(), x, y) and 1 / math.max(math.abs(x), math.abs(y)) or 1
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER",
        x * (Minimap:GetWidth() / 2 + 3) * factor,
        y * (Minimap:GetHeight() / 2 + 3) * factor)
end

local function DragButton(button)
    local centerX, centerY = Minimap:GetCenter()
    if not centerX or not centerY then
        return
    end
    local cursorX, cursorY = GetCursorPosition()
    local scale = Minimap:GetEffectiveScale()
    local dx = (cursorX / scale - centerX) / Minimap:GetWidth()
    local dy = (cursorY / scale - centerY) / Minimap:GetHeight()
    if dx ~= 0 or dy ~= 0 then
        addon.db.minimapAngle = math.deg(atan2(dy, dx)) % 360
        PlaceButton(button)
    end
end

local function HideTooltip(button)
    if GameTooltip:IsOwned(button) then
        GameTooltip:Hide()
    end
end

function addon.CreateMinimapButton()
    if not Minimap then
        return
    end

    local button = CreateFrame("Button", "KOSFMinimapButton", Minimap)
    addon.minimapButton = button
    button:SetSize(31, 31)
    button:SetFrameLevel(Minimap:GetFrameLevel() + 10)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")

    local r, g, b = unpack(outlineColor)
    local outline = RoundTexture(button, "BACKGROUND", 32)
    outline:SetColorTexture(r, g, b, 1)

    -- Keep the marker legible against terrain with a dark face inside the gold ring.
    local face = RoundTexture(button, "BORDER", 28)
    face:SetColorTexture(0.067, 0.047, 0.035, 1)
    local icon = RoundTexture(button, "ARTWORK", 28)
    addon.SetIcon(icon, function(texture, reticle)
        -- The source reticle's dot sits half a texel below the texture midpoint.
        texture:SetPoint("CENTER", reticle and 0.03 or 0, reticle and 0.22 or 0)
    end)

    local highlight = RoundTexture(button, "HIGHLIGHT", 32)
    highlight:SetColorTexture(r, g, b, 0.14)
    button:SetHighlightTexture(highlight, "BLEND")

    button:SetScript("OnMouseDown", function(self, mouseButton)
        if mouseButton == "LeftButton" then
            self.dragged = false
        end
    end)
    button:SetScript("OnDragStart", function(self)
        self.dragged, self.dragging = true, true
        HideTooltip(self)
        DragButton(self)
    end)
    button:SetScript("OnDragStop", function(self)
        if self.dragging then
            DragButton(self)
            self.dragging = nil
        end
    end)
    button:SetScript("OnClick", function(self)
        if not self.dragged then
            addon.ToggleWindow()
        end
    end)
    button:SetScript("OnEnter", function(self)
        if self.dragging then
            return
        end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:SetText(addon.title)
        GameTooltip:AddLine("Click to open list", 1, 1, 1)
        GameTooltip:AddLine("Drag to move", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", HideTooltip)
    button:SetScript("OnHide", function(self)
        self.dragging = nil
        HideTooltip(self)
    end)

    local elapsed, lastShape = 0, MinimapShape()
    button:SetScript("OnUpdate", function(self, delta)
        if self.dragging then
            DragButton(self)
        end
        elapsed = elapsed + delta
        if elapsed < 0.08 then
            return
        end
        elapsed = 0
        local shape = MinimapShape()
        if lastShape ~= shape then
            lastShape = shape
            PlaceButton(self)
        end
    end)
    button:SetScript("OnShow", function(self)
        lastShape = MinimapShape()
        PlaceButton(self)
    end)
    Minimap:HookScript("OnSizeChanged", function() PlaceButton(button) end)
    PlaceButton(button)
    button:SetShown(addon.db.showMinimapIcon)
end
