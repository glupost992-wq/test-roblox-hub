local ESPDraw = (function()
local function ensure(d, key, n)
    local t = d[key]
    if not t then
        t = {}
        d[key] = t
    end
    for i = #t + 1, n do
        t[i] = newObj(key)
    end
    return t
end

local function hideKey(d, key)
    local t = d[key]
    if t then for _, o in pairs(t) do o.Visible = false end end
end

local BOX_KEYS = { "lines", "corners", "lines3dbg", "lines3d", "outline", "linesglow", "fill", "fillgrad", "fillbar", "fill3d" }
local HP2D_KEYS = { "hpbdr", "hpbg", "hptrail", "hpfill", "hpgloss", "hpticks" }
local HP3D_KEYS = { "hp3dbdr", "hp3dbg", "hp3dtrail", "hp3dfill", "hp3dgloss", "hp3dticks" }
local ARROW_KEYS = { "arrows", "arrowbg", "arrowtri", "arrowglow" }
local RADAR_KEYS = { "radarbg", "radar", "radarlook", "radarprio" }

local function hideList(d, list)
    for i = 1, #list do hideKey(d, list[i]) end
end

local function hideRadar(d) hideList(d, RADAR_KEYS) end

local function hideBox(d, rd)
    hideList(d, BOX_KEYS)
    rd.bL, rd.bR, rd.bT, rd.bB, rd.bH = nil, nil, nil, nil, nil
    rd.uiL, rd.uiR, rd.uiT, rd.uiB = nil, nil, nil, nil
    rd.hp3dBot, rd.hp3dTop, rd.name3dAnchor, rd.name3dStem, rd.is3DBox = nil, nil, nil, nil, nil
end

local function clipSegmentScreen(cam, wpA, wpB, zNear)
    zNear = zNear or 0.25
    local camCF = cam.CFrame
    local rA = camCF:PointToObjectSpace(wpA)
    local rB = camCF:PointToObjectSpace(wpB)
    local lim = -zNear
    if rA.Z > lim and rB.Z > lim then return nil, nil end
    local wA, wB = wpA, wpB
    if rA.Z > lim then
        local denom = rB.Z - rA.Z
        if abs(denom) < 1e-5 then return nil, nil end
        local t = (lim - rA.Z) / denom
        wA = camCF:PointToWorldSpace(rA + (rB - rA) * t)
    elseif rB.Z > lim then
        local denom = rA.Z - rB.Z
        if abs(denom) < 1e-5 then return nil, nil end
        local t = (lim - rB.Z) / denom
        wB = camCF:PointToWorldSpace(rB + (rA - rB) * t)
    end
    local sA = cam:WorldToViewportPoint(wA)
    local sB = cam:WorldToViewportPoint(wB)
    return v2(sA.X, sA.Y), v2(sB.X, sB.Y)
end

local EDGES_3D = { {1,2},{3,4},{1,3},{2,4},{5,6},{7,8},{5,7},{6,8},{1,5},{2,6},{3,7},{4,8} }
local box3DW = {}
local skelPts, skelPtsW, skelJointPts = {}, {}, {}
local SKEL_R15_KEYS = {
    "Head", "Torso", "HumanoidRootPart",
    "LeftArm", "RightArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand",
    "LeftLeg", "RightLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot",
}
local SKEL_R15_JOINTS = {
    "Head", "Torso", "LeftArm", "RightArm", "LeftLowerArm", "RightLowerArm", "LeftHand", "RightHand",
    "LeftLeg", "RightLeg", "LeftLowerLeg", "RightLowerLeg", "LeftFoot", "RightFoot",
}

local function segment(bt, i, l, t, r, b, len, pad)
    pad = pad or 0
    if bt == "2D" then
        if i == 1 then return l - pad, t, r + pad, t
        elseif i == 2 then return r, t - pad, r, b + pad
        elseif i == 3 then return r + pad, b, l - pad, b
        else return l, b + pad, l, t - pad end
    end
    if i == 1 then return l - pad, t, l + len, t
    elseif i == 2 then return l, t - pad, l, t + len
    elseif i == 3 then return r + pad, t, r - len, t
    elseif i == 4 then return r, t - pad, r, t + len
    elseif i == 5 then return l - pad, b, l + len, b
    elseif i == 6 then return l, b + pad, l, b - len
    elseif i == 7 then return r + pad, b, r - len, b
    else return r, b + pad, r, b - len end
end

local function drawBox(d, parts, rd)
    local e = cfg().ESP
    local cam = workspace.CurrentCamera
    if not cam or not rd.onScreen or not rd.headScreen or not rd.legScreen or not rd.hrpScreen then
        hideBox(d, rd)
        return
    end

    local vp = cam.ViewportSize
    local top, bottom, left, right
    if rd.dynL then
        top, bottom, left, right = rd.dynT, rd.dynB, rd.dynL, rd.dynR
    else
        local y1, y2 = rd.headScreen.Y, rd.legScreen.Y
        top, bottom = min(y1, y2), max(y1, y2)
    end
    local h = math.abs(bottom - top)
    if h ~= h then hideBox(d, rd) return end

    local w
    if rd.dynL then
        w = right - left
    else
        w = min(h * 0.58, vp.X * 0.85)
        local cx0 = clamp(rd.hrpScreen.X, -vp.X * 0.4, vp.X * 1.4)
        left, right = cx0 - w / 2, cx0 + w / 2
    end

    local lod = e.AdaptiveLOD
    if h < 6 then
        local cx, cy = rd.hrpScreen.X, rd.hrpScreen.Y
        h, w = 6, 6
        left, right, top, bottom = cx - 3, cx + 3, cy - 3, cy + 3
    end
    rd.bL, rd.bR, rd.bT, rd.bB, rd.bH = left, right, top, bottom, h
    rd.uiL = clamp(left, 10, vp.X - 24)
    rd.uiR = clamp(right, rd.uiL + 12, vp.X - 10)
    rd.uiT = clamp(top, 10, vp.Y - 40)
    rd.uiB = clamp(bottom, rd.uiT + 14, vp.Y - 12)
    rd.hp3dBot, rd.hp3dTop, rd.name3dAnchor, rd.name3dStem, rd.is3DBox = nil, nil, nil, nil, false

    local thick = e.BoxThickness + ((rd.priority and (not lod or h >= 26)) and 1 or 0)
    if lod then
        if h < 20 then thick = 1
        elseif h < 36 then thick = min(thick, 2) end
    end

    local col = boxColor(rd)
    local glowCol = col:Lerp(WHITE, 0.30)
    local alpha = rd.alpha
    local bt = e.BoxType
    if bt == "Bracket" then bt = "3D Corner" end
    if (bt == "3D" or bt == "3D Corner") and (not isPartValid(parts.HumanoidRootPart) or not isPartValid(parts.Head) or h < 12) then
        bt = "2D"
    elseif lod then
        if bt == "Corner" and h < 16 then bt = "2D"
        elseif (bt == "3D" or bt == "3D Corner") and h < 22 then bt = "2D" end
    end

    if bt == "2D" or bt == "Corner" then
        hideKey(d, "lines3d")
        hideKey(d, "lines3dbg")
        hideKey(d, "fill3d")

        if e.BoxFill and (not lod or h >= 6) then
            local F = ensure(d, "fill", 1)[1]
            GuiOcclude.setSquare(F, left, top, w, h, rgb(10, 12, 18):Lerp(col, 0.28), clamp(e.FillOpacity * 0.95, 0.04, 0.82) * alpha, true)

            if (not lod or h >= 18) and w >= 8 then
                local FG = ensure(d, "fillgrad", 1)[1]
                GuiOcclude.setSquare(FG, left, top, w, max(2, h * 0.44), col:Lerp(WHITE, 0.16), clamp(e.FillOpacity * 0.65, 0.03, 0.55) * alpha, true)

                if not lod or h >= 24 then
                    local FB = ensure(d, "fillbar", 1)[1]
                    GuiOcclude.setLineXY(FB, left + 1, top + 1, right - 1, top + 1, glowCol, 1.5, alpha * 0.78)
                else
                    hideKey(d, "fillbar")
                end
            else
                hideKey(d, "fillgrad") hideKey(d, "fillbar")
            end
        else
            hideKey(d, "fill") hideKey(d, "fillgrad") hideKey(d, "fillbar")
        end

        local main, other, n = "lines", "corners", 4
        if bt == "Corner" then main, other, n = "corners", "lines", 8 end
        hideKey(d, other)
        local len = clamp(min(w, h) * 0.28, 5, 20)

        if e.BoxGlow and (not lod or h >= 22) then
            local GL = ensure(d, "linesglow", n)
            for i = n + 1, #GL do GL[i].Visible = false end
            for i = 1, n do
                local x1, y1, x2, y2 = segment(bt, i, left, top, right, bottom, len, 0.5)
                GuiOcclude.setLineXY(GL[i], x1, y1, x2, y2, glowCol, thick + 4.5, alpha * 0.22)
            end
        else
            hideKey(d, "linesglow")
        end

        if e.Outline and (not lod or h >= 18) then
            local O = ensure(d, "outline", n)
            for i = n + 1, #O do O[i].Visible = false end
            for i = 1, n do
                local x1, y1, x2, y2 = segment(bt, i, left, top, right, bottom, len, 1)
                GuiOcclude.setLineXY(O[i], x1, y1, x2, y2, BLACK, thick + 2, alpha * 0.85)
            end
        else
            hideKey(d, "outline")
        end

        local L = ensure(d, main, n)
        for i = n + 1, #L do L[i].Visible = false end
        for i = 1, n do
            local x1, y1, x2, y2 = segment(bt, i, left, top, right, bottom, len, 0.5)
            GuiOcclude.setLineXY(L[i], x1, y1, x2, y2, col, thick, alpha)
        end
    else
        hideKey(d, "lines") hideKey(d, "corners") hideKey(d, "outline")
        hideKey(d, "fill") hideKey(d, "fillgrad") hideKey(d, "fillbar")

        local hrp, head = parts.HumanoidRootPart, parts.Head
        if not (isPartValid(hrp) and isPartValid(head)) then
            hideKey(d, "lines3d") hideKey(d, "lines3dbg") hideKey(d, "linesglow") hideKey(d, "fill3d") return
        end
        local size, cf = hrp.Size, partCF(hrp)
        local minX, maxX, minY, maxY, minZ, maxZ

        if e.BoxFit == "Dynamic" then
            minX, minY, minZ = math.huge, math.huge, math.huge
            maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge
            for i = 1, #DYN_NAMES do
                local p = parts[DYN_NAMES[i]]
                if isPartValid(p) then
                    local rel = cf:ToObjectSpace(partCF(p))
                    local ps = p.Size
                    local rx = rel.RightVector * (ps.X * 0.5)
                    local ry = rel.UpVector * (ps.Y * 0.5)
                    local rz = rel.LookVector * (ps.Z * 0.5)
                    local c = rel.Position
                    local ex = abs(rx.X) + abs(ry.X) + abs(rz.X)
                    local ey = abs(rx.Y) + abs(ry.Y) + abs(rz.Y)
                    local ez = abs(rx.Z) + abs(ry.Z) + abs(rz.Z)
                    if c.X - ex < minX then minX = c.X - ex end
                    if c.X + ex > maxX then maxX = c.X + ex end
                    if c.Y - ey < minY then minY = c.Y - ey end
                    if c.Y + ey > maxY then maxY = c.Y + ey end
                    if c.Z - ez < minZ then minZ = c.Z - ez end
                    if c.Z + ez > maxZ then maxZ = c.Z + ez end
                end
            end
        end

        if not minX or minX == math.huge then
            minX, maxX = -size.X * 0.92, size.X * 0.92
            minY, maxY = -size.Y * 1.48, size.Y * 0.5 + head.Size.Y * 0.95
            minZ, maxZ = -size.Z * 0.88, size.Z * 0.88
        end

        -- Build the 8 world-space cube corners
        -- 1:(minX,maxY,minZ) 2:(minX,maxY,maxZ) 3:(maxX,maxY,minZ) 4:(maxX,maxY,maxZ)
        -- 5:(minX,minY,minZ) 6:(minX,minY,maxZ) 7:(maxX,minY,minZ) 8:(maxX,minY,maxZ)
        local idx3 = 0
        for iy = 1, 2 do
            local cy = (iy == 1) and maxY or minY
            for ix = 1, 2 do
                local cx = (ix == 1) and minX or maxX
                for iz = 1, 2 do
                    idx3 += 1
                    local cz = (iz == 1) and minZ or maxZ
                    box3DW[idx3] = cf:PointToWorldSpace(v3(cx, cy, cz))
                end
            end
        end

        local useOut = e.Outline and (not lod or h >= 22)
        local useGlow = e.BoxGlow and (not lod or h >= 28)
        local n3 = (bt == "3D Corner") and 24 or 12
        local BG = useOut and ensure(d, "lines3dbg", n3) or nil
        if not useOut then
            hideKey(d, "lines3dbg")
        elseif #BG > n3 then
            for i = n3 + 1, #BG do BG[i].Visible = false end
        end
        local GL = useGlow and ensure(d, "linesglow", n3) or nil
        if not useGlow then
            hideKey(d, "linesglow")
        elseif #GL > n3 then
            for i = n3 + 1, #GL do GL[i].Visible = false end
        end
        local L = ensure(d, "lines3d", n3)
        if #L > n3 then
            for i = n3 + 1, #L do L[i].Visible = false end
        end

        local x3Min, y3Min, x3Max, y3Max = math.huge, math.huge, -math.huge, -math.huge
        local anyVis3D = false
        local function trackPt(pt)
            anyVis3D = true
            if pt.X < x3Min then x3Min = pt.X end
            if pt.X > x3Max then x3Max = pt.X end
            if pt.Y < y3Min then y3Min = pt.Y end
            if pt.Y > y3Max then y3Max = pt.Y end
        end

        if bt == "3D Corner" then
            local armX = (maxX - minX) * 0.27
            local armY = (maxY - minY) * 0.24
            local armZ = (maxZ - minZ) * 0.27
            local vX = cf:VectorToWorldSpace(v3(armX, 0, 0))
            local vY = cf:VectorToWorldSpace(v3(0, armY, 0))
            local vZ = cf:VectorToWorldSpace(v3(0, 0, armZ))
            local li = 0
            local cIdx = 0
            for iy = 1, 2 do
                local sy = (iy == 1) and -1 or 1
                local offY = vY * sy
                for ix = 1, 2 do
                    local sx = (ix == 1) and 1 or -1
                    local offX = vX * sx
                    for iz = 1, 2 do
                        cIdx += 1
                        local sz = (iz == 1) and 1 or -1
                        local wp = box3DW[cIdx]
                        local offs = { offX, offY, vZ * sz }
                        for k = 1, 3 do
                            li += 1
                            local a, b = clipSegmentScreen(cam, wp, wp + offs[k], 0.25)
                            if a and b then
                                trackPt(a); trackPt(b)
                                if GL then GuiOcclude.setLine(GL[li], a, b, glowCol, thick + 4.2, alpha * 0.22) end
                                if BG then GuiOcclude.setLine(BG[li], a, b, BLACK, thick + 2, alpha * 0.85) end
                                GuiOcclude.setLine(L[li], a, b, col, thick, alpha)
                            else
                                if GL then GL[li].Visible = false end
                                if BG then BG[li].Visible = false end
                                L[li].Visible = false
                            end
                        end
                    end
                end
            end
        else
            for i = 1, 12 do
                local ed = EDGES_3D[i]
                local a, b = clipSegmentScreen(cam, box3DW[ed[1]], box3DW[ed[2]], 0.25)
                if a and b then
                    trackPt(a); trackPt(b)
                    if GL then GuiOcclude.setLine(GL[i], a, b, glowCol, thick + 4.2, alpha * 0.22) end
                    if BG then GuiOcclude.setLine(BG[i], a, b, BLACK, thick + 2, alpha * 0.85) end
                    GuiOcclude.setLine(L[i], a, b, col, thick, alpha)
                else
                    if GL then GL[i].Visible = false end
                    if BG then BG[i].Visible = false end
                    L[i].Visible = false
                end
            end
        end

        -- Translucent 3D bottom-face floor plate when BoxFill is enabled
        if e.BoxFill and hasTriangle and anyVis3D and (not lod or h >= 18) then
            local camCF = cam.CFrame
            local f5, f6, f7, f8 = box3DW[5], box3DW[6], box3DW[7], box3DW[8]
            local zOk = camCF:PointToObjectSpace(f5).Z < -0.25
                and camCF:PointToObjectSpace(f6).Z < -0.25
                and camCF:PointToObjectSpace(f7).Z < -0.25
                and camCF:PointToObjectSpace(f8).Z < -0.25
            if zOk then
                local s5 = cam:WorldToViewportPoint(f5)
                local s6 = cam:WorldToViewportPoint(f6)
                local s7 = cam:WorldToViewportPoint(f7)
                local s8 = cam:WorldToViewportPoint(f8)
                local p5, p6, p7, p8 = v2(s5.X, s5.Y), v2(s6.X, s6.Y), v2(s7.X, s7.Y), v2(s8.X, s8.Y)
                local F3 = ensure(d, "fill3d", 2)
                local fCol = rgb(10, 14, 22):Lerp(col, 0.38)
                local fTr = clamp(e.FillOpacity * 0.85, 0.05, 0.62) * alpha
                GuiOcclude.setTriangle(F3[1], p5, p6, p8, fCol, fTr, true)
                GuiOcclude.setTriangle(F3[2], p5, p8, p7, fCol, fTr, true)
            else
                hideKey(d, "fill3d")
            end
        else
            hideKey(d, "fill3d")
        end

        -- Compute world-space 3D HP bar edge (camera-leftmost vertical cube edge) & 3D NamePlate anchor
        rd.is3DBox = true
        local camRight = cam.CFrame.RightVector
        local boxCenter = cf:PointToWorldSpace(v3((minX + maxX) * 0.5, (minY + maxY) * 0.5, (minZ + maxZ) * 0.5))
        local bestColScore, bestTop, bestBot = math.huge, nil, nil
        for colIdx = 1, 4 do
            local topW, botW = box3DW[colIdx], box3DW[colIdx + 4]
            local midW = (topW + botW) * 0.5
            local sc = camRight:Dot(midW - boxCenter)
            if sc < bestColScore then
                bestColScore, bestTop, bestBot = sc, topW, botW
            end
        end
        if bestTop and bestBot then
            local barOff = -camRight * clamp((maxX - minX) * 0.22, 0.28, 0.54)
            rd.hp3dBot = bestBot + barOff
            rd.hp3dTop = bestTop + barOff
        end

        local topMidW = cf:PointToWorldSpace(v3((minX + maxX) * 0.5, maxY, (minZ + maxZ) * 0.5))
        local stemTop, stemBot = clipSegmentScreen(cam, topMidW + v3(0, 0.44, 0), topMidW, 0.25)
        if stemTop and stemBot then
            rd.name3dAnchor = stemTop
            rd.name3dStem = stemBot
        end

        if anyVis3D then
            rd.bL, rd.bR, rd.bT, rd.bB = x3Min, x3Max, y3Min, y3Max
            rd.bH = max(4, y3Max - y3Min)
            rd.uiL = clamp(x3Min, 10, vp.X - 24)
            rd.uiR = clamp(x3Max, rd.uiL + 12, vp.X - 10)
            rd.uiT = clamp(y3Min, 10, vp.Y - 40)
            rd.uiB = clamp(y3Max, rd.uiT + 14, vp.Y - 12)
        end
    end
end

local function drawHealthBar(d, parts, rd, dt)
    local e = cfg().ESP
    local hp, maxHp, alive, hasHP = Module.getHealth(parts.Character, parts.humanoid)
    local h = rd.bH or 0
    if not e.HealthBar or not alive or hasHP == false or not rd.bL or (e.AdaptiveLOD and h < 6) then
        hideList(d, HP2D_KEYS)
        hideList(d, HP3D_KEYS)
        return
    end
    local targetP = clamp(hp / max(maxHp, 1), 0, 1)
    if rd._hpSmooth == nil then rd._hpSmooth = targetP end
    if rd._hpTrail == nil then rd._hpTrail = targetP end

    local step = clamp((dt or 0.016) * 14, 0, 1)
    rd._hpSmooth = rd._hpSmooth + (targetP - rd._hpSmooth) * step
    if abs(targetP - rd._hpSmooth) < 0.002 then rd._hpSmooth = targetP end

    if rd._hpTrail < rd._hpSmooth then
        rd._hpTrail = rd._hpSmooth
    else
        local trailStep = clamp((dt or 0.016) * 3.2, 0, 1)
        rd._hpTrail = rd._hpTrail + (rd._hpSmooth - rd._hpTrail) * trailStep
    end

    local hpCol = healthColor(rd._hpSmooth)
    if rd._hpSmooth <= 0.30 then
        hpCol = hpCol:Lerp(WHITE, (sin(clock() * 7.5) + 1) * 0.16)
    end
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or v2(1920, 1080)

    -- 3D Health Bar attached directly along the 3D box's camera-left edge
    local drew3D = false
    if rd.is3DBox and cam and rd.hp3dBot and rd.hp3dTop then
        local pBot, pTop = clipSegmentScreen(cam, rd.hp3dBot, rd.hp3dTop, 0.25)
        if pBot and pTop then
            local segVec = pTop - pBot
            local sLen = segVec.Magnitude
            local mid = (pBot + pTop) * 0.5
            if sLen >= 6 and mid.X >= -40 and mid.X <= vp.X + 40 and mid.Y >= -200 and mid.Y <= vp.Y + 200 then
                drew3D = true
                hideList(d, HP2D_KEYS)
                local dir = segVec / sLen
                local perp = v2(-dir.Y, dir.X)
                local barW = clamp(sLen * 0.042, 2.2, 4.8)
                local alpha = rd.alpha

                local BDR = ensure(d, "hp3dbdr", 1)[1]
                GuiOcclude.setLine(BDR, pBot - dir * 1.4, pTop + dir * 1.4, BLACK, barW + 2.6, alpha * 0.88)

                local BG = ensure(d, "hp3dbg", 1)[1]
                GuiOcclude.setLine(BG, pBot, pTop, rgb(14, 16, 23), barW, alpha * 0.88)

                if e.HealthTrail and rd._hpTrail > rd._hpSmooth + 0.005 then
                    local TR = ensure(d, "hp3dtrail", 1)[1]
                    GuiOcclude.setLine(TR, pBot, pBot:Lerp(pTop, rd._hpTrail), rgb(255, 115, 130):Lerp(WHITE, 0.42), barW, alpha * 0.88)
                else
                    hideKey(d, "hp3dtrail")
                end

                local pFillTop = pBot:Lerp(pTop, max(0.03, rd._hpSmooth))
                local F = ensure(d, "hp3dfill", 1)[1]
                GuiOcclude.setLine(F, pBot, pFillTop, hpCol, barW, alpha)

                if sLen >= 20 and rd._hpSmooth >= 0.05 then
                    local gOff = perp * (barW * 0.22)
                    local G = ensure(d, "hp3dgloss", 1)[1]
                    GuiOcclude.setLine(G, pBot + gOff, pFillTop + gOff, hpCol:Lerp(WHITE, 0.60), max(1, barW * 0.34), alpha * 0.68)
                else
                    hideKey(d, "hp3dgloss")
                end

                if sLen >= 38 then
                    local TK = ensure(d, "hp3dticks", 3)
                    local halfW = barW * 0.56
                    for ti = 1, 3 do
                        local tp = pBot:Lerp(pTop, ti * 0.25)
                        GuiOcclude.setLine(TK[ti], tp - perp * halfW, tp + perp * halfW, BLACK, 1, alpha * 0.55)
                    end
                else
                    hideKey(d, "hp3dticks")
                end
            end
        end
    end

    if drew3D then return end
    hideList(d, HP3D_KEYS)

    local thin = e.AdaptiveLOD and h < 28
    local barW = thin and 2 or 3
    local safeL = rd.uiL or rd.bL
    local safeT = clamp(rd.uiT or rd.bT, 8, vp.Y - 22)
    local safeB = clamp(rd.uiB or rd.bB, safeT + 14, vp.Y - 8)
    local x = clamp(floor(safeL - barW - 5 + 0.5), 4, vp.X - barW - 6)
    local top = floor(safeT + 0.5)
    local bottom = floor(safeB + 0.5)
    local barH = max(2, bottom - top)

    if not thin then
        local BDR = ensure(d, "hpbdr", 1)[1]
        GuiOcclude.setSquare(BDR, x - 1, top - 1, barW + 2, barH + 2, BLACK, rd.alpha * 0.88, true)
    else
        hideKey(d, "hpbdr")
    end

    local BG = ensure(d, "hpbg", 1)[1]
    GuiOcclude.setSquare(BG, x, top, barW, barH, rgb(14, 16, 23), rd.alpha * 0.86, true)

    if e.HealthTrail and rd._hpTrail > rd._hpSmooth + 0.005 then
        local trH = max(1, floor(barH * rd._hpTrail + 0.5))
        local TR = ensure(d, "hptrail", 1)[1]
        GuiOcclude.setSquare(TR, x, bottom - trH, barW, trH, rgb(255, 115, 130):Lerp(WHITE, 0.42), rd.alpha * 0.88, true)
    else
        hideKey(d, "hptrail")
    end

    local fillH = max(1, floor(barH * rd._hpSmooth + 0.5))
    local fillTop = bottom - fillH
    local F = ensure(d, "hpfill", 1)[1]
    GuiOcclude.setSquare(F, x, fillTop, barW, fillH, hpCol, rd.alpha, true)

    if not thin and fillH >= 8 then
        local G = ensure(d, "hpgloss", 1)[1]
        GuiOcclude.setLineXY(G, x + 0.5, fillTop, x + 0.5, bottom, hpCol:Lerp(WHITE, 0.58), 1, rd.alpha * 0.65)
    else
        hideKey(d, "hpgloss")
    end

    if not thin and barH >= 38 then
        local TK = ensure(d, "hpticks", 3)
        for ti = 1, 3 do
            local ty = floor(top + barH * (ti * 0.25) + 0.5)
            GuiOcclude.setLineXY(TK[ti], x, ty, x + barW, ty, BLACK, 1, rd.alpha * 0.52)
        end
    else
        hideKey(d, "hpticks")
    end
end

local function drawHeadDot(d, parts, rd)
    local e = cfg().ESP
    if not e.HeadDot or not rd.headDotScreen or not rd.headDotR or (e.AdaptiveLOD and (rd.bH or 0) < 8) then
        hideKey(d, "headdot") hideKey(d, "headdotring") hideKey(d, "headdotcross")
        return
    end
    local col = boxColor(rd)
    local c = ensure(d, "headdot", 1)[1]
    GuiOcclude.setCircle(c, rd.headDotScreen, rd.headDotR, 20, e.HeadDotFilled, col, rd.alpha, 1.5)
    if rd.priority then
        local r = ensure(d, "headdotring", 1)[1]
        local pulse = 1 + sin(clock() * 6.5) * 0.22
        GuiOcclude.setCircle(r, rd.headDotScreen, rd.headDotR * (1.85 * pulse), 20, false, WHITE:Lerp(col, 0.35), rd.alpha * 0.88, 1.4)
        local cr = ensure(d, "headdotcross", 4)
        local rIn, rOut = rd.headDotR * 1.15, rd.headDotR * 2.15 + 2
        local cp = rd.headDotScreen
        local cCol = WHITE:Lerp(col, 0.25)
        GuiOcclude.setLine(cr[1], cp - v2(rOut, 0), cp - v2(rIn, 0), cCol, 1.3, rd.alpha * 0.9)
        GuiOcclude.setLine(cr[2], cp + v2(rIn, 0), cp + v2(rOut, 0), cCol, 1.3, rd.alpha * 0.9)
        GuiOcclude.setLine(cr[3], cp - v2(0, rOut), cp - v2(0, rIn), cCol, 1.3, rd.alpha * 0.9)
        GuiOcclude.setLine(cr[4], cp + v2(0, rIn), cp + v2(0, rOut), cCol, 1.3, rd.alpha * 0.9)
    elseif not e.AdaptiveLOD or (rd.bH or 0) >= 24 then
        local r = ensure(d, "headdotring", 1)[1]
        GuiOcclude.setCircle(r, rd.headDotScreen, rd.headDotR + 1.8, 20, false, e.BoxGlow and col:Lerp(WHITE, 0.45) or BLACK, rd.alpha * (e.BoxGlow and 0.45 or 0.72), 1.1)
        hideKey(d, "headdotcross")
    else
        hideKey(d, "headdotring") hideKey(d, "headdotcross")
    end
end

local function drawLook(d, parts, rd)
    local e = cfg().ESP
    local head = parts.Head
    if not e.LookLine or not rd.onScreen or not isPartValid(head) or (e.AdaptiveLOD and (rd.bH or 0) < 10) then
        hideKey(d, "lookglow") hideKey(d, "look") hideKey(d, "lookdot") hideKey(d, "lookring")
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then
        hideKey(d, "lookglow") hideKey(d, "look") hideKey(d, "lookdot") hideKey(d, "lookring")
        return
    end
    local p1 = partPos(head)
    local lookVec = partCF(head).LookVector
    local dir = lookVec * e.LookLength
    local p2 = p1 + dir

    if e.LookRaycast then
        tclear(visIgnore)
        visIgnore[1] = parts.Character
        visIgnore[2] = cam
        visParams.FilterDescendantsInstances = visIgnore
        local res = rawRay(p1, dir, visParams)
        if res then p2 = res.Position end
    end

    local pA, pB = clipSegmentScreen(cam, p1, p2, 0.25)
    if not pA or not pB then hideKey(d, "lookglow") hideKey(d, "look") hideKey(d, "lookdot") hideKey(d, "lookring") return end

    local toMe = cameraPos - p1
    local lookingAtMe = toMe.Magnitude > 0.5 and lookVec:Dot(toMe.Unit) >= 0.94
    local col = lookingAtMe and (e.Colors.LookAlert or C.HP_RED) or e.Colors.Look

    if e.BoxGlow and (not e.AdaptiveLOD or (rd.bH or 0) >= 24) then
        local LG = ensure(d, "lookglow", 1)[1]
        GuiOcclude.setLine(LG, pA, pB, col:Lerp(WHITE, 0.28), lookingAtMe and 5 or 4, rd.alpha * 0.24)
    else
        hideKey(d, "lookglow")
    end

    local L = ensure(d, "look", 1)[1]
    GuiOcclude.setLine(L, pA, pB, col, lookingAtMe and 2.1 or 1.5, rd.alpha * 0.94)

    local dot = ensure(d, "lookdot", 1)[1]
    local dotR = lookingAtMe and (3.6 + sin(clock() * 8) * 0.65) or 2.6
    GuiOcclude.setCircle(dot, pB, dotR, 12, true, WHITE:Lerp(col, 0.45), rd.alpha)

    if lookingAtMe or e.BoxGlow then
        local lr = ensure(d, "lookring", 1)[1]
        GuiOcclude.setCircle(lr, pB, dotR + 2.4, 14, false, col, rd.alpha * (lookingAtMe and 0.85 or 0.48), 1.1)
    else
        hideKey(d, "lookring")
    end
end

local SKEL = {
    R15 = {
        { "Head", "Torso" }, { "Torso", "HumanoidRootPart" },
        { "Torso", "LeftArm" }, { "Torso", "RightArm" },
        { "LeftArm", "LeftLowerArm" }, { "RightArm", "RightLowerArm" },
        { "LeftLowerArm", "LeftHand" }, { "RightLowerArm", "RightHand" },
        { "Torso", "LeftLeg" }, { "Torso", "RightLeg" },
        { "LeftLeg", "LeftLowerLeg" }, { "RightLeg", "RightLowerLeg" },
        { "LeftLowerLeg", "LeftFoot" }, { "RightLowerLeg", "RightFoot" },
    },
}

local function worldSkel(p, oy)
    if not isPartValid(p) then return nil end
    return oy and partCF(p):PointToWorldSpace(v3(0, p.Size.Y * oy, 0)) or partPos(p)
end

local function projSkel(cam, p, oy)
    local pos = worldSkel(p, oy)
    if not pos then return nil end
    local rel = cam.CFrame:PointToObjectSpace(pos)
    if rel.Z > -0.25 then return nil end
    local s = cam:WorldToViewportPoint(pos)
    return v2(s.X, s.Y)
end

local function drawSkeleton(d, parts, rd)
    local e = cfg().ESP
    local h = rd.bH or 0
    if not e.Skeleton or not rd.onScreen or (e.AdaptiveLOD and h < 12) then
        hideKey(d, "skeletonglow") hideKey(d, "skeleton") hideKey(d, "skeletonbg") hideKey(d, "skeljoints")
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then hideKey(d, "skeletonglow") hideKey(d, "skeleton") hideKey(d, "skeletonbg") hideKey(d, "skeljoints") return end

    local ch = parts.Character
    if not parts.LowerTorso and ch and ch.Parent and (not parts.Torso or not parts.LeftArm or not parts.RightArm or not parts.LeftLeg or not parts.RightLeg) then
        local now = clock()
        if now - (parts._r6At or 0) > 0.75 then
            parts._r6At = now
            parts.Head = parts.Head or ch:FindFirstChild("Head")
            parts.Torso = parts.Torso or pick(ch, "Torso", "UpperTorso")
            parts.LowerTorso = parts.LowerTorso or ch:FindFirstChild("LowerTorso")
            parts.LeftArm = parts.LeftArm or pick(ch, "Left Arm", "LeftArm", "LeftUpperArm")
            parts.RightArm = parts.RightArm or pick(ch, "Right Arm", "RightArm", "RightUpperArm")
            parts.LeftLeg = parts.LeftLeg or pick(ch, "Left Leg", "LeftLeg", "LeftUpperLeg")
            parts.RightLeg = parts.RightLeg or pick(ch, "Right Leg", "RightLeg", "RightUpperLeg")
        end
    end

    local isR15 = parts.LowerTorso ~= nil or parts.LeftLowerArm ~= nil or parts.RightLowerArm ~= nil
    local set = SKEL.R15
    local n = isR15 and #set or 10
    local col = rd.priority and e.Colors.Priority or (e.Rainbow and rainbow or e.Colors.Skeleton)
    local glowCol = col:Lerp(WHITE, 0.25)
    local skThick = (e.AdaptiveLOD and h < 45) and 1 or e.SkeletonThickness
    local useOut = e.SkeletonOutline and (not e.AdaptiveLOD or h >= 30)
    local useGlow = e.BoxGlow and (not e.AdaptiveLOD or h >= 34)
    local useJoints = e.SkeletonJoints and (not e.AdaptiveLOD or h >= 30)
    local alpha = rd.alpha

    local S = ensure(d, "skeleton", n)
    for i = n + 1, #S do S[i].Visible = false end
    local SB = useOut and ensure(d, "skeletonbg", n) or nil
    if SB then
        for i = n + 1, #SB do SB[i].Visible = false end
    else
        hideKey(d, "skeletonbg")
    end
    local SG = useGlow and ensure(d, "skeletonglow", n) or nil
    if SG then
        for i = n + 1, #SG do SG[i].Visible = false end
    else
        hideKey(d, "skeletonglow")
    end

    local function drawSegW(idx, wA, wB)
        local line, bg, gl = S[idx], SB and SB[idx] or nil, SG and SG[idx] or nil
        local a, b
        if wA and wB then
            a, b = clipSegmentScreen(cam, wA, wB, 0.25)
        end
        if a and b then
            if gl then GuiOcclude.setLine(gl, a, b, glowCol, skThick + 3.5, alpha * 0.22) end
            if bg then GuiOcclude.setLine(bg, a, b, BLACK, skThick + 2, alpha * 0.72) end
            GuiOcclude.setLine(line, a, b, col, skThick, alpha)
        else
            if gl then gl.Visible = false end
            if bg then bg.Visible = false end
            line.Visible = false
        end
    end

    local jn = 0
    if isR15 then
        for i = 1, #SKEL_R15_KEYS do
            local k = SKEL_R15_KEYS[i]
            skelPtsW[k] = worldSkel(parts[k])
        end
        for i = 1, n do
            local pair = set[i]
            drawSegW(i, skelPtsW[pair[1]], skelPtsW[pair[2]])
        end
        if useJoints then
            for i = 1, #SKEL_R15_JOINTS do
                local k = SKEL_R15_JOINTS[i]
                if not (k == "Head" and e.HeadDot) then
                    local pt = projSkel(cam, parts[k])
                    if pt then
                        jn += 1
                        skelJointPts[jn] = pt
                    end
                end
            end
        end
    else
        local torsoP = isPartValid(parts.Torso) and parts.Torso or parts.HumanoidRootPart
        local wHead = worldSkel(parts.Head)
        local wNeck = worldSkel(torsoP, 0.34)
        local wPelvis = worldSkel(torsoP, -0.44)
        local wLSh, wLHd = worldSkel(parts.LeftArm, 0.28), worldSkel(parts.LeftArm, -0.46)
        local wRSh, wRHd = worldSkel(parts.RightArm, 0.28), worldSkel(parts.RightArm, -0.46)
        local wLHp, wLFt = worldSkel(parts.LeftLeg, 0.44), worldSkel(parts.LeftLeg, -0.46)
        local wRHp, wRFt = worldSkel(parts.RightLeg, 0.44), worldSkel(parts.RightLeg, -0.46)
        drawSegW(1, wHead, wNeck)
        drawSegW(2, wNeck, wPelvis)
        drawSegW(3, wNeck, wLSh)
        drawSegW(4, wLSh, wLHd)
        drawSegW(5, wNeck, wRSh)
        drawSegW(6, wRSh, wRHd)
        drawSegW(7, wPelvis, wLHp)
        drawSegW(8, wLHp, wLFt)
        drawSegW(9, wPelvis, wRHp)
        drawSegW(10, wRHp, wRFt)
        if useJoints then
            local wPts = { wHead, wNeck, wPelvis, wLSh, wRSh, wLHd, wRHd, wLHp, wRHp, wLFt, wRFt }
            local startI = e.HeadDot and 2 or 1
            for i = startI, #wPts do
                local wp = wPts[i]
                if wp and cam.CFrame:PointToObjectSpace(wp).Z < -0.25 then
                    local sp = cam:WorldToViewportPoint(wp)
                    jn += 1
                    skelJointPts[jn] = v2(sp.X, sp.Y)
                end
            end
        end
    end

    if useJoints and jn > 0 then
        local J = ensure(d, "skeljoints", jn)
        local jr = clamp(skThick * 1.15, 1.8, 3.2)
        local jCol = WHITE:Lerp(col, 0.38)
        for i = jn + 1, #J do J[i].Visible = false end
        for i = 1, jn do
            GuiOcclude.setCircle(J[i], skelJointPts[i], jr, 10, true, jCol, alpha * 0.92)
        end
    else
        hideKey(d, "skeljoints")
    end
end

local function showEspText(T, key, sz, text, color, y, font, alpha, outline, cx)
    local t = T[key]
    if not t then
        t = newObj("texts")
        t.Center, t.OutlineColor = true, BLACK
        T[key] = t
    end
    return GuiOcclude.setText(t, v2(cx, floor(y + 0.5)), text, sz, font, color, alpha, outline, true)
end

local function utf8Count(s)
    return select(2, s:gsub("[^\128-\191]", ""))
end

local function drawText(d, parts, rd, doText)
    local e = cfg().ESP
    local hp, maxHp, alive, hasHP = Module.getHealth(parts.Character, parts.humanoid)
    if not rd.onScreen or (not alive and not rd.pivotPos) or not rd.bL then
        hideKey(d, "texts") hideKey(d, "namebg") hideKey(d, "namebar") hideKey(d, "namepin") hideKey(d, "namepindot")
        hideKey(d, "toolbg") hideKey(d, "toolbar")
        return
    end

    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or v2(1920, 1080)
    d.texts = d.texts or {}
    local T = d.texts
    local col = boxColor(rd)
    local h = rd.bH or 0
    local lod = e.AdaptiveLOD

    local size = e.TextSize
    if lod then
        if h < 18 then size = max(12, size - 1) end
    end
    local subSize = max(12, size - 1)
    local font = C.FONTS[e.FontName] or 0
    local alpha = rd.alpha

    if doText or not rd._txtReady then
        rd._txtReady = true
        if e.ShowName then
            local prefix = (rd.whitelisted and e.ShowFriendESP ~= false) and "★ " or (rd.priority and "◆ " or "")
            local name = prefix .. Module.getName(parts._player, parts.Character)
            if Module.PlayerTag and typeof(parts._player) == "Instance" and parts._player:IsA("Player") then
                local okT, tag = pcall(Module.PlayerTag, parts._player)
                if okT and tag then name = name .. " " .. tostring(tag) end
            end
            if e.ShowThreatScore then
                name = string.format("%s (%d%%)", name,
                    max(0, floor(threatScore(parts._player, parts, playersData[parts._player]) * 100)))
            end
            if rd._nameStr ~= name then
                rd._nameStr = name
                rd._nameChars = utf8Count(name)
                rd._nameMeasW = nil
            end
        else
            rd._nameStr = nil
        end

        if e.ShowHealth and hasHP ~= false then
            local p = clamp(hp / max(maxHp, 1), 0, 1)
            local hpTxt = healthText(e.HealthFormat, hp, maxHp)
            if parts.Character and parts.Character:FindFirstChildOfClass("ForceField") then
                hpTxt = hpTxt .. " [FF]"
            end
            rd._hpStr = hpTxt
            rd._hpCol = healthColor(p)
        else
            rd._hpStr = nil
        end

        rd._distStr = e.ShowDistance and string.format("%d st", floor(rd.distance)) or nil

        if e.ShowTool then
            local ch = parts.Character
            local toolName = nil
            if ch then
                local tool = ch:FindFirstChildOfClass("Tool")
                if tool then
                    toolName = tool.Name
                else
                    local attr = ch:GetAttribute("EquippedWeapon") or ch:GetAttribute("Weapon") or ch:GetAttribute("Equipped") or ch:GetAttribute("Tool")
                    if type(attr) == "string" and attr ~= "" then
                        toolName = attr
                    else
                        for _, vn in ipairs({ "Weapon", "Equipped", "CurrentWeapon", "Tool" }) do
                            local vo = ch:FindFirstChild(vn)
                            if vo and vo:IsA("StringValue") and vo.Value ~= "" then
                                toolName = vo.Value
                                break
                            end
                        end
                        if not toolName then
                            for _, m in ipairs(ch:GetChildren()) do
                                if m:IsA("Model") and m.Name ~= "Body" and m.Name ~= "Clothing" and m.Name ~= "Rig" and m.Name ~= "Appearance" then
                                    if m:FindFirstChild("Handle") or m:FindFirstChild("Barrel") or m:FindFirstChild("Muzzle") or m:FindFirstChild("Grip") then
                                        toolName = m.Name
                                        break
                                    end
                                end
                            end
                        end
                    end
                end
            end
            local tStr = toolName and ("[" .. toolName .. "]") or nil
            if rd._toolStr ~= tStr then
                rd._toolStr = tStr
                rd._toolChars = tStr and utf8Count(tStr) or nil
                rd._toolMeasW = nil
            end
        else
            rd._toolStr = nil
        end
    end

    local showHP = rd._hpStr and (not lod or h >= 8)
    local showDist = rd._distStr and (not lod or h >= 6 or not rd._nameStr)
    local showTool = rd._toolStr and (not lod or h >= 16)
    local outline = e.TextOutline
    local usePlate = e.NamePlate and (not lod or h >= 12)

    local safeL, safeR = rd.uiL or rd.bL, rd.uiR or rd.bR
    local safeT, safeB = rd.uiT or rd.bT, rd.uiB or rd.bB
    local rawCX = (rd.is3DBox and rd.name3dAnchor) and rd.name3dAnchor.X or ((safeL + safeR) * 0.5)
    local cx = clamp(floor(rawCX + 0.5), 42, vp.X - 42)
    local rawYT = (rd.is3DBox and rd.name3dAnchor)
        and (rd.name3dAnchor.Y - size - (usePlate and 6 or 3) - e.NameYOffset)
        or (safeT - size - (usePlate and 8 or 5) - e.NameYOffset)
    local yt = clamp(rawYT, 8, vp.Y - 42)

    if rd._nameStr then
        if usePlate then
            if rd._npSz ~= size or rd._npFont ~= font then
                rd._npSz, rd._npFont = size, font
                rd._nameMeasW, rd._toolMeasW = nil, nil
            end
            if not rd._nameMeasW and T.name then
                local okB, bx = pcall(function() return T.name.TextBounds.X end)
                if okB and type(bx) == "number" and bx > 4 then
                    rd._nameMeasW = floor(bx + 14 + 0.5)
                end
            end
            local nw = rd._nameMeasW or max(36, floor((rd._nameChars or 4) * size * 0.56 + 14 + 0.5))
            local px = clamp(floor(cx - nw / 2 + 0.5), 6, max(6, vp.X - nw - 6))
            local py = floor(yt - 2 + 0.5)
            local NBG = ensure(d, "namebg", 1)[1]
            local plateVis = GuiOcclude.setSquare(NBG, px, py, nw, size + 5, rgb(12, 15, 23), alpha * 0.80, true)
            if plateVis then
                local nameShown = showEspText(T, "name", size, rd._nameStr, WHITE:Lerp(col, 0.22), yt, font, alpha, outline, cx)
                if nameShown then
                    local NBAR = ensure(d, "namebar", 1)[1]
                    GuiOcclude.setLineXY(NBAR, px + 1, py + size + 5, px + nw - 1, py + size + 5, col:Lerp(WHITE, 0.28), 1.8, alpha * 0.96)
                else
                    NBG.Visible = false
                    hideKey(d, "namebar")
                end
            else
                if T.name then T.name.Visible = false end
                hideKey(d, "namebar")
            end
        else
            showEspText(T, "name", size, rd._nameStr, col, yt, font, alpha, outline, cx)
            hideKey(d, "namebg") hideKey(d, "namebar")
        end

        -- 3D Callout connector pin from 3D box top-center to floating NamePlate
        if rd.is3DBox and rd.name3dStem and (not lod or h >= 28) then
            local stemP = rd.name3dStem
            local topY = usePlate and (floor(yt - 2 + 0.5) + size + 5) or (yt + size)
            if stemP.Y > topY + 1 and stemP.Y <= vp.Y - 12 and (stemP.Y - topY) <= 95 and abs(stemP.X - cx) <= 120 then
                local NP = ensure(d, "namepin", 1)[1]
                GuiOcclude.setLine(NP, v2(cx, topY), stemP, col:Lerp(WHITE, 0.35), 1.2, alpha * 0.72)
                local ND = ensure(d, "namepindot", 1)[1]
                GuiOcclude.setCircle(ND, stemP, 2.4, 10, true, WHITE:Lerp(col, 0.35), alpha * 0.9)
            else
                hideKey(d, "namepin") hideKey(d, "namepindot")
            end
        else
            hideKey(d, "namepin") hideKey(d, "namepindot")
        end
    else
        if T.name then T.name.Visible = false end
        hideKey(d, "namebg") hideKey(d, "namebar") hideKey(d, "namepin") hideKey(d, "namepindot")
    end

    local subCount = (showHP and 1 or 0) + (showDist and 1 or 0) + (showTool and 1 or 0)
    local maxYB = vp.Y - max(18, subCount * (subSize + 3) + 6)
    local yb = clamp(safeB + 4, yt + size + 8, max(yt + size + 8, maxYB))
    if showHP then
        showEspText(T, "hp", subSize, rd._hpStr, rd._hpCol, yb, font, alpha, outline, cx)
        yb += subSize + 2
    elseif T.hp then T.hp.Visible = false end

    if showDist then
        showEspText(T, "dist", subSize, rd._distStr, C.GRAY, yb, font, alpha, outline, cx)
        yb += subSize + 2
    elseif T.dist then T.dist.Visible = false end

    if showTool then
        local useToolPlate = usePlate and (not lod or h >= 28)
        if useToolPlate then
            yb += 2
            if not rd._toolMeasW and T.tool then
                local okB, bx = pcall(function() return T.tool.TextBounds.X end)
                if okB and type(bx) == "number" and bx > 4 then
                    rd._toolMeasW = floor(bx + 12 + 0.5)
                end
            end
            local tw = rd._toolMeasW or max(32, floor((rd._toolChars or 4) * subSize * 0.54 + 12 + 0.5))
            local tx = clamp(floor(cx - tw / 2 + 0.5), 6, max(6, vp.X - tw - 6))
            local ty = floor(yb - 1 + 0.5)
            local TBG = ensure(d, "toolbg", 1)[1]
            local toolPlateVis = GuiOcclude.setSquare(TBG, tx, ty, tw, subSize + 3, rgb(12, 15, 22), alpha * 0.72, true)
            if toolPlateVis then
                local toolShown = showEspText(T, "tool", subSize, rd._toolStr, C.TOOL_COLOR, yb, font, alpha, outline, cx)
                if toolShown then
                    local TBAR = ensure(d, "toolbar", 1)[1]
                    GuiOcclude.setLineXY(TBAR, tx + 1, ty + subSize + 3, tx + tw - 1, ty + subSize + 3, C.TOOL_COLOR, 1.2, alpha * 0.85)
                else
                    TBG.Visible = false
                    hideKey(d, "toolbar")
                end
            else
                if T.tool then T.tool.Visible = false end
                hideKey(d, "toolbar")
            end
        else
            showEspText(T, "tool", subSize, rd._toolStr, C.TOOL_COLOR, yb, font, alpha, outline, cx)
            hideKey(d, "toolbg") hideKey(d, "toolbar")
        end
    else
        if T.tool then T.tool.Visible = false end
        hideKey(d, "toolbg") hideKey(d, "toolbar")
    end
end

local function drawTracer(d, rd)
    local e = cfg().ESP
    if not e.ShowTracer or not rd.onScreen or not rd.hrpScreen then
        hideKey(d, "tracerglow") hideKey(d, "tracer") hideKey(d, "tracerbg") hideKey(d, "tracerdot") hideKey(d, "tracerring") return
    end
    local cam = workspace.CurrentCamera
    if not cam then
        hideKey(d, "tracerglow") hideKey(d, "tracer") hideKey(d, "tracerbg") hideKey(d, "tracerdot") hideKey(d, "tracerring") return
    end
    local vp = cam.ViewportSize
    local from
    if e.TracerOrigin == "Mouse" then from = UIS:GetMouseLocation()
    elseif e.TracerOrigin == "Center" then from = v2(vp.X / 2, vp.Y / 2)
    elseif e.TracerOrigin == "Top" then from = v2(vp.X / 2, 0)
    else from = v2(vp.X / 2, vp.Y) end
    local to = v2(clamp(rd.hrpScreen.X, 4, vp.X - 4), clamp(rd.bB or (rd.legScreen and rd.legScreen.Y) or rd.hrpScreen.Y, 4, vp.Y - 4))
    local normDist = e.UnlimitedDistance and 50000 or max(e.MaxDistance, 1)
    local a = (e.TracerFade and not e.UnlimitedDistance) and clamp(1 - rd.distance / max(normDist * 0.6, 1), 0.25, 0.9) or rd.alpha
    local col = rd.priority and e.Colors.Priority or (e.Rainbow and rainbow or e.Colors.Tracer)

    if e.BoxGlow then
        local G = ensure(d, "tracerglow", 1)[1]
        GuiOcclude.setLine(G, from, to, col:Lerp(WHITE, 0.25), e.TracerThickness + 4, a * 0.20)
    else
        hideKey(d, "tracerglow")
    end

    if e.TracerOutline then
        local B = ensure(d, "tracerbg", 1)[1]
        GuiOcclude.setLine(B, from, to, BLACK, e.TracerThickness + 2, a * 0.78)
    else
        hideKey(d, "tracerbg")
    end

    local T = ensure(d, "tracer", 1)[1]
    GuiOcclude.setLine(T, from, to, col, e.TracerThickness, a)

    if not e.AdaptiveLOD or (rd.bH or 0) >= 18 then
        local dr = clamp(e.TracerThickness + 1.5, 2.5, 4.2)
        local TD = ensure(d, "tracerdot", 1)[1]
        GuiOcclude.setCircle(TD, to, dr, 12, true, WHITE:Lerp(col, 0.35), a)
        local TR = ensure(d, "tracerring", 1)[1]
        GuiOcclude.setCircle(TR, to, dr + 2.4, 14, false, col, a * 0.55, 1.1)
    else
        hideKey(d, "tracerdot") hideKey(d, "tracerring")
    end
end

local function drawArrow(d, rd)
    local e = cfg().ESP
    local hrp = rd.parts and rd.parts.HumanoidRootPart
    local arrowPos = isPartValid(hrp) and partPos(hrp) or rd.pivotPos
    if not e.OffscreenArrows or rd.onScreen or not arrowPos then
        hideList(d, ARROW_KEYS) return
    end
    local delta = arrowPos - cameraPos
    if delta.Magnitude < 0.01 then hideList(d, ARROW_KEYS) return end
    local dir3 = delta.Unit
    local dir2 = v2(cameraCF.RightVector:Dot(dir3), -cameraCF.UpVector:Dot(dir3))
    if dir2.Magnitude < 0.001 then hideList(d, ARROW_KEYS) return end
    local dir = dir2.Unit

    local cam = workspace.CurrentCamera
    if not cam then hideList(d, ARROW_KEYS) return end
    local vp = cam.ViewportSize
    local base = vp / 2 + dir * (min(vp.X, vp.Y) * 0.4)
    base = v2(clamp(base.X, e.ArrowSize + 6, vp.X - e.ArrowSize - 6),
              clamp(base.Y, e.ArrowSize + 6, vp.Y - e.ArrowSize - 6))

    local pulse = rd.priority and (1 + sin(clock() * 6.5) * 0.14) or 1
    local len = e.ArrowSize * pulse
    local tip, back = base + dir * (len * 0.68), base - dir * (len * 0.48)
    local notch = base - dir * (len * 0.22)
    local perp = v2(-dir.Y, dir.X) * (len * 0.50)
    local col = rd.priority and e.Colors.Priority or (e.Rainbow and rainbow or e.Colors.Arrow)

    if hasTriangle then
        hideKey(d, "arrows")
        local bg = ensure(d, "arrowbg", 2)
        local bPerp = v2(-dir.Y, dir.X) * (len * 0.50 + 2.6)
        local bTip, bBack, bNotch = tip + dir * 2.8, back - dir * 1.8, notch - dir * 1.5
        GuiOcclude.setTriangle(bg[1], bTip, bBack + bPerp, bNotch, BLACK, rd.alpha * 0.85, true)
        GuiOcclude.setTriangle(bg[2], bTip, bNotch, bBack - bPerp, BLACK, rd.alpha * 0.85, true)

        local tri = ensure(d, "arrowtri", 2)
        GuiOcclude.setTriangle(tri[1], tip, back + perp, notch, col, rd.alpha, true)
        GuiOcclude.setTriangle(tri[2], tip, notch, back - perp, col:Lerp(WHITE, 0.16), rd.alpha, true)

        local gl = ensure(d, "arrowglow", 2)
        local glCol = WHITE:Lerp(col, 0.35)
        GuiOcclude.setLine(gl[1], tip, back + perp, glCol, 1.5, rd.alpha * 0.92)
        GuiOcclude.setLine(gl[2], tip, back - perp, glCol, 1.5, rd.alpha * 0.92)
    else
        hideKey(d, "arrowglow")
        local A = ensure(d, "arrows", 4)
        GuiOcclude.setLine(A[1], tip, back + perp, col, 2, rd.alpha)
        GuiOcclude.setLine(A[2], tip, back - perp, col, 2, rd.alpha)
        GuiOcclude.setLine(A[3], back + perp, notch, col, 2, rd.alpha)
        GuiOcclude.setLine(A[4], back - perp, notch, col, 2, rd.alpha)
    end
end

local prioPtsWIn, prioPtsWOut = {}, {}
local function drawPriorityMarker(d, parts, rd)
    local e = cfg().ESP
    local hrp = parts and parts.HumanoidRootPart
    if not (e.PriorityTarget and e.PriorityMarker and rd.priority and rd.onScreen and isPartValid(hrp)) or (e.AdaptiveLOD and (rd.bH or 0) < 18) then
        hideKey(d, "priomark") hideKey(d, "priomarkbg")
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then hideKey(d, "priomark") hideKey(d, "priomarkbg") return end
    local t = clock()
    local ang, rad = t * 2.0, 2.3 + sin(t * 5.0) * 0.22
    local base = partPos(hrp) - v3(0, max(2.3, hrp.Size.Y * 1.3), 0)
    for k = 1, 8 do
        local a = ang + (k - 1) * (math.pi * 0.25)
        local ca, sa = cos(a), sin(a)
        prioPtsWIn[k] = base + v3(ca * rad, 0, sa * rad)
        if k % 2 == 1 then
            prioPtsWOut[(k + 1) / 2] = base + v3(ca * (rad + 0.9), 0, sa * (rad + 0.9))
        end
    end
    local col = e.Colors.Priority
    local spikeCol = WHITE:Lerp(col, 0.35)
    local BG = ensure(d, "priomarkbg", 12)
    local LN = ensure(d, "priomark", 12)
    for k = 1, 8 do
        local j = (k % 8) + 1
        local p1, p2 = clipSegmentScreen(cam, prioPtsWIn[k], prioPtsWIn[j], 0.25)
        if p1 and p2 then
            GuiOcclude.setLine(BG[k], p1, p2, BLACK, 3.5, rd.alpha * 0.68)
            GuiOcclude.setLine(LN[k], p1, p2, col, 1.6, rd.alpha)
        else
            BG[k].Visible, LN[k].Visible = false, false
        end
    end
    for k = 1, 4 do
        local tk = 8 + k
        local p1, po = clipSegmentScreen(cam, prioPtsWIn[k * 2 - 1], prioPtsWOut[k], 0.25)
        if p1 and po then
            GuiOcclude.setLine(BG[tk], p1, po, BLACK, 3.5, rd.alpha * 0.68)
            GuiOcclude.setLine(LN[tk], p1, po, spikeCol, 1.6, rd.alpha)
        else
            BG[tk].Visible, LN[tk].Visible = false, false
        end
    end
end

return {
    ensure = ensure, hideKey = hideKey, hideRadar = hideRadar,
    drawBox = drawBox, drawHealthBar = drawHealthBar, drawHeadDot = drawHeadDot,
    drawLook = drawLook, drawSkeleton = drawSkeleton, drawText = drawText,
    drawTracer = drawTracer, drawArrow = drawArrow, drawPriorityMarker = drawPriorityMarker,
}
end)()

