local Obj, updateObjects, destroyObjects = (function()
local state = {
    list = {}, custom = {}, draws = {}, last = 0, scanning = false,
    tpIndex = 0, lastReturnCF = nil,
    catalog = {}, catalogLast = 0, catalogScanning = false,
    hovered = nil, hoveredPart = nil, hoveredDist = 0,
}
local onCatalogReady = nil
local pickHighlight, pickTextDraw, pickDotDraw = nil, nil, nil
local pickRayParams = RaycastParams.new()
pickRayParams.FilterType = Enum.RaycastFilterType.Exclude
pickRayParams.IgnoreWater = true
local pickFilterCache, pickFilterTick = {}, 0

local GENERIC_PART_NAMES = {
    part = true, meshpart = true, unionoperation = true, wedgepart = true,
    cornerwedgepart = true, trusspart = true, spawnlocation = true, baseplate = true,
    seat = true, vehicleseat = true, hitbox = true, collider = true,
}

local function resolvePart(inst)
    if typeof(inst) ~= "Instance" then return nil end
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Model") then
        return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
    end
    return nil
end

local function isPlayerPart(inst)
    for plr, d in pairs(playersData) do
        local ch = (d.parts and d.parts.Character) or getChar(plr)
        if ch and (inst == ch or inst:IsDescendantOf(ch)) then return true end
    end
    local lc = getChar(LP) or LP.Character
    return lc ~= nil and (inst == lc or inst:IsDescendantOf(lc))
end

local function hasMatchedAncestor(inst, matched)
    local p = inst.Parent
    while p and p ~= workspace do
        if matched[p] then return true end
        p = p.Parent
    end
    return false
end

local function sortObjDist(a, b) return a.dist < b.dist end
local function sortCatalog(a, b)
    if a.isModel ~= b.isModel then return a.isModel end
    if a.count ~= b.count then return a.count > b.count end
    return #a.name < #b.name
end

local function parseObjFilter(raw)
    local inc, exc = {}, {}
    for token in string.gmatch(string.lower(raw or ""), "[^,;]+") do
        local t = token:match("^%s*(.-)%s*$")
        if t and t ~= "" then
            local first = t:sub(1, 1)
            if (first == "-" or first == "!") and #t > 1 then
                local ex = t:sub(2):match("^%s*(.-)%s*$")
                if ex and ex ~= "" then exc[#exc + 1] = ex end
            elseif first ~= "-" and first ~= "!" then
                inc[#inc + 1] = t
            end
        end
    end
    return inc, exc
end

local function matchesObjFilter(nameLower, inc, exc)
    local ok = false
    for k = 1, #inc do
        if string.find(nameLower, inc[k], 1, true) then ok = true break end
    end
    if not ok then return false end
    for k = 1, #exc do
        if string.find(nameLower, exc[k], 1, true) then return false end
    end
    return true
end

local function checkTokenState(raw, nameLower)
    local hasInc, hasExc = false, false
    for token in string.gmatch(string.lower(raw or ""), "[^,;]+") do
        local t = token:match("^%s*(.-)%s*$")
        if t and t ~= "" then
            local first = t:sub(1, 1)
            if (first == "-" or first == "!") and #t > 1 then
                local ex = t:sub(2):match("^%s*(.-)%s*$")
                if ex == nameLower then hasExc = true end
            elseif t == nameLower then
                hasInc = true
            end
        end
    end
    return hasInc, hasExc
end

local function toggleFilterToken(name, isExclude)
    local raw = (cfg().Objects and cfg().Objects.Filter) or ""
    local nameLow = string.lower((name or ""):match("^%s*(.-)%s*$") or "")
    if nameLow == "" then return raw, "none" end
    local out = {}
    local foundSame = false
    for token in string.gmatch(raw, "[^,;]+") do
        local t = token:match("^%s*(.-)%s*$")
        if t and t ~= "" then
            local first = t:sub(1, 1)
            local isEx = (first == "-" or first == "!")
            local body = isEx and (t:sub(2):match("^%s*(.-)%s*$") or "") or t
            local bLow = string.lower(body)
            if bLow == nameLow then
                if (isExclude and isEx) or ((not isExclude) and (not isEx)) then
                    foundSame = true
                end
            else
                out[#out + 1] = t
            end
        end
    end
    local action
    if foundSame then
        action = isExclude and "unexcluded" or "removed"
    else
        out[#out + 1] = isExclude and ("-" .. name) or name
        action = isExclude and "excluded" or "added"
    end
    return table.concat(out, ", "), action
end

local function buildCatalog(force, notifyDone)
    if state.catalogScanning then return end
    if (not force) and #state.catalog > 0 and (clock() - state.catalogLast < 12) then return end
    state.catalogScanning = true
    local byLow, list, totalTypes = {}, {}, 0
    local cam = workspace.CurrentCamera
    local terr = workspace.Terrain
    pcall(function()
        for i, inst in ipairs(workspace:GetDescendants()) do
            if i % 4000 == 0 then
                task.wait()
                if isUnloaded then error("unloaded") end
            end
            if (inst:IsA("Model") or inst:IsA("BasePart"))
                and inst ~= cam and inst ~= terr
                and (not cam or not inst:IsDescendantOf(cam))
                and inst.Name:sub(1, 7) ~= "Glupost"
                and not isPlayerPart(inst) then
                local nm = inst.Name
                if nm and nm ~= "" and #nm <= 64 then
                    local low = string.lower(nm)
                    local entry = byLow[low]
                    if entry then
                        entry.count += 1
                        if inst:IsA("Model") then entry.isModel = true end
                    elseif totalTypes < 2500 then
                        totalTypes += 1
                        entry = { name = nm, low = low, count = 1, isModel = inst:IsA("Model") }
                        byLow[low] = entry
                        list[totalTypes] = entry
                    end
                end
            end
        end
    end)
    if not isUnloaded then
        table.sort(list, sortCatalog)
        state.catalog = list
        state.catalogLast = clock()
    end
    state.catalogScanning = false
    if onCatalogReady and not isUnloaded then
        pcall(onCatalogReady, #list)
    end
    if notifyDone and not isUnloaded and Library and Library.Notify then
        pcall(function()
            Library:Notify({ Title = "Подсказки Object ESP", Description = string.format("Найдено уникальных объектов: %d", #list), Time = 2.5 })
        end)
    end
end

local function getSuggestions(fullText)
    local raw = tostring(fullText or "")
    local prefixKeep, tail = raw:match("^(.*[,;]%s*)(.-)$")
    if not prefixKeep then prefixKeep, tail = "", raw end
    local neg = ""
    local clean = tail:match("^%s*(.-)%s*$") or ""
    local first = clean:sub(1, 1)
    if first == "-" or first == "!" then
        neg = "-"
        clean = clean:sub(2):match("^%s*(.-)%s*$") or ""
    end
    local cleanLow = string.lower(clean)

    if (#state.catalog == 0 or (clock() - state.catalogLast >= 18)) and not state.catalogScanning then
        task.spawn(buildCatalog, false, false)
    end

    local scored = {}
    local qLen = #cleanLow
    for i = 1, #state.catalog do
        local item = state.catalog[i]
        if qLen == 0 then
            if not GENERIC_PART_NAMES[item.low] then
                local sc = (item.isModel and 100000 or 0) + math.min(item.count, 50000)
                scored[#scored + 1] = { item = item, score = sc }
            end
        else
            local pos = string.find(item.low, cleanLow, 1, true)
            if pos then
                local sc
                if pos == 1 then
                    sc = 1000000 + (item.isModel and 50000 or 0) + math.min(item.count, 5000) - #item.name
                else
                    sc = (item.isModel and 50000 or 0) + math.min(item.count, 5000) - pos * 100 - #item.name
                end
                scored[#scored + 1] = { item = item, score = sc }
            end
        end
    end
    if qLen == 0 and #scored == 0 then
        for i = 1, math.min(10, #state.catalog) do
            local item = state.catalog[i]
            scored[#scored + 1] = { item = item, score = item.count }
        end
    end
    table.sort(scored, function(a, b) return a.score > b.score end)

    local items = {}
    for i = 1, math.min(10, #scored) do
        local it = scored[i].item
        items[i] = {
            name = it.name,
            count = it.count,
            isModel = it.isModel,
            kind = it.isModel and "Model" or "Part",
            insertText = prefixKeep .. neg .. it.name,
        }
    end
    return {
        items = items,
        scanning = state.catalogScanning,
        totalCatalog = #state.catalog,
        query = clean,
    }
end

local function scanObjects()
    if state.scanning then return end
    state.scanning = true
    local inc, exc = parseObjFilter(cfg().Objects.Filter)
    local found, matched, n = {}, {}, 0
    local cam = workspace.CurrentCamera
    local O = cfg().Objects
    local scanCap = O.UnlimitedDistance and 30000 or 12000
    local keepCap = O.UnlimitedDistance and 2000 or 500
    if #inc > 0 then
        pcall(function()
            for i, inst in ipairs(workspace:GetDescendants()) do
                if i % 4000 == 0 then
                    task.wait()
                    if isUnloaded then error("unloaded") end
                end
                if (inst:IsA("BasePart") or inst:IsA("Model"))
                    and inst ~= cam and (not cam or not inst:IsDescendantOf(cam))
                    and inst.Name:sub(1, 7) ~= "Glupost"
                    and not hasMatchedAncestor(inst, matched)
                    and matchesObjFilter(string.lower(inst.Name), inc, exc)
                    and not isPlayerPart(inst) then
                    matched[inst] = true
                    local part = resolvePart(inst)
                    if part then
                        n += 1
                        found[n] = { part = part, text = inst.Name, dist = (part.Position - cameraPos).Magnitude }
                        if n >= scanCap then break end
                    end
                end
            end
        end)
        table.sort(found, sortObjDist)
        for i = #found, keepCap + 1, -1 do found[i] = nil end
    end
    if not isUnloaded then
        state.list = found
        state.last = clock()
    end
    state.scanning = false
end

local function getCharRoot()
    local char = (LP and LP.Character) or getChar(LP)
    if not char or not char.Parent then return nil, nil, nil end
    local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Torso") or char:FindFirstChild("UpperTorso")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hrp or (hum and hum.Health <= 0) then return nil, nil, nil end
    return char, hrp, hum
end

local function getOrderedTargets(forceScan)
    local _, hrp = getCharRoot()
    local origin = (hrp and hrp.Position) or cameraPos
    local O = cfg().Objects
    local maxDist = O.UnlimitedDistance and math.huge or O.MaxDistance
    if forceScan and #state.list == 0 and next(state.custom) == nil and (O.Filter or "") ~= "" and not state.scanning then
        scanObjects()
    end
    local out, seen = {}, {}
    for inst, it in pairs(state.custom) do
        if it.part and it.part.Parent and not seen[it.part] then
            seen[it.part] = true
            local d = (partPos(it.part) - origin).Magnitude
            if d <= maxDist then
                out[#out + 1] = { part = it.part, text = it.text, dist = d }
            end
        else
            state.custom[inst] = nil
        end
    end
    for i = 1, #state.list do
        local it = state.list[i]
        if it.part and it.part.Parent and not seen[it.part] then
            seen[it.part] = true
            local d = (partPos(it.part) - origin).Magnitude
            if d <= maxDist then
                out[#out + 1] = { part = it.part, text = it.text, dist = d }
            end
        end
    end
    table.sort(out, sortObjDist)
    return out
end

local function notifyObj(title, desc)
    if Library and Library.Notify then
        pcall(function() Library:Notify({ Title = title, Description = desc, Time = 2.5 }) end)
    end
end

local activeTP = {
    active = false, targetPart = nil, targetPos = nil,
    label = "", idx = 0, total = 0,
    isBack = false, backCF = nil,
    noclipSaved = {}, didPlatformStand = false,
}
local tpFlightDraw = nil

local function stopFly(reason)
    if next(activeTP.noclipSaved) ~= nil then
        for p, orig in pairs(activeTP.noclipSaved) do
            if p and p.Parent then
                pcall(function() p.CanCollide = orig end)
            end
        end
        table.clear(activeTP.noclipSaved)
    end
    local _, hrp, hum = getCharRoot()
    if activeTP.didPlatformStand and hum then
        pcall(function() hum.PlatformStand = false end)
    end
    activeTP.didPlatformStand = false
    if activeTP.active and hrp then
        pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    activeTP.active = false
    activeTP.targetPart = nil
    activeTP.targetPos = nil
    activeTP.backCF = nil
    if tpFlightDraw then tpFlightDraw.Visible = false end
    if reason and reason ~= "" then
        notifyObj("Object ESP TP", reason)
    end
end

local function computeDestPos(targetPart, fallbackPos)
    local O = cfg().Objects
    local extraY = math.clamp(tonumber(O and O.TPHeight) or 3.5, 0, 25)
    if targetPart and targetPart.Parent then
        local p = partPos(targetPart)
        local halfY = (targetPart.Size and targetPart.Size.Y or 2) * 0.5
        return p + Vector3.new(0, math.clamp(halfY + extraY, extraY, 28), 0)
    end
    return fallbackPos
end

local function startTP(destPos, targetPart, label, idx, total, isBack, backCF)
    local _, hrp = getCharRoot()
    if not hrp then notifyObj("Object ESP TP", "Персонаж не найден или мёртв.") return false end
    if not isBack and not activeTP.active then
        state.lastReturnCF = hrp.CFrame
    end
    local O = cfg().Objects
    local mode = (O and O.TPMode) or "Полёт (CFrame)"
    if mode == "Мгновенный (Instant)" then
        stopFly()
        pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
        local targetCF = (isBack and backCF) or (CFrame.new(destPos) * (hrp.CFrame - hrp.CFrame.Position))
        hrp.CFrame = targetCF
        local dist = (destPos - hrp.Position).Magnitude
        if isBack then
            notifyObj("Object ESP TP", "Возврат на исходную позицию.")
        else
            notifyObj("Object ESP TP", string.format("[%d/%d] %s (%d st)", idx, total, label, math.floor(dist)))
        end
        return true
    end

    if activeTP.active then
        stopFly()
    end
    activeTP.active = true
    activeTP.targetPart = targetPart
    activeTP.targetPos = destPos
    activeTP.label = label
    activeTP.idx = idx
    activeTP.total = total
    activeTP.isBack = isBack == true
    activeTP.backCF = backCF

    local dist = (destPos - hrp.Position).Magnitude
    local spd = math.clamp(tonumber(O and O.TPSpeed) or 80, 5, 1000)
    if isBack then
        notifyObj("Object ESP TP", string.format("Полёт обратно (%d st, %d st/s)", math.floor(dist), math.floor(spd)))
    else
        notifyObj("Object ESP TP", string.format("Полёт [%d/%d] %s (%d st, %d st/s)", idx, total, label, math.floor(dist), math.floor(spd)))
    end
    return true
end

local function stepTPFlight(dt, O)
    if not activeTP.active then return end
    local char, hrp, hum = getCharRoot()
    if not char or not hrp then
        stopFly()
        return
    end
    local stepDt = math.clamp(tonumber(dt) or 0.016, 0.001, 0.08)
    local dest = activeTP.isBack and activeTP.targetPos or computeDestPos(activeTP.targetPart, activeTP.targetPos)
    if not dest then
        stopFly("Цель исчезла.")
        return
    end
    activeTP.targetPos = dest

    if O.TPNoClip ~= false then
        for _, desc in ipairs(char:GetDescendants()) do
            if desc:IsA("BasePart") then
                if activeTP.noclipSaved[desc] == nil then
                    activeTP.noclipSaved[desc] = desc.CanCollide
                end
                if desc.CanCollide then
                    desc.CanCollide = false
                end
            end
        end
    end

    local delta = dest - hrp.Position
    local dist = delta.Magnitude
    local speed = math.clamp(tonumber(O.TPSpeed) or 80, 5, 1000)

    local cam = workspace.CurrentCamera
    if cam then
        if not tpFlightDraw then
            tpFlightDraw = poolGet("Text")
            pcall(function() tpFlightDraw.ZIndex = 9 end)
            tpFlightDraw.Center, tpFlightDraw.OutlineColor = true, BLACK
        end
        local vp = cam.ViewportSize
        local msg = string.format("Полёт: %s · %d st (%d st/s)", activeTP.label, math.floor(dist), math.floor(speed))
        GuiOcclude.setText(tpFlightDraw, Vector2.new(math.floor(vp.X * 0.5), math.floor(vp.Y - 96)), msg, 14, 0, O.Color or WHITE, 1, true, true)
    end

    if dist <= math.max(1.8, speed * stepDt * 1.15) then
        local finalCF = (activeTP.isBack and activeTP.backCF) or (CFrame.new(dest) * (hrp.CFrame - hrp.CFrame.Position))
        local doneLabel = activeTP.isBack and "Возврат завершён." or ("Прибыл: " .. activeTP.label)
        stopFly()
        pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
        hrp.CFrame = finalCF
        notifyObj("Object ESP TP", doneLabel)
        return
    end

    local dir = delta / dist
    if O.TPMode == "Полёт (Физика)" then
        if hum and not hum.PlatformStand then
            hum.PlatformStand = true
            activeTP.didPlatformStand = true
        end
        pcall(function()
            hrp.AssemblyLinearVelocity = dir * speed
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
    else
        if activeTP.didPlatformStand and hum then
            pcall(function() hum.PlatformStand = false end)
            activeTP.didPlatformStand = false
        end
        local step = math.min(dist, speed * stepDt)
        local nextPos = hrp.Position + dir * step
        local rot = hrp.CFrame - hrp.CFrame.Position
        pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
        hrp.CFrame = CFrame.new(nextPos) * rot
    end
end

local function tpToEntry(entry, idx, total)
    local dest = computeDestPos(entry.part, partPos(entry.part))
    return startTP(dest, entry.part, entry.text, idx, total, false, nil)
end

local function tpNearest()
    local targets = getOrderedTargets(true)
    if #targets == 0 then
        notifyObj("Object ESP TP", "Объекты не найдены — укажите фильтр или нажмите «Сканировать сейчас».")
        return false
    end
    state.tpIndex = 1
    return tpToEntry(targets[1], 1, #targets)
end

local function tpNext()
    local targets = getOrderedTargets(true)
    if #targets == 0 then
        notifyObj("Object ESP TP", "Объекты не найдены — укажите фильтр или нажмите «Сканировать сейчас».")
        return false
    end
    local idx = (state.tpIndex % #targets) + 1
    state.tpIndex = idx
    return tpToEntry(targets[idx], idx, #targets)
end

local function tpBack()
    local _, hrp = getCharRoot()
    if not hrp then notifyObj("Object ESP TP", "Персонаж не найден.") return false end
    if not state.lastReturnCF then notifyObj("Object ESP TP", "Точка возврата ещё не сохранена.") return false end
    return startTP(state.lastReturnCF.Position, nil, "Точка возврата", 1, 1, true, state.lastReturnCF)
end

local function resolvePickModel(part)
    local m = part:FindFirstAncestorOfClass("Model")
    if m and m ~= workspace and m.Name:sub(1, 7) ~= "Glupost" and not isPlayerPart(m) then
        return m
    end
    return part
end

local function hidePickVisuals()
    if pickHighlight then
        pcall(function()
            pickHighlight.Enabled = false
            pickHighlight.Adornee = nil
        end)
    end
    if pickTextDraw then pickTextDraw.Visible = false end
    if pickDotDraw then pickDotDraw.Visible = false end
    state.hovered, state.hoveredPart, state.hoveredDist = nil, nil, 0
end

local function updatePickMode(O)
    if not O.PickMode then
        if state.hovered or (pickHighlight and pickHighlight.Enabled) or (pickTextDraw and pickTextDraw.Visible) then
            hidePickVisuals()
        end
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then hidePickVisuals() return end
    local mp = UIS:GetMouseLocation()
    local locked = (UIS.MouseBehavior == Enum.MouseBehavior.LockCenter)
    local vp = cam.ViewportSize
    local rx = locked and (vp.X * 0.5) or mp.X
    local ry = locked and (vp.Y * 0.5) or mp.Y

    local winOpen = Library and Library._window and Library._window._visible
    if UIS:GetFocusedTextBox() or (not locked and winOpen and GuiOcclude and GuiOcclude.rectHit and GuiOcclude.rectHit(mp.X, mp.Y, mp.X, mp.Y)) then
        hidePickVisuals()
        return
    end

    local now = clock()
    if now - pickFilterTick >= 0.35 then
        pickFilterTick = now
        table.clear(pickFilterCache)
        pickFilterCache[1] = cam
        for _, plr in ipairs(Players:GetPlayers()) do
            local ch = plr.Character
            if ch then pickFilterCache[#pickFilterCache + 1] = ch end
        end
        pickRayParams.FilterDescendantsInstances = pickFilterCache
    end

    local ray = cam:ViewportPointToRay(rx, ry)
    local hit = workspace:Raycast(ray.Origin, ray.Direction * 15000, pickRayParams)
    local hitInst = hit and hit.Instance
    if not hitInst or hitInst == workspace.Terrain or hitInst.Name:sub(1, 7) == "Glupost" or isPlayerPart(hitInst) then
        hidePickVisuals()
        return
    end

    local target = O.PickModel and resolvePickModel(hitInst) or hitInst
    state.hovered, state.hoveredPart, state.hoveredDist = target, hitInst, hit.Distance

    if not pickHighlight or not pickHighlight.Parent then
        local hl = Instance.new("Highlight")
        hl.Name = "GlupostPickHighlight"
        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
        hl.FillTransparency = 0.62
        hl.OutlineTransparency = 0
        hl.OutlineColor = WHITE
        local ok = pcall(function() hl.Parent = game:GetService("CoreGui") end)
        if not ok then pcall(function() hl.Parent = LP:FindFirstChildOfClass("PlayerGui") or workspace end) end
        pickHighlight = hl
    end
    pickHighlight.FillColor = O.Color or Color3.fromRGB(85, 235, 255)
    pickHighlight.Adornee = target
    pickHighlight.Enabled = true

    if not pickTextDraw then
        pickTextDraw = poolGet("Text")
        pcall(function() pickTextDraw.ZIndex = 9 end)
        pickTextDraw.Center, pickTextDraw.OutlineColor = true, BLACK
    end
    if not pickDotDraw then
        pickDotDraw = poolGet("Circle")
        pcall(function() pickDotDraw.ZIndex = 9 end)
        pickDotDraw.Filled, pickDotDraw.Radius, pickDotDraw.NumSides = true, 3, 12
    end

    local tLow = string.lower(target.Name)
    local hasInc, hasExc = checkTokenState(O.Filter, tLow)
    local tag = hasInc and "✓ В фильтре" or (hasExc and "✕ Исключён" or "+ ЛКМ / - ПКМ")
    local lbl = string.format("[%s] %s (%s, %d st)", tag, target.Name, target.ClassName, math.floor(hit.Distance))
    local tx = math.clamp(math.floor(rx + 0.5), 110, math.max(110, vp.X - 110))
    local ty = math.clamp(math.floor(ry + 18 + 0.5), 16, math.max(16, vp.Y - 24))
    GuiOcclude.setText(pickTextDraw, Vector2.new(tx, ty), lbl, 13, 0, O.Color or WHITE, 1, true, true)
    pickDotDraw.Position = Vector2.new(rx, ry)
    pickDotDraw.Color = O.Color or WHITE
    pickDotDraw.Transparency = 0.15
    pickDotDraw.Visible = true
end

local function drawObject(idx, pos, text, color, dist)
    local cam = workspace.CurrentCamera
    if not cam then return false end
    local sp = cam:WorldToViewportPoint(pos)
    if sp.Z <= 0.1 then return false end
    local e, O = cfg().ESP, cfg().Objects

    local D = state.draws[idx]
    if not D then
        D = { text = poolGet("Text"), line = poolGet("Line") }
        pcall(function() D.text.ZIndex, D.line.ZIndex = 6, 4 end)
        D.text.Center, D.text.OutlineColor = true, BLACK
        state.draws[idx] = D
    end

    local t = D.text
    local objTxt = O.ShowDistance and string.format("%s [%d]", text, math.floor(dist)) or text
    GuiOcclude.setText(t, Vector2.new(math.floor(sp.X + 0.5), math.floor(sp.Y - e.TextSize - 2 + 0.5)), objTxt, e.TextSize, C.FONTS[e.FontName] or 0, color, 1, e.TextOutline, true)

    local l = D.line
    if O.ShowTracer then
        local vp = cam.ViewportSize
        GuiOcclude.setLine(l, Vector2.new(vp.X / 2, vp.Y), Vector2.new(sp.X, sp.Y), color, 1, 0.6)
    else
        l.Visible = false
    end
    return true
end

local seenCustomParts = {}
local function updateObj(dt)
    local O = cfg().Objects
    local count = 0
    if O.Enabled then
        local now = clock()
        if now - state.last >= O.Interval then
            state.last = now
            task.spawn(scanObjects)
        end
        local maxDist = O.UnlimitedDistance and math.huge or O.MaxDistance
        local hasCustom = next(state.custom) ~= nil
        if hasCustom then table.clear(seenCustomParts) end
        for inst, it in pairs(state.custom) do
            if count >= O.MaxCount then break end
            if it.part and it.part.Parent then
                if hasCustom then seenCustomParts[it.part] = true end
                local pos = partPos(it.part)
                local dist = (pos - cameraPos).Magnitude
                if dist <= maxDist and drawObject(count + 1, pos, it.text, it.color or O.Color, dist) then
                    count += 1
                end
            else
                state.custom[inst] = nil
            end
        end
        for i = 1, #state.list do
            if count >= O.MaxCount then break end
            local it = state.list[i]
            local part = it.part
            if part and part.Parent and (not hasCustom or not seenCustomParts[part]) then
                local pos = partPos(part)
                local dist = (pos - cameraPos).Magnitude
                if dist <= maxDist and drawObject(count + 1, pos, it.text, O.Color, dist) then
                    count += 1
                end
            end
        end
    end
    for i = count + 1, #state.draws do
        local D = state.draws[i]
        D.text.Visible, D.line.Visible = false, false
    end
    stepTPFlight(dt, O)
    updatePickMode(O)
end

local function destroyObj()
    stopFly()
    for _, D in pairs(state.draws) do
        poolPut("Text", D.text)
        poolPut("Line", D.line)
    end
    table.clear(state.draws)
    table.clear(state.list)
    table.clear(state.custom)
    table.clear(state.catalog)
    hidePickVisuals()
    if pickHighlight then safeDestroy(pickHighlight) pickHighlight = nil end
    if pickTextDraw then poolPut("Text", pickTextDraw) pickTextDraw = nil end
    if pickDotDraw then poolPut("Circle", pickDotDraw) pickDotDraw = nil end
    if tpFlightDraw then poolPut("Text", tpFlightDraw) tpFlightDraw = nil end
    onCatalogReady = nil
end

getgenv_().GlupostObjects = {
    Add = function(inst, text, color)
        local part = resolvePart(inst)
        if part then state.custom[inst] = { part = part, text = text or inst.Name, color = color } end
    end,
    Remove = function(inst) state.custom[inst] = nil end,
    Clear = function() table.clear(state.custom) end,
}

state.buildCatalog = buildCatalog
state.getSuggestions = getSuggestions
state.setCatalogCallback = function(fn) onCatalogReady = fn end
state.tpNearest = tpNearest
state.tpNext = tpNext
state.tpBack = tpBack
state.stopFly = stopFly
state.isFlying = function() return activeTP.active end
state.getHovered = function() return state.hovered end
state.pickHovered = function(isExclude)
    local target = state.hovered
    if not target or not target.Parent then return false end
    local O = cfg().Objects
    local newFilter, action = toggleFilterToken(target.Name, isExclude)
    O.Filter = newFilter
    if action == "added" and not O.Enabled then
        O.Enabled = true
        if Toggles and Toggles.ObjOn then pcall(function() Toggles.ObjOn:SetValue(true) end) end
    end
    state.last = 0
    if Options and Options.ObjFilter then pcall(function() Options.ObjFilter:SetValue(newFilter) end) end
    local msg = (action == "added" and ("Добавлен в фильтр: " .. target.Name))
        or (action == "removed" and ("Убран из фильтра: " .. target.Name))
        or (action == "excluded" and ("Исключён (-" .. target.Name .. ")"))
        or ("Снято исключение: " .. target.Name)
    notifyObj("Object ESP (Pick)", msg)
    return true
end

return state, updateObj, destroyObj
end)()

