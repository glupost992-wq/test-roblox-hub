local VehSys = (function()
    local VEH_FOLDER_PATTERNS = {
        "vehicle", "car", "auto", "boat", "ship", "heli", "aircraft", "plane",
        "bike", "motor", "train", "truck", "tank", "transport", "chassis",
        "ride", "mount", "hover", "atv", "jet", "mech", "garage", "fleet",
    }
    local BAD_VEH_PARENTS = {
        shop = true, dealership = true, showroom = true, lobby = true,
        display = true, preview = true, previews = true, template = true,
        templates = true, storage = true, debris = true, ignore = true,
        rayignore = true, effects = true, ui = true, cutscene = true,
        cutscenes = true, viewmodels = true, lighting = true,
    }
    local BAD_VEH_NAME_WORDS = { "wreck", "broken", "destroyed", "burned", "burnt", "rust", "prop", "deco", "display", "template" }
    local FURNITURE_WORDS = { "chair", "bench", "sofa", "couch", "bed", "stool", "toilet", "table", "throne", "bleacher", "desk", "armchair", "swivel", "barstool", "pew" }
    local PROMPT_VEH_WORDS = { "drive", "enter", "ride", "pilot", "board", "mount", "steer", "fly", "сесть", "водить", "ехать", "управлять", "пилот" }
    local DRIVER_SEAT_WORDS = { "driver", "drive", "pilot", "helm", "main", "captain", "control", "водитель" }

    local seatWatchSet = setmetatable({}, { __mode = "k" })
    local vehWatchSet = setmetatable({}, { __mode = "k" })
    local vehList = {}
    local seatList = {}
    local vehByModel = setmetatable({}, { __mode = "k" })
    local draws = {}
    local hlByModel = setmetatable({}, { __mode = "k" })
    local cands = {}
    local seeded = false
    local lastRebuild = 0
    local cachedFilterRaw = nil
    local cachedInc, cachedExc = {}, {}

    local function isVehFolderName(name)
        if type(name) ~= "string" or name == "" then return false end
        local ln = string.lower(name)
        for i = 1, #VEH_FOLDER_PATTERNS do
            if string.find(ln, VEH_FOLDER_PATTERNS[i], 1, true) then
                return true
            end
        end
        return false
    end

    local function isVehContainerName(name)
        if type(name) ~= "string" then return false end
        local ln = string.lower(name)
        return ln == "vehicles" or ln == "cars" or ln == "boats" or ln == "ships"
            or ln == "helicopters" or ln == "helis" or ln == "aircraft" or ln == "planes"
            or ln == "bikes" or ln == "motorcycles" or ln == "trains" or ln == "trucks"
            or ln == "tanks" or ln == "transport" or ln == "spawnedvehicles" or ln == "spawnedcars"
            or ln == "activevehicles" or ln == "map" or ln == "world" or ln == "spawn" or ln == "workspace"
    end

    local function hasAnyWord(lowerStr, words)
        for i = 1, #words do
            if string.find(lowerStr, words[i], 1, true) then return true end
        end
        return false
    end

    local function hasBadVehAncestor(inst)
        local p = inst and inst.Parent
        for _ = 1, 4 do
            if not p or p == workspace then return false end
            if BAD_VEH_PARENTS[string.lower(p.Name)] then return true end
            p = p.Parent
        end
        return false
    end

    local function isDriverSeatName(name)
        if type(name) ~= "string" then return false end
        return hasAnyWord(string.lower(name), DRIVER_SEAT_WORDS)
    end

    local function inferVehKind(nameLower)
        if nameLower:find("heli", 1, true) or nameLower:find("chopper", 1, true) or nameLower:find("верт", 1, true) then return "Вертолёт" end
        if nameLower:find("plane", 1, true) or nameLower:find("jet", 1, true) or nameLower:find("aircraft", 1, true) or nameLower:find("самол", 1, true) then return "Самолёт" end
        if nameLower:find("boat", 1, true) or nameLower:find("ship", 1, true) or nameLower:find("yacht", 1, true) or nameLower:find("jetski", 1, true) or nameLower:find("лодк", 1, true) then return "Лодка" end
        if nameLower:find("bike", 1, true) or nameLower:find("motor", 1, true) or nameLower:find("scooter", 1, true) or nameLower:find("cycle", 1, true) or nameLower:find("байк", 1, true) or nameLower:find("мото", 1, true) then return "Байк" end
        if nameLower:find("tank", 1, true) or nameLower:find("apc", 1, true) or nameLower:find("танк", 1, true) then return "Танк" end
        if nameLower:find("train", 1, true) or nameLower:find("tram", 1, true) or nameLower:find("поезд", 1, true) then return "Поезд" end
        if nameLower:find("truck", 1, true) or nameLower:find("van", 1, true) or nameLower:find("bus", 1, true) or nameLower:find("gruz", 1, true) then return "Транспорт" end
        return "Авто"
    end

    local function hasVehAttr(m)
        return m:GetAttribute("IsVehicle") == true
            or m:GetAttribute("Vehicle") == true
            or type(m:GetAttribute("VehicleName")) == "string"
            or type(m:GetAttribute("CarName")) == "string"
            or type(m:GetAttribute("MaxSpeed")) == "number"
            or type(m:GetAttribute("Fuel")) == "number"
    end

    local function hasVehPrompt(m)
        if not m then return false end
        local d = m:FindFirstChildWhichIsA("ProximityPrompt", true)
        if not d then return false end
        for _, inst in ipairs(m:GetDescendants()) do
            if inst:IsA("ProximityPrompt") and inst.Enabled then
                local act = string.lower((inst.ActionText or "") .. " " .. (inst.ObjectText or ""))
                if hasAnyWord(act, PROMPT_VEH_WORDS) then return true end
            end
        end
        return false
    end

    local function resolveAssembly(inst, char)
        if not (inst and inst.Parent) then return nil, nil end
        local vehModel
        if inst:IsA("Model") then
            vehModel = inst
        else
            vehModel = inst:FindFirstAncestorOfClass("Model")
        end
        if vehModel == workspace or vehModel == char then vehModel = nil end
        for _ = 1, 3 do
            if vehModel and vehModel.Parent and vehModel.Parent:IsA("Model")
                and vehModel.Parent ~= workspace and vehModel.Parent ~= char then
                local pm = vehModel.Parent
                if not Players:GetPlayerFromCharacter(pm) and not isVehContainerName(pm.Name) and not BAD_VEH_PARENTS[string.lower(pm.Name)] then
                    local vSeats = 0
                    for _, d in ipairs(pm:GetDescendants()) do
                        if d:IsA("VehicleSeat") then
                            vSeats += 1
                            if vSeats > 2 then break end
                        end
                    end
                    if vSeats <= 2 then
                        vehModel = pm
                    else
                        break
                    end
                else
                    break
                end
            else
                break
            end
        end
        local vehRoot = nil
        if inst:IsA("BasePart") then
            vehRoot = inst.AssemblyRootPart
            if not vehRoot or (char and vehRoot:IsDescendantOf(char)) then
                vehRoot = nil
            end
        end
        if not vehRoot and vehModel then
            local pp = vehModel.PrimaryPart
            if pp and pp:IsA("BasePart") and (not char or not pp:IsDescendantOf(char)) then
                vehRoot = pp
            end
        end
        if not vehRoot and inst:IsA("BasePart") then
            vehRoot = inst
        end
        if not vehRoot and vehModel then
            local seat = vehModel:FindFirstChildWhichIsA("VehicleSeat", true) or vehModel:FindFirstChildWhichIsA("Seat", true)
            if seat and (not char or not seat:IsDescendantOf(char)) then
                vehRoot = seat
            else
                local bestPart, bestVol = nil, -1
                for _, d in ipairs(vehModel:GetDescendants()) do
                    if d:IsA("BasePart") and (not char or not d:IsDescendantOf(char)) then
                        local sz = d.Size
                        local vol = sz.X * sz.Y * sz.Z
                        if vol > bestVol then bestVol, bestPart = vol, d end
                    end
                end
                vehRoot = bestPart
            end
        end
        return vehModel, vehRoot
    end

    local function trackDescendant(inst)
        if not inst or not inst.Parent then return end
        if inst:IsA("VehicleSeat") or inst:IsA("Seat") then
            seatWatchSet[inst] = true
            local m = resolveAssembly(inst, LP and LP.Character)
            if m and m ~= workspace then vehWatchSet[m] = true end
        elseif inst:IsA("Model") then
            local p = inst.Parent
            if isVehFolderName(p.Name) or (p.Parent and p.Parent ~= workspace and isVehFolderName(p.Parent.Name)) or hasVehAttr(inst) then
                if not isVehContainerName(inst.Name) then
                    vehWatchSet[inst] = true
                end
            end
        elseif inst:IsA("ProximityPrompt") then
            local act = string.lower((inst.ActionText or "") .. " " .. (inst.ObjectText or ""))
            if hasAnyWord(act, PROMPT_VEH_WORDS) then
                local m = inst:FindFirstAncestorOfClass("Model")
                if m and m ~= workspace and not isVehContainerName(m.Name) then
                    vehWatchSet[m] = true
                end
            end
        end
    end

    local function untrackDescendant(inst)
        if not inst then return end
        if seatWatchSet[inst] then seatWatchSet[inst] = nil end
        if vehWatchSet[inst] then vehWatchSet[inst] = nil end
    end

    local function ensurePool()
        if not Conns.vehAdd then
            Conns.vehAdd = workspace.DescendantAdded:Connect(trackDescendant)
        end
        if not Conns.vehRem then
            Conns.vehRem = workspace.DescendantRemoving:Connect(untrackDescendant)
        end
        if not seeded then
            seeded = true
            for _, inst in ipairs(workspace:GetDescendants()) do
                trackDescendant(inst)
            end
            pcall(function()
                local cs = game:GetService("CollectionService")
                for _, tag in ipairs({ "Vehicle", "Car", "Boat", "Helicopter", "Plane", "Bike", "Transport", "Autos" }) do
                    for _, obj in ipairs(cs:GetTagged(tag)) do
                        if obj:IsA("Model") and obj:IsDescendantOf(workspace) then
                            vehWatchSet[obj] = true
                        elseif (obj:IsA("VehicleSeat") or obj:IsA("Seat")) and obj:IsDescendantOf(workspace) then
                            seatWatchSet[obj] = true
                        end
                    end
                end
            end)
        end
    end

    local function pickVehicleDisplayName(m, driverSeat)
        local attr = m:GetAttribute("VehicleName") or m:GetAttribute("CarName") or m:GetAttribute("DisplayName")
        if type(attr) == "string" and attr ~= "" then return attr end
        local nv = m:FindFirstChild("VehicleName") or m:FindFirstChild("CarName")
        if nv and nv:IsA("StringValue") and nv.Value ~= "" then return nv.Value end
        if m.Name ~= "Model" and m.Name ~= "Vehicle" and m.Name ~= "Car" then
            return m.Name
        end
        if driverSeat and driverSeat.Name ~= "VehicleSeat" and driverSeat.Name ~= "Seat" then
            return driverSeat.Name
        end
        return m.Name
    end

    local function refreshVehBounds(rec, now)
        if not (rec.model and rec.model.Parent and rec.root and rec.root.Parent) then return end
        if rec.lastBB and (now - rec.lastBB) < 2.2 then return end
        rec.lastBB = now
        local ok, cf, sz = pcall(rec.model.GetBoundingBox, rec.model)
        if ok and cf and sz and sz.Magnitude > 0.5 then
            rec.bbLocal = rec.root.CFrame:ToObjectSpace(cf)
            rec.bbSize = sz
        else
            rec.bbLocal = cfNew()
            rec.bbSize = rec.root.Size
        end
    end

    local function refreshOccupancy(rec, now)
        if rec.lastOcc and (now - rec.lastOcc) < 0.16 then return end
        rec.lastOcc = now
        local occ, count, drvName = false, 0, nil
        local seats = rec.seats
        for i = #seats, 1, -1 do
            local s = seats[i]
            if not (s and s.Parent) then
                tremove(seats, i)
            elseif s.Occupant then
                occ = true
                count += 1
                if not drvName or s == rec.driverSeat then
                    local occModel = s.Occupant.Parent
                    local p = occModel and Players:GetPlayerFromCharacter(occModel)
                    if p then
                        drvName = p.DisplayName or p.Name
                    elseif occModel then
                        drvName = occModel.Name
                    end
                end
            end
        end
        rec.occupied = occ
        rec.occCount = count
        rec.driverName = drvName
        rec.anchored = rec.root and rec.root.Anchored or false
    end

    local function rebuild(now, force)
        ensurePool()
        if not force and lastRebuild ~= 0 and (now - lastRebuild) < 0.65 then return end
        lastRebuild = now
        tclear(seatList)
        local myCh = LP and LP.Character
        local cam = workspace.CurrentCamera
        local newByModel = {}
        local newVehList = {}

        local function registerModel(m, seedSeat)
            if not (m and m.Parent and m:IsA("Model") and m:IsDescendantOf(workspace)) then return nil end
            if m == myCh or m == cam or (cam and m:IsDescendantOf(cam)) then return nil end
            if Players:GetPlayerFromCharacter(m) or hasBadVehAncestor(m) then return nil end
            if isVehContainerName(m.Name) then return nil end
            local mLower = string.lower(m.Name)
            if hasAnyWord(mLower, BAD_VEH_NAME_WORDS) then return nil end
            local existing = newByModel[m]
            if existing then
                if seedSeat then
                    local dup = false
                    for i = 1, #existing.seats do
                        if existing.seats[i] == seedSeat then dup = true break end
                    end
                    if not dup then
                        existing.seats[#existing.seats + 1] = seedSeat
                        if seedSeat:IsA("VehicleSeat") then
                            existing.driveable = true
                            existing.driverSeat = seedSeat
                        elseif not existing.driverSeat or (isDriverSeatName(seedSeat.Name) and not (existing.driverSeat:IsA("VehicleSeat"))) then
                            existing.driverSeat = seedSeat
                        end
                    end
                end
                return existing
            end

            local hasVehSeat = (seedSeat and seedSeat:IsA("VehicleSeat")) or false
            local hasAnySeat = (seedSeat ~= nil)
            local hasDrvNamedSeat = (seedSeat and isDriverSeatName(seedSeat.Name)) or false
            local isRealVeh = hasVehSeat or hasVehAttr(m) or (m.Parent and isVehFolderName(m.Parent.Name)) or hasDrvNamedSeat
            if not isRealVeh then
                if hasAnyWord(mLower, FURNITURE_WORDS) then return nil end
                if m:FindFirstChildWhichIsA("VehicleSeat", true) then
                    hasVehSeat = true
                    hasAnySeat = true
                    isRealVeh = true
                elseif hasVehPrompt(m) then
                    isRealVeh = true
                elseif m:FindFirstChild("Chassis", true) or m:FindFirstChild("Wheels", true) or m:FindFirstChild("Engine", true) then
                    isRealVeh = true
                end
            end
            if not isRealVeh then return nil end
            if (not hasVehSeat) and hasAnyWord(mLower, FURNITURE_WORDS) then return nil end

            local _, root = resolveAssembly(seedSeat or m, myCh)
            if not (root and root.Parent) then return nil end
            local prev = vehByModel[m]
            local dispName = pickVehicleDisplayName(m, seedSeat)
            local rec = {
                model = m,
                root = root,
                seats = {},
                driverSeat = seedSeat,
                name = dispName,
                nameLower = string.lower(dispName),
                kind = inferVehKind(mLower .. " " .. string.lower(dispName)),
                driveable = hasVehSeat or hasDrvNamedSeat or (not hasAnySeat and isRealVeh),
                occupied = false,
                occCount = 0,
                driverName = nil,
                anchored = root.Anchored,
                bbLocal = prev and prev.bbLocal or nil,
                bbSize = prev and prev.bbSize or nil,
                lastBB = prev and prev.lastBB or nil,
                lastOcc = 0,
            }
            if seedSeat then rec.seats[1] = seedSeat end
            newByModel[m] = rec
            newVehList[#newVehList + 1] = rec
            return rec
        end

        for s in pairs(seatWatchSet) do
            if not (s and s.Parent and s:IsDescendantOf(workspace)) then
                seatWatchSet[s] = nil
            else
                seatList[#seatList + 1] = s
                local m = resolveAssembly(s, myCh)
                if m then registerModel(m, s) end
            end
        end

        for m in pairs(vehWatchSet) do
            if not (m and m.Parent and m:IsDescendantOf(workspace)) then
                vehWatchSet[m] = nil
            else
                local resolved = resolveAssembly(m, myCh)
                if resolved and not newByModel[resolved] then
                    registerModel(resolved, nil)
                end
            end
        end

        for i = 1, #newVehList do
            local rec = newVehList[i]
            if not rec.bbSize then refreshVehBounds(rec, now) end
            -- Reject absurdly tiny non-vehicle props (e.g. toy decorations < 2.2 studs)
            local sz = rec.bbSize
            if sz and (not rec.driveable or not rec.driverSeat or not rec.driverSeat:IsA("VehicleSeat")) and max(sz.X, sz.Y, sz.Z) < 2.5 then
                newByModel[rec.model] = nil
            end
        end

        tclear(vehList)
        for i = 1, #newVehList do
            local rec = newVehList[i]
            if newByModel[rec.model] then
                vehList[#vehList + 1] = rec
            end
        end
        vehByModel = newByModel
    end

    local function syncFilter(raw)
        if raw == cachedFilterRaw then return cachedInc, cachedExc end
        cachedFilterRaw = raw
        tclear(cachedInc); tclear(cachedExc)
        for token in string.gmatch(string.lower(raw or ""), "[^,;]+") do
            local t = token:match("^%s*(.-)%s*$")
            if t and t ~= "" then
                local first = t:sub(1, 1)
                if (first == "-" or first == "!") and #t > 1 then
                    local ex = t:sub(2):match("^%s*(.-)%s*$")
                    if ex and ex ~= "" then cachedExc[#cachedExc + 1] = ex end
                elseif first ~= "-" and first ~= "!" then
                    cachedInc[#cachedInc + 1] = t
                end
            end
        end
        return cachedInc, cachedExc
    end

    local function matchesFilter(str, inc, exc)
        if #inc > 0 then
            local ok = false
            for i = 1, #inc do
                if string.find(str, inc[i], 1, true) then ok = true break end
            end
            if not ok then return false end
        end
        for i = 1, #exc do
            if string.find(str, exc[i], 1, true) then return false end
        end
        return true
    end

    local function getDraw(idx)
        local D = draws[idx]
        if not D then
            D = {
                box = poolGet("Square"),
                boxOut = poolGet("Square"),
                name = poolGet("Text"),
                info = poolGet("Text"),
                line = poolGet("Line"),
            }
            D.box.Filled = false
            D.boxOut.Filled = false
            D.name.Center, D.name.OutlineColor = true, BLACK
            D.info.Center, D.info.OutlineColor = true, BLACK
            pcall(function()
                D.boxOut.ZIndex = 4
                D.box.ZIndex = 5
                D.name.ZIndex = 6
                D.info.ZIndex = 6
                D.line.ZIndex = 3
            end)
            draws[idx] = D
        end
        return D
    end

    local function hideDraw(D)
        if not D then return end
        D.box.Visible = false
        D.boxOut.Visible = false
        D.name.Visible = false
        D.info.Visible = false
        D.line.Visible = false
    end

    local function clearHighlights()
        for m, hl in pairs(hlByModel) do
            safeDestroy(hl)
            hlByModel[m] = nil
        end
    end

    local function sortVehDist(a, b) return a.dist < b.dist end

    local function projectBox(cam, cf, sz)
        local hx, hy, hz = sz.X * 0.5, sz.Y * 0.5, sz.Z * 0.5
        local minX, minY, maxX, maxY = math.huge, math.huge, -math.huge, -math.huge
        local anyVis = false
        for sx = -1, 1, 2 do
            for sy = -1, 1, 2 do
                for szs = -1, 1, 2 do
                    local wp = cf:PointToWorldSpace(v3(hx * sx, hy * sy, hz * szs))
                    local sp = cam:WorldToViewportPoint(wp)
                    if sp.Z > 0.1 then
                        anyVis = true
                        if sp.X < minX then minX = sp.X end
                        if sp.Y < minY then minY = sp.Y end
                        if sp.X > maxX then maxX = sp.X end
                        if sp.Y > maxY then maxY = sp.Y end
                    end
                end
            end
        end
        if not anyVis or maxX < minX or maxY < minY then return nil end
        return minX, minY, maxX, maxY
    end

    local function update()
        local V = cfg().Vehicles
        if not V or not V.Enabled then
            for i = 1, #draws do hideDraw(draws[i]) end
            if next(hlByModel) ~= nil then clearHighlights() end
            return
        end
        local cam = workspace.CurrentCamera
        if not cam then return end
        local now = clock()
        rebuild(now, false)

        local inc, exc = syncFilter(V.Filter)
        local maxDist = V.UnlimitedDistance and math.huge or (V.MaxDistance or 2500)
        tclear(cands)
        for i = 1, #vehList do
            local rec = vehList[i]
            local m, rt = rec.model, rec.root
            if m and m.Parent and rt and rt.Parent then
                refreshOccupancy(rec, now)
                local skip = (V.OnlyFree and rec.occupied)
                    or (V.OnlyDriveable and not rec.driveable)
                    or ((#inc > 0 or #exc > 0) and not matchesFilter(rec.nameLower .. " " .. string.lower(rec.kind), inc, exc))
                if not skip then
                    local dist = (partPos(rt) - cameraPos).Magnitude
                    if dist <= maxDist then
                        cands[#cands + 1] = { rec = rec, dist = dist }
                    end
                end
            end
        end
        if #cands > 1 then table.sort(cands, sortVehDist) end

        local e = cfg().ESP
        local fontId = C.FONTS[e.FontName] or 0
        local txtSz = max(11, (e.TextSize or 13) - 1)
        local vp = cam.ViewportSize
        local maxN = min(V.MaxCount or 25, #cands)
        local drawn = 0
        local activeHl = {}
        local hlCount = 0

        for i = 1, maxN do
            local c = cands[i]
            local rec = c.rec
            refreshVehBounds(rec, now)
            local boxCF = rec.bbLocal and (rec.root.CFrame * rec.bbLocal) or rec.root.CFrame
            local boxSz = rec.bbSize or rec.root.Size
            local col = rec.occupied and (V.OccupiedColor or rgb(255, 95, 95)) or (V.Color or rgb(255, 195, 75))

            if V.ShowChams and hlCount < 12 then
                hlCount += 1
                activeHl[rec.model] = true
                local hl = hlByModel[rec.model]
                if not hl or not hl.Parent then
                    hl = Instance.new("Highlight")
                    hl.Name = "GlupostVehHL"
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.FillTransparency = 0.72
                    hl.OutlineTransparency = 0.15
                    hl.Adornee = rec.model
                    hl.Parent = rec.model
                    hlByModel[rec.model] = hl
                end
                if hl.FillColor ~= col then hl.FillColor = col end
                if hl.OutlineColor ~= col then hl.OutlineColor = col end
                if not hl.Enabled then hl.Enabled = true end
            end

            local spCenter = cam:WorldToViewportPoint(boxCF.Position)
            if spCenter.Z > 0.1 then
                local minX, minY, maxX, maxY
                if V.ShowBox then
                    minX, minY, maxX, maxY = projectBox(cam, boxCF, boxSz)
                end
                drawn += 1
                local D = getDraw(drawn)
                local cx = math.floor(spCenter.X + 0.5)
                local topY = math.floor((minY or spCenter.Y) - txtSz - 3 + 0.5)
                local botY = math.floor((maxY or spCenter.Y) + 3 + 0.5)

                if V.ShowBox and minX then
                    local bx, by = math.floor(minX + 0.5), math.floor(minY + 0.5)
                    local bw, bh = max(8, math.floor(maxX - minX + 0.5)), max(8, math.floor(maxY - minY + 0.5))
                    local pos, sz = v2(bx, by), v2(bw, bh)
                    D.boxOut.Position, D.boxOut.Size, D.boxOut.Color, D.boxOut.Thickness, D.boxOut.Transparency, D.boxOut.Visible = pos, sz, BLACK, 3, 0.75, true
                    D.box.Position, D.box.Size, D.box.Color, D.box.Thickness, D.box.Transparency, D.box.Visible = pos, sz, col, 1, 0.92, true
                    cx = math.floor(bx + bw * 0.5)
                else
                    D.box.Visible = false
                    D.boxOut.Visible = false
                end

                if V.ShowName then
                    local lbl = "[" .. rec.kind .. "] " .. rec.name
                    GuiOcclude.setText(D.name, v2(cx, topY), lbl, txtSz, fontId, col, 1, e.TextOutline, true)
                else
                    D.name.Visible = false
                end

                local parts = {}
                if V.ShowStatus then
                    if rec.occupied then
                        if rec.driverName and rec.driverName ~= "" then
                            parts[#parts + 1] = "Занята: " .. rec.driverName
                        else
                            parts[#parts + 1] = "Занята (" .. tostring(rec.occCount) .. ")"
                        end
                    elseif rec.driveable then
                        parts[#parts + 1] = "Свободна"
                    else
                        parts[#parts + 1] = "Пассажир."
                    end
                end
                if V.ShowDistance then
                    parts[#parts + 1] = tostring(math.floor(c.dist + 0.5)) .. "м"
                end
                if V.ShowSpeed then
                    local spd = math.floor(rec.root.AssemblyLinearVelocity.Magnitude + 0.5)
                    if spd > 1 then parts[#parts + 1] = tostring(spd) .. " u/s" end
                end
                if #parts > 0 then
                    GuiOcclude.setText(D.info, v2(cx, botY), table.concat(parts, " | "), max(10, txtSz - 1), fontId, WHITE, 0.95, e.TextOutline, true)
                else
                    D.info.Visible = false
                end

                if V.ShowTracer then
                    GuiOcclude.setLine(D.line, v2(vp.X * 0.5, vp.Y), v2(cx, (V.ShowBox and maxY) or spCenter.Y), col, 1, 0.65)
                else
                    D.line.Visible = false
                end
            end
        end

        for i = drawn + 1, #draws do
            hideDraw(draws[i])
        end
        for m, hl in pairs(hlByModel) do
            if not activeHl[m] then
                safeDestroy(hl)
                hlByModel[m] = nil
            end
        end
    end

    local function destroy()
        for i = 1, #draws do
            local D = draws[i]
            poolPut("Square", D.box)
            poolPut("Square", D.boxOut)
            poolPut("Text", D.name)
            poolPut("Text", D.info)
            poolPut("Line", D.line)
        end
        tclear(draws)
        clearHighlights()
        tclear(vehList)
        tclear(seatList)
        tclear(cands)
        vehByModel = setmetatable({}, { __mode = "k" })
        seeded = false
        lastRebuild = 0
    end

    return {
        forceRescan = function() lastRebuild = 0; rebuild(clock(), true) end,
        getSeats = function(now) rebuild(now or clock(), false); return seatList end,
        isVehicleSeat = function(seat)
            local m = resolveAssembly(seat, LP and LP.Character)
            return m ~= nil and vehByModel[m] ~= nil
        end,
        resolveAssembly = resolveAssembly,
        update = update,
        destroy = destroy,
    }
end)()

