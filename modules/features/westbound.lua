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

    local scanRunning = false
    local lastGcScanAt = -10
    local scanGen = 0
    local lastStateKey = nil
    local lastFullScanAt = 0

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

    local function hasAnyModEnabled(W)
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

    local function isModActive()
        if not isSupported() then return false end
        return hasAnyModEnabled(cfg().Westbound)
    end

    local function isWestboundGunTool(inst)
        return typeof(inst) == "Instance" and inst:IsA("Tool") and inst:FindFirstChild("FullyLoaded") ~= nil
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
            rawset(gs, "MaxShots", W.InfClip and max(snap.MaxShots, 6) or snap.MaxShots)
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

    local function restoreAll()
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

        if W.NoShotCooldown and W.RapidFire then
            if rawget(obj, "shotDebounce") == true then
                rawset(obj, "shotDebounce", false)
            end
        end

        if W.InfClip then
            local snap = type(gs) == "table" and origStats[gs]
            local origMax = (snap and snap.MaxShots ~= NIL and type(snap.MaxShots) == "number") and snap.MaxShots
                or (type(gs) == "table" and type(rawget(gs, "MaxShots")) == "number" and rawget(gs, "MaxShots")) or 6
            local wantShots = max(origMax, 6)
            local curShots = rawget(obj, "Shots")
            if type(curShots) == "number" and curShots < 5 then
                rawset(obj, "Shots", wantShots)
                local curLbl = rawget(obj, "CurrentAmmo")
                if typeof(curLbl) == "Instance" and curLbl:IsA("TextLabel") then
                    pcall(function() curLbl.Text = tostring(wantShots) end)
                end
            end
            if rawget(obj, "reloading") == true then
                rawset(obj, "reloading", false)
                rawset(obj, "cancelReloading", true)
                rawset(obj, "reloadManual", false)
            end
        end
    end

    local function update(dt)
        local W = cfg().Westbound
        if not isSupported() then return end
        if not hasAnyModEnabled(W) then
            if lastStateKey ~= nil then
                restoreAll()
            end
            return
        end

        local char = (LP and (getChar(LP) or LP.Character)) or nil
        local stateKey = buildStateKey(W)
        local now = clock()

        if stateKey ~= lastStateKey or (now - lastFullScanAt) >= 1.0 then
            lastStateKey = stateKey
            lastFullScanAt = now
            patchAllKnown(W, stateKey)
        end

        if (not scanRunning) and (now - lastGcScanAt) >= 2.5 then
            local _, unmapped = collectNeededTools(char)
            if unmapped > 0 then
                startAsyncGcScan(char)
            end
        end

        local eqTool = char and char:FindFirstChildOfClass("Tool") or nil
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
        if hasAnyModEnabled(cfg().Westbound) then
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
                return string.format("Игра: Westbound | Ствол: %s | Патроны: %s/%s | Задержка: %.2fs | Перезарядка: %.2fs | Найдено стволов: %d",
                    eq.Name, tostring(sh or "?"), tostring(mx or "?"),
                    type(pt) == "number" and pt or 0,
                    type(rs) == "number" and rs or 0,
                    hooked)
            end
            return string.format("Игра: Westbound | Ствол: %s (идёт привязка...) | Найдено стволов: %d", eq.Name, hooked)
        end
        return string.format("Игра: Westbound обнаружен | Возьмите оружие в руки или используйте моды | Привязано стволов: %d", hooked)
    end

    return {
        isSupported = isSupported,
        isModActive = isModActive,
        update = update,
        rescan = rescan,
        reset = restoreAll,
        cleanup = restoreAll,
        getStatusText = getStatusText,
    }
end)()
