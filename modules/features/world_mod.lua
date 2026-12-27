local WorldMod = (function()
local worldOrig = { atm = {}, postFx = {} }
local gradeFx, bloomFx, shaderBloomFx, sunRaysFx = nil, nil, nil, nil
local customSky, customAtm, customClouds = nil, nil, nil
local weatherPart, weatherEmitter, weatherEmitter2, weatherModeCur = nil, nil, nil, nil
local speedFovSmooth, appliedSpeedKick, lastWindTick = 0, 0, 0
local shaderParts, shaderDescConn, shaderScanned = {}, nil, false
local lastShaderMode, lastShaderInten, lastShaderSurf = nil, -1, nil
local fpsState = {
    active = false,
    key = "",
    scanTok = 0,
    descConn = nil,
    parts = {},
    fx = {},
    decals = {},
    lit = nil,
}

local function restoreFPSBoost()
    fpsState.scanTok = (fpsState.scanTok or 0) + 1
    if fpsState.descConn then safeDestroy(fpsState.descConn); fpsState.descConn = nil end
    for p, rec in pairs(fpsState.parts) do
        if p and p.Parent then
            pcall(function()
                if rec.mat ~= nil then p.Material = rec.mat end
                if rec.cs ~= nil then p.CastShadow = rec.cs end
                if rec.refl ~= nil then p.Reflectance = rec.refl end
            end)
        end
    end
    table.clear(fpsState.parts)
    for fx, wasOn in pairs(fpsState.fx) do
        if fx and fx.Parent then
            pcall(function() fx.Enabled = wasOn end)
        end
    end
    table.clear(fpsState.fx)
    for dec, tr in pairs(fpsState.decals) do
        if dec and dec.Parent then
            pcall(function() dec.Transparency = tr end)
        end
    end
    table.clear(fpsState.decals)
    if fpsState.lit then
        pcall(function()
            if fpsState.lit.gs ~= nil then Lighting.GlobalShadows = fpsState.lit.gs end
            if fpsState.lit.envDiff ~= nil then Lighting.EnvironmentDiffuseScale = fpsState.lit.envDiff end
            if fpsState.lit.envSpec ~= nil then Lighting.EnvironmentSpecularScale = fpsState.lit.envSpec end
        end)
        fpsState.lit = nil
    end
    fpsState.active = false
    fpsState.key = ""
end

local function isProtectedModelInst(inst, cam)
    if cam and inst:IsDescendantOf(cam) then return true end
    local model = inst:FindFirstAncestorOfClass("Model")
    if model and Players:GetPlayerFromCharacter(model) then return true end
    return false
end

local function applyFPSInst(inst, lvlIdx, Opt, cam)
    if not inst or not inst.Parent then return end
    if isProtectedModelInst(inst, cam) then return end
    if Opt.DisableParticles and (inst:IsA("ParticleEmitter") or inst:IsA("Trail") or inst:IsA("Fire") or inst:IsA("Smoke") or inst:IsA("Sparkles") or (lvlIdx >= 3 and inst:IsA("Beam"))) then
        if fpsState.fx[inst] == nil then fpsState.fx[inst] = inst.Enabled end
        if inst.Enabled then inst.Enabled = false end
        return
    end
    if lvlIdx >= 2 and Opt.DisableDecals and (inst:IsA("Decal") or inst:IsA("Texture")) then
        if fpsState.decals[inst] == nil then fpsState.decals[inst] = inst.Transparency end
        if inst.Transparency ~= 1 then inst.Transparency = 1 end
        return
    end
    if lvlIdx >= 2 and inst:IsA("BasePart") then
        local rec = fpsState.parts[inst]
        if not rec then
            rec = {}
            fpsState.parts[inst] = rec
        end
        if Opt.DisableShadows then
            if rec.cs == nil then rec.cs = inst.CastShadow end
            if inst.CastShadow then inst.CastShadow = false end
        end
        if Opt.SimplifyMaterials then
            if rec.mat == nil then rec.mat = inst.Material end
            if inst.Material ~= Enum.Material.SmoothPlastic then inst.Material = Enum.Material.SmoothPlastic end
        end
        if lvlIdx >= 3 then
            if rec.refl == nil then rec.refl = inst.Reflectance end
            if inst.Reflectance ~= 0 then inst.Reflectance = 0 end
        end
    end
end

local function updateFPSBoost(Opt, cam)
    local lvl = Opt and Opt.FPSBoostLevel or "Выкл (Off)"
    local lvlIdx = (lvl == "Мягкий (Soft)" and 1) or (lvl == "Сильный (High)" and 2) or (lvl == "Potato (Max FPS)" and 3) or 0
    if lvlIdx == 0 then
        if fpsState.active then restoreFPSBoost() end
        return false
    end
    local key = tostring(lvlIdx) .. "|" .. tostring(Opt.DisableParticles) .. "|" .. tostring(Opt.DisableDecals) .. "|" .. tostring(Opt.DisableShadows) .. "|" .. tostring(Opt.SimplifyMaterials)
    if fpsState.key ~= key then
        restoreFPSBoost()
        fpsState.active = true
        fpsState.key = key
        if not fpsState.lit then
            fpsState.lit = {
                gs = Lighting.GlobalShadows,
                envDiff = Lighting.EnvironmentDiffuseScale,
                envSpec = Lighting.EnvironmentSpecularScale,
            }
        end
        if Opt.DisableShadows then
            Lighting.GlobalShadows = false
        end
        if lvlIdx >= 3 then
            Lighting.EnvironmentDiffuseScale = 0
            Lighting.EnvironmentSpecularScale = 0
        end
        fpsState.scanTok = (fpsState.scanTok or 0) + 1
        local scanTok = fpsState.scanTok
        local snapOpt = {
            DisableParticles = Opt.DisableParticles,
            DisableDecals = Opt.DisableDecals,
            DisableShadows = Opt.DisableShadows,
            SimplifyMaterials = Opt.SimplifyMaterials,
        }
        fpsState.descConn = workspace.DescendantAdded:Connect(function(inst)
            if isUnloaded or not fpsState.active then return end
            applyFPSInst(inst, lvlIdx, cfg().Optimization or snapOpt, workspace.CurrentCamera)
        end)
        task.spawn(function()
            local list = workspace:GetDescendants()
            for i = 1, #list do
                if isUnloaded or not fpsState.active or fpsState.scanTok ~= scanTok then return end
                applyFPSInst(list[i], lvlIdx, snapOpt, workspace.CurrentCamera)
                if i % 2500 == 0 then task.wait() end
            end
        end)
    else
        if Opt.DisableShadows and Lighting.GlobalShadows then
            Lighting.GlobalShadows = false
        end
        if lvlIdx >= 3 then
            if Lighting.EnvironmentDiffuseScale ~= 0 then Lighting.EnvironmentDiffuseScale = 0 end
            if Lighting.EnvironmentSpecularScale ~= 0 then Lighting.EnvironmentSpecularScale = 0 end
        end
    end
    return Opt.DisableShadows == true
end

local function clearWeather()
    if weatherPart then safeDestroy(weatherPart) end
    weatherPart, weatherEmitter, weatherEmitter2, weatherModeCur = nil, nil, nil, nil
end

local WEATHER_DEFS = {
    Rain = {
        Name = "GlupostWeatherEmitter", vol = false, volShape = true, initBurst = 0.25,
        yOff = 9, yVec = v3(0, 9, 0), boxSize = v3(48, 10, 48), rate = 240,
        LifeMin = 0.55, LifeMax = 0.85, SpdMin = 42, SpdMax = 56,
        Dir = Enum.NormalId.Bottom, Spread = v2(6, 6), Orient = Enum.ParticleOrientation.VelocityParallel,
        Squash = -1.8, Size = 0.28, Light = 0.45,
        Color = ColorSequence.new(rgb(165, 205, 255)),
        Tr = { { 0, 0.4 }, { 1, 0.85 } },
    },
    Snow = {
        Name = "GlupostWeatherEmitter", vol = false, volShape = true, initBurst = 0.35, windSway = true,
        windBase = { 1.2, -0.8, 0.7 }, windAmp = { 1.6, 1.3 },
        yOff = 8, yVec = v3(0, 8, 0), boxSize = v3(44, 12, 44), rate = 115,
        LifeMin = 2.0, LifeMax = 3.2, SpdMin = 5.5, SpdMax = 10.5,
        Dir = Enum.NormalId.Bottom, Spread = v2(28, 28), Accel = v3(1.2, -0.8, 0.7), Drag = 0.25,
        Rot = NumberRange.new(0, 360), RotSpd = NumberRange.new(-90, 90),
        Size = { { 0, 0.16 }, { 0.3, 0.26 }, { 1, 0.12 } }, Light = 0.55,
        Color = ColorSequence.new(rgb(240, 248, 255), rgb(210, 232, 255)),
        Tr = { { 0, 0.85 }, { 0.15, 0.12 }, { 0.85, 0.2 }, { 1, 0.95 } },
        layer2 = {
            Name = "GlupostWeatherEmitter2", volShape = true, rate = 45,
            LifeMin = 2.2, LifeMax = 3.4, SpdMin = 3.5, SpdMax = 7.0,
            Dir = Enum.NormalId.Bottom, Spread = v2(38, 38), Accel = v3(0.9, -0.6, 0.5), Drag = 0.3,
            Rot = NumberRange.new(0, 360), RotSpd = NumberRange.new(-140, 140),
            Size = { { 0, 0.08 }, { 0.4, 0.15 }, { 1, 0 } }, Light = 0.85,
            Color = ColorSequence.new(WHITE, rgb(215, 240, 255)),
            Tr = { { 0, 0.9 }, { 0.25, 0.22 }, { 1, 1 } },
        },
    },
    Embers = {
        Name = "GlupostWeatherEmitter", vol = true, volShape = true, initBurst = 0.35, windSway = true,
        windBase = { 0.9, 3.4, 0.5 }, windAmp = { 1.7, 1.4 },
        yOff = -4.5, rate = 90,
        LifeMin = 1.6, LifeMax = 2.8, SpdMin = 3.5, SpdMax = 8.0,
        Dir = Enum.NormalId.Top, Spread = v2(35, 35), Accel = v3(0.9, 3.4, 0.5),
        Rot = NumberRange.new(0, 360), RotSpd = NumberRange.new(-160, 160),
        Size = { { 0, 0.18 }, { 0.6, 0.14 }, { 1, 0 } }, Light = 1,
        Color = ColorSequence.new(rgb(255, 205, 70), rgb(255, 60, 40)),
        Tr = { { 0, 0.85 }, { 0.3, 0.1 }, { 1, 1 } },
    },
    Fireflies = {
        Name = "GlupostWeatherEmitter", vol = true, volShape = true, initBurst = 0.4,
        yOff = 1.5, rate = 48,
        LifeMin = 2.0, LifeMax = 3.4, SpdMin = 0.4, SpdMax = 1.5,
        Spread = v2(180, 180), Drag = 1.2,
        Size = { { 0, 0 }, { 0.5, 0.28 }, { 1, 0 } }, Light = 1,
        Color = ColorSequence.new(rgb(180, 255, 110), rgb(255, 225, 95)),
        Tr = { { 0, 1 }, { 0.4, 0.08 }, { 1, 1 } },
        layer2 = {
            Name = "GlupostWeatherEmitter2", volShape = true, rate = 24,
            LifeMin = 1.6, LifeMax = 2.8, SpdMin = 0.3, SpdMax = 1.1,
            Spread = v2(180, 180), Drag = 1.4,
            Size = { { 0, 0 }, { 0.5, 0.16 }, { 1, 0 } }, Light = 1,
            Color = ColorSequence.new(rgb(255, 245, 165), rgb(140, 255, 175)),
            Tr = { { 0, 1 }, { 0.35, 0.18 }, { 1, 1 } },
        },
    },
    CyberDust = {
        Name = "GlupostWeatherEmitter", vol = true, volShape = true, initBurst = 0.35,
        yOff = 1.5, rate = 70,
        LifeMin = 1.5, LifeMax = 2.6, SpdMin = 0.8, SpdMax = 2.2,
        Spread = v2(180, 180),
        Size = { { 0, 0.14 }, { 0.5, 0.2 }, { 1, 0 } }, Light = 1,
        Color = ColorSequence.new(rgb(0, 235, 255), rgb(220, 65, 255)),
        Tr = { { 0, 0.9 }, { 0.4, 0.2 }, { 1, 1 } },
    },
    Sakura = {
        Name = "GlupostWeatherEmitter", vol = false, yOff = 6, yVec = v3(0, 6, 0),
        boxSize = v3(38, 12, 38), lookDist = 14, windSway = true, volShape = true, initBurst = 0.45,
        windBase = { 2.8, -1.6, 1.5 }, windAmp = { 2.5, 2.1 }, rate = 140,
        LifeMin = 3.0, LifeMax = 4.6, SpdMin = 4.8, SpdMax = 8.4,
        Dir = Enum.NormalId.Bottom, Spread = v2(34, 34), Accel = v3(2.8, -1.6, 1.5), Drag = 0.25, VelInherit = 0.12,
        Rot = NumberRange.new(0, 360), RotSpd = NumberRange.new(-175, 175),
        Squash = { { 0, 0.55 }, { 0.5, -0.35 }, { 1, 0.48 } },
        Size = { { 0, 0.22 }, { 0.18, 0.44 }, { 0.75, 0.38 }, { 1, 0.16 } }, Light = 0.48,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, rgb(255, 228, 242)),
            ColorSequenceKeypoint.new(0.5, rgb(255, 165, 210)),
            ColorSequenceKeypoint.new(1, rgb(255, 115, 180)),
        }),
        Tr = { { 0, 0.9 }, { 0.15, 0.12 }, { 0.82, 0.18 }, { 1, 1 } },
        layer2 = {
            Name = "GlupostWeatherEmitter2", volShape = true, rate = 60,
            LifeMin = 2.4, LifeMax = 3.8, SpdMin = 2.8, SpdMax = 5.6,
            Dir = Enum.NormalId.Bottom, Spread = v2(52, 52), Accel = v3(2.0, -1.2, 1.2), Drag = 0.30, VelInherit = 0.10,
            Rot = NumberRange.new(0, 360), RotSpd = NumberRange.new(-230, 230),
            Squash = { { 0, -0.45 }, { 0.5, 0.45 }, { 1, -0.35 } },
            Size = { { 0, 0.16 }, { 0.25, 0.32 }, { 0.8, 0.24 }, { 1, 0 } }, Light = 0.85,
            Color = ColorSequence.new(rgb(255, 242, 248), rgb(255, 150, 205)),
            Tr = { { 0, 0.9 }, { 0.2, 0.2 }, { 0.8, 0.28 }, { 1, 1 } },
        },
    },
    MatrixRain = {
        Name = "GlupostWeatherEmitter", vol = false, volShape = true, initBurst = 0.25,
        yOff = 9, yVec = v3(0, 9, 0), boxSize = v3(48, 10, 48), rate = 180,
        LifeMin = 0.65, LifeMax = 1.05, SpdMin = 26, SpdMax = 38,
        Dir = Enum.NormalId.Bottom, Spread = v2(2, 2), Orient = Enum.ParticleOrientation.VelocityParallel,
        Squash = -1.6, Size = 0.26, Light = 1,
        Color = ColorSequence.new(rgb(130, 255, 175), rgb(25, 215, 95)),
        Tr = { { 0, 0.25 }, { 1, 0.9 } },
    },
    Starfall = {
        Name = "GlupostWeatherEmitter", vol = false, volShape = true, initBurst = 0.35,
        yOff = 10, yVec = v3(0, 10, 0), boxSize = v3(46, 10, 46), rate = 80,
        LifeMin = 0.75, LifeMax = 1.25, SpdMin = 30, SpdMax = 44,
        Dir = Enum.NormalId.Bottom, Spread = v2(16, 16), Accel = v3(-14, -4, -8),
        Orient = Enum.ParticleOrientation.VelocityParallel, Squash = -2.2, Size = 0.30, Light = 1,
        Color = ColorSequence.new(rgb(135, 235, 255), rgb(255, 225, 130)),
        Tr = { { 0, 0.15 }, { 0.75, 0.35 }, { 1, 1 } },
        layer2 = {
            Name = "GlupostWeatherEmitter2", volShape = true, rate = 50,
            LifeMin = 1.1, LifeMax = 1.9, SpdMin = 6, SpdMax = 12,
            Dir = Enum.NormalId.Bottom, Spread = v2(32, 32), Accel = v3(-5, -1, -3),
            Rot = NumberRange.new(0, 360), RotSpd = NumberRange.new(-160, 160),
            Size = { { 0, 0.1 }, { 0.35, 0.22 }, { 1, 0 } }, Light = 1,
            Color = ColorSequence.new(rgb(200, 245, 255), rgb(255, 225, 155)),
            Tr = { { 0, 0.8 }, { 0.3, 0.15 }, { 1, 1 } },
        },
    },
    BloodRain = {
        Name = "GlupostWeatherEmitter", vol = false, volShape = true, initBurst = 0.25,
        yOff = 9, yVec = v3(0, 9, 0), boxSize = v3(48, 10, 48), rate = 220,
        LifeMin = 0.50, LifeMax = 0.80, SpdMin = 44, SpdMax = 58,
        Dir = Enum.NormalId.Bottom, Spread = v2(6, 6), Orient = Enum.ParticleOrientation.VelocityParallel,
        Squash = -1.8, Size = 0.28, Light = 0.75,
        Color = ColorSequence.new(rgb(255, 70, 90), rgb(185, 20, 45)),
        Tr = { { 0, 0.25 }, { 1, 0.88 } },
    },
}

local function ensureWeather(mode, intensity, cam)
    local def = WEATHER_DEFS[mode] or WEATHER_DEFS.CyberDust
    local mult = clamp(intensity, 0.2, 1.5)
    local rate = floor(def.rate * mult)
    local yVec = def.yVec or v3(0, def.yOff, 0)
    if not def.yVec then def.yVec = yVec end
    local targetCF = cfNew(cam.CFrame.Position + cam.CFrame.LookVector * (def.lookDist or 12) + yVec)
    if weatherPart and weatherPart.Parent and weatherModeCur == mode then
        weatherPart.CFrame = targetCF
        if weatherEmitter and weatherEmitter.Rate ~= rate then weatherEmitter.Rate = rate end
        if weatherEmitter2 and def.layer2 then
            local rate2 = floor(def.layer2.rate * mult)
            if weatherEmitter2.Rate ~= rate2 then weatherEmitter2.Rate = rate2 end
        end
        if def.windSway and weatherEmitter then
            local now = clock()
            if now - lastWindTick >= 0.08 then
                lastWindTick = now
                local wb, wa = def.windBase, def.windAmp
                local bx, by, bz = wb and wb[1] or 2.8, wb and wb[2] or -1.6, wb and wb[3] or 1.5
                local ax, az = wa and wa[1] or 2.5, wa and wa[2] or 2.1
                local wx = bx + sin(now * 0.68) * ax
                local wz = bz + cos(now * 0.52) * az
                weatherEmitter.Acceleration = v3(wx, by, wz)
                if weatherEmitter2 then
                    weatherEmitter2.Acceleration = v3(wx * 0.75 + cos(now * 0.9) * 0.9, by * 0.75, wz * 0.75 + sin(now * 0.8) * 0.9)
                end
            end
        end
        return
    end
    clearWeather()
    weatherModeCur = mode
    local p = Instance.new("Part")
    p.Name, p.Anchored, p.CastShadow, p.Transparency = "GlupostWeatherPart", true, false, 1
    p.CanCollide, p.CanTouch, p.CanQuery = false, false, false
    p.Size = def.boxSize or (def.vol and v3(42, 18, 42) or v3(54, 4, 54))
    p.CFrame = targetCF
    local em = makeEmitter(p, def)
    em.Rate = rate
    local em2 = nil
    if def.layer2 then
        em2 = makeEmitter(p, def.layer2)
        em2.Rate = floor(def.layer2.rate * mult)
    end
    p.Parent = workspace.CurrentCamera or workspace
    if def.initBurst then
        pcall(function()
            em:Emit(floor(rate * def.initBurst))
            if em2 then em2:Emit(floor(em2.Rate * def.initBurst)) end
        end)
    end
    weatherPart, weatherEmitter, weatherEmitter2 = p, em, em2
end

local SKY_PROPS = { "SkyboxBk", "SkyboxDn", "SkyboxFt", "SkyboxLf", "SkyboxRt", "SkyboxUp", "StarCount", "CelestialBodiesShown", "MoonAngularSize", "SunAngularSize", "SunTextureId", "MoonTextureId" }
local ATM_PROPS = { "Density", "Offset", "Color", "Decay", "Glare", "Haze" }
local CLOUD_PROPS = { "Cover", "Density", "Color", "Enabled" }
local SKY_DEFS = {
    ["Clean Night"] = {
        night = true, stars = 5000, moon = 14, sun = 16, clock = 23.5,
        atmColor = rgb(62, 90, 155), atmDecay = rgb(10, 16, 38), haze = 3.2, glare = 0.6, density = 0.24, offset = 0.85,
        cloudCol = rgb(75, 102, 165), cloudCover = 0.42, cloudDens = 0.55,
        shiftTop = rgb(45, 65, 115), shiftBot = rgb(18, 26, 48),
    },
    ["Cyberpunk"] = {
        night = true, stars = 4400, moon = 14, sun = 18, clock = 21.4,
        atmColor = rgb(55, 205, 255), atmDecay = rgb(115, 28, 175), haze = 6.6, glare = 1.6, density = 0.28, offset = 0.72,
        cloudCol = rgb(195, 85, 255), cloudCover = 0.54, cloudDens = 0.72,
        shiftTop = rgb(165, 60, 230), shiftBot = rgb(42, 130, 195),
    },
    ["Cold Frost"] = {
        night = false, stars = 2200, moon = 12, sun = 18, clock = 10.5,
        atmColor = rgb(195, 232, 255), atmDecay = rgb(90, 152, 225), haze = 5.0, glare = 1.8, density = 0.26, offset = 0.70,
        cloudCol = rgb(225, 245, 255), cloudCover = 0.58, cloudDens = 0.65,
        shiftTop = rgb(170, 215, 255), shiftBot = rgb(125, 172, 215),
    },
    ["Warm Sunset"] = {
        night = false, stars = 2000, moon = 14, sun = 26, clock = 18.2,
        atmColor = rgb(255, 155, 85), atmDecay = rgb(148, 56, 78), haze = 7.4, glare = 3.8, density = 0.28, offset = 0.64,
        cloudCol = rgb(255, 178, 120), cloudCover = 0.62, cloudDens = 0.74,
        shiftTop = rgb(255, 150, 90), shiftBot = rgb(145, 72, 82),
    },
    ["Blood Moon"] = {
        night = true, stars = 4800, moon = 24, sun = 18, clock = 23.0,
        atmColor = rgb(215, 36, 58), atmDecay = rgb(64, 8, 16), haze = 6.8, glare = 2.4, density = 0.28, offset = 0.70,
        cloudCol = rgb(175, 34, 54), cloudCover = 0.56, cloudDens = 0.76,
        shiftTop = rgb(195, 42, 62), shiftBot = rgb(88, 18, 28),
    },
    ["Emerald Matrix"] = {
        night = true, stars = 4200, moon = 14, sun = 16, clock = 23.6,
        atmColor = rgb(45, 235, 125), atmDecay = rgb(8, 52, 28), haze = 5.8, glare = 1.3, density = 0.26, offset = 0.74,
        cloudCol = rgb(62, 215, 128), cloudCover = 0.50, cloudDens = 0.68,
        shiftTop = rgb(30, 170, 95), shiftBot = rgb(18, 72, 42),
    },
    ["Solar Gold"] = {
        night = false, stars = 1800, moon = 14, sun = 28, clock = 17.3,
        atmColor = rgb(255, 215, 110), atmDecay = rgb(158, 98, 28), haze = 6.4, glare = 4.2, density = 0.26, offset = 0.65,
        cloudCol = rgb(255, 226, 148), cloudCover = 0.54, cloudDens = 0.66,
        shiftTop = rgb(255, 205, 95), shiftBot = rgb(172, 124, 55),
    },
    ["Tokyo Neon"] = {
        night = true, stars = 4200, moon = 15, sun = 18, clock = 22.0,
        atmColor = rgb(85, 185, 255), atmDecay = rgb(145, 38, 185), haze = 7.0, glare = 1.8, density = 0.28, offset = 0.72,
        cloudCol = rgb(235, 110, 255), cloudCover = 0.52, cloudDens = 0.72,
        shiftTop = rgb(0, 195, 255), shiftBot = rgb(125, 42, 165),
    },
    ["Sakura Dusk"] = {
        night = false, stars = 2400, moon = 16, sun = 24, clock = 17.8,
        atmColor = rgb(255, 175, 215), atmDecay = rgb(128, 65, 142), haze = 6.8, glare = 2.8, density = 0.27, offset = 0.66,
        cloudCol = rgb(255, 196, 228), cloudCover = 0.60, cloudDens = 0.70,
        shiftTop = rgb(255, 145, 205), shiftBot = rgb(155, 88, 148),
    },
    ["Crimson Void"] = {
        night = true, stars = 5000, moon = 24, sun = 16, clock = 0.2,
        atmColor = rgb(195, 24, 52), atmDecay = rgb(36, 4, 12), haze = 7.6, glare = 1.6, density = 0.28, offset = 0.74,
        cloudCol = rgb(165, 22, 46), cloudCover = 0.58, cloudDens = 0.80,
        shiftTop = rgb(190, 25, 55), shiftBot = rgb(62, 12, 22),
    },
    ["Golden Dawn"] = {
        night = false, stars = 1800, moon = 14, sun = 24, clock = 6.4,
        atmColor = rgb(255, 205, 138), atmDecay = rgb(110, 128, 198), haze = 5.6, glare = 3.4, density = 0.26, offset = 0.65,
        cloudCol = rgb(255, 222, 175), cloudCover = 0.54, cloudDens = 0.64,
        shiftTop = rgb(255, 195, 110), shiftBot = rgb(142, 132, 178),
    },
    ["Midnight Mist"] = {
        night = true, stars = 4800, moon = 15, sun = 16, clock = 2.0,
        atmColor = rgb(105, 152, 235), atmDecay = rgb(18, 32, 72), haze = 5.8, glare = 1.2, density = 0.28, offset = 0.72,
        cloudCol = rgb(110, 148, 225), cloudCover = 0.56, cloudDens = 0.70,
        shiftTop = rgb(75, 110, 210), shiftBot = rgb(32, 48, 95),
    },
}

local SHADER_DEFS = {
    ["RTX Gloss"]     = { spec = 1.0, diff = 0.85, soft = 0.14, reflBase = 0.14, reflScale = 0.36, forceSmooth = false, rayInt = 0.14, raySpr = 0.55, waterRefl = 1.0, waterTr = 0.32, waterWave = 0.22 },
    ["Wet / Rain"]    = { spec = 1.0, diff = 0.90, soft = 0.26, reflBase = 0.22, reflScale = 0.44, forceSmooth = true,  rayInt = 0.10, raySpr = 0.48, waterRefl = 1.0, waterTr = 0.24, waterWave = 0.30 },
    ["Chrome Mirror"] = { spec = 1.0, diff = 1.00, soft = 0.08, reflBase = 0.34, reflScale = 0.54, forceSmooth = true,  rayInt = 0.18, raySpr = 0.62, waterRefl = 1.0, waterTr = 0.18, waterWave = 0.18 },
    ["Cinematic"]     = { spec = 0.9, diff = 0.82, soft = 0.34, reflBase = 0.08, reflScale = 0.22, forceSmooth = false, rayInt = 0.20, raySpr = 0.70, waterRefl = 0.95, waterTr = 0.38, waterWave = 0.16 },
}

local lastSkyRef, lastSkyAtmRef, lastCloudsRef, lastSkyMode, lastSkyClouds, lastSkyNoFog = nil, nil, nil, nil, nil, nil
local lastAtmScan, lastFxScan, wasFovEnabled = 0, 0, false

local function restoreSky()
    if worldOrig.skyRef and worldOrig.skyProps and worldOrig.skyRef.Parent then
        pcall(function()
            for k, v in pairs(worldOrig.skyProps) do worldOrig.skyRef[k] = v end
        end)
    end
    if worldOrig.skyAtmRef and worldOrig.skyAtmProps and worldOrig.skyAtmRef.Parent then
        pcall(function()
            for k, v in pairs(worldOrig.skyAtmProps) do worldOrig.skyAtmRef[k] = v end
        end)
    end
    if worldOrig.cloudsRef and worldOrig.cloudsProps and worldOrig.cloudsRef.Parent then
        pcall(function()
            for k, v in pairs(worldOrig.cloudsProps) do worldOrig.cloudsRef[k] = v end
        end)
    end
    if worldOrig.skyTime ~= nil then
        pcall(function()
            if not cfg().World.TimeEnabled then Lighting.ClockTime = worldOrig.skyTime end
        end)
        worldOrig.skyTime = nil
    end
    if worldOrig.skyShiftTop ~= nil then
        pcall(function() Lighting.ColorShift_Top = worldOrig.skyShiftTop end)
        worldOrig.skyShiftTop = nil
    end
    if worldOrig.skyShiftBot ~= nil then
        pcall(function() Lighting.ColorShift_Bottom = worldOrig.skyShiftBot end)
        worldOrig.skyShiftBot = nil
    end
    worldOrig.skyRef, worldOrig.skyProps = nil, nil
    worldOrig.skyAtmRef, worldOrig.skyAtmProps = nil, nil
    worldOrig.cloudsRef, worldOrig.cloudsProps = nil, nil
    lastSkyRef, lastSkyAtmRef, lastCloudsRef, lastSkyMode, lastSkyClouds, lastSkyNoFog = nil, nil, nil, nil, nil, nil
    if customSky then safeDestroy(customSky) customSky = nil end
    if customAtm then safeDestroy(customAtm) customAtm = nil end
    if customClouds then safeDestroy(customClouds) customClouds = nil end
end

local function applySkyPreset(presetName, wantClouds, noFog, hasWorldPreset, timeEnabled)
    local def = SKY_DEFS[presetName]
    if not def then return end

    local sky = Lighting:FindFirstChildOfClass("Sky")
    if not sky then
        if not customSky or not customSky.Parent then
            customSky = Instance.new("Sky")
            customSky.Name = HttpSvc:GenerateGUID(false)
            customSky.Parent = Lighting
        end
        sky = customSky
    elseif sky ~= customSky and worldOrig.skyRef ~= sky then
        if worldOrig.skyRef and worldOrig.skyProps and worldOrig.skyRef.Parent then
            pcall(function() for k, v in pairs(worldOrig.skyProps) do worldOrig.skyRef[k] = v end end)
        end
        worldOrig.skyRef = sky
        worldOrig.skyProps = {}
        for _, k in ipairs(SKY_PROPS) do
            pcall(function() worldOrig.skyProps[k] = sky[k] end)
        end
    end

    local atm = Lighting:FindFirstChildOfClass("Atmosphere")
    if not atm then
        if not customAtm or not customAtm.Parent then
            customAtm = Instance.new("Atmosphere")
            customAtm.Name = HttpSvc:GenerateGUID(false)
            customAtm.Parent = Lighting
        end
        atm = customAtm
    elseif atm ~= customAtm and worldOrig.skyAtmRef ~= atm then
        if worldOrig.skyAtmRef and worldOrig.skyAtmProps and worldOrig.skyAtmRef.Parent then
            pcall(function() for k, v in pairs(worldOrig.skyAtmProps) do worldOrig.skyAtmRef[k] = v end end)
        end
        worldOrig.skyAtmRef = atm
        worldOrig.skyAtmProps = {}
        for _, k in ipairs(ATM_PROPS) do
            pcall(function() worldOrig.skyAtmProps[k] = atm[k] end)
        end
        if worldOrig.atm[atm] then worldOrig.atm[atm] = nil end
    end

    local terrain = workspace.Terrain
    local clouds = terrain and terrain:FindFirstChildOfClass("Clouds") or nil
    if wantClouds and terrain then
        if not clouds then
            if not customClouds or not customClouds.Parent then
                customClouds = Instance.new("Clouds")
                customClouds.Name = HttpSvc:GenerateGUID(false)
                customClouds.Parent = terrain
            end
            clouds = customClouds
        elseif clouds ~= customClouds and worldOrig.cloudsRef ~= clouds then
            if worldOrig.cloudsRef and worldOrig.cloudsProps and worldOrig.cloudsRef.Parent then
                pcall(function() for k, v in pairs(worldOrig.cloudsProps) do worldOrig.cloudsRef[k] = v end end)
            end
            worldOrig.cloudsRef = clouds
            worldOrig.cloudsProps = {}
            for _, k in ipairs(CLOUD_PROPS) do
                pcall(function() worldOrig.cloudsProps[k] = clouds[k] end)
            end
        end
    elseif not wantClouds then
        if worldOrig.cloudsRef and worldOrig.cloudsProps and worldOrig.cloudsRef.Parent then
            pcall(function() for k, v in pairs(worldOrig.cloudsProps) do worldOrig.cloudsRef[k] = v end end)
            worldOrig.cloudsRef, worldOrig.cloudsProps = nil, nil
        end
        if customClouds then safeDestroy(customClouds) customClouds = nil end
        clouds = nil
    end

    if not timeEnabled and not hasWorldPreset then
        if worldOrig.skyTime == nil then worldOrig.skyTime = Lighting.ClockTime end
        if abs(Lighting.ClockTime - def.clock) > 0.05 then Lighting.ClockTime = def.clock end
    elseif worldOrig.skyTime ~= nil then
        if not timeEnabled then Lighting.ClockTime = worldOrig.skyTime end
        worldOrig.skyTime = nil
    end

    if not hasWorldPreset then
        if worldOrig.skyShiftTop == nil then worldOrig.skyShiftTop = worldOrig.shiftTop or Lighting.ColorShift_Top end
        if worldOrig.skyShiftBot == nil then worldOrig.skyShiftBot = Lighting.ColorShift_Bottom end
        if Lighting.ColorShift_Top ~= def.shiftTop then Lighting.ColorShift_Top = def.shiftTop end
        if Lighting.ColorShift_Bottom ~= def.shiftBot then Lighting.ColorShift_Bottom = def.shiftBot end
    end

    local dirty = (lastSkyRef ~= sky) or (lastSkyAtmRef ~= atm) or (lastCloudsRef ~= clouds)
        or (lastSkyMode ~= presetName) or (lastSkyClouds ~= wantClouds) or (lastSkyNoFog ~= noFog)
    if not dirty then return end
    lastSkyRef, lastSkyAtmRef, lastCloudsRef = sky, atm, clouds
    lastSkyMode, lastSkyClouds, lastSkyNoFog = presetName, wantClouds, noFog

    pcall(function()
        sky.SkyboxBk, sky.SkyboxDn, sky.SkyboxFt = "", "", ""
        sky.SkyboxLf, sky.SkyboxRt, sky.SkyboxUp = "", "", ""
        sky.SunTextureId = "rbxasset://sky/sun.jpg"
        sky.MoonTextureId = "rbxasset://sky/moon.jpg"
        sky.StarCount = def.stars
        sky.CelestialBodiesShown = true
        sky.MoonAngularSize = def.moon
        sky.SunAngularSize = def.sun
    end)

    pcall(function()
        atm.Color = def.atmColor
        atm.Decay = def.atmDecay
        atm.Haze = def.haze
        atm.Glare = def.glare
        atm.Density = noFog and 0.16 or def.density
        atm.Offset = noFog and 1 or def.offset
    end)

    if clouds and wantClouds then
        pcall(function()
            clouds.Enabled = true
            clouds.Color = def.cloudCol
            clouds.Cover = def.cloudCover
            clouds.Density = def.cloudDens
        end)
    end
end

local function isShaderPartEligible(p, cam)
    if not p or not p.Parent or not p:IsA("BasePart") or p:IsA("Terrain") then return false end
    if p.Transparency >= 0.9 then return false end
    if cam and p:IsDescendantOf(cam) then return false end
    local cur = p.Parent
    while cur and cur ~= workspace do
        if cur:IsA("Model") then
            if Players:GetPlayerFromCharacter(cur) or cur:FindFirstChildOfClass("Humanoid") then
                return false
            end
        end
        cur = cur.Parent
    end
    return true
end

local function applyShaderToPart(p, targetRefl, forceSmooth)
    local orig = shaderParts[p]
    if not orig then
        orig = { refl = p.Reflectance, mat = p.Material }
        shaderParts[p] = orig
    end
    pcall(function()
        if forceSmooth and orig.mat ~= Enum.Material.Neon and orig.mat ~= Enum.Material.ForceField and orig.mat ~= Enum.Material.Glass then
            if p.Material ~= Enum.Material.SmoothPlastic then p.Material = Enum.Material.SmoothPlastic end
        elseif p.Material ~= orig.mat then
            p.Material = orig.mat
        end
        local r = math.max(orig.refl, targetRefl)
        if abs(p.Reflectance - r) > 0.01 then p.Reflectance = r end
    end)
end

local function restoreShaderParts()
    worldOrig.shaderScanTok = (worldOrig.shaderScanTok or 0) + 1
    if shaderDescConn then safeDestroy(shaderDescConn) shaderDescConn = nil end
    for p, orig in pairs(shaderParts) do
        if p and p.Parent then
            pcall(function()
                p.Reflectance = orig.refl
                p.Material = orig.mat
            end)
        end
    end
    table.clear(shaderParts)
    shaderScanned = false
    lastShaderMode, lastShaderInten, lastShaderSurf = nil, -1, nil
end

local function restoreShaders()
    restoreShaderParts()
    pcall(function()
        if worldOrig.shaderSpec ~= nil then Lighting.EnvironmentSpecularScale = worldOrig.shaderSpec end
        if worldOrig.shaderDiff ~= nil then Lighting.EnvironmentDiffuseScale = worldOrig.shaderDiff end
        if worldOrig.shaderSoft ~= nil then Lighting.ShadowSoftness = worldOrig.shaderSoft end
        local terrain = workspace.Terrain
        if terrain then
            if worldOrig.waterRefl ~= nil then terrain.WaterReflectance = worldOrig.waterRefl end
            if worldOrig.waterTr ~= nil then terrain.WaterTransparency = worldOrig.waterTr end
            if worldOrig.waterWave ~= nil then terrain.WaterWaveSize = worldOrig.waterWave end
        end
    end)
    worldOrig.shaderSpec, worldOrig.shaderDiff, worldOrig.shaderSoft = nil, nil, nil
    worldOrig.waterRefl, worldOrig.waterTr, worldOrig.waterWave = nil, nil, nil
    if sunRaysFx then sunRaysFx.Enabled = false end
    if shaderBloomFx then shaderBloomFx.Enabled = false end
end

local function updateShaders(W, cam)
    if not W.Shaders then
        if worldOrig.shaderSpec ~= nil or shaderScanned or (sunRaysFx and sunRaysFx.Enabled) or (shaderBloomFx and shaderBloomFx.Enabled) then
            restoreShaders()
        end
        return
    end

    local def = SHADER_DEFS[W.ShaderMode] or SHADER_DEFS["RTX Gloss"]
    local inten = clamp(W.ShaderIntensity or 0.72, 0.1, 1.0)

    if worldOrig.shaderSpec == nil then
        worldOrig.shaderSpec = Lighting.EnvironmentSpecularScale
        worldOrig.shaderDiff = Lighting.EnvironmentDiffuseScale
        worldOrig.shaderSoft = Lighting.ShadowSoftness
    end
    local targetSpec = clamp(def.spec * (0.45 + 0.55 * inten), 0, 1)
    local targetDiff = clamp(def.diff * (0.55 + 0.45 * inten), 0, 1)
    if abs(Lighting.EnvironmentSpecularScale - targetSpec) > 0.01 then Lighting.EnvironmentSpecularScale = targetSpec end
    if abs(Lighting.EnvironmentDiffuseScale - targetDiff) > 0.01 then Lighting.EnvironmentDiffuseScale = targetDiff end
    if abs(Lighting.ShadowSoftness - def.soft) > 0.01 then Lighting.ShadowSoftness = def.soft end

    local terrain = workspace.Terrain
    if terrain then
        if worldOrig.waterRefl == nil then
            worldOrig.waterRefl = terrain.WaterReflectance
            worldOrig.waterTr = terrain.WaterTransparency
            worldOrig.waterWave = terrain.WaterWaveSize
        end
        local wr = clamp(def.waterRefl * inten, 0, 1)
        if abs(terrain.WaterReflectance - wr) > 0.01 then terrain.WaterReflectance = wr end
        if abs(terrain.WaterTransparency - def.waterTr) > 0.01 then terrain.WaterTransparency = def.waterTr end
        if abs(terrain.WaterWaveSize - def.waterWave) > 0.01 then terrain.WaterWaveSize = def.waterWave end
    end

    if W.ShaderSunRays then
        if not sunRaysFx or not sunRaysFx.Parent then
            sunRaysFx = Instance.new("SunRaysEffect")
            sunRaysFx.Name = HttpSvc:GenerateGUID(false)
            sunRaysFx.Parent = Lighting
        end
        if not sunRaysFx.Enabled then sunRaysFx.Enabled = true end
        local srInt = clamp(def.rayInt * (0.4 + 0.8 * inten), 0.02, 0.45)
        if abs(sunRaysFx.Intensity - srInt) > 0.01 then sunRaysFx.Intensity = srInt end
        if abs(sunRaysFx.Spread - def.raySpr) > 0.01 then sunRaysFx.Spread = def.raySpr end
    elseif sunRaysFx and sunRaysFx.Enabled then
        sunRaysFx.Enabled = false
    end

    if not W.BloomEnabled then
        if not shaderBloomFx or not shaderBloomFx.Parent then
            shaderBloomFx = Instance.new("BloomEffect")
            shaderBloomFx.Name = HttpSvc:GenerateGUID(false)
            shaderBloomFx.Parent = Lighting
        end
        if not shaderBloomFx.Enabled then shaderBloomFx.Enabled = true end
        local bInt = clamp(0.18 + inten * 0.30, 0.1, 0.65)
        if abs(shaderBloomFx.Intensity - bInt) > 0.01 then shaderBloomFx.Intensity = bInt end
        if shaderBloomFx.Size ~= 18 then shaderBloomFx.Size = 18 end
        if shaderBloomFx.Threshold ~= 0.96 then shaderBloomFx.Threshold = 0.96 end
    elseif shaderBloomFx and shaderBloomFx.Enabled then
        shaderBloomFx.Enabled = false
    end

    if W.ShaderSurfaces then
        local targetRefl = clamp(def.reflBase + def.reflScale * inten, 0.04, 0.92)
        if not shaderScanned then
            shaderScanned = true
            worldOrig.shaderScanTok = (worldOrig.shaderScanTok or 0) + 1
            local scanTok = worldOrig.shaderScanTok
            shaderDescConn = workspace.DescendantAdded:Connect(function(inst)
                if not inst:IsA("BasePart") or inst:IsA("Terrain") then return end
                task.defer(function()
                    if isUnloaded or not cfg().World.Shaders or not cfg().World.ShaderSurfaces then return end
                    local curCam = workspace.CurrentCamera
                    if isShaderPartEligible(inst, curCam) then
                        local d = SHADER_DEFS[cfg().World.ShaderMode] or SHADER_DEFS["RTX Gloss"]
                        local it = clamp(cfg().World.ShaderIntensity or 0.72, 0.1, 1.0)
                        applyShaderToPart(inst, clamp(d.reflBase + d.reflScale * it, 0.04, 0.92), d.forceSmooth)
                    end
                end)
            end)
            task.spawn(function()
                local list = workspace:GetDescendants()
                local count = 0
                for i = 1, #list do
                    if isUnloaded or not shaderScanned or worldOrig.shaderScanTok ~= scanTok then return end
                    local inst = list[i]
                    local curW = cfg().World
                    if not (curW.Shaders and curW.ShaderSurfaces) then return end
                    local curDef = SHADER_DEFS[curW.ShaderMode] or def
                    local curInt = clamp(curW.ShaderIntensity or 0.72, 0.1, 1.0)
                    local curRefl = clamp(curDef.reflBase + curDef.reflScale * curInt, 0.04, 0.92)
                    if isShaderPartEligible(inst, workspace.CurrentCamera) then
                        applyShaderToPart(inst, curRefl, curDef.forceSmooth)
                        count += 1
                        if count >= 4500 then break end
                    end
                    if i % 2500 == 0 then task.wait() end
                end
            end)
            lastShaderMode, lastShaderInten, lastShaderSurf = W.ShaderMode, inten, true
        elseif lastShaderMode ~= W.ShaderMode or abs((lastShaderInten or -1) - inten) > 0.02 or lastShaderSurf ~= true then
            lastShaderMode, lastShaderInten, lastShaderSurf = W.ShaderMode, inten, true
            for p in pairs(shaderParts) do
                if p and p.Parent then
                    applyShaderToPart(p, targetRefl, def.forceSmooth)
                else
                    shaderParts[p] = nil
                end
            end
        end
    elseif shaderScanned then
        restoreShaderParts()
    end
end

local function update(dt)
    local W = cfg().World
    local cam = workspace.CurrentCamera
    local preset = C.WORLD_PRESETS[W.Preset]
    local fbOn = (W.Fullbright == true)
    local fbLvl = clamp(W.FullbrightLevel or 2.0, 1.0, 4.0)

    if preset then
        if worldOrig.shiftTop == nil then
            worldOrig.shiftTop = worldOrig.skyShiftTop or Lighting.ColorShift_Top
        end
        if Lighting.ColorShift_Top ~= preset.ColorShiftTop then Lighting.ColorShift_Top = preset.ColorShiftTop end
    elseif worldOrig.shiftTop ~= nil then
        Lighting.ColorShift_Top = worldOrig.shiftTop
        worldOrig.shiftTop = nil
    end

    if fbOn or preset then
        if worldOrig.brightness == nil then worldOrig.brightness = Lighting.Brightness end
        local targetBr = fbOn and fbLvl or preset.Brightness
        if abs(Lighting.Brightness - targetBr) > 0.01 then Lighting.Brightness = targetBr end
    elseif worldOrig.brightness ~= nil then
        Lighting.Brightness = worldOrig.brightness
        worldOrig.brightness = nil
    end

    if W.ExposureEnabled or fbOn or preset then
        if worldOrig.exposure == nil then worldOrig.exposure = Lighting.ExposureCompensation end
        local targetExp = W.ExposureEnabled and clamp(W.Exposure or 0.30, -2.0, 2.5)
            or (fbOn and clamp((fbLvl - 1.0) * 0.25, 0, 0.9) or preset.Exposure)
        if abs(Lighting.ExposureCompensation - targetExp) > 0.01 then Lighting.ExposureCompensation = targetExp end
    elseif worldOrig.exposure ~= nil then
        Lighting.ExposureCompensation = worldOrig.exposure
        worldOrig.exposure = nil
    end

    local fpsShadLock = updateFPSBoost(cfg().Optimization, cam)

    if not fpsShadLock then
        if W.NoShadows or fbOn or W.Shaders then
            if worldOrig.globalShadows == nil then worldOrig.globalShadows = Lighting.GlobalShadows end
            local wantShadows = (not W.NoShadows) and (not fbOn) and (W.Shaders == true)
            if Lighting.GlobalShadows ~= wantShadows then Lighting.GlobalShadows = wantShadows end
        elseif worldOrig.globalShadows ~= nil then
            Lighting.GlobalShadows = worldOrig.globalShadows
            worldOrig.globalShadows = nil
        end
    end

    local skyMode = W.SkyPreset == "Auto" and W.Preset or W.SkyPreset
    local hasSkyPreset = (skyMode and skyMode ~= "None" and SKY_DEFS[skyMode]) ~= nil
    if hasSkyPreset then
        applySkyPreset(skyMode, W.SkyClouds ~= false, W.NoFog == true, preset ~= nil, (W.TimeEnabled == true) or fbOn)
    elseif worldOrig.skyProps or worldOrig.skyAtmProps or worldOrig.cloudsProps or worldOrig.skyTime ~= nil or worldOrig.skyShiftTop ~= nil or customSky or customAtm or customClouds then
        restoreSky()
    end

    if W.Weather ~= "None" and cam then
        ensureWeather(W.Weather, W.WeatherIntensity or 0.6, cam)
    elseif weatherPart then
        clearWeather()
    end

    if W.TimeEnabled then
        if worldOrig.time == nil then worldOrig.time = worldOrig.skyTime or Lighting.ClockTime end
        if abs(Lighting.ClockTime - W.Time) > 0.005 then Lighting.ClockTime = W.Time end
    elseif fbOn and not hasSkyPreset then
        if worldOrig.time == nil then worldOrig.time = worldOrig.skyTime or Lighting.ClockTime end
        if abs(Lighting.ClockTime - 14) > 0.05 then Lighting.ClockTime = 14 end
    elseif worldOrig.time ~= nil then
        Lighting.ClockTime = worldOrig.time
        worldOrig.time = nil
    end

    if cam then
        local kick = 0
        if W.SpeedFOV then
            local root = getRootPart(LP and LP.Character)
            local targetKick = 0
            if isPartValid(root) then
                local vel = root.AssemblyLinearVelocity or root.Velocity
                local spd = vel.Magnitude
                if spd > 14 then
                    targetKick = clamp((spd - 14) * 0.38 * (W.SpeedFOVSens or 1), 0, W.SpeedFOVMax or 15)
                end
            end
            speedFovSmooth = speedFovSmooth + (targetKick - speedFovSmooth) * clamp((dt or 0.016) * 8, 0, 1)
            kick = speedFovSmooth
        else
            speedFovSmooth = 0
        end

        if W.FOVEnabled then
            if worldOrig.fov == nil then worldOrig.fov = cam.FieldOfView - appliedSpeedKick end
            wasFovEnabled = true
            local curFov = cam.FieldOfView
            local applied = worldOrig.appliedFOV
            local gameZooming = applied ~= nil and (curFov < applied - 2) and (curFov < (worldOrig.fov or 70) - 2)
            if not gameZooming then
                local target = clamp(W.FOV + kick, 40, 120)
                if curFov ~= target then cam.FieldOfView = target end
                worldOrig.appliedFOV = target
                appliedSpeedKick = kick
            end
        elseif W.SpeedFOV and kick > 0.05 then
            local curFov = cam.FieldOfView
            local applied = worldOrig.appliedFOV
            local baseEst = worldOrig.fov or (applied and (applied - appliedSpeedKick)) or 70
            local gameZooming = applied ~= nil and (curFov < applied - 2) and (curFov < baseEst - 2)
            if not gameZooming then
                local baseFov
                if wasFovEnabled and worldOrig.fov ~= nil then
                    baseFov = worldOrig.fov
                    wasFovEnabled = false
                elseif applied ~= nil and math.abs(curFov - applied) < 1.5 then
                    baseFov = curFov - appliedSpeedKick
                else
                    baseFov = curFov
                    worldOrig.fov = curFov
                end
                local target = clamp(baseFov + kick, 40, 120)
                if curFov ~= target then cam.FieldOfView = target end
                worldOrig.appliedFOV = target
                appliedSpeedKick = kick
            end
        elseif worldOrig.fov ~= nil or appliedSpeedKick > 0 then
            if wasFovEnabled and worldOrig.fov ~= nil then
                cam.FieldOfView = worldOrig.fov
            elseif appliedSpeedKick > 0 and worldOrig.appliedFOV ~= nil and math.abs(cam.FieldOfView - worldOrig.appliedFOV) < 1.5 then
                cam.FieldOfView = clamp(cam.FieldOfView - appliedSpeedKick, 40, 120)
            elseif worldOrig.fov ~= nil and not W.SpeedFOV then
                cam.FieldOfView = worldOrig.fov
            end
            wasFovEnabled = false
            worldOrig.fov = nil
            worldOrig.appliedFOV = nil
            appliedSpeedKick = 0
        else
            wasFovEnabled = false
        end
    end

    if W.NoFog then
        if worldOrig.fogEnd == nil then
            worldOrig.fogEnd = Lighting.FogEnd
            lastAtmScan = 0
        end
        if worldOrig.fogStart == nil then worldOrig.fogStart = Lighting.FogStart end
        if Lighting.FogStart ~= 1e5 then Lighting.FogStart = 1e5 end
        if Lighting.FogEnd ~= 1e6 then Lighting.FogEnd = 1e6 end
        local now = clock()
        if now - lastAtmScan >= 0.5 then
            lastAtmScan = now
            for _, child in ipairs(Lighting:GetChildren()) do
                if child:IsA("Atmosphere") and child ~= customAtm and child ~= worldOrig.skyAtmRef and worldOrig.atm[child] == nil then
                    worldOrig.atm[child] = { d = child.Density, h = child.Haze, g = child.Glare }
                end
            end
        end
        for atm in pairs(worldOrig.atm) do
            if atm and atm.Parent and atm ~= customAtm and atm ~= worldOrig.skyAtmRef then
                if atm.Density ~= 0 then atm.Density = 0 end
                if atm.Haze ~= 0 then atm.Haze = 0 end
                if atm.Glare ~= 0 then atm.Glare = 0 end
            else
                worldOrig.atm[atm] = nil
            end
        end
    elseif worldOrig.fogEnd ~= nil then
        Lighting.FogEnd = worldOrig.fogEnd
        Lighting.FogStart = worldOrig.fogStart
        worldOrig.fogEnd, worldOrig.fogStart = nil, nil
        for atm, orig in pairs(worldOrig.atm) do
            if atm and atm.Parent then
                atm.Density, atm.Haze, atm.Glare = orig.d, orig.h, orig.g
            end
        end
        table.clear(worldOrig.atm)
    end

    if W.AmbientEnabled or fbOn then
        if worldOrig.ambient == nil then worldOrig.ambient = Lighting.Ambient end
        if worldOrig.outdoor == nil then worldOrig.outdoor = Lighting.OutdoorAmbient end
        local ambCol, outCol
        if W.AmbientEnabled then
            ambCol, outCol = W.Ambient, W.OutdoorAmbient
        else
            local c = clamp(floor(175 + (fbLvl - 1.0) * 26 + 0.5), 175, 255)
            ambCol = rgb(c, c, c)
            outCol = ambCol
        end
        if Lighting.Ambient ~= ambCol then Lighting.Ambient = ambCol end
        if Lighting.OutdoorAmbient ~= outCol then Lighting.OutdoorAmbient = outCol end
    elseif worldOrig.ambient ~= nil then
        Lighting.Ambient = worldOrig.ambient
        Lighting.OutdoorAmbient = worldOrig.outdoor
        worldOrig.ambient, worldOrig.outdoor = nil, nil
    end

    if W.NoEffects then
        local nowFx = clock()
        if nowFx - lastFxScan >= 0.5 then
            lastFxScan = nowFx
            local function scanFxContainer(container)
                if not container then return end
                for _, child in ipairs(container:GetChildren()) do
                    if child ~= gradeFx and child ~= bloomFx and child ~= shaderBloomFx and child ~= sunRaysFx then
                        if child:IsA("BlurEffect") or child:IsA("DepthOfFieldEffect") or child:IsA("SunRaysEffect")
                            or child:IsA("BloomEffect") or child:IsA("ColorCorrectionEffect") then
                            if worldOrig.postFx[child] == nil then
                                worldOrig.postFx[child] = child.Enabled
                            end
                        end
                    end
                end
            end
            scanFxContainer(Lighting)
            scanFxContainer(cam)
        end
        for fx in pairs(worldOrig.postFx) do
            if fx and fx.Parent then
                if fx.Enabled then fx.Enabled = false end
            else
                worldOrig.postFx[fx] = nil
            end
        end
    elseif next(worldOrig.postFx) ~= nil then
        for fx, wasOn in pairs(worldOrig.postFx) do
            if fx and fx.Parent then
                pcall(function() fx.Enabled = wasOn end)
            end
        end
        table.clear(worldOrig.postFx)
        lastFxScan = 0
    end

    if W.Grading then
        if not gradeFx or not gradeFx.Parent then
            gradeFx = Instance.new("ColorCorrectionEffect")
            gradeFx.Name = HttpSvc:GenerateGUID(false)
            gradeFx.Parent = Lighting
        end
        if not gradeFx.Enabled then gradeFx.Enabled = true end
        if gradeFx.Saturation ~= W.Saturation then gradeFx.Saturation = W.Saturation end
        if gradeFx.Contrast ~= W.Contrast then gradeFx.Contrast = W.Contrast end
        if gradeFx.TintColor ~= W.Tint then gradeFx.TintColor = W.Tint end
    elseif gradeFx and gradeFx.Enabled then
        gradeFx.Enabled = false
    end

    if W.BloomEnabled and not W.NoEffects then
        if not bloomFx or not bloomFx.Parent then
            bloomFx = Instance.new("BloomEffect")
            bloomFx.Name = HttpSvc:GenerateGUID(false)
            bloomFx.Parent = Lighting
        end
        if not bloomFx.Enabled then bloomFx.Enabled = true end
        if bloomFx.Intensity ~= W.BloomIntensity then bloomFx.Intensity = W.BloomIntensity end
        if bloomFx.Size ~= W.BloomSize then bloomFx.Size = W.BloomSize end
        if bloomFx.Threshold ~= W.BloomThreshold then bloomFx.Threshold = W.BloomThreshold end
    elseif bloomFx and bloomFx.Enabled then
        bloomFx.Enabled = false
    end

    updateShaders(W, cam)
end

local function restore()
    pcall(function()
        if worldOrig.time ~= nil then Lighting.ClockTime = worldOrig.time end
        if worldOrig.brightness ~= nil then Lighting.Brightness = worldOrig.brightness end
        if worldOrig.exposure ~= nil then Lighting.ExposureCompensation = worldOrig.exposure end
        if worldOrig.shiftTop ~= nil then Lighting.ColorShift_Top = worldOrig.shiftTop end
        if worldOrig.globalShadows ~= nil then Lighting.GlobalShadows = worldOrig.globalShadows end
        local cam = workspace.CurrentCamera
        if cam then
            if wasFovEnabled and worldOrig.fov ~= nil then
                cam.FieldOfView = worldOrig.fov
            elseif appliedSpeedKick > 0 and worldOrig.appliedFOV ~= nil and math.abs(cam.FieldOfView - worldOrig.appliedFOV) < 1.5 then
                cam.FieldOfView = clamp(cam.FieldOfView - appliedSpeedKick, 40, 120)
            elseif worldOrig.fov ~= nil then
                cam.FieldOfView = worldOrig.fov
            end
        end
        if worldOrig.fogEnd ~= nil then Lighting.FogEnd = worldOrig.fogEnd end
        if worldOrig.fogStart ~= nil then Lighting.FogStart = worldOrig.fogStart end
        if worldOrig.ambient ~= nil then Lighting.Ambient = worldOrig.ambient end
        if worldOrig.outdoor ~= nil then Lighting.OutdoorAmbient = worldOrig.outdoor end
        for atm, orig in pairs(worldOrig.atm) do
            if atm and atm.Parent then
                atm.Density, atm.Haze, atm.Glare = orig.d, orig.h, orig.g
            end
        end
        for fx, wasOn in pairs(worldOrig.postFx) do
            if fx and fx.Parent then
                fx.Enabled = wasOn
            end
        end
    end)
    restoreShaders()
    restoreSky()
    clearWeather()
    restoreFPSBoost()
    worldOrig = { atm = {}, postFx = {} }
    wasFovEnabled, lastAtmScan, lastFxScan = false, 0, 0
    speedFovSmooth, appliedSpeedKick = 0, 0
    if gradeFx then safeDestroy(gradeFx) gradeFx = nil end
    if bloomFx then safeDestroy(bloomFx) bloomFx = nil end
    if sunRaysFx then safeDestroy(sunRaysFx) sunRaysFx = nil end
    if shaderBloomFx then safeDestroy(shaderBloomFx) shaderBloomFx = nil end
end

local function rejoinServer()
    local TeleportSvc = game:GetService("TeleportService")
    local ok = pcall(function()
        if game.JobId and game.JobId ~= "" then
            TeleportSvc:TeleportToPlaceInstance(game.PlaceId, game.JobId, LP)
        else
            TeleportSvc:Teleport(game.PlaceId, LP)
        end
    end)
    if not ok then
        pcall(function() Library:Notify({ Title = "Сервер", Description = "Не удалось переподключиться", Time = 2.5 }) end)
    end
end

local function hopServer()
    task.spawn(function()
        local TeleportSvc = game:GetService("TeleportService")
        local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?sortOrder=Asc&limit=100"
        local body = nil
        local g = getgenv_()
        local reqFn = request or http_request or (syn and syn.request) or (http and http.request) or (g and (g.request or g.http_request))
        if type(reqFn) == "function" then
            local okR, res = pcall(reqFn, { Url = url, Method = "GET" })
            if okR and type(res) == "table" and type(res.Body) == "string" then
                body = res.Body
            end
        end
        if not body then
            local okG, resG = pcall(function() return game:HttpGet(url) end)
            if okG and type(resG) == "string" then body = resG end
        end
        if not body then
            pcall(function() Library:Notify({ Title = "Server Hop", Description = "Не удалось получить список серверов", Time = 3 }) end)
            return
        end
        local okD, data = pcall(function() return HttpSvc:JSONDecode(body) end)
        if not okD or type(data) ~= "table" or type(data.data) ~= "table" then
            pcall(function() Library:Notify({ Title = "Server Hop", Description = "Некорректный ответ API серверов", Time = 3 }) end)
            return
        end
        local cands = {}
        for _, srv in ipairs(data.data) do
            if type(srv) == "table" and type(srv.id) == "string" and srv.id ~= game.JobId
                and type(srv.playing) == "number" and type(srv.maxPlayers) == "number" and srv.playing < srv.maxPlayers then
                cands[#cands + 1] = srv.id
            end
        end
        if #cands == 0 then
            pcall(function() Library:Notify({ Title = "Server Hop", Description = "Свободных серверов не найдено", Time = 3 }) end)
            return
        end
        local picked = cands[math.random(1, #cands)]
        pcall(function() Library:Notify({ Title = "Server Hop", Description = "Переход на другой сервер...", Time = 2 }) end)
        pcall(function() TeleportSvc:TeleportToPlaceInstance(game.PlaceId, picked, LP) end)
    end)
end

local function copyJobId()
    local jid = tostring(game.JobId or "")
    local clip = setclipboard or toclipboard or (getgenv_() and (getgenv_().setclipboard or getgenv_().toclipboard))
    if type(clip) == "function" and jid ~= "" then
        pcall(clip, jid)
        pcall(function() Library:Notify({ Title = "Сервер", Description = "JobId скопирован: " .. jid:sub(1, 12) .. "...", Time = 2.5 }) end)
    else
        pcall(function() Library:Notify({ Title = "Сервер", Description = "JobId: " .. jid, Time = 4 }) end)
    end
end

return {
    update = update,
    restore = restore,
    rejoinServer = rejoinServer,
    hopServer = hopServer,
    copyJobId = copyJobId,
}
end)()

