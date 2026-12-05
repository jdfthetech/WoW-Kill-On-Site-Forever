local _, addon = ...

local function Label(parent, font, x, y, text)
    local label = parent:CreateFontString(nil, "OVERLAY", font)
    label:SetPoint("TOPLEFT", x, y)
    label:SetText(text)
    return label
end

local function Button(parent, width, text, x, y, action)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 24)
    button:SetPoint("TOPLEFT", x, y)
    button:SetText(text)
    button:SetScript("OnClick", action)
    return button
end

local function MakeTextPanel(parent, layout, arrange)
    local panel = CreateFrame("Frame", "KOSFTransferFrame", layout, "BasicFrameTemplateWithInset")
    panel:SetSize(510, 325)
    panel:SetPoint("TOPRIGHT", parent, "TOPLEFT")
    panel:SetFrameStrata("DIALOG")
    panel:SetFrameLevel(parent:GetFrameLevel() + 1)
    panel:Hide()
    tinsert(UISpecialFrames, panel:GetName())
    Label(panel, "GameFontHighlight", 9, -5, "Kill On Site List Transfer")

    local hint = Label(panel, "GameFontHighlight", 16, -36, "")
    hint:SetWidth(478)
    hint:SetJustifyH("LEFT")

    local scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 17, -67)
    scroll:SetPoint("BOTTOMRIGHT", -33, 68)
    local background = scroll:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.025, 0.025, 0.025, 0.92)

    local input = CreateFrame("EditBox", nil, scroll)
    input:SetFontObject(ChatFontNormal)
    input:SetTextInsets(5, 5, 5, 5)
    input:SetMultiLine(true)
    input:SetAutoFocus(false)
    input:SetWidth(459)
    input:SetMaxLetters(0)
    input:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    input:SetScript("OnCursorChanged", function(_, _, y, _, height)
        local offset = scroll:GetVerticalScroll()
        local distance = -y
        if distance < offset then
            scroll:SetVerticalScroll(distance)
        elseif distance + height > offset + scroll:GetHeight() then
            scroll:SetVerticalScroll(distance + height - scroll:GetHeight())
        end
    end)
    scroll:SetScript("OnMouseDown", function() input:SetFocus() end)
    scroll:SetScrollChild(input)

    local status = Label(panel, "GameFontHighlightSmall", 17, -266, "")
    status:SetWidth(476)
    status:SetJustifyH("LEFT")
    local exportText
    local action = Button(panel, 111, "Import list", 17, -286, function()
        if exportText then
            input:SetFocus()
            input:HighlightText()
            return
        end
        local ok, message = addon.ImportList(input:GetText())
        status:SetText(message)
        if ok then
            input:ClearFocus()
        end
    end)
    Button(panel, 82, "Done", 410, -286, function() panel:Hide() end)

    input:SetScript("OnTextChanged", function(self, userInput)
        if userInput and exportText then
            self:SetText(exportText)
            self:HighlightText()
        end
    end)
    panel:SetScript("OnShow", arrange)
    panel:SetScript("OnHide", function()
        input:ClearFocus()
        input:SetText("")
        exportText = nil
        arrange()
    end)

    function panel:ShowText(text)
        exportText = text
        hint:SetText(text and "Copy this text and paste it into Import text on the other character."
            or "Paste a Kill On Site Forever export here, then click Import list.")
        status:SetText("")
        action:SetText(text and "Select all" or "Import list")
        panel:Show()
        input:SetText(text or "")
        input:SetCursorPosition(0)
        scroll:SetVerticalScroll(0)
        input:SetFocus()
        if text then
            input:HighlightText()
        end
    end
    return panel
end

function addon.CreateTransferControls(parent, layout, top)
    local panel
    local sources, sourceIndex = {}, 1
    local function Arrange()
        local width, height = parent:GetSize()
        if panel and panel:IsShown() then
            width = width + panel:GetWidth()
            height = math.max(height, panel:GetHeight())
        end
        layout:SetSize(width, height)
        local scale = math.min(1, UIParent:GetWidth() / width, UIParent:GetHeight() / height)
        if scale > 0 then
            layout:SetScale(scale)
        end
    end

    local function ShowText(text)
        if not panel then
            panel = MakeTextPanel(parent, layout, Arrange)
        end
        panel:ShowText(text)
    end

    Label(parent, "GameFontHighlight", 16, top, "Import from another character on this account")
    local sourceLabel = Label(parent, "GameFontNormal", 52, top - 33, "")
    sourceLabel:SetWidth(309)
    sourceLabel:SetJustifyH("CENTER")
    local status = Label(parent, "GameFontHighlightSmall", 16, top - 106, "")
    status:SetWidth(382)
    status:SetJustifyH("LEFT")

    local previous, nextSource, merge, export
    local function UpdateSelection()
        local selected = sources[sourceIndex]
        sourceLabel:SetText(selected and ("%s (%d)"):format(selected.label, selected.count)
            or "Character list loading")
        previous:SetEnabled(#sources > 1)
        nextSource:SetEnabled(#sources > 1)
        merge:SetEnabled(selected ~= nil and selected.key ~= addon.characterKey)
        export:SetEnabled(selected ~= nil)
    end

    local function ChangeSource(direction)
        if #sources > 1 then
            sourceIndex = (sourceIndex - 1 + direction) % #sources + 1
            status:SetText("")
            UpdateSelection()
        end
    end

    previous = Button(parent, 30, "<", 16, top - 27, function() ChangeSource(-1) end)
    nextSource = Button(parent, 30, ">", 368, top - 27, function() ChangeSource(1) end)
    merge = Button(parent, 142, "Import selected", 16, top - 61, function()
        local selected = sources[sourceIndex]
        if selected then
            local _, message = addon.ImportFromAlt(selected.key)
            status:SetText(message)
        end
    end)
    export = Button(parent, 95, "Export text", 205, top - 61, function()
        local selected = sources[sourceIndex]
        if selected then
            local text, message = addon.ExportList(selected.key)
            if text then
                ShowText(text)
                status:SetText("")
            else
                status:SetText(message)
            end
        end
    end)
    Button(parent, 95, "Import text", 303, top - 61, function() ShowText() end)

    parent:HookScript("OnHide", function()
        if panel then panel:Hide() end
        status:SetText("")
    end)
    UIParent:HookScript("OnSizeChanged", Arrange)
    Arrange()

    return function()
        local selected = sources[sourceIndex] and sources[sourceIndex].key
        sources, sourceIndex = addon.TransferSources(), 1
        for index, source in ipairs(sources) do
            if source.key == selected then
                sourceIndex = index
                break
            end
        end
        UpdateSelection()
    end
end
