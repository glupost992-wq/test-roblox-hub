local Westbound = (function()
    local NIL = {}
    local STAT_KEYS = {
        "prepTime", "AutoFire", "FanFire",
        "ReloadSpeed", "ReloadAnimationSpeed",
        "HipFireAccuracy", "ZoomAccuracy", "Spread",
        "camShakeResist", "EquipDelay", "equipTime",
        "ForceZoom", "MaxShots",
    }

    local rsCache = nil
    local supported = nil
    local lastSupportCheck = -10
    local globalGunStats = nil
    local globalTried = false

    local apiCache = nil
    local origStats = {}
    local patchedStatKey = {}
    local gunObjs = setmetatable({}, { __mode = "k" })
    local origObjMeta = setmetatable({}, { __mode = "k" })
    local patchedObjKey = setmetatable({}, { __mode = "k" })
    local scopedGuis = setmetatable({}, { __mode = "k" })

    local wsDynConn = nil
    local wsDynRemConn = nil
    local hbDynConn = nil
    local trackedDynamites = {}
    local myThrownDynamites = setmetatable({}, { __mode = "k" })
    local dynHighlights = {}
    local dynQuickBusy = false
    local dynLastAnimAt = 0
    local origDynStock = setmetatable({}, { __mode = "k" })
    local dynServerBlockedNotified = false
    local DEFAULT_STICK_OFFSET = cfNew(0, 0.1, -0.42) * cfAng(0.25, 0, 0)

    local scanRunning = false
    local lastGcScanAt = -10
    local scanGen = 0
    local lastStateKey = nil
    local lastFullScanAt = 0
    local useAmmoEventCache = nil
    local useAmmoTriedAt = -10
    local infClipState = setmetatable({}, { __mode = "k" })
    local lastDebClearAt = setmetatable({}, { __mode = "k" })

    local function noopShake() end

    local function getUseAmmoEvent()
        if useAmmoEventCache and useAmmoEventCache.Parent then return useAmmoEventCache end
        local now = clock()
        if (now - useAmmoTriedAt) < 2.0 then return nil end
        useAmmoTriedAt = now
        local gsFolder = getGS()
        if rsCache then
            local ev = rsCache:FindFirstChild("useAmmoEvent", true)
            if ev and ev:IsA("RemoteEvent") then
                useAmmoEventCache = ev
                return ev
            end
        end
        local glm = gsFolder and gsFolder:FindFirstChild("GunLocalModule")
        local gvMod = glm and glm:FindFirstChild("GunVariables")
        local reqFn = getReqFn()
        if gvMod and gvMod:IsA("ModuleScript") and reqFn then
            local ok, gv = pcall(reqFn, gvMod)
            local ev = ok and type(gv) == "table" and type(gv.Events) == "table" and gv.Events.useAmmoEvent
            if typeof(ev) == "Instance" and ev:IsA("RemoteEvent") then
                useAmmoEventCache = ev
                return ev
            end
        end
        return nil
    end

    local function getApi()
        if apiCache then return apiCache end
        local g = getgenv_()
        apiCache = {
            getgc = getgc or (g and g.getgc),
            getrawmetatable = getrawmetatable or (g and g.getrawmetatable),
            isreadonly = isreadonly or (g and g.isreadonly),
            setreadonly = setreadonly or (g and g.setreadonly),
            makewriteable = make_writeable or (g and g.make_writeable),
            getrenv = getrenv or (g and g.getrenv),
            getconnections = getconnections or (g and g.getconnections),
            getupvalues = getupvalues or (debug and debug.getupvalues) or (g and g.getupvalues),
            setupvalue = setupvalue or (debug and debug.setupvalue) or (g and g.setupvalue),
        }
        return apiCache
    end

    local function getReqFn()
        local api = getApi()
        if api.getrenv then
            local okR, renv = pcall(api.getrenv)
            if okR and type(renv) == "table" and type(renv.require) == "function" then
                return renv.require
            end
        end
        if type(require) == "function" then return require end
        return nil
    end

    local function tryUnlock(tbl)
        if type(tbl) ~= "table" then return false end
        local api = getApi()
        local frozen = (type(table.isfrozen) == "function" and table.isfrozen(tbl)) == true
        local ro = (api.isreadonly and api.isreadonly(tbl)) == true
        if not frozen and not ro then return true end
        if rawequal(tbl, _G) then return false end
        if api.setreadonly then
            pcall(api.setreadonly, tbl, false)
        elseif api.makewriteable then
            pcall(api.makewriteable, tbl)
        end
        frozen = (type(table.isfrozen) == "function" and table.isfrozen(tbl)) == true
        ro = (api.isreadonly and api.isreadonly(tbl)) == true
        return (not frozen) and (not ro)
    end

    local function getGS()
        if rsCache == nil then
            local ok, rs = pcall(function() return game:GetService("ReplicatedStorage") end)
            rsCache = ok and rs or false
        end
        if not rsCache then return nil end
        local gsFolder = rsCache:FindFirstChild("GunScripts")
        if not gsFolder then return nil end
        return gsFolder
    end

    local function isSupported()
        if supported == true then return true end
        local now = clock()
        if supported == false and (now - lastSupportCheck) < 2.5 then
            return false
        end
        lastSupportCheck = now
        local gsFolder = getGS()
        if gsFolder and (gsFolder:FindFirstChild("GunStats") or gsFolder:FindFirstChild("GunLocalModule")) then
            supported = true
            return true
        end
        supported = false
        return false
    end

    local function hasAnyGunModEnabled(W)
        if type(W) ~= "table" then return false end
        return W.RapidFire == true
            or W.FullAuto == true
            or W.NoShotCooldown == true
            or W.InfClip == true
            or W.FastReload == true
            or W.InstantReload == true
            or W.NoRecoil == true
            or W.NoSpread == true
            or W.NoEquipDelay == true
            or W.NoForceZoom == true
            or W.NoScopeOverlay == true
    end

    local function hasAnyDynModEnabled(W)
        if type(W) ~= "table" then return false end
        return W.DynMagnet == true
            or W.DynInfinite == true
            or W.DynCursorThrow == true
            or W.DynFastThrow == true
            or W.DynESP == true
    end

    local function isModActive()
        if not isSupported() then return false end
        return hasAnyGunModEnabled(cfg().Westbound)
    end

    local function isDynActive()
        if not isSupported() then return false end
        return hasAnyDynModEnabled(cfg().Westbound)
    end

    local function isWestboundGunTool(inst)
        return typeof(inst) == "Instance" and inst:IsA("Tool") and inst:FindFirstChild("FullyLoaded") ~= nil
    end

    local function isDynamiteTool(inst)
        if typeof(inst) ~= "Instance" or not inst:IsA("Tool") then return false end
        if not string.find(string.lower(inst.Name), "dynamite", 1, true) then return false end
        local fn = inst:FindFirstChild("Func")
        return fn ~= nil and fn:IsA("RemoteFunction")
    end

    local function findDynamiteTool(char)
        if char then
            for _, ch in ipairs(char:GetChildren()) do
                if isDynamiteTool(ch) then return ch end
            end
        end
        local bp = LP and LP:FindFirstChildOfClass("Backpack")
        if bp then
            for _, ch in ipairs(bp:GetChildren()) do
                if isDynamiteTool(ch) then return ch end
            end
        end
        return nil
    end

    local function getDynamiteStockObjs()
        local cons = LP and LP:FindFirstChild("Consumables")
        if not cons then return nil, nil end
        return cons:FindFirstChild("BIG Dynamite"), cons:FindFirstChild("Dynamite")
    end

    local function getDynamiteStock()
        local big, reg = getDynamiteStockObjs()
        local val = big or reg
        if val and val:IsA("ValueBase") and type(val.Value) == "number" then
            if origDynStock[val] ~= nil then
                return origDynStock[val]
            end
            return val.Value
        end
        return nil
    end

    local function restoreDynStock()
        for val, orig in pairs(origDynStock) do
            if typeof(val) == "Instance" and val.Parent and val:IsA("ValueBase") then
                pcall(function() val.Value = orig end)
            end
            origDynStock[val] = nil
        end
        dynServerBlockedNotified = false
    end

    local function syncInfDynamite(W, char)
        if not (W and W.DynInfinite) then
            if next(origDynStock) ~= nil then
                restoreDynStock()
            end
            return
        end
        local big, reg = getDynamiteStockObjs()
        for _, val in ipairs({ big, reg }) do
            if val and val:IsA("ValueBase") and type(val.Value) == "number" then
                if origDynStock[val] == nil then
                    origDynStock[val] = val.Value
                elseif val.Value < 99 and val.Value ~= origDynStock[val] then
                    origDynStock[val] = val.Value
                end
                if val.Value < 99 then
                    pcall(function() val.Value = 99 end)
                end
            end
        end
        local tool = findDynamiteTool(char)
        if tool and not tool.Enabled then
            pcall(function() tool.Enabled = true end)
        end
    end

    local function isMyDynamitePart(part, hrp)
        if typeof(part) ~= "Instance" or part.Name ~= "DynamitePart" or not part:IsA("BasePart") then
            return false
        end
        if myThrownDynamites[part] then return true end
        local rootAtt = hrp and hrp:FindFirstChild("RootRigAttachment")
        if rootAtt then
            for _, ch in ipairs(part:GetChildren()) do
                if ch:IsA("RopeConstraint") and ch.Attachment1 == rootAtt then
                    return true
                end
            end
        end
        return false
    end

    local function prepDynamitePart(part)
        if typeof(part) ~= "Instance" or not part.Parent then return end
        pcall(function()
            for _, ch in ipairs(part:GetChildren()) do
                if ch:IsA("RopeConstraint") or ch:IsA("SpringConstraint") or ch.Name == "DynamiteWeld" then
                    if ch:IsA("Constraint") or ch:IsA("JointInstance") then
                        ch.Enabled = false
                    end
                    safeDestroy(ch)
                end
            end
            part.CanCollide = false
            part.Massless = true
        end)
    end

    local function setDynHighlight(part, isMine, enabled)
        local hl = dynHighlights[part]
        if not enabled or not (typeof(part) == "Instance" and part.Parent) then
            if hl then
                safeDestroy(hl)
                dynHighlights[part] = nil
            end
            return
        end
        if not (hl and hl.Parent == part) then
            if hl then safeDestroy(hl) end
            hl = Instance.new("Highlight")
            hl.Name = "_GlupostDynHL"
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillTransparency = 0.45
            hl.OutlineTransparency = 0
            hl.Adornee = part
            hl.Parent = part
            dynHighlights[part] = hl
        end
        if isMine then
            hl.FillColor = rgb(75, 240, 175)
            hl.OutlineColor = rgb(195, 255, 230)
        else
            hl.FillColor = rgb(255, 65, 85)
            hl.OutlineColor = rgb(255, 215, 110)
        end
    end

    local function clearDynHighlights()
        for part, hl in pairs(dynHighlights) do
            safeDestroy(hl)
            dynHighlights[part] = nil
        end
    end

    local function registerWorkspaceDynamite(part, W, char)
        if typeof(part) ~= "Instance" or part.Name ~= "DynamitePart" or not part:IsA("BasePart") then return end
        local hrp = getRootPart(char)
        local mine = isMyDynamitePart(part, hrp)
        if mine then
            myThrownDynamites[part] = true
            if not trackedDynamites[part] then
                trackedDynamites[part] = {
                    spawnedAt = clock(),
                    cursorPos = nil,
                    stuckTarget = nil,
                    stickOffset = DEFAULT_STICK_OFFSET,
                    prepped = false,
                }
            end
            if W and W.DynMagnet then
                prepDynamitePart(part)
                trackedDynamites[part].prepped = true
            end
        end
        if W and W.DynESP then
            setDynHighlight(part, mine, true)
        end
    end

    local function ensureWorkspaceDynListeners(W, char)
        if wsDynConn then return end
        wsDynConn = workspace.ChildAdded:Connect(function(ch)
            if isUnloaded or not hasAnyDynModEnabled(cfg().Westbound) then return end
            if ch.Name == "DynamitePart" then
                local lpChar = LP and (getChar(LP) or LP.Character)
                registerWorkspaceDynamite(ch, cfg().Westbound, lpChar)
                if not myThrownDynamites[ch] then
                    task.defer(function()
                        if isUnloaded or not ch.Parent then return end
                        local dChar = LP and (getChar(LP) or LP.Character)
                        registerWorkspaceDynamite(ch, cfg().Westbound, dChar)
                    end)
                end
            end
        end)
        wsDynRemConn = workspace.ChildRemoved:Connect(function(ch)
            trackedDynamites[ch] = nil
            if dynHighlights[ch] then
                safeDestroy(dynHighlights[ch])
                dynHighlights[ch] = nil
            end
        end)
        for _, ch in ipairs(workspace:GetChildren()) do
            if ch.Name == "DynamitePart" then
                registerWorkspaceDynamite(ch, W, char)
            end
        end
    end

    local function disconnectWorkspaceDynListeners()
        if wsDynConn then safeDestroy(wsDynConn); wsDynConn = nil end
        if wsDynRemConn then safeDestroy(wsDynRemConn); wsDynRemConn = nil end
        if hbDynConn then safeDestroy(hbDynConn); hbDynConn = nil end
        table.clear(trackedDynamites)
        clearDynHighlights()
    end

    local function findDynamiteTarget(cam, myChar, W)
        local myRoot = getRootPart(myChar)
        local myPos = myRoot and partPos(myRoot) or (cam and cam.CFrame.Position) or v3()
        local maxDist = clamp(W.DynMaxDist or 800, 40, 2000)
        local mode = W.DynTargetMode or "Прицел (FOV)"
        local teamCheck = (W.DynTeamCheck ~= false)

        if mode == "Цель Aimbot/PvP" then
            local cand = (Combat and Combat.getTarget and Combat.getTarget()) or (Aimbot and Aimbot.getTarget and Aimbot.getTarget())
            if cand and cand ~= LP then
                local ch = getChar(cand) or cand.Character
                if ch and ch.Parent then
                    local hum = ch:FindFirstChildOfClass("Humanoid")
                    local _, _, alive = Module.getHealth(ch, hum)
                    if alive and not (teamCheck and ((Module.isEntryTeammate and Module.isEntryTeammate(cand, ch)) or (Module.isWhitelisted and Module.isWhitelisted(cand, ch)))) then
                        local part = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or getRootPart(ch) or Module.findHead(ch)
                        if isPartValid(part) and (partPos(part) - myPos).Magnitude <= maxDist then
                            return part
                        end
                    end
                end
            end
        end

        local vp = cam and cam.ViewportSize or v2(1280, 720)
        local centerX, centerY = vp.X * 0.5, vp.Y * 0.5
        if UIS.MouseBehavior == Enum.MouseBehavior.Default then
            local ml = UIS:GetMouseLocation()
            centerX, centerY = ml.X, ml.Y
        end

        local bestPart = nil
        local bestScore = math.huge
        local use3D = (mode == "Ближайший (3D)")

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local ch = getChar(plr) or plr.Character
                if ch and ch.Parent then
                    local hum = ch:FindFirstChildOfClass("Humanoid")
                    local _, _, alive = Module.getHealth(ch, hum)
                    if alive and not (teamCheck and ((Module.isEntryTeammate and Module.isEntryTeammate(plr, ch)) or (Module.isWhitelisted and Module.isWhitelisted(plr, ch)))) then
                        local part = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or getRootPart(ch) or Module.findHead(ch)
                        if isPartValid(part) then
                            local pos = partPos(part)
                            local dist = (pos - myPos).Magnitude
                            if dist <= maxDist then
                                if use3D or not cam then
                                    if dist < bestScore then
                                        bestScore = dist
                                        bestPart = part
                                    end
                                else
                                    local sp, onScr = cam:WorldToViewportPoint(pos)
                                    local fovDist = onScr and sqrt((sp.X - centerX)^2 + (sp.Y - centerY)^2) or (10000 + dist)
                                    if fovDist < bestScore then
                                        bestScore = fovDist
                                        bestPart = part
                                    end
                                end
                            end
                        end
                    end
                end
            end
        end
        return bestPart
    end

    local function getCursorHitPos(cam, myChar, ignorePart)
        if not cam then return nil end
        local rx, ry
        if UIS.MouseBehavior == Enum.MouseBehavior.Default then
            local ml = UIS:GetMouseLocation()
            rx, ry = ml.X, ml.Y
        else
            local vp = cam.ViewportSize
            rx, ry = vp.X * 0.5, vp.Y * 0.5
        end
        local ray = cam:ViewportPointToRay(rx, ry)
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        rp.IgnoreWater = true
        local excl = {}
        if myChar then excl[#excl + 1] = myChar end
        if ignorePart then excl[#excl + 1] = ignorePart end
        rp.FilterDescendantsInstances = excl
        local res = workspace:Raycast(ray.Origin, ray.Direction * 1200, rp)
        if res then
            return res.Position + res.Normal * 0.45
        end
        return ray.Origin + ray.Direction * 250
    end

    local function clearNativeDynRef(dynTool, targetPart)
        local api = getApi()
        if not (api.getconnections and api.getupvalues and api.setupvalue) then return false end
        local cleared = false
        pcall(function()
            for _, conn in ipairs(api.getconnections(dynTool.Unequipped)) do
                local fn = conn.Function
                if type(fn) == "function" then
                    local okU, ups = pcall(api.getupvalues, fn)
                    if okU and type(ups) == "table" then
                        for idx, val in pairs(ups) do
                            if val == targetPart then
                                pcall(api.setupvalue, fn, idx, nil)
                                cleared = true
                            end
                        end
                    end
                end
            end
        end)
        return cleared
    end

    local function boostDynamiteAnims(char)
        local now = clock()
        if (now - dynLastAnimAt) < 0.08 then return end
        dynLastAnimAt = now
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not hum then return end
        local animObj = hum:FindFirstChildOfClass("Animator") or hum
        local okT, tracks = pcall(function() return animObj:GetPlayingAnimationTracks() end)
        if not (okT and type(tracks) == "table") then return end
        for i = 1, #tracks do
            local tr = tracks[i]
            local anim = tr and tr.Animation
            if anim then
                local ln = string.lower(anim.Name or "")
                if ln:find("light", 1, true) or ln:find("throw", 1, true) or ln:find("equip", 1, true) then
                    if tr.Speed < 4.5 then
                        pcall(function() tr:AdjustSpeed(5.0) end)
                    end
                end
            end
        end
    end

    local function isTargetPartAlive(part)
        if not isPartValid(part) then return false end
        local ch = part.Parent
        if not (ch and ch.Parent) then return false end
        local hum = ch:FindFirstChildOfClass("Humanoid")
        if hum then
            local _, _, alive = Module.getHealth(ch, hum)
            return alive
        end
        return true
    end

    local function applyStickyStep(W, char, cam)
        if not (W.DynMagnet or W.DynCursorThrow) then return end
        local now = clock()
        for part, info in pairs(trackedDynamites) do
            if typeof(part) ~= "Instance" or not part.Parent or (part.Parent ~= workspace and part.Parent ~= char) then
                trackedDynamites[part] = nil
            elseif part.Parent == workspace then
                if W.DynMagnet then
                    if (not info.prepped) or ((now - (info.spawnedAt or 0)) < 0.35 and (part:FindFirstChildOfClass("RopeConstraint") or part:FindFirstChild("DynamiteWeld"))) then
                        prepDynamitePart(part)
                        info.prepped = true
                    end
                    if not isTargetPartAlive(info.stuckTarget) then
                        info.stuckTarget = findDynamiteTarget(cam, char, W)
                    end
                    local tgt = info.stuckTarget
                    if tgt then
                        local offset = info.stickOffset or DEFAULT_STICK_OFFSET
                        local tgtVel = v3(0, 0, 0)
                        pcall(function() tgtVel = tgt.AssemblyLinearVelocity end)
                        pcall(function()
                            part.CanCollide = false
                            part.Massless = true
                            part.CFrame = tgt.CFrame * offset
                            part.AssemblyLinearVelocity = tgtVel
                            part.AssemblyAngularVelocity = v3(0, 0, 0)
                        end)
                    elseif W.DynCursorThrow then
                        if not info.cursorPos then
                            info.cursorPos = getCursorHitPos(cam, char, part)
                            if info.cursorPos then
                                pcall(function()
                                    part.CFrame = cfNew(info.cursorPos + v3(0, 0.2, 0))
                                    part.AssemblyLinearVelocity = v3(0, -1, 0)
                                    part.AssemblyAngularVelocity = v3(0, 0, 0)
                                end)
                            end
                        end
                    end
                elseif W.DynCursorThrow then
                    if not info.cursorPos then
                        info.cursorPos = getCursorHitPos(cam, char, part)
                        if info.cursorPos then
                            pcall(function()
                                part.CFrame = cfNew(info.cursorPos + v3(0, 0.2, 0))
                                part.AssemblyLinearVelocity = v3(0, -1, 0)
                                part.AssemblyAngularVelocity = v3(0, 0, 0)
                            end)
                        end
                    end
                end
            end
        end
    end

    local function syncDynHeartbeat(W)
        local needHb = (W.DynMagnet or W.DynCursorThrow) and (next(trackedDynamites) ~= nil)
        if needHb then
            if not hbDynConn then
                hbDynConn = RunService.Heartbeat:Connect(function()
                    if isUnloaded then return end
                    local cW = cfg().Westbound
                    if not (cW.DynMagnet or cW.DynCursorThrow) or next(trackedDynamites) == nil then
                        if hbDynConn then safeDestroy(hbDynConn); hbDynConn = nil end
                        return
                    end
                    local cChar = LP and (getChar(LP) or LP.Character) or nil
                    applyStickyStep(cW, cChar, workspace.CurrentCamera)
                end)
            end
        elseif hbDynConn then
            safeDestroy(hbDynConn)
            hbDynConn = nil
        end
    end

    local function stepDynamiteSystem(W, char, cam)
        syncInfDynamite(W, char)

        if not hasAnyDynModEnabled(W) then
            if wsDynConn or hbDynConn then disconnectWorkspaceDynListeners() end
            return
        end
        ensureWorkspaceDynListeners(W, char)

        local eqTool = char and char:FindFirstChildOfClass("Tool") or nil
        if W.DynFastThrow and eqTool and isDynamiteTool(eqTool) then
            boostDynamiteAnims(char)
        end

        if W.DynESP then
            local hrp = getRootPart(char)
            for _, ch in ipairs(workspace:GetChildren()) do
                if ch.Name == "DynamitePart" and ch:IsA("BasePart") then
                    if not dynHighlights[ch] then
                        setDynHighlight(ch, isMyDynamitePart(ch, hrp), true)
                    end
                end
            end
        elseif next(dynHighlights) ~= nil then
            clearDynHighlights()
        end

        applyStickyStep(W, char, cam)
        syncDynHeartbeat(W)
    end

    local function throwDynamiteQuick()
        if not isSupported() then
            pcall(function() Library:Notify({ Title = "Westbound", Description = "Сервер не является Westbound", Time = 2 }) end)
            return false
        end
        if dynQuickBusy then return false end
        local char = LP and (getChar(LP) or LP.Character) or nil
        local hum = char and char:FindFirstChildOfClass("Humanoid") or nil
        local hrp = getRootPart(char)
        if not (char and hum and hrp) or hum.Health <= 0 then return false end

        local W = cfg().Westbound
        syncInfDynamite(W, char)

        local dynTool = findDynamiteTool(char)
        if not dynTool then
            pcall(function() Library:Notify({ Title = "Динамит", Description = "BIG Dynamite не найден в рюкзаке или руках", Time = 2 }) end)
            return false
        end
        local stock = getDynamiteStock()
        if not W.DynInfinite and stock ~= nil and stock <= 0 then
            pcall(function() Library:Notify({ Title = "Динамит", Description = "Динамит закончился (0 шт.)", Time = 2 }) end)
            return false
        end

        dynQuickBusy = true
        task.spawn(function()
            local cW = cfg().Westbound
            local cam = workspace.CurrentCamera
            local prevTool = nil
            local hadEquip = (dynTool.Parent == char)
            if not hadEquip then
                prevTool = char:FindFirstChildOfClass("Tool")
                pcall(function() dynTool.Enabled = true; hum:EquipTool(dynTool) end)
                local t0 = clock()
                while dynTool.Parent ~= char and (clock() - t0) < 0.45 do
                    task.wait()
                end
                task.wait(0.24)
            end

            if dynTool.Parent == char then
                ensureWorkspaceDynListeners(cW, char)
                local func = dynTool:FindFirstChild("Func")
                local burst = clamp(math.floor((cW.DynBurstCount or 1) + 0.5), 1, 5)
                local curStock = getDynamiteStock()
                if not cW.DynInfinite and curStock ~= nil then
                    burst = min(burst, curStock)
                end

                local clearedAll = true
                for i = 1, burst do
                    if dynTool.Parent ~= char then break end
                    syncInfDynamite(cW, char)
                    local part = (i == 1) and char:FindFirstChild("DynamitePart") or nil
                    if not part then
                        pcall(function() func:InvokeServer("CreateDynamite") end)
                        local w0 = clock()
                        while (clock() - w0) < 0.45 do
                            part = char:FindFirstChild("DynamitePart")
                            if part then break end
                            task.wait()
                        end
                    end

                    if part and part:IsA("BasePart") then
                        myThrownDynamites[part] = true
                        local tgt = (cW.DynMagnet ~= false) and findDynamiteTarget(cam, char, cW) or nil
                        trackedDynamites[part] = {
                            spawnedAt = clock(),
                            cursorPos = nil,
                            stuckTarget = tgt,
                            stickOffset = DEFAULT_STICK_OFFSET,
                            prepped = false,
                        }
                        pcall(function() func:InvokeServer("Light") end)

                        local dropCF = nil
                        if tgt then
                            dropCF = tgt.CFrame * DEFAULT_STICK_OFFSET
                        else
                            local dropPos = getCursorHitPos(cam, char, part)
                            if dropPos then
                                trackedDynamites[part].cursorPos = dropPos
                                dropCF = cfNew(dropPos)
                            end
                        end

                        prepDynamitePart(part)
                        trackedDynamites[part].prepped = true
                        pcall(function()
                            part.Parent = workspace
                            if dropCF then
                                part.CFrame = dropCF
                                part.AssemblyLinearVelocity = v3(0, 0, 0)
                                part.AssemblyAngularVelocity = v3(0, 0, 0)
                            end
                        end)
                        syncDynHeartbeat(cW)
                        pcall(function() func:InvokeServer("Throw") end)
                        prepDynamitePart(part)
                        if not clearNativeDynRef(dynTool, part) then
                            clearedAll = false
                        end
                    elseif cW.DynInfinite and (curStock == nil or curStock <= 0) then
                        if not dynServerBlockedNotified then
                            dynServerBlockedNotified = true
                            pcall(function() Library:Notify({ Title = "Динамит", Description = "Сервер не выдал динамит (серверный запас BIG Dynamite = 0)", Time = 3 }) end)
                        end
                        break
                    end
                    if i < burst then task.wait(0.06) end
                end

                if cW.DynRestoreWeapon ~= false and prevTool and prevTool.Parent == LP:FindFirstChildOfClass("Backpack") then
                    if not clearedAll then
                        task.wait(2.25)
                    else
                        task.wait(0.05)
                    end
                    if hum and hum.Health > 0 and prevTool.Parent then
                        pcall(function() hum:EquipTool(prevTool) end)
                    end
                end
            end
            dynQuickBusy = false
        end)
        return true
    end

    local function snapshotStats(gs)
        if type(gs) ~= "table" or origStats[gs] then return origStats[gs] end
        if not tryUnlock(gs) then return nil end
        local snap = {}
        for _, k in ipairs(STAT_KEYS) do
            local v = rawget(gs, k)
            snap[k] = (v == nil) and NIL or v
        end
        origStats[gs] = snap
        return snap
    end

    local function buildStateKey(W)
        return string.format("%s:%.2f:%s:%s:%s:%s:%s:%.2f:%s:%s:%.1f:%s:%.1f:%s:%s:%s",
            W.RapidFire and "1" or "0", clamp(W.FireMult or 3.0, 1.1, 10.0),
            W.FullAuto and "1" or "0", W.BypassFanCap ~= false and "1" or "0",
            W.NoShotCooldown and "1" or "0", W.InfClip and "1" or "0",
            W.FastReload and "1" or "0", clamp(W.ReloadMult or 3.0, 1.2, 12.0),
            W.InstantReload and "1" or "0",
            W.NoRecoil and "1" or "0", clamp(W.RecoilPct or 100, 10, 100),
            W.NoSpread and "1" or "0", clamp(W.SpreadPct or 100, 10, 100),
            W.NoEquipDelay and "1" or "0", W.NoForceZoom and "1" or "0",
            W.NoScopeOverlay and "1" or "0")
    end

    local function patchStatTable(gs, W, stateKey)
        if type(gs) ~= "table" then return end
        if patchedStatKey[gs] == stateKey then return end
        local snap = snapshotStats(gs)
        if not snap or not tryUnlock(gs) then return end

        local fireMult = clamp(W.FireMult or 3.0, 1.1, 10.0)
        local relMult = clamp(W.ReloadMult or 3.0, 1.2, 12.0)
        local recoilKeep = clamp(1 - (W.RecoilPct or 100) / 100, 0, 1)
        local spreadKeep = clamp(1 - (W.SpreadPct or 100) / 100, 0, 1)

        if snap.prepTime ~= NIL and type(snap.prepTime) == "number" then
            rawset(gs, "prepTime", W.RapidFire and max(0.01, snap.prepTime / fireMult) or snap.prepTime)
        end

        if W.FullAuto then
            rawset(gs, "AutoFire", true)
        else
            rawset(gs, "AutoFire", snap.AutoFire == NIL and nil or snap.AutoFire)
        end

        if snap.FanFire ~= NIL then
            if (W.BypassFanCap ~= false) and (W.RapidFire or W.FullAuto) then
                rawset(gs, "FanFire", false)
            else
                rawset(gs, "FanFire", snap.FanFire)
            end
        end

        if snap.ReloadSpeed ~= NIL and type(snap.ReloadSpeed) == "number" then
            if W.InstantReload then
                rawset(gs, "ReloadSpeed", 0)
            elseif W.FastReload then
                rawset(gs, "ReloadSpeed", max(0.02, snap.ReloadSpeed / relMult))
            else
                rawset(gs, "ReloadSpeed", snap.ReloadSpeed)
            end
        end

        if snap.ReloadAnimationSpeed ~= NIL and type(snap.ReloadAnimationSpeed) == "number" then
            if W.InstantReload then
                rawset(gs, "ReloadAnimationSpeed", max(snap.ReloadAnimationSpeed, 12))
            elseif W.FastReload then
                rawset(gs, "ReloadAnimationSpeed", min(30, snap.ReloadAnimationSpeed * relMult))
            else
                rawset(gs, "ReloadAnimationSpeed", snap.ReloadAnimationSpeed)
            end
        end

        for _, accKey in ipairs({ "HipFireAccuracy", "ZoomAccuracy", "Spread" }) do
            local sv = snap[accKey]
            if sv ~= NIL and type(sv) == "number" then
                rawset(gs, accKey, W.NoSpread and (sv * spreadKeep) or sv)
            end
        end

        if snap.camShakeResist ~= NIL and type(snap.camShakeResist) == "number" then
            if W.NoRecoil then
                if recoilKeep <= 0.005 then
                    rawset(gs, "camShakeResist", 999999)
                else
                    rawset(gs, "camShakeResist", snap.camShakeResist / recoilKeep)
                end
            else
                rawset(gs, "camShakeResist", snap.camShakeResist)
            end
        end

        for _, eqKey in ipairs({ "EquipDelay", "equipTime" }) do
            local sv = snap[eqKey]
            if sv ~= NIL and type(sv) == "number" then
                rawset(gs, eqKey, W.NoEquipDelay and 0 or sv)
            end
        end

        if snap.ForceZoom ~= NIL then
            rawset(gs, "ForceZoom", W.NoForceZoom and false or snap.ForceZoom)
        end

        if snap.MaxShots ~= NIL and type(snap.MaxShots) == "number" then
            rawset(gs, "MaxShots", snap.MaxShots)
        end

        patchedStatKey[gs] = stateKey
    end

    local function patchGunObj(obj, W, stateKey)
        if type(obj) ~= "table" then return end
        local gs = rawget(obj, "GunStats")
        if type(gs) == "table" then
            patchStatTable(gs, W, stateKey)
        end
        if patchedObjKey[obj] == stateKey then return end
        if not origObjMeta[obj] then
            origObjMeta[obj] = {
                shakeCam = rawget(obj, "shakeCam"),
                hasCustom = (rawget(obj, "shakeCam") ~= nil),
            }
        end
        local meta = origObjMeta[obj]
        if W.NoRecoil and (W.RecoilPct or 100) >= 100 then
            rawset(obj, "shakeCam", noopShake)
        else
            rawset(obj, "shakeCam", meta.hasCustom and meta.shakeCam or nil)
        end
        if not W.InfClip and type(gs) == "table" then
            local snap = origStats[gs]
            local origMax = (snap and snap.MaxShots ~= NIL and type(snap.MaxShots) == "number") and snap.MaxShots or rawget(gs, "MaxShots")
            local curShots = rawget(obj, "Shots")
            if type(origMax) == "number" and type(curShots) == "number" and curShots > origMax then
                rawset(obj, "Shots", origMax)
                local curLbl = rawget(obj, "CurrentAmmo")
                if typeof(curLbl) == "Instance" and curLbl:IsA("TextLabel") then
                    pcall(function() curLbl.Text = tostring(origMax) end)
                end
            end
        end
        patchedObjKey[obj] = stateKey
    end

    local function ensureGlobalStats()
        if globalGunStats then return globalGunStats end
        if globalTried then return nil end
        globalTried = true
        local gsFolder = getGS()
        local gsMod = gsFolder and gsFolder:FindFirstChild("GunStats")
        local reqFn = getReqFn()
        if gsMod and gsMod:IsA("ModuleScript") and reqFn then
            local okM, tbl = pcall(reqFn, gsMod)
            if okM and type(tbl) == "table" then
                globalGunStats = tbl
            end
        end
        return globalGunStats
    end

    local function collectNeededTools(char)
        local needed = {}
        local count = 0
        if char then
            for _, ch in ipairs(char:GetChildren()) do
                if isWestboundGunTool(ch) and not gunObjs[ch] then
                    needed[ch] = true
                    count += 1
                end
            end
        end
        local bp = LP and LP:FindFirstChildOfClass("Backpack")
        if bp then
            for _, ch in ipairs(bp:GetChildren()) do
                if isWestboundGunTool(ch) and not gunObjs[ch] then
                    needed[ch] = true
                    count += 1
                end
            end
        end
        return needed, count
    end

    local function startAsyncGcScan(char)
        if scanRunning then return end
        local api = getApi()
        if not api.getgc then return end
        local needed, remain = collectNeededTools(char)
        if remain <= 0 then return end

        scanRunning = true
        lastGcScanAt = clock()
        local myGen = scanGen

        task.spawn(function()
            local okG, objs = pcall(api.getgc, true)
            if myGen ~= scanGen or isUnloaded then
                scanRunning = false
                return
            end
            if okG and type(objs) == "table" then
                local sliceT = clock()
                for i = 1, #objs do
                    if (i % 900) == 0 and (clock() - sliceT) > 0.0025 then
                        task.wait()
                        sliceT = clock()
                        if myGen ~= scanGen or isUnloaded then
                            scanRunning = false
                            return
                        end
                    end
                    local obj = objs[i]
                    if type(obj) == "table" then
                        local tl = rawget(obj, "Tool")
                        if typeof(tl) == "Instance" and tl:IsA("Tool") and rawget(obj, "GunStats") ~= nil then
                            gunObjs[tl] = obj
                            if needed[tl] then
                                needed[tl] = nil
                                remain -= 1
                                if remain <= 0 then
                                    break
                                end
                            end
                        end
                    end
                end
            end
            scanRunning = false
            lastStateKey = nil
        end)
    end

    local function restoreGunsOnly()
        scanGen += 1
        scanRunning = false
        for gs, snap in pairs(origStats) do
            if type(gs) == "table" and tryUnlock(gs) then
                for k, origVal in pairs(snap) do
                    rawset(gs, k, (origVal == NIL) and nil or origVal)
                end
            end
        end
        for tool, obj in pairs(gunObjs) do
            if type(obj) == "table" then
                local meta = origObjMeta[obj]
                if meta then
                    rawset(obj, "shakeCam", meta.hasCustom and meta.shakeCam or nil)
                end
                local gs = rawget(obj, "GunStats")
                local snap = gs and origStats[gs]
                local origMax = (snap and snap.MaxShots ~= NIL and type(snap.MaxShots) == "number") and snap.MaxShots or (gs and rawget(gs, "MaxShots"))
                local curShots = rawget(obj, "Shots")
                if type(origMax) == "number" and type(curShots) == "number" and curShots > origMax then
                    rawset(obj, "Shots", origMax)
                    local curLbl = rawget(obj, "CurrentAmmo")
                    if typeof(curLbl) == "Instance" and curLbl:IsA("TextLabel") then
                        pcall(function() curLbl.Text = tostring(origMax) end)
                    end
                end
            end
        end
        for sg, origEn in pairs(scopedGuis) do
            if typeof(sg) == "Instance" and sg.Parent then
                pcall(function() sg.Enabled = origEn end)
            end
        end
        table.clear(scopedGuis)
        table.clear(patchedStatKey)
        lastStateKey = nil
    end

    local function restoreAll()
        restoreGunsOnly()
        disconnectWorkspaceDynListeners()
        restoreDynStock()
        dynQuickBusy = false
    end

    local function patchAllKnown(W, stateKey)
        local gsTbl = ensureGlobalStats()
        if type(gsTbl) == "table" then
            for _, v in next, gsTbl do
                if type(v) == "table" and (rawget(v, "GunType") ~= nil or rawget(v, "prepTime") ~= nil) then
                    patchStatTable(v, W, stateKey)
                end
            end
        end
        for tool, obj in pairs(gunObjs) do
            if typeof(tool) == "Instance" and tool.Parent then
                patchGunObj(obj, W, stateKey)
            end
        end
    end

    local function applyLiveToolState(obj, W)
        if type(obj) ~= "table" then return end
        local gs = rawget(obj, "GunStats")

        if W.NoScopeOverlay and type(gs) == "table" then
            local sg = rawget(gs, "ScopeGui")
            if typeof(sg) == "Instance" and sg:IsA("LayerCollector") then
                if scopedGuis[sg] == nil then
                    scopedGuis[sg] = sg.Enabled
                end
                if sg.Enabled then
                    pcall(function() sg.Enabled = false end)
                end
            end
            local sc = rawget(gs, "Scope")
            if typeof(sc) == "Instance" and sc:IsA("GuiObject") and sc.Visible then
                pcall(function() sc.Visible = false end)
            end
        else
            local sg = type(gs) == "table" and rawget(gs, "ScopeGui")
            if typeof(sg) == "Instance" and scopedGuis[sg] ~= nil then
                pcall(function() sg.Enabled = scopedGuis[sg] end)
                scopedGuis[sg] = nil
            end
        end

        local now = clock()
        local curShots = rawget(obj, "Shots")

        if W.InfClip then
            local snap = type(gs) == "table" and origStats[gs]
            local origMax = (snap and snap.MaxShots ~= NIL and type(snap.MaxShots) == "number") and snap.MaxShots
                or (type(gs) == "table" and type(rawget(gs, "MaxShots")) == "number" and rawget(gs, "MaxShots")) or 1
            local ammoVal = rawget(obj, "AmmoVal")
            local reserve = (typeof(ammoVal) == "Instance" and ammoVal:IsA("ValueBase") and type(ammoVal.Value) == "number") and ammoVal.Value or 0
            local clipObj = (typeof(ammoVal) == "Instance") and ammoVal:FindFirstChild("Clip") or nil
            local serverClip = (clipObj and clipObj:IsA("ValueBase") and type(clipObj.Value) == "number") and clipObj.Value or nil
            local useAmmoEv = getUseAmmoEvent()

            local st = infClipState[obj]
            if not st then
                st = { sentAt = 0, lastShots = curShots }
                infClipState[obj] = st
            end

            if type(curShots) == "number" and curShots < origMax and reserve > 0 and useAmmoEv then
                if (now - st.sentAt) >= 0.04 and (serverClip == nil or serverClip < origMax or curShots < (st.lastShots or origMax)) then
                    local need = min(origMax - curShots, reserve)
                    if need > 0 then
                        if type(gs) == "table" and rawget(gs, "FullReload") then
                            pcall(function() useAmmoEv:FireServer(ammoVal, need) end)
                        else
                            for _ = 1, need do
                                pcall(function() useAmmoEv:FireServer(ammoVal) end)
                            end
                        end
                        st.sentAt = now
                    end
                end

                local syncedShots = nil
                local elapsed = now - st.sentAt
                if serverClip ~= nil then
                    if serverClip > curShots and elapsed >= 0.06 then
                        syncedShots = min(origMax, serverClip)
                    end
                elseif elapsed >= 0.08 then
                    syncedShots = min(origMax, curShots + min(origMax - curShots, reserve))
                end

                if syncedShots and syncedShots > curShots then
                    rawset(obj, "Shots", syncedShots)
                    curShots = syncedShots
                    local curLbl = rawget(obj, "CurrentAmmo")
                    if typeof(curLbl) == "Instance" and curLbl:IsA("TextLabel") then
                        pcall(function() curLbl.Text = tostring(syncedShots) end)
                    end
                end

                if rawget(obj, "reloading") == true and (curShots > 0 or (now - st.sentAt) < 0.5) then
                    rawset(obj, "reloading", false)
                    rawset(obj, "cancelReloading", true)
                    rawset(obj, "reloadManual", false)
                end
            end
            st.lastShots = curShots
        end

        if W.NoShotCooldown and W.RapidFire then
            if rawget(obj, "shotDebounce") == true and type(curShots) == "number" and curShots > 0 then
                if (now - (lastDebClearAt[obj] or 0)) >= 0.045 then
                    lastDebClearAt[obj] = now
                    rawset(obj, "shotDebounce", false)
                end
            end
        end
    end

    local function update(dt)
        local W = cfg().Westbound
        if not isSupported() then return end

        local char = (LP and (getChar(LP) or LP.Character)) or nil
        local cam = workspace.CurrentCamera
        stepDynamiteSystem(W, char, cam)

        if not hasAnyGunModEnabled(W) then
            if lastStateKey ~= nil then
                restoreGunsOnly()
            end
            return
        end

        local stateKey = buildStateKey(W)
        local now = clock()

        if stateKey ~= lastStateKey or (now - lastFullScanAt) >= 1.0 then
            lastStateKey = stateKey
            lastFullScanAt = now
            patchAllKnown(W, stateKey)
        end

        local eqTool = char and char:FindFirstChildOfClass("Tool") or nil
        local eqUnmapped = (eqTool ~= nil and isWestboundGunTool(eqTool) and gunObjs[eqTool] == nil)
        local gcCooldown = eqUnmapped and 1.5 or 5.0
        if (not scanRunning) and (now - lastGcScanAt) >= gcCooldown then
            local _, unmapped = collectNeededTools(char)
            if unmapped > 0 then
                startAsyncGcScan(char)
            end
        end

        if eqTool and isWestboundGunTool(eqTool) then
            local obj = gunObjs[eqTool]
            if obj then
                if patchedObjKey[obj] ~= stateKey then
                    patchGunObj(obj, W, stateKey)
                end
                applyLiveToolState(obj, W)
            end
        end
    end

    local function rescan()
        if not isSupported() then return 0 end
        globalTried = false
        globalGunStats = nil
        table.clear(gunObjs)
        table.clear(patchedStatKey)
        lastStateKey = nil
        lastGcScanAt = -10
        local char = (LP and (getChar(LP) or LP.Character)) or nil
        startAsyncGcScan(char)
        if hasAnyGunModEnabled(cfg().Westbound) then
            patchAllKnown(cfg().Westbound, buildStateKey(cfg().Westbound))
        end
        local cnt = 0
        for _ in pairs(origStats) do cnt += 1 end
        return cnt
    end

    local function getStatusText()
        if not isSupported() then
            return "Статус: Westbound не обнаружен на этом сервере (GunScripts отсутствует). Модуль в режиме ожидания."
        end
        local hooked = 0
        for tl, obj in pairs(gunObjs) do
            if typeof(tl) == "Instance" and tl.Parent and obj then hooked += 1 end
        end
        local dynStock = getDynamiteStock()
        local dynStr = dynStock ~= nil and (" | Динамит: " .. tostring(dynStock) .. (cfg().Westbound.DynInfinite and " (Inf)" or " шт.")) or ""
        local char = (LP and (getChar(LP) or LP.Character)) or nil
        local eq = char and char:FindFirstChildOfClass("Tool") or nil
        if eq and isWestboundGunTool(eq) then
            local obj = gunObjs[eq]
            local gs = obj and rawget(obj, "GunStats")
            if type(gs) == "table" then
                local pt = rawget(gs, "prepTime")
                local rs = rawget(gs, "ReloadSpeed")
                local sh = rawget(obj, "Shots")
                local mx = rawget(gs, "MaxShots")
                return string.format("Игра: Westbound | Ствол: %s | Патроны: %s/%s | Задержка: %.2fs | Перезарядка: %.2fs | Стволов: %d%s",
                    eq.Name, tostring(sh or "?"), tostring(mx or "?"),
                    type(pt) == "number" and pt or 0,
                    type(rs) == "number" and rs or 0,
                    hooked, dynStr)
            end
            local bindHint = hasAnyGunModEnabled(cfg().Westbound) and "привязка..." or "включите любой мод оружия"
            return string.format("Игра: Westbound | Ствол: %s (%s) | Стволов: %d%s", eq.Name, bindHint, hooked, dynStr)
        end
        return string.format("Игра: Westbound обнаружен | Стволов привязано: %d%s", hooked, dynStr)
    end

    return {
        isSupported = isSupported,
        isModActive = isModActive,
        isDynActive = isDynActive,
        throwDynamiteQuick = throwDynamiteQuick,
        update = update,
        rescan = rescan,
        reset = restoreAll,
        cleanup = restoreAll,
        getStatusText = getStatusText,
    }
end)()
