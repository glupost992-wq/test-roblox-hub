local DamageFX = (function()
local damagePopups = {}
local killBursts = {}
local hitmarkerState = { born = -99, isKill = false, killFlashBorn = -99 }

local function spawnKillBurst(pos, col)
    while #killBursts >= 6 do
        local old = table.remove(killBursts, 1)
        for _, o in ipairs(old.lines) do poolPut("Line", o) end
    end
    local dirs, lines = {}, {}
    for s = 1, 10 do
        local phi = (s - 1) * 0.6283 + (math.random() - 0.5) * 0.35
        local vy = -0.35 + math.random() * 1.35
        local v = v3(math.cos(phi), vy, math.sin(phi)).Unit
        dirs[s] = v
        local ln = poolGet("Line")
        pcall(function() ln.ZIndex = 7 end)
        lines[s] = ln
    end
    for r = 1, 12 do
        local ln = poolGet("Line")
        pcall(function() ln.ZIndex = 6 end)
        lines[10 + r] = ln
    end
    table.insert(killBursts, {
        pos = pos,
        col = col,
        born = clock(),
        life = 0.58,
        dirs = dirs,
        lines = lines,
    })
end

local function trackDamagePopup(plr, d, parts)
    local head = parts and parts.Head
    local cur, _, _, hasHP = Module.getHealth(parts and parts.Character, parts and parts.humanoid)
    if not hasHP or not isPartValid(head) then
        if d then d._lastHP = nil end
        return
    end
    local wantDmg = cfg().ESP.DamageNumbers
    local wantHit = cfg().Hitmarker.Enabled or cfg().Hitmarker.KillEffect or cfg().Vignette.KillFlash
    if not wantDmg and not wantHit then
        d._lastHP = cur
        return
    end
    if d._lastHP and d._lastHP > 0 and (cur < d._lastHP - 0.5 or cur <= 0) then
        local dmg = math.floor(d._lastHP - cur + 0.5)
        if wantDmg and dmg > 0 then
            if #damagePopups >= C.MAX_DMG_POPUPS then
                local old = table.remove(damagePopups, 1)
                poolPut("Text", old.text)
            end
            local isCrit = dmg >= 35
            local t = poolGet("Text")
            pcall(function() t.ZIndex = 7 end)
            t.Center, t.Outline, t.OutlineColor = true, true, BLACK
            t.Font = C.FONTS[cfg().ESP.FontName] or 0
            local baseSz = cfg().ESP.TextSize + (isCrit and 5 or 2)
            t.Size = baseSz
            local jx = (math.random() - 0.5) * 1.4
            local jz = (math.random() - 0.5) * 1.4
            table.insert(damagePopups, {
                worldPos = partPos(head) + Vector3.new(jx, 1.3, jz),
                vx = (math.random() - 0.5) * 1.8,
                vz = (math.random() - 0.5) * 1.8,
                isCrit = isCrit,
                baseSize = baseSz,
                str = isCrit and ("-" .. tostring(dmg) .. "!") or ("-" .. tostring(dmg)),
                born = clock(),
                life = isCrit and 1.2 or 1.05,
                text = t,
            })
        end
        if wantHit then
            local delta = partPos(head) - cameraPos
            local dist = delta.Magnitude
            local rd = renderData[plr]
            local aimed = dist > 0.1 and dist <= 5000 and cameraCF.LookVector:Dot(delta.Unit) >= 0.88
            if aimed or (rd and rd.priority) then
                local now = clock()
                if cfg().Hitmarker.Enabled then
                    hitmarkerState.born = now
                    hitmarkerState.isKill = (cur <= 0)
                end
                if cfg().Vignette.KillFlash and cur <= 0 then
                    hitmarkerState.killFlashBorn = now
                end
                if cfg().Hitmarker.KillEffect and cur <= 0 then
                    spawnKillBurst(partPos(head), cfg().Hitmarker.KillColor)
                end
            end
        end
    end
    d._lastHP = cur
end

local function destroyDamagePopups()
    for _, p in ipairs(damagePopups) do
        poolPut("Text", p.text)
    end
    table.clear(damagePopups)
    for _, kb in ipairs(killBursts) do
        for _, o in ipairs(kb.lines) do poolPut("Line", o) end
    end
    table.clear(killBursts)
end

local function updateKillBursts()
    if #killBursts == 0 then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local now, ringStep = clock(), (math.pi * 2) / 12
    for i = #killBursts, 1, -1 do
        local kb = killBursts[i]
        local elapsed = now - kb.born
        if elapsed >= kb.life then
            for _, o in ipairs(kb.lines) do poolPut("Line", o) end
            tremove(killBursts, i)
        else
            local prog = elapsed / kb.life
            local ease = 1 - (1 - prog) * (1 - prog)
            local alpha = 1 - prog
            local flashCol = WHITE:Lerp(kb.col, clamp(prog * 2.6, 0, 1))
            local rayTh = 2.8 - prog * 1.4
            local ringTh = 2.2 - prog * 0.9
            local r0 = 0.4 + ease * 3.2
            local r1 = r0 + 1.75 * (1 - prog * 0.45)
            for s = 1, 10 do
                local dir = kb.dirs[s]
                local pA, pB = clipSegmentScreen(cam, kb.pos + dir * r0, kb.pos + dir * r1, 0.20)
                local ln = kb.lines[s]
                if pA and pB then
                    GuiOcclude.setLine(ln, pA, pB, flashCol, rayTh, alpha)
                else
                    ln.Visible = false
                end
            end
            local ringR, ringCol = 0.6 + ease * 4.5, WHITE:Lerp(kb.col, clamp(0.25 + prog * 0.75, 0, 1))
            local prevW, firstW = nil, nil
            for r = 0, 11 do
                local ang = prog * 1.65 + r * ringStep
                local wp = kb.pos + v3(cos(ang) * ringR, sin(ang) * ringR * 0.24, sin(ang) * ringR)
                if r == 0 then
                    firstW = wp
                else
                    local ln = kb.lines[10 + r]
                    local pA, pB = clipSegmentScreen(cam, prevW, wp, 0.20)
                    if pA and pB then
                        GuiOcclude.setLine(ln, pA, pB, ringCol, ringTh, alpha * 0.88)
                    else
                        ln.Visible = false
                    end
                end
                prevW = wp
            end
            local lastLn = kb.lines[22]
            local pA, pB = clipSegmentScreen(cam, prevW, firstW, 0.20)
            if pA and pB then
                GuiOcclude.setLine(lastLn, pA, pB, ringCol, ringTh, alpha * 0.88)
            else
                lastLn.Visible = false
            end
        end
    end
end

local function updateDamagePopups()
    updateKillBursts()
    if #damagePopups == 0 then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local now, col, showDmg = clock(), cfg().ESP.Colors.Damage, cfg().ESP.DamageNumbers
    for i = #damagePopups, 1, -1 do
        local p = damagePopups[i]
        local elapsed = now - p.born
        if elapsed >= p.life or not showDmg then
            poolPut("Text", p.text)
            tremove(damagePopups, i)
        else
            local prog = elapsed / p.life
            local sp = cam:WorldToViewportPoint(p.worldPos + v3(p.vx * elapsed, elapsed * 2.4 - elapsed * elapsed * 0.75, p.vz * elapsed))
            if sp.Z > 0.1 then
                local t = p.text
                t.Outline, t.OutlineColor = true, BLACK
                GuiOcclude.setText(t, v2(floor(sp.X + 0.5), floor(sp.Y + 0.5)), p.str, p.baseSize, C.FONTS[cfg().ESP.FontName] or 0, p.isCrit and rgb(255, 215, 70):Lerp(col, 0.35) or col, 1 - prog * prog, true, true)
            else
                p.text.Visible = false
            end
        end
    end
end

return {
    hitmarkerState = hitmarkerState,
    track = trackDamagePopup,
    destroy = destroyDamagePopups,
    update = updateDamagePopups,
}
end)()

local overlayObjs = {}
local ovState = { rd = false, xh = false, wm = false, la = false, th = false, kb = false, hm = false, sp = false, vg = false, sl = false, aimActive = false, aimSilent = false }

local function ov(name, cls, z)
    local o = overlayObjs[name]
    if not o then
        o = Drawing.new(cls)
        overlayObjs[name] = o
        if z then pcall(function() o.ZIndex = z end) end
    end
    return o
end

local function hideGroup(prefix)
    for name, o in pairs(overlayObjs) do
        if name:sub(1, #prefix) == prefix then o.Visible = false end
    end
end

