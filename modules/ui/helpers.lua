local function syncUI()
    if isSyncingUI then return end
    isSyncingUI = true
    for _, e in ipairs(SYNC) do
        local t = cfg()
        for _, k in ipairs(e.path) do t = t[k] end
        safeSet(e.idx, t)
    end
    isSyncingUI = false
    local U = cfg().UI
    if Library and Library.ApplyTheme then
        Library:ApplyTheme(U.Theme or "Crimson Eris", false)
        if typeof(U.UiAccent) == "Color3" and Library.SetAccent then
            Library:SetAccent(U.UiAccent)
        end
    end
    if Window then
        if Window.ApplyUiScale then pcall(function() Window:ApplyUiScale() end) end
        if Window.SyncMenuBlur then pcall(function() Window:SyncMenuBlur() end) end
        if Window.SyncMiniButton then pcall(function() Window:SyncMiniButton() end) end
        if Window.SetChibiVisible then pcall(function() Window:SetChibiVisible(U.ChibiEris ~= false) end) end
    end
    if UiBg and UiBg.syncTheme then pcall(UiBg.syncTheme) end
    if UiBg and UiBg.apply then pcall(UiBg.apply) end
    if UiBg and UiBg.applyChibi then pcall(UiBg.applyChibi) end
    if syncGameTabsVisibility then pcall(syncGameTabsVisibility) end
end

local function applyESPSync()
    local e = cfg().ESP
    if not e.SyncWithESP then return end
    cfg().Proximity.IgnoreTeammates = e.HideTeammates
    cfg().LookingAlert.HideTeammates = e.HideTeammates
    cfg().FootstepRings.HideTeammates = e.HideTeammates
    safeSet("ProxTeams", e.HideTeammates)
    safeSet("LookAlertTeams", e.HideTeammates)
    safeSet("StepRingsTeams", e.HideTeammates)
end

local function syncGameTabsVisibility()
    if not (Tabs and Tabs.Westbound and Tabs.Westbound.SetVisible) then return end
    local hide = cfg().UI and cfg().UI.HideOtherGameTabs == true
    if not hide then
        Tabs.Westbound:SetVisible(true)
        return
    end
    local ok, sup = pcall(function() return Westbound and Westbound.isSupported and Westbound.isSupported() end)
    Tabs.Westbound:SetVisible(ok and sup == true)
end

do
local SEARCH_INDEX = {}
local CUR_TAB, CUR_GROUP = "", ""

local function regSearch(text, tip)
    if CUR_TAB ~= "" and text and text ~= "" then
        SEARCH_INDEX[#SEARCH_INDEX + 1] = {
            tab = CUR_TAB,
            group = CUR_GROUP,
            text = text,
            tip = tip or "",
            lower = string.lower(text .. " " .. (tip or "") .. " " .. CUR_TAB .. " " .. CUR_GROUP),
        }
    end
end

local function getPath(path)
    local t = cfg()
    for _, k in ipairs(path) do t = t[k] end
    return t
end

local function setPath(path, v)
    local t = cfg()
    for i = 1, #path - 1 do t = t[path[i]] end
    t[path[#path]] = v
end

local function addToggle(gb, idx, text, path, tip, cb)
    gb:AddToggle(idx, { Text = text, Default = getPath(path), Tooltip = tip,
        Callback = function(v) setPath(path, v) if cb then cb(v) end end })
    table.insert(SYNC, { idx = idx, path = path })
    regSearch(text, tip)
end

local function addSlider(gb, idx, text, path, min, max, rounding, tip, cb)
    gb:AddSlider(idx, { Text = text, Default = getPath(path), Min = min, Max = max, Rounding = rounding, Tooltip = tip,
        Callback = function(v) setPath(path, v) if cb then cb(v) end end })
    table.insert(SYNC, { idx = idx, path = path })
    regSearch(text, tip)
end

local function addDropdown(gb, idx, text, path, values, tip, cb)
    gb:AddDropdown(idx, { Text = text, Values = values, Default = getPath(path), Tooltip = tip,
        Callback = function(v) setPath(path, v) if cb then cb(v) end end })
    table.insert(SYNC, { idx = idx, path = path })
    regSearch(text, tip)
end

local function addColorPicker(gb, idx, text, path, cb)
    gb:AddLabel(text):AddColorPicker(idx, { Default = getPath(path), Title = text,
        Callback = function(c) setPath(path, c) if cb then cb(c) end end })
    table.insert(SYNC, { idx = idx, path = path })
    regSearch(text, "Цвет: " .. text)
end

local function addInput(gb, idx, text, path, placeholder, tip, cb, extra)
    local opts = {
        Text = text, Default = getPath(path), Placeholder = placeholder, Finished = true, Tooltip = tip,
        Callback = function(v) setPath(path, v) if cb then cb(v) end end,
    }
    if type(extra) == "table" then
        for k, v in pairs(extra) do opts[k] = v end
    end
    gb:AddInput(idx, opts)
    table.insert(SYNC, { idx = idx, path = path })
    regSearch(text, tip)
end

local function withDep(parentGb, refIdx, expected, fn)
    local ref = (Toggles and Toggles[refIdx]) or (Options and Options[refIdx])
    if ref and type(parentGb.AddDependencyBox) == "function" then
        local ok, dep = pcall(function() return parentGb:AddDependencyBox() end)
        if ok and dep and type(dep.SetupDependencies) == "function" and type(dep.AddToggle) == "function" then
            fn(dep)
            pcall(function() dep:SetupDependencies({ { ref, expected } }) end)
            return dep
        end
    end
    fn(parentGb)
    return parentGb
end

local function resyncChams()
    ESPMain.updateChamsBudget()
    for plr, d in pairs(playersData) do
        syncChams(plr, d, renderData[plr], ESPMain.isChamsAllowed(plr))
    end
end

