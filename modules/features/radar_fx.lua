local RadarFX = (function()
local radarCX, radarCY = 0, 0
local radarFwd, radarRight = Vector3.new(0, 0, -1), Vector3.new(1, 0, 0)
local radarReady = false

local function updateRadarFrame()
    local R = cfg().Radar
    local O = cfg().Overlay
    local cam = workspace.CurrentCamera
    if not R.Enabled or not cam then
        if ovState.rd then hideGroup("rd") ovState.rd = false end
        radarReady = false
        hudState.rects.radar = nil
        return
    end
    ovState.rd = true

    local vp = cam.ViewportSize
    local half = R.Size / 2
    local m = 18
    local cx, cy
    if R.PosX and R.PosX >= 0 and R.PosY and R.PosY >= 0 then
        cx = clamp(R.PosX, half + 6, vp.X - half - 6)
        cy = clamp(R.PosY, half + 6, vp.Y - half - 6)
    elseif R.Position == "TopLeft" then
        local topY = 14 + (O.Watermark and 34 or 0) + ((O.Keybinds and hudState.kbHeight > 0) and (hudState.kbHeight + 8) or 0)
        cx, cy = m + half, math.min(topY + half, vp.Y - half - 8)
    elseif R.Position == "TopRight" then cx, cy = vp.X - m - half, 60 + half
    elseif R.Position == "BottomRight" then cx, cy = vp.X - m - half, vp.Y - m - half
    else cx, cy = m + half, vp.Y - m - half end
    radarCX, radarCY = cx, cy
    setHudRect("radar", cx - half, cy - half, R.Size, R.Size)

    local look = cameraCF.LookVector
    local f = v3(look.X, 0, look.Z)
    if f.Magnitude < 0.01 then f = v3(0, 0, -1) end
    radarFwd = f.Unit
    radarRight = radarFwd:Cross(Vector3.yAxis)
    radarReady = true

    local center, acc = v2(cx, cy), O.Accent

    local bgOut = ov("rdBgOut", "Circle", 0)
    bgOut.Position, bgOut.Radius, bgOut.NumSides, bgOut.Filled, bgOut.Thickness = center, half + 1.5, 48, false, 2
    bgOut.Color, bgOut.Transparency, bgOut.Visible = BLACK, 0.75, true

    local bg = ov("rdBg", "Circle", 1)
    bg.Position, bg.Radius, bg.NumSides, bg.Filled = center, half, 48, true
    bg.Color, bg.Transparency, bg.Visible = rgb(12, 13, 18), R.Opacity, true

    local midRing = ov("rdMid", "Circle", 2)
    midRing.Position, midRing.Radius, midRing.NumSides, midRing.Filled, midRing.Thickness = center, half * 0.66, 40, false, 1
    midRing.Color, midRing.Transparency, midRing.Visible = C.GRAY, 0.14, true

    local innerRing = ov("rdIn", "Circle", 2)
    innerRing.Position, innerRing.Radius, innerRing.NumSides, innerRing.Filled, innerRing.Thickness = center, half * 0.33, 36, false, 1
    innerRing.Color, innerRing.Transparency, innerRing.Visible = C.GRAY, 0.12, true

    local bd = ov("rdBd", "Circle", 2)
    bd.Position, bd.Radius, bd.NumSides, bd.Filled, bd.Thickness = center, half, 48, false, O.DragHUD and 2 or 1.5
    bd.Color, bd.Transparency, bd.Visible = acc, O.DragHUD and 1 or 0.9, true

    local lh = ov("rdH", "Line", 2)
    lh.From, lh.To = center - v2(half - 2, 0), center + v2(half - 2, 0)
    lh.Color, lh.Thickness, lh.Transparency, lh.Visible = C.GRAY, 1, 0.16, true
    local lv = ov("rdV", "Line", 2)
    lv.From, lv.To = center - v2(0, half - 2), center + v2(0, half - 2)
    lv.Color, lv.Thickness, lv.Transparency, lv.Visible = C.GRAY, 1, 0.16, true

    local s, c = sin(math.rad(38)) * half, cos(math.rad(38)) * half
    local c1 = ov("rdC1", "Line", 3)
    c1.From, c1.To = center, center + v2(-s, -c)
    c1.Color, c1.Thickness, c1.Transparency, c1.Visible = acc, 1, 0.45, true
    local c2 = ov("rdC2", "Line", 3)
    c2.From, c2.To = center, center + v2(s, -c)
    c2.Color, c2.Thickness, c2.Transparency, c2.Visible = acc, 1, 0.45, true

    for k = 1, 4 do
        local ang = (k - 1) * (math.pi * 0.5)
        local ca, sa = cos(ang), sin(ang)
        local tk = ov("rdTk" .. k, "Line", 3)
        tk.From, tk.To = center + v2(ca * (half - 5), sa * (half - 5)), center + v2(ca * half, sa * half)
        tk.Color, tk.Thickness, tk.Transparency, tk.Visible = acc, 1.5, 0.75, true
    end

    if R.Sweep ~= false then
        local swAng = (clock() * 2.1) % (math.pi * 2)
        for sw = 1, 3 do
            local a = swAng - (sw - 1) * 0.14
            local swLn = ov("rdSw" .. sw, "Line", 3)
            swLn.From, swLn.To = center, center + v2(cos(a) * (half - 2), sin(a) * (half - 2))
            swLn.Color, swLn.Thickness, swLn.Transparency, swLn.Visible = acc, (sw == 1) and 1.6 or 1.2, 0.45 - (sw - 1) * 0.14, true
        end
    else
        for sw = 1, 3 do
            local swLn = overlayObjs["rdSw" .. sw]
            if swLn then swLn.Visible = false end
        end
    end

    local meOut = ov("rdMeOut", "Circle", 4)
    meOut.Position, meOut.Radius, meOut.NumSides, meOut.Filled = center, 4.2, 12, true
    meOut.Color, meOut.Transparency, meOut.Visible = BLACK, 0.85, true

    local me = ov("rdMe", "Circle", 5)
    me.Position, me.Radius, me.NumSides, me.Filled = center, 3, 12, true
    me.Color, me.Transparency, me.Visible = acc, 1, true
end

local function drawRadarDot(d, rd)
    local R = cfg().Radar
    local hrp = rd.parts and rd.parts.HumanoidRootPart
    local rPos = isPartValid(hrp) and partPos(hrp) or rd.pivotPos
    if not R.Enabled or not radarReady or not rPos then
        ESPDraw.hideRadar(d) return
    end

    local rel = rPos - cameraPos
    local lim = R.Size / 2 - 5
    local scale = lim / max(R.Range, 1)
    local px, py = rel:Dot(radarRight) * scale, -rel:Dot(radarFwd) * scale
    local mag = sqrt(px * px + py * py)
    if mag > lim then px, py = px / mag * lim, py / mag * lim end

    local dotPos, col = v2(radarCX + px, radarCY + py), boxColor(rd)

    local bg = ESPDraw.ensure(d, "radarbg", 1)[1]
    bg.Position, bg.Radius, bg.NumSides, bg.Filled = dotPos, R.DotSize + 1.3, 12, true
    bg.Color, bg.Transparency, bg.Visible = BLACK, 0.85, true

    local dot = ESPDraw.ensure(d, "radar", 1)[1]
    dot.Position, dot.Radius, dot.NumSides, dot.Filled = dotPos, R.DotSize, 12, true
    dot.Color, dot.Transparency, dot.Visible = col, 1, true

    if rd.priority then
        local pr = ESPDraw.ensure(d, "radarprio", 1)[1]
        local pScale = 1 + sin(clock() * 6.5) * 0.25
        pr.Position, pr.Radius, pr.NumSides, pr.Filled, pr.Thickness = dotPos, (R.DotSize + 3.2) * pScale, 14, false, 1.3
        pr.Color, pr.Transparency, pr.Visible = cfg().ESP.Colors.Priority, 0.9, true
    else
        ESPDraw.hideKey(d, "radarprio")
    end

    if R.ShowLookDir then
        local lv = partCF(hrp).LookVector
        local lx, ly = lv:Dot(radarRight), -lv:Dot(radarFwd)
        local lmag = sqrt(lx * lx + ly * ly)
        if lmag > 0.01 then
            local rlook = ESPDraw.ensure(d, "radarlook", 1)[1]
            rlook.From, rlook.To = dotPos, dotPos + v2(lx / lmag, ly / lmag) * (R.DotSize + 4)
            rlook.Color, rlook.Thickness, rlook.Transparency, rlook.Visible = col, 1.5, 0.9, true
        else
            ESPDraw.hideKey(d, "radarlook")
        end
    else
        ESPDraw.hideKey(d, "radarlook")
    end
end

return {
    update = updateRadarFrame,
    drawDot = drawRadarDot,
}
end)()

