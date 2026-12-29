local Fx = (function()
local selfChamsHighlight, selfChamsCharacter
local selfVmHighlights = {}
local scSavedParts, scSavedDecals, scSavedClothes, scSavedMeshes, scSavedSurf, scSavedBody = {}, {}, {}, {}, {}, {}
local scSeenParts, scSeenDecals, scSeenClothes, scSeenMeshes, scSeenSurf, scSeenBody = {}, {}, {}, {}, {}, {}
local scHasSaved, scForceScan, scLastScan = false, true, 0
local scLastChar, scLastStyle, scLastTools, scLastVM = nil, nil, nil, nil
local scChildConn, scChildRemConn = nil, nil
local vmActiveMap = {}
local trailObjects, trailAttachments, trailEmitters, trailOrbitPairs = {}, {}, {}, {}
local trailModeCur, trailPatternCur, trailSparksCur, trailWidthCur = nil, nil, nil, nil
local lastEffectCharacter
local hatLines, hatGlow, hatTris, hatNodes = {}, {}, {}, {}
local hatPts, hatZ, hatOk, crownBasePts, crownTipPts = {}, {}, {}, {}, {}
local lastHatShape = nil
local trailSeqC1, trailSeqC2, trailSeq = nil, nil, nil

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


local function clearLocalEffects()
    clearTrail()
    clearHat()
    lastEffectCharacter = nil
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

    updateChinaHat(cam, char)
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

