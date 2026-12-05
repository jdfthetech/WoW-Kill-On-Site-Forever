local _, addon = ...

local PREFIX = "KOSF1>"
local MAX_TRANSFER_BYTES = 256 * 1024

local function SourceProfile(key)
    local profiles = addon.db.characters
    local current = profiles[addon.characterKey]
    local profile = profiles[key]
    if not current or type(profile) ~= "table" or type(profile.entries) ~= "table" then
        return
    end
    if key == addon.characterKey
        or (current.ruleset and current.ruleset == profile.ruleset and current.region == profile.region) then
        return profile
    end
end

local function EntryCount(entries)
    local count = 0
    for _ in pairs(entries) do
        count = count + 1
    end
    return count
end

function addon.TransferSources()
    local sources = {}
    if not addon.characterKey then
        return sources
    end
    for key, profile in pairs(addon.db.characters) do
        if key ~= addon.characterKey and SourceProfile(key)
            and type(profile.label) == "string" and profile.label ~= "" and next(profile.entries) then
            sources[#sources + 1] = { key = key, label = profile.label, count = EntryCount(profile.entries) }
        end
    end
    table.sort(sources, function(a, b) return a.label < b.label end)
    table.insert(sources, 1, { key = addon.characterKey, label = "This character", count = EntryCount(addon.entries) })
    return sources
end

function addon.ImportFromAlt(key)
    local profile = SourceProfile(key)
    if not profile or key == addon.characterKey then
        return false, "Select an alt on the same ruleset to import its list."
    end
    return addon.MergeEntries(profile.entries)
end

function addon.ExportList(key)
    local profile = SourceProfile(key)
    if not profile then
        return nil, "Select a saved character list."
    end
    local names = {}
    for _, entry in pairs(profile.entries) do
        if type(entry) == "table" then
            local first, surname = addon.ReadName(entry.first, entry.surname)
            if first and surname then
                names[#names + 1] = first .. " " .. surname
            end
        end
    end
    if #names == 0 then
        return nil, "This character's list is empty."
    end
    table.sort(names)
    local text = PREFIX .. table.concat(names, ">")
    if #text > MAX_TRANSFER_BYTES then
        return nil, "This list is too large to export as one code."
    end
    return text
end

function addon.ImportList(text)
    if type(text) ~= "string" then
        return false, "Paste a Kill On Site Forever share code."
    end
    if #text > MAX_TRANSFER_BYTES then
        return false, "This share code is too large."
    end
    text = text:match("^%s*(.-)%s*$")
    if text:sub(1, #PREFIX) ~= PREFIX then
        return false, "Paste a Kill On Site Forever share code."
    end

    local entries = {}
    local content = text:sub(#PREFIX + 1) .. ">"
    for name in content:gmatch("([^>]*)>") do
        local first, surname = addon.ReadName(name)
        if not first or not surname then
            return false, "The share code contains an invalid or incomplete name."
        end
        entries[#entries + 1] = { first = first, surname = surname }
    end
    return addon.MergeEntries(entries)
end
