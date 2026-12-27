local HUD = (function()
local XH_DIRS = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } }
local HM_DIRS = { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
local XH_O, XH_L, HM_O, HM_L = {}, {}, {}, {}
for i = 1, 8 do
    XH_O[i], XH_L[i] = "xhO" .. i, "xhL" .. i
    HM_O[i], HM_L[i] = "hmO" .. i, "hmL" .. i
end
local SP_B, SP_L = {}, {}
for i = 1, 18 do SP_B[i], SP_L[i] = "spB" .. i, "spL" .. i end
local KB_L, KB_R = {}, {}
for i = 1, 24 do KB_L[i], KB_R[i] = "kbL" .. i, "kbR" .. i end
local SL_COUNT = 20
local SL_KEYS = {}
for i = 1, SL_COUNT do SL_KEYS[i] = "sl" .. i end

local XH_VDIRS = { v2(-1, 0), v2(1, 0), v2(0, -1), v2(0, 1) }
local HM_UDIRS = { v2(-1, -1).Unit, v2(1, -1).Unit, v2(-1, 1).Unit, v2(1, 1).Unit }
local xhDynGap = 0
local xhSpinAng = 0
local function readHudTB(o) return o.TextBounds end
local hudTbCache = {}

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
        co.Position, co.Radius, co.NumSides, co.Filled, co.Thickness = c, r, 32, false, th + 2
        co.Color, co.Transparency, co.Visible = BLACK, alpha * 0.85, true
        local cl = ov("hmC", "Circle", 5)
        cl.Position, cl.Radius, cl.NumSides, cl.Filled, cl.Thickness = c, r, 32, false, th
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

local function setVigStrip(name, x, y, w, h, col, tr)
    local s = ov(name, "Square", 0)
    s.Position, s.Size = v2(x, y), v2(max(1, w), max(1, h))
    s.Filled, s.Color, s.Transparency, s.Visible = true, col, tr, true
end

local VIG_LAYERS = { { "0", 16, 0.28, 0.55 }, { "1", 22, 0.12, 0.28 }, { "2", 26, 0.055, 0.14 } }
local VIG_CORNERS = { { 0, 0, 1, 1 }, { 1, 0, -1, 1 }, { 0, 1, 1, -1 }, { 1, 1, -1, -1 } }
local lowHpSmooth = 0
local function updateVignette(dt)
    local V, cam = cfg().Vignette, workspace.CurrentCamera
    if not cam or (not V.LowHP and not V.KillFlash) then
        if ovState.vg then hideGroup("vg") ovState.vg = false end
        lowHpSmooth = 0
        return
    end

    local lowAlpha, now = 0, clock()
    if V.LowHP then
        local char = LP and LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health > 0 then
            local pct = (hum.Health / max(hum.MaxHealth, 1)) * 100
            local thr = clamp(V.LowHPThreshold or 35, 10, 80)
            if pct <= thr then
                local sev = clamp(1 - pct / thr, 0.12, 1)
                lowAlpha = sev * (0.65 + 0.35 * sin(now * (4.5 + sev * 4.5)))
            end
        end
    end
    lowHpSmooth += (lowAlpha - lowHpSmooth) * clamp((dt or 0.016) * 8, 0, 1)

    local killAlpha = 0
    if V.KillFlash then
        local elapsed = now - (hitmarkerState.killFlashBorn or -99)
        if elapsed >= 0 and elapsed < 0.45 then
            local p = elapsed / 0.45
            killAlpha = (1 - p) * (1 - p)
        end
    end

    local total = max(lowHpSmooth, killAlpha)
    if total <= 0.01 then
        if ovState.vg then hideGroup("vg") ovState.vg = false end
        return
    end
    ovState.vg = true

    local col = (killAlpha > lowHpSmooth * 0.85) and V.KillColor or V.LowHPColor
    local inten = clamp(V.Intensity or 0.85, 0.1, 1.5)
    local vp = cam.ViewportSize
    local W, H, off = floor(vp.X), floor(vp.Y), 0

    for i = 1, 3 do
        local L = VIG_LAYERS[i]
        local suf, d, mul, cap = L[1], L[2], L[3], L[4]
        local a = clamp(total * mul * inten, 0, cap)
        setVigStrip("vgT" .. suf, off, off, W - off * 2, d, col, a)
        setVigStrip("vgB" .. suf, off, H - off - d, W - off * 2, d, col, a)
        setVigStrip("vgL" .. suf, off, off + d, d, H - (off + d) * 2, col, a)
        setVigStrip("vgR" .. suf, W - off - d, off + d, d, H - (off + d) * 2, col, a)
        off += d
    end

    local cPad, cLen = 14, 28
    local cTr, cCol = clamp(total * 0.72 * inten, 0, 0.92), col:Lerp(WHITE, 0.25)
    for k = 1, 4 do
        local cr = VIG_CORNERS[k]
        local cx = cr[1] == 0 and cPad or (W - cPad)
        local cy = cr[2] == 0 and cPad or (H - cPad)
        local pt = v2(cx, cy)
        local l1 = ov("vgC" .. (k * 2 - 1), "Line", 2)
        l1.From, l1.To, l1.Color, l1.Thickness, l1.Transparency, l1.Visible = pt, v2(cx + cr[3] * cLen, cy), cCol, 2, cTr, true
        local l2 = ov("vgC" .. (k * 2), "Line", 2)
        l2.From, l2.To, l2.Color, l2.Thickness, l2.Transparency, l2.Visible = pt, v2(cx, cy + cr[4] * cLen), cCol, 2, cTr, true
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
    local c = v2(floor(vp.X * 0.5), floor(vp.Y * 0.5))
    local spd = (root.AssemblyLinearVelocity or root.Velocity).Magnitude
    local maxSpd = max(O.SpeedometerMax or 60, 10)
    local frac = clamp(spd / maxSpd, 0, 1)

    local sande = cfg().Afterimage
    local sandeActive = sande.Enabled and spd >= clamp(sande.MinSpeed or 4, 0, 50)
    local cyanCol = rgb(35, 255, 175)
    local tipCol = sandeActive and cyanCol or O.Accent:Lerp(cyanCol, frac * 0.85)

    local segs, radius = 18, 38
    local startA, endA = math.pi * 0.5 - 0.98, math.pi * 0.5 + 0.98
    local step = (endA - startA) / segs
    local filledSegs = floor(frac * segs + 0.5)

    for i = 1, segs do
        local a1 = startA + (i - 1) * step
        local a2 = a1 + step
        local p1, p2 = c + v2(cos(a1) * radius, sin(a1) * radius), c + v2(cos(a2) * radius, sin(a2) * radius)

        local bg = ov(SP_B[i], "Line", 2)
        bg.From, bg.To, bg.Color, bg.Thickness, bg.Transparency, bg.Visible = p1, p2, BLACK, 4.2, 0.55, true

        local ln = ov(SP_L[i], "Line", 3)
        ln.From, ln.To = p1, p2
        if i <= filledSegs then
            local segT = i / segs
            ln.Color = sandeActive and cyanCol:Lerp(WHITE, segT * 0.25) or O.Accent:Lerp(cyanCol, segT * 0.85)
            ln.Thickness, ln.Transparency, ln.Visible = 2.4, 0.96, true
        else
            ln.Color, ln.Thickness, ln.Transparency, ln.Visible = C.GRAY, 1.5, 0.22, true
        end
    end

    local dot = ov("spDot", "Circle", 4)
    if frac > 0.02 then
        local curA = startA + frac * (endA - startA)
        dot.Position, dot.Radius, dot.NumSides, dot.Filled = c + v2(cos(curA) * radius, sin(curA) * radius), 3.2, 12, true
        dot.Color, dot.Transparency, dot.Visible = tipCol:Lerp(WHITE, 0.45), 1, true
    else
        dot.Visible = false
    end

    local tick = ov("spTick", "Line", 4)
    if sande.Enabled then
        local ta = startA + clamp((sande.MinSpeed or 4) / maxSpd, 0, 1) * (endA - startA)
        local dx, dy = cos(ta), sin(ta)
        tick.From, tick.To = c + v2(dx * (radius - 4), dy * (radius - 4)), c + v2(dx * (radius + 4), dy * (radius + 4))
        tick.Color, tick.Thickness, tick.Transparency, tick.Visible = WHITE, 1.5, 0.9, true
    else
        tick.Visible = false
    end

    local lbl = ov("spTxt", "Text", 4)
    lbl.Text = string.format("%d st/s", floor(spd + 0.5))
    lbl.Size, lbl.Font, lbl.Center, lbl.Outline = 13, (C.FONTS[cfg().ESP.FontName] or 0), true, true
    lbl.Color, lbl.OutlineColor = sandeActive and cyanCol or WHITE, BLACK
    lbl.Position, lbl.Transparency, lbl.Visible = v2(c.X, c.Y + radius + 6), 0.95, true
end

local slPhase = 0
local function updateSpeedLines(dt)
    local O = cfg().Overlay
    local cam, root = workspace.CurrentCamera, getRootPart(LP and LP.Character)
    if not O.SpeedLines or not cam or not isPartValid(root) then
        if ovState.sl then hideGroup("sl") ovState.sl = false end
        return
    end
    local spd = (root.AssemblyLinearVelocity or root.Velocity).Magnitude
    local minSpd = max(O.SpeedLinesMinSpeed or 20, 4)
    if spd < minSpd then
        if ovState.sl then hideGroup("sl") ovState.sl = false end
        return
    end
    ovState.sl = true
    slPhase = slPhase + (dt or 0.016) * 16
    local intensity = clamp((spd - minSpd) / max(minSpd * 0.85, 16), 0.12, 1)
    local vp = cam.ViewportSize
    local cx, cy = vp.X * 0.5, vp.Y * 0.5
    local maxR = sqrt(cx * cx + cy * cy)
    local innerBase = min(cx, cy) * (0.76 - intensity * 0.24)
    local col = O.SpeedLinesRainbow and rainbow or O.SpeedLinesColor
    local op = clamp(O.SpeedLinesOpacity or 0.65, 0.1, 1)
    local step = (math.pi * 2) / SL_COUNT
    for i = 1, SL_COUNT do
        local ln = ov(SL_KEYS[i], "Line", 1)
        if sin(slPhase * 1.45 + i * 2.3) > -0.45 then
            local ang = (i - 1) * step + sin(i * 4.1 + slPhase * 0.65) * 0.06
            local dx, dy = cos(ang), sin(ang)
            local pulse = 0.5 + 0.5 * sin(slPhase * 2.0 + i * 1.7)
            local rIn = innerBase + pulse * (min(cx, cy) * 0.16)
            local rOut = maxR * 1.05
            ln.From = v2(cx + dx * rOut, cy + dy * rOut)
            ln.To = v2(cx + dx * rIn, cy + dy * rIn)
            ln.Color = (i % 3 == 0) and col:Lerp(WHITE, 0.52) or col
            ln.Thickness = 1 + pulse * 1.55 * intensity
            ln.Transparency = clamp(op * intensity * (0.45 + 0.55 * pulse), 0.05, 0.95)
            ln.Visible = true
        else
            ln.Visible = false
        end
    end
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

    if now - ticks.pool > C.POOL_STAT then
        ticks.poolUsed, ticks.pool = poolCreated(), now
    end
    if now - lastPingPoll > 0.5 then
        lastPingPoll = now
        local okp, pval = pcall(function()
            return floor(StatsSvc.Network.ServerStatsItem["Data Ping"]:GetValue() + 0.5)
        end)
        if okp and type(pval) == "number" and pval > 0 then cachedPing = pval end
    end

    local pingPart = cachedPing > 0 and string.format("  |  %d ms", cachedPing) or ""
    local txt = string.format("glupost %s  |  %d fps%s  |  %d players  |  draw: %d  |  %s",
        VERSION, floor(fps + 0.5), pingPart, #Players:GetPlayers(), ticks.poolUsed, os.date("%H:%M:%S"))

    local hudFont = C.FONTS[cfg().ESP.FontName] or 0
    local bg, bd, line, t = ov("wmBg", "Square", 1), ov("wmBd", "Square", 2), ov("wmLine", "Line", 3), ov("wmT", "Text", 4)
    t.Text, t.Size, t.Font, t.Outline, t.OutlineColor = txt, 14, hudFont, true, BLACK
    t.Color, t.Position, t.Transparency, t.Visible = WHITE, v2(18, 14), 1, true

    local wmW = hudTbCache.wmTxt == txt and hudTbCache.wmFont == hudFont and hudTbCache.wmW or nil
    if not wmW then
        local okb, bounds = pcall(readHudTB, t)
        if okb and bounds and bounds.X > 0 then
            wmW = bounds.X
            hudTbCache.wmTxt, hudTbCache.wmFont, hudTbCache.wmW = txt, hudFont, wmW
        else
            wmW = #txt * 7.6
        end
    end
    local boxW, boxH = wmW + 18, 28

    bg.Position, bg.Size, bg.Filled = v2(10, 8), v2(boxW, boxH), true
    bg.Color, bg.Transparency, bg.Visible = rgb(13, 14, 20), 0.82, true

    bd.Position, bd.Size, bd.Filled, bd.Thickness = v2(10, 8), v2(boxW, boxH), false, 1
    bd.Color, bd.Transparency, bd.Visible = BLACK, 0.8, true

    line.From, line.To = v2(10, 8), v2(10 + boxW, 8)
    line.Color, line.Thickness, line.Transparency, line.Visible = O.Accent, 2, 1, true
end

local targetHudSmoothHP, targetHudTrailHP, targetHudLastPlr = 1, 1, nil

local function updateTargetHUD(dt)
    local O, e = cfg().Overlay, cfg().ESP
    local rd, cam = ticks.prioRd, workspace.CurrentCamera
    local hasRealTarget, hum, plr = false, nil, nil
    local hpCur, hpMax, alive, hasHP = 100, 100, false, false
    if cam and O.TargetHUD and rd and rd.parts then
        hum, plr = rd.parts.humanoid, rd.parts._player
        hpCur, hpMax, alive, hasHP = Module.getHealth(rd.parts.Character, hum)
        if alive and Module.isEntryActive(plr, rd.parts) then hasRealTarget = true end
    end
    local previewMode = (not hasRealTarget) and cam and O.TargetHUD and O.DragHUD
    if not cam or not O.TargetHUD or (not hasRealTarget and not previewMode) then
        if ovState.th then hideGroup("th") ovState.th = false end
        targetHudLastPlr = nil
        hudState.rects.th = nil
        return
    end
    ovState.th = true

    local hudFont = C.FONTS[e.FontName] or 0
    local vp = cam.ViewportSize
    local w, h, x, y = 264, 84
    if O.TargetHUDX and O.TargetHUDX >= 0 and O.TargetHUDY and O.TargetHUDY >= 0 then
        x, y = clamp(floor(O.TargetHUDX), 6, max(6, vp.X - w - 6)), clamp(floor(O.TargetHUDY), 6, max(6, vp.Y - h - 6))
    elseif O.TargetHUDPos == "TopCenter" then
        x, y = floor(vp.X * 0.5 - w * 0.5), 42
    elseif O.TargetHUDPos == "RightCenter" then
        x, y = floor(vp.X - w - 26), floor(vp.Y * 0.5 - h * 0.5)
    else
        x, y = floor(vp.X * 0.5 - w * 0.5), floor(vp.Y * 0.5 + 88)
    end
    setHudRect("th", x, y, w, h)

    local acc = O.Accent
    local pct, dispName, isVis, distVal, hTag, toolName
    if hasRealTarget then
        hpCur, hpMax = floor(hpCur), floor(max(hpMax, 1))
        pct = clamp(hpCur / hpMax, 0, 1)
        if targetHudLastPlr ~= plr then
            targetHudLastPlr, targetHudSmoothHP, targetHudTrailHP = plr, pct, pct
        else
            targetHudSmoothHP += (pct - targetHudSmoothHP) * clamp((dt or 0.016) * 14, 0, 1)
            targetHudTrailHP = targetHudTrailHP < targetHudSmoothHP and targetHudSmoothHP
                or (targetHudTrailHP + (targetHudSmoothHP - targetHudTrailHP) * clamp((dt or 0.016) * 3.2, 0, 1))
        end
        dispName, isVis, distVal = utf8Trunc(Module.getName(plr, rd.parts.Character), 16), rd.visible, floor(rd.distance or 0)
        local myRoot, tRoot = getRootPart(getChar(LP) or (LP and LP.Character)), rd.parts.HumanoidRootPart
        local dy = (isPartValid(myRoot) and isPartValid(tRoot)) and floor(partPos(tRoot).Y - partPos(myRoot).Y + 0.5) or 0
        hTag = dy > 3 and string.format("  +%dY", dy) or (dy < -3 and string.format("  %dY", dy) or "")
        local tool = rd.parts.Character and rd.parts.Character:FindFirstChildOfClass("Tool")
        toolName = tool and utf8Trunc(tool.Name, 20) or "Без предмета"
    else
        targetHudSmoothHP, targetHudTrailHP, hpCur, hpMax = 0.75, 0.75, 75, 100
        dispName, isVis, distVal, hTag, toolName = "Target HUD (перетащи)", true, 42, "", "Оружие"
    end

    local bg = ov("thBg", "Square", 1)
    bg.Position, bg.Size, bg.Filled = v2(x, y), v2(w, h), true
    bg.Color, bg.Transparency, bg.Visible = rgb(13, 14, 21), 0.84, true

    local lowTarget = hasRealTarget and targetHudSmoothHP < 0.30
    local bd = ov("thBd", "Square", 2)
    bd.Position, bd.Size, bd.Filled, bd.Thickness = v2(x, y), v2(w, h), false, O.DragHUD and 1.5 or 1
    bd.Color, bd.Transparency, bd.Visible = lowTarget and rgb(255, 75, 85) or acc, (O.DragHUD or lowTarget) and 0.95 or 0.45, true

    local sideCol = (hasRealTarget and rd and rd.priority) and e.Colors.Priority or (isVis and e.Colors.Visible or e.Colors.Occluded)
    local side = ov("thSide", "Square", 3)
    side.Position, side.Size, side.Filled = v2(x + 1, y + 2), v2(3, h - 4), true
    side.Color, side.Transparency, side.Visible = sideCol, 0.95, true

    local topLine = ov("thLine", "Line", 3)
    topLine.From, topLine.To = v2(x, y), v2(x + w, y)
    topLine.Color, topLine.Thickness, topLine.Transparency, topLine.Visible = acc, 2, 1, true

    local nameLbl = ov("thName", "Text", 4)
    nameLbl.Text, nameLbl.Size, nameLbl.Font, nameLbl.Center, nameLbl.Outline = dispName, 15, hudFont, false, true
    nameLbl.Color, nameLbl.Position, nameLbl.Transparency, nameLbl.Visible = WHITE, v2(x + 10, y + 7), 1, true

    local visTxt = isVis and "ВИДЕН" or "ЗА СТЕНОЙ"
    local visLbl = ov("thVis", "Text", 4)
    if visLbl.Text ~= visTxt then visLbl.Text = visTxt end
    visLbl.Size, visLbl.Font, visLbl.Center, visLbl.Outline = 12, hudFont, false, true
    visLbl.Color = isVis and e.Colors.Visible or e.Colors.Occluded
    local visKey = tostring(hudFont) .. ":" .. visTxt
    local visW = hudTbCache[visKey]
    if not visW then
        local okVb, vBounds = pcall(readHudTB, visLbl)
        if okVb and vBounds and vBounds.X > 0 then
            visW = vBounds.X
            hudTbCache[visKey] = visW
        else
            visW = isVis and 42 or 68
        end
    end
    visLbl.Position, visLbl.Transparency, visLbl.Visible = v2(x + w - visW - 10, y + 9), 1, true

    local infoLbl = ov("thInfo", "Text", 4)
    infoLbl.Text, infoLbl.Size, infoLbl.Font, infoLbl.Center, infoLbl.Outline = string.format("%d ст%s  |  %s", distVal, hTag, toolName), 12, hudFont, false, true
    infoLbl.Color, infoLbl.Position, infoLbl.Transparency, infoLbl.Visible = C.GRAY, v2(x + 10, y + 27), 0.9, true

    local barX, barY, barW, barH = x + 10, y + 50, w - 20, 9
    local hpBg = ov("thHpBg", "Square", 2)
    hpBg.Position, hpBg.Size, hpBg.Filled = v2(barX - 1, barY - 1), v2(barW + 2, barH + 2), true
    hpBg.Color, hpBg.Transparency, hpBg.Visible = BLACK, 0.85, true

    local hpTrail = ov("thHpTrail", "Square", 3)
    if targetHudTrailHP > targetHudSmoothHP + 0.006 then
        hpTrail.Position, hpTrail.Size = v2(barX, barY), v2(max(2, floor(barW * targetHudTrailHP + 0.5)), barH)
        hpTrail.Filled, hpTrail.Color, hpTrail.Transparency, hpTrail.Visible = true, WHITE, 0.85, true
    else
        hpTrail.Visible = false
    end

    local hpFill = ov("thHpFill", "Square", 4)
    hpFill.Position, hpFill.Size, hpFill.Filled = v2(barX, barY), v2(max(2, floor(barW * targetHudSmoothHP + 0.5)), barH), true
    hpFill.Color, hpFill.Transparency, hpFill.Visible = healthColor(targetHudSmoothHP), 1, true

    local hpPctVal = hasRealTarget and floor(clamp(hpCur / max(hpMax, 1), 0, 1) * 100 + 0.5) or 75
    local hpTxt = ov("thHpTxt", "Text", 5)
    hpTxt.Text, hpTxt.Size, hpTxt.Font, hpTxt.Center, hpTxt.Outline = (hasRealTarget and not hasHP) and "HP: скрыто игрой" or string.format("%d / %d HP  (%d%%)", hpCur, hpMax, hpPctVal), 12, hudFont, false, true
    hpTxt.Color, hpTxt.Position, hpTxt.Transparency, hpTxt.Visible = WHITE, v2(x + 10, y + 63), 0.95, true
end

local kbLastTick = 0
local kbLabels, kbTags, kbWidthCache = {}, {}, {}
local function kbTag(optIdx, fallback)
    local o = Library and Library.Options and Library.Options[optIdx]
    local v = o and o.Value
    if v == "None" then return "[ON]" end
    return "[" .. (type(v) == "string" and v ~= "" and v or fallback) .. "]"
end
local KB_DEFS = {
    { function() return cfg().ESP.Enabled end, "ВХ (ESP)", "KeyESP", "None" },
    { function() return cfg().Aimbot.Enabled end, "Аимбот", "KeyAim", "None" },
    { function() return cfg().Aimbot.SilentAim end, "Silent Aim" },
    { function() return cfg().ESP.Skeleton end, "Скелет", "KeySkel", "None" },
    { function() return cfg().ESP.Chams end, "Чамсы врагов" },
    { function() return cfg().Afterimage.Enabled end, "Sandevistan" },
    { function() return cfg().ThirdPerson.Enabled end, "3-е лицо", "KeyTP", "None" },
    { function() return cfg().Crosshair.Enabled end, "Прицел" },
    { function() return cfg().Hitmarker.Enabled end, "Хитмаркер" },
    { function() return cfg().Overlay.TargetHUD end, "Target HUD" },
    { function() return cfg().Overlay.Speedometer end, "Спидометр" },
    { function() return cfg().Vignette.LowHP or cfg().Vignette.KillFlash end, "Виньетка" },
    { function() return cfg().World.SpeedFOV end, "Speed FOV" },
    { function() return cfg().Radar.Enabled end, "Мини-радар", "KeyRadar", "None" },
    { function() return cfg().LookingAlert.Enabled end, "Тревога взгляда" },
    { function() return cfg().FootstepRings.Enabled end, "Кольца шагов" },
    { function() return cfg().SelfChams.Enabled end, "Чамсы на себя" },
    { function() return cfg().ChinaHat.Enabled end, "Шляпа / Нимб" },
    { function() return cfg().PlayerAura.Enabled end, "Аура" },
    { function() return cfg().Satellites.Enabled end, "Спутники" },
    { function() return cfg().AnimeWings.Enabled end, "Крылья / Хвосты" },
    { function() return cfg().ParticleTrail.Enabled end, "Ленты (Trail)" },
    { function() return cfg().Overlay.SpeedLines end, "Линии скорости" },
    { function() return cfg().Movement.FlyEnabled end, "Полёт (Fly)", "KeyFly", "None" },
    { function() return cfg().Movement.SpeedEnabled end, "SpeedHack" },
    { function() return cfg().Movement.TPSpeedEnabled end, "TP SpeedHack" },
    { function() return cfg().Movement.VehSpeedEnabled end, "Vehicle Speed", "KeyVehSpeed", "None" },
    { function() return cfg().Movement.VehFlyEnabled end, "Vehicle Fly", "KeyVehFly", "None" },
    { function() return cfg().Movement.VehNoClip end, "Vehicle NoClip", "KeyVehNoClip", "None" },
    { function() return cfg().Movement.NoClip end, "NoClip", "KeyNoClip", "None" },
    { function() return cfg().Movement.AirFreeze end, "Air Freeze", "KeyAirFreeze", "None" },
    { function() return cfg().Movement.BhopEnabled end, "CS BunnyHop" },
    { function() return cfg().Movement.AirControl end, "Air Control" },
    { function() return cfg().Movement.GlideEnabled end, "Планирование" },
    { function() return cfg().Movement.WalkOnWater end, "Ходьба по воде" },
    { function() return cfg().Movement.DashEnabled end, "Рывок (Dash)", "KeyDash", "None" },
    { function() return cfg().Movement.ClickTPEnabled end, "Click TP", "KeyClickTP", "None" },
    { function() return cfg().Movement.SpiderEnabled end, "Spider (Стены)" },
    { function() return cfg().Movement.AntiVoid end, "Anti-Void" },
    { function() return cfg().Combat.DesyncEnabled end, "Desync AA", "KeyCmbDesync", "None" },
    { function() return cfg().Combat.StrafeEnabled end, "Target Strafe", "KeyCmbStrafe", "None" },
    { function() return cfg().Combat.MeleeBackTP end, "Melee Back-TP", "KeyCmbMelee", "None" },
    { function() return cfg().Combat.LookAtTarget end, "LookAt Target" },
    { function() return cfg().Combat.AutoPeek end, "Auto-Peek", "KeyCmbAutoPeek", "None" },
    { function() return cfg().Combat.FakeLag end, "Fake Lag", "KeyCmbFakeLag", "None" },
    { function() return cfg().Combat.LeanEnabled end, "Lean AA (Наклон)", "KeyCmbLean", "None" },
    { function() return cfg().Combat.CrouchEnabled end, "Crouch AA (Присед)", "KeyCmbCrouch", "None" },
    { function() return cfg().World.Fullbright end, "Fullbright" },
    { function() return cfg().Objects.Enabled end, "Object ESP" },
    { function() return cfg().Objects.PickMode end, "Выбор объектов (Pick)", "KeyObjPick", "None" },
    { function() return cfg().Grind and cfg().Grind.AutoFarmEnabled end, "Авто-фарм целей", "KeyAutoFarm", "None" },
    { function() return cfg().Grind and cfg().Grind.AutoPickupEnabled end, "Автоподбор лута", "KeyAutoPickup", "None" },
    { function() return cfg().Grind and cfg().Grind.AutoClickEnabled end, "Авто-кликер", "KeyAutoClick", "None" },
    { function() return cfg().Grind and cfg().Grind.PromptAuraEnabled end, "Аура промптов" },
    { function() return cfg().Grind and cfg().Grind.ClickAuraEnabled end, "Click Aura" },
    { function() return cfg().Grind and cfg().Grind.TimeSkipEnabled end, "Time Skip (Клиент)", "KeyTimeSkip", "None" },
    { function() return cfg().Grind and cfg().Grind.AutoRebirth end, "Auto Rebirth" },
}
local function updateKeybindsHUD()
    local O = cfg().Overlay
    if not O.Keybinds then
        if ovState.kb then hideGroup("kb") ovState.kb = false end
        kbLastTick = 0
        hudState.kbHeight = 0
        hudState.rects.kb = nil
        return
    end
    local now = clock()
    if ovState.kb and (not O.DragHUD) and hudState.drag ~= "kb" and now - kbLastTick < 0.12 then return end
    kbLastTick, ovState.kb = now, true

    local n = 0
    for _, def in ipairs(KB_DEFS) do
        if def[1]() then
            n += 1
            kbLabels[n] = def[2]
            kbTags[n] = def[3] and kbTag(def[3], def[4]) or "[ON]"
        end
    end

    local hudFont = C.FONTS[cfg().ESP.FontName] or 0
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or v2(1920, 1080)
    local w, h = 210, 26 + n * 18 + (n > 0 and 4 or 0)
    local x, y
    if O.KeybindsX and O.KeybindsX >= 0 and O.KeybindsY and O.KeybindsY >= 0 then
        x, y, hudState.kbHeight = clamp(floor(O.KeybindsX), 6, max(6, vp.X - w - 6)), clamp(floor(O.KeybindsY), 6, max(6, vp.Y - h - 6)), 0
    else
        x, y, hudState.kbHeight = 10, O.Watermark and 42 or 10, h
    end
    setHudRect("kb", x, y, w, h)
    local acc = O.Accent

    local bg = ov("kbBg", "Square", 1)
    bg.Position, bg.Size, bg.Filled = v2(x, y), v2(w, h), true
    bg.Color, bg.Transparency, bg.Visible = rgb(13, 14, 20), 0.8, true

    local bd = ov("kbBd", "Square", 2)
    bd.Position, bd.Size, bd.Filled, bd.Thickness = v2(x, y), v2(w, h), false, O.DragHUD and 1.5 or 1
    bd.Color, bd.Transparency, bd.Visible = O.DragHUD and acc or BLACK, O.DragHUD and 0.95 or 0.8, true

    local top = ov("kbTop", "Line", 3)
    top.From, top.To = v2(x, y), v2(x + w, y)
    top.Color, top.Thickness, top.Transparency, top.Visible = acc, 2, 1, true

    local hdr = ov("kbHdr", "Text", 4)
    hdr.Text, hdr.Size, hdr.Font, hdr.Center, hdr.Outline = "АКТИВНЫЕ МОДУЛИ", 13, hudFont, false, true
    hdr.Color, hdr.Position, hdr.Transparency, hdr.Visible = WHITE, v2(x + 8, y + 5), 1, true

    for i = 1, n do
        local ry = y + 25 + (i - 1) * 18
        local l = ov(KB_L[i], "Text", 4)
        l.Text, l.Size, l.Font, l.Center, l.Outline = kbLabels[i], 13, hudFont, false, true
        l.Color, l.Position, l.Transparency, l.Visible = C.GRAY, v2(x + 8, ry), 1, true

        local v, tag = ov(KB_R[i], "Text", 4), kbTags[i]
        v.Text, v.Size, v.Font, v.Center, v.Outline = tag, 12, hudFont, false, true
        local cKey = tostring(hudFont) .. ":" .. tag
        local tw = kbWidthCache[cKey]
        if not tw then
            local okb, bounds = pcall(readHudTB, v)
            tw = (okb and bounds and bounds.X > 0) and floor(bounds.X + 0.5) or floor(#tag * 7.2 + 0.5)
            if okb and bounds and bounds.X > 0 then kbWidthCache[cKey] = tw end
        end
        v.Color, v.Position, v.Transparency, v.Visible = acc, v2(x + w - 8 - tw, ry + 1), 1, true
    end
    for i = n + 1, 24 do
        local l = overlayObjs[KB_L[i]]; if l then l.Visible = false end
        local v = overlayObjs[KB_R[i]]; if v then v.Visible = false end
    end
end

return {
    updateCrosshair = updateCrosshair,
    updateHitmarker = updateHitmarker,
    updateVignette = updateVignette,
    updateSpeedometer = updateSpeedometer,
    updateSpeedLines = updateSpeedLines,
    updateWatermark = updateWatermark,
    updateTargetHUD = updateTargetHUD,
    updateKeybindsHUD = updateKeybindsHUD,
    setAimLocked = function(active, silent)
        ovState.aimActive = active == true
        ovState.aimSilent = silent == true
    end,
}
end)()

