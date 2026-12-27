local Movement = (function()
    local ZERO_VEC = v3(0, 0, 0)
    local UP_AXIS = v3(0, 1, 0)
    local PI, TWO_PI = math.pi, math.pi * 2

    local movRayParams = RaycastParams.new()
    movRayParams.FilterType = Enum.RaycastFilterType.Exclude
    movRayParams.IgnoreWater = true
    local movRayIgnore = {}

    local okPreSim, preSimObj = pcall(function() return RunService.PreSimulation end)
    local PRE_SIM_EVT = (okPreSim and preSimObj) or RunService.Stepped

    local mmrChecked, mmrFn = false, nil
    local function getMmr()
        if mmrChecked then return mmrFn end
        mmrChecked = true
        if type(mousemoverel) == "function" then
            mmrFn = mousemoverel
        else
            local g = getgenv_()
            if g and type(g.mousemoverel) == "function" then mmrFn = g.mousemoverel end
        end
        return mmrFn
    end

    local origWalkSpeed, speedHum = nil, nil
    local origJumpPower, origJumpHeight, jumpHum = nil, nil, nil
    local origGravity = nil
    local origPlatformStand, flyHum = nil, nil
    local flyCurVel = ZERO_VEC
    local noclipChar, noclipParts, noclipOrig, noclipDescConn = nil, {}, {}, nil
    local stepConn, preSimConn, hbConn, focusConn = nil, nil, nil, nil

    local physSpace, physW = false, false
    local simSendingKey = false
    local simSpaceIgnore, simWIgnore = false, false
    local pendingSynthSpaceUp, synthSpaceAt = 0, 0
    local simHeldA, simHeldD = false, false
    local simWReleased = false

    local wasGrounded = false
    local groundedAt = 0
    local hopDelay = 0
    local lastHopAt = 0
    local lastCamYaw = nil
    local yawAccum = 0
    local strafeHoldUntil = 0
    local zigzagPhase = 0

    local lastDashAt = 0
    local dashUntil = 0
    local dashDir = ZERO_VEC
    local safeRing = { buf = {}, head = 0, lastAt = 0 }

    local rigState = {
        footChar = nil,
        footDist = 3.0,
        prevVelY = 0,
        lastFlyAt = 0,
    }

    local ctrlState = {
        flyActive = false,
        flyUseCF = false,
        flyAnchor = nil,
        flyAnchorY = nil,
        flyTargetVel = ZERO_VEC,
        flyLastWritten = ZERO_VEC,
        flyFailFrames = 0,
    }

    local movExtra = {
        frozen = false,
        freezePos = nil,
        gliding = false,
        lastStepAt = 0,
        waterRayParams = RaycastParams.new(),
    }
    movExtra.waterRayParams.FilterType = Enum.RaycastFilterType.Exclude
    movExtra.waterRayParams.IgnoreWater = false

    local spdState = {
        pulsePhase = false,
        pulseTimer = 0,
        tpAccum = 0,
        tpDistAccum = 0,
        prevPos = nil,
        prevDt = 0.016,
        prevDir = ZERO_VEC,
        prevSpeedOut = 0,
        rollbackUntil = 0,
        baseWS = 16,
        velTarget = ZERO_VEC,
        velActive = false,
        velAppliedFrames = 0,
        velLastSpd = 0,
        cfFallback = false,
        lastCFDelta = ZERO_VEC,
        lowHopLast = 0,
    }

    local vehState = {
        seatCache = {},
        lastScan = 0,
        lastSitTry = 0,
        sitTries = {},
        badSeats = {},
        lastSeat = nil,
        origSeatProps = {},
        velActive = false,
        velTarget = ZERO_VEC,
        root = nil,
        model = nil,
        flyActive = false,
        flyUseCF = false,
        flyAnchorCF = nil,
        flyTargetVel = ZERO_VEC,
        flyCurVel = ZERO_VEC,
        flyAngTarget = ZERO_VEC,
        flyLastWritten = ZERO_VEC,
        flyFailFrames = 0,
        flyHoldY = nil,
        pulsePhase = true,
        pulseTimer = 0,
        prevPos = nil,
        prevDt = 0.016,
        prevDir = ZERO_VEC,
        prevSpeedOut = 0,
        lastCFDelta = ZERO_VEC,
        rollbackUntil = 0,
        noclipWanted = false,
        noclipModel = nil,
        noclipRoot = nil,
        noclipParts = {},
        noclipOrig = {},
        noclipDescConn = nil,
        groundClearance = nil,
        groundHoldY = nil,
        disabledJumpHum = nil,
    }

    local protState = {
        idledConn = nil,
        vu = nil,
        flingParts = {},
        ragHum = nil,
        sitHum = nil,
        deathPos = nil,
        tpBackCF = nil,
        tpBackUntil = 0,
        wasDead = false,
        lastRespawnAt = 0,
        lastFlingScan = 0,
    }

    local function restoreAntiFling()
        for p, origCC in pairs(protState.flingParts) do
            if p and p.Parent then
                pcall(function() p.CanCollide = origCC end)
            end
        end
        tclear(protState.flingParts)
    end

    local function restoreAntiRagdoll()
        local h = protState.ragHum
        if h and h.Parent then
            pcall(function()
                h:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, true)
                h:SetStateEnabled(Enum.HumanoidStateType.FallingDown, true)
                h:SetStateEnabled(Enum.HumanoidStateType.Physics, true)
            end)
        end
        protState.ragHum = nil
    end

    local function restoreAntiSit()
        local h = protState.sitHum
        if h and h.Parent then
            pcall(function() h:SetStateEnabled(Enum.HumanoidStateType.Seated, true) end)
        end
        protState.sitHum = nil
    end

    local function syncAntiAFK(enable)
        if enable then
            if not protState.idledConn and LP then
                protState.idledConn = LP.Idled:Connect(function()
                    if isUnloaded then return end
                    local pr = cfg().Protection
                    if not (pr and pr.AntiAFK) then return end
                    pcall(function()
                        if not protState.vu then protState.vu = game:GetService("VirtualUser") end
                        protState.vu:CaptureController()
                        protState.vu:ClickButton2(v2(0, 0))
                    end)
                end)
            end
        elseif protState.idledConn then
            safeDestroy(protState.idledConn)
            protState.idledConn = nil
        end
    end

    local function fillRayIgnore(char, cam)
        tclear(movRayIgnore)
        local n = 0
        if char then n += 1; movRayIgnore[n] = char end
        if cam then n += 1; movRayIgnore[n] = cam end
        if LP and LP.Character and LP.Character ~= char then
            n += 1; movRayIgnore[n] = LP.Character
        end
        movRayParams.FilterDescendantsInstances = movRayIgnore
    end

    local function resolveLocalRig(cam)
        local char = getChar(LP)
        if (not char or not char.Parent) and cam and cam.CameraSubject then
            local subj = cam.CameraSubject
            if subj:IsA("Humanoid") and subj.Parent then
                char = subj.Parent
            elseif subj:IsA("BasePart") then
                char = subj:FindFirstAncestorOfClass("Model") or subj
            end
        end
        if not (char and char.Parent) then return nil, nil, nil, false end

        local hum = char:IsA("Model") and char:FindFirstChildOfClass("Humanoid") or nil
        local hrp = (char:IsA("BasePart") and char) or getRootPart(char) or (hum and hum.RootPart) or nil
        if not hrp and char:IsA("Model") then
            for _, nm in ipairs({ "Collider", "Capsule", "RootPart", "Hitbox" }) do
                local p = char:FindFirstChild(nm)
                if p and p:IsA("BasePart") then hrp = p; break end
            end
            if not hrp then hrp = char:FindFirstChildWhichIsA("BasePart") end
        end
        if not hrp and cam and cam.CameraSubject and cam.CameraSubject:IsA("BasePart") then
            hrp = cam.CameraSubject
        end
        if not (hrp and hrp.Parent) then return char, hum, nil, false end

        local alive = false
        if hum and hum.Parent then
            if hum.MaxHealth > 0 then
                local _, _, isAl = Module.getHealth(char, hum)
                local aHp = char:GetAttribute("Health") or char:GetAttribute("HP")
                alive = isAl or (type(aHp) == "number" and aHp > 0)
            else
                local aHp = char:GetAttribute("Health") or char:GetAttribute("HP")
                if type(aHp) == "number" then
                    alive = aHp > 0
                else
                    alive = true
                end
            end
        else
            local _, _, isAl, known = Module.getHealth(char, nil)
            alive = (not known) or isAl
        end
        return char, hum, hrp, alive
    end

    local function ensureFocusConn()
        if focusConn then return end
        focusConn = UIS.WindowFocusReleased:Connect(function()
            if isUnloaded then return end
            physSpace, physW, simWReleased = false, false, false
            pendingSynthSpaceUp = 0
        end)
    end

    local function getKeyFns()
        local g = getgenv_()
        local kp = (type(keypress) == "function" and keypress) or (g and type(g.keypress) == "function" and g.keypress) or nil
        local kr = (type(keyrelease) == "function" and keyrelease) or (g and type(g.keyrelease) == "function" and g.keyrelease) or nil
        return kp, kr
    end

    local function setStrafeKey(dir, hum)
        local kp, kr = getKeyFns()
        if kp and kr then
            if dir == -1 then
                if simHeldD then
                    simSendingKey = true; pcall(kr, 0x44); simSendingKey = false
                    simHeldD = false
                end
                if not simHeldA then
                    simSendingKey = true; pcall(kp, 0x41); simSendingKey = false
                    simHeldA = true
                end
            elseif dir == 1 then
                if simHeldA then
                    simSendingKey = true; pcall(kr, 0x41); simSendingKey = false
                    simHeldA = false
                end
                if not simHeldD then
                    simSendingKey = true; pcall(kp, 0x44); simSendingKey = false
                    simHeldD = true
                end
            else
                if simHeldA then
                    simSendingKey = true; pcall(kr, 0x41); simSendingKey = false
                    simHeldA = false
                end
                if simHeldD then
                    simSendingKey = true; pcall(kr, 0x44); simSendingKey = false
                    simHeldD = false
                end
            end
        elseif hum and hum.Parent and dir ~= 0 then
            pcall(hum.Move, hum, v3(dir, 0, 0), true)
        else
            simHeldA, simHeldD = false, false
        end
    end

    local function setBhopWReleased(release)
        if release then
            if not simWReleased and physW then
                local kp, kr = getKeyFns()
                if kp and kr then
                    simWIgnore = true
                    simSendingKey = true; pcall(kr, 0x57); simSendingKey = false
                    simWReleased = true
                    simWIgnore = false
                end
            end
        elseif simWReleased then
            if physW and not UIS:GetFocusedTextBox() then
                local kp, _ = getKeyFns()
                if kp then
                    simWIgnore = true
                    simSendingKey = true; pcall(kp, 0x57); simSendingKey = false
                    simWIgnore = false
                end
            end
            simWReleased = false
        end
    end

    local function rebuildNoClipCache(char)
        if noclipDescConn then safeDestroy(noclipDescConn); noclipDescConn = nil end
        tclear(noclipParts)
        noclipChar = char
        if not char then return end
        for _, inst in ipairs(char:GetDescendants()) do
            if inst:IsA("BasePart") then
                tinsert(noclipParts, inst)
            end
        end
        noclipDescConn = char.DescendantAdded:Connect(function(inst)
            if inst:IsA("BasePart") then
                tinsert(noclipParts, inst)
            end
        end)
    end

    local function restoreNoClip()
        for part, orig in pairs(noclipOrig) do
            if part and part.Parent then
                pcall(function() part.CanCollide = orig end)
            end
        end
        tclear(noclipOrig)
        if noclipDescConn then safeDestroy(noclipDescConn); noclipDescConn = nil end
        tclear(noclipParts)
        noclipChar = nil
    end

    local function applyNoClipStep(char)
        if not char then return end
        if noclipChar ~= char then rebuildNoClipCache(char) end
        for i = #noclipParts, 1, -1 do
            local p = noclipParts[i]
            if p and p.Parent then
                if noclipOrig[p] == nil then
                    noclipOrig[p] = p.CanCollide
                end
                if p.CanCollide then
                    p.CanCollide = false
                end
            else
                noclipOrig[p] = nil
                tremove(noclipParts, i)
            end
        end
    end

    local function resolveVehicleAssembly(seatedPart, char)
        return VehSys.resolveAssembly(seatedPart, char)
    end

    local function rebuildVehNoClipCache(vehModel, vehRoot, char)
        if vehState.noclipDescConn then safeDestroy(vehState.noclipDescConn); vehState.noclipDescConn = nil end
        tclear(vehState.noclipParts)
        vehState.noclipModel = vehModel
        vehState.noclipRoot = vehRoot
        local seen = {}
        local function addPart(p)
            if p and p:IsA("BasePart") and not seen[p] and (not char or not p:IsDescendantOf(char)) then
                seen[p] = true
                tinsert(vehState.noclipParts, p)
            end
        end
        if vehRoot and vehRoot.Parent then
            addPart(vehRoot)
            local okC, connParts = pcall(vehRoot.GetConnectedParts, vehRoot, true)
            if okC and type(connParts) == "table" then
                for _, cp in ipairs(connParts) do addPart(cp) end
            end
        end
        if vehModel and vehModel.Parent then
            for _, d in ipairs(vehModel:GetDescendants()) do
                addPart(d)
            end
            vehState.noclipDescConn = vehModel.DescendantAdded:Connect(function(inst)
                if inst:IsA("BasePart") and (not char or not inst:IsDescendantOf(char)) then
                    tinsert(vehState.noclipParts, inst)
                end
            end)
        end
    end

    local function restoreVehNoClip()
        for part, orig in pairs(vehState.noclipOrig) do
            if part and part.Parent then
                pcall(function() part.CanCollide = orig end)
            end
        end
        tclear(vehState.noclipOrig)
        if vehState.noclipDescConn then safeDestroy(vehState.noclipDescConn); vehState.noclipDescConn = nil end
        tclear(vehState.noclipParts)
        vehState.noclipModel = nil
        vehState.noclipRoot = nil
        vehState.groundClearance = nil
        vehState.groundHoldY = nil
    end

    local function applyVehNoClipStep(vehModel, vehRoot, char)
        if not vehRoot and not vehModel then return end
        if vehState.noclipModel ~= vehModel or vehState.noclipRoot ~= vehRoot then
            restoreVehNoClip()
            rebuildVehNoClipCache(vehModel, vehRoot, char)
        end
        for i = #vehState.noclipParts, 1, -1 do
            local p = vehState.noclipParts[i]
            if p and p.Parent then
                if vehState.noclipOrig[p] == nil then
                    vehState.noclipOrig[p] = p.CanCollide
                end
                if p.CanCollide then
                    p.CanCollide = false
                end
            else
                vehState.noclipOrig[p] = nil
                tremove(vehState.noclipParts, i)
            end
        end
    end

    local function restoreVehJump()
        local dh = vehState.disabledJumpHum
        if dh and dh.Parent then
            pcall(dh.SetStateEnabled, dh, Enum.HumanoidStateType.Jumping, true)
        end
        vehState.disabledJumpHum = nil
    end

    local function restoreVehFly()
        if vehState.flyActive and vehState.root and vehState.root.Parent and not vehState.root.Anchored then
            pcall(function()
                vehState.root.AssemblyLinearVelocity = ZERO_VEC
                vehState.root.AssemblyAngularVelocity = ZERO_VEC
            end)
        end
        vehState.flyActive = false
        vehState.flyUseCF = false
        vehState.flyAnchorCF = nil
        vehState.flyTargetVel = ZERO_VEC
        vehState.flyCurVel = ZERO_VEC
        vehState.flyAngTarget = ZERO_VEC
        vehState.flyLastWritten = ZERO_VEC
        vehState.flyFailFrames = 0
        vehState.flyHoldY = nil
        restoreVehJump()
    end

    local function applyPhysStep()
        if isUnloaded then return end
        local M = cfg().Movement
        if not M then return end
        local _, hum, hrp, alive = resolveLocalRig(workspace.CurrentCamera)
        if not (alive and hrp and hrp.Parent) then return end
        local now = clock()
        if movExtra.frozen and M.AirFreeze and not M.FlyEnabled and movExtra.freezePos then
            hrp.AssemblyLinearVelocity = ZERO_VEC
            hrp.AssemblyAngularVelocity = ZERO_VEC
            hrp.CFrame = cfNew(movExtra.freezePos) * (hrp.CFrame - hrp.CFrame.Position)
            return
        end
        if M.FlyEnabled and ctrlState.flyActive then
            if (M.FlyMode == "CFrame (Обход)" or ctrlState.flyUseCF) and ctrlState.flyAnchor then
                hrp.AssemblyLinearVelocity = ZERO_VEC
                hrp.AssemblyAngularVelocity = ZERO_VEC
                hrp.CFrame = cfNew(ctrlState.flyAnchor) * (hrp.CFrame - hrp.CFrame.Position)
            else
                hrp.AssemblyAngularVelocity = ZERO_VEC
                hrp.AssemblyLinearVelocity = ctrlState.flyTargetVel
            end
        elseif spdState.velActive and M.SpeedEnabled and not M.FlyEnabled and now > spdState.rollbackUntil and now > dashUntil then
            local cv = hrp.AssemblyLinearVelocity
            hrp.AssemblyLinearVelocity = v3(spdState.velTarget.X, cv.Y, spdState.velTarget.Z)
        end
        if movExtra.gliding and M.GlideEnabled and not M.FlyEnabled then
            local cv = hrp.AssemblyLinearVelocity
            local maxFall = clamp(M.GlideSpeed or 16, 4, 55)
            if cv.Y < -maxFall then
                hrp.AssemblyLinearVelocity = v3(cv.X, -maxFall, cv.Z)
            end
        end
        local inSeat = (hum and hum.Parent and hum.SeatPart ~= nil and hum.SeatPart.Parent ~= nil)
        if not inSeat then return end
        if vehState.flyActive and M.VehFlyEnabled and not M.FlyEnabled and vehState.root and vehState.root.Parent then
            local vr = vehState.root
            local vm = (vehState.model and vehState.model.Parent) and vehState.model or nil
            if (M.VehFlyMode == "CFrame (Обход физики)" or vehState.flyUseCF or vr.Anchored) and vehState.flyAnchorCF then
                if not vr.Anchored then
                    vr.AssemblyLinearVelocity = ZERO_VEC
                    vr.AssemblyAngularVelocity = ZERO_VEC
                end
                if vm then
                    local delta = vehState.flyAnchorCF * vr.CFrame:Inverse()
                    pcall(function() vm:PivotTo(delta * vm:GetPivot()) end)
                else
                    vr.CFrame = vehState.flyAnchorCF
                end
            elseif not vr.Anchored then
                vr.AssemblyAngularVelocity = vehState.flyAngTarget
                vr.AssemblyLinearVelocity = vehState.flyTargetVel
            end
        elseif vehState.velActive and M.VehSpeedEnabled and not M.FlyEnabled and not M.VehFlyEnabled and vehState.root and vehState.root.Parent and not vehState.root.Anchored then
            local vcv = vehState.root.AssemblyLinearVelocity
            local outY = vcv.Y
            if vehState.groundHoldY and outY < 0 then
                local dy = vehState.groundHoldY - vehState.root.Position.Y
                outY = dy > 0 and min(dy * 16, 28) or 0
            end
            vehState.root.AssemblyLinearVelocity = v3(vehState.velTarget.X, outY, vehState.velTarget.Z)
        elseif vehState.groundHoldY and vehState.root and vehState.root.Parent and not vehState.root.Anchored then
            local vr = vehState.root
            local vcv = vr.AssemblyLinearVelocity
            if vcv.Y < 0 and vr.Position.Y <= vehState.groundHoldY + 0.35 then
                local dy = vehState.groundHoldY - vr.Position.Y
                vr.AssemblyLinearVelocity = v3(vcv.X, dy > 0 and min(dy * 16, 24) or 0, vcv.Z)
            end
        end
    end

    local function syncStepConn(needStep)
        if needStep and not stepConn then
            stepConn = RunService.Stepped:Connect(function()
                if isUnloaded then return end
                local M = cfg().Movement
                if not M then return end
                local Pr = cfg().Protection
                local char, hum = resolveLocalRig(workspace.CurrentCamera)
                local seated = (hum and hum.Parent) and hum.SeatPart or nil
                local seatedActive = (seated ~= nil and seated.Parent ~= nil and (not M.FlyEnabled))
                local vehNoClipOn = seatedActive and (M.VehNoClip or (M.VehFlyEnabled and M.VehFlyNoClip ~= false))
                if M.NoClip or (M.FlyEnabled and M.FlyNoClip) or vehNoClipOn then
                    if char then applyNoClipStep(char) end
                elseif noclipChar or next(noclipOrig) ~= nil then
                    restoreNoClip()
                end
                if vehNoClipOn then
                    local vm, vr = resolveVehicleAssembly(seated, char)
                    applyVehNoClipStep(vm, vr, char)
                elseif vehState.noclipRoot or vehState.noclipModel or next(vehState.noclipOrig) ~= nil then
                    restoreVehNoClip()
                end
                if Pr and Pr.AntiFling then
                    local nowS = clock()
                    local rescan = (nowS - protState.lastFlingScan) >= 0.4
                    if rescan then
                        protState.lastFlingScan = nowS
                        for _, plr in ipairs(Players:GetPlayers()) do
                            if plr ~= LP then
                                local ch = getChar(plr) or plr.Character
                                if ch and ch.Parent then
                                    for _, desc in ipairs(ch:GetDescendants()) do
                                        if desc:IsA("BasePart") and protState.flingParts[desc] == nil then
                                            protState.flingParts[desc] = desc.CanCollide
                                        end
                                    end
                                end
                            end
                        end
                    end
                    for part in pairs(protState.flingParts) do
                        if part and part.Parent and (not LP or not LP.Character or not part:IsDescendantOf(LP.Character)) then
                            if part.CanCollide then part.CanCollide = false end
                        else
                            protState.flingParts[part] = nil
                        end
                    end
                elseif next(protState.flingParts) ~= nil then
                    restoreAntiFling()
                end
            end)
        elseif not needStep and stepConn then
            safeDestroy(stepConn)
            stepConn = nil
            if noclipChar or next(noclipOrig) ~= nil then
                restoreNoClip()
            end
            if vehState.noclipRoot or vehState.noclipModel or next(vehState.noclipOrig) ~= nil then
                restoreVehNoClip()
            end
            if next(protState.flingParts) ~= nil then
                restoreAntiFling()
            end
        end
    end

    local function syncPhysConn(needPhys)
        if needPhys then
            if not preSimConn then
                preSimConn = PRE_SIM_EVT:Connect(applyPhysStep)
            end
            if not hbConn then
                hbConn = RunService.Heartbeat:Connect(applyPhysStep)
            end
        else
            if preSimConn then safeDestroy(preSimConn); preSimConn = nil end
            if hbConn then safeDestroy(hbConn); hbConn = nil end
        end
    end

    local function restoreFly(hum, hrp)
        local targetHum = hum or flyHum
        if targetHum and targetHum.Parent then
            if origPlatformStand ~= nil then
                pcall(function() targetHum.PlatformStand = origPlatformStand end)
            end
            if targetHum.FloorMaterial == Enum.Material.Air then
                pcall(function() targetHum:ChangeState(Enum.HumanoidStateType.Freefall) end)
            end
        end
        if hrp and hrp.Parent and flyHum then
            pcall(function()
                hrp.AssemblyLinearVelocity = ZERO_VEC
                hrp.AssemblyAngularVelocity = ZERO_VEC
            end)
        end
        origPlatformStand, flyHum, flyCurVel = nil, nil, ZERO_VEC
        ctrlState.flyActive = false
        ctrlState.flyUseCF = false
        ctrlState.flyAnchor = nil
        ctrlState.flyAnchorY = nil
        ctrlState.flyTargetVel = ZERO_VEC
        ctrlState.flyLastWritten = ZERO_VEC
        ctrlState.flyFailFrames = 0
    end

    local function restoreSpeed(hum)
        local targetHum = hum or speedHum
        if targetHum and targetHum.Parent and origWalkSpeed ~= nil then
            pcall(function() targetHum.WalkSpeed = origWalkSpeed end)
        end
        origWalkSpeed, speedHum = nil, nil
    end

    local function restoreJump(hum)
        local targetHum = hum or jumpHum
        if targetHum and targetHum.Parent then
            pcall(function()
                if origJumpPower ~= nil then targetHum.JumpPower = origJumpPower end
                if origJumpHeight ~= nil then targetHum.JumpHeight = origJumpHeight end
            end)
        end
        origJumpPower, origJumpHeight, jumpHum = nil, nil, nil
    end

    local function restoreGravity()
        if origGravity ~= nil then
            pcall(function() workspace.Gravity = origGravity end)
            origGravity = nil
        end
    end

    local function restoreVehicleSeat(onlySeat)
        for seat, props in pairs(vehState.origSeatProps) do
            if not onlySeat or seat == onlySeat then
                if seat and seat.Parent and seat:IsA("VehicleSeat") then
                    pcall(function()
                        seat.MaxSpeed = props.maxSpd
                        seat.Torque = props.torque
                        seat.TurnSpeed = props.turnSpd
                    end)
                end
                vehState.origSeatProps[seat] = nil
            end
        end
        if not onlySeat or vehState.lastSeat == onlySeat then
            vehState.lastSeat = nil
        end
        if not onlySeat then
            restoreVehFly()
            restoreVehNoClip()
            vehState.velActive = false
            vehState.velTarget = ZERO_VEC
            vehState.root = nil
            vehState.model = nil
            vehState.prevPos = nil
            vehState.prevDir = ZERO_VEC
            vehState.prevSpeedOut = 0
            vehState.lastCFDelta = ZERO_VEC
            vehState.rollbackUntil = 0
            vehState.pulsePhase = true
            vehState.pulseTimer = 0
        end
    end

    local function findNearestSeat(hrp, char, M, now)
        local seats = VehSys.getSeats(now)
        local filter = M.VehSeatFilter or "Сначала VehicleSeat, затем Seat"
        local maxR = clamp(M.VehSearchRadius or 400, 20, 3000)
        local myPos = hrp.Position
        local bestSeat, bestTier, bestDist = nil, 99, maxR + 1

        for i = 1, #seats do
            local s = seats[i]
            if s and s.Parent and s:IsDescendantOf(workspace) then
                local isVeh = s:IsA("VehicleSeat")
                local allowed = isVeh or (filter ~= "Только VehicleSeat")
                if allowed and not s.Disabled and s.Occupant == nil then
                    local badUntil = vehState.badSeats[s]
                    if not (badUntil and now < badUntil) then
                        local anc = s:FindFirstAncestorOfClass("Model")
                        if anc == workspace then anc = nil end
                        if not (anc and (anc == char or Players:GetPlayerFromCharacter(anc))) then
                            local d = (s.Position - myPos).Magnitude
                            if d <= maxR then
                                local tier = 99
                                if isVeh then
                                    tier = (not s.Anchored) and 1 or 2
                                elseif VehSys.isVehicleSeat(s) then
                                    tier = (not s.Anchored) and 3 or 4
                                elseif not s.Anchored then
                                    tier = 5
                                elseif filter == "Любое сиденье (Seat)" then
                                    tier = 6
                                end
                                if tier < bestTier or (tier == bestTier and d < bestDist) then
                                    bestSeat, bestTier, bestDist = s, tier, d
                                end
                            end
                        end
                    end
                end
            end
        end
        return bestSeat, bestDist
    end

    local function trySitInSeat(seat, hum, hrp, dist, now)
        if not (seat and seat.Parent and hum and hum.Parent and hrp and hrp.Parent) then return end
        if now - vehState.lastSitTry < 0.45 then return end
        vehState.lastSitTry = now

        local tries = (vehState.sitTries[seat] or 0) + 1
        vehState.sitTries[seat] = tries
        if tries > 4 then
            vehState.badSeats[seat] = now + 4.0
            vehState.sitTries[seat] = 0
            return
        end

        if dist > 7 then
            hrp.AssemblyLinearVelocity = ZERO_VEC
            hrp.AssemblyAngularVelocity = ZERO_VEC
            hrp.CFrame = seat.CFrame * cfNew(0, 1.8, 0)
        end

        if hum.Sit then
            pcall(function() hum.Sit = false end)
        end
        pcall(seat.Sit, seat, hum)

        local g = getgenv_()
        local fti = (type(firetouchinterest) == "function" and firetouchinterest) or (g and type(g.firetouchinterest) == "function" and g.firetouchinterest) or nil
        if fti then
            pcall(fti, hrp, seat, 0)
            task.delay(0.04, function()
                if not isUnloaded and hrp and hrp.Parent and seat and seat.Parent then
                    pcall(fti, hrp, seat, 1)
                end
            end)
        end
        local fpp = (type(fireproximityprompt) == "function" and fireproximityprompt) or (g and type(g.fireproximityprompt) == "function" and g.fireproximityprompt) or nil
        if fpp then
            local pScope = seat:FindFirstAncestorOfClass("Model")
            if pScope == workspace or not pScope then pScope = seat.Parent end
            if pScope then
                for _, ch in ipairs(pScope:GetDescendants()) do
                    if ch:IsA("ProximityPrompt") and ch.Enabled and (ch.Parent and ch.Parent:IsA("BasePart")) then
                        if (ch.Parent.Position - seat.Position).Magnitude <= 14 then
                            pcall(fpp, ch)
                            break
                        end
                    end
                end
            end
        end
    end

    local function rollHopDelay(timing)
        if timing == "Легит (90%)" then
            if math.random() <= 0.90 then return 0 end
            return 0.014 + math.random() * 0.024
        elseif timing == "Случайный (80%)" then
            if math.random() <= 0.80 then return 0 end
            return 0.008 + math.random() * 0.048
        end
        return 0
    end

    local function wrapAngle(a)
        while a > PI do a -= TWO_PI end
        while a < -PI do a += TWO_PI end
        return a
    end

    local function camMoveDir(cam, includeY, typing, allowWHeld)
        if typing then return ZERO_VEC end
        local look = cam and cam.CFrame.LookVector or v3(0, 0, -1)
        local right = cam and cam.CFrame.RightVector or v3(1, 0, 0)
        if not includeY then
            local fx, fz = look.X, look.Z
            local fl = sqrt(fx * fx + fz * fz)
            look = fl > 1e-4 and v3(fx / fl, 0, fz / fl) or v3(0, 0, -1)
            local rx, rz = right.X, right.Z
            local rl = sqrt(rx * rx + rz * rz)
            right = rl > 1e-4 and v3(rx / rl, 0, rz / rl) or v3(1, 0, 0)
        end
        local dir = ZERO_VEC
        if UIS:IsKeyDown(Enum.KeyCode.W) or (allowWHeld and physW) then dir += look end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= look end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir += right end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= right end
        if includeY then
            if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) or physSpace then dir += UP_AXIS end
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.Q) then dir -= UP_AXIS end
        end
        local mag = dir.Magnitude
        return mag > 1e-4 and (dir / mag) or ZERO_VEC
    end

    local function resolveMoveXZ(hum, cam, typing, menuOpen)
        if hum and hum.Parent then
            local md = hum.MoveDirection
            local dir = v3(md.X, 0, md.Z)
            if dir.Magnitude > 0.05 then
                return dir / dir.Magnitude
            end
        end
        if not typing and not menuOpen then
            return camMoveDir(cam, false, false, true)
        end
        return ZERO_VEC
    end

    local function wallSafeStep(char, cam, origin, dir, dist)
        if dist <= 0.001 then return 0, 0 end
        fillRayIgnore(char, cam)
        local res = rawRay(origin, dir * (dist + 1.45), movRayParams)
        if res and res.Instance and res.Instance.CanCollide then
            if abs(dir.Y) < 0.2 then
                local highHit = rawRay(origin + v3(0, 1.75, 0), dir * (dist + 1.45), movRayParams)
                if not highHit or not highHit.Instance or not highHit.Instance.CanCollide then
                    local downHit = rawRay(origin + dir * (dist + 0.6) + v3(0, 1.75, 0), v3(0, -3.2, 0), movRayParams)
                    if downHit and downHit.Position.Y > origin.Y - 1.2 then
                        local lift = clamp(downHit.Position.Y - origin.Y + 2.8, 0.05, 2.2)
                        return dist, lift
                    end
                end
            end
            return max(0, res.Distance - 1.35), 0
        end
        return dist, 0
    end

    local function estimateFootDist(char, hum, hrp)
        if rigState.footChar == char then return end
        local halfY = hrp.Size.Y * 0.5
        local d = halfY
        if hum and hum.HipHeight > 0.05 then
            d = halfY + hum.HipHeight
        elseif hum and hum.RigType == Enum.HumanoidRigType.R6 then
            d = halfY + 2.0
        else
            d = max(halfY, 2.5)
        end
        if char:IsA("Model") and hrp.CFrame.UpVector.Y > 0.7 then
            for _, nm in ipairs({ "LeftFoot", "RightFoot", "Left Leg", "Right Leg", "Collider", "Capsule" }) do
                local p = char:FindFirstChild(nm)
                if p and p:IsA("BasePart") then
                    local rel = hrp.Position.Y - (p.Position.Y - p.Size.Y * 0.5)
                    if rel >= 1.2 and rel <= 5.2 and rel > d then
                        d = rel
                    end
                end
            end
        end
        rigState.footChar = char
        rigState.footDist = clamp(d, 1.5, 5.2)
    end

    local function probeGrounded(char, hum, hrp, cam, curVel, now, allowCal)
        estimateFootDist(char, hum, hrp)
        local st = (hum and hum.Parent) and hum:GetState() or Enum.HumanoidStateType.Physics
        local hasController = hrp:FindFirstChildOfClass("LinearVelocity") ~= nil
            or hrp:FindFirstChildOfClass("VectorForce") ~= nil
            or (char:IsA("Model") and char:FindFirstChildOfClass("ControllerManager") ~= nil)
        local isCustomHum = (not hum) or hasController or hum.PlatformStand
            or (st == Enum.HumanoidStateType.Physics)
            or (st == Enum.HumanoidStateType.PlatformStanding)
            or (hum.EvaluateStateMachine == false)

        local stdGround = (not isCustomHum) and (
            (hum.FloorMaterial ~= Enum.Material.Air)
            or st == Enum.HumanoidStateType.Running
            or st == Enum.HumanoidStateType.Landed
            or st == Enum.HumanoidStateType.RunningNoPhysics
        )

        fillRayIgnore(char, cam)
        if allowCal and abs(curVel.Y) < 0.45 and abs(rigState.prevVelY) < 0.45 then
            local calHit = rawRay(hrp.Position, v3(0, -6.2, 0), movRayParams)
            if calHit and calHit.Instance and calHit.Instance.CanCollide and calHit.Normal.Y > 0.75 and calHit.Distance >= 0.8 and calHit.Distance <= 5.2 then
                rigState.footDist = calHit.Distance
            end
        end

        if stdGround then
            return true, isCustomHum, st
        end

        local rayGround = false
        local canLandVel = curVel.Y <= 8.5 and ((now - lastHopAt) >= 0.20 or curVel.Y <= 4.5)
        if canLandVel then
            local checkLen = rigState.footDist + ((abs(curVel.Y) < 2.2) and 0.30 or 0.16)
            local pos = hrp.Position
            local hit = rawRay(pos, v3(0, -checkLen, 0), movRayParams)
            if not (hit and hit.Instance and hit.Instance.CanCollide and hit.Normal.Y > 0.45) then
                for _, ox in ipairs({ -0.55, 0.55 }) do
                    for _, oz in ipairs({ -0.55, 0.55 }) do
                        local h2 = rawRay(pos + v3(ox, 0, oz), v3(0, -checkLen, 0), movRayParams)
                        if h2 and h2.Instance and h2.Instance.CanCollide and h2.Normal.Y > 0.45 then
                            hit = h2
                            break
                        end
                    end
                    if hit and hit.Instance and hit.Instance.CanCollide and hit.Normal.Y > 0.45 then break end
                end
            end
            if hit and hit.Instance and hit.Instance.CanCollide and hit.Normal.Y > 0.45 then
                rayGround = true
            elseif rigState.prevVelY < -8.0 and curVel.Y >= -1.5 and curVel.Y <= 4.0 then
                local snapHit = rawRay(pos, v3(0, -(rigState.footDist + 0.55), 0), movRayParams)
                if snapHit and snapHit.Instance and snapHit.Instance.CanCollide and snapHit.Normal.Y > 0.45 then
                    rayGround = true
                end
            end
        end

        return rayGround, isCustomHum, st
    end

    local function triggerBhopJump(hum, M, isCustomHum)
        lastHopAt = clock()
        if hum and hum.Parent and not isCustomHum then
            hum.Jump = true
            if hum.FloorMaterial ~= Enum.Material.Air then
                pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
            end
        end
        if M.BhopTapSpace or isCustomHum then
            local kp, kr = getKeyFns()
            if kp and kr then
                local held = physSpace or UIS:IsKeyDown(Enum.KeyCode.Space)
                if held then
                    pendingSynthSpaceUp += 1
                    synthSpaceAt = clock()
                    simSendingKey = true
                    pcall(kr, 0x20)
                    simSendingKey = false
                    task.delay(0.016, function()
                        if isUnloaded then return end
                        simSendingKey = true
                        pcall(kp, 0x20)
                        simSendingKey = false
                    end)
                else
                    simSpaceIgnore = true
                    simSendingKey = true
                    pcall(kp, 0x20)
                    simSendingKey = false
                    task.delay(0.025, function()
                        simSendingKey = true
                        pcall(kr, 0x20)
                        simSendingKey = false
                        simSpaceIgnore = false
                    end)
                end
            end
        end
    end

    local function triggerDash()
        local M = cfg().Movement
        if not (M and M.DashEnabled) or M.FlyEnabled then return end
        local now = clock()
        if now - lastDashAt < clamp(M.DashCooldown or 0.8, 0.15, 5.0) then return end
        local cam = workspace.CurrentCamera
        local _, hum, hrp, alive = resolveLocalRig(cam)
        if not (alive and hrp and cam) then return end
        local is3D = (M.DashMode == "По камере (3D / Воздух)")
        local dir = camMoveDir(cam, is3D, false, true)
        if dir.Magnitude < 0.05 then
            local lv = cam.CFrame.LookVector
            if is3D then
                dir = lv.Magnitude > 1e-4 and lv.Unit or hrp.CFrame.LookVector
            else
                local xz = v3(lv.X, 0, lv.Z)
                dir = xz.Magnitude > 1e-4 and (xz / xz.Magnitude) or hrp.CFrame.LookVector
            end
        end
        local pwr = clamp(M.DashPower or 68, 20, 180)
        lastDashAt = now
        dashUntil = now + 0.14
        dashDir = dir
        if hum and hum.Parent and not hum.PlatformStand then
            hrp.AssemblyLinearVelocity = dir * pwr + v3(0, is3D and 4 or 12, 0)
        else
            hrp.AssemblyLinearVelocity = dir * pwr + v3(0, is3D and 4 or 12, 0)
        end
    end

    local function triggerClickTP()
        local M = cfg().Movement
        if not (M and M.ClickTPEnabled) then return end
        local cam = workspace.CurrentCamera
        local char, _, hrp, alive = resolveLocalRig(cam)
        if not (alive and hrp and cam) then return end
        local mp = UIS:GetMouseLocation()
        local ray = cam:ViewportPointToRay(mp.X, mp.Y)
        fillRayIgnore(char, cam)
        local res = rawRay(ray.Origin, ray.Direction * 14500, movRayParams)
            or rawRay(ray.Origin + ray.Direction * 14500, ray.Direction * 10500, movRayParams)
        if res and res.Position then
            local rot = hrp.CFrame - hrp.CFrame.Position
            local nrm = res.Normal or UP_AXIS
            local dest = res.Position + nrm * 2.4 + v3(0, nrm.Y >= 0 and 1.2 or -1.4, 0)
            hrp.AssemblyLinearVelocity = ZERO_VEC
            hrp.AssemblyAngularVelocity = ZERO_VEC
            hrp.CFrame = cfNew(dest) * rot
        end
    end

    local function onInputBegan(inp)
        if isUnloaded or simSendingKey then return end
        ensureFocusConn()
        local kc = inp.KeyCode
        if not simSpaceIgnore and kc == Enum.KeyCode.Space then
            physSpace = true
            local M = cfg().Movement
            if M and M.InfJump and not M.FlyEnabled and not M.AirFreeze then
                local _, hum, hrp, alive = resolveLocalRig(workspace.CurrentCamera)
                if alive and hrp then
                    if hum and hum.Parent then
                        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
                    end
                    local v = hrp.AssemblyLinearVelocity
                    local baseJp = (hum and hum.UseJumpPower ~= false and hum.JumpPower) or 50
                    local jv = M.JumpEnabled and max(clamp(M.JumpPower or 75, 20, 350), baseJp) or max(baseJp, 50)
                    if v.Y < jv * 0.82 then
                        hrp.AssemblyLinearVelocity = v3(v.X, jv, v.Z)
                    end
                    if not hum or hum.PlatformStand then
                        hrp.CFrame = hrp.CFrame + v3(0, 1.4, 0)
                    end
                end
            end
        elseif not simWIgnore and kc == Enum.KeyCode.W then
            physW = true
        end
    end

    local function onInputEnded(inp)
        if isUnloaded or simSendingKey then return end
        local kc = inp.KeyCode
        if kc == Enum.KeyCode.Space then
            if pendingSynthSpaceUp > 0 and (clock() - synthSpaceAt) < 0.08 then
                pendingSynthSpaceUp -= 1
            elseif not simSpaceIgnore then
                physSpace = false
            end
        elseif not simWIgnore and kc == Enum.KeyCode.W then
            physW = false
            simWReleased = false
        end
    end

    local function pushSafePos(cf, hrpPos, char, cam)
        fillRayIgnore(char, cam)
        local gHit = rawRay(hrpPos, v3(0, -14, 0), movRayParams)
        if gHit and gHit.Instance and gHit.Instance.CanCollide then
            local h = (safeRing.head % 6) + 1
            safeRing.head = h
            safeRing.buf[h] = cf
        end
    end

    local function getBestSafeCF()
        local idx = safeRing.head
        if idx == 0 then return nil end
        local fallback = safeRing.buf[idx]
        local olderIdx = ((idx - 3) % 6) + 1
        return safeRing.buf[olderIdx] or fallback
    end

    local function update(dt)
        local M = cfg().Movement
        local Pr = cfg().Protection
        if not M then return end

        local now = clock()
        local protActive = Pr and (Pr.AntiFling or Pr.AntiRagdoll or Pr.AntiSit or Pr.AntiAFK or Pr.AutoRespawn or Pr.RespawnTPBack or Pr.NoFallDamage)
        local anyActive = M.FlyEnabled or M.SpeedEnabled or M.TPSpeedEnabled or M.VehSpeedEnabled
            or M.VehFlyEnabled or M.VehNoClip or M.NoClip
            or M.JumpEnabled or M.GravityEnabled or M.BhopEnabled
            or M.SpiderEnabled or M.AntiVoid or M.NoSlowdown
            or M.AirControl or M.GlideEnabled or M.WalkOnWater or M.AirFreeze
            or (now <= dashUntil) or protActive
        local hasPending = (origGravity ~= nil) or (origWalkSpeed ~= nil) or (origJumpPower ~= nil)
            or (origJumpHeight ~= nil) or (flyHum ~= nil) or (noclipChar ~= nil) or ctrlState.flyActive
            or movExtra.frozen or movExtra.gliding
            or (vehState.lastSeat ~= nil) or vehState.velActive or vehState.flyActive
            or (vehState.noclipRoot ~= nil) or (vehState.disabledJumpHum ~= nil)
            or (protState.idledConn ~= nil) or (protState.ragHum ~= nil) or (protState.sitHum ~= nil)
            or (next(protState.flingParts) ~= nil) or protState.wasDead
            or simHeldA or simHeldD or simWReleased or (stepConn ~= nil) or (preSimConn ~= nil) or (hbConn ~= nil)
        if not anyActive and not hasPending then
            return
        end

        ensureFocusConn()
        syncAntiAFK(Pr and Pr.AntiAFK == true)
        syncStepConn(M.NoClip or (M.FlyEnabled and M.FlyNoClip) or M.VehNoClip or (M.VehFlyEnabled and M.VehFlyNoClip ~= false) or (Pr and Pr.AntiFling == true))

        local cam = workspace.CurrentCamera
        local char, hum, hrp, alive = resolveLocalRig(cam)
        local typing = UIS:GetFocusedTextBox() ~= nil
        local menuOpen = Library and Library._window and Library._window._visible
        local stepDt = clamp(dt or 0.016, 0.001, 0.06)

        if M.GravityEnabled then
            if origGravity == nil then origGravity = workspace.Gravity end
            local targetG = clamp(M.Gravity or 196.2, 0, 500)
            if abs(workspace.Gravity - targetG) > 0.05 then
                workspace.Gravity = targetG
            end
        elseif origGravity ~= nil then
            restoreGravity()
        end

        if not alive or not hrp then
            syncPhysConn(false)
            movExtra.frozen = false
            movExtra.freezePos = nil
            movExtra.gliding = false
            spdState.velActive = false
            spdState.prevPos = nil
            spdState.cfFallback = false
            spdState.velAppliedFrames = 0
            restoreVehicleSeat(nil)
            restoreFly(hum, hrp)
            restoreSpeed(nil)
            restoreJump(nil)
            restoreAntiRagdoll()
            restoreAntiSit()
            setStrafeKey(0, nil)
            setBhopWReleased(false)
            lastCamYaw, yawAccum = nil, 0
            wasGrounded = false
            rigState.prevVelY = 0
            if hrp and hrp.Parent and Pr and Pr.RespawnTPBack and not protState.wasDead then
                local voidMinY = (workspace.FallenPartsDestroyHeight or -500) + 25
                if hrp.Position.Y > voidMinY then
                    protState.deathPos = hrp.CFrame
                end
            end
            protState.wasDead = true
            protState.tpBackCF = nil
            protState.tpBackUntil = 0
            if Pr and Pr.AutoRespawn and (now - protState.lastRespawnAt) >= 1.25 then
                protState.lastRespawnAt = now
                if type(replicatesignal) == "function" and LP then
                    pcall(replicatesignal, LP.Kill)
                end
            end
            return
        end

        if protState.wasDead then
            protState.wasDead = false
            if Pr and Pr.RespawnTPBack and protState.deathPos then
                protState.tpBackCF = protState.deathPos
                protState.tpBackUntil = now + 0.28
                protState.deathPos = nil
            else
                protState.deathPos = nil
                protState.tpBackCF = nil
                protState.tpBackUntil = 0
            end
        elseif Pr and Pr.RespawnTPBack then
            local voidMinY = (workspace.FallenPartsDestroyHeight or -500) + 25
            if hrp.Position.Y > voidMinY and now >= protState.tpBackUntil then
                protState.deathPos = hrp.CFrame
            end
        end

        if protState.tpBackCF and now <= protState.tpBackUntil then
            pcall(function()
                hrp.AssemblyLinearVelocity = ZERO_VEC
                hrp.AssemblyAngularVelocity = ZERO_VEC
                hrp.CFrame = protState.tpBackCF + v3(0, 2, 0)
            end)
        elseif protState.tpBackCF and now > protState.tpBackUntil then
            protState.tpBackCF = nil
            protState.tpBackUntil = 0
        end

        -- Protections (Anti-Ragdoll, Anti-Sit, Anti-Fling velocity clamp, NoFallDamage)
        if Pr and Pr.AntiRagdoll and hum and hum.Parent then
            if protState.ragHum ~= hum then
                restoreAntiRagdoll()
                protState.ragHum = hum
                pcall(function()
                    hum:SetStateEnabled(Enum.HumanoidStateType.Ragdoll, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.FallingDown, false)
                    hum:SetStateEnabled(Enum.HumanoidStateType.Physics, false)
                end)
            end
            local st = hum:GetState()
            if st == Enum.HumanoidStateType.Ragdoll or st == Enum.HumanoidStateType.FallingDown or st == Enum.HumanoidStateType.Physics then
                pcall(function() hum:ChangeState(Enum.HumanoidStateType.GettingUp) end)
            end
            if hum.PlatformStand and not M.FlyEnabled then
                hum.PlatformStand = false
            end
        elseif protState.ragHum then
            restoreAntiRagdoll()
        end

        if Pr and Pr.AntiSit and hum and hum.Parent and not M.VehSpeedEnabled and not M.VehFlyEnabled then
            if protState.sitHum ~= hum then
                restoreAntiSit()
                protState.sitHum = hum
                pcall(function() hum:SetStateEnabled(Enum.HumanoidStateType.Seated, false) end)
            end
            if hum.Sit then
                hum.Sit = false
                pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
            end
        elseif protState.sitHum then
            restoreAntiSit()
        end

        local curVel = hrp.AssemblyLinearVelocity
        if Pr and Pr.AntiFling and not M.FlyEnabled and not M.VehFlyEnabled and not M.VehSpeedEnabled and now > dashUntil then
            local angVel = hrp.AssemblyAngularVelocity
            if angVel.Magnitude > 35 then
                hrp.AssemblyAngularVelocity = ZERO_VEC
            end
            if curVel.Magnitude > 175 and (not hum or not hum.SeatPart) then
                hrp.AssemblyLinearVelocity = ZERO_VEC
                curVel = ZERO_VEC
            end
        end

        if Pr and Pr.NoFallDamage and not M.FlyEnabled and (not hum or not hum.SeatPart) then
            if curVel.Y < -48 then
                fillRayIgnore(char, cam)
                local nearGround = rawRay(hrp.Position, v3(0, -10.5, 0), movRayParams)
                if nearGround and nearGround.Instance and nearGround.Instance.CanCollide then
                    hrp.AssemblyLinearVelocity = v3(curVel.X, -18, curVel.Z)
                    curVel = hrp.AssemblyLinearVelocity
                    if hum and hum.Parent then
                        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Landed) end)
                    end
                end
            end
        end

        local grav = max(workspace.Gravity or 196.2, 10)
        local realHorizSpd = sqrt(curVel.X * curVel.X + curVel.Z * curVel.Z)

        -- Anti-Rubberband / Rollback Detector
        if (M.SpeedEnabled or M.TPSpeedEnabled) and M.SpeedAntiRubberband ~= false and not M.FlyEnabled then
            if stepDt < 0.08 and spdState.prevPos and spdState.prevDir.Magnitude > 0.1 and spdState.prevSpeedOut > 22 then
                local actualDelta = hrp.Position - spdState.prevPos
                local horizActual = v3(actualDelta.X, 0, actualDelta.Z)
                local proj = horizActual:Dot(spdState.prevDir)
                if proj < -4.0 and horizActual.Magnitude > 4.5 and horizActual.Magnitude < 80 then
                    spdState.rollbackUntil = now + 0.35
                    spdState.pulsePhase = false
                    spdState.pulseTimer = 0
                    hrp.AssemblyLinearVelocity = v3(0, curVel.Y, 0)
                    curVel = hrp.AssemblyLinearVelocity
                end
            end
        else
            spdState.rollbackUntil = 0
        end

        if spdState.prevPos and spdState.prevDt > 0.001 then
            local hd = (hrp.Position - spdState.prevPos) - spdState.lastCFDelta
            local worldHoriz = sqrt(hd.X * hd.X + hd.Z * hd.Z) / spdState.prevDt
            if worldHoriz > realHorizSpd and worldHoriz < 300 then
                realHorizSpd = worldHoriz
            end
        end
        spdState.prevPos = hrp.Position
        spdState.prevDt = stepDt
        spdState.lastCFDelta = ZERO_VEC

        -- Ground probe (supports both standard Humanoid and full custom controllers)
        local flyCoolOk = (now - rigState.lastFlyAt) > 0.25
        local grounded, isCustomHum, humSt = probeGrounded(char, hum, hrp, cam, curVel, now, flyCoolOk)

        local seatedNow = (hum and hum.Parent) and hum.SeatPart or nil
        if seatedNow and (not seatedNow.Parent or seatedNow == hrp) then seatedNow = nil end

        -- Air Freeze (anchors position in mid-air without disabling camera turn)
        if M.AirFreeze and not M.FlyEnabled and not seatedNow then
            if not movExtra.frozen or not movExtra.freezePos then
                movExtra.frozen = true
                movExtra.freezePos = hrp.Position
            end
            hrp.AssemblyLinearVelocity = ZERO_VEC
            hrp.AssemblyAngularVelocity = ZERO_VEC
            hrp.CFrame = cfNew(movExtra.freezePos) * (hrp.CFrame - hrp.CFrame.Position)
            curVel = ZERO_VEC
        else
            movExtra.frozen = false
            movExtra.freezePos = nil
        end

        -- Walk on Water (Jesus)
        if M.WalkOnWater and not M.FlyEnabled and not movExtra.frozen and not seatedNow then
            fillRayIgnore(char, cam)
            movExtra.waterRayParams.FilterDescendantsInstances = movRayIgnore
            local wHit = rawRay(hrp.Position + v3(0, 7.5, 0), v3(0, -14.5, 0), movExtra.waterRayParams)
            if wHit and wHit.Instance and wHit.Instance:IsA("Terrain") and wHit.Material == Enum.Material.Water then
                local surfY = wHit.Position.Y + rigState.footDist + 0.12
                if hrp.Position.Y <= surfY + 0.40 then
                    if hrp.Position.Y < surfY - 0.04 then
                        local stepUp = min(surfY - hrp.Position.Y, 1.8)
                        hrp.CFrame = hrp.CFrame + v3(0, stepUp, 0)
                    end
                    if curVel.Y < 0 then
                        hrp.AssemblyLinearVelocity = v3(curVel.X, 0, curVel.Z)
                        curVel = hrp.AssemblyLinearVelocity
                    end
                    if hum and hum.Parent and hum:GetState() == Enum.HumanoidStateType.Swimming then
                        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
                    end
                    grounded = true
                end
            end
        end

        -- Smart Anti-Void
        if M.AntiVoid then
            local voidLimit = (workspace.FallenPartsDestroyHeight or -500) + 35
            if grounded and curVel.Y > -6 and hrp.Position.Y > voidLimit + 20 then
                if now - safeRing.lastAt >= 0.16 then
                    safeRing.lastAt = now
                    pushSafePos(hrp.CFrame, hrp.Position, char, cam)
                end
            end
            local rescueCF = getBestSafeCF()
            local smartTrip = false
            if M.AntiVoidMode ~= "Только порог карты" and rescueCF then
                local drop = rescueCF.Position.Y - hrp.Position.Y
                if drop >= clamp(M.AntiVoidDropDist or 65, 25, 250) and curVel.Y < -42 then
                    fillRayIgnore(char, cam)
                    local floorBelow = rawRay(hrp.Position, v3(0, -45, 0), movRayParams)
                    if not floorBelow then smartTrip = true end
                end
            end
            if (hrp.Position.Y < voidLimit or smartTrip) and rescueCF then
                hrp.AssemblyLinearVelocity = ZERO_VEC
                hrp.AssemblyAngularVelocity = ZERO_VEC
                hrp.CFrame = rescueCF + v3(0, 3.2, 0)
                if ctrlState.flyActive then ctrlState.flyAnchor = hrp.Position end
                rigState.prevVelY = 0
                return
            end
        end

        -- Independent NoSlowdown + Base Speed Tracking
        local wsMode = (M.SpeedEnabled and M.SpeedMode == "WalkSpeed (Стандарт)")
        if hum and hum.Parent then
            if M.NoSlowdown and not wsMode then
                if hum.WalkSpeed > 0.1 and hum.WalkSpeed < 16 then
                    hum.WalkSpeed = 16
                end
            end
            if hum.WalkSpeed >= 12 and not wsMode then
                spdState.baseWS = hum.WalkSpeed
            end
        end
        if (isCustomHum or not hum or hum.WalkSpeed < 12) and not M.SpeedEnabled and not M.TPSpeedEnabled and grounded then
            if realHorizSpd >= 12 and realHorizSpd <= 32 then
                spdState.baseWS = realHorizSpd
            end
        end

        -- SpeedHack with Interval Bypass + Custom Controller Fallback
        if speedHum and speedHum ~= hum then restoreSpeed(speedHum) end
        if spdState.velActive and spdState.velAppliedFrames >= 2 and spdState.velLastSpd > 8 then
            if realHorizSpd < spdState.velLastSpd * 0.72 and (spdState.velLastSpd - realHorizSpd) > 3.5 then
                spdState.cfFallback = true
            end
        elseif not M.SpeedEnabled then
            spdState.cfFallback = false
            spdState.velAppliedFrames = 0
        end

        spdState.velActive = false
        spdState.prevDir = ZERO_VEC
        spdState.prevSpeedOut = 0

        local seatedPart = seatedNow

        local inRollback = (now < spdState.rollbackUntil)
        if M.SpeedEnabled and not M.FlyEnabled and not movExtra.frozen and not seatedPart and not inRollback then
            local mode = M.SpeedMode or "Pulse (Обход интервалов)"
            local rawSpd = clamp(M.SpeedValue or 32, 4, 250)
            local dir = resolveMoveXZ(hum, cam, typing, menuOpen)

            if mode == "WalkSpeed (Стандарт)" and hum and hum.Parent and not isCustomHum then
                if speedHum ~= hum or origWalkSpeed == nil then
                    speedHum = hum
                    origWalkSpeed = hum.WalkSpeed
                end
                if abs(hum.WalkSpeed - rawSpd) > 0.05 then
                    hum.WalkSpeed = rawSpd
                end
                if dir.Magnitude > 0.05 then
                    spdState.prevDir = dir
                    spdState.prevSpeedOut = rawSpd
                end
            else
                if origWalkSpeed ~= nil then restoreSpeed(hum) end
                if dir.Magnitude > 0.05 and now > dashUntil then
                    local useVel = false
                    local forceCF = (mode == "CFrame (Кастом мувмент)") or (mode == "WalkSpeed (Стандарт)" and isCustomHum)
                    local outSpd = spdState.baseWS or 16
                    if mode == "Safe +35% (Без флага)" then
                        local mult = clamp(M.SpeedSafeMult or 1.34, 1.12, 1.70)
                        outSpd = (spdState.baseWS or 16) * mult
                        useVel = true
                    elseif mode == "Velocity (Обход WalkSpeed)" or mode == "CFrame (Кастом мувмент)" or mode == "WalkSpeed (Стандарт)" then
                        outSpd = rawSpd
                        useVel = not forceCF
                    elseif mode == "Pulse (Обход интервалов)" then
                        local onT = clamp(M.SpeedPulseOn or 0.11, 0.04, 0.45)
                        local offT = clamp(M.SpeedPulseOff or 0.24, 0.08, 0.80)
                        spdState.pulseTimer += stepDt
                        if spdState.pulsePhase and spdState.pulseTimer >= onT then
                            spdState.pulsePhase = false
                            spdState.pulseTimer = 0
                        elseif (not spdState.pulsePhase) and spdState.pulseTimer >= offT then
                            spdState.pulsePhase = true
                            spdState.pulseTimer = 0
                        end
                        if spdState.pulsePhase then
                            outSpd = rawSpd
                            useVel = true
                        end
                    elseif mode == "LowHop (Прыжки + Воздух)" then
                        if grounded and (now - spdState.lowHopLast) >= 0.12 then
                            spdState.lowHopLast = now
                            hrp.AssemblyLinearVelocity = v3(curVel.X, 23, curVel.Z)
                            curVel = hrp.AssemblyLinearVelocity
                        end
                        if not grounded or (now - spdState.lowHopLast) < 0.06 then
                            outSpd = rawSpd
                            useVel = true
                        end
                    end

                    if forceCF or (useVel and (spdState.cfFallback or isCustomHum)) then
                        local curMoveSpd = min(realHorizSpd, outSpd)
                        local deltaSpd = forceCF and max(0, outSpd - (isCustomHum and curMoveSpd or 0)) or max(0, outSpd - curMoveSpd)
                        if deltaSpd > 0.5 then
                            local sDist, lift = wallSafeStep(char, cam, hrp.Position, dir, deltaSpd * stepDt)
                            if sDist > 0.001 then
                                local stepVec = dir * sDist + v3(0, lift, 0)
                                hrp.CFrame = hrp.CFrame + stepVec
                                spdState.lastCFDelta = spdState.lastCFDelta + stepVec
                            end
                        end
                        spdState.prevDir = dir
                        spdState.prevSpeedOut = outSpd
                    end

                    if useVel then
                        spdState.velTarget = dir * outSpd
                        spdState.velActive = true
                        spdState.velAppliedFrames += 1
                        spdState.velLastSpd = outSpd
                        spdState.prevDir = dir
                        spdState.prevSpeedOut = outSpd
                        hrp.AssemblyLinearVelocity = v3(spdState.velTarget.X, curVel.Y, spdState.velTarget.Z)
                        curVel = hrp.AssemblyLinearVelocity
                    else
                        spdState.velAppliedFrames = 0
                    end
                else
                    spdState.pulsePhase = true
                    spdState.pulseTimer = 0
                    spdState.velAppliedFrames = 0
                end
            end
        else
            if origWalkSpeed ~= nil then
                restoreSpeed(hum)
            end
            if M.NoSlowdown and not M.FlyEnabled and not typing then
                local dir = resolveMoveXZ(hum, cam, typing, menuOpen)
                if dir.Magnitude > 0.05 and realHorizSpd < 15.5 and grounded then
                    if isCustomHum then
                        local extra = max(0, 16 - realHorizSpd) * stepDt
                        local sDist, lift = wallSafeStep(char, cam, hrp.Position, dir, extra)
                        if sDist > 0.001 then
                            local stepVec = dir * sDist + v3(0, lift, 0)
                            hrp.CFrame = hrp.CFrame + stepVec
                            spdState.lastCFDelta = spdState.lastCFDelta + stepVec
                        end
                    else
                        hrp.AssemblyLinearVelocity = v3(dir.X * 16, curVel.Y, dir.Z * 16)
                        curVel = hrp.AssemblyLinearVelocity
                    end
                end
            end
        end

        -- Jump Power / Jump Height
        if jumpHum and jumpHum ~= hum then restoreJump(jumpHum) end
        if M.JumpEnabled and hum and hum.Parent then
            if jumpHum ~= hum or origJumpPower == nil then
                jumpHum = hum
                origJumpPower = hum.JumpPower
                origJumpHeight = hum.JumpHeight
            end
            local jp = clamp(M.JumpPower or 75, 20, 350)
            if hum.UseJumpPower ~= false then
                if abs(hum.JumpPower - jp) > 0.1 then
                    hum.JumpPower = jp
                end
            else
                local targetH = clamp((jp * jp) / (2 * grav), 1, 250)
                if abs(hum.JumpHeight - targetH) > 0.05 then
                    hum.JumpHeight = targetH
                end
            end
        elseif origJumpPower ~= nil or origJumpHeight ~= nil then
            restoreJump(hum)
        end

        -- Fly (Physics / Stealth / CFrame + Custom Controller Auto-Anchor)
        if flyHum and flyHum ~= hum then restoreFly(flyHum, nil) end
        if M.FlyEnabled then
            rigState.lastFlyAt = now
            local stealthFly = (M.FlyMode == "Стелс (Без PlatformStand)")
            if hum and hum.Parent and flyHum ~= hum then
                flyHum = hum
                origPlatformStand = hum.PlatformStand
                flyCurVel = ZERO_VEC
            end
            if not ctrlState.flyActive then
                ctrlState.flyActive = true
                ctrlState.flyAnchor = hrp.Position
                ctrlState.flyAnchorY = hrp.Position.Y
                ctrlState.flyFailFrames = 0
                ctrlState.flyUseCF = (M.FlyMode == "CFrame (Обход)") or isCustomHum
            end
            if hum and hum.Parent then
                if stealthFly then
                    if origPlatformStand ~= nil and hum.PlatformStand ~= origPlatformStand then
                        pcall(function() hum.PlatformStand = origPlatformStand end)
                    end
                    if hum:GetState() == Enum.HumanoidStateType.Freefall then
                        pcall(function() hum:ChangeState(Enum.HumanoidStateType.Running) end)
                    end
                elseif not hum.PlatformStand then
                    hum.PlatformStand = true
                end
            end

            local dir = camMoveDir(cam, true, typing or menuOpen, false)
            local spd = clamp(M.FlySpeed or 52, 8, 300)
            if M.FlyBoost and not typing and not menuOpen and UIS:IsKeyDown(Enum.KeyCode.LeftShift) then
                spd *= clamp(M.FlyBoostMult or 1.8, 1.1, 4.0)
            end
            local hoverY = grav * stepDt * 0.50
            if dir.Magnitude > 0.01 then
                ctrlState.flyAnchorY = hrp.Position.Y
            elseif M.FlyAutoHover ~= false then
                if not ctrlState.flyAnchorY then ctrlState.flyAnchorY = hrp.Position.Y end
                hoverY = hoverY + clamp((ctrlState.flyAnchorY - hrp.Position.Y) * 6.5, -18, 18)
            end
            local targetVel = dir.Magnitude > 0.01 and (dir * spd + v3(0, hoverY, 0)) or v3(0, hoverY, 0)

            -- Detect if game's custom controller overrode our velocity on previous frame
            if M.FlyMode ~= "CFrame (Обход)" and not ctrlState.flyUseCF then
                if ctrlState.flyLastWritten.Magnitude > 0.01 then
                    local velDiff = (curVel - ctrlState.flyLastWritten).Magnitude
                    if velDiff > 8.0 or (dir.Magnitude < 0.05 and curVel.Y < -5.0) then
                        ctrlState.flyFailFrames += 1
                        if ctrlState.flyFailFrames >= 2 then
                            ctrlState.flyUseCF = true
                            ctrlState.flyAnchor = hrp.Position
                        end
                    else
                        ctrlState.flyFailFrames = 0
                    end
                end
            end

            if M.FlyMode == "CFrame (Обход)" or ctrlState.flyUseCF then
                if not ctrlState.flyAnchor or (hrp.Position - ctrlState.flyAnchor).Magnitude > 35 then
                    ctrlState.flyAnchor = hrp.Position
                end
                if dir.Magnitude > 0.01 then
                    local dist = spd * stepDt
                    local lift = 0
                    if not M.FlyNoClip and not M.NoClip then
                        dist, lift = wallSafeStep(char, cam, ctrlState.flyAnchor, dir, dist)
                    end
                    if dist > 0.001 then
                        ctrlState.flyAnchor = ctrlState.flyAnchor + dir * dist + v3(0, lift, 0)
                    end
                end
                hrp.AssemblyLinearVelocity = ZERO_VEC
                hrp.AssemblyAngularVelocity = ZERO_VEC
                hrp.CFrame = cfNew(ctrlState.flyAnchor) * (hrp.CFrame - hrp.CFrame.Position)
            else
                hrp.AssemblyAngularVelocity = ZERO_VEC
                local outVel = targetVel
                if M.FlySmooth then
                    local alpha = clamp(stepDt * 16, 0, 1)
                    flyCurVel = flyCurVel:Lerp(targetVel, alpha)
                    outVel = flyCurVel
                else
                    flyCurVel = outVel
                end
                ctrlState.flyTargetVel = outVel
                ctrlState.flyLastWritten = outVel
                hrp.AssemblyLinearVelocity = outVel
            end
        elseif ctrlState.flyActive or flyHum ~= nil then
            restoreFly(hum, hrp)
        end

        -- Vehicle Anti-Cheat Bypass (Auto-Sit + SpeedHack + Vehicle Fly + Vehicle NoClip)
        vehState.velActive = false
        local anyVehOn = (M.VehSpeedEnabled or M.VehFlyEnabled or M.VehNoClip) and not M.FlyEnabled
        if anyVehOn then
            if seatedPart then
                vehState.sitTries[seatedPart] = nil
                if vehState.lastSeat and vehState.lastSeat ~= seatedPart then
                    restoreVehicleSeat(vehState.lastSeat)
                end
                vehState.lastSeat = seatedPart

                local vehModel, vehRoot = resolveVehicleAssembly(seatedPart, char)
                vehState.model = vehModel
                vehState.root = vehRoot

                local curVehVel = vehRoot.AssemblyLinearVelocity
                local curVehPos = vehRoot.Position

                -- Vehicle Anti-Rubberband / Rollback Detector
                if M.VehAntiRubberband ~= false and (M.VehSpeedEnabled or M.VehFlyEnabled) then
                    if stepDt < 0.08 and vehState.prevPos and vehState.prevDir.Magnitude > 0.1 and vehState.prevSpeedOut > 25 then
                        local actualDelta = (curVehPos - vehState.prevPos) - vehState.lastCFDelta
                        local proj = actualDelta:Dot(vehState.prevDir)
                        if proj < -6.0 and actualDelta.Magnitude > 6.5 and actualDelta.Magnitude < 120 then
                            vehState.rollbackUntil = now + 0.35
                            vehState.pulsePhase = false
                            vehState.pulseTimer = 0
                            if not vehRoot.Anchored then
                                vehRoot.AssemblyLinearVelocity = M.VehFlyEnabled and ZERO_VEC or v3(0, curVehVel.Y, 0)
                                curVehVel = vehRoot.AssemblyLinearVelocity
                            end
                        end
                    end
                else
                    vehState.rollbackUntil = 0
                end
                vehState.prevPos = curVehPos
                vehState.prevDt = stepDt
                vehState.lastCFDelta = ZERO_VEC
                vehState.prevDir = ZERO_VEC
                vehState.prevSpeedOut = 0
                local vehInRollback = (now < vehState.rollbackUntil)

                -- Vehicle NoClip + Ground Floor Support (prevents sinking when driving through walls)
                local vehNoClipOn = M.VehNoClip or (M.VehFlyEnabled and M.VehFlyNoClip ~= false)
                vehState.noclipWanted = vehNoClipOn
                if vehNoClipOn then
                    if not M.VehFlyEnabled and not vehRoot.Anchored then
                        tclear(movRayIgnore)
                        movRayIgnore[1] = char
                        local rn = 1
                        if cam then rn += 1; movRayIgnore[rn] = cam end
                        if vehModel then rn += 1; movRayIgnore[rn] = vehModel else rn += 1; movRayIgnore[rn] = vehRoot end
                        movRayParams.FilterDescendantsInstances = movRayIgnore
                        local rFloor = rawRay(curVehPos + v3(0, 3.0, 0), v3(0, -16, 0), movRayParams)
                        if rFloor and rFloor.Instance and rFloor.Instance.CanCollide then
                            if not vehState.groundClearance then
                                vehState.groundClearance = clamp(curVehPos.Y - rFloor.Position.Y, 2.0, 7.5)
                            end
                            local holdY = rFloor.Position.Y + vehState.groundClearance
                            vehState.groundHoldY = holdY
                            if curVehPos.Y < holdY - 0.12 then
                                local liftY = min(holdY - curVehPos.Y, 2.5)
                                local liftVec = v3(0, liftY, 0)
                                if vehModel then
                                    pcall(function() vehModel:PivotTo(vehModel:GetPivot() + liftVec) end)
                                else
                                    vehRoot.CFrame = vehRoot.CFrame + liftVec
                                end
                                curVehPos = vehRoot.Position
                                vehState.lastCFDelta = vehState.lastCFDelta + liftVec
                                if curVehVel.Y < 0 then
                                    vehRoot.AssemblyLinearVelocity = v3(curVehVel.X, 0, curVehVel.Z)
                                    curVehVel = vehRoot.AssemblyLinearVelocity
                                end
                            end
                        else
                            vehState.groundHoldY = nil
                        end
                    else
                        vehState.groundHoldY = nil
                    end
                    applyVehNoClipStep(vehModel, vehRoot, char)
                    applyNoClipStep(char)
                else
                    vehState.groundHoldY = nil
                    if vehState.noclipRoot or vehState.noclipModel or next(vehState.noclipOrig) ~= nil then
                        restoreVehNoClip()
                    end
                end

                local throttleIn, steerIn = 0, 0
                if not typing and not menuOpen then
                    if UIS:IsKeyDown(Enum.KeyCode.W) then throttleIn += 1 end
                    if UIS:IsKeyDown(Enum.KeyCode.S) then throttleIn -= 1 end
                    if UIS:IsKeyDown(Enum.KeyCode.D) then steerIn += 1 end
                    if UIS:IsKeyDown(Enum.KeyCode.A) then steerIn -= 1 end
                end
                if throttleIn == 0 and steerIn == 0 and seatedPart:IsA("VehicleSeat") then
                    throttleIn = seatedPart.ThrottleFloat
                    steerIn = seatedPart.SteerFloat
                end

                local boostOn = (M.VehBoost ~= false and not typing and not menuOpen and UIS:IsKeyDown(Enum.KeyCode.LeftShift))

                if M.VehFlyEnabled then
                    -- Vehicle Fly (Velocity + Auto-CFrame Bypass + Pulse + Level Stabilizer)
                    if M.VehFlyKeepSit ~= false and hum and hum.Parent then
                        if hum.Jump then hum.Jump = false end
                        if vehState.disabledJumpHum ~= hum then
                            restoreVehJump()
                            pcall(hum.SetStateEnabled, hum, Enum.HumanoidStateType.Jumping, false)
                            vehState.disabledJumpHum = hum
                        end
                    elseif vehState.disabledJumpHum then
                        restoreVehJump()
                    end

                    local vfMode = M.VehFlyMode or "Умный (Velocity + Bypass)"
                    local flySpd = clamp(M.VehFlySpeed or 110, 16, 400)
                    if boostOn then flySpd *= 1.5 end

                    if not vehState.flyActive then
                        vehState.flyActive = true
                        vehState.flyAnchorCF = vehRoot.CFrame
                        vehState.flyFailFrames = 0
                        vehState.flyCurVel = ZERO_VEC
                        vehState.flyLastWritten = ZERO_VEC
                        vehState.flyHoldY = curVehPos.Y
                        vehState.flyUseCF = (vfMode == "CFrame (Обход физики)") or vehRoot.Anchored
                    end

                    local flyDir = ZERO_VEC
                    if M.VehDirMode == "По курсу транспорта (Руль)" then
                        local lv = seatedPart.CFrame.LookVector
                        local xz = v3(lv.X, 0, lv.Z)
                        local fwd = xz.Magnitude > 1e-4 and (xz / xz.Magnitude) or ZERO_VEC
                        if abs(throttleIn) > 0.05 then
                            flyDir += fwd * (throttleIn > 0 and 1 or -1)
                        end
                        if not typing and not menuOpen then
                            if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) or physSpace then flyDir += UP_AXIS end
                            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.Q) then flyDir -= UP_AXIS end
                        end
                        if flyDir.Magnitude > 1e-4 then flyDir = flyDir / flyDir.Magnitude end
                    else
                        flyDir = camMoveDir(cam, true, typing or menuOpen, true)
                    end

                    local moveSpd = flySpd
                    if vfMode == "Pulse (Обход интервалов)" then
                        if flyDir.Magnitude > 0.05 and not vehInRollback then
                            vehState.pulseTimer += stepDt
                            if vehState.pulsePhase and vehState.pulseTimer >= 0.14 then
                                vehState.pulsePhase = false
                                vehState.pulseTimer = 0
                            elseif (not vehState.pulsePhase) and vehState.pulseTimer >= 0.16 then
                                vehState.pulsePhase = true
                                vehState.pulseTimer = 0
                            end
                            if not vehState.pulsePhase then moveSpd = 0 end
                        else
                            vehState.pulsePhase = true
                            vehState.pulseTimer = 0
                            moveSpd = 0
                        end
                    elseif vehInRollback then
                        moveSpd = 0
                    end

                    -- Detect if chassis/anti-cheat script overrode our velocity
                    if vfMode ~= "CFrame (Обход физики)" and not vehState.flyUseCF then
                        if vehState.flyLastWritten.Magnitude > 0.01 and not vehRoot.Anchored then
                            local vDiff = (curVehVel - vehState.flyLastWritten).Magnitude
                            if vDiff > 14.0 or (flyDir.Magnitude < 0.05 and curVehVel.Y < -10.0) then
                                vehState.flyFailFrames += 1
                                if vehState.flyFailFrames >= 3 then
                                    vehState.flyUseCF = true
                                    vehState.flyAnchorCF = vehRoot.CFrame
                                end
                            else
                                vehState.flyFailFrames = 0
                            end
                        end
                    elseif vfMode ~= "CFrame (Обход физики)" and not vehRoot.Anchored and not vehState.flyUseCF then
                        vehState.flyFailFrames = 0
                    end

                    local wantSteerYaw = 0
                    if M.VehDirMode == "По курсу транспорта (Руль)" then
                        if abs(steerIn) > 0.05 then
                            wantSteerYaw = ((throttleIn < -0.05) and steerIn or -steerIn) * 2.2
                        end
                    elseif cam then
                        local clv = cam.CFrame.LookVector
                        local camXZ = v3(clv.X, 0, clv.Z)
                        local vlv = seatedPart.CFrame.LookVector
                        local vehXZ = v3(vlv.X, 0, vlv.Z)
                        if camXZ.Magnitude > 1e-4 and vehXZ.Magnitude > 1e-4 then
                            camXZ = camXZ / camXZ.Magnitude
                            vehXZ = vehXZ / vehXZ.Magnitude
                            local crossY = vehXZ.X * camXZ.Z - vehXZ.Z * camXZ.X
                            local dotY = vehXZ.X * camXZ.X + vehXZ.Z * camXZ.Z
                            local angErr = math.atan2(-crossY, dotY)
                            if abs(angErr) > 0.04 then
                                wantSteerYaw = clamp(angErr * 5.5, -5.0, 5.0)
                            end
                        end
                    end

                    if vfMode == "CFrame (Обход физики)" or vehState.flyUseCF or vehRoot.Anchored then
                        if not vehState.flyAnchorCF or (curVehPos - vehState.flyAnchorCF.Position).Magnitude > 45 then
                            vehState.flyAnchorCF = vehRoot.CFrame
                        end
                        local nextPos = vehState.flyAnchorCF.Position
                        if flyDir.Magnitude > 0.01 and moveSpd > 0.1 then
                            local stepD = moveSpd * stepDt
                            if not vehNoClipOn then
                                tclear(movRayIgnore)
                                movRayIgnore[1] = char
                                local rn = 1
                                if cam then rn += 1; movRayIgnore[rn] = cam end
                                if vehModel then rn += 1; movRayIgnore[rn] = vehModel else rn += 1; movRayIgnore[rn] = vehRoot end
                                movRayParams.FilterDescendantsInstances = movRayIgnore
                                local rHit = rawRay(nextPos, flyDir * (stepD + 4.0), movRayParams)
                                if rHit and rHit.Instance and rHit.Instance.CanCollide then
                                    stepD = max(0, rHit.Distance - 3.6)
                                end
                            end
                            if stepD > 0.001 then
                                local stepVec = flyDir * stepD
                                nextPos = nextPos + stepVec
                                vehState.lastCFDelta = vehState.lastCFDelta + stepVec
                                vehState.prevDir = flyDir
                                vehState.prevSpeedOut = moveSpd
                            end
                        end
                        local targetYaw
                        if M.VehDirMode == "По курсу транспорта (Руль)" then
                            local lv = vehState.flyAnchorCF.LookVector
                            targetYaw = math.atan2(-lv.X, -lv.Z) + wantSteerYaw * stepDt
                        elseif cam then
                            local clv = cam.CFrame.LookVector
                            targetYaw = math.atan2(-clv.X, -clv.Z)
                        else
                            local lv = vehState.flyAnchorCF.LookVector
                            targetYaw = math.atan2(-lv.X, -lv.Z)
                        end
                        local targetRootCF = cfNew(nextPos) * cfAng(0, targetYaw, 0)
                        vehState.flyAnchorCF = targetRootCF
                        if not vehRoot.Anchored then
                            vehRoot.AssemblyLinearVelocity = ZERO_VEC
                            vehRoot.AssemblyAngularVelocity = ZERO_VEC
                        end
                        if vehModel then
                            local delta = targetRootCF * vehRoot.CFrame:Inverse()
                            pcall(function() vehModel:PivotTo(delta * vehModel:GetPivot()) end)
                        else
                            vehRoot.CFrame = targetRootCF
                        end
                    else
                        local hoverY = grav * stepDt * 0.54
                        if flyDir.Magnitude < 0.01 then
                            if not vehState.flyHoldY then vehState.flyHoldY = curVehPos.Y end
                            hoverY = hoverY + clamp((vehState.flyHoldY - curVehPos.Y) * 5.0, -14, 14)
                        else
                            vehState.flyHoldY = curVehPos.Y
                        end
                        local rawTargetVel = (flyDir.Magnitude > 0.01 and moveSpd > 0.1)
                            and (flyDir * moveSpd + v3(0, hoverY, 0))
                            or v3(0, hoverY, 0)
                        local outVel = rawTargetVel
                        if M.VehFlySmooth ~= false then
                            local alpha = clamp(stepDt * 13, 0, 1)
                            vehState.flyCurVel = vehState.flyCurVel:Lerp(rawTargetVel, alpha)
                            outVel = vehState.flyCurVel
                        else
                            vehState.flyCurVel = outVel
                        end

                        local av = vehRoot.AssemblyAngularVelocity
                        local levelFix = seatedPart.CFrame.UpVector:Cross(UP_AXIS) * 18
                        local outAng = v3(av.X * 0.15 + levelFix.X, wantSteerYaw, av.Z * 0.15 + levelFix.Z)

                        vehState.flyTargetVel = outVel
                        vehState.flyAngTarget = outAng
                        vehState.flyLastWritten = outVel
                        if flyDir.Magnitude > 0.01 and moveSpd > 0.1 then
                            vehState.prevDir = flyDir
                            vehState.prevSpeedOut = moveSpd
                        end
                        vehRoot.AssemblyAngularVelocity = outAng
                        vehRoot.AssemblyLinearVelocity = outVel
                    end
                elseif M.VehSpeedEnabled then
                    if vehState.flyActive or vehState.disabledJumpHum then
                        restoreVehFly()
                    end
                    local vMode = M.VehMode or "Умный (Velocity + Seat)"
                    local targetSpd = clamp(M.VehSpeedValue or 110, 16, 400)
                    if boostOn then targetSpd *= 1.5 end

                    if seatedPart:IsA("VehicleSeat") then
                        if not vehState.origSeatProps[seatedPart] then
                            vehState.origSeatProps[seatedPart] = {
                                maxSpd = seatedPart.MaxSpeed,
                                torque = seatedPart.Torque,
                                turnSpd = seatedPart.TurnSpeed,
                            }
                        end
                        if vMode == "Умный (Velocity + Seat)" or vMode == "Параметры Seat (Легит)" then
                            local orig = vehState.origSeatProps[seatedPart]
                            seatedPart.MaxSpeed = max(orig.maxSpd, targetSpd)
                            seatedPart.Torque = max(orig.torque, clamp(targetSpd * 30, 500, 15000))
                            seatedPart.TurnSpeed = max(orig.turnSpd, 3.0)
                        end
                    end

                    local driveDir = ZERO_VEC
                    if M.VehDirMode == "По курсу транспорта (Руль)" then
                        local lv = seatedPart.CFrame.LookVector
                        local xz = v3(lv.X, 0, lv.Z)
                        local fwd = xz.Magnitude > 1e-4 and (xz / xz.Magnitude) or ZERO_VEC
                        if abs(throttleIn) > 0.05 then
                            driveDir = fwd * (throttleIn > 0 and 1 or -1)
                        end
                        if not vehRoot.Anchored and abs(steerIn) > 0.05 then
                            local av = vehRoot.AssemblyAngularVelocity
                            local steerDir = (throttleIn < -0.05) and steerIn or -steerIn
                            vehRoot.AssemblyAngularVelocity = v3(av.X, steerDir * 2.4, av.Z)
                        end
                    else
                        driveDir = camMoveDir(cam, false, typing or menuOpen, true)
                        if driveDir.Magnitude < 0.05 and hum and hum.MoveDirection.Magnitude > 0.05 then
                            local md = hum.MoveDirection
                            local mxz = v3(md.X, 0, md.Z)
                            driveDir = mxz.Magnitude > 1e-4 and (mxz / mxz.Magnitude) or ZERO_VEC
                        end
                    end

                    local pulseSkip = false
                    if vMode == "Pulse (Обход интервалов)" then
                        if driveDir.Magnitude > 0.05 and not vehInRollback then
                            vehState.pulseTimer += stepDt
                            if vehState.pulsePhase and vehState.pulseTimer >= 0.14 then
                                vehState.pulsePhase = false
                                vehState.pulseTimer = 0
                            elseif (not vehState.pulsePhase) and vehState.pulseTimer >= 0.20 then
                                vehState.pulsePhase = true
                                vehState.pulseTimer = 0
                            end
                            if not vehState.pulsePhase then pulseSkip = true end
                        else
                            vehState.pulsePhase = true
                            vehState.pulseTimer = 0
                        end
                    end

                    local useCF = (vMode == "CFrame (Все транспорты)") or vehRoot.Anchored
                    if vMode == "Параметры Seat (Легит)" and seatedPart:IsA("VehicleSeat") and not vehRoot.Anchored then
                        -- Pure VehicleSeat property boost only
                    elseif vehInRollback or pulseSkip then
                        -- Paused for anti-rubberband / pulse cooldown
                    elseif useCF then
                        if driveDir.Magnitude > 0.05 then
                            local stepDist = targetSpd * stepDt
                            local lift = 0
                            if not vehNoClipOn then
                                tclear(movRayIgnore)
                                movRayIgnore[1] = char
                                local rn = 1
                                if cam then rn += 1; movRayIgnore[rn] = cam end
                                if vehModel then rn += 1; movRayIgnore[rn] = vehModel else rn += 1; movRayIgnore[rn] = vehRoot end
                                movRayParams.FilterDescendantsInstances = movRayIgnore
                                local rHit = rawRay(vehRoot.Position, driveDir * (stepDist + 3.5), movRayParams)
                                if rHit and rHit.Instance and rHit.Instance.CanCollide then
                                    local hi = rawRay(vehRoot.Position + v3(0, 3.0, 0), driveDir * (stepDist + 3.5), movRayParams)
                                    if not hi or not hi.Instance or not hi.Instance.CanCollide then
                                        lift = 1.6 * stepDt * 12
                                    else
                                        stepDist = max(0, rHit.Distance - 3.2)
                                    end
                                end
                            end
                            if stepDist > 0.001 then
                                local deltaV = driveDir * stepDist + v3(0, lift, 0)
                                if vehModel then
                                    pcall(function() vehModel:PivotTo(vehModel:GetPivot() + deltaV) end)
                                else
                                    vehRoot.CFrame = vehRoot.CFrame + deltaV
                                end
                                vehState.lastCFDelta = vehState.lastCFDelta + deltaV
                                vehState.prevDir = driveDir
                                vehState.prevSpeedOut = targetSpd
                                if not vehRoot.Anchored then
                                    local cv = vehRoot.AssemblyLinearVelocity
                                    vehRoot.AssemblyLinearVelocity = v3(0, cv.Y, 0)
                                end
                            end
                        end
                    else
                        if M.VehAntiFlip ~= false and seatedPart.CFrame.UpVector.Y < 0.62 then
                            local av = vehRoot.AssemblyAngularVelocity
                            local fix = seatedPart.CFrame.UpVector:Cross(UP_AXIS) * 14
                            vehRoot.AssemblyAngularVelocity = v3(av.X * 0.25 + fix.X, av.Y, av.Z * 0.25 + fix.Z)
                        end
                        if driveDir.Magnitude > 0.05 then
                            if M.VehDirMode ~= "По курсу транспорта (Руль)" and not vehRoot.Anchored then
                                local lv = seatedPart.CFrame.LookVector
                                local curFwd = v3(lv.X, 0, lv.Z)
                                if curFwd.Magnitude > 1e-4 then
                                    curFwd = curFwd / curFwd.Magnitude
                                    local crossY = curFwd.X * driveDir.Z - curFwd.Z * driveDir.X
                                    local dotY = curFwd.X * driveDir.X + curFwd.Z * driveDir.Z
                                    local angErr = math.atan2(-crossY, dotY)
                                    if abs(angErr) > 0.06 and abs(angErr) < 2.6 then
                                        local av = vehRoot.AssemblyAngularVelocity
                                        vehRoot.AssemblyAngularVelocity = v3(av.X, clamp(angErr * 5.0, -4.5, 4.5), av.Z)
                                    end
                                end
                            end
                            local curXZ = v3(curVehVel.X, 0, curVehVel.Z)
                            local wantXZ = driveDir * targetSpd
                            local alpha = clamp(stepDt * 11, 0, 1)
                            local outXZ = curXZ:Lerp(wantXZ, alpha)
                            vehState.velTarget = outXZ
                            vehState.velActive = true
                            vehState.prevDir = driveDir
                            vehState.prevSpeedOut = targetSpd
                            local outY = curVehVel.Y
                            if vehState.groundHoldY and outY < 0 then
                                local dy = vehState.groundHoldY - vehRoot.Position.Y
                                outY = dy > 0 and min(dy * 16, 28) or 0
                            end
                            vehRoot.AssemblyLinearVelocity = v3(outXZ.X, outY, outXZ.Z)
                        end
                    end
                elseif vehState.flyActive or vehState.disabledJumpHum then
                    restoreVehFly()
                end
            else
                if vehState.lastSeat then
                    restoreVehicleSeat(vehState.lastSeat)
                end
                restoreVehFly()
                restoreVehNoClip()
                vehState.root = nil
                vehState.model = nil
                if M.VehAutoSit ~= false and not typing then
                    local bestSeat, bestDist = findNearestSeat(hrp, char, M, now)
                    if bestSeat then
                        trySitInSeat(bestSeat, hum, hrp, bestDist, now)
                    end
                end
            end
        elseif vehState.lastSeat ~= nil or next(vehState.origSeatProps) ~= nil or vehState.flyActive or vehState.noclipRoot ~= nil or vehState.disabledJumpHum ~= nil then
            restoreVehicleSeat(nil)
        else
            vehState.root = nil
            vehState.model = nil
        end

        -- Dash Motion
        if now <= dashUntil and not M.FlyEnabled and not seatedPart then
            local p = clamp(M.DashPower or 68, 20, 180)
            local dStep, lift = wallSafeStep(char, cam, hrp.Position, dashDir, p * 0.28 * stepDt)
            if dStep > 0.001 then
                hrp.CFrame = hrp.CFrame + dashDir * dStep + v3(0, lift, 0)
            end
        end

        -- Speed Step Assist (smooth climb over curbs & steps while moving fast)
        if (M.SpeedEnabled or M.TPSpeedEnabled or M.NoSlowdown) and M.SpeedStepAssist ~= false
            and not M.FlyEnabled and not M.NoClip and not movExtra.frozen and not seatedPart and grounded then
            local stepDir = resolveMoveXZ(hum, cam, typing, menuOpen)
            if stepDir.Magnitude > 0.05 and (now - movExtra.lastStepAt) >= 0.04 then
                fillRayIgnore(char, cam)
                local footY = hrp.Position.Y - rigState.footDist
                local lowHit = rawRay(v3(hrp.Position.X, footY + 0.75, hrp.Position.Z), stepDir * 2.3, movRayParams)
                if lowHit and lowHit.Instance and lowHit.Instance.CanCollide and abs(lowHit.Normal.Y) < 0.35 then
                    local highHit = rawRay(hrp.Position + v3(0, 1.45, 0), stepDir * 2.5, movRayParams)
                    if not highHit or not highHit.Instance or not highHit.Instance.CanCollide then
                        local downHit = rawRay(hrp.Position + stepDir * 1.45 + v3(0, 1.45, 0), v3(0, -3.2, 0), movRayParams)
                        if downHit and downHit.Instance and downHit.Instance.CanCollide and downHit.Position.Y > footY + 0.15 then
                            local lift = clamp((downHit.Position.Y - footY) + 0.15, 0.15, 1.65)
                            hrp.CFrame = hrp.CFrame + v3(0, lift, 0) + stepDir * 0.25
                            movExtra.lastStepAt = now
                        end
                    end
                end
            end
        end

        -- TP SpeedHack (Continuous or Interval Pulse + Slope Climbing + Walk Subtract)
        if M.TPSpeedEnabled and not M.FlyEnabled and not movExtra.frozen and not seatedPart and not typing and not inRollback then
            local moveXZ = resolveMoveXZ(hum, cam, typing, menuOpen)
            if moveXZ.Magnitude > 0.05 then
                local rawTP = clamp(M.TPSpeedValue or 36, 4, 250)
                local netSpd = (M.TPSubtractWalk ~= false) and max(2, rawTP - (spdState.baseWS or 16)) or rawTP
                local stepDist = 0
                if M.TPSpeedMode == "Импульсный (Interval Step)" then
                    local iv = clamp(M.TPSpeedInterval or 0.16, 0.05, 0.60)
                    spdState.tpAccum += stepDt
                    spdState.tpDistAccum += netSpd * stepDt
                    if spdState.tpAccum >= iv then
                        stepDist = spdState.tpDistAccum
                        spdState.tpAccum = 0
                        spdState.tpDistAccum = 0
                    end
                else
                    spdState.tpAccum, spdState.tpDistAccum = 0, 0
                    stepDist = netSpd * stepDt
                end
                if stepDist > 0.001 then
                    local lift = 0
                    if M.TPWallCheck ~= false and not M.NoClip then
                        stepDist, lift = wallSafeStep(char, cam, hrp.Position, moveXZ, stepDist)
                    end
                    if stepDist > 0.001 then
                        hrp.CFrame = hrp.CFrame + moveXZ * stepDist + v3(0, lift, 0)
                        spdState.prevDir = moveXZ
                        spdState.prevSpeedOut = rawTP
                    end
                end
            else
                spdState.tpAccum, spdState.tpDistAccum = 0, 0
            end
        else
            spdState.tpAccum, spdState.tpDistAccum = 0, 0
        end

        -- Smart Multi-Direction Spider + Ledge Vault
        if M.SpiderEnabled and not M.FlyEnabled and not movExtra.frozen and not seatedPart and not M.NoClip and not typing and not menuOpen then
            local probeDir = resolveMoveXZ(hum, cam, typing, menuOpen)
            if probeDir.Magnitude < 0.05 then
                local lv = hrp.CFrame.LookVector
                local lxz = v3(lv.X, 0, lv.Z)
                probeDir = lxz.Magnitude > 1e-4 and (lxz / lxz.Magnitude) or ZERO_VEC
            end
            if probeDir.Magnitude > 0.05 then
                fillRayIgnore(char, cam)
                local hitWall = rawRay(hrp.Position, probeDir * 2.75, movRayParams)
                    or rawRay(hrp.Position - v3(0, 1.65, 0), probeDir * 2.75, movRayParams)
                    or rawRay(hrp.Position + v3(0, 1.35, 0), probeDir * 2.75, movRayParams)
                if hitWall and hitWall.Instance and hitWall.Instance.CanCollide and abs(hitWall.Normal.Y) < 0.52 then
                    local hitTop = rawRay(hrp.Position + v3(0, 2.35, 0), probeDir * 2.95, movRayParams)
                    local vNow = hrp.AssemblyLinearVelocity
                    local upSpd = clamp(M.SpiderSpeed or 32, 10, 85)
                    if not hitTop then
                        hrp.AssemblyLinearVelocity = v3(probeDir.X * 24, max(upSpd * 0.85, 25), probeDir.Z * 24)
                    else
                        hrp.AssemblyLinearVelocity = v3(vNow.X, upSpd, vNow.Z)
                    end
                    curVel = hrp.AssemblyLinearVelocity
                end
            end
        end

        -- Pure CS-Clone BunnyHop (NO artificial WalkSpeed / horizontal velocity / CFrame boost)
        local spaceHeld = physSpace or ((not simSpaceIgnore) and not typing and UIS:IsKeyDown(Enum.KeyCode.Space))
        local bhopActive = M.BhopEnabled and (not M.FlyEnabled) and (not movExtra.frozen) and (not seatedPart) and (not typing) and (not menuOpen)
            and ((not M.BhopRequireSpace) or spaceHeld)

        if bhopActive then
            local nowHop = clock()
            local retryCD = (M.BhopTiming == "Точный (Frame-Perfect)") and 0.055 or 0.075

            if grounded then
                setStrafeKey(0, hum)
                setBhopWReleased(false)
                yawAccum = 0
                if not wasGrounded then
                    wasGrounded = true
                    groundedAt = nowHop
                    hopDelay = rollHopDelay(M.BhopTiming)
                end
                if nowHop - groundedAt >= hopDelay and nowHop - lastHopAt >= retryCD and curVel.Y <= 8.5 then
                    triggerBhopJump(hum, M, isCustomHum)
                end
            else
                if wasGrounded and M.BhopEdgeJump and curVel.Y <= 0.5 and (nowHop - lastHopAt) > 0.14 then
                    wasGrounded = false
                    triggerBhopJump(hum, M, isCustomHum)
                end
                wasGrounded = false
                local inAir = (not grounded)
                    and humSt ~= Enum.HumanoidStateType.Climbing
                    and humSt ~= Enum.HumanoidStateType.Swimming
                    and humSt ~= Enum.HumanoidStateType.Seated

                if inAir and cam then
                    local mode = M.BhopStrafeMode
                    if mode == "По мыши (Mouse Turn)" then
                        local look = cam.CFrame.LookVector
                        local yaw = math.atan2(-look.X, -look.Z)
                        if lastCamYaw ~= nil then
                            local dyaw = wrapAngle(yaw - lastCamYaw)
                            yawAccum = yawAccum * 0.55 + dyaw
                            local rateThresh = clamp(M.BhopStrafeSens or 0.008, 0.001, 0.05) * 60
                            local yawRate = abs(dyaw) / stepDt
                            if dyaw > 0 and (yawRate > rateThresh or yawAccum > rateThresh * 0.012) then
                                setStrafeKey(-1, hum)
                                strafeHoldUntil = nowHop + 0.045
                            elseif dyaw < 0 and (yawRate > rateThresh or yawAccum < -rateThresh * 0.012) then
                                setStrafeKey(1, hum)
                                strafeHoldUntil = nowHop + 0.045
                            elseif nowHop > strafeHoldUntil then
                                setStrafeKey(0, hum)
                            end
                        end
                        lastCamYaw = yaw
                        setBhopWReleased(M.BhopReleaseW and (simHeldA or simHeldD))
                    elseif mode == "Авто-зигзаг (A/D + камера)" then
                        lastCamYaw, yawAccum = nil, 0
                        local freq = clamp(M.BhopZigzagFreq or 3.2, 1.0, 8.0)
                        zigzagPhase = (zigzagPhase + stepDt * freq * TWO_PI) % TWO_PI
                        local wave = sin(zigzagPhase)
                        local side = wave >= 0 and 1 or -1
                        setStrafeKey(side, hum)
                        setBhopWReleased(M.BhopReleaseW)
                        if Aimbot.getTarget() == nil then
                            local turnAmt = clamp(M.BhopZigzagTurn or 1.6, 0.2, 5.0)
                            local curve = -wave * 1.35
                            local mmr = getMmr()
                            if mmr and UIS.MouseBehavior ~= Enum.MouseBehavior.Default then
                                local dx = curve * turnAmt * 185 * stepDt
                                if abs(dx) >= 0.4 then
                                    pcall(mmr, dx, 0)
                                end
                            else
                                local cf = cam.CFrame
                                local ang = curve * turnAmt * 1.15 * stepDt
                                cam.CFrame = cfNew(cf.Position) * cfAng(0, ang, 0) * (cf - cf.Position)
                            end
                        end
                    else
                        lastCamYaw, yawAccum = nil, 0
                        setStrafeKey(0, hum)
                        setBhopWReleased(false)
                    end
                else
                    lastCamYaw, yawAccum = nil, 0
                    setStrafeKey(0, hum)
                    setBhopWReleased(false)
                end
            end
        else
            wasGrounded = false
            lastCamYaw, yawAccum = nil, 0
            setStrafeKey(0, hum)
            setBhopWReleased(false)
        end

        -- Air Control (crisp WASD air steering when jumping/falling)
        if M.AirControl and not grounded and not M.FlyEnabled and not M.BhopEnabled and not movExtra.frozen
            and not seatedPart and humSt ~= Enum.HumanoidStateType.Climbing and humSt ~= Enum.HumanoidStateType.Swimming
            and now > dashUntil and not typing and not menuOpen then
            local acDir = camMoveDir(cam, false, false, true)
            local acForce = clamp(M.AirControlForce or 1.0, 0.2, 2.5)
            if acDir.Magnitude > 0.05 then
                local wantSpd = max(realHorizSpd, (M.SpeedEnabled and M.SpeedValue) or spdState.baseWS or 16)
                local curXZ = v3(curVel.X, 0, curVel.Z)
                local outXZ = curXZ:Lerp(acDir * wantSpd, clamp(stepDt * 8.5 * acForce, 0, 1))
                hrp.AssemblyLinearVelocity = v3(outXZ.X, curVel.Y, outXZ.Z)
                curVel = hrp.AssemblyLinearVelocity
            elseif acForce >= 1.15 then
                local damp = clamp(1 - stepDt * 3.5 * acForce, 0.72, 0.98)
                hrp.AssemblyLinearVelocity = v3(curVel.X * damp, curVel.Y, curVel.Z * damp)
                curVel = hrp.AssemblyLinearVelocity
            end
        end

        -- Glide / Slow Fall
        movExtra.gliding = false
        if M.GlideEnabled and not grounded and not M.FlyEnabled and not movExtra.frozen and not seatedPart
            and humSt ~= Enum.HumanoidStateType.Climbing and humSt ~= Enum.HumanoidStateType.Swimming then
            local wantGlide = (M.GlideMode == "Всегда в падении") or spaceHeld
            if wantGlide and curVel.Y < -0.5 then
                movExtra.gliding = true
                local maxFall = clamp(M.GlideSpeed or 16, 4, 55)
                if curVel.Y < -maxFall then
                    hrp.AssemblyLinearVelocity = v3(curVel.X, -maxFall, curVel.Z)
                    curVel = hrp.AssemblyLinearVelocity
                end
            end
        end

        syncPhysConn(spdState.velActive or M.FlyEnabled or vehState.velActive or vehState.flyActive
            or (vehState.groundHoldY ~= nil) or movExtra.frozen or movExtra.gliding)

        rigState.prevVelY = curVel.Y
    end

    local function cleanup()
        setStrafeKey(0, nil)
        setBhopWReleased(false)
        physSpace, physW = false, false
        simSpaceIgnore, simWIgnore = false, false
        pendingSynthSpaceUp = 0
        dashUntil = 0
        movExtra.frozen = false
        movExtra.freezePos = nil
        movExtra.gliding = false
        tclear(safeRing.buf); safeRing.head = 0; safeRing.lastAt = 0
        spdState.velActive = false; spdState.prevPos = nil; spdState.rollbackUntil = 0
        spdState.tpAccum = 0; spdState.tpDistAccum = 0
        spdState.cfFallback = false; spdState.velAppliedFrames = 0
        rigState.footChar = nil; rigState.prevVelY = 0
        if focusConn then safeDestroy(focusConn); focusConn = nil end
        if stepConn then safeDestroy(stepConn); stepConn = nil end
        if preSimConn then safeDestroy(preSimConn); preSimConn = nil end
        if hbConn then safeDestroy(hbConn); hbConn = nil end
        restoreVehicleSeat(nil)
        tclear(vehState.seatCache); tclear(vehState.sitTries); tclear(vehState.badSeats)
        restoreNoClip()
        restoreGravity()
        syncAntiAFK(false)
        restoreAntiFling()
        restoreAntiRagdoll()
        restoreAntiSit()
        protState.deathPos = nil
        protState.tpBackCF = nil
        protState.tpBackUntil = 0
        protState.wasDead = false
        local _, hum, hrp = resolveLocalRig(workspace.CurrentCamera)
        restoreFly(hum, hrp)
        restoreSpeed(hum)
        restoreJump(hum)
    end

    return {
        update = update,
        cleanup = cleanup,
        triggerDash = triggerDash,
        triggerClickTP = triggerClickTP,
        onInputBegan = onInputBegan,
        onInputEnded = onInputEnded,
    }
end)()

