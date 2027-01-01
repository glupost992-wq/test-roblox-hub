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
    local wsAnimalConn = nil
    local trackedDynamites = {}
    local myThrownDynamites = setmetatable({}, { __mode = "k" })
    local animalPool = setmetatable({}, { __mode = "k" })
    local animalPoolSeeded = false
    local dynHighlights = {}
    local dynQuickBusy = false
    local dynLastAnimAt = 0
    local origDynStock = setmetatable({}, { __mode = "k" })
    local dynServerBlockedNotified = false
    local DEFAULT_STICK_OFFSET = cfNew(0, 0.1, -0.42) * cfAng(0.25, 0, 0)
    local ANIMAL_STICK_OFFSET = cfNew(0, 0.15, 0)

    local scanRunning = false
    local lastGcScanAt = -10
    local scanGen = 0
    local lastStateKey = nil
    local lastFullScanAt = 0
    local useAmmoEventCache = nil
    local useAmmoTriedAt = -10
    local changePropEventCache = nil
    local changePropTriedAt = -10
    local infClipState = setmetatable({}, { __mode = "k" })
    local lastDebClearAt = setmetatable({}, { __mode = "k" })

    local origVisProps = setmetatable({}, { __mode = "k" })
    local serverSentProps = setmetatable({}, { __mode = "k" })
    local lastLocalVisT = setmetatable({}, { __mode = "k" })
    local animalHighlights = {}
    local lastServerVisSyncAt = 0
    local visLastRainbowSentAt = 0
    local lastVisChar = nil
    local cpSigMode = nil
    local cpHintShownAt = 0
    local cpBodyProbePart = nil
    local cpBodyProbeSentAt = 0
    local cpBodyProbeWarned = false

    local robEventCache = nil
    local robEventTriedAt = -10
    local robGcScanning = false
    local chestVisuals = {}
    local lastChestFireAt = setmetatable({}, { __mode = "k" })
    local lastChestVisUpdateAt = 0
    local chestFarmBusy = false
    local chestQuickBusy = false
    local chestFarmGen = 0
    local MAT_ENUM = {
        Neon = Enum.Material.Neon,
        ForceField = Enum.Material.ForceField,
        Glass = Enum.Material.Glass,
        Foil = Enum.Material.Foil,
        Ice = Enum.Material.Ice,
        SmoothPlastic = Enum.Material.SmoothPlastic,
    }

    local function noopShake() end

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

    local function getUseAmmoEvent()
        if useAmmoEventCache and useAmmoEventCache.Parent then return useAmmoEventCache end
        local now = clock()
        if (now - useAmmoTriedAt) < 2.0 then return nil end
        useAmmoTriedAt = now
        local gsFolder = getGS()
        if gsFolder then
            local events = gsFolder:FindFirstChild("Events")
            if events then
                local ev = events:FindFirstChild("UseAmmo") or events:FindFirstChild("useAmmoEvent")
                if ev and ev:IsA("RemoteEvent") then
                    useAmmoEventCache = ev
                    return ev
                end
            end
        end
        if rsCache then
            local ev = rsCache:FindFirstChild("UseAmmo", true) or rsCache:FindFirstChild("useAmmoEvent", true)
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
            local ev = ok and type(gv) == "table" and type(gv.Events) == "table" and (gv.Events.useAmmoEvent or gv.Events.UseAmmo)
            if typeof(ev) == "Instance" and ev:IsA("RemoteEvent") then
                useAmmoEventCache = ev
                return ev
            end
        end
        return nil
    end

    local function observeChangeProp(a1, a2, a3)
        if cpSigMode ~= nil then return end
        local detected = nil
        if typeof(a1) == "Instance" then
            if type(a2) == "string" then
                detected = "prop_val"
            elseif type(a2) == "table" then
                detected = "prop_tbl"
            end
        elseif type(a1) == "string" and typeof(a2) == "Instance" then
            detected = "val_inst"
        elseif type(a1) == "table" then
            if typeof(a1[1]) == "Instance" and type(a1[2]) == "string" then
                detected = "arr_single"
            elseif type(a1[1]) == "table" and typeof(a1[1][1]) == "Instance" then
                detected = "arr_batch"
            end
        end
        if detected then
            cpSigMode = detected
            table.clear(serverSentProps)
            lastServerVisSyncAt = 0
        end
    end

    local function getChangePropEvent()
        if changePropEventCache and changePropEventCache.Parent then
            Module._cpEvent = changePropEventCache
            Module._cpObserver = observeChangeProp
            return changePropEventCache
        end
        local now = clock()
        if (now - changePropTriedAt) < 2.0 then return nil end
        changePropTriedAt = now
        local foundEv = nil
        local gsFolder = getGS()
        if gsFolder then
            local events = gsFolder:FindFirstChild("Events")
            if events then
                local ev = events:FindFirstChild("ChangeProperty") or events:FindFirstChild("ChangePropertyEvent")
                if ev and ev:IsA("RemoteEvent") then
                    foundEv = ev
                end
            end
        end
        if not foundEv and rsCache then
            local ev = rsCache:FindFirstChild("ChangeProperty", true) or rsCache:FindFirstChild("ChangePropertyEvent", true)
            if ev and ev:IsA("RemoteEvent") then
                foundEv = ev
            end
        end
        if not foundEv then
            local glm = gsFolder and gsFolder:FindFirstChild("GunLocalModule")
            local gvMod = glm and glm:FindFirstChild("GunVariables")
            local reqFn = getReqFn()
            if gvMod and gvMod:IsA("ModuleScript") and reqFn then
                local ok, gv = pcall(reqFn, gvMod)
                local ev = ok and type(gv) == "table" and type(gv.Events) == "table" and (gv.Events.ChangePropertyEvent or gv.Events.ChangeProperty)
                if typeof(ev) == "Instance" and ev:IsA("RemoteEvent") then
                    foundEv = ev
                end
            end
        end
        if foundEv then
            changePropEventCache = foundEv
            Module._cpEvent = foundEv
            Module._cpObserver = observeChangeProp
            return foundEv
        end
        return nil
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

    local function hasAnyVisModEnabled(W)
        if type(W) ~= "table" then return false end
        return W.ServerInvisible == true
            or W.ServerInvisGun == true
            or W.GunVisual == true
            or W.CharVisual == true
            or W.AnimalESP == true
    end

    local function hasAnyChestModEnabled(W)
        if type(W) ~= "table" then return false end
        return W.ChestESP == true
            or W.ChestInstantLoot == true
            or W.ChestAutoFarm == true
    end

    local function isModActive()
        if not isSupported() then return false end
        return hasAnyGunModEnabled(cfg().Westbound)
    end

    local function isDynActive()
        if not isSupported() then return false end
        return hasAnyDynModEnabled(cfg().Westbound)
    end

    local function isVisActive()
        if not isSupported() then return false end
        return hasAnyVisModEnabled(cfg().Westbound)
    end

    local function isChestActive()
        if not isSupported() then return false end
        return hasAnyChestModEnabled(cfg().Westbound)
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
            local weld = part:FindFirstChild("DynamiteWeld")
            if weld and (weld:IsA("Weld") or weld:IsA("WeldConstraint") or weld:IsA("JointInstance") or weld:IsA("Constraint")) then
                if weld.Enabled then
                    weld.Enabled = false
                end
            end
            part.CanCollide = false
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
                task.defer(function()
                    if isUnloaded or not ch.Parent then return end
                    local lpChar = LP and (getChar(LP) or LP.Character)
                    registerWorkspaceDynamite(ch, cfg().Westbound, lpChar)
                end)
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

    local function disconnectWorkspaceDynListeners(forceAnimal)
        if wsDynConn then safeDestroy(wsDynConn); wsDynConn = nil end
        if wsDynRemConn then safeDestroy(wsDynRemConn); wsDynRemConn = nil end
        if hbDynConn then safeDestroy(hbDynConn); hbDynConn = nil end
        if forceAnimal or not cfg().Westbound.AnimalESP then
            if wsAnimalConn then safeDestroy(wsAnimalConn); wsAnimalConn = nil end
            animalPoolSeeded = false
            table.clear(animalPool)
        end
        table.clear(trackedDynamites)
        clearDynHighlights()
    end

    local ANIMAL_FOLDER_NAMES = {
        animals = true, wildlife = true, mobs = true, creatures = true,
        monsters = true, npcs = true, enemies = true, bandits = true,
        hunting = true, bears = true, bison = true, deer = true, wolves = true,
    }
    local BAD_ANIMAL_PARENTS = {
        ignore = true, debris = true, effects = true, lobby = true, shop = true,
        viewmodels = true, viewmodel = true, props = true, furniture = true, ui = true,
        camera = true, lighting = true, templates = true, storage = true, statues = true,
        tools = true, items = true, weapons = true, guns = true, loot = true, drops = true,
        horses = true, horse = true, wagons = true, trains = true, ragdolls = true,
        dead = true, deadbody = true, deadbodies = true, corpses = true, corpse = true,
        accessories = true, inventory = true, backpack = true,
    }

    local function isInAnimalFolder(m)
        local p = m and m.Parent
        for _ = 1, 3 do
            if not p or p == workspace then break end
            if ANIMAL_FOLDER_NAMES[string.lower(p.Name)] then return true end
            p = p.Parent
        end
        return false
    end

    local function hasBadAnimalAncestor(m, myChar)
        if not m or typeof(m) ~= "Instance" or not m.Parent or not m:IsA("Model") then return true end
        if m == myChar or (myChar and m:IsDescendantOf(myChar)) then return true end
        if Players:GetPlayerFromCharacter(m) then return true end
        local cam = workspace.CurrentCamera
        if cam and (m == cam or m:IsDescendantOf(cam)) then return true end
        local p = m.Parent
        for _ = 1, 5 do
            if not p or p == workspace then break end
            if p:IsA("Tool") or p:IsA("HopperBin") or p:IsA("Accessory") or p:IsA("Camera")
                or p:IsA("Backpack") or p:IsA("ReplicatedStorage") then
                return true
            end
            if p:IsA("Model") and (p:FindFirstChildOfClass("Humanoid") or Players:GetPlayerFromCharacter(p)) then
                return true
            end
            if BAD_ANIMAL_PARENTS[string.lower(p.Name)] then return true end
            p = p.Parent
        end
        if m:FindFirstChildWhichIsA("Seat", true) or m:FindFirstChildWhichIsA("VehicleSeat", true) then
            return true
        end
        local ov = m:FindFirstChild("Player")
        if ov and ov:IsA("ObjectValue") and ov.Value and ov.Value:IsA("Player") then
            return true
        end
        return false
    end

    local function tryTrackAnimalInst(inst, myChar)
        if not inst or not inst.Parent then return end
        local m = nil
        if inst:IsA("Model") then
            if isInAnimalFolder(inst)
                or inst:FindFirstChildOfClass("Humanoid")
                or type(inst:GetAttribute("Health")) == "number"
                or type(inst:GetAttribute("HP")) == "number" then
                m = inst
            end
        elseif inst:IsA("Humanoid") then
            m = inst:FindFirstAncestorOfClass("Model")
        elseif (inst:IsA("NumberValue") or inst:IsA("IntValue"))
            and (inst.Name == "Health" or inst.Name == "HP" or inst.Name == "CurrentHealth" or inst.Name == "CurHP") then
            m = inst.Parent and (inst.Parent:IsA("Model") and inst.Parent or inst.Parent:FindFirstAncestorOfClass("Model")) or nil
        end
        if m and not animalPool[m] and not hasBadAnimalAncestor(m, myChar) then
            animalPool[m] = true
        end
    end

    local function ensureAnimalPool(myChar)
        if not wsAnimalConn then
            wsAnimalConn = workspace.DescendantAdded:Connect(function(inst)
                if isUnloaded or not hasAnyDynModEnabled(cfg().Westbound) then return end
                local lpChar = LP and (getChar(LP) or LP.Character)
                tryTrackAnimalInst(inst, lpChar)
            end)
        end
        if not animalPoolSeeded then
            animalPoolSeeded = true
            for _, inst in ipairs(workspace:GetDescendants()) do
                tryTrackAnimalInst(inst, myChar)
            end
        end
    end

    local function isAnimalModelAlive(m)
        if not (m and m.Parent) then return false end
        local hum = m:FindFirstChildOfClass("Humanoid") or m:FindFirstChildWhichIsA("Humanoid", true)
        local _, _, alive, knownHp = Module.getHealth(m, hum)
        if knownHp then return alive end
        if isInAnimalFolder(m) then
            return (m:GetAttribute("Dead") ~= true) and (m:FindFirstChild("Dead") == nil)
        end
        return false
    end

    local function findTargetBodyPart(ch)
        if not (ch and ch.Parent) then return nil end
        local p = ch:FindFirstChild("UpperTorso")
            or ch:FindFirstChild("Torso")
            or ch:FindFirstChild("HumanoidRootPart")
            or ch:FindFirstChild("Chest")
            or ch:FindFirstChild("Body")
            or ch:FindFirstChild("Head")
            or (ch:IsA("Model") and ch.PrimaryPart)
        if isPartValid(p) then return p end
        for _, desc in ipairs(ch:GetDescendants()) do
            if desc:IsA("BasePart") and desc.Transparency < 1 then
                return desc
            end
        end
        return ch:FindFirstChildWhichIsA("BasePart", true)
    end

    local function findDynamiteTarget(cam, myChar, W)
        local myRoot = getRootPart(myChar)
        local myPos = myRoot and partPos(myRoot) or (cam and cam.CFrame.Position) or v3()
        local maxDist = clamp(W.DynMaxDist or 800, 40, 2000)
        local mode = W.DynTargetMode or "Прицел (FOV)"
        local teamCheck = (W.DynTeamCheck ~= false)
        local targetAnimals = (W.DynTargetAnimals ~= false)

        if mode == "Цель Aimbot/PvP" then
            local cand = (Combat and Combat.getTarget and Combat.getTarget()) or (Aimbot and Aimbot.getTarget and Aimbot.getTarget())
            if cand and cand ~= LP then
                local isPlr = typeof(cand) == "Instance" and cand:IsA("Player")
                local ch = isPlr and (getChar(cand) or cand.Character) or (typeof(cand) == "Instance" and cand:IsA("Model") and cand or nil)
                if ch and ch.Parent and ch ~= myChar then
                    local hum = ch:FindFirstChildOfClass("Humanoid") or ch:FindFirstChildWhichIsA("Humanoid", true)
                    local _, _, alive = Module.getHealth(ch, hum)
                    local blocked = isPlr and teamCheck and ((Module.isEntryTeammate and Module.isEntryTeammate(cand, ch)) or (Module.isWhitelisted and Module.isWhitelisted(cand, ch)))
                    if alive and not blocked then
                        local part = findTargetBodyPart(ch)
                        if isPartValid(part) and (partPos(part) - myPos).Magnitude <= maxDist then
                            return part, not isPlr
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
        local bestIsAnimal = false
        local use3D = (mode == "Ближайший (3D)")

        local function scorePart(part, isAnimal)
            local pos = partPos(part)
            local dist = (pos - myPos).Magnitude
            if dist > maxDist then return end
            if use3D or not cam then
                if dist < bestScore then
                    bestScore = dist
                    bestPart = part
                    bestIsAnimal = isAnimal
                end
            else
                local sp, onScr = cam:WorldToViewportPoint(pos)
                local fovDist = onScr and sqrt((sp.X - centerX)^2 + (sp.Y - centerY)^2) or (10000 + dist)
                if fovDist < bestScore then
                    bestScore = fovDist
                    bestPart = part
                    bestIsAnimal = isAnimal
                end
            end
        end

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local ch = getChar(plr) or plr.Character
                if ch and ch.Parent then
                    local hum = ch:FindFirstChildOfClass("Humanoid")
                    local _, _, alive = Module.getHealth(ch, hum)
                    if alive and not (teamCheck and ((Module.isEntryTeammate and Module.isEntryTeammate(plr, ch)) or (Module.isWhitelisted and Module.isWhitelisted(plr, ch)))) then
                        local part = findTargetBodyPart(ch)
                        if isPartValid(part) then
                            scorePart(part, false)
                        end
                    end
                end
            end
        end

        if targetAnimals then
            ensureAnimalPool(myChar)
            for m in pairs(animalPool) do
                if typeof(m) ~= "Instance" or not m.Parent or not m:IsDescendantOf(workspace) or hasBadAnimalAncestor(m, myChar) then
                    animalPool[m] = nil
                elseif isAnimalModelAlive(m) then
                    local part = findTargetBodyPart(m)
                    if isPartValid(part) then
                        scorePart(part, true)
                    end
                end
            end
        end

        return bestPart, bestIsAnimal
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
        local ch = part:FindFirstAncestorOfClass("Model") or part.Parent
        if not (ch and ch.Parent) then return false end
        local hum = ch:FindFirstChildOfClass("Humanoid") or ch:FindFirstChildWhichIsA("Humanoid", true)
        if hum then
            local _, _, alive = Module.getHealth(ch, hum)
            return alive
        end
        local _, _, alive, knownHp = Module.getHealth(ch, nil)
        if knownHp then return alive end
        if isInAnimalFolder(ch) then
            return (ch:GetAttribute("Dead") ~= true) and (ch:FindFirstChild("Dead") == nil)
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
                    if (not info.prepped) or ((now - (info.spawnedAt or 0)) < 0.4) then
                        prepDynamitePart(part)
                        info.prepped = true
                    end
                    if not isTargetPartAlive(info.stuckTarget) then
                        local newTgt, isAnimal = findDynamiteTarget(cam, char, W)
                        info.stuckTarget = newTgt
                        info.stickOffset = isAnimal and ANIMAL_STICK_OFFSET or DEFAULT_STICK_OFFSET
                    end
                    local tgt = info.stuckTarget
                    if tgt then
                        local offset = info.stickOffset or DEFAULT_STICK_OFFSET
                        local tgtVel = v3(0, 0, 0)
                        pcall(function() tgtVel = tgt.AssemblyLinearVelocity end)
                        pcall(function()
                            part.CanCollide = false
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
                        local tgt, isAnimal = nil, false
                        if cW.DynMagnet ~= false then
                            tgt, isAnimal = findDynamiteTarget(cam, char, cW)
                        end
                        local off = isAnimal and ANIMAL_STICK_OFFSET or DEFAULT_STICK_OFFSET
                        trackedDynamites[part] = {
                            spawnedAt = clock(),
                            cursorPos = nil,
                            stuckTarget = tgt,
                            stickOffset = off,
                            prepped = false,
                        }
                        pcall(function() func:InvokeServer("Light") end)

                        local dropCF = nil
                        if tgt then
                            dropCF = tgt.CFrame * off
                        else
                            local dropPos = getCursorHitPos(cam, char, part)
                            if dropPos then
                                trackedDynamites[part].cursorPos = dropPos
                                dropCF = cfNew(dropPos)
                            end
                        end

                        pcall(function()
                            local att0 = part:FindFirstChild("Attachment")
                            local rootAtt = hrp and hrp:FindFirstChild("RootRigAttachment")
                            if att0 and rootAtt and not part:FindFirstChildOfClass("RopeConstraint") then
                                local rope = Instance.new("RopeConstraint")
                                rope.Attachment0 = att0
                                rope.Attachment1 = rootAtt
                                rope.Length = 10000
                                rope.Visible = false
                                rope.Parent = part
                            end
                            part.Parent = workspace
                            part.CanCollide = false
                            local weld = part:FindFirstChild("DynamiteWeld")
                            if weld then weld.Enabled = false end
                            if dropCF then
                                part.CFrame = dropCF
                                part.AssemblyLinearVelocity = v3(0, 0, 0)
                                part.AssemblyAngularVelocity = v3(0, 0, 0)
                            end
                        end)
                        pcall(function() func:InvokeServer("Throw") end)
                        prepDynamitePart(part)
                        trackedDynamites[part].prepped = true
                        syncDynHeartbeat(cW)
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
                rawset(gs, "ReloadSpeed", (snap.ReloadSpeed <= 0) and 0 or 0.01)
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
                if W.NoSpread then
                    rawset(gs, accKey, (sv <= 0) and 0 or max(0.001, sv * spreadKeep))
                else
                    rawset(gs, accKey, sv)
                end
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
                reloadGun = rawget(obj, "reloadGun"),
                hasReloadGun = (rawget(obj, "reloadGun") ~= nil),
                cycleZoom = rawget(obj, "cycleZoom"),
                hasCycleZoom = (rawget(obj, "cycleZoom") ~= nil),
            }
        end
        local meta = origObjMeta[obj]
        if W.NoRecoil and (W.RecoilPct or 100) >= 100 then
            rawset(obj, "shakeCam", noopShake)
        else
            rawset(obj, "shakeCam", meta.hasCustom and meta.shakeCam or nil)
        end
        if W.InfClip then
            local mt = getmetatable(obj)
            local baseReload = meta.hasReloadGun and meta.reloadGun or (type(mt) == "table" and rawget(mt, "reloadGun"))
            if type(baseReload) == "function" then
                rawset(obj, "reloadGun", function(self, ...)
                    local av = rawget(self, "AmmoVal")
                    local res = (typeof(av) == "Instance" and av:IsA("ValueBase") and type(av.Value) == "number") and av.Value or 0
                    if cfg().Westbound.InfClip and res > 0 and rawget(self, "reloadManual") ~= true then
                        rawset(self, "reloading", false)
                        rawset(self, "cancelReloading", true)
                        return
                    end
                    return baseReload(self, ...)
                end)
            end
            local baseZoom = meta.hasCycleZoom and meta.cycleZoom or (type(mt) == "table" and rawget(mt, "cycleZoom"))
            if type(baseZoom) == "function" then
                rawset(obj, "cycleZoom", function(self, zoomOn, ...)
                    if not zoomOn and cfg().Westbound.InfClip and rawget(self, "reloading") == true and rawget(self, "reloadManual") ~= true then
                        local av = rawget(self, "AmmoVal")
                        local res = (typeof(av) == "Instance" and av:IsA("ValueBase") and type(av.Value) == "number") and av.Value or 0
                        if res > 0 then return end
                    end
                    return baseZoom(self, zoomOn, ...)
                end)
            end
        else
            rawset(obj, "reloadGun", meta.hasReloadGun and meta.reloadGun or nil)
            rawset(obj, "cycleZoom", meta.hasCycleZoom and meta.cycleZoom or nil)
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
                    rawset(obj, "reloadGun", meta.hasReloadGun and meta.reloadGun or nil)
                    rawset(obj, "cycleZoom", meta.hasCycleZoom and meta.cycleZoom or nil)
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

    local function clearAnimalHighlights()
        for m, hl in pairs(animalHighlights) do
            safeDestroy(hl)
            animalHighlights[m] = nil
        end
    end

    local function fireChangeProp(ev, inst, props)
        local mode = cpSigMode
        if not mode then return false end
        if mode == "prop_val" then
            for k, v in pairs(props) do
                pcall(function() ev:FireServer(inst, k, v) end)
            end
            return true
        elseif mode == "prop_tbl" then
            pcall(function() ev:FireServer(inst, props) end)
            return true
        elseif mode == "val_inst" then
            for k, v in pairs(props) do
                pcall(function() ev:FireServer(k, inst, v) end)
            end
            return true
        elseif mode == "arr_single" then
            for k, v in pairs(props) do
                pcall(function() ev:FireServer({ inst, k, v }) end)
            end
            return true
        elseif mode == "arr_batch" then
            local batch = {}
            for k, v in pairs(props) do
                batch[#batch + 1] = { inst, k, v }
            end
            if #batch > 0 then
                pcall(function() ev:FireServer(batch) end)
            end
            return true
        end
        return false
    end

    local function restoreVisualsOnly()
        clearAnimalHighlights()
        if not hasAnyDynModEnabled(cfg().Westbound) then
            if wsAnimalConn then safeDestroy(wsAnimalConn); wsAnimalConn = nil end
            animalPoolSeeded = false
            table.clear(animalPool)
        end
        local ev = getChangePropEvent()
        local revSent = 0
        for inst, orig in pairs(origVisProps) do
            if typeof(inst) == "Instance" and inst.Parent then
                pcall(function()
                    inst.Transparency = orig.Transparency
                    if orig.isPart then
                        inst.Color = orig.Color
                        inst.Material = orig.Material
                    end
                end)
                local sent = serverSentProps[inst]
                if ev and cpSigMode and sent and revSent < 40 and inst:IsDescendantOf(workspace) then
                    local rev = {}
                    local hasRev = false
                    if sent.Transparency ~= nil and sent.Transparency ~= orig.Transparency then
                        rev.Transparency = orig.Transparency
                        hasRev = true
                    end
                    if orig.isPart then
                        if sent.Color ~= nil and sent.Color ~= orig.Color then
                            rev.Color = orig.Color
                            hasRev = true
                        end
                        if sent.Material ~= nil and sent.Material ~= orig.Material then
                            rev.Material = orig.Material
                            hasRev = true
                        end
                    end
                    if hasRev and fireChangeProp(ev, inst, rev) then
                        revSent += 1
                    end
                end
            end
            serverSentProps[inst] = nil
            origVisProps[inst] = nil
            lastLocalVisT[inst] = nil
        end
        table.clear(serverSentProps)
        table.clear(origVisProps)
        table.clear(lastLocalVisT)
        lastServerVisSyncAt = 0
        visLastRainbowSentAt = 0
        cpBodyProbePart = nil
        cpBodyProbeSentAt = 0
        cpBodyProbeWarned = false
    end

    local function snapshotVisInst(inst)
        local o = origVisProps[inst]
        if o then return o end
        if inst:IsA("BasePart") then
            o = {
                Transparency = inst.Transparency,
                Color = inst.Color,
                Material = inst.Material,
                isPart = true,
            }
        elseif inst:IsA("Decal") or inst:IsA("Texture") then
            o = {
                Transparency = inst.Transparency,
                isPart = false,
            }
        else
            return nil
        end
        origVisProps[inst] = o
        return o
    end

    local function applyLocalTransparency(inst, tgtT)
        pcall(function()
            if abs(inst.Transparency - tgtT) > 0.005 then
                inst.Transparency = tgtT
            end
            lastLocalVisT[inst] = tgtT
        end)
    end

    local function sendChangePropDelta(ev, inst, props, now, minInterval, budgetTbl)
        if not ev or not cpSigMode or not (inst and inst.Parent) then return false end
        local sent = serverSentProps[inst]
        if not sent then
            sent = { sentAt = 0 }
            serverSentProps[inst] = sent
        end
        if (now - (sent.sentAt or 0)) < (minInterval or 0.30) then return false end
        local lastLoc = lastLocalVisT[inst]
        if props.Transparency ~= nil and sent.Transparency == props.Transparency and lastLoc ~= nil then
            local curT = inst.Transparency
            if abs(curT - lastLoc) > 0.08 and abs(curT - props.Transparency) > 0.08 then
                sent.Transparency = nil
            end
        end
        local delta = {}
        local count = 0
        for k, v in pairs(props) do
            if sent[k] ~= v then
                delta[k] = v
                count += 1
            end
        end
        if count == 0 then return false end
        if budgetTbl and budgetTbl.used >= budgetTbl.limit then return false end
        if budgetTbl then budgetTbl.used += 1 end
        if fireChangeProp(ev, inst, delta) then
            for k, v in pairs(delta) do
                sent[k] = v
            end
            sent.sentAt = now
            return true
        end
        return false
    end

    local function stepWestboundVisuals(W, char)
        if not hasAnyVisModEnabled(W) then
            if next(origVisProps) ~= nil or next(animalHighlights) ~= nil then
                restoreVisualsOnly()
            end
            lastVisChar = nil
            return
        end

        if W.AnimalESP then
            ensureAnimalPool(char)
            local col = typeof(W.AnimalESPColor) == "Color3" and W.AnimalESPColor or rgb(255, 175, 65)
            for m, hl in pairs(animalHighlights) do
                if typeof(m) ~= "Instance" or not m.Parent or not m:IsDescendantOf(workspace) or not isAnimalModelAlive(m) then
                    safeDestroy(hl)
                    animalHighlights[m] = nil
                end
            end
            for m in pairs(animalPool) do
                if typeof(m) ~= "Instance" or not m.Parent or not m:IsDescendantOf(workspace) or hasBadAnimalAncestor(m, char) then
                    animalPool[m] = nil
                    if animalHighlights[m] then
                        safeDestroy(animalHighlights[m])
                        animalHighlights[m] = nil
                    end
                elseif isAnimalModelAlive(m) then
                    local hl = animalHighlights[m]
                    if not (hl and hl.Parent == m) then
                        if hl then safeDestroy(hl) end
                        hl = Instance.new("Highlight")
                        hl.Name = "_GlupostWbAnimalHL"
                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        hl.FillTransparency = 0.55
                        hl.OutlineTransparency = 0.1
                        hl.OutlineColor = rgb(255, 240, 210)
                        hl.Adornee = m
                        hl.Parent = m
                        animalHighlights[m] = hl
                    end
                    hl.FillColor = col
                end
            end
        elseif next(animalHighlights) ~= nil then
            clearAnimalHighlights()
        end

        if not (char and char.Parent) then return end
        if lastVisChar ~= char then
            lastVisChar = char
            table.clear(origVisProps)
            table.clear(serverSentProps)
            table.clear(lastLocalVisT)
            lastServerVisSyncAt = 0
            cpBodyProbePart = nil
            cpBodyProbeSentAt = 0
            cpBodyProbeWarned = false
        end

        local needBody = W.ServerInvisible == true or W.CharVisual == true
        local needGun = W.ServerInvisGun == true or W.GunVisual == true
        local needDisplay = W.ServerInvisible == true or W.ServerInvisGun == true
        if not (needBody or needGun or needDisplay) then
            if next(origVisProps) ~= nil then
                restoreVisualsOnly()
            end
            return
        end

        local now = clock()
        local cpEv = getChangePropEvent()
        if cpEv and cpSigMode == nil then
            if Aimbot and Aimbot.ensureObserverHook then
                local okHook = Aimbot.ensureObserverHook()
                if okHook == false then
                    cpSigMode = "prop_val"
                end
            end
            if cpSigMode == nil and cpHintShownAt == 0 then
                cpHintShownAt = now
                pcall(function()
                    Library:Notify({
                        Title = "Westbound Визуалы",
                        Description = "Возьмите или наведите оружие на 1 сек, чтобы автоопределить формат ChangeProperty",
                        Time = 3,
                    })
                end)
            end
        end

        local doServerSync = (cpEv ~= nil and cpSigMode ~= nil and (now - lastServerVisSyncAt) >= 0.16)
        if doServerSync then
            lastServerVisSyncAt = now
        end
        local ev = doServerSync and cpEv or nil
        local budget = doServerSync and { used = 0, limit = 10 } or nil
        local ghostLocal = (W.ServerInvisGhost ~= false)

        if cpBodyProbePart and cpBodyProbePart.Parent and cpBodyProbeSentAt > 0 and not cpBodyProbeWarned and (now - cpBodyProbeSentAt) >= 0.55 then
            cpBodyProbeWarned = true
            local pt = cpBodyProbePart.Transparency
            if pt < 0.85 then
                pcall(function()
                    Library:Notify({
                        Title = "Невидимость (Server)",
                        Description = "ChangeProperty (" .. tostring(cpSigMode) .. ") отправлен, но сервер не изменил тело локально — в Westbound части тела могут игнорироваться сервером",
                        Time = 4,
                    })
                end)
            end
        end

        if needBody then
            for _, desc in ipairs(char:GetDescendants()) do
                if (desc:IsA("BasePart") or desc:IsA("Decal") or desc:IsA("Texture"))
                    and desc.Name ~= "HumanoidRootPart"
                    and desc.Name ~= "DynamitePart"
                    and desc.Name ~= "FakePart"
                    and not desc:FindFirstAncestorOfClass("Tool") then
                    local pModel = desc.Parent
                    local inDisp = false
                    while pModel and pModel ~= char do
                        if pModel.Name == "PrimaryDisplay" or pModel.Name == "PistolDisplay" then
                            inDisp = true
                            break
                        end
                        pModel = pModel.Parent
                    end
                    if not inDisp then
                        local orig = snapshotVisInst(desc)
                        if orig then
                            if W.ServerInvisible then
                                if ev and sendChangePropDelta(ev, desc, { Transparency = 1 }, now, 0.45, budget) then
                                    if orig.isPart and not cpBodyProbePart and orig.Transparency < 0.35 then
                                        cpBodyProbePart = desc
                                        cpBodyProbeSentAt = now
                                    end
                                end
                                if not (desc == cpBodyProbePart and cpBodyProbeSentAt > 0 and (now - cpBodyProbeSentAt) < 0.55) then
                                    local locT = (orig.isPart and ghostLocal and orig.Transparency < 0.85) and 0.55 or 1
                                    applyLocalTransparency(desc, locT)
                                end
                            elseif W.CharVisual then
                                local tgtT = orig.Transparency >= 0.95 and orig.Transparency or clamp((W.CharTransp or 0) / 100, 0, 0.95)
                                local srvProps = { Transparency = tgtT }
                                applyLocalTransparency(desc, tgtT)
                                if orig.isPart then
                                    local c = typeof(W.CharColor) == "Color3" and W.CharColor or rgb(165, 130, 255)
                                    local mat = MAT_ENUM[W.CharMaterial]
                                    srvProps.Color = c
                                    pcall(function() desc.Color = c end)
                                    if mat then
                                        srvProps.Material = mat
                                        pcall(function() desc.Material = mat end)
                                    else
                                        pcall(function() desc.Material = orig.Material end)
                                    end
                                end
                                if ev then
                                    sendChangePropDelta(ev, desc, srvProps, now, 0.45, budget)
                                end
                            end
                        end
                    end
                end
            end
        end

        if needDisplay then
            for _, dispName in ipairs({ "PrimaryDisplay", "PistolDisplay" }) do
                local disp = char:FindFirstChild(dispName)
                if disp then
                    for _, desc in ipairs(disp:GetDescendants()) do
                        if (desc:IsA("BasePart") or desc:IsA("Decal") or desc:IsA("Texture")) and desc.Name ~= "FakePart" then
                            local orig = snapshotVisInst(desc)
                            if orig then
                                if ev then
                                    sendChangePropDelta(ev, desc, { Transparency = 1 }, now, 0.45, budget)
                                end
                                local locT = (orig.isPart and ghostLocal and orig.Transparency < 0.85) and 0.55 or 1
                                applyLocalTransparency(desc, locT)
                            end
                        end
                    end
                end
            end
        end

        if needGun then
            local eqTool = char:FindFirstChildOfClass("Tool")
            if eqTool then
                local rainbowCol = W.GunRainbow and hsv((now * 0.35) % 1, 0.85, 1) or nil
                local gunCol = rainbowCol or (typeof(W.GunColor) == "Color3" and W.GunColor or rgb(115, 225, 255))
                local gunMat = MAT_ENUM[W.GunMaterial]
                local allowRainbowServer = not W.GunRainbow or ((now - visLastRainbowSentAt) >= 0.28)
                for _, desc in ipairs(eqTool:GetDescendants()) do
                    if (desc:IsA("BasePart") or desc:IsA("Decal") or desc:IsA("Texture")) and desc.Name ~= "DynamitePart" then
                        local orig = snapshotVisInst(desc)
                        if orig then
                            if W.ServerInvisGun then
                                if ev then
                                    sendChangePropDelta(ev, desc, { Transparency = 1 }, now, 0.45, budget)
                                end
                                local locT = (orig.isPart and ghostLocal and orig.Transparency < 0.85) and 0.45 or 1
                                applyLocalTransparency(desc, locT)
                            elseif W.GunVisual and orig.isPart then
                                pcall(function()
                                    desc.Color = gunCol
                                    desc.Material = gunMat or orig.Material
                                end)
                                if ev and allowRainbowServer then
                                    local gProps = { Color = gunCol }
                                    if gunMat then gProps.Material = gunMat end
                                    sendChangePropDelta(ev, desc, gProps, now, W.GunRainbow and 0.28 or 0.45, budget)
                                end
                            end
                        end
                    end
                end
                if ev and W.GunRainbow and allowRainbowServer and budget and budget.used > 0 then
                    visLastRainbowSentAt = now
                end
            end
        end
    end

    local function getRobEvent()
        if robEventCache and robEventCache.Parent then return robEventCache end
        local now = clock()
        if (now - robEventTriedAt) < 2.5 then return nil end
        robEventTriedAt = now
        if rsCache == nil then
            local ok, rs = pcall(function() return game:GetService("ReplicatedStorage") end)
            rsCache = ok and rs or false
        end
        if rsCache then
            local ge = rsCache:FindFirstChild("GeneralEvents")
            if ge then
                local ev = ge:FindFirstChild("RobEvent") or ge:FindFirstChild("Rob") or ge:FindFirstChild("Robbery")
                if ev and ev:IsA("RemoteEvent") then
                    robEventCache = ev
                    return ev
                end
            end
            local ev = rsCache:FindFirstChild("RobEvent", true) or rsCache:FindFirstChild("Rob", true)
            if ev and ev:IsA("RemoteEvent") then
                robEventCache = ev
                return ev
            end
        end
        local api = getApi()
        if api.getgc and not robGcScanning then
            robGcScanning = true
            task.spawn(function()
                local okG, objs = pcall(api.getgc, true)
                if okG and type(objs) == "table" then
                    for i = 1, #objs do
                        if (i % 1000) == 0 then
                            task.wait()
                            if isUnloaded then break end
                        end
                        local t = objs[i]
                        if type(t) == "table" then
                            local ev = rawget(t, "RobEvent")
                            if typeof(ev) == "Instance" and ev:IsA("RemoteEvent") and ev.Parent then
                                robEventCache = ev
                                break
                            end
                        end
                    end
                end
                robGcScanning = false
            end)
        end
        return robEventCache
    end

    local function getChestInfo(child)
        if typeof(child) ~= "Instance" or not child.Parent then return nil end
        local opened = child:FindFirstChild("Opened")
        if not (opened and opened:IsA("ValueBase")) then return nil end
        if opened.Value == true then return nil end
        local chestPart = (child:IsA("Model") and child.PrimaryPart) or child:FindFirstChildWhichIsA("BasePart", true)
        if not isPartValid(chestPart) then return nil end
        local targetArg = (chestPart.Parent and chestPart.Parent.Parent) or child
        return chestPart, opened, targetArg
    end

    local function clearChestVisuals()
        for ch, entry in pairs(chestVisuals) do
            if entry.hl then safeDestroy(entry.hl) end
            if entry.bb then safeDestroy(entry.bb) end
            chestVisuals[ch] = nil
        end
        table.clear(chestVisuals)
    end

    local function restoreChestsOnly()
        chestFarmGen += 1
        chestFarmBusy = false
        clearChestVisuals()
    end

    local function findNearestUnopenedChest(refPos)
        local cf = workspace:FindFirstChild("ChestFolder")
        if not cf then return nil end
        local bestChild, bestPart, bestOpened, bestArg = nil, nil, nil, nil
        local bestDist = math.huge
        for _, child in ipairs(cf:GetChildren()) do
            local chestPart, opened, targetArg = getChestInfo(child)
            if chestPart then
                local d = refPos and (partPos(chestPart) - refPos).Magnitude or 0
                if d < bestDist then
                    bestDist = d
                    bestChild = child
                    bestPart = chestPart
                    bestOpened = opened
                    bestArg = targetArg
                end
            end
        end
        return bestChild, bestPart, bestOpened, bestArg, bestDist
    end

    local function countUnopenedChests()
        local cf = workspace:FindFirstChild("ChestFolder")
        if not cf then return 0 end
        local cnt = 0
        for _, child in ipairs(cf:GetChildren()) do
            if getChestInfo(child) then
                cnt += 1
            end
        end
        return cnt
    end

    local function lootNearestChest()
        if not isSupported() then
            pcall(function() Library:Notify({ Title = "Westbound", Description = "Сервер не является Westbound", Time = 2 }) end)
            return false
        end
        if chestQuickBusy then return false end
        local char = LP and (getChar(LP) or LP.Character) or nil
        local hum = char and char:FindFirstChildOfClass("Humanoid") or nil
        local hrp = getRootPart(char)
        if not (char and hum and hrp) or hum.Health <= 0 then return false end

        local child, chestPart, opened, targetArg = findNearestUnopenedChest(partPos(hrp))
        if not (child and chestPart) then
            pcall(function() Library:Notify({ Title = "Сундуки", Description = "Закрытых сундуков сейчас нет", Time = 2 }) end)
            return false
        end

        chestQuickBusy = true
        task.spawn(function()
            local robEv = getRobEvent()
            if not robEv then
                task.wait(0.2)
                robEv = getRobEvent()
            end
            if not robEv then
                pcall(function() Library:Notify({ Title = "Сундуки", Description = "Ивент RobEvent не найден в игре", Time = 2.5 }) end)
                chestQuickBusy = false
                return
            end

            pcall(function()
                hrp.CFrame = chestPart.CFrame * cfNew(0, 3.2, 0)
                hrp.AssemblyLinearVelocity = v3(0, 0, 0)
                hrp.AssemblyAngularVelocity = v3(0, 0, 0)
            end)
            task.wait(0.16)
            if chestPart.Parent and opened.Parent and not opened.Value then
                pcall(function() robEv:FireServer("TreasureChest", targetArg) end)
                local t0 = clock()
                while opened.Parent and not opened.Value and (clock() - t0) < 0.7 do
                    task.wait(0.05)
                end
            end
            if opened and opened.Value == true then
                pcall(function() Library:Notify({ Title = "Сундуки", Description = "Сундук открыт!", Time = 1.8 }) end)
            else
                pcall(function() Library:Notify({ Title = "Сундуки", Description = "Запрос отправлен (проверь сундук рядом)", Time = 2 }) end)
            end
            chestQuickBusy = false
        end)
        return true
    end

    local function startChestAutoFarmLoop()
        if chestFarmBusy then return end
        chestFarmBusy = true
        local myGen = chestFarmGen
        task.spawn(function()
            local startCF = nil
            local lootedAny = false
            while not isUnloaded and myGen == chestFarmGen and cfg().Westbound.ChestAutoFarm == true do
                local char = LP and (getChar(LP) or LP.Character) or nil
                local hum = char and char:FindFirstChildOfClass("Humanoid") or nil
                local hrp = getRootPart(char)
                if not (char and hum and hrp) or hum.Health <= 0 then
                    task.wait(0.3)
                else
                    local robEv = getRobEvent()
                    if not robEv then
                        task.wait(0.25)
                    else
                        local child, chestPart, opened, targetArg = findNearestUnopenedChest(partPos(hrp))
                        if child and chestPart then
                            if not startCF then
                                startCF = hrp.CFrame
                            end
                            pcall(function()
                                hrp.CFrame = chestPart.CFrame * cfNew(0, 3.2, 0)
                                hrp.AssemblyLinearVelocity = v3(0, 0, 0)
                                hrp.AssemblyAngularVelocity = v3(0, 0, 0)
                            end)
                            task.wait(0.16)
                            if myGen ~= chestFarmGen or isUnloaded or cfg().Westbound.ChestAutoFarm ~= true then break end
                            if chestPart.Parent and opened.Parent and not opened.Value then
                                pcall(function() robEv:FireServer("TreasureChest", targetArg) end)
                                local t0 = clock()
                                local retried = false
                                while opened.Parent and not opened.Value and (clock() - t0) < 0.85 do
                                    if myGen ~= chestFarmGen or isUnloaded or cfg().Westbound.ChestAutoFarm ~= true then break end
                                    if not retried and (clock() - t0) >= 0.42 then
                                        retried = true
                                        pcall(function()
                                            hrp.CFrame = chestPart.CFrame * cfNew(0, 3.2, 0)
                                            hrp.AssemblyLinearVelocity = v3(0, 0, 0)
                                            robEv:FireServer("TreasureChest", targetArg)
                                        end)
                                    end
                                    task.wait(0.05)
                                end
                                if opened and opened.Value == true then
                                    lootedAny = true
                                end
                            end
                            local dly = clamp(cfg().Westbound.ChestFarmDelay or 0.35, 0.15, 2.5)
                            local w0 = clock()
                            while (clock() - w0) < dly do
                                if myGen ~= chestFarmGen or isUnloaded or cfg().Westbound.ChestAutoFarm ~= true then break end
                                task.wait(0.05)
                            end
                        else
                            if lootedAny and startCF and cfg().Westbound.ChestReturnBack ~= false and hrp.Parent then
                                pcall(function()
                                    hrp.CFrame = startCF
                                    hrp.AssemblyLinearVelocity = v3(0, 0, 0)
                                    hrp.AssemblyAngularVelocity = v3(0, 0, 0)
                                end)
                                lootedAny = false
                                startCF = nil
                            end
                            task.wait(0.55)
                        end
                    end
                end
            end
            chestFarmBusy = false
        end)
    end

    local function stepChestSystem(W, char)
        if not hasAnyChestModEnabled(W) then
            if next(chestVisuals) ~= nil or chestFarmBusy then
                restoreChestsOnly()
            end
            return
        end

        local cf = workspace:FindFirstChild("ChestFolder")
        if not cf then
            if next(chestVisuals) ~= nil then
                clearChestVisuals()
            end
            return
        end

        if W.ChestESP then
            local now = clock()
            local col = typeof(W.ChestESPColor) == "Color3" and W.ChestESPColor or rgb(255, 215, 75)
            for ch, entry in pairs(chestVisuals) do
                if typeof(ch) ~= "Instance" or not ch.Parent or ch.Parent ~= cf or not getChestInfo(ch) then
                    if entry.hl then safeDestroy(entry.hl) end
                    if entry.bb then safeDestroy(entry.bb) end
                    chestVisuals[ch] = nil
                end
            end
            local hrp = getRootPart(char)
            local myPos = hrp and partPos(hrp) or cameraPos
            local updText = (now - lastChestVisUpdateAt) >= 0.22
            if updText then lastChestVisUpdateAt = now end
            for _, child in ipairs(cf:GetChildren()) do
                local chestPart = getChestInfo(child)
                if chestPart then
                    local entry = chestVisuals[child]
                    if not entry then
                        local hl = Instance.new("Highlight")
                        hl.Name = "_GlupostWbChestHL"
                        hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                        hl.FillTransparency = 0.45
                        hl.OutlineTransparency = 0.05
                        hl.OutlineColor = rgb(255, 250, 215)
                        hl.FillColor = col
                        hl.Adornee = child
                        hl.Parent = child

                        local bb = Instance.new("BillboardGui")
                        bb.Name = "_GlupostWbChestBB"
                        bb.AlwaysOnTop = true
                        bb.Size = UDim2.new(0, 130, 0, 28)
                        bb.StudsOffsetWorldSpace = v3(0, 3.2, 0)
                        bb.Adornee = chestPart
                        bb.Parent = chestPart
                        local lbl = Instance.new("TextLabel")
                        lbl.BackgroundTransparency = 1
                        lbl.Size = UDim2.new(1, 0, 1, 0)
                        lbl.Font = Enum.Font.GothamBold
                        lbl.TextSize = 13
                        lbl.TextStrokeTransparency = 0.35
                        lbl.TextColor3 = col
                        lbl.Parent = bb

                        entry = { hl = hl, bb = bb, lbl = lbl }
                        chestVisuals[child] = entry
                        updText = true
                    else
                        if entry.hl and entry.hl.Parent then entry.hl.FillColor = col end
                        if entry.lbl and entry.lbl.Parent then entry.lbl.TextColor3 = col end
                    end
                    if updText and entry.lbl and entry.lbl.Parent then
                        local d = myPos and math.floor((partPos(chestPart) - myPos).Magnitude + 0.5) or 0
                        entry.lbl.Text = "Сундук • " .. tostring(d) .. "m"
                    end
                end
            end
        elseif next(chestVisuals) ~= nil then
            clearChestVisuals()
        end

        if W.ChestInstantLoot then
            local hrp = getRootPart(char)
            local hum = char and char:FindFirstChildOfClass("Humanoid") or nil
            if hrp and hum and hum.Health > 0 then
                local robEv = getRobEvent()
                if robEv then
                    local myPos = partPos(hrp)
                    local now = clock()
                    for _, child in ipairs(cf:GetChildren()) do
                        local chestPart, _, targetArg = getChestInfo(child)
                        if chestPart and (partPos(chestPart) - myPos).Magnitude <= 11.5 then
                            if (now - (lastChestFireAt[child] or 0)) >= 0.65 then
                                lastChestFireAt[child] = now
                                pcall(function() robEv:FireServer("TreasureChest", targetArg) end)
                            end
                        end
                    end
                end
            end
        end

        if W.ChestAutoFarm then
            startChestAutoFarmLoop()
        elseif chestFarmBusy then
            chestFarmGen += 1
            chestFarmBusy = false
        end
    end

    local function restoreAll()
        restoreGunsOnly()
        restoreVisualsOnly()
        restoreChestsOnly()
        disconnectWorkspaceDynListeners(true)
        restoreDynStock()
        dynQuickBusy = false
        chestQuickBusy = false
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
                st = {
                    queuedCount = 0,
                    sendAt = 0,
                    sentAt = 0,
                    lastShots = type(curShots) == "number" and curShots or origMax,
                    lastServerClip = serverClip,
                    minClipSeen = serverClip,
                    awaitingSync = false,
                    emptyNotified = false,
                }
                infClipState[obj] = st
            end

            if serverClip ~= nil then
                if st.minClipSeen == nil or serverClip < st.minClipSeen then
                    st.minClipSeen = serverClip
                end
                if st.lastServerClip ~= nil and serverClip > st.lastServerClip then
                    st.awaitingSync = false
                end
                if serverClip >= origMax then
                    st.awaitingSync = false
                end
            end
            st.lastServerClip = serverClip

            if type(curShots) == "number" then
                if curShots < st.lastShots and curShots < origMax then
                    local shotsDelta = st.lastShots - curShots
                    if reserve > 0 and useAmmoEv then
                        st.emptyNotified = false
                        st.queuedCount = min(origMax, (st.queuedCount or 0) + shotsDelta, reserve)
                        st.sendAt = now + 0.045
                        st.minClipSeen = serverClip
                        st.awaitingSync = true
                    end
                elseif st.queuedCount == 0 and reserve > 0 and useAmmoEv and (now - st.sentAt) >= 0.30 then
                    local clipTarget = (serverClip ~= nil) and min(origMax, serverClip) or curShots
                    if curShots < origMax or (serverClip ~= nil and serverClip < origMax) then
                        local need = max(origMax - curShots, (serverClip ~= nil) and (origMax - serverClip) or 0)
                        if need > 0 and (clipTarget < origMax or curShots < origMax) then
                            st.queuedCount = min(need, reserve)
                            st.sendAt = now
                            st.minClipSeen = serverClip
                            st.awaitingSync = true
                        end
                    end
                end

                if st.queuedCount > 0 and now >= st.sendAt then
                    if reserve > 0 and useAmmoEv then
                        local nSend = (type(gs) == "table" and rawget(gs, "FullReload")) and 1 or min(st.queuedCount, reserve)
                        for _ = 1, nSend do
                            pcall(function() useAmmoEv:FireServer(ammoVal) end)
                        end
                        st.sentAt = now
                        st.awaitingSync = true
                    end
                    st.queuedCount = 0
                end

                if reserve > 0 and curShots < origMax then
                    local syncedShots = nil
                    local elapsed = now - st.sentAt
                    if serverClip ~= nil then
                        local clipGrew = (st.minClipSeen ~= nil and serverClip > st.minClipSeen)
                        if serverClip > curShots and (clipGrew or (st.queuedCount == 0 and elapsed >= 0.22)) then
                            syncedShots = min(origMax, serverClip)
                        end
                    elseif st.queuedCount == 0 and st.sentAt > 0 and elapsed >= 0.22 then
                        syncedShots = min(origMax, curShots + min(origMax - curShots, reserve))
                    end

                    if syncedShots and syncedShots > curShots then
                        rawset(obj, "Shots", syncedShots)
                        curShots = syncedShots
                        st.awaitingSync = false
                        local curLbl = rawget(obj, "CurrentAmmo")
                        if typeof(curLbl) == "Instance" and curLbl:IsA("TextLabel") then
                            pcall(function() curLbl.Text = tostring(syncedShots) end)
                        end
                        local totLbl = rawget(obj, "TotalAmmo")
                        rawset(obj, "TotalAmmoClient", reserve)
                        if typeof(totLbl) == "Instance" and totLbl:IsA("TextLabel") then
                            pcall(function() totLbl.Text = tostring(reserve) end)
                        end
                    end
                elseif reserve <= 0 and curShots == 0 and not st.emptyNotified then
                    st.emptyNotified = true
                    pcall(function()
                        Library:Notify({
                            Title = "Westbound",
                            Description = "Запас патронов в инвентаре пуст (0) — сервер не может дозарядить магазин",
                            Time = 3,
                        })
                    end)
                end
            end

            if reserve > 0 and rawget(obj, "reloading") == true and (type(curShots) == "number" and (curShots > 0 or st.queuedCount > 0 or (now - st.sentAt) < 0.75)) then
                rawset(obj, "reloading", false)
                rawset(obj, "cancelReloading", true)
                rawset(obj, "reloadManual", false)
            end
            if type(curShots) == "number" then
                st.lastShots = curShots
            end
        end

        if W.NoShotCooldown and W.RapidFire then
            if rawget(obj, "shotDebounce") == true and rawget(obj, "reloading") ~= true and type(curShots) == "number" and curShots > 0 then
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
        stepWestboundVisuals(W, char)
        stepChestSystem(W, char)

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
        local closedChests = countUnopenedChests()
        local chestStr = workspace:FindFirstChild("ChestFolder") and (" | Сундуки: " .. tostring(closedChests)) or ""
        local cpStr = hasAnyVisModEnabled(cfg().Westbound) and (" | CP: " .. tostring(cpSigMode or "ожидание...")) or ""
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
                return string.format("Игра: Westbound | Ствол: %s | Патроны: %s/%s | Задержка: %.2fs | Перезарядка: %.2fs | Стволов: %d%s%s%s",
                    eq.Name, tostring(sh or "?"), tostring(mx or "?"),
                    type(pt) == "number" and pt or 0,
                    type(rs) == "number" and rs or 0,
                    hooked, dynStr, chestStr, cpStr)
            end
            local bindHint = hasAnyGunModEnabled(cfg().Westbound) and "привязка..." or "включите любой мод оружия"
            return string.format("Игра: Westbound | Ствол: %s (%s) | Стволов: %d%s%s%s", eq.Name, bindHint, hooked, dynStr, chestStr, cpStr)
        end
        return string.format("Игра: Westbound обнаружен | Стволов привязано: %d%s%s%s", hooked, dynStr, chestStr, cpStr)
    end

    local function getInventoryStatusText()
        if not isSupported() then
            return "Инвентарь: ожидание загрузки Westbound..."
        end
        local parts = {}
        local cons = LP and LP:FindFirstChild("Consumables")
        if cons then
            local hp = cons:FindFirstChild("Health Potion")
            if hp and hp:IsA("ValueBase") then
                tinsert(parts, "Зелья: " .. tostring(hp.Value))
            end
            local dynStock = getDynamiteStock()
            if dynStock ~= nil then
                tinsert(parts, "Динамит: " .. tostring(dynStock))
            end
            local char = (LP and (getChar(LP) or LP.Character)) or nil
            local bp = LP and LP:FindFirstChild("Backpack")
            for _, container in ipairs({ char, bp }) do
                if container then
                    for _, tl in ipairs(container:GetChildren()) do
                        if tl:IsA("Tool") and tl.ToolTip == "Throw" then
                            local cn = tl:FindFirstChild("ConsumableName")
                            if cn and cn:IsA("ValueBase") and type(cn.Value) == "string" and cn.Value ~= "" and cn.Value ~= "BIG Dynamite" and cn.Value ~= "Dynamite" then
                                local cv = cons:FindFirstChild(cn.Value)
                                if cv and cv:IsA("ValueBase") then
                                    tinsert(parts, cn.Value .. ": " .. tostring(cv.Value))
                                end
                            end
                        end
                    end
                end
            end
        end

        local loadout = LP and LP:FindFirstChild("Loadout")
        local stats = LP and LP:FindFirstChild("Stats")
        local slotParts = {}
        if loadout then
            local toolSlot = loadout:FindFirstChild("Tool")
            if toolSlot and toolSlot:IsA("ValueBase") and type(toolSlot.Value) == "string" and toolSlot.Value ~= "" then
                local lvlObj = stats and stats:FindFirstChild(toolSlot.Value .. "Level")
                local lvlTxt = (lvlObj and lvlObj:IsA("ValueBase")) and (" (Lv. " .. tostring(lvlObj.Value) .. ")") or ""
                tinsert(parts, "Инструмент: " .. toolSlot.Value .. lvlTxt)
            end
            local slotDefs = {
                { "Primary", "Осн" },
                { "Secondary", "Доп" },
                { "Pistol", "Пистолет" },
                { "Melee", "Ближний" },
                { "Lasso", "Лассо" },
            }
            for _, sd in ipairs(slotDefs) do
                local sv = loadout:FindFirstChild(sd[1])
                if sv and sv:IsA("ValueBase") and type(sv.Value) == "string" and sv.Value ~= "" then
                    tinsert(slotParts, sd[2] .. ": " .. sv.Value)
                end
            end
        end

        local stateCfg = LP and LP:FindFirstChild("StateConfig")
        if stateCfg then
            local gunVal = stateCfg:FindFirstChild("Gun")
            if gunVal and gunVal:IsA("BoolValue") then
                tinsert(parts, gunVal.Value and "Режим: оружие" or "Режим: свободный")
            end
            local animVal = stateCfg:FindFirstChild("AnimationType")
            if animVal and animVal:IsA("ValueBase") and type(animVal.Value) == "string" and animVal.Value ~= "" and animVal.Value ~= "None" then
                tinsert(parts, "Аним: " .. animVal.Value)
            end
        end

        local line1 = #parts > 0 and table.concat(parts, " | ") or "Расходники: нет данных"
        if #slotParts > 0 then
            return line1 .. "\nСлоты: " .. table.concat(slotParts, " | ")
        end
        return line1
    end

    return {
        isSupported = isSupported,
        isModActive = isModActive,
        isDynActive = isDynActive,
        isVisActive = isVisActive,
        isChestActive = isChestActive,
        throwDynamiteQuick = throwDynamiteQuick,
        lootNearestChest = lootNearestChest,
        update = update,
        rescan = rescan,
        reset = restoreAll,
        resetVisuals = restoreVisualsOnly,
        resetChests = restoreChestsOnly,
        cleanup = restoreAll,
        getStatusText = getStatusText,
        getInventoryStatusText = getInventoryStatusText,
    }
end)()
