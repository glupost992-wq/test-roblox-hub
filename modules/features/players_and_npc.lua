local function getChar(plr)
    if not plr then return nil end
    if typeof(plr) == "Instance" and not plr:IsA("Player") then
        return plr.Parent and plr or nil
    end
    if Module.CustomCharacter then
        local ok, ch = pcall(Module.CustomCharacter, plr)
        if ok and ch then return ch end
    end
    if plr.Character and plr.Character.Parent then
        return plr.Character
    end
    if Module._findRigInFolder then
        local ch = Module._findRigInFolder(workspace:FindFirstChild("Players"), plr.Name)
            or Module._findRigInFolder(workspace:FindFirstChild("Characters"), plr.Name)
            or Module._findRigInFolder(workspace:FindFirstChild("Entities"), plr.Name)
        if ch then return ch end
    end
    return nil
end

local function isTeammate(plr)
    if plr == LP or not plr then return false end
    if typeof(plr) ~= "Instance" or not plr:IsA("Player") then
        return Module.isEntryTeammate and Module.isEntryTeammate(plr, plr) or false
    end
    if LP.Team ~= nil or plr.Team ~= nil then
        return LP.Team == plr.Team
    end
    if not LP.Neutral and not plr.Neutral and LP.TeamColor == plr.TeamColor then
        local lpCol = LP.TeamColor and LP.TeamColor.Name or ""
        if lpCol ~= "Medium stone grey" and lpCol ~= "White" and lpCol ~= "" then
            return true
        end
    end
    local a, b = LP:GetAttribute("Team"), plr:GetAttribute("Team")
    if a and b and a == b then return true end
    local la, lb = LP:FindFirstChild("leaderstats"), plr:FindFirstChild("leaderstats")
    if la and lb then
        local ta, tb = la:FindFirstChild("Team"), lb:FindFirstChild("Team")
        if ta and tb and ta:IsA("ValueBase") and tb:IsA("ValueBase") and ta.Value == tb.Value then return true end
    end
    return false
end

function Module.findHead(char)
    if not char then return nil end
    local h = char:FindFirstChild("Head") or char:FindFirstChild("head")
    if h and h:IsA("BasePart") then return h end
    local body = char:FindFirstChild("Body")
    if body then
        local bh = body:FindFirstChild("Head") or body:FindFirstChild("head")
        if bh and bh:IsA("BasePart") then return bh end
    end
    return getRootPart(char)
end

function Module.getHealth(char, hum)
    if hum and hum.Parent then
        local okSt, st = pcall(hum.GetState, hum)
        if okSt and st == Enum.HumanoidStateType.Dead then
            return 0, max(hum.MaxHealth, 1), false, true
        end
        return hum.Health, max(hum.MaxHealth, 1), hum.Health > 0, true
    end
    if char and char.Parent then
        local dynHum = char:IsA("Model") and char:FindFirstChildOfClass("Humanoid") or nil
        if dynHum and dynHum.Parent then
            local okSt, st = pcall(dynHum.GetState, dynHum)
            if okSt and st == Enum.HumanoidStateType.Dead then
                return 0, max(dynHum.MaxHealth, 1), false, true
            end
            return dynHum.Health, max(dynHum.MaxHealth, 1), dynHum.Health > 0, true
        end
        local hpAttr = char:GetAttribute("Health") or char:GetAttribute("HP") or char:GetAttribute("CurrentHealth") or char:GetAttribute("CurHP")
        if type(hpAttr) == "number" then
            local mh = char:GetAttribute("MaxHealth") or char:GetAttribute("MaxHP")
            return hpAttr, (type(mh) == "number" and mh > 0) and mh or 100, hpAttr > 0, true
        end
        local hv = char:FindFirstChild("Health") or char:FindFirstChild("HP") or char:FindFirstChild("CurrentHealth") or char:FindFirstChild("CurHP")
        if hv and hv:IsA("ValueBase") and type(hv.Value) == "number" then
            local mhv = char:FindFirstChild("MaxHealth") or char:FindFirstChild("MaxHP")
            local mh = (mhv and mhv:IsA("ValueBase") and type(mhv.Value) == "number" and mhv.Value > 0) and mhv.Value or 100
            return hv.Value, mh, hv.Value > 0, true
        end
        local wsP = workspace:FindFirstChild("Players")
        local wsC = workspace:FindFirstChild("Characters")
        local pd = playersData[char]
        if (pd and pd._dummyNoHp) or Module.NoHumanoid or (wsP and char:IsDescendantOf(wsP)) or (wsC and char:IsDescendantOf(wsC)) then
            return 100, 100, true, false
        end
    end
    return 0, 100, false, false
end

function Module.getName(key, char)
    if typeof(key) == "Instance" and key:IsA("Player") then
        return key.DisplayName
    end
    if char then
        local attr = char:GetAttribute("DisplayName") or char:GetAttribute("PlayerName") or char:GetAttribute("Username")
        if type(attr) == "string" and attr ~= "" then return attr end
        local ov = char:FindFirstChild("Player")
        if ov and ov:IsA("ObjectValue") and ov.Value and ov.Value:IsA("Player") then
            return ov.Value.DisplayName
        end
        if char.Name ~= "Player" and char.Name ~= "soldier_model" and char.Name ~= "Model" then
            return char.Name
        end
        if char.Parent and char.Parent ~= workspace then
            return char.Parent.Name
        end
    end
    return "Player"
end

function Module.isEntryTeammate(key, char)
    if key == LP then return false end
    if typeof(key) == "Instance" and key:IsA("Player") then
        if isTeammate(key) then return true end
    end
    if char and char.Parent then
        local ov = char:FindFirstChild("Player")
        if ov and ov:IsA("ObjectValue") and ov.Value and ov.Value:IsA("Player") then
            return isTeammate(ov.Value)
        end
        local wsP = workspace:FindFirstChild("Players")
        local folder = char.Parent
        if wsP and folder ~= wsP and folder.Parent == wsP then
            local fn = string.lower(folder.Name)
            local myTeam = LP and LP.Team
            local myTN = myTeam and string.lower(myTeam.Name) or nil
            local myTC = LP and LP.TeamColor and string.lower(LP.TeamColor.Name) or nil
            local myTTC = myTeam and myTeam.TeamColor and string.lower(myTeam.TeamColor.Name) or nil
            if (myTN and fn == myTN) or (myTC and fn == myTC) or (myTTC and fn == myTTC) then
                return true
            end
            if myTN == "phantoms" then
                if fn == "bright blue" then return true elseif fn == "bright orange" then return false end
            elseif myTN == "ghosts" then
                if fn == "bright orange" then return true elseif fn == "bright blue" then return false end
            end
            local myCh = getChar(LP)
            if myCh and myCh.Parent == folder then return true end
        end
        local ta, tb = LP and LP:GetAttribute("Team"), char:GetAttribute("Team")
        if ta and tb and ta == tb then return true end
        if tb and LP and LP.Team and tostring(tb) == LP.Team.Name then return true end
    end
    return false
end

function Module.isEntryActive(key, parts)
    if typeof(key) == "Instance" and key:IsA("Player") then
        return key.Parent == Players
    end
    return parts ~= nil and parts.Character ~= nil and key == parts.Character and key.Parent ~= nil
end

Module._wlMap = Module._wlMap or {}
Module._wlStr = nil

function Module.rebuildWhitelist()
    local wl = cfg().Whitelist
    local raw = (wl and type(wl.NamesStr) == "string") and wl.NamesStr or ""
    if Module._wlStr == raw then return Module._wlMap end
    Module._wlStr = raw
    local map = {}
    for token in string.gmatch(raw, "[^,;|\r\n]+") do
        local trimmed = string.lower(token:match("^%s*(.-)%s*$") or "")
        if trimmed ~= "" then
            map[trimmed] = true
        end
    end
    Module._wlMap = map
    return map
end

function Module.isWhitelisted(key, char)
    local wl = cfg().Whitelist
    if not (wl and wl.Enabled ~= false) then return false end
    local map = Module.rebuildWhitelist()
    if next(map) == nil then return false end
    if typeof(key) == "Instance" and key:IsA("Player") then
        if map[string.lower(key.Name)] or map[string.lower(key.DisplayName)] then return true end
    end
    if char then
        local ov = char:FindFirstChild("Player")
        if ov and ov:IsA("ObjectValue") and ov.Value and ov.Value:IsA("Player") then
            if map[string.lower(ov.Value.Name)] or map[string.lower(ov.Value.DisplayName)] then return true end
        end
        if map[string.lower(char.Name)] then return true end
    end
    return false
end

function Module.setWhitelist(name, state)
    if type(name) ~= "string" then return end
    local clean = name:match("^%s*(.-)%s*$") or ""
    if clean == "" then return end
    local lc = string.lower(clean)
    local wl = cfg().Whitelist
    local raw = type(wl.NamesStr) == "string" and wl.NamesStr or ""
    local list, seen = {}, {}
    for token in string.gmatch(raw, "[^,;|\r\n]+") do
        local t = token:match("^%s*(.-)%s*$") or ""
        local tl = string.lower(t)
        if tl ~= "" and not seen[tl] then
            if tl ~= lc then
                seen[tl] = true
                table.insert(list, t)
            elseif state == true then
                seen[tl] = true
                table.insert(list, t)
            end
        end
    end
    if state == true and not seen[lc] then
        table.insert(list, clean)
    end
    wl.NamesStr = table.concat(list, ", ")
    Module._wlStr = nil
    Module.rebuildWhitelist()
    if Library and Library.Options and Library.Options.WlNamesInput and Library.Options.WlNamesInput.SetValue then
        pcall(function() Library.Options.WlNamesInput:SetValue(wl.NamesStr) end)
    end
end

function Module.toggleWhitelist(name)
    if type(name) ~= "string" or name == "" then return false end
    local map = Module.rebuildWhitelist()
    local newState = not (map[string.lower(name)] == true)
    Module.setWhitelist(name, newState)
    return newState
end

function Module.clearWhitelist()
    cfg().Whitelist.NamesStr = ""
    Module._wlStr = nil
    Module.rebuildWhitelist()
    if Library and Library.Options and Library.Options.WlNamesInput and Library.Options.WlNamesInput.SetValue then
        pcall(function() Library.Options.WlNamesInput:SetValue("") end)
    end
end

local function newPlayerData()
    return { parts = {}, visible = false, lastVis = 0, drawings = {}, highlight = nil, _lastHP = nil }
end

local function hideAll(pd)
    if not pd then return end
    local dr = pd.drawings
    if dr then
        for k in pairs(C.KEYCLS) do
            local t = dr[k]
            if t then for _, o in pairs(t) do o.Visible = false end end
        end
    end
    if pd.highlight and pd.highlight.Enabled then pd.highlight.Enabled = false end
end

local function hideESP(pd)
    if not pd then return end
    local dr = pd.drawings
    if dr then
        for k in pairs(C.KEYCLS) do
            if k ~= "radar" and k ~= "radarbg" and k ~= "radarlook" and k ~= "radarprio" then
                local t = dr[k]
                if t then for _, o in pairs(t) do o.Visible = false end end
            end
        end
    end
    if pd.highlight and pd.highlight.Enabled then pd.highlight.Enabled = false end
end

local function destroyAll(pd)
    if not pd then return end
    local dr = pd.drawings
    if dr then
        for k, cls in pairs(C.KEYCLS) do
            local t = dr[k]
            if t then
                for _, o in pairs(t) do poolPut(cls, o) end
                dr[k] = nil
            end
        end
    end
    if pd.highlight then safeDestroy(pd.highlight) pd.highlight = nil end
end

local function pick(char, ...)
    for i = 1, select("#", ...) do
        local name = select(i, ...)
        local p = char:FindFirstChild(name)
        if p then return p end
    end
    return nil
end

local function cacheParts(plr, char)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local body = char:FindFirstChild("Body")
    local parts = {
        _player = plr, Character = char,
        humanoid = hum,
        Head = Module.findHead(char),
        HumanoidRootPart = getRootPart(char),
        Torso = pick(char, "Torso", "UpperTorso", "Chest") or (body and pick(body, "Chest", "Torso", "UpperTorso")),
        LowerTorso = char:FindFirstChild("LowerTorso"),
        LeftArm = pick(char, "Left Arm", "LeftArm", "LeftUpperArm") or (body and pick(body, "LeftArm", "Left Arm")),
        LeftLowerArm = char:FindFirstChild("LeftLowerArm"),
        LeftHand = char:FindFirstChild("LeftHand"),
        RightArm = pick(char, "Right Arm", "RightArm", "RightUpperArm") or (body and pick(body, "RightArm", "Right Arm")),
        RightLowerArm = char:FindFirstChild("RightLowerArm"),
        RightHand = char:FindFirstChild("RightHand"),
        LeftLeg = pick(char, "Left Leg", "LeftLeg", "LeftUpperLeg") or (body and pick(body, "LeftLeg", "Left Leg")),
        LeftLowerLeg = char:FindFirstChild("LeftLowerLeg"),
        LeftFoot = char:FindFirstChild("LeftFoot"),
        RightLeg = pick(char, "Right Leg", "RightLeg", "RightUpperLeg") or (body and pick(body, "RightLeg", "Right Leg")),
        RightLowerLeg = char:FindFirstChild("RightLowerLeg"),
        RightFoot = char:FindFirstChild("RightFoot"),
    }
    local d = playersData[plr]
    if d then
        if d.highlight and (not d.parts or d.parts.Character ~= char) then
            safeDestroy(d.highlight)
            d.highlight = nil
        end
        d.parts = parts
        local hp, _, _, hasHP = Module.getHealth(char, hum)
        d._lastHP = hasHP and hp or nil
    else
        playersData[plr] = newPlayerData()
        playersData[plr].parts = parts
        local hp, _, _, hasHP = Module.getHealth(char, hum)
        playersData[plr]._lastHP = hasHP and hp or nil
    end
end

local function syncChams(plr, d, rd, allowCham)
    local char = d.parts and d.parts.Character
    if not char or not char.Parent then
        if d.highlight and d.highlight.Enabled then d.highlight.Enabled = false end
        return
    end
    local e = cfg().ESP
    if e.Enabled and e.Chams and allowCham ~= false then
        local isVis = (rd and rd.visible) or d.visible or false
        local isFriendCham = (rd and rd.whitelisted and e.ShowFriendESP ~= false)
        local fill = isFriendCham and (e.Colors.Friend or rgb(95, 215, 255)) or (isVis and e.Colors.ChamsVis or e.Colors.ChamsOcc)
        local outline = isFriendCham and fill:Lerp(WHITE, 0.52)
            or ((rd and rd.priority) and e.Colors.Priority:Lerp(WHITE, 0.55) or fill:Lerp(WHITE, 0.48))
        local tr = e.ChamsTransparency
        local otr = e.ChamsOutlineTransparency or 0
        local wantDepth = (e.ChamsDepthMode == "Только видимые") and Enum.HighlightDepthMode.Occluded or Enum.HighlightDepthMode.AlwaysOnTop
        if not d.highlight or d.highlight.Parent ~= char then
            if d.highlight then safeDestroy(d.highlight) end
            local hl = Instance.new("Highlight")
            hl.Name = HttpSvc:GenerateGUID(false)
            hl.DepthMode = wantDepth
            hl.Adornee = char
            hl.FillColor, hl.OutlineColor = fill, outline
            hl.FillTransparency = tr
            hl.OutlineTransparency = otr
            hl.Parent = char
            d.highlight = hl
        else
            if not d.highlight.Enabled then d.highlight.Enabled = true end
            if d.highlight.DepthMode ~= wantDepth then d.highlight.DepthMode = wantDepth end
            if d.highlight.FillColor ~= fill then d.highlight.FillColor = fill end
            if d.highlight.OutlineColor ~= outline then d.highlight.OutlineColor = outline end
            if d.highlight.FillTransparency ~= tr then d.highlight.FillTransparency = tr end
            if d.highlight.OutlineTransparency ~= otr then d.highlight.OutlineTransparency = otr end
        end
    elseif d.highlight and d.highlight.Enabled then
        d.highlight.Enabled = false
    end
end

local function setupPlayer(plr)
    if plr == LP then return end
    if playersData[plr] then destroyAll(playersData[plr]) end
    if connections[plr] then for _, c in pairs(connections[plr]) do safeDestroy(c) end end

    playersData[plr] = newPlayerData()
    connections[plr] = {}
    renderData[plr] = nil

    local function attachChar(char)
        local conns = connections[plr]
        local d = playersData[plr]
        if not conns or not d or isUnloaded then return end
        if conns.charDesc then safeDestroy(conns.charDesc); conns.charDesc = nil end
        if conns.charAnc then safeDestroy(conns.charAnc); conns.charAnc = nil end
        if d.highlight and (not char or d.highlight.Parent ~= char) then
            safeDestroy(d.highlight)
            d.highlight = nil
        end
        if not char then return end
        local function syncNow()
            if isUnloaded then return end
            local pd = playersData[plr]
            if not pd then return end
            local activeCh = (Module.CustomCharacter and getChar(plr)) or (char.Parent and char or nil)
            if activeCh and activeCh.Parent then
                cacheParts(plr, activeCh)
                pd._allHidden = false
                pd.lastVis = 0
                ticks.val = 0
                ticks.mod = 0
            end
        end
        if char.Parent then
            syncNow()
        else
            conns.charAnc = char.AncestryChanged:Connect(function(_, parent)
                if parent then
                    if conns.charAnc then safeDestroy(conns.charAnc); conns.charAnc = nil end
                    syncNow()
                end
            end)
        end
        local queued = false
        conns.charDesc = char.DescendantAdded:Connect(function(inst)
            if isUnloaded or not char.Parent then return end
            if inst:IsA("Humanoid") or inst:IsA("BasePart") then
                if not queued then
                    queued = true
                    task.defer(function()
                        queued = false
                        if not isUnloaded and char.Parent and playersData[plr] then
                            syncNow()
                        end
                    end)
                end
            end
        end)
    end

    connections[plr].added = plr.CharacterAdded:Connect(attachChar)
    connections[plr].appLoaded = plr.CharacterAppearanceLoaded:Connect(function(char)
        if isUnloaded or not char or not char.Parent then return end
        local d = playersData[plr]
        if d then
            if d.highlight then safeDestroy(d.highlight); d.highlight = nil end
            cacheParts(plr, Module.CustomCharacter and getChar(plr) or char)
            d._allHidden = false
            ticks.val = 0
        end
    end)
    connections[plr].charProp = plr:GetPropertyChangedSignal("Character"):Connect(function()
        if isUnloaded then return end
        local ch = plr.Character
        if ch then attachChar(ch) end
    end)
    connections[plr].teamProp = plr:GetPropertyChangedSignal("Team"):Connect(function()
        ticks.val = 0
    end)
    connections[plr].teamColProp = plr:GetPropertyChangedSignal("TeamColor"):Connect(function()
        ticks.val = 0
    end)
    connections[plr].neutralProp = plr:GetPropertyChangedSignal("Neutral"):Connect(function()
        ticks.val = 0
    end)

    connections[plr].removing = plr.CharacterRemoving:Connect(function()
        local conns = connections[plr]
        if conns then
            if conns.charDesc then safeDestroy(conns.charDesc); conns.charDesc = nil end
            if conns.charAnc then safeDestroy(conns.charAnc); conns.charAnc = nil end
        end
        local d = playersData[plr]
        if d then
            if d.highlight then safeDestroy(d.highlight) d.highlight = nil end
            d._lastHP = nil
            hideAll(d)
        end
        renderData[plr] = nil
    end)

    local ch0 = getChar(plr)
    if ch0 then attachChar(ch0) end
    ticks.val = 0
end

local BOT_FOLDER_NAMES = {
    npcs = true, npc = true, bots = true, bot = true,
    enemies = true, enemy = true, mobs = true, mob = true,
    zombies = true, zombie = true, dummies = true, dummy = true,
    targets = true, target = true, ai = true, units = true,
    guards = true, soldiers = true, bosses = true, monsters = true,
    bandits = true, criminals = true, raiders = true, live = true, living = true,
    hostiles = true, hostile = true, creatures = true, mutants = true,
    skeletons = true, goblins = true, slimes = true, thugs = true,
    villains = true, clones = true, waves = true, entities = true,
    activenpcs = true, spawnednpcs = true, spawnenemies = true,
}
local BOT_FOLDER_PATTERNS = {
    "npc", "bot", "enem", "mob", "zomb", "dumm", "boss", "bandit", "raider",
    "guard", "soldier", "monster", "hostil", "creature", "mutant", "skeleton",
    "goblin", "slime", "thug", "villain", "target", "ai_", "_ai", "wave",
}
local BAD_NPC_PARENTS = {
    ignore = true, dead = true, deadbody = true, deadbodies = true,
    corpses = true, corpse = true, ragdolls = true, ragdoll = true,
    debris = true, effects = true, lobby = true, shop = true,
    viewmodels = true, viewmodel = true, rayignore = true,
    cutscene = true, cutscenes = true, preview = true, previews = true,
    display = true, vehicles = true, cars = true, boats = true,
    aircraft = true, props = true, furniture = true, ui = true,
    camera = true, lighting = true, templates = true, storage = true,
    statues = true, mannequins = true,
    tools = true, tool = true, items = true, item = true,
    weapons = true, weapon = true, guns = true, equipment = true,
    loot = true, drops = true, drop = true, pickups = true, pickup = true,
    backpack = true, inventory = true, accessories = true, held = true,
    medkits = true, consumables = true, crates = true, chests = true,
}
local npcWatchSet = setmetatable({}, { __mode = "k" })
local npcCands = {}
local npcPoolSeeded = false

local function isBotFolderName(name)
    if type(name) ~= "string" or name == "" then return false end
    local ln = string.lower(name)
    if BOT_FOLDER_NAMES[ln] then return true end
    for i = 1, #BOT_FOLDER_PATTERNS do
        if string.find(ln, BOT_FOLDER_PATTERNS[i], 1, true) then
            return true
        end
    end
    return false
end

local function isItemOrAttachmentModel(m)
    if not m or typeof(m) ~= "Instance" then return true end
    return m:IsA("Tool") or m:IsA("HopperBin") or m:IsA("Accessory") or m:IsA("Accoutrement")
end

local function hasRealRigAnatomy(m)
    if not m or typeof(m) ~= "Instance" or not m:IsA("Model") or isItemOrAttachmentModel(m) then return false end
    if Players:GetPlayerFromCharacter(m) then return true end
    local cnt = 0
    for _, nm in ipairs({
        "Head", "Torso", "UpperTorso", "LowerTorso", "HumanoidRootPart", "Chest",
        "Left Arm", "Right Arm", "LeftUpperArm", "RightUpperArm",
        "Left Leg", "Right Leg", "LeftUpperLeg", "RightUpperLeg",
    }) do
        local ch = m:FindFirstChild(nm)
        if ch and ch:IsA("BasePart") then
            cnt += 1
            if cnt >= 2 then return true end
        end
    end
    if Module.RootPartName then
        local rp = m:FindFirstChild(Module.RootPartName)
        if rp and rp:IsA("BasePart") then
            cnt += 1
            if cnt >= 2 then return true end
        end
    end
    local body = m:FindFirstChild("Body")
    if body and (body:IsA("Model") or body:IsA("Folder")) then
        for _, nm in ipairs({ "Head", "Chest", "Torso", "UpperTorso", "LeftArm", "RightArm", "Left Arm", "Right Arm" }) do
            local ch = body:FindFirstChild(nm)
            if ch and ch:IsA("BasePart") then
                cnt += 1
                if cnt >= 2 then return true end
            end
        end
    end
    if m:FindFirstChildOfClass("Humanoid") and cnt >= 1 then
        return true
    end
    return false
end

-- Rejects held Tools, Accessories, Camera viewmodels, and sub-models nested inside player/NPC characters.
function Module.isInvalidRigModel(m)
    if not m or typeof(m) ~= "Instance" or not m.Parent or not m:IsA("Model") then return true end
    if isItemOrAttachmentModel(m) then return true end
    local cam = workspace.CurrentCamera
    if cam and (m == cam or m:IsDescendantOf(cam)) then return true end
    local myChar = LP and LP.Character
    if myChar and m ~= myChar and m:IsDescendantOf(myChar) then return true end
    local p = m.Parent
    for _ = 1, 10 do
        if not p or p == workspace then break end
        if p:IsA("Tool") or p:IsA("HopperBin") or p:IsA("Accessory") or p:IsA("Accoutrement")
            or p:IsA("Backpack") or p:IsA("Camera") or p:IsA("StarterPack")
            or p:IsA("StarterGui") or p:IsA("ReplicatedStorage") then
            return true
        end
        if myChar and p == myChar then return true end
        if p:IsA("Model") then
            if Players:GetPlayerFromCharacter(p) or p:FindFirstChildOfClass("Humanoid")
                or playersData[p] ~= nil or hasRealRigAnatomy(p) then
                return true
            end
        end
        p = p.Parent
    end
    return false
end

-- Walks up from a BasePart to its owning character Model, skipping Tools/Accessories/sub-models.
function Module.resolveRigModel(inst)
    if not inst or typeof(inst) ~= "Instance" then return nil end
    local cur = inst:IsA("Model") and inst or inst:FindFirstAncestorOfClass("Model")
    local best = nil
    for _ = 1, 8 do
        if not cur or cur == workspace then break end
        if not isItemOrAttachmentModel(cur) then
            if Players:GetPlayerFromCharacter(cur) or cur:FindFirstChildOfClass("Humanoid") then
                if not Module.isInvalidRigModel(cur) and hasRealRigAnatomy(cur) then
                    return cur
                end
            end
            if not best then best = cur end
        end
        cur = cur.Parent and cur.Parent:FindFirstAncestorOfClass("Model") or nil
    end
    if best and not Module.isInvalidRigModel(best) and hasRealRigAnatomy(best) then return best end
    return nil
end

local function hasBadNpcAncestor(m)
    if Module.isInvalidRigModel(m) then return true end
    local p = m and m.Parent
    for _ = 1, 4 do
        if not p or p == workspace then return false end
        local ln = string.lower(p.Name)
        if BAD_NPC_PARENTS[ln] then return true end
        p = p.Parent
    end
    return false
end

function Module.isValidTargetRig(m)
    if not m or typeof(m) ~= "Instance" or not m.Parent or not m:IsA("Model") then return false end
    if Players:GetPlayerFromCharacter(m) then return not Module.isInvalidRigModel(m) end
    if hasBadNpcAncestor(m) then return false end
    return hasRealRigAnatomy(m)
end

local function hasNpcAttr(m)
    return m:GetAttribute("IsNPC") == true
        or m:GetAttribute("IsBot") == true
        or m:GetAttribute("NPC") == true
        or m:GetAttribute("Bot") == true
        or m:GetAttribute("Enemy") == true
        or type(m:GetAttribute("Health")) == "number"
        or type(m:GetAttribute("HP")) == "number"
        or type(m:GetAttribute("CurrentHealth")) == "number"
        or type(m:GetAttribute("CurHP")) == "number"
end

local function isDummyRigModel(m)
    if not m or not m.Parent or Module.isInvalidRigModel(m) then return false end
    local hasBody = (m:FindFirstChild("Head") or m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso") or m:FindFirstChild("HumanoidRootPart")) ~= nil
    if not hasBody then return false end
    if not hasRealRigAnatomy(m) then return false end
    if m:FindFirstChildWhichIsA("VehicleSeat", true) then return false end
    if hasNpcAttr(m) then return true end
    if isBotFolderName(m.Parent.Name) then return true end
    local gp = m.Parent.Parent
    if gp and gp ~= workspace and isBotFolderName(gp.Name) then return true end
    local mn = string.lower(m.Name)
    if mn:find("dummy", 1, true) or mn:find("zombie", 1, true) or mn:find("npc", 1, true) or mn:find("bot", 1, true) then
        local bodyCount = 0
        for _, nm in ipairs({ "Head", "Torso", "UpperTorso", "LowerTorso", "HumanoidRootPart", "Left Arm", "Right Arm", "LeftUpperArm", "RightUpperArm" }) do
            if m:FindFirstChild(nm) then bodyCount += 1 end
        end
        if bodyCount >= 3 then return true end
    end
    return false
end

local function trackNpcDescendant(inst)
    if not inst or not inst.Parent then return end
    local p = inst.Parent
    if inst:IsA("Humanoid") then
        local m = Module.resolveRigModel(inst) or inst:FindFirstAncestorOfClass("Model")
        if m and m ~= workspace and not hasBadNpcAncestor(m) then npcWatchSet[m] = true end
    elseif inst:IsA("BasePart") and (inst.Name == "Head" or inst.Name == "HumanoidRootPart" or inst.Name == "Torso" or inst.Name == "UpperTorso") then
        if p:IsA("Model") and not hasBadNpcAncestor(p) and (p:FindFirstChildOfClass("Humanoid") or hasNpcAttr(p) or isBotFolderName(p.Parent and p.Parent.Name)) then
            npcWatchSet[p] = true
        end
    elseif inst:IsA("AnimationController") then
        if p:IsA("Model") and not hasBadNpcAncestor(p) and hasRealRigAnatomy(p) and (isBotFolderName(p.Parent and p.Parent.Name) or hasNpcAttr(p)
            or (p:FindFirstChild("Head") and (p:FindFirstChild("Torso") or p:FindFirstChild("UpperTorso") or p:FindFirstChild("HumanoidRootPart")))) then
            npcWatchSet[p] = true
        end
    elseif inst:IsA("Model") then
        if not hasBadNpcAncestor(inst) and (isBotFolderName(p.Name)
            or (p.Parent and p.Parent ~= workspace and isBotFolderName(p.Parent.Name))
            or hasNpcAttr(inst)) then
            npcWatchSet[inst] = true
        end
    elseif (inst:IsA("NumberValue") or inst:IsA("IntValue"))
        and (inst.Name == "Health" or inst.Name == "HP" or inst.Name == "CurrentHealth" or inst.Name == "CurHP" or inst.Name == "MaxHealth" or inst.Name == "MaxHP") then
        if p:IsA("Model") and not hasBadNpcAncestor(p) and hasRealRigAnatomy(p) then npcWatchSet[p] = true end
    end
end

local function ensureNpcPool()
    if not Conns.npcPool then
        Conns.npcPool = workspace.DescendantAdded:Connect(trackNpcDescendant)
    end
    if not npcPoolSeeded then
        npcPoolSeeded = true
        for _, inst in ipairs(workspace:GetDescendants()) do
            trackNpcDescendant(inst)
        end
        pcall(function()
            local cs = game:GetService("CollectionService")
            for _, tag in ipairs({ "NPC", "Bot", "Enemy", "Mob", "Zombie", "Dummy", "Boss", "Hostile" }) do
                for _, obj in ipairs(cs:GetTagged(tag)) do
                    if obj:IsA("Model") and obj:IsDescendantOf(workspace) then
                        npcWatchSet[obj] = true
                    end
                end
            end
        end)
    end
end

local function sortNpcByDist(a, b) return a.d < b.d end

local function refreshModuleChars()
    local now = clock()
    if ticks.mod ~= 0 and now - ticks.mod < 0.25 then return end
    ticks.mod = now

    local claimed, activeRigs = {}, {}
    local myCh = LP and getChar(LP)
    if myCh then claimed[myCh] = true end
    if LP and LP.Character then claimed[LP.Character] = true end

    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local d = playersData[plr]
            if not d then
                setupPlayer(plr)
                d = playersData[plr]
            end
            local ch = getChar(plr)
            if ch then
                claimed[ch] = true
                local pts = d and d.parts
                local needBasic = (not pts or pts.Character ~= ch or not isPartValid(pts.Head) or not isPartValid(pts.HumanoidRootPart))
                local needStream = (not needBasic) and ((now - (d._lastRecache or 0)) >= 0.30) and (
                    not (pts.humanoid and pts.humanoid.Parent)
                    or (pts.Head == pts.HumanoidRootPart and ch:FindFirstChild("Head") ~= nil)
                    or (not isPartValid(pts.Torso) and (ch:FindFirstChild("Torso") or ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Chest")))
                )
                if needBasic or needStream then
                    d._lastRecache = now
                    cacheParts(plr, ch)
                    ticks.val = 0
                end
            end
        end
    end

    local function considerWorldRig(m, isNpc, allowDummy)
        if not m:IsA("Model") or claimed[m] or m == (LP and LP.Character) then return false end
        if not Module.isValidTargetRig(m) then return false end
        local uid = m:GetAttribute("UserId")
        if uid and LP and uid == LP.UserId then return false end
        if isNpc and (Players:GetPlayerFromCharacter(m) or m:FindFirstChildWhichIsA("VehicleSeat", true)) then return false end
        local hd, rt = Module.findHead(m), getRootPart(m)
        if not (isPartValid(hd) and isPartValid(rt)) then return false end
        local dummyNoHp = false
        if isNpc then
            local _, _, aliveNpc, knownHp = Module.getHealth(m, nil)
            if knownHp then
                if not aliveNpc then return false end
            elseif allowDummy or isDummyRigModel(m) then
                dummyNoHp = true
            else
                return false
            end
        elseif Module.isEntryTeammate(m, m) and (partPos(hd) - cameraPos).Magnitude < 2.2 and not cfg().ThirdPerson.Enabled then
            return true
        end
        activeRigs[m] = true
        claimed[m] = true
        local d = playersData[m]
        if not d or not d.parts or d.parts.Character ~= m or not isPartValid(d.parts.Head) or not isPartValid(d.parts.HumanoidRootPart)
            or ((not dummyNoHp) and not (d.parts.humanoid and d.parts.humanoid.Parent) and (now - (d._lastRecache or 0)) >= 0.35) then
            cacheParts(m, m)
            d = playersData[m]
            if d then
                d._lastRecache = now
                if isNpc then d._isNPC = true end
                d._dummyNoHp = dummyNoHp or nil
            end
            ticks.val = 0
        elseif isNpc and d then
            d._isNPC = true
            d._dummyNoHp = dummyNoHp or nil
        end
        return true
    end

    for _, folderName in ipairs({ "Players", "Characters", "Entities" }) do
        local wsF = workspace:FindFirstChild(folderName)
        if wsF then
            for _, child in ipairs(wsF:GetChildren()) do
                local handled = child:IsA("Model") and considerWorldRig(child, false)
                local skipNested = child:IsA("Model") and (
                    claimed[child] or child == (LP and LP.Character)
                    or Players:GetPlayerFromCharacter(child) ~= nil
                    or child:FindFirstChildOfClass("Humanoid") ~= nil
                )
                if (not handled) and (not skipNested) and (child:IsA("Folder") or child:IsA("Model")) then
                    local ln = string.lower(child.Name)
                    if not BAD_NPC_PARENTS[ln] then
                        for _, m in ipairs(child:GetChildren()) do
                            if m:IsA("Model") then considerWorldRig(m, false) end
                        end
                    end
                end
            end
        end
    end

    local rootCfg = cfg()
    local e = rootCfg.ESP
    local aimCfg = rootCfg.Aimbot
    local radarCfg = rootCfg.Radar
    local wantEspBots = (e and e.ShowNPCs == true and (e.Enabled or (radarCfg and radarCfg.Enabled))) == true
    local wantAimBots = (aimCfg and aimCfg.Enabled == true and aimCfg.TargetBots == true) == true
    local wantSilentBots = (aimCfg and aimCfg.SilentAim == true and aimCfg.SilentTargetBots == true) == true
    local wantTrigBots = (aimCfg and aimCfg.TriggerEnabled == true) == true
    local wantBots = wantEspBots or wantAimBots or wantSilentBots or wantTrigBots

    if wantBots then
        ensureNpcPool()
        if now - (ticks.npc or 0) >= 0.45 then
            ticks.npc = now
            tclear(npcCands)
            local cam = workspace.CurrentCamera
            for m in pairs(npcWatchSet) do
                if (not m) or (not m.Parent) or (not m:IsDescendantOf(workspace))
                    or hasBadNpcAncestor(m) or not hasRealRigAnatomy(m) then
                    npcWatchSet[m] = nil
                elseif (not claimed[m]) and m ~= myCh and m ~= (LP and LP.Character)
                    and not Players:GetPlayerFromCharacter(m)
                    and not m:FindFirstChildWhichIsA("VehicleSeat", true) then
                    local ov = m:FindFirstChild("Player")
                    local uid = m:GetAttribute("UserId")
                    if not (ov and ov:IsA("ObjectValue") and ov.Value and ov.Value:IsA("Player"))
                        and not (uid and LP and uid == LP.UserId) then
                        local hum = m:FindFirstChildOfClass("Humanoid") or m:FindFirstChildWhichIsA("Humanoid", true)
                        local _, _, aliveNpc, knownHp = Module.getHealth(m, hum)
                        local isDum = (not knownHp) and isDummyRigModel(m)
                        if (knownHp and aliveNpc) or isDum then
                            local rt = getRootPart(m) or Module.findHead(m)
                            if isPartValid(rt) then
                                npcCands[#npcCands + 1] = {
                                    m = m,
                                    d = (partPos(rt) - cameraPos).Magnitude,
                                    dum = isDum,
                                }
                            end
                        end
                    end
                end
            end
            local eNpc = cfg().ESP
            local npcLim = (eNpc and eNpc.UnlimitedDistance) and 150 or 50
            if #npcCands > npcLim then
                table.sort(npcCands, sortNpcByDist)
            end
            local maxN = min(npcLim, #npcCands)
            for idx = 1, maxN do
                considerWorldRig(npcCands[idx].m, true, npcCands[idx].dum)
            end
        else
            for k, d in pairs(playersData) do
                if d._isNPC and typeof(k) == "Instance" and k:IsA("Model") and k.Parent and not claimed[k]
                    and not hasBadNpcAncestor(k) and hasRealRigAnatomy(k) then
                    local _, _, aliveNpc = Module.getHealth(k, d.parts and d.parts.humanoid)
                    if aliveNpc or d._dummyNoHp then
                        activeRigs[k] = true
                        claimed[k] = true
                    end
                end
            end
        end
    end

    for k, d in pairs(playersData) do
        if typeof(k) == "Instance" and not k:IsA("Player") and not activeRigs[k] then
            destroyAll(d)
            playersData[k] = nil
            renderData[k] = nil
        end
    end
end

local softIgnore, lastSoftClear, lastSoftPrune = {}, 0, 0

local function pruneSoftIgnore()
    for i = #softIgnore, 1, -1 do
        local inst = softIgnore[i]
        if not inst or not inst.Parent or (inst.Transparency < 0.35) then
            table.remove(softIgnore, i)
        end
    end
end

local function buildVisIgnore()
    table.clear(visIgnore)
    local cam = workspace.CurrentCamera
    if cam then visIgnore[#visIgnore + 1] = cam end
    if LP.Character then visIgnore[#visIgnore + 1] = LP.Character end
    local myCustom = LP and getChar(LP)
    if myCustom and myCustom ~= LP.Character then visIgnore[#visIgnore + 1] = myCustom end
    for _, ignName in ipairs({ "Ignore", "Effects", "Debris", "RayIgnore" }) do
        local ign = workspace:FindFirstChild(ignName)
        if ign then visIgnore[#visIgnore + 1] = ign end
    end
    for i = 1, #softIgnore do visIgnore[#visIgnore + 1] = softIgnore[i] end
    visParams.FilterDescendantsInstances = visIgnore
end

local function castVisible(origin, delta, part)
    local smart = cfg().ESP.SmartVisCheck
    local now = clock()
    if now - lastSoftClear > 5 then
        table.clear(softIgnore)
        lastSoftClear = now
        lastSoftPrune = now
    elseif #softIgnore > 0 and now - lastSoftPrune >= 0.2 then
        lastSoftPrune = now
        pruneSoftIgnore()
    end
    buildVisIgnore()
    local totalLen = delta.Magnitude
    if totalLen < 0.001 then return true end
    local unitDir = delta / totalLen
    local traveled = 0
    while traveled < totalLen do
        local segLen = min(14000, totalLen - traveled)
        local segOrigin = origin + unitDir * traveled
        local segDelta = unitDir * segLen
        local segClear = false
        for _ = 1, (smart and 6 or 1) do
            local res = rawRay(segOrigin, segDelta, visParams)
            if not res then
                segClear = true
                break
            end
            local hit = res.Instance
            if hit:IsDescendantOf(part.Parent) then return true end
            if not smart or hit:IsA("Terrain") then return false end
            if hit.Transparency >= 0.85 or (hit.Transparency >= 0.35 and (hit.Material == Enum.Material.Glass or not hit.CanCollide)) then
                if #softIgnore < 64 then softIgnore[#softIgnore + 1] = hit end
                visIgnore[#visIgnore + 1] = hit
                visParams.FilterDescendantsInstances = visIgnore
            else
                return false
            end
        end
        if not segClear then
            local res = rawRay(segOrigin, segDelta, visParams)
            if res then
                if res.Instance:IsDescendantOf(part.Parent) then return true end
                return false
            end
        end
        traveled += segLen
    end
    return true
end

local function isVisibleCached(d, part)
    if not d then return false end
    local now = clock()
    if now - d.lastVis < C.VIS_INTERVAL then return d.visible end
    d.lastVis = now
    if not isPartValid(part) then d.visible = false return false end

    local delta = part.Position - cameraPos
    local mag = delta.Magnitude
    if mag < 0.001 then d.visible = true return true end
    if mag > 250000 then d.visible = false return false end

    d.visible = castVisible(cameraPos, delta, part)
    return d.visible
end

local function threatScore(plr, parts, d)
    if not d or not parts then return -1000 end
    local hp, maxHp, alive = Module.getHealth(parts.Character, parts.humanoid)
    if not alive then return -1000 end
    local head = isPartValid(parts.Head) and parts.Head or parts.HumanoidRootPart
    if not isPartValid(head) then return -1000 end

    local myRoot = getRootPart(getChar(LP) or LP.Character)
    local myPos = myRoot and myRoot.Position or cameraPos
    local dist = (myPos - head.Position).Magnitude
    local vis = isVisibleCached(d, head) and 1 or 0
    local look = 0
    if myRoot then
        local toMe = myRoot.Position - head.Position
        if toMe.Magnitude > 0.001 then
            look = (head.CFrame.LookVector:Dot(toMe.Unit) + 1) / 2
        end
    end

    local e = cfg().ESP
    local normDist = e.UnlimitedDistance and 50000 or math.max(e.MaxDistance, 1)
    local w = cfg().ThreatWeights
    return vis * w.Visibility
        + look * w.LookAtMe
        + (1 - clamp(dist / normDist, 0, 1)) * w.Distance
        + (1 - hp / math.max(maxHp, 1)) * w.Health
end

local function boxColor(rd)
    local e = cfg().ESP
    if e.Enabled and rd.whitelisted and e.ShowFriendESP ~= false then return e.Colors.Friend or rgb(95, 215, 255) end
    if e.Enabled and rd.priority then return e.Colors.Priority end
    if e.Rainbow then return rainbow end
    if e.TeamColors and rd.teamColor then return rd.teamColor end
    if e.Enabled and e.VisibleCheck then return rd.visible and e.Colors.Visible or e.Colors.Occluded end
    return rd.team and e.Colors.Ally or e.Colors.Enemy
end

local DYN_NAMES = { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg",
    "LeftHand", "RightHand", "LeftFoot", "RightFoot" }

