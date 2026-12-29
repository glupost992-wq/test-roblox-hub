local Combat = (function()
    local StarterGui = game:GetService("StarterGui")
    local ZERO_VEC = v3(0, 0, 0)

    local setHiddenProp = (type(sethiddenproperty) == "function") and sethiddenproperty or nil
    local repSig = (type(replicatesignal) == "function") and replicatesignal or nil

    local lockedTarget, manualTargetName = nil, nil
    local cmbHbConn = nil
    local setbackPart = nil
    local spoofSavedCF, spoofRoot = nil, nil
    local savedNeck, savedNeckC0 = nil, nil
    local currentStrafeCF, desyncTargetCF = nil, nil
    local strafeTime, voidTimer, strafeVoidTimer, voidPhase = 0, 0, 0, false
    local autoVoidUntil, lastSelfHealth = 0, nil
    local lastMeleeAct = 0
    local ghostSlots = {}
    local gluedRoot = nil
    local tracerOut, tracerLine = nil, nil
    local spinAngle = 0
    local savedAutoRotate, autoRotateHum = nil, nil
    local spectateTargetName = nil
    local peekRayParams = RaycastParams.new()
    local peekBackParams = RaycastParams.new()
    local peekIgnore = {}
    local hvhState = {
        peekOrigin = nil,
        peekOutCF = nil,
        peekPhase = "idle",
        peekReturnAt = 0,
        peekCooldownUntil = 0,
        peekLastShot = 0,
        peekTargetChar = nil,
        peekKillArmed = false,
        peekRing = {},
        previewPeekCF = nil,
        previewAt = 0,
        previewPos = nil,
        previewCamLook = nil,
        lastHbScanAt = 0,
        lastHbSig = "",
        hbWantSet = {},
        hbPartsList = {},
        lastClosePickAt = 0,
        fakeLagCF = nil,
        fakeLagAt = 0,
        activeLagCF = nil,
        savedJoints = {},
        postureChar = nil,
        savedCamOff = nil,
        camOffHum = nil,
    }

    local function restorePosture()
        for m, c0 in pairs(hvhState.savedJoints) do
            if m and m.Parent then
                pcall(function() m.C0 = c0 end)
            end
        end
        table.clear(hvhState.savedJoints)
        hvhState.postureChar = nil
        if hvhState.camOffHum and hvhState.camOffHum.Parent and hvhState.savedCamOff ~= nil then
            pcall(function() hvhState.camOffHum.CameraOffset = hvhState.savedCamOff end)
        end
        hvhState.camOffHum, hvhState.savedCamOff = nil, nil
    end

    local desyncCycle = { vt = 0.4, gt = 0.13, yawOff = 0, yOff = 0, flipAt = 0, flipState = false }

    local function checkPostureWhen()
        return true
    end

    local function evalPosture(C, now)
        return 0, 0, 0, 0
    end

    -- Visual-only Pitch (head/waist tilt down or up) — never fights camera or Desync vector
    local function applyPosture(char, hum, root, C, now, menuOpen)
        local pitchMode = C.DesyncPitch or "Нет"
        if menuOpen or (pitchMode ~= "Вниз (Down)" and pitchMode ~= "Вверх (Up)") then
            if next(hvhState.savedJoints) ~= nil or hvhState.camOffHum then
                restorePosture()
            end
            return
        end
        if hvhState.postureChar ~= char then
            restorePosture()
            hvhState.postureChar = char
        end
        local pitchRad = (pitchMode == "Вниз (Down)") and math.rad(75) or -math.rad(70)
        local function saveJoint(m)
            if not m or not m:IsA("Motor6D") then return nil end
            local orig = hvhState.savedJoints[m]
            if not orig then
                orig = m.C0
                hvhState.savedJoints[m] = orig
            end
            return orig
        end
        local upperTorso = char:FindFirstChild("UpperTorso")
        local waist = upperTorso and upperTorso:FindFirstChild("Waist")
        if waist then
            local origW = saveJoint(waist)
            if origW then
                waist.C0 = cfNew(origW.Position) * cfAng(-pitchRad * 0.6, 0, 0) * (origW - origW.Position)
            end
        else
            local rootJ = root:FindFirstChild("RootJoint")
            if rootJ then
                local origRJ = saveJoint(rootJ)
                if origRJ then
                    rootJ.C0 = cfNew(origRJ.Position) * cfAng(-pitchRad * 0.5, 0, 0) * (origRJ - origRJ.Position)
                end
            end
        end
        local head = char:FindFirstChild("Head")
        local neck = (head and head:FindFirstChild("Neck"))
            or (upperTorso and upperTorso:FindFirstChild("Neck"))
            or (char:FindFirstChild("Torso") and char.Torso:FindFirstChild("Neck"))
        if neck and not C.LookAtTarget then
            local origN = saveJoint(neck)
            if origN then
                neck.C0 = cfNew(origN.Position) * cfAng(-pitchRad * 0.45, 0, 0) * (origN - origN.Position)
            end
        end
    end

    local function clearPeekRing()
        for _, ln in ipairs(hvhState.peekRing) do
            safeDestroy(ln)
        end
        table.clear(hvhState.peekRing)
    end

    local function raycastSolidWall(startPos, vec, char)
        tclear(peekIgnore)
        if char then peekIgnore[1] = char end
        local cam = workspace.CurrentCamera
        if cam then peekIgnore[#peekIgnore + 1] = cam end

        local totalLen = vec.Magnitude
        if totalLen < 0.05 then return nil end
        local u = vec / totalLen
        local curPos = startPos
        local rem = totalLen

        for _ = 1, 8 do
            peekRayParams.FilterType = Enum.RaycastFilterType.Exclude
            peekRayParams.FilterDescendantsInstances = peekIgnore
            peekRayParams.IgnoreWater = true
            local hit = workspace:Raycast(curPos, u * rem, peekRayParams)
            if not hit then return nil end
            local inst = hit.Instance
            local isCharPart = false
            if inst then
                local mdl = inst:FindFirstAncestorOfClass("Model")
                if mdl and mdl ~= workspace and mdl:FindFirstChildOfClass("Humanoid") then
                    isCharPart = true
                    peekIgnore[#peekIgnore + 1] = mdl
                end
            end
            if (not isCharPart) and inst and inst.CanCollide then
                return hit
            end
            if inst and not isCharPart then
                peekIgnore[#peekIgnore + 1] = inst
            end
            local adv = (hit.Position - curPos).Magnitude + 0.05
            rem -= adv
            if rem <= 0.1 then return nil end
            curPos = hit.Position + u * 0.05
        end
        return nil
    end

    local function findPartExit(inst, enterPos, dir, maxThick)
        if not inst then return nil end
        peekBackParams.FilterType = Enum.RaycastFilterType.Include
        peekBackParams.FilterDescendantsInstances = { inst }
        peekBackParams.IgnoreWater = true
        return workspace:Raycast(enterPos + dir * maxThick, -dir * maxThick, peekBackParams)
    end

    local function computeWallPeekCF(char, root, cam, C)
        if not root then return nil end
        local dir = nil
        if cam then
            local lv = cam.CFrame.LookVector
            local flat = v3(lv.X, 0, lv.Z)
            if flat.Magnitude > 0.05 then dir = flat.Unit end
        end
        if not dir then
            local rl = root.CFrame.LookVector
            local flatR = v3(rl.X, 0, rl.Z)
            dir = (flatR.Magnitude > 0.05) and flatR.Unit or v3(0, 0, -1)
        end

        local origin = root.Position
        local stepDist = clamp(C.AutoPeekDist or 10, 4, 30)
        local wallDetectDist = min(stepDist, 14)
        local hitWall = raycastSolidWall(origin, dir * stepDist, char)
        local outPos = nil

        if hitWall and hitWall.Instance then
            local dHit = (hitWall.Position - origin).Magnitude
            if dHit <= wallDetectDist then
                local backHit = findPartExit(hitWall.Instance, hitWall.Position, dir, 28)
                if backHit then
                    local farPos = backHit.Position
                    for _ = 1, 2 do
                        local nextWall = raycastSolidWall(farPos + dir * 0.12, dir * 2.2, char)
                        if nextWall and nextWall.Instance and (nextWall.Position - farPos).Magnitude < 1.2 then
                            local nb = findPartExit(nextWall.Instance, nextWall.Position, dir, 20)
                            if nb then farPos = nb.Position else break end
                        else
                            break
                        end
                    end
                    local clearHit = raycastSolidWall(farPos + dir * 0.15, dir * 4.5, char)
                    if clearHit then
                        local dClear = (clearHit.Position - farPos).Magnitude
                        if dClear >= 2.2 then
                            outPos = farPos + dir * max(1.6, dClear - 1.5)
                        elseif dHit > 2.8 then
                            outPos = hitWall.Position - dir * 2.2
                        else
                            return nil
                        end
                    else
                        outPos = farPos + dir * 3.5
                    end
                elseif dHit > 2.8 then
                    outPos = hitWall.Position - dir * 2.2
                else
                    return nil
                end
            else
                outPos = origin + dir * max(2.0, min(stepDist, dHit - 2.5))
            end
        else
            outPos = origin + dir * stepDist
        end

        local finalY = origin.Y
        local floorHit = raycastSolidWall(v3(outPos.X, origin.Y + 4.0, outPos.Z), v3(0, -9.0, 0), char)
        if floorHit and (floorHit.Position.Y + 3.0) > finalY then
            finalY = floorHit.Position.Y + 3.0
        end

        local _, rYaw, _ = root.CFrame:ToOrientation()
        return cfNew(outPos.X, finalY, outPos.Z) * cfAng(0, rYaw, 0)
    end

    local function syncPeekRing(cam, C, char, root)
        local targetCF = nil
        if hvhState.peekPhase == "out" and hvhState.peekOrigin then
            targetCF = hvhState.peekOrigin
        elseif C.AutoPeek and (C.AutoPeekVis ~= false) and char and root and cam then
            local now = clock()
            local rPos = root.Position
            local cLook = cam.CFrame.LookVector
            if (not hvhState.previewPeekCF)
                or (now - (hvhState.previewAt or 0)) >= 0.08
                or (not hvhState.previewPos) or (rPos - hvhState.previewPos).Magnitude > 0.35
                or (not hvhState.previewCamLook) or hvhState.previewCamLook:Dot(cLook) < 0.996 then
                hvhState.previewPeekCF = computeWallPeekCF(char, root, cam, C)
                hvhState.previewAt = now
                hvhState.previewPos = rPos
                hvhState.previewCamLook = cLook
            end
            targetCF = hvhState.previewPeekCF
        else
            hvhState.previewPeekCF = nil
        end
        if not (C.AutoPeek and (C.AutoPeekVis ~= false) and targetCF and cam) then
            for _, ln in ipairs(hvhState.peekRing) do ln.Visible = false end
            return
        end
        local segs = 16
        if #hvhState.peekRing == 0 then
            for i = 1, segs do
                local ln = Drawing.new("Line")
                ln.Thickness = 2
                ln.ZIndex = 4
                ln.Visible = false
                hvhState.peekRing[i] = ln
            end
        end
        local col = (hvhState.peekPhase == "out") and rgb(95, 255, 165) or (C.AutoPeekColor or rgb(105, 235, 255))
        local centerPos = targetCF.Position - v3(0, 2.7, 0)
        local rad = 2.2
        local step = (math.pi * 2) / segs
        for i = 1, segs do
            local a1 = (i - 1) * step
            local a2 = i * step
            local p1, on1 = cam:WorldToViewportPoint(centerPos + v3(cos(a1) * rad, 0, sin(a1) * rad))
            local p2, on2 = cam:WorldToViewportPoint(centerPos + v3(cos(a2) * rad, 0, sin(a2) * rad))
            local ln = hvhState.peekRing[i]
            if (on1 or on2) and p1.Z > 0 and p2.Z > 0 then
                ln.From = v2(p1.X, p1.Y)
                ln.To = v2(p2.X, p2.Y)
                ln.Color = col
                ln.Transparency = 0.85
                ln.Visible = true
            else
                ln.Visible = false
            end
        end
    end

    local function restoreAutoRotate()
        if autoRotateHum and autoRotateHum.Parent and savedAutoRotate ~= nil then
            pcall(function() autoRotateHum.AutoRotate = savedAutoRotate end)
        end
        autoRotateHum, savedAutoRotate = nil, nil
    end

    local function isTargetAlive(plr, char)
        if not char or not char.Parent then return false end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local _, _, alive = Module.getHealth(char, hum)
        return alive == true
    end

    local function resolvePart(char, name)
        if not char then return nil end
        if name == "Head" then
            return Module.findHead(char) or char:FindFirstChild("HumanoidRootPart")
        elseif name == "HumanoidRootPart" then
            return getRootPart(char) or Module.findHead(char)
        elseif name == "UpperTorso" then
            return char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or char:FindFirstChild("Chest") or getRootPart(char)
        elseif name == "LowerTorso" then
            return char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso") or getRootPart(char)
        end
        return char:FindFirstChild(name) or getRootPart(char) or Module.findHead(char)
    end

    local function restoreNeck()
        if savedNeck and savedNeck.Parent and savedNeckC0 then
            pcall(function() savedNeck.C0 = savedNeckC0 end)
        end
        savedNeck, savedNeckC0 = nil, nil
    end

    local function destroySetback(hum)
        local cam = workspace.CurrentCamera
        if cam and setbackPart and cam.CameraSubject == setbackPart then
            if hum and hum.Parent then cam.CameraSubject = hum end
        end
        if setbackPart then
            pcall(function() setbackPart:Destroy() end)
            setbackPart = nil
        end
    end

    local function getSetback(cf)
        local cam = workspace.CurrentCamera
        if not setbackPart or not setbackPart.Parent then
            local p = Instance.new("Part")
            p.Name = "Part"
            p.Size = v3(1, 1, 1)
            p.Transparency = 1
            p.CanCollide = false
            p.CanQuery = false
            p.CanTouch = false
            p.Anchored = true
            p.Parent = cam or workspace
            setbackPart = p
        end
        setbackPart.CFrame = cfNew(cf.Position + v3(0, 1.5, 0))
        return setbackPart
    end

    local function restoreSpoof(resetCam)
        if spoofSavedCF and spoofRoot and spoofRoot.Parent then
            pcall(function()
                spoofRoot.CFrame = spoofSavedCF
                spoofRoot.AssemblyAngularVelocity = ZERO_VEC
            end)
        end
        spoofSavedCF, spoofRoot = nil, nil
        if resetCam and not spectateTargetName then
            local cam = workspace.CurrentCamera
            local char = LP and LP.Character
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if cam and setbackPart and cam.CameraSubject == setbackPart and hum and hum.Parent then
                cam.CameraSubject = hum
            end
        end
    end

    local function clearGhost(slot)
        local g = ghostSlots[slot]
        if not g then return end
        if g.folder then pcall(function() g.folder:Destroy() end) end
        ghostSlots[slot] = nil
    end

    local function syncGhost(slot, active, char, root, targetCF, col, trans)
        if not char then
            clearGhost(slot)
            return
        end
        local cam = workspace.CurrentCamera
        if not cam then clearGhost(slot) return end
        local g = ghostSlots[slot]
        if (not active) then
            if g then clearGhost(slot) end
            return
        end
        if (not g) or (g.char ~= char) or (not g.folder) or (not g.folder.Parent) then
            clearGhost(slot)
            local folder = Instance.new("Folder")
            folder.Name = "GlupostGhost"
            folder.Parent = cam
            local parts = {}
            for _, ch in ipairs(char:GetChildren()) do
                if ch:IsA("BasePart") and ch.Name ~= "HumanoidRootPart" then
                    local vis = Instance.new("Part")
                    vis.Name = ch.Name
                    vis.Size = ch.Size
                    vis.Anchored = true
                    vis.CanCollide = false
                    vis.CanQuery = false
                    vis.CanTouch = false
                    vis.CastShadow = false
                    vis.Material = Enum.Material.Neon
                    vis.Color = col
                    vis.Transparency = targetCF and trans or 1
                    vis.Parent = folder
                    parts[ch] = vis
                end
            end
            g = { folder = folder, char = char, parts = parts, vis = (targetCF ~= nil) }
            ghostSlots[slot] = g
        end
        if not targetCF then
            if g.vis then
                for _, vis in pairs(g.parts) do
                    if vis and vis.Parent then vis.Transparency = 1 end
                end
                g.vis = false
            end
            return
        end
        g.vis = true
        local rootInv = root.CFrame:Inverse()
        for src, vis in pairs(g.parts) do
            if src.Parent and vis and vis.Parent then
                vis.CFrame = targetCF * (rootInv * src.CFrame)
                vis.Color = col
                vis.Transparency = trans
            else
                if vis then pcall(function() vis:Destroy() end) end
                g.parts[src] = nil
            end
        end
    end

    local function hideTracer()
        if tracerLine then tracerLine.Visible = false end
        if tracerOut then tracerOut.Visible = false end
    end

    local function drawTracer(cam, tPart, C)
        if not (C.Tracer and tPart and tPart.Parent) then
            hideTracer()
            return
        end
        local sp, onScr = cam:WorldToViewportPoint(partPos(tPart))
        if not onScr or sp.Z <= 0 then
            hideTracer()
            return
        end
        if not tracerOut then
            tracerOut = Drawing.new("Line")
            tracerOut.Thickness = 3
            tracerOut.Color = BLACK
            tracerOut.ZIndex = 2
            tracerOut.Visible = false
        end
        if not tracerLine then
            tracerLine = Drawing.new("Line")
            tracerLine.Thickness = 1.4
            tracerLine.ZIndex = 3
            tracerLine.Visible = false
        end
        local mp = (UIS.MouseBehavior == Enum.MouseBehavior.Default)
            and UIS:GetMouseLocation()
            or v2(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
        local toPt = v2(sp.X, sp.Y)
        tracerOut.From, tracerOut.To, tracerOut.Visible = mp, toPt, true
        tracerLine.From, tracerLine.To, tracerLine.Color, tracerLine.Visible = mp, toPt, C.TracerColor or rgb(255, 70, 95), true
    end

    local function clearGlue()
        if setHiddenProp and gluedRoot and gluedRoot.Parent then
            pcall(setHiddenProp, gluedRoot, "PhysicsRepRootPart", nil)
        end
        gluedRoot = nil
    end

    local origHitboxes = {}

    local function restoreHitboxPart(part)
        local orig = origHitboxes[part]
        if not orig then return end
        origHitboxes[part] = nil
        if orig.box then pcall(function() orig.box:Destroy() end) end
        if part and part.Parent then
            pcall(function()
                part.Size = orig.size
                part.Transparency = orig.trans
                part.CanCollide = orig.cc
                part.Massless = orig.massless
            end)
        end
    end

    local function restoreHitboxes()
        for part in pairs(origHitboxes) do
            restoreHitboxPart(part)
        end
    end

    local function updateHitboxes(C, now)
        if not C.HitboxEnabled then
            if next(origHitboxes) ~= nil then restoreHitboxes() end
            hvhState.lastHbSig = ""
            return
        end
        local sz = clamp(C.HitboxSize or 6, 2, 30)
        local targetSz = v3(sz, sz, sz)
        local tr = clamp(C.HitboxTransparency or 0.65, 0, 1)
        local mode = C.HitboxPart or "Head"
        local showVis = (C.HitboxVisual ~= false)
        local visCol = C.HitboxColor or rgb(255, 85, 110)
        local hbSig = string.format("%.2f|%.2f|%s|%s|%s|%s", sz, tr, mode, showVis and "1" or "0", C.HitboxTeamCheck and "1" or "0", (C.HitboxIgnoreFF ~= false) and "1" or "0")

        if hvhState.lastHbSig == hbSig and (now - (hvhState.lastHbScanAt or 0)) < 0.10 then
            for pt, rec in pairs(origHitboxes) do
                if not pt.Parent then
                    restoreHitboxPart(pt)
                else
                    if (pt.Size - targetSz).Magnitude > 0.05 then pt.Size = targetSz end
                    if abs(pt.Transparency - tr) > 0.01 then pt.Transparency = tr end
                    if pt.CanCollide ~= false then pt.CanCollide = false end
                    if pt.Massless ~= true then pt.Massless = true end
                    if rec.box and rec.box.Parent then
                        if rec.box.Color3 ~= visCol then rec.box.Color3 = visCol end
                        if rec.box.SurfaceColor3 ~= visCol then rec.box.SurfaceColor3 = visCol end
                    end
                end
            end
            return
        end
        hvhState.lastHbSig = hbSig
        hvhState.lastHbScanAt = now

        local wantSet = hvhState.hbWantSet
        local partsList = hvhState.hbPartsList
        tclear(wantSet)

        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local ch = getChar(plr) or plr.Character
                local skip = (not ch) or (not ch.Parent)
                    or (not isTargetAlive(plr, ch))
                    or (C.HitboxTeamCheck and Module.isEntryTeammate(plr, ch))
                    or (C.HitboxIgnoreFF ~= false and ch:FindFirstChildOfClass("ForceField") ~= nil)
                    or (Module.isWhitelisted and Module.isWhitelisted(plr, ch))
                if not skip then
                    tclear(partsList)
                    if mode == "All" then
                        local h = Module.findHead(ch)
                        local r = getRootPart(ch)
                        local u = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso")
                        if isPartValid(h) then partsList[#partsList + 1] = h end
                        if isPartValid(r) and r ~= h then partsList[#partsList + 1] = r end
                        if isPartValid(u) and u ~= r and u ~= h then partsList[#partsList + 1] = u end
                    elseif mode == "Head+Torso" or mode == "Голова и Торс (Head+Torso)" then
                        local h = Module.findHead(ch)
                        local u = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or getRootPart(ch)
                        if isPartValid(h) then partsList[#partsList + 1] = h end
                        if isPartValid(u) and u ~= h then partsList[#partsList + 1] = u end
                    elseif mode == "Head" then
                        local h = Module.findHead(ch)
                        if isPartValid(h) then partsList[1] = h end
                    elseif mode == "HumanoidRootPart" then
                        local r = getRootPart(ch)
                        if isPartValid(r) then partsList[1] = r end
                    elseif mode == "UpperTorso" then
                        local u = ch:FindFirstChild("UpperTorso") or ch:FindFirstChild("Torso") or getRootPart(ch)
                        if isPartValid(u) then partsList[1] = u end
                    else
                        local pt = resolvePart(ch, mode)
                        if isPartValid(pt) then partsList[1] = pt end
                    end

                    for i = 1, #partsList do
                        local pt = partsList[i]
                        wantSet[pt] = true
                        local rec = origHitboxes[pt]
                        if not rec then
                            rec = {
                                size = pt.Size,
                                trans = pt.Transparency,
                                cc = pt.CanCollide,
                                massless = pt.Massless,
                                box = nil,
                            }
                            origHitboxes[pt] = rec
                        end
                        if (pt.Size - targetSz).Magnitude > 0.05 then pt.Size = targetSz end
                        if abs(pt.Transparency - tr) > 0.01 then pt.Transparency = tr end
                        if pt.CanCollide ~= false then pt.CanCollide = false end
                        if pt.Massless ~= true then pt.Massless = true end
                        if showVis then
                            if not rec.box or not rec.box.Parent then
                                local sb = Instance.new("SelectionBox")
                                sb.Name = "GlupostHitboxVis"
                                sb.LineThickness = 0.03
                                sb.SurfaceTransparency = 0.85
                                sb.Adornee = pt
                                sb.Parent = pt
                                rec.box = sb
                            end
                            if rec.box.Color3 ~= visCol then rec.box.Color3 = visCol end
                            if rec.box.SurfaceColor3 ~= visCol then rec.box.SurfaceColor3 = visCol end
                        elseif rec.box then
                            pcall(function() rec.box:Destroy() end)
                            rec.box = nil
                        end
                    end
                end
            end
        end

        for pt in pairs(origHitboxes) do
            if not wantSet[pt] or not pt.Parent then
                restoreHitboxPart(pt)
            end
        end
    end

    local function pickClosestToCursor(C, cam, maxFov)
        if not cam then return nil end
        local mp = (UIS.MouseBehavior == Enum.MouseBehavior.Default)
            and UIS:GetMouseLocation()
            or v2(cam.ViewportSize.X * 0.5, cam.ViewportSize.Y * 0.5)
        local best, bestDist = nil, maxFov or (C.FOV or 220)
        local myChar = LP and (getChar(LP) or LP.Character)
        local myRoot = myChar and getRootPart(myChar)
        local maxD = C.MaxDistance or 600
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local ch = getChar(plr) or plr.Character
                if ch and isTargetAlive(plr, ch) and not (C.TeamCheck and Module.isEntryTeammate(plr, ch))
                    and not (Module.isWhitelisted and Module.isWhitelisted(plr, ch)) then
                    local pt = resolvePart(ch, C.TargetPart or "Head")
                    if isPartValid(pt) then
                        local pPos = partPos(pt)
                        if not myRoot or (pPos - partPos(myRoot)).Magnitude <= maxD then
                            local sp, vis = cam:WorldToViewportPoint(pPos)
                            if vis and sp.Z > 0 then
                                local d = (v2(sp.X, sp.Y) - mp).Magnitude
                                if d < bestDist then
                                    bestDist, best = d, plr
                                end
                            end
                        end
                    end
                end
            end
        end
        return best
    end

    local function pickCombatPart(C, myRoot, maxDistLimit)
        local t = lockedTarget
        if t and t.Parent == Players and t ~= LP then
            local ch = getChar(t) or t.Character
            if ch and isTargetAlive(t, ch) and not (C.TeamCheck and Module.isEntryTeammate(t, ch))
                and not (Module.isWhitelisted and Module.isWhitelisted(t, ch)) then
                local pt = resolvePart(ch, C.TargetPart or "HumanoidRootPart")
                if isPartValid(pt) and (maxDistLimit <= 0 or (partPos(pt) - partPos(myRoot)).Magnitude <= maxDistLimit) then
                    return t, pt
                end
            end
        end
        local bestPlr, bestPt, bestD = nil, nil, (maxDistLimit > 0 and maxDistLimit or math.huge)
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP then
                local ch = getChar(plr) or plr.Character
                if ch and isTargetAlive(plr, ch) and not (C.TeamCheck and Module.isEntryTeammate(plr, ch))
                    and not (Module.isWhitelisted and Module.isWhitelisted(plr, ch)) then
                    local pt = resolvePart(ch, C.TargetPart or "HumanoidRootPart")
                    if isPartValid(pt) then
                        local dist = (partPos(pt) - partPos(myRoot)).Magnitude
                        if dist < bestD then
                            bestD, bestPlr, bestPt = dist, plr, pt
                        end
                    end
                end
            end
        end
        return bestPlr, bestPt
    end

    local function forceReset()
        pcall(function() StarterGui:SetCore("ResetButtonCallback", true) end)
        if repSig then
            local ok = pcall(function() return repSig(LP.Kill) end)
            if ok then return end
        end
        local char = LP and LP.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        if hum then
            pcall(function()
                hum:ChangeState(Enum.HumanoidStateType.Dead)
                hum.Health = 0
            end)
        end
    end

    local function computeDesyncCF(C, root, dt, now)
        local mode = C.DesyncMode or "Safe Jitter"
        local pos = root.Position
        local rng = clamp(C.DesyncRange or 28, 4, 150)
        local antiPred = C.DesyncAntiPredict ~= false
        local outCF = nil

        if mode == "Safe Jitter" then
            local a = math.random() * math.pi * 2
            local d = antiPred and (rng * (0.35 + math.random() * 0.65)) or rng
            local yJit = antiPred and (-3.5 + math.random() * 9) or 0
            outCF = cfNew(pos + v3(cos(a) * d, yJit, sin(a) * d)) * cfAng(0, math.random() * math.pi * 2, 0)
        elseif mode == "Orbit Desync" then
            local speed = antiPred and (14 + sin(now * 3.7) * 6) or 16
            local a = (now * speed + (antiPred and desyncCycle.yawOff or 0)) % (math.pi * 2)
            local rad = antiPred and clamp(rng * (0.7 + 0.3 * cos(now * 5.3)), 4, 150) or rng
            local y = antiPred and (sin(now * 9.1) * 4.2 + (math.random() - 0.5) * 1.4) or (sin(now * 8) * 3)
            outCF = cfNew(pos + v3(cos(a) * rad, y, sin(a) * rad)) * cfAng(0, -a + (antiPred and (math.random() - 0.5) * 0.8 or 0), 0)
        elseif mode == "Sky Flick" then
            if antiPred then
                if now >= desyncCycle.flipAt then
                    desyncCycle.flipState = not desyncCycle.flipState
                    desyncCycle.flipAt = now + (0.028 + math.random() * 0.055)
                    desyncCycle.yOff = rng * (0.65 + math.random() * 0.35)
                end
                outCF = desyncCycle.flipState and cfNew(pos + v3((math.random() - 0.5) * 6, desyncCycle.yOff, (math.random() - 0.5) * 6)) * cfAng(0, math.random() * math.pi * 2, 0) or nil
            else
                local flip = floor(now * 24) % 2 == 0
                outCF = flip and cfNew(pos + v3(0, rng, 0)) or nil
            end
        elseif mode == "Spam Void" then
            voidTimer += dt
            local baseVt = clamp(C.VoidTime or 0.4, 0.05, 2)
            local baseGt = clamp(C.GroundTime or 0.13, 0.05, 2)
            local vt = antiPred and desyncCycle.vt or baseVt
            local gt = antiPred and desyncCycle.gt or baseGt
            outCF = (voidTimer < vt)
                and cfNew(pos + v3(math.random(-9e8, 9e8), math.random(1e8, 9e8), math.random(-9e8, 9e8)))
                or nil
            if voidTimer >= vt + gt then
                voidTimer = 0
                desyncCycle.vt = clamp(baseVt * (0.72 + math.random() * 0.56), 0.04, 2.2)
                desyncCycle.gt = clamp(baseGt * (0.70 + math.random() * 0.60), 0.04, 2.2)
                desyncCycle.yawOff = math.random() * math.pi * 2
            end
        elseif mode == "Void" then
            outCF = cfNew(pos + v3(math.random(-9e8, 9e8), math.random(1e8, 9e8), math.random(-9e8, 9e8)))
        elseif mode == "Underground" then
            outCF = cfNew(pos - v3(0, antiPred and (5.5 + math.random() * 1.6) or 6, 0)) * cfAng(math.pi * 0.5, 0, 0)
        elseif mode == "Custom" then
            outCF = cfNew(pos + v3(C.CustomX or 0, C.CustomY or 0, C.CustomZ or 0))
        end
        return outCF
    end

    local function onHeartbeat(dt)
        if isUnloaded then return end
        restoreSpoof(false)
        local C = cfg().Combat
        local char = LP and LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        if not char or not hum or not root or hum.Health <= 0 then
            clearGlue()
            restoreNeck()
            restorePosture()
            currentStrafeCF, desyncTargetCF = nil, nil
            hvhState.peekOrigin, hvhState.peekOutCF = nil, nil
            hvhState.peekPhase, hvhState.peekReturnAt, hvhState.peekCooldownUntil = "idle", 0, 0
            hvhState.peekTargetChar, hvhState.peekKillArmed = nil, false
            hvhState.fakeLagCF, hvhState.activeLagCF = nil, nil
            autoVoidUntil = 0
            return
        end

        local now = clock()
        local menuOpen = (Library and Library._window and Library._window._visible) == true

        -- Target Glue (PhysicsRepRootPart)
        if C.TargetGlue and setHiddenProp then
            local _, gPt = pickCombatPart(C, root, C.GlueMaxDist or 250)
            if gPt then
                pcall(setHiddenProp, root, "PhysicsRepRootPart", gPt)
                gluedRoot = root
            else
                clearGlue()
            end
        elseif gluedRoot then
            clearGlue()
        end

        local targetPlr = lockedTarget
        local targetChar = (targetPlr and targetPlr.Parent == Players) and (getChar(targetPlr) or targetPlr.Character) or nil
        local targetAlive = targetChar and isTargetAlive(targetPlr, targetChar) and not (C.TeamCheck and Module.isEntryTeammate(targetPlr, targetChar))

        -- LookAt Target
        if C.LookAtTarget and targetAlive then
            local lpPt = resolvePart(targetChar, C.TargetPart or "Head")
            if isPartValid(lpPt) then
                local lpPos = partPos(lpPt)
                local flat = v3(lpPos.X - root.Position.X, 0, lpPos.Z - root.Position.Z)
                if flat.Magnitude > 1e-3 then
                    root.CFrame = cfNew(root.Position, root.Position + flat.Unit)
                end
                local head = char:FindFirstChild("Head")
                local neck = (head and head:FindFirstChild("Neck"))
                    or (char:FindFirstChild("UpperTorso") and char.UpperTorso:FindFirstChild("Neck"))
                    or (char:FindFirstChild("Torso") and char.Torso:FindFirstChild("Neck"))
                if head and neck then
                    if savedNeck ~= neck then
                        restoreNeck()
                        savedNeck, savedNeckC0 = neck, neck.C0
                    end
                    local dir = lpPos - head.Position
                    if dir.Magnitude > 1e-3 then
                        local torso = neck.Part0
                        local refDir = (torso and torso:IsA("BasePart")) and torso.CFrame:VectorToObjectSpace(dir) or dir
                        local u = (refDir.Magnitude > 1e-4) and refDir.Unit or v3(0, 0, -1)
                        local pitch = clamp(math.asin(clamp(u.Y, -1, 1)), -math.rad(75), math.rad(75))
                        local yaw = clamp(math.atan2(-u.X, -u.Z), -math.rad(85), math.rad(85))
                        neck.C0 = cfNew(savedNeckC0.Position) * cfAng(pitch, yaw, 0) * (savedNeckC0 - savedNeckC0.Position)
                    end
                end
            end
        elseif savedNeck then
            restoreNeck()
        end

        -- Universal Melee Back-TP
        local meleeActive = false
        if C.MeleeBackTP and not menuOpen then
            local _, mPt = pickCombatPart(C, root, C.MeleeMaxDist or 250)
            if isPartValid(mPt) then
                meleeActive = true
                local mPos = partPos(mPt)
                local mLook = mPt.CFrame.LookVector
                local back = v3(-mLook.X, 0, -mLook.Z)
                if back.Magnitude < 0.05 then
                    local fb = root.Position - mPos
                    back = v3(fb.X, 0, fb.Z)
                end
                back = (back.Magnitude > 0.05) and back.Unit or v3(0, 0, 1)
                local dist = clamp(C.MeleeDistance or 3, 1, 15)
                root.CFrame = CFrame.lookAt(mPos + back * dist, mPos)
                root.AssemblyLinearVelocity = ZERO_VEC
                local tool = char:FindFirstChildOfClass("Tool")
                if tool and (now - lastMeleeAct) >= 0.06 then
                    lastMeleeAct = now
                    pcall(function() tool:Activate() end)
                end
            end
        end

        -- Visual-only SpinBot (never touches camera or Desync offset)
        if C.SpinEnabled and not C.LookAtTarget and not meleeActive and not menuOpen then
            if autoRotateHum ~= hum then
                restoreAutoRotate()
                autoRotateHum = hum
                savedAutoRotate = hum.AutoRotate
            end
            if hum.AutoRotate then hum.AutoRotate = false end
            spinAngle = (spinAngle + dt * clamp(C.SpinSpeed or 24, 1, 80)) % (math.pi * 2)
            root.CFrame = cfNew(root.Position) * cfAng(0, spinAngle, 0)
        elseif autoRotateHum then
            restoreAutoRotate()
        end

        -- Auto-Peek (Reverse Wall-Peek: stand at wall -> shoot -> TP past wall -> kill -> return)
        if C.AutoPeek then
            local shotAt = (Aimbot and Aimbot.getLastShotAt) and Aimbot.getLastShotAt() or 0
            if hvhState.peekPhase == "out" then
                if (C.AutoPeekReturnOnKill ~= false) and not hvhState.peekKillArmed then
                    local tc = hvhState.peekTargetChar
                    if not (tc and isTargetAlive(nil, tc)) then
                        local aimPt = (Aimbot and Aimbot.getTarget) and Aimbot.getTarget() or nil
                        if aimPt and aimPt.Parent then
                            local ac = aimPt:FindFirstAncestorOfClass("Model")
                            if ac and isTargetAlive(nil, ac) then tc = ac end
                        end
                        if (not (tc and isTargetAlive(nil, tc))) and targetAlive and targetChar then
                            tc = targetChar
                        end
                        hvhState.peekTargetChar = tc
                    end
                    if hvhState.peekTargetChar and not isTargetAlive(nil, hvhState.peekTargetChar) then
                        hvhState.peekKillArmed = true
                        hvhState.peekReturnAt = min(hvhState.peekReturnAt, now + 0.04)
                    end
                end
                if hvhState.peekReturnAt > 0 and now >= hvhState.peekReturnAt then
                    if hvhState.peekOrigin and (root.Position - hvhState.peekOrigin.Position).Magnitude < 220 then
                        local _, rYaw, _ = root.CFrame:ToOrientation()
                        root.CFrame = cfNew(hvhState.peekOrigin.Position) * cfAng(0, rYaw, 0)
                        root.AssemblyLinearVelocity = v3(0, min(0, root.AssemblyLinearVelocity.Y), 0)
                        hvhState.fakeLagCF = nil
                    end
                    hvhState.peekPhase = "idle"
                    hvhState.peekOrigin, hvhState.peekOutCF = nil, nil
                    hvhState.peekReturnAt = 0
                    hvhState.peekTargetChar, hvhState.peekKillArmed = nil, false
                    hvhState.peekLastShot = max(hvhState.peekLastShot, shotAt)
                    hvhState.peekCooldownUntil = now + 0.25
                end
            else
                if (not menuOpen) and now >= (hvhState.peekCooldownUntil or 0)
                    and shotAt > hvhState.peekLastShot and (now - shotAt) < 0.25 then
                    hvhState.peekLastShot = shotAt
                    local cam = workspace.CurrentCamera
                    local outCF = computeWallPeekCF(char, root, cam, C)
                    if outCF then
                        hvhState.peekOrigin = root.CFrame
                        hvhState.peekOutCF = outCF
                        hvhState.peekPhase = "out"
                        hvhState.peekReturnAt = now + clamp(C.AutoPeekDelay or 0.35, 0.05, 1.50)
                        hvhState.peekKillArmed = false
                        local tc = nil
                        local aimPt = (Aimbot and Aimbot.getTarget) and Aimbot.getTarget() or nil
                        if aimPt and aimPt.Parent then
                            local ac = aimPt:FindFirstAncestorOfClass("Model")
                            if ac and isTargetAlive(nil, ac) then tc = ac end
                        end
                        if (not tc) and targetAlive and targetChar then
                            tc = targetChar
                        end
                        hvhState.peekTargetChar = tc
                        root.CFrame = outCF
                        root.AssemblyLinearVelocity = v3(0, min(0, root.AssemblyLinearVelocity.Y), 0)
                        hvhState.fakeLagCF = nil
                    end
                end
            end
        else
            hvhState.peekOrigin, hvhState.peekOutCF = nil, nil
            hvhState.peekPhase, hvhState.peekReturnAt, hvhState.peekCooldownUntil = "idle", 0, 0
            hvhState.peekTargetChar, hvhState.peekKillArmed = nil, false
        end

        -- Target Strafe removed
        currentStrafeCF = nil

        -- Fake Lag
        hvhState.activeLagCF = nil
        if C.FakeLag and not menuOpen then
            local moving = root.AssemblyLinearVelocity.Magnitude > 1.5
            local interval = clamp(C.FakeLagMs or 180, 40, 500) / 1000
            if (not hvhState.fakeLagCF)
                or (root.Position - hvhState.fakeLagCF.Position).Magnitude > 40
                or ((now - hvhState.fakeLagAt) >= interval and ((C.FakeLagOnlyMoving == false) or moving or (now - hvhState.fakeLagAt) >= interval * 2.2)) then
                hvhState.fakeLagCF = root.CFrame
                hvhState.fakeLagAt = now
            end
        else
            hvhState.fakeLagCF = nil
        end

        -- Visual-only Pitch (Head/Waist tilt down or up)
        applyPosture(char, hum, root, C, now, menuOpen)

        -- Upgraded Desync with optional auto-pause while shooting
        local desyncWant = (C.DesyncEnabled == true) and (not menuOpen)
        if desyncWant and C.DesyncToolCheck and char:FindFirstChildWhichIsA("Tool") then
            desyncWant = false
        end
        if desyncWant and (C.DesyncPauseOnShoot ~= false) then
            local lastSh = (Aimbot and Aimbot.getLastShotAt and Aimbot.getLastShotAt()) or 0
            local shootingNow = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) or ((now - lastSh) < 0.08)
            if shootingNow then desyncWant = false end
        end
        local dCF = desyncWant and computeDesyncCF(C, root, dt, now) or nil
        desyncTargetCF = dCF

        if dCF then
            local realCF = root.CFrame
            local cam = workspace.CurrentCamera
            if cam and not spectateTargetName then cam.CameraSubject = getSetback(realCF) end
            root.CFrame = dCF
            spoofSavedCF, spoofRoot = realCF, root
        elseif C.FakeLag and (not menuOpen) and hvhState.fakeLagCF and (root.Position - hvhState.fakeLagCF.Position).Magnitude > 0.1 then
            local realCF = root.CFrame
            local cam = workspace.CurrentCamera
            if cam and not spectateTargetName then cam.CameraSubject = getSetback(realCF) end
            root.CFrame = hvhState.fakeLagCF
            spoofSavedCF, spoofRoot = realCF, root
            hvhState.activeLagCF = hvhState.fakeLagCF
        else
            local cam = workspace.CurrentCamera
            if cam and not spectateTargetName and setbackPart and cam.CameraSubject == setbackPart then
                cam.CameraSubject = hum
            end
        end
    end

    local function syncHb(want)
        if want and not cmbHbConn then
            cmbHbConn = RunService.Heartbeat:Connect(onHeartbeat)
        elseif not want and cmbHbConn then
            safeDestroy(cmbHbConn)
            cmbHbConn = nil
        end
    end

    local function beginFrame()
        if isUnloaded then return end
        local C = cfg().Combat
        local keepCamSpoof = (desyncTargetCF ~= nil) or (hvhState.activeLagCF ~= nil)
        restoreSpoof(not keepCamSpoof)
    end

    local function update(dt)
        if isUnloaded then return end
        local C = cfg().Combat
        local cam = workspace.CurrentCamera
        local char = LP and LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")

        local now = clock()
        local keepCamSpoof = (desyncTargetCF ~= nil) or (hvhState.activeLagCF ~= nil)
        restoreSpoof(not keepCamSpoof)

        local menuOpen = (Library and Library._window and Library._window._visible) == true

        autoVoidUntil = 0
        lastSelfHealth = nil

        -- Target validation & AutoClosest
        if lockedTarget and (lockedTarget.Parent ~= Players or lockedTarget == LP) then
            lockedTarget = nil
        end
        if lockedTarget then
            local lChar = getChar(lockedTarget) or lockedTarget.Character
            if not isTargetAlive(lockedTarget, lChar)
                or (C.TeamCheck and Module.isEntryTeammate(lockedTarget, lChar))
                or (Module.isWhitelisted and Module.isWhitelisted(lockedTarget, lChar)) then
                if not manualTargetName then lockedTarget = nil end
            end
        end

        updateHitboxes(C, now)

        local needTarget = C.AutoClosest or C.LookAtTarget or C.Tracer or C.TargetGlue or C.MeleeBackTP
        if C.AutoClosest and not manualTargetName and needTarget and cam and not menuOpen then
            if (not lockedTarget) or (now - (hvhState.lastClosePickAt or 0)) >= 0.08 then
                hvhState.lastClosePickAt = now
                local cl = pickClosestToCursor(C, cam, C.FOV or 220)
                if cl then lockedTarget = cl end
            end
        end

        -- Ghost Visualizers & Auto-Peek Ring
        syncGhost("desync", C.DesyncEnabled and C.DesyncRig, char, root, desyncTargetCF, C.DesyncRigColor or rgb(90, 175, 255), C.DesyncRigTrans or 0.5)
        syncGhost("fakelag", C.FakeLag and (C.FakeLagVis ~= false) and (hvhState.fakeLagCF ~= nil), char, root, hvhState.fakeLagCF, C.FakeLagColor or rgb(255, 165, 80), 0.45)
        syncPeekRing(cam, C, char, root)

        local hasVisPitch = (C.DesyncPitch == "Вниз (Down)" or C.DesyncPitch == "Вверх (Up)")
        local wantHb = (C.DesyncEnabled or C.LookAtTarget or C.TargetGlue or C.MeleeBackTP
            or C.SpinEnabled or hasVisPitch or C.AutoPeek or C.FakeLag)
            and (hum ~= nil and hum.Health > 0)
        syncHb(wantHb)
        if not wantHb then
            currentStrafeCF, desyncTargetCF = nil, nil
            hvhState.fakeLagCF, hvhState.activeLagCF = nil, nil
            hvhState.peekOrigin, hvhState.peekOutCF = nil, nil
            hvhState.peekPhase, hvhState.peekReturnAt, hvhState.peekCooldownUntil = "idle", 0, 0
            hvhState.peekTargetChar, hvhState.peekKillArmed = nil, false
            restoreNeck()
            restorePosture()
            restoreAutoRotate()
            clearGlue()
            if setbackPart then destroySetback(hum) end
        elseif not keepCamSpoof and not spectateTargetName and setbackPart and cam and cam.CameraSubject == setbackPart and hum then
            cam.CameraSubject = hum
        end

        -- Spectate CameraSubject sync
        if spectateTargetName and cam then
            local sPlr = Players:FindFirstChild(spectateTargetName)
            local sChar = sPlr and (getChar(sPlr) or sPlr.Character) or nil
            local sSubj = (sChar and (sChar:FindFirstChildOfClass("Humanoid") or getRootPart(sChar))) or nil
            if sPlr and sPlr.Parent == Players and sSubj and sSubj.Parent then
                if cam.CameraSubject ~= sSubj then
                    cam.CameraSubject = sSubj
                end
            else
                spectateTargetName = nil
                if hum and hum.Parent then cam.CameraSubject = hum end
            end
        end

        local tChar = lockedTarget and (getChar(lockedTarget) or lockedTarget.Character) or nil
        local tPart = (tChar and isTargetAlive(lockedTarget, tChar)) and resolvePart(tChar, C.TargetPart or "Head") or nil
        if cam and C.Tracer and isPartValid(tPart) and not menuOpen then
            drawTracer(cam, tPart, C)
        else
            hideTracer()
        end
    end

    local function toggleLock()
        if lockedTarget then
            lockedTarget = nil
            manualTargetName = nil
            hideTracer()
            pcall(function() Library:Notify({ Title = "Anti-Aim и PvP", Description = "Цель сброшена", Time = 1.5 }) end)
        else
            local C = cfg().Combat
            local cam = workspace.CurrentCamera
            local tgt = pickClosestToCursor(C, cam, max(C.FOV or 220, 260))
            if tgt then
                lockedTarget = tgt
                manualTargetName = nil
                pcall(function() Library:Notify({ Title = "Anti-Aim и PvP", Description = "Захвачен: " .. tgt.Name, Time = 1.8 }) end)
            end
        end
    end

    local function setTargetByName(name)
        if not name or name == "" or name == "Авто / По бинду" or name == "Авто / По бинду (H)" then
            manualTargetName = nil
            lockedTarget = nil
            return
        end
        local plr = Players:FindFirstChild(name)
        if plr and plr ~= LP then
            manualTargetName = plr.Name
            lockedTarget = plr
            pcall(function() Library:Notify({ Title = "Anti-Aim и PvP", Description = "Цель: " .. plr.Name, Time = 1.5 }) end)
        end
    end

    local function tpToPlayer(name)
        if type(name) ~= "string" or name == "" then return false end
        local plr = Players:FindFirstChild(name)
        if not plr or plr == LP then return false end
        local tChar = getChar(plr) or plr.Character
        local tRoot = tChar and (getRootPart(tChar) or resolvePart(tChar, "HumanoidRootPart"))
        local myChar = LP and (getChar(LP) or LP.Character)
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        local myRoot = myChar and getRootPart(myChar)
        if not isPartValid(tRoot) or not isPartValid(myRoot) then return false end
        if myHum and (myHum.Sit or myHum.SeatPart) then
            myHum.Sit = false
            local sp = myHum.SeatPart
            if sp then
                local sw = sp:FindFirstChild("SeatWeld")
                if sw then pcall(function() sw:Destroy() end) end
            end
        end
        local back = -tRoot.CFrame.LookVector
        local flat = v3(back.X, 0, back.Z)
        flat = (flat.Magnitude > 0.05) and flat.Unit or v3(0, 0, 1)
        myRoot.AssemblyLinearVelocity = ZERO_VEC
        myRoot.AssemblyAngularVelocity = ZERO_VEC
        myRoot.CFrame = CFrame.lookAt(tRoot.Position + flat * 3.5 + v3(0, 0.5, 0), tRoot.Position)
        return true
    end

    local function setSpectate(name)
        if type(name) ~= "string" or name == "" then
            spectateTargetName = nil
            local cam = workspace.CurrentCamera
            local myChar = LP and LP.Character
            local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
            if cam and myHum and myHum.Parent then cam.CameraSubject = myHum end
            return false
        end
        local plr = Players:FindFirstChild(name)
        if not plr or plr == LP then return false end
        spectateTargetName = plr.Name
        return true
    end

    local function cleanup()
        syncHb(false)
        restoreSpoof(true)
        restoreNeck()
        restorePosture()
        restoreAutoRotate()
        restoreHitboxes()
        spectateTargetName = nil
        local cam = workspace.CurrentCamera
        local char = LP and LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if cam and hum and hum.Parent then cam.CameraSubject = hum end
        destroySetback(hum)
        clearGhost("desync")
        clearGhost("strafe")
        clearGhost("fakelag")
        clearPeekRing()
        clearGlue()
        hideTracer()
        if tracerLine then safeDestroy(tracerLine); tracerLine = nil end
        if tracerOut then safeDestroy(tracerOut); tracerOut = nil end
        lockedTarget, manualTargetName = nil, nil
        currentStrafeCF, desyncTargetCF = nil, nil
        hvhState.peekOrigin, hvhState.peekOutCF, hvhState.peekReturnAt, hvhState.peekLastShot = nil, nil, 0, 0
        hvhState.peekPhase, hvhState.peekCooldownUntil = "idle", 0
        hvhState.peekTargetChar, hvhState.peekKillArmed = nil, false
        hvhState.fakeLagCF, hvhState.fakeLagAt, hvhState.activeLagCF = nil, 0, nil
        autoVoidUntil, lastSelfHealth, lastMeleeAct = 0, nil, 0
    end

    return {
        beginFrame = beginFrame,
        update = update,
        toggleLock = toggleLock,
        setTargetByName = setTargetByName,
        tpToPlayer = tpToPlayer,
        setSpectate = setSpectate,
        getSpectate = function() return spectateTargetName end,
        forceReset = forceReset,
        resetAutoPeek = function()
            if hvhState.peekPhase == "out" and hvhState.peekOrigin then
                local ch = LP and LP.Character
                local rt = ch and ch:FindFirstChild("HumanoidRootPart")
                if rt and (rt.Position - hvhState.peekOrigin.Position).Magnitude < 220 then
                    local _, rYaw, _ = rt.CFrame:ToOrientation()
                    rt.CFrame = cfNew(hvhState.peekOrigin.Position) * cfAng(0, rYaw, 0)
                    rt.AssemblyLinearVelocity = v3(0, min(0, rt.AssemblyLinearVelocity.Y), 0)
                end
            end
            hvhState.peekOrigin, hvhState.peekOutCF = nil, nil
            hvhState.peekPhase, hvhState.peekReturnAt, hvhState.peekCooldownUntil = "idle", 0, 0
            hvhState.peekTargetChar, hvhState.peekKillArmed = nil, false
            hvhState.fakeLagCF = nil
        end,
        cleanup = cleanup,
        getTarget = function() return lockedTarget end,
    }
end)()

local trackFPS
do
    local fpsSum, fpsCount = 0, 0
    trackFPS = function(dt)
        if dt <= 0 then return end
        fpsSum += 1 / dt
        fpsCount += 1
        if fpsCount >= 30 then fps, fpsSum, fpsCount = fpsSum / fpsCount, 0, 0 end
    end
end

