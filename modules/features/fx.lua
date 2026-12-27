local Fx = (function()
local selfChamsHighlight, selfChamsCharacter
local selfVmHighlights = {}
local scSavedParts, scSavedDecals, scSavedClothes, scSavedMeshes, scSavedSurf, scSavedBody = {}, {}, {}, {}, {}, {}
local scSeenParts, scSeenDecals, scSeenClothes, scSeenMeshes, scSeenSurf, scSeenBody = {}, {}, {}, {}, {}, {}
local scHasSaved, scForceScan, scLastScan = false, true, 0
local scLastChar, scLastStyle, scLastTools, scLastVM = nil, nil, nil, nil
local scChildConn, scChildRemConn = nil, nil
local vmActiveMap = {}
local auraAttachment, auraEmitter, auraLight
local trailObjects, trailAttachments, trailEmitters, trailOrbitPairs = {}, {}, {}, {}
local trailModeCur, trailPatternCur, trailSparksCur, trailWidthCur = nil, nil, nil, nil
local afterimages, afterArcLines = {}, {}
local lastAfterimage = 0
local lastEffectCharacter
local auraDrawOuter, auraDrawGlow, auraDrawInner, auraDrawNodes = {}, {}, {}, {}
local auraAngle = 0
local hatLines, hatGlow, hatTris, hatNodes = {}, {}, {}, {}
local hatPts, hatZ, hatOk, crownBasePts, crownTipPts = {}, {}, {}, {}, {}
local lastHatShape = nil
local jumpRings = {}
local lastFloorMaterial = nil
local lastJumpTime = 0
local satItems, satShapeCur, satCountCur, satSizeCur = {}, nil, 0, 0
local wingItems, wingShapeCur, wingSizeCur = {}, nil, 0
local auraSeqC1, auraSeqC2, auraSeq = nil, nil, nil
local trailSeqC1, trailSeqC2, trailSeq = nil, nil, nil
local DOWN_14 = Vector3.new(0, -14, 0)
local UP_005 = Vector3.new(0, 0.05, 0)
local DEF_DROP = Vector3.new(0, 2.8, 0)
local VEC3_ONE = Vector3.new(1, 1, 1)
local groundParams = RaycastParams.new()
groundParams.FilterType = visParams.FilterType
local groundIgnore, lastGroundChar, lastGroundCam = {}, nil, nil

local function colorDelta(a, b)
    return abs(a.R - b.R) + abs(a.G - b.G) + abs(a.B - b.B)
end

local function selfChamsColor(t)
    local e = cfg().SelfChams
    local style = e.Style
    local spd = math.max(e.AnimationSpeed or 0.9, 0)
    local phase = t * spd

    if style == "Custom" then
        return e.FillColor, e.OutlineColor
    elseif style == "Obsidian" then
        local shimmer = (math.sin(phase * 1.4) + 1) * 0.5
        return Color3.fromRGB(22, 24, 34), Color3.fromRGB(175, 220, 255):Lerp(WHITE, shimmer * 0.45)
    elseif style == "Liquid Glass" or style == "Glass" or style == "Energy Rim" or style == "Scanline" or style == "ForceField" or style == "Pulse" then
        local h, s, v = e.FillColor:ToHSV()
        local w1 = (math.sin(phase * 1.45) + 1) * 0.5
        local w2 = (math.sin(phase * 2.35 + 1.3) + 1) * 0.5
        local prism = Color3.fromHSV((h + 0.16 * math.sin(phase * 0.85) + 0.08) % 1, clamp(s * 0.85 + 0.20, 0.35, 1), clamp(v * 0.95 + 0.10, 0.65, 1))
        local baseTint = e.FillColor:Lerp(prism, 0.35 + w1 * 0.45):Lerp(e.OutlineColor, w2 * 0.28)
        local rim = e.OutlineColor:Lerp(prism, 0.30 + w2 * 0.45):Lerp(WHITE, 0.15 + w1 * 0.30)
        return baseTint, rim
    end
    return styleColors(style, e.FillColor, spd)
end

local function restoreSinglePart(p, orig)
    if p and p.Parent then
        pcall(function()
            p.Material = orig.mat
            p.Color = orig.col
            p.Transparency = orig.tr
            p.Reflectance = orig.refl
            p.CastShadow = orig.cast
            if orig.tex ~= nil and p:IsA("MeshPart") then
                p.TextureID = orig.tex
            end
        end)
    end
end

local function restoreSelfMaterials()
    for p, orig in pairs(scSavedParts) do
        restoreSinglePart(p, orig)
    end
    table.clear(scSavedParts)

    for d, origTr in pairs(scSavedDecals) do
        if d and d.Parent then pcall(function() d.Transparency = origTr end) end
    end
    table.clear(scSavedDecals)

    for obj, orig in pairs(scSavedClothes) do
        if obj and obj.Parent then pcall(function() obj[orig.prop] = orig.val end) end
    end
    table.clear(scSavedClothes)

    for m, orig in pairs(scSavedMeshes) do
        if m and m.Parent then
            pcall(function()
                m.TextureId = orig.tex
                m.VertexColor = orig.vc
            end)
        end
    end
    table.clear(scSavedMeshes)

    for sa, origParent in pairs(scSavedSurf) do
        if origParent and origParent.Parent then
            pcall(function() sa.Parent = origParent end)
        else
            safeDestroy(sa)
        end
    end
    table.clear(scSavedSurf)

    for bc, orig in pairs(scSavedBody) do
        if bc and bc.Parent then
            pcall(function()
                bc.HeadColor3 = orig.head
                bc.TorsoColor3 = orig.torso
                bc.LeftArmColor3 = orig.la
                bc.RightArmColor3 = orig.ra
                bc.LeftLegColor3 = orig.ll
                bc.RightLegColor3 = orig.rl
            end)
        end
    end
    table.clear(scSavedBody)
    scHasSaved = false
end

local function clearScCharConns()
    if scChildConn then safeDestroy(scChildConn) scChildConn = nil end
    if scChildRemConn then safeDestroy(scChildRemConn) scChildRemConn = nil end
    scLastChar = nil
end

local function destroySelfChams()
    if selfChamsHighlight then safeDestroy(selfChamsHighlight) end
    selfChamsHighlight, selfChamsCharacter = nil, nil
    for _, hl in pairs(selfVmHighlights) do safeDestroy(hl) end
    table.clear(selfVmHighlights)
    clearScCharConns()
    scForceScan = true
    restoreSelfMaterials()
end

local function hideRingDrawings()
    for _, o in ipairs(auraDrawGlow) do o.Visible = false end
    for _, o in ipairs(auraDrawOuter) do o.Visible = false end
    for _, o in ipairs(auraDrawInner) do o.Visible = false end
    for _, o in ipairs(auraDrawNodes) do o.Visible = false end
end

local function clearAura()
    safeDestroy(auraAttachment)
    safeDestroy(auraLight)
    auraAttachment, auraEmitter, auraLight = nil, nil, nil
    auraSeqC1, auraSeqC2, auraSeq = nil, nil, nil
    for _, o in ipairs(auraDrawGlow) do poolPut("Line", o) end
    for _, o in ipairs(auraDrawOuter) do poolPut("Line", o) end
    for _, o in ipairs(auraDrawInner) do poolPut("Line", o) end
    for _, o in ipairs(auraDrawNodes) do poolPut("Circle", o) end
    table.clear(auraDrawGlow)
    table.clear(auraDrawOuter)
    table.clear(auraDrawInner)
    table.clear(auraDrawNodes)
end

local trailCoreObjects, trailCoreSeq = {}, nil

local function clearTrail()
    for _, tr in ipairs(trailObjects) do safeDestroy(tr) end
    for _, tr in ipairs(trailCoreObjects) do safeDestroy(tr) end
    for _, em in ipairs(trailEmitters) do safeDestroy(em) end
    for _, a in ipairs(trailAttachments) do safeDestroy(a) end
    table.clear(trailObjects)
    table.clear(trailCoreObjects)
    table.clear(trailEmitters)
    table.clear(trailAttachments)
    table.clear(trailOrbitPairs)
    trailModeCur, trailPatternCur, trailSparksCur, trailWidthCur = nil, nil, nil, nil
    trailSeqC1, trailSeqC2, trailSeq, trailCoreSeq = nil, nil, nil, nil
end

local function clearAfterimages()
    for _, item in ipairs(afterimages) do
        safeDestroy(item.model)
    end
    table.clear(afterimages)
    for _, ln in ipairs(afterArcLines) do poolPut("Line", ln) end
    table.clear(afterArcLines)
end

local function clearHat()
    for _, o in ipairs(hatGlow) do poolPut("Line", o) end
    for _, o in ipairs(hatLines) do poolPut("Line", o) end
    for _, o in ipairs(hatTris) do poolPut("Triangle", o) end
    for _, o in ipairs(hatNodes) do poolPut("Circle", o) end
    table.clear(hatGlow)
    table.clear(hatLines)
    table.clear(hatTris)
    table.clear(hatNodes)
    lastHatShape = nil
end

local function hideHat()
    for _, o in ipairs(hatGlow) do o.Visible = false end
    for _, o in ipairs(hatLines) do o.Visible = false end
    for _, o in ipairs(hatTris) do o.Visible = false end
    for _, o in ipairs(hatNodes) do o.Visible = false end
end

local function clearJumpRings()
    for _, r in ipairs(jumpRings) do freeRing(r) end
    tclear(jumpRings)
end

local function clearSatellites()
    for _, item in ipairs(satItems) do
        safeDestroy(item.part)
    end
    tclear(satItems)
    satShapeCur, satCountCur, satSizeCur = nil, 0, 0
end

local function clearAnimeWings()
    for _, seg in ipairs(wingItems) do
        safeDestroy(seg.part)
    end
    tclear(wingItems)
    wingItems._chains = nil
    wingItems._trailCols = nil
    wingItems._baseOrb = nil
    wingShapeCur, wingSizeCur = nil, 0
end

local function clearLocalEffects()
    clearAura()
    clearTrail()
    clearAfterimages()
    clearHat()
    clearJumpRings()
    clearSatellites()
    clearAnimeWings()
    lastEffectCharacter = nil
    lastFloorMaterial = nil
end

local AURA_EM_DEF = {
    Name = "GlupostAuraParticles", Rate = 22, LifeMin = 0.65, LifeMax = 1.25, SpdMin = 1.2, SpdMax = 3.0,
    Accel = v3(0, 2.2, 0), Drag = 1.6,
    Size = { {0, 0}, {0.25, 0.22}, {1, 0} }, Tr = { {0, 0.1}, {1, 1} },
}
local function ensureAuraParticles(root)
    if auraAttachment and auraAttachment.Parent == root then return end
    safeDestroy(auraAttachment)
    auraSeq = nil
    local att = Instance.new("Attachment")
    att.Name, att.Position, att.Parent = "GlupostAuraAttachment", v3(0, 0.25, 0), root
    auraAttachment = att
    auraEmitter = makeEmitter(att, AURA_EM_DEF)
end

local function ensureAuraLight(root)
    if auraLight and auraLight.Parent == root then return end
    safeDestroy(auraLight)
    local pl = Instance.new("PointLight")
    pl.Name, pl.Shadows, pl.Brightness, pl.Range, pl.Parent = "GlupostAuraLight", false, 1.6, 10, root
    auraLight = pl
end

local TRAIL_PATTERNS = {
    Smooth = {
        br = 2.6, coreBr = 4.6, wScale = 1.0, mode = Enum.TextureMode.Stretch,
        w = { {0, 0.72}, {0.14, 1.0}, {0.55, 0.58}, {1, 0} },
        cw = { {0, 0.34}, {0.16, 0.42}, {0.58, 0.18}, {1, 0} },
        t = { {0, 0.32}, {0.35, 0.56}, {0.75, 0.84}, {1, 1} },
        ct = { {0, 0.02}, {0.42, 0.24}, {0.8, 0.72}, {1, 1} },
    },
    Pulse = {
        br = 3.0, coreBr = 5.2, wScale = 1.08, mode = Enum.TextureMode.Stretch,
        w = { {0, 0.65}, {0.2, 1.0}, {0.42, 0.58}, {0.66, 0.88}, {1, 0} },
        cw = { {0, 0.30}, {0.2, 0.44}, {0.42, 0.22}, {0.66, 0.36}, {1, 0} },
        t = { {0, 0.26}, {0.25, 0.58}, {0.5, 0.34}, {0.78, 0.78}, {1, 1} },
        ct = { {0, 0.02}, {0.35, 0.35}, {0.6, 0.16}, {0.85, 0.75}, {1, 1} },
    },
    Starlight = {
        br = 3.4, coreBr = 5.5, wScale = 1.15, mode = Enum.TextureMode.Wrap,
        tex = "rbxasset://textures/particles/sparkles_main.dds", tlen = 1.8,
        w = { {0, 0.88}, {0.22, 1.0}, {0.65, 0.52}, {1, 0} },
        cw = { {0, 0.36}, {0.22, 0.42}, {0.65, 0.18}, {1, 0} },
        t = { {0, 0.22}, {0.5, 0.52}, {1, 1} },
        ct = { {0, 0.02}, {0.5, 0.32}, {1, 1} },
    },
    Blade = {
        br = 3.2, coreBr = 5.6, wScale = 1.25, mode = Enum.TextureMode.Stretch,
        w = { {0, 0.40}, {0.12, 1.0}, {0.48, 0.52}, {1, 0} },
        cw = { {0, 0.18}, {0.12, 0.46}, {0.48, 0.20}, {1, 0} },
        t = { {0, 0.22}, {0.32, 0.45}, {0.72, 0.78}, {1, 1} },
        ct = { {0, 0}, {0.28, 0.16}, {0.72, 0.68}, {1, 1} },
    },
    ["Neon Core"] = {
        br = 3.6, coreBr = 6.0, wScale = 1.10, mode = Enum.TextureMode.Stretch,
        w = { {0, 0.90}, {0.2, 1.0}, {0.72, 0.64}, {1, 0} },
        cw = { {0, 0.42}, {0.25, 0.48}, {0.72, 0.26}, {1, 0} },
        t = { {0, 0.30}, {0.55, 0.54}, {1, 1} },
        ct = { {0, 0}, {0.6, 0.16}, {1, 1} },
    },
    Chakra = {
        br = 3.5, coreBr = 5.8, wScale = 1.32, mode = Enum.TextureMode.Stretch,
        w = { {0, 0.78}, {0.16, 1.0}, {0.42, 0.68}, {0.68, 0.82}, {1, 0} },
        cw = { {0, 0.34}, {0.16, 0.46}, {0.42, 0.28}, {0.68, 0.34}, {1, 0} },
        t = { {0, 0.24}, {0.45, 0.48}, {0.8, 0.78}, {1, 1} },
        ct = { {0, 0}, {0.48, 0.22}, {0.82, 0.68}, {1, 1} },
    },
    ["Slash Arc"] = {
        br = 3.8, coreBr = 6.2, wScale = 1.45, mode = Enum.TextureMode.Stretch,
        w = { {0, 0.32}, {0.14, 1.0}, {0.42, 0.62}, {0.75, 0.24}, {1, 0} },
        cw = { {0, 0.14}, {0.14, 0.46}, {0.45, 0.22}, {1, 0} },
        t = { {0, 0.20}, {0.28, 0.42}, {0.68, 0.75}, {1, 1} },
        ct = { {0, 0}, {0.22, 0.12}, {0.65, 0.64}, {1, 1} },
    },
}
local TRAIL_SPARK_DEF = {
    Name = "GlupostTrailSparks", Rate = 18, LifeMin = 0.26, LifeMax = 0.58, SpdMin = 0.4, SpdMax = 1.6,
    Drag = 2.4, Size = { {0, 0}, {0.2, 0.16}, {1, 0} }, Tr = { {0, 0.12}, {1, 1} },
}

local function makeRibbonPair(parentPart, posA, posB, lifetime, pattern, withSparks)
    local a0 = Instance.new("Attachment")
    a0.Name, a0.Position, a0.Parent = "GlupostTrailA", posA, parentPart
    local a1 = Instance.new("Attachment")
    a1.Name, a1.Position, a1.Parent = "GlupostTrailB", posB, parentPart
    local pat = TRAIL_PATTERNS[pattern] or TRAIL_PATTERNS.Smooth

    -- Soft outer bloom ribbon
    local trOuter = Instance.new("Trail")
    trOuter.Name, trOuter.Enabled = "GlupostEnergyRibbon", false
    trOuter.Attachment0, trOuter.Attachment1 = a0, a1
    trOuter.FaceCamera, trOuter.LightEmission, trOuter.LightInfluence = true, 1, 0
    trOuter.MinLength, trOuter.Lifetime = 0.02, lifetime
    trOuter.Brightness, trOuter.TextureMode = pat.br, pat.mode
    if pat.tex then trOuter.Texture, trOuter.TextureLength = pat.tex, pat.tlen end
    trOuter.WidthScale, trOuter.Transparency = numSeq(pat.w), numSeq(pat.t)
    trOuter.Parent = parentPart

    -- Bright inner laser core ribbon sharing attachments
    local trCore = Instance.new("Trail")
    trCore.Name, trCore.Enabled = "GlupostEnergyCore", false
    trCore.Attachment0, trCore.Attachment1 = a0, a1
    trCore.FaceCamera, trCore.LightEmission, trCore.LightInfluence = true, 1, 0
    trCore.MinLength, trCore.Lifetime = 0.02, lifetime * 0.88
    trCore.Brightness, trCore.TextureMode = pat.coreBr, Enum.TextureMode.Stretch
    trCore.WidthScale, trCore.Transparency = numSeq(pat.cw), numSeq(pat.ct)
    trCore.Parent = parentPart

    if withSparks then
        tinsert(trailEmitters, makeEmitter(a0, TRAIL_SPARK_DEF))
    end
    tinsert(trailAttachments, a0)
    tinsert(trailAttachments, a1)
    tinsert(trailObjects, trOuter)
    tinsert(trailCoreObjects, trCore)
    return a0, a1
end

local function trailLimb(char, root, n1, n2, fbOff, limbOff, hw, lifetime, pattern, withSparks, kind)
    local p = char:FindFirstChild(n1) or char:FindFirstChild(n2) or root
    local off = (p == root) and fbOff or limbOff
    local a0, a1 = makeRibbonPair(p, off + v3(0, hw, 0), off - v3(0, hw, 0), lifetime, pattern, withSparks)
    return a0, a1, off, p
end

local function ensureTrail(char, root, mode, pattern, width, lifetime, withSparks)
    if #trailObjects > 0 and trailModeCur == mode and trailPatternCur == pattern
        and trailSparksCur == withSparks and trailWidthCur and abs(trailWidthCur - width) <= 0.005 then
        local valid = true
        for _, tr in ipairs(trailObjects) do
            if not tr or not tr.Parent then valid = false break end
        end
        if valid then return end
    end
    clearTrail()
    trailModeCur, trailPatternCur, trailSparksCur, trailWidthCur = mode, pattern, withSparks, width
    local pat = TRAIL_PATTERNS[pattern] or TRAIL_PATTERNS.Smooth
    local hw = clamp(width or 0.16, 0.05, 0.6) * 0.68 * (pat.wScale or 1)
    if mode == "Hands" or mode == "Full" then
        local a0, a1, base = trailLimb(char, root, "LeftHand", "Left Arm", v3(-1.35, 0.15, 0), v3(0, -0.22, 0), hw, lifetime, pattern, withSparks)
        trailOrbitPairs[#trailOrbitPairs + 1] = { a0 = a0, a1 = a1, phase = 0, hw = hw, kind = "LimbWisp", base = base, rad = 0.22 }
        local b0, b1, base2 = trailLimb(char, root, "RightHand", "Right Arm", v3(1.35, 0.15, 0), v3(0, -0.22, 0), hw, lifetime, pattern, withSparks)
        trailOrbitPairs[#trailOrbitPairs + 1] = { a0 = b0, a1 = b1, phase = math.pi, hw = hw, kind = "LimbWisp", base = base2, rad = 0.22 }
    end
    if mode == "Feet" or mode == "Full" then
        local a0, a1, base = trailLimb(char, root, "LeftFoot", "Left Leg", v3(-0.55, -2.5, 0), v3(0, -0.12, 0), hw * 0.9, lifetime, pattern, withSparks)
        trailOrbitPairs[#trailOrbitPairs + 1] = { a0 = a0, a1 = a1, phase = 0.6, hw = hw * 0.9, kind = "LimbWisp", base = base, rad = 0.16 }
        local b0, b1, base2 = trailLimb(char, root, "RightFoot", "Right Leg", v3(0.55, -2.5, 0), v3(0, -0.12, 0), hw * 0.9, lifetime, pattern, withSparks)
        trailOrbitPairs[#trailOrbitPairs + 1] = { a0 = b0, a1 = b1, phase = 0.6 + math.pi, hw = hw * 0.9, kind = "LimbWisp", base = base2, rad = 0.16 }
    end
    if mode == "Full" then
        for k = 1, 2 do
            local a0, a1 = makeRibbonPair(root, v3(1.8, 0, 0), v3(1.8, hw * 2, 0), lifetime, pattern, withSparks)
            trailOrbitPairs[#trailOrbitPairs + 1] = { a0 = a0, a1 = a1, phase = (k - 1) * math.pi, hw = hw, kind = "WaistAura" }
        end
    end
    if mode == "Hands" or mode == "Feet" or mode == "Full" then return end
    if mode == "Void Slash" then
        for k = 1, 3 do
            local a0, a1 = makeRibbonPair(root, v3(2.2, 0, 0), v3(2.2, hw * 2, 0), lifetime, pattern, withSparks)
            trailOrbitPairs[k] = { a0 = a0, a1 = a1, phase = (k - 1) * ((math.pi * 2) / 3), hw = hw * 1.1, kind = "VoidSlash", tier = k }
        end
    elseif mode == "Orbit" or mode == "Helix" or mode == "Spiral Halo" then
        local cnt = (mode == "Orbit") and 3 or (mode == "Spiral Halo" and 3 or 2)
        local defPos = (mode == "Orbit") and v3(2.1, 0, 0) or (mode == "Helix" and v3(1.5, 0, 0) or v3(1.25, 2.35, 0))
        local kind = (mode == "Spiral Halo") and "Halo" or mode
        for k = 1, cnt do
            local a0, a1 = makeRibbonPair(root, defPos, defPos + v3(0, hw * 2, 0), lifetime, pattern, withSparks)
            trailOrbitPairs[k] = { a0 = a0, a1 = a1, phase = (k - 1) * ((math.pi * 2) / cnt), hw = hw, kind = kind, tier = k }
        end
    elseif mode == "Kagune" then
        local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
        for k = 1, 4 do
            local side = (k <= 2) and -1 or 1
            local tier = (k % 2 == 1) and 0.55 or -0.25
            local base = v3(side * 1.1, tier, 1.35)
            local a0, a1 = makeRibbonPair(torso, base, base + v3(0, hw * 2, 0), lifetime, pattern, withSparks)
            trailOrbitPairs[k] = { a0 = a0, a1 = a1, phase = (k - 1) * 1.25, hw = hw * 1.08, kind = "Kagune", side = side, tier = tier }
        end
    elseif mode == "Bankai" then
        for k = 1, 2 do
            local defPos = v3(2.15, 0, 0)
            local a0, a1 = makeRibbonPair(root, defPos, defPos + v3(0, hw * 2, 0), lifetime, pattern, withSparks)
            trailOrbitPairs[k] = { a0 = a0, a1 = a1, phase = (k - 1) * math.pi, hw = hw * 1.15, kind = "Bankai", tier = k }
        end
    elseif mode == "Nine-Tails" then
        local torso = char:FindFirstChild("LowerTorso") or char:FindFirstChild("Torso") or root
        for k = 1, 9 do
            local spread = (k - 5) * 0.28
            local base = v3(sin(spread) * 2.2, -0.25 + abs(k - 5) * 0.16, 1.95)
            local a0, a1 = makeRibbonPair(torso, base, base + v3(0, hw * 2, 0), lifetime, pattern, withSparks)
            trailOrbitPairs[k] = { a0 = a0, a1 = a1, phase = (k - 1) * 0.52, hw = hw * 0.95, kind = "NineTails", spread = spread, rank = k - 5 }
        end
    elseif mode == "Angel Wings" then
        local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
        for k = 1, 4 do
            local side = (k <= 2) and -1 or 1
            local upper = (k % 2 == 1)
            local base = v3(side * 1.9, upper and 0.85 or 0.05, 0.95)
            local a0, a1 = makeRibbonPair(torso, base, base + v3(0, hw * 2, 0), lifetime, pattern, withSparks)
            trailOrbitPairs[k] = { a0 = a0, a1 = a1, phase = upper and 0 or 0.9, hw = hw * 1.05, kind = "WingTip", side = side, upper = upper }
        end
    else -- "Wings" -> 6 graceful feathered shoulder arcs
        local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
        for k = 1, 6 do
            local side = (k <= 3) and -1 or 1
            local tier = ((k - 1) % 3) + 1
            local base = v3(side * (1.5 + tier * 0.35), 1.0 - tier * 0.38, 0.85)
            local a0, a1 = makeRibbonPair(torso, base, base + v3(0, hw * 2, 0), lifetime, pattern, withSparks)
            trailOrbitPairs[k] = { a0 = a0, a1 = a1, phase = tier * 0.55 + (side < 0 and 0 or 0.25), hw = hw * 0.92, kind = "FeatheredWing", side = side, tier = tier }
        end
    end
end

local SANDEVISTAN_STOPS = {
    { 0.00, Color3.fromRGB(35, 255, 175) },
    { 0.22, Color3.fromRGB(0, 215, 255) },
    { 0.45, Color3.fromRGB(70, 95, 255) },
    { 0.68, Color3.fromRGB(215, 45, 255) },
    { 0.85, Color3.fromRGB(255, 50, 75) },
    { 1.00, Color3.fromRGB(255, 185, 35) },
}

local function sandevistanColor(prog, style, customCol, spawnHue)
    if style == "Sandevistan" then
        for i = 1, #SANDEVISTAN_STOPS - 1 do
            local a, b = SANDEVISTAN_STOPS[i], SANDEVISTAN_STOPS[i + 1]
            if prog <= b[1] then
                local span = math.max(b[1] - a[1], 0.001)
                return a[2]:Lerp(b[2], clamp((prog - a[1]) / span, 0, 1))
            end
        end
        return SANDEVISTAN_STOPS[#SANDEVISTAN_STOPS][2]
    elseif style == "Phantom" then
        if prog < 0.45 then
            return Color3.fromRGB(235, 250, 255):Lerp(Color3.fromRGB(85, 225, 255), prog / 0.45)
        end
        return Color3.fromRGB(85, 225, 255):Lerp(Color3.fromRGB(30, 65, 145), (prog - 0.45) / 0.55)
    elseif style == "Inferno" then
        if prog < 0.4 then
            return Color3.fromRGB(255, 235, 110):Lerp(Color3.fromRGB(255, 125, 25), prog / 0.4)
        end
        return Color3.fromRGB(255, 125, 25):Lerp(Color3.fromRGB(190, 20, 40), (prog - 0.4) / 0.6)
    elseif style == "Void" then
        return Color3.fromRGB(165, 90, 255):Lerp(Color3.fromRGB(255, 35, 165), prog)
    elseif style == "Cyber" then
        return Color3.fromRGB(0, 245, 255):Lerp(Color3.fromRGB(255, 35, 200), prog)
    elseif style == "Rainbow" then
        return Color3.fromHSV((spawnHue + prog * 0.45) % 1, 0.88, 1)
    elseif style == "Sakura" then
        return Color3.fromRGB(255, 225, 240):Lerp(Color3.fromRGB(255, 90, 165), prog)
    elseif style == "Matrix" then
        return Color3.fromRGB(145, 255, 180):Lerp(Color3.fromRGB(15, 185, 80), prog)
    elseif style == "Sunset" then
        return Color3.fromRGB(255, 215, 90):Lerp(Color3.fromRGB(230, 60, 145), prog)
    elseif style == "Gold" then
        return Color3.fromRGB(255, 245, 175):Lerp(Color3.fromRGB(245, 160, 25), prog)
    elseif style == "Super Saiyan" then
        return Color3.fromRGB(255, 252, 185):Lerp(Color3.fromRGB(255, 195, 25), prog)
    elseif style == "Gojo Infinity" then
        return Color3.fromRGB(70, 205, 255):Lerp(Color3.fromRGB(185, 65, 255), prog)
    elseif style == "Domain" then
        return Color3.fromRGB(235, 25, 60):Lerp(Color3.fromRGB(115, 15, 155), prog)
    elseif style == "Ultra Instinct" then
        return Color3.fromRGB(240, 248, 255):Lerp(Color3.fromRGB(105, 170, 255), prog)
    end
    return customCol or Color3.fromRGB(0, 255, 190)
end

local function cloneGhostPart(src, mat, col, tr, model, solidGlow)
    if not isPartValid(src) or src.Transparency >= 1 then return nil end
    local oldArch = src.Archivable
    if not oldArch then pcall(function() src.Archivable = true end) end
    local ok, ghost = pcall(function() return src:Clone() end)
    if not oldArch then pcall(function() src.Archivable = oldArch end) end
    if not ok or not ghost then return nil end
    for _, child in ipairs(ghost:GetDescendants()) do
        if not child:IsA("SpecialMesh") and not child:IsA("BlockMesh") and not child:IsA("CylinderMesh") then
            safeDestroy(child)
        elseif child:IsA("SpecialMesh") then
            pcall(function()
                child.TextureId = ""
                child.VertexColor = Vector3.new(1, 1, 1)
            end)
        end
    end
    pcall(function() ghost.TextureID = "" end)
    if solidGlow and ghost:IsA("MeshPart") then
        local hasTex = false
        pcall(function() hasTex = (ghost.TextureID ~= "") end)
        if hasTex then
            safeDestroy(ghost)
            local box = Instance.new("Part")
            box.Size = src.Size
            ghost = box
        end
    end
    ghost.Name = "GhostPart"
    ghost.Anchored = true
    ghost.CanCollide, ghost.CanTouch, ghost.CanQuery = false, false, false
    ghost.CastShadow = false
    ghost.Massless = true
    pcall(function() ghost.LocalTransparencyModifier = 0 end)
    ghost.Material = mat
    ghost.Color = col
    ghost.Transparency = tr
    ghost.CFrame = partCF(src)
    ghost.Parent = model
    return ghost
end

local function makeAfterimage(char)
    local e = cfg().Afterimage
    local maxCopies = clamp(math.floor(e.MaxCopies or 16), 4, 24)
    while #afterimages >= maxCopies do
        local old = table.remove(afterimages, 1)
        safeDestroy(old.model)
    end

    local model = Instance.new("Model")
    model.Name = "GlupostSandevistanGhost"
    local matMode = e.Material or "Neon"
    local isWire = (matMode == "Wireframe")
    local mat = Enum.Material.SmoothPlastic
    if matMode == "Neon" then mat = Enum.Material.Neon
    elseif matMode == "ForceField" or isWire then mat = Enum.Material.ForceField
    elseif matMode == "Glass" then mat = Enum.Material.Glass
    elseif e.SolidGlow and matMode ~= "SmoothPlastic" then mat = Enum.Material.Neon end

    local baseTr = clamp(e.Transparency, 0.1, 0.92)
    local partBaseTr = isWire and clamp(baseTr + 0.38, 0.62, 0.95) or baseTr
    local spawnHue = (clock() * 0.55) % 1
    local startCol = sandevistanColor(0, e.Style, e.Color, spawnHue)
    local clonedParts, boxes = {}, {}

    for _, src in ipairs(char:GetChildren()) do
        if src:IsA("BasePart") and src.Name ~= "HumanoidRootPart" and #clonedParts < 18 then
            local g = cloneGhostPart(src, mat, startCol, partBaseTr, model, e.SolidGlow)
            if g then
                table.insert(clonedParts, g)
                if isWire and #boxes < 12 then
                    local sb = Instance.new("SelectionBox")
                    sb.Name = "GlupostWireGhost"
                    sb.Adornee = g
                    sb.Color3 = startCol
                    sb.SurfaceColor3 = startCol
                    sb.LineThickness = 0.025
                    sb.SurfaceTransparency = 0.88
                    sb.Transparency = baseTr
                    sb.Parent = g
                    table.insert(boxes, sb)
                end
            end
        elseif e.IncludeAccessories and src:IsA("Accessory") and #clonedParts < 26 then
            local handle = src:FindFirstChild("Handle")
            if handle and handle:IsA("BasePart") then
                local g = cloneGhostPart(handle, mat, startCol, partBaseTr, model, e.SolidGlow)
                if g then table.insert(clonedParts, g) end
            end
        end
    end

    if #clonedParts == 0 then
        safeDestroy(model)
        return
    end

    model.Parent = workspace.CurrentCamera or workspace
    local rootP = getRootPart(char)
    local originPos = isPartValid(rootP) and partPos(rootP) or Vector3.new()
    local baseCFs = {}
    for idx, gp in ipairs(clonedParts) do
        baseCFs[idx] = gp.CFrame
    end
    table.insert(afterimages, {
        model = model,
        parts = clonedParts,
        boxes = boxes,
        baseCFs = baseCFs,
        originPos = originPos,
        born = clock(),
        life = clamp(e.Lifetime, 0.12, 2.0),
        baseTr = baseTr,
        isWire = isWire,
        style = e.Style,
        fadeMode = e.FadeMode or "Static",
        customCol = e.Color,
        spawnHue = spawnHue,
        seed = math.random() * 10,
    })
end

local function updateAfterimages(cam, root)
    if #afterimages == 0 then
        for _, ln in ipairs(afterArcLines) do ln.Visible = false end
        return
    end
    local now = clock()
    local e = cfg().Afterimage
    for i = #afterimages, 1, -1 do
        local item = afterimages[i]
        local elapsed = now - item.born
        if elapsed >= item.life or not item.model or not item.model.Parent then
            safeDestroy(item.model)
            table.remove(afterimages, i)
        else
            local prog = clamp(elapsed / item.life, 0, 1)
            local tr = item.baseTr + (1 - item.baseTr) * (prog * prog)
            local col = sandevistanColor(prog, item.style, item.customCol, item.spawnHue)
            local fm = item.fadeMode
            if fm == "Glitch" then
                local flick = (math.sin(now * 58 + (item.seed or i) * 3.1) > 0.35) and 0.16 or 0
                tr = clamp(tr + flick, item.baseTr, 0.98)
            end
            local partTr = item.isWire and clamp(tr + 0.38, 0.62, 0.99) or tr
            for idx, p in ipairs(item.parts) do
                if p and p.Parent then
                    p.Color = col
                    p.Transparency = partTr
                    local bcf = item.baseCFs[idx]
                    if bcf then
                        if fm == "Ascend" then
                            p.CFrame = bcf + Vector3.new(0, prog * 1.75, 0)
                        elseif fm == "Expand" then
                            local out = bcf.Position - item.originPos
                            local push = out.Magnitude > 0.05 and out.Unit * (prog * 0.85) or Vector3.new()
                            p.CFrame = bcf + push
                        elseif fm == "Implode" then
                            local out = bcf.Position - item.originPos
                            p.CFrame = bcf - out * (prog * 0.65)
                        elseif fm == "Glitch" then
                            local jx = math.sin(now * 62 + idx * 5.7 + i) * 0.24 * prog
                            local jz = math.cos(now * 54 + idx * 4.3 + i) * 0.24 * prog
                            local jy = (math.sin(now * 41 + i * 2) > 0.5) and (0.14 * prog) or 0
                            p.CFrame = bcf + Vector3.new(jx, jy, jz)
                        elseif fm == "Spiral" then
                            local out = bcf.Position - item.originPos
                            local theta = prog * math.pi * 1.5
                            local cs, sn = math.cos(theta), math.sin(theta)
                            local rx = out.X * cs - out.Z * sn
                            local rz = out.X * sn + out.Z * cs
                            local targetPos = item.originPos + Vector3.new(rx, out.Y + prog * 1.25, rz)
                            p.CFrame = (bcf - bcf.Position) + targetPos
                        elseif fm == "Shunpo" then
                            local dash = math.sin(now * 65 + idx * 3.2) * 0.08 * (1 - prog)
                            p.CFrame = bcf * cfAng(0, prog * 0.4, 0) + Vector3.new(dash, prog * 0.65, 0)
                            p.Color = col:Lerp(WHITE, (1 - prog) * 0.55)
                        end
                    end
                end
            end
            if item.boxes then
                for _, sb in ipairs(item.boxes) do
                    if sb and sb.Parent then
                        sb.Color3 = col
                        sb.SurfaceColor3 = col
                        sb.Transparency = tr
                        sb.SurfaceTransparency = clamp(0.88 + prog * 0.12, 0.88, 1)
                    end
                end
            end
        end
    end

    local usedArc = 0
    if e.ConnectArc and cam and isPartValid(root) and #afterimages >= 1 then
        local rootSp = cam:WorldToViewportPoint(partPos(root))
        local prevPt = (rootSp.Z > 0.1) and Vector2.new(rootSp.X, rootSp.Y) or nil
        for i = #afterimages, 1, -1 do
            local item = afterimages[i]
            local sp = cam:WorldToViewportPoint(item.originPos)
            local curPt = (sp.Z > 0.1) and Vector2.new(sp.X, sp.Y) or nil
            if prevPt and curPt then
                usedArc += 1
                local ln = afterArcLines[usedArc]
                if not ln then
                    ln = poolGet("Line")
                    pcall(function() ln.ZIndex = 4 end)
                    afterArcLines[usedArc] = ln
                end
                local p = clamp((now - item.born) / item.life, 0, 1)
                local c = sandevistanColor(p, item.style, item.customCol, item.spawnHue)
                GuiOcclude.setLine(ln, prevPt, curPt, c, 1.8, (1 - p) * 0.88)
            end
            prevPt = curPt
        end
    end
    for k = usedArc + 1, #afterArcLines do
        afterArcLines[k].Visible = false
    end
end

local function rayGroundPos(char, root)
    local origin = partPos(root)
    local cam = workspace.CurrentCamera
    if char ~= lastGroundChar or cam ~= lastGroundCam then
        lastGroundChar, lastGroundCam = char, cam
        table.clear(groundIgnore)
        groundIgnore[1] = char
        if cam then groundIgnore[2] = cam end
        groundParams.FilterDescendantsInstances = groundIgnore
    end
    local res = rawRay(origin, DOWN_14, groundParams)
    if res then
        return res.Position + UP_005
    end
    return origin - DEF_DROP
end

local function projW2(cam, wp)
    local sp = cam:WorldToViewportPoint(wp)
    return (sp.Z > 0.1) and v2(sp.X, sp.Y) or nil
end

local function setRingPair(glowArr, lineArr, idx, p1, p2, vis, col, glowCol, alpha, thick)
    local gl = glowArr[idx]
    if not gl then gl = poolGet("Line") pcall(function() gl.ZIndex = 2 end) glowArr[idx] = gl end
    local ln = lineArr[idx]
    if not ln then ln = poolGet("Line") pcall(function() ln.ZIndex = 3 end) lineArr[idx] = ln end
    if vis then
        GuiOcclude.setLine(gl, p1, p2, glowCol, thick + 3, alpha * 0.24)
        GuiOcclude.setLine(ln, p1, p2, col, thick, alpha)
    else
        gl.Visible, ln.Visible = false, false
    end
end

local function drawRing(cam, origin, isCF, radius, angleOff, segments, glowArr, lineArr, slotOff, col, glowCol, alpha, thick)
    local step = (math.pi * 2) / segments
    local camCF = cam.CFrame
    local prevW, prevP, prevOk, firstW, firstP, firstOk = nil, nil, false, nil, nil, false
    for i = 0, segments - 1 do
        local a = angleOff + i * step
        local off = v3(cos(a) * radius, 0, sin(a) * radius)
        local wp = isCF and origin:PointToWorldSpace(off) or (origin + off)
        local sp = cam:WorldToViewportPoint(wp)
        local ok = sp.Z > 0.15
        local pt = ok and v2(sp.X, sp.Y) or nil
        if i == 0 then
            firstW, firstP, firstOk = wp, pt, ok
        else
            local pA, pB = prevP, pt
            if ok ~= prevOk then
                local rA = camCF:PointToObjectSpace(prevW)
                local rB = camCF:PointToObjectSpace(wp)
                local denom = rB.Z - rA.Z
                if abs(denom) > 1e-5 then
                    local wc = camCF:PointToWorldSpace(rA + (rB - rA) * ((-0.15 - rA.Z) / denom))
                    local sc = cam:WorldToViewportPoint(wc)
                    if prevOk then pB = v2(sc.X, sc.Y) else pA = v2(sc.X, sc.Y) end
                end
            end
            setRingPair(glowArr, lineArr, slotOff + i, pA, pB, pA ~= nil and pB ~= nil, col, glowCol, alpha, thick)
        end
        prevW, prevP, prevOk = wp, pt, ok
    end
    local pA, pB = prevP, firstP
    if firstOk ~= prevOk then
        local rA = camCF:PointToObjectSpace(prevW)
        local rB = camCF:PointToObjectSpace(firstW)
        local denom = rB.Z - rA.Z
        if abs(denom) > 1e-5 then
            local wc = camCF:PointToWorldSpace(rA + (rB - rA) * ((-0.15 - rA.Z) / denom))
            local sc = cam:WorldToViewportPoint(wc)
            if prevOk then pB = v2(sc.X, sc.Y) else pA = v2(sc.X, sc.Y) end
        end
    end
    setRingPair(glowArr, lineArr, slotOff + segments, pA, pB, pA ~= nil and pB ~= nil, col, glowCol, alpha, thick)
end

local function drawWorldRing(cam, centerPos, radius, angleOff, segments, glowArr, lineArr, col, glowCol, alpha, thick)
    drawRing(cam, centerPos, false, radius, angleOff, segments, glowArr, lineArr, 0, col, glowCol, alpha, thick)
end

local function spawnJumpRing(pos)
    local jr = cfg().JumpRings
    if #jumpRings >= C.MAX_JUMP_RINGS then
        freeRing(tremove(jumpRings, 1))
    end
    local col1, col2 = styleColors(jr.Style, jr.Color, 1)
    local sparks = {}
    if jr.Sparks ~= false then
        for s = 1, 8 do
            local ln = poolGet("Line")
            pcall(function() ln.ZIndex = 4 end)
            sparks[s] = {
                ang = (s - 1) * (math.pi * 0.25) + (math.random() - 0.5) * 0.25,
                rad = 0.65 + math.random() * 0.45,
                ht = 1.6 + math.random() * 1.4,
                line = ln,
            }
        end
    end
    tinsert(jumpRings, {
        pos = pos, born = clock(), life = clamp(jr.Lifetime, 0.2, 2.0), maxR = clamp(jr.MaxRadius, 2, 12),
        shape = jr.Shape or "Ring",
        col = col1, glowCol = col2, glow = {}, lines = {}, glow2 = {}, lines2 = {}, sparks = sparks,
    })
end

local function updateJumpRings(cam, char, root, humanoid)
    local jr = cfg().JumpRings
    if not jr.Enabled then
        if #jumpRings > 0 then clearJumpRings() end
        lastFloorMaterial = humanoid and humanoid.FloorMaterial or nil
        return
    end

    local now = clock()
    if humanoid and isPartValid(root) then
        local curMat = humanoid.FloorMaterial
        if lastFloorMaterial ~= nil then
            local jumped = (lastFloorMaterial ~= Enum.Material.Air and curMat == Enum.Material.Air and humanoid:GetState() == Enum.HumanoidStateType.Jumping)
            local landed = (lastFloorMaterial == Enum.Material.Air and curMat ~= Enum.Material.Air)
            if (jumped or landed) and (now - lastJumpTime >= 0.18) then
                lastJumpTime = now
                spawnJumpRing(rayGroundPos(char, root))
            end
        end
        lastFloorMaterial = curMat
    end

    for i = #jumpRings, 1, -1 do
        local r = jumpRings[i]
        local elapsed = now - r.born
        if elapsed >= r.life then
            freeRing(r)
            tremove(jumpRings, i)
        else
            local t = elapsed / r.life
            local ease = 1 - (1 - t) * (1 - t)
            local curR = 0.45 + (r.maxR - 0.45) * ease
            local alpha = (1 - t) * 0.92
            local sh = r.shape or "Ring"
            drawRing(cam, r.pos, false, curR, t * 1.4, C.RING_SEGMENTS, r.glow, r.lines, 0, r.col, r.glowCol, alpha, 1.8)
            local used2 = 0
            if sh == "Magic Seal" then
                local rot = t * 2.2
                local step = (math.pi * 2) / 6
                local sr = curR * 0.94
                for k = 1, 6 do
                    local a1 = rot + (k - 1) * step
                    local a2 = a1 + step * 2
                    local p1 = projW2(cam, r.pos + v3(cos(a1) * sr, 0.04, sin(a1) * sr))
                    local p2 = projW2(cam, r.pos + v3(cos(a2) * sr, 0.04, sin(a2) * sr))
                    used2 += 1
                    setRingPair(r.glow2, r.lines2, used2, p1, p2, p1 ~= nil and p2 ~= nil, r.glowCol, r.col, alpha * 0.92, 1.35)
                end
                local rIn = curR * 0.54
                for k = 1, 4 do
                    local a1 = -rot * 1.4 + (k - 1) * (math.pi * 0.5)
                    local a2 = a1 + math.pi * 0.5
                    local p1 = projW2(cam, r.pos + v3(cos(a1) * rIn, 0.06, sin(a1) * rIn))
                    local p2 = projW2(cam, r.pos + v3(cos(a2) * rIn, 0.06, sin(a2) * rIn))
                    used2 += 1
                    setRingPair(r.glow2, r.lines2, used2, p1, p2, p1 ~= nil and p2 ~= nil, r.col, r.glowCol, alpha * 0.85, 1.2)
                end
            elseif sh == "Shuriken" then
                local rot = t * 5.2
                for k = 1, 4 do
                    local a1 = rot + (k - 1) * (math.pi * 0.5)
                    local pTip = projW2(cam, r.pos + v3(cos(a1) * curR * 1.05, 0.05, sin(a1) * curR * 1.05))
                    local pL = projW2(cam, r.pos + v3(cos(a1 - 0.36) * curR * 0.42, 0.05, sin(a1 - 0.36) * curR * 0.42))
                    local pR = projW2(cam, r.pos + v3(cos(a1 + 0.36) * curR * 0.42, 0.05, sin(a1 + 0.36) * curR * 0.42))
                    used2 += 1
                    setRingPair(r.glow2, r.lines2, used2, pL, pTip, pL ~= nil and pTip ~= nil, r.glowCol, r.col, alpha * 0.92, 1.45)
                    used2 += 1
                    setRingPair(r.glow2, r.lines2, used2, pTip, pR, pTip ~= nil and pR ~= nil, r.glowCol, r.col, alpha * 0.92, 1.45)
                end
            elseif sh == "Sakura" then
                local rot = t * 1.8
                local pStep = (math.pi * 2) / 5
                for k = 1, 5 do
                    local a = rot + (k - 1) * pStep
                    local pBase = projW2(cam, r.pos + v3(cos(a) * curR * 0.25, 0.05, sin(a) * curR * 0.25))
                    local pL = projW2(cam, r.pos + v3(cos(a - 0.28) * curR * 0.72, 0.06, sin(a - 0.28) * curR * 0.72))
                    local pTip = projW2(cam, r.pos + v3(cos(a) * curR * 0.96, 0.07, sin(a) * curR * 0.96))
                    local pR = projW2(cam, r.pos + v3(cos(a + 0.28) * curR * 0.72, 0.06, sin(a + 0.28) * curR * 0.72))
                    used2 += 1
                    setRingPair(r.glow2, r.lines2, used2, pBase, pL, pBase ~= nil and pL ~= nil, r.glowCol, r.col, alpha * 0.88, 1.35)
                    used2 += 1
                    setRingPair(r.glow2, r.lines2, used2, pL, pTip, pL ~= nil and pTip ~= nil, r.glowCol, r.col, alpha * 0.88, 1.35)
                    used2 += 1
                    setRingPair(r.glow2, r.lines2, used2, pTip, pR, pTip ~= nil and pR ~= nil, r.glowCol, r.col, alpha * 0.88, 1.35)
                end
            elseif jr.Sparks ~= false then
                local r2 = 0.3 + (r.maxR * 0.66 - 0.3) * min(ease * 1.15, 1)
                drawRing(cam, r.pos + v3(0, 0.25 * ease, 0), false, r2, -t * 1.9, C.RING_SEGMENTS, r.glow2, r.lines2, 0, r.glowCol, r.col, alpha * 0.72, 1.1)
                used2 = C.RING_SEGMENTS
            end
            for k = used2 + 1, #r.glow2 do r.glow2[k].Visible = false end
            for k = used2 + 1, #r.lines2 do r.lines2[k].Visible = false end

            if jr.Sparks ~= false then
                for _, sp in ipairs(r.sparks) do
                    local dRad = (0.4 + sp.rad * curR * 0.48) * (1 + ease * 0.16)
                    local yB = sp.ht * (t * 0.72)
                    local yT = yB + sp.ht * 0.56 * (1 - t * 0.55)
                    local cx, sz = cos(sp.ang), sin(sp.ang)
                    local p1 = cam:WorldToViewportPoint(r.pos + v3(cx * dRad, yB, sz * dRad))
                    local p2 = cam:WorldToViewportPoint(r.pos + v3(cx * (dRad * (1.12 + ease * 0.18)), yT, sz * (dRad * (1.12 + ease * 0.18))))
                    if p1.Z > 0.1 and p2.Z > 0.1 then
                        local sparkCol = (t < 0.25) and WHITE:Lerp(r.glowCol, t / 0.25) or r.glowCol
                        GuiOcclude.setLine(sp.line, v2(p1.X, p1.Y), v2(p2.X, p2.Y), sparkCol, 1.6, alpha)
                    else
                        sp.line.Visible = false
                    end
                end
            else
                for _, sp in ipairs(r.sparks) do sp.line.Visible = false end
            end
        end
    end
end

local hatSegOrder = {}
for i = 1, C.HAT_SEGMENTS do
    hatSegOrder[i] = { i = i, j = (i % C.HAT_SEGMENTS) + 1, z = 0 }
end
local crownBaseBotPts, crownBaseZ, crownTipZ, crownOrder = {}, {}, {}, {}
for i = 1, 8 do crownOrder[i] = { i = i, j = (i % 8) + 1, z = 0 } end
local crysEqPts, crysEqZ, crysEqOk = {}, {}, {}
local crysFaces = {}
for i = 1, 8 do crysFaces[i] = { idx = i, upper = (i <= 4), s1 = ((i - 1) % 4) + 1, s2 = (i % 4) + 1, z = 0 } end
local function sortHatSegDesc(a, b) return a.z > b.z end

local function setHatEdge(idx, a2, b2, cEdge, cGlow, rimAlpha)
    local gl = hatGlow[idx]
    if not gl then gl = poolGet("Line") pcall(function() gl.ZIndex = 18 end) hatGlow[idx] = gl end
    local ln = hatLines[idx]
    if not ln then ln = poolGet("Line") pcall(function() ln.ZIndex = 19 end) hatLines[idx] = ln end
    if a2 and b2 then
        GuiOcclude.setLine(gl, a2, b2, cGlow, 4, rimAlpha * 0.28)
        GuiOcclude.setLine(ln, a2, b2, cEdge, 1.5, rimAlpha)
    else
        gl.Visible, ln.Visible = false, false
    end
end

local function updateChinaHat(cam, char)
    local ch = cfg().ChinaHat
    local head = char and char:FindFirstChild("Head")
    if not ch.Enabled or not isPartValid(head) then
        hideHat()
        return
    end
    local headPos = partPos(head)
    if ch.HideFirstPerson and (cam.CFrame.Position - headPos).Magnitude < 2.2 then
        hideHat()
        return
    end

    local t = clock()
    local col, rimCol = styleColors(ch.Style, ch.Color, 1)
    local segs = C.HAT_SEGMENTS
    local step = (math.pi * 2) / segs
    local spin = t * 0.55
    local rimAlpha = clamp(ch.Opacity + 0.35, 0.2, 1)

    local shapeChanged = (lastHatShape ~= ch.Shape)
    lastHatShape = ch.Shape

    if ch.Shape == "Halo" then
        for _, o in ipairs(hatTris) do o.Visible = false end
        local haloPos = headPos + v3(0, 0.7 + ch.Height * 0.55 + sin(t * 2.4) * 0.05, 0)
        local tilt1 = cfNew(haloPos) * cfAng(sin(t * 1.1) * 0.16, spin, cos(t * 0.9) * 0.14)
        local tilt2 = cfNew(haloPos + v3(0, 0.08, 0)) * cfAng(-sin(t * 1.1) * 0.18, -spin * 1.4, -cos(t * 0.9) * 0.16)
        drawRing(cam, tilt1, true, ch.Size * 0.64, 0, segs, hatGlow, hatLines, 0, rimCol, col, rimAlpha, 1.8)
        drawRing(cam, tilt2, true, ch.Size * 0.46, 0, segs, hatGlow, hatLines, segs, col, rimCol, rimAlpha * 0.78, 1.2)
        for idx = segs * 2 + 1, #hatGlow do hatGlow[idx].Visible = false end
        for idx = segs * 2 + 1, #hatLines do hatLines[idx].Visible = false end
        local nodeTint = WHITE:Lerp(rimCol, 0.35)
        for n = 1, 8 do
            local nd = hatNodes[n]
            if not nd then
                nd = poolGet("Circle")
                pcall(function() nd.ZIndex = 20 end)
                hatNodes[n] = nd
            end
            local isOuter = (n <= 4)
            local na = ((n - 1) % 4) * (math.pi * 0.5) + (isOuter and 0 or (math.pi * 0.25))
            local rad = isOuter and (ch.Size * 0.64) or (ch.Size * 0.46)
            local cf = isOuter and tilt1 or tilt2
            local sp = cam:WorldToViewportPoint(cf:PointToWorldSpace(v3(cos(na) * rad, 0, sin(na) * rad)))
            if sp.Z > 0.1 then
                GuiOcclude.setCircle(nd, v2(sp.X, sp.Y), isOuter and 2.6 or 1.8, 10, true, isOuter and nodeTint or col, isOuter and rimAlpha or (rimAlpha * 0.85))
            else
                nd.Visible = false
            end
        end
        for n = 9, #hatNodes do hatNodes[n].Visible = false end
        return
    elseif ch.Shape == "CyberRing" then
        for _, o in ipairs(hatTris) do o.Visible = false end
        local ringCenter = headPos + v3(0, 0.74 + ch.Height * 0.48 + sin(t * 2.2) * 0.05, 0)
        local hStep = (math.pi * 2) / 6
        local rOut, rIn = ch.Size * 0.72, ch.Size * 0.48
        local isCustom = (ch.Style == "Custom")
        local cfOut = cfNew(ringCenter) * cfAng(sin(t * 0.9) * 0.12, spin * 1.15, cos(t * 0.8) * 0.10)
        local cfIn = cfNew(ringCenter + v3(0, 0.12, 0)) * cfAng(-sin(t * 0.9) * 0.14, -spin * 1.65, -cos(t * 0.8) * 0.12)
        for i = 1, 6 do
            local a = (i - 1) * hStep
            local pO = cam:WorldToViewportPoint(cfOut:PointToWorldSpace(v3(cos(a) * rOut, 0, sin(a) * rOut)))
            local pI = cam:WorldToViewportPoint(cfIn:PointToWorldSpace(v3(cos(a) * rIn, 0, sin(a) * rIn)))
            crownBasePts[i] = (pO.Z > 0.1) and v2(pO.X, pO.Y) or nil
            crownTipPts[i] = (pI.Z > 0.1) and v2(pI.X, pI.Y) or nil
            local nd = hatNodes[i]
            if not nd then
                nd = poolGet("Circle")
                pcall(function() nd.ZIndex = 20 end)
                hatNodes[i] = nd
            end
            if crownBasePts[i] then
                local _, sr = col, rimCol
                if not isCustom then _, sr = styleColors(ch.Style, ch.Color, 1, i * 0.35) end
                GuiOcclude.setCircle(nd, crownBasePts[i], 2.4, 10, true, sr, rimAlpha)
            else
                nd.Visible = false
            end
        end
        for n = 7, #hatNodes do hatNodes[n].Visible = false end
        local eIdx = 0
        for i = 1, 6 do
            local j = (i % 6) + 1
            local sc, sr = col, rimCol
            if not isCustom then sc, sr = styleColors(ch.Style, ch.Color, 1, i * 0.45) end
            eIdx += 1; setHatEdge(eIdx, crownBasePts[i], crownBasePts[j], sr, sc, rimAlpha)
            eIdx += 1; setHatEdge(eIdx, crownTipPts[i], crownTipPts[j], sc, sr, rimAlpha * 0.85)
            eIdx += 1; setHatEdge(eIdx, crownBasePts[i], crownTipPts[i], sr, sc, rimAlpha * 0.65)
        end
        for k = eIdx + 1, #hatGlow do hatGlow[k].Visible = false end
        for k = eIdx + 1, #hatLines do hatLines[k].Visible = false end
        return
    elseif ch.Shape == "Crown" then
        local cSegs = 8
        local cStep = (math.pi * 2) / cSegs
        local rad = ch.Size * 0.56
        local radBot = rad * 0.94
        local baseY = headPos + v3(0, 0.58 + sin(t * 2.2) * 0.04, 0)
        local spikeH = max(0.35, ch.Height * 0.96)
        local fillAlpha = clamp(ch.Opacity, 0.1, 0.9)
        local isCustom = (ch.Style == "Custom")
        for i = 1, cSegs do
            local a = spin + (i - 1) * cStep
            local cx, cz = cos(a), sin(a)
            local bp = cam:WorldToViewportPoint(baseY + v3(cx * rad, 0, cz * rad))
            crownBaseZ[i] = bp.Z
            crownBasePts[i] = (bp.Z > 0.1) and v2(bp.X, bp.Y) or nil
            local bb = cam:WorldToViewportPoint(baseY + v3(cx * radBot, -0.12, cz * radBot))
            crownBaseBotPts[i] = (bb.Z > 0.1) and v2(bb.X, bb.Y) or nil
            local ta = a + cStep * 0.5
            local isMajor = (i % 2 == 1)
            local tipH = isMajor and (spikeH * 1.06) or (spikeH * 0.62)
            local tipR = isMajor and (rad * 1.15) or (rad * 1.07)
            local tp = cam:WorldToViewportPoint(baseY + v3(cos(ta) * tipR, tipH, sin(ta) * tipR))
            crownTipZ[i] = tp.Z
            crownTipPts[i] = (tp.Z > 0.1) and v2(tp.X, tp.Y) or nil

            local nd = hatNodes[i]
            if not nd then
                nd = poolGet("Circle")
                pcall(function() nd.ZIndex = 20 end)
                hatNodes[i] = nd
            end
            if crownTipPts[i] then
                local sc, sr = col, rimCol
                if not isCustom then sc, sr = styleColors(ch.Style, ch.Color, 1, (i - 1) * 0.4) end
                GuiOcclude.setCircle(nd, crownTipPts[i], isMajor and 2.8 or 2.0, 10, true, WHITE:Lerp(isMajor and sr or sc, 0.45), rimAlpha)
            else
                nd.Visible = false
            end
        end
        for n = cSegs + 1, #hatNodes do hatNodes[n].Visible = false end

        for i = 1, cSegs do
            local ord = crownOrder[i]
            local p1, p2, pt = crownBasePts[i], crownBasePts[ord.j], crownTipPts[i]
            ord.z = (p1 and p2 and pt) and ((crownBaseZ[i] + crownBaseZ[ord.j] + crownTipZ[i]) / 3) or -9999
        end
        table.sort(crownOrder, sortHatSegDesc)

        for rank = 1, cSegs do
            local ord = crownOrder[rank]
            local i, j = ord.i, ord.j
            local p1, p2, pt = crownBasePts[i], crownBasePts[j], crownTipPts[i]
            local sc, sr = col, rimCol
            if not isCustom then sc, sr = styleColors(ch.Style, ch.Color, 1, (i - 1) * 0.4) end
            if hasTriangle then
                local tri = hatTris[rank]
                if not tri then
                    tri = poolGet("Triangle")
                    pcall(function() tri.ZIndex = 1 + rank end)
                    hatTris[rank] = tri
                elseif shapeChanged then
                    pcall(function() tri.ZIndex = 1 + rank end)
                end
                if p1 and p2 and pt then
                    GuiOcclude.setTriangle(tri, pt, p1, p2, (i % 2 == 1) and sc or sc:Lerp(sr, 0.22), fillAlpha, true)
                else
                    tri.Visible = false
                end
            end
        end
        for k = cSegs + 1, #hatTris do hatTris[k].Visible = false end

        local lIdx = 0
        for i = 1, cSegs do
            local j = (i % cSegs) + 1
            local p1, p2, pt = crownBasePts[i], crownBasePts[j], crownTipPts[i]
            local pb1, pb2 = crownBaseBotPts[i], crownBaseBotPts[j]
            local sc, sr = col, rimCol
            if not isCustom then sc, sr = styleColors(ch.Style, ch.Color, 1, (i - 1) * 0.4) end
            lIdx += 1; setHatEdge(lIdx, p1, p2, sr, sc, rimAlpha)
            lIdx += 1; setHatEdge(lIdx, pb1, pb2, sc, sr, rimAlpha * 0.85)
            lIdx += 1; setHatEdge(lIdx, p1, pt, sr, sc, rimAlpha)
            lIdx += 1; setHatEdge(lIdx, p2, pt, sr, sc, rimAlpha)
        end
        for k = lIdx + 1, #hatGlow do hatGlow[k].Visible = false end
        for k = lIdx + 1, #hatLines do hatLines[k].Visible = false end
        return
    elseif ch.Shape == "Crystal" then
        local center = headPos + v3(0, 0.92 + ch.Height * 0.72 + sin(t * 2.5) * 0.08, 0)
        local rad = ch.Size * 0.44
        local halfH = max(0.32, ch.Height * 0.82)
        local topSp = cam:WorldToViewportPoint(center + v3(0, halfH, 0))
        local botSp = cam:WorldToViewportPoint(center - v3(0, halfH, 0))
        local midSp = cam:WorldToViewportPoint(center)
        local topOk, botOk = topSp.Z > 0.1, botSp.Z > 0.1
        local top2 = topOk and v2(topSp.X, topSp.Y) or nil
        local bot2 = botOk and v2(botSp.X, botSp.Y) or nil
        local mid2 = (midSp.Z > 0.1) and v2(midSp.X, midSp.Y) or nil
        local cSpin = t * 1.15
        for i = 1, 4 do
            local a = cSpin + (i - 1) * (math.pi * 0.5)
            local sp = cam:WorldToViewportPoint(center + v3(cos(a) * rad, 0, sin(a) * rad))
            crysEqOk[i] = sp.Z > 0.1
            crysEqZ[i] = sp.Z
            crysEqPts[i] = crysEqOk[i] and v2(sp.X, sp.Y) or nil
        end
        for f = 1, 8 do
            local cf = crysFaces[f]
            local az, aOk = cf.upper and topSp.Z or botSp.Z, cf.upper and topOk or botOk
            cf.z = (aOk and crysEqOk[cf.s1] and crysEqOk[cf.s2]) and ((az + crysEqZ[cf.s1] + crysEqZ[cf.s2]) / 3) or -9999
        end
        table.sort(crysFaces, sortHatSegDesc)
        local fillAlpha = clamp(ch.Opacity, 0.1, 0.9)
        local isCustom = (ch.Style == "Custom")
        for rank = 1, 8 do
            local cf = crysFaces[rank]
            local pApex = cf.upper and top2 or bot2
            local p1, p2 = crysEqPts[cf.s1], crysEqPts[cf.s2]
            if hasTriangle then
                local tri = hatTris[rank]
                if not tri then
                    tri = poolGet("Triangle")
                    pcall(function() tri.ZIndex = 1 + rank end)
                    hatTris[rank] = tri
                elseif shapeChanged then
                    pcall(function() tri.ZIndex = 1 + rank end)
                end
                if pApex and p1 and p2 then
                    local sc, sr = col, rimCol
                    if not isCustom then sc, sr = styleColors(ch.Style, ch.Color, 1, cf.idx * 0.35) end
                    GuiOcclude.setTriangle(tri, pApex, p1, p2, cf.upper and sc:Lerp(sr, 0.25) or sc, fillAlpha, true)
                else
                    tri.Visible = false
                end
            end
        end
        for k = 9, #hatTris do hatTris[k].Visible = false end
        local eIdx = 0
        for i = 1, 4 do
            local j = (i % 4) + 1
            local sc, sr = col, rimCol
            if not isCustom then sc, sr = styleColors(ch.Style, ch.Color, 1, i * 0.4) end
            eIdx += 1; setHatEdge(eIdx, crysEqPts[i], crysEqPts[j], sr, sc, rimAlpha)
            eIdx += 1; setHatEdge(eIdx, top2, crysEqPts[i], sr, sc, rimAlpha)
            eIdx += 1; setHatEdge(eIdx, bot2, crysEqPts[i], sr, sc, rimAlpha)
        end
        for k = eIdx + 1, #hatGlow do hatGlow[k].Visible = false end
        for k = eIdx + 1, #hatLines do hatLines[k].Visible = false end
        local nodeCoords = { top2, bot2, mid2 }
        for n = 1, 3 do
            local nd = hatNodes[n]
            if not nd then
                nd = poolGet("Circle")
                pcall(function() nd.ZIndex = 20 end)
                hatNodes[n] = nd
            end
            local np = nodeCoords[n]
            if np then
                GuiOcclude.setCircle(nd, np, (n == 3) and 3.0 or 2.1, 10, true, WHITE:Lerp(rimCol, (n == 3) and 0.25 or 0.5), (n == 3) and (rimAlpha * 0.72) or rimAlpha)
            else
                nd.Visible = false
            end
        end
        for n = 4, #hatNodes do hatNodes[n].Visible = false end
        return
    elseif ch.Shape == "Kitsune Ears" then
        local headCF = head.CFrame
        local s = ch.Size * 0.58
        local h = max(0.35, ch.Height * 0.92)
        local fillAlpha = clamp(ch.Opacity, 0.1, 0.9)
        local twitchL = sin(t * 3.1) * 0.05
        local twitchR = sin(t * 3.1 + 1.2) * 0.05
        local eIdx, tIdx = 0, 0
        for side = -1, 1, 2 do
            local twOff = (side < 0) and twitchL or twitchR
            local pOut = projW2(cam, headCF:PointToWorldSpace(v3(side * 0.62 * s, 0.44, 0.04)))
            local pIn  = projW2(cam, headCF:PointToWorldSpace(v3(side * 0.18 * s, 0.52, -0.05)))
            local pTip = projW2(cam, headCF:PointToWorldSpace(v3(side * (0.76 * s + twOff), 0.52 + h, 0.10)))
            local pMidO = projW2(cam, headCF:PointToWorldSpace(v3(side * 0.52 * s, 0.48, 0.02)))
            local pMidI = projW2(cam, headCF:PointToWorldSpace(v3(side * 0.28 * s, 0.52, -0.02)))
            local pMidT = projW2(cam, headCF:PointToWorldSpace(v3(side * (0.64 * s + twOff * 0.7), 0.50 + h * 0.72, 0.06)))
            if hasTriangle then
                tIdx += 1
                local triO = hatTris[tIdx]
                if not triO then triO = poolGet("Triangle") pcall(function() triO.ZIndex = 2 end) hatTris[tIdx] = triO end
                if pOut and pIn and pTip then
                    GuiOcclude.setTriangle(triO, pTip, pOut, pIn, col, fillAlpha, true)
                else
                    triO.Visible = false
                end
                tIdx += 1
                local triI = hatTris[tIdx]
                if not triI then triI = poolGet("Triangle") pcall(function() triI.ZIndex = 3 end) hatTris[tIdx] = triI end
                if pMidO and pMidI and pMidT then
                    GuiOcclude.setTriangle(triI, pMidT, pMidO, pMidI, rimCol, clamp(fillAlpha * 0.78, 0.05, 0.85), true)
                else
                    triI.Visible = false
                end
            end
            eIdx += 1; setHatEdge(eIdx, pOut, pTip, rimCol, col, rimAlpha)
            eIdx += 1; setHatEdge(eIdx, pIn, pTip, rimCol, col, rimAlpha)
            eIdx += 1; setHatEdge(eIdx, pOut, pIn, col, rimCol, rimAlpha * 0.75)
            local nd = hatNodes[(side < 0) and 1 or 2]
            if not nd then nd = poolGet("Circle") pcall(function() nd.ZIndex = 20 end) hatNodes[(side < 0) and 1 or 2] = nd end
            if pTip then
                GuiOcclude.setCircle(nd, pTip, 2.5, 10, true, WHITE:Lerp(rimCol, 0.3), rimAlpha)
            else
                nd.Visible = false
            end
        end
        for k = tIdx + 1, #hatTris do hatTris[k].Visible = false end
        for k = eIdx + 1, #hatGlow do hatGlow[k].Visible = false end
        for k = eIdx + 1, #hatLines do hatLines[k].Visible = false end
        for n = 3, #hatNodes do hatNodes[n].Visible = false end
        return
    elseif ch.Shape == "Angel Halo" then
        for _, o in ipairs(hatTris) do o.Visible = false end
        local haloPos = headPos + v3(0, 0.72 + ch.Height * 0.56 + sin(t * 2.4) * 0.05, 0)
        local tilt1 = cfNew(haloPos) * cfAng(sin(t * 1.1) * 0.14, spin, cos(t * 0.9) * 0.12)
        local tilt2 = cfNew(haloPos + v3(0, 0.09, 0)) * cfAng(-sin(t * 1.1) * 0.14, -spin * 1.3, -cos(t * 0.9) * 0.12)
        drawRing(cam, tilt1, true, ch.Size * 0.62, 0, segs, hatGlow, hatLines, 0, rimCol, col, rimAlpha, 1.8)
        drawRing(cam, tilt2, true, ch.Size * 0.44, 0, segs, hatGlow, hatLines, segs, col, rimCol, rimAlpha * 0.8, 1.25)
        local _, headYaw, _ = head.CFrame:ToEulerAnglesYXZ()
        local wingFrame = cfNew(haloPos) * cfAng(sin(t * 1.1) * 0.08, headYaw, cos(t * 0.9) * 0.08)
        local eIdx = segs * 2
        local wingSpan = ch.Size * 0.75
        local flap = sin(t * 3.4) * 0.18
        for side = -1, 1, 2 do
            local rootW = wingFrame:PointToWorldSpace(v3(side * ch.Size * 0.62, 0, 0.04))
            local pRoot = projW2(cam, rootW)
            for tier = 1, 2 do
                local dy = (tier == 1) and (0.28 * ch.Height + flap) or (-0.12 * ch.Height - flap * 0.6)
                local len = (tier == 1) and wingSpan or (wingSpan * 0.72)
                local pTip = projW2(cam, wingFrame:PointToWorldSpace(v3(side * (ch.Size * 0.62 + len), dy, 0.22)))
                local pMid = projW2(cam, wingFrame:PointToWorldSpace(v3(side * (ch.Size * 0.62 + len * 0.55), dy + 0.14, 0.02)))
                eIdx += 1; setHatEdge(eIdx, pRoot, pTip, rimCol, col, rimAlpha)
                eIdx += 1; setHatEdge(eIdx, pRoot, pMid, col, rimCol, rimAlpha * 0.85)
                eIdx += 1; setHatEdge(eIdx, pMid, pTip, rimCol, col, rimAlpha * 0.9)
            end
            local ndIdx = (side < 0) and 1 or 2
            local nd = hatNodes[ndIdx]
            if not nd then nd = poolGet("Circle") pcall(function() nd.ZIndex = 20 end) hatNodes[ndIdx] = nd end
            if pRoot then
                GuiOcclude.setCircle(nd, pRoot, 2.7, 10, true, WHITE:Lerp(rimCol, 0.25), rimAlpha)
            else
                nd.Visible = false
            end
        end
        local cNd = hatNodes[3]
        if not cNd then cNd = poolGet("Circle") pcall(function() cNd.ZIndex = 20 end) hatNodes[3] = cNd end
        local pCenter = projW2(cam, haloPos + v3(0, 0.04, 0))
        if pCenter then
            GuiOcclude.setCircle(cNd, pCenter, 3.0 + sin(t * 4) * 0.5, 10, true, WHITE:Lerp(col, 0.3), rimAlpha * 0.9)
        else
            cNd.Visible = false
        end
        for k = eIdx + 1, #hatGlow do hatGlow[k].Visible = false end
        for k = eIdx + 1, #hatLines do hatLines[k].Visible = false end
        for n = 4, #hatNodes do hatNodes[n].Visible = false end
        return
    elseif ch.Shape == "Demon Horns" then
        for _, o in ipairs(hatTris) do o.Visible = false end
        local headCF = head.CFrame
        local s = ch.Size * 0.55
        local h = max(0.35, ch.Height * 0.95)
        local eIdx = 0
        for side = -1, 1, 2 do
            local prevPt, lastPt = nil, nil
            for st = 0, 4 do
                local f = st / 4
                local hx = side * (0.28 + f * 0.64 - (f ^ 2) * 0.18) * s
                local hy = 0.44 + (f ^ 1.15) * h * 1.15
                local hz = -0.22 + f * 0.34 - (f ^ 2) * 0.22
                local pt = projW2(cam, headCF:PointToWorldSpace(v3(hx, hy, hz)))
                if st > 0 then
                    eIdx += 1; setHatEdge(eIdx, prevPt, pt, rimCol, col, rimAlpha)
                end
                prevPt = pt
                lastPt = pt
            end
            local ndIdx = (side < 0) and 1 or 2
            local nd = hatNodes[ndIdx]
            if not nd then nd = poolGet("Circle") pcall(function() nd.ZIndex = 20 end) hatNodes[ndIdx] = nd end
            if lastPt then
                GuiOcclude.setCircle(nd, lastPt, 2.6, 10, true, WHITE:Lerp(rimCol, 0.3), rimAlpha)
            else
                nd.Visible = false
            end
        end
        for k = eIdx + 1, #hatGlow do hatGlow[k].Visible = false end
        for k = eIdx + 1, #hatLines do hatLines[k].Visible = false end
        for n = 3, #hatNodes do hatNodes[n].Visible = false end
        return
    elseif ch.Shape == "Oni Crown" then
        for _, o in ipairs(hatTris) do o.Visible = false end
        local headCF = head.CFrame
        local wheelCF = (headCF * cfNew(0, 0.28 + ch.Height * 0.24, 0.78)) * cfAng(math.pi * 0.5, 0, 0) * cfAng(0, spin * 1.25, 0)
        local rOut = ch.Size * 0.78
        local rIn = rOut * 0.64
        drawRing(cam, wheelCF, true, rOut, 0, segs, hatGlow, hatLines, 0, rimCol, col, rimAlpha, 1.8)
        local eIdx = segs
        local spokeStep = (math.pi * 2) / 6
        local isCustom = (ch.Style == "Custom")
        for k = 1, 6 do
            local a = (k - 1) * spokeStep
            local sc, sr = col, rimCol
            if not isCustom then sc, sr = styleColors(ch.Style, ch.Color, 1, k * 0.35) end
            local wIn = wheelCF:PointToWorldSpace(v3(cos(a) * rIn, 0, sin(a) * rIn))
            local wOut = wheelCF:PointToWorldSpace(v3(cos(a) * (rOut * 1.18), 0, sin(a) * (rOut * 1.18)))
            local pIn, pOut = projW2(cam, wIn), projW2(cam, wOut)
            eIdx += 1; setHatEdge(eIdx, pIn, pOut, sr, sc, rimAlpha)
            local aNext = a + spokeStep
            local pN = projW2(cam, wheelCF:PointToWorldSpace(v3(cos(aNext) * rIn, 0, sin(aNext) * rIn)))
            eIdx += 1; setHatEdge(eIdx, pIn, pN, sc, sr, rimAlpha * 0.8)
            local nd = hatNodes[k]
            if not nd then nd = poolGet("Circle") pcall(function() nd.ZIndex = 20 end) hatNodes[k] = nd end
            if pOut then
                GuiOcclude.setCircle(nd, pOut, 2.8 + sin(t * 4 + k) * 0.5, 10, true, WHITE:Lerp(sr, 0.35), rimAlpha)
            else
                nd.Visible = false
            end
        end
        for k = eIdx + 1, #hatGlow do hatGlow[k].Visible = false end
        for k = eIdx + 1, #hatLines do hatLines[k].Visible = false end
        for n = 7, #hatNodes do hatNodes[n].Visible = false end
        return
    end

    local apexWorld = headPos + v3(0, 0.55 + ch.Height, 0)
    local apexSp = cam:WorldToViewportPoint(apexWorld)
    if apexSp.Z <= 0.1 then
        hideHat()
        return
    end
    local apex2 = v2(apexSp.X, apexSp.Y)
    local baseCenter = headPos + v3(0, 0.52, 0)
    local fillAlpha = clamp(ch.Opacity, 0.1, 0.9)
    local isCustom = (ch.Style == "Custom")

    for i = 1, segs do
        local a = spin + (i - 1) * step
        local wp = baseCenter + v3(cos(a) * ch.Size, 0, sin(a) * ch.Size)
        local sp = cam:WorldToViewportPoint(wp)
        hatOk[i] = sp.Z > 0.1
        hatZ[i] = sp.Z
        hatPts[i] = hatOk[i] and v2(sp.X, sp.Y) or nil
    end

    for idx = 1, segs do
        local seg = hatSegOrder[idx]
        local i, j = seg.i, seg.j
        seg.z = (hatOk[i] and hatOk[j]) and ((hatZ[i] + hatZ[j]) * 0.5) or -9999
    end
    table.sort(hatSegOrder, sortHatSegDesc)

    for rank = 1, segs do
        local seg = hatSegOrder[rank]
        local i, j = seg.i, seg.j
        local p1, p2 = hatPts[i], hatPts[j]
        local ok = hatOk[i] and hatOk[j]
        local segCol, segRim = col, rimCol
        if not isCustom then segCol, segRim = styleColors(ch.Style, ch.Color, 1, (i - 1) / segs * 1.8) end

        if hasTriangle then
            local tri = hatTris[rank]
            if not tri then
                tri = poolGet("Triangle")
                pcall(function() tri.ZIndex = 1 + rank end)
                hatTris[rank] = tri
            elseif shapeChanged then
                pcall(function() tri.ZIndex = 1 + rank end)
            end
            if ok then
                GuiOcclude.setTriangle(tri, apex2, p1, p2, segCol, fillAlpha, true)
            else
                tri.Visible = false
            end
        end

        setHatEdge(i, ok and p1 or nil, ok and p2 or nil, segRim, segCol, rimAlpha)
    end
    local ribIdx = segs
    for rib = 0, 3 do
        local r = 1 + floor(rib * segs / 4)
        ribIdx += 1
        setHatEdge(ribIdx, hatOk[r] and apex2 or nil, hatPts[r], rimCol, col, rimAlpha * 0.36)
    end
    for k = ribIdx + 1, #hatGlow do hatGlow[k].Visible = false end
    for k = ribIdx + 1, #hatLines do hatLines[k].Visible = false end
    local apNd = hatNodes[1]
    if not apNd then apNd = poolGet("Circle") pcall(function() apNd.ZIndex = 20 end) hatNodes[1] = apNd end
    GuiOcclude.setCircle(apNd, apex2, 2.3, 10, true, WHITE:Lerp(rimCol, 0.35), rimAlpha)
    for n = 2, #hatNodes do hatNodes[n].Visible = false end
end

local function setAuraSeg(idx, p1, p2, col, glowCol, alpha, thick)
    setRingPair(auraDrawGlow, auraDrawOuter, idx, p1, p2, p1 ~= nil and p2 ~= nil, col, glowCol, alpha, thick)
end

local function setAuraInner(idx, p1, p2, col, alpha, thick)
    local ln = auraDrawInner[idx]
    if not ln then ln = poolGet("Line") pcall(function() ln.ZIndex = 3 end) auraDrawInner[idx] = ln end
    if p1 and p2 then
        GuiOcclude.setLine(ln, p1, p2, col, thick, alpha)
    else
        ln.Visible = false
    end
end

local function setAuraNode(idx, worldPos, cam, rad, col, alpha)
    local nd = auraDrawNodes[idx]
    if not nd then nd = poolGet("Circle") pcall(function() nd.ZIndex = 4 end) auraDrawNodes[idx] = nd end
    local sp = cam:WorldToViewportPoint(worldPos)
    if sp.Z > 0.1 then
        GuiOcclude.setCircle(nd, v2(sp.X, sp.Y), rad, 10, true, col, alpha)
    else
        nd.Visible = false
    end
end

local function updateAuraShape(cam, char, root, dt, aura)
    local t = clock()
    auraAngle = auraAngle + clamp(dt or 0.016, 0, 0.1) * 1.45
    local c1, c2 = styleColors(aura.Style, aura.Color, 1)
    local pulse = 1 + sin(t * 2.8) * 0.05
    local tr = clamp(aura.Transparency or 0.72, 0.1, 0.95)
    local alpha = clamp(((1 - tr) ^ 0.55) * 0.85 + 0.12, 0.12, 0.95)
    local bodyCenter = partPos(root) + v3(0, 0.15, 0)
    local shape = aura.Shape or "Orbitals"
    local isCustom = (aura.Style == "Custom")
    local usedSegs, usedInner, usedNodes = 0, 0, 0

    if shape == "Orbitals" then
        local r = aura.Size * pulse
        local cf1 = cfNew(bodyCenter) * cfAng(0.66, auraAngle, 0.24)
        local cf2 = cfNew(bodyCenter) * cfAng(-0.66, -auraAngle * 1.18, -0.24)
        local cf3 = cfNew(bodyCenter) * cfAng(sin(t * 1.4) * 0.28, auraAngle * 0.72, cos(t * 1.1) * 0.22)
        drawRing(cam, cf1, true, r, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, 0, c1, c2, alpha, 1.7)
        drawRing(cam, cf2, true, r * 0.88, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, C.RING_SEGMENTS, c2, c1, alpha * 0.9, 1.45)
        drawRing(cam, cf3, true, r * 1.10, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, C.RING_SEGMENTS * 2, c1:Lerp(c2, 0.5), c2, alpha * 0.78, 1.2)
        usedSegs = C.RING_SEGMENTS * 3
        local eqStep, eqR = (math.pi * 2) / 16, r * 1.02
        for i = 1, 16 do
            local a1 = -auraAngle * 0.75 + (i - 1) * eqStep
            local p1 = projW2(cam, bodyCenter + v3(cos(a1) * eqR, 0, sin(a1) * eqR))
            local p2 = projW2(cam, bodyCenter + v3(cos(a1 + eqStep * 0.52) * eqR, 0, sin(a1 + eqStep * 0.52) * eqR))
            setAuraInner(i, p1, p2, (i % 2 == 0) and c1 or c2, alpha * 0.58, 1.15)
        end
        usedInner = 16
        for n = 1, 6 do
            local ringIdx = ((n - 1) % 3) + 1
            local ringCF = (ringIdx == 1) and cf1 or ((ringIdx == 2) and cf2 or cf3)
            local rad = (ringIdx == 1) and r or ((ringIdx == 2) and r * 0.88 or r * 1.10)
            local na = auraAngle * (1.45 + ringIdx * 0.25) + (n > 3 and math.pi or 0)
            local nodePulse = (sin(t * 4.2 + n * 1.3) + 1) * 0.5
            setAuraNode(n, ringCF:PointToWorldSpace(v3(cos(na) * rad, 0, sin(na) * rad)), cam, 2.3 + nodePulse * 0.9, WHITE:Lerp(ringIdx == 2 and c1 or c2, 0.35), alpha)
        end
        local poleOff = r * 0.86 + sin(t * 2.8) * 0.14
        setAuraNode(7, bodyCenter + v3(0, poleOff, 0), cam, 2.8, WHITE:Lerp(c2, 0.3), alpha * 0.92)
        setAuraNode(8, bodyCenter - v3(0, poleOff, 0), cam, 2.8, WHITE:Lerp(c1, 0.3), alpha * 0.92)
        usedNodes = 8
    elseif shape == "Helix" then
        local steps = 30
        local radBase = aura.Size * 0.68 * pulse
        for strand = 0, 1 do
            local prevPt = nil
            for s = 0, steps do
                local f = s / steps
                local y = -2.6 + f * 4.9
                local taper = 0.62 + 0.38 * sin(f * math.pi)
                local ang = auraAngle * 2.15 + f * (math.pi * 4.2) + strand * math.pi
                local pt = projW2(cam, bodyCenter + v3(cos(ang) * radBase * taper, y, sin(ang) * radBase * taper))
                if s > 0 then
                    usedSegs += 1
                    local sc, sr = c1, c2
                    if not isCustom then sc, sr = styleColors(aura.Style, aura.Color, 1, f * 2.4 + strand * 0.8) end
                    setAuraSeg(usedSegs, prevPt, pt, sc, sr, alpha * (0.35 + 0.65 * sin(f * math.pi)), 1.85)
                end
                prevPt = pt
            end
        end
        for r = 1, 8 do
            local f = r / 9
            local y = -2.6 + f * 4.9
            local rad = radBase * (0.62 + 0.38 * sin(f * math.pi))
            local ang = auraAngle * 2.15 + f * (math.pi * 4.2)
            local p1 = projW2(cam, bodyCenter + v3(cos(ang) * rad, y, sin(ang) * rad))
            local p2 = projW2(cam, bodyCenter + v3(-cos(ang) * rad, y, -sin(ang) * rad))
            setAuraInner(r, p1, p2, c1:Lerp(c2, f), alpha * 0.52 * sin(f * math.pi), 1.2)
        end
        local baseStep, baseR = (math.pi * 2) / 16, radBase * 0.95
        for i = 1, 16 do
            local a1 = -auraAngle * 0.9 + (i - 1) * baseStep
            local a2 = a1 + baseStep * 0.68
            local p1 = projW2(cam, bodyCenter + v3(cos(a1) * baseR, -2.55, sin(a1) * baseR))
            local p2 = projW2(cam, bodyCenter + v3(cos(a2) * baseR, -2.55, sin(a2) * baseR))
            setAuraInner(8 + i, p1, p2, (i % 2 == 0) and c1 or c2, alpha * 0.65, 1.3)
        end
        usedInner = 24
        for n = 1, 6 do
            local strand = (n <= 3) and 0 or 1
            local f = ((t * 0.42 + (n - 1) / 6) % 1)
            local y = -2.6 + f * 4.9
            local rad = radBase * (0.62 + 0.38 * sin(f * math.pi))
            local ang = auraAngle * 2.15 + f * (math.pi * 4.2) + strand * math.pi
            local fade = sin(f * math.pi)
            setAuraNode(n, bodyCenter + v3(cos(ang) * rad, y, sin(ang) * rad), cam, 2.1 + fade * 1.0, WHITE:Lerp(strand == 0 and c1 or c2, 0.35), alpha * fade)
        end
        usedNodes = 6
    elseif shape == "Crown" then
        local cSegs = 8
        local cStep = (math.pi * 2) / cSegs
        local rBase = aura.Size * 0.88 * pulse
        local rMid = rBase * 0.82
        local spin = auraAngle * 0.65
        local yBot = -0.35 + sin(t * 2.2) * 0.08
        local yMid = 0.85 + sin(t * 2.2 + 0.4) * 0.08
        drawRing(cam, bodyCenter + v3(0, yBot, 0), false, rBase, spin, 16, auraDrawGlow, auraDrawOuter, 0, c1, c2, alpha * 0.82, 1.45)
        drawRing(cam, bodyCenter + v3(0, yMid, 0), false, rMid, spin, 16, auraDrawGlow, auraDrawOuter, 16, c2, c1, alpha * 0.92, 1.6)
        usedSegs = 32
        for i = 1, cSegs do
            local a1 = spin + (i - 1) * cStep
            local a2 = a1 + cStep
            local ta = a1 + cStep * 0.5
            local isMajor = (i % 2 == 1)
            local tipY = yMid + (isMajor and 1.48 or 0.82) + sin(t * 3.1 + i) * 0.06
            local tipR = isMajor and (rMid * 1.16) or (rMid * 1.06)
            local p1 = projW2(cam, bodyCenter + v3(cos(a1) * rMid, yMid, sin(a1) * rMid))
            local p2 = projW2(cam, bodyCenter + v3(cos(a2) * rMid, yMid, sin(a2) * rMid))
            local wTip = bodyCenter + v3(cos(ta) * tipR, tipY, sin(ta) * tipR)
            local pTip = projW2(cam, wTip)
            local sc, sr = c1, c2
            if not isCustom then sc, sr = styleColors(aura.Style, aura.Color, 1, (i - 1) * 0.4) end
            usedSegs += 1; setAuraSeg(usedSegs, p1, pTip, sr, sc, alpha, isMajor and 1.65 or 1.3)
            usedSegs += 1; setAuraSeg(usedSegs, p2, pTip, sr, sc, alpha, isMajor and 1.65 or 1.3)
            local pB1 = projW2(cam, bodyCenter + v3(cos(a1) * rBase, yBot, sin(a1) * rBase))
            local pB2 = projW2(cam, bodyCenter + v3(cos(ta) * rBase * 0.92, (yBot + yMid) * 0.5, sin(ta) * rBase * 0.92))
            setAuraInner(i * 2 - 1, pB1, p1, sc, alpha * 0.62, 1.15)
            setAuraInner(i * 2, pB2, pTip, sr, alpha * 0.42, 1.0)
            local jewelPulse = (sin(t * 3.8 + i * 0.8) + 1) * 0.5
            setAuraNode(i, wTip + v3(0, 0.14, 0), cam, (isMajor and 2.6 or 1.9) + jewelPulse * 0.6, WHITE:Lerp(isMajor and sr or sc, 0.38), alpha)
        end
        usedInner = 16
        usedNodes = cSegs
    elseif shape == "Sigil" then
        local gPos = rayGroundPos(char, root)
        local rOut = aura.Size * pulse
        local rIn = rOut * 0.74
        drawRing(cam, gPos, false, rOut, auraAngle * 0.5, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, 0, c1, c2, alpha, 1.65)
        drawRing(cam, gPos + v3(0, 0.04, 0), false, rIn, -auraAngle * 0.7, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, C.RING_SEGMENTS, c2, c1, alpha * 0.85, 1.25)
        usedSegs = C.RING_SEGMENTS * 2
        local starStep = (math.pi * 2) / 6
        local starR = rOut * 0.96
        for k = 1, 6 do
            local a1 = auraAngle * 0.55 + (k - 1) * starStep
            local a2 = a1 + starStep * 2
            local w1 = gPos + v3(cos(a1) * starR, 0.02, sin(a1) * starR)
            local p1 = projW2(cam, w1)
            local p2 = projW2(cam, gPos + v3(cos(a2) * starR, 0.02, sin(a2) * starR))
            usedSegs += 1
            setAuraSeg(usedSegs, p1, p2, c1:Lerp(c2, 0.45), c2, alpha * 0.9, 1.45)
            local pOut = projW2(cam, gPos + v3(cos(a1) * (rOut * 1.24), 0.02, sin(a1) * (rOut * 1.24)))
            setAuraInner(16 + k, p1, pOut, c2, alpha * 0.78, 1.3)
            setAuraNode(k, w1, cam, 2.5 + sin(t * 3.5 + k) * 0.45, WHITE:Lerp(c2, 0.35), alpha)
        end
        local diaStep, diaR = math.pi * 0.5, rIn * 0.94
        for k = 1, 4 do
            local a1 = -auraAngle * 0.95 + (k - 1) * diaStep
            local a2 = a1 + diaStep
            local w1 = gPos + v3(cos(a1) * diaR, 0.05, sin(a1) * diaR)
            local p1 = projW2(cam, w1)
            local p2 = projW2(cam, gPos + v3(cos(a2) * diaR, 0.05, sin(a2) * diaR))
            usedSegs += 1
            setAuraSeg(usedSegs, p1, p2, c2, c1, alpha * 0.85, 1.25)
            setAuraNode(6 + k, w1, cam, 2.0, WHITE:Lerp(c1, 0.35), alpha * 0.9)
        end
        local haloStep, haloR = (math.pi * 2) / 16, rOut * 1.13
        for i = 1, 16 do
            local a1 = -auraAngle * 0.4 + (i - 1) * haloStep
            local p1 = projW2(cam, gPos + v3(cos(a1) * haloR, 0.02, sin(a1) * haloR))
            local p2 = projW2(cam, gPos + v3(cos(a1 + haloStep * 0.56) * haloR, 0.02, sin(a1 + haloStep * 0.56) * haloR))
            setAuraInner(i, p1, p2, (i % 2 == 0) and c1 or c2, alpha * 0.65, 1.2)
        end
        usedInner = 22
        usedNodes = 10
    elseif shape == "Galaxy" then
        local r = aura.Size * pulse
        local cf1 = cfNew(bodyCenter) * cfAng(0.38, auraAngle * 0.65, 0.22)
        local cf2 = cfNew(bodyCenter) * cfAng(-0.32, -auraAngle * 1.1, -0.18)
        local cf3 = cfNew(bodyCenter) * cfAng(0.08, auraAngle * 1.4, -0.1)
        drawRing(cam, cf1, true, r * 1.24, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, 0, c1, c2, alpha * 0.92, 1.7)
        drawRing(cam, cf2, true, r * 0.72, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, C.RING_SEGMENTS, c2, c1, alpha * 0.85, 1.35)
        drawRing(cam, cf3, true, r * 0.96, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, C.RING_SEGMENTS * 2, c1:Lerp(c2, 0.5), c2, alpha * 0.7, 1.1)
        usedSegs = C.RING_SEGMENTS * 3
        local armIdx = 0
        for arm = 0, 1 do
            local prevPt = nil
            for s = 0, 12 do
                local f = s / 12
                local sr = r * (0.32 + f * 0.96)
                local sa = auraAngle * 0.85 + arm * math.pi + f * 2.6
                local pt = projW2(cam, cf1:PointToWorldSpace(v3(cos(sa) * sr, 0, sin(sa) * sr)))
                if s > 0 then
                    armIdx += 1
                    setAuraInner(armIdx, prevPt, pt, c1:Lerp(c2, f), alpha * (0.25 + 0.7 * sin(f * math.pi)), 1.35)
                end
                prevPt = pt
            end
        end
        usedInner = armIdx
        for n = 1, 8 do
            local isOuter = (n <= 4)
            local ringCF = isOuter and cf1 or ((n <= 6) and cf2 or cf3)
            local rad = isOuter and (r * 1.24) or ((n <= 6) and (r * 0.72) or (r * 0.96))
            local na = auraAngle * (isOuter and 0.9 or -1.4) + n * 1.57
            local nodePulse = (sin(t * 4.2 + n * 1.1) + 1) * 0.5
            setAuraNode(n, ringCF:PointToWorldSpace(v3(cos(na) * rad, 0, sin(na) * rad)), cam, (isOuter and 2.5 or 2.0) + nodePulse * 0.85, WHITE:Lerp(isOuter and c2 or c1, 0.35), alpha * (0.6 + 0.4 * nodePulse))
        end
        usedNodes = 8
    elseif shape == "Vortex" then
        local rBase = aura.Size * pulse
        for k = 0, 3 do
            local prog = ((t * 0.72 + k * 0.25) % 1)
            local yOff = -2.2 + prog * 4.3
            local rad = rBase * (0.34 + (prog ^ 0.85) * 0.92)
            local fade = sin(prog * math.pi)
            local cf = cfNew(bodyCenter + v3(0, yOff, 0)) * cfAng(sin(t * 1.35 + k * 1.57) * 0.14, auraAngle * 1.45 + k * 0.8, cos(t * 1.1 + k * 1.57) * 0.08)
            drawRing(cam, cf, true, rad, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, k * C.RING_SEGMENTS, k % 2 == 0 and c1 or c2, c2, alpha * fade, 1.55)
        end
        usedSegs = C.RING_SEGMENTS * 4
        local ribIdx = 0
        for strand = 0, 1 do
            local prevPt = nil
            for s = 0, 14 do
                local f = s / 14
                local y = -2.2 + f * 4.3
                local rad = rBase * (0.36 + (f ^ 0.85) * 0.88)
                local ang = auraAngle * 2.6 + f * (math.pi * 3.4) + strand * math.pi
                local pt = projW2(cam, bodyCenter + v3(cos(ang) * rad, y, sin(ang) * rad))
                if s > 0 then
                    ribIdx += 1
                    setAuraInner(ribIdx, prevPt, pt, strand == 0 and c1 or c2, alpha * 0.65 * sin(f * math.pi), 1.3)
                end
                prevPt = pt
            end
        end
        usedInner = ribIdx
        for n = 1, 8 do
            local prog = ((t * 0.72 + (n - 1) / 8) % 1)
            local yOff = -2.2 + prog * 4.3
            local rad = rBase * (0.38 + (prog ^ 0.85) * 0.84)
            local na = auraAngle * 2.6 + prog * (math.pi * 3.4) + (n % 2) * math.pi
            local fade = sin(prog * math.pi)
            setAuraNode(n, bodyCenter + v3(cos(na) * rad, yOff, sin(na) * rad), cam, 2.0 + fade * 0.9, WHITE:Lerp(n % 2 == 0 and c1 or c2, 0.35), alpha * fade)
        end
        usedNodes = 8
    elseif shape == "Atom" then
        local r = aura.Size * 0.98 * pulse
        local tilt1 = cfNew(bodyCenter) * cfAng(0.68, auraAngle * 0.4, 0.25)
        local tilt2 = cfNew(bodyCenter) * cfAng(-0.68, -auraAngle * 0.4, 0.85)
        local tilt3 = cfNew(bodyCenter) * cfAng(0.18, auraAngle * 0.5, -0.95)
        drawRing(cam, tilt1, true, r, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, 0, c1, c2, alpha * 0.9, 1.45)
        drawRing(cam, tilt2, true, r, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, C.RING_SEGMENTS, c2, c1, alpha * 0.9, 1.45)
        drawRing(cam, tilt3, true, r, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, C.RING_SEGMENTS * 2, c1:Lerp(c2, 0.5), c2, alpha * 0.85, 1.35)
        usedSegs = C.RING_SEGMENTS * 3
        local nucR, nucStep = r * 0.24, (math.pi * 2) / 12
        local ncf1 = cfNew(bodyCenter) * cfAng(0.5, auraAngle * 2.8, 0.4)
        local ncf2 = cfNew(bodyCenter) * cfAng(-0.5, -auraAngle * 3.2, 1.1)
        for i = 1, 12 do
            local a1, a2 = (i - 1) * nucStep, i * nucStep
            setAuraInner(i, projW2(cam, ncf1:PointToWorldSpace(v3(cos(a1) * nucR, 0, sin(a1) * nucR))), projW2(cam, ncf1:PointToWorldSpace(v3(cos(a2) * nucR, 0, sin(a2) * nucR))), c2, alpha * 0.88, 1.25)
            setAuraInner(12 + i, projW2(cam, ncf2:PointToWorldSpace(v3(cos(a1) * nucR, 0, sin(a1) * nucR))), projW2(cam, ncf2:PointToWorldSpace(v3(cos(a2) * nucR, 0, sin(a2) * nucR))), c1, alpha * 0.88, 1.25)
        end
        usedInner = 24
        for n = 1, 6 do
            local orbitIdx = ((n - 1) % 3) + 1
            local ringCF = (orbitIdx == 1) and tilt1 or ((orbitIdx == 2) and tilt2 or tilt3)
            local na = auraAngle * 2.4 + (n > 3 and math.pi or 0) + orbitIdx * 1.1
            setAuraNode(n, ringCF:PointToWorldSpace(v3(cos(na) * r, 0, sin(na) * r)), cam, 2.9, WHITE:Lerp(orbitIdx == 2 and c1 or c2, 0.35), alpha)
        end
        setAuraNode(7, bodyCenter, cam, 3.6 + sin(t * 5.0) * 0.7, WHITE:Lerp(c1, 0.25), alpha * 0.95)
        usedNodes = 7
    elseif shape == "Ki Burst" then
        local gPos = rayGroundPos(char, root)
        local rBase = aura.Size * 0.92 * pulse
        drawRing(cam, gPos, false, rBase, auraAngle * 1.2, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, 0, c1, c2, alpha * 0.92, 1.7)
        usedSegs = C.RING_SEGMENTS
        for k = 1, 8 do
            local baseAng = auraAngle * 0.9 + (k - 1) * (math.pi * 0.25)
            local flicker = ((t * 1.85 + k * 0.37) % 1)
            local rad = rBase * (0.58 + 0.38 * (1 - flicker * 0.6))
            local prevPt = nil
            for s = 0, 4 do
                local f = s / 4
                local y = -2.4 + (f + flicker * 0.45) * 4.8
                local twist = baseAng + sin(t * 7.5 + k + f * 3.0) * 0.28
                local rAt = rad * (1 - f * 0.42)
                local pt = projW2(cam, bodyCenter + v3(cos(twist) * rAt, y, sin(twist) * rAt))
                if s > 0 then
                    usedSegs += 1
                    local sc, sr = c1, c2
                    if not isCustom then sc, sr = styleColors(aura.Style, aura.Color, 1.4, k * 0.3 + f) end
                    setAuraSeg(usedSegs, prevPt, pt, sc, sr, alpha * (1 - f * 0.45), 1.8 - f * 0.6)
                end
                prevPt = pt
            end
            local boltTop = bodyCenter + v3(cos(baseAng) * (rBase * 0.82), -1.8 + flicker * 4.6, sin(baseAng) * (rBase * 0.82))
            local boltBot = boltTop - v3(0, 1.15, 0)
            usedInner += 1
            setAuraInner(usedInner, projW2(cam, boltBot), projW2(cam, boltTop), WHITE:Lerp(c2, 0.35), alpha * sin(flicker * math.pi), 1.45)
            usedNodes += 1
            setAuraNode(usedNodes, boltTop, cam, 2.3 + sin(t * 6 + k) * 0.6, WHITE:Lerp(c1, 0.25), alpha * sin(flicker * math.pi))
        end
    elseif shape == "Magic Circle" then
        local gPos = rayGroundPos(char, root)
        local rOut = aura.Size * 1.12 * pulse
        local rMid = rOut * 0.78
        local rIn = rOut * 0.52
        drawRing(cam, gPos, false, rOut, auraAngle * 0.55, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, 0, c1, c2, alpha, 1.65)
        drawRing(cam, gPos + v3(0, 0.03, 0), false, rIn, -auraAngle * 0.9, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, C.RING_SEGMENTS, c2, c1, alpha * 0.88, 1.3)
        usedSegs = C.RING_SEGMENTS * 2
        local hStep = (math.pi * 2) / 6
        for k = 1, 6 do
            local a1 = auraAngle * 0.55 + (k - 1) * hStep
            local a2 = a1 + hStep * 2
            local w1 = gPos + v3(cos(a1) * rOut * 0.97, 0.02, sin(a1) * rOut * 0.97)
            local w2 = gPos + v3(cos(a2) * rOut * 0.97, 0.02, sin(a2) * rOut * 0.97)
            usedSegs += 1
            setAuraSeg(usedSegs, projW2(cam, w1), projW2(cam, w2), c1:Lerp(c2, 0.4), c2, alpha * 0.92, 1.45)
            usedInner += 1
            setAuraInner(usedInner, projW2(cam, w1), projW2(cam, w1 + v3(0, 1.4 + sin(t * 3 + k) * 0.4, 0)), c2, alpha * 0.52, 1.15)
            usedNodes += 1
            setAuraNode(usedNodes, w1, cam, 2.7 + sin(t * 4 + k) * 0.4, WHITE:Lerp(c2, 0.3), alpha)
        end
        for k = 1, 4 do
            local a1 = -auraAngle * 0.85 + (k - 1) * (math.pi * 0.5)
            local a2 = a1 + math.pi * 0.5
            usedSegs += 1
            setAuraSeg(usedSegs, projW2(cam, gPos + v3(cos(a1) * rMid, 0.04, sin(a1) * rMid)), projW2(cam, gPos + v3(cos(a2) * rMid, 0.04, sin(a2) * rMid)), c2, c1, alpha * 0.85, 1.25)
        end
    elseif shape == "Sakura Storm" then
        local rBase = aura.Size * 0.95 * pulse
        local gPos = rayGroundPos(char, root)
        drawRing(cam, gPos, false, rBase * 0.95, auraAngle * 0.8, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, 0, c1, c2, alpha * 0.72, 1.3)
        usedSegs = C.RING_SEGMENTS
        for k = 1, 12 do
            local prog = ((t * 0.36 + (k - 1) / 12) % 1)
            local fade = sin(prog * math.pi)
            local ang = auraAngle * 1.8 + k * 0.52 + prog * 3.8
            local rad = rBase * (0.68 + 0.42 * sin(prog * math.pi + k))
            local cy = -2.2 + prog * 4.5
            local center = bodyCenter + v3(cos(ang) * rad, cy, sin(ang) * rad)
            local pCF = cfNew(center) * cfAng(t * 2.2 + k, ang + t * 1.4, sin(t * 2.5 + k) * 0.9)
            local sc, sr = c1, c2
            if not isCustom then sc, sr = styleColors(aura.Style, aura.Color, 1, k * 0.35) end
            local pTop = projW2(cam, pCF:PointToWorldSpace(v3(0, 0.22, 0)))
            local pBot = projW2(cam, pCF:PointToWorldSpace(v3(0, -0.22, 0)))
            local pL = projW2(cam, pCF:PointToWorldSpace(v3(-0.14, 0, 0)))
            local pR = projW2(cam, pCF:PointToWorldSpace(v3(0.14, 0, 0)))
            usedSegs += 1; setAuraSeg(usedSegs, pTop, pL, sc, sr, alpha * fade, 1.35)
            usedSegs += 1; setAuraSeg(usedSegs, pL, pBot, sc, sr, alpha * fade, 1.35)
            usedSegs += 1; setAuraSeg(usedSegs, pBot, pR, sr, sc, alpha * fade, 1.35)
            usedInner += 1; setAuraInner(usedInner, pR, pTop, sr, alpha * fade, 1.25)
            usedNodes += 1; setAuraNode(usedNodes, center, cam, 2.0 + fade * 0.7, WHITE:Lerp(sr, 0.35), alpha * fade * 0.85)
        end
    elseif shape == "Domain Sphere" then
        local r = aura.Size * 1.08 * pulse
        local cf1 = cfNew(bodyCenter) * cfAng(0.45, auraAngle * 0.55, 0.15)
        local cf2 = cfNew(bodyCenter) * cfAng(-0.55, -auraAngle * 0.65, 0.92)
        local cf3 = cfNew(bodyCenter) * cfAng(0.95, auraAngle * 0.45, -0.65)
        drawRing(cam, cf1, true, r, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, 0, c1, c2, alpha * 0.88, 1.5)
        drawRing(cam, cf2, true, r, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, C.RING_SEGMENTS, c2, c1, alpha * 0.85, 1.4)
        drawRing(cam, cf3, true, r, 0, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, C.RING_SEGMENTS * 2, c1:Lerp(c2, 0.5), c2, alpha * 0.78, 1.3)
        usedSegs = C.RING_SEGMENTS * 3
        for m = 1, 6 do
            local ma = auraAngle * 0.4 + (m - 1) * (math.pi / 3)
            local pN = projW2(cam, bodyCenter + v3(0, r * 0.96, 0))
            local pE = projW2(cam, bodyCenter + v3(cos(ma) * r * 0.96, 0, sin(ma) * r * 0.96))
            local pS = projW2(cam, bodyCenter + v3(0, -r * 0.96, 0))
            usedInner += 1; setAuraInner(usedInner, pN, pE, (m % 2 == 0) and c1 or c2, alpha * 0.48, 1.1)
            usedInner += 1; setAuraInner(usedInner, pE, pS, (m % 2 == 0) and c2 or c1, alpha * 0.48, 1.1)
        end
        for n = 1, 8 do
            local rIdx = ((n - 1) % 3) + 1
            local rCF = (rIdx == 1) and cf1 or ((rIdx == 2) and cf2 or cf3)
            local na = auraAngle * 1.4 + n * 0.9
            setAuraNode(n, rCF:PointToWorldSpace(v3(cos(na) * r, 0, sin(na) * r)), cam, 2.6 + sin(t * 4.5 + n) * 0.5, WHITE:Lerp(rIdx == 2 and c1 or c2, 0.35), alpha)
        end
        usedNodes = 8
    else
        local gPos = rayGroundPos(char, root)
        local outerR = aura.Size * pulse
        local innerR = outerR * 0.56
        drawRing(cam, gPos, false, outerR, auraAngle * 0.65, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, 0, c1, c2, alpha, 1.65)
        drawRing(cam, gPos + v3(0, 0.03, 0), false, innerR, -auraAngle * 1.15, C.RING_SEGMENTS, auraDrawGlow, auraDrawOuter, C.RING_SEGMENTS, c2, c1, alpha * 0.82, 1.25)
        usedSegs = C.RING_SEGMENTS * 2
        local midStep, midR = (math.pi * 2) / 16, outerR * 0.78
        for i = 1, 16 do
            local a1 = -auraAngle * 0.9 + (i - 1) * midStep
            local p1 = projW2(cam, gPos + v3(cos(a1) * midR, 0.02, sin(a1) * midR))
            local p2 = projW2(cam, gPos + v3(cos(a1 + midStep * 0.58) * midR, 0.02, sin(a1 + midStep * 0.58) * midR))
            setAuraInner(i, p1, p2, (i % 2 == 0) and c1 or c2, alpha * 0.72, 1.25)
        end
        local tickStep = (math.pi * 2) / 8
        for k = 1, 8 do
            local ta = auraAngle * 0.65 + (k - 1) * tickStep
            local cx, cz = cos(ta), sin(ta)
            local ext = 1.02 + 0.1 * sin(t * 3.4 + k * 0.8)
            local p1 = projW2(cam, gPos + v3(cx * (innerR * 0.94), 0.02, cz * (innerR * 0.94)))
            local p2 = projW2(cam, gPos + v3(cx * (outerR * ext), 0.02, cz * (outerR * ext)))
            setAuraInner(16 + k, p1, p2, c1:Lerp(c2, 0.5), alpha * 0.62, 1.2)
        end
        usedInner = 24
        for n = 1, 4 do
            local na = auraAngle * 0.65 + (n - 1) * (math.pi * 0.5)
            setAuraNode(n, gPos + v3(cos(na) * outerR, 0.03, sin(na) * outerR), cam, 2.7, WHITE:Lerp(c2, 0.35), alpha)
        end
        for n = 1, 2 do
            local na = -auraAngle * 1.9 + (n - 1) * math.pi
            setAuraNode(4 + n, gPos + v3(cos(na) * innerR, 0.04, sin(na) * innerR), cam, 2.2, WHITE:Lerp(c1, 0.35), alpha * 0.92)
        end
        usedNodes = 6
    end

    for k = usedSegs + 1, #auraDrawGlow do auraDrawGlow[k].Visible = false end
    for k = usedSegs + 1, #auraDrawOuter do auraDrawOuter[k].Visible = false end
    for k = usedInner + 1, #auraDrawInner do auraDrawInner[k].Visible = false end
    for k = usedNodes + 1, #auraDrawNodes do auraDrawNodes[k].Visible = false end

    if aura.Particles then
        ensureAuraParticles(root)
        auraEmitter.Enabled = true
        if not auraSeq or colorDelta(c1, auraSeqC1) > 0.015 or colorDelta(c2, auraSeqC2) > 0.015 then
            auraSeqC1, auraSeqC2 = c1, c2
            auraSeq = ColorSequence.new(c1, c2)
            auraEmitter.Color = auraSeq
        end
    elseif auraEmitter then
        auraEmitter.Enabled = false
    end

    if aura.GlowLight then
        ensureAuraLight(root)
        auraLight.Enabled = true
        auraLight.Color = c1
        auraLight.Range = clamp(aura.Size * 3.8, 6, 26)
        auraLight.Brightness = 1.6
    elseif auraLight then
        auraLight.Enabled = false
    end
end

local function updateLocalEffects(dt)
    local cam = workspace.CurrentCamera
    local char = LP and LP.Character
    local root = getRootPart(char)
    if not cam or not char or not char.Parent or not isPartValid(root) then
        if lastEffectCharacter then clearLocalEffects() end
        return
    end
    if lastEffectCharacter ~= char then
        clearLocalEffects()
        lastEffectCharacter = char
    end

    local humanoid = char:FindFirstChildOfClass("Humanoid")

    local aura = cfg().PlayerAura
    if aura.Enabled then
        updateAuraShape(cam, char, root, dt, aura)
    else
        hideRingDrawings()
        if auraEmitter then auraEmitter.Enabled = false end
        if auraLight then auraLight.Enabled = false end
    end

    local after = cfg().Afterimage
    local trail = cfg().ParticleTrail
    if trail.Enabled then
        local life = clamp(trail.Lifetime, 0.1, 2)
        local mode = trail.Mode or "Orbit"
        local pattern = trail.Pattern or "Smooth"
        local width = trail.Width or 0.14
        local withSparks = trail.Sparks == true
        ensureTrail(char, root, mode, pattern, width, life, withSparks)
        local spd = clamp(trail.Speed or 1.0, 0.25, 3.0)
        local c1, c2 = styleColors(trail.Style, trail.Color, spd)
        local seqChanged = not trailSeq or colorDelta(c1, trailSeqC1) > 0.015 or colorDelta(c2, trailSeqC2) > 0.015
        if seqChanged then
            trailSeqC1, trailSeqC2 = c1, c2
            trailSeq = ColorSequence.new(c1, c2)
            trailCoreSeq = ColorSequence.new(WHITE:Lerp(c1, 0.28), WHITE:Lerp(c2, 0.38))
        end
        if #trailOrbitPairs > 0 then
            local tNow = clock() * 3.1 * spd
            for k, pair in ipairs(trailOrbitPairs) do
                if pair.a0 and pair.a0.Parent and pair.a1 and pair.a1.Parent then
                    local ang, pos
                    if pair.kind == "Helix" then
                        ang = tNow * 1.45 + pair.phase
                        local rad = 1.50
                        local y = sin(tNow * 0.65 + pair.phase * 0.5) * 2.05
                        pos = v3(cos(ang) * rad, y, sin(ang) * rad)
                    elseif pair.kind == "Halo" then
                        ang = tNow * 1.55 + pair.phase
                        local rad = 1.25 + sin(tNow * 1.8 + k) * 0.10
                        local y = 2.40 + sin(tNow * 2.1 + pair.phase) * 0.18
                        pos = v3(cos(ang) * rad, y, sin(ang) * rad)
                    elseif pair.kind == "VoidSlash" then
                        ang = tNow * 1.75 + pair.phase + sin(tNow * 1.15 + pair.phase) * 0.45
                        local rad = 2.25
                        local px, pz = cos(ang) * rad, sin(ang) * rad
                        local tilt = (pair.tier == 1) and 0.62 or ((pair.tier == 2) and -0.62 or 0.14)
                        pos = v3(px, sin(ang) * sin(tilt) * rad + 0.15, cos(tilt) * pz)
                    elseif pair.kind == "Kagune" then
                        ang = tNow * 1.35 + pair.phase
                        local arch = sin(ang)
                        local swayX = pair.side * (1.15 + (0.65 + arch * 0.65) + cos(ang * 0.5) * 0.25)
                        local swayY = pair.tier + sin(ang * 1.4) * 0.95 + cos(ang * 0.7) * 0.32
                        local swayZ = 1.55 + cos(ang) * 0.65
                        pos = v3(swayX, swayY, swayZ)
                    elseif pair.kind == "Bankai" then
                        ang = tNow * 1.9 + pair.phase + sin(tNow * 1.4) * 0.35
                        local rad = 2.15 + cos(ang) * 0.35
                        local tilt = (pair.tier == 1) and 0.58 or -0.58
                        pos = v3(cos(ang) * rad, sin(ang) * sin(tilt) * rad, sin(ang) * cos(tilt) * rad)
                    elseif pair.kind == "NineTails" then
                        ang = tNow * 1.25 - abs(pair.rank) * 0.28 + pair.phase
                        local whip = sin(ang) * 0.92 + sin(ang * 2.0) * 0.26
                        local reach = 2.65 + cos(ang * 0.9) * 0.45
                        local swayX = sin(pair.spread) * reach + whip * cos(pair.spread)
                        local swayY = -0.18 + (4 - abs(pair.rank)) * 0.16 + sin(ang * 1.3) * 0.55
                        local swayZ = 1.15 + cos(pair.spread) * reach * 0.78 - abs(whip) * 0.22
                        pos = v3(swayX, swayY, swayZ)
                    elseif pair.kind == "WingTip" then
                        ang = tNow * 1.35 + pair.phase
                        local sweep = sin(ang)
                        local flapY = (pair.upper and 0.95 or 0.05) + sweep * 0.82
                        local spanX = pair.side * (2.05 + cos(ang) * 0.45)
                        local zOff = 1.05 + sin(ang * 2) * 0.28
                        pos = v3(spanX, flapY, zOff)
                    elseif pair.kind == "FeatheredWing" then
                        ang = tNow * 1.2 + pair.phase
                        local flapY = (1.1 - pair.tier * 0.38) + sin(ang) * 0.58
                        local spanX = pair.side * (1.75 + pair.tier * 0.32 + cos(ang) * 0.28)
                        local zOff = 0.95 + (3 - pair.tier) * 0.14 + sin(ang * 2) * 0.18
                        pos = v3(spanX, flapY, zOff)
                    elseif pair.kind == "LimbWisp" then
                        ang = tNow * 1.9 + pair.phase
                        pos = pair.base + v3(cos(ang) * pair.rad, sin(ang * 1.5) * (pair.rad * 0.45), sin(ang) * pair.rad)
                    elseif pair.kind == "WaistAura" then
                        ang = tNow * 1.4 + pair.phase
                        pos = v3(cos(ang) * 1.85, -0.35 + sin(ang * 2) * 0.25, sin(ang) * 1.85)
                    else
                        ang = tNow * 1.25 + pair.phase
                        local rad = 2.08 + sin(tNow * 0.65 + k) * 0.22
                        local tilt = (k == 1) and 0.48 or ((k == 2) and -0.48 or 0.14)
                        local y = sin(ang) * sin(tilt) * rad + cos(tNow * 0.75 + k) * 0.35
                        pos = v3(cos(ang) * rad, y, sin(ang) * cos(tilt * 0.5) * rad)
                    end
                    local vel = pair.prevPos and (pos - pair.prevPos) or v3(0.01, 0, 0.01)
                    pair.prevPos = pos
                    local wOff
                    if vel.Magnitude > 1e-4 then
                        local perp = vel:Cross(v3(0, 1, 0))
                        if perp.Magnitude < 1e-4 then perp = vel:Cross(v3(1, 0, 0)) end
                        wOff = perp.Unit * pair.hw
                    else
                        wOff = v3(0, pair.hw, 0)
                    end
                    pair.a0.Position = pos + wOff
                    pair.a1.Position = pos - wOff
                end
            end
        end
        for _, tr in ipairs(trailObjects) do
            if tr.Lifetime ~= life then tr.Lifetime = life end
            if seqChanged or not tr.Enabled then tr.Color = trailSeq end
            if not tr.Enabled then tr.Enabled = true end
        end
        for _, tr in ipairs(trailCoreObjects) do
            if tr.Lifetime ~= life * 0.88 then tr.Lifetime = life * 0.88 end
            if seqChanged or not tr.Enabled then tr.Color = trailCoreSeq end
            if not tr.Enabled then tr.Enabled = true end
        end
        for _, em in ipairs(trailEmitters) do
            if seqChanged or not em.Enabled then em.Color = trailCoreSeq end
            if not em.Enabled then em.Enabled = true end
        end
    elseif #trailObjects > 0 then
        clearTrail()
    end

    if after.Enabled then
        local alive = not humanoid or humanoid.Health > 0
        if alive then
            local vel = root.AssemblyLinearVelocity or root.Velocity
            local spd = vel.Magnitude
            local minSpd = clamp(after.MinSpeed or 4, 0, 50)
            local mode = after.TriggerMode or "Moving"
            local shouldSpawn = false
            if mode == "Always" then
                shouldSpawn = true
            elseif mode == "Dash/Air" then
                local airborne = humanoid and humanoid.FloorMaterial == Enum.Material.Air
                shouldSpawn = airborne or (spd >= math.max(minSpd, 20))
            else
                shouldSpawn = (minSpd > 0 and spd >= minSpd)
                    or (minSpd == 0 and (spd > 0.6 or (humanoid and humanoid.MoveDirection.Magnitude > 0.05)))
            end
            local nowAfter = clock()
            if shouldSpawn and nowAfter - lastAfterimage >= clamp(after.Interval, 0.03, 0.8) then
                lastAfterimage = nowAfter
                makeAfterimage(char)
            end
        end
        updateAfterimages(cam, root)
    elseif #afterimages > 0 or #afterArcLines > 0 then
        clearAfterimages()
    end

    updateChinaHat(cam, char)
    updateJumpRings(cam, char, root, humanoid)

    local sat = cfg().Satellites
    if sat.Enabled and (not humanoid or humanoid.Health > 0) then
        local cnt = clamp(floor(sat.Count or 3), 1, 6)
        local shape = sat.Shape or "Star"
        if shape == "Cyber Drone" or shape == "Shard" then shape = "Star"
        elseif shape == "Seraph" then shape = "Sakura"
        elseif shape == "Crystal" then shape = "Lotus"
        elseif shape == "Lantern" then shape = "Clover"
        elseif shape == "Blade" then shape = "Crescent"
        elseif shape == "Disc" then shape = "Snowflake"
        elseif shape == "Orb" then shape = "Planet" end
        local sz = clamp(sat.Size or 0.45, 0.2, 1.2)
        local needBuild = (#satItems ~= cnt or satShapeCur ~= shape or abs(satSizeCur - sz) > 0.005)
        if not needBuild then
            for _, item in ipairs(satItems) do
                if not item.part or not item.part.Parent then needBuild = true break end
            end
        end
        local rootPos = partPos(root)
        if needBuild then
            clearSatellites()
            satShapeCur, satCountCur, satSizeCur = shape, cnt, sz
            local par = workspace.CurrentCamera or workspace
            local function mkOrb(parent, size, kind, mat, tr, mode, offset, anim, ax, ay, az)
                local sp = Instance.new("Part")
                sp.Name, sp.Anchored, sp.CastShadow, sp.Massless = "GlupostSatSub", true, false, true
                sp.CanCollide, sp.CanTouch, sp.CanQuery = false, false, false
                sp.Material = mat or Enum.Material.Neon
                sp.Transparency = tr or 0.1
                if kind == "ball" then
                    sp.Shape = Enum.PartType.Ball
                elseif kind == "wedge" then
                    sp.Shape = Enum.PartType.Wedge
                elseif kind == "cyl" then
                    sp.Shape = Enum.PartType.Cylinder
                else
                    sp.Shape = Enum.PartType.Block
                end
                sp.Size = size
                if kind == "sphere" then
                    local sm = Instance.new("SpecialMesh")
                    sm.MeshType = Enum.MeshType.Sphere
                    sm.Parent = sp
                end
                sp.Parent = parent
                return { part = sp, offset = offset or cfNew(), mode = mode or 1, baseTr = tr or 0.1, anim = anim, ax = ax, ay = ay, az = az }
            end
            for i = 1, cnt do
                local p = Instance.new("Part")
                p.Name, p.Anchored, p.CastShadow, p.Massless = "GlupostSatellite", true, false, true
                p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
                p.Material, p.Transparency = Enum.Material.Neon, 0.1
                local subs = {}
                local rootMode = 1
                local rootBaseTr = 0.1

                if shape == "Star" then
                    p.Shape, p.Size = Enum.PartType.Ball, v3(sz * 0.24, sz * 0.24, sz * 0.24)
                    rootMode, rootBaseTr = "blade", 0.02
                    for k = 1, 4 do
                        local pa = (k - 1) * (math.pi * 0.5)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.14, sz * 0.11, sz * 0.78), "sphere", Enum.Material.Neon, 0.04, 1, cfAng(0, pa, 0) * cfNew(0, 0, -0.38 * sz))
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.07, sz * 0.06, sz * 0.74), "sphere", Enum.Material.Neon, 0.02, "blade", cfAng(0, pa, 0) * cfNew(0, 0.03 * sz, -0.39 * sz))
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.09, sz * 0.08, sz * 0.48), "sphere", Enum.Material.Neon, 0.08, 2, cfAng(0, pa + math.pi * 0.25, 0) * cfNew(0, 0, -0.26 * sz))
                    end
                    for k = 1, 12 do
                        local ra = (k - 1) * (math.pi * 2 / 12)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.24, sz * 0.035, sz * 0.045), "sphere", Enum.Material.Neon, 0.16, 2, cfAng(0.28, 0, -0.18) * cfAng(0, ra, 0) * cfNew(0, 0, 0.80 * sz), "spinY", ra, 0.80 * sz)
                    end
                elseif shape == "Sakura" then
                    p.Shape, p.Size = Enum.PartType.Block, v3(sz * 0.24, sz * 0.18, sz * 0.24)
                    do local sm = Instance.new("SpecialMesh") sm.MeshType = Enum.MeshType.Sphere sm.Parent = p end
                    rootMode, rootBaseTr = "blade", 0.04
                    for k = 1, 5 do
                        local pa = (k - 1) * (math.pi * 2 / 5)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.26, sz * 0.05, sz * 0.58), "sphere", Enum.Material.Neon, 0.12, 1, cfAng(0, 0.16, 0), "petal", pa, 0.39 * sz, 0.22)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.26, sz * 0.05, sz * 0.58), "sphere", Enum.Material.Neon, 0.12, 1, cfAng(0, -0.16, 0), "petal", pa, 0.39 * sz, 0.22)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.07, sz * 0.07, sz * 0.07), "ball", Enum.Material.Neon, 0.05, 2, cfAng(0, pa + 0.31, 0) * cfNew(0, 0.09 * sz, -0.22 * sz))
                    end
                elseif shape == "Lotus" then
                    p.Shape, p.Size = Enum.PartType.Block, v3(sz * 0.28, sz * 0.24, sz * 0.28)
                    do local sm = Instance.new("SpecialMesh") sm.MeshType = Enum.MeshType.Sphere sm.Parent = p end
                    rootMode, rootBaseTr = "blade", 0.04
                    for k = 1, 6 do
                        local pa = (k - 1) * (math.pi / 3)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.30, sz * 0.05, sz * 0.68), "sphere", Enum.Material.Neon, 0.14, 1, cfNew(), "petal", pa, 0.44 * sz, 0.52)
                    end
                    for k = 1, 6 do
                        local pa = (k - 1) * (math.pi / 3) + 0.52
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.20, sz * 0.05, sz * 0.48), "sphere", Enum.Material.Neon, 0.10, 2, cfNew(), "petal", pa, 0.30 * sz, 0.94)
                    end
                elseif shape == "Clover" then
                    p.Shape, p.Size = Enum.PartType.Block, v3(sz * 0.20, sz * 0.18, sz * 0.20)
                    do local sm = Instance.new("SpecialMesh") sm.MeshType = Enum.MeshType.Sphere sm.Parent = p end
                    rootMode, rootBaseTr = "blade", 0.04
                    for k = 1, 4 do
                        local pa = (k - 1) * (math.pi * 0.5)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.30, sz * 0.05, sz * 0.52), "sphere", Enum.Material.Neon, 0.12, 1, cfAng(0, 0.30, 0), "petal", pa, 0.36 * sz, 0.14)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.30, sz * 0.05, sz * 0.52), "sphere", Enum.Material.Neon, 0.12, 1, cfAng(0, -0.30, 0), "petal", pa, 0.36 * sz, 0.14)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.07, sz * 0.07, sz * 0.07), "ball", Enum.Material.Neon, 0.08, 2, cfAng(0, pa + math.pi * 0.25, 0) * cfNew(0, 0.05 * sz, -0.44 * sz))
                    end
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.06, sz * 0.05, sz * 0.44), "sphere", Enum.Material.Neon, 0.12, 2, cfNew(0, -0.02 * sz, 0.28 * sz) * cfAng(0.28, 0.22, 0))
                elseif shape == "Crescent" then
                    p.Shape, p.Size, p.Transparency = Enum.PartType.Block, v3(sz * 0.12, sz * 0.12, sz * 0.12), 1
                    rootMode, rootBaseTr = "none", 1
                    for k = -6, 6 do
                        local f = k / 6
                        local ca = f * 1.46
                        local taper = max(0.08, (1 - f * f) ^ 0.72)
                        local belly = (0.025 + taper * 0.20) * sz
                        local segLen = 0.22 * sz
                        local rad = 0.58 * sz
                        subs[#subs + 1] = mkOrb(p, v3(belly, segLen, sz * 0.075), "sphere", Enum.Material.Neon, 0.03, (abs(k) >= 4) and 2 or 1,
                            cfNew(cos(ca) * rad - 0.14 * sz, sin(ca) * rad, 0) * cfAng(0, 0, ca))
                        if abs(k) <= 3 then
                            subs[#subs + 1] = mkOrb(p, v3(belly * 0.46, segLen * 0.96, sz * 0.09), "sphere", Enum.Material.Neon, 0.02, "blade",
                                cfNew(cos(ca) * (rad + belly * 0.14) - 0.14 * sz, sin(ca) * (rad + belly * 0.14), 0) * cfAng(0, 0, ca))
                        end
                    end
                    -- Razor upper & lower moon horns
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.04, sz * 0.22, sz * 0.045), "sphere", Enum.Material.Neon, 0.02, "blade",
                        cfNew(cos(1.52) * 0.58 * sz - 0.14 * sz, sin(1.52) * 0.58 * sz, 0) * cfAng(0, 0, 1.72))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.04, sz * 0.22, sz * 0.045), "sphere", Enum.Material.Neon, 0.02, "blade",
                        cfNew(cos(-1.52) * 0.58 * sz - 0.14 * sz, sin(-1.52) * 0.58 * sz, 0) * cfAng(0, 0, -1.72))
                    -- Crisp inner 4-point star charm & hanging moonstone drop
                    local starPos = cfNew(0.24 * sz, 0.04 * sz, 0)
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.055, sz * 0.38, sz * 0.055), "sphere", Enum.Material.Neon, 0.02, "blade", starPos)
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.34, sz * 0.055, sz * 0.055), "sphere", Enum.Material.Neon, 0.02, "blade", starPos)
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.11, sz * 0.11, sz * 0.11), "ball", Enum.Material.Neon, 0.02, 2, starPos)
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.03, sz * 0.22, sz * 0.03), "sphere", Enum.Material.Neon, 0.16, 2, cfNew(0.02 * sz, -0.66 * sz, 0))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.09, sz * 0.13, sz * 0.09), "sphere", Enum.Material.Neon, 0.04, "blade", cfNew(0.02 * sz, -0.80 * sz, 0))
                elseif shape == "Snowflake" then
                    p.Shape, p.Size = Enum.PartType.Block, v3(sz * 0.18, sz * 0.14, sz * 0.18)
                    do local sm = Instance.new("SpecialMesh") sm.MeshType = Enum.MeshType.Sphere sm.Parent = p end
                    rootMode, rootBaseTr = "blade", 0.04
                    for k = 1, 3 do
                        local sa = (k - 1) * (math.pi / 3)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.07, sz * 0.04, sz * 1.48), "sphere", Enum.Material.Neon, 0.06, 1, cfAng(0, sa, 0))
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.045, sz * 0.035, sz * 0.36), "sphere", Enum.Material.Neon, 0.08, 2, cfAng(0, sa, 0) * cfNew(0, 0, 0.42 * sz) * cfAng(0, 0.78, 0) * cfNew(0, 0, 0.15 * sz))
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.045, sz * 0.035, sz * 0.36), "sphere", Enum.Material.Neon, 0.08, 2, cfAng(0, sa, 0) * cfNew(0, 0, 0.42 * sz) * cfAng(0, -0.78, 0) * cfNew(0, 0, 0.15 * sz))
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.045, sz * 0.035, sz * 0.36), "sphere", Enum.Material.Neon, 0.08, 2, cfAng(0, sa, 0) * cfNew(0, 0, -0.42 * sz) * cfAng(0, 0.78, 0) * cfNew(0, 0, -0.15 * sz))
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.045, sz * 0.035, sz * 0.36), "sphere", Enum.Material.Neon, 0.08, 2, cfAng(0, sa, 0) * cfNew(0, 0, -0.42 * sz) * cfAng(0, -0.78, 0) * cfNew(0, 0, -0.15 * sz))
                    end
                    for k = 1, 6 do
                        local ha = (k - 1) * (math.pi / 3)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.24, sz * 0.04, sz * 0.04), "sphere", Enum.Material.Neon, 0.08, "blade", cfAng(0, ha, 0) * cfNew(0, 0, 0.22 * sz))
                    end
                elseif shape == "Butterfly" then
                    p.Shape, p.Size = Enum.PartType.Block, v3(sz * 0.10, sz * 0.10, sz * 0.76)
                    do
                        local bm = Instance.new("SpecialMesh")
                        bm.MeshType = Enum.MeshType.Sphere
                        bm.Parent = p
                    end
                    rootMode, rootBaseTr = "blade", 0.05
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.03, sz * 0.03, sz * 0.34), "sphere", Enum.Material.Neon, 0.08, 2, cfNew(-0.08 * sz, 0.10 * sz, -0.44 * sz) * cfAng(0.45, 0.35, 0))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.03, sz * 0.03, sz * 0.34), "sphere", Enum.Material.Neon, 0.08, 2, cfNew(0.08 * sz, 0.10 * sz, -0.44 * sz) * cfAng(0.45, -0.35, 0))
                    -- Forewings + glowing inner veins + swept tip plumes
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.88, sz * 0.04, sz * 0.56), "sphere", Enum.Material.Neon, 0.20, 1, cfNew(-0.46 * sz, 0, -0.15 * sz) * cfAng(0, 0.22, 0), "wingL")
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.54, sz * 0.05, sz * 0.30), "sphere", Enum.Material.Neon, 0.06, 2, cfNew(-0.42 * sz, 0.02 * sz, -0.16 * sz) * cfAng(0, 0.24, 0), "wingL")
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.30, sz * 0.04, sz * 0.16), "sphere", Enum.Material.Neon, 0.04, "blade", cfNew(-0.82 * sz, 0.01 * sz, -0.26 * sz) * cfAng(0, 0.55, 0), "wingL")
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.88, sz * 0.04, sz * 0.56), "sphere", Enum.Material.Neon, 0.20, 1, cfNew(0.46 * sz, 0, -0.15 * sz) * cfAng(0, -0.22, 0), "wingR")
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.54, sz * 0.05, sz * 0.30), "sphere", Enum.Material.Neon, 0.06, 2, cfNew(0.42 * sz, 0.02 * sz, -0.16 * sz) * cfAng(0, -0.24, 0), "wingR")
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.30, sz * 0.04, sz * 0.16), "sphere", Enum.Material.Neon, 0.04, "blade", cfNew(0.82 * sz, 0.01 * sz, -0.26 * sz) * cfAng(0, -0.55, 0), "wingR")
                    -- Hindwings + eyespots
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.56, sz * 0.04, sz * 0.48), "sphere", Enum.Material.Neon, 0.22, 2, cfNew(-0.32 * sz, 0, 0.30 * sz) * cfAng(0, -0.26, 0), "wingL")
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.16, sz * 0.05, sz * 0.16), "sphere", Enum.Material.Neon, 0.04, "blade", cfNew(-0.36 * sz, 0.02 * sz, 0.32 * sz), "wingL")
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.56, sz * 0.04, sz * 0.48), "sphere", Enum.Material.Neon, 0.22, 2, cfNew(0.32 * sz, 0, 0.30 * sz) * cfAng(0, 0.26, 0), "wingR")
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.16, sz * 0.05, sz * 0.16), "sphere", Enum.Material.Neon, 0.04, "blade", cfNew(0.36 * sz, 0.02 * sz, 0.32 * sz), "wingR")
                elseif shape == "Kunai" then
                    p.Shape, p.Size = Enum.PartType.Block, v3(sz * 0.08, sz * 0.08, sz * 0.48)
                    rootMode, rootBaseTr = 1, 0.06
                    -- Razor diamond spearhead wedges (flat -Y faces meet at center X=0, bevels angle outward)
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.06, sz * 0.19, sz * 0.90), "wedge", Enum.Material.Neon, 0.03, "blade", cfNew(-0.095 * sz, 0, -0.69 * sz) * cfAng(0, 0, math.pi * 0.5))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.06, sz * 0.19, sz * 0.90), "wedge", Enum.Material.Neon, 0.03, "blade", cfNew(0.095 * sz, 0, -0.69 * sz) * cfAng(0, 0, -math.pi * 0.5))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.05, sz * 0.08, sz * 0.84), "block", Enum.Material.SmoothPlastic, 0.02, 1, cfNew(0, 0, -0.65 * sz))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.22, sz * 0.10, sz * 0.06), "block", Enum.Material.Neon, 0.04, 2, cfNew(0, 0, -0.24 * sz))
                    -- Hollow 6-segment pommel ring
                    for rk = 1, 6 do
                        local ra = (rk - 1) * (math.pi / 3)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.12, sz * 0.05, sz * 0.05), "block", Enum.Material.Neon, 0.04, 2,
                            cfNew(0, 0, 0.36 * sz) * cfAng(0, ra, 0) * cfNew(0, 0, 0.12 * sz))
                    end
                    -- Fluttering glowing ofuda / chakra tag
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.14, sz * 0.02, sz * 0.38), "block", Enum.Material.Neon, 0.12, 2, cfNew(0, 0, 0.66 * sz), "tag", 0.48 * sz, 0.18 * sz)
                elseif shape == "Shuriken" then
                    p.Shape, p.Size, p.Transparency = Enum.PartType.Block, v3(sz * 0.16, sz * 0.08, sz * 0.16), 1
                    rootMode, rootBaseTr = "none", 1
                    for rk = 1, 6 do
                        local ra = (rk - 1) * (math.pi / 3)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.15, sz * 0.06, sz * 0.05), "block", Enum.Material.Neon, 0.05, 2,
                            cfAng(0, ra, 0) * cfNew(0, 0, 0.15 * sz))
                    end
                    for k = 1, 4 do
                        local ba = (k - 1) * (math.pi * 0.5)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.05, sz * 0.22, sz * 0.70), "wedge", Enum.Material.SmoothPlastic, 0.02, 1,
                            cfAng(0, ba, 0) * cfNew(0.14 * sz, 0, -0.44 * sz) * cfAng(0, -0.38, 0) * cfAng(0, 0, -math.pi * 0.5))
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.03, sz * 0.10, sz * 0.68), "wedge", Enum.Material.Neon, 0.03, "blade",
                            cfAng(0, ba, 0) * cfNew(0.20 * sz, 0, -0.46 * sz) * cfAng(0, -0.38, 0) * cfAng(0, 0, -math.pi * 0.5))
                    end
                elseif shape == "Spirit Flame" then
                    p.Shape, p.Size = Enum.PartType.Block, v3(sz * 0.28, sz * 0.38, sz * 0.28)
                    do
                        local bm = Instance.new("SpecialMesh")
                        bm.MeshType = Enum.MeshType.Sphere
                        bm.Parent = p
                    end
                    rootMode, rootBaseTr = "blade", 0.02
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.44, sz * 0.62, sz * 0.44), "sphere", Enum.Material.Neon, 0.34, 1, cfNew(0, 0.08 * sz, 0))
                    for fk = 1, 6 do
                        local fa = (fk - 1) * (math.pi / 3)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.13, sz * 0.62, sz * 0.13), "sphere", Enum.Material.Neon, 0.14, (fk % 2 == 1) and 1 or 2,
                            cfNew(), "flame", fa, 0.15 * sz, 0.28 * sz)
                    end
                    for sk = 1, 4 do
                        local sa = (sk - 1) * (math.pi * 0.5)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.08, sz * 0.11, sz * 0.08), "sphere", Enum.Material.Neon, 0.04, "blade",
                            cfNew(), "spark", sa, 0.34 * sz, 0.46 * sz)
                    end
                elseif shape == "Katana" then
                    p.Shape, p.Size = Enum.PartType.Block, v3(sz * 0.08, sz * 0.11, sz * 0.52)
                    rootMode, rootBaseTr = 1, 0.04
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.10, sz * 0.13, sz * 0.08), "block", Enum.Material.Neon, 0.03, 2, cfNew(0, 0, 0.28 * sz))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.24, sz * 0.24, sz * 0.05), "block", Enum.Material.Neon, 0.04, 2, cfNew(0, 0, -0.27 * sz))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.24, sz * 0.24, sz * 0.04), "block", Enum.Material.Neon, 0.04, "blade", cfNew(0, 0, -0.27 * sz) * cfAng(0, 0, math.pi * 0.25))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.06, sz * 0.12, sz * 0.10), "block", Enum.Material.Neon, 0.03, 2, cfNew(0, 0, -0.34 * sz))
                    -- Spine (mune), glowing edge (ha), and crisp kissaki tip (flat back +Z flush with blade, tip at -Z)
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.04, sz * 0.07, sz * 1.48), "block", Enum.Material.SmoothPlastic, 0.02, 1, cfNew(0, 0.03 * sz, -1.03 * sz))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.025, sz * 0.06, sz * 1.48), "block", Enum.Material.Neon, 0.02, "blade", cfNew(0, -0.02 * sz, -1.03 * sz))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.035, sz * 0.11, sz * 0.36), "wedge", Enum.Material.Neon, 0.02, "blade", cfNew(0, 0.01 * sz, -1.94 * sz) * cfAng(0, 0, math.pi))
                elseif shape == "Magic Card" then
                    p.Shape, p.Size, p.Material = Enum.PartType.Block, v3(sz * 0.56, sz * 0.88, sz * 0.03), Enum.Material.Glass
                    rootMode, rootBaseTr = 1, 0.24
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.60, sz * 0.05, sz * 0.05), nil, Enum.Material.Neon, 0.04, 2, cfNew(0, 0.44 * sz, 0))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.60, sz * 0.05, sz * 0.05), nil, Enum.Material.Neon, 0.04, 2, cfNew(0, -0.44 * sz, 0))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.05, sz * 0.90, sz * 0.05), nil, Enum.Material.Neon, 0.04, 2, cfNew(0.28 * sz, 0, 0))
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.05, sz * 0.90, sz * 0.05), nil, Enum.Material.Neon, 0.04, 2, cfNew(-0.28 * sz, 0, 0))
                    for ck = 1, 4 do
                        local sx = (ck <= 2) and -1 or 1
                        local sy = (ck % 2 == 1) and -1 or 1
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.10, sz * 0.10, sz * 0.06), nil, Enum.Material.Neon, 0.04, "blade",
                            cfNew(sx * 0.24 * sz, sy * 0.39 * sz, 0) * cfAng(0, 0, math.pi * 0.25))
                    end
                    for rk = 1, 6 do
                        local ra = (rk - 1) * (math.pi / 3)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.19, sz * 0.035, sz * 0.04), nil, Enum.Material.Neon, 0.05, "blade",
                            cfNew(), "spinZ", ra, 0.18 * sz, 0.05 * sz)
                    end
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.16, sz * 0.16, sz * 0.05), nil, Enum.Material.Neon, 0.05, 2, cfNew(0, 0, 0.04 * sz), "spinZ", 0, 0, 0.05 * sz)
                else -- "Planet"
                    p.Shape, p.Size = Enum.PartType.Ball, v3(sz * 0.58, sz * 0.58, sz * 0.58)
                    rootMode, rootBaseTr = 1, 0.06
                    for k = 1, 14 do
                        local ra = (k - 1) * (math.pi * 2 / 14)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.24, sz * 0.03, sz * 0.08), "sphere", Enum.Material.Neon, 0.12, 2,
                            cfAng(0.36, 0, -0.22) * cfAng(0, ra, 0) * cfNew(0, 0, 0.56 * sz))
                    end
                    for k = 1, 12 do
                        local ra = (k - 1) * (math.pi * 2 / 12)
                        subs[#subs + 1] = mkOrb(p, v3(sz * 0.22, sz * 0.025, sz * 0.04), "sphere", Enum.Material.Neon, 0.24, "blade",
                            cfAng(-0.28, 0, 0.30) * cfAng(0, ra, 0) * cfNew(0, 0, 0.72 * sz))
                    end
                    subs[#subs + 1] = mkOrb(p, v3(sz * 0.18, sz * 0.18, sz * 0.18), "ball", Enum.Material.Neon, 0.03, "blade", cfNew(0.88 * sz, 0, 0), "moon", 0.88 * sz)
                end

                local ta0 = Instance.new("Attachment")
                ta0.Position, ta0.Parent = v3(0, sz * 0.14, 0), p
                local ta1 = Instance.new("Attachment")
                ta1.Position, ta1.Parent = v3(0, -sz * 0.14, 0), p
                local sTr = Instance.new("Trail")
                sTr.Name, sTr.Enabled = "GlupostSatTrail", false
                sTr.Attachment0, sTr.Attachment1 = ta0, ta1
                sTr.FaceCamera, sTr.LightEmission, sTr.Lifetime, sTr.MinLength = true, 1, 0.36, 0.03
                sTr.WidthScale = numSeq({ {0, 1}, {0.5, 0.55}, {1, 0} })
                sTr.Transparency = numSeq({ {0, 0.12}, {1, 1} })
                sTr.Parent = p

                p.CFrame = cfNew(rootPos)
                p.Parent = par
                satItems[i] = {
                    part = p, subs = subs, trail = sTr, rootMode = rootMode, rootBaseTr = rootBaseTr,
                    phase = (i - 1) * ((math.pi * 2) / cnt),
                    tilt = ((i % 2 == 0) and 1 or -1) * (0.28 + (i % 3) * 0.12),
                }
            end
        end
        local spd = clamp(sat.Speed or 1.4, 0.2, 4.0)
        local radBase = clamp(sat.Radius or 3.2, 1.2, 8.0)
        local hOff = clamp(sat.Height or 0.8, -3.0, 5.0)
        local tNow = clock()
        local wantTrail = sat.Trail == true
        for _, item in ipairs(satItems) do
            local ang = tNow * spd * 1.85 + item.phase
            local r = radBase + sin(tNow * 2.1 + item.phase) * 0.22
            local oy = hOff + sin(ang + item.phase) * r * sin(item.tilt) + cos(tNow * 2.6 + item.phase) * 0.2
            local pos = rootPos + v3(cos(ang) * r, oy, sin(ang) * r)
            local c1, c2 = styleColors(sat.Style, sat.Color, spd, item.phase * 0.6)
            local shimmer = (sin(tNow * 3.4 + item.phase) + 1) * 0.5
            local cBlade = c2:Lerp(WHITE, 0.42)

            if item.rootMode == 1 then
                item.part.Color = c1
                item.part.Transparency = item.rootBaseTr + shimmer * 0.10
            elseif item.rootMode == 2 then
                item.part.Color = c2
                item.part.Transparency = item.rootBaseTr + shimmer * 0.08
            elseif item.rootMode == "blade" then
                item.part.Color = cBlade
                item.part.Transparency = item.rootBaseTr
            end
            if item.trail then
                if item.trail.Enabled ~= wantTrail then item.trail.Enabled = wantTrail end
                if wantTrail then
                    if not item.seq or colorDelta(c1, item.seqC1) > 0.015 or colorDelta(c2, item.seqC2) > 0.015 then
                        item.seqC1, item.seqC2 = c1, c2
                        item.seq = ColorSequence.new(c1, c2)
                        item.trail.Color = item.seq
                    end
                end
            end

            local baseCF
            if shape == "Butterfly" or shape == "Kunai" or shape == "Katana" then
                local tx, tz = -sin(ang), cos(ang)
                local ty = cos(ang + item.phase) * sin(item.tilt) * 0.65
                baseCF = cfNew(pos, pos + v3(tx, ty, tz)) * cfAng(0, 0, (shape == "Katana") and (0.35 * sin(tNow * 2 + item.phase)) or (item.tilt * 0.6))
            elseif shape == "Shuriken" then
                baseCF = cfNew(pos) * cfAng(0.28 * sin(tNow * 1.6 + item.phase), tNow * 9.5 + item.phase, 0.18)
            elseif shape == "Spirit Flame" then
                baseCF = cfNew(pos) * cfAng(0.08 * sin(tNow * 4 + item.phase), tNow * 1.5, 0.08 * cos(tNow * 3.5 + item.phase))
            elseif shape == "Magic Card" then
                baseCF = cfNew(pos) * cfAng(0.18 * sin(tNow * 2.2 + item.phase), tNow * 1.4 + item.phase, 0.12 * cos(tNow * 1.8 + item.phase))
            elseif shape == "Crescent" then
                baseCF = cfNew(pos) * cfAng(0.16 * sin(tNow * 1.8 + item.phase), tNow * 1.15 + item.phase, 0.12)
            elseif shape == "Planet" then
                baseCF = cfNew(pos) * cfAng(0.24, tNow * 1.6 + item.phase, 0.12)
            else -- Star, Sakura, Lotus, Clover, Snowflake
                baseCF = cfNew(pos) * cfAng(0.48 + 0.16 * sin(tNow * 1.7 + item.phase), tNow * 1.55 + item.phase, 0.16 * cos(tNow * 1.4 + item.phase))
            end
            item.part.CFrame = baseCF

            for _, sub in ipairs(item.subs) do
                if sub.mode == 1 then
                    sub.part.Color = c1
                    sub.part.Transparency = sub.baseTr + shimmer * 0.08
                elseif sub.mode == 2 then
                    sub.part.Color = c2
                    sub.part.Transparency = sub.baseTr + shimmer * 0.06
                elseif sub.mode == "blade" then
                    sub.part.Color = cBlade
                end
                local anim = sub.anim
                if anim == "wingL" then
                    local flap = sin(tNow * 9.5 + item.phase) * 0.60
                    sub.part.CFrame = baseCF * cfAng(0, 0, -flap) * sub.offset
                elseif anim == "wingR" then
                    local flap = sin(tNow * 9.5 + item.phase) * 0.60
                    sub.part.CFrame = baseCF * cfAng(0, 0, flap) * sub.offset
                elseif anim == "petal" then
                    local openAng = sub.az + sin(tNow * 2.4 + item.phase) * 0.14
                    sub.part.CFrame = baseCF * cfAng(0, sub.ax, 0) * cfAng(openAng, 0, 0) * cfNew(0, 0, -sub.ay) * sub.offset
                elseif anim == "moon" then
                    local ma = tNow * 3.6 + item.phase
                    sub.part.CFrame = baseCF * cfAng(0.34, ma, -0.22) * cfNew(sub.ax, 0, 0)
                elseif anim == "spinY" then
                    sub.part.CFrame = baseCF * cfAng(0.28, tNow * 2.6 + sub.ax, -0.18) * cfNew(0, 0, sub.ay)
                elseif anim == "spinZ" then
                    local ra = tNow * 2.2 + sub.ax + item.phase
                    sub.part.CFrame = baseCF * cfNew(cos(ra) * sub.ay, sin(ra) * sub.ay, sub.az) * cfAng(0, 0, ra + math.pi * 0.5)
                elseif anim == "flame" then
                    local fa = sub.ax + tNow * 4.4 + item.phase
                    local rise = (sin(tNow * 5.0 + sub.ax * 2) + 1) * 0.5
                    sub.part.CFrame = baseCF * cfNew(cos(fa) * sub.ay * (1 - rise * 0.45), sub.az + rise * sub.ay * 0.85, sin(fa) * sub.ay * (1 - rise * 0.45))
                        * cfAng(0, -fa, 0) * cfAng(-0.18 - rise * 0.14, 0, 0)
                elseif anim == "spark" then
                    local sa = sub.ax + tNow * 3.8 + item.phase
                    local sy = ((tNow * 1.4 + sub.ax * 0.4) % 1) * sub.az
                    sub.part.CFrame = baseCF * cfNew(cos(sa) * sub.ay, -sub.az * 0.3 + sy, sin(sa) * sub.ay)
                elseif anim == "tag" then
                    local wave = sin(tNow * 8.0 + item.phase) * 0.32
                    sub.part.CFrame = baseCF * cfNew(0, 0, sub.ax) * cfAng(wave, 0, wave * 0.5) * cfNew(0, 0, sub.ay)
                else
                    sub.part.CFrame = baseCF * sub.offset
                end
            end
        end
    elseif #satItems > 0 then
        clearSatellites()
    end

    local aw = cfg().AnimeWings
    local torsoPart = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso") or root
    local headPart = char:FindFirstChild("Head")
    local hideWingsFP = aw.HideFirstPerson and (
        (isPartValid(headPart) and (cam.CFrame.Position - partPos(headPart)).Magnitude < 2.4)
        or (isPartValid(torsoPart) and (cam.CFrame.Position - partPos(torsoPart)).Magnitude < 2.8)
    )
    if aw.Enabled and isPartValid(torsoPart) and not hideWingsFP and (not humanoid or humanoid.Health > 0) then
        local wShape = aw.Shape or "Seraph"
        local wSz = clamp(aw.Size or 1.15, 0.5, 2.2)
        local needW = (#wingItems == 0 or wingShapeCur ~= wShape or abs(wingSizeCur - wSz) > 0.005)
        if not needW then
            for _, seg in ipairs(wingItems) do
                if not seg.part or not seg.part.Parent then needW = true break end
            end
        end
        if needW then
            clearAnimeWings()
            wingShapeCur, wingSizeCur = wShape, wSz
            local par = workspace.CurrentCamera or workspace
            local function addWSeg(size, kind, mode, meta, mat)
                local wp = Instance.new("Part")
                wp.Name, wp.Anchored, wp.CastShadow, wp.Massless = "GlupostAnimeWing", true, false, true
                wp.CanCollide, wp.CanTouch, wp.CanQuery = false, false, false
                wp.Material = mat or Enum.Material.Neon
                if kind == "ball" then
                    wp.Shape = Enum.PartType.Ball
                elseif kind == "wedge" then
                    wp.Shape = Enum.PartType.Wedge
                else
                    wp.Shape = Enum.PartType.Block
                end
                wp.Size = size
                if kind == "sphere" then
                    local sm = Instance.new("SpecialMesh")
                    sm.MeshType = Enum.MeshType.Sphere
                    sm.Parent = wp
                end
                wp.Parent = par
                local entry = { part = wp, mode = mode }
                if meta then for k, v in pairs(meta) do entry[k] = v end end
                wingItems[#wingItems + 1] = entry
                return entry
            end
            if wShape == "Seraph" then
                for side = -1, 1, 2 do
                    for tier = 1, 3 do
                        for f = 1, 4 do
                            local len = (1.72 - (tier - 1) * 0.24 - (f - 1) * 0.18) * wSz
                            addWSeg(v3(len, 0.095 * wSz, 0.34 * wSz), "sphere", (f == 1) and 1 or 2, { side = side, tier = tier, seg = f, len = len })
                        end
                    end
                end
            elseif wShape == "Demon" then
                for side = -1, 1, 2 do
                    addWSeg(v3(2.2 * wSz, 0.14 * wSz, 0.14 * wSz), "sphere", 1, { side = side, role = "arm" })
                    for rib = 1, 4 do
                        local rLen = (1.92 - (rib - 1) * 0.25) * wSz
                        addWSeg(v3(0.08 * wSz, rLen, 0.08 * wSz), "sphere", (rib == 1) and 1 or 2, { side = side, role = "rib", rib = rib, len = rLen })
                        if rib < 4 then
                            addWSeg(v3(0.03 * wSz, rLen * 0.78, 0.64 * wSz), "wedge", 2, { side = side, role = "mem", rib = rib, len = rLen })
                        end
                    end
                end
            elseif wShape == "Kagune" then
                local chains = {}
                local segCount = 16
                for k = 1, 4 do
                    local side = (k <= 2) and -1 or 1
                    local tier = (k % 2 == 1) and 1 or -1
                    local chain = { side = side, tier = tier, idx = k, segs = {}, cores = {}, spikes = {}, pts = {} }
                    for s = 1, segCount do
                        local f = (s - 0.5) / segCount
                        local rad = (0.095 + sin((f ^ 0.85) * math.pi) * 0.115) * (1 - f * 0.58) * wSz
                        if s == segCount then rad = 0.032 * wSz end
                        local outer = addWSeg(v3(rad * 1.48, rad * 1.18, 0.48 * wSz), "sphere", 1, { chain = true, f = f, rad = rad }, Enum.Material.SmoothPlastic)
                        chain.segs[s] = outer
                        if s >= 2 and s <= segCount - 1 then
                            chain.cores[s] = addWSeg(v3(rad * 0.62, rad * 0.52, 0.46 * wSz), "sphere", 2, { chain = true, f = f, rad = rad * 0.55 })
                        end
                        if s == 4 or s == 7 or s == 10 or s == 13 then
                            chain.spikes[#chain.spikes + 1] = {
                                segIdx = s,
                                entry = addWSeg(v3(rad * 0.52, rad * 1.65, 0.46 * wSz), "wedge", 2, { chain = true, f = f }),
                            }
                        end
                        if s == segCount then
                            chain.tipC = addWSeg(v3(0.045 * wSz, 0.055 * wSz, 0.68 * wSz), "sphere", 3, { chain = true })
                            chain.tipL = addWSeg(v3(0.035 * wSz, 0.085 * wSz, 0.54 * wSz), "sphere", 3, { chain = true })
                            chain.tipR = addWSeg(v3(0.035 * wSz, 0.085 * wSz, 0.54 * wSz), "sphere", 3, { chain = true })
                            local ta0 = Instance.new("Attachment")
                            ta0.Position, ta0.Parent = v3(0, 0.07 * wSz, 0), outer.part
                            local ta1 = Instance.new("Attachment")
                            ta1.Position, ta1.Parent = v3(0, -0.07 * wSz, 0), outer.part
                            local tr = Instance.new("Trail")
                            tr.Name, tr.Attachment0, tr.Attachment1 = "GlupostWingTipTrail", ta0, ta1
                            tr.FaceCamera, tr.LightEmission, tr.LightInfluence = true, 1, 0
                            tr.Lifetime, tr.MinLength, tr.Brightness = 0.34, 0.02, 4.5
                            tr.WidthScale = numSeq({ {0, 1}, {0.5, 0.45}, {1, 0} })
                            tr.Transparency = numSeq({ {0, 0.22}, {1, 1} })
                            tr.Parent = outer.part
                            chain.trail = tr
                        end
                    end
                    chains[k] = chain
                end
                wingItems._chains = chains
            elseif wShape == "Nine Tails" then
                local chains = {}
                local segCount = 18
                wingItems._baseOrb = addWSeg(v3(0.32 * wSz, 0.26 * wSz, 0.30 * wSz), "sphere", 3, { role = "rootcrest" })
                for k = 1, 9 do
                    local rank = k - 5
                    local chain = { rank = rank, idx = k, segs = {}, cores = {}, tufts = {}, pts = {} }
                    for s = 1, segCount do
                        local f = (s - 0.5) / segCount
                        local profile = 0.052 + (sin((f ^ 0.80) * math.pi) ^ 1.2) * 0.165 + (1 - f) * 0.020
                        local rad = profile * wSz
                        local outer = addWSeg(v3(rad * 1.56, rad * 1.44, 0.46 * wSz), "sphere", (s >= segCount - 2) and 2 or 1, { chain = true, f = f, rad = rad })
                        chain.segs[s] = outer
                        if s >= 3 and s <= segCount - 3 then
                            chain.cores[s] = addWSeg(v3(rad * 0.72, rad * 0.66, 0.44 * wSz), "sphere", 3, { chain = true, f = f, rad = rad * 0.42 })
                        end
                        if s == 5 or s == 9 or s == 13 then
                            chain.tufts[#chain.tufts + 1] = {
                                segIdx = s,
                                left = addWSeg(v3(0.05 * wSz, rad * 0.86, 0.40 * wSz), "sphere", 2, { chain = true, f = f }),
                                right = addWSeg(v3(0.05 * wSz, rad * 0.86, 0.40 * wSz), "sphere", 2, { chain = true, f = f }),
                            }
                        end
                        if s == segCount then
                            chain.tipC = addWSeg(v3(0.055 * wSz, 0.055 * wSz, 0.72 * wSz), "sphere", 3, { chain = true })
                            chain.tipL = addWSeg(v3(0.045 * wSz, 0.075 * wSz, 0.54 * wSz), "sphere", 3, { chain = true })
                            chain.tipR = addWSeg(v3(0.045 * wSz, 0.075 * wSz, 0.54 * wSz), "sphere", 3, { chain = true })
                            local ta0 = Instance.new("Attachment")
                            ta0.Position, ta0.Parent = v3(0, 0.07 * wSz, 0), outer.part
                            local ta1 = Instance.new("Attachment")
                            ta1.Position, ta1.Parent = v3(0, -0.07 * wSz, 0), outer.part
                            local tr = Instance.new("Trail")
                            tr.Name, tr.Attachment0, tr.Attachment1 = "GlupostTailTipTrail", ta0, ta1
                            tr.FaceCamera, tr.LightEmission, tr.LightInfluence = true, 1, 0
                            tr.Lifetime, tr.MinLength, tr.Brightness = 0.36, 0.02, 4.2
                            tr.WidthScale = numSeq({ {0, 1}, {0.45, 0.45}, {1, 0} })
                            tr.Transparency = numSeq({ {0, 0.26}, {1, 1} })
                            tr.Parent = outer.part
                            chain.trail = tr
                        end
                    end
                    chains[k] = chain
                end
                wingItems._chains = chains
            else -- Cyber Mecha
                for side = -1, 1, 2 do
                    for b = 1, 4 do
                        addWSeg(v3(0.16 * wSz, (1.95 - b * 0.22) * wSz, 0.34 * wSz), nil, (b % 2 == 1) and 1 or 2, { side = side, seg = b })
                        addWSeg(v3(0.06 * wSz, (1.65 - b * 0.18) * wSz, 0.40 * wSz), nil, 2, { side = side, seg = b, core = true })
                    end
                end
            end
        end

        local tNow = clock()
        local fSpd = clamp(aw.FlapSpeed or 1.4, 0.2, 4.0)
        local baseTr = clamp(aw.Transparency or 0.18, 0.02, 0.9)
        local tCF = torsoPart.CFrame
        local c1, c2 = styleColors(aw.Style, aw.Color, fSpd)
        local cCore = c2:Lerp(WHITE, 0.52)
        local chains = wingItems._chains

        if (wShape == "Nine Tails" or wShape == "Kagune") and chains then
            local tipCol = c2:Lerp(WHITE, 0.46)
            local darkArmor = c1:Lerp(BLACK, 0.52)
            local trailSeq = ColorSequence.new(c1, tipCol)
            local baseRoot = char:FindFirstChild("LowerTorso") or torsoPart
            local anchorCF = (wShape == "Nine Tails" and isPartValid(baseRoot)) and baseRoot.CFrame or tCF
            local tailBaseY = (baseRoot ~= torsoPart) and -0.06 or -0.32

            if wingItems._baseOrb and wingItems._baseOrb.part then
                wingItems._baseOrb.part.CFrame = anchorCF * cfNew(0, tailBaseY, 0.32)
                wingItems._baseOrb.part.Color = cCore
                wingItems._baseOrb.part.Transparency = clamp(baseTr, 0.04, 0.65)
            end

            for _, ch in ipairs(chains) do
                local pts = ch.pts
                local n = #ch.segs
                if wShape == "Nine Tails" then
                    local rank = ch.rank
                    local fanYaw = rank * 0.25
                    local fanPitch = 0.16 + (4 - abs(rank)) * 0.08
                    local segStep = 0.25 * wSz
                    local rootLocal = v3(sin(fanYaw) * 0.08, tailBaseY + (4 - abs(rank)) * 0.02, 0.34)
                    local p = anchorCF:PointToWorldSpace(rootLocal)
                    pts[0] = p
                    for s = 1, n do
                        local f = s / n
                        local swayWave = sin(tNow * 2.4 * fSpd - f * 4.0 + ch.idx * 0.68) * (0.12 + f * 0.38)
                        local bobWave = cos(tNow * 1.9 * fSpd - f * 3.4 + ch.idx * 0.52) * (0.05 + f * 0.22)
                        local yaw = fanYaw * (0.52 + f * 0.58) + swayWave
                        local pitch = fanPitch + sin(f * math.pi * 0.85) * 0.58 - (f > 0.72 and (f - 0.72) * 1.38 or 0) + bobWave
                        local dirLocal = v3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
                        p = p + anchorCF:VectorToWorldSpace(dirLocal * segStep)
                        pts[s] = p
                    end
                else -- Kagune
                    local side, tier = ch.side, ch.tier
                    local segStep = 0.30 * wSz
                    local rootLocal = v3(side * 0.14, tier > 0 and 0.20 or -0.22, 0.42)
                    local p = anchorCF:PointToWorldSpace(rootLocal)
                    pts[0] = p
                    for s = 1, n do
                        local f = s / n
                        local writheA = sin(tNow * 2.9 * fSpd - f * 4.6 + ch.idx * 1.15) * (0.14 + f * 0.34)
                        local writheB = cos(tNow * 2.3 * fSpd - f * 4.0 + ch.idx * 0.85) * (0.10 + f * 0.26)
                        local yaw = side * (0.66 - f * 0.34 + (f > 0.66 and (f - 0.66) * -1.45 or 0)) + writheA
                        local pitch = (tier > 0 and 0.64 or -0.16) - f * 0.76 + writheB
                        local dirLocal = v3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
                        p = p + anchorCF:VectorToWorldSpace(dirLocal * segStep)
                        pts[s] = p
                    end
                end

                for s = 1, n do
                    local entry = ch.segs[s]
                    local p0, p1 = pts[s - 1], pts[s]
                    local span = p1 - p0
                    local dist = max(0.05, span.Magnitude)
                    local mid = (p0 + p1) * 0.5
                    local segCF = (span.Magnitude > 1e-4) and cfNew(mid, p1) or ((anchorCF - anchorCF.Position) + mid)
                    local r = entry.rad
                    local f = entry.f

                    if wShape == "Nine Tails" then
                        entry.part.Size = v3(r * 1.56, r * 1.44, dist * 1.88)
                        entry.part.CFrame = segCF
                        entry.part.Color = (f < 0.58) and c1:Lerp(c2, f / 0.58) or c2:Lerp(tipCol, (f - 0.58) / 0.42)
                        entry.part.Transparency = clamp(baseTr * 0.42 + (f > 0.82 and (f - 0.82) * 0.45 or 0), 0.02, 0.78)
                        local core = ch.cores[s]
                        if core then
                            core.part.Size = v3(r * 0.72, r * 0.66, dist * 1.82)
                            core.part.CFrame = segCF
                            core.part.Color = cCore
                            core.part.Transparency = clamp(baseTr * 0.25, 0.02, 0.40)
                        end
                    else
                        entry.part.Size = v3(r * 1.48, r * 1.18, dist * 1.78)
                        entry.part.CFrame = segCF
                        entry.part.Color = darkArmor:Lerp(c1, f * 0.55)
                        entry.part.Transparency = clamp(baseTr * 0.45, 0.02, 0.55)
                        local core = ch.cores[s]
                        if core then
                            core.part.Size = v3(r * 0.62, r * 0.52, dist * 1.74)
                            core.part.CFrame = segCF * cfNew(0, r * 0.36, 0)
                            core.part.Color = (f > 0.7) and tipCol or c2
                            core.part.Transparency = 0.03
                        end
                    end
                end

                if ch.tufts then
                    for _, tf in ipairs(ch.tufts) do
                        local si = tf.segIdx
                        local p0, p1 = pts[si - 1], pts[si]
                        local mid = (p0 + p1) * 0.5
                        local segCF = ((p1 - p0).Magnitude > 1e-4) and cfNew(mid, p1) or ((anchorCF - anchorCF.Position) + mid)
                        local r = ch.segs[si].rad
                        local f = ch.segs[si].f
                        local tfCol = (f < 0.6) and c1:Lerp(c2, f / 0.6) or c2:Lerp(tipCol, (f - 0.6) / 0.4)
                        tf.left.part.CFrame = segCF * cfNew(-r * 0.55, 0, -0.04 * wSz) * cfAng(0, 0.42, 0)
                        tf.right.part.CFrame = segCF * cfNew(r * 0.55, 0, -0.04 * wSz) * cfAng(0, -0.42, 0)
                        tf.left.part.Color, tf.right.part.Color = tfCol, tfCol
                        tf.left.part.Transparency = clamp(baseTr * 0.5, 0.02, 0.72)
                        tf.right.part.Transparency = tf.left.part.Transparency
                    end
                end
                if ch.spikes then
                    for _, sp in ipairs(ch.spikes) do
                        local si = sp.segIdx
                        local p0, p1 = pts[si - 1], pts[si]
                        local mid = (p0 + p1) * 0.5
                        local segCF = ((p1 - p0).Magnitude > 1e-4) and cfNew(mid, p1) or ((anchorCF - anchorCF.Position) + mid)
                        local r = ch.segs[si].rad
                        sp.entry.part.CFrame = segCF * cfNew(0, r * 0.85, -0.04 * wSz) * cfAng(-0.38, 0, 0)
                        sp.entry.part.Color = c2
                        sp.entry.part.Transparency = 0.04
                    end
                end
                if ch.tipL and ch.tipR then
                    local pPrev, pEnd = pts[n - 1], pts[n]
                    local tipDelta = pEnd - pPrev
                    local tipCF = (tipDelta.Magnitude > 1e-4) and cfNew(pEnd, pEnd + tipDelta) or ((anchorCF - anchorCF.Position) + pEnd)
                    if ch.tipC then
                        ch.tipC.part.CFrame = tipCF * cfNew(0, 0, -0.24 * wSz)
                        ch.tipC.part.Color = tipCol
                        ch.tipC.part.Transparency = clamp(baseTr * 0.3, 0.02, 0.5)
                    end
                    ch.tipL.part.CFrame = tipCF * cfNew(-0.04 * wSz, 0, -0.18 * wSz) * cfAng(0, 0.22, 0)
                    ch.tipR.part.CFrame = tipCF * cfNew(0.04 * wSz, 0, -0.18 * wSz) * cfAng(0, -0.22, 0)
                    ch.tipL.part.Color, ch.tipR.part.Color = tipCol, tipCol
                    ch.tipL.part.Transparency = clamp(baseTr * 0.35, 0.02, 0.55)
                    ch.tipR.part.Transparency = ch.tipL.part.Transparency
                end
                if ch.trail and ch.trail.Parent then
                    ch.trail.Color = trailSeq
                end
            end
        else
            for _, seg in ipairs(wingItems) do
                local col = (seg.mode == 2) and c2 or (seg.core and cCore or c1)
                seg.part.Color = col
                seg.part.Transparency = clamp(baseTr + (seg.role == "mem" and 0.28 or (seg.mode == 2 and 0.06 or 0)), 0.02, 0.92)
                if wShape == "Seraph" then
                    local flap = sin(tNow * 2.8 * fSpd - seg.tier * 0.45 - seg.seg * 0.18) * 0.28
                    local pitch = (2 - seg.tier) * 0.38 - (seg.seg - 1) * 0.16
                    local anchor = tCF * cfNew(seg.side * 0.45, 0.55 - (seg.tier - 1) * 0.42, 0.52)
                    seg.part.CFrame = anchor * cfAng(0, seg.side * (-0.38 - flap), seg.side * pitch) * cfNew(seg.side * (seg.len * 0.5 + seg.seg * 0.12 * wSz), -seg.seg * 0.12 * wSz, 0)
                elseif wShape == "Demon" then
                    local flap = sin(tNow * 2.6 * fSpd) * 0.24
                    if seg.role == "arm" then
                        seg.part.CFrame = tCF * cfNew(seg.side * 0.35, 0.45, 0.52) * cfAng(0.18, seg.side * (-0.42 - flap), seg.side * 0.48) * cfNew(seg.side * 1.1 * wSz, 0, 0)
                    elseif seg.role == "mem" then
                        local fan = -0.18 + (seg.rib - 1) * 0.34
                        local rootArm = tCF * cfNew(seg.side * 0.35, 0.45, 0.52) * cfAng(0.18, seg.side * (-0.42 - flap), seg.side * 0.48) * cfNew(seg.side * (0.82 + seg.rib * 0.35) * wSz, 0, 0)
                        seg.part.CFrame = rootArm * cfAng(0, 0, seg.side * fan) * cfNew(0, -seg.len * 0.40, 0) * cfAng(0, -seg.side * math.pi * 0.5, 0) * cfAng(0, 0, math.pi)
                    else
                        local fan = -0.35 + (seg.rib - 1) * 0.34
                        local rootArm = tCF * cfNew(seg.side * 0.35, 0.45, 0.52) * cfAng(0.18, seg.side * (-0.42 - flap), seg.side * 0.48) * cfNew(seg.side * (0.65 + seg.rib * 0.35) * wSz, 0, 0)
                        seg.part.CFrame = rootArm * cfAng(0, 0, seg.side * fan) * cfNew(0, -seg.len * 0.48, 0)
                    end
                else -- Cyber Mecha
                    local pulse = sin(tNow * 3.2 * fSpd + seg.seg * 0.5) * 0.14
                    local angleZ = -seg.side * (0.28 + seg.seg * 0.24 + pulse)
                    local anchor = tCF * cfNew(seg.side * (0.55 + seg.seg * 0.28 * wSz), 0.72 - seg.seg * 0.14 * wSz, 0.58 + seg.seg * 0.08)
                    seg.part.CFrame = anchor * cfAng(-0.22, seg.side * -0.25, angleZ) * cfNew(0, 0.55 * wSz, 0)
                end
            end
        end
    elseif #wingItems > 0 then
        clearAnimeWings()
    end
end

local function syncVMHighlights(cam, e, fill, outline, ft, ot)
    if not e.IncludeViewmodel and next(selfVmHighlights) == nil then return end
    table.clear(vmActiveMap)
    if e.IncludeViewmodel and cam then
        for _, vm in ipairs(cam:GetChildren()) do
            if vm:IsA("Model") and vm.Name:sub(1, 7) ~= "Glupost" then
                vmActiveMap[vm] = true
                local hl = selfVmHighlights[vm]
                if not hl or hl.Parent ~= vm then
                    if hl then safeDestroy(hl) end
                    hl = Instance.new("Highlight")
                    hl.Name = "GlupostSelfVMVisual"
                    hl.Adornee = vm
                    hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
                    hl.Parent = vm
                    selfVmHighlights[vm] = hl
                end
                if not hl.Enabled then hl.Enabled = true end
                if hl.FillColor ~= fill then hl.FillColor = fill end
                if hl.OutlineColor ~= outline then hl.OutlineColor = outline end
                if hl.FillTransparency ~= ft then hl.FillTransparency = ft end
                if hl.OutlineTransparency ~= ot then hl.OutlineTransparency = ot end
            end
        end
    end
    for vm, hl in pairs(selfVmHighlights) do
        if not vmActiveMap[vm] or not vm.Parent then
            safeDestroy(hl)
            selfVmHighlights[vm] = nil
        end
    end
end

local function applySelfPartMaterial(p, mat, col, tr, refl)
    if not isPartValid(p) or p.Name == "HumanoidRootPart" then return end
    if scSavedParts[p] == nil then
        if p.Transparency >= 0.98 then return end
        local tex = nil
        if p:IsA("MeshPart") then
            pcall(function() tex = p.TextureID end)
        end
        scSavedParts[p] = {
            mat = p.Material, col = p.Color, tr = p.Transparency,
            refl = p.Reflectance, cast = p.CastShadow, tex = tex,
        }
        scHasSaved = true
    end
    scSeenParts[p] = true
    if p.Material ~= mat then p.Material = mat end
    if p.Color ~= col then p.Color = col end
    if math.abs(p.Transparency - tr) > 0.005 then p.Transparency = tr end
    if math.abs(p.Reflectance - refl) > 0.005 then p.Reflectance = refl end
    if p.CastShadow ~= false then p.CastShadow = false end
    if p:IsA("MeshPart") and p.TextureID ~= "" then
        pcall(function() p.TextureID = "" end)
    end
    if p:IsA("PartOperation") and not p.UsePartColor then
        pcall(function() p.UsePartColor = true end)
    end
    for _, child in ipairs(p:GetDescendants()) do
        if child:IsA("Decal") or child:IsA("Texture") then
            if scSavedDecals[child] == nil then
                scSavedDecals[child] = child.Transparency
                scHasSaved = true
            end
            scSeenDecals[child] = true
            if child.Transparency ~= 1 then child.Transparency = 1 end
        elseif child:IsA("SpecialMesh") then
            if scSavedMeshes[child] == nil then
                scSavedMeshes[child] = { tex = child.TextureId, vc = child.VertexColor }
                scHasSaved = true
            end
            scSeenMeshes[child] = true
            if child.TextureId ~= "" or child.VertexColor ~= VEC3_ONE then
                pcall(function()
                    child.TextureId = ""
                    child.VertexColor = VEC3_ONE
                end)
            end
        elseif child:IsA("SurfaceAppearance") then
            scSavedSurf[child] = child.Parent
            scSeenSurf[child] = true
            scHasSaved = true
            pcall(function() child.Parent = nil end)
        end
    end
end

local function applySelfMaterials(char, cam, e, fill, outline)
    local now = clock()
    local spd = math.max(e.AnimationSpeed or 0.9, 0)
    local phase = now * spd
    local mat = Enum.Material.Glass
    local tr = clamp(e.FillTransparency or 0.58, 0.05, 0.95)
    local baseRefl = clamp(e.Reflectance or 0.35, 0, 1)
    local refl = clamp(baseRefl + (spd > 0.01 and (0.14 * math.sin(phase * 1.4)) or 0), 0, 1)
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local rootY = hrp and hrp.Position.Y or char:GetPivot().Position.Y
    local animWave = spd > 0.01 and e.Style ~= "Custom"
    local function waveCol(yOff)
        if not animWave then return fill, refl end
        local w = (math.sin(phase * 2.4 - yOff * 0.95) + 1) * 0.5
        return fill:Lerp(outline, w * 0.52), clamp(baseRefl + 0.20 * math.sin(phase * 1.8 - yOff * 0.8), 0, 1)
    end
    local headCol = waveCol(1.5)

    if scLastChar ~= char then
        clearScCharConns()
        scLastChar = char
        scForceScan = true
        scChildConn = char.ChildAdded:Connect(function() scForceScan = true end)
        scChildRemConn = char.ChildRemoved:Connect(function() scForceScan = true end)
    end

    local scanInterval = e.IncludeViewmodel and 0.14 or 0.25
    local needScan = scForceScan
        or (now - scLastScan >= scanInterval)
        or scLastStyle ~= e.Style
        or scLastTools ~= e.IncludeTools
        or scLastVM ~= e.IncludeViewmodel

    if not needScan then
        for p in pairs(scSavedParts) do
            if not p or not p.Parent then
                scSavedParts[p] = nil
                scForceScan = true
            else
                local pCol, pRefl = waveCol(p.Position.Y - rootY)
                if p.Material ~= mat then p.Material = mat end
                if p.Color ~= pCol then p.Color = pCol end
                if math.abs(p.Transparency - tr) > 0.005 then p.Transparency = tr end
                if math.abs(p.Reflectance - pRefl) > 0.005 then p.Reflectance = pRefl end
                if p.CastShadow ~= false then p.CastShadow = false end
                if p.Name == "Head" and p:IsA("MeshPart") and p.TextureID ~= "" then
                    pcall(function() p.TextureID = "" end)
                end
            end
        end
        for bc in pairs(scSavedBody) do
            if bc and bc.Parent then
                pcall(function()
                    bc.HeadColor3 = headCol
                    bc.TorsoColor3 = fill
                    bc.LeftArmColor3 = fill
                    bc.RightArmColor3 = fill
                    bc.LeftLegColor3 = fill
                    bc.RightLegColor3 = fill
                end)
            else
                scSavedBody[bc] = nil
            end
        end
        return
    end

    scForceScan = false
    scLastScan = now
    scLastStyle, scLastTools, scLastVM = e.Style, e.IncludeTools, e.IncludeViewmodel

    table.clear(scSeenParts)
    table.clear(scSeenDecals)
    table.clear(scSeenClothes)
    table.clear(scSeenMeshes)
    table.clear(scSeenSurf)
    table.clear(scSeenBody)

    local CLOTH_PROPS = { Shirt = "ShirtTemplate", Pants = "PantsTemplate", ShirtGraphic = "Graphic" }
    for _, inst in ipairs(char:GetChildren()) do
        if inst:IsA("BasePart") then
            local pCol, pRefl = waveCol(inst.Position.Y - rootY)
            applySelfPartMaterial(inst, mat, pCol, tr, pRefl)
        elseif inst:IsA("BodyColors") then
            if scSavedBody[inst] == nil then
                scSavedBody[inst] = {
                    head = inst.HeadColor3, torso = inst.TorsoColor3,
                    la = inst.LeftArmColor3, ra = inst.RightArmColor3,
                    ll = inst.LeftLegColor3, rl = inst.RightLegColor3,
                }
                scHasSaved = true
            end
            scSeenBody[inst] = true
            pcall(function()
                inst.HeadColor3 = headCol
                inst.TorsoColor3 = fill
                inst.LeftArmColor3 = fill
                inst.RightArmColor3 = fill
                inst.LeftLegColor3 = fill
                inst.RightLegColor3 = fill
            end)
        elseif inst:IsA("Accessory") or (e.IncludeTools and inst:IsA("Tool")) then
            for _, sub in ipairs(inst:GetDescendants()) do
                if sub:IsA("BasePart") then
                    local pCol, pRefl = waveCol(sub.Position.Y - rootY)
                    applySelfPartMaterial(sub, mat, pCol, tr, pRefl)
                end
            end
        else
            local cProp = CLOTH_PROPS[inst.ClassName]
            if cProp then
                if scSavedClothes[inst] == nil then
                    scSavedClothes[inst] = { prop = cProp, val = inst[cProp] }
                    scHasSaved = true
                end
                scSeenClothes[inst] = true
                if inst[cProp] ~= "" then pcall(function() inst[cProp] = "" end) end
            end
        end
    end

    if e.IncludeViewmodel and cam then
        for _, ch in ipairs(cam:GetChildren()) do
            if ch:IsA("Model") and ch.Name:sub(1, 7) ~= "Glupost" then
                for _, sub in ipairs(ch:GetDescendants()) do
                    if sub:IsA("BasePart") then applySelfPartMaterial(sub, mat, fill, tr, refl) end
                end
            elseif ch:IsA("BasePart") and ch.Name:sub(1, 7) ~= "Glupost" then
                applySelfPartMaterial(ch, mat, fill, tr, refl)
            end
        end
    end

    for p, orig in pairs(scSavedParts) do
        if not scSeenParts[p] then
            restoreSinglePart(p, orig)
            scSavedParts[p] = nil
        end
    end
    for d, origTr in pairs(scSavedDecals) do
        if not scSeenDecals[d] then
            if d and d.Parent then pcall(function() d.Transparency = origTr end) end
            scSavedDecals[d] = nil
        end
    end
    for obj, orig in pairs(scSavedClothes) do
        if not scSeenClothes[obj] then
            if obj and obj.Parent then pcall(function() obj[orig.prop] = orig.val end) end
            scSavedClothes[obj] = nil
        end
    end
    for m, orig in pairs(scSavedMeshes) do
        if not scSeenMeshes[m] then
            if m and m.Parent then
                pcall(function()
                    m.TextureId = orig.tex
                    m.VertexColor = orig.vc
                end)
            end
            scSavedMeshes[m] = nil
        end
    end
    for sa, origParent in pairs(scSavedSurf) do
        if not scSeenSurf[sa] and not scSeenParts[origParent] then
            if origParent and origParent.Parent then
                pcall(function() sa.Parent = origParent end)
            else
                safeDestroy(sa)
            end
            scSavedSurf[sa] = nil
        end
    end
    for bc, orig in pairs(scSavedBody) do
        if not scSeenBody[bc] then
            if bc and bc.Parent then
                pcall(function()
                    bc.HeadColor3 = orig.head
                    bc.TorsoColor3 = orig.torso
                    bc.LeftArmColor3 = orig.la
                    bc.RightArmColor3 = orig.ra
                    bc.LeftLegColor3 = orig.ll
                    bc.RightLegColor3 = orig.rl
                end)
            end
            scSavedBody[bc] = nil
        end
    end
    scHasSaved = next(scSavedParts) ~= nil
        or next(scSavedDecals) ~= nil
        or next(scSavedClothes) ~= nil
        or next(scSavedMeshes) ~= nil
        or next(scSavedSurf) ~= nil
        or next(scSavedBody) ~= nil
end

local function updateSelfChams()
    local e = cfg().SelfChams
    local char = LP and LP.Character
    if not e.Enabled or not char or not char.Parent then
        if selfChamsHighlight or scHasSaved or next(selfVmHighlights) ~= nil then
            destroySelfChams()
        end
        return
    end

    local cam = workspace.CurrentCamera
    if selfChamsCharacter ~= char then
        destroySelfChams()
    end

    if not selfChamsHighlight or selfChamsCharacter ~= char or selfChamsHighlight.Parent ~= char then
        if selfChamsHighlight then safeDestroy(selfChamsHighlight) end
        local hl = Instance.new("Highlight")
        hl.Name = "GlupostSelfVisual"
        hl.Adornee = char
        hl.DepthMode = Enum.HighlightDepthMode.Occluded
        hl.Parent = char
        selfChamsHighlight, selfChamsCharacter = hl, char
    end

    local now = clock()
    local fill, outline = selfChamsColor(now)
    applySelfMaterials(char, cam, e, fill, outline)

    local ft = clamp(0.45 + (e.FillTransparency or 0.58) * 0.42, 0.45, 0.90)
    local ot = clamp(e.OutlineTransparency or 0.22, 0, 1)
    if not selfChamsHighlight.Enabled then selfChamsHighlight.Enabled = true end
    if selfChamsHighlight.FillColor ~= fill then selfChamsHighlight.FillColor = fill end
    if selfChamsHighlight.OutlineColor ~= outline then selfChamsHighlight.OutlineColor = outline end
    if selfChamsHighlight.FillTransparency ~= ft then selfChamsHighlight.FillTransparency = ft end
    if selfChamsHighlight.OutlineTransparency ~= ot then selfChamsHighlight.OutlineTransparency = ot end

    syncVMHighlights(cam, e, fill, outline, ft, ot)
end

return {
    updateSelfChams = updateSelfChams, destroySelfChams = destroySelfChams,
    updateLocalEffects = updateLocalEffects, clearLocalEffects = clearLocalEffects,
    drawWorldRing = drawWorldRing,
}
end)()

