local HUD = (function()
local XH_DIRS = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
local HM_DIRS = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
local XH_O, XH_L, HM_O, HM_L = {}, {}, {}, {}
for i = 1, 8 do
    XH_O[i], XH_L[i] = "xhO" .. i, "xhL" .. i
    HM_O[i], HM_L[i] = "hmO" .. i, "hmL" .. i
end
local SP_SEGS = 10
local SP_B, SP_L = {}, {}
for i = 1, SP_SEGS do SP_B[i], SP_L[i] = "spB" .. i, "spL" .. i end

local XH_VDIRS = { v2(-1, 0), v2(1, 0), v2(0, -1), v2(0, 1) }
local HM_UDIRS = { v2(-1, -1).Unit, v2(1, -1).Unit, v2(-1, 1).Unit, v2(1, 1).Unit }
local xhDynGap = 0
local xhSpinAng = 0
local function readHudTB(o) return o.TextBounds end
local hudTbCache = {}
local sessionStart = clock()
local shortJobId = ""
do
    local jid = ""
    pcall(function() jid = tostring(game.JobId or "") end)
    if jid ~= "" then
        shortJobId = jid:gsub("-", ""):sub(1, 6):upper()
    end
end

local function rotV(vx, vy, cosA, sinA)
    return v2(vx * cosA - vy * sinA, vx * sinA + vy * cosA)
end

local function drawXhSeg(idx, a, b, col, th, hasOutline)
    local d = b - a
    local dirV = d.Magnitude > 0.01 and d.Unit or v2(1, 0)
    local o = ov(XH_O[idx], "Line", 1)
    if hasOutline then
        o.From, o.To = a - dirV, b + dirV
        o.Color, o.Thickness, o.Transparency, o.Visible = BLACK, th + 2, 1, true
    else
        o.Visible = false
    end
    local l = ov(XH_L[idx], "Line", 2)
    l.From, l.To = a, b
    l.Color, l.Thickness, l.Transparency, l.Visible = col, th, 1, true
end

local function drawHmLine(idx, a, b, dirV, segTh, segCol, tr)
    local bg = ov(HM_O[idx], "Line", 4)
    bg.From, bg.To = a - dirV, b + dirV
    bg.Color, bg.Thickness, bg.Transparency, bg.Visible = BLACK, segTh + 2, tr * 0.85, true
    local ln = ov(HM_L[idx], "Line", 5)
    ln.From, ln.To = a, b
    ln.Color, ln.Thickness, ln.Transparency, ln.Visible = segCol, segTh, tr, true
end

local function updateCrosshair(dt)
    local X = cfg().Crosshair
    local cam = workspace.CurrentCamera
    if not X.Enabled or not cam then
        if ovState.xh then hideGroup("xh") ovState.xh = false end
        return
    end
    ovState.xh = true

    local vp = cam.ViewportSize
    local c = v2(floor(vp.X / 2), floor(vp.Y / 2))
    local lockedReact = (X.TargetReact == true) and ovState.aimActive
    local baseCol = X.Rainbow and rainbow or X.Color
    local col = baseCol
    if lockedReact then
        local lockCol = X.TargetReactColor or (ovState.aimSilent and rgb(105, 235, 255) or cfg().Aimbot.TargetColor or rgb(242, 66, 94))
        col = baseCol:Lerp(lockCol, 0.85)
    end
    local s, th, hasOut = X.Size, X.Thickness, X.Outline

    local targetDyn = 0
    if X.Dynamic then
        local root = getRootPart(LP.Character)
        if isPartValid(root) then
            local vel = root.AssemblyLinearVelocity or root.Velocity
            targetDyn = clamp(vel.Magnitude * 0.35, 0, 18)
        end
    end
    xhDynGap = xhDynGap + (targetDyn - xhDynGap) * clamp((dt or 0.016) * 12, 0, 1)
    local hitAgo = clock() - DamageFX.hitmarkerState.born
    local hitPop = (hitAgo >= 0 and hitAgo < 0.12) and ((1 - hitAgo / 0.12) * 3.5) or 0
    local lockShrink = lockedReact and (-min(1.5, X.Gap * 0.25)) or 0
    local g = max(0, X.Gap + xhDynGap + hitPop + lockShrink)

    if X.Spin then
        xhSpinAng = (xhSpinAng + (dt or 0.016) * 2.4) % (math.pi * 2)
    else
        xhSpinAng = 0
    end
    local cosA, sinA = cos(xhSpinAng), sin(xhSpinAng)

    local usedLines = 0
    if X.Style == "Circle" then
        local ro = ov("xhRO", "Circle", 1)
        if hasOut then
            ro.Position, ro.Radius, ro.NumSides, ro.Filled, ro.Thickness = c, g + s * 0.5, 32, false, th + 2
            ro.Color, ro.Transparency, ro.Visible = BLACK, 0.85, true
        else
            ro.Visible = false
        end
        local rl = ov("xhRL", "Circle", 2)
        rl.Position, rl.Radius, rl.NumSides, rl.Filled, rl.Thickness = c, g + s * 0.5, 32, false, th
        rl.Color, rl.Transparency, rl.Visible = col, 1, true
    else
        local ro = overlayObjs["xhRO"]; if ro then ro.Visible = false end
        local rl = overlayObjs["xhRL"]; if rl then rl.Visible = false end

        if X.Style == "Brackets" then
            local r = g + s * 0.55
            local arm = min(max(3, s * 0.55), max(1.5, r * 0.85))
            for _, cs in ipairs(HM_DIRS) do
                local vx, vy = cs[1] * r, cs[2] * r
                local corner = c + rotV(vx, vy, cosA, sinA)
                usedLines += 1; drawXhSeg(usedLines, corner, c + rotV(vx - cs[1] * arm, vy, cosA, sinA), col, th, hasOut)
                usedLines += 1; drawXhSeg(usedLines, corner, c + rotV(vx, vy - cs[2] * arm, cosA, sinA), col, th, hasOut)
            end
        elseif X.Style == "Chevron" then
            local apex = c + rotV(0, -g * 0.35, cosA, sinA)
            local w = max(4, s * 0.85)
            local h = g * 0.35 + s * 0.72
            usedLines += 1; drawXhSeg(usedLines, apex, c + rotV(-w, h, cosA, sinA), col, th, hasOut)
            usedLines += 1; drawXhSeg(usedLines, apex, c + rotV(w, h, cosA, sinA), col, th, hasOut)
            local wingIn, wingOut = g + s * 0.45, g + s * 0.95
            usedLines += 1; drawXhSeg(usedLines, c + rotV(-wingOut, 0, cosA, sinA), c + rotV(-wingIn, 0, cosA, sinA), col, th, hasOut)
            usedLines += 1; drawXhSeg(usedLines, c + rotV(wingIn, 0, cosA, sinA), c + rotV(wingOut, 0, cosA, sinA), col, th, hasOut)
        elseif X.Style == "Diamond" then
            local r = g + s * 0.65
            local top = c + rotV(0, -r, cosA, sinA)
            local right = c + rotV(r, 0, cosA, sinA)
            local bot = c + rotV(0, r, cosA, sinA)
            local left = c + rotV(-r, 0, cosA, sinA)
            usedLines += 1; drawXhSeg(usedLines, top, right, col, th, hasOut)
            usedLines += 1; drawXhSeg(usedLines, right, bot, col, th, hasOut)
            usedLines += 1; drawXhSeg(usedLines, bot, left, col, th, hasOut)
            usedLines += 1; drawXhSeg(usedLines, left, top, col, th, hasOut)
        elseif X.Style == "X-Cross" then
            for i = 1, 4 do
                local u = HM_UDIRS[i]
                local dirV = rotV(u.X, u.Y, cosA, sinA)
                usedLines += 1; drawXhSeg(usedLines, c + dirV * g, c + dirV * (g + s), col, th, hasOut)
            end
        elseif X.Style == "Sniper" then
            local outer = g + max(8, s * 1.45)
            local tickDist = g + s * 0.55
            local tickHalf = max(2, s * 0.28)
            for i = 1, 4 do
                local dv = XH_DIRS[i]
                local dirV = rotV(dv[1], dv[2], cosA, sinA)
                local perpV = rotV(-dv[2], dv[1], cosA, sinA)
                usedLines += 1; drawXhSeg(usedLines, c + dirV * g, c + dirV * outer, col, th, hasOut)
                local mid = c + dirV * tickDist
                usedLines += 1; drawXhSeg(usedLines, mid - perpV * tickHalf, mid + perpV * tickHalf, col, max(1, th - 0.3), hasOut)
            end
        else
            for i, dv in ipairs(XH_DIRS) do
                if not (X.Style == "T-Cross" and i == 3) then
                    local dirV = rotV(dv[1], dv[2], cosA, sinA)
                    usedLines += 1; drawXhSeg(usedLines, c + dirV * g, c + dirV * (g + s), col, th, hasOut)
                end
            end
        end
    end

    for i = usedLines + 1, 8 do
        local o = overlayObjs[XH_O[i]]; if o then o.Visible = false end
        local l = overlayObjs[XH_L[i]]; if l then l.Visible = false end
    end

    local dotOut = ov("xhDO", "Circle", 1)
    local dot = ov("xhD", "Circle", 2)
    if X.Dot then
        if hasOut then
            dotOut.Position, dotOut.Radius, dotOut.NumSides, dotOut.Filled = c, max(1, th) + 1.2, 12, true
            dotOut.Color, dotOut.Transparency, dotOut.Visible = BLACK, 0.9, true
        else
            dotOut.Visible = false
        end
        dot.Position, dot.Radius, dot.NumSides, dot.Filled = c, max(1, th), 12, true
        dot.Color, dot.Transparency, dot.Visible = col, 1, true
    else
        dotOut.Visible = false
        dot.Visible = false
    end
end

local function updateHitmarker()
    local H = cfg().Hitmarker
    local cam = workspace.CurrentCamera
    local elapsed = clock() - DamageFX.hitmarkerState.born
    local dur = clamp(H.Duration, 0.1, 0.8)
    if not H.Enabled or not cam or elapsed < 0 or elapsed >= dur then
        if ovState.hm then hideGroup("hm") ovState.hm = false end
        return
    end
    ovState.hm = true
    local vp = cam.ViewportSize
    local c = v2(floor(vp.X * 0.5), floor(vp.Y * 0.5))
    local prog = clamp(elapsed / dur, 0, 1)
    local alpha = 1 - prog * prog
    local spread = 4 + prog * 7
    local sz = H.Size + (DamageFX.hitmarkerState.isKill and 3 or 0)
    local col = DamageFX.hitmarkerState.isKill and H.KillColor or H.Color
    local th = H.Thickness
    local style = H.Style or "Cross"

    local used = 0
    if style == "Circle" then
        local r = 3 + prog * (sz + 4)
        local co = ov("hmCO", "Circle", 4)
        co.Position, co.Radius, co.NumSides, co.Filled, co.Thickness = c, r, 24, false, th + 2
        co.Color, co.Transparency, co.Visible = BLACK, alpha * 0.85, true
        local cl = ov("hmC", "Circle", 5)
        cl.Position, cl.Radius, cl.NumSides, cl.Filled, cl.Thickness = c, r, 24, false, th
        cl.Color, cl.Transparency, cl.Visible = col, alpha, true
        local tickLen = max(2.5, sz * 0.35)
        for i = 1, 4 do
            local u = HM_UDIRS[i]
            used += 1; drawHmLine(used, c + u * (r + 2), c + u * (r + 2 + tickLen), u, max(1, th * 0.85), col:Lerp(WHITE, 0.25), alpha * 0.9)
        end
    else
        local co = overlayObjs["hmCO"]; if co then co.Visible = false end
        local cl = overlayObjs["hmC"]; if cl then cl.Visible = false end
        if style == "Diamond" then
            local r = spread + sz * 0.85
            local pts = {
                c + v2(0, -r),
                c + v2(r, 0),
                c + v2(0, r),
                c + v2(-r, 0),
            }
            for i = 1, 4 do
                local j = (i % 4) + 1
                local d = pts[j] - pts[i]
                local u = d.Magnitude > 0.01 and d.Unit or v2(1, 0)
                used += 1; drawHmLine(used, pts[i], pts[j], u, th, col, alpha)
            end
            local inCol = col:Lerp(WHITE, 0.35)
            local inR = max(2, sz * 0.42)
            for i = 1, 4 do
                local u = HM_UDIRS[i]
                used += 1; drawHmLine(used, c + u * 2.5, c + u * (2.5 + inR), u, max(1, th * 0.8), inCol, alpha * 0.88)
            end
        else
            for i = 1, 4 do
                local u = HM_UDIRS[i]
                used += 1; drawHmLine(used, c + u * spread, c + u * (spread + sz), u, th, col, alpha)
            end
            if style == "Double" then
                local inCol = col:Lerp(WHITE, 0.35)
                local inSpread = 1.8 + prog * 3.2
                local inSz = max(2, sz * 0.48)
                for i = 1, 4 do
                    local u = HM_UDIRS[i]
                    used += 1; drawHmLine(used, c + u * inSpread, c + u * (inSpread + inSz), u, max(1, th * 0.85), inCol, alpha * 0.9)
                end
            elseif style == "Star" then
                local cardCol = col:Lerp(WHITE, 0.25)
                local cardSpread = spread * 0.85
                local cardSz = max(2, sz * 0.6)
                for i = 1, 4 do
                    local u = XH_VDIRS[i]
                    used += 1; drawHmLine(used, c + u * cardSpread, c + u * (cardSpread + cardSz), u, max(1, th * 0.8), cardCol, alpha * 0.9)
                end
            end
        end
    end
    for i = used + 1, 8 do
        local bg = overlayObjs[HM_O[i]]; if bg then bg.Visible = false end
        local ln = overlayObjs[HM_L[i]]; if ln then ln.Visible = false end
    end
end

local function updateSpeedometer()
    local O = cfg().Overlay
    local cam, root = workspace.CurrentCamera, getRootPart(LP and LP.Character)
    if not O.Speedometer or not cam or not isPartValid(root) then
        if ovState.sp then hideGroup("sp") ovState.sp = false end
        return
    end
    ovState.sp = true

    local vp = cam.ViewportSize
    local c = v2(floor(vp.X * 0.5), floor(vp.Y * 0.5) + 46)
    local spd = (root.AssemblyLinearVelocity or root.Velocity).Magnitude
    local maxSpd = max(O.SpeedometerMax or 60, 10)
    local frac = clamp(spd / maxSpd, 0, 1)

    local accCol = O.Accent
    local tipCol = accCol:Lerp(WHITE, 0.28)
    local radius = 20
    local startA, endA = math.pi * 0.5 + 0.95, math.pi * 0.5 - 0.95
    local step = (endA - startA) / SP_SEGS
    local filledSegs = floor(frac * SP_SEGS + 0.5)

    for i = 1, SP_SEGS do
        local a1 = startA + (i - 1) * step
        local a2 = a1 + step
        local p1 = c + v2(cos(a1) * radius, sin(a1) * radius)
        local p2 = c + v2(cos(a2) * radius, sin(a2) * radius)

        local bg = ov(SP_B[i], "Line", 2)
        bg.From, bg.To, bg.Color, bg.Thickness, bg.Transparency, bg.Visible = p1, p2, BLACK, 3.0, 0.5, true

        local ln = ov(SP_L[i], "Line", 3)
        ln.From, ln.To = p1, p2
        if i <= filledSegs then
            ln.Color = accCol:Lerp(WHITE, (i / SP_SEGS) * 0.22)
            ln.Thickness, ln.Transparency, ln.Visible = 1.8, 0.95, true
        else
            ln.Color, ln.Thickness, ln.Transparency, ln.Visible = C.GRAY, 1.2, 0.22, true
        end
    end

    local dot = ov("spDot", "Circle", 4)
    if frac > 0.02 then
        local curA = startA + frac * (endA - startA)
        dot.Position, dot.Radius, dot.NumSides, dot.Filled = c + v2(cos(curA) * radius, sin(curA) * radius), 2.1, 8, true
        dot.Color, dot.Transparency, dot.Visible = tipCol, 1, true
    else
        dot.Visible = false
    end

    local lbl = ov("spTxt", "Text", 4)
    lbl.Text = string.format("%d", floor(spd + 0.5))
    lbl.Size, lbl.Font, lbl.Center, lbl.Outline = 12, (C.FONTS[cfg().ESP.FontName] or 0), true, true
    lbl.Color, lbl.OutlineColor = WHITE, BLACK
    lbl.Position, lbl.Transparency, lbl.Visible = v2(c.X, c.Y + 4), 0.95, true
end

local cachedPing, lastPingPoll = 0, 0
local function updateWatermark()
    local O = cfg().Overlay
    if not O.Watermark then
        if ovState.wm then hideGroup("wm") ovState.wm = false end
        return
    end
    local now = clock()
    if ovState.wm and now - ticks.wm < C.WATERMARK_TICK then return end
    ticks.wm, ovState.wm = now, true

    if now - lastPingPoll > 0.5 then
        lastPingPoll = now
        local okp, pval = pcall(function()
            return floor(StatsSvc.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
        end)
        if okp and type(pval) == "number" and pval > 0 then cachedPing = pval end
    end

    local elapsed = max(0, floor(now - sessionStart))
    local mins, secs = floor(elapsed / 60), elapsed % 60
    local maxP = Players.MaxPlayers or 0
    local curP = #Players:GetPlayers()
    local srvTag = maxP > 0 and string.format("%d/%d", curP, maxP) or tostring(curP)
    local pingPart = cachedPing > 0 and string.format("  |  %d ms", cachedPing) or ""
    local idPart = shortJobId ~= "" and ("  |  #" .. shortJobId) or ""
    local txt = string.format("glupost %s  |  %d fps%s  |  %s  |  %02d:%02d%s  |  %s",
        VERSION, floor(fps + 0.5), pingPart, srvTag, mins, secs, idPart, os.date("%H:%M:%S"))

    local hudFont = C.FONTS[cfg().ESP.FontName] or 0
    local bg, bd, line, t = ov("wmBg", "Square", 1), ov("wmBd", "Square", 2), ov("wmLine", "Line", 3), ov("wmT", "Text", 4)
    t.Text, t.Size, t.Font, t.Outline, t.OutlineColor = txt, 13, hudFont, true, BLACK
    t.Color, t.Position, t.Transparency, t.Visible = WHITE, v2(18, 13), 1, true

    local wmW = hudTbCache.wmTxt == txt and hudTbCache.wmFont == hudFont and hudTbCache.wmW or nil
    if not wmW then
        local okb, bounds = pcall(readHudTB, t)
        if okb and bounds and bounds.X > 0 then
            wmW = bounds.X
            hudTbCache.wmTxt, hudTbCache.wmFont, hudTbCache.wmW = txt, hudFont, wmW
        else
            wmW = #txt * 7.2
        end
    end
    local boxW, boxH = wmW + 18, 25

    bg.Position, bg.Size, bg.Filled = v2(10, 8), v2(boxW, boxH), true
    bg.Color, bg.Transparency, bg.Visible = rgb(13, 14, 20), 0.85, true

    bd.Position, bd.Size, bd.Filled, bd.Thickness = v2(10, 8), v2(boxW, boxH), false, 1
    bd.Color, bd.Transparency, bd.Visible = rgb(36, 40, 52), 0.85, true

    line.From, line.To = v2(10, 8), v2(10 + boxW, 8)
    line.Color, line.Thickness, line.Transparency, line.Visible = O.Accent, 1.5, 1, true
end

return {
    updateCrosshair = updateCrosshair,
    updateHitmarker = updateHitmarker,
    updateSpeedometer = updateSpeedometer,
    updateWatermark = updateWatermark,
    setAimLocked = function(active, silent)
        ovState.aimActive = active == true
        ovState.aimSilent = silent == true
    end,
}
end)()
