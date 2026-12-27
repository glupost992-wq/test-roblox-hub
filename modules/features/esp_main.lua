local ESPMain = (function()
local function validatePlayers()
    local e = cfg().ESP
    local espOn = e.Enabled
    local espMaxDist = e.UnlimitedDistance and math.huge or e.MaxDistance
    local espNormDist = e.UnlimitedDistance and 50000 or math.max(e.MaxDistance, 1)
    local radarOn = cfg().Radar.Enabled
    local radarRange = cfg().Radar.Range
    local lookOn = cfg().LookingAlert.Enabled
    local stepOn = cfg().FootstepRings.Enabled
    local needVis = (espOn and (e.VisibleCheck or e.Chams)) or cfg().Overlay.TargetHUD

    local maxTrackDist = 0
    if espOn then
        maxTrackDist = e.UnlimitedDistance and math.huge or math.max(maxTrackDist, espMaxDist)
    elseif cfg().Overlay.TargetHUD or cfg().Hitmarker.Enabled or cfg().Hitmarker.KillEffect or cfg().Vignette.KillFlash then
        maxTrackDist = math.max(maxTrackDist, e.UnlimitedDistance and math.huge or math.max(espMaxDist, 8000))
    end
    if radarOn then maxTrackDist = math.max(maxTrackDist, radarRange) end
    if lookOn then maxTrackDist = math.max(maxTrackDist, cfg().LookingAlert.MaxDistance) end
    if stepOn then maxTrackDist = math.max(maxTrackDist, cfg().FootstepRings.MaxDistance) end

    local strictHideTeams = e.HideTeammates and (
        espOn or radarOn or e.SyncWithESP
        or ((not lookOn or cfg().LookingAlert.HideTeammates) and (not stepOn or cfg().FootstepRings.HideTeammates))
    )

    for plr, d in pairs(playersData) do
        local parts = d.parts
        local hrp = parts and parts.HumanoidRootPart
        local head = parts and parts.Head
        local hum = parts and parts.humanoid
        local char = parts and parts.Character

        local isNpcEntry = (d._isNPC == true)
        local allowNpcEsp = (not isNpcEntry) or (e.ShowNPCs == true)
        local team = Module.isEntryTeammate(plr, char)
        local hp, maxHp, alive, hasHP = Module.getHealth(char, hum)
        local active = Module.isEntryActive(plr, parts)
        local activePart = isPartValid(hrp) and hrp or (isPartValid(head) and head or nil)
        local pivPos = nil
        if not activePart and e.UnlimitedDistance and typeof(plr) == "Instance" and plr:IsA("Player")
            and char and char:IsA("Model") and char:IsDescendantOf(workspace) and plr.Character == char then
            local okP, piv = pcall(char.GetPivot, char)
            if okP and piv then
                local pPos = piv.Position
                if pPos.Magnitude > 1 and (hasHP or (cameraPos - pPos).Magnitude > 60) then
                    pivPos = pPos
                    if not hasHP then alive = true end
                end
            end
        end
        local trackable = active and allowNpcEsp and (activePart ~= nil or pivPos ~= nil)
            and char and char.Parent
            and not (strictHideTeams and team)

        local dist = 0
        if trackable then
            dist = (cameraPos - (activePart and activePart.Position or pivPos)).Magnitude
            if dist > maxTrackDist then trackable = false end
        end

        if trackable and activePart then
            DamageFX.track(plr, d, parts)
        else
            d._lastHP = nil
        end

        local ok = trackable and alive

        if not ok then
            if not d._allHidden then
                hideAll(d)
                d._allHidden = true
                d._espHidden = true
                d._radarHidden = true
            end
            renderData[plr] = nil
        else
            d._allHidden = false
            local rd = renderData[plr] or {}
            if rd._lastChar ~= char then
                rd._lastChar = char
                rd._hpSmooth = nil
                rd._hpTrail = nil
                rd._txtReady = false
            end
            rd.parts = parts
            rd.pivotPos = pivPos
            rd.distance = dist
            rd.team = team
            rd.whitelisted = Module.isWhitelisted(plr, char)
            rd.hp = hp
            rd.maxHp = maxHp
            rd.hasHP = hasHP
            if typeof(plr) == "Instance" and plr:IsA("Player") and plr.Team then
                rd.teamColor = plr.TeamColor.Color
            elseif char and char.Parent and char.Parent ~= workspace then
                local fn = char.Parent.Name
                local okBC, bc = pcall(BrickColor.new, fn)
                rd.teamColor = (okBC and bc and string.lower(bc.Name) == string.lower(fn)) and bc.Color or nil
            else
                rd.teamColor = nil
            end
            rd.inEsp = espOn and not (e.HideTeammates and team) and dist <= espMaxDist and dist >= e.MinDistance
            rd.inRadar = radarOn and not (e.HideTeammates and team) and dist <= radarRange
            local visPart = isPartValid(head) and head or activePart
            rd.visible = (needVis and visPart) and isVisibleCached(d, visPart) or false
            rd.alpha = (espOn and e.DistanceFade and not e.UnlimitedDistance) and (1 - 0.65 * clamp(dist / espNormDist, 0, 1)) or 1
            if not rd.inEsp then rd.priority = false end
            renderData[plr] = rd
        end
    end

    local wantPriority = (espOn and e.PriorityTarget) or cfg().Overlay.TargetHUD or cfg().Hitmarker.Enabled or cfg().Hitmarker.KillEffect or cfg().Vignette.KillFlash
    if not wantPriority then
        ticks.prioRd = nil
        for _, rd in pairs(renderData) do rd.priority = false end
        return
    end

    local cam = workspace.CurrentCamera
    if not cam then ticks.prioRd = nil return end
    local vp = cam.ViewportSize
    local center = vp / 2
    local best, bestScore = nil, -math.huge
    local prioNormDist = espOn and espNormDist or math.max(espNormDist, 8000)
    for plr, rd in pairs(renderData) do
        local distOk = not espOn or (rd.distance <= espMaxDist and rd.distance >= e.MinDistance)
        if not (e.HideTeammates and rd.team) and not rd.whitelisted and distOk then
            local screenPt = rd.onScreen and rd.hrpScreen or nil
            if (not espOn or rd.onScreen == nil) and rd.parts and isPartValid(rd.parts.HumanoidRootPart) then
                local sp = cam:WorldToViewportPoint(partPos(rd.parts.HumanoidRootPart))
                if sp.Z > 0.1 then screenPt = Vector2.new(sp.X, sp.Y) end
            end
            if screenPt then
                local score = (rd.visible and 1 or 0)
                    - rd.distance / prioNormDist
                    - (screenPt - center).Magnitude / (vp.X / 2) * 0.5
                if score > bestScore then best, bestScore = plr, score end
            end
        end
    end
    ticks.prioRd = best and renderData[best] or nil
    for plr, rd in pairs(renderData) do rd.priority = (espOn and e.PriorityTarget and plr == best and rd.inEsp) end
end

local function dynamicBounds(cam, parts, dist)
    local xMin, yMin, xMax, yMax = math.huge, math.huge, -math.huge, -math.huge
    local validCorners = 0
    local nParts = (dist and dist > 260) and 6 or #DYN_NAMES
    for i = 1, nParts do
        local p = parts[DYN_NAMES[i]]
        if isPartValid(p) then
            local cf, s = partCF(p), p.Size
            local pos = cf.Position
            local rx = cf.RightVector * (s.X * 0.5)
            local ry = cf.UpVector * (s.Y * 0.5)
            local rz = cf.LookVector * (s.Z * 0.5)
            local px, py, pz = pos.X, pos.Y, pos.Z
            local rxx, rxy, rxz = rx.X, rx.Y, rx.Z
            local ryx, ryy, ryz = ry.X, ry.Y, ry.Z
            local rzx, rzy, rzz = rz.X, rz.Y, rz.Z
            for sx = -1, 1, 2 do
                local ax = px + rxx * sx
                local ay = py + rxy * sx
                local az = pz + rxz * sx
                for sy = -1, 1, 2 do
                    local bx = ax + ryx * sy
                    local by = ay + ryy * sy
                    local bz = az + ryz * sy
                    for sz = -1, 1, 2 do
                        local v = cam:WorldToViewportPoint(v3(bx + rzx * sz, by + rzy * sz, bz + rzz * sz))
                        if v.Z > 0.25 then
                            validCorners += 1
                            if v.X < xMin then xMin = v.X end
                            if v.X > xMax then xMax = v.X end
                            if v.Y < yMin then yMin = v.Y end
                            if v.Y > yMax then yMax = v.Y end
                        end
                    end
                end
            end
        end
    end
    if validCorners < 4 or xMax <= xMin or yMax <= yMin then return nil end
    local vp = cam.ViewportSize
    xMin = clamp(xMin, -vp.X, vp.X * 2)
    xMax = clamp(xMax, -vp.X, vp.X * 2)
    yMin = clamp(yMin, -vp.Y, vp.Y * 2)
    yMax = clamp(yMax, -vp.Y, vp.Y * 2)
    if xMax <= xMin or yMax <= yMin then return nil end
    return xMin, xMax, yMin, yMax
end

local function projectPlayers()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local camCF = cam.CFrame
    local vp = cam.ViewportSize
    local m = 300
    local e = cfg().ESP
    local wantDot = e.HeadDot
    local dyn = e.BoxFit == "Dynamic"
    for _, rd in pairs(renderData) do
        rd.headDotScreen, rd.headDotR, rd.dynL = nil, nil, nil
        if not rd.inEsp then
            rd.onScreen, rd.headScreen, rd.legScreen, rd.hrpScreen = false, nil, nil, nil
        else
            local parts = rd.parts
            local hrp, head = parts.HumanoidRootPart, parts.Head
            local hasHrp, hasHead = isPartValid(hrp), isPartValid(head)
            local pivPos = rd.pivotPos
            if hasHrp or hasHead or pivPos then
                local rpos = hasHrp and partPos(hrp) or (hasHead and (partPos(head) - v3(0, 1.5, 0)) or pivPos)
                local hpos = hasHead and partPos(head) or (rpos + v3(0, 1.5, 0))
                local topW, botW = hpos + v3(0, 0.55, 0), rpos - v3(0, 3.0, 0)
                local rA = camCF:PointToObjectSpace(topW)
                local rB = camCF:PointToObjectSpace(botW)
                local lim = -0.25
                if rA.Z <= lim or rB.Z <= lim then
                    local wTop, wBot = topW, botW
                    if rA.Z > lim then
                        local denom = rB.Z - rA.Z
                        if abs(denom) > 1e-5 then
                            wTop = camCF:PointToWorldSpace(rA + (rB - rA) * ((lim - rA.Z) / denom))
                        end
                    elseif rB.Z > lim then
                        local denom = rA.Z - rB.Z
                        if abs(denom) > 1e-5 then
                            wBot = camCF:PointToWorldSpace(rB + (rA - rB) * ((lim - rB.Z) / denom))
                        end
                    end
                    local h3 = cam:WorldToViewportPoint(wTop)
                    local l3 = cam:WorldToViewportPoint(wBot)
                    local r3 = cam:WorldToViewportPoint(rpos)
                    rd.headScreen = v2(h3.X, h3.Y)
                    rd.legScreen  = v2(l3.X, l3.Y)
                    rd.hrpScreen  = (r3.Z > 0.25) and v2(r3.X, r3.Y) or rd.headScreen:Lerp(rd.legScreen, 0.5)
                    local minSX = min(rd.headScreen.X, rd.legScreen.X, rd.hrpScreen.X)
                    local maxSX = max(rd.headScreen.X, rd.legScreen.X, rd.hrpScreen.X)
                    local minSY = min(rd.headScreen.Y, rd.legScreen.Y, rd.hrpScreen.Y)
                    local maxSY = max(rd.headScreen.Y, rd.legScreen.Y, rd.hrpScreen.Y)
                    rd.onScreen = maxSX > -m and minSX < vp.X + m and maxSY > -m and minSY < vp.Y + m
                    if wantDot and rd.onScreen and hasHead then
                        local hd = cam:WorldToViewportPoint(hpos)
                        if hd.Z > 0.25 then
                            rd.headDotScreen = v2(hd.X, hd.Y)
                            local up = partCF(head).UpVector * (head.Size.Y / 2)
                            local a = cam:WorldToViewportPoint(hpos + up)
                            local b = cam:WorldToViewportPoint(hpos - up)
                            rd.headDotR = clamp(abs(a.Y - b.Y) / 2, 2, 24)
                        end
                    end
                    if dyn and rd.onScreen and rd.distance <= 700 then
                        rd.dynL, rd.dynR, rd.dynT, rd.dynB = dynamicBounds(cam, parts, rd.distance)
                    end
                else
                    rd.onScreen, rd.headScreen, rd.legScreen, rd.hrpScreen = false, nil, nil, nil
                end
            else
                rd.onScreen, rd.headScreen, rd.legScreen, rd.hrpScreen = false, nil, nil, nil
            end
        end
    end
end

local chamsCandidates = {}
local chamsAllowed = {}
local function sortChamsDist(a, b) return a.dist < b.dist end

local function updateChamsBudget()
    table.clear(chamsAllowed)
    local e = cfg().ESP
    if not (e.Enabled and e.Chams) then return end
    local n = 0
    for plr, rd in pairs(renderData) do
        if rd.inEsp then
            local d = playersData[plr]
            local char = d and d.parts and d.parts.Character
            if char and char.Parent then
                n += 1
                local slot = chamsCandidates[n]
                if not slot then
                    slot = { plr = plr, dist = math.huge }
                    chamsCandidates[n] = slot
                end
                slot.plr = plr
                slot.dist = rd.distance or math.huge
            end
        end
    end
    for i = n + 1, #chamsCandidates do
        chamsCandidates[i].dist = math.huge
    end
    if n > 1 then
        table.sort(chamsCandidates, sortChamsDist)
    end
    local lim = math.min(n, C.MAX_CHAMS)
    for i = 1, lim do
        chamsAllowed[chamsCandidates[i].plr] = true
    end
end

local function updateESP(dt)
    if isUnloaded then return end
    local espOn = cfg().ESP.Enabled
    local radarOn = cfg().Radar.Enabled
    local needPlayers = espOn or radarOn or cfg().Overlay.TargetHUD or cfg().Hitmarker.Enabled or cfg().Hitmarker.KillEffect or cfg().Vignette.KillFlash or cfg().LookingAlert.Enabled or cfg().FootstepRings.Enabled
    C.useRCF = C.HAS_RCF and cfg().ESP.SmoothCF

    if not needPlayers then
        ticks.esp, ticks.prioRd = false, nil
        for _, d in pairs(playersData) do
            if not d._allHidden then
                hideAll(d)
                d._allHidden, d._espHidden, d._radarHidden = true, true, true
            end
        end
        DamageFX.update()
        return
    end

    refreshModuleChars()

    if espOn ~= ticks.esp then
        ticks.esp, ticks.val = espOn, 0
    end

    local now = clock()
    local didVal = false
    if now - ticks.val >= C.VALIDATE_INTERVAL then
        ticks.val = now
        validatePlayers()
        didVal = true
    end

    if not espOn then
        for plr, d in pairs(playersData) do
            if not d._espHidden then
                hideESP(d)
                d._espHidden = true
            end
            local rd = renderData[plr]
            if radarOn and rd and rd.inRadar and d.drawings then
                d._allHidden = false
                RadarFX.drawDot(d.drawings, rd)
            elseif d.drawings and not d._radarHidden then
                ESPDraw.hideRadar(d.drawings)
                d._radarHidden = true
            end
        end
        DamageFX.update()
        return
    end

    projectPlayers()
    if didVal or (now - (ticks.chams or 0)) >= 0.15 then
        ticks.chams = now
        updateChamsBudget()
    end

    local doText = (now - ticks.txt >= C.TEXT_INTERVAL)
    if doText then ticks.txt = now end

    for plr, rd in pairs(renderData) do
        local d = playersData[plr]
        if d and rd and d.drawings then
            local dr = d.drawings
            if rd.inEsp then
                d._espHidden, d._allHidden = false, false
                ESPDraw.drawBox(dr, rd.parts, rd)
                ESPDraw.drawHealthBar(dr, rd.parts, rd, dt)
                ESPDraw.drawHeadDot(dr, rd.parts, rd)
                ESPDraw.drawLook(dr, rd.parts, rd)
                ESPDraw.drawTracer(dr, rd)
                ESPDraw.drawSkeleton(dr, rd.parts, rd)
                ESPDraw.drawText(dr, rd.parts, rd, doText)
                ESPDraw.drawArrow(dr, rd)
                ESPDraw.drawPriorityMarker(dr, rd.parts, rd)
                syncChams(plr, d, rd, chamsAllowed[plr] == true)
            elseif not d._espHidden then
                hideESP(d)
                d._espHidden = true
            end
            if rd.inRadar then
                d._radarHidden, d._allHidden = false, false
                RadarFX.drawDot(dr, rd)
            elseif not d._radarHidden then
                ESPDraw.hideRadar(dr)
                d._radarHidden = true
            end
        end
    end

    DamageFX.update()
end

return {
    update = updateESP,
    updateChamsBudget = updateChamsBudget,
    clearChams = function()
        table.clear(chamsCandidates)
        table.clear(chamsAllowed)
    end,
    isChamsAllowed = function(plr)
        return chamsAllowed[plr] == true
    end,
}
end)()

