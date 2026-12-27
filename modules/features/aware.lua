local Aware = (function()
local proximityState = {}
local proximityAudioObjects = {}
local proximityLastScan = 0

local function normalizeSoundId(value)
    local id = tostring(value or ""):match("%d+")
    if not id or id == "0" then return nil end
    return "rbxassetid://" .. id
end

local function playSoundWhenReady(sound, useLocal)
    local function trigger()
        if not sound.Parent then return end
        if useLocal then
            SoundService:PlayLocalSound(sound)
        else
            sound:Play()
        end
    end
    if sound.IsLoaded then
        trigger()
    else
        task.spawn(function()
            local t = clock()
            while not sound.IsLoaded and clock() - t < 2.5 do
                if not sound.Parent then return end
                task.wait(0.05)
            end
            if sound.IsLoaded and sound.Parent then
                trigger()
            end
        end)
    end
end

local function playProximitySound(targetRoot)
    local e = cfg().Proximity
    local raw = C.SOUND_PRESETS[e.SoundPreset] or e.SoundId
    local soundId = normalizeSoundId(raw)
    if not soundId then return end
    if e.SpatialSound and isPartValid(targetRoot) then
        local emitter = Instance.new("Part")
        emitter.Name = "GlupostLocalAudioEmitter"
        emitter.Size = Vector3.new(0.1, 0.1, 0.1)
        emitter.Transparency = 1
        emitter.Anchored, emitter.CanCollide, emitter.CanTouch, emitter.CanQuery = true, false, false, false
        emitter.CFrame = partCF(targetRoot)
        emitter.Parent = workspace
        local sound = Instance.new("Sound")
        sound.SoundId = soundId
        sound.Volume = clamp(e.Volume, 0, 2)
        sound.RollOffMode = Enum.RollOffMode.InverseTapered
        sound.RollOffMinDistance = 4
        sound.RollOffMaxDistance = math.max(80, e.Distance * 2)
        sound.EmitterSize = 3
        sound.Parent = emitter
        proximityAudioObjects[emitter] = true
        emitter.Destroying:Connect(function() proximityAudioObjects[emitter] = nil end)
        playSoundWhenReady(sound, false)
        Debris:AddItem(emitter, 8)
    else
        local sound = Instance.new("Sound")
        sound.SoundId = soundId
        sound.Volume = clamp(e.Volume, 0, 2)
        sound.Parent = SoundService
        proximityAudioObjects[sound] = true
        sound.Destroying:Connect(function() proximityAudioObjects[sound] = nil end)
        playSoundWhenReady(sound, true)
        Debris:AddItem(sound, 8)
    end
end

local function updateProximityAlert()
    local e = cfg().Proximity
    if not e.Enabled then
        table.clear(proximityState)
        return
    end
    local now = clock()
    if now - proximityLastScan < 0.12 then return end
    proximityLastScan = now
    local myChar = LP.Character
    local myRoot = getRootPart(myChar)
    local cam = workspace.CurrentCamera
    if not isPartValid(myRoot) or not cam then return end
    local esp = cfg().ESP
    local ignoreTeams = esp.SyncWithESP and esp.HideTeammates or e.IgnoreTeammates
    local maxDist = clamp(e.Distance, 5, 5000)
    local look = myRoot.CFrame.LookVector
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local char = getChar(plr)
            local root = getRootPart(char)
            local state = proximityState[plr] or { armed = true, last = 0 }
            proximityState[plr] = state
            if isPartValid(root) and (not ignoreTeams or not isTeammate(plr)) then
                local offset = root.Position - myRoot.Position
                local dist = offset.Magnitude
                if dist > maxDist + 12 then state.armed = true end
                local directional = true
                if dist > 0.01 then
                    local dot = look:Dot(offset.Unit)
                    if e.Direction == "Behind Only" then directional = dot <= -0.35
                    elseif e.Direction == "Front Only" then directional = dot >= 0.35 end
                end
                if dist <= maxDist and directional and state.armed and now - state.last >= e.Cooldown then
                    state.armed = false
                    state.last = now
                    playProximitySound(root)
                end
            else
                state.armed = true
            end
        end
    end
    for plr in pairs(proximityState) do
        if plr.Parent ~= Players then proximityState[plr] = nil end
    end
end

local lookAlertDirs = {}
local lookAlertCount = 0
local function sortLookDirs(a, b) return a.dist < b.dist end
local LA_BG_KEYS, LA_LN_KEYS, LA_TB_KEYS, LA_TL_KEYS = {}, {}, {}, {}
for idx = 1, 4 do
    LA_BG_KEYS[idx], LA_LN_KEYS[idx] = {}, {}
    LA_TB_KEYS[idx], LA_TL_KEYS[idx] = { "laTB_" .. idx .. "_1", "laTB_" .. idx .. "_2" }, { "laTL_" .. idx .. "_1", "laTL_" .. idx .. "_2" }
    for s = 1, 5 do
        LA_BG_KEYS[idx][s] = "laB_" .. idx .. "_" .. s
        LA_LN_KEYS[idx][s] = "laL_" .. idx .. "_" .. s
    end
end

local function updateLookingAlert()
    local L = cfg().LookingAlert
    if not L.Enabled then
        if ovState.la then hideGroup("la") ovState.la = false end
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then hideGroup("la") ovState.la = false return end
    ovState.la = true

    local esp = cfg().ESP
    local hideTeams = esp.SyncWithESP and esp.HideTeammates or L.HideTeammates
    local maxDist = clamp(L.MaxDistance, 20, 5000)
    local cosLimit = math.cos(math.rad(clamp(L.Angle, 3, 45)))

    lookAlertCount = 0
    for plr, rd in pairs(renderData) do
        if not (hideTeams and rd.team) and rd.distance and rd.distance <= maxDist then
            local d = playersData[plr]
            local head = rd.parts and (isPartValid(rd.parts.Head) and rd.parts.Head or rd.parts.HumanoidRootPart)
            if d and isPartValid(head) then
                local hpos = partPos(head)
                local toMe = cameraPos - hpos
                if toMe.Magnitude > 0.5 then
                    local dot = partCF(head).LookVector:Dot(toMe.Unit)
                    if dot >= cosLimit then
                        local visOk = (not L.RequireLoS) or isVisibleCached(d, head)
                        if visOk then
                            local toEnemy = -toMe.Unit
                            local dx = cameraCF.RightVector:Dot(toEnemy)
                            local dy = -cameraCF.UpVector:Dot(toEnemy)
                            lookAlertCount += 1
                            local slot = lookAlertDirs[lookAlertCount]
                            if not slot then
                                slot = { ang = 0, dist = 0, name = "" }
                                lookAlertDirs[lookAlertCount] = slot
                            end
                            slot.ang = math.atan2(dy, dx)
                            slot.dist = rd.distance
                            slot.name = Module.getName(plr, rd.parts and rd.parts.Character)
                        end
                    end
                end
            end
        end
    end
    for i = lookAlertCount + 1, #lookAlertDirs do
        lookAlertDirs[i].dist = math.huge
    end

    local count = lookAlertCount
    if count == 0 then
        hideGroup("la")
        return
    end
    if count > 1 then
        table.sort(lookAlertDirs, sortLookDirs)
    end

    local vp = cam.ViewportSize
    local center = Vector2.new(math.floor(vp.X * 0.5), math.floor(vp.Y * 0.5))
    local pulse = 0.72 + 0.28 * math.sin(clock() * 7)
    local radius = clamp(L.Radius or 76, 45, 180)
    local segs = 5
    local shown = math.min(count, 4)

    for idx = 1, shown do
        local baseA = lookAlertDirs[idx].ang
        local span = 0.52
        local startA = baseA - span * 0.5
        local step = span / segs
        for s = 1, segs do
            local a1 = startA + (s - 1) * step
            local a2 = a1 + step
            local p1 = center + Vector2.new(math.cos(a1) * radius, math.sin(a1) * radius)
            local p2 = center + Vector2.new(math.cos(a2) * radius, math.sin(a2) * radius)
            local bg = ov(LA_BG_KEYS[idx][s], "Line", 4)
            GuiOcclude.setLine(bg, p1, p2, BLACK, 5, pulse * 0.65)
            local ln = ov(LA_LN_KEYS[idx][s], "Line", 5)
            GuiOcclude.setLine(ln, p1, p2, L.Color, 2.5, pulse)
        end
        local tip = center + Vector2.new(math.cos(baseA) * (radius + 9), math.sin(baseA) * (radius + 9))
        local w1 = center + Vector2.new(math.cos(baseA - 0.14) * (radius + 1), math.sin(baseA - 0.14) * (radius + 1))
        local w2 = center + Vector2.new(math.cos(baseA + 0.14) * (radius + 1), math.sin(baseA + 0.14) * (radius + 1))
        for k = 1, 2 do
            local wp = k == 1 and w1 or w2
            local tbg = ov(LA_TB_KEYS[idx][k], "Line", 4)
            GuiOcclude.setLine(tbg, wp, tip, BLACK, 4.5, pulse * 0.65)
            local tln = ov(LA_TL_KEYS[idx][k], "Line", 5)
            GuiOcclude.setLine(tln, wp, tip, L.Color, 2, pulse)
        end
    end
    for idx = shown + 1, 4 do
        for s = 1, segs do
            local bg = overlayObjs[LA_BG_KEYS[idx][s]]; if bg then bg.Visible = false end
            local ln = overlayObjs[LA_LN_KEYS[idx][s]]; if ln then ln.Visible = false end
        end
        for k = 1, 2 do
            local tbg = overlayObjs[LA_TB_KEYS[idx][k]]; if tbg then tbg.Visible = false end
            local tln = overlayObjs[LA_TL_KEYS[idx][k]]; if tln then tln.Visible = false end
        end
    end

    local nearest = lookAlertDirs[1]
    local badge = ov("laTxt", "Text", 6)
    local badgeTxt = (count == 1)
        and string.format("СМОТРИТ: %s (%d ст)", utf8Trunc(nearest.name or "", 14), math.floor(nearest.dist or 0))
        or string.format("НА ВАС СМОТРЯТ: %d (ближ. %s)", count, utf8Trunc(nearest.name or "", 12))
    badge.OutlineColor = BLACK
    GuiOcclude.setText(badge, Vector2.new(center.X, center.Y - radius - 24), badgeTxt, 14, C.FONTS[cfg().ESP.FontName] or 0, L.Color, pulse, true, true)
end

local stepState = {}
local stepRings = {}
local DOWN_10 = Vector3.new(0, -10, 0)
local UP_005 = Vector3.new(0, 0.05, 0)
local DEF_DROP = Vector3.new(0, 2.8, 0)

local function clearStepRings()
    for _, r in ipairs(stepRings) do freeRing(r) end
    tclear(stepRings)
end

local function spawnStepRing(pos, maxR, life, col, thick, maxCount)
    while #stepRings >= maxCount do freeRing(tremove(stepRings, 1)) end
    tinsert(stepRings, {
        pos = pos, born = clock(), life = life, maxR = maxR, col = col,
        glowCol = col:Lerp(WHITE, 0.35), thick = thick,
        glow = {}, lines = {}, glow2 = {}, lines2 = {},
    })
end

local stepVisParams = RaycastParams.new()
stepVisParams.FilterType = visParams.FilterType
local stepIgnore = {}

local function enemyGroundPos(char, root)
    local origin = partPos(root)
    tclear(stepIgnore)
    stepIgnore[1] = char
    if workspace.CurrentCamera then stepIgnore[2] = workspace.CurrentCamera end
    stepVisParams.FilterDescendantsInstances = stepIgnore
    local res = rawRay(origin, DOWN_10, stepVisParams)
    return res and (res.Position + UP_005) or (origin - DEF_DROP)
end

local function updateFootstepRings()
    local F = cfg().FootstepRings
    if not F.Enabled then
        if #stepRings > 0 then clearStepRings() end
        tclear(stepState)
        return
    end
    local cam = workspace.CurrentCamera
    if not cam then clearStepRings() return end

    local esp = cfg().ESP
    local hideTeams = esp.SyncWithESP and esp.HideTeammates or F.HideTeammates
    local maxDist = clamp(F.MaxDistance, 20, 1500)
    local maxCount = clamp(floor(F.MaxRings or 10), 4, 24)
    local baseR = clamp(F.MaxRadius or 3.8, 1.5, 10)
    local life = clamp(F.Lifetime or 0.65, 0.2, 1.8)
    local isPulse, now = (F.Style or "Pulse") ~= "Solid", clock()

    for plr, rd in pairs(renderData) do
        if not (hideTeams and rd.team) and rd.distance and rd.distance <= maxDist and rd.parts then
            local hum, root, char = rd.parts.humanoid, rd.parts.HumanoidRootPart, rd.parts.Character
            local _, _, alive = Module.getHealth(char, hum)
            if alive and isPartValid(root) and char then
                local st, curFloor = stepState[plr], (hum and hum.FloorMaterial or Enum.Material.Plastic)
                if not st then
                    stepState[plr] = { lastFloor = curFloor, lastStep = now }
                else
                    local vel = root.AssemblyLinearVelocity or root.Velocity
                    local horiz = v3(vel.X, 0, vel.Z).Magnitude
                    local landed = (st.lastFloor == Enum.Material.Air and curFloor ~= Enum.Material.Air)
                    if landed and now - st.lastStep >= 0.16 then
                        st.lastStep = now
                        spawnStepRing(enemyGroundPos(char, root), baseR * 1.32, life * 1.15, F.Color, 1.8, maxCount)
                    elseif curFloor ~= Enum.Material.Air and horiz > 6 then
                        local cadence = clamp(5.5 / horiz, 0.22, 0.52)
                        if now - st.lastStep >= cadence then
                            st.lastStep = now
                            spawnStepRing(enemyGroundPos(char, root), baseR * clamp(horiz / 20, 0.75, 1.2), life, F.Color, 1.4, maxCount)
                        end
                    end
                    st.lastFloor = curFloor
                end
            end
        end
    end

    for plr in pairs(stepState) do
        if not renderData[plr] then stepState[plr] = nil end
    end

    for i = #stepRings, 1, -1 do
        local r = stepRings[i]
        local elapsed = now - r.born
        if elapsed >= r.life then
            freeRing(r)
            tremove(stepRings, i)
        else
            local t = elapsed / r.life
            local ease = 1 - (1 - t) * (1 - t)
            local curR = 0.4 + (r.maxR - 0.4) * ease
            local distFade = clamp(1 - (r.pos - cameraPos).Magnitude / max(maxDist * 1.15, 1), 0.2, 0.9)
            local alpha = (1 - t) * distFade
            Fx.drawWorldRing(cam, r.pos, curR, t * 0.9, C.STEP_SEGMENTS, r.glow, r.lines, r.col, r.glowCol, alpha, r.thick)
            if isPulse and t > 0.10 then
                local t2 = clamp((t - 0.10) / 0.90, 0, 1)
                local ease2 = 1 - (1 - t2) * (1 - t2)
                local curR2 = 0.25 + (r.maxR * 0.72 - 0.25) * ease2
                local alpha2 = (1 - t2) * distFade * 0.62
                Fx.drawWorldRing(cam, r.pos, curR2, -t * 0.8, C.STEP_SEGMENTS, r.glow2, r.lines2, r.glowCol, r.col, alpha2, math.max(1, r.thick * 0.75))
            else
                if r.glow2 then for _, o in ipairs(r.glow2) do o.Visible = false end end
                if r.lines2 then for _, o in ipairs(r.lines2) do o.Visible = false end end
            end
        end
    end
end

return {
    updateProximityAlert = updateProximityAlert, updateLookingAlert = updateLookingAlert,
    updateFootstepRings = updateFootstepRings, stepRings = stepRings,
    playProximitySound = playProximitySound, normalizeSoundId = normalizeSoundId,
    cleanup = function()
        table.clear(proximityState)
        table.clear(lookAlertDirs)
        table.clear(stepState)
        clearStepRings()
        for obj in pairs(proximityAudioObjects) do safeDestroy(obj) end
        table.clear(proximityAudioObjects)
    end,
}
end)()

local Library, Options, Toggles = nil, nil, nil

