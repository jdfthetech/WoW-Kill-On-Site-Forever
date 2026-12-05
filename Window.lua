local _, addon = ...

local ROWS = 10
local ROW_HEIGHT = 24
local WIDTH = 414
local HEIGHT = 645

local function Text(parent, template, text)
    local label = parent:CreateFontString(nil, "OVERLAY", template)
    label:SetText(text or "")
    label:SetJustifyH("LEFT")
    return label
end

local function Rule(parent, y)
    local rule = parent:CreateTexture(nil, "BORDER")
    rule:SetPoint("TOPLEFT", 18, y)
    rule:SetPoint("TOPRIGHT", -18, y)
    rule:SetHeight(1)
    rule:SetColorTexture(0.44, 0.33, 0.19, 0.58)
end

local function NameInput(parent, title, x)
    local label = Text(parent, "GameFontNormal", title)
    label:SetPoint("TOPLEFT", x, -57)

    local edit = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
    edit:SetPoint("TOPLEFT", x + 5, -75)
    edit:SetSize(142, 26)
    edit:SetAutoFocus(false)
    edit:SetMaxLetters(40)
    edit:SetScript("OnEscapePressed", edit.ClearFocus)
    return edit
end

function addon.CreateWindow()
    local layout = CreateFrame("Frame", nil, UIParent)
    layout:SetPoint("CENTER", UIParent, "CENTER")
    layout:SetSize(WIDTH, HEIGHT)
    layout:SetClampedToScreen(true)
    layout:SetMovable(true)

    local panel = CreateFrame("Frame", "KOSFListFrame", layout, "BackdropTemplate")
    panel:SetSize(WIDTH, HEIGHT)
    panel:SetPoint("TOPRIGHT", layout, "TOPRIGHT")
    panel:SetFrameStrata("DIALOG")
    panel:EnableMouse(true)
    panel:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8X8",
        edgeFile = "Interface\\Buttons\\WHITE8X8",
        edgeSize = 1,
    })
    panel:SetBackdropBorderColor(0.55, 0.40, 0.22, 1)
    panel:Hide()
    tinsert(UISpecialFrames, panel:GetName())

    local header = CreateFrame("Frame", nil, panel)
    header:SetPoint("TOPLEFT")
    header:SetPoint("TOPRIGHT", -36, 0)
    header:SetHeight(43)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() layout:StartMoving() end)
    header:SetScript("OnDragStop", function() layout:StopMovingOrSizing() end)

    local icon = header:CreateTexture(nil, "ARTWORK")
    icon:SetPoint("TOPLEFT", 17, -11)
    icon:SetSize(25, 25)
    addon.SetIcon(icon)

    local title = Text(header, "GameFontNormalLarge", addon.title)
    title:SetPoint("LEFT", icon, "RIGHT", 10, 0)

    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -3, -4)
    close:SetScript("OnClick", function() panel:Hide() end)

    Rule(panel, -44)

    local first = NameInput(panel, "First name", 20)
    local surname = NameInput(panel, "Surname", 177)
    first:SetScript("OnTabPressed", function() surname:SetFocus() end)
    surname:SetScript("OnTabPressed", function() first:SetFocus() end)

    local status = Text(panel, "GameFontHighlightSmall")
    status:SetPoint("TOPLEFT", 20, -109)
    status:SetPoint("TOPRIGHT", -20, -109)
    status:SetWordWrap(false)

    local function SetStatus(success, message)
        status:SetText(message or "")
        if success then
            status:SetTextColor(0.68, 0.87, 0.61)
        else
            status:SetTextColor(1, 0.63, 0.49)
        end
    end

    local function AddFromInputs()
        local success, message = addon.Add(first:GetText(), surname:GetText())
        SetStatus(success, message)
        if success then
            first:SetText("")
            surname:SetText("")
            first:ClearFocus()
            surname:ClearFocus()
        elseif first:GetText() == "" then
            first:SetFocus()
        elseif surname:GetText() == "" then
            surname:SetFocus()
        end
    end

    local add = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    add:SetSize(62, 26)
    add:SetPoint("TOPRIGHT", -19, -75)
    add:SetText("Add")
    add:SetScript("OnClick", AddFromInputs)
    first:SetScript("OnEnterPressed", function()
        if surname:GetText() == "" then
            surname:SetFocus()
        else
            AddFromInputs()
        end
    end)
    surname:SetScript("OnEnterPressed", AddFromInputs)

    Rule(panel, -130)
    local heading = Text(panel, "GameFontNormalSmall", "Characters")
    heading:SetPoint("TOPLEFT", 20, -141)

    local count = Text(panel, "GameFontHighlightSmall")
    count:SetPoint("TOPRIGHT", -20, -141)
    count:SetJustifyH("RIGHT")

    local empty = Text(panel, "GameFontDisable", "No characters on the list.")
    empty:SetPoint("TOPLEFT", 23, -184)

    local list = CreateFrame("Frame", nil, panel)
    list:SetPoint("TOPLEFT", 20, -162)
    list:SetPoint("TOPRIGHT", -35, -162)
    list:SetHeight(ROWS * ROW_HEIGHT)
    list:EnableMouseWheel(true)

    local scrollbar = CreateFrame("Slider", nil, panel)
    scrollbar:SetPoint("TOPRIGHT", -20, -164)
    scrollbar:SetSize(10, ROWS * ROW_HEIGHT - 4)
    scrollbar:SetOrientation("VERTICAL")
    scrollbar:SetMinMaxValues(0, 0)
    scrollbar:SetValueStep(1)
    scrollbar:SetObeyStepOnDrag(true)
    scrollbar:EnableMouse(true)
    local scrollTrack = scrollbar:CreateTexture(nil, "BACKGROUND")
    scrollTrack:SetAllPoints()
    scrollTrack:SetColorTexture(0.28, 0.23, 0.17, 0.45)
    local scrollThumb = scrollbar:CreateTexture(nil, "ARTWORK")
    scrollThumb:SetSize(10, 27)
    scrollThumb:SetColorTexture(0.63, 0.46, 0.25, 1)
    scrollbar:SetThumbTexture(scrollThumb)

    local rows = {}
    local entries = {}
    local function DrawRows()
        local offset = math.floor(scrollbar:GetValue() + 0.5)
        for i, row in ipairs(rows) do
            local entry = entries[offset + i]
            row.key = entry and entry.key
            if entry then
                row.label:SetText(addon.DisplayName(entry))
            end
            row:SetShown(entry ~= nil)
        end
    end

    for i = 1, ROWS do
        local row = CreateFrame("Frame", nil, list)
        row:SetPoint("TOPLEFT", 0, -(i - 1) * ROW_HEIGHT)
        row:SetPoint("TOPRIGHT", -4, -(i - 1) * ROW_HEIGHT)
        row:SetHeight(ROW_HEIGHT)
        local divider = row:CreateTexture(nil, "BORDER")
        divider:SetPoint("BOTTOMLEFT")
        divider:SetPoint("BOTTOMRIGHT")
        divider:SetHeight(1)
        divider:SetColorTexture(0.44, 0.33, 0.19, 0.30)

        row.label = Text(row, "GameFontHighlight")
        row.label:SetPoint("LEFT", 4, 0)
        row.label:SetPoint("RIGHT", -82, 0)
        row.label:SetWordWrap(false)

        local remove = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        remove:SetSize(71, 21)
        remove:SetPoint("RIGHT")
        remove:SetText("Remove")
        remove:SetScript("OnClick", function()
            local message = addon.Remove(row.key)
            if message then
                SetStatus(true, message)
            end
        end)
        rows[i] = row
    end

    scrollbar:SetScript("OnValueChanged", DrawRows)
    list:SetScript("OnMouseWheel", function(_, delta)
        local _, maximum = scrollbar:GetMinMaxValues()
        scrollbar:SetValue(math.max(0, math.min(maximum, scrollbar:GetValue() - delta * 3)))
    end)

    panel:SetScript("OnHide", function()
        layout:StopMovingOrSizing()
        first:ClearFocus()
        surname:ClearFocus()
    end)

    Rule(panel, -406)
    local iconLabel = Text(panel, "GameFontNormal", "Marker icon")
    iconLabel:SetPoint("TOPLEFT", 20, -425)

    local preview = panel:CreateTexture(nil, "ARTWORK")
    preview:SetSize(23, 23)
    preview:SetPoint("LEFT", iconLabel, "RIGHT", 12, 0)
    addon.SetIcon(preview)

    local iconDropdown = CreateFrame("DropdownButton", nil, panel, "WowStyle1DropdownTemplate")
    iconDropdown:SetPoint("LEFT", preview, "RIGHT", 8, 0)
    iconDropdown:SetWidth(150)
    iconDropdown:SetDefaultText(addon.icons[1].label)
    iconDropdown:SetupMenu(function(_, root)
        local function IsSelected(index)
            return addon.db.iconIndex == index
        end
        for index, option in ipairs(addon.icons) do
            root:CreateRadio(option.label, IsSelected, addon.SelectIcon, index)
        end
    end)

    Rule(panel, -446)
    local RefreshTransferSources = addon.CreateTransferControls(panel, layout, -457)

    function addon.RefreshWindow()
        wipe(entries)
        for key, entry in pairs(addon.entries) do
            entries[#entries + 1] = { first = entry.first, surname = entry.surname, key = key }
        end
        table.sort(entries, function(a, b) return a.key < b.key end)
        local maxOffset = math.max(0, #entries - ROWS)
        scrollbar:SetMinMaxValues(0, maxOffset)
        scrollbar:SetValue(math.min(maxOffset, scrollbar:GetValue()))
        scrollbar:SetShown(maxOffset > 0)
        count:SetText(tostring(#entries))
        empty:SetShown(#entries == 0)
        DrawRows()
        RefreshTransferSources()
    end

    Rule(panel, -583)
    local overhead = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    overhead:SetSize(24, 24)
    overhead:SetPoint("BOTTOMLEFT", 16, 34)
    overhead:SetChecked(addon.db.showOverheadIcon)
    overhead:SetScript("OnClick", function(self)
        addon.db.showOverheadIcon = self:GetChecked() == true
        addon.RefreshPlayerIcons()
    end)
    local overheadLabel = Text(overhead, "GameFontHighlight", "Show Enemy Target")
    overheadLabel:SetPoint("LEFT", overhead, "RIGHT", 4, 0)

    local hideNameplates = CreateFrame("CheckButton", nil, panel, "UICheckButtonTemplate")
    hideNameplates:SetSize(24, 24)
    hideNameplates:SetPoint("BOTTOMLEFT", 192, 34)
    hideNameplates:SetChecked(addon.db.hideNameplateVisuals)
    hideNameplates:SetScript("OnClick", function(self)
        addon.db.hideNameplateVisuals = self:GetChecked() == true
        addon.RefreshPlayerIcons()
    end)
    local hideNameplatesLabel = Text(hideNameplates, "GameFontHighlight", "Hide nameplate bars")
    hideNameplatesLabel:SetPoint("LEFT", hideNameplates, "RIGHT", 4, 0)

    local opacity = CreateFrame("Slider", nil, panel)
    opacity:SetPoint("BOTTOMRIGHT", -64, 16)
    opacity:SetSize(144, 18)
    opacity:SetOrientation("HORIZONTAL")
    opacity:SetMinMaxValues(0, 100)
    opacity:SetValueStep(1)
    opacity:SetObeyStepOnDrag(true)
    opacity:EnableMouse(true)

    local opacityTrack = opacity:CreateTexture(nil, "BACKGROUND")
    opacityTrack:SetPoint("LEFT")
    opacityTrack:SetPoint("RIGHT")
    opacityTrack:SetHeight(4)
    opacityTrack:SetColorTexture(0.54, 0.42, 0.26, 0.75)
    local opacityThumb = opacity:CreateTexture(nil, "ARTWORK")
    opacityThumb:SetSize(13, 16)
    opacityThumb:SetColorTexture(0.89, 0.70, 0.39, 1)
    opacity:SetThumbTexture(opacityThumb)

    local opacityLabel = Text(panel, "GameFontNormal", "Background opacity")
    opacityLabel:SetPoint("LEFT", panel, "BOTTOMLEFT", 20, 25)
    local percent = Text(panel, "GameFontHighlight")
    percent:SetPoint("RIGHT", panel, "BOTTOMRIGHT", -20, 25)

    local function SetOpacity(_, value)
        value = math.floor(value + 0.5)
        addon.db.backgroundOpacity = value
        panel:SetBackdropColor(0.055, 0.047, 0.042, value / 100)
        percent:SetText(value .. "%")
    end
    opacity:SetScript("OnValueChanged", SetOpacity)
    opacity:SetValue(addon.db.backgroundOpacity)
    SetOpacity(opacity, addon.db.backgroundOpacity)

    function addon.ToggleWindow()
        panel:SetShown(not panel:IsShown())
    end

    function addon.ReportMenuResult(success, message)
        if panel:IsShown() then
            SetStatus(success, message)
        else
            addon.Print(message)
        end
    end

    addon.RefreshWindow()
end
