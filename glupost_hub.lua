local getgenv_ = getgenv or function() return shared end
local gethui_ = gethui

if getgenv_()._GlupostUnload then pcall(getgenv_()._GlupostUnload) end
if getgenv_()._GlupostScreenGui then
    pcall(function() getgenv_()._GlupostScreenGui:Destroy() end)
    getgenv_()._GlupostScreenGui = nil
end
getgenv_()._GlupostHubActive = false

local hasDrawing = (function()
    local ok, f = pcall(function() return Drawing and Drawing.new end)
    if not (ok and type(f) == "function") then return false end
    local ok2 = pcall(function() local t = Drawing.new("Circle") t:Remove() end)
    return ok2
end)()
if not hasDrawing then
    warn("[glupost] нет рабочего Drawing API")
    return
end

local hasTriangle = (function()
    local ok = pcall(function()
        local t = Drawing.new("Triangle")
        t.PointA = Vector2.new(0, 0)
        t.PointB = Vector2.new(1, 0)
        t.PointC = Vector2.new(0, 1)
        t:Remove()
    end)
    return ok
end)()

getgenv_()._GlupostHubActive = true

local VERSION = "v20.2.0"

local Players      = game:GetService("Players")
local RunService   = game:GetService("RunService")
local UIS          = game:GetService("UserInputService")
local HttpSvc      = game:GetService("HttpService")
local Lighting     = game:GetService("Lighting")
local SoundService = game:GetService("SoundService")
local Debris       = game:GetService("Debris")
local StatsSvc     = game:GetService("Stats")

local LP = Players.LocalPlayer

local v2, v3, cfNew, cfAng, rgb, hsv, clock = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB, Color3.fromHSV, os.clock
local floor, sin, cos, abs, min, max, sqrt = math.floor, math.sin, math.cos, math.abs, math.min, math.max, math.sqrt
local tclear, tinsert, tremove = table.clear, table.insert, table.remove

local C = {
    VIS_INTERVAL      = 0.2,
    VALIDATE_INTERVAL = 1 / 30,
    TEXT_INTERVAL     = 0.05,
    POOL_STAT         = 0.5,
    WATERMARK_TICK    = 0.25,
    MAX_CHAMS         = 28,
    HAT_SEGMENTS      = 16,
    RING_SEGMENTS     = 24,
    STEP_SEGMENTS     = 16,
    MAX_JUMP_RINGS    = 6,
    MAX_DMG_POPUPS    = 24,
}

local BLACK      = Color3.new(0, 0, 0)
local WHITE      = Color3.new(1, 1, 1)
local GRAY       = Color3.fromRGB(205, 205, 205)
local TOOL_COLOR = Color3.fromRGB(150, 200, 255)
local HP_RED     = Color3.fromRGB(255, 65, 75)
local HP_GREEN   = Color3.fromRGB(70, 255, 130)

local FONTS = { UI = 0, System = 1, Plex = 2, Monospace = 3 }

local SOUND_PRESETS = {
    ["Ping (Classic)"] = "rbxassetid://12221990",
    ["Notification"]   = "rbxassetid://4590657391",
    ["UI Beep"]        = "rbxassetid://12221967",
    ["Bass Thump"]     = "rbxassetid://12221831",
    ["Snap"]           = "rbxassetid://12222140",
    ["Hit"]            = "rbxassetid://12222046",
}

local WORLD_PRESETS = {
    ["Clean Night"] = {
        TimeEnabled = true, Time = 23.5, Brightness = 1.55, Exposure = 0.08,
        ColorShiftTop = Color3.fromRGB(45, 65, 115),
        Grading = true, Saturation = 0.08, Contrast = 0.14, Tint = Color3.fromRGB(214, 228, 255),
        AmbientEnabled = true, Ambient = Color3.fromRGB(80, 92, 125), OutdoorAmbient = Color3.fromRGB(100, 116, 152),
        BloomEnabled = true, BloomIntensity = 0.35, BloomSize = 16, BloomThreshold = 1.1,
    },
    ["Cyberpunk"] = {
        TimeEnabled = true, Time = 21.2, Brightness = 1.65, Exposure = 0.12,
        ColorShiftTop = Color3.fromRGB(165, 60, 230),
        Grading = true, Saturation = 0.30, Contrast = 0.20, Tint = Color3.fromRGB(224, 202, 255),
        AmbientEnabled = true, Ambient = Color3.fromRGB(98, 60, 140), OutdoorAmbient = Color3.fromRGB(72, 122, 165),
        BloomEnabled = true, BloomIntensity = 0.48, BloomSize = 18, BloomThreshold = 0.98,
    },
    ["Cold Frost"] = {
        TimeEnabled = true, Time = 10.5, Brightness = 2.0, Exposure = 0.02,
        ColorShiftTop = Color3.fromRGB(170, 215, 255),
        Grading = true, Saturation = -0.12, Contrast = 0.12, Tint = Color3.fromRGB(210, 235, 255),
        AmbientEnabled = true, Ambient = Color3.fromRGB(118, 138, 165), OutdoorAmbient = Color3.fromRGB(148, 174, 200),
        BloomEnabled = true, BloomIntensity = 0.28, BloomSize = 15, BloomThreshold = 1.15,
    },
    ["Warm Sunset"] = {
        TimeEnabled = true, Time = 18.2, Brightness = 1.85, Exposure = 0.08,
        ColorShiftTop = Color3.fromRGB(255, 150, 90),
        Grading = true, Saturation = 0.24, Contrast = 0.15, Tint = Color3.fromRGB(255, 222, 195),
        AmbientEnabled = true, Ambient = Color3.fromRGB(132, 94, 84), OutdoorAmbient = Color3.fromRGB(178, 124, 98),
        BloomEnabled = true, BloomIntensity = 0.38, BloomSize = 18, BloomThreshold = 1.05,
    },
    ["Blood Moon"] = {
        TimeEnabled = true, Time = 23.0, Brightness = 1.35, Exposure = 0.0,
        ColorShiftTop = Color3.fromRGB(195, 42, 62),
        Grading = true, Saturation = 0.22, Contrast = 0.18, Tint = Color3.fromRGB(255, 182, 188),
        AmbientEnabled = true, Ambient = Color3.fromRGB(102, 36, 46), OutdoorAmbient = Color3.fromRGB(132, 50, 62),
        BloomEnabled = true, BloomIntensity = 0.45, BloomSize = 18, BloomThreshold = 1.0,
    },
    ["Emerald Matrix"] = {
        TimeEnabled = true, Time = 23.8, Brightness = 1.45, Exposure = 0.05,
        ColorShiftTop = Color3.fromRGB(30, 170, 95),
        Grading = true, Saturation = 0.26, Contrast = 0.22, Tint = Color3.fromRGB(185, 255, 210),
        AmbientEnabled = true, Ambient = Color3.fromRGB(35, 90, 58), OutdoorAmbient = Color3.fromRGB(45, 118, 78),
        BloomEnabled = true, BloomIntensity = 0.42, BloomSize = 16, BloomThreshold = 1.02,
    },
    ["Solar Gold"] = {
        TimeEnabled = true, Time = 17.4, Brightness = 2.05, Exposure = 0.14,
        ColorShiftTop = Color3.fromRGB(255, 205, 95),
        Grading = true, Saturation = 0.28, Contrast = 0.14, Tint = Color3.fromRGB(255, 240, 196),
        AmbientEnabled = true, Ambient = Color3.fromRGB(150, 118, 65), OutdoorAmbient = Color3.fromRGB(195, 155, 88),
        BloomEnabled = true, BloomIntensity = 0.46, BloomSize = 20, BloomThreshold = 1.0,
    },
    ["Tokyo Neon"] = {
        TimeEnabled = true, Time = 22.0, Brightness = 1.5, Exposure = 0.10,
        ColorShiftTop = Color3.fromRGB(0, 195, 255),
        Grading = true, Saturation = 0.34, Contrast = 0.22, Tint = Color3.fromRGB(202, 234, 255),
        AmbientEnabled = true, Ambient = Color3.fromRGB(48, 62, 118), OutdoorAmbient = Color3.fromRGB(115, 58, 155),
        BloomEnabled = true, BloomIntensity = 0.56, BloomSize = 20, BloomThreshold = 0.94,
    },
    ["Sakura Dusk"] = {
        TimeEnabled = true, Time = 17.8, Brightness = 1.92, Exposure = 0.10,
        ColorShiftTop = Color3.fromRGB(255, 145, 205),
        Grading = true, Saturation = 0.24, Contrast = 0.12, Tint = Color3.fromRGB(255, 224, 240),
        AmbientEnabled = true, Ambient = Color3.fromRGB(135, 92, 128), OutdoorAmbient = Color3.fromRGB(185, 128, 168),
        BloomEnabled = true, BloomIntensity = 0.44, BloomSize = 20, BloomThreshold = 1.02,
    },
    ["Crimson Void"] = {
        TimeEnabled = true, Time = 0.2, Brightness = 1.25, Exposure = -0.02,
        ColorShiftTop = Color3.fromRGB(190, 25, 55),
        Grading = true, Saturation = 0.28, Contrast = 0.24, Tint = Color3.fromRGB(255, 175, 190),
        AmbientEnabled = true, Ambient = Color3.fromRGB(75, 22, 34), OutdoorAmbient = Color3.fromRGB(110, 32, 48),
        BloomEnabled = true, BloomIntensity = 0.52, BloomSize = 20, BloomThreshold = 0.96,
    },
    ["Golden Dawn"] = {
        TimeEnabled = true, Time = 6.4, Brightness = 1.98, Exposure = 0.12,
        ColorShiftTop = Color3.fromRGB(255, 195, 110),
        Grading = true, Saturation = 0.24, Contrast = 0.12, Tint = Color3.fromRGB(255, 236, 205),
        AmbientEnabled = true, Ambient = Color3.fromRGB(142, 112, 82), OutdoorAmbient = Color3.fromRGB(188, 146, 102),
        BloomEnabled = true, BloomIntensity = 0.42, BloomSize = 18, BloomThreshold = 1.02,
    },
    ["Midnight Mist"] = {
        TimeEnabled = true, Time = 2.0, Brightness = 1.40, Exposure = 0.04,
        ColorShiftTop = Color3.fromRGB(75, 110, 210),
        Grading = true, Saturation = 0.14, Contrast = 0.18, Tint = Color3.fromRGB(198, 218, 255),
        AmbientEnabled = true, Ambient = Color3.fromRGB(58, 72, 115), OutdoorAmbient = Color3.fromRGB(82, 102, 150),
        BloomEnabled = true, BloomIntensity = 0.44, BloomSize = 22, BloomThreshold = 1.02,
    },
}

local function isPartValid(p)
    return p ~= nil and typeof(p) == "Instance" and p:IsA("BasePart") and p.Parent ~= nil
end

local function safeDestroy(o)
    if not o then return end
    pcall(function()
        local t = typeof(o)
        if t == "Instance" then o:Destroy()
        elseif t == "RBXScriptConnection" then if o.Connected then o:Disconnect() end
        elseif t == "RBXScriptSignal" then o:Disconnect()
        else
            if o.Remove then o:Remove()
            elseif o.Destroy then o:Destroy()
            elseif o.Visible ~= nil then o.Visible = false end
        end
    end)
end

local function clamp(v, a, b) return math.clamp(v, a, b) end

local function healthColor(p) return HP_RED:Lerp(HP_GREEN, clamp(p, 0, 1)) end

local function healthText(fmt, hp, max)
    hp, max = math.floor(hp), math.max(math.floor(max), 1)
    if fmt == "Fraction" then return string.format("%d/%d", hp, max)
    elseif fmt == "Percent" then return string.format("%d%%", math.floor(hp / max * 100))
    elseif fmt == "Both" then return string.format("%d/%d (%d%%)", hp, max, math.floor(hp / max * 100)) end
    return string.format("HP %d", hp)
end

local function utf8Trunc(str, maxChars)
    str = tostring(str or "")
    if maxChars <= 0 or str == "" then return "" end
    local ok, len = pcall(utf8.len, str)
    if ok and len then
        if len <= maxChars then return str end
        local off = utf8.offset(str, maxChars + 1)
        return off and string.sub(str, 1, off - 1) or str
    end
    if #str <= maxChars then return str end
    return string.sub(str, 1, maxChars)
end

local HAS_RCF = pcall(function()
    local p = Instance.new("Part")
    local _ = p:GetRenderCFrame()
    p:Destroy()
end)
local useRCF = false
local function partCF(p)
    if useRCF then return p:GetRenderCFrame() end
    return p.CFrame
end
local function partPos(p)
    if useRCF then return p:GetRenderCFrame().Position end
    return p.Position
end

local Module = (function()
    local function findRigInFolder(folder, plrName)
        if not folder then return nil end
        local direct = folder:FindFirstChild(plrName)
        if direct and direct:IsA("Model") then return direct end
        for _, sub in ipairs(folder:GetChildren()) do
            if sub:IsA("Folder") or sub:IsA("Model") then
                local m = sub:FindFirstChild(plrName)
                if m and m:IsA("Model") then return m end
            end
        end
        return nil
    end
    local function charInWorkspacePlayers(plr)
        return findRigInFolder(workspace:FindFirstChild("Players"), plr.Name)
            or findRigInFolder(workspace:FindFirstChild("Characters"), plr.Name)
    end
    local builtin = {
        [2950983942] = { CustomCharacter = charInWorkspacePlayers },
        [4691401390] = { CustomCharacter = charInWorkspacePlayers },
        [292439477]  = { CustomCharacter = charInWorkspacePlayers, NoHumanoid = true },
        [299659045]  = { CustomCharacter = charInWorkspacePlayers, NoHumanoid = true },
        [113491250]  = { CustomCharacter = charInWorkspacePlayers, NoHumanoid = true },
    }
    local function pickMod(t) return t and (t[game.PlaceId] or t[game.GameId]) end
    local m = pickMod(getgenv_().GlupostModules) or pickMod(builtin) or {}
    m._findRigInFolder = findRigInFolder
    return m
end)()

local function getRootPart(char)
    if not char then return nil end
    if Module.RootPartName then
        local p = char:FindFirstChild(Module.RootPartName)
        if p and p:IsA("BasePart") then return p end
    end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    if hrp and hrp:IsA("BasePart") then return hrp end
    local pp = char.PrimaryPart
    if pp and pp:IsA("BasePart") then return pp end
    for _, name in ipairs({ "Torso", "UpperTorso", "LowerTorso", "Root", "Chest", "Head" }) do
        local p = char:FindFirstChild(name)
        if p and p:IsA("BasePart") then return p end
    end
    local body = char:FindFirstChild("Body")
    if body and body:IsA("Model") then
        local bp = body.PrimaryPart or body:FindFirstChild("Chest") or body:FindFirstChild("Head")
        if bp and bp:IsA("BasePart") then return bp end
    end
    return nil
end

local Profile = {
    ESP = {
        Enabled = false, BoxType = "Corner", BoxThickness = 1,
        MinDistance = 0, MaxDistance = 25000, UnlimitedDistance = false,
        HideTeammates = true, VisibleCheck = false,
        PriorityTarget = false, PriorityMarker = true, ShowThreatScore = false,
        BoxFit = "Fixed", SmartVisCheck = true, SmoothCF = true,
        AdaptiveLOD = true, SyncWithESP = true,
        Outline = true, BoxGlow = true, BoxFill = false, FillOpacity = 0.10,
        HealthBar = true, HealthTrail = false, HeadDot = false,
        LookLine = false, LookRaycast = true, LookLength = 5,
        Rainbow = false, DistanceFade = false,
        TeamColors = false, HeadDotFilled = true,
        ShowName = true, NamePlate = true, ShowHealth = true, ShowDistance = true, ShowTool = true,
        DamageNumbers = false,
        TextSize = 13, FontName = "Plex",
        TextOutline = true, NameYOffset = 0, HealthFormat = "HP", HideDefaultTags = false,
        Skeleton = false, SkeletonThickness = 1, SkeletonOutline = true, SkeletonJoints = true,
        ShowTracer = false, TracerThickness = 1, TracerOrigin = "Bottom",
        TracerOutline = true, TracerFade = true,
        OffscreenArrows = false, ArrowSize = 15,
        Chams = false, ChamsTransparency = 0.45, ChamsOutlineTransparency = 0,
        Colors = {
            Enemy = Color3.fromRGB(255, 78, 98), Ally = Color3.fromRGB(78, 232, 165),
            Priority = Color3.fromRGB(255, 204, 70), Visible = Color3.fromRGB(78, 240, 168),
            Occluded = Color3.fromRGB(255, 140, 75), Skeleton = Color3.fromRGB(230, 238, 255),
            Tracer = Color3.fromRGB(165, 205, 255), Arrow = Color3.fromRGB(255, 195, 75),
            Look = Color3.fromRGB(145, 215, 255), LookAlert = Color3.fromRGB(255, 60, 90),
            Damage = Color3.fromRGB(255, 105, 115),
            ChamsVis = Color3.fromRGB(75, 240, 165), ChamsOcc = Color3.fromRGB(255, 75, 105),
        },
    },
    Aimbot = {
        Enabled = false,
        AimMode = "Авто (Auto)",
        KeyMode = "Зажатие (Hold)",
        FOV = 200,
        TargetPart = "Head",
        MaxDistance = 1200,
        TeamCheck = true,
        WallCheck = true,
        SilentAim = false,
        SilentKeyMode = "Всегда (Always)",
        SilentFOV = 180,
        SilentShowFOV = true,
        SilentFOVColor = Color3.fromRGB(105, 235, 255),
        SilentTargetPart = "Как в Аимботе",
        SilentTeamCheck = true,
        SilentWallCheck = true,
        SilentMethod = "Авто (Все)",
        SilentHitChance = 100,
        SilentAlways = true,
        SilentAutoFire = false,
        SilentFireRate = 0.10,
        AutoFire = false,
        FireRate = 0.10,

        Smoothness = 0.35,
        MaxSpeed = 0.70,
        JitterX = 0.15,
        JitterY = 0.15,
        JitterFreq = 10,
        CurveDrift = 0.25,
        DelayMs = 40,
        MicroPause = 0.20,
        Deadzone = 0.05,
        Prefire = 0.0,
        PredictMode = "Авто (Auto)",
        AutoPredictScale = 1.00,
        ManualPredict = 0.125,
        PredictYMult = 1.00,
        PredictDistScale = 0.25,
        BulletSpeed = 0,
        PredictGravity = 0.00,
        PredictResolver = true,
        ShowPredictDot = true,
        Overshoot = 0.08,

        ErrorChance = 0.0,
        ErrorMagnitude = 2.0,
        LagSpike = false,
        LagDuration = 0.20,

        ShowFOV = true,
        FOVColor = Color3.fromRGB(242, 66, 94),
        ShowTarget = true,
        TargetColor = Color3.fromRGB(255, 80, 80),
        DrawTracer = false,
        TracerColor = Color3.fromRGB(255, 255, 255),

        AutoFPLock = false,
        HideCursor = false,
        CursorLock = false,
        MouseSens = 1.00,
    },
    Radar = {
        Enabled = false, Size = 148, Range = 180, Position = "BottomLeft",
        PosX = -1, PosY = -1,
        Opacity = 0.72, DotSize = 3, ShowLookDir = true, Sweep = true,
    },
    Crosshair = {
        Enabled = false, Style = "Classic", Size = 6, Gap = 3, Thickness = 1,
        Dot = true, Outline = true, Rainbow = false, Dynamic = false, Spin = false,
        Color = Color3.fromRGB(235, 245, 255),
    },
    Hitmarker = {
        Enabled = false, Style = "Cross", Size = 8, Thickness = 2, Duration = 0.24, KillEffect = false,
        Color = Color3.fromRGB(240, 248, 255), KillColor = Color3.fromRGB(255, 70, 95),
    },
    Overlay = {
        Watermark = false,
        Keybinds = false,
        KeybindsX = -1, KeybindsY = -1,
        TargetHUD = false,
        TargetHUDPos = "BottomCenter",
        TargetHUDX = -1, TargetHUDY = -1,
        DragHUD = false,
        Speedometer = false,
        SpeedometerMax = 65,
        SpeedLines = false,
        SpeedLinesMinSpeed = 20,
        SpeedLinesOpacity = 0.65,
        SpeedLinesRainbow = false,
        SpeedLinesColor = Color3.fromRGB(165, 235, 255),
        Accent = Color3.fromRGB(242, 66, 94),
    },
    World = {
        Preset = "None",
        SkyPreset = "Auto",
        SkyClouds = true,
        Weather = "None",
        WeatherIntensity = 0.6,
        Shaders = false,
        ShaderMode = "RTX Gloss",
        ShaderIntensity = 0.72,
        ShaderSurfaces = true,
        ShaderSunRays = true,
        TimeEnabled = false, Time = 14,
        FOVEnabled = false, FOV = 90,
        SpeedFOV = false, SpeedFOVMax = 15, SpeedFOVSens = 1.0,
        NoFog = false,
        Fullbright = false, FullbrightLevel = 2.0,
        NoShadows = false,
        NoEffects = false,
        ExposureEnabled = false, Exposure = 0.30,
        AmbientEnabled = false,
        Ambient = Color3.fromRGB(100, 110, 135),
        OutdoorAmbient = Color3.fromRGB(130, 140, 165),
        Grading = false, Saturation = 0.2, Contrast = 0.1,
        Tint = Color3.fromRGB(255, 255, 255),
        BloomEnabled = false, BloomIntensity = 0.4, BloomSize = 18, BloomThreshold = 1.0,
    },
    Objects = {
        Enabled = false, Filter = "", MaxCount = 35, MaxDistance = 1200, UnlimitedDistance = false,
        Interval = 2, ShowDistance = true, ShowTracer = false,
        Color = Color3.fromRGB(85, 235, 255),
    },
    SelfChams = {
        Enabled = false, Style = "Liquid Glass", FillTransparency = 0.58,
        OutlineTransparency = 0.22, Reflectance = 0.35, AnimationSpeed = 0.9,
        IncludeTools = true, IncludeViewmodel = false,
        FillColor = Color3.fromRGB(135, 218, 255),
        OutlineColor = Color3.fromRGB(235, 250, 255),
    },
    Vignette = {
        LowHP = false, LowHPThreshold = 35,
        KillFlash = false, Intensity = 0.78,
        LowHPColor = Color3.fromRGB(255, 50, 75),
        KillColor = Color3.fromRGB(95, 225, 255),
    },
    ThirdPerson = {
        Enabled = false, Distance = 9, OffsetX = 1.5, OffsetY = 0.4,
        ShowBody = true, ForceCamera = false, ScrollZoom = true,
    },
    ChinaHat = {
        Enabled = false, Shape = "Halo", Style = "Aurora", Size = 1.45, Height = 0.55,
        Opacity = 0.62, HideFirstPerson = true, Color = Color3.fromRGB(115, 205, 255),
    },
    JumpRings = {
        Enabled = false, Shape = "Ring", Style = "Aurora", MaxRadius = 5.2, Lifetime = 0.7, Sparks = true,
        Color = Color3.fromRGB(95, 225, 255),
    },
    FootstepRings = {
        Enabled = false, Style = "Pulse", MaxDistance = 110, MaxRings = 10,
        MaxRadius = 3.4, Lifetime = 0.58, HideTeammates = true,
        Color = Color3.fromRGB(255, 110, 85),
    },
    Proximity = {
        Enabled = false, Distance = 90, SoundPreset = "Ping (Classic)",
        SoundId = "rbxassetid://12221990",
        Volume = 0.7, Cooldown = 2.0, Direction = "Any Direction",
        SpatialSound = true, IgnoreTeammates = true,
    },
    LookingAlert = {
        Enabled = false, MaxDistance = 300, Angle = 14, Radius = 76, RequireLoS = true,
        HideTeammates = true, Color = Color3.fromRGB(255, 70, 95),
    },
    PlayerAura = {
        Enabled = false, Shape = "Orbitals", Style = "Aurora", Size = 2.6, Transparency = 0.72,
        Particles = true, GlowLight = false, Color = Color3.fromRGB(95, 225, 255),
    },
    ParticleTrail = {
        Enabled = false, Mode = "Orbit", Pattern = "Smooth", Style = "Aurora",
        Lifetime = 0.48, Width = 0.14, Speed = 1.0, Sparks = false,
        Color = Color3.fromRGB(95, 225, 255),
    },
    Afterimage = {
        Enabled = false, Style = "Sandevistan", Material = "Neon",
        TriggerMode = "Moving", FadeMode = "Static", SolidGlow = true,
        ConnectArc = false,
        Interval = 0.04, Lifetime = 0.48, Transparency = 0.38,
        MinSpeed = 4, MaxCopies = 14, IncludeAccessories = true,
        Color = Color3.fromRGB(35, 255, 185),
    },
    Satellites = {
        Enabled = false, Count = 3, Shape = "Star", Style = "Aurora",
        Radius = 3.2, Height = 0.8, Speed = 1.4, Size = 0.45, Trail = false,
        Color = Color3.fromRGB(95, 225, 255),
    },
    AnimeWings = {
        Enabled = false, Shape = "Seraph", Style = "Gojo Infinity",
        Size = 1.15, FlapSpeed = 1.4, Transparency = 0.18, HideFirstPerson = true,
        Color = Color3.fromRGB(115, 210, 255),
    },
    Movement = {
        FlyEnabled = false,
        FlyMode = "Физика (Velocity)",
        FlySpeed = 52,
        FlyNoClip = true,
        FlyBoost = true,
        FlyBoostMult = 1.8,
        FlySmooth = true,
        SpeedEnabled = false,
        SpeedMode = "WalkSpeed (Стандарт)",
        SpeedValue = 32,
        TPSpeedEnabled = false,
        TPSpeedValue = 36,
        TPWallCheck = true,
        NoClip = false,
        InfJump = false,
        JumpEnabled = false,
        JumpPower = 75,
        GravityEnabled = false,
        Gravity = 196.2,
        BhopEnabled = false,
        BhopRequireSpace = true,
        BhopTiming = "Точный (Frame-Perfect)",
        BhopStrafeMode = "По мыши (Mouse Turn)",
        BhopStrafeSens = 0.008,
        BhopZigzagFreq = 3.2,
        BhopZigzagTurn = 1.6,
        BhopTapSpace = false,
        BhopReleaseW = false,
        BhopEdgeJump = false,
        DashEnabled = false,
        DashPower = 68,
        DashCooldown = 0.8,
        ClickTPEnabled = false,
        ClickTPMode = "По клавише (T)",
        SpiderEnabled = false,
        SpiderSpeed = 32,
        AntiVoid = false,
        NoSlowdown = false,
    },
    Misc = { JoinLeave = false },
    UI = {
        Theme = "Crimson Eris",
        BgEnabled = true,
        BgId = "https://i0.wp.com/beneaththetangles.com/wp-content/uploads/2022/04/eris-boreas-greyrat-mushoku-tensei-art.jpg?resize=662%2C1024&ssl=1",
        BgOpacity = 0.68,
        BgPanelOpacity = 0.72,
        BgScale = "Smart Cover",
        BgAlign = "Верх (Лица)",
        BgZoom = 1.0,
        BgTint = Color3.fromRGB(255, 255, 255),
        Plexus = true,
        BgFxMode = "Смешанный",
        MenuBlur = true,
        UiScale = 1.00,
        UiSounds = true,
        MiniButton = true,
        ChibiEris = true,
        ChibiId = "eris:chibi",
        ShowPreview = true,
        UiAccent = Color3.fromRGB(242, 66, 94),
    },
    ThreatWeights = { Visibility = 0.4, LookAtMe = 0.3, Distance = 0.2, Health = 0.1 },
}

local function cfg() return Profile end

local playersData, connections, renderData = {}, {}, {}
local isUnloaded, cleaned = false, false
local ticks = { val = 0, txt = 0, pool = 0, wm = 0, mod = 0, tags = 0, dot = 0, esp = Profile.ESP.Enabled }

local cameraCF, cameraPos = cfNew(), v3()
local fps, poolUsed = 60, 0
local rainbow = Color3.new(1, 0, 0)
local currentPriorityRd = nil

local renderConn, inputBeginConn, inputChangedConn, inputEndedConn, playerAddedConn, playerRemovingConn
local hudState = { kbHeight = 0, rects = {}, drag = nil, offX = 0, offY = 0 }
local rectPool = {
    radar = { x = 0, y = 0, w = 0, h = 0 },
    th = { x = 0, y = 0, w = 0, h = 0 },
    kb = { x = 0, y = 0, w = 0, h = 0 },
}
local function setHudRect(id, x, y, w, h)
    local r = rectPool[id]
    r.x, r.y, r.w, r.h = x, y, w, h
    hudState.rects[id] = r
end

local function updateRainbow()
    rainbow = hsv((clock() * 0.2) % 1, 0.8, 1)
end

local POOLS = {}
for _, cls in ipairs({ "Line", "Text", "Circle", "Square" }) do
    POOLS[cls] = { cls = cls, free = {}, created = 0 }
end
if hasTriangle then
    POOLS.Triangle = { cls = "Triangle", free = {}, created = 0 }
end

local function poolGet(cls)
    local p = POOLS[cls]
    local o = table.remove(p.free)
    if not o then
        o = Drawing.new(cls)
        p.created += 1
    end
    o.Visible = false
    return o
end

local function poolPut(cls, o)
    if not o then return end
    o.Visible = false
    tinsert(POOLS[cls].free, o)
end

local function freeRing(r)
    for _, o in ipairs(r.glow) do poolPut("Line", o) end
    for _, o in ipairs(r.lines) do poolPut("Line", o) end
    if r.glow2 then for _, o in ipairs(r.glow2) do poolPut("Line", o) end end
    if r.lines2 then for _, o in ipairs(r.lines2) do poolPut("Line", o) end end
    if r.sparks then for _, sp in ipairs(r.sparks) do poolPut("Line", sp.line) end end
end

local function numSeq(pts)
    local kps = {}
    for i = 1, #pts do kps[i] = NumberSequenceKeypoint.new(pts[i][1], pts[i][2]) end
    return NumberSequence.new(kps)
end

local function makeEmitter(parent, def)
    local em = Instance.new("ParticleEmitter")
    em.Name = def.Name or "GlupostParticles"
    em.Texture = def.Texture or "rbxasset://textures/particles/sparkles_main.dds"
    em.Rate = def.Rate or 20
    em.Lifetime = NumberRange.new(def.LifeMin, def.LifeMax)
    em.Speed = NumberRange.new(def.SpdMin, def.SpdMax)
    em.SpreadAngle = def.Spread or v2(180, 180)
    if def.Accel then em.Acceleration = def.Accel end
    if def.Dir then em.EmissionDirection = def.Dir end
    if def.Orient then em.Orientation = def.Orient end
    if def.Squash then
        em.Squash = type(def.Squash) == "table" and numSeq(def.Squash) or NumberSequence.new(def.Squash)
    end
    if def.Rot then em.Rotation = def.Rot end
    if def.RotSpd then em.RotSpeed = def.RotSpd end
    if def.Drag then em.Drag = def.Drag end
    if def.VelInherit then em.VelocityInheritance = def.VelInherit end
    if def.ZOffset then em.ZOffset = def.ZOffset end
    if def.volShape then pcall(function() em.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume end) end
    em.LightEmission = def.Light ~= nil and def.Light or 1
    if def.Color then em.Color = def.Color end
    em.Size = type(def.Size) == "table" and numSeq(def.Size) or NumberSequence.new(def.Size or 0.2)
    em.Transparency = numSeq(def.Tr)
    em.Parent = parent
    return em
end

local function poolCreated()
    local n = 0
    for _, p in pairs(POOLS) do n += p.created end
    return n
end

local KEYCLS = {
    fill = "Square", fillgrad = "Square", fillbar = "Line", fill3d = hasTriangle and "Triangle" or "Line",
    outline = "Line", linesglow = "Line",
    hpbdr = "Square", hpbg = "Square", hptrail = "Square", hpfill = "Square", hpgloss = "Line", hpticks = "Line",
    hp3dbdr = "Line", hp3dbg = "Line", hp3dtrail = "Line", hp3dfill = "Line", hp3dgloss = "Line", hp3dticks = "Line",
    lines = "Line", corners = "Line", lines3dbg = "Line", lines3d = "Line",
    skeletonglow = "Line", skeletonbg = "Line", skeleton = "Line", skeljoints = "Circle",
    lookglow = "Line", look = "Line", lookdot = "Circle", lookring = "Circle",
    tracerglow = "Line", tracer = "Line", tracerbg = "Line", tracerdot = "Circle", tracerring = "Circle",
    arrows = "Line", arrowbg = hasTriangle and "Triangle" or "Line", arrowtri = hasTriangle and "Triangle" or "Line", arrowglow = "Line",
    headdot = "Circle", headdotring = "Circle", headdotcross = "Line",
    priomarkbg = "Line", priomark = "Line",
    radarbg = "Circle", radar = "Circle", radarlook = "Line", radarprio = "Circle",
    namebg = "Square", namebar = "Line", namepin = "Line", namepindot = "Circle",
    toolbg = "Square", toolbar = "Line",
    texts = "Text",
}
local ZI = {
    fill = 1, fillgrad = 1, fill3d = 1, outline = 2, lines3dbg = 2, linesglow = 2, fillbar = 2,
    hpbdr = 3, hpbg = 3, hp3dbdr = 3, hp3dbg = 3, tracerbg = 3, tracerglow = 3, skeletonbg = 3, skeletonglow = 3, lookglow = 3, arrowbg = 3, priomarkbg = 3,
    hptrail = 4, hp3dtrail = 4, lines = 4, corners = 4, lines3d = 4, skeleton = 4, look = 4, tracer = 4, arrows = 4, arrowtri = 4, headdotring = 4, priomark = 4, radarbg = 4,
    hpfill = 5, hpgloss = 5, hp3dfill = 5, hp3dgloss = 5, headdot = 5, lookdot = 5, lookring = 5, skeljoints = 5, tracerdot = 5, tracerring = 5, arrowglow = 5, radar = 5, radarlook = 5, namebg = 5, toolbg = 5,
    hpticks = 6, hp3dticks = 6, headdotcross = 6, namebar = 6, namepin = 6, namepindot = 6, toolbar = 6,
    texts = 7, radarprio = 7,
}

local function newObj(key)
    local o = poolGet(KEYCLS[key])
    local z = ZI[key]
    if z then pcall(function() o.ZIndex = z end) end
    return o
end

local GuiOcclude = (function()
    local provider = nil
    local rects = {}
    local nRects = 0

    local function clipLineRect(x1, y1, x2, y2, l, t, r, b)
        local dx, dy = x2 - x1, y2 - y1
        local t0, t1 = 0, 1
        local p, q, u

        p, q = -dx, x1 - l
        if p == 0 then
            if q < 0 then return true, x1, y1, x2, y2 end
        else
            u = q / p
            if p < 0 then if u > t1 then return true, x1, y1, x2, y2 end; if u > t0 then t0 = u end
            else if u < t0 then return true, x1, y1, x2, y2 end; if u < t1 then t1 = u end end
        end

        p, q = dx, r - x1
        if p == 0 then
            if q < 0 then return true, x1, y1, x2, y2 end
        else
            u = q / p
            if p < 0 then if u > t1 then return true, x1, y1, x2, y2 end; if u > t0 then t0 = u end
            else if u < t0 then return true, x1, y1, x2, y2 end; if u < t1 then t1 = u end end
        end

        p, q = -dy, y1 - t
        if p == 0 then
            if q < 0 then return true, x1, y1, x2, y2 end
        else
            u = q / p
            if p < 0 then if u > t1 then return true, x1, y1, x2, y2 end; if u > t0 then t0 = u end
            else if u < t0 then return true, x1, y1, x2, y2 end; if u < t1 then t1 = u end end
        end

        p, q = dy, b - y1
        if p == 0 then
            if q < 0 then return true, x1, y1, x2, y2 end
        else
            u = q / p
            if p < 0 then if u > t1 then return true, x1, y1, x2, y2 end; if u > t0 then t0 = u end
            else if u < t0 then return true, x1, y1, x2, y2 end; if u < t1 then t1 = u end end
        end

        if t0 >= t1 - 1e-4 then return true, x1, y1, x2, y2 end
        if t0 <= 0 and t1 >= 1 then
            return false, 0, 0, 0, 0
        elseif t0 <= 0 then
            x1, y1 = x1 + dx * t1, y1 + dy * t1
        elseif t1 >= 1 then
            x2, y2 = x1 + dx * t0, y1 + dy * t0
        else
            if t0 >= (1 - t1) then
                x2, y2 = x1 + dx * t0, y1 + dy * t0
            else
                x1, y1 = x1 + dx * t1, y1 + dy * t1
            end
        end
        local ndx, ndy = x2 - x1, y2 - y1
        if (ndx * ndx + ndy * ndy) < 2.25 then
            return false, 0, 0, 0, 0
        end
        return true, x1, y1, x2, y2
    end

    local function rectHit(l, t, r, b)
        for i = 1, nRects do
            local rc = rects[i]
            if l < rc.r and r > rc.l and t < rc.b and b > rc.t then
                return true
            end
        end
        return false
    end

    local function clipSeg(x1, y1, x2, y2)
        local vis
        for i = 1, nRects do
            local rc = rects[i]
            vis, x1, y1, x2, y2 = clipLineRect(x1, y1, x2, y2, rc.l, rc.t, rc.r, rc.b)
            if not vis then return false, 0, 0, 0, 0 end
        end
        return true, x1, y1, x2, y2
    end

    local M = {}
    function M.setProvider(fn)
        provider = fn
    end
    function M.beginFrame()
        if provider then
            provider(rects)
            nRects = #rects
        else
            nRects = 0
        end
    end
    function M.rectHit(l, t, r, b)
        if nRects == 0 then return false end
        return rectHit(l, t, r, b)
    end
    function M.setLine(o, p1, p2, col, thick, alpha)
        if nRects > 0 then
            local ok, x1, y1, x2, y2 = clipSeg(p1.X, p1.Y, p2.X, p2.Y)
            if not ok then
                o.Visible = false
                return false
            end
            o.From = (x1 == p1.X and y1 == p1.Y) and p1 or v2(x1, y1)
            o.To = (x2 == p2.X and y2 == p2.Y) and p2 or v2(x2, y2)
        else
            o.From, o.To = p1, p2
        end
        o.Color, o.Thickness, o.Transparency, o.Visible = col, thick, alpha, true
        return true
    end
    function M.setLineXY(o, x1, y1, x2, y2, col, thick, alpha)
        if nRects > 0 then
            local ok
            ok, x1, y1, x2, y2 = clipSeg(x1, y1, x2, y2)
            if not ok then
                o.Visible = false
                return false
            end
        end
        o.From, o.To = v2(x1, y1), v2(x2, y2)
        o.Color, o.Thickness, o.Transparency, o.Visible = col, thick, alpha, true
        return true
    end
    function M.setSquare(o, x, y, w, h, col, alpha, filled, thick)
        if nRects > 0 and rectHit(x, y, x + w, y + h) then
            o.Visible = false
            return false
        end
        o.Position, o.Size = v2(x, y), v2(w, h)
        o.Filled = (filled ~= false)
        if thick ~= nil and not o.Filled then o.Thickness = thick end
        o.Color, o.Transparency, o.Visible = col, alpha, true
        return true
    end
    function M.setCircle(o, pos, rad, sides, filled, col, alpha, thick)
        if nRects > 0 and rectHit(pos.X - rad, pos.Y - rad, pos.X + rad, pos.Y + rad) then
            o.Visible = false
            return false
        end
        o.Position, o.Radius, o.NumSides, o.Filled = pos, rad, sides, (filled ~= false)
        if thick ~= nil then o.Thickness = thick end
        o.Color, o.Transparency, o.Visible = col, alpha, true
        return true
    end
    function M.setTriangle(o, pA, pB, pC, col, alpha, filled)
        if nRects > 0 and rectHit(min(pA.X, pB.X, pC.X), min(pA.Y, pB.Y, pC.Y), max(pA.X, pB.X, pC.X), max(pA.Y, pB.Y, pC.Y)) then
            o.Visible = false
            return false
        end
        o.PointA, o.PointB, o.PointC = pA, pB, pC
        o.Filled = (filled ~= false)
        o.Color, o.Transparency, o.Visible = col, alpha, true
        return true
    end
    function M.setText(o, pos, text, sz, font, col, alpha, outline, center)
        local isCenter = (center ~= false)
        o.Size, o.Font, o.Center, o.Outline = sz, font, isCenter, (outline ~= false)
        if o.Text ~= text then o.Text = text end
        if nRects > 0 then
            local okB, tb = pcall(function() return o.TextBounds end)
            local bw, bh
            if okB and tb and tb.X > 0 and tb.Y > 0 then
                bw, bh = tb.X, tb.Y
            else
                local nChars = select(2, text:gsub("[^\128-\191]", ""))
                bw, bh = max(14, nChars * sz * 0.56), sz + 4
            end
            local l = isCenter and (pos.X - bw * 0.5) or pos.X
            if rectHit(l - 2, pos.Y - 3, l + bw + 2, pos.Y + bh + 3) then
                o.Visible = false
                return false
            end
        end
        o.Color, o.Transparency, o.Position, o.Visible = col, alpha, pos, true
        return true
    end
    return M
end)()

local visParams = RaycastParams.new()
local okFilter = pcall(function()
    visParams.FilterType = Enum.RaycastFilterType.Exclude
end)
if not okFilter then
    pcall(function() visParams.FilterType = Enum.RaycastFilterType.Blacklist end)
end
local visIgnore = {}

local rawRayDepth = 0
local origWsRaycast = workspace and workspace.Raycast
local function rawRay(origin, dir, params)
    rawRayDepth += 1
    local ok, res = pcall(origWsRaycast or workspace.Raycast, workspace, origin, dir, params)
    rawRayDepth -= 1
    return ok and res or nil
end

local function styleColors(style, base, speed, offset)
    if style == "Custom" or not style then
        local col = base or rgb(80, 220, 255)
        return col, col:Lerp(WHITE, 0.45)
    end
    local phase = clock() * (speed or 1) + (offset or 0)
    if style == "Rainbow" then
        local h = (phase * 0.16) % 1
        return hsv(h, 0.85, 1), hsv((h + 0.12) % 1, 0.45, 1)
    elseif style == "Holographic" then
        local h = (0.53 + sin(phase * 0.75) * 0.13) % 1
        return hsv(h, 0.55, 1), hsv((h + 0.14) % 1, 0.25, 1)
    elseif style == "Cyber" then
        local k = (sin(phase * 1.4) + 1) * 0.5
        return rgb(0, 240, 255):Lerp(rgb(255, 40, 210), k), rgb(245, 250, 255)
    elseif style == "Aurora" then
        local a, b, c = rgb(45, 255, 205), rgb(105, 115, 255), rgb(205, 85, 255)
        local k = (sin(phase * 0.7) + 1) * 0.5
        return k < 0.5 and a:Lerp(b, k * 2) or b:Lerp(c, (k - 0.5) * 2), rgb(215, 255, 245):Lerp(c, k * 0.35)
    elseif style == "Flame" then
        local k = (sin(phase * 1.6) + 1) * 0.5
        return rgb(255, 210, 55):Lerp(rgb(255, 45, 35), k), rgb(255, 120, 40)
    elseif style == "Void" then
        local k = (sin(phase * 1.1) + 1) * 0.5
        return rgb(115, 35, 255):Lerp(rgb(255, 45, 180), k), rgb(220, 175, 255)
    elseif style == "Frost" then
        local k = (sin(phase * 0.9) + 1) * 0.5
        return rgb(120, 225, 255):Lerp(rgb(235, 250, 255), k), WHITE
    elseif style == "Sakura" then
        local k = (sin(phase * 0.85) + 1) * 0.5
        return rgb(255, 195, 225):Lerp(rgb(255, 95, 165), k), rgb(255, 240, 248)
    elseif style == "Matrix" then
        local k = (sin(phase * 1.25) + 1) * 0.5
        return rgb(30, 255, 120):Lerp(rgb(15, 165, 85), k), rgb(195, 255, 215)
    elseif style == "Sunset" then
        local k = (sin(phase * 0.95) + 1) * 0.5
        return rgb(255, 190, 75):Lerp(rgb(255, 75, 130), k), rgb(255, 235, 190)
    elseif style == "Gold" then
        local k = (sin(phase * 1.05) + 1) * 0.5
        return rgb(255, 225, 95):Lerp(rgb(255, 165, 35), k), rgb(255, 248, 210)
    elseif style == "Super Saiyan" then
        local k = (sin(phase * 2.2) + 1) * 0.5
        return rgb(255, 220, 35):Lerp(rgb(255, 250, 155), k), rgb(255, 252, 220)
    elseif style == "Gojo Infinity" then
        local k = (sin(phase * 1.15) + 1) * 0.5
        return rgb(55, 195, 255):Lerp(rgb(185, 65, 255), k), rgb(235, 225, 255)
    elseif style == "Domain" then
        local k = (sin(phase * 1.45) + 1) * 0.5
        return rgb(225, 20, 55):Lerp(rgb(125, 20, 165), k), rgb(255, 120, 145)
    elseif style == "Ultra Instinct" then
        local k = (sin(phase * 1.35) + 1) * 0.5
        return rgb(225, 242, 255):Lerp(rgb(105, 175, 255), k), WHITE
    end
    local col = base or rgb(80, 220, 255)
    return col, col:Lerp(WHITE, 0.45)
end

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

local function getChar(plr)
    if not plr then return nil end
    if typeof(plr) == "Instance" and not plr:IsA("Player") then
        return plr.Parent and plr or nil
    end
    if Module.CustomCharacter then
        local ok, ch = pcall(Module.CustomCharacter, plr)
        if ok and ch then return ch end
    end
    if plr.Character and plr.Character.Parent then
        return plr.Character
    end
    if Module._findRigInFolder then
        local ch = Module._findRigInFolder(workspace:FindFirstChild("Players"), plr.Name)
            or Module._findRigInFolder(workspace:FindFirstChild("Characters"), plr.Name)
            or Module._findRigInFolder(workspace:FindFirstChild("Entities"), plr.Name)
        if ch then return ch end
    end
    return nil
end

local function isTeammate(plr)
    if plr == LP or not plr then return false end
    if typeof(plr) ~= "Instance" or not plr:IsA("Player") then
        return Module.isEntryTeammate and Module.isEntryTeammate(plr, plr) or false
    end
    if LP.Team and plr.Team then return LP.Team == plr.Team end
    if not LP.Neutral and not plr.Neutral and LP.TeamColor == plr.TeamColor then
        local lpCol = LP.TeamColor and LP.TeamColor.Name or ""
        if LP.Team ~= nil or plr.Team ~= nil or (lpCol ~= "Medium stone grey" and lpCol ~= "White") then
            return true
        end
    end
    local a, b = LP:GetAttribute("Team"), plr:GetAttribute("Team")
    if a and b and a == b then return true end
    local la, lb = LP:FindFirstChild("leaderstats"), plr:FindFirstChild("leaderstats")
    if la and lb then
        local ta, tb = la:FindFirstChild("Team"), lb:FindFirstChild("Team")
        if ta and tb and ta:IsA("ValueBase") and tb:IsA("ValueBase") and ta.Value == tb.Value then return true end
    end
    return false
end

function Module.findHead(char)
    if not char then return nil end
    local h = char:FindFirstChild("Head") or char:FindFirstChild("head")
    if h and h:IsA("BasePart") then return h end
    local body = char:FindFirstChild("Body")
    if body then
        local bh = body:FindFirstChild("Head") or body:FindFirstChild("head")
        if bh and bh:IsA("BasePart") then return bh end
    end
    return getRootPart(char)
end

function Module.getHealth(char, hum)
    if hum and hum.Parent then
        return hum.Health, max(hum.MaxHealth, 1), hum.Health > 0, true
    end
    if char and char.Parent then
        local hpAttr = char:GetAttribute("Health") or char:GetAttribute("HP")
        if type(hpAttr) == "number" then
            local mh = char:GetAttribute("MaxHealth") or char:GetAttribute("MaxHP")
            return hpAttr, (type(mh) == "number" and mh > 0) and mh or 100, hpAttr > 0, true
        end
        local hv = char:FindFirstChild("Health") or char:FindFirstChild("HP")
        if hv and hv:IsA("ValueBase") and type(hv.Value) == "number" then
            local mhv = char:FindFirstChild("MaxHealth") or char:FindFirstChild("MaxHP")
            local mh = (mhv and mhv:IsA("ValueBase") and type(mhv.Value) == "number" and mhv.Value > 0) and mhv.Value or 100
            return hv.Value, mh, hv.Value > 0, true
        end
        local wsP = workspace:FindFirstChild("Players")
        local wsC = workspace:FindFirstChild("Characters")
        if Module.NoHumanoid or (wsP and char:IsDescendantOf(wsP)) or (wsC and char:IsDescendantOf(wsC)) then
            return 100, 100, true, false
        end
    end
    return 0, 100, false, false
end

function Module.getName(key, char)
    if typeof(key) == "Instance" and key:IsA("Player") then
        return key.DisplayName
    end
    if char then
        local attr = char:GetAttribute("DisplayName") or char:GetAttribute("PlayerName") or char:GetAttribute("Username")
        if type(attr) == "string" and attr ~= "" then return attr end
        local ov = char:FindFirstChild("Player")
        if ov and ov:IsA("ObjectValue") and ov.Value and ov.Value:IsA("Player") then
            return ov.Value.DisplayName
        end
        if char.Name ~= "Player" and char.Name ~= "soldier_model" and char.Name ~= "Model" then
            return char.Name
        end
        if char.Parent and char.Parent ~= workspace then
            return char.Parent.Name
        end
    end
    return "Player"
end

function Module.isEntryTeammate(key, char)
    if key == LP then return false end
    if typeof(key) == "Instance" and key:IsA("Player") then
        if isTeammate(key) then return true end
    end
    if char and char.Parent then
        local ov = char:FindFirstChild("Player")
        if ov and ov:IsA("ObjectValue") and ov.Value and ov.Value:IsA("Player") then
            return isTeammate(ov.Value)
        end
        local wsP = workspace:FindFirstChild("Players")
        local folder = char.Parent
        if wsP and folder ~= wsP and folder.Parent == wsP then
            local fn = string.lower(folder.Name)
            local myTeam = LP and LP.Team
            local myTN = myTeam and string.lower(myTeam.Name) or nil
            local myTC = LP and LP.TeamColor and string.lower(LP.TeamColor.Name) or nil
            local myTTC = myTeam and myTeam.TeamColor and string.lower(myTeam.TeamColor.Name) or nil
            if (myTN and fn == myTN) or (myTC and fn == myTC) or (myTTC and fn == myTTC) then
                return true
            end
            if myTN == "phantoms" then
                if fn == "bright blue" then return true elseif fn == "bright orange" then return false end
            elseif myTN == "ghosts" then
                if fn == "bright orange" then return true elseif fn == "bright blue" then return false end
            end
            local myCh = getChar(LP)
            if myCh and myCh.Parent == folder then return true end
        end
        local ta, tb = LP and LP:GetAttribute("Team"), char:GetAttribute("Team")
        if ta and tb and ta == tb then return true end
        if tb and LP and LP.Team and tostring(tb) == LP.Team.Name then return true end
    end
    return false
end

function Module.isEntryActive(key, parts)
    if typeof(key) == "Instance" and key:IsA("Player") then
        return key.Parent == Players
    end
    return parts ~= nil and parts.Character ~= nil and key == parts.Character and key.Parent ~= nil
end

local function newPlayerData()
    return { parts = {}, visible = false, lastVis = 0, drawings = {}, highlight = nil, _lastHP = nil }
end

local function hideAll(pd)
    if not pd then return end
    local dr = pd.drawings
    if dr then
        for k in pairs(KEYCLS) do
            local t = dr[k]
            if t then for _, o in pairs(t) do o.Visible = false end end
        end
    end
    if pd.highlight and pd.highlight.Enabled then pd.highlight.Enabled = false end
end

local function hideESP(pd)
    if not pd then return end
    local dr = pd.drawings
    if dr then
        for k in pairs(KEYCLS) do
            if k ~= "radar" and k ~= "radarbg" and k ~= "radarlook" and k ~= "radarprio" then
                local t = dr[k]
                if t then for _, o in pairs(t) do o.Visible = false end end
            end
        end
    end
    if pd.highlight and pd.highlight.Enabled then pd.highlight.Enabled = false end
end

local function destroyAll(pd)
    if not pd then return end
    local dr = pd.drawings
    if dr then
        for k, cls in pairs(KEYCLS) do
            local t = dr[k]
            if t then
                for _, o in pairs(t) do poolPut(cls, o) end
                dr[k] = nil
            end
        end
    end
    if pd.highlight then safeDestroy(pd.highlight) pd.highlight = nil end
end

local function pick(char, ...)
    for i = 1, select("#", ...) do
        local name = select(i, ...)
        local p = char:FindFirstChild(name)
        if p then return p end
    end
    return nil
end

local function cacheParts(plr, char)
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local body = char:FindFirstChild("Body")
    local parts = {
        _player = plr, Character = char,
        humanoid = hum,
        Head = Module.findHead(char),
        HumanoidRootPart = getRootPart(char),
        Torso = pick(char, "Torso", "UpperTorso", "Chest") or (body and pick(body, "Chest", "Torso", "UpperTorso")),
        LowerTorso = char:FindFirstChild("LowerTorso"),
        LeftArm = pick(char, "Left Arm", "LeftArm", "LeftUpperArm") or (body and pick(body, "LeftArm", "Left Arm")),
        LeftLowerArm = char:FindFirstChild("LeftLowerArm"),
        LeftHand = char:FindFirstChild("LeftHand"),
        RightArm = pick(char, "Right Arm", "RightArm", "RightUpperArm") or (body and pick(body, "RightArm", "Right Arm")),
        RightLowerArm = char:FindFirstChild("RightLowerArm"),
        RightHand = char:FindFirstChild("RightHand"),
        LeftLeg = pick(char, "Left Leg", "LeftLeg", "LeftUpperLeg") or (body and pick(body, "LeftLeg", "Left Leg")),
        LeftLowerLeg = char:FindFirstChild("LeftLowerLeg"),
        LeftFoot = char:FindFirstChild("LeftFoot"),
        RightLeg = pick(char, "Right Leg", "RightLeg", "RightUpperLeg") or (body and pick(body, "RightLeg", "Right Leg")),
        RightLowerLeg = char:FindFirstChild("RightLowerLeg"),
        RightFoot = char:FindFirstChild("RightFoot"),
    }
    local d = playersData[plr]
    if d then
        if d.highlight and (not d.parts or d.parts.Character ~= char) then
            safeDestroy(d.highlight)
            d.highlight = nil
        end
        d.parts = parts
        local hp, _, _, hasHP = Module.getHealth(char, hum)
        d._lastHP = hasHP and hp or nil
    else
        playersData[plr] = newPlayerData()
        playersData[plr].parts = parts
        local hp, _, _, hasHP = Module.getHealth(char, hum)
        playersData[plr]._lastHP = hasHP and hp or nil
    end
end

local function syncChams(plr, d, rd, allowCham)
    local char = d.parts and d.parts.Character
    if not char or not char.Parent then
        if d.highlight and d.highlight.Enabled then d.highlight.Enabled = false end
        return
    end
    local e = cfg().ESP
    if e.Enabled and e.Chams and allowCham ~= false then
        local isVis = (rd and rd.visible) or d.visible or false
        local fill = isVis and e.Colors.ChamsVis or e.Colors.ChamsOcc
        local outline = (rd and rd.priority) and e.Colors.Priority:Lerp(WHITE, 0.55) or fill:Lerp(WHITE, 0.48)
        local tr = e.ChamsTransparency
        local otr = e.ChamsOutlineTransparency or 0
        if not d.highlight or d.highlight.Parent ~= char then
            if d.highlight then safeDestroy(d.highlight) end
            local hl = Instance.new("Highlight")
            hl.Name = HttpSvc:GenerateGUID(false)
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Adornee = char
            hl.FillColor, hl.OutlineColor = fill, outline
            hl.FillTransparency = tr
            hl.OutlineTransparency = otr
            hl.Parent = char
            d.highlight = hl
        else
            if not d.highlight.Enabled then d.highlight.Enabled = true end
            if d.highlight.FillColor ~= fill then d.highlight.FillColor = fill end
            if d.highlight.OutlineColor ~= outline then d.highlight.OutlineColor = outline end
            if d.highlight.FillTransparency ~= tr then d.highlight.FillTransparency = tr end
            if d.highlight.OutlineTransparency ~= otr then d.highlight.OutlineTransparency = otr end
        end
    elseif d.highlight and d.highlight.Enabled then
        d.highlight.Enabled = false
    end
end

local function setupPlayer(plr)
    if plr == LP then return end
    if playersData[plr] then destroyAll(playersData[plr]) end
    if connections[plr] then for _, c in pairs(connections[plr]) do safeDestroy(c) end end

    playersData[plr] = newPlayerData()
    connections[plr] = {}
    renderData[plr] = nil

    connections[plr].added = plr.CharacterAdded:Connect(function(char)
        task.spawn(function()
            char:WaitForChild(Module.RootPartName or "HumanoidRootPart", 5)
            char:WaitForChild("Head", 5)
            if isUnloaded or not char.Parent then return end
            local d = playersData[plr]
            if not d then return end
            if d.highlight then safeDestroy(d.highlight) d.highlight = nil end
            cacheParts(plr, Module.CustomCharacter and getChar(plr) or char)
        end)
    end)

    connections[plr].removing = plr.CharacterRemoving:Connect(function()
        local d = playersData[plr]
        if d then
            if d.highlight then safeDestroy(d.highlight) d.highlight = nil end
            d._lastHP = nil
            hideAll(d)
        end
        renderData[plr] = nil
    end)

    local ch0 = getChar(plr)
    if ch0 then cacheParts(plr, ch0) end
end

local function refreshModuleChars()
    local now = clock()
    if now - ticks.mod < 0.25 then return end
    ticks.mod = now

    local claimed, activeRigs = {}, {}
    local myCh = LP and getChar(LP)
    if myCh then claimed[myCh] = true end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then
            local d = playersData[plr]
            if not d then
                setupPlayer(plr)
                d = playersData[plr]
            end
            local ch = getChar(plr)
            if ch then
                claimed[ch] = true
                if not d.parts or d.parts.Character ~= ch or not isPartValid(d.parts.Head) or not isPartValid(d.parts.HumanoidRootPart) then
                    cacheParts(plr, ch)
                end
            end
        end
    end

    local function considerWorldRig(m)
        if not m:IsA("Model") or claimed[m] or m == (LP and LP.Character) then return false end
        local uid = m:GetAttribute("UserId")
        if uid and LP and uid == LP.UserId then return false end
        local hd, rt = Module.findHead(m), getRootPart(m)
        if not (isPartValid(hd) and isPartValid(rt)) then return false end
        if Module.isEntryTeammate(m, m) and (partPos(hd) - cameraPos).Magnitude < 2.2 and not cfg().ThirdPerson.Enabled then
            return true
        end
        activeRigs[m] = true
        claimed[m] = true
        local d = playersData[m]
        if not d or not d.parts or d.parts.Character ~= m or not isPartValid(d.parts.Head) or not isPartValid(d.parts.HumanoidRootPart) then
            cacheParts(m, m)
        end
        return true
    end

    local wsP = workspace:FindFirstChild("Players")
    if wsP then
        for _, child in ipairs(wsP:GetChildren()) do
            local handled = child:IsA("Model") and considerWorldRig(child)
            if (not handled) and (child:IsA("Folder") or child:IsA("Model")) then
                local ln = string.lower(child.Name)
                if ln ~= "ignore" and ln ~= "dead" and ln ~= "deadbody" and ln ~= "lobby" then
                    for _, m in ipairs(child:GetChildren()) do
                        if m:IsA("Model") then considerWorldRig(m) end
                    end
                end
            end
        end
    end

    local wsC = workspace:FindFirstChild("Characters")
    if wsC then
        for _, child in ipairs(wsC:GetChildren()) do
            if child:IsA("Model") then considerWorldRig(child) end
        end
    end

    for k, d in pairs(playersData) do
        if typeof(k) == "Instance" and not k:IsA("Player") and not activeRigs[k] then
            destroyAll(d)
            playersData[k] = nil
            renderData[k] = nil
        end
    end
end

local softIgnore, lastSoftClear, lastSoftPrune = {}, 0, 0

local function pruneSoftIgnore()
    for i = #softIgnore, 1, -1 do
        local inst = softIgnore[i]
        if not inst or not inst.Parent or (inst.Transparency < 0.3 and inst.CanCollide) then
            table.remove(softIgnore, i)
        end
    end
end

local function buildVisIgnore()
    table.clear(visIgnore)
    local cam = workspace.CurrentCamera
    if cam then visIgnore[#visIgnore + 1] = cam end
    if LP.Character then visIgnore[#visIgnore + 1] = LP.Character end
    local myCustom = LP and getChar(LP)
    if myCustom and myCustom ~= LP.Character then visIgnore[#visIgnore + 1] = myCustom end
    for _, ignName in ipairs({ "Ignore", "Effects", "Debris", "RayIgnore" }) do
        local ign = workspace:FindFirstChild(ignName)
        if ign then visIgnore[#visIgnore + 1] = ign end
    end
    for i = 1, #softIgnore do visIgnore[#visIgnore + 1] = softIgnore[i] end
    visParams.FilterDescendantsInstances = visIgnore
end

local function castVisible(origin, delta, part)
    local smart = cfg().ESP.SmartVisCheck
    local now = clock()
    if now - lastSoftClear > 5 then
        table.clear(softIgnore)
        lastSoftClear = now
        lastSoftPrune = now
    elseif #softIgnore > 0 and now - lastSoftPrune >= 0.2 then
        lastSoftPrune = now
        pruneSoftIgnore()
    end
    buildVisIgnore()
    for _ = 1, (smart and 6 or 1) do
        local res = rawRay(origin, delta, visParams)
        if not res then return true end
        local hit = res.Instance
        if hit:IsDescendantOf(part.Parent) then return true end
        if not smart or hit:IsA("Terrain") then return false end
        if hit.Transparency >= 0.3 or not hit.CanCollide then
            if #softIgnore < 64 then softIgnore[#softIgnore + 1] = hit end
            visIgnore[#visIgnore + 1] = hit
            visParams.FilterDescendantsInstances = visIgnore
        else
            return false
        end
    end
    local res = rawRay(origin, delta, visParams)
    return res == nil or res.Instance:IsDescendantOf(part.Parent)
end

local function isVisibleCached(d, part)
    if not d then return false end
    local now = clock()
    if now - d.lastVis < C.VIS_INTERVAL then return d.visible end
    d.lastVis = now
    if not isPartValid(part) then d.visible = false return false end

    local delta = part.Position - cameraPos
    local mag = delta.Magnitude
    if mag < 0.001 then d.visible = true return true end
    if mag > 14500 then d.visible = false return false end

    d.visible = castVisible(cameraPos, delta, part)
    return d.visible
end

local function threatScore(plr, parts, d)
    if not d or not parts then return -1000 end
    local hp, maxHp, alive = Module.getHealth(parts.Character, parts.humanoid)
    if not alive then return -1000 end
    local head = parts.Head
    if not isPartValid(head) then return -1000 end

    local myRoot = getRootPart(getChar(LP) or LP.Character)
    local myPos = myRoot and myRoot.Position or cameraPos
    local dist = (myPos - head.Position).Magnitude
    local vis = isVisibleCached(d, head) and 1 or 0
    local look = 0
    if myRoot then
        local toMe = myRoot.Position - head.Position
        if toMe.Magnitude > 0.001 then
            look = (head.CFrame.LookVector:Dot(toMe.Unit) + 1) / 2
        end
    end

    local e = cfg().ESP
    local normDist = e.UnlimitedDistance and 50000 or math.max(e.MaxDistance, 1)
    local w = cfg().ThreatWeights
    return vis * w.Visibility
        + look * w.LookAtMe
        + (1 - clamp(dist / normDist, 0, 1)) * w.Distance
        + (1 - hp / math.max(maxHp, 1)) * w.Health
end

local function boxColor(rd)
    local e = cfg().ESP
    if e.Enabled and rd.priority then return e.Colors.Priority end
    if e.Rainbow then return rainbow end
    if e.TeamColors and rd.teamColor then return rd.teamColor end
    if e.Enabled and e.VisibleCheck then return rd.visible and e.Colors.Visible or e.Colors.Occluded end
    return rd.team and e.Colors.Ally or e.Colors.Enemy
end

local DYN_NAMES = { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg",
    "LeftHand", "RightHand", "LeftFoot", "RightFoot" }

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
    if h < 0.1 then hideBox(d, rd) return end

    local w
    if rd.dynL then
        w = right - left
    else
        w = min(h * 0.58, vp.X * 0.85)
        local cx0 = clamp(rd.hrpScreen.X, -vp.X * 0.4, vp.X * 1.4)
        left, right = cx0 - w / 2, cx0 + w / 2
    end

    local lod = e.AdaptiveLOD
    if h < 4 then
        local cx, cy = rd.hrpScreen.X, rd.hrpScreen.Y
        h, w = 4, 4
        left, right, top, bottom = cx - 2, cx + 2, cy - 2, cy + 2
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
    if lod then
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
                    local px, py, pz = ps.X / 2, ps.Y / 2, ps.Z / 2
                    for sx = -1, 1, 2 do
                        for sy = -1, 1, 2 do
                            for sz = -1, 1, 2 do
                                local lp = rel:PointToWorldSpace(v3(px * sx, py * sy, pz * sz))
                                if lp.X < minX then minX = lp.X end
                                if lp.X > maxX then maxX = lp.X end
                                if lp.Y < minY then minY = lp.Y end
                                if lp.Y > maxY then maxY = lp.Y end
                                if lp.Z < minZ then minZ = lp.Z end
                                if lp.Z > maxZ then maxZ = lp.Z end
                            end
                        end
                    end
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
    if not e.HealthBar or not alive or hasHP == false or not rd.bL or (e.AdaptiveLOD and h < 14) then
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
    if not e.HeadDot or not rd.headDotScreen or not rd.headDotR or (e.AdaptiveLOD and (rd.bH or 0) < 16) then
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
    if not e.LookLine or not rd.onScreen or not isPartValid(head) or (e.AdaptiveLOD and (rd.bH or 0) < 16) then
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
    local col = lookingAtMe and (e.Colors.LookAlert or HP_RED) or e.Colors.Look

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
    if not e.Skeleton or not rd.onScreen or (e.AdaptiveLOD and h < 22) then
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
            skelPts[k] = projSkel(cam, parts[k])
        end
        for i = 1, n do
            local pair = set[i]
            drawSegW(i, skelPtsW[pair[1]], skelPtsW[pair[2]])
        end
        if useJoints then
            for i = 1, #SKEL_R15_JOINTS do
                local k = SKEL_R15_JOINTS[i]
                if not (k == "Head" and e.HeadDot) then
                    local pt = skelPts[k]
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
    if not rd.onScreen or not alive or not rd.bL then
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
        if h < 16 then size = max(10, size - 2)
        elseif h < 28 then size = max(11, size - 1) end
    end
    local subSize = max(10, size - 1)
    local font = FONTS[e.FontName] or 2
    local alpha = rd.alpha

    if doText or not rd._txtReady then
        rd._txtReady = true
        if e.ShowName then
            local name = (rd.priority and "◆ " or "") .. Module.getName(parts._player, parts.Character)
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
            rd._hpStr = healthText(e.HealthFormat, hp, maxHp)
            rd._hpCol = healthColor(p)
        else
            rd._hpStr = nil
        end

        rd._distStr = e.ShowDistance and string.format("%d st", floor(rd.distance)) or nil

        if e.ShowTool then
            local tool = parts.Character and parts.Character:FindFirstChildOfClass("Tool")
            local tStr = tool and ("[" .. tool.Name .. "]") or nil
            if rd._toolStr ~= tStr then
                rd._toolStr = tStr
                rd._toolChars = tStr and utf8Count(tStr) or nil
                rd._toolMeasW = nil
            end
        else
            rd._toolStr = nil
        end
    end

    local showHP = rd._hpStr and (not lod or h >= 18)
    local showDist = rd._distStr and (not lod or h >= 12 or not rd._nameStr)
    local showTool = rd._toolStr and (not lod or h >= 24)
    local outline = e.TextOutline
    local usePlate = e.NamePlate and (not lod or h >= 20)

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
        showEspText(T, "dist", subSize, rd._distStr, GRAY, yb, font, alpha, outline, cx)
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
                local toolShown = showEspText(T, "tool", subSize, rd._toolStr, TOOL_COLOR, yb, font, alpha, outline, cx)
                if toolShown then
                    local TBAR = ensure(d, "toolbar", 1)[1]
                    GuiOcclude.setLineXY(TBAR, tx + 1, ty + subSize + 3, tx + tw - 1, ty + subSize + 3, TOOL_COLOR, 1.2, alpha * 0.85)
                else
                    TBG.Visible = false
                    hideKey(d, "toolbar")
                end
            else
                if T.tool then T.tool.Visible = false end
                hideKey(d, "toolbar")
            end
        else
            showEspText(T, "tool", subSize, rd._toolStr, TOOL_COLOR, yb, font, alpha, outline, cx)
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
    local a = e.TracerFade and clamp(1 - rd.distance / max(normDist * 0.6, 1), 0.25, 0.9) or rd.alpha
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
    if not e.OffscreenArrows or rd.onScreen or not isPartValid(hrp) then
        hideList(d, ARROW_KEYS) return
    end
    local delta = partPos(hrp) - cameraPos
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
            t.Font = FONTS[cfg().ESP.FontName] or 2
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
            local aimed = dist > 0.1 and dist <= 650 and cameraCF.LookVector:Dot(delta.Unit) >= 0.88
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
                GuiOcclude.setText(t, v2(floor(sp.X + 0.5), floor(sp.Y + 0.5)), p.str, p.baseSize, FONTS[cfg().ESP.FontName] or 2, p.isCrit and rgb(255, 215, 70):Lerp(col, 0.35) or col, 1 - prog * prog, true, true)
            else
                p.text.Visible = false
            end
        end
    end
end

local overlayObjs = {}
local ovState = { rd = false, xh = false, wm = false, la = false, th = false, kb = false, hm = false, sp = false, vg = false, sl = false }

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
    midRing.Color, midRing.Transparency, midRing.Visible = GRAY, 0.14, true

    local innerRing = ov("rdIn", "Circle", 2)
    innerRing.Position, innerRing.Radius, innerRing.NumSides, innerRing.Filled, innerRing.Thickness = center, half * 0.33, 36, false, 1
    innerRing.Color, innerRing.Transparency, innerRing.Visible = GRAY, 0.12, true

    local bd = ov("rdBd", "Circle", 2)
    bd.Position, bd.Radius, bd.NumSides, bd.Filled, bd.Thickness = center, half, 48, false, O.DragHUD and 2 or 1.5
    bd.Color, bd.Transparency, bd.Visible = acc, O.DragHUD and 1 or 0.9, true

    local lh = ov("rdH", "Line", 2)
    lh.From, lh.To = center - v2(half - 2, 0), center + v2(half - 2, 0)
    lh.Color, lh.Thickness, lh.Transparency, lh.Visible = GRAY, 1, 0.16, true
    local lv = ov("rdV", "Line", 2)
    lv.From, lv.To = center - v2(0, half - 2), center + v2(0, half - 2)
    lv.Color, lv.Thickness, lv.Transparency, lv.Visible = GRAY, 1, 0.16, true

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
    if not R.Enabled or not radarReady or not isPartValid(hrp) then
        ESPDraw.hideRadar(d) return
    end

    local rel = partPos(hrp) - cameraPos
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
    local raw = SOUND_PRESETS[e.SoundPreset] or e.SoundId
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
    local maxDist = clamp(e.Distance, 5, 2000)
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
    local maxDist = clamp(L.MaxDistance, 20, 2000)
    local cosLimit = math.cos(math.rad(clamp(L.Angle, 3, 45)))

    lookAlertCount = 0
    for plr, rd in pairs(renderData) do
        if not (hideTeams and rd.team) and rd.distance and rd.distance <= maxDist then
            local d = playersData[plr]
            local head = rd.parts and rd.parts.Head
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
    GuiOcclude.setText(badge, Vector2.new(center.X, center.Y - radius - 22), badgeTxt, 12, 2, L.Color, pulse, true, true)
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
    local maxDist = clamp(F.MaxDistance, 20, 500)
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
    local col = X.Rainbow and rainbow or X.Color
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
    local hitAgo = clock() - hitmarkerState.born
    local hitPop = (hitAgo >= 0 and hitAgo < 0.12) and ((1 - hitAgo / 0.12) * 3.5) or 0
    local g = X.Gap + xhDynGap + hitPop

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
    local elapsed = clock() - hitmarkerState.born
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
    local sz = H.Size + (hitmarkerState.isKill and 3 or 0)
    local col = hitmarkerState.isKill and H.KillColor or H.Color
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
            ln.Color, ln.Thickness, ln.Transparency, ln.Visible = GRAY, 1.5, 0.22, true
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
    lbl.Size, lbl.Font, lbl.Center, lbl.Outline = 11, 2, true, true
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
        poolUsed, ticks.pool = poolCreated(), now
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
        VERSION, floor(fps + 0.5), pingPart, #Players:GetPlayers(), poolUsed, os.date("%H:%M:%S"))

    local bg, bd, line, t = ov("wmBg", "Square", 1), ov("wmBd", "Square", 2), ov("wmLine", "Line", 3), ov("wmT", "Text", 4)
    t.Text, t.Size, t.Font, t.Outline, t.OutlineColor = txt, 13, 2, true, BLACK
    t.Color, t.Position, t.Transparency, t.Visible = WHITE, v2(18, 15), 1, true

    local okb, bounds = pcall(function() return t.TextBounds end)
    local boxW, boxH = ((okb and bounds and bounds.X > 0) and bounds.X or (#txt * 7)) + 16, 26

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
    local rd, cam = currentPriorityRd, workspace.CurrentCamera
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

    local vp = cam.ViewportSize
    local w, h, x, y = 236, 76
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
        dispName, isVis, distVal = utf8Trunc(Module.getName(plr, rd.parts.Character), 13), rd.visible, floor(rd.distance or 0)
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
    nameLbl.Text, nameLbl.Size, nameLbl.Font, nameLbl.Center, nameLbl.Outline = dispName, 14, 2, false, true
    nameLbl.Color, nameLbl.Position, nameLbl.Transparency, nameLbl.Visible = WHITE, v2(x + 10, y + 8), 1, true

    local visTxt = isVis and "ВИДЕН" or "ЗА СТЕНОЙ"
    local visLbl = ov("thVis", "Text", 4)
    visLbl.Text, visLbl.Size, visLbl.Font, visLbl.Center, visLbl.Outline = visTxt, 11, 2, false, true
    visLbl.Color = isVis and e.Colors.Visible or e.Colors.Occluded
    local okVb, vBounds = pcall(function() return visLbl.TextBounds end)
    local visW = (okVb and vBounds and vBounds.X > 0) and vBounds.X or (isVis and 38 or 60)
    visLbl.Position, visLbl.Transparency, visLbl.Visible = v2(x + w - visW - 10, y + 10), 1, true

    local infoLbl = ov("thInfo", "Text", 4)
    infoLbl.Text, infoLbl.Size, infoLbl.Font, infoLbl.Center, infoLbl.Outline = string.format("%d ст%s  |  %s", distVal, hTag, toolName), 11, 2, false, true
    infoLbl.Color, infoLbl.Position, infoLbl.Transparency, infoLbl.Visible = GRAY, v2(x + 10, y + 26), 0.9, true

    local barX, barY, barW, barH = x + 10, y + 47, w - 20, 8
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
    hpTxt.Text, hpTxt.Size, hpTxt.Font, hpTxt.Center, hpTxt.Outline = (hasRealTarget and not hasHP) and "HP: скрыто игрой" or string.format("%d / %d HP  (%d%%)", hpCur, hpMax, hpPctVal), 11, 2, false, true
    hpTxt.Color, hpTxt.Position, hpTxt.Transparency, hpTxt.Visible = WHITE, v2(x + 10, y + 58), 0.95, true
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
    { function() return cfg().ESP.Enabled end, "ВХ (ESP)", "KeyESP", "F1" },
    { function() return cfg().Aimbot.Enabled end, "Аимбот", "KeyAim", "LeftShift" },
    { function() return cfg().Aimbot.SilentAim end, "Silent Aim" },
    { function() return cfg().ESP.Skeleton end, "Скелет", "KeySkel", "F3" },
    { function() return cfg().ESP.Chams end, "Чамсы врагов" },
    { function() return cfg().Afterimage.Enabled end, "Sandevistan" },
    { function() return cfg().ThirdPerson.Enabled end, "3-е лицо", "KeyTP", "F5" },
    { function() return cfg().Crosshair.Enabled end, "Прицел" },
    { function() return cfg().Hitmarker.Enabled end, "Хитмаркер" },
    { function() return cfg().Overlay.TargetHUD end, "Target HUD" },
    { function() return cfg().Overlay.Speedometer end, "Спидометр" },
    { function() return cfg().Vignette.LowHP or cfg().Vignette.KillFlash end, "Виньетка" },
    { function() return cfg().World.SpeedFOV end, "Speed FOV" },
    { function() return cfg().Radar.Enabled end, "Мини-радар", "KeyRadar", "F4" },
    { function() return cfg().LookingAlert.Enabled end, "Тревога взгляда" },
    { function() return cfg().FootstepRings.Enabled end, "Кольца шагов" },
    { function() return cfg().SelfChams.Enabled end, "Чамсы на себя" },
    { function() return cfg().ChinaHat.Enabled end, "Шляпа / Нимб" },
    { function() return cfg().PlayerAura.Enabled end, "Аура" },
    { function() return cfg().Satellites.Enabled end, "Спутники" },
    { function() return cfg().AnimeWings.Enabled end, "Крылья / Хвосты" },
    { function() return cfg().ParticleTrail.Enabled end, "Ленты (Trail)" },
    { function() return cfg().Overlay.SpeedLines end, "Линии скорости" },
    { function() return cfg().Movement.FlyEnabled end, "Полёт (Fly)", "KeyFly", "X" },
    { function() return cfg().Movement.SpeedEnabled end, "SpeedHack" },
    { function() return cfg().Movement.TPSpeedEnabled end, "TP SpeedHack" },
    { function() return cfg().Movement.NoClip end, "NoClip", "KeyNoClip", "N" },
    { function() return cfg().Movement.BhopEnabled end, "CS BunnyHop" },
    { function() return cfg().Movement.DashEnabled end, "Рывок (Dash)", "KeyDash", "C" },
    { function() return cfg().Movement.ClickTPEnabled end, "Click TP", "KeyClickTP", "T" },
    { function() return cfg().Movement.SpiderEnabled end, "Spider (Стены)" },
    { function() return cfg().Movement.AntiVoid end, "Anti-Void" },
    { function() return cfg().World.Fullbright end, "Fullbright" },
    { function() return cfg().Objects.Enabled end, "Object ESP" },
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

    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or v2(1920, 1080)
    local w, h = 186, 24 + n * 16 + (n > 0 and 4 or 0)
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
    hdr.Text, hdr.Size, hdr.Font, hdr.Center, hdr.Outline = "АКТИВНЫЕ МОДУЛИ", 12, 2, false, true
    hdr.Color, hdr.Position, hdr.Transparency, hdr.Visible = WHITE, v2(x + 8, y + 5), 1, true

    for i = 1, n do
        local ry = y + 23 + (i - 1) * 16
        local l = ov(KB_L[i], "Text", 4)
        l.Text, l.Size, l.Font, l.Center, l.Outline = kbLabels[i], 12, 2, false, true
        l.Color, l.Position, l.Transparency, l.Visible = GRAY, v2(x + 8, ry), 1, true

        local v, tag = ov(KB_R[i], "Text", 4), kbTags[i]
        v.Text, v.Size, v.Font, v.Center, v.Outline = tag, 11, 2, false, true
        local tw = kbWidthCache[tag]
        if not tw then
            local okb, bounds = pcall(function() return v.TextBounds end)
            tw = (okb and bounds and bounds.X > 0) and floor(bounds.X + 0.5) or floor(#tag * 6.2 + 0.5)
            if okb and bounds and bounds.X > 0 then kbWidthCache[tag] = tw end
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
}
end)()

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
        maxTrackDist = math.max(maxTrackDist, e.UnlimitedDistance and math.huge or math.max(espMaxDist, 2500))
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

        local team = Module.isEntryTeammate(plr, char)
        local hp, maxHp, alive, hasHP = Module.getHealth(char, hum)
        local active = Module.isEntryActive(plr, parts)
        local trackable = active and isPartValid(hrp) and isPartValid(head)
            and char and char.Parent
            and not (strictHideTeams and team)

        local dist = 0
        if trackable then
            dist = (cameraPos - hrp.Position).Magnitude
            if dist > maxTrackDist then trackable = false end
        end

        if trackable then
            trackDamagePopup(plr, d, parts)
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
            rd.distance = dist
            rd.team = team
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
            rd.visible = needVis and isVisibleCached(d, head) or false
            rd.alpha = (espOn and e.DistanceFade) and (1 - 0.65 * clamp(dist / espNormDist, 0, 1)) or 1
            if not rd.inEsp then rd.priority = false end
            renderData[plr] = rd
        end
    end

    local wantPriority = (espOn and e.PriorityTarget) or cfg().Overlay.TargetHUD or cfg().Hitmarker.Enabled or cfg().Hitmarker.KillEffect or cfg().Vignette.KillFlash
    if not wantPriority then
        currentPriorityRd = nil
        for _, rd in pairs(renderData) do rd.priority = false end
        return
    end

    local cam = workspace.CurrentCamera
    if not cam then currentPriorityRd = nil return end
    local vp = cam.ViewportSize
    local center = vp / 2
    local best, bestScore = nil, -math.huge
    local prioNormDist = espOn and espNormDist or math.max(espNormDist, 2500)
    for plr, rd in pairs(renderData) do
        local distOk = not espOn or (rd.distance <= espMaxDist and rd.distance >= e.MinDistance)
        if not (e.HideTeammates and rd.team) and distOk then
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
    currentPriorityRd = best and renderData[best] or nil
    for plr, rd in pairs(renderData) do rd.priority = (espOn and e.PriorityTarget and plr == best and rd.inEsp) end
end

local function dynamicBounds(cam, parts)
    local xMin, yMin, xMax, yMax = math.huge, math.huge, -math.huge, -math.huge
    local validCorners = 0
    for i = 1, #DYN_NAMES do
        local p = parts[DYN_NAMES[i]]
        if isPartValid(p) then
            local cf, s = partCF(p), p.Size
            local hx, hy, hz = s.X / 2, s.Y / 2, s.Z / 2
            for sx = -1, 1, 2 do
                for sy = -1, 1, 2 do
                    for sz = -1, 1, 2 do
                        local v = cam:WorldToViewportPoint(cf:PointToWorldSpace(Vector3.new(hx * sx, hy * sy, hz * sz)))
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
            if isPartValid(hrp) and isPartValid(head) then
                local hpos, rpos = partPos(head), partPos(hrp)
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
                    if wantDot and rd.onScreen then
                        local hd = cam:WorldToViewportPoint(hpos)
                        if hd.Z > 0.25 then
                            rd.headDotScreen = v2(hd.X, hd.Y)
                            local up = partCF(head).UpVector * (head.Size.Y / 2)
                            local a = cam:WorldToViewportPoint(hpos + up)
                            local b = cam:WorldToViewportPoint(hpos - up)
                            rd.headDotR = clamp(abs(a.Y - b.Y) / 2, 2, 24)
                        end
                    end
                    if dyn and rd.onScreen and rd.distance <= 400 then
                        rd.dynL, rd.dynR, rd.dynT, rd.dynB = dynamicBounds(cam, parts)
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
    useRCF = HAS_RCF and cfg().ESP.SmoothCF

    if not needPlayers then
        ticks.esp, currentPriorityRd = false, nil
        for _, d in pairs(playersData) do
            if not d._allHidden then
                hideAll(d)
                d._allHidden, d._espHidden, d._radarHidden = true, true, true
            end
        end
        updateDamagePopups()
        return
    end

    refreshModuleChars()

    if espOn ~= ticks.esp then
        ticks.esp, ticks.val = espOn, 0
    end

    local now = clock()
    if now - ticks.val >= C.VALIDATE_INTERVAL then
        ticks.val = now
        validatePlayers()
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
                drawRadarDot(d.drawings, rd)
            elseif d.drawings and not d._radarHidden then
                ESPDraw.hideRadar(d.drawings)
                d._radarHidden = true
            end
        end
        updateDamagePopups()
        return
    end

    projectPlayers()
    updateChamsBudget()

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
                drawRadarDot(dr, rd)
            elseif not d._radarHidden then
                ESPDraw.hideRadar(dr)
                d._radarHidden = true
            end
        end
    end

    updateDamagePopups()
end

local Obj, updateObjects, destroyObjects = (function()
local state = { list = {}, custom = {}, draws = {}, last = 0, scanning = false }

local function resolvePart(inst)
    if typeof(inst) ~= "Instance" then return nil end
    if inst:IsA("BasePart") then return inst end
    if inst:IsA("Model") then
        return inst.PrimaryPart or inst:FindFirstChildWhichIsA("BasePart", true)
    end
    return nil
end

local function isPlayerPart(inst)
    for plr, d in pairs(playersData) do
        local ch = (d.parts and d.parts.Character) or getChar(plr)
        if ch and (inst == ch or inst:IsDescendantOf(ch)) then return true end
    end
    local lc = getChar(LP) or LP.Character
    return lc ~= nil and (inst == lc or inst:IsDescendantOf(lc))
end

local function hasMatchedAncestor(inst, matched)
    local p = inst.Parent
    while p and p ~= workspace do
        if matched[p] then return true end
        p = p.Parent
    end
    return false
end

local function sortObjDist(a, b) return a.dist < b.dist end

local function parseObjFilter(raw)
    local inc, exc = {}, {}
    for token in string.gmatch(string.lower(raw or ""), "[^,;]+") do
        local t = token:match("^%s*(.-)%s*$")
        if t and t ~= "" then
            local first = t:sub(1, 1)
            if (first == "-" or first == "!") and #t > 1 then
                local ex = t:sub(2):match("^%s*(.-)%s*$")
                if ex and ex ~= "" then exc[#exc + 1] = ex end
            elseif first ~= "-" and first ~= "!" then
                inc[#inc + 1] = t
            end
        end
    end
    return inc, exc
end

local function matchesObjFilter(nameLower, inc, exc)
    local ok = false
    for k = 1, #inc do
        if string.find(nameLower, inc[k], 1, true) then ok = true break end
    end
    if not ok then return false end
    for k = 1, #exc do
        if string.find(nameLower, exc[k], 1, true) then return false end
    end
    return true
end

local function scanObjects()
    if state.scanning then return end
    state.scanning = true
    local inc, exc = parseObjFilter(cfg().Objects.Filter)
    local found, matched, n = {}, {}, 0
    local cam = workspace.CurrentCamera
    if #inc > 0 then
        pcall(function()
            for i, inst in ipairs(workspace:GetDescendants()) do
                if i % 4000 == 0 then
                    task.wait()
                    if isUnloaded then error("unloaded") end
                end
                if (inst:IsA("BasePart") or inst:IsA("Model"))
                    and inst ~= cam and (not cam or not inst:IsDescendantOf(cam))
                    and inst.Name:sub(1, 7) ~= "Glupost"
                    and not hasMatchedAncestor(inst, matched)
                    and matchesObjFilter(string.lower(inst.Name), inc, exc)
                    and not isPlayerPart(inst) then
                    matched[inst] = true
                    local part = resolvePart(inst)
                    if part then
                        n += 1
                        found[n] = { part = part, text = inst.Name, dist = (part.Position - cameraPos).Magnitude }
                        if n >= 3000 then break end
                    end
                end
            end
        end)
        table.sort(found, sortObjDist)
        for i = #found, 301, -1 do found[i] = nil end
    end
    if not isUnloaded then
        state.list = found
    end
    state.scanning = false
end

local function drawObject(idx, pos, text, color, dist)
    local cam = workspace.CurrentCamera
    if not cam then return false end
    local sp = cam:WorldToViewportPoint(pos)
    if sp.Z <= 0.1 then return false end
    local e, O = cfg().ESP, cfg().Objects

    local D = state.draws[idx]
    if not D then
        D = { text = poolGet("Text"), line = poolGet("Line") }
        pcall(function() D.text.ZIndex, D.line.ZIndex = 6, 4 end)
        D.text.Center, D.text.OutlineColor = true, BLACK
        state.draws[idx] = D
    end

    local t = D.text
    local objTxt = O.ShowDistance and string.format("%s [%d]", text, math.floor(dist)) or text
    GuiOcclude.setText(t, Vector2.new(math.floor(sp.X + 0.5), math.floor(sp.Y - e.TextSize - 2 + 0.5)), objTxt, e.TextSize, FONTS[e.FontName] or 2, color, 1, e.TextOutline, true)

    local l = D.line
    if O.ShowTracer then
        local vp = cam.ViewportSize
        GuiOcclude.setLine(l, Vector2.new(vp.X / 2, vp.Y), Vector2.new(sp.X, sp.Y), color, 1, 0.6)
    else
        l.Visible = false
    end
    return true
end

local seenCustomParts = {}
local function updateObj()
    local O = cfg().Objects
    local count = 0
    if O.Enabled then
        local now = clock()
        if now - state.last >= O.Interval then
            state.last = now
            task.spawn(scanObjects)
        end
        local maxDist = O.UnlimitedDistance and math.huge or O.MaxDistance
        local hasCustom = next(state.custom) ~= nil
        if hasCustom then table.clear(seenCustomParts) end
        for inst, it in pairs(state.custom) do
            if count >= O.MaxCount then break end
            if it.part and it.part.Parent then
                if hasCustom then seenCustomParts[it.part] = true end
                local pos = partPos(it.part)
                local dist = (pos - cameraPos).Magnitude
                if dist <= maxDist and drawObject(count + 1, pos, it.text, it.color or O.Color, dist) then
                    count += 1
                end
            else
                state.custom[inst] = nil
            end
        end
        for i = 1, #state.list do
            if count >= O.MaxCount then break end
            local it = state.list[i]
            local part = it.part
            if part and part.Parent and (not hasCustom or not seenCustomParts[part]) then
                local pos = partPos(part)
                local dist = (pos - cameraPos).Magnitude
                if dist <= maxDist and drawObject(count + 1, pos, it.text, O.Color, dist) then
                    count += 1
                end
            end
        end
    end
    for i = count + 1, #state.draws do
        local D = state.draws[i]
        D.text.Visible, D.line.Visible = false, false
    end
end

local function destroyObj()
    for _, D in pairs(state.draws) do
        poolPut("Text", D.text)
        poolPut("Line", D.line)
    end
    table.clear(state.draws)
    table.clear(state.list)
    table.clear(state.custom)
end

getgenv_().GlupostObjects = {
    Add = function(inst, text, color)
        local part = resolvePart(inst)
        if part then state.custom[inst] = { part = part, text = text or inst.Name, color = color } end
    end,
    Remove = function(inst) state.custom[inst] = nil end,
    Clear = function() table.clear(state.custom) end,
}

return state, updateObj, destroyObj
end)()

local tagOrig = setmetatable({}, { __mode = "k" })

local function updateDefaultTags()
    local now = clock()
    if now - ticks.tags < 1 then return end
    ticks.tags = now
    local hide = cfg().ESP.Enabled and cfg().ESP.HideDefaultTags
    for _, d in pairs(playersData) do
        local hum = d.parts and d.parts.humanoid
        if hum and hum.Parent then
            if hide then
                if tagOrig[hum] == nil then tagOrig[hum] = hum.DisplayDistanceType end
                hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
            elseif tagOrig[hum] ~= nil then
                hum.DisplayDistanceType = tagOrig[hum]
                tagOrig[hum] = nil
            end
        end
    end
end

local function restoreTags()
    for hum, orig in pairs(tagOrig) do
        pcall(function() hum.DisplayDistanceType = orig end)
    end
    table.clear(tagOrig)
end

local WorldMod = (function()
local worldOrig = { atm = {}, postFx = {} }
local gradeFx, bloomFx, shaderBloomFx, sunRaysFx = nil, nil, nil, nil
local customSky, customAtm, customClouds = nil, nil, nil
local weatherPart, weatherEmitter, weatherEmitter2, weatherModeCur = nil, nil, nil, nil
local speedFovSmooth, appliedSpeedKick, lastWindTick = 0, 0, 0
local shaderParts, shaderDescConn, shaderScanned = {}, nil, false
local lastShaderMode, lastShaderInten, lastShaderSurf = nil, -1, nil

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
            local count = 0
            for _, inst in ipairs(workspace:GetDescendants()) do
                if isShaderPartEligible(inst, cam) then
                    applyShaderToPart(inst, targetRefl, def.forceSmooth)
                    count += 1
                    if count >= 4500 then break end
                end
            end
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
    local preset = WORLD_PRESETS[W.Preset]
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

    if W.NoShadows or fbOn or W.Shaders then
        if worldOrig.globalShadows == nil then worldOrig.globalShadows = Lighting.GlobalShadows end
        local wantShadows = (not W.NoShadows) and (not fbOn) and (W.Shaders == true)
        if Lighting.GlobalShadows ~= wantShadows then Lighting.GlobalShadows = wantShadows end
    elseif worldOrig.globalShadows ~= nil then
        Lighting.GlobalShadows = worldOrig.globalShadows
        worldOrig.globalShadows = nil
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
    worldOrig = { atm = {}, postFx = {} }
    wasFovEnabled, lastAtmScan, lastFxScan = false, 0, 0
    speedFovSmooth, appliedSpeedKick = 0, 0
    if gradeFx then safeDestroy(gradeFx) gradeFx = nil end
    if bloomFx then safeDestroy(bloomFx) bloomFx = nil end
    if sunRaysFx then safeDestroy(sunRaysFx) sunRaysFx = nil end
    if shaderBloomFx then safeDestroy(shaderBloomFx) shaderBloomFx = nil end
end

return { update = update, restore = restore }
end)()

local ThirdPerson = (function()
local tpOrig = nil
local tpChar, tpBodyParts, tpBodyConn = nil, {}, nil
local tpLastOffX, tpLastOffY, tpLastOffVec = nil, nil, nil

local function clearTpBodyCache()
    if tpBodyConn then safeDestroy(tpBodyConn) tpBodyConn = nil end
    table.clear(tpBodyParts)
    tpChar = nil
end

local function rebuildTpBodyCache(char)
    clearTpBodyCache()
    if not char then return end
    tpChar = char
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
            table.insert(tpBodyParts, p)
        end
    end
    tpBodyConn = char.DescendantAdded:Connect(function(inst)
        if inst:IsA("BasePart") and inst.Name ~= "HumanoidRootPart" then
            table.insert(tpBodyParts, inst)
        end
    end)
end

local function restore()
    clearTpBodyCache()
    if not tpOrig then return end
    pcall(function()
        LP.CameraMode = tpOrig.mode
        local curMax = LP.CameraMaxZoomDistance
        if tpOrig.minZ > curMax then LP.CameraMaxZoomDistance = math.max(tpOrig.minZ, tpOrig.maxZ) end
        LP.CameraMinZoomDistance = tpOrig.minZ
        LP.CameraMaxZoomDistance = tpOrig.maxZ
        local char = LP and LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum and tpOrig.camOff then hum.CameraOffset = tpOrig.camOff end
    end)
    tpOrig = nil
end

local function update()
    local T = cfg().ThirdPerson
    if not T.Enabled then
        if tpOrig or tpChar then restore() end
        return
    end
    local char = LP and LP.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not tpOrig then
        tpOrig = {
            mode = LP.CameraMode,
            minZ = LP.CameraMinZoomDistance,
            maxZ = LP.CameraMaxZoomDistance,
            camOff = hum and hum.CameraOffset or Vector3.new(),
        }
    end
    local dist = clamp(T.Distance or 10, 2, 26)
    local targetMax = math.max(dist, 2)
    if LP.CameraMode ~= Enum.CameraMode.Classic
        or math.abs(LP.CameraMinZoomDistance - dist) > 0.05
        or math.abs(LP.CameraMaxZoomDistance - targetMax) > 0.05 then
        pcall(function()
            LP.CameraMode = Enum.CameraMode.Classic
            if dist > LP.CameraMaxZoomDistance then LP.CameraMaxZoomDistance = targetMax end
            LP.CameraMinZoomDistance = dist
            LP.CameraMaxZoomDistance = targetMax
        end)
    end
    if hum then
        local ox, oy = T.OffsetX or 0, T.OffsetY or 0
        if ox ~= tpLastOffX or oy ~= tpLastOffY or not tpLastOffVec then
            tpLastOffX, tpLastOffY = ox, oy
            tpLastOffVec = v3(ox, oy, 0)
        end
        if hum.CameraOffset ~= tpLastOffVec then hum.CameraOffset = tpLastOffVec end
    end
    if T.ShowBody and char then
        if tpChar ~= char then rebuildTpBodyCache(char) end
        for i = #tpBodyParts, 1, -1 do
            local p = tpBodyParts[i]
            if p and p.Parent then
                if p.LocalTransparencyModifier ~= 0 then
                    p.LocalTransparencyModifier = 0
                end
            else
                table.remove(tpBodyParts, i)
            end
        end
    elseif tpChar then
        clearTpBodyCache()
    end
    local cam = workspace.CurrentCamera
    local head = char and char:FindFirstChild("Head")
    if T.ForceCamera and cam and isPartValid(head) then
        local headPos = partPos(head)
        if (cam.CFrame.Position - headPos).Magnitude < 2.2 then
            local cf = cam.CFrame
            local wish = cf.Position - cf.LookVector * dist + cf.RightVector * (T.OffsetX or 0) + cf.UpVector * (T.OffsetY or 0)
            local delta = wish - headPos
            local mag = delta.Magnitude
            if mag > 0.05 then
                table.clear(visIgnore)
                visIgnore[1] = char
                visIgnore[2] = cam
                visParams.FilterDescendantsInstances = visIgnore
                local res = rawRay(headPos, delta, visParams)
                local finalPos = res and (res.Position - (delta / mag) * math.min(0.4, mag * 0.5)) or wish
                cam.CFrame = (cf - cf.Position) + finalPos
            end
        end
    end
end

return { update = update, restore = restore }
end)()

local Aimbot = (function()
    local UP_AXIS = v3(0, 1, 0)
    local FALLBACK_RIGHT = v3(1, 0, 0)
    local NEAREST_CANDIDATES = { "Head", "UpperTorso", "Torso", "Chest", "HumanoidRootPart" }
    local AIM_BIND_NAME = "GlupostAimActuation"

    local aimTarget = nil
    local fovCircle, silentFovCircle, targetCircle, tracerLine, predDot, predLine = nil, nil, nil, nil, nil, nil
    local aimStartTime = 0
    local lastPause = 0
    local driftPhase = 0
    local jitterTime = 0
    local lastFire = 0
    local lastSilentFire = 0
    local lagUntil = 0
    local nextLagCheck = 0
    local toggleActive = false
    local silentToggleActive = false

    local cursorLocked = false
    local prevMouseBehavior = nil
    local prevMouseIcon = nil
    local changedBehavior = false
    local changedIcon = false

    local cachedKeyStr = nil
    local cachedKeyCode = nil
    local cachedSilentKeyStr = nil
    local cachedSilentKeyCode = nil
    local remX, remY = 0, 0
    local pendingAimState = nil
    local bindActive = false
    local silentCfg = {}
    local silentState = {
        active = false,
        dead = false,
        installed = false,
        unsupported = false,
        warnedUnsupported = false,
        target = nil,
        cam = nil,
        camPos = v3(0, 0, 0),
        camLook = v3(0, 0, -1),
        gravity = 196.2,
        myRootPos = nil,
        mouse = nil,
        oldNamecall = nil,
        oldIndex = nil,
        useRawMt = false,
        lastRollAt = 0,
        lastRollOk = true,
        inHook = false,
    }
    local predTrack = {
        part = nil,
        lastPos = nil,
        lastTime = 0,
        smoothVel = v3(0, 0, 0),
        prevVel = v3(0, 0, 0),
        accel = v3(0, 0, 0),
        pingMs = 60,
        lastPingPoll = 0,
    }

    local function getMouseMoveRel()
        local g = getgenv_()
        if type(mousemoverel) == "function" then return mousemoverel end
        if g and type(g.mousemoverel) == "function" then return g.mousemoverel end
        return nil
    end

    local function getMouse1Click()
        local g = getgenv_()
        if type(mouse1click) == "function" then return mouse1click end
        if g and type(g.mouse1click) == "function" then return g.mouse1click end
        return nil
    end

    local function getMouseSens()
        local ok, s = pcall(function() return UserSettings():GetService("UserGameSettings").MouseSensitivity end)
        if ok and type(s) == "number" and s > 0 then
            return clamp(s, 0.1, 5)
        end
        return 1
    end

    local function randRange(a, b)
        return a + math.random() * (b - a)
    end

    local function safeUnit(vec, fb)
        local m = vec.Magnitude
        if m < 1e-4 then return fb end
        return vec / m
    end

    local function setCursorLocked(locked, A)
        if locked then
            local wantLock = A and A.CursorLock == true
            local wantHide = A and A.HideCursor == true
            if wantLock then
                if not changedBehavior then
                    prevMouseBehavior = UIS.MouseBehavior
                    changedBehavior = true
                end
                if UIS.MouseBehavior ~= Enum.MouseBehavior.LockCenter then
                    pcall(function() UIS.MouseBehavior = Enum.MouseBehavior.LockCenter end)
                end
            elseif changedBehavior then
                pcall(function() UIS.MouseBehavior = prevMouseBehavior end)
                prevMouseBehavior = nil
                changedBehavior = false
            end
            if wantHide then
                if not changedIcon then
                    prevMouseIcon = UIS.MouseIconEnabled
                    changedIcon = true
                end
                if UIS.MouseIconEnabled ~= false then
                    pcall(function() UIS.MouseIconEnabled = false end)
                end
            elseif changedIcon then
                pcall(function() UIS.MouseIconEnabled = prevMouseIcon end)
                prevMouseIcon = nil
                changedIcon = false
            end
            cursorLocked = wantLock or wantHide
        else
            if changedBehavior and prevMouseBehavior ~= nil then
                pcall(function() UIS.MouseBehavior = prevMouseBehavior end)
            end
            if changedIcon and prevMouseIcon ~= nil then
                pcall(function() UIS.MouseIconEnabled = prevMouseIcon end)
            end
            prevMouseBehavior = nil
            prevMouseIcon = nil
            changedBehavior = false
            changedIcon = false
            cursorLocked = false
        end
    end

    local function isFirstPerson(cam)
        if cfg().ThirdPerson.Enabled then return false end
        if LP.CameraMode == Enum.CameraMode.LockFirstPerson then return true end
        local char = getChar(LP) or LP.Character
        local head = char and Module.findHead(char)
        if isPartValid(head) and (cam.CFrame.Position - partPos(head)).Magnitude < 2.2 then
            return true
        end
        if not LP.Character and UIS.MouseBehavior == Enum.MouseBehavior.LockCenter then
            return true
        end
        return false
    end

    local function shouldUseMouse(cam, A)
        local mmr = getMouseMoveRel()
        if not mmr then return false, nil end
        if A.AimMode == "Мышь (mousemoverel)" then
            return true, mmr
        elseif A.AimMode == "Камера (CFrame)" then
            return false, nil
        end
        local mb = UIS.MouseBehavior
        if mb == Enum.MouseBehavior.LockCenter or mb == Enum.MouseBehavior.LockCurrentPosition then
            return true, mmr
        end
        if isFirstPerson(cam) or cam.CameraType == Enum.CameraType.Scriptable or not LP.Character then
            return true, mmr
        end
        return false, nil
    end

    local function getFovCenter(cam, A)
        local vp = cam.ViewportSize
        local useMouse = shouldUseMouse(cam, A)
        if useMouse and A.AimMode == "Мышь (mousemoverel)" and UIS.MouseBehavior == Enum.MouseBehavior.Default then
            return UIS:GetMouseLocation()
        end
        return v2(vp.X * 0.5, vp.Y * 0.5)
    end

    local function getSilentFovCenter(cam)
        if UIS.MouseBehavior == Enum.MouseBehavior.Default then
            return UIS:GetMouseLocation()
        end
        local vp = cam.ViewportSize
        return v2(vp.X * 0.5, vp.Y * 0.5)
    end

    local function isKeyHeld(keyName, isSilent)
        if keyName == "MB1" or keyName == "MouseButton1" then
            return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
        elseif keyName == "MB2" or keyName == "MouseButton2" then
            return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        elseif keyName == "MB3" or keyName == "MouseButton3" then
            return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton3)
        end
        if isSilent then
            if cachedSilentKeyStr ~= keyName then
                cachedSilentKeyStr = keyName
                local okK, kc = pcall(function() return Enum.KeyCode[keyName] end)
                cachedSilentKeyCode = (okK and typeof(kc) == "EnumItem") and kc or nil
            end
            if cachedSilentKeyCode then
                return UIS:IsKeyDown(cachedSilentKeyCode)
            end
        else
            if cachedKeyStr ~= keyName then
                cachedKeyStr = keyName
                local okK, kc = pcall(function() return Enum.KeyCode[keyName] end)
                cachedKeyCode = (okK and typeof(kc) == "EnumItem") and kc or nil
            end
            if cachedKeyCode then
                return UIS:IsKeyDown(cachedKeyCode)
            end
        end
        return false
    end

    local function isAimKeyActive(A)
        local o = Library and Library.Options and Library.Options.KeyAim
        local keyName = (o and type(o.Value) == "string" and o.Value ~= "") and o.Value or "LeftShift"
        if A.KeyMode == "Всегда (Always)" or keyName == "None" then
            return true
        elseif A.KeyMode == "Переключение (Toggle)" then
            return toggleActive
        end
        return isKeyHeld(keyName, false)
    end

    local function isSilentKeyActive(A)
        local mode = A.SilentKeyMode or ((A.SilentAlways == false) and "Зажатие (Hold)" or "Всегда (Always)")
        local o = Library and Library.Options and Library.Options.KeySilent
        local keyName = (o and type(o.Value) == "string" and o.Value ~= "") and o.Value or "E"
        if mode == "Всегда (Always)" or keyName == "None" then
            return true
        elseif mode == "Переключение (Toggle)" then
            return silentToggleActive
        end
        return isKeyHeld(keyName, true)
    end

    local function isAimVisible(cam, char, part, A)
        if not A.WallCheck then return true end
        local origin = cam.CFrame.Position
        local delta = partPos(part) - origin
        if delta.Magnitude < 0.01 then return true end
        local smart = cfg().ESP.SmartVisCheck
        tclear(visIgnore)
        visIgnore[1] = cam
        if LP and LP.Character then visIgnore[#visIgnore + 1] = LP.Character end
        local myCustom = LP and getChar(LP)
        if myCustom and myCustom ~= (LP and LP.Character) then visIgnore[#visIgnore + 1] = myCustom end
        for _, ignName in ipairs({ "Ignore", "Effects", "Debris", "RayIgnore" }) do
            local ign = workspace:FindFirstChild(ignName)
            if ign then visIgnore[#visIgnore + 1] = ign end
        end
        visParams.FilterDescendantsInstances = visIgnore
        for _ = 1, (smart and 16 or 1) do
            local hit = rawRay(origin, delta, visParams)
            if not hit then return true end
            local inst = hit.Instance
            if inst:IsDescendantOf(char) then return true end
            if not smart or inst:IsA("Terrain") then return false end
            if inst.Transparency >= 0.3 or not inst.CanCollide then
                visIgnore[#visIgnore + 1] = inst
                visParams.FilterDescendantsInstances = visIgnore
            else
                return false
            end
        end
        local finalHit = rawRay(origin, delta, visParams)
        return finalHit == nil or finalHit.Instance:IsDescendantOf(char)
    end

    local function findNamedPart(char, partName)
        if partName == "Head" then
            return Module.findHead(char)
        elseif partName == "HumanoidRootPart" then
            return getRootPart(char)
        end
        local p = char:FindFirstChild(partName)
        if isPartValid(p) then return p end
        if partName == "UpperTorso" then
            for _, fb in ipairs({ "Torso", "Chest", "LowerTorso" }) do
                local alt = char:FindFirstChild(fb)
                if isPartValid(alt) then return alt end
            end
            local body = char:FindFirstChild("Body")
            if body then
                local bp = body:FindFirstChild("Chest") or body:FindFirstChild("Torso")
                if isPartValid(bp) then return bp end
            end
        end
        return nil
    end

    local function validTargetEntry(key, parts, A)
        if key == LP then return nil end
        local char = (parts and parts.Character) or getChar(key)
        if not char or not char.Parent then return nil end
        if A.TeamCheck and Module.isEntryTeammate(key, char) then return nil end
        local hum = (parts and parts.humanoid) or char:FindFirstChildOfClass("Humanoid")
        local _, _, alive = Module.getHealth(char, hum)
        if not alive then return nil end
        return char
    end

    local function pickPart(char, A, cam, center, fovRad, maxDist, camPos)
        if A.TargetPart == "Ближайшая (Nearest)" then
            local bestVis, bestVisD = nil, math.huge
            local bestAny, bestAnyD = nil, math.huge
            for _, name in ipairs(NEAREST_CANDIDATES) do
                local p = findNamedPart(char, name)
                if isPartValid(p) then
                    local pPos = partPos(p)
                    if (pPos - camPos).Magnitude <= maxDist then
                        local scr, on = cam:WorldToViewportPoint(pPos)
                        if on and scr.Z > 0 then
                            local d = (v2(scr.X, scr.Y) - center).Magnitude
                            if d <= fovRad then
                                if d < bestAnyD then bestAny, bestAnyD = p, d end
                                if d < bestVisD and isAimVisible(cam, char, p, A) then
                                    bestVis, bestVisD = p, d
                                end
                            end
                        end
                    end
                end
            end
            if bestVis then return bestVis, bestVisD, true end
            if not A.WallCheck and bestAny then return bestAny, bestAnyD, true end
            return nil, math.huge, false
        else
            local p = findNamedPart(char, A.TargetPart)
                or Module.findHead(char)
                or getRootPart(char)
            if not isPartValid(p) then return nil, math.huge, false end
            local pPos = partPos(p)
            if (pPos - camPos).Magnitude > maxDist then return nil, math.huge, false end
            local scr, on = cam:WorldToViewportPoint(pPos)
            if not on or scr.Z <= 0 then return nil, math.huge, false end
            local d = (v2(scr.X, scr.Y) - center).Magnitude
            if d > fovRad then return nil, math.huge, false end
            if not isAimVisible(cam, char, p, A) then return nil, math.huge, false end
            return p, d, true
        end
    end

    local function closestToFov(cam, A, overrideCenter)
        local center = overrideCenter or getFovCenter(cam, A)
        local camPos = cam.CFrame.Position
        local fovRad = clamp(A.FOV or 200, 10, 2000)
        local maxDist = clamp(A.MaxDistance or 1200, 10, 25000)
        local best, bestDist = nil, math.huge

        local seenPlrs = {}
        for key, d in pairs(playersData) do
            seenPlrs[key] = true
            local char = validTargetEntry(key, d.parts, A)
            if char then
                local part, dist2D = pickPart(char, A, cam, center, fovRad, maxDist, camPos)
                if part and dist2D < bestDist then
                    best, bestDist = part, dist2D
                end
            end
        end
        for _, plr in ipairs(Players:GetPlayers()) do
            if not seenPlrs[plr] then
                local char = validTargetEntry(plr, nil, A)
                if char then
                    local part, dist2D = pickPart(char, A, cam, center, fovRad, maxDist, camPos)
                    if part and dist2D < bestDist then
                        best, bestDist = part, dist2D
                    end
                end
            end
        end
        return best
    end

    local function pickSilentTarget(cam, A)
        silentCfg.FOV = A.SilentFOV or 180
        silentCfg.MaxDistance = A.MaxDistance or 1200
        local sp = A.SilentTargetPart
        silentCfg.TargetPart = (sp and sp ~= "Как в Аимботе" and sp ~= "") and sp or A.TargetPart
        silentCfg.TeamCheck = (A.SilentTeamCheck ~= false)
        silentCfg.WallCheck = (A.SilentWallCheck ~= false)
        return closestToFov(cam, silentCfg, getSilentFovCenter(cam))
    end

    local function humanizedDirection(camDir, desired, dt, A)
        driftPhase = driftPhase + dt * randRange(0.7, 1.6)
        local right = safeUnit(camDir:Cross(UP_AXIS), FALLBACK_RIGHT)
        if A.CurveDrift > 0 then
            desired = safeUnit(desired + right * sin(driftPhase) * math.rad(A.CurveDrift), desired)
        end

        if A.JitterX > 0 or A.JitterY > 0 then
            jitterTime = jitterTime + dt * (A.JitterFreq or 10)
            local jx = sin(jitterTime * 2 * math.pi) * math.rad(A.JitterX)
            local jy = cos(jitterTime * 2 * math.pi) * math.rad(A.JitterY)
            desired = safeUnit(desired + right * jx + UP_AXIS * jy, desired)
        end

        if A.Overshoot > 0 and math.random() < 0.02 then
            local swing = desired - camDir
            if swing.Magnitude > 1e-4 then
                desired = safeUnit(desired + swing * A.Overshoot, desired)
            end
        end

        if A.ErrorChance > 0 and math.random() < A.ErrorChance then
            local side2 = safeUnit(desired:Cross(UP_AXIS), right)
            local errAngle = math.rad(A.ErrorMagnitude * randRange(-1, 1))
            desired = safeUnit(desired + side2 * sin(errAngle), desired)
        end

        return desired
    end

    local function pollPredPing(now)
        if now - predTrack.lastPingPoll < 0.4 then return end
        predTrack.lastPingPoll = now
        local ok1, p1 = pcall(function()
            return StatsSvc.Network.ServerStatsItem["Data Ping"]:GetValue()
        end)
        local pMs = (ok1 and type(p1) == "number" and p1 > 0) and p1 or nil
        if not pMs and LP then
            local ok2, p2 = pcall(function() return LP:GetNetworkPing() * 1000 end)
            if ok2 and type(p2) == "number" and p2 > 0 then pMs = p2 end
        end
        if pMs then
            pMs = clamp(pMs, 5, 600)
            predTrack.pingMs = predTrack.pingMs + (pMs - predTrack.pingMs) * 0.45
        end
    end

    local function updatePredTrack(target, curPos, now, A)
        if not target or not curPos then
            predTrack.part = nil
            predTrack.lastPos = nil
            return
        end
        if predTrack.part ~= target or not predTrack.lastPos then
            predTrack.part = target
            predTrack.lastPos = curPos
            predTrack.lastTime = now
            local initVel = target.AssemblyLinearVelocity or target.Velocity or v3(0, 0, 0)
            if initVel.Magnitude > 140 then initVel = v3(0, 0, 0) end
            predTrack.smoothVel = initVel
            predTrack.prevVel = initVel
            predTrack.accel = v3(0, 0, 0)
            return
        end
        local el = now - predTrack.lastTime
        if el < 0.004 then return end
        if el > 0.35 then
            predTrack.lastPos = curPos
            predTrack.lastTime = now
            predTrack.accel = v3(0, 0, 0)
            return
        end
        local derivedVel = (curPos - predTrack.lastPos) / el
        local rawVel = target.AssemblyLinearVelocity or target.Velocity or derivedVel
        local chosenVel
        if A and A.PredictResolver ~= false then
            if rawVel.Magnitude > 140 or (rawVel.Magnitude > 28 and (rawVel - derivedVel).Magnitude > max(35, derivedVel.Magnitude * 1.4)) then
                chosenVel = derivedVel
            else
                chosenVel = rawVel * 0.72 + derivedVel * 0.28
            end
        else
            chosenVel = rawVel
        end
        local alpha = (chosenVel.Magnitude < 1.2) and clamp(el * 28, 0.35, 1) or clamp(el * 18, 0.15, 0.75)
        local newSmooth = predTrack.smoothVel:Lerp(chosenVel, alpha)
        local rawAccel = (newSmooth - predTrack.prevVel) / el
        local clAccel = v3(clamp(rawAccel.X, -80, 80), clamp(rawAccel.Y, -120, 120), clamp(rawAccel.Z, -80, 80))
        predTrack.accel = predTrack.accel:Lerp(clAccel, clamp(el * 10, 0.1, 0.5))
        predTrack.prevVel = predTrack.smoothVel
        predTrack.smoothVel = newSmooth
        predTrack.lastPos = curPos
        predTrack.lastTime = now
    end

    local function computePredictedPos(part, originPos, A, basePos)
        if not part or not basePos then return basePos end
        local mode = (A and A.PredictMode) or "Авто (Auto)"
        if mode == "Выкл (Off)" then
            return basePos
        end

        local vel
        local accel = v3(0, 0, 0)
        if predTrack.part == part then
            vel = predTrack.smoothVel
            accel = predTrack.accel
        else
            vel = part.AssemblyLinearVelocity or part.Velocity or v3(0, 0, 0)
        end

        local dist = (basePos - originPos).Magnitude
        local bSpeed = (A and A.BulletSpeed) or 0
        local tProj = 0
        if bSpeed > 10 then
            tProj = dist / bSpeed
            local estPos = basePos + vel * tProj
            tProj = (estPos - originPos).Magnitude / bSpeed
        end

        local tPing = 0
        if mode == "Авто (Auto)" then
            local pingMs = clamp(predTrack.pingMs or 60, 5, 500)
            local distBias = (bSpeed <= 10) and clamp(dist / 3500, 0, 0.045) or 0
            local autoBase = 0.078 + pingMs * 0.00052 + distBias
            tPing = autoBase * clamp((A and A.AutoPredictScale) or 1.0, 0.10, 2.50)
        else
            local manualBase = clamp((A and A.ManualPredict) or 0.125, 0, 0.600)
            local distAdd = ((A and A.PredictDistScale) or 0) > 0 and (dist / 1000) * 0.045 * A.PredictDistScale or 0
            tPing = manualBase + distAdd
        end

        local tTotal = tPing + tProj
        local yMult = (mode == "Ручной (Manual)") and clamp((A and A.PredictYMult) or 1.0, 0, 2.5) or 1.0
        local tY = tTotal * yMult

        local leadX, leadY, leadZ = 0, 0, 0
        if vel.Magnitude >= 1.1 then
            local t2 = tTotal * tTotal * 0.35
            local ty2 = tY * tY * 0.35
            leadX = vel.X * tTotal + 0.5 * accel.X * t2
            leadZ = vel.Z * tTotal + 0.5 * accel.Z * t2
            leadY = vel.Y * tY + 0.5 * accel.Y * ty2
        end

        local leadVec = v3(leadX, leadY, leadZ)
        if leadVec.Magnitude > 48 then
            leadVec = leadVec.Unit * 48
        end

        local dropY = 0
        local gravMult = (A and A.PredictGravity) or 0
        if tProj > 0 and gravMult > 0 then
            local grav = silentState.gravity or 196.2
            dropY = 0.5 * grav * (tProj * tProj) * clamp(gravMult, 0, 2.0)
        end

        return basePos + leadVec + v3(0, dropY, 0)
    end

    local function hideVisuals()
        if fovCircle then fovCircle.Visible = false end
        if silentFovCircle then silentFovCircle.Visible = false end
        if targetCircle then targetCircle.Visible = false end
        if tracerLine then tracerLine.Visible = false end
        if predDot then predDot.Visible = false end
        if predLine then predLine.Visible = false end
    end

    local function drawVisuals(cam, A, visTarget)
        if not A.Enabled and not A.SilentAim then
            hideVisuals()
            return
        end
        local vp = cam.ViewportSize
        local center = getFovCenter(cam, A)
        local sCenter = getSilentFovCenter(cam)

        if A.Enabled and A.ShowFOV then
            if not fovCircle then fovCircle = Drawing.new("Circle") end
            GuiOcclude.setCircle(fovCircle, center, clamp(A.FOV or 200, 10, 2000), 64, false, A.FOVColor, 0.62, 1.5)
        elseif fovCircle then
            fovCircle.Visible = false
        end

        if A.SilentAim and A.SilentShowFOV ~= false then
            if not silentFovCircle then silentFovCircle = Drawing.new("Circle") end
            local sCol = A.SilentFOVColor or rgb(105, 235, 255)
            GuiOcclude.setCircle(silentFovCircle, sCenter, clamp(A.SilentFOV or 180, 10, 2000), 64, false, sCol, 0.68, 1.5)
        elseif silentFovCircle then
            silentFovCircle.Visible = false
        end

        local drawTgt = visTarget
        if not isPartValid(drawTgt) then
            drawTgt = isPartValid(aimTarget) and aimTarget or (isPartValid(silentState.target) and silentState.target or nil)
        end

        local targetOn, scr, rawPos = false, nil, nil
        if isPartValid(drawTgt) then
            rawPos = partPos(drawTgt)
            if A.ShowTarget or A.DrawTracer or A.ShowPredictDot then
                local sp, on = cam:WorldToViewportPoint(rawPos)
                if on and sp.Z > 0 then
                    targetOn = true
                    scr = v2(sp.X, sp.Y)
                end
            end
        end

        if A.ShowTarget and targetOn then
            if not targetCircle then targetCircle = Drawing.new("Circle") end
            GuiOcclude.setCircle(targetCircle, scr, 14, 32, false, A.TargetColor, 0.85, 2)
        elseif targetCircle then
            targetCircle.Visible = false
        end

        if A.DrawTracer and targetOn then
            if not tracerLine then tracerLine = Drawing.new("Line") end
            local tStart = (A.SilentAim and not A.Enabled) and sCenter or v2(vp.X * 0.5, vp.Y)
            GuiOcclude.setLine(tracerLine, tStart, scr, A.TracerColor, 1.2, 0.55)
        elseif tracerLine then
            tracerLine.Visible = false
        end

        local predShown = false
        if A.ShowPredictDot and rawPos and A.PredictMode ~= "Выкл (Off)" then
            local predPos = computePredictedPos(drawTgt, cam.CFrame.Position, A, rawPos)
            if predPos and (predPos - rawPos).Magnitude > 0.16 then
                local psp, pon = cam:WorldToViewportPoint(predPos)
                if pon and psp.Z > 0 then
                    local p2 = v2(psp.X, psp.Y)
                    local pCol = rgb(105, 235, 255)
                    if targetOn then
                        if not predLine then predLine = Drawing.new("Line") end
                        GuiOcclude.setLine(predLine, scr, p2, pCol, 1.3, 0.72)
                    elseif predLine then
                        predLine.Visible = false
                    end
                    if not predDot then predDot = Drawing.new("Circle") end
                    GuiOcclude.setCircle(predDot, p2, 4.2, 16, true, pCol, 0.94, 1)
                    predShown = true
                end
            end
        end
        if not predShown then
            if predDot then predDot.Visible = false end
            if predLine then predLine.Visible = false end
        end
    end

    local ensureSilentHooks, restoreSilentHooks
    do
        local g = getgenv_()
        local hookMM = hookmetamethod or (g and g.hookmetamethod)
        local getNCM = getnamecallmethod or (g and g.getnamecallmethod)
        local setNCM = setnamecallmethod or (g and g.setnamecallmethod)
        local chkCaller = checkcaller or (g and g.checkcaller)
        local newCC = newcclosure or (g and g.newcclosure) or function(fn) return fn end
        local getRM = getrawmetatable or (g and g.getrawmetatable)
        local setRO = setreadonly or (g and g.setreadonly)

        local origWsRaycast = workspace and workspace.Raycast
        local origFindRay = workspace and workspace.FindPartOnRay
        local origFindRayIgnore = workspace and workspace.FindPartOnRayWithIgnoreList
        local origFindRayWhite = workspace and workspace.FindPartOnRayWithWhitelist

        local function refreshMouse()
            if silentState.mouse == nil and LP then
                local okM, m = pcall(function() return LP:GetMouse() end)
                if okM and m then silentState.mouse = m end
            end
        end

        local function passesHitChance(A)
            local hc = A.SilentHitChance or 100
            if hc >= 100 then return true end
            if hc <= 0 then return false end
            local now = clock()
            if now - silentState.lastRollAt > 0.06 then
                silentState.lastRollAt = now
                silentState.lastRollOk = (math.random() * 100) <= hc
            end
            return silentState.lastRollOk
        end

        local function getSilentTargetPos(A)
            local t = silentState.target
            if not t or t.Parent == nil then return nil, nil end
            return computePredictedPos(t, silentState.camPos, A, t.Position), t
        end

        local function isAimRayValid(origin, dir)
            if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then return false end
            local mag = dir.Magnitude
            if mag < 0.05 then return false end
            local uDir = dir / mag
            local look = silentState.camLook
            local dotLook = uDir.X * look.X + uDir.Y * look.Y + uDir.Z * look.Z
            if uDir.Y < -0.96 and look.Y > -0.65 and mag <= 14 then return false end
            if dotLook < -0.55 and mag <= 35 and (origin - silentState.camPos).Magnitude <= 35 then return false end
            if (origin - silentState.camPos).Magnitude <= 140 then return true end
            local rp = silentState.myRootPos
            if rp and (origin - rp).Magnitude <= 100 then return true end
            return false
        end

        local function methodAllows(A, kind)
            local m = A.SilentMethod or "Авто (Все)"
            if m == "Авто (Все)" then return true end
            if kind == "ray" then return m == "Только Raycast" end
            if kind == "cam" then return m == "Только Camera Ray" end
            if kind == "mouse" then return m == "Только Mouse (Hit/Target)" end
            return false
        end

        local wsRaycastProxy = newCC(function(ws, origin, dir, params, ...)
            if not silentState.dead and not silentState.inHook and silentState.active and rawRayDepth == 0
                and rawequal(ws, workspace) and not (chkCaller and chkCaller()) then
                local A = Profile and Profile.Aimbot
                if A and methodAllows(A, "ray") and isAimRayValid(origin, dir) then
                    silentState.inHook = true
                    local tPos = getSilentTargetPos(A)
                    local okChance = tPos and passesHitChance(A) or false
                    silentState.inHook = false
                    if tPos and okChance then
                        local d = tPos - origin
                        local targetDist = d.Magnitude
                        local u = (targetDist > 1e-4) and (d / targetDist) or safeUnit(dir, silentState.camLook)
                        local newDir = u * max(dir.Magnitude, targetDist + 2)
                        return origWsRaycast(ws, origin, newDir, params, ...)
                    end
                end
            end
            return origWsRaycast(ws, origin, dir, params, ...)
        end)

        local function makeFindRayProxy(origFn)
            return newCC(function(ws, ray, ...)
                if not silentState.dead and not silentState.inHook and silentState.active and rawRayDepth == 0
                    and rawequal(ws, workspace) and typeof(ray) == "Ray" and not (chkCaller and chkCaller()) then
                    local A = Profile and Profile.Aimbot
                    if A and methodAllows(A, "ray") and isAimRayValid(ray.Origin, ray.Direction) then
                        silentState.inHook = true
                        local tPos = getSilentTargetPos(A)
                        local okChance = tPos and passesHitChance(A) or false
                        silentState.inHook = false
                        if tPos and okChance then
                            local d = tPos - ray.Origin
                            local targetDist = d.Magnitude
                            local u = (targetDist > 1e-4) and (d / targetDist) or safeUnit(ray.Direction, silentState.camLook)
                            local newRay = Ray.new(ray.Origin, u * max(ray.Direction.Magnitude, targetDist + 2))
                            return origFn(ws, newRay, ...)
                        end
                    end
                end
                return origFn(ws, ray, ...)
            end)
        end
        local wsFindRayProxy = origFindRay and makeFindRayProxy(origFindRay) or nil
        local wsFindRayIgnoreProxy = origFindRayIgnore and makeFindRayProxy(origFindRayIgnore) or nil
        local wsFindRayWhiteProxy = origFindRayWhite and makeFindRayProxy(origFindRayWhite) or nil

        local function makeNamecallWrapper(getOld)
            return newCC(function(self, ...)
                local oldNC = getOld()
                if silentState.dead or silentState.inHook or not silentState.active or rawRayDepth > 0 or (chkCaller and chkCaller()) then
                    return oldNC(self, ...)
                end
                local isWs = rawequal(self, workspace)
                local isCam = (not isWs) and silentState.cam ~= nil and rawequal(self, silentState.cam)
                if not isWs and not isCam then
                    return oldNC(self, ...)
                end
                local m = getNCM and getNCM() or ""
                if isWs then
                    if m == "Raycast" or m == "raycast" then
                        local origin, dir, params = ...
                        local A = Profile and Profile.Aimbot
                        if A and methodAllows(A, "ray") and isAimRayValid(origin, dir) then
                            silentState.inHook = true
                            local tPos = getSilentTargetPos(A)
                            local okChance = tPos and passesHitChance(A) or false
                            silentState.inHook = false
                            if setNCM then setNCM(m) end
                            if tPos and okChance then
                                local d = tPos - origin
                                local targetDist = d.Magnitude
                                local u = (targetDist > 1e-4) and (d / targetDist) or safeUnit(dir, silentState.camLook)
                                local newDir = u * max(dir.Magnitude, targetDist + 2)
                                if select("#", ...) >= 3 then
                                    return oldNC(self, origin, newDir, params)
                                else
                                    return oldNC(self, origin, newDir)
                                end
                            end
                        end
                    elseif m == "FindPartOnRay" or m == "FindPartOnRayWithIgnoreList" or m == "FindPartOnRayWithWhitelist"
                        or m == "findPartOnRay" or m == "findPartOnRayWithIgnoreList" or m == "findPartOnRayWithWhitelist" then
                        local ray = ...
                        local A = Profile and Profile.Aimbot
                        if typeof(ray) == "Ray" and A and methodAllows(A, "ray") and isAimRayValid(ray.Origin, ray.Direction) then
                            silentState.inHook = true
                            local tPos = getSilentTargetPos(A)
                            local okChance = tPos and passesHitChance(A) or false
                            silentState.inHook = false
                            if setNCM then setNCM(m) end
                            if tPos and okChance then
                                local d = tPos - ray.Origin
                                local targetDist = d.Magnitude
                                local u = (targetDist > 1e-4) and (d / targetDist) or safeUnit(ray.Direction, silentState.camLook)
                                local newRay = Ray.new(ray.Origin, u * max(ray.Direction.Magnitude, targetDist + 2))
                                local nArgs = select("#", ...)
                                local a2, a3, a4 = select(2, ...)
                                if nArgs >= 4 then
                                    return oldNC(self, newRay, a2, a3, a4)
                                elseif nArgs == 3 then
                                    return oldNC(self, newRay, a2, a3)
                                elseif nArgs == 2 then
                                    return oldNC(self, newRay, a2)
                                else
                                    return oldNC(self, newRay)
                                end
                            end
                        end
                    end
                elseif isCam and (m == "ViewportPointToRay" or m == "ScreenPointToRay" or m == "viewportPointToRay" or m == "screenPointToRay") then
                    local A = Profile and Profile.Aimbot
                    local tPos = nil
                    if A and methodAllows(A, "cam") then
                        silentState.inHook = true
                        local p = getSilentTargetPos(A)
                        if p and passesHitChance(A) then tPos = p end
                        silentState.inHook = false
                    end
                    if setNCM then setNCM(m) end
                    local origRay = oldNC(self, ...)
                    if tPos and typeof(origRay) == "Ray" then
                        return Ray.new(origRay.Origin, safeUnit(tPos - origRay.Origin, origRay.Direction))
                    end
                    return origRay
                end
                return oldNC(self, ...)
            end)
        end

        local function makeIndexWrapper(getOld)
            return newCC(function(self, key)
                local oldIdx = getOld()
                if silentState.dead or silentState.inHook or not silentState.active or rawRayDepth > 0 or (chkCaller and chkCaller()) then
                    return oldIdx(self, key)
                end
                if silentState.mouse ~= nil and rawequal(self, silentState.mouse) then
                    if key == "Hit" or key == "Target" or key == "UnitRay" or key == "Origin"
                        or key == "hit" or key == "target" or key == "unitRay" or key == "origin" then
                        local A = Profile and Profile.Aimbot
                        if A and methodAllows(A, "mouse") then
                            silentState.inHook = true
                            local tPos, tPart = getSilentTargetPos(A)
                            local okChance = tPos and passesHitChance(A) or false
                            silentState.inHook = false
                            if tPos and okChance then
                                if key == "Target" or key == "target" then
                                    return tPart
                                elseif key == "Hit" or key == "hit" then
                                    local dir = safeUnit(tPos - silentState.camPos, silentState.camLook)
                                    return cfNew(tPos, tPos + dir)
                                elseif key == "Origin" or key == "origin" then
                                    local dir = safeUnit(tPos - silentState.camPos, silentState.camLook)
                                    return cfNew(silentState.camPos, silentState.camPos + dir)
                                else
                                    local dir = safeUnit(tPos - silentState.camPos, silentState.camLook)
                                    return Ray.new(silentState.camPos, dir)
                                end
                            end
                        end
                    end
                elseif rawequal(self, workspace) then
                    if (key == "Raycast" or key == "raycast") and origWsRaycast then
                        return wsRaycastProxy
                    elseif (key == "FindPartOnRay" or key == "findPartOnRay") and wsFindRayProxy then
                        return wsFindRayProxy
                    elseif (key == "FindPartOnRayWithIgnoreList" or key == "findPartOnRayWithIgnoreList") and wsFindRayIgnoreProxy then
                        return wsFindRayIgnoreProxy
                    elseif (key == "FindPartOnRayWithWhitelist" or key == "findPartOnRayWithWhitelist") and wsFindRayWhiteProxy then
                        return wsFindRayWhiteProxy
                    end
                end
                return oldIdx(self, key)
            end)
        end

        ensureSilentHooks = function(notifyOnFail)
            refreshMouse()
            if silentState.installed then return true end
            if silentState.unsupported then
                if notifyOnFail and not silentState.warnedUnsupported then
                    silentState.warnedUnsupported = true
                    pcall(function()
                        Library:Notify({
                            Title = "Silent Aim",
                            Description = "Экзекутор не поддерживает hookmetamethod — перехват пуль недоступен",
                            Time = 4,
                        })
                    end)
                end
                return false
            end

            silentState.dead = false
            local installedAny = false

            if type(hookMM) == "function" then
                if type(getNCM) == "function" then
                    local okNC = pcall(function()
                        local oldRef
                        oldRef = hookMM(game, "__namecall", makeNamecallWrapper(function() return oldRef end))
                        silentState.oldNamecall = oldRef
                    end)
                    if okNC and type(silentState.oldNamecall) == "function" then
                        installedAny = true
                    end
                end
                local okIX = pcall(function()
                    local oldRef
                    oldRef = hookMM(game, "__index", makeIndexWrapper(function() return oldRef end))
                    silentState.oldIndex = oldRef
                end)
                if okIX and type(silentState.oldIndex) == "function" then
                    installedAny = true
                end
            elseif type(getRM) == "function" and type(setRO) == "function" then
                local mt = getRM(game)
                if type(mt) == "table" then
                    local okRM = pcall(function()
                        setRO(mt, false)
                        if type(getNCM) == "function" and type(mt.__namecall) == "function" then
                            local origNC = mt.__namecall
                            silentState.oldNamecall = origNC
                            mt.__namecall = makeNamecallWrapper(function() return origNC end)
                            installedAny = true
                        end
                        if type(mt.__index) == "function" then
                            local origIX = mt.__index
                            silentState.oldIndex = origIX
                            mt.__index = makeIndexWrapper(function() return origIX end)
                            installedAny = true
                        end
                        setRO(mt, true)
                    end)
                    if okRM and installedAny then
                        silentState.useRawMt = true
                    end
                end
            end

            if installedAny then
                silentState.installed = true
                return true
            else
                silentState.unsupported = true
                if notifyOnFail and not silentState.warnedUnsupported then
                    silentState.warnedUnsupported = true
                    pcall(function()
                        Library:Notify({
                            Title = "Silent Aim",
                            Description = "Экзекутор не поддерживает hookmetamethod — перехват пуль недоступен",
                            Time = 4,
                        })
                    end)
                end
                return false
            end
        end

        restoreSilentHooks = function()
            silentState.dead = true
            silentState.active = false
            silentState.target = nil
            if not silentState.installed then return end
            if silentState.useRawMt and type(getRM) == "function" and type(setRO) == "function" then
                local mt = getRM(game)
                if type(mt) == "table" then
                    pcall(function()
                        setRO(mt, false)
                        if silentState.oldNamecall then mt.__namecall = silentState.oldNamecall end
                        if silentState.oldIndex then mt.__index = silentState.oldIndex end
                        setRO(mt, true)
                    end)
                end
            elseif type(hookMM) == "function" then
                if silentState.oldNamecall then pcall(hookMM, game, "__namecall", silentState.oldNamecall) end
                if silentState.oldIndex then pcall(hookMM, game, "__index", silentState.oldIndex) end
            end
            silentState.oldNamecall = nil
            silentState.oldIndex = nil
            silentState.installed = false
            silentState.useRawMt = false
        end
    end

    local function performActuation(st)
        local cam = workspace.CurrentCamera
        if not cam or not st or not isPartValid(st.target) then return end
        local A = cfg().Aimbot
        if not A.Enabled then return end

        local camCF = cam.CFrame
        local camPos = camCF.Position
        local targetPos = computePredictedPos(st.target, camPos, A, partPos(st.target))

        local camDir = camCF.LookVector
        local desired = safeUnit(targetPos - camPos, camDir)
        local aimAngle = math.acos(clamp(camDir:Dot(desired), -1, 1))
        if aimAngle < math.rad(A.Deadzone or 0) then
            remX, remY = 0, 0
            return
        end

        local stepDt = st.dt
        desired = humanizedDirection(camDir, desired, stepDt, A)

        local useMouse, mmr = shouldUseMouse(cam, A)
        if useMouse and mmr then
            local vp = cam.ViewportSize
            local ref = (UIS.MouseBehavior == Enum.MouseBehavior.Default and A.AimMode == "Мышь (mousemoverel)")
                and UIS:GetMouseLocation()
                or v2(vp.X * 0.5, vp.Y * 0.5)
            local scr, _ = cam:WorldToViewportPoint(camPos + desired * 500)
            local errX, errY
            if scr.Z > 0 then
                errX = scr.X - ref.X
                errY = scr.Y - ref.Y
            else
                local rel = camCF:VectorToObjectSpace(desired)
                errX = rel.X * vp.X * 0.5
                errY = -rel.Y * vp.Y * 0.5
            end
            local norm = 1080 / max(vp.Y, 360)
            local speed = clamp(1 - A.Smoothness, 0.01, 1) * A.MaxSpeed
            local sf = (A.AutoFPLock and isFirstPerson(cam))
                and 0.90
                or clamp(speed * stepDt * 18, 0.025, 1)
            local sens = getMouseSens()
            local gain = clamp(sf * 0.42 * clamp(A.MouseSens or 1, 0.2, 3) / sens, 0.005, 0.85)
            local rawDx = clamp(errX * norm * gain, -140, 140)
            local rawDy = clamp(errY * norm * gain, -140, 140)
            remX = remX + rawDx
            remY = remY + rawDy
            local moveX = (remX >= 0) and floor(remX) or math.ceil(remX)
            local moveY = (remY >= 0) and floor(remY) or math.ceil(remY)
            remX = remX - moveX
            remY = remY - moveY
            if moveX ~= 0 or moveY ~= 0 then
                pcall(mmr, moveX, moveY)
            end
        else
            remX, remY = 0, 0
            if A.AutoFPLock and isFirstPerson(cam) then
                cam.CFrame = cfNew(camPos, camPos + desired)
            else
                local sf = clamp(clamp(1 - A.Smoothness, 0.01, 1) * A.MaxSpeed * stepDt * 15, 0.005, 1)
                cam.CFrame = cfNew(camPos, camPos + safeUnit(camDir:Lerp(desired, sf), desired))
            end
        end
    end

    local function ensureBound(wantBind)
        if wantBind and not bindActive then
            local ok = pcall(function()
                RunService:BindToRenderStep(AIM_BIND_NAME, Enum.RenderPriority.Last.Value + 5, function()
                    if isUnloaded or not pendingAimState then return end
                    local st = pendingAimState
                    pendingAimState = nil
                    performActuation(st)
                end)
            end)
            bindActive = ok
        elseif not wantBind and bindActive then
            pcall(function() RunService:UnbindFromRenderStep(AIM_BIND_NAME) end)
            bindActive = false
            pendingAimState = nil
        end
    end

    local function update(dt)
        local A = cfg().Aimbot
        local cam = workspace.CurrentCamera
        if not cam then
            silentState.active = false
            silentState.target = nil
            pendingAimState = nil
            remX, remY = 0, 0
            setCursorLocked(false, A)
            hideVisuals()
            return
        end

        silentState.cam = cam
        silentState.gravity = workspace.Gravity or 196.2

        local aimEnabled = (A.Enabled == true)
        local silentEnabled = (A.SilentAim == true)
        local anyEnabled = aimEnabled or silentEnabled

        if (not aimEnabled) or (A.KeyMode ~= "Переключение (Toggle)") then
            toggleActive = false
        end
        local sKeyMode = A.SilentKeyMode or ((A.SilentAlways == false) and "Зажатие (Hold)" or "Всегда (Always)")
        if (not silentEnabled) or (sKeyMode ~= "Переключение (Toggle)") then
            silentToggleActive = false
        end

        local menuOpen = (Library and Library._window and Library._window._visible) == true
        local myChar = (LP and getChar(LP)) or (LP and LP.Character)
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        local selfDead = (myHum ~= nil and myHum.MaxHealth > 0 and myHum.Health <= 0)
        local blocked = (not anyEnabled) or menuOpen or selfDead or (UIS:GetFocusedTextBox() ~= nil) or ((Library and Library._listeningKey) == true)

        if anyEnabled and not menuOpen then
            refreshModuleChars()
        end

        local aimActive = aimEnabled and (not blocked) and isAimKeyActive(A)
        local silentActive = silentEnabled and (not blocked) and isSilentKeyActive(A)

        if silentEnabled and not blocked then
            ensureSilentHooks(true)
        else
            silentState.active = false
            silentState.target = nil
        end

        if (not aimActive) and (not silentActive) then
            aimTarget = nil
            silentState.active = false
            silentState.target = nil
            predTrack.part = nil
            predTrack.lastPos = nil
            pendingAimState = nil
            lastPause = 0
            lagUntil = 0
            remX, remY = 0, 0
            setCursorLocked(false, A)
            ensureBound(false)
            drawVisuals(cam, A, nil)
            return
        end

        local nowFrame = clock()
        pollPredPing(nowFrame)

        local camCF = cam.CFrame
        silentState.camPos = camCF.Position
        silentState.camLook = camCF.LookVector
        local myRt = myChar and getRootPart(myChar)
        silentState.myRootPos = isPartValid(myRt) and partPos(myRt) or nil

        local trackedThisFrame = nil
        if silentActive then
            local newSilent = pickSilentTarget(cam, A)
            if isPartValid(newSilent) then
                silentState.target = newSilent
                silentState.active = true
                updatePredTrack(newSilent, partPos(newSilent), nowFrame, A)
                trackedThisFrame = newSilent
                if A.SilentAutoFire and (nowFrame - lastSilentFire) >= (A.SilentFireRate or 0.1) then
                    local tool = myChar and myChar:FindFirstChildOfClass("Tool")
                    if tool then
                        pcall(function() tool:Activate() end)
                    else
                        local m1 = getMouse1Click()
                        if m1 then pcall(m1) end
                    end
                    lastSilentFire = nowFrame
                end
            else
                silentState.active = false
                silentState.target = nil
            end
        else
            silentState.active = false
            silentState.target = nil
        end

        if not aimActive then
            aimTarget = nil
            pendingAimState = nil
            lastPause = 0
            lagUntil = 0
            remX, remY = 0, 0
            setCursorLocked(false, A)
            ensureBound(false)
            if not trackedThisFrame then
                predTrack.part = nil
                predTrack.lastPos = nil
            end
            drawVisuals(cam, A, silentState.target)
            return
        end

        ensureBound(true)
        local newTarget = closestToFov(cam, A)
        if not isPartValid(newTarget) then
            aimTarget = nil
            pendingAimState = nil
            lastPause = 0
            remX, remY = 0, 0
            setCursorLocked(false, A)
            if not trackedThisFrame then
                predTrack.part = nil
                predTrack.lastPos = nil
            end
            drawVisuals(cam, A, silentState.target)
            return
        end

        if newTarget ~= aimTarget then
            aimTarget = newTarget
            aimStartTime = nowFrame
            lastPause = 0
            remX, remY = 0, 0
        end

        if trackedThisFrame ~= newTarget then
            updatePredTrack(newTarget, partPos(newTarget), nowFrame, A)
        end

        setCursorLocked(true, A)
        drawVisuals(cam, A, aimTarget)

        local now = nowFrame
        if (now - aimStartTime) * 1000 < (A.DelayMs or 0) then
            pendingAimState = nil
            return
        end

        if A.LagSpike then
            if now < lagUntil then pendingAimState = nil return end
            if now >= nextLagCheck then
                nextLagCheck = now + 0.15
                if math.random() < 0.06 then
                    lagUntil = now + clamp(A.LagDuration or 0.2, 0.05, 1)
                    pendingAimState = nil
                    return
                end
            end
        end

        if lastPause == 0 and A.MicroPause > 0 and math.random() < A.MicroPause * 0.02 then
            lastPause = now
        end
        if lastPause > 0 then
            if now - lastPause < randRange(0.03, 0.12) then
                pendingAimState = nil
                return
            end
            lastPause = 0
        end

        local stepDt = min(dt or 0.016, 0.1)
        local st = { target = aimTarget, dt = stepDt }
        if bindActive then
            pendingAimState = st
        else
            performActuation(st)
        end

        if A.AutoFire and (now - lastFire) >= (A.FireRate or 0.1) then
            local canShoot = false
            if isPartValid(aimTarget) then
                local tPos = partPos(aimTarget)
                local dir = safeUnit(tPos - camCF.Position, camCF.LookVector)
                local ang = math.acos(clamp(camCF.LookVector:Dot(dir), -1, 1))
                if ang <= math.rad(2.5) then
                    canShoot = true
                else
                    local sp, on = cam:WorldToViewportPoint(tPos)
                    if on and sp.Z > 0 and (v2(sp.X, sp.Y) - getFovCenter(cam, A)).Magnitude <= 24 then
                        canShoot = true
                    end
                end
            end
            if canShoot then
                local tool = myChar and myChar:FindFirstChildOfClass("Tool")
                if tool then
                    pcall(function() tool:Activate() end)
                else
                    local m1 = getMouse1Click()
                    if m1 then pcall(m1) end
                end
                lastFire = now
            end
        end
    end

    local function toggleState()
        toggleActive = not toggleActive
    end

    local function toggleSilentState()
        silentToggleActive = not silentToggleActive
    end

    local function cleanup()
        aimTarget = nil
        silentState.active = false
        silentState.target = nil
        predTrack.part = nil
        predTrack.lastPos = nil
        predTrack.smoothVel = v3(0, 0, 0)
        predTrack.accel = v3(0, 0, 0)
        pendingAimState = nil
        lastPause = 0
        lagUntil = 0
        remX, remY = 0, 0
        toggleActive = false
        silentToggleActive = false
        ensureBound(false)
        setCursorLocked(false, cfg().Aimbot)
        safeDestroy(fovCircle); fovCircle = nil
        safeDestroy(silentFovCircle); silentFovCircle = nil
        safeDestroy(targetCircle); targetCircle = nil
        safeDestroy(tracerLine); tracerLine = nil
        safeDestroy(predDot); predDot = nil
        safeDestroy(predLine); predLine = nil
        if isUnloaded or cleaned then
            restoreSilentHooks()
        end
    end

    return {
        update = update,
        toggleState = toggleState,
        toggleSilentState = toggleSilentState,
        cleanup = cleanup,
        getTarget = function() return aimTarget or silentState.target end,
    }
end)()

local Movement = (function()
    local ZERO_VEC = v3(0, 0, 0)
    local UP_AXIS = v3(0, 1, 0)
    local PI, TWO_PI = math.pi, math.pi * 2

    local movRayParams = RaycastParams.new()
    movRayParams.FilterType = Enum.RaycastFilterType.Exclude
    movRayParams.IgnoreWater = true
    local movRayIgnore = {}

    local mmrChecked, mmrFn = false, nil
    local function getMmr()
        if mmrChecked then return mmrFn end
        mmrChecked = true
        if type(mousemoverel) == "function" then
            mmrFn = mousemoverel
        else
            local g = getgenv_()
            if g and type(g.mousemoverel) == "function" then mmrFn = g.mousemoverel end
        end
        return mmrFn
    end

    local origWalkSpeed, speedHum = nil, nil
    local origJumpPower, origJumpHeight, jumpHum = nil, nil, nil
    local origGravity = nil
    local origPlatformStand, flyHum = nil, nil
    local flyCurVel = ZERO_VEC
    local noclipChar, noclipParts, noclipOrig, noclipDescConn = nil, {}, {}, nil
    local stepConn = nil

    local physSpace, physW = false, false
    local simSendingKey = false
    local simSpaceIgnore, simWIgnore = false, false
    local simHeldA, simHeldD = false, false
    local simWReleased = false

    local wasGrounded = false
    local groundedAt = 0
    local hopDelay = 0
    local lastHopAt = 0
    local lastCamYaw = nil
    local yawAccum = 0
    local strafeHoldUntil = 0
    local zigzagPhase = 0

    local lastDashAt = 0
    local dashUntil = 0
    local dashDir = ZERO_VEC
    local lastSafeCF = nil

    local function getKeyFns()
        local g = getgenv_()
        local kp = (type(keypress) == "function" and keypress) or (g and type(g.keypress) == "function" and g.keypress) or nil
        local kr = (type(keyrelease) == "function" and keyrelease) or (g and type(g.keyrelease) == "function" and g.keyrelease) or nil
        return kp, kr
    end

    local function sendVk(vkCode, down)
        local kp, kr = getKeyFns()
        if not (kp and kr) then return false end
        simSendingKey = true
        pcall(down and kp or kr, vkCode)
        simSendingKey = false
        return true
    end

    local function setStrafeKey(dir, hum)
        local kp, kr = getKeyFns()
        if kp and kr then
            if dir == -1 then
                if simHeldD then
                    simSendingKey = true; pcall(kr, 0x44); simSendingKey = false
                    simHeldD = false
                end
                if not simHeldA then
                    simSendingKey = true; pcall(kp, 0x41); simSendingKey = false
                    simHeldA = true
                end
            elseif dir == 1 then
                if simHeldA then
                    simSendingKey = true; pcall(kr, 0x41); simSendingKey = false
                    simHeldA = false
                end
                if not simHeldD then
                    simSendingKey = true; pcall(kp, 0x44); simSendingKey = false
                    simHeldD = true
                end
            else
                if simHeldA then
                    simSendingKey = true; pcall(kr, 0x41); simSendingKey = false
                    simHeldA = false
                end
                if simHeldD then
                    simSendingKey = true; pcall(kr, 0x44); simSendingKey = false
                    simHeldD = false
                end
            end
        elseif hum and hum.Parent and dir ~= 0 then
            pcall(hum.Move, hum, v3(dir, 0, 0), true)
        else
            simHeldA, simHeldD = false, false
        end
    end

    local function setBhopWReleased(release)
        if release then
            if not simWReleased and physW then
                local kp, kr = getKeyFns()
                if kp and kr then
                    simWIgnore = true
                    simSendingKey = true; pcall(kr, 0x57); simSendingKey = false
                    simWReleased = true
                    simWIgnore = false
                end
            end
        elseif simWReleased then
            if physW and not UIS:GetFocusedTextBox() then
                local kp, _ = getKeyFns()
                if kp then
                    simWIgnore = true
                    simSendingKey = true; pcall(kp, 0x57); simSendingKey = false
                    simWIgnore = false
                end
            end
            simWReleased = false
        end
    end

    local function rebuildNoClipCache(char)
        if noclipDescConn then safeDestroy(noclipDescConn); noclipDescConn = nil end
        tclear(noclipParts)
        noclipChar = char
        if not char then return end
        for _, inst in ipairs(char:GetDescendants()) do
            if inst:IsA("BasePart") then
                tinsert(noclipParts, inst)
            end
        end
        noclipDescConn = char.DescendantAdded:Connect(function(inst)
            if inst:IsA("BasePart") then
                tinsert(noclipParts, inst)
            end
        end)
    end

    local function restoreNoClip()
        for part, orig in pairs(noclipOrig) do
            if part and part.Parent then
                pcall(function() part.CanCollide = orig end)
            end
        end
        tclear(noclipOrig)
        if noclipDescConn then safeDestroy(noclipDescConn); noclipDescConn = nil end
        tclear(noclipParts)
        noclipChar = nil
    end

    local function applyNoClipStep(char)
        if not char then return end
        if noclipChar ~= char then rebuildNoClipCache(char) end
        for i = #noclipParts, 1, -1 do
            local p = noclipParts[i]
            if p and p.Parent then
                if noclipOrig[p] == nil then
                    noclipOrig[p] = p.CanCollide
                end
                if p.CanCollide then
                    p.CanCollide = false
                end
            else
                noclipOrig[p] = nil
                tremove(noclipParts, i)
            end
        end
    end

    local function syncStepConn(needStep)
        if needStep and not stepConn then
            stepConn = RunService.Stepped:Connect(function()
                if isUnloaded then return end
                local M = cfg().Movement
                if not M then return end
                local char = LP and LP.Character
                if M.FlyEnabled and M.FlyMode == "CFrame (Обход)" and char then
                    local hrp = char:FindFirstChild("HumanoidRootPart")
                    if hrp and hrp.Parent then
                        hrp.AssemblyLinearVelocity = ZERO_VEC
                        hrp.AssemblyAngularVelocity = ZERO_VEC
                    end
                end
                if M.NoClip or (M.FlyEnabled and M.FlyNoClip) then
                    if char then applyNoClipStep(char) end
                elseif noclipChar or next(noclipOrig) ~= nil then
                    restoreNoClip()
                end
            end)
        elseif not needStep and stepConn then
            safeDestroy(stepConn)
            stepConn = nil
            if noclipChar or next(noclipOrig) ~= nil then
                restoreNoClip()
            end
        end
    end

    local function restoreFly(hum, hrp)
        local targetHum = hum or flyHum
        if targetHum and targetHum.Parent and origPlatformStand ~= nil then
            pcall(function() targetHum.PlatformStand = origPlatformStand end)
        end
        if hrp and hrp.Parent and flyHum then
            pcall(function()
                hrp.AssemblyLinearVelocity = ZERO_VEC
                hrp.AssemblyAngularVelocity = ZERO_VEC
            end)
        end
        origPlatformStand, flyHum, flyCurVel = nil, nil, ZERO_VEC
    end

    local function restoreSpeed(hum)
        local targetHum = hum or speedHum
        if targetHum and targetHum.Parent and origWalkSpeed ~= nil then
            pcall(function() targetHum.WalkSpeed = origWalkSpeed end)
        end
        origWalkSpeed, speedHum = nil, nil
    end

    local function restoreJump(hum)
        local targetHum = hum or jumpHum
        if targetHum and targetHum.Parent then
            pcall(function()
                if origJumpPower ~= nil then targetHum.JumpPower = origJumpPower end
                if origJumpHeight ~= nil then targetHum.JumpHeight = origJumpHeight end
            end)
        end
        origJumpPower, origJumpHeight, jumpHum = nil, nil, nil
    end

    local function restoreGravity()
        if origGravity ~= nil then
            pcall(function() workspace.Gravity = origGravity end)
            origGravity = nil
        end
    end

    local function rollHopDelay(timing)
        if timing == "Легит (90%)" then
            if math.random() <= 0.90 then return 0 end
            return 0.014 + math.random() * 0.024
        elseif timing == "Случайный (80%)" then
            if math.random() <= 0.80 then return 0 end
            return 0.008 + math.random() * 0.048
        end
        return 0
    end

    local function wrapAngle(a)
        while a > PI do a -= TWO_PI end
        while a < -PI do a += TWO_PI end
        return a
    end

    local function camMoveDir(cam, includeY, typing, allowWHeld)
        if typing then return ZERO_VEC end
        local look = cam and cam.CFrame.LookVector or v3(0, 0, -1)
        local right = cam and cam.CFrame.RightVector or v3(1, 0, 0)
        if not includeY then
            local fx, fz = look.X, look.Z
            local fl = sqrt(fx * fx + fz * fz)
            look = fl > 1e-4 and v3(fx / fl, 0, fz / fl) or v3(0, 0, -1)
            local rx, rz = right.X, right.Z
            local rl = sqrt(rx * rx + rz * rz)
            right = rl > 1e-4 and v3(rx / rl, 0, rz / rl) or v3(1, 0, 0)
        end
        local dir = ZERO_VEC
        if UIS:IsKeyDown(Enum.KeyCode.W) or (allowWHeld and physW) then dir += look end
        if UIS:IsKeyDown(Enum.KeyCode.S) then dir -= look end
        if UIS:IsKeyDown(Enum.KeyCode.D) then dir += right end
        if UIS:IsKeyDown(Enum.KeyCode.A) then dir -= right end
        if includeY then
            if UIS:IsKeyDown(Enum.KeyCode.Space) or UIS:IsKeyDown(Enum.KeyCode.E) then dir += UP_AXIS end
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.Q) then dir -= UP_AXIS end
        end
        local mag = dir.Magnitude
        return mag > 1e-4 and (dir / mag) or ZERO_VEC
    end

    local function wallSafeStep(char, cam, origin, dir, dist)
        if dist <= 0.001 then return 0 end
        tclear(movRayIgnore)
        movRayIgnore[1] = char
        if cam then movRayIgnore[2] = cam end
        movRayParams.FilterDescendantsInstances = movRayIgnore
        local res = rawRay(origin, dir * (dist + 1.45), movRayParams)
        if res and res.Instance and res.Instance.CanCollide then
            return max(0, res.Distance - 1.35)
        end
        return dist
    end

    local function triggerBhopJump(hum, M)
        lastHopAt = clock()
        hum.Jump = true
        if hum.FloorMaterial ~= Enum.Material.Air then
            pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
        end
        if M.BhopTapSpace then
            simSpaceIgnore = true
            if sendVk(0x20, true) then
                task.delay(0.025, function()
                    sendVk(0x20, false)
                    task.delay(0.02, function()
                        simSpaceIgnore = false
                        if not UIS:IsKeyDown(Enum.KeyCode.Space) then
                            physSpace = false
                        end
                    end)
                end)
            else
                simSpaceIgnore = false
            end
        end
    end

    local function triggerDash()
        local M = cfg().Movement
        if not (M and M.DashEnabled) or M.FlyEnabled then return end
        local now = clock()
        if now - lastDashAt < clamp(M.DashCooldown or 0.8, 0.15, 5.0) then return end
        local char = LP and LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local cam = workspace.CurrentCamera
        if not (hum and hum.Parent and hrp and hrp.Parent and hum.Health > 0 and cam) then return end
        local dir = camMoveDir(cam, false, false, true)
        if dir.Magnitude < 0.05 then
            local lv = cam.CFrame.LookVector
            local xz = v3(lv.X, 0, lv.Z)
            dir = xz.Magnitude > 1e-4 and (xz / xz.Magnitude) or hrp.CFrame.LookVector
        end
        lastDashAt = now
        dashUntil = now + 0.13
        dashDir = dir
        hrp.AssemblyLinearVelocity = dir * clamp(M.DashPower or 68, 20, 180) + v3(0, 12, 0)
    end

    local function triggerClickTP()
        local M = cfg().Movement
        if not (M and M.ClickTPEnabled) then return end
        local char = LP and LP.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local cam = workspace.CurrentCamera
        if not (hrp and hrp.Parent and cam) then return end
        local mp = UIS:GetMouseLocation()
        local ray = cam:ViewportPointToRay(mp.X, mp.Y)
        tclear(movRayIgnore)
        movRayIgnore[1] = char
        movRayIgnore[2] = cam
        movRayParams.FilterDescendantsInstances = movRayIgnore
        local res = rawRay(ray.Origin, ray.Direction * 1500, movRayParams)
        if res and res.Position then
            local rot = hrp.CFrame - hrp.CFrame.Position
            hrp.AssemblyLinearVelocity = ZERO_VEC
            hrp.AssemblyAngularVelocity = ZERO_VEC
            hrp.CFrame = cfNew(res.Position + v3(0, 3.2, 0)) * rot
        end
    end

    local function onInputBegan(inp)
        if isUnloaded or simSendingKey then return end
        local kc = inp.KeyCode
        if not simSpaceIgnore and kc == Enum.KeyCode.Space then
            physSpace = true
            local M = cfg().Movement
            if M and M.InfJump and not M.FlyEnabled then
                local char = LP and LP.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then
                    hum:ChangeState(Enum.HumanoidStateType.Jumping)
                end
            end
        elseif not simWIgnore and kc == Enum.KeyCode.W then
            physW = true
        end
    end

    local function onInputEnded(inp)
        if isUnloaded or simSendingKey then return end
        local kc = inp.KeyCode
        if not simSpaceIgnore and kc == Enum.KeyCode.Space then
            physSpace = false
        elseif not simWIgnore and kc == Enum.KeyCode.W then
            physW = false
            simWReleased = false
        end
    end

    local function update(dt)
        local M = cfg().Movement
        if not M then return end

        local now = clock()
        local anyActive = M.FlyEnabled or M.SpeedEnabled or M.TPSpeedEnabled or M.NoClip
            or M.JumpEnabled or M.GravityEnabled or M.BhopEnabled
            or M.SpiderEnabled or M.AntiVoid or M.NoSlowdown or (now <= dashUntil)
        local hasPending = (origGravity ~= nil) or (origWalkSpeed ~= nil) or (origJumpPower ~= nil)
            or (origJumpHeight ~= nil) or (flyHum ~= nil) or (noclipChar ~= nil)
            or simHeldA or simHeldD or simWReleased or (stepConn ~= nil)
        if not anyActive and not hasPending then
            return
        end

        syncStepConn(M.NoClip or (M.FlyEnabled and (M.FlyNoClip or M.FlyMode == "CFrame (Обход)")))

        local char = LP and LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        local cam = workspace.CurrentCamera
        local typing = UIS:GetFocusedTextBox() ~= nil
        local menuOpen = Library and Library._window and Library._window._visible
        local stepDt = clamp(dt or 0.016, 0.001, 0.06)

        if M.GravityEnabled then
            if origGravity == nil then origGravity = workspace.Gravity end
            local targetG = clamp(M.Gravity or 196.2, 0, 500)
            if abs(workspace.Gravity - targetG) > 0.05 then
                workspace.Gravity = targetG
            end
        elseif origGravity ~= nil then
            restoreGravity()
        end

        if not (hum and hum.Parent and hrp and hrp.Parent and hum.Health > 0) then
            restoreFly(nil, nil)
            restoreSpeed(nil)
            restoreJump(nil)
            setStrafeKey(0, nil)
            setBhopWReleased(false)
            lastCamYaw, yawAccum = nil, 0
            wasGrounded = false
            return
        end

        local curVel = hrp.AssemblyLinearVelocity
        if M.AntiVoid then
            local voidLimit = (workspace.FallenPartsDestroyHeight or -500) + 32
            if hum.FloorMaterial ~= Enum.Material.Air and curVel.Y > -6 and hrp.Position.Y > voidLimit + 25 then
                lastSafeCF = hrp.CFrame
            end
            if hrp.Position.Y < voidLimit and lastSafeCF then
                hrp.AssemblyLinearVelocity = ZERO_VEC
                hrp.AssemblyAngularVelocity = ZERO_VEC
                hrp.CFrame = lastSafeCF + v3(0, 3, 0)
                return
            end
        end

        if speedHum and speedHum ~= hum then restoreSpeed(speedHum) end
        if M.SpeedEnabled then
            local spd = clamp(M.SpeedValue or 32, 4, 250)
            if M.SpeedMode == "Velocity (Обход WalkSpeed)" then
                if origWalkSpeed ~= nil then restoreSpeed(hum) end
                if not M.FlyEnabled and not typing then
                    local md = hum.MoveDirection
                    local dir = v3(md.X, 0, md.Z)
                    if dir.Magnitude > 0.05 then
                        dir = dir / dir.Magnitude
                    elseif not menuOpen then
                        dir = camMoveDir(cam, false, false, true)
                    else
                        dir = ZERO_VEC
                    end
                    if dir.Magnitude > 0.05 and clock() > dashUntil then
                        hrp.AssemblyLinearVelocity = v3(dir.X * spd, curVel.Y, dir.Z * spd)
                    end
                end
            else
                if speedHum ~= hum or origWalkSpeed == nil then
                    speedHum = hum
                    origWalkSpeed = hum.WalkSpeed
                end
                if abs(hum.WalkSpeed - spd) > 0.05 then
                    hum.WalkSpeed = spd
                end
            end
        else
            if origWalkSpeed ~= nil then
                restoreSpeed(hum)
            end
            if M.NoSlowdown and hum.WalkSpeed > 0.1 and hum.WalkSpeed < 16 then
                hum.WalkSpeed = 16
            end
        end

        if jumpHum and jumpHum ~= hum then restoreJump(jumpHum) end
        if M.JumpEnabled then
            if jumpHum ~= hum or origJumpPower == nil then
                jumpHum = hum
                origJumpPower = hum.JumpPower
                origJumpHeight = hum.JumpHeight
            end
            local jp = clamp(M.JumpPower or 75, 20, 350)
            if hum.UseJumpPower ~= false then
                if abs(hum.JumpPower - jp) > 0.1 then
                    hum.JumpPower = jp
                end
            else
                local g = max(workspace.Gravity or 196.2, 10)
                local targetH = clamp((jp * jp) / (2 * g), 1, 250)
                if abs(hum.JumpHeight - targetH) > 0.05 then
                    hum.JumpHeight = targetH
                end
            end
        elseif origJumpPower ~= nil or origJumpHeight ~= nil then
            restoreJump(hum)
        end

        if flyHum and flyHum ~= hum then restoreFly(flyHum, nil) end
        if M.FlyEnabled then
            if flyHum ~= hum or origPlatformStand == nil then
                flyHum = hum
                origPlatformStand = hum.PlatformStand
                flyCurVel = ZERO_VEC
            end
            if not hum.PlatformStand then hum.PlatformStand = true end
            local dir = camMoveDir(cam, true, typing or menuOpen, false)
            local spd = clamp(M.FlySpeed or 52, 8, 300)
            if M.FlyBoost and not typing and not menuOpen and UIS:IsKeyDown(Enum.KeyCode.LeftShift) then
                spd *= clamp(M.FlyBoostMult or 1.8, 1.1, 4.0)
            end
            local targetVel = dir.Magnitude > 0.01 and (dir * spd) or ZERO_VEC
            if M.FlyMode == "CFrame (Обход)" then
                hrp.AssemblyLinearVelocity = ZERO_VEC
                hrp.AssemblyAngularVelocity = ZERO_VEC
                if dir.Magnitude > 0.01 then
                    local dist = spd * stepDt
                    if not M.FlyNoClip and not M.NoClip then
                        dist = wallSafeStep(char, cam, hrp.Position, dir, dist)
                    end
                    if dist > 0.001 then
                        hrp.CFrame = hrp.CFrame + dir * dist
                    end
                end
            else
                hrp.AssemblyAngularVelocity = ZERO_VEC
                if M.FlySmooth then
                    local alpha = clamp(stepDt * 16, 0, 1)
                    flyCurVel = flyCurVel:Lerp(targetVel, alpha)
                    hrp.AssemblyLinearVelocity = dir.Magnitude > 0.01 and flyCurVel or (flyCurVel * 0.85 + v3(0, 0.05, 0))
                else
                    hrp.AssemblyLinearVelocity = dir.Magnitude > 0.01 and targetVel or v3(0, 0.05, 0)
                end
            end
        elseif flyHum ~= nil then
            restoreFly(hum, hrp)
        end

        if clock() <= dashUntil and not M.FlyEnabled then
            local p = clamp(M.DashPower or 68, 20, 180)
            local dStep = wallSafeStep(char, cam, hrp.Position, dashDir, p * 0.25 * stepDt)
            if dStep > 0.001 then
                hrp.CFrame = hrp.CFrame + dashDir * dStep
            end
        end

        if M.TPSpeedEnabled and not M.FlyEnabled and not typing then
            local md = hum.MoveDirection
            local moveXZ = v3(md.X, 0, md.Z)
            if moveXZ.Magnitude > 0.05 then
                moveXZ = moveXZ / moveXZ.Magnitude
            elseif not menuOpen then
                moveXZ = camMoveDir(cam, false, false, true)
            else
                moveXZ = ZERO_VEC
            end
            if moveXZ.Magnitude > 0.05 then
                local dist = clamp(M.TPSpeedValue or 36, 4, 250) * stepDt
                if M.TPWallCheck and not M.NoClip then
                    dist = wallSafeStep(char, cam, hrp.Position, moveXZ, dist)
                end
                if dist > 0.001 then
                    hrp.CFrame = hrp.CFrame + moveXZ * dist
                end
            end
        end

        if M.SpiderEnabled and not M.FlyEnabled and not M.NoClip and not typing and not menuOpen then
            if UIS:IsKeyDown(Enum.KeyCode.W) or hum.MoveDirection.Magnitude > 0.1 then
                local lookXZ = v3(cam and cam.CFrame.LookVector.X or 0, 0, cam and cam.CFrame.LookVector.Z or -1)
                if lookXZ.Magnitude > 1e-4 then
                    lookXZ = lookXZ / lookXZ.Magnitude
                    tclear(movRayIgnore)
                    movRayIgnore[1] = char
                    if cam then movRayIgnore[2] = cam end
                    movRayParams.FilterDescendantsInstances = movRayIgnore
                    local hit = rawRay(hrp.Position, lookXZ * 2.5, movRayParams)
                    if hit and hit.Instance and hit.Instance.CanCollide and abs(hit.Normal.Y) < 0.45 then
                        local vNow = hrp.AssemblyLinearVelocity
                        hrp.AssemblyLinearVelocity = v3(vNow.X, clamp(M.SpiderSpeed or 32, 10, 80), vNow.Z)
                    end
                end
            end
        end

        -- Pure CS-Clone BunnyHop (NO artificial WalkSpeed / velocity / CFrame boost)
        local spaceHeld = physSpace or ((not simSpaceIgnore) and not typing and UIS:IsKeyDown(Enum.KeyCode.Space))
        local bhopActive = M.BhopEnabled and (not M.FlyEnabled) and (not typing) and (not menuOpen)
            and ((not M.BhopRequireSpace) or spaceHeld)

        if bhopActive then
            local st = hum:GetState()
            local grounded = (hum.FloorMaterial ~= Enum.Material.Air)
                or st == Enum.HumanoidStateType.Running
                or st == Enum.HumanoidStateType.Landed
                or st == Enum.HumanoidStateType.RunningNoPhysics
            local nowHop = clock()

            if grounded then
                setStrafeKey(0, hum)
                setBhopWReleased(false)
                yawAccum = 0
                if not wasGrounded then
                    wasGrounded = true
                    groundedAt = nowHop
                    hopDelay = rollHopDelay(M.BhopTiming)
                end
                if nowHop - groundedAt >= hopDelay and nowHop - lastHopAt >= 0.085 then
                    triggerBhopJump(hum, M)
                end
            else
                if wasGrounded and M.BhopEdgeJump and curVel.Y <= 0.5 and (nowHop - lastHopAt) > 0.16 then
                    wasGrounded = false
                    triggerBhopJump(hum, M)
                end
                wasGrounded = false
                local inAir = (hum.FloorMaterial == Enum.Material.Air)
                    and st ~= Enum.HumanoidStateType.Climbing
                    and st ~= Enum.HumanoidStateType.Swimming
                    and st ~= Enum.HumanoidStateType.Seated

                if inAir and cam then
                    local mode = M.BhopStrafeMode
                    if mode == "По мыши (Mouse Turn)" then
                        local look = cam.CFrame.LookVector
                        local yaw = math.atan2(-look.X, -look.Z)
                        if lastCamYaw ~= nil then
                            local dyaw = wrapAngle(yaw - lastCamYaw)
                            yawAccum = yawAccum * 0.55 + dyaw
                            local rateThresh = clamp(M.BhopStrafeSens or 0.008, 0.001, 0.05) * 60
                            local yawRate = abs(dyaw) / stepDt
                            if dyaw > 0 and (yawRate > rateThresh or yawAccum > rateThresh * 0.012) then
                                setStrafeKey(-1, hum)
                                strafeHoldUntil = nowHop + 0.045
                            elseif dyaw < 0 and (yawRate > rateThresh or yawAccum < -rateThresh * 0.012) then
                                setStrafeKey(1, hum)
                                strafeHoldUntil = nowHop + 0.045
                            elseif nowHop > strafeHoldUntil then
                                setStrafeKey(0, hum)
                            end
                        end
                        lastCamYaw = yaw
                        setBhopWReleased(M.BhopReleaseW and (simHeldA or simHeldD))
                    elseif mode == "Авто-зигзаг (A/D + камера)" then
                        lastCamYaw, yawAccum = nil, 0
                        local freq = clamp(M.BhopZigzagFreq or 3.2, 1.0, 8.0)
                        zigzagPhase = (zigzagPhase + stepDt * freq * TWO_PI) % TWO_PI
                        local wave = sin(zigzagPhase)
                        local side = wave >= 0 and 1 or -1
                        setStrafeKey(side, hum)
                        setBhopWReleased(M.BhopReleaseW)
                        if Aimbot.getTarget() == nil then
                            local turnAmt = clamp(M.BhopZigzagTurn or 1.6, 0.2, 5.0)
                            local curve = -wave * 1.35
                            local mmr = getMmr()
                            if mmr and UIS.MouseBehavior ~= Enum.MouseBehavior.Default then
                                local dx = curve * turnAmt * 185 * stepDt
                                if abs(dx) >= 0.4 then
                                    pcall(mmr, dx, 0)
                                end
                            else
                                local cf = cam.CFrame
                                local ang = curve * turnAmt * 1.15 * stepDt
                                cam.CFrame = cfNew(cf.Position) * cfAng(0, ang, 0) * (cf - cf.Position)
                            end
                        end
                    else
                        lastCamYaw, yawAccum = nil, 0
                        setStrafeKey(0, hum)
                        setBhopWReleased(false)
                    end
                else
                    lastCamYaw, yawAccum = nil, 0
                    setStrafeKey(0, hum)
                    setBhopWReleased(false)
                end
            end
        else
            wasGrounded = false
            lastCamYaw, yawAccum = nil, 0
            setStrafeKey(0, hum)
            setBhopWReleased(false)
        end
    end

    local function cleanup()
        setStrafeKey(0, nil)
        setBhopWReleased(false)
        physSpace, physW = false, false
        simSpaceIgnore, simWIgnore = false, false
        dashUntil = 0
        lastSafeCF = nil
        if stepConn then safeDestroy(stepConn); stepConn = nil end
        restoreNoClip()
        restoreGravity()
        local char = LP and LP.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        restoreFly(hum, hrp)
        restoreSpeed(hum)
        restoreJump(hum)
    end

    return {
        update = update,
        cleanup = cleanup,
        triggerDash = triggerDash,
        triggerClickTP = triggerClickTP,
        onInputBegan = onInputBegan,
        onInputEnded = onInputEnded,
    }
end)()

local trackFPS
do
    local fpsSum, fpsCount = 0, 0
    trackFPS = function(dt)
        if dt <= 0 then return end
        fpsSum += 1 / dt
        fpsCount += 1
        if fpsCount >= 30 then fps, fpsSum, fpsCount = fpsSum / fpsCount, 0, 0 end
    end
end

local SaveManager
Library, SaveManager = (function()
    local TweenSvc = game:GetService("TweenService")
    local GuiSvc = game:GetService("GuiService")

    local function pickFont(primary, fallback)
        local ok, f = pcall(function() return Enum.Font[primary] end)
        if ok and typeof(f) == "EnumItem" then return f end
        return Enum.Font[fallback]
    end
    local F_REG  = pickFont("BuilderSans", "SourceSans")
    local F_MED  = pickFont("BuilderSansMedium", "SourceSansSemibold")
    local F_BOLD = pickFont("BuilderSansBold", "SourceSansBold")
    local F_MONO = pickFont("RobotoMono", "Code")

    local THEME_ORDER = {
        "Crimson Eris", "Obsidian Dark", "Midnight Violet", "Sakura Night", "Emerald Mint", "Frost Light",
    }
    local LEGACY_THEME_MAP = {
        ["Obsidian Glass"] = "Obsidian Dark",
        ["Sakura Glass"] = "Sakura Night",
        ["Emerald Cyber"] = "Emerald Mint",
        ["Frost Pearl"] = "Frost Light",
    }
    local GUI_THEMES = {
        ["Obsidian Dark"] = {
            IsDark = true,
            WinBg = rgb(14, 17, 24), SideBg = rgb(18, 22, 31), TopBg = rgb(20, 24, 34),
            CardBg = rgb(22, 27, 38), CardHead = rgb(28, 34, 48), DropBg = rgb(20, 24, 34),
            CtrlBg = rgb(33, 40, 56), CtrlHover = rgb(44, 53, 74),
            Border = rgb(50, 60, 84), BorderStrong = rgb(78, 94, 130),
            Text = rgb(242, 246, 255), SubText = rgb(174, 186, 210), Muted = rgb(118, 130, 156),
            Accent = rgb(92, 175, 255), Plexus = rgb(110, 148, 215), Wash = rgb(11, 13, 19),
            StageTop = rgb(26, 32, 46), StageMid = rgb(18, 22, 32), StageBot = rgb(12, 15, 22), StageAmb = rgb(150, 166, 200),
            CardAlpha = 0.04, CtrlAlpha = 0,
        },
        ["Crimson Eris"] = {
            IsDark = true,
            WinBg = rgb(16, 8, 12), SideBg = rgb(22, 11, 16), TopBg = rgb(25, 13, 19),
            CardBg = rgb(28, 14, 21), CardHead = rgb(38, 19, 28), DropBg = rgb(23, 11, 17),
            CtrlBg = rgb(44, 21, 31), CtrlHover = rgb(64, 30, 44),
            Border = rgb(94, 42, 60), BorderStrong = rgb(162, 66, 94),
            Text = rgb(255, 244, 247), SubText = rgb(224, 182, 196), Muted = rgb(162, 114, 132),
            Accent = rgb(242, 66, 94), Plexus = rgb(236, 90, 122), Wash = rgb(15, 7, 11),
            StageTop = rgb(46, 20, 30), StageMid = rgb(28, 13, 20), StageBot = rgb(16, 8, 12), StageAmb = rgb(214, 158, 174),
            CardAlpha = 0.04, CtrlAlpha = 0,
        },
        ["Midnight Violet"] = {
            IsDark = true,
            WinBg = rgb(15, 13, 27), SideBg = rgb(20, 18, 36), TopBg = rgb(22, 20, 40),
            CardBg = rgb(25, 23, 45), CardHead = rgb(32, 29, 58), DropBg = rgb(22, 20, 40),
            CtrlBg = rgb(39, 36, 70), CtrlHover = rgb(52, 48, 92),
            Border = rgb(66, 60, 114), BorderStrong = rgb(104, 94, 172),
            Text = rgb(245, 243, 255), SubText = rgb(184, 176, 222), Muted = rgb(128, 120, 170),
            Accent = rgb(164, 108, 255), Plexus = rgb(152, 128, 232), Wash = rgb(12, 10, 22),
            StageTop = rgb(33, 30, 60), StageMid = rgb(22, 20, 42), StageBot = rgb(14, 12, 26), StageAmb = rgb(168, 158, 212),
            CardAlpha = 0.04, CtrlAlpha = 0,
        },
        ["Sakura Night"] = {
            IsDark = true,
            WinBg = rgb(22, 14, 22), SideBg = rgb(29, 19, 29), TopBg = rgb(33, 21, 33),
            CardBg = rgb(36, 24, 36), CardHead = rgb(46, 30, 46), DropBg = rgb(31, 20, 31),
            CtrlBg = rgb(56, 37, 56), CtrlHover = rgb(73, 48, 73),
            Border = rgb(94, 62, 94), BorderStrong = rgb(146, 94, 144),
            Text = rgb(255, 246, 252), SubText = rgb(220, 186, 210), Muted = rgb(160, 124, 150),
            Accent = rgb(255, 126, 192), Plexus = rgb(232, 142, 200), Wash = rgb(19, 12, 19),
            StageTop = rgb(46, 29, 46), StageMid = rgb(32, 20, 32), StageBot = rgb(20, 13, 20), StageAmb = rgb(206, 170, 196),
            CardAlpha = 0.04, CtrlAlpha = 0,
        },
        ["Emerald Mint"] = {
            IsDark = true,
            WinBg = rgb(10, 19, 19), SideBg = rgb(14, 26, 26), TopBg = rgb(16, 30, 30),
            CardBg = rgb(19, 34, 34), CardHead = rgb(25, 44, 44), DropBg = rgb(16, 29, 29),
            CtrlBg = rgb(29, 52, 50), CtrlHover = rgb(39, 70, 68),
            Border = rgb(48, 88, 84), BorderStrong = rgb(74, 136, 130),
            Text = rgb(242, 254, 251), SubText = rgb(172, 214, 206), Muted = rgb(112, 158, 150),
            Accent = rgb(40, 228, 172), Plexus = rgb(88, 196, 170), Wash = rgb(8, 15, 15),
            StageTop = rgb(22, 42, 41), StageMid = rgb(15, 29, 29), StageBot = rgb(9, 18, 18), StageAmb = rgb(154, 196, 188),
            CardAlpha = 0.04, CtrlAlpha = 0,
        },
        ["Frost Light"] = {
            IsDark = false,
            WinBg = rgb(238, 242, 250), SideBg = rgb(246, 248, 254), TopBg = rgb(250, 251, 255),
            CardBg = rgb(253, 254, 255), CardHead = rgb(243, 246, 253), DropBg = rgb(252, 253, 255),
            CtrlBg = rgb(232, 238, 249), CtrlHover = rgb(220, 228, 244),
            Border = rgb(204, 213, 232), BorderStrong = rgb(166, 180, 208),
            Text = rgb(20, 26, 40), SubText = rgb(76, 88, 112), Muted = rgb(126, 138, 162),
            Accent = rgb(45, 118, 255), Plexus = rgb(150, 172, 214), Wash = rgb(240, 245, 254),
            StageTop = rgb(244, 248, 255), StageMid = rgb(228, 236, 250), StageBot = rgb(210, 222, 240), StageAmb = rgb(188, 198, 218),
            CardAlpha = 0.02, CtrlAlpha = 0,
        },
    }

    local TH = {}
    for k, v in pairs(GUI_THEMES["Crimson Eris"]) do TH[k] = v end
    TH.AccentSoft = TH.Accent:Lerp(TH.CardBg, 0.72)

    local lib = {
        Options = {},
        Toggles = {},
        ScreenGui = nil,
        ToggleKeybind = nil,
        _theme = TH,
        _themeOrder = THEME_ORDER,
        _themes = GUI_THEMES,
        _legacyThemes = LEGACY_THEME_MAP,
        _themeName = "Crimson Eris",
        _unloadCbs = {},
        _accentRefs = {},
        _themeRefs = {},
        _conns = {},
        _searchItems = {},
        _searchPopup = nil,
        _unloaded = false,
    }

    local function conn(sig, fn)
        local c = sig:Connect(fn)
        tinsert(lib._conns, c)
        return c
    end

    local function tw(inst, dur, props)
        pcall(function()
            TweenSvc:Create(inst, TweenInfo.new(dur, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props):Play()
        end)
    end

    local function twS(inst, dur, style, props)
        pcall(function()
            TweenSvc:Create(inst, TweenInfo.new(dur, style or Enum.EasingStyle.Quart, Enum.EasingDirection.Out), props):Play()
        end)
    end

    local function mk(cls, props, parent)
        local o = Instance.new(cls)
        if props then
            for k, v in pairs(props) do o[k] = v end
        end
        if parent then o.Parent = parent end
        return o
    end

    local function corner(p, r) return mk("UICorner", { CornerRadius = UDim.new(0, r or 6) }, p) end
    local function stroke(p, col, th, tr)
        return mk("UIStroke", { Color = col or TH.Border, Thickness = th or 1, Transparency = tr or 0, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, p)
    end
    local function pad(p, l, r, t, b)
        return mk("UIPadding", { PaddingLeft = UDim.new(0, l or 8), PaddingRight = UDim.new(0, r or l or 8), PaddingTop = UDim.new(0, t or 6), PaddingBottom = UDim.new(0, b or t or 6) }, p)
    end
    local function regTheme(inst, prop, role)
        tinsert(lib._themeRefs, { inst = inst, prop = prop, role = role })
        return inst
    end
    local function regThemeFn(fn)
        tinsert(lib._themeRefs, { fn = fn })
    end
    local function themedStroke(inst, colRole, th, tr)
        local role = (colRole and colRole ~= "custom") and colRole or nil
        local st = stroke(inst, (role and TH[role]) or TH.Border, th or 1, tr ~= nil and tr or 0)
        if role then regTheme(st, "Color", role) end
        return st
    end

    local function getGuiParent()
        if gethui_ then
            local ok, res = pcall(gethui_)
            if ok and typeof(res) == "Instance" then return res end
        end
        local okC, cg = pcall(function() return game:GetService("CoreGui") end)
        if okC and cg then return cg end
        return LP and LP:FindFirstChildOfClass("PlayerGui")
    end

    local sg = mk("ScreenGui", {
        Name = HttpSvc:GenerateGUID(false),
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 2147483640,
    }, getGuiParent())
    lib.ScreenGui = sg
    getgenv_()._GlupostScreenGui = sg

    local overlay = mk("Frame", {
        Name = "OverlayLayer",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        ZIndex = 60,
    }, sg)

    local notifHolder = mk("Frame", {
        Name = "NotifHolder",
        AnchorPoint = v2(1, 1),
        Position = UDim2.new(1, -18, 1, -18),
        Size = UDim2.fromOffset(284, 360),
        BackgroundTransparency = 1,
        ZIndex = 80,
    }, overlay)
    mk("UIListLayout", {
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Bottom,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        Padding = UDim.new(0, 6),
    }, notifHolder)

    local tipFrame = regTheme(mk("Frame", {
        Visible = false,
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundColor3 = TH.DropBg,
        BackgroundTransparency = 0.02,
        ZIndex = 95,
    }, overlay), "BackgroundColor3", "DropBg")
    corner(tipFrame, 7)
    themedStroke(tipFrame, "BorderStrong", 1, 0.15)
    pad(tipFrame, 9, 9, 6, 6)
    local tipLbl = regTheme(mk("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.XY,
        Size = UDim2.fromOffset(0, 0),
        BackgroundTransparency = 1,
        Font = F_REG,
        TextSize = 12,
        TextColor3 = TH.Text,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextWrapped = true,
        Text = "",
        ZIndex = 96,
    }, tipFrame), "TextColor3", "Text")
    mk("UISizeConstraint", { MaxSize = v2(256, 180) }, tipLbl)

    local tipScale = mk("UIScale", { Scale = 1 }, tipFrame)
    local activeTipToken = 0
    local function hideTip()
        activeTipToken += 1
        tipFrame.Visible = false
    end

    local function bindTooltip(guiObj, getTip)
        conn(guiObj.MouseEnter, function()
            local txt = type(getTip) == "function" and getTip() or getTip
            if not txt or txt == "" then return end
            activeTipToken += 1
            local tok = activeTipToken
            task.delay(0.32, function()
                if lib._unloaded or activeTipToken ~= tok or not guiObj.Parent then return end
                local mp = UIS:GetMouseLocation()
                local cam = workspace.CurrentCamera
                local vp = cam and cam.ViewportSize or v2(1280, 720)
                tipLbl.Text = txt
                tipScale.Scale = 0.96
                tipFrame.Visible = true
                task.defer(function()
                    if activeTipToken ~= tok then return end
                    local sz = tipFrame.AbsoluteSize
                    local px = clamp(mp.X + 14, 8, max(8, vp.X - sz.X - 8))
                    local py = clamp(mp.Y + 14, 8, max(8, vp.Y - sz.Y - 8))
                    tipFrame.Position = UDim2.fromOffset(px, py)
                    tw(tipScale, 0.12, { Scale = 1 })
                end)
            end)
        end)
        conn(guiObj.MouseLeave, hideTip)
    end

    local popupBackdrop = mk("TextButton", {
        Name = "PopupBackdrop",
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
        Visible = false,
        ZIndex = 74,
    }, overlay)

    local activePopup, activePopupTrigger, closePopupFn, openedPopupAt = nil, nil, nil, 0
    local function closeActivePopup()
        popupBackdrop.Visible = false
        if activePopup then
            if closePopupFn then pcall(closePopupFn) end
            pcall(function() activePopup:Destroy() end)
            activePopup, activePopupTrigger, closePopupFn = nil, nil, nil
        end
    end

    conn(popupBackdrop.MouseButton1Down, function()
        if clock() - openedPopupAt < 0.05 then return end
        closeActivePopup()
    end)
    conn(popupBackdrop.MouseButton2Down, function()
        if clock() - openedPopupAt < 0.05 then return end
        closeActivePopup()
    end)

    local function pointInGui(inst, mp)
        if not inst or not inst.Parent then return false end
        local p, s = inst.AbsolutePosition, inst.AbsoluteSize
        return mp.X >= p.X and mp.X <= p.X + s.X and mp.Y >= p.Y and mp.Y <= p.Y + s.Y
    end

    conn(UIS.InputBegan, function(inp)
        if lib._unloaded or not activePopup then return end
        if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode == Enum.KeyCode.Escape then
            closeActivePopup()
        end
    end)

    local uiClickSnd = nil
    local function playUiClick(pitch)
        if lib._unloaded or lib._loadingConfig then return end
        local U = cfg().UI
        if U and U.UiSounds == false then return end
        pcall(function()
            if not (uiClickSnd and uiClickSnd.Parent) then
                uiClickSnd = Instance.new("Sound")
                uiClickSnd.Name = "GlupostUiClick"
                uiClickSnd.SoundId = "rbxasset://sounds/clickfast.wav"
                uiClickSnd.Volume = 0.14
                uiClickSnd.Parent = sg
            end
            uiClickSnd.PlaybackSpeed = pitch or 1.05
            uiClickSnd:Play()
        end)
    end

    local menuBlurFx = nil
    local function setMenuBlur(open)
        local want = open and (cfg().UI.MenuBlur ~= false) and (not lib._unloaded)
        pcall(function()
            if want then
                if not (menuBlurFx and menuBlurFx.Parent) then
                    menuBlurFx = Lighting:FindFirstChild("GlupostMenuBlur") or Instance.new("BlurEffect")
                    menuBlurFx.Name = "GlupostMenuBlur"
                    menuBlurFx.Size = 0
                    menuBlurFx.Parent = Lighting
                end
                menuBlurFx.Enabled = true
                tw(menuBlurFx, 0.22, { Size = 10 })
            elseif menuBlurFx and menuBlurFx.Parent then
                tw(menuBlurFx, 0.16, { Size = 0 })
                task.delay(0.17, function()
                    if menuBlurFx and menuBlurFx.Parent and not (lib._window and lib._window._visible and cfg().UI.MenuBlur ~= false) then
                        menuBlurFx.Enabled = false
                    end
                end)
            end
        end)
    end

    function lib:Notify(opts)
        if lib._unloaded then return end
        opts = opts or {}
        local ttl = tostring(opts.Title or "glupost hub")
        local iconTxt = opts.Icon
        if not iconTxt then
            local lowT = string.lower(ttl)
            if lowT:find("ошиб") or lowT:find("error") then iconTxt = "!"
            elseif lowT:find("эрис") or lowT:find("eris") or lowT:find("пресет") then iconTxt = "✦"
            else iconTxt = "✓" end
        end

        local card = mk("Frame", {
            Size = UDim2.fromOffset(280, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = TH.DropBg,
            BackgroundTransparency = 0.22,
            ClipsDescendants = true,
            ZIndex = 82,
        }, notifHolder)
        corner(card, 9)
        local cStroke = stroke(card, TH.BorderStrong, 1, 0.32)
        mk("UIGradient", {
            Rotation = 90,
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, WHITE),
                ColorSequenceKeypoint.new(1, rgb(228, 224, 230)),
            }),
        }, card)
        local cScale = mk("UIScale", { Scale = 0.94 }, card)
        local bar = mk("Frame", {
            Size = UDim2.new(0, 3, 1, 0),
            BackgroundColor3 = TH.Accent,
            BorderSizePixel = 0,
            ZIndex = 83,
        }, card)
        local badge = mk("Frame", {
            Position = UDim2.fromOffset(11, 10),
            Size = UDim2.fromOffset(18, 18),
            BackgroundColor3 = TH.AccentSoft,
            BorderSizePixel = 0,
            ZIndex = 84,
        }, card)
        corner(badge, 5)
        stroke(badge, TH.Accent, 1, 0.28)
        mk("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Font = F_BOLD,
            TextSize = 11,
            TextColor3 = TH.Accent,
            Text = tostring(iconTxt),
            ZIndex = 85,
        }, badge)
        local prog = mk("Frame", {
            AnchorPoint = v2(0, 1),
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 2),
            BackgroundColor3 = TH.Accent,
            BackgroundTransparency = 0.18,
            BorderSizePixel = 0,
            ZIndex = 84,
        }, card)
        local inner = mk("Frame", {
            Position = UDim2.fromOffset(48, 8),
            Size = UDim2.new(1, -44, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 83,
        }, card)
        mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, inner)
        mk("TextLabel", {
            Size = UDim2.new(1, 0, 0, 16),
            BackgroundTransparency = 1,
            Font = F_BOLD,
            TextSize = 12,
            TextColor3 = TH.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            Text = ttl,
            LayoutOrder = 1,
            ZIndex = 84,
        }, inner)
        mk("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Font = F_REG,
            TextSize = 11,
            TextColor3 = TH.SubText,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            Text = tostring(opts.Description or ""),
            LayoutOrder = 2,
            ZIndex = 84,
        }, inner)
        mk("Frame", { Size = UDim2.fromOffset(1, 8), BackgroundTransparency = 1, LayoutOrder = 3 }, inner)
        local dur = clamp(tonumber(opts.Time) or 3, 1, 10)
        tw(card, 0.18, { BackgroundTransparency = 0.05 })
        tw(cStroke, 0.18, { Transparency = 0.08 })
        twS(cScale, 0.22, Enum.EasingStyle.Back, { Scale = 1 })
        twS(inner, 0.22, Enum.EasingStyle.Quart, { Position = UDim2.fromOffset(36, 8) })
        pcall(function()
            TweenSvc:Create(prog, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
        end)
        task.delay(dur, function()
            if not card or not card.Parent then return end
            tw(card, 0.18, { BackgroundTransparency = 1 })
            tw(cStroke, 0.18, { Transparency = 1 })
            tw(bar, 0.18, { BackgroundTransparency = 1 })
            tw(badge, 0.18, { BackgroundTransparency = 1 })
            tw(cScale, 0.18, { Scale = 0.94 })
            task.delay(0.20, function()
                if card and card.Parent then card:Destroy() end
            end)
        end)
    end

    function lib:OnUnload(fn)
        tinsert(lib._unloadCbs, fn)
    end

    function lib:Unload()
        if lib._unloaded then return end
        lib._unloaded = true
        if GuiOcclude and GuiOcclude.setProvider then
            GuiOcclude.setProvider(nil)
            GuiOcclude.beginFrame()
        end
        if lib._cancelKeyListen then pcall(lib._cancelKeyListen) end
        closeActivePopup()
        hideTip()
        pcall(function()
            if menuBlurFx and menuBlurFx.Parent then menuBlurFx:Destroy() end
            menuBlurFx = nil
        end)
        for _, fn in ipairs(lib._unloadCbs) do pcall(fn) end
        for _, c in ipairs(lib._conns) do pcall(function() if c.Connected then c:Disconnect() end end) end
        table.clear(lib._conns)
        table.clear(lib._accentRefs)
        table.clear(lib._themeRefs)
        table.clear(lib._searchItems)
        lib._onThemeChanged = nil
        if sg and sg.Parent then pcall(function() sg:Destroy() end) end
        if getgenv_()._GlupostScreenGui == sg then getgenv_()._GlupostScreenGui = nil end
    end

    local function regAccent(inst, prop, kind)
        tinsert(lib._accentRefs, { inst = inst, prop = prop, kind = kind or "solid" })
    end

    local function attachAccentGradient(inst, rot)
        local g = mk("UIGradient", { Rotation = rot or 0 }, inst)
        local function syncG()
            if g and g.Parent then
                local lightA = TH.Accent:Lerp(rgb(255, 195, 215), 0.36)
                local deepA = TH.Accent:Lerp(BLACK, 0.22)
                g.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, deepA),
                    ColorSequenceKeypoint.new(0.5, lightA),
                    ColorSequenceKeypoint.new(1, TH.Accent),
                })
            end
        end
        syncG()
        tinsert(lib._accentRefs, { fn = syncG })
        return g
    end

    function lib:SetAccent(col)
        if typeof(col) ~= "Color3" then return end
        TH.Accent = col
        TH.AccentSoft = TH.IsDark and col:Lerp(TH.CardBg, 0.72) or col:Lerp(WHITE, 0.84)
        for i = #lib._accentRefs, 1, -1 do
            local r = lib._accentRefs[i]
            if r.fn then
                pcall(r.fn)
            elseif r.inst and r.inst.Parent then
                if r.kind ~= "ignore" then
                    pcall(function()
                        r.inst[r.prop] = (r.kind == "soft") and TH.AccentSoft or TH.Accent
                    end)
                end
            else
                table.remove(lib._accentRefs, i)
            end
        end
    end

    function lib:GetVisibleRects(out)
        out = out or {}
        table.clear(out)
        if lib._unloaded then return out end
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or v2(1920, 1080)
        local ovPos = (overlay and overlay.Parent) and overlay.AbsolutePosition or v2(0, 0)
        local ovSize = (overlay and overlay.Parent) and overlay.AbsoluteSize or vp
        local offX, offY = -ovPos.X, -ovPos.Y
        if ovSize.Y > 10 and ovSize.Y < vp.Y - 2 then
            local okIn, topIn = pcall(function() return GuiSvc:GetGuiInset() end)
            local insetY = (okIn and typeof(topIn) == "Vector2" and topIn.Y > 0) and topIn.Y or (vp.Y - ovSize.Y)
            offY = insetY - ovPos.Y
        end
        if ovSize.X > 10 and ovSize.X < vp.X - 2 then
            local okIn, topIn = pcall(function() return GuiSvc:GetGuiInset() end)
            local insetX = (okIn and typeof(topIn) == "Vector2" and topIn.X > 0) and topIn.X or (vp.X - ovSize.X)
            offX = insetX - ovPos.X
        end
        local function pushGui(inst)
            if inst and inst.Parent and inst.Visible then
                local p, s = inst.AbsolutePosition, inst.AbsoluteSize
                if s.X > 1 and s.Y > 1 then
                    local l = p.X + offX - 4
                    local t = p.Y + offY - 4
                    out[#out + 1] = { l = l, t = t, r = l + s.X + 8, b = t + s.Y + 8 }
                end
            end
        end
        local w = lib._window
        if w and (w._visible or (w.MainFrame and w.MainFrame.Visible)) then
            pushGui(w.MainFrame)
            pushGui(w.PreviewFrame)
        end
        if w and w.MiniButton then pushGui(w.MiniButton) end
        pushGui(activePopup)
        pushGui(lib._searchPopup)
        pushGui(tipFrame)
        for _, ch in ipairs(notifHolder:GetChildren()) do
            if ch:IsA("Frame") then pushGui(ch) end
        end
        return out
    end
    if GuiOcclude and GuiOcclude.setProvider then
        GuiOcclude.setProvider(function(out) return lib:GetVisibleRects(out) end)
    end

    function lib:ApplyTheme(name, updateAccent)
        local resolved = LEGACY_THEME_MAP[name] or name
        local t = GUI_THEMES[resolved] or GUI_THEMES["Crimson Eris"]
        lib._themeName = GUI_THEMES[resolved] and resolved or "Crimson Eris"
        for k, v in pairs(t) do
            if k ~= "Accent" or updateAccent ~= false then
                TH[k] = v
            end
        end
        TH.AccentSoft = TH.IsDark and TH.Accent:Lerp(TH.CardBg, 0.72) or TH.Accent:Lerp(WHITE, 0.84)
        for i = #lib._themeRefs, 1, -1 do
            local r = lib._themeRefs[i]
            if r.fn then
                pcall(r.fn)
            elseif r.inst and r.inst.Parent then
                pcall(function() r.inst[r.prop] = TH[r.role] end)
            else
                table.remove(lib._themeRefs, i)
            end
        end
        lib:SetAccent(TH.Accent)
        if lib._onThemeChanged then pcall(lib._onThemeChanged, TH) end
        return t, lib._themeName
    end

    local function drawLineFrame(ln, x1, y1, x2, y2, col, th, tr)
        local dx, dy = x2 - x1, y2 - y1
        local len = sqrt(dx * dx + dy * dy)
        if len < 0.5 then ln.Visible = false return end
        ln.Position = UDim2.fromOffset((x1 + x2) * 0.5, (y1 + y2) * 0.5)
        ln.Size = UDim2.fromOffset(len, th or 1)
        ln.Rotation = math.deg(math.atan2(dy, dx))
        if col then ln.BackgroundColor3 = col end
        if tr ~= nil then ln.BackgroundTransparency = tr end
        ln.Visible = true
    end

    local function buildIcon(parent, kind, color)
        local box = mk("Frame", { Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1, ZIndex = parent.ZIndex + 1 }, parent)
        local fills, strokes = {}, {}
        local function part(x, y, w, h, rad, rot)
            local f = mk("Frame", {
                Position = UDim2.fromOffset(x, y),
                Size = UDim2.fromOffset(w, h),
                BackgroundColor3 = color,
                BorderSizePixel = 0,
                Rotation = rot or 0,
                ZIndex = parent.ZIndex + 1,
            }, box)
            if rad then corner(f, rad) end
            tinsert(fills, f)
            return f
        end
        local function ring(x, y, w, h, rad, th)
            local r = mk("Frame", { Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, ZIndex = box.ZIndex + 1 }, box)
            corner(r, rad)
            tinsert(strokes, stroke(r, color, th))
            return r
        end
        if kind == "eye" then
            ring(1, 3, 12, 8, 5, 1.3)
            part(5.5, 5.5, 3, 3, 99)
        elseif kind == "crosshair" then
            ring(2, 2, 10, 10, 99, 1.3)
            part(6.4, 0.5, 1.2, 3.2, 1); part(6.4, 10.3, 1.2, 3.2, 1)
            part(0.5, 6.4, 3.2, 1.2, 1); part(10.3, 6.4, 3.2, 1.2, 1)
            part(6, 6, 2, 2, 99)
        elseif kind == "sparkles" then
            part(6, 1, 1.8, 12, 1); part(1, 6, 12, 1.8, 1)
            part(3.5, 3.5, 7, 7, 1, 45).BackgroundTransparency = 0.45
        elseif kind == "layers" then
            part(2, 2.5, 10, 1.8, 1); part(2, 6, 10, 1.8, 1); part(2, 9.5, 10, 1.8, 1)
        elseif kind == "radar" then
            ring(1, 1, 12, 12, 99, 1.3)
            part(6, 6, 2, 2, 99); part(7, 2, 1.2, 5, 0, 35)
        elseif kind == "globe" then
            ring(1, 1, 12, 12, 99, 1.3)
            part(1, 6.2, 12, 1.2); part(6.2, 1, 1.2, 12)
        elseif kind == "box" then
            ring(2, 2, 10, 10, 2, 1.3)
            part(4, 6, 6, 1.4)
        elseif kind == "info" then
            ring(1, 1, 12, 12, 99, 1.3)
            part(6, 3.5, 2, 2, 99); part(6, 6.5, 2, 4.5, 1)
        elseif kind == "bolt" then
            part(6.2, 1.0, 2.2, 6.2, 1, 22)
            part(3.8, 6.0, 6.4, 2.0, 1)
            part(5.6, 6.8, 2.2, 6.2, 1, 22)
        else
            part(1, 3.2, 12, 1.6, 1); part(8, 1.8, 2.8, 4.2, 1)
            part(1, 9.2, 12, 1.6, 1); part(3, 7.8, 2.8, 4.2, 1)
        end
        return {
            box = box,
            setColor = function(col)
                for _, f in ipairs(fills) do f.BackgroundColor3 = col end
                for _, s in ipairs(strokes) do s.Color = col end
            end,
        }
    end

    function lib:CreateWindow(winOpts)
        winOpts = winOpts or {}
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or v2(1280, 720)
        local winW = clamp(floor(vp.X * 0.58), 590, 760)
        local winH = clamp(floor(vp.Y * 0.72), 430, 535)
        local prevW = 240
        local showPrev = cfg().UI.ShowPreview ~= false
        local totalW = winW + (showPrev and (prevW + 8) or 0)
        local startX = clamp(floor((vp.X - totalW) * 0.5), 10, max(10, vp.X - winW - 10))
        local startY = clamp(floor((vp.Y - winH) * 0.5), 10, max(10, vp.Y - winH - 10))

        local uiSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
        local mainGlow = mk("Frame", {
            Name = "MainGlow",
            Position = UDim2.fromOffset(startX, startY),
            Size = UDim2.fromOffset(winW, winH),
            BackgroundTransparency = 1,
            ZIndex = 1,
        }, sg)
        corner(mainGlow, 11)
        local mainGlowOuter = stroke(mainGlow, TH.Accent, 7, 0.80)
        regAccent(mainGlowOuter, "Color", "solid")
        local mainGlowMid = mk("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ZIndex = 1,
        }, mainGlow)
        corner(mainGlowMid, 10)
        stroke(mainGlowMid, BLACK, 2.5, 0.56)
        local mainGlowScale = mk("UIScale", { Scale = uiSc * 0.93 }, mainGlow)
        twS(mainGlowScale, 0.24, Enum.EasingStyle.Back, { Scale = uiSc })

        local main = regTheme(mk("Frame", {
            Name = "MainWindow",
            Position = UDim2.fromOffset(startX, startY),
            Size = UDim2.fromOffset(winW, winH),
            BackgroundColor3 = TH.WinBg,
            BackgroundTransparency = 0.02,
            Active = true,
            ClipsDescendants = true,
            ZIndex = 2,
        }, sg), "BackgroundColor3", "WinBg")
        corner(main, 10)
        themedStroke(main, "BorderStrong", 1, 0.14)
        local mainScale = mk("UIScale", { Scale = uiSc * 0.93 }, main)
        twS(mainScale, 0.24, Enum.EasingStyle.Back, { Scale = uiSc })

        -- Animated two-tone accent bar at top of MainWindow
        local mainTopAccent = mk("Frame", {
            Name = "NoPanelBg",
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -16, 0, 2),
            BackgroundColor3 = WHITE,
            BorderSizePixel = 0,
            ZIndex = 10,
        }, main)
        corner(mainTopAccent, 99)
        local mainTopGrad = attachAccentGradient(mainTopAccent, 0)
        mainTopGrad.Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 0.55),
            NumberSequenceKeypoint.new(0.5, 0),
            NumberSequenceKeypoint.new(1, 0.55),
        })

        local prevGlow = mk("Frame", {
            Name = "PrevGlow",
            Position = UDim2.fromOffset(startX + winW + 8, startY),
            Size = UDim2.fromOffset(prevW, winH),
            BackgroundTransparency = 1,
            Visible = showPrev,
            ZIndex = 1,
        }, sg)
        corner(prevGlow, 11)
        local prevGlowOuter = stroke(prevGlow, TH.Accent, 7, 0.80)
        regAccent(prevGlowOuter, "Color", "solid")
        local prevGlowMid = mk("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ZIndex = 1,
        }, prevGlow)
        corner(prevGlowMid, 10)
        stroke(prevGlowMid, BLACK, 2.5, 0.56)
        local prevGlowScale = mk("UIScale", { Scale = showPrev and (uiSc * 0.93) or uiSc }, prevGlow)
        if showPrev then twS(prevGlowScale, 0.26, Enum.EasingStyle.Back, { Scale = uiSc }) end

        local previewWin = regTheme(mk("Frame", {
            Name = "PreviewWindow",
            Position = UDim2.fromOffset(startX + winW + 8, startY),
            Size = UDim2.fromOffset(prevW, winH),
            BackgroundColor3 = TH.WinBg,
            BackgroundTransparency = 0.02,
            Visible = showPrev,
            Active = true,
            ClipsDescendants = true,
            ZIndex = 2,
        }, sg), "BackgroundColor3", "WinBg")
        corner(previewWin, 10)
        themedStroke(previewWin, "BorderStrong", 1, 0.14)
        local previewScale = mk("UIScale", { Scale = showPrev and (uiSc * 0.93) or uiSc }, previewWin)
        if showPrev then twS(previewScale, 0.26, Enum.EasingStyle.Back, { Scale = uiSc }) end
        local prevTopAccent = mk("Frame", {
            Name = "NoPanelBg",
            Position = UDim2.fromOffset(8, 0),
            Size = UDim2.new(1, -16, 0, 2),
            BackgroundColor3 = WHITE,
            BorderSizePixel = 0,
            ZIndex = 10,
        }, previewWin)
        corner(prevTopAccent, 99)
        attachAccentGradient(prevTopAccent, 0)

        local function syncPreviewPos()
            local mx, my = main.Position.X.Offset, main.Position.Y.Offset
            local mw, mh = main.Size.X.Offset, main.Size.Y.Offset
            local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
            mainGlow.Position = main.Position
            mainGlow.Size = main.Size
            previewWin.Position = UDim2.fromOffset(mx + floor(mw * curSc) + 8, my)
            previewWin.Size = UDim2.fromOffset(prevW, mh)
            prevGlow.Position = previewWin.Position
            prevGlow.Size = previewWin.Size
        end

        local sideW = 166
        local sidebar = regTheme(mk("Frame", {
            Name = "PanelBg",
            Size = UDim2.new(0, sideW, 1, 0),
            BackgroundColor3 = TH.SideBg,
            BackgroundTransparency = 0.02,
            ZIndex = 4,
        }, main), "BackgroundColor3", "SideBg")
        regTheme(mk("Frame", {
            Position = UDim2.new(1, -1, 0, 0),
            Size = UDim2.new(0, 1, 1, 0),
            BackgroundColor3 = TH.Border,
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            ZIndex = 5,
        }, sidebar), "BackgroundColor3", "Border")

        -- Sliding active tab bar synced across sidebar switches
        local sideActiveBar = mk("Frame", {
            Name = "NoPanelBg",
            AnchorPoint = v2(0, 0.5),
            Position = UDim2.fromOffset(9, 64),
            Size = UDim2.fromOffset(3, 16),
            BackgroundColor3 = WHITE,
            BorderSizePixel = 0,
            Visible = false,
            ZIndex = 9,
        }, sidebar)
        corner(sideActiveBar, 99)
        attachAccentGradient(sideActiveBar, 90)

        -- Clean Flat Brand Header (42px matching topbar)
        local brandHdr = mk("Frame", {
            Size = UDim2.new(1, 0, 0, 42),
            BackgroundTransparency = 1,
            ZIndex = 5,
        }, sidebar)
        regTheme(mk("Frame", {
            Position = UDim2.new(0, 0, 1, -1),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = TH.Border,
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            ZIndex = 5,
        }, brandHdr), "BackgroundColor3", "Border")
        local brandDot = mk("Frame", {
            AnchorPoint = v2(0.5, 0.5),
            Position = UDim2.new(0, 15, 0.5, 0),
            Size = UDim2.fromOffset(8, 8),
            BackgroundColor3 = TH.Accent,
            BorderSizePixel = 0,
            ZIndex = 6,
        }, brandHdr)
        corner(brandDot, 3)
        regAccent(brandDot, "BackgroundColor3", "solid")
        local brandDotScale = mk("UIScale", { Scale = 1 }, brandDot)
        local brandTitleLbl = mk("TextLabel", {
            Position = UDim2.fromOffset(25, 0),
            Size = UDim2.new(1, -76, 1, 0),
            BackgroundTransparency = 1,
            Font = F_BOLD,
            TextSize = 13,
            TextColor3 = WHITE,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = tostring(winOpts.Title or "glupost hub"),
            ZIndex = 6,
        }, brandHdr)
        local brandShimmer = mk("UIGradient", {
            Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, TH.Text),
                ColorSequenceKeypoint.new(0.45, TH.Text),
                ColorSequenceKeypoint.new(0.55, TH.Accent:Lerp(WHITE, 0.45)),
                ColorSequenceKeypoint.new(1, TH.Text),
            }),
        }, brandTitleLbl)
        local function syncBrandShimmer()
            if brandShimmer and brandShimmer.Parent then
                brandShimmer.Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, TH.Text),
                    ColorSequenceKeypoint.new(0.42, TH.Text),
                    ColorSequenceKeypoint.new(0.55, TH.Accent:Lerp(WHITE, 0.48)),
                    ColorSequenceKeypoint.new(0.68, TH.Text),
                    ColorSequenceKeypoint.new(1, TH.Text),
                })
            end
        end
        tinsert(lib._accentRefs, { fn = syncBrandShimmer })
        regThemeFn(syncBrandShimmer)
        regTheme(mk("TextLabel", {
            AnchorPoint = v2(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(48, 16),
            BackgroundTransparency = 1,
            Font = F_MONO,
            TextSize = 10,
            TextColor3 = TH.Muted,
            TextXAlignment = Enum.TextXAlignment.Right,
            Text = tostring(winOpts.Footer or VERSION),
            ZIndex = 6,
        }, brandHdr), "TextColor3", "Muted")

        local tabScroll = regTheme(mk("ScrollingFrame", {
            Position = UDim2.fromOffset(8, 50),
            Size = UDim2.new(1, -16, 1, -102),
            BackgroundTransparency = 1,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = TH.BorderStrong,
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            BorderSizePixel = 0,
            ZIndex = 5,
        }, sidebar), "ScrollBarImageColor3", "BorderStrong")
        mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, tabScroll)

        -- Clean Flat User Footer (44px)
        local profBar = mk("Frame", {
            Position = UDim2.new(0, 0, 1, -44),
            Size = UDim2.new(1, 0, 0, 44),
            BackgroundTransparency = 1,
            ZIndex = 5,
        }, sidebar)
        regTheme(mk("Frame", {
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = TH.Border,
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            ZIndex = 5,
        }, profBar), "BackgroundColor3", "Border")
        local avatarRing = mk("Frame", {
            Name = "NoPanelBg",
            AnchorPoint = v2(0, 0.5),
            Position = UDim2.new(0, 10, 0.5, 0),
            Size = UDim2.fromOffset(30, 30),
            BackgroundTransparency = 1,
            ZIndex = 6,
        }, profBar)
        corner(avatarRing, 99)
        local avatarRingSt = stroke(avatarRing, TH.Accent, 1.5, 0.25)
        regAccent(avatarRingSt, "Color", "solid")
        local avatarRingGrad = mk("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(0.55, 0.55),
                NumberSequenceKeypoint.new(1, 0),
            }),
        }, avatarRingSt)
        local avatarImg = regTheme(mk("ImageLabel", {
            AnchorPoint = v2(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(25, 25),
            BackgroundColor3 = TH.CtrlBg,
            BorderSizePixel = 0,
            Image = "",
            ZIndex = 7,
        }, avatarRing), "BackgroundColor3", "CtrlBg")
        corner(avatarImg, 99)
        task.spawn(function()
            if LP and LP.UserId then
                local ok, imgUrl = pcall(Players.GetUserThumbnailAsync, Players, LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
                if ok and type(imgUrl) == "string" and avatarImg and avatarImg.Parent then
                    avatarImg.Image = imgUrl
                end
            end
        end)
        regTheme(mk("TextLabel", {
            Position = UDim2.fromOffset(45, 8),
            Size = UDim2.new(1, -54, 0, 15),
            BackgroundTransparency = 1,
            Font = F_BOLD,
            TextSize = 11,
            TextColor3 = TH.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = LP and LP.DisplayName or "Player",
            ZIndex = 6,
        }, profBar), "TextColor3", "Text")
        regTheme(mk("TextLabel", {
            Position = UDim2.fromOffset(45, 23),
            Size = UDim2.new(1, -54, 0, 13),
            BackgroundTransparency = 1,
            Font = F_MONO,
            TextSize = 10,
            TextColor3 = TH.Muted,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = "@" .. (LP and LP.Name or "user"),
            ZIndex = 6,
        }, profBar), "TextColor3", "Muted")

        -- Content Wrap (Right of Sidebar)
        local contentWrap = mk("Frame", {
            Name = "ContentWrap",
            Position = UDim2.fromOffset(sideW, 0),
            Size = UDim2.new(1, -sideW, 1, 0),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            ZIndex = 3,
        }, main)

        local plexusLayer = mk("Frame", {
            Name = "PlexusLayer",
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            ZIndex = 1,
        }, contentWrap)

        local topbar = regTheme(mk("Frame", {
            Name = "PanelBg",
            Size = UDim2.new(1, 0, 0, 42),
            BackgroundColor3 = TH.TopBg,
            BackgroundTransparency = 0.02,
            ZIndex = 5,
        }, contentWrap), "BackgroundColor3", "TopBg")
        regTheme(mk("Frame", {
            Position = UDim2.new(0, 0, 1, -1),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = TH.Border,
            BackgroundTransparency = 0.25,
            BorderSizePixel = 0,
            ZIndex = 6,
        }, topbar), "BackgroundColor3", "Border")

        local topTitle = regTheme(mk("TextLabel", {
            Position = UDim2.fromOffset(14, 0),
            Size = UDim2.new(1, -308, 1, 0),
            BackgroundTransparency = 1,
            Font = F_BOLD,
            TextSize = 14,
            TextColor3 = TH.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = "ВХ (ESP)",
            ZIndex = 6,
        }, topbar), "TextColor3", "Text")

        local searchWrap = regTheme(regTheme(mk("Frame", {
            AnchorPoint = v2(1, 0.5),
            Position = UDim2.new(1, -118, 0.5, 0),
            Size = UDim2.fromOffset(150, 26),
            BackgroundColor3 = TH.CtrlBg,
            BackgroundTransparency = TH.CtrlAlpha,
            ZIndex = 6,
        }, topbar), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha")
        corner(searchWrap, 7)
        local searchStroke = themedStroke(searchWrap, "Border", 1, 0.12)
        local searchBox = regTheme(regTheme(mk("TextBox", {
            Position = UDim2.fromOffset(9, 0),
            Size = UDim2.new(1, -16, 1, 0),
            BackgroundTransparency = 1,
            Font = F_REG,
            TextSize = 11,
            TextColor3 = TH.Text,
            PlaceholderColor3 = TH.Muted,
            PlaceholderText = "Поиск...",
            Text = "",
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 7,
        }, searchWrap), "TextColor3", "Text"), "PlaceholderColor3", "Muted")

        local prevBtn = mk("TextButton", {
            AnchorPoint = v2(1, 0.5),
            Position = UDim2.new(1, -40, 0.5, 0),
            Size = UDim2.fromOffset(70, 26),
            BackgroundColor3 = showPrev and TH.AccentSoft or TH.CtrlBg,
            BackgroundTransparency = TH.CtrlAlpha,
            TextColor3 = showPrev and TH.Accent or TH.SubText,
            Font = F_MED,
            TextSize = 11,
            Text = "3D Превью",
            AutoButtonColor = false,
            ZIndex = 6,
        }, topbar)
        corner(prevBtn, 7)
        local prevBtnStroke = stroke(prevBtn, showPrev and TH.Accent or TH.Border, 1, showPrev and 0.18 or 0.12)
        tinsert(lib._accentRefs, {
            fn = function()
                if prevBtn and prevBtn.Parent then
                    local on = cfg().UI.ShowPreview ~= false
                    prevBtn.BackgroundColor3 = on and TH.AccentSoft or TH.CtrlBg
                    prevBtn.BackgroundTransparency = TH.CtrlAlpha
                    prevBtn.TextColor3 = on and TH.Accent or TH.SubText
                    prevBtnStroke.Color = on and TH.Accent or TH.Border
                    prevBtnStroke.Transparency = on and 0.18 or 0.12
                end
            end,
        })

        local closeBtn = regTheme(regTheme(regTheme(mk("TextButton", {
            AnchorPoint = v2(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(24, 26),
            BackgroundColor3 = TH.CtrlBg,
            BackgroundTransparency = TH.CtrlAlpha,
            TextColor3 = TH.SubText,
            Font = F_BOLD,
            TextSize = 14,
            Text = "×",
            AutoButtonColor = false,
            ZIndex = 6,
        }, topbar), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha"), "TextColor3", "SubText")
        corner(closeBtn, 7)
        local closeBtnSt = themedStroke(closeBtn, "Border", 1, 0.12)

        local pagesHolder = mk("Frame", {
            Name = "Pages",
            Position = UDim2.fromOffset(0, 42),
            Size = UDim2.new(1, 0, 1, -42),
            BackgroundTransparency = 1,
            ZIndex = 4,
        }, contentWrap)

        local resizeGrip = regTheme(mk("TextButton", {
            AnchorPoint = v2(1, 1),
            Position = UDim2.new(1, -2, 1, -2),
            Size = UDim2.fromOffset(14, 14),
            BackgroundTransparency = 1,
            Text = "◢",
            TextSize = 9,
            Font = F_MONO,
            TextColor3 = TH.Muted,
            AutoButtonColor = false,
            ZIndex = 8,
        }, main), "TextColor3", "Muted")

        do
            local dragging, resizing, dStart, pStart, sStart = false, false, nil, nil, nil
            local function beginDrag(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 then
                    closeActivePopup()
                    dragging = true
                    dStart = input.Position
                    pStart = main.Position
                end
            end
            conn(topbar.InputBegan, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                    local mp = UIS:GetMouseLocation()
                    if pointInGui(searchWrap, mp) or pointInGui(prevBtn, mp) or pointInGui(closeBtn, mp) then return end
                    beginDrag(inp)
                end
            end)
            conn(brandHdr.InputBegan, beginDrag)
            conn(resizeGrip.InputBegan, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                    resizing = true
                    dStart = inp.Position
                    sStart = v2(main.Size.X.Offset, main.Size.Y.Offset)
                end
            end)
            conn(UIS.InputChanged, function(inp)
                if inp.UserInputType ~= Enum.UserInputType.MouseMovement then return end
                if dragging then
                    local d = inp.Position - dStart
                    local curCam = workspace.CurrentCamera
                    local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                    local nx = clamp(pStart.X.Offset + d.X, 4, max(4, cvp.X - main.AbsoluteSize.X - 4))
                    local ny = clamp(pStart.Y.Offset + d.Y, 4, max(4, cvp.Y - main.AbsoluteSize.Y - 4))
                    main.Position = UDim2.fromOffset(nx, ny)
                    syncPreviewPos()
                elseif resizing then
                    local d = inp.Position - dStart
                    local curCam = workspace.CurrentCamera
                    local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                    local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
                    local nw = clamp(sStart.X + d.X / curSc, 560, floor((cvp.X - 40) / curSc))
                    local nh = clamp(sStart.Y + d.Y / curSc, 400, floor((cvp.Y - 40) / curSc))
                    main.Size = UDim2.fromOffset(nw, nh)
                    syncPreviewPos()
                end
            end)
            conn(UIS.InputEnded, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                    dragging, resizing = false, false
                end
            end)
        end

        local win = {
            MainFrame = main,
            PreviewFrame = previewWin,
            MiniButton = nil,
            _tabs = {},
            _activeTab = nil,
            _visible = true,
        }

        -- Floating Mini Return Button (shown when menu is hidden)
        do
            local miniBtn = regTheme(mk("TextButton", {
                Name = "GlupostMiniBtn",
                Position = UDim2.fromOffset(18, 84),
                Size = UDim2.fromOffset(96, 28),
                BackgroundColor3 = TH.WinBg,
                BackgroundTransparency = 0.08,
                Text = "",
                AutoButtonColor = false,
                Visible = false,
                ZIndex = 70,
            }, overlay), "BackgroundColor3", "WinBg")
            corner(miniBtn, 99)
            local miniSt = stroke(miniBtn, TH.Accent, 1.3, 0.16)
            regAccent(miniSt, "Color", "solid")
            local miniDot = mk("Frame", {
                AnchorPoint = v2(0, 0.5),
                Position = UDim2.new(0, 10, 0.5, 0),
                Size = UDim2.fromOffset(7, 7),
                BackgroundColor3 = TH.Accent,
                BorderSizePixel = 0,
                ZIndex = 71,
            }, miniBtn)
            corner(miniDot, 99)
            regAccent(miniDot, "BackgroundColor3", "solid")
            regTheme(mk("TextLabel", {
                Position = UDim2.fromOffset(22, 0),
                Size = UDim2.new(1, -28, 1, 0),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 11,
                TextColor3 = TH.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = "✦ eris",
                ZIndex = 71,
            }, miniBtn), "TextColor3", "Text")
            win.MiniButton = miniBtn

            local mDrag, mMoved, mStart, mPosStart = false, false, nil, nil
            conn(miniBtn.InputBegan, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    mDrag, mMoved = true, false
                    mStart = inp.Position
                    mPosStart = miniBtn.Position
                end
            end)
            conn(UIS.InputChanged, function(inp)
                if mDrag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                    local d = inp.Position - mStart
                    if d.Magnitude > 5 then mMoved = true end
                    if mMoved then
                        local curCam = workspace.CurrentCamera
                        local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                        miniBtn.Position = UDim2.fromOffset(
                            clamp(mPosStart.X.Offset + d.X, 6, max(6, cvp.X - 104)),
                            clamp(mPosStart.Y.Offset + d.Y, 6, max(6, cvp.Y - 36))
                        )
                    end
                end
            end)
            conn(UIS.InputEnded, function(inp)
                if mDrag and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
                    mDrag = false
                    if not mMoved then
                        playUiClick(1.12)
                        win:SetVisible(true)
                    end
                end
            end)
            conn(miniBtn.MouseEnter, function() tw(miniBtn, 0.12, { BackgroundTransparency = 0 }) end)
            conn(miniBtn.MouseLeave, function() tw(miniBtn, 0.12, { BackgroundTransparency = 0.08 }) end)
            bindTooltip(miniBtn, "Нажмите чтобы открыть меню (или перетащите)")
        end

        function win:SyncMiniButton()
            if win.MiniButton then
                win.MiniButton.Visible = (not win._visible) and (cfg().UI.MiniButton ~= false)
            end
        end

        function win:SyncMenuBlur()
            setMenuBlur(win._visible)
        end

        function win:ApplyUiScale()
            local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
            if win._visible then
                twS(mainScale, 0.18, Enum.EasingStyle.Quart, { Scale = curSc })
                twS(mainGlowScale, 0.18, Enum.EasingStyle.Quart, { Scale = curSc })
                if cfg().UI.ShowPreview ~= false then
                    twS(previewScale, 0.18, Enum.EasingStyle.Quart, { Scale = curSc })
                    twS(prevGlowScale, 0.18, Enum.EasingStyle.Quart, { Scale = curSc })
                end
            else
                mainScale.Scale = curSc
                mainGlowScale.Scale = curSc
                previewScale.Scale = curSc
                prevGlowScale.Scale = curSc
            end
            syncPreviewPos()
        end

        local visToken = 0
        function win:SetPreviewVisible(v)
            cfg().UI.ShowPreview = v and true or false
            local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
            local want = win._visible and cfg().UI.ShowPreview
            if want then
                syncPreviewPos()
                previewScale.Scale = curSc * 0.93
                prevGlowScale.Scale = curSc * 0.93
                previewWin.Visible = true
                prevGlow.Visible = true
                twS(previewScale, 0.22, Enum.EasingStyle.Back, { Scale = curSc })
                twS(prevGlowScale, 0.22, Enum.EasingStyle.Back, { Scale = curSc })
            else
                previewWin.Visible = false
                prevGlow.Visible = false
            end
            tw(prevBtn, 0.14, {
                BackgroundColor3 = cfg().UI.ShowPreview and TH.AccentSoft or TH.CtrlBg,
                TextColor3 = cfg().UI.ShowPreview and TH.Accent or TH.SubText,
            })
            prevBtnStroke.Color = cfg().UI.ShowPreview and TH.Accent or TH.Border
            prevBtnStroke.Transparency = cfg().UI.ShowPreview and 0.18 or 0.12
            if lib.Toggles and lib.Toggles.UiPreviewOn and lib.Toggles.UiPreviewOn.Value ~= cfg().UI.ShowPreview then
                pcall(function() lib.Toggles.UiPreviewOn:SetValue(cfg().UI.ShowPreview) end)
            end
        end

        function win:SetVisible(v)
            win._visible = v and true or false
            visToken += 1
            local tok = visToken
            local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
            setMenuBlur(win._visible)
            win:SyncMiniButton()
            if win._visible then
                mainScale.Scale = curSc * 0.93
                mainGlowScale.Scale = curSc * 0.93
                main.Visible = true
                mainGlow.Visible = true
                twS(mainScale, 0.24, Enum.EasingStyle.Back, { Scale = curSc })
                twS(mainGlowScale, 0.24, Enum.EasingStyle.Back, { Scale = curSc })
                if cfg().UI.ShowPreview ~= false then
                    syncPreviewPos()
                    previewScale.Scale = curSc * 0.93
                    prevGlowScale.Scale = curSc * 0.93
                    previewWin.Visible = true
                    prevGlow.Visible = true
                    twS(previewScale, 0.26, Enum.EasingStyle.Back, { Scale = curSc })
                    twS(prevGlowScale, 0.26, Enum.EasingStyle.Back, { Scale = curSc })
                else
                    previewWin.Visible = false
                    prevGlow.Visible = false
                end
            else
                closeActivePopup()
                hideTip()
                tw(mainScale, 0.13, { Scale = curSc * 0.94 })
                tw(mainGlowScale, 0.13, { Scale = curSc * 0.94 })
                tw(previewScale, 0.13, { Scale = curSc * 0.94 })
                tw(prevGlowScale, 0.13, { Scale = curSc * 0.94 })
                task.delay(0.13, function()
                    if visToken == tok and not win._visible then
                        main.Visible = false
                        mainGlow.Visible = false
                        previewWin.Visible = false
                        prevGlow.Visible = false
                    end
                end)
            end
        end

        conn(prevBtn.MouseEnter, function()
            if cfg().UI.ShowPreview == false then tw(prevBtn, 0.12, { BackgroundColor3 = TH.CtrlHover, BackgroundTransparency = 0 }) end
        end)
        conn(prevBtn.MouseLeave, function()
            tw(prevBtn, 0.12, { BackgroundColor3 = (cfg().UI.ShowPreview ~= false) and TH.AccentSoft or TH.CtrlBg, BackgroundTransparency = TH.CtrlAlpha })
        end)
        conn(closeBtn.MouseEnter, function()
            tw(closeBtn, 0.12, { BackgroundColor3 = TH.IsDark and rgb(95, 28, 42) or rgb(253, 232, 235), BackgroundTransparency = 0, TextColor3 = rgb(245, 78, 98) })
            tw(closeBtnSt, 0.12, { Color = rgb(245, 78, 98) })
        end)
        conn(closeBtn.MouseLeave, function()
            tw(closeBtn, 0.12, { BackgroundColor3 = TH.CtrlBg, BackgroundTransparency = TH.CtrlAlpha, TextColor3 = TH.SubText })
            tw(closeBtnSt, 0.12, { Color = TH.Border })
        end)
        conn(prevBtn.MouseButton1Click, function()
            playUiClick(1.06)
            win:SetPreviewVisible(not (cfg().UI.ShowPreview ~= false))
        end)
        conn(closeBtn.MouseButton1Click, function()
            playUiClick(0.92)
            win:SetVisible(false)
        end)
        setMenuBlur(true)

        conn(UIS.InputBegan, function(inp, gp)
            if lib._unloaded or gp then return end
            if UIS:GetFocusedTextBox() then return end
            if lib._listeningKey then return end
            local kb = lib.ToggleKeybind
            local keyName = kb and kb.Value or "RightShift"
            if keyName == "None" or keyName == "" then return end
            if inp.KeyCode ~= Enum.KeyCode.Unknown and inp.KeyCode.Name == keyName then
                win:SetVisible(not win._visible)
            end
        end)

        local function syncSideBarPos(tabObj, instant)
            if not (tabObj and tabObj.btn and tabObj.btn.Parent) then return end
            local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
            local relY = ((tabObj.btn.AbsolutePosition.Y - sidebar.AbsolutePosition.Y) + (tabObj.btn.AbsoluteSize.Y * 0.5)) / curSc
            local sideH = sidebar.AbsoluteSize.Y / curSc
            if relY > 42 and relY < sideH - 44 then
                sideActiveBar.Visible = true
                if instant then
                    sideActiveBar.Position = UDim2.fromOffset(9, relY)
                else
                    sideActiveBar.Size = UDim2.fromOffset(3, 8)
                    twS(sideActiveBar, 0.22, Enum.EasingStyle.Back, { Position = UDim2.fromOffset(9, relY), Size = UDim2.fromOffset(3, 16) })
                end
            else
                sideActiveBar.Visible = false
            end
        end
        conn(tabScroll:GetPropertyChangedSignal("CanvasPosition"), function()
            if win._activeTab then syncSideBarPos(win._activeTab, true) end
        end)

        local function cascadeColumn(col)
            if not col then return end
            local idx = 0
            for _, ch in ipairs(col:GetChildren()) do
                if ch:IsA("Frame") and ch.Name == "PanelBg" then
                    idx += 1
                    local hdr = ch:FindFirstChild("CardHdr")
                    local pill = hdr and hdr:FindFirstChild("NoPanelBg")
                    if pill then
                        pill.Size = UDim2.fromOffset(3, 4)
                        local d = min(idx - 1, 5) * 0.025
                        task.delay(d, function()
                            if pill and pill.Parent then
                                twS(pill, 0.22, Enum.EasingStyle.Back, { Size = UDim2.fromOffset(3, 11) })
                            end
                        end)
                    end
                end
            end
        end

        local function selectTab(tabObj)
            if win._activeTab == tabObj then return end
            closeActivePopup()
            hideTip()
            for _, t in ipairs(win._tabs) do
                local on = (t == tabObj)
                t.page.Visible = on
                if on then
                    t.bar.Visible = false
                    if t.leftCol then
                        t.leftCol.Position = UDim2.fromOffset(0, 10)
                        twS(t.leftCol, 0.20, Enum.EasingStyle.Quart, { Position = UDim2.fromOffset(0, 0) })
                        cascadeColumn(t.leftCol)
                    end
                    if t.rightCol then
                        t.rightCol.Position = UDim2.new(0.5, 5, 0, 14)
                        twS(t.rightCol, 0.24, Enum.EasingStyle.Quart, { Position = UDim2.new(0.5, 5, 0, 0) })
                        cascadeColumn(t.rightCol)
                    end
                    if t.iconScale then
                        t.iconScale.Scale = 1.20
                        twS(t.iconScale, 0.22, Enum.EasingStyle.Back, { Scale = 1 })
                    end
                    task.defer(function() syncSideBarPos(t, false) end)
                else
                    t.bar.Visible = false
                end
                tw(t.btn, 0.16, {
                    BackgroundColor3 = on and TH.AccentSoft or TH.SideBg,
                    BackgroundTransparency = on and 0.18 or 1,
                })
                if t.btnStroke then
                    t.btnStroke.Color = on and TH.Accent or TH.Border
                    tw(t.btnStroke, 0.16, { Transparency = on and 0.28 or 1 })
                end
                t.lbl.TextColor3 = on and TH.Text or TH.SubText
                t.lbl.Font = on and F_BOLD or F_MED
                if t.icon then
                    t.icon.setColor(on and TH.Accent or TH.SubText)
                end
            end
            win._activeTab = tabObj
            topTitle.Position = UDim2.fromOffset(22, 0)
            topTitle.TextTransparency = 0.55
            topTitle.Text = tabObj.name
            twS(topTitle, 0.18, Enum.EasingStyle.Quart, { Position = UDim2.fromOffset(14, 0), TextTransparency = 0 })
        end
        tinsert(lib._accentRefs, {
            fn = function()
                if win._activeTab and win._activeTab.icon then
                    win._activeTab.icon.setColor(TH.Accent)
                end
                if win._activeTab and win._activeTab.btn then
                    win._activeTab.btn.BackgroundColor3 = TH.AccentSoft
                    if win._activeTab.btnStroke then win._activeTab.btnStroke.Color = TH.Accent end
                end
            end,
        })
        regThemeFn(function()
            for _, t in ipairs(win._tabs) do
                local on = (t == win._activeTab)
                t.btn.BackgroundColor3 = on and TH.AccentSoft or TH.SideBg
                t.btn.BackgroundTransparency = on and 0.18 or 1
                if t.btnStroke then
                    t.btnStroke.Color = on and TH.Accent or TH.Border
                    t.btnStroke.Transparency = on and 0.28 or 1
                end
                t.lbl.TextColor3 = on and TH.Text or TH.SubText
                if t.icon then t.icon.setColor(on and TH.Accent or TH.SubText) end
            end
        end)

        do
            local searchPopup = nil
            local function closeSearchPopup()
                if searchPopup then pcall(function() searchPopup:Destroy() end) searchPopup = nil end
                lib._searchPopup = nil
            end
            local function rebuildSearchPopup()
                closeSearchPopup()
                local q = string.lower((searchBox.Text or ""):match("^%s*(.-)%s*$") or "")
                if #q < 2 then return end
                local hits = {}
                for _, item in ipairs(lib._searchItems) do
                    if string.find(item.lower, q, 1, true) then
                        hits[#hits + 1] = item
                        if #hits >= 8 then break end
                    end
                end
                if #hits == 0 then return end
                local sp = searchWrap.AbsolutePosition
                local ss = searchWrap.AbsoluteSize
                local ovPos, ovSize = overlay.AbsolutePosition, overlay.AbsoluteSize
                local curCam = workspace.CurrentCamera
                local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                local maxW = (ovSize.X > 100) and ovSize.X or cvp.X
                local sx = clamp((sp.X - ovPos.X) - 70, 8, max(8, maxW - 268))
                searchPopup = mk("Frame", {
                    Position = UDim2.fromOffset(sx, (sp.Y - ovPos.Y) + ss.Y + 5),
                    Size = UDim2.fromOffset(260, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = TH.DropBg,
                    BackgroundTransparency = 0.02,
                    ZIndex = 75,
                }, overlay)
                lib._searchPopup = searchPopup
                corner(searchPopup, 8)
                themedStroke(searchPopup, "BorderStrong", 1, 0.12)
                pad(searchPopup, 5, 5, 5, 5)
                mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, searchPopup)
                for _, hItem in ipairs(hits) do
                    local row = mk("TextButton", {
                        Size = UDim2.new(1, 0, 0, 32),
                        BackgroundColor3 = TH.CtrlHover,
                        BackgroundTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        ZIndex = 76,
                    }, searchPopup)
                    corner(row, 5)
                    mk("TextLabel", {
                        Position = UDim2.fromOffset(8, 2),
                        Size = UDim2.new(1, -16, 0, 15),
                        BackgroundTransparency = 1,
                        Font = F_BOLD,
                        TextSize = 11,
                        TextColor3 = TH.Text,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Text = hItem.text,
                        ZIndex = 77,
                    }, row)
                    mk("TextLabel", {
                        Position = UDim2.fromOffset(8, 17),
                        Size = UDim2.new(1, -16, 0, 12),
                        BackgroundTransparency = 1,
                        Font = F_REG,
                        TextSize = 10,
                        TextColor3 = TH.SubText,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Text = hItem.tab .. " · " .. hItem.group,
                        ZIndex = 77,
                    }, row)
                    conn(row.MouseEnter, function() tw(row, 0.08, { BackgroundTransparency = 0.20 }) end)
                    conn(row.MouseLeave, function() tw(row, 0.08, { BackgroundTransparency = 1 }) end)
                    conn(row.MouseButton1Down, function()
                        playUiClick(1.08)
                        selectTab(hItem.tabObj)
                        if hItem.expandGroup then pcall(hItem.expandGroup) end
                        local targetInst = (hItem.ctrl and hItem.ctrl.Parent) and hItem.ctrl or (hItem.cardStroke and hItem.cardStroke.Parent)
                        local pg = hItem.tabObj and hItem.tabObj.page
                        if targetInst and pg then
                            task.defer(function()
                                if targetInst.Parent and pg.Parent then
                                    local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
                                    local ty = pg.CanvasPosition.Y + (targetInst.AbsolutePosition.Y - pg.AbsolutePosition.Y) / curSc - 14
                                    pg.CanvasPosition = v2(0, max(0, ty))
                                end
                            end)
                        end
                        if hItem.cardStroke then
                            hItem.cardStroke.Color = TH.Accent
                            task.delay(0.95, function()
                                if hItem.cardStroke and hItem.cardStroke.Parent then
                                    tw(hItem.cardStroke, 0.30, { Color = TH.Border })
                                end
                            end)
                        end
                        if hItem.ctrl and hItem.ctrl.Parent then
                            local hi = mk("UIStroke", {
                                Color = TH.Accent,
                                Thickness = 1.6,
                                Transparency = 0.05,
                                ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                            }, hItem.ctrl)
                            task.delay(0.85, function()
                                if hi and hi.Parent then
                                    tw(hi, 0.25, { Transparency = 1 })
                                    task.delay(0.26, function()
                                        if hi and hi.Parent then hi:Destroy() end
                                    end)
                                end
                            end)
                        end
                        closeSearchPopup()
                    end)
                end
            end
            conn(searchBox.Focused, function()
                tw(searchStroke, 0.14, { Color = TH.Accent, Transparency = 0.04 })
                twS(searchWrap, 0.16, Enum.EasingStyle.Quart, { Size = UDim2.fromOffset(182, 26) })
                rebuildSearchPopup()
            end)
            conn(searchBox.FocusLost, function()
                tw(searchStroke, 0.14, { Color = TH.BorderStrong, Transparency = 0.18 })
                tw(searchWrap, 0.16, { Size = UDim2.fromOffset(150, 26) })
                task.delay(0.16, function()
                    if not searchBox:IsFocused() then closeSearchPopup() end
                end)
            end)
            conn(searchBox:GetPropertyChangedSignal("Text"), rebuildSearchPopup)
        end

        -- Subtle Plexus + Eris Embers Layer + Animated Chibi Eris Mascot
        do
            local nodes, plines, embers = {}, {}, {}
            local N_COUNT, L_MAX, E_COUNT = 11, 28, 14
            for idx = 1, N_COUNT do
                local ang = (idx / N_COUNT) * math.pi * 2
                local f = mk("Frame", {
                    Size = UDim2.fromOffset(2, 2),
                    AnchorPoint = v2(0.5, 0.5),
                    BackgroundColor3 = TH.Plexus,
                    BackgroundTransparency = 0.65,
                    BorderSizePixel = 0,
                    ZIndex = 1,
                }, plexusLayer)
                corner(f, 99)
                nodes[idx] = {
                    x = (idx * 57) % 520,
                    y = (idx * 83) % 420,
                    vx = cos(ang) * (13 + (idx % 3) * 5),
                    vy = sin(ang) * (13 + ((idx + 1) % 3) * 5),
                    dot = f,
                }
            end
            for idx = 1, L_MAX do
                plines[idx] = mk("Frame", {
                    AnchorPoint = v2(0.5, 0.5),
                    BackgroundColor3 = TH.Plexus,
                    BorderSizePixel = 0,
                    Visible = false,
                    ZIndex = 1,
                }, plexusLayer)
            end
            for idx = 1, E_COUNT do
                local sz = 2 + (idx % 3)
                local ef = mk("Frame", {
                    Size = UDim2.fromOffset(sz, sz),
                    AnchorPoint = v2(0.5, 0.5),
                    BackgroundColor3 = (idx % 3 == 0) and rgb(255, 200, 125) or TH.Accent,
                    BackgroundTransparency = 0.45,
                    BorderSizePixel = 0,
                    Visible = false,
                    ZIndex = 2,
                }, plexusLayer)
                corner(ef, 99)
                embers[idx] = {
                    x = (idx * 47) % 520,
                    y = (idx * 61) % 420,
                    vy = 16 + (idx % 4) * 7,
                    phase = idx * 0.9,
                    gold = (idx % 3 == 0),
                    dot = ef,
                }
            end

            -- Animated Chibi Eris Mascot inside contentWrap (bottom-right)
            local mascotAnchor = mk("TextButton", {
                Name = "NoPanelBg",
                AnchorPoint = v2(1, 1),
                Position = UDim2.new(1, -12, 1, -10),
                Size = UDim2.fromOffset(84, 84),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Visible = (cfg().UI.ChibiEris ~= false),
                ZIndex = 18,
            }, contentWrap)
            local mascotScale = mk("UIScale", { Scale = 1 }, mascotAnchor)
            local mascotRig = mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(72, 72),
                BackgroundColor3 = TH.WinBg,
                BackgroundTransparency = 0.14,
                BorderSizePixel = 0,
                ZIndex = 19,
            }, mascotAnchor)
            corner(mascotRig, 99)
            local mascotRingSt = stroke(mascotRig, TH.Accent, 2, 0.15)
            regAccent(mascotRingSt, "Color", "solid")
            local mascotRingGrad = mk("UIGradient", {
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, WHITE),
                    ColorSequenceKeypoint.new(0.5, rgb(255, 205, 130)),
                    ColorSequenceKeypoint.new(1, WHITE),
                }),
            }, mascotRingSt)

            local chibiPreload = mk("ImageLabel", {
                Name = "NoPanelBg",
                Size = UDim2.fromOffset(1, 1),
                BackgroundTransparency = 1,
                ImageTransparency = 0.99,
                Image = "",
                ZIndex = 19,
            }, mascotRig)

            local chibiClip = mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(66, 66),
                BackgroundColor3 = TH.CardBg,
                BackgroundTransparency = 0.1,
                ClipsDescendants = true,
                BorderSizePixel = 0,
                ZIndex = 20,
            }, mascotRig)
            corner(chibiClip, 99)

            -- Minimal Crimson Eris loading emblem while GIF/art downloads
            local chibiPlaceholder = mk("Frame", {
                Name = "NoPanelBg",
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = rgb(32, 12, 18),
                BorderSizePixel = 0,
                ZIndex = 20,
            }, chibiClip)
            corner(chibiPlaceholder, 99)
            regAccent(mk("TextLabel", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 20,
                TextColor3 = TH.Accent,
                Text = "✦",
                ZIndex = 21,
            }, chibiPlaceholder), "TextColor3", "solid")

            -- Real Chibi Eris GIF / Art ImageLabel
            local chibiImg = mk("ImageLabel", {
                Name = "NoPanelBg",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                ScaleType = Enum.ScaleType.Crop,
                Image = "",
                Visible = false,
                ZIndex = 26,
            }, chibiClip)
            corner(chibiImg, 99)

            -- 4 Animated Sparkles orbiting Chibi Eris
            local chibiSparks = {}
            for sIdx = 1, 4 do
                local spLbl = mk("TextLabel", {
                    AnchorPoint = v2(0.5, 0.5),
                    Size = UDim2.fromOffset(12, 12),
                    BackgroundTransparency = 1,
                    Font = F_BOLD,
                    TextSize = (sIdx % 2 == 0) and 10 or 8,
                    TextColor3 = (sIdx % 2 == 0) and rgb(255, 205, 130) or TH.Accent,
                    Text = (sIdx == 3) and "♥" or "✦",
                    ZIndex = 27,
                }, mascotAnchor)
                chibiSparks[sIdx] = spLbl
            end

            -- Cute Tsundere Speech Bubble
            local chibiBubble = regTheme(mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(1, 1),
                Position = UDim2.new(1, -2, 0, -6),
                Size = UDim2.fromOffset(156, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = TH.DropBg,
                BackgroundTransparency = 0.06,
                Visible = false,
                ZIndex = 28,
            }, mascotAnchor), "BackgroundColor3", "DropBg")
            corner(chibiBubble, 8)
            local bubbleSt = stroke(chibiBubble, TH.Accent, 1.2, 0.14)
            regAccent(bubbleSt, "Color", "solid")
            pad(chibiBubble, 8, 8, 5, 5)
            local chibiQuote = regTheme(mk("TextLabel", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Font = F_MED,
                TextSize = 10,
                TextColor3 = TH.Text,
                TextWrapped = true,
                Text = "",
                ZIndex = 29,
            }, chibiBubble), "TextColor3", "Text")

            local ERIS_QUOTES = {
                "Хмпф! Чего тыкаешь?!",
                "Я — Великая Эрис Грейрат!",
                "Не смей промахиваться!",
                "Бака... ладно, я помогу!",
                "Выглядит шикарно же?!",
                "Всех разнесём!",
                "Только не пялься слишком долго!",
            }
            local quoteToken, hopUntil, quoteIdx = 0, 0, 0
            local chibiAnim = { frames = nil, delays = nil, idx = 1, acc = 0 }
            local function clampMascotPos()
                local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
                local cw = max(180, contentWrap.AbsoluteSize.X / curSc)
                local ch = max(160, contentWrap.AbsoluteSize.Y / curSc)
                mascotAnchor.Position = UDim2.new(
                    1, clamp(mascotAnchor.Position.X.Offset, -(cw - 94), -8),
                    1, clamp(mascotAnchor.Position.Y.Offset, -(ch - 134), -8)
                )
            end
            conn(contentWrap:GetPropertyChangedSignal("AbsoluteSize"), clampMascotPos)

            local function sayEris(txt)
                quoteToken += 1
                local qt = quoteToken
                if not txt then
                    quoteIdx = (quoteIdx % #ERIS_QUOTES) + 1
                    txt = ERIS_QUOTES[quoteIdx]
                end
                local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
                local cw = max(180, contentWrap.AbsoluteSize.X / curSc)
                local ch = max(160, contentWrap.AbsoluteSize.Y / curSc)
                local flipX = mascotAnchor.Position.X.Offset < -(cw - 245)
                local flipY = mascotAnchor.Position.Y.Offset < -(ch - 145)
                chibiBubble.AnchorPoint = v2(flipX and 0 or 1, flipY and 0 or 1)
                chibiBubble.Position = UDim2.new(flipX and 0 or 1, flipX and 2 or -2, flipY and 1 or 0, flipY and 6 or -6)
                chibiQuote.Text = txt
                chibiBubble.Visible = true
                task.delay(2.4, function()
                    if quoteToken == qt and chibiBubble and chibiBubble.Parent then
                        chibiBubble.Visible = false
                    end
                end)
            end

            local cDrag, cMoved, cStart, cPosStart = false, false, nil, nil
            conn(mascotAnchor.InputBegan, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    cDrag, cMoved = true, false
                    cStart = inp.Position
                    cPosStart = mascotAnchor.Position
                end
            end)
            conn(UIS.InputChanged, function(inp)
                if cDrag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                    local d = inp.Position - cStart
                    if d.Magnitude > 6 then cMoved = true end
                    if cMoved then
                        local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
                        local cw = max(180, contentWrap.AbsoluteSize.X / curSc)
                        local ch = max(160, contentWrap.AbsoluteSize.Y / curSc)
                        mascotAnchor.Position = UDim2.new(
                            1, clamp(cPosStart.X.Offset + d.X / curSc, -(cw - 94), -8),
                            1, clamp(cPosStart.Y.Offset + d.Y / curSc, -(ch - 134), -8)
                        )
                    end
                end
            end)
            conn(UIS.InputEnded, function(inp)
                if cDrag and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
                    cDrag = false
                    if not cMoved then
                        playUiClick(1.22)
                        hopUntil = clock() + 0.42
                        mascotScale.Scale = 0.86
                        twS(mascotScale, 0.28, Enum.EasingStyle.Back, { Scale = 1.06 })
                        task.delay(0.28, function()
                            if mascotScale and mascotScale.Parent then tw(mascotScale, 0.16, { Scale = 1 }) end
                        end)
                        sayEris()
                        local rawId = string.lower((cfg().UI.ChibiId or ""):match("^%s*(.-)%s*$") or "")
                        local isPool = (rawId == "" or rawId == "chibi" or rawId == "чиби" or rawId:match("^eris:") ~= nil)
                        if isPool and UiBg and UiBg.nextChibi then pcall(UiBg.nextChibi) end
                    end
                end
            end)

            function win:SetChibiImage(assetOrList, delays)
                if type(assetOrList) == "table" then
                    local fr = assetOrList.frames or assetOrList
                    local dl = delays or assetOrList.delays
                    if type(fr) == "table" and #fr >= 1 then
                        chibiAnim.frames = fr
                        chibiAnim.delays = dl
                        chibiAnim.idx = 1
                        chibiAnim.acc = 0
                        chibiImg.Image = fr[1]
                        chibiImg.Visible = true
                        chibiPlaceholder.Visible = false
                        chibiPreload.Image = fr[2] or fr[1]
                        if #fr > 1 then
                            task.spawn(function()
                                pcall(function()
                                    local cp = game:GetService("ContentProvider")
                                    cp:PreloadAsync(fr)
                                end)
                            end)
                        end
                        return
                    end
                elseif type(assetOrList) == "string" and assetOrList ~= "" then
                    chibiAnim.frames = nil
                    chibiAnim.delays = nil
                    chibiAnim.idx = 1
                    chibiAnim.acc = 0
                    chibiImg.Image = assetOrList
                    chibiImg.Visible = true
                    chibiPlaceholder.Visible = false
                    chibiPreload.Image = ""
                    return
                end
                chibiAnim.frames = nil
                chibiAnim.delays = nil
                chibiAnim.idx = 1
                chibiAnim.acc = 0
                chibiImg.Image = ""
                chibiImg.Visible = false
                chibiPlaceholder.Visible = true
                chibiPreload.Image = ""
            end
            function win:SetChibiVisible(v)
                mascotAnchor.Visible = v and true or false
            end

            conn(RunService.RenderStepped, function(dt)
                if win._visible then
                    local tUi = clock()
                    mainTopGrad.Offset = v2(sin(tUi * 1.15) * 0.45, 0)
                    brandShimmer.Offset = v2(sin(tUi * 0.85) * 0.65, 0)
                    avatarRingGrad.Rotation = (tUi * 52) % 360
                    brandDotScale.Scale = 0.92 + (sin(tUi * 2.8) + 1) * 0.08

                    -- Animated GIF frame stepper & gentle float for Chibi Eris
                    if mascotAnchor.Visible then
                        mascotRingGrad.Rotation = (-tUi * 64) % 360
                        local fr = chibiAnim.frames
                        if fr and #fr > 1 then
                            local dl = chibiAnim.delays
                            chibiAnim.acc += min(dt or 0.016, 0.1)
                            local curD = max(0.02, (dl and dl[chibiAnim.idx]) or 0.08)
                            local guard = 0
                            while chibiAnim.acc >= curD and guard < 4 do
                                chibiAnim.acc -= curD
                                chibiAnim.idx = (chibiAnim.idx % #fr) + 1
                                curD = max(0.02, (dl and dl[chibiAnim.idx]) or 0.08)
                                guard += 1
                            end
                            local wantImg = fr[chibiAnim.idx]
                            if chibiImg.Image ~= wantImg then
                                chibiImg.Image = wantImg
                                chibiPreload.Image = fr[(chibiAnim.idx % #fr) + 1]
                            end
                        end
                        local hopPhase = (tUi < hopUntil) and abs(sin((hopUntil - tUi) * 14)) * 9 or 0
                        local idleBob = sin(tUi * 3.8) * 3.2 - hopPhase
                        local sway = sin(tUi * 2.3) * 4.5
                        local squash = sin(tUi * 3.8) * 0.03
                        mascotRig.Position = UDim2.new(0.5, 0, 0.5, idleBob)
                        mascotRig.Rotation = sway
                        if tUi >= hopUntil then
                            mascotRig.Size = UDim2.fromOffset(72 * (1 - squash * 0.6), 72 * (1 + squash))
                        else
                            mascotRig.Size = UDim2.fromOffset(72, 72)
                        end
                        for sIdx = 1, 4 do
                            local sp = chibiSparks[sIdx]
                            local ang = tUi * 1.9 + sIdx * 1.57
                            local rx = 42 + sin(tUi * 2.4 + sIdx) * 4
                            local ry = 42 + cos(tUi * 2.1 + sIdx) * 4
                            sp.Position = UDim2.new(0.5, cos(ang) * rx * 0.72, 0.5, sin(ang) * ry * 0.72 + idleBob * 0.4)
                            sp.TextTransparency = 0.18 + (sin(tUi * 4.5 + sIdx * 1.4) + 1) * 0.34
                            sp.TextColor3 = (sIdx % 2 == 0) and rgb(255, 205, 130) or TH.Accent
                        end
                    end
                end

                local fxOn = win._visible and (cfg().UI.Plexus ~= false)
                if plexusLayer.Visible ~= fxOn then plexusLayer.Visible = fxOn end
                if not fxOn then return end
                local fxMode = cfg().UI.BgFxMode or "Смешанный"
                local showPlex = (fxMode == "Сетка (Plexus)" or fxMode == "Смешанный")
                local showEmbers = (fxMode == "Искры Эрис" or fxMode == "Смешанный")
                local sz, ap = plexusLayer.AbsoluteSize, plexusLayer.AbsolutePosition
                local w, h = max(120, sz.X), max(120, sz.Y)
                local step = min(dt or 0.016, 0.05)

                if showEmbers then
                    local tNow = clock()
                    for i = 1, E_COUNT do
                        local em = embers[i]
                        em.y -= em.vy * step
                        em.x += sin(tNow * 1.6 + em.phase) * 14 * step
                        if em.y < -6 then em.y = h + 6; em.x = ((i * 53 + floor(tNow * 19)) % max(40, w - 16)) + 8 end
                        if em.x < 4 then em.x = w - 6 elseif em.x > w - 4 then em.x = 6 end
                        em.dot.Visible = true
                        em.dot.Position = UDim2.fromOffset(em.x, em.y)
                        em.dot.BackgroundColor3 = em.gold and rgb(255, 200, 125) or TH.Accent
                        em.dot.BackgroundTransparency = 0.28 + (sin(tNow * 3.8 + em.phase) + 1) * 0.28
                    end
                else
                    for i = 1, E_COUNT do embers[i].dot.Visible = false end
                end

                if not showPlex then
                    for i = 1, N_COUNT do nodes[i].dot.Visible = false end
                    for i = 1, L_MAX do plines[i].Visible = false end
                    return
                end

                local mp = UIS:GetMouseLocation()
                local mx, my = mp.X - ap.X, mp.Y - ap.Y
                local mInside = mx >= 0 and mx <= w and my >= 0 and my <= h
                for i = 1, N_COUNT do
                    local nd = nodes[i]
                    nd.dot.Visible = true
                    nd.x += nd.vx * step
                    nd.y += nd.vy * step
                    if nd.x < 8 then nd.x = 8; nd.vx = abs(nd.vx) elseif nd.x > w - 8 then nd.x = w - 8; nd.vx = -abs(nd.vx) end
                    if nd.y < 8 then nd.y = 8; nd.vy = abs(nd.vy) elseif nd.y > h - 8 then nd.y = h - 8; nd.vy = -abs(nd.vy) end
                    nd.dot.Position = UDim2.fromOffset(nd.x, nd.y)
                    local nearCursor = false
                    if mInside then
                        local cdx, cdy = nd.x - mx, nd.y - my
                        if cdx * cdx + cdy * cdy < 10000 then nearCursor = true end
                    end
                    nd.dot.BackgroundColor3 = nearCursor and TH.Accent or TH.Plexus
                    nd.dot.BackgroundTransparency = nearCursor and 0.35 or 0.65
                end
                local li = 0
                for i = 1, N_COUNT - 1 do
                    local a = nodes[i]
                    for j = i + 1, N_COUNT do
                        local b = nodes[j]
                        local dx, dy = b.x - a.x, b.y - a.y
                        local d2 = dx * dx + dy * dy
                        if d2 < 18225 then
                            li += 1
                            if li <= L_MAX then
                                drawLineFrame(plines[li], a.x, a.y, b.x, b.y, TH.Plexus, 1, 0.72 + (sqrt(d2) / 135) * 0.24)
                            end
                        end
                    end
                end
                if mInside then
                    for i = 1, N_COUNT do
                        local a = nodes[i]
                        local dx, dy = mx - a.x, my - a.y
                        local d2 = dx * dx + dy * dy
                        if d2 < 10000 and li < L_MAX then
                            li += 1
                            drawLineFrame(plines[li], a.x, a.y, mx, my, TH.Accent, 1, 0.65 + (sqrt(d2) / 100) * 0.30)
                        end
                    end
                end
                for i = li + 1, L_MAX do plines[i].Visible = false end
            end)
        end

        -- Live Interactive 3D Skin & ESP Preview Panel
        do
            local pHead = regTheme(mk("Frame", {
                Name = "PanelBg",
                Size = UDim2.new(1, 0, 0, 42),
                BackgroundColor3 = TH.TopBg,
                BackgroundTransparency = 0.02,
                ZIndex = 4,
            }, previewWin), "BackgroundColor3", "TopBg")
            regTheme(mk("Frame", {
                Position = UDim2.new(0, 0, 1, -1),
                Size = UDim2.new(1, 0, 0, 1),
                BackgroundColor3 = TH.Border,
                BackgroundTransparency = 0.25,
                BorderSizePixel = 0,
                ZIndex = 5,
            }, pHead), "BackgroundColor3", "Border")
            regTheme(mk("TextLabel", {
                Position = UDim2.fromOffset(12, 0),
                Size = UDim2.new(1, -112, 1, 0),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 13,
                TextColor3 = TH.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = "3D Превью",
                ZIndex = 5,
            }, pHead), "TextColor3", "Text")

            local autoSpin = true
            local pRefresh = regTheme(regTheme(regTheme(mk("TextButton", {
                AnchorPoint = v2(1, 0.5),
                Position = UDim2.new(1, -80, 0.5, 0),
                Size = UDim2.fromOffset(22, 22),
                BackgroundColor3 = TH.CtrlBg,
                BackgroundTransparency = TH.CtrlAlpha,
                Font = F_BOLD,
                TextSize = 12,
                TextColor3 = TH.SubText,
                Text = "↻",
                AutoButtonColor = false,
                ZIndex = 5,
            }, pHead), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha"), "TextColor3", "SubText")
            corner(pRefresh, 6)
            themedStroke(pRefresh, "Border", 1, 0.12)
            bindTooltip(pRefresh, "Обновить 3D модель скина")

            local pOrbit = mk("TextButton", {
                AnchorPoint = v2(1, 0.5),
                Position = UDim2.new(1, -54, 0.5, 0),
                Size = UDim2.fromOffset(22, 22),
                BackgroundColor3 = TH.AccentSoft,
                BackgroundTransparency = TH.CtrlAlpha,
                Font = F_BOLD,
                TextSize = 12,
                TextColor3 = TH.Accent,
                Text = "⟳",
                AutoButtonColor = false,
                ZIndex = 5,
            }, pHead)
            corner(pOrbit, 6)
            local pOrbitSt = stroke(pOrbit, TH.Accent, 1, 0.18)
            tinsert(lib._accentRefs, {
                fn = function()
                    if pOrbit and pOrbit.Parent then
                        pOrbit.BackgroundColor3 = autoSpin and TH.AccentSoft or TH.CtrlBg
                        pOrbit.BackgroundTransparency = TH.CtrlAlpha
                        pOrbit.TextColor3 = autoSpin and TH.Accent or TH.SubText
                        pOrbitSt.Color = autoSpin and TH.Accent or TH.Border
                        pOrbitSt.Transparency = autoSpin and 0.18 or 0.12
                    end
                end,
            })
            bindTooltip(pOrbit, "Автовращение 3D модели")

            local pToggle = mk("TextButton", {
                AnchorPoint = v2(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(40, 22),
                BackgroundColor3 = TH.CtrlBg,
                BackgroundTransparency = TH.CtrlAlpha,
                Font = F_BOLD,
                TextSize = 10,
                TextColor3 = TH.SubText,
                Text = "ВХ",
                AutoButtonColor = false,
                ZIndex = 5,
            }, pHead)
            corner(pToggle, 6)
            local pToggleSt = stroke(pToggle, TH.Border, 1, 0.12)
            conn(pToggle.MouseButton1Click, function()
                cfg().ESP.Enabled = not cfg().ESP.Enabled
                if lib.Toggles and lib.Toggles.EspOn then
                    pcall(function() lib.Toggles.EspOn:SetValue(cfg().ESP.Enabled) end)
                end
            end)

            local stage = regTheme(mk("Frame", {
                Name = "NoPanelBg",
                Position = UDim2.fromOffset(10, 52),
                Size = UDim2.new(1, -20, 1, -88),
                BackgroundColor3 = TH.StageMid,
                BackgroundTransparency = 0,
                Active = true,
                ClipsDescendants = true,
                ZIndex = 4,
            }, previewWin), "BackgroundColor3", "StageMid")
            corner(stage, 8)
            themedStroke(stage, "Border", 1, 0.15)
            local stageGrad = mk("UIGradient", {
                Rotation = 90,
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, TH.StageTop),
                    ColorSequenceKeypoint.new(0.65, TH.StageMid),
                    ColorSequenceKeypoint.new(1, TH.StageBot),
                }),
            }, stage)

            -- Soft studio radial glow behind character
            local stageAuraGlow = mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.48),
                Size = UDim2.fromOffset(170, 170),
                BackgroundColor3 = TH.AccentSoft,
                BackgroundTransparency = 0.45,
                BorderSizePixel = 0,
                ZIndex = 4,
            }, stage)
            corner(stageAuraGlow, 99)
            regAccent(stageAuraGlow, "BackgroundColor3", "soft")

            local vpFrame = regTheme(mk("ViewportFrame", {
                Name = "NoPanelBg",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Ambient = TH.StageAmb,
                LightColor = rgb(255, 250, 244),
                LightDirection = v3(0.55, -0.72, 0.72),
                ZIndex = 5,
            }, stage), "Ambient", "StageAmb")
            regThemeFn(function()
                if stageGrad and stageGrad.Parent then
                    stageGrad.Color = ColorSequence.new({
                        ColorSequenceKeypoint.new(0, TH.StageTop),
                        ColorSequenceKeypoint.new(0.65, TH.StageMid),
                        ColorSequenceKeypoint.new(1, TH.StageBot),
                    })
                end
            end)
            local vpWorld = mk("WorldModel", {}, vpFrame)
            local vpCam = mk("Camera", { FieldOfView = 35 }, vpFrame)
            vpFrame.CurrentCamera = vpCam

            -- Two-layer studio pedestal under avatar feet
            local stageDisc = regTheme(mk("Part", {
                Shape = Enum.PartType.Cylinder,
                Size = v3(0.06, 3.8, 3.8),
                CFrame = cfNew(0, -0.04, 0) * cfAng(0, 0, math.rad(90)),
                Anchored = true,
                CanCollide = false,
                Material = Enum.Material.SmoothPlastic,
                Color = TH.StageAmb,
                Transparency = 0.35,
            }, vpWorld), "Color", "StageAmb")
            local stageRingParts = {}
            for i = 1, 16 do
                local rp = mk("Part", {
                    Size = v3(0.42, 0.03, 0.06),
                    Anchored = true,
                    CanCollide = false,
                    Material = Enum.Material.Neon,
                    Color = TH.Accent,
                    Transparency = 0.25,
                }, vpWorld)
                regAccent(rp, "Color", "solid")
                stageRingParts[i] = rp
            end

            local fxFolder = mk("Folder", { Name = "Preview3DFx" }, vpWorld)
            local ov2d = mk("Frame", {
                Name = "NoPanelBg",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                ZIndex = 8,
            }, stage)

            local pvFooter = regTheme(mk("TextLabel", {
                Position = UDim2.new(0, 10, 1, -30),
                Size = UDim2.new(1, -20, 0, 22),
                BackgroundTransparency = 1,
                Font = F_MONO,
                TextSize = 10,
                TextColor3 = TH.SubText,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Text = "ЛКМ: вращать · Колесо: зум",
                ZIndex = 5,
            }, previewWin), "TextColor3", "SubText")

            -- 3D Character Clone & Rig State
            local rigModel, rigParts, rigHead = nil, {}, nil
            local rigCenterY, rigBaseDist = 2.6, 7.6
            local rigBMin, rigBMax = v3(-1.5, 0, -0.8), v3(1.5, 5.2, 0.8)
            local rigJoints = {}
            local rigEdges = {}
            local chamsApplied = false
            local buildToken = 0

            local CORE_BODY = {
                Head = true, Torso = true, UpperTorso = true, LowerTorso = true, HumanoidRootPart = true,
                ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true,
                LeftUpperArm = true, LeftLowerArm = true, LeftHand = true,
                RightUpperArm = true, RightLowerArm = true, RightHand = true,
                LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true,
                RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
            }

            local R15_EDGES = {
                { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
                { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" },
                { "UpperTorso", "RightUpperArm" }, { "RightUpperArm", "RightLowerArm" },
                { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" },
                { "LowerTorso", "RightUpperLeg" }, { "RightUpperLeg", "RightLowerLeg" },
            }
            local R6_EDGES = {
                { "Head", "Torso" },
                { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
                { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
            }

            local function makeFallbackR15()
                local m = Instance.new("Model")
                m.Name = "PreviewRig"
                local skin = rgb(238, 241, 247)
                local limb = rgb(222, 227, 238)
                local function bp(name, sz, pos, col, isHead)
                    local p = Instance.new("Part")
                    p.Name = name
                    p.Size = sz
                    p.CFrame = cfNew(pos)
                    p.Color = col
                    p.Material = Enum.Material.SmoothPlastic
                    p.TopSurface = Enum.SurfaceType.Smooth
                    p.BottomSurface = Enum.SurfaceType.Smooth
                    p.Anchored = true
                    p.CanCollide = false
                    if isHead then
                        local sm = Instance.new("SpecialMesh", p)
                        sm.MeshType = Enum.MeshType.Head
                        sm.Scale = v3(1.25, 1.25, 1.25)
                    end
                    p.Parent = m
                    return p
                end
                bp("HumanoidRootPart", v3(2, 2, 1), v3(0, 3, 0), skin).Transparency = 1
                bp("LowerTorso", v3(1.9, 0.7, 1.0), v3(0, 2.35, 0), limb)
                bp("UpperTorso", v3(2.0, 1.4, 1.05), v3(0, 3.4, 0), skin)
                bp("Head", v3(1.15, 1.15, 1.15), v3(0, 4.7, 0), skin, true)
                bp("LeftUpperArm", v3(0.75, 1.0, 0.75), v3(-1.45, 3.55, 0), skin)
                bp("LeftLowerArm", v3(0.7, 1.0, 0.7), v3(-1.45, 2.55, 0), limb)
                bp("RightUpperArm", v3(0.75, 1.0, 0.75), v3(1.45, 3.55, 0), skin)
                bp("RightLowerArm", v3(0.7, 1.0, 0.7), v3(1.45, 2.55, 0), limb)
                bp("LeftUpperLeg", v3(0.85, 1.0, 0.85), v3(-0.5, 1.5, 0), limb)
                bp("LeftLowerLeg", v3(0.8, 1.0, 0.8), v3(-0.5, 0.5, 0), skin)
                bp("RightUpperLeg", v3(0.85, 1.0, 0.85), v3(0.5, 1.5, 0), limb)
                bp("RightLowerLeg", v3(0.8, 1.0, 0.8), v3(0.5, 0.5, 0), skin)
                return m
            end

            local function sanitizeAndMountClone(mdl)
                if not mdl then return end
                if rigModel then pcall(function() rigModel:Destroy() end) rigModel = nil end
                table.clear(rigParts)
                table.clear(rigJoints)
                rigEdges = {}
                rigHead = nil
                chamsApplied = false

                local partGroup = {}
                for _, d in ipairs(mdl:GetDescendants()) do
                    if d:IsA("Weld") or d:IsA("Motor6D") or d:IsA("WeldConstraint") then
                        local p0, p1 = d.Part0, d.Part1
                        if p0 and p1 then
                            if p0.Name == "Head" then partGroup[p1] = "head"
                            elseif p1.Name == "Head" then partGroup[p0] = "head"
                            elseif p0.Name == "UpperTorso" or p0.Name == "Torso" then partGroup[p1] = "upper"
                            elseif p1.Name == "UpperTorso" or p1.Name == "Torso" then partGroup[p0] = "upper"
                            end
                        end
                    end
                end

                for _, d in ipairs(mdl:GetDescendants()) do
                    if d:IsA("LuaSourceContainer") or d:IsA("Sound") or d:IsA("BillboardGui") or d:IsA("ScreenGui")
                        or d:IsA("SurfaceGui") or d:IsA("ForceField") or d:IsA("Highlight")
                        or d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Beam")
                        or d:IsA("Light") or d:IsA("Animator") or string.sub(d.Name, 1, 7) == "Glupost" then
                        pcall(function() d:Destroy() end)
                    elseif d:IsA("Humanoid") then
                        pcall(function()
                            d.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
                            d.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
                            d.PlatformStand = true
                        end)
                    end
                end

                local root = mdl:FindFirstChild("HumanoidRootPart") or mdl:FindFirstChild("UpperTorso") or mdl:FindFirstChild("Torso") or mdl:FindFirstChildWhichIsA("BasePart")
                if not root then
                    pcall(function() mdl:Destroy() end)
                    return
                end
                local rootPos = root.CFrame.Position
                local invRot = (root.CFrame - rootPos):Inverse()
                local minX, minY, minZ = 1e6, 1e6, 1e6
                local maxX, maxY, maxZ = -1e6, -1e6, -1e6
                local cMinX, cMinY, cMinZ = 1e6, 1e6, 1e6
                local cMaxX, cMaxY, cMaxZ = -1e6, -1e6, -1e6
                local hasCore = false

                local allParts = {}
                for _, d in ipairs(mdl:GetDescendants()) do
                    if d:IsA("BasePart") then
                        d.Anchored = true
                        d.CanCollide = false
                        d.CanTouch = false
                        d.CanQuery = false
                        d.CFrame = invRot * (d.CFrame - rootPos)
                        allParts[#allParts + 1] = d
                        local p, hs = d.Position, d.Size * 0.5
                        minX = min(minX, p.X - hs.X); maxX = max(maxX, p.X + hs.X)
                        minY = min(minY, p.Y - hs.Y); maxY = max(maxY, p.Y + hs.Y)
                        minZ = min(minZ, p.Z - hs.Z); maxZ = max(maxZ, p.Z + hs.Z)
                        if CORE_BODY[d.Name] and d.Name ~= "HumanoidRootPart" then
                            hasCore = true
                            cMinX = min(cMinX, p.X - hs.X); cMaxX = max(cMaxX, p.X + hs.X)
                            cMinY = min(cMinY, p.Y - hs.Y); cMaxY = max(cMaxY, p.Y + hs.Y)
                            cMinZ = min(cMinZ, p.Z - hs.Z); cMaxZ = max(cMaxZ, p.Z + hs.Z)
                        end
                    end
                end

                if #allParts == 0 then
                    pcall(function() mdl:Destroy() end)
                    return
                end

                local shiftY = -minY
                for _, d in ipairs(allParts) do
                    d.CFrame = d.CFrame + v3(0, shiftY, 0)
                    local grp = partGroup[d]
                    if not grp then
                        if d.Name == "Head" then
                            grp = "head"
                        elseif d.Name == "UpperTorso" or d.Name == "Torso" or d.Name == "LeftUpperArm" or d.Name == "LeftLowerArm" or d.Name == "LeftHand"
                            or d.Name == "RightUpperArm" or d.Name == "RightLowerArm" or d.Name == "RightHand" or d.Name == "Left Arm" or d.Name == "Right Arm" then
                            grp = "upper"
                        elseif d:FindFirstAncestorWhichIsA("Accessory") then
                            grp = (d.Position.Y > (minY + shiftY + (maxY - minY) * 0.72)) and "head" or "upper"
                        else
                            grp = "lower"
                        end
                    end
                    rigParts[#rigParts + 1] = {
                        part = d, col = d.Color, mat = d.Material, tr = d.Transparency, refl = d.Reflectance,
                        baseCF = d.CFrame, group = grp,
                    }
                    if d.Name == "Head" then rigHead = d end
                    if CORE_BODY[d.Name] and d.Name ~= "HumanoidRootPart" then
                        rigJoints[d.Name] = d
                    end
                end

                if hasCore then
                    rigBMin = v3(cMinX, cMinY + shiftY, cMinZ)
                    rigBMax = v3(cMaxX, cMaxY + shiftY, cMaxZ)
                else
                    rigBMin = v3(minX, minY + shiftY, minZ)
                    rigBMax = v3(maxX, maxY + shiftY, maxZ)
                end

                local fullH = max(3.5, (maxY - minY))
                local fullW = max(2.2, (maxX - minX))
                rigCenterY = (rigBMin.Y + rigBMax.Y) * 0.52
                rigBaseDist = clamp(max(fullH * 1.46, fullW * 1.85), 5.8, 12.5)
                rigEdges = rigJoints.UpperTorso and R15_EDGES or R6_EDGES
                mdl.Parent = vpWorld
                rigModel = mdl
            end

            local function clonePlayerRig()
                buildToken += 1
                local tok = buildToken
                local char = LP and LP.Character
                if char then
                    local oldArch = char.Archivable
                    pcall(function() char.Archivable = true end)
                    local okC, cl = pcall(char.Clone, char)
                    pcall(function() char.Archivable = oldArch end)
                    if okC and cl and cl:FindFirstChildWhichIsA("BasePart") then
                        sanitizeAndMountClone(cl)
                        return
                    elseif cl then
                        pcall(function() cl:Destroy() end)
                    end
                end
                sanitizeAndMountClone(makeFallbackR15())
                if LP and LP.UserId and LP.UserId > 0 then
                    task.spawn(function()
                        local okU, uMdl = pcall(Players.CreateHumanoidModelFromUserId, Players, LP.UserId)
                        if lib._unloaded or buildToken ~= tok then
                            if okU and uMdl then pcall(function() uMdl:Destroy() end) end
                            return
                        end
                        if okU and uMdl then
                            sanitizeAndMountClone(uMdl)
                        end
                    end)
                end
            end

            clonePlayerRig()
            if LP then
                conn(LP.CharacterAdded, function()
                    task.delay(1.1, function()
                        if not lib._unloaded then clonePlayerRig() end
                    end)
                end)
            end
            conn(pRefresh.MouseButton1Click, function()
                clonePlayerRig()
            end)

            -- 3D Camera Orbit & Zoom Interaction with smooth inertia + touch support
            local yaw, pitch, zoomMult = 0.34, 0.08, 1.0
            local targetYaw, targetPitch, targetZoom = 0.34, 0.08, 1.0
            local orbitDragging, lastMX, lastMY = false, 0, 0
            conn(pOrbit.MouseButton1Click, function()
                autoSpin = not autoSpin
                pOrbit.BackgroundColor3 = autoSpin and TH.AccentSoft or TH.CtrlBg
                pOrbit.BackgroundTransparency = TH.CtrlAlpha
                pOrbit.TextColor3 = autoSpin and TH.Accent or TH.SubText
                pOrbitSt.Color = autoSpin and TH.Accent or TH.Border
                pOrbitSt.Transparency = autoSpin and 0.18 or 0.12
            end)
            conn(stage.InputBegan, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    orbitDragging = true
                    lastMX, lastMY = inp.Position.X, inp.Position.Y
                end
            end)
            conn(stage.InputChanged, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseWheel then
                    targetZoom = clamp(targetZoom - inp.Position.Z * 0.09, 0.56, 1.75)
                end
            end)
            conn(UIS.InputChanged, function(inp)
                if orbitDragging and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                    local dx, dy = inp.Position.X - lastMX, inp.Position.Y - lastMY
                    lastMX, lastMY = inp.Position.X, inp.Position.Y
                    targetYaw -= dx * 0.013
                    targetPitch = clamp(targetPitch + dy * 0.009, -0.45, 0.62)
                end
            end)
            conn(UIS.InputEnded, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    orbitDragging = false
                end
            end)

            -- Reusable 3D SelfFX Preview Parts inside WorldModel
            local fxHatParts, fxAuraParts, fxWingParts, fxTrailParts, fxSatParts = {}, {}, {}, {}, {}
            local fxWingMeta, fxSatMeta = {}, {}
            local fxBuiltMode = { hat = "", aura = "", wing = "", trail = "", sat = "" }

            local function clearArr(arr)
                for i = #arr, 1, -1 do
                    pcall(function() arr[i]:Destroy() end)
                    arr[i] = nil
                end
            end
            local function mkFxPart(sz, col, mat, shape)
                local p = Instance.new("Part")
                p.Size = sz
                p.Color = col or WHITE
                p.Material = mat or Enum.Material.Neon
                if shape == "wedge" then
                    p.Shape = Enum.PartType.Wedge
                elseif shape == "sphere" then
                    p.Shape = Enum.PartType.Block
                    local sm = Instance.new("SpecialMesh")
                    sm.MeshType = Enum.MeshType.Sphere
                    sm.Parent = p
                else
                    p.Shape = shape or Enum.PartType.Block
                end
                p.Anchored = true
                p.CanCollide = false
                p.TopSurface = Enum.SurfaceType.Smooth
                p.BottomSurface = Enum.SurfaceType.Smooth
                p.Parent = fxFolder
                return p
            end

            -- 2D ESP Overlay Elements inside ov2d
            local pvFill = mk("Frame", { Name = "NoPanelBg", BorderSizePixel = 0, Visible = false, ZIndex = 8 }, ov2d)
            local pvFillBar = mk("Frame", { Name = "NoPanelBg", Size = UDim2.new(1, 0, 0, 2), BorderSizePixel = 0, Visible = false, ZIndex = 9 }, ov2d)
            local pvGlowBox = mk("Frame", { Name = "NoPanelBg", BackgroundTransparency = 1, Visible = false, ZIndex = 8 }, ov2d)
            local pvGlowSt = stroke(pvGlowBox, TH.Accent, 3, 0.65)
            local pvSegs = {}
            for i = 1, 24 do
                pvSegs[i] = mk("Frame", { Name = "NoPanelBg", AnchorPoint = v2(0.5, 0.5), BorderSizePixel = 0, Visible = false, ZIndex = 10 }, ov2d)
            end
            local pvLookLine = mk("Frame", { Name = "NoPanelBg", AnchorPoint = v2(0.5, 0.5), BorderSizePixel = 0, Visible = false, ZIndex = 11 }, ov2d)
            local pvHpBg = mk("Frame", { Name = "NoPanelBg", BackgroundColor3 = rgb(18, 22, 30), Visible = false, ZIndex = 10 }, ov2d)
            corner(pvHpBg, 2)
            local pvHpTrail = mk("Frame", { Name = "NoPanelBg", AnchorPoint = v2(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = rgb(255, 115, 130), BorderSizePixel = 0, ZIndex = 11 }, pvHpBg)
            local pvHpFill = mk("Frame", { Name = "NoPanelBg", AnchorPoint = v2(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = HP_GREEN, BorderSizePixel = 0, ZIndex = 12 }, pvHpBg)
            local pvHeadDot = mk("Frame", { Name = "NoPanelBg", AnchorPoint = v2(0.5, 0.5), Size = UDim2.fromOffset(7, 7), Visible = false, ZIndex = 12 }, ov2d)
            corner(pvHeadDot, 99)
            local pvHeadSt = stroke(pvHeadDot, BLACK, 1.2, 0.2)

            local pvBones, pvJointFrames = {}, {}
            for i = 1, 10 do
                pvBones[i] = mk("Frame", { Name = "NoPanelBg", AnchorPoint = v2(0.5, 0.5), BorderSizePixel = 0, Visible = false, ZIndex = 10 }, ov2d)
            end
            for i = 1, 11 do
                local jf = mk("Frame", { Name = "NoPanelBg", AnchorPoint = v2(0.5, 0.5), Size = UDim2.fromOffset(4, 4), BorderSizePixel = 0, Visible = false, ZIndex = 11 }, ov2d)
                corner(jf, 99)
                pvJointFrames[i] = jf
            end

            local pvNameBg = mk("Frame", { Name = "NoPanelBg", AnchorPoint = v2(0.5, 1), BackgroundColor3 = rgb(16, 18, 26), BackgroundTransparency = 0.20, Visible = false, ZIndex = 11 }, ov2d)
            corner(pvNameBg, 4)
            local pvNameBar = mk("Frame", { Name = "NoPanelBg", Position = UDim2.new(0, 1, 1, -2), Size = UDim2.new(1, -2, 0, 2), BorderSizePixel = 0, ZIndex = 12 }, pvNameBg)
            local pvNameLbl = mk("TextLabel", {
                AnchorPoint = v2(0.5, 1),
                Size = UDim2.fromOffset(130, 15),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 11,
                TextColor3 = WHITE,
                Text = "glupost",
                Visible = false,
                ZIndex = 13,
            }, ov2d)
            local pvSubLbl = mk("TextLabel", {
                AnchorPoint = v2(0.5, 0),
                Size = UDim2.fromOffset(160, 20),
                BackgroundTransparency = 1,
                Font = F_MONO,
                TextSize = 9,
                TextColor3 = TH.Text,
                TextStrokeColor3 = WHITE,
                TextStrokeTransparency = 0.25,
                TextYAlignment = Enum.TextYAlignment.Top,
                Text = "",
                Visible = false,
                ZIndex = 13,
            }, ov2d)

            local halfTanFov = math.tan(math.rad(36 * 0.5))
            local function projVP(wp, camCF, W, H, aspect)
                local rel = camCF:PointToObjectSpace(wp)
                if rel.Z >= -0.08 then return nil end
                local d = -rel.Z
                local hh = d * halfTanFov
                local hw = hh * aspect
                return v2((0.5 + rel.X / (2 * hw)) * W, (0.5 - rel.Y / (2 * hh)) * H)
            end

            conn(RunService.RenderStepped, function(dt)
                if not (win._visible and previewWin.Visible) then return end
                local tNow = clock()
                local fDt = min(dt or 0.016, 0.05)
                if autoSpin and not orbitDragging then
                    targetYaw += fDt * 0.52
                end
                local smooth = clamp(fDt * 11, 0, 1)
                yaw += (targetYaw - yaw) * smooth
                pitch += (targetPitch - pitch) * smooth
                zoomMult += (targetZoom - zoomMult) * smooth

                -- Subtle studio idle breathing on avatar rig (accessories stay welded to group)
                local breath = sin(tNow * 2.1)
                local headSway = sin(tNow * 1.15) * 0.045
                local upperOff = v3(0, breath * 0.028, 0)
                local headPivot = rigHead and (rigHead.Position * v3(1, 1, 1)) or v3(0, rigCenterY + 1.4, 0)
                local headCFShift = cfNew(0, breath * 0.036, 0) * cfAng(breath * 0.018, headSway, 0)
                for _, rp in ipairs(rigParts) do
                    if rp.part and rp.part.Parent and rp.baseCF then
                        if rp.group == "head" then
                            rp.part.CFrame = (rp.baseCF + v3(0, breath * 0.036, 0)) * cfAng(breath * 0.015, headSway * 0.45, 0)
                        elseif rp.group == "upper" then
                            rp.part.CFrame = rp.baseCF + upperOff
                        end
                    end
                end

                local target = v3(0, rigCenterY, 0)
                local dist = rigBaseDist * zoomMult
                local rotCF = cfAng(0, yaw, 0) * cfAng(pitch, 0, 0)
                local camPos = target + rotCF:VectorToWorldSpace(v3(0, 0, -dist))
                local camCF = cfNew(camPos, target)
                vpCam.CFrame = camCF
                stageDisc.Color = TH.Border:Lerp(TH.WinBg, 0.25)
                for i = 1, 16 do
                    local rp = stageRingParts[i]
                    local a = (i / 16) * math.pi * 2 + tNow * 0.38
                    rp.CFrame = cfNew(cos(a) * 1.98, 0.01, sin(a) * 1.98) * cfAng(0, -a + math.pi * 0.5, 0)
                    rp.Color = TH.Accent
                    rp.Transparency = 0.25 + (i % 2) * 0.35
                end

                local e = cfg().ESP
                local sc = cfg().SelfChams
                local ch = cfg().ChinaHat
                local pa = cfg().PlayerAura
                local aw = cfg().AnimeWings
                local sat = cfg().Satellites
                local espOn = e.Enabled

                pToggle.Text = "ВХ"
                pToggle.BackgroundColor3 = espOn and TH.Accent or TH.CtrlBg
                pToggle.BackgroundTransparency = espOn and 0.10 or TH.CtrlAlpha
                pToggle.TextColor3 = espOn and WHITE or TH.SubText
                pToggleSt.Color = espOn and TH.Accent or TH.BorderStrong

                -- 1) Live 3D Skin Tint (SelfChams or ESP.Chams)
                if sc.Enabled or (espOn and e.Chams) then
                    local cCol = sc.Enabled and (styleColors(sc.Style, sc.FillColor, sc.AnimationSpeed or 0.9) or sc.FillColor) or e.Colors.ChamsVis
                    local cTr = sc.Enabled and clamp(sc.FillTransparency or 0.55, 0.05, 0.85) or clamp(e.ChamsTransparency or 0.45, 0.05, 0.85)
                    local cMat = sc.Enabled and Enum.Material.Glass or Enum.Material.SmoothPlastic
                    local cRefl = sc.Enabled and clamp(sc.Reflectance or 0.35, 0, 0.8) or 0.05
                    for _, rp in ipairs(rigParts) do
                        if rp.part and rp.part.Parent and rp.tr < 0.95 then
                            rp.part.Color = cCol
                            rp.part.Material = cMat
                            rp.part.Reflectance = cRefl
                            rp.part.Transparency = max(rp.tr, cTr * 0.55)
                        end
                    end
                    chamsApplied = true
                elseif chamsApplied then
                    for _, rp in ipairs(rigParts) do
                        if rp.part and rp.part.Parent then
                            rp.part.Color = rp.col
                            rp.part.Material = rp.mat
                            rp.part.Reflectance = rp.refl
                            rp.part.Transparency = rp.tr
                        end
                    end
                    chamsApplied = false
                end

                -- 2) Live 3D ChinaHat Preview inside WorldModel
                local wantHat = ch.Enabled and (ch.Shape or "Halo") or ""
                if fxBuiltMode.hat ~= wantHat then
                    clearArr(fxHatParts)
                    fxBuiltMode.hat = wantHat
                    if wantHat == "Cone" then
                        for i = 1, 14 do
                            fxHatParts[i] = mkFxPart(v3(0.32, 0.08, 1.05), WHITE, Enum.Material.Neon, "wedge")
                        end
                    elseif wantHat == "Oni Crown" then
                        for i = 1, 12 do
                            fxHatParts[i] = mkFxPart(v3(0.36, 0.10, 0.12), WHITE, Enum.Material.Neon)
                        end
                        for i = 13, 18 do
                            fxHatParts[i] = mkFxPart(v3(0.18, 0.18, 0.18), WHITE, Enum.Material.Neon, Enum.PartType.Ball)
                        end
                        for i = 19, 24 do
                            fxHatParts[i] = mkFxPart(v3(0.06, 0.78, 0.06), WHITE, Enum.Material.Neon)
                        end
                    elseif wantHat == "Crown" then
                        for i = 1, 8 do
                            fxHatParts[i] = mkFxPart(v3(0.36, 0.10, 0.08), WHITE, Enum.Material.Neon)
                        end
                        for i = 9, 16 do
                            local isMajor = (i % 2 == 1)
                            fxHatParts[i] = mkFxPart(v3(0.16, isMajor and 0.46 or 0.28, 0.14), WHITE, Enum.Material.Neon, "wedge")
                        end
                        for i = 17, 20 do
                            fxHatParts[i] = mkFxPart(v3(0.10, 0.10, 0.10), WHITE, Enum.Material.Neon, Enum.PartType.Ball)
                        end
                    elseif wantHat == "Crystal" then
                        fxHatParts[1] = mkFxPart(v3(0.34, 0.92, 0.34), WHITE, Enum.Material.Neon, "sphere")
                        fxHatParts[2] = mkFxPart(v3(0.56, 0.24, 0.24), WHITE, Enum.Material.Neon, "sphere")
                        fxHatParts[3] = mkFxPart(v3(0.24, 0.24, 0.56), WHITE, Enum.Material.Neon, "sphere")
                        fxHatParts[4] = mkFxPart(v3(0.14, 0.14, 0.14), WHITE, Enum.Material.Neon, Enum.PartType.Ball)
                    elseif wantHat == "Kitsune Ears" then
                        fxHatParts[1] = mkFxPart(v3(0.30, 0.22, 0.62), WHITE, Enum.Material.Neon, "wedge")
                        fxHatParts[2] = mkFxPart(v3(0.30, 0.22, 0.62), WHITE, Enum.Material.Neon, "wedge")
                        fxHatParts[3] = mkFxPart(v3(0.16, 0.08, 0.44), WHITE, Enum.Material.Neon, "wedge")
                        fxHatParts[4] = mkFxPart(v3(0.16, 0.08, 0.44), WHITE, Enum.Material.Neon, "wedge")
                    elseif wantHat == "Demon Horns" then
                        for i = 1, 8 do
                            local seg = ((i - 1) % 4) + 1
                            local rad = (seg == 4) and 0.05 or (0.16 - seg * 0.025)
                            fxHatParts[i] = mkFxPart(v3(rad, rad, 0.30), WHITE, Enum.Material.Neon, "sphere")
                        end
                    elseif wantHat == "CyberRing" then
                        for i = 1, 12 do
                            fxHatParts[i] = mkFxPart(v3(0.48, 0.08, 0.10), WHITE, Enum.Material.Neon)
                        end
                    elseif wantHat == "Angel Halo" then
                        for i = 1, 14 do
                            fxHatParts[i] = mkFxPart(v3(0.40, 0.08, 0.09), WHITE, Enum.Material.Neon)
                        end
                        for i = 15, 20 do
                            local tier = ((i - 15) % 3) + 1
                            fxHatParts[i] = mkFxPart(v3(0.72 - tier * 0.14, 0.07, 0.18), WHITE, Enum.Material.Neon, "sphere")
                        end
                    elseif wantHat ~= "" then
                        for i = 1, 14 do
                            fxHatParts[i] = mkFxPart(v3(0.44, 0.09, 0.10), WHITE, Enum.Material.Neon)
                        end
                    end
                end
                if wantHat ~= "" and rigHead then
                    local hCol, hCol2 = styleColors(ch.Style, ch.Color, 1.4)
                    local hBase = rigHead.Position + v3(0, 0.65 + (ch.Height or 0.55) * 0.4 + sin(tNow * 2.4) * 0.05, 0)
                    local r = clamp(ch.Size or 1.45, 0.7, 2.2) * 0.72
                    local tr = 1 - clamp(ch.Opacity or 0.65, 0.2, 0.95)
                    if wantHat == "Cone" then
                        for i = 1, 14 do
                            local a = (i / 14) * math.pi * 2 + tNow * 0.5
                            local cf = cfNew(hBase) * cfAng(0, a, 0) * cfNew(0, 0, -r * 0.48) * cfAng(math.rad(-26), 0, 0)
                            fxHatParts[i].CFrame = cf
                            fxHatParts[i].Color = (i % 2 == 0) and hCol or hCol2
                            fxHatParts[i].Transparency = tr
                        end
                    elseif wantHat == "Oni Crown" then
                        local wCenter = rigHead.Position + v3(0, 0.35 + (ch.Height or 0.55) * 0.25, 0.75)
                        for i = 1, 12 do
                            local a = (i / 12) * math.pi * 2 + tNow * 0.9
                            fxHatParts[i].CFrame = cfNew(wCenter + v3(cos(a) * r, sin(a) * r, 0)) * cfAng(0, 0, a + math.pi * 0.5)
                            fxHatParts[i].Color = (i % 2 == 0) and hCol or hCol2
                            fxHatParts[i].Transparency = tr
                        end
                        for i = 13, 18 do
                            local a = ((i - 12) / 6) * math.pi * 2 + tNow * 0.9
                            fxHatParts[i].CFrame = cfNew(wCenter + v3(cos(a) * (r * 1.12), sin(a) * (r * 1.12), 0))
                            fxHatParts[i].Color = hCol2
                            fxHatParts[i].Transparency = tr * 0.55
                        end
                        for i = 19, 24 do
                            local a = ((i - 18) / 6) * math.pi * 2 + tNow * 0.9
                            fxHatParts[i].Size = v3(0.055, r * 0.95, 0.055)
                            fxHatParts[i].CFrame = cfNew(wCenter + v3(cos(a) * (r * 0.52), sin(a) * (r * 0.52), 0)) * cfAng(0, 0, a - math.pi * 0.5)
                            fxHatParts[i].Color = hCol
                            fxHatParts[i].Transparency = clamp(tr + 0.1, 0.05, 0.8)
                        end
                    elseif wantHat == "Crystal" and fxHatParts[1] then
                        local cCF = cfNew(hBase + v3(0, 0.28, 0)) * cfAng(0.18 * sin(tNow * 1.6), tNow * 1.8, 0.14)
                        for idx = 1, 3 do
                            fxHatParts[idx].CFrame = cCF
                            fxHatParts[idx].Color = (idx == 1) and hCol or hCol2
                            fxHatParts[idx].Transparency = tr
                        end
                        if fxHatParts[4] then
                            local oa = tNow * 3.1
                            fxHatParts[4].CFrame = cfNew(hBase + v3(cos(oa) * 0.52, 0.28 + sin(oa * 2) * 0.12, sin(oa) * 0.52))
                            fxHatParts[4].Color = hCol2:Lerp(WHITE, 0.35); fxHatParts[4].Transparency = 0.06
                        end
                    elseif wantHat == "Kitsune Ears" and fxHatParts[1] then
                        local twitch = sin(tNow * 3.1) * 0.04
                        local earL = cfNew(rigHead.Position + v3(-0.42, 0.68, 0.02)) * cfAng(0, 0.14, 0.26 + twitch) * cfAng(math.pi * 0.5, 0, 0)
                        local earR = cfNew(rigHead.Position + v3(0.42, 0.68, 0.02)) * cfAng(0, -0.14, -(0.26 - twitch)) * cfAng(math.pi * 0.5, 0, 0)
                        fxHatParts[1].CFrame = earL; fxHatParts[1].Color = hCol; fxHatParts[1].Transparency = tr
                        fxHatParts[2].CFrame = earR; fxHatParts[2].Color = hCol; fxHatParts[2].Transparency = tr
                        if fxHatParts[3] and fxHatParts[4] then
                            fxHatParts[3].CFrame = earL * cfNew(0, -0.08, 0.02)
                            fxHatParts[4].CFrame = earR * cfNew(0, -0.08, 0.02)
                            fxHatParts[3].Color = hCol2; fxHatParts[4].Color = hCol2
                            fxHatParts[3].Transparency = clamp(tr * 0.5, 0.02, 0.7); fxHatParts[4].Transparency = fxHatParts[3].Transparency
                        end
                    elseif wantHat == "Demon Horns" and fxHatParts[1] then
                        for side = 0, 1 do
                            local s = (side == 0) and -1 or 1
                            local prevP
                            for st = 1, 4 do
                                local f = st / 4
                                local hp = rigHead.Position + v3(s * (0.26 + f * 0.50 - f * f * 0.18), 0.42 + (f ^ 1.15) * 0.76, -0.18 + f * 0.30 - f * f * 0.20)
                                local pp = prevP or (rigHead.Position + v3(s * 0.22, 0.36, -0.20))
                                local rad = (st == 4) and 0.048 or (0.16 - st * 0.025)
                                local part = fxHatParts[side * 4 + st]
                                part.Size = v3(rad, rad, max(0.16, (hp - pp).Magnitude * 1.48))
                                part.CFrame = cfNew((pp + hp) * 0.5, hp)
                                part.Color = (st >= 3) and hCol2 or hCol
                                part.Transparency = tr
                                prevP = hp
                            end
                        end
                    elseif wantHat == "CyberRing" then
                        for i = 1, 6 do
                            local a = (i / 6) * math.pi * 2 + tNow * 0.8
                            fxHatParts[i].CFrame = cfNew(hBase + v3(cos(a) * r, 0, sin(a) * r)) * cfAng(0, -a + math.pi * 0.5, 0)
                            fxHatParts[i].Color = hCol; fxHatParts[i].Transparency = tr
                        end
                        for i = 7, 12 do
                            local a = ((i - 6) / 6) * math.pi * 2 - tNow * 1.15
                            fxHatParts[i].CFrame = cfNew(hBase + v3(cos(a) * r * 0.66, 0.12, sin(a) * r * 0.66)) * cfAng(0, -a + math.pi * 0.5, 0)
                            fxHatParts[i].Color = hCol2; fxHatParts[i].Transparency = tr
                        end
                    elseif wantHat == "Angel Halo" then
                        for i = 1, 14 do
                            local a = (i / 14) * math.pi * 2 + tNow * 0.6
                            fxHatParts[i].CFrame = cfNew(hBase + v3(cos(a) * r * 0.86, 0, sin(a) * r * 0.86)) * cfAng(0, -a + math.pi * 0.5, 0)
                            fxHatParts[i].Color = (i % 2 == 0) and hCol or hCol2; fxHatParts[i].Transparency = tr
                        end
                        if fxHatParts[15] then
                            local fl = sin(tNow * 3.2) * 0.22
                            for side = 0, 1 do
                                local dir = (side == 0) and -1 or 1
                                for tier = 1, 3 do
                                    local wp = fxHatParts[14 + side * 3 + tier]
                                    if wp then
                                        local dy = (2 - tier) * 0.12
                                        wp.CFrame = cfNew(hBase + v3(dir * (r * 0.92), 0.04 + dy, 0.04))
                                            * cfAng(0, dir * (-0.28 - fl), dir * ((2 - tier) * 0.28 + fl * 0.5))
                                            * cfNew(dir * (0.38 - tier * 0.06), 0, 0)
                                        wp.Color = (tier == 1) and hCol2 or hCol
                                        wp.Transparency = tr
                                    end
                                end
                            end
                        end
                    elseif wantHat == "Crown" then
                        local cRad = r * 0.68
                        for i = 1, 8 do
                            local a = (i / 8) * math.pi * 2 + tNow * 0.45
                            fxHatParts[i].Size = v3(max(0.24, cRad * 0.84), 0.09, 0.07)
                            fxHatParts[i].CFrame = cfNew(hBase + v3(cos(a) * cRad, -0.02, sin(a) * cRad)) * cfAng(0, -a + math.pi * 0.5, 0)
                            fxHatParts[i].Color = hCol
                            fxHatParts[i].Transparency = tr
                        end
                        for i = 9, 16 do
                            local idx = i - 8
                            local isMajor = (idx % 2 == 1)
                            local a = (idx / 8) * math.pi * 2 + tNow * 0.45 + (math.pi / 8)
                            local tipY = isMajor and 0.22 or 0.13
                            fxHatParts[i].CFrame = cfNew(hBase + v3(cos(a) * (cRad * 1.04), tipY, sin(a) * (cRad * 1.04))) * cfAng(0, -a + math.pi * 0.5, 0) * cfAng(-0.18, 0, 0)
                            fxHatParts[i].Color = isMajor and hCol2 or hCol
                            fxHatParts[i].Transparency = tr
                        end
                        for i = 17, 20 do
                            local idx = (i - 17) * 2 + 1
                            local a = (idx / 8) * math.pi * 2 + tNow * 0.45 + (math.pi / 8)
                            fxHatParts[i].CFrame = cfNew(hBase + v3(cos(a) * (cRad * 1.12), 0.48, sin(a) * (cRad * 1.12)))
                            fxHatParts[i].Color = hCol2:Lerp(WHITE, 0.38)
                            fxHatParts[i].Transparency = clamp(tr * 0.5, 0.02, 0.6)
                        end
                    else
                        for i = 1, #fxHatParts do
                            local a = (i / #fxHatParts) * math.pi * 2 + tNow * 0.6
                            fxHatParts[i].CFrame = cfNew(hBase + v3(cos(a) * r, 0, sin(a) * r)) * cfAng(0, -a + math.pi * 0.5, 0)
                            fxHatParts[i].Color = hCol
                            fxHatParts[i].Transparency = tr
                        end
                    end
                end

                -- 3) Live 3D PlayerAura Preview (shape-accurate)
                local wantAura = pa.Enabled and (pa.Shape or "Orbitals") or ""
                if fxBuiltMode.aura ~= wantAura then
                    clearArr(fxAuraParts)
                    fxBuiltMode.aura = wantAura
                    if wantAura == "Orbitals" or wantAura == "Atom" or wantAura == "Galaxy" then
                        for i = 1, 24 do
                            fxAuraParts[i] = mkFxPart(v3(0.42, 0.05, 0.06), WHITE, Enum.Material.Neon)
                        end
                        for i = 25, 28 do
                            fxAuraParts[i] = mkFxPart(v3(0.20, 0.20, 0.20), WHITE, Enum.Material.Neon, Enum.PartType.Ball)
                        end
                    elseif wantAura == "Domain Sphere" then
                        for i = 1, 24 do
                            fxAuraParts[i] = mkFxPart(v3(0.46, 0.05, 0.06), WHITE, Enum.Material.Neon)
                        end
                        for i = 25, 30 do
                            fxAuraParts[i] = mkFxPart(v3(0.05, 2.25, 0.05), WHITE, Enum.Material.Neon)
                        end
                        for i = 31, 34 do
                            fxAuraParts[i] = mkFxPart(v3(0.18, 0.18, 0.18), WHITE, Enum.Material.Neon, Enum.PartType.Ball)
                        end
                    elseif wantAura == "Sakura Storm" then
                        for i = 1, 14 do
                            fxAuraParts[i] = mkFxPart(v3(0.24, 0.04, 0.36), WHITE, Enum.Material.Neon, "sphere")
                        end
                        for i = 15, 24 do
                            fxAuraParts[i] = mkFxPart(v3(0.42, 0.05, 0.06), WHITE, Enum.Material.Neon)
                        end
                    elseif wantAura == "Helix" or wantAura == "Vortex" then
                        for i = 1, 18 do
                            fxAuraParts[i] = mkFxPart(v3(0.18, 0.18, 0.18), WHITE, Enum.Material.Neon, Enum.PartType.Ball)
                        end
                    elseif wantAura == "Ki Burst" or wantAura == "Crown" then
                        for i = 1, 12 do
                            fxAuraParts[i] = mkFxPart(v3(0.46, 0.06, 0.08), WHITE, Enum.Material.Neon)
                        end
                        for i = 13, 20 do
                            fxAuraParts[i] = mkFxPart(v3(0.11, 1.45, 0.11), WHITE, Enum.Material.Neon, "sphere")
                        end
                    elseif wantAura == "Sigil" or wantAura == "Magic Circle" then
                        for i = 1, 14 do
                            fxAuraParts[i] = mkFxPart(v3(0.48, 0.06, 0.08), WHITE, Enum.Material.Neon)
                        end
                        for i = 15, 20 do
                            fxAuraParts[i] = mkFxPart(v3(1.65, 0.05, 0.06), WHITE, Enum.Material.Neon)
                        end
                        for i = 21, 24 do
                            fxAuraParts[i] = mkFxPart(v3(0.18, 0.18, 0.18), WHITE, Enum.Material.Neon, Enum.PartType.Ball)
                        end
                    elseif wantAura ~= "" then
                        for i = 1, 14 do
                            fxAuraParts[i] = mkFxPart(v3(0.48, 0.06, 0.08), WHITE, Enum.Material.Neon)
                        end
                        for i = 15, 18 do
                            fxAuraParts[i] = mkFxPart(v3(0.20, 0.20, 0.20), WHITE, Enum.Material.Neon, Enum.PartType.Ball)
                        end
                    end
                end
                if wantAura ~= "" then
                    local aCol, aCol2 = styleColors(pa.Style, pa.Color, 1.3)
                    local ar = clamp(pa.Size or 2.6, 1.4, 3.8) * 0.68
                    local ay = rigBMin.Y + 0.30
                    if wantAura == "Orbitals" or wantAura == "Atom" or wantAura == "Galaxy" then
                        for rIdx = 0, 2 do
                            local rCF = cfNew(0, rigCenterY, 0) * cfAng((rIdx == 0 and 0.62 or (rIdx == 1 and -0.62 or 0.14)), tNow * (0.9 + rIdx * 0.35) * (rIdx == 1 and -1 or 1), rIdx * 0.5)
                            for s = 1, 8 do
                                local a = (s / 8) * math.pi * 2
                                local p = fxAuraParts[rIdx * 8 + s]
                                p.CFrame = rCF * cfNew(cos(a) * ar, 0, sin(a) * ar) * cfAng(0, -a + math.pi * 0.5, 0)
                                p.Color = (rIdx % 2 == 0) and aCol or aCol2
                                p.Transparency = 0.22
                            end
                        end
                        for i = 25, 28 do
                            local idx = i - 24
                            local a = (idx / 4) * math.pi * 2 + tNow * 2.1
                            fxAuraParts[i].CFrame = cfNew(cos(a) * ar, rigCenterY + sin(tNow * 2.4 + idx) * 0.6, sin(a) * ar)
                            fxAuraParts[i].Color = WHITE:Lerp(aCol2, 0.35); fxAuraParts[i].Transparency = 0.12
                        end
                    elseif wantAura == "Domain Sphere" then
                        local sr = ar * 1.06
                        for rIdx = 0, 2 do
                            local rCF = cfNew(0, rigCenterY, 0) * cfAng((rIdx == 0 and 0.45 or (rIdx == 1 and -0.55 or 0.95)), tNow * (0.55 + rIdx * 0.25) * (rIdx == 1 and -1 or 1), rIdx == 2 and -0.65 or (rIdx == 1 and 0.92 or 0.15))
                            for s = 1, 8 do
                                local a = (s / 8) * math.pi * 2
                                local p = fxAuraParts[rIdx * 8 + s]
                                p.CFrame = rCF * cfNew(cos(a) * sr, 0, sin(a) * sr) * cfAng(0, -a + math.pi * 0.5, 0)
                                p.Color = (rIdx % 2 == 0) and aCol or aCol2
                                p.Transparency = 0.24
                            end
                        end
                        for m = 1, 6 do
                            local p = fxAuraParts[24 + m]
                            local ma = tNow * 0.45 + (m - 1) * (math.pi / 3)
                            p.Size = v3(0.05, sr * 1.92, 0.05)
                            p.CFrame = cfNew(cos(ma) * sr * 0.96, rigCenterY, sin(ma) * sr * 0.96)
                            p.Color = (m % 2 == 0) and aCol or aCol2
                            p.Transparency = 0.45
                        end
                        for i = 31, 34 do
                            local idx = i - 30
                            local a = (idx / 4) * math.pi * 2 + tNow * 1.9
                            fxAuraParts[i].CFrame = cfNew(cos(a) * sr, rigCenterY + sin(tNow * 2.2 + idx) * 0.7, sin(a) * sr)
                            fxAuraParts[i].Color = WHITE:Lerp(aCol2, 0.35); fxAuraParts[i].Transparency = 0.12
                        end
                    elseif wantAura == "Sakura Storm" then
                        for i = 1, 14 do
                            local prog = ((tNow * 0.34 + (i - 1) / 14) % 1)
                            local a = tNow * 1.9 + i * 0.62 + prog * 3.8
                            local rad = ar * (0.68 + 0.36 * sin(prog * math.pi + i))
                            local py = rigBMin.Y + 0.35 + prog * 3.8
                            fxAuraParts[i].CFrame = cfNew(cos(a) * rad, py, sin(a) * rad) * cfAng(tNow * 2.4 + i, a + tNow, sin(tNow * 2.6 + i) * 0.85)
                            fxAuraParts[i].Color = aCol:Lerp(aCol2, (i % 2 == 0) and 0.25 or 0.85)
                            fxAuraParts[i].Transparency = clamp(0.18 + (1 - sin(prog * math.pi)) * 0.55, 0.14, 0.85)
                        end
                        for i = 15, 24 do
                            local idx = i - 14
                            local a = (idx / 10) * math.pi * 2 + tNow * 0.75
                            fxAuraParts[i].CFrame = cfNew(cos(a) * ar, ay, sin(a) * ar) * cfAng(0, -a + math.pi * 0.5, 0)
                            fxAuraParts[i].Color = aCol; fxAuraParts[i].Transparency = 0.32
                        end
                    elseif wantAura == "Helix" or wantAura == "Vortex" then
                        for i = 1, 18 do
                            local f = ((i - 1) / 17)
                            local strand = (i % 2) * math.pi
                            local a = tNow * 2.4 + f * math.pi * 3.6 + strand
                            local rAt = (wantAura == "Vortex") and ar * (0.45 + f * 0.65) or ar * 0.85
                            fxAuraParts[i].CFrame = cfNew(cos(a) * rAt, rigBMin.Y + 0.35 + f * 3.8, sin(a) * rAt)
                            fxAuraParts[i].Color = aCol:Lerp(aCol2, f); fxAuraParts[i].Transparency = 0.16
                        end
                    elseif wantAura == "Ki Burst" or wantAura == "Crown" then
                        for i = 1, 12 do
                            local a = (i / 12) * math.pi * 2 + tNow * 0.8
                            fxAuraParts[i].CFrame = cfNew(cos(a) * ar, ay, sin(a) * ar) * cfAng(0, -a + math.pi * 0.5, 0)
                            fxAuraParts[i].Color = aCol; fxAuraParts[i].Transparency = 0.22
                        end
                        for i = 13, 20 do
                            local idx = i - 12
                            local a = (idx / 8) * math.pi * 2 + tNow * 0.9
                            local fl = ((tNow * 1.4 + idx * 0.3) % 1)
                            fxAuraParts[i].CFrame = cfNew(cos(a) * (ar * 0.85), rigBMin.Y + 0.8 + (wantAura == "Ki Burst" and fl * 2.4 or 1.4), sin(a) * (ar * 0.85))
                            fxAuraParts[i].Color = (idx % 2 == 0) and aCol or aCol2
                            fxAuraParts[i].Transparency = (wantAura == "Ki Burst") and (0.15 + fl * 0.65) or 0.18
                        end
                    elseif wantAura == "Sigil" or wantAura == "Magic Circle" then
                        for i = 1, 14 do
                            local a = (i / 14) * math.pi * 2 + tNow * 0.55
                            fxAuraParts[i].CFrame = cfNew(cos(a) * ar, ay, sin(a) * ar) * cfAng(0, -a + math.pi * 0.5, 0)
                            fxAuraParts[i].Color = aCol; fxAuraParts[i].Transparency = 0.22
                        end
                        local hexLen = ar * 1.66
                        local hexOff = ar * 0.48
                        for i = 15, 20 do
                            local idx = i - 14
                            local a = tNow * 0.55 + (idx - 1) * (math.pi / 3)
                            fxAuraParts[i].Size = v3(hexLen, 0.04, 0.05)
                            fxAuraParts[i].CFrame = cfNew(cos(a) * hexOff, ay + 0.02, sin(a) * hexOff) * cfAng(0, -a + math.pi * 0.5, 0)
                            fxAuraParts[i].Color = aCol2; fxAuraParts[i].Transparency = 0.18
                        end
                        for i = 21, 24 do
                            local idx = i - 20
                            local a = (idx / 4) * math.pi * 2 - tNow * 0.9
                            fxAuraParts[i].CFrame = cfNew(cos(a) * (ar * 0.98), ay + 0.05, sin(a) * (ar * 0.98))
                            fxAuraParts[i].Color = WHITE:Lerp(aCol2, 0.35); fxAuraParts[i].Transparency = 0.12
                        end
                    else
                        for i = 1, 14 do
                            local a = (i / 14) * math.pi * 2 + tNow * 0.8
                            fxAuraParts[i].CFrame = cfNew(cos(a) * ar, ay, sin(a) * ar) * cfAng(0, -a + math.pi * 0.5, 0)
                            fxAuraParts[i].Color = aCol; fxAuraParts[i].Transparency = 0.25
                        end
                        for i = 15, 18 do
                            local idx = i - 14
                            local a = (idx / 4) * math.pi * 2 + tNow * 1.9
                            fxAuraParts[i].CFrame = cfNew(cos(a) * (ar * 0.92), rigCenterY + sin(tNow * 2.2 + idx * 2) * 0.95, sin(a) * (ar * 0.92))
                            fxAuraParts[i].Color = aCol2; fxAuraParts[i].Transparency = 0.15
                        end
                    end
                end

                -- 4) Live 3D AnimeWings / Nine Tails / Kagune Preview (shape-accurate!)
                local wantWing = aw.Enabled and (aw.Shape or "Seraph") or ""
                if fxBuiltMode.wing ~= wantWing then
                    clearArr(fxWingParts)
                    table.clear(fxWingMeta)
                    fxBuiltMode.wing = wantWing
                    if wantWing == "Nine Tails" then
                        local rootOrb = mkFxPart(v3(0.28, 0.24, 0.26), WHITE, Enum.Material.Neon, "sphere")
                        fxWingParts[#fxWingParts + 1] = rootOrb
                        fxWingMeta.rootOrb = rootOrb
                        fxWingMeta.chains = {}
                        for k = 1, 9 do
                            local ch = { rank = k - 5, segs = {}, cores = {}, tufts = {} }
                            for s = 1, 14 do
                                local op = mkFxPart(v3(0.18, 0.16, 0.40), WHITE, Enum.Material.Neon, "sphere")
                                fxWingParts[#fxWingParts + 1] = op
                                ch.segs[s] = op
                                if s >= 3 and s <= 11 then
                                    local cp = mkFxPart(v3(0.08, 0.08, 0.38), WHITE, Enum.Material.Neon, "sphere")
                                    fxWingParts[#fxWingParts + 1] = cp
                                    ch.cores[s] = cp
                                end
                                if s == 5 or s == 10 then
                                    local tl = mkFxPart(v3(0.05, 0.13, 0.34), WHITE, Enum.Material.Neon, "sphere")
                                    local tr = mkFxPart(v3(0.05, 0.13, 0.34), WHITE, Enum.Material.Neon, "sphere")
                                    fxWingParts[#fxWingParts + 1] = tl
                                    fxWingParts[#fxWingParts + 1] = tr
                                    ch.tufts[#ch.tufts + 1] = { segIdx = s, left = tl, right = tr }
                                end
                            end
                            ch.tipC = mkFxPart(v3(0.05, 0.05, 0.62), WHITE, Enum.Material.Neon, "sphere")
                            ch.tipL = mkFxPart(v3(0.04, 0.07, 0.46), WHITE, Enum.Material.Neon, "sphere")
                            ch.tipR = mkFxPart(v3(0.04, 0.07, 0.46), WHITE, Enum.Material.Neon, "sphere")
                            fxWingParts[#fxWingParts + 1] = ch.tipC
                            fxWingParts[#fxWingParts + 1] = ch.tipL
                            fxWingParts[#fxWingParts + 1] = ch.tipR
                            fxWingMeta.chains[k] = ch
                        end
                    elseif wantWing == "Kagune" then
                        fxWingMeta.chains = {}
                        for k = 1, 4 do
                            local ch = { segs = {}, cores = {}, spikes = {} }
                            for s = 1, 12 do
                                local op = mkFxPart(v3(0.15, 0.12, 0.42), WHITE, Enum.Material.SmoothPlastic, "sphere")
                                fxWingParts[#fxWingParts + 1] = op
                                ch.segs[s] = op
                                if s >= 2 and s <= 11 then
                                    local cp = mkFxPart(v3(0.07, 0.06, 0.40), WHITE, Enum.Material.Neon, "sphere")
                                    fxWingParts[#fxWingParts + 1] = cp
                                    ch.cores[s] = cp
                                end
                                if s == 4 or s == 7 or s == 10 then
                                    local sp = mkFxPart(v3(0.06, 0.16, 0.38), WHITE, Enum.Material.Neon, "wedge")
                                    fxWingParts[#fxWingParts + 1] = sp
                                    ch.spikes[#ch.spikes + 1] = { segIdx = s, part = sp }
                                end
                            end
                            ch.tipC = mkFxPart(v3(0.045, 0.05, 0.60), WHITE, Enum.Material.Neon, "sphere")
                            ch.tipL = mkFxPart(v3(0.035, 0.08, 0.46), WHITE, Enum.Material.Neon, "sphere")
                            ch.tipR = mkFxPart(v3(0.035, 0.08, 0.46), WHITE, Enum.Material.Neon, "sphere")
                            fxWingParts[#fxWingParts + 1] = ch.tipC
                            fxWingParts[#fxWingParts + 1] = ch.tipL
                            fxWingParts[#fxWingParts + 1] = ch.tipR
                            fxWingMeta.chains[k] = ch
                        end
                    elseif wantWing == "Demon" then
                        for i = 1, 10 do
                            fxWingParts[i] = mkFxPart(v3(0.12, 1.35, 0.12), WHITE, Enum.Material.Neon, "sphere")
                        end
                        for i = 11, 16 do
                            fxWingParts[i] = mkFxPart(v3(0.03, 1.05, 0.58), WHITE, Enum.Material.Neon, "wedge")
                        end
                    elseif wantWing == "Cyber Mecha" then
                        for i = 1, 16 do
                            fxWingParts[i] = mkFxPart(v3(0.14, 1.45, 0.28), WHITE, Enum.Material.Neon)
                        end
                    elseif wantWing ~= "" then
                        for i = 1, 18 do
                            fxWingParts[i] = mkFxPart(v3(0.12, 1.35, 0.28), WHITE, Enum.Material.Neon, "sphere")
                        end
                    end
                end
                if wantWing ~= "" then
                    local wCol, wCol2 = styleColors(aw.Style, aw.Color, 1.4)
                    local wTip = wCol2:Lerp(WHITE, 0.48)
                    local wCore = wCol2:Lerp(WHITE, 0.54)
                    local darkArmor = wCol:Lerp(BLACK, 0.52)
                    local scW = clamp(aw.Size or 1.15, 0.6, 1.5)
                    local fSpd = clamp(aw.FlapSpeed or 1.4, 0.3, 3.0)
                    local baseY = (rigBMin.Y + rigBMax.Y) * 0.56
                    local trW = clamp(aw.Transparency or 0.18, 0.05, 0.72)

                    if wantWing == "Nine Tails" and fxWingMeta.chains then
                        if fxWingMeta.rootOrb then
                            fxWingMeta.rootOrb.Size = v3(0.28 * scW, 0.24 * scW, 0.26 * scW)
                            fxWingMeta.rootOrb.CFrame = cfNew(0, rigBMin.Y + 1.85, 0.32)
                            fxWingMeta.rootOrb.Color = wCore
                            fxWingMeta.rootOrb.Transparency = clamp(trW, 0.04, 0.6)
                        end
                        for k = 1, 9 do
                            local ch = fxWingMeta.chains[k]
                            local rank = ch.rank
                            local fanYaw = rank * 0.25
                            local fanPitch = 0.16 + (4 - abs(rank)) * 0.08
                            local p = v3(sin(fanYaw) * 0.08, rigBMin.Y + 1.85 + (4 - abs(rank)) * 0.02, 0.34)
                            local pLast, pPrev
                            for s = 1, 14 do
                                local f = s / 14
                                local sway = sin(tNow * 2.4 * fSpd - f * 4.0 + k * 0.68) * (0.12 + f * 0.36)
                                local yawT = fanYaw * (0.52 + f * 0.58) + sway
                                local pitchT = fanPitch + sin(f * math.pi * 0.85) * 0.58 - (f > 0.72 and (f - 0.72) * 1.38 or 0)
                                local np = p + v3(sin(yawT) * cos(pitchT), sin(pitchT), cos(yawT) * cos(pitchT)) * (0.25 * scW)
                                local prof = (0.052 + (sin((f ^ 0.80) * math.pi) ^ 1.2) * 0.165 + (1 - f) * 0.020) * scW
                                local segLen = max(0.05, (np - p).Magnitude)
                                local mid = (p + np) * 0.5
                                local segCF = ((np - p).Magnitude > 1e-4) and cfNew(mid, np) or cfNew(mid)
                                local part = ch.segs[s]
                                part.Size = v3(prof * 1.56, prof * 1.44, segLen * 1.88)
                                part.CFrame = segCF
                                part.Color = (f < 0.58) and wCol:Lerp(wCol2, f / 0.58) or wCol2:Lerp(wTip, (f - 0.58) / 0.42)
                                part.Transparency = clamp(trW * 0.42 + (f > 0.82 and (f - 0.82) * 0.45 or 0), 0.02, 0.76)
                                if ch.cores[s] then
                                    ch.cores[s].Size = v3(prof * 0.72, prof * 0.66, segLen * 1.82)
                                    ch.cores[s].CFrame = segCF
                                    ch.cores[s].Color = wCore
                                    ch.cores[s].Transparency = 0.03
                                end
                                for _, tf in ipairs(ch.tufts) do
                                    if tf.segIdx == s then
                                        tf.left.Size = v3(0.045 * scW, prof * 0.86, 0.36 * scW)
                                        tf.right.Size = tf.left.Size
                                        tf.left.CFrame = segCF * cfNew(-prof * 0.55, 0, -0.04 * scW) * cfAng(0, 0.42, 0)
                                        tf.right.CFrame = segCF * cfNew(prof * 0.55, 0, -0.04 * scW) * cfAng(0, -0.42, 0)
                                        tf.left.Color, tf.right.Color = part.Color, part.Color
                                        tf.left.Transparency, tf.right.Transparency = trW * 0.5, trW * 0.5
                                    end
                                end
                                pPrev, pLast = p, np
                                p = np
                            end
                            local tipDelta = pLast - pPrev
                            local tipCF = (tipDelta.Magnitude > 1e-4) and cfNew(pLast, pLast + tipDelta) or cfNew(pLast)
                            ch.tipC.Size = v3(0.05 * scW, 0.05 * scW, 0.62 * scW)
                            ch.tipL.Size = v3(0.04 * scW, 0.07 * scW, 0.46 * scW)
                            ch.tipR.Size = ch.tipL.Size
                            ch.tipC.CFrame = tipCF * cfNew(0, 0, -0.20 * scW)
                            ch.tipL.CFrame = tipCF * cfNew(-0.04 * scW, 0, -0.16 * scW) * cfAng(0, 0.22, 0)
                            ch.tipR.CFrame = tipCF * cfNew(0.04 * scW, 0, -0.16 * scW) * cfAng(0, -0.22, 0)
                            ch.tipC.Color, ch.tipL.Color, ch.tipR.Color = wTip, wTip, wTip
                            ch.tipC.Transparency, ch.tipL.Transparency, ch.tipR.Transparency = 0.03, 0.04, 0.04
                        end
                    elseif wantWing == "Kagune" and fxWingMeta.chains then
                        for k = 1, 4 do
                            local ch = fxWingMeta.chains[k]
                            local side = (k <= 2) and -1 or 1
                            local tier = (k % 2 == 1) and 1 or -1
                            local p = v3(side * 0.14, baseY + (tier > 0 and 0.20 or -0.22), 0.40)
                            local pLast, pPrev
                            for s = 1, 12 do
                                local f = s / 12
                                local wA = sin(tNow * 2.9 * fSpd - f * 4.6 + k * 1.15) * (0.14 + f * 0.34)
                                local wB = cos(tNow * 2.3 * fSpd - f * 4.0 + k * 0.85) * (0.10 + f * 0.26)
                                local yawK = side * (0.66 - f * 0.34 + (f > 0.66 and (f - 0.66) * -1.45 or 0)) + wA
                                local pitchK = (tier > 0 and 0.64 or -0.16) - f * 0.76 + wB
                                local np = p + v3(sin(yawK) * cos(pitchK), sin(pitchK), cos(yawK) * cos(pitchK)) * (0.29 * scW)
                                local rad = (0.095 + sin((f ^ 0.85) * math.pi) * 0.115) * (1 - f * 0.56) * scW
                                local segLen = max(0.05, (np - p).Magnitude)
                                local mid = (p + np) * 0.5
                                local segCF = ((np - p).Magnitude > 1e-4) and cfNew(mid, np) or cfNew(mid)
                                local part = ch.segs[s]
                                part.Size = v3(rad * 1.48, rad * 1.18, segLen * 1.78)
                                part.CFrame = segCF
                                part.Color = darkArmor:Lerp(wCol, f * 0.55)
                                part.Transparency = clamp(trW * 0.45, 0.02, 0.55)
                                if ch.cores[s] then
                                    ch.cores[s].Size = v3(rad * 0.62, rad * 0.52, segLen * 1.74)
                                    ch.cores[s].CFrame = segCF * cfNew(0, rad * 0.36, 0)
                                    ch.cores[s].Color = (f > 0.7) and wTip or wCol2
                                    ch.cores[s].Transparency = 0.03
                                end
                                for _, sp in ipairs(ch.spikes) do
                                    if sp.segIdx == s then
                                        sp.part.Size = v3(rad * 0.52, rad * 1.65, 0.38 * scW)
                                        sp.part.CFrame = segCF * cfNew(0, rad * 0.85, -0.04 * scW) * cfAng(-0.38, 0, 0)
                                        sp.part.Color = wCol2
                                        sp.part.Transparency = 0.04
                                    end
                                end
                                pPrev, pLast = p, np
                                p = np
                            end
                            local tipDelta = pLast - pPrev
                            local tipCF = (tipDelta.Magnitude > 1e-4) and cfNew(pLast, pLast + tipDelta) or cfNew(pLast)
                            ch.tipC.Size = v3(0.045 * scW, 0.05 * scW, 0.60 * scW)
                            ch.tipL.Size = v3(0.035 * scW, 0.08 * scW, 0.46 * scW)
                            ch.tipR.Size = ch.tipL.Size
                            ch.tipC.CFrame = tipCF * cfNew(0, 0, -0.20 * scW)
                            ch.tipL.CFrame = tipCF * cfNew(-0.04 * scW, 0, -0.16 * scW) * cfAng(0, 0.22, 0)
                            ch.tipR.CFrame = tipCF * cfNew(0.04 * scW, 0, -0.16 * scW) * cfAng(0, -0.22, 0)
                            ch.tipC.Color, ch.tipL.Color, ch.tipR.Color = wTip, wTip, wTip
                            ch.tipC.Transparency, ch.tipL.Transparency, ch.tipR.Transparency = 0.03, 0.03, 0.03
                        end
                    elseif wantWing == "Demon" then
                        local flap = sin(tNow * fSpd * 2.2) * 0.24
                        for side = 0, 1 do
                            local dir = (side == 0) and -1 or 1
                            local armAnchor = cfNew(dir * 0.34, baseY + 0.42, 0.50) * cfAng(0.18, dir * (-0.42 - flap), dir * 0.48)
                            local arm = fxWingParts[side * 5 + 1]
                            arm.Size = v3(2.05 * scW, 0.13 * scW, 0.13 * scW)
                            arm.CFrame = armAnchor * cfNew(dir * 1.02 * scW, 0, 0)
                            arm.Color = wCol; arm.Transparency = trW
                            for r = 1, 4 do
                                local p = fxWingParts[side * 5 + 1 + r]
                                local fan = -0.35 + (r - 1) * 0.34
                                local rLen = (1.76 - (r - 1) * 0.23) * scW
                                p.Size = v3(0.075 * scW, rLen, 0.075 * scW)
                                p.CFrame = armAnchor * cfNew(dir * (0.58 + r * 0.34) * scW, 0, 0) * cfAng(0, 0, dir * fan) * cfNew(0, -rLen * 0.48, 0)
                                p.Color = (r == 1) and wCol or wCol2; p.Transparency = trW
                                if r < 4 then
                                    local mp = fxWingParts[10 + side * 3 + r]
                                    if mp then
                                        mp.Size = v3(0.03 * scW, rLen * 0.78, 0.60 * scW)
                                        mp.CFrame = armAnchor * cfNew(dir * (0.75 + r * 0.34) * scW, 0, 0)
                                            * cfAng(0, 0, dir * (fan + 0.17))
                                            * cfNew(0, -rLen * 0.40, 0)
                                            * cfAng(0, -dir * math.pi * 0.5, 0) * cfAng(0, 0, math.pi)
                                        mp.Color = wCol2; mp.Transparency = clamp(trW + 0.26, 0.14, 0.88)
                                    end
                                end
                            end
                        end
                    elseif wantWing == "Cyber Mecha" then
                        local pulse = sin(tNow * fSpd * 2.8) * 0.14
                        for side = 0, 1 do
                            local dir = (side == 0) and -1 or 1
                            for b = 1, 4 do
                                local p = fxWingParts[side * 4 + b]
                                local bCF = cfNew(dir * (0.45 + b * 0.22 * scW), baseY + 0.45 - b * 0.12 * scW, 0.55)
                                    * cfAng(-0.20, dir * -0.25, -dir * (0.28 + b * 0.22 + pulse))
                                    * cfNew(0, 0.45 * scW, 0)
                                p.Size = v3(0.14 * scW, (1.58 - b * 0.16) * scW, 0.28 * scW)
                                p.CFrame = bCF
                                p.Color = (b % 2 == 1) and wCol or wCol2; p.Transparency = trW
                                local cp = fxWingParts[8 + side * 4 + b]
                                if cp then
                                    cp.Size = v3(0.055 * scW, (1.32 - b * 0.14) * scW, 0.33 * scW)
                                    cp.CFrame = bCF
                                    cp.Color = wCore; cp.Transparency = clamp(trW * 0.4, 0.02, 0.5)
                                end
                            end
                        end
                    else -- Seraph (6 wings: 3 tiers per side, 3 feathers each)
                        local flap = sin(tNow * fSpd * 2.2) * 0.24
                        for side = 0, 1 do
                            local dir = (side == 0) and -1 or 1
                            for f = 1, 9 do
                                local p = fxWingParts[side * 9 + f]
                                local tier = math.ceil(f / 3)
                                local sub = ((f - 1) % 3) + 1
                                local fan = (tier == 2 and 0 or (tier == 1 and 0.36 or -0.36)) - (sub - 1) * 0.16
                                p.Size = v3((1.44 - tier * 0.18 - (sub - 1) * 0.16) * scW, 0.08 * scW, 0.28 * scW)
                                p.CFrame = cfNew(dir * 0.42, baseY + 0.52 - (tier - 1) * 0.34, 0.50)
                                    * cfAng(0, dir * (-0.38 - flap), dir * fan)
                                    * cfNew(dir * (0.62 * scW), -sub * 0.08 * scW, 0)
                                p.Color = (sub == 1) and wCol or wCol2; p.Transparency = trW
                            end
                        end
                    end
                end

                -- 4b) Live 3D ParticleTrail Preview inside WorldModel (smooth tangential arcs)
                local pt = cfg().ParticleTrail
                local wantTrail = pt.Enabled and (pt.Mode or "Orbit") or ""
                if fxBuiltMode.trail ~= wantTrail then
                    clearArr(fxTrailParts)
                    fxBuiltMode.trail = wantTrail
                    if wantTrail ~= "" then
                        for i = 1, 21 do
                            fxTrailParts[i] = mkFxPart(v3(0.28, 0.08, 0.08), WHITE, Enum.Material.Neon, "sphere")
                        end
                    end
                end
                if wantTrail ~= "" then
                    local tCol, tCol2 = styleColors(pt.Style, pt.Color, pt.Speed or 1.0)
                    local tCore = WHITE:Lerp(tCol, 0.28)
                    local spd = clamp(pt.Speed or 1.0, 0.3, 2.5)
                    local wThick = clamp((pt.Width or 0.16) * 0.62, 0.06, 0.22)
                    local function trailPosAt(strand, ph)
                        if wantTrail == "Helix" then
                            return v3(cos(ph) * 1.35, rigCenterY + sin(ph * 0.5) * 1.65, sin(ph) * 1.35)
                        elseif wantTrail == "Spiral Halo" then
                            return v3(cos(ph) * 1.15, rigBMax.Y + 0.55 + sin(ph * 2) * 0.12, sin(ph) * 1.15)
                        elseif wantTrail == "Nine-Tails" or wantTrail == "Kagune" then
                            local sp = (strand - 2) * 0.58
                            return v3(sin(sp) * 1.45 + sin(ph) * 0.45, rigCenterY - 0.15 + sin(ph * 0.8) * 0.55, 1.05 + cos(sp) * 0.55)
                        elseif wantTrail == "Void Slash" or wantTrail == "Bankai" then
                            local tilt = (strand == 1) and 0.62 or ((strand == 2) and -0.62 or 0.14)
                            return v3(cos(ph) * 1.85, rigCenterY + sin(ph) * sin(tilt) * 1.85, sin(ph) * cos(tilt) * 1.85)
                        elseif wantTrail == "Angel Wings" or wantTrail == "Wings" then
                            local dir = (strand == 1) and -1 or 1
                            return v3(dir * (1.25 + sin(ph) * 0.35), rigCenterY + 0.35 + cos(ph) * 0.55, 0.95)
                        else
                            local tilt = (strand == 1) and 0.45 or ((strand == 2) and -0.45 or 0.12)
                            return v3(cos(ph) * 1.65, rigCenterY + sin(ph) * sin(tilt) * 1.65, sin(ph) * 1.65)
                        end
                    end
                    for i = 1, 21 do
                        local strand = ((i - 1) % 3) + 1
                        local seg = floor((i - 1) / 3)
                        local ph = tNow * 2.8 * spd - seg * 0.22 + (strand - 1) * ((math.pi * 2) / 3)
                        local pPos = trailPosAt(strand, ph)
                        local pNext = trailPosAt(strand, ph + 0.14)
                        local fade = seg / 6
                        local sz = wThick * (1.10 - fade * 0.76)
                        local segLen = max(0.24, (pNext - pPos).Magnitude * 1.45)
                        fxTrailParts[i].Size = v3(sz, sz, segLen)
                        fxTrailParts[i].CFrame = ((pNext - pPos).Magnitude > 1e-4) and cfNew(pPos, pNext) or cfNew(pPos)
                        fxTrailParts[i].Color = (seg == 0) and tCore or tCol:Lerp(tCol2, fade)
                        fxTrailParts[i].Transparency = 0.06 + fade * 0.72
                    end
                end

                -- 4c) Live 3D Satellites Preview (shape-accurate multi-part models)
                local satShapePv = sat.Shape or "Star"
                local satSzPv = clamp(sat.Size or 0.45, 0.2, 0.9) * 0.78
                local wantSat = sat.Enabled and (tostring(clamp(floor(sat.Count or 3), 1, 6)) .. "_" .. satShapePv .. "_" .. tostring(floor(satSzPv * 100))) or ""
                if fxBuiltMode.sat ~= wantSat then
                    clearArr(fxSatParts)
                    table.clear(fxSatMeta)
                    fxBuiltMode.sat = wantSat
                    if wantSat ~= "" then
                        local cnt = clamp(floor(sat.Count or 3), 1, 6)
                        local function addPvSub(list, szV, shape, mat, tr, mode, off, anim, ax, ay, az)
                            local p = mkFxPart(szV, WHITE, mat or Enum.Material.Neon, shape)
                            p.Transparency = tr or 0.08
                            fxSatParts[#fxSatParts + 1] = p
                            list[#list + 1] = { part = p, off = off or cfNew(), mode = mode or 1, tr = tr or 0.08, anim = anim, ax = ax, ay = ay, az = az }
                            return p
                        end
                        for i = 1, cnt do
                            local list = {}
                            if satShapePv == "Katana" then
                                addPvSub(list, v3(0.08, 0.11, 0.48) * satSzPv, nil, Enum.Material.Neon, 0.04, 1, cfNew())
                                addPvSub(list, v3(0.24, 0.24, 0.05) * satSzPv, nil, Enum.Material.Neon, 0.04, 2, cfNew(0, 0, -0.25 * satSzPv))
                                addPvSub(list, v3(0.06, 0.12, 0.09) * satSzPv, nil, Enum.Material.Neon, 0.03, 2, cfNew(0, 0, -0.31 * satSzPv))
                                addPvSub(list, v3(0.04, 0.07, 1.38) * satSzPv, nil, Enum.Material.SmoothPlastic, 0.02, 1, cfNew(0, 0.03 * satSzPv, -0.95 * satSzPv))
                                addPvSub(list, v3(0.025, 0.06, 1.38) * satSzPv, nil, Enum.Material.Neon, 0.02, 3, cfNew(0, -0.02 * satSzPv, -0.95 * satSzPv))
                                addPvSub(list, v3(0.035, 0.11, 0.34) * satSzPv, "wedge", Enum.Material.Neon, 0.02, 3, cfNew(0, 0.01 * satSzPv, -1.80 * satSzPv) * cfAng(0, 0, math.pi))
                            elseif satShapePv == "Kunai" then
                                addPvSub(list, v3(0.08, 0.08, 0.46) * satSzPv, nil, Enum.Material.Neon, 0.05, 1, cfNew())
                                addPvSub(list, v3(0.06, 0.18, 0.84) * satSzPv, "wedge", Enum.Material.Neon, 0.03, 3, cfNew(-0.09 * satSzPv, 0, -0.65 * satSzPv) * cfAng(0, 0, math.pi * 0.5))
                                addPvSub(list, v3(0.06, 0.18, 0.84) * satSzPv, "wedge", Enum.Material.Neon, 0.03, 3, cfNew(0.09 * satSzPv, 0, -0.65 * satSzPv) * cfAng(0, 0, -math.pi * 0.5))
                                addPvSub(list, v3(0.05, 0.08, 0.78) * satSzPv, nil, Enum.Material.SmoothPlastic, 0.02, 1, cfNew(0, 0, -0.62 * satSzPv))
                                for rk = 1, 6 do
                                    local ra = (rk - 1) * (math.pi / 3)
                                    addPvSub(list, v3(0.12, 0.05, 0.05) * satSzPv, nil, Enum.Material.Neon, 0.05, 2, cfNew(0, 0, 0.34 * satSzPv) * cfAng(0, ra, 0) * cfNew(0, 0, 0.11 * satSzPv))
                                end
                                addPvSub(list, v3(0.14, 0.02, 0.34) * satSzPv, nil, Enum.Material.Neon, 0.12, 2, cfNew(0, 0, 0.62 * satSzPv))
                            elseif satShapePv == "Shuriken" then
                                for k = 1, 4 do
                                    local ba = (k - 1) * (math.pi * 0.5)
                                    addPvSub(list, v3(0.05, 0.20, 0.66) * satSzPv, "wedge", Enum.Material.SmoothPlastic, 0.02, 1,
                                        cfAng(0, ba, 0) * cfNew(0.14 * satSzPv, 0, -0.41 * satSzPv) * cfAng(0, -0.38, 0) * cfAng(0, 0, -math.pi * 0.5))
                                    addPvSub(list, v3(0.03, 0.09, 0.64) * satSzPv, "wedge", Enum.Material.Neon, 0.03, 3,
                                        cfAng(0, ba, 0) * cfNew(0.20 * satSzPv, 0, -0.43 * satSzPv) * cfAng(0, -0.38, 0) * cfAng(0, 0, -math.pi * 0.5))
                                end
                                for rk = 1, 6 do
                                    local ra = (rk - 1) * (math.pi / 3)
                                    addPvSub(list, v3(0.14, 0.05, 0.05) * satSzPv, nil, Enum.Material.Neon, 0.05, 2, cfAng(0, ra, 0) * cfNew(0, 0, 0.14 * satSzPv))
                                end
                            elseif satShapePv == "Magic Card" then
                                addPvSub(list, v3(0.56, 0.88, 0.03) * satSzPv, nil, Enum.Material.Glass, 0.24, 1, cfNew())
                                addPvSub(list, v3(0.60, 0.05, 0.05) * satSzPv, nil, Enum.Material.Neon, 0.04, 2, cfNew(0, 0.44 * satSzPv, 0))
                                addPvSub(list, v3(0.60, 0.05, 0.05) * satSzPv, nil, Enum.Material.Neon, 0.04, 2, cfNew(0, -0.44 * satSzPv, 0))
                                addPvSub(list, v3(0.05, 0.90, 0.05) * satSzPv, nil, Enum.Material.Neon, 0.04, 2, cfNew(0.28 * satSzPv, 0, 0))
                                addPvSub(list, v3(0.05, 0.90, 0.05) * satSzPv, nil, Enum.Material.Neon, 0.04, 2, cfNew(-0.28 * satSzPv, 0, 0))
                                addPvSub(list, v3(0.22, 0.22, 0.06) * satSzPv, nil, Enum.Material.Neon, 0.04, 3, cfNew(0, 0, 0.04 * satSzPv) * cfAng(0, 0, math.pi * 0.25))
                            elseif satShapePv == "Spirit Flame" then
                                addPvSub(list, v3(0.26, 0.36, 0.26) * satSzPv, "sphere", Enum.Material.Neon, 0.03, 3, cfNew())
                                addPvSub(list, v3(0.42, 0.58, 0.42) * satSzPv, "sphere", Enum.Material.Neon, 0.32, 1, cfNew(0, 0.06 * satSzPv, 0))
                                for fk = 1, 5 do
                                    local fa = (fk - 1) * (math.pi * 2 / 5)
                                    addPvSub(list, v3(0.12, 0.56, 0.12) * satSzPv, "sphere", Enum.Material.Neon, 0.12, (fk % 2 == 1) and 1 or 2,
                                        cfAng(0, fa, 0) * cfNew(0, 0.24 * satSzPv, 0.13 * satSzPv) * cfAng(-0.20, 0, 0))
                                end
                            elseif satShapePv == "Crescent" then
                                for k = -6, 6 do
                                    local f = k / 6
                                    local ca = f * 1.46
                                    local taper = max(0.08, (1 - f * f) ^ 0.72)
                                    local bly = (0.025 + taper * 0.19) * satSzPv
                                    addPvSub(list, v3(bly, 0.21 * satSzPv, 0.075 * satSzPv), "sphere", Enum.Material.Neon, 0.03, (abs(k) >= 4) and 2 or 1,
                                        cfNew(cos(ca) * 0.55 * satSzPv - 0.13 * satSzPv, sin(ca) * 0.55 * satSzPv, 0) * cfAng(0, 0, ca))
                                end
                                local starP = cfNew(0.23 * satSzPv, 0.04 * satSzPv, 0)
                                addPvSub(list, v3(0.055, 0.36, 0.055) * satSzPv, "sphere", Enum.Material.Neon, 0.02, 3, starP)
                                addPvSub(list, v3(0.32, 0.055, 0.055) * satSzPv, "sphere", Enum.Material.Neon, 0.02, 3, starP)
                                addPvSub(list, v3(0.09, 0.13, 0.09) * satSzPv, "sphere", Enum.Material.Neon, 0.04, 3, cfNew(0.02 * satSzPv, -0.76 * satSzPv, 0))
                            elseif satShapePv == "Butterfly" then
                                addPvSub(list, v3(0.10, 0.10, 0.72) * satSzPv, "sphere", Enum.Material.Neon, 0.05, 3, cfNew())
                                addPvSub(list, v3(0.82, 0.04, 0.52) * satSzPv, "sphere", Enum.Material.Neon, 0.18, 1, cfNew(-0.44 * satSzPv, 0, -0.14 * satSzPv), "wingL")
                                addPvSub(list, v3(0.82, 0.04, 0.52) * satSzPv, "sphere", Enum.Material.Neon, 0.18, 1, cfNew(0.44 * satSzPv, 0, -0.14 * satSzPv), "wingR")
                                addPvSub(list, v3(0.52, 0.04, 0.42) * satSzPv, "sphere", Enum.Material.Neon, 0.22, 2, cfNew(-0.30 * satSzPv, 0, 0.28 * satSzPv), "wingL")
                                addPvSub(list, v3(0.52, 0.04, 0.42) * satSzPv, "sphere", Enum.Material.Neon, 0.22, 2, cfNew(0.30 * satSzPv, 0, 0.28 * satSzPv), "wingR")
                            elseif satShapePv == "Planet" then
                                addPvSub(list, v3(0.56, 0.56, 0.56) * satSzPv, Enum.PartType.Ball, Enum.Material.Neon, 0.06, 1, cfNew())
                                for rk = 1, 10 do
                                    local ra = (rk - 1) * (math.pi * 2 / 10)
                                    addPvSub(list, v3(0.26, 0.03, 0.07) * satSzPv, "sphere", Enum.Material.Neon, 0.12, 2, cfAng(0.36, 0, -0.22) * cfAng(0, ra, 0) * cfNew(0, 0, 0.54 * satSzPv))
                                end
                                addPvSub(list, v3(0.17, 0.17, 0.17) * satSzPv, Enum.PartType.Ball, Enum.Material.Neon, 0.03, 3, cfNew(0.82 * satSzPv, 0, 0))
                            elseif satShapePv == "Snowflake" then
                                addPvSub(list, v3(0.16, 0.14, 0.16) * satSzPv, "sphere", Enum.Material.Neon, 0.04, 3, cfNew())
                                for k = 1, 3 do
                                    local sa = (k - 1) * (math.pi / 3)
                                    addPvSub(list, v3(0.07, 0.04, 1.38) * satSzPv, "sphere", Enum.Material.Neon, 0.06, 1, cfAng(0, sa, 0))
                                    addPvSub(list, v3(0.045, 0.035, 0.34) * satSzPv, "sphere", Enum.Material.Neon, 0.08, 2, cfAng(0, sa, 0) * cfNew(0, 0, 0.40 * satSzPv) * cfAng(0, 0.78, 0) * cfNew(0, 0, 0.14 * satSzPv))
                                    addPvSub(list, v3(0.045, 0.035, 0.34) * satSzPv, "sphere", Enum.Material.Neon, 0.08, 2, cfAng(0, sa, 0) * cfNew(0, 0, 0.40 * satSzPv) * cfAng(0, -0.78, 0) * cfNew(0, 0, 0.14 * satSzPv))
                                    addPvSub(list, v3(0.045, 0.035, 0.34) * satSzPv, "sphere", Enum.Material.Neon, 0.08, 2, cfAng(0, sa, 0) * cfNew(0, 0, -0.40 * satSzPv) * cfAng(0, 0.78, 0) * cfNew(0, 0, -0.14 * satSzPv))
                                    addPvSub(list, v3(0.045, 0.035, 0.34) * satSzPv, "sphere", Enum.Material.Neon, 0.08, 2, cfAng(0, sa, 0) * cfNew(0, 0, -0.40 * satSzPv) * cfAng(0, -0.78, 0) * cfNew(0, 0, -0.14 * satSzPv))
                                end
                            elseif satShapePv == "Sakura" then
                                addPvSub(list, v3(0.24, 0.18, 0.24) * satSzPv, "sphere", Enum.Material.Neon, 0.04, 3, cfNew())
                                for k = 1, 5 do
                                    local pa = (k - 1) * (math.pi * 2 / 5)
                                    addPvSub(list, v3(0.25, 0.05, 0.56) * satSzPv, "sphere", Enum.Material.Neon, 0.12, 1, cfAng(0, pa, 0) * cfAng(0.22, 0, 0) * cfNew(0, 0, -0.37 * satSzPv) * cfAng(0, 0.16, 0))
                                    addPvSub(list, v3(0.25, 0.05, 0.56) * satSzPv, "sphere", Enum.Material.Neon, 0.12, 1, cfAng(0, pa, 0) * cfAng(0.22, 0, 0) * cfNew(0, 0, -0.37 * satSzPv) * cfAng(0, -0.16, 0))
                                    addPvSub(list, v3(0.07, 0.07, 0.07) * satSzPv, Enum.PartType.Ball, Enum.Material.Neon, 0.05, 2, cfAng(0, pa + 0.31, 0) * cfNew(0, 0.08 * satSzPv, -0.21 * satSzPv))
                                end
                            elseif satShapePv == "Lotus" then
                                addPvSub(list, v3(0.26, 0.22, 0.26) * satSzPv, "sphere", Enum.Material.Neon, 0.04, 3, cfNew())
                                for k = 1, 6 do
                                    local pa = (k - 1) * (math.pi / 3)
                                    addPvSub(list, v3(0.28, 0.05, 0.64) * satSzPv, "sphere", Enum.Material.Neon, 0.14, 1, cfAng(0, pa, 0) * cfAng(0.50, 0, 0) * cfNew(0, 0, -0.42 * satSzPv))
                                end
                                for k = 1, 6 do
                                    local pa = (k - 1) * (math.pi / 3) + 0.52
                                    addPvSub(list, v3(0.19, 0.05, 0.46) * satSzPv, "sphere", Enum.Material.Neon, 0.10, 2, cfAng(0, pa, 0) * cfAng(0.92, 0, 0) * cfNew(0, 0, -0.28 * satSzPv))
                                end
                            elseif satShapePv == "Clover" then
                                addPvSub(list, v3(0.20, 0.18, 0.20) * satSzPv, "sphere", Enum.Material.Neon, 0.04, 3, cfNew())
                                for k = 1, 4 do
                                    local pa = (k - 1) * (math.pi * 0.5)
                                    addPvSub(list, v3(0.28, 0.05, 0.50) * satSzPv, "sphere", Enum.Material.Neon, 0.12, 1, cfAng(0, pa, 0) * cfAng(0.14, 0, 0) * cfNew(0, 0, -0.34 * satSzPv) * cfAng(0, 0.30, 0))
                                    addPvSub(list, v3(0.28, 0.05, 0.50) * satSzPv, "sphere", Enum.Material.Neon, 0.12, 1, cfAng(0, pa, 0) * cfAng(0.14, 0, 0) * cfNew(0, 0, -0.34 * satSzPv) * cfAng(0, -0.30, 0))
                                    addPvSub(list, v3(0.07, 0.07, 0.07) * satSzPv, Enum.PartType.Ball, Enum.Material.Neon, 0.08, 2, cfAng(0, pa + math.pi * 0.25, 0) * cfNew(0, 0.05 * satSzPv, -0.42 * satSzPv))
                                end
                                addPvSub(list, v3(0.06, 0.05, 0.42) * satSzPv, "sphere", Enum.Material.Neon, 0.12, 2, cfNew(0, -0.02 * satSzPv, 0.27 * satSzPv) * cfAng(0.28, 0.22, 0))
                            else -- Star
                                addPvSub(list, v3(0.24, 0.24, 0.24) * satSzPv, Enum.PartType.Ball, Enum.Material.Neon, 0.03, 3, cfNew())
                                for k = 1, 4 do
                                    local pa = (k - 1) * (math.pi * 0.5)
                                    addPvSub(list, v3(0.14, 0.10, 0.74) * satSzPv, "sphere", Enum.Material.Neon, 0.04, 1, cfAng(0, pa, 0) * cfNew(0, 0, -0.36 * satSzPv))
                                    addPvSub(list, v3(0.09, 0.08, 0.46) * satSzPv, "sphere", Enum.Material.Neon, 0.08, 2, cfAng(0, pa + math.pi * 0.25, 0) * cfNew(0, 0, -0.25 * satSzPv))
                                end
                            end
                            fxSatMeta[i] = list
                        end
                    end
                end
                if wantSat ~= "" and #fxSatMeta > 0 then
                    local sCol, sCol2 = styleColors(sat.Style, sat.Color, sat.Speed or 1.4)
                    local sBlade = sCol2:Lerp(WHITE, 0.44)
                    local cnt = #fxSatMeta
                    local sr = clamp(sat.Radius or 3.2, 1.5, 5.0) * 0.65
                    local sSpd = clamp(sat.Speed or 1.4, 0.3, 3.5)
                    for i = 1, cnt do
                        local phase = (i - 1) * ((math.pi * 2) / cnt)
                        local ang = tNow * sSpd * 1.85 + phase
                        local pos = v3(cos(ang) * sr, rigCenterY + (sat.Height or 0.8) * 0.45 + sin(ang * 2 + i) * 0.28, sin(ang) * sr)
                        local bCF
                        if satShapePv == "Butterfly" or satShapePv == "Kunai" or satShapePv == "Katana" then
                            bCF = cfNew(pos, pos + v3(-sin(ang), 0, cos(ang))) * cfAng(0, 0, 0.25 * sin(tNow * 2 + phase))
                        elseif satShapePv == "Shuriken" then
                            bCF = cfNew(pos) * cfAng(0.25, tNow * 8.5 + phase, 0.18)
                        else
                            bCF = cfNew(pos) * cfAng(0.35 + 0.12 * sin(tNow * 1.6 + phase), tNow * 1.8 + phase, 0)
                        end
                        local flap = sin(tNow * 9.0 + phase) * 0.56
                        for _, item in ipairs(fxSatMeta[i]) do
                            item.part.Color = (item.mode == 3) and sBlade or ((item.mode == 2) and sCol2 or sCol)
                            item.part.Transparency = item.tr
                            if item.anim == "wingL" then
                                item.part.CFrame = bCF * cfAng(0, 0, -flap) * item.off
                            elseif item.anim == "wingR" then
                                item.part.CFrame = bCF * cfAng(0, 0, flap) * item.off
                            else
                                item.part.CFrame = bCF * item.off
                            end
                        end
                    end
                end

                -- Footer readout
                local modeTags = {}
                if espOn then tinsert(modeTags, tostring(e.BoxType)) end
                if espOn and e.Skeleton then tinsert(modeTags, "Скелет") end
                if sc.Enabled or (espOn and e.Chams) then tinsert(modeTags, "Чамсы") end
                if ch.Enabled then tinsert(modeTags, "Шляпа") end
                if pt.Enabled then tinsert(modeTags, "Ленты") end
                if aw.Enabled then tinsert(modeTags, "Крылья") end
                if sat.Enabled then tinsert(modeTags, "Спутники") end
                pvFooter.Text = (#modeTags > 0) and (table.concat(modeTags, " · ") .. string.format("  %.1fx", 1 / zoomMult)) or "ЛКМ: вращать · Колесо: зум"

                -- 5) 2D ESP Overlay Projected From Real 3D Rig
                local function hideOverlay2D()
                    pvFill.Visible, pvFillBar.Visible, pvGlowBox.Visible = false, false, false
                    pvHpBg.Visible, pvHeadDot.Visible, pvLookLine.Visible = false, false, false
                    pvNameBg.Visible, pvNameLbl.Visible, pvSubLbl.Visible = false, false, false
                    for i = 1, #pvSegs do pvSegs[i].Visible = false end
                    for i = 1, #pvBones do pvBones[i].Visible = false end
                    for i = 1, #pvJointFrames do pvJointFrames[i].Visible = false end
                end
                if not espOn then
                    hideOverlay2D()
                    return
                end

                local W, H = ov2d.AbsoluteSize.X, ov2d.AbsoluteSize.Y
                if W < 20 or H < 20 then
                    hideOverlay2D()
                    return
                end
                local aspect = W / H

                local cPts = {}
                local xs, ys = { rigBMin.X, rigBMax.X }, { rigBMin.Y, rigBMax.Y }
                local zs = { rigBMin.Z, rigBMax.Z }
                local minSX, minSY, maxSX, maxSY = 1e6, 1e6, -1e6, -1e6
                for xi = 1, 2 do
                    for yi = 1, 2 do
                        for zi = 1, 2 do
                            local pt = projVP(v3(xs[xi], ys[yi], zs[zi]), camCF, W, H, aspect)
                            if pt then
                                cPts[#cPts + 1] = pt
                                if pt.X < minSX then minSX = pt.X end
                                if pt.Y < minSY then minSY = pt.Y end
                                if pt.X > maxSX then maxSX = pt.X end
                                if pt.Y > maxSY then maxSY = pt.Y end
                            end
                        end
                    end
                end
                if #cPts < 4 then
                    hideOverlay2D()
                    return
                end

                local bw, bh = max(12, maxSX - minSX), max(24, maxSY - minSY)
                local col = e.Rainbow and rainbow or e.Colors.Enemy
                local bt = e.BoxType

                pvFill.Visible = e.BoxFill and bt ~= "3D" and bt ~= "3D Corner"
                pvFillBar.Visible = pvFill.Visible
                if pvFill.Visible then
                    pvFill.Position = UDim2.fromOffset(minSX, minSY)
                    pvFill.Size = UDim2.fromOffset(bw, bh)
                    pvFill.BackgroundColor3 = rgb(12, 16, 24):Lerp(col, 0.30)
                    pvFill.BackgroundTransparency = 1 - clamp(e.FillOpacity * 0.95, 0.06, 0.72)
                    pvFillBar.Position = UDim2.fromOffset(minSX + 1, minSY + 1)
                    pvFillBar.Size = UDim2.fromOffset(max(2, bw - 2), 2)
                    pvFillBar.BackgroundColor3 = col:Lerp(WHITE, 0.35)
                end

                pvGlowBox.Visible = e.BoxGlow and bt ~= "3D" and bt ~= "3D Corner"
                if pvGlowBox.Visible then
                    pvGlowBox.Position = UDim2.fromOffset(minSX - 2, minSY - 2)
                    pvGlowBox.Size = UDim2.fromOffset(bw + 4, bh + 4)
                    pvGlowSt.Color = col:Lerp(WHITE, 0.25)
                    pvGlowSt.Transparency = 0.60 + sin(tNow * 3.0) * 0.14
                end

                local th = clamp(e.BoxThickness, 1, 3)
                local used = 0
                local function seg(p1, p2)
                    if not (p1 and p2) then return end
                    used += 1
                    if used <= #pvSegs then
                        drawLineFrame(pvSegs[used], p1.X, p1.Y, p2.X, p2.Y, col, th, 0)
                    end
                end
                if bt == "3D" and #cPts == 8 then
                    -- cPts order: (1:000, 2:001, 3:010, 4:011, 5:100, 6:101, 7:110, 8:111)
                    local ed3 = { {1,2},{2,6},{6,5},{5,1}, {3,4},{4,8},{8,7},{7,3}, {1,3},{2,4},{5,7},{6,8} }
                    for _, ed in ipairs(ed3) do seg(cPts[ed[1]], cPts[ed[2]]) end
                elseif bt == "3D Corner" and #cPts == 8 then
                    local ed3 = { {1,2},{2,6},{6,5},{5,1}, {3,4},{4,8},{8,7},{7,3}, {1,3},{2,4},{5,7},{6,8} }
                    for _, ed in ipairs(ed3) do
                        local a, b = cPts[ed[1]], cPts[ed[2]]
                        seg(a, a:Lerp(b, 0.28))
                        seg(b, b:Lerp(a, 0.28))
                    end
                elseif bt == "Corner" then
                    local armX, armY = bw * 0.26, bh * 0.18
                    seg(v2(minSX, minSY), v2(minSX + armX, minSY)); seg(v2(minSX, minSY), v2(minSX, minSY + armY))
                    seg(v2(maxSX, minSY), v2(maxSX - armX, minSY)); seg(v2(maxSX, minSY), v2(maxSX, minSY + armY))
                    seg(v2(minSX, maxSY), v2(minSX + armX, maxSY)); seg(v2(minSX, maxSY), v2(minSX, maxSY - armY))
                    seg(v2(maxSX, maxSY), v2(maxSX - armX, maxSY)); seg(v2(maxSX, maxSY), v2(maxSX, maxSY - armY))
                else
                    seg(v2(minSX, minSY), v2(maxSX, minSY))
                    seg(v2(maxSX, minSY), v2(maxSX, maxSY))
                    seg(v2(maxSX, maxSY), v2(minSX, maxSY))
                    seg(v2(minSX, maxSY), v2(minSX, minSY))
                end
                for i = used + 1, #pvSegs do pvSegs[i].Visible = false end

                pvHpBg.Visible = e.HealthBar
                if e.HealthBar then
                    local hpP = 0.78 + sin(tNow * 1.5) * 0.12
                    pvHpBg.Position = UDim2.fromOffset(minSX - 7, minSY)
                    pvHpBg.Size = UDim2.fromOffset(3, bh)
                    pvHpFill.Size = UDim2.fromScale(1, hpP)
                    pvHpFill.BackgroundColor3 = healthColor(hpP)
                    pvHpTrail.Visible = e.HealthTrail
                    pvHpTrail.Size = UDim2.fromScale(1, min(1, hpP + 0.12))
                end

                local headPos2 = rigHead and projVP(rigHead.Position, camCF, W, H, aspect)
                pvHeadDot.Visible = e.HeadDot and headPos2 ~= nil
                if pvHeadDot.Visible then
                    pvHeadDot.Position = UDim2.fromOffset(headPos2.X, headPos2.Y)
                    pvHeadDot.BackgroundColor3 = e.HeadDotFilled and col or WHITE
                    pvHeadDot.BackgroundTransparency = e.HeadDotFilled and 0 or 1
                    pvHeadSt.Color = e.HeadDotFilled and BLACK or col
                end

                local lookEnd2 = rigHead and projVP(rigHead.Position + rigHead.CFrame.LookVector * 2.4, camCF, W, H, aspect)
                if e.LookLine and headPos2 and lookEnd2 then
                    drawLineFrame(pvLookLine, headPos2.X, headPos2.Y, lookEnd2.X, lookEnd2.Y, e.Colors.Look, 1.5, 0.1)
                else
                    pvLookLine.Visible = false
                end

                -- 3D Projected Rig Skeleton
                local jUsed = {}
                for i = 1, #pvBones do
                    local ed = rigEdges[i]
                    local paPart = ed and rigJoints[ed[1]]
                    local pbPart = ed and rigJoints[ed[2]]
                    if e.Skeleton and paPart and pbPart then
                        local p1 = projVP(paPart.Position, camCF, W, H, aspect)
                        local p2 = projVP(pbPart.Position, camCF, W, H, aspect)
                        if p1 and p2 then
                            drawLineFrame(pvBones[i], p1.X, p1.Y, p2.X, p2.Y, e.Colors.Skeleton, clamp(e.SkeletonThickness, 1, 2.5), 0.1)
                            jUsed[ed[1]] = p1
                            jUsed[ed[2]] = p2
                        else
                            pvBones[i].Visible = false
                        end
                    else
                        pvBones[i].Visible = false
                    end
                end
                local jIdx = 0
                if e.Skeleton and e.SkeletonJoints then
                    for jName, jp in pairs(jUsed) do
                        if not (jName == "Head" and e.HeadDot) then
                            jIdx += 1
                            if jIdx <= #pvJointFrames then
                                pvJointFrames[jIdx].Position = UDim2.fromOffset(jp.X, jp.Y)
                                pvJointFrames[jIdx].BackgroundColor3 = WHITE:Lerp(e.Colors.Skeleton, 0.35)
                                pvJointFrames[jIdx].Visible = true
                            end
                        end
                    end
                end
                for i = jIdx + 1, #pvJointFrames do pvJointFrames[i].Visible = false end

                local cx = (minSX + maxSX) * 0.5
                pvNameLbl.Visible = e.ShowName
                pvNameBg.Visible = e.ShowName and e.NamePlate
                if e.ShowName then
                    local disp = (LP and LP.DisplayName) or "glupost"
                    pvNameLbl.Text = (e.PriorityTarget and "★ " or "") .. disp
                    pvNameLbl.Position = UDim2.fromOffset(cx, minSY - 6)
                    pvNameLbl.TextColor3 = e.NamePlate and WHITE:Lerp(col, 0.25) or col
                    pvNameLbl.TextStrokeTransparency = e.TextOutline and 0.35 or 1
                    pvNameBg.Position = UDim2.fromOffset(cx, minSY - 4)
                    pvNameBg.Size = UDim2.fromOffset(max(64, #disp * 7 + 14), 17)
                    pvNameBar.BackgroundColor3 = col:Lerp(WHITE, 0.25)
                end

                local subParts = {}
                if e.ShowHealth then tinsert(subParts, "HP 82") end
                if e.ShowDistance then tinsert(subParts, "42 st") end
                if e.ShowTool then tinsert(subParts, "[Katana]") end
                pvSubLbl.Visible = #subParts > 0
                if pvSubLbl.Visible then
                    pvSubLbl.Position = UDim2.fromOffset(cx, maxSY + 4)
                    pvSubLbl.Text = table.concat(subParts, " · ")
                end
            end)
        end

        local function makeGroupControls(parentContainer, tabObj, groupTitle, cardStroke, expandGroupFn)
            local box = {}

            local function regS(txt, tip, ctrlInst)
                if txt and txt ~= "" then
                    tinsert(lib._searchItems, {
                        tab = tabObj.name,
                        tabObj = tabObj,
                        group = groupTitle,
                        cardStroke = cardStroke,
                        ctrl = ctrlInst,
                        expandGroup = expandGroupFn,
                        text = txt,
                        lower = string.lower(txt .. " " .. (tip or "") .. " " .. tabObj.name .. " " .. groupTitle),
                    })
                end
            end

            function box:AddToggle(idx, o)
                o = o or {}
                local val = o.Default and true or false
                local row = regTheme(mk("TextButton", {
                    Size = UDim2.new(1, 0, 0, 26),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 6,
                }, parentContainer), "BackgroundColor3", "CtrlBg")
                corner(row, 6)
                local rowSt = stroke(row, TH.Border, 1, 1)
                regTheme(rowSt, "Color", "Border")
                pad(row, 5, 5, 2, 2)
                mk("UISizeConstraint", { MinSize = v2(0, 26) }, row)
                local lbl = mk("TextLabel", {
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, -42, 0, 20),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = F_MED,
                    TextSize = 12,
                    TextColor3 = TH.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    Text = tostring(o.Text or idx),
                    ZIndex = 7,
                }, row)
                local sw = mk("Frame", {
                    AnchorPoint = v2(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(34, 18),
                    BackgroundColor3 = val and TH.Accent or TH.CtrlBg,
                    BackgroundTransparency = 0,
                    BorderSizePixel = 0,
                    ZIndex = 7,
                }, row)
                corner(sw, 99)
                local swSt = stroke(sw, val and TH.Accent or TH.BorderStrong, 1, val and 0.15 or 0.12)
                local knob = mk("Frame", {
                    AnchorPoint = v2(0, 0.5),
                    Position = UDim2.new(0, val and 18 or 2, 0.5, 0),
                    Size = UDim2.fromOffset(14, 14),
                    BackgroundColor3 = WHITE,
                    BorderSizePixel = 0,
                    ZIndex = 8,
                }, sw)
                corner(knob, 99)
                stroke(knob, rgb(14, 18, 28), 1, 0.72)

                local obj = { Value = val, _cbs = {} }
                local function refresh(animate)
                    tw(sw, 0.16, { BackgroundColor3 = obj.Value and TH.Accent or TH.CtrlBg, BackgroundTransparency = 0 })
                    tw(swSt, 0.16, { Color = obj.Value and TH.Accent or TH.BorderStrong, Transparency = obj.Value and 0.15 or 0.12 })
                    if animate then
                        knob.Size = UDim2.fromOffset(16, 12)
                        twS(knob, 0.22, Enum.EasingStyle.Back, { Position = UDim2.new(0, obj.Value and 18 or 2, 0.5, 0), Size = UDim2.fromOffset(14, 14) })
                    else
                        knob.Position = UDim2.new(0, obj.Value and 18 or 2, 0.5, 0)
                        knob.Size = UDim2.fromOffset(14, 14)
                    end
                    tw(lbl, 0.14, { TextColor3 = obj.Value and TH.Text or TH.SubText })
                end
                tinsert(lib._accentRefs, {
                    fn = function()
                        if sw and sw.Parent then
                            sw.BackgroundColor3 = obj.Value and TH.Accent or TH.CtrlBg
                            swSt.Color = obj.Value and TH.Accent or TH.BorderStrong
                        end
                    end,
                })
                regThemeFn(function()
                    if lbl and lbl.Parent then lbl.TextColor3 = obj.Value and TH.Text or TH.SubText end
                    if sw and sw.Parent then
                        sw.BackgroundColor3 = obj.Value and TH.Accent or TH.CtrlBg
                        swSt.Color = obj.Value and TH.Accent or TH.BorderStrong
                    end
                end)

                function obj:OnChanged(fn) tinsert(obj._cbs, fn) end
                function obj:SetValue(nv)
                    nv = nv and true or false
                    if obj.Value == nv then return end
                    obj.Value = nv
                    refresh(true)
                    if o.Callback then o.Callback(nv) end
                    for _, fn in ipairs(obj._cbs) do pcall(fn, nv) end
                end
                conn(row.MouseEnter, function()
                    tw(row, 0.12, { BackgroundTransparency = 0.54 })
                    tw(rowSt, 0.12, { Transparency = 0.65 })
                    tw(lbl, 0.12, { Position = UDim2.fromOffset(3, 0) })
                end)
                conn(row.MouseLeave, function()
                    tw(row, 0.12, { BackgroundTransparency = 1 })
                    tw(rowSt, 0.12, { Transparency = 1 })
                    tw(lbl, 0.12, { Position = UDim2.fromOffset(0, 0) })
                end)
                conn(row.MouseButton1Click, function()
                    playUiClick(obj.Value and 0.96 or 1.12)
                    obj:SetValue(not obj.Value)
                end)
                bindTooltip(row, o.Tooltip)
                refresh(false)
                lib.Toggles[idx] = obj
                regS(o.Text, o.Tooltip, row)
                return obj
            end

            function box:AddSlider(idx, o)
                o = o or {}
                local mn, mx = tonumber(o.Min) or 0, tonumber(o.Max) or 100
                local rnd = tonumber(o.Rounding) or 0
                local mult = 10 ^ rnd
                local function fmtVal(v)
                    local r = floor(v * mult + 0.5) / mult
                    if rnd <= 0 then return tostring(floor(r + 0.5)) end
                    return string.format("%." .. rnd .. "f", r)
                end
                local val = clamp(tonumber(o.Default) or mn, mn, mx)

                local wrap = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 38),
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                }, parentContainer)
                regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(2, 0),
                    Size = UDim2.new(1, -56, 0, 16),
                    BackgroundTransparency = 1,
                    Font = F_MED,
                    TextSize = 12,
                    TextColor3 = TH.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = tostring(o.Text or idx),
                    ZIndex = 7,
                }, wrap), "TextColor3", "Text")
                local valBox = regTheme(regTheme(regTheme(mk("TextBox", {
                    AnchorPoint = v2(1, 0),
                    Position = UDim2.new(1, -2, 0, 0),
                    Size = UDim2.fromOffset(48, 18),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    Font = F_MONO,
                    TextSize = 10,
                    TextColor3 = TH.Text,
                    Text = fmtVal(val),
                    ClearTextOnFocus = false,
                    ZIndex = 7,
                }, wrap), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha"), "TextColor3", "Text")
                corner(valBox, 5)
                local valBoxStroke = themedStroke(valBox, "Border", 1, 0.12)

                local hit = mk("TextButton", {
                    Position = UDim2.fromOffset(2, 20),
                    Size = UDim2.new(1, -4, 0, 16),
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 7,
                }, wrap)
                local track = regTheme(regTheme(mk("Frame", {
                    AnchorPoint = v2(0, 0.5),
                    Position = UDim2.fromScale(0, 0.5),
                    Size = UDim2.new(1, 0, 0, 6),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    BorderSizePixel = 0,
                    ZIndex = 7,
                }, hit), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha")
                corner(track, 99)
                themedStroke(track, "Border", 1, 0.18)
                local fill = mk("Frame", {
                    Name = "NoPanelBg",
                    Size = UDim2.fromScale(0.5, 1),
                    BackgroundColor3 = WHITE,
                    BackgroundTransparency = 0,
                    BorderSizePixel = 0,
                    ZIndex = 8,
                }, track)
                corner(fill, 99)
                attachAccentGradient(fill, 0)
                local knob = mk("Frame", {
                    AnchorPoint = v2(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(14, 14),
                    BackgroundColor3 = WHITE,
                    BorderSizePixel = 0,
                    ZIndex = 9,
                }, track)
                corner(knob, 99)
                stroke(knob, TH.Accent, 1.8, 0.08)
                regAccent(knob:FindFirstChildWhichIsA("UIStroke"), "Color", "solid")

                local obj = { Value = val, Min = mn, Max = mx, _cbs = {} }
                local function refresh()
                    local p = (mx > mn) and clamp((obj.Value - mn) / (mx - mn), 0, 1) or 0
                    tw(fill, 0.08, { Size = UDim2.fromScale(p, 1) })
                    tw(knob, 0.08, { Position = UDim2.fromScale(p, 0.5) })
                    valBox.Text = fmtVal(obj.Value)
                end
                function obj:OnChanged(fn) tinsert(obj._cbs, fn) end
                function obj:SetValue(nv)
                    local num = tonumber(nv)
                    if not num or num ~= num then refresh() return end
                    num = clamp(floor(num * mult + 0.5) / mult, mn, mx)
                    if obj.Value == num then refresh() return end
                    obj.Value = num
                    refresh()
                    if o.Callback then o.Callback(num) end
                    for _, fn in ipairs(obj._cbs) do pcall(fn, num) end
                end

                local dragging = false
                local function updateFromX(px)
                    local ax, aw = track.AbsolutePosition.X, max(1, track.AbsoluteSize.X)
                    local p = clamp((px - ax) / aw, 0, 1)
                    obj:SetValue(mn + (mx - mn) * p)
                end
                conn(hit.MouseEnter, function() twS(knob, 0.16, Enum.EasingStyle.Back, { Size = UDim2.fromOffset(14, 14) }) end)
                conn(hit.MouseLeave, function() if not dragging then tw(knob, 0.14, { Size = UDim2.fromOffset(12, 12) }) end end)
                conn(hit.InputBegan, function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                        playUiClick(1.0)
                        dragging = true
                        twS(knob, 0.14, Enum.EasingStyle.Back, { Size = UDim2.fromOffset(14, 14) })
                        tw(valBoxStroke, 0.12, { Color = TH.Accent, Transparency = 0.04 })
                        updateFromX(inp.Position.X)
                    end
                end)
                conn(UIS.InputChanged, function(inp)
                    if dragging and hit.Parent and win._visible and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                        updateFromX(inp.Position.X)
                    end
                end)
                conn(UIS.InputEnded, function(inp)
                    if (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) and dragging then
                        dragging = false
                        tw(knob, 0.14, { Size = UDim2.fromOffset(12, 12) })
                        tw(valBoxStroke, 0.14, { Color = TH.Border, Transparency = 0.12 })
                    end
                end)
                conn(valBox.FocusLost, function()
                    obj:SetValue(tonumber(valBox.Text))
                end)
                bindTooltip(wrap, o.Tooltip)
                refresh()
                lib.Options[idx] = obj
                regS(o.Text, o.Tooltip, wrap)
                return obj
            end

            function box:AddDropdown(idx, o)
                o = o or {}
                local vals = o.Values or {}
                local val = o.Default ~= nil and o.Default or vals[1] or ""
                local wrap = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 42),
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                }, parentContainer)
                regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(2, 0),
                    Size = UDim2.new(1, -4, 0, 15),
                    BackgroundTransparency = 1,
                    Font = F_MED,
                    TextSize = 12,
                    TextColor3 = TH.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = tostring(o.Text or idx),
                    ZIndex = 7,
                }, wrap), "TextColor3", "Text")
                local btn = regTheme(regTheme(mk("TextButton", {
                    Position = UDim2.fromOffset(2, 17),
                    Size = UDim2.new(1, -4, 0, 25),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 7,
                }, wrap), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha")
                corner(btn, 7)
                local bStroke = themedStroke(btn, "Border", 1, 0.12)
                local valLbl = regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(9, 0),
                    Size = UDim2.new(1, -28, 1, 0),
                    BackgroundTransparency = 1,
                    Font = F_REG,
                    TextSize = 11,
                    TextColor3 = TH.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = tostring(val or ""),
                    ZIndex = 8,
                }, btn), "TextColor3", "Text")
                local arrowLbl = regTheme(mk("TextLabel", {
                    AnchorPoint = v2(1, 0.5),
                    Position = UDim2.new(1, -7, 0.5, 0),
                    Size = UDim2.fromOffset(12, 12),
                    BackgroundTransparency = 1,
                    Font = F_BOLD,
                    TextSize = 10,
                    TextColor3 = TH.SubText,
                    Text = "▾",
                    ZIndex = 8,
                }, btn), "TextColor3", "SubText")

                local obj = { Value = val, Values = vals, _cbs = {} }
                function obj:OnChanged(fn) tinsert(obj._cbs, fn) end
                function obj:SetValues(newVals)
                    obj.Values = newVals or {}
                end
                function obj:SetValue(nv)
                    obj.Value = nv
                    valLbl.Text = tostring(nv ~= nil and nv or "")
                    if o.Callback then o.Callback(nv) end
                    for _, fn in ipairs(obj._cbs) do pcall(fn, nv) end
                end

                conn(btn.MouseEnter, function()
                    tw(bStroke, 0.10, { Color = TH.Accent, Transparency = 0.05 })
                    tw(btn, 0.10, { BackgroundColor3 = TH.CtrlHover, BackgroundTransparency = 0 })
                end)
                conn(btn.MouseLeave, function()
                    tw(bStroke, 0.10, { Color = TH.Border, Transparency = 0.12 })
                    tw(btn, 0.10, { BackgroundColor3 = TH.CtrlBg, BackgroundTransparency = TH.CtrlAlpha })
                end)
                conn(btn.MouseButton1Click, function()
                    playUiClick(1.04)
                    if activePopup and activePopup.Name == "Drop_" .. idx then
                        closeActivePopup()
                        return
                    end
                    closeActivePopup()
                    local bp, bs = btn.AbsolutePosition, btn.AbsoluteSize
                    local ovPos, ovSize = overlay.AbsolutePosition, overlay.AbsoluteSize
                    local curCam = workspace.CurrentCamera
                    local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                    local maxW = (ovSize.X > 100) and ovSize.X or cvp.X
                    local maxH = (ovSize.Y > 100) and ovSize.Y or cvp.Y
                    local relX = bp.X - ovPos.X
                    local relY = bp.Y - ovPos.Y
                    local itemH, gap, padY = 23, 2, 10
                    local cnt = #obj.Values
                    local totalCanvasH = max(itemH + padY, cnt * itemH + max(0, cnt - 1) * gap + padY)
                    local maxListH = clamp(floor(maxH * 0.44), 160, 290)
                    local listH = clamp(totalCanvasH, 32, maxListH)
                    local px = clamp(relX, 6, max(6, maxW - bs.X - 6))
                    local py = relY + bs.Y + 4
                    if py + listH > maxH - 8 then
                        local upY = relY - listH - 4
                        if upY >= 8 then
                            py = upY
                        else
                            local spaceBelow = max(60, maxH - (relY + bs.Y + 12))
                            local spaceAbove = max(60, relY - 12)
                            if spaceAbove > spaceBelow then
                                listH = min(listH, spaceAbove)
                                py = max(8, relY - listH - 4)
                            else
                                listH = min(listH, spaceBelow)
                                py = relY + bs.Y + 4
                            end
                        end
                    end
                    local scrollable = (totalCanvasH > listH + 1)

                    local pop = mk("ScrollingFrame", {
                        Name = "Drop_" .. idx,
                        Position = UDim2.fromOffset(px, py),
                        Size = UDim2.fromOffset(bs.X, max(24, listH - 10)),
                        BackgroundColor3 = TH.DropBg,
                        BackgroundTransparency = 0.02,
                        Active = true,
                        ScrollingEnabled = scrollable,
                        ScrollingDirection = Enum.ScrollingDirection.Y,
                        ElasticBehavior = Enum.ElasticBehavior.Never,
                        ScrollBarThickness = scrollable and 4 or 0,
                        ScrollBarImageColor3 = TH.BorderStrong,
                        CanvasSize = UDim2.fromOffset(0, totalCanvasH),
                        AutomaticCanvasSize = Enum.AutomaticSize.None,
                        ClipsDescendants = true,
                        ZIndex = 76,
                    }, overlay)
                    corner(pop, 8)
                    themedStroke(pop, "BorderStrong", 1, 0.12)
                    pad(pop, 4, scrollable and 10 or 4, 4, 4)
                    mk("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder }, pop)
                    twS(pop, 0.16, Enum.EasingStyle.Quart, { Size = UDim2.fromOffset(bs.X, listH) })
                    twS(arrowLbl, 0.18, Enum.EasingStyle.Back, { Rotation = 180 })
                    popupBackdrop.Visible = true
                    activePopup = pop
                    activePopupTrigger = btn
                    openedPopupAt = clock()
                    closePopupFn = function()
                        if arrowLbl and arrowLbl.Parent then tw(arrowLbl, 0.14, { Rotation = 0 }) end
                    end

                    local curIdx = 1
                    for iVal, vItem in ipairs(obj.Values) do
                        local isCur = (vItem == obj.Value)
                        if isCur then curIdx = iVal end
                        local opt = mk("TextButton", {
                            Size = UDim2.new(1, 0, 0, itemH),
                            BackgroundColor3 = isCur and TH.AccentSoft or TH.CtrlHover,
                            BackgroundTransparency = isCur and 0.10 or 1,
                            Font = isCur and F_BOLD or F_REG,
                            TextSize = 11,
                            TextColor3 = isCur and TH.Accent or TH.Text,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            Text = "  " .. tostring(vItem),
                            AutoButtonColor = false,
                            LayoutOrder = iVal,
                            ZIndex = 77,
                        }, pop)
                        corner(opt, 6)
                        conn(opt.MouseEnter, function()
                            if vItem ~= obj.Value then tw(opt, 0.08, { BackgroundTransparency = 0.22, BackgroundColor3 = TH.CtrlHover }) end
                        end)
                        conn(opt.MouseLeave, function()
                            if vItem ~= obj.Value then tw(opt, 0.08, { BackgroundTransparency = 1 }) end
                        end)
                        local picked = false
                        local pressPos = nil
                        local function pickItem()
                            if picked then return end
                            picked = true
                            playUiClick(1.12)
                            obj:SetValue(vItem)
                            closeActivePopup()
                        end
                        if not scrollable then
                            conn(opt.MouseButton1Down, pickItem)
                        else
                            conn(opt.InputBegan, function(inp)
                                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                                    pressPos = inp.Position
                                end
                            end)
                            conn(opt.InputEnded, function(inp)
                                if pressPos and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
                                    if (inp.Position - pressPos).Magnitude <= 8 then
                                        pickItem()
                                    end
                                    pressPos = nil
                                end
                            end)
                        end
                        conn(opt.Activated, pickItem)
                        conn(opt.MouseButton1Click, pickItem)
                    end
                    if scrollable and curIdx > 1 then
                        local targetY = clamp((curIdx - 2) * (itemH + gap), 0, max(0, totalCanvasH - listH))
                        pop.CanvasPosition = v2(0, targetY)
                    end
                end)
                bindTooltip(wrap, o.Tooltip)
                lib.Options[idx] = obj
                regS(o.Text, o.Tooltip, wrap)
                return obj
            end

            function box:AddInput(idx, o)
                o = o or {}
                local val = tostring(o.Default or "")
                local wrap = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 42),
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                }, parentContainer)
                regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(2, 0),
                    Size = UDim2.new(1, -4, 0, 15),
                    BackgroundTransparency = 1,
                    Font = F_MED,
                    TextSize = 12,
                    TextColor3 = TH.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = tostring(o.Text or idx),
                    ZIndex = 7,
                }, wrap), "TextColor3", "Text")
                local tbWrap = regTheme(regTheme(mk("Frame", {
                    Position = UDim2.fromOffset(2, 17),
                    Size = UDim2.new(1, -4, 0, 25),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    ZIndex = 7,
                }, wrap), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha")
                corner(tbWrap, 7)
                local tStroke = themedStroke(tbWrap, "Border", 1, 0.12)
                local tb = regTheme(regTheme(mk("TextBox", {
                    Position = UDim2.fromOffset(9, 0),
                    Size = UDim2.new(1, -18, 1, 0),
                    BackgroundTransparency = 1,
                    Font = F_REG,
                    TextSize = 11,
                    TextColor3 = TH.Text,
                    PlaceholderColor3 = TH.Muted,
                    PlaceholderText = tostring(o.Placeholder or ""),
                    Text = val,
                    ClearTextOnFocus = false,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 8,
                }, tbWrap), "TextColor3", "Text"), "PlaceholderColor3", "Muted")

                local obj = { Value = val, _cbs = {} }
                function obj:OnChanged(fn) tinsert(obj._cbs, fn) end
                function obj:SetValue(nv)
                    nv = tostring(nv or "")
                    obj.Value = nv
                    if tb.Text ~= nv then tb.Text = nv end
                    if o.Callback then o.Callback(nv) end
                    for _, fn in ipairs(obj._cbs) do pcall(fn, nv) end
                end
                conn(tb.Focused, function() tw(tStroke, 0.12, { Color = TH.Accent, Transparency = 0.04 }) end)
                conn(tb.FocusLost, function()
                    tw(tStroke, 0.12, { Color = TH.Border, Transparency = 0.12 })
                    if o.Finished ~= false then obj:SetValue(tb.Text) end
                end)
                if o.Finished == false then
                    conn(tb:GetPropertyChangedSignal("Text"), function()
                        obj:SetValue(tb.Text)
                    end)
                end
                bindTooltip(wrap, o.Tooltip)
                lib.Options[idx] = obj
                regS(o.Text, o.Tooltip, wrap)
                return obj
            end

            function box:AddButton(o)
                o = o or {}
                local btn = regTheme(regTheme(regTheme(mk("TextButton", {
                    Size = UDim2.new(1, 0, 0, 29),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    Font = F_MED,
                    TextSize = 12,
                    TextColor3 = TH.Text,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = tostring(o.Text or "Button"),
                    AutoButtonColor = false,
                    ZIndex = 7,
                }, parentContainer), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha"), "TextColor3", "Text")
                corner(btn, 7)
                local st = themedStroke(btn, "Border", 1, 0.12)
                local bScale = mk("UIScale", { Scale = 1 }, btn)
                conn(btn.MouseEnter, function()
                    tw(btn, 0.12, { BackgroundColor3 = TH.CtrlHover, BackgroundTransparency = 0 })
                    tw(st, 0.12, { Color = TH.Accent, Transparency = 0.04 })
                end)
                conn(btn.MouseLeave, function()
                    tw(btn, 0.12, { BackgroundColor3 = TH.CtrlBg, BackgroundTransparency = TH.CtrlAlpha })
                    tw(st, 0.12, { Color = TH.Border, Transparency = 0.12 })
                end)
                conn(btn.MouseButton1Click, function()
                    playUiClick(1.06)
                    bScale.Scale = 0.96
                    twS(bScale, 0.18, Enum.EasingStyle.Back, { Scale = 1 })
                    if o.Func then o.Func() end
                end)
                bindTooltip(btn, o.Tooltip)
                regS(o.Text, o.Tooltip, btn)
                return btn
            end

            function box:AddLabel(text, doesWrap)
                local row = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 20),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                }, parentContainer)
                local lbl = regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(2, 1),
                    Size = UDim2.new(1, -4, 0, 18),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = doesWrap and F_REG or F_MED,
                    TextSize = doesWrap and 11 or 12,
                    TextColor3 = doesWrap and TH.SubText or TH.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = doesWrap and true or false,
                    Text = tostring(text or ""),
                    ZIndex = 7,
                }, row), "TextColor3", doesWrap and "SubText" or "Text")

                local lObj = {}
                function lObj:SetText(nt) lbl.Text = tostring(nt or "") end

                function lObj:AddColorPicker(idx, co)
                    co = co or {}
                    lbl.Size = UDim2.new(1, -38, 0, 18)
                    lbl.TextWrapped = true
                    local curCol = co.Default or WHITE
                    local swatch = mk("TextButton", {
                        AnchorPoint = v2(1, 0.5),
                        Position = UDim2.new(1, -2, 0.5, 0),
                        Size = UDim2.fromOffset(26, 15),
                        BackgroundColor3 = curCol,
                        Text = "",
                        AutoButtonColor = false,
                        ZIndex = 7,
                    }, row)
                    corner(swatch, 5)
                    local swStroke = themedStroke(swatch, "BorderStrong", 1, 0.12)
                    conn(swatch.MouseEnter, function() tw(swStroke, 0.10, { Color = TH.Accent }) end)
                    conn(swatch.MouseLeave, function() tw(swStroke, 0.10, { Color = TH.BorderStrong }) end)

                    local cObj = { Value = curCol, _cbs = {} }
                    function cObj:OnChanged(fn) tinsert(cObj._cbs, fn) end
                    function cObj:SetValueRGB(col)
                        if typeof(col) ~= "Color3" then return end
                        cObj.Value = col
                        swatch.BackgroundColor3 = col
                        if co.Callback then co.Callback(col) end
                        for _, fn in ipairs(cObj._cbs) do pcall(fn, col) end
                    end
                    cObj.SetValue = cObj.SetValueRGB

                    conn(swatch.MouseButton1Click, function()
                        playUiClick(1.04)
                        if activePopup and activePopup.Name == "Col_" .. idx then
                            closeActivePopup()
                            return
                        end
                        closeActivePopup()
                        local sp, ss = swatch.AbsolutePosition, swatch.AbsoluteSize
                        local ovPos, ovSize = overlay.AbsolutePosition, overlay.AbsoluteSize
                        local curCam = workspace.CurrentCamera
                        local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                        local maxW = (ovSize.X > 100) and ovSize.X or cvp.X
                        local maxH = (ovSize.Y > 100) and ovSize.Y or cvp.Y
                        local px = clamp((sp.X - ovPos.X) - 180, 8, max(8, maxW - 224))
                        local py = clamp((sp.Y - ovPos.Y) + ss.Y + 6, 8, max(8, maxH - 210))

                        local pop = mk("Frame", {
                            Name = "Col_" .. idx,
                            Position = UDim2.fromOffset(px, py),
                            Size = UDim2.fromOffset(216, 198),
                            BackgroundColor3 = TH.DropBg,
                            BackgroundTransparency = 0.02,
                            Active = true,
                            ZIndex = 75,
                        }, overlay)
                        corner(pop, 8)
                        themedStroke(pop, "BorderStrong", 1, 0.12)
                        local colScale = mk("UIScale", { Scale = 0.96 }, pop)
                        tw(colScale, 0.12, { Scale = 1 })
                        popupBackdrop.Visible = true
                        activePopup = pop
                        activePopupTrigger = swatch
                        openedPopupAt = clock()
                        closePopupFn = nil

                        local ch, cs, cv = Color3.toHSV(cObj.Value)
                        local svBox = mk("TextButton", {
                            Position = UDim2.fromOffset(10, 10),
                            Size = UDim2.fromOffset(162, 144),
                            BackgroundColor3 = hsv(ch, 1, 1),
                            Text = "",
                            AutoButtonColor = false,
                            ZIndex = 76,
                        }, pop)
                        corner(svBox, 4)
                        local wGrad = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 77 }, svBox)
                        corner(wGrad, 4)
                        mk("UIGradient", { Transparency = NumberSequence.new(0, 1) }, wGrad)
                        local bGrad = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 78 }, svBox)
                        corner(bGrad, 4)
                        mk("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }, bGrad)
                        local svDot = mk("Frame", {
                            AnchorPoint = v2(0.5, 0.5),
                            Position = UDim2.fromScale(cs, 1 - cv),
                            Size = UDim2.fromOffset(9, 9),
                            BackgroundColor3 = WHITE,
                            ZIndex = 79,
                        }, svBox)
                        corner(svDot, 99)
                        stroke(svDot, BLACK, 1.4, 0)

                        local hueBar = mk("TextButton", {
                            Position = UDim2.fromOffset(182, 10),
                            Size = UDim2.fromOffset(22, 144),
                            BackgroundColor3 = WHITE,
                            Text = "",
                            AutoButtonColor = false,
                            ZIndex = 76,
                        }, pop)
                        corner(hueBar, 4)
                        mk("UIGradient", {
                            Rotation = 90,
                            Color = ColorSequence.new({
                                ColorSequenceKeypoint.new(0.00, rgb(255, 0, 0)),
                                ColorSequenceKeypoint.new(0.17, rgb(255, 255, 0)),
                                ColorSequenceKeypoint.new(0.33, rgb(0, 255, 0)),
                                ColorSequenceKeypoint.new(0.50, rgb(0, 255, 255)),
                                ColorSequenceKeypoint.new(0.67, rgb(0, 0, 255)),
                                ColorSequenceKeypoint.new(0.83, rgb(255, 0, 255)),
                                ColorSequenceKeypoint.new(1.00, rgb(255, 0, 0)),
                            }),
                        }, hueBar)
                        local hueMark = mk("Frame", {
                            AnchorPoint = v2(0.5, 0.5),
                            Position = UDim2.fromScale(0.5, ch),
                            Size = UDim2.new(1, 4, 0, 4),
                            BackgroundColor3 = WHITE,
                            ZIndex = 79,
                        }, hueBar)
                        corner(hueMark, 2)
                        stroke(hueMark, BLACK, 1, 0)

                        local prevSw = mk("Frame", {
                            Position = UDim2.fromOffset(10, 162),
                            Size = UDim2.fromOffset(32, 24),
                            BackgroundColor3 = cObj.Value,
                            ZIndex = 76,
                        }, pop)
                        corner(prevSw, 5)
                        stroke(prevSw, TH.BorderStrong, 1, 0)

                        local hexBox = mk("TextBox", {
                            Position = UDim2.fromOffset(48, 162),
                            Size = UDim2.fromOffset(156, 24),
                            BackgroundColor3 = TH.CtrlBg,
                            BackgroundTransparency = TH.CtrlAlpha,
                            Font = F_MONO,
                            TextSize = 11,
                            TextColor3 = TH.Text,
                            Text = "#" .. cObj.Value:ToHex(),
                            ClearTextOnFocus = false,
                            ZIndex = 76,
                        }, pop)
                        corner(hexBox, 5)
                        stroke(hexBox, TH.BorderStrong, 1, 0.16)

                        local function applyHSV()
                            local nc = hsv(ch, cs, cv)
                            svBox.BackgroundColor3 = hsv(ch, 1, 1)
                            svDot.Position = UDim2.fromScale(cs, 1 - cv)
                            hueMark.Position = UDim2.fromScale(0.5, ch)
                            prevSw.BackgroundColor3 = nc
                            hexBox.Text = "#" .. nc:ToHex()
                            cObj:SetValueRGB(nc)
                        end
                        local dragSV, dragHue = false, false
                        local function updSV()
                            local mp = UIS:GetMouseLocation()
                            cs = clamp((mp.X - svBox.AbsolutePosition.X) / max(1, svBox.AbsoluteSize.X), 0, 1)
                            cv = 1 - clamp((mp.Y - svBox.AbsolutePosition.Y) / max(1, svBox.AbsoluteSize.Y), 0, 1)
                            applyHSV()
                        end
                        local function updHue()
                            local mp = UIS:GetMouseLocation()
                            ch = clamp((mp.Y - hueBar.AbsolutePosition.Y) / max(1, hueBar.AbsoluteSize.Y), 0, 0.999)
                            applyHSV()
                        end
                        local c1 = svBox.InputBegan:Connect(function(inp)
                            if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragSV = true updSV() end
                        end)
                        local c2 = hueBar.InputBegan:Connect(function(inp)
                            if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragHue = true updHue() end
                        end)
                        local c3 = UIS.InputChanged:Connect(function(inp)
                            if inp.UserInputType == Enum.UserInputType.MouseMovement then
                                if dragSV then updSV()
                                elseif dragHue then updHue() end
                            end
                        end)
                        local c4 = UIS.InputEnded:Connect(function(inp)
                            if inp.UserInputType == Enum.UserInputType.MouseButton1 then dragSV, dragHue = false, false end
                        end)
                        local c5 = hexBox.FocusLost:Connect(function()
                            local hx = (hexBox.Text or ""):gsub("#", "")
                            if #hx == 6 then
                                local ok, nc = pcall(Color3.fromHex, hx)
                                if ok and typeof(nc) == "Color3" then
                                    ch, cs, cv = Color3.toHSV(nc)
                                    applyHSV()
                                end
                            end
                        end)
                        closePopupFn = function()
                            for _, cc in ipairs({ c1, c2, c3, c4, c5 }) do pcall(function() cc:Disconnect() end) end
                        end
                    end)
                    lib.Options[idx] = cObj
                    regS(co.Title or text, "Цвет", row)
                    return cObj
                end

                function lObj:AddKeyPicker(idx, ko)
                    ko = ko or {}
                    lbl.Size = UDim2.new(1, -68, 0, 18)
                    lbl.TextWrapped = true
                    local curKey = tostring(ko.Default or "None")
                    local kbBtn = regTheme(regTheme(regTheme(mk("TextButton", {
                        AnchorPoint = v2(1, 0.5),
                        Position = UDim2.new(1, -2, 0.5, 0),
                        Size = UDim2.fromOffset(60, 19),
                        BackgroundColor3 = TH.CtrlBg,
                        BackgroundTransparency = TH.CtrlAlpha,
                        Font = F_MONO,
                        TextSize = 10,
                        TextColor3 = TH.Text,
                        Text = curKey,
                        AutoButtonColor = false,
                        ZIndex = 7,
                    }, row), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha"), "TextColor3", "Text")
                    corner(kbBtn, 5)
                    local kStroke = themedStroke(kbBtn, "Border", 1, 0.12)

                    local kObj = { Value = curKey, Mode = ko.Mode or "Toggle", _cbs = {} }
                    function kObj:OnChanged(fn) tinsert(kObj._cbs, fn) end
                    function kObj:SetValue(nv)
                        if type(nv) == "table" then
                            kObj.Value = tostring(nv[1] or nv.key or "None")
                            if nv[2] or nv.mode then kObj.Mode = nv[2] or nv.mode end
                        else
                            kObj.Value = tostring(nv or "None")
                        end
                        kbBtn.Text = kObj.Value
                        for _, fn in ipairs(kObj._cbs) do pcall(fn, kObj.Value) end
                    end

                    local listening = false
                    conn(kbBtn.MouseEnter, function() if not listening then tw(kbBtn, 0.10, { BackgroundColor3 = TH.CtrlHover, BackgroundTransparency = 0 }) tw(kStroke, 0.10, { Color = TH.Accent }) end end)
                    conn(kbBtn.MouseLeave, function() if not listening then tw(kbBtn, 0.10, { BackgroundColor3 = TH.CtrlBg, BackgroundTransparency = TH.CtrlAlpha }) tw(kStroke, 0.10, { Color = TH.Border }) end end)
                    conn(kbBtn.MouseButton1Click, function()
                        if listening then return end
                        playUiClick(1.05)
                        if lib._cancelKeyListen then pcall(lib._cancelKeyListen) end
                        listening = true
                        lib._listeningKey = true
                        kbBtn.Text = "..."
                        tw(kStroke, 0.10, { Color = TH.Accent })
                        tw(kbBtn, 0.10, { BackgroundColor3 = TH.AccentSoft })
                        local waitConn
                        local function finishListen(newK)
                            if waitConn then pcall(function() waitConn:Disconnect() end) waitConn = nil end
                            lib._cancelKeyListen = nil
                            listening = false
                            tw(kStroke, 0.12, { Color = TH.Border })
                            tw(kbBtn, 0.12, { BackgroundColor3 = TH.CtrlBg, BackgroundTransparency = TH.CtrlAlpha })
                            if newK ~= nil then
                                kObj:SetValue(newK)
                            else
                                kbBtn.Text = kObj.Value
                            end
                            task.defer(function() lib._listeningKey = false end)
                        end
                        lib._cancelKeyListen = function() finishListen(nil) end
                        waitConn = UIS.InputBegan:Connect(function(inp)
                            local newK = nil
                            if inp.UserInputType == Enum.UserInputType.Keyboard then
                                if inp.KeyCode ~= Enum.KeyCode.Unknown then
                                    newK = (inp.KeyCode == Enum.KeyCode.Escape) and "None" or inp.KeyCode.Name
                                end
                            elseif inp.UserInputType == Enum.UserInputType.MouseButton1 then
                                if idx == "MenuKey" then finishListen(nil) return end
                                newK = "MB1"
                            elseif inp.UserInputType == Enum.UserInputType.MouseButton2 then
                                if idx == "MenuKey" then finishListen(nil) return end
                                newK = "MB2"
                            elseif inp.UserInputType == Enum.UserInputType.MouseButton3 then
                                if idx == "MenuKey" then finishListen(nil) return end
                                newK = "MB3"
                            end
                            if newK then finishListen(newK) end
                        end)
                    end)
                    lib.Options[idx] = kObj
                    regS(ko.Text or text, "Горячая клавиша", row)
                    return kObj
                end

                return lObj
            end

            function box:AddDependencyBox()
                local depFrame = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Visible = true,
                    ZIndex = 6,
                }, parentContainer)
                mk("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, depFrame)
                local depBox = makeGroupControls(depFrame, tabObj, groupTitle, cardStroke, expandGroupFn)
                function depBox:SetupDependencies(deps)
                    local function eval()
                        local okAll = true
                        for _, d in ipairs(deps or {}) do
                            if d[1] and d[1].Value ~= d[2] then okAll = false break end
                        end
                        depFrame.Visible = okAll
                    end
                    for _, d in ipairs(deps or {}) do
                        if d[1] and d[1].OnChanged then d[1]:OnChanged(eval) end
                    end
                    eval()
                end
                return depBox
            end

            return box
        end

        function win:AddTab(name, iconKind)
            local order = #win._tabs + 1
            if order == 1 or order == 7 or order == 9 then
                local secTxt = (order == 1 and "ВИЗУАЛЫ И БОЙ") or (order == 7 and "МИР И ПОИСК") or "СИСТЕМА"
                regTheme(mk("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 18),
                    BackgroundTransparency = 1,
                    Font = F_BOLD,
                    TextSize = 9,
                    TextColor3 = TH.Muted,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Text = "  " .. secTxt,
                    LayoutOrder = order * 10 - 5,
                    ZIndex = 6,
                }, tabScroll), "TextColor3", "Muted")
            end

            local btn = mk("TextButton", {
                Size = UDim2.new(1, 0, 0, 28),
                BackgroundColor3 = TH.SideBg,
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = order * 10,
                ZIndex = 6,
            }, tabScroll)
            corner(btn, 7)
            local btnStroke = stroke(btn, TH.Border, 1, 1)

            local bar = mk("Frame", {
                AnchorPoint = v2(0, 0.5),
                Position = UDim2.new(0, 2, 0.5, 0),
                Size = UDim2.fromOffset(2, 16),
                BackgroundColor3 = TH.Accent,
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 8,
            }, btn)
            corner(bar, 99)
            regAccent(bar, "BackgroundColor3", "solid")

            local ic = buildIcon(btn, iconKind, TH.SubText)
            ic.box.Position = UDim2.fromOffset(10, 7)
            local iconScale = mk("UIScale", { Scale = 1 }, ic.box)

            local lbl = mk("TextLabel", {
                Position = UDim2.fromOffset(30, 0),
                Size = UDim2.new(1, -46, 1, 0),
                BackgroundTransparency = 1,
                Font = F_MED,
                TextSize = 12,
                TextColor3 = TH.SubText,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Text = tostring(name),
                ZIndex = 7,
            }, btn)
            local activeDot = mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(1, 0.5),
                Position = UDim2.new(1, -8, 0.5, 0),
                Size = UDim2.fromOffset(6, 6),
                BackgroundColor3 = TH.Accent,
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 8,
            }, btn)
            corner(activeDot, 99)
            regAccent(activeDot, "BackgroundColor3", "solid")

            local page = regTheme(mk("ScrollingFrame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                ScrollBarThickness = 3,
                ScrollBarImageColor3 = TH.BorderStrong,
                ElasticBehavior = Enum.ElasticBehavior.Never,
                ScrollingDirection = Enum.ScrollingDirection.Y,
                CanvasSize = UDim2.fromOffset(0, 0),
                AutomaticCanvasSize = Enum.AutomaticSize.None,
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 4,
            }, pagesHolder), "ScrollBarImageColor3", "BorderStrong")
            pad(page, 10, 10, 10, 10)

            local leftCol = mk("Frame", {
                Size = UDim2.new(0.5, -5, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                ZIndex = 5,
            }, page)
            pad(leftCol, 0, 0, 0, 10)
            mk("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, leftCol)

            local rightCol = mk("Frame", {
                Position = UDim2.new(0.5, 5, 0, 0),
                Size = UDim2.new(0.5, -5, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                ZIndex = 5,
            }, page)
            pad(rightCol, 0, 0, 0, 10)
            mk("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, rightCol)

            local function syncPageCanvas()
                if page and page.Parent then
                    page.CanvasSize = UDim2.fromOffset(0, max(leftCol.AbsoluteSize.Y, rightCol.AbsoluteSize.Y) + 32)
                end
            end
            conn(leftCol:GetPropertyChangedSignal("AbsoluteSize"), syncPageCanvas)
            conn(rightCol:GetPropertyChangedSignal("AbsoluteSize"), syncPageCanvas)
            task.defer(syncPageCanvas)

            local tabObj = { name = name, btn = btn, btnStroke = btnStroke, bar = bar, lbl = lbl, activeDot = activeDot, icon = ic, iconScale = iconScale, page = page, leftCol = leftCol, rightCol = rightCol }
            function tabObj:SetActiveDot(v)
                if activeDot and activeDot.Parent then
                    activeDot.Visible = v and true or false
                end
            end
            tinsert(win._tabs, tabObj)

            conn(btn.MouseEnter, function()
                if win._activeTab ~= tabObj then
                    tw(btn, 0.12, { BackgroundColor3 = TH.CtrlBg, BackgroundTransparency = 0.42 })
                    tw(lbl, 0.12, { Position = UDim2.fromOffset(33, 0) })
                end
            end)
            conn(btn.MouseLeave, function()
                if win._activeTab ~= tabObj then
                    tw(btn, 0.12, { BackgroundTransparency = 1 })
                    tw(lbl, 0.12, { Position = UDim2.fromOffset(30, 0) })
                end
            end)
            conn(btn.MouseButton1Click, function()
                playUiClick(1.08)
                selectTab(tabObj)
            end)

            local function addGroupbox(colFrame, title)
                local card = regTheme(mk("Frame", {
                    Name = "PanelBg",
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = TH.CardBg,
                    BackgroundTransparency = TH.CardAlpha,
                    ZIndex = 5,
                }, colFrame), "BackgroundColor3", "CardBg")
                corner(card, 9)
                local cst = themedStroke(card, "Border", 1, 0.16)
                conn(card.MouseEnter, function() tw(cst, 0.14, { Color = TH.BorderStrong, Transparency = 0.05 }) end)
                conn(card.MouseLeave, function() tw(cst, 0.14, { Color = TH.Border, Transparency = 0.16 }) end)
                local hdr = regTheme(mk("Frame", {
                    Name = "CardHdr",
                    Size = UDim2.new(1, 0, 0, 29),
                    BackgroundColor3 = TH.CardHead,
                    BackgroundTransparency = 0.14,
                    ZIndex = 6,
                }, card), "BackgroundColor3", "CardHead")
                corner(hdr, 9)
                local hdrPill = mk("Frame", {
                    Name = "NoPanelBg",
                    AnchorPoint = v2(0, 0.5),
                    Position = UDim2.new(0, 9, 0.5, 0),
                    Size = UDim2.fromOffset(3, 11),
                    BackgroundColor3 = TH.Accent,
                    BorderSizePixel = 0,
                    ZIndex = 7,
                }, hdr)
                corner(hdrPill, 99)
                regAccent(hdrPill, "BackgroundColor3", "solid")
                local hdrLine = regTheme(mk("Frame", {
                    Position = UDim2.new(0, 0, 1, -1),
                    Size = UDim2.new(1, 0, 0, 1),
                    BackgroundColor3 = TH.Border,
                    BackgroundTransparency = 0.28,
                    BorderSizePixel = 0,
                    ZIndex = 7,
                }, hdr), "BackgroundColor3", "Border")
                regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(17, 0),
                    Size = UDim2.new(1, -38, 1, 0),
                    BackgroundTransparency = 1,
                    Font = F_BOLD,
                    TextSize = 11,
                    TextColor3 = TH.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = tostring(title),
                    ZIndex = 7,
                }, hdr), "TextColor3", "Text")
                local chev = regTheme(mk("TextLabel", {
                    AnchorPoint = v2(1, 0.5),
                    Position = UDim2.new(1, -9, 0.5, 0),
                    Size = UDim2.fromOffset(14, 14),
                    BackgroundTransparency = 1,
                    Font = F_BOLD,
                    TextSize = 10,
                    TextColor3 = TH.SubText,
                    Text = "▾",
                    ZIndex = 7,
                }, hdr), "TextColor3", "SubText")
                local hdrBtn = mk("TextButton", {
                    Size = UDim2.fromScale(1, 1),
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 8,
                }, hdr)
                local body = mk("Frame", {
                    Position = UDim2.fromOffset(0, 28),
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                }, card)
                pad(body, 9, 9, 7, 9)
                mk("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, body)

                local collapsed = false
                local function setCollapsed(c, silent)
                    collapsed = c and true or false
                    body.Visible = not collapsed
                    hdrLine.Visible = not collapsed
                    twS(chev, 0.16, Enum.EasingStyle.Quart, { Rotation = collapsed and -90 or 0 })
                    task.defer(syncPageCanvas)
                    if not silent then playUiClick(collapsed and 0.94 or 1.08) end
                end
                local function expandGroup()
                    if collapsed then setCollapsed(false, true) end
                end
                conn(hdrBtn.MouseEnter, function() tw(chev, 0.12, { TextColor3 = TH.Text }) end)
                conn(hdrBtn.MouseLeave, function() tw(chev, 0.12, { TextColor3 = TH.SubText }) end)
                conn(hdrBtn.MouseButton1Click, function() setCollapsed(not collapsed, false) end)

                return makeGroupControls(body, tabObj, title, cst, expandGroup)
            end

            function tabObj:AddLeftGroupbox(title) return addGroupbox(leftCol, title) end
            function tabObj:AddRightGroupbox(title) return addGroupbox(rightCol, title) end

            if #win._tabs == 1 then selectTab(tabObj) end
            return tabObj
        end

        lib._window = win
        return win
    end

    -- Built-in Config / SaveManager (JSON + Autoload)
    local sm = { folder = "glupost_hub/configs", ignore = {}, lib = lib }
    function sm:SetLibrary(l) sm.lib = l end
    function sm:SetFolder(f) sm.folder = f end
    function sm:IgnoreThemeSettings() end
    function sm:SetIgnoreIndexes(list)
        sm.ignore = {}
        for _, k in ipairs(list or {}) do sm.ignore[k] = true end
    end

    local function settingsDir() return sm.folder .. "/settings" end
    local function ensureDirs()
        if not (isfolder and makefolder) then return false end
        local parts = {}
        for seg in string.gmatch(settingsDir(), "[^/]+") do
            parts[#parts + 1] = seg
            local p = table.concat(parts, "/")
            if not isfolder(p) then pcall(makefolder, p) end
        end
        return isfolder(settingsDir())
    end

    local function listConfigs()
        local out = {}
        if not (isfolder and listfiles) then return out end
        local dir = settingsDir()
        if not isfolder(dir) then return out end
        local ok, files = pcall(listfiles, dir)
        if not ok or type(files) ~= "table" then return out end
        for _, f in ipairs(files) do
            local name = tostring(f):match("([^/\\]+)%.json$")
            if name and name ~= "" then out[#out + 1] = name end
        end
        table.sort(out)
        return out
    end

    function sm:Save(name)
        name = tostring(name or ""):match("^%s*(.-)%s*$")
        if name == "" then lib:Notify({ Title = "Конфиг", Description = "Введите имя конфига", Time = 3 }) return false end
        if not writefile then return false end
        ensureDirs()
        local data = { objects = {} }
        for idx, t in pairs(lib.Toggles) do
            if not sm.ignore[idx] then data.objects[idx] = { type = "Toggle", value = t.Value } end
        end
        for idx, o in pairs(lib.Options) do
            if not sm.ignore[idx] then
                if typeof(o.Value) == "Color3" then
                    data.objects[idx] = { type = "ColorPicker", value = o.Value:ToHex() }
                elseif o.Mode ~= nil then
                    data.objects[idx] = { type = "KeyPicker", key = o.Value, mode = o.Mode }
                elseif type(o.Value) == "number" then
                    data.objects[idx] = { type = "Slider", value = o.Value }
                elseif type(o.Value) == "string" then
                    data.objects[idx] = { type = "Value", value = o.Value }
                end
            end
        end
        local ok, json = pcall(HttpSvc.JSONEncode, HttpSvc, data)
        if ok and json then
            pcall(writefile, settingsDir() .. "/" .. name .. ".json", json)
            return true
        end
        return false
    end

    function sm:Load(name)
        name = tostring(name or ""):match("^%s*(.-)%s*$")
        if name == "" or not (isfile and readfile) then return false end
        local path = settingsDir() .. "/" .. name .. ".json"
        if not isfile(path) then return false end
        local okR, raw = pcall(readfile, path)
        if not okR or type(raw) ~= "string" then return false end
        local okD, data = pcall(HttpSvc.JSONDecode, HttpSvc, raw)
        if not okD or type(data) ~= "table" then return false end
        local objs = data.objects or data
        lib._loadingConfig = true
        for idx, entry in pairs(objs) do
            if not sm.ignore[idx] and type(entry) == "table" then
                if entry.type == "Toggle" and lib.Toggles[idx] then
                    pcall(function() lib.Toggles[idx]:SetValue(entry.value) end)
                elseif entry.type == "ColorPicker" and lib.Options[idx] and entry.value then
                    local okC, col = pcall(Color3.fromHex, tostring(entry.value))
                    if okC then pcall(function() lib.Options[idx]:SetValueRGB(col) end) end
                elseif entry.type == "KeyPicker" and lib.Options[idx] then
                    pcall(function() lib.Options[idx]:SetValue({ entry.key, entry.mode }) end)
                elseif lib.Options[idx] and entry.value ~= nil then
                    pcall(function() lib.Options[idx]:SetValue(entry.value) end)
                end
            end
        end
        lib._loadingConfig = false
        return true
    end

    function sm:LoadAutoloadConfig()
        if not (isfile and readfile) then return end
        local ap = settingsDir() .. "/autoload.txt"
        if isfile(ap) then
            local ok, n = pcall(readfile, ap)
            if ok and type(n) == "string" then
                n = n:match("^%s*(.-)%s*$")
                if n and n ~= "" and n ~= "none" then sm:Load(n) end
            end
        end
    end

    function sm:BuildConfigSection(tab)
        local cb = tab:AddRightGroupbox("Конфигурация")
        local cfgName = cb:AddInput("ConfigName", { Text = "Имя конфига", Default = "", Placeholder = "main", Finished = true, Tooltip = "Название файла конфига для сохранения." })
        local initCfgs = listConfigs()
        local cfgList = cb:AddDropdown("ConfigList", { Text = "Список конфигов", Values = initCfgs, Default = initCfgs[1] or "", Tooltip = "Сохранённые конфиги в glupost_hub/configs." })
        local function refreshList()
            local l = listConfigs()
            cfgList:SetValues(l)
            if l[1] and (cfgList.Value == "" or not table.find(l, cfgList.Value)) then
                cfgList:SetValue(l[1])
            elseif #l == 0 then
                cfgList:SetValue("")
            end
        end
        cb:AddButton({ Text = "Создать / Сохранить", Tooltip = "Сохраняет все текущие настройки в выбранный файл.", Func = function()
            local n = (cfgName.Value ~= "" and cfgName.Value) or cfgList.Value
            if sm:Save(n) then
                refreshList()
                cfgList:SetValue(n)
                lib:Notify({ Title = "Конфиг", Description = "Сохранено: " .. n, Time = 3 })
            end
        end })
        cb:AddButton({ Text = "Загрузить выбранный", Tooltip = "Применяет настройки из выбранного конфига.", Func = function()
            local n = cfgList.Value ~= "" and cfgList.Value or cfgName.Value
            if sm:Load(n) then
                lib:Notify({ Title = "Конфиг", Description = "Загружено: " .. n, Time = 3 })
            end
        end })
        cb:AddButton({ Text = "Удалить выбранный", Tooltip = "Удаляет выбранный файл конфига.", Func = function()
            local n = cfgList.Value
            if n ~= "" and isfile and delfile then
                local p = settingsDir() .. "/" .. n .. ".json"
                if isfile(p) then pcall(delfile, p) end
                local ap = settingsDir() .. "/autoload.txt"
                if isfile(ap) and readfile then
                    local okA, curA = pcall(readfile, ap)
                    if okA and type(curA) == "string" and curA:match("^%s*(.-)%s*$") == n then
                        pcall(delfile, ap)
                    end
                end
                refreshList()
                lib:Notify({ Title = "Конфиг", Description = "Удалён: " .. n, Time = 3 })
            end
        end })
        cb:AddButton({ Text = "Сделать автозагрузкой", Tooltip = "Выбранный конфиг будет загружаться автоматически при каждом запуске.", Func = function()
            local n = cfgList.Value ~= "" and cfgList.Value or cfgName.Value
            if n ~= "" and writefile then
                ensureDirs()
                pcall(writefile, settingsDir() .. "/autoload.txt", n)
                lib:Notify({ Title = "Autoload", Description = "Автоконфиг: " .. n, Time = 3 })
            end
        end })
        cb:AddButton({ Text = "Обновить список", Tooltip = "Перечитывает папку конфигов.", Func = refreshList })
        sm:SetIgnoreIndexes({ "ConfigName", "ConfigList", "MenuKey", "HelpTopic", "HelpSearch" })
    end

    return lib, sm
end)()

local Window = Library:CreateWindow({
    Title = "glupost hub", Footer = VERSION,
})
Options = Library.Options
Toggles = Library.Toggles

local Tabs = {
    ESP       = Window:AddTab("ВХ (ESP)", "eye"),
    Aimbot    = Window:AddTab("Аимбот", "crosshair"),
    Movement  = Window:AddTab("Мувмент", "bolt"),
    SelfFX    = Window:AddTab("Персонаж FX", "sparkles"),
    Overlay   = Window:AddTab("HUD и Прицел", "layers"),
    Awareness = Window:AddTab("Угрозы", "radar"),
    World     = Window:AddTab("Мир и FOV", "globe"),
    Objects   = Window:AddTab("Объекты", "box"),
    Help      = Window:AddTab("Справка", "info"),
    UI        = Window:AddTab("Настройки UI", "settings"),
}

local SYNC = {}
local isSyncingUI = false

local function safeSet(idx, value)
    local o = (Toggles and Toggles[idx]) or (Options and Options[idx])
    if not o then return end
    pcall(function()
        if typeof(value) == "Color3" and o.SetValueRGB then o:SetValueRGB(value)
        elseif o.SetValue then o:SetValue(value) end
    end)
end

local UiBg = (function()
    local UiBg = {}
    local TweenSvc = game:GetService("TweenService")
    local SCALE_MODES = {
        ["Smart Cover"] = Enum.ScaleType.Stretch,
        Crop = Enum.ScaleType.Crop,
        Stretch = Enum.ScaleType.Stretch,
        Fit = Enum.ScaleType.Fit,
        Tile = Enum.ScaleType.Tile,
    }
    local ALIGN_Y = {
        ["Верх (Лица)"] = 0.14,
        ["Центр"] = 0.50,
        ["Низ"] = 0.86,
    }
    local BG_ROOT = "glupost_hub"
    local BG_DIR = "glupost_hub/backgrounds"
    local CHIBI_FRAMES_DIR = "glupost_hub/chibi_frames"
    local CACHE_EXTS = { ".png", ".jpg", ".jpeg", ".webp", ".gif" }
    local DEFAULT_ERIS_URL = "https://i0.wp.com/beneaththetangles.com/wp-content/uploads/2022/04/eris-boreas-greyrat-mushoku-tensei-art.jpg?resize=662%2C1024&ssl=1"
    local CHIBI_PRESETS = {
        "https://media.tenor.com/Zd3GFaJ_f6gAAAAM/eris-mushoku-tensei.gif",
        "https://media.tenor.com/VnnYb_clsjwAAAAM/eris-mald.gif",
        "https://media.tenor.com/sw6UdQw2ES4AAAAM/mushoku-tensei-eris.gif",
        "https://media.tenor.com/g0xZO1yXDjUAAAAM/mushoku-tensei-eris-boreas-greyrat.gif",
        "https://media.tenor.com/t02NweN43-0AAAAM/eris-boreas-greyrat-mushoku-tensei.gif",
        "https://media.tenor.com/5bG-KKkKfv8AAAAM/eris-mushoku-tensei.gif",
        "https://safebooru.org/images/839/297dc93e6cf22de58c41382bf33620a1a15d514d.png",
        "https://safebooru.org/images/516/f0dc28f0732f309c148aa1e850b1456790fb60bb.jpg",
        "https://safebooru.org/images/3602/2a281b40718b5c98b165a318670a7b06c4b18410.png",
    }

    local screenGuiRef, mainFrameRef, bgLayer, bgImg, bgWash, bgWashGrad
    local bgAnimConn, bgSizeConn
    local lastShownAsset, lastTargetTransp, lastSourceKey = nil, nil, nil
    local origTransp, keyDims = {}, {}
    local urlAssetCache, urlPending, urlFailed = {}, {}, {}
    local erisUrls = {}
    local erisFetchFailedAt = 0
    local chibiUrls = {}
    local chibiFetchFailedAt = 0
    local chibiLastShownAsset = nil
    local chibiFrameCache, gifDecoding = {}, {}

    local function getCustomAssetFn()
        local g = getgenv_()
        return getcustomasset or getsynasset or g.getcustomasset or g.getsynasset
    end

    local function getRequestFn()
        local g = getgenv_()
        return request or http_request or g.request or g.http_request
            or (g.syn and g.syn.request) or (g.http and g.http.request)
    end

    local function ensureBgDir()
        if not (isfolder and makefolder) then return false end
        if not isfolder(BG_ROOT) then pcall(makefolder, BG_ROOT) end
        if not isfolder(BG_DIR) then pcall(makefolder, BG_DIR) end
        return isfolder(BG_DIR)
    end

    local function diskKeyFor(key)
        if type(key) == "string" and key:match("^eris:chibi") then
            return "chibi_v2:" .. key
        elseif type(key) == "string" and key:match("^eris:") then
            return "eris_v2:" .. key
        end
        return key
    end

    local function hashUrl(u)
        local h = 5381
        for i = 1, #u do
            h = ((h * 131) + string.byte(u, i)) % 4294967296
        end
        return string.format("%08x", floor(h))
    end

    local function parseImageDims(bytes)
        if type(bytes) ~= "string" or #bytes < 24 then return nil end
        local b1, b2, b3, b4 = string.byte(bytes, 1, 4)
        -- PNG (IHDR at bytes 17..24)
        if b1 == 137 and b2 == 80 and b3 == 78 and b4 == 71 then
            local w1, w2, w3, w4, h1, h2, h3, h4 = string.byte(bytes, 17, 24)
            if h4 then
                local w = ((w1 * 256 + w2) * 256 + w3) * 256 + w4
                local h = ((h1 * 256 + h2) * 256 + h3) * 256 + h4
                if w > 0 and h > 0 and w < 32768 and h < 32768 then return w, h end
            end
            return nil
        end
        -- GIF (little-endian uint16 at bytes 7..10)
        if bytes:sub(1, 4) == "GIF8" then
            local w1, w2, h1, h2 = string.byte(bytes, 7, 10)
            if h2 then
                local w, h = w1 + w2 * 256, h1 + h2 * 256
                if w > 0 and h > 0 then return w, h end
            end
            return nil
        end
        -- WEBP (RIFF....WEBP)
        if bytes:sub(1, 4) == "RIFF" and bytes:sub(9, 12) == "WEBP" and #bytes >= 30 then
            local ck = bytes:sub(13, 16)
            if ck == "VP8X" then
                local x1, x2, x3, y1, y2, y3 = string.byte(bytes, 25, 30)
                if y3 then return x1 + x2 * 256 + x3 * 65536 + 1, y1 + y2 * 256 + y3 * 65536 + 1 end
            elseif ck == "VP8 " and string.byte(bytes, 24) == 157 and string.byte(bytes, 25) == 1 and string.byte(bytes, 26) == 42 then
                local w1, w2, h1, h2 = string.byte(bytes, 27, 30)
                if h2 then return (w1 + w2 * 256) % 16384, (h1 + h2 * 256) % 16384 end
            elseif ck == "VP8L" and string.byte(bytes, 21) == 47 then
                local d1, d2, d3, d4 = string.byte(bytes, 22, 25)
                if d4 then
                    local v = d1 + d2 * 256 + d3 * 65536 + d4 * 16777216
                    return (v % 16384) + 1, (floor(v / 16384) % 16384) + 1
                end
            end
            return nil
        end
        -- JPEG (SOF0..SOF15)
        if b1 == 255 and b2 == 216 then
            local i, n = 3, #bytes
            while i < n do
                while i <= n and string.byte(bytes, i) ~= 255 do i += 1 end
                while i <= n and string.byte(bytes, i) == 255 do i += 1 end
                if i > n then break end
                local m = string.byte(bytes, i)
                i += 1
                if m == 217 or m == 218 then break end
                if m == 0 or (m >= 208 and m <= 216) then
                    -- standalone marker
                else
                    if i + 1 > n then break end
                    local s1, s2 = string.byte(bytes, i, i + 1)
                    local segLen = s1 * 256 + s2
                    if segLen < 2 then break end
                    if ((m >= 192 and m <= 195) or (m >= 197 and m <= 199) or (m >= 201 and m <= 203) or (m >= 205 and m <= 207)) and i + 6 <= n then
                        local h1, h2, w1, w2 = string.byte(bytes, i + 3, i + 6)
                        local h, w = h1 * 256 + h2, w1 * 256 + w2
                        if w > 0 and h > 0 then return w, h end
                    end
                    i += segLen
                end
            end
        end
        return nil
    end

    local function saveDims(cacheKey, assetId, w, h)
        if w and h and w > 0 and h > 0 then
            local d = { w = w, h = h }
            if cacheKey then keyDims[cacheKey] = d end
            if assetId then keyDims[assetId] = d end
        end
    end

    local function detectImageExt(bytes, url)
        if type(bytes) ~= "string" or #bytes < 64 then return nil end
        local b4 = bytes:sub(1, 4)
        if b4 == "\137PNG" then return ".png" end
        if bytes:sub(1, 3) == "\255\216\255" then return ".jpg" end
        if b4 == "RIFF" and bytes:sub(9, 12) == "WEBP" then return ".webp" end
        if b4 == "GIF8" then return ".gif" end
        if b4 == "\26\69\223\163" or b4 == "OggS" or bytes:sub(5, 8) == "ftyp" or b4 == "PK\3\4" then
            return nil
        end
        local head = string.lower(bytes:sub(1, 96))
        if head:match("^%s*<!doctype") or head:match("^%s*<html") or head:match("^%s*<%?xml") or head:match("^%s*<svg") or head:match("^%s*{") then
            return nil
        end
        local ext = url and url:match("^[^?#]+%.([%a]+)")
        if ext then
            ext = "." .. string.lower(ext)
            if ext == ".png" or ext == ".jpg" or ext == ".jpeg" or ext == ".webp" or ext == ".gif" then
                return ext
            elseif ext == ".mp4" or ext == ".webm" or ext == ".mkv" or ext == ".zip" then
                return nil
            end
        end
        return ".png"
    end

    local function findCachedAsset(key)
        if urlAssetCache[key] then return urlAssetCache[key] end
        local assetFn = getCustomAssetFn()
        if type(assetFn) ~= "function" or type(isfile) ~= "function" then return nil end
        local h = hashUrl(diskKeyFor(key))
        for _, ext in ipairs(CACHE_EXTS) do
            local path = BG_DIR .. "/" .. h .. ext
            if isfile(path) then
                local ok, id = pcall(assetFn, path)
                if ok and type(id) == "string" and id ~= "" then
                    urlAssetCache[key] = id
                    if not keyDims[key] and type(readfile) == "function" then
                        local okR, raw = pcall(readfile, path)
                        if okR and type(raw) == "string" then
                            local w, hh = parseImageDims(raw)
                            saveDims(key, id, w, hh)
                        end
                    end
                    return id
                end
            end
        end
        return nil
    end

    local function fetchUrlBytes(url, headers)
        local req = getRequestFn()
        if type(req) == "function" then
            local hdrs = {
                ["User-Agent"] = "Mozilla/5.0",
                ["Accept"] = "image/jpeg,image/png,*/*;q=0.8",
            }
            if type(headers) == "table" then
                for k, v in pairs(headers) do hdrs[k] = v end
            end
            local ok, res = pcall(req, {
                Url = url,
                Method = "GET",
                Headers = hdrs,
            })
            if ok and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
                if not res.StatusCode or (res.StatusCode >= 200 and res.StatusCode < 300) then
                    return res.Body
                end
            end
        end
        local ok2, body = pcall(game.HttpGet, game, url)
        if ok2 and type(body) == "string" and #body > 0 then return body end
        return nil
    end

    local function postJson(url, bodyStr)
        local req = getRequestFn()
        if type(req) ~= "function" then return nil end
        local ok, res = pcall(req, {
            Url = url,
            Method = "POST",
            Headers = {
                ["Content-Type"] = "application/json",
                ["Accept"] = "application/json",
                ["User-Agent"] = "Mozilla/5.0",
            },
            Body = bodyStr,
        })
        if ok and type(res) == "table" and type(res.Body) == "string" and #res.Body > 0 then
            if not res.StatusCode or (res.StatusCode >= 200 and res.StatusCode < 300) then
                return res.Body
            end
        end
        return nil
    end

    local function normalizeNetUrl(u)
        if type(u) ~= "string" or u == "" then return nil end
        if u:sub(1, 2) == "//" then u = "https:" .. u end
        if u:match("^https?://") then return u end
        return nil
    end

    local function populateErisList()
        if #erisUrls > 0 then return true end
        if erisFetchFailedAt > 0 and clock() - erisFetchFailedAt < 12 then return false end
        tinsert(erisUrls, DEFAULT_ERIS_URL)
        local candidates, seen = {}, { [DEFAULT_ERIS_URL] = true }
        local function addCand(raw, rank)
            local u = normalizeNetUrl(raw)
            if u and not seen[u] then
                seen[u] = true
                tinsert(candidates, { u = u, rank = rank or 0 })
            end
        end

        -- 1) Safebooru SFW solo / general HD artworks of Eris Greyrat (prefer landscape / well-framed)
        for _, q in ipairs({
            "https://safebooru.org/index.php?page=dapi&s=post&q=index&tags=eris_greyrat+rating:general+solo&limit=40&json=1",
            "https://safebooru.org/index.php?page=dapi&s=post&q=index&tags=eris_greyrat+rating:general&limit=40&json=1",
        }) do
            local raw = fetchUrlBytes(q, { ["Accept"] = "application/json" })
            if raw then
                local ok, data = pcall(HttpSvc.JSONDecode, HttpSvc, raw)
                if ok and type(data) == "table" then
                    for _, post in ipairs(data) do
                        if type(post) == "table" then
                            local w = tonumber(post.width) or 0
                            local h = tonumber(post.height) or 0
                            local ratio = (w > 0 and h > 0) and (w / h) or 1
                            if (w == 0 or (w >= 650 and h >= 450)) and ratio >= 0.48 and ratio <= 2.8 then
                                local pick = (w > 0 and w <= 2400 and h <= 2400 and post.file_url) or post.sample_url or post.file_url
                                local score = tonumber(post.score) or 0
                                local rank = (ratio >= 1.05 and 100000 or 0) + math.min(w, 2200) * 10 + math.min(score, 400)
                                addCand(pick, rank)
                            end
                        end
                    end
                end
            end
            if #candidates >= 6 then break end
        end

        table.sort(candidates, function(a, b) return a.rank > b.rank end)
        for _, c in ipairs(candidates) do tinsert(erisUrls, c.u) end

        -- 2) AniList Character 88349 (Eris Boreas Greyrat) official portrait fallback
        if #erisUrls <= 1 then
            local rawAL = postJson("https://graphql.anilist.co", '{"query":"{Character(id:88349){image{large}}}"}')
            if rawAL then
                local ok, data = pcall(HttpSvc.JSONDecode, HttpSvc, rawAL)
                local img = ok and type(data) == "table" and data.data and data.data.Character and data.data.Character.image
                if img then
                    local u = normalizeNetUrl(img.large or img.medium)
                    if u and not seen[u] then
                        seen[u] = true
                        tinsert(erisUrls, u)
                    end
                end
            end
        end

        -- 3) Jikan API (MAL) Eris Boreas Greyrat portrait fallback
        if #erisUrls <= 1 then
            local rawJK = fetchUrlBytes("https://api.jikan.moe/v4/characters?q=Eris%20Boreas%20Greyrat&limit=3", { ["Accept"] = "application/json" })
            if rawJK then
                local ok, data = pcall(HttpSvc.JSONDecode, HttpSvc, rawJK)
                if ok and type(data) == "table" and type(data.data) == "table" then
                    for _, ch in ipairs(data.data) do
                        local imgs = type(ch) == "table" and ch.images
                        if imgs then
                            local u1 = normalizeNetUrl(imgs.jpg and imgs.jpg.image_url)
                            local u2 = normalizeNetUrl(imgs.webp and imgs.webp.image_url)
                            if u1 and not seen[u1] then seen[u1] = true tinsert(erisUrls, u1) end
                            if u2 and not seen[u2] then seen[u2] = true tinsert(erisUrls, u2) end
                        end
                    end
                end
            end
        end

        if #erisUrls <= 1 then
            erisFetchFailedAt = clock()
            return false
        end
        erisFetchFailedAt = 0
        return true
    end

    local function downloadSourceAsync(cacheKey, isEris, erisIdx)
        local isSilentBg = isEris or (cacheKey == DEFAULT_ERIS_URL)
        local failAt = urlFailed[cacheKey]
        if urlPending[cacheKey] or (failAt and clock() - failAt < 10) then return end
        local assetFn = getCustomAssetFn()
        if type(assetFn) ~= "function" or type(writefile) ~= "function" then
            urlFailed[cacheKey] = clock()
            if not isSilentBg then
                pcall(function()
                    Library:Notify({
                        Title = "Фон UI",
                        Description = "Экзекутор не поддерживает getcustomasset/writefile для URL — используйте Roblox ID",
                        Time = 4,
                    })
                end)
            end
            return
        end
        urlPending[cacheKey] = true
        task.spawn(function()
            local body, ext = nil, nil
            if isEris then
                populateErisList()
                local n = #erisUrls
                if n > 0 then
                    local tries = math.min(n, 4)
                    for step = 0, tries - 1 do
                        local idx = ((erisIdx - 1 + step) % n) + 1
                        local cand = erisUrls[idx]
                        local b = fetchUrlBytes(cand)
                        local e = b and detectImageExt(b, cand)
                        if e then
                            body, ext = b, e
                            break
                        end
                    end
                end
            else
                body = fetchUrlBytes(cacheKey)
                ext = body and detectImageExt(body, cacheKey)
            end

            if not ext then
                urlPending[cacheKey] = nil
                urlFailed[cacheKey] = clock()
                if not isSilentBg then
                    pcall(function()
                        Library:Notify({
                            Title = "Фон UI",
                            Description = "Не удалось загрузить картинку: нужна прямая ссылка на PNG/JPG/WEBP",
                            Time = 4,
                        })
                    end)
                end
                return
            end

            ensureBgDir()
            local path = BG_DIR .. "/" .. hashUrl(diskKeyFor(cacheKey)) .. ext
            local okW = pcall(writefile, path, body)
            local okA, assetId = false, nil
            if okW then okA, assetId = pcall(assetFn, path) end
            urlPending[cacheKey] = nil
            if okA and type(assetId) == "string" and assetId ~= "" then
                local w, h = parseImageDims(body)
                saveDims(cacheKey, assetId, w, h)
                urlAssetCache[cacheKey] = assetId
                urlFailed[cacheKey] = nil
                local cur = cfg().UI
                local curNorm = UiBg.normalizeId(cur.BgId)
                if cur.BgEnabled and curNorm == cacheKey then
                    pcall(UiBg.apply)
                    if not isSilentBg then
                        pcall(function()
                            Library:Notify({ Title = "Фон UI", Description = "Картинка по ссылке загружена", Time = 3 })
                        end)
                    end
                end
            else
                urlFailed[cacheKey] = clock()
                if not isSilentBg then
                    pcall(function()
                        Library:Notify({ Title = "Фон UI", Description = "Ошибка создания custom asset из файла", Time = 4 })
                    end)
                end
            end
        end)
    end

    function UiBg.normalizeId(raw)
        if type(raw) ~= "string" then return nil, false end
        local s = raw:match("^%s*(.-)%s*$") or ""
        if s == "" then return nil, false end
        local low = string.lower(s)
        if low == "eris" or low == "eris:default" or low == "эрис" then
            return "eris:1", true
        end
        local eIdx = low:match("^eris:(%d+)$")
        if eIdx then
            return "eris:" .. tostring(math.max(1, tonumber(eIdx) or 1)), true
        end
        if low:match("^eris:") then
            return "eris:1", true
        end
        if s:match("^rbxthumb://") or s:match("^rbxasset://") then return s, false end
        local isRobloxHost = (not s:match("^https?://")) or (low:match("^https?://[^/]*roblox%.com/") ~= nil)
        local asset = s:match("^rbxassetid://(%d+)$") or s:match("^(%d+)$")
        if not asset and isRobloxHost then
            asset = s:match("[?&]id=(%d+)")
                or s:match("/asset/(%d+)")
                or s:match("/library/(%d+)")
                or s:match("/catalog/(%d+)")
        end
        if asset then return "rbxassetid://" .. asset, false end
        if s:match("^rbxassetid://") then return s, false end
        if s:match("^https?://") then return s, true end
        return nil, false
    end

    function UiBg.normalizeChibiId(raw)
        if type(raw) ~= "string" then return "eris:chibi:1", true end
        local s = raw:match("^%s*(.-)%s*$") or ""
        if s == "" then return "eris:chibi:1", true end
        local low = string.lower(s)
        if low == "eris:chibi" or low == "chibi" or low == "чиби" or low == "eris" then
            return "eris:chibi:1", true
        end
        local cIdx = low:match("^eris:chibi:(%d+)$")
        if cIdx then
            return "eris:chibi:" .. tostring(math.max(1, tonumber(cIdx) or 1)), true
        end
        if s:match("^rbxthumb://") or s:match("^rbxasset://") then return s, false end
        local isRobloxHost = (not s:match("^https?://")) or (low:match("^https?://[^/]*roblox%.com/") ~= nil)
        local asset = s:match("^rbxassetid://(%d+)$") or s:match("^(%d+)$")
        if not asset and isRobloxHost then
            asset = s:match("[?&]id=(%d+)")
                or s:match("/asset/(%d+)")
                or s:match("/library/(%d+)")
                or s:match("/catalog/(%d+)")
        end
        if asset then return "rbxassetid://" .. asset, false end
        if s:match("^rbxassetid://") then return s, false end
        if s:match("^https?://") then return s, true end
        return "eris:chibi:1", true
    end

    local decodeGifToFramesAsync
    do
        local b32 = bit32
        local band = b32 and b32.band
        local bor = b32 and b32.bor
        local bxor = b32 and b32.bxor
        local lshift = b32 and b32.lshift
        local rshift = b32 and b32.rshift
        local sbyte, schar, ssub = string.byte, string.char, string.sub

        local crcTbl = nil
        local function getCrcTbl()
            if crcTbl then return crcTbl end
            crcTbl = {}
            for i = 0, 255 do
                local c = i
                for _ = 1, 8 do
                    if band(c, 1) ~= 0 then
                        c = bxor(rshift(c, 1), 0xEDB88320)
                    else
                        c = rshift(c, 1)
                    end
                end
                crcTbl[i] = c
            end
            return crcTbl
        end

        local function crc32Str(data)
            local tbl = getCrcTbl()
            local c = 0xFFFFFFFF
            for i = 1, #data do
                c = bxor(rshift(c, 8), tbl[band(bxor(c, sbyte(data, i)), 255)])
            end
            return bxor(c, 0xFFFFFFFF)
        end

        local function be32(n)
            return schar(band(rshift(n, 24), 255), band(rshift(n, 16), 255), band(rshift(n, 8), 255), band(n, 255))
        end

        local function pngChunk(tag, data)
            local body = tag .. data
            return be32(#data) .. body .. be32(crc32Str(body))
        end

        local function buildPngRGBA(outW, outH, scale, lsdW, canR, canG, canB, canA)
            local rowLen = 1 + outW * 4
            local rowBuf = {}
            local s1, s2 = 1, 0
            local chunks, curRows, curLen = {}, {}, 0

            for ry = 0, outH - 1 do
                local syOff = (ry * scale) * lsdW
                rowBuf[1] = 0
                for rx = 0, outW - 1 do
                    local cp = syOff + (rx * scale) + 1
                    local base = 4 * rx + 2
                    rowBuf[base]     = canR[cp] or 0
                    rowBuf[base + 1] = canG[cp] or 0
                    rowBuf[base + 2] = canB[cp] or 0
                    rowBuf[base + 3] = canA[cp] or 0
                end
                for bi = 1, rowLen do
                    s1 += rowBuf[bi]
                    s2 += s1
                end
                s1 %= 65521
                s2 %= 65521
                local rowStr = schar(table.unpack(rowBuf, 1, rowLen))
                if curLen + rowLen > 65500 and #curRows > 0 then
                    tinsert(chunks, table.concat(curRows))
                    curRows, curLen = {}, 0
                end
                tinsert(curRows, rowStr)
                curLen += rowLen
            end
            if #curRows > 0 then
                tinsert(chunks, table.concat(curRows))
            end

            local zParts = { "\120\1" }
            local nChunks = #chunks
            for ci = 1, nChunks do
                local c = chunks[ci]
                local clen = #c
                local nlen = bxor(clen, 65535)
                local bfinal = (ci == nChunks) and 1 or 0
                tinsert(zParts, schar(bfinal, band(clen, 255), rshift(clen, 8), band(nlen, 255), rshift(nlen, 8)))
                tinsert(zParts, c)
            end
            tinsert(zParts, be32(bor(lshift(s2, 16), s1)))

            local ihdr = be32(outW) .. be32(outH) .. "\8\6\0\0\0"
            return "\137PNG\13\10\26\10"
                .. pngChunk("IHDR", ihdr)
                .. pngChunk("IDAT", table.concat(zParts))
                .. pngChunk("IEND", "")
        end

        local function ensureFrameDir(hashStr)
            if not (isfolder and makefolder) then return nil end
            if not isfolder(BG_ROOT) then pcall(makefolder, BG_ROOT) end
            if not isfolder(CHIBI_FRAMES_DIR) then pcall(makefolder, CHIBI_FRAMES_DIR) end
            local dir = CHIBI_FRAMES_DIR .. "/" .. hashStr
            if not isfolder(dir) then pcall(makefolder, dir) end
            return isfolder(dir) and dir or nil
        end

        decodeGifToFramesAsync = function(cacheKey, gifBytes)
            if not b32 or type(gifBytes) ~= "string" or #gifBytes < 14 or ssub(gifBytes, 1, 3) ~= "GIF" then return end
            if gifDecoding[cacheKey] or chibiFrameCache[cacheKey] then return end
            local assetFn = getCustomAssetFn()
            if type(assetFn) ~= "function" or type(writefile) ~= "function" then return end
            local frameDir = ensureFrameDir(hashUrl(diskKeyFor(cacheKey)))
            if not frameDir then return end

            gifDecoding[cacheKey] = true
            task.spawn(function()
                local okRun = pcall(function()
                    local len = #gifBytes
                    local function u16(p)
                        local a, b = sbyte(gifBytes, p, p + 1)
                        return (a or 0) + (b or 0) * 256
                    end

                    local lsdW, lsdH = u16(7), u16(9)
                    if lsdW < 1 or lsdH < 1 or lsdW > 1200 or lsdH > 1200 then return end
                    local packed = sbyte(gifBytes, 11) or 0
                    local gctFlag = band(packed, 128) ~= 0
                    local gctSize = lshift(1, band(packed, 7) + 1)
                    local pos = 14

                    local gctR, gctG, gctB = {}, {}, {}
                    if gctFlag then
                        if pos + gctSize * 3 - 1 > len then return end
                        for ci = 1, gctSize do
                            local cr, cg, cb = sbyte(gifBytes, pos, pos + 2)
                            gctR[ci], gctG[ci], gctB[ci] = cr or 0, cg or 0, cb or 0
                            pos += 3
                        end
                    end

                    local maxDim = math.max(lsdW, lsdH)
                    local scale = (maxDim > 140) and math.ceil(maxDim / 140) or 1
                    local outW, outH = math.max(1, floor(lsdW / scale)), math.max(1, floor(lsdH / scale))

                    local nPix = lsdW * lsdH
                    local canR, canG, canB, canA = {}, {}, {}, {}
                    for pi = 1, nPix do
                        canR[pi], canG[pi], canB[pi], canA[pi] = 0, 0, 0, 0
                    end
                    local prevR, prevG, prevB, prevA = nil, nil, nil, nil

                    local prefix, suffix, firstCh, stack, idxOut = {}, {}, {}, {}, {}
                    local frames, delays, delayStrs = {}, {}, {}
                    local disposal, hasTrans, delayCs, transIdx = 0, false, 8, 0
                    local frameCount = 0

                    while pos <= len and frameCount < 45 do
                        local blk = sbyte(gifBytes, pos)
                        pos += 1
                        if not blk or blk == 0x3B then
                            break
                        elseif blk == 0x21 then
                            local label = sbyte(gifBytes, pos)
                            pos += 1
                            if not label then break end
                            if label == 0xF9 and pos + 5 <= len then
                                local bsz = sbyte(gifBytes, pos) or 4
                                local gceP = sbyte(gifBytes, pos + 1) or 0
                                disposal = band(rshift(gceP, 2), 7)
                                hasTrans = band(gceP, 1) ~= 0
                                delayCs = u16(pos + 2)
                                transIdx = sbyte(gifBytes, pos + 4) or 0
                                pos += 1 + bsz
                            end
                            while pos <= len do
                                local ssz = sbyte(gifBytes, pos)
                                pos += 1
                                if not ssz or ssz == 0 then break end
                                pos += ssz
                            end
                        elseif blk == 0x2C then
                            if pos + 9 > len then break end
                            local ix, iy, iw, ih = u16(pos), u16(pos + 2), u16(pos + 4), u16(pos + 6)
                            local ipacked = sbyte(gifBytes, pos + 8) or 0
                            pos += 9
                            local lctFlag = band(ipacked, 128) ~= 0
                            local interlaced = band(ipacked, 64) ~= 0
                            local lctSize = lctFlag and lshift(1, band(ipacked, 7) + 1) or 0

                            local palR, palG, palB = gctR, gctG, gctB
                            if lctFlag then
                                if pos + lctSize * 3 - 1 > len then break end
                                palR, palG, palB = {}, {}, {}
                                for ci = 1, lctSize do
                                    local cr, cg, cb = sbyte(gifBytes, pos, pos + 2)
                                    palR[ci], palG[ci], palB[ci] = cr or 0, cg or 0, cb or 0
                                    pos += 3
                                end
                            end

                            local minCS = sbyte(gifBytes, pos)
                            pos += 1
                            if not minCS or minCS < 2 or minCS > 8 then break end

                            local subChunks = {}
                            while pos <= len do
                                local ssz = sbyte(gifBytes, pos)
                                pos += 1
                                if not ssz or ssz == 0 then break end
                                local ePos = math.min(len, pos + ssz - 1)
                                tinsert(subChunks, ssub(gifBytes, pos, ePos))
                                pos = ePos + 1
                            end
                            local lzwData = table.concat(subChunks)

                            if iw > 0 and ih > 0 and #lzwData > 0 then
                                if disposal == 3 then
                                    if not prevR then prevR, prevG, prevB, prevA = {}, {}, {}, {} end
                                    local maxY = math.min(lsdH - 1, iy + ih - 1)
                                    local maxX = math.min(lsdW - 1, ix + iw - 1)
                                    for cy = iy, maxY do
                                        local rowOff = cy * lsdW
                                        for cx = ix, maxX do
                                            local cp = rowOff + cx + 1
                                            prevR[cp], prevG[cp], prevB[cp], prevA[cp] = canR[cp], canG[cp], canB[cp], canA[cp]
                                        end
                                    end
                                end

                                local clearCode = lshift(1, minCS)
                                local eoiCode = clearCode + 1
                                local codeSize = minCS + 1
                                local nextCode = eoiCode + 1
                                local maxCode = lshift(1, codeSize)
                                local oldCode = -1
                                for i = 0, clearCode - 1 do
                                    prefix[i] = -1
                                    suffix[i] = i
                                    firstCh[i] = i
                                end

                                local maxPix = iw * ih
                                local outN = 0
                                local bitBuf, bitCnt = 0, 0
                                local lzwPos, lzwLen = 1, #lzwData

                                while outN < maxPix do
                                    while bitCnt < codeSize and lzwPos <= lzwLen do
                                        bitBuf = bor(bitBuf, lshift(sbyte(lzwData, lzwPos), bitCnt))
                                        bitCnt += 8
                                        lzwPos += 1
                                    end
                                    if bitCnt < codeSize then break end
                                    local code = band(bitBuf, maxCode - 1)
                                    bitBuf = rshift(bitBuf, codeSize)
                                    bitCnt -= codeSize

                                    if code == clearCode then
                                        codeSize = minCS + 1
                                        nextCode = eoiCode + 1
                                        maxCode = lshift(1, codeSize)
                                        oldCode = -1
                                    elseif code == eoiCode then
                                        break
                                    elseif oldCode == -1 then
                                        if code < clearCode then
                                            outN += 1
                                            idxOut[outN] = code
                                            oldCode = code
                                        else
                                            break
                                        end
                                    elseif code <= nextCode then
                                        local top = 0
                                        local cur = code
                                        if code == nextCode then
                                            top = 1
                                            stack[1] = firstCh[oldCode] or 0
                                            cur = oldCode
                                        end
                                        while cur >= clearCode and top < 4096 do
                                            top += 1
                                            stack[top] = suffix[cur] or 0
                                            cur = prefix[cur] or 0
                                        end
                                        top += 1
                                        stack[top] = cur
                                        local inFirst = cur
                                        for si = top, 1, -1 do
                                            outN += 1
                                            idxOut[outN] = stack[si]
                                            if outN >= maxPix then break end
                                        end
                                        if nextCode < 4096 then
                                            prefix[nextCode] = oldCode
                                            suffix[nextCode] = inFirst
                                            firstCh[nextCode] = firstCh[oldCode] or 0
                                            nextCode += 1
                                            if nextCode == maxCode and codeSize < 12 then
                                                codeSize += 1
                                                maxCode = lshift(1, codeSize)
                                            end
                                        end
                                        oldCode = code
                                    else
                                        break
                                    end
                                end

                                local rowMap
                                if interlaced then
                                    rowMap = {}
                                    local sy = 0
                                    for _, pInfo in ipairs({ {0, 8}, {4, 8}, {2, 4}, {1, 2} }) do
                                        local ry = pInfo[1]
                                        while ry < ih do
                                            sy += 1
                                            rowMap[sy] = ry
                                            ry += pInfo[2]
                                        end
                                    end
                                end

                                local maxRead = math.min(outN, maxPix)
                                local pIdx = 0
                                for sy = 1, ih do
                                    local fy = rowMap and rowMap[sy] or (sy - 1)
                                    local cy = iy + fy
                                    if cy >= 0 and cy < lsdH then
                                        local rowOff = cy * lsdW
                                        for sx = 0, iw - 1 do
                                            pIdx += 1
                                            if pIdx > maxRead then break end
                                            local cx = ix + sx
                                            if cx >= 0 and cx < lsdW then
                                                local cIdx = idxOut[pIdx]
                                                if not (hasTrans and cIdx == transIdx) then
                                                    local palP = cIdx + 1
                                                    local cp = rowOff + cx + 1
                                                    canR[cp] = palR[palP] or 0
                                                    canG[cp] = palG[palP] or 0
                                                    canB[cp] = palB[palP] or 0
                                                    canA[cp] = 255
                                                end
                                            end
                                        end
                                    else
                                        pIdx += iw
                                    end
                                    if pIdx >= maxRead then break end
                                end

                                frameCount += 1
                                local pngBytes = buildPngRGBA(outW, outH, scale, lsdW, canR, canG, canB, canA)
                                local fPath = frameDir .. string.format("/f_%03d.png", frameCount)
                                local okW = pcall(writefile, fPath, pngBytes)
                                local okA, fAsset = false, nil
                                if okW then okA, fAsset = pcall(assetFn, fPath) end
                                if okA and type(fAsset) == "string" and fAsset ~= "" then
                                    local dSec = math.max(0.02, ((delayCs and delayCs > 0) and delayCs or 8) / 100)
                                    tinsert(frames, fAsset)
                                    tinsert(delays, dSec)
                                    tinsert(delayStrs, string.format("%.3f", dSec))
                                else
                                    break
                                end

                                if disposal == 2 then
                                    local maxY = math.min(lsdH - 1, iy + ih - 1)
                                    local maxX = math.min(lsdW - 1, ix + iw - 1)
                                    for cy = iy, maxY do
                                        local rowOff = cy * lsdW
                                        for cx = ix, maxX do
                                            local cp = rowOff + cx + 1
                                            canR[cp], canG[cp], canB[cp], canA[cp] = 0, 0, 0, 0
                                        end
                                    end
                                elseif disposal == 3 and prevR then
                                    local maxY = math.min(lsdH - 1, iy + ih - 1)
                                    local maxX = math.min(lsdW - 1, ix + iw - 1)
                                    for cy = iy, maxY do
                                        local rowOff = cy * lsdW
                                        for cx = ix, maxX do
                                            local cp = rowOff + cx + 1
                                            canR[cp], canG[cp], canB[cp], canA[cp] = prevR[cp] or 0, prevG[cp] or 0, prevB[cp] or 0, prevA[cp] or 0
                                        end
                                    end
                                end
                            end

                            disposal, hasTrans, delayCs, transIdx = 0, false, 8, 0
                            if frameCount % 3 == 0 then task.wait() end
                        else
                            break
                        end
                    end

                    if #frames >= 2 then
                        pcall(writefile, frameDir .. "/meta.txt", table.concat(delayStrs, ","))
                        chibiFrameCache[cacheKey] = { frames = frames, delays = delays }
                        local cur = cfg().UI
                        if cur.ChibiEris ~= false and UiBg.normalizeChibiId(cur.ChibiId) == cacheKey then
                            pcall(UiBg.applyChibi)
                        end
                    end
                end)
                gifDecoding[cacheKey] = nil
                if not okRun then return end
            end)
        end
    end

    local function findCachedChibiAsset(key)
        if chibiFrameCache[key] then return chibiFrameCache[key] end
        local assetFn = getCustomAssetFn()
        if type(assetFn) == "function" and type(isfile) == "function" and type(readfile) == "function" then
            local h = hashUrl(diskKeyFor(key))
            local frameDir = CHIBI_FRAMES_DIR .. "/" .. h
            local metaPath = frameDir .. "/meta.txt"
            if isfile(metaPath) then
                local okM, metaRaw = pcall(readfile, metaPath)
                if okM and type(metaRaw) == "string" and metaRaw ~= "" then
                    local frames, delays = {}, {}
                    local fi = 0
                    for numStr in metaRaw:gmatch("[^,]+") do
                        fi += 1
                        local fPath = frameDir .. string.format("/f_%03d.png", fi)
                        if not isfile(fPath) then break end
                        local okA, fAsset = pcall(assetFn, fPath)
                        if not (okA and type(fAsset) == "string" and fAsset ~= "") then break end
                        tinsert(frames, fAsset)
                        tinsert(delays, math.max(0.02, tonumber(numStr) or 0.08))
                    end
                    if #frames >= 2 then
                        local entry = { frames = frames, delays = delays }
                        chibiFrameCache[key] = entry
                        return entry
                    end
                end
            end
            local gifPath = BG_DIR .. "/" .. h .. ".gif"
            if isfile(gifPath) then
                local okG, gifRaw = pcall(readfile, gifPath)
                if okG and type(gifRaw) == "string" and #gifRaw > 14 then
                    decodeGifToFramesAsync(key, gifRaw)
                end
            end
        end
        return findCachedAsset(key)
    end

    local function populateChibiList(allowNet)
        local seen = {}
        for _, u in ipairs(chibiUrls) do seen[u] = true end
        for _, u in ipairs(CHIBI_PRESETS) do
            if not seen[u] then
                seen[u] = true
                tinsert(chibiUrls, u)
            end
        end
        if not allowNet or #chibiUrls > #CHIBI_PRESETS + 4 then return #chibiUrls > 0 end
        if chibiFetchFailedAt > 0 and clock() - chibiFetchFailedAt < 12 then return #chibiUrls > 0 end

        local candidates = {}
        local raw = fetchUrlBytes("https://safebooru.org/index.php?page=dapi&s=post&q=index&tags=eris_greyrat+chibi+solo&limit=30&json=1", { ["Accept"] = "application/json" })
        if raw then
            local ok, data = pcall(HttpSvc.JSONDecode, HttpSvc, raw)
            if ok and type(data) == "table" then
                for _, post in ipairs(data) do
                    if type(post) == "table" then
                        local w = tonumber(post.width) or 0
                        local h = tonumber(post.height) or 0
                        local ratio = (w > 0 and h > 0) and (w / h) or 1
                        if (w == 0 or (w >= 200 and h >= 200)) and ratio >= 0.60 and ratio <= 1.65 then
                            local u = normalizeNetUrl(post.sample_url or post.file_url)
                            if u and not seen[u] and not string.lower(u):match("%.mp4$") and not string.lower(u):match("%.webm$") then
                                seen[u] = true
                                local score = tonumber(post.score) or 0
                                tinsert(candidates, { u = u, rank = (math.abs(1 - ratio) < 0.25 and 500 or 0) + math.min(score, 400) })
                            end
                        end
                    end
                end
            end
        end
        table.sort(candidates, function(a, b) return a.rank > b.rank end)
        for _, c in ipairs(candidates) do tinsert(chibiUrls, c.u) end
        chibiFetchFailedAt = (#candidates == 0) and clock() or 0
        return #chibiUrls > 0
    end

    local function downloadChibiAsync(cacheKey, isChibiPool, chibiIdx)
        local failAt = urlFailed[cacheKey]
        if urlPending[cacheKey] or (failAt and clock() - failAt < 10) then return end
        local assetFn = getCustomAssetFn()
        if type(assetFn) ~= "function" or type(writefile) ~= "function" then
            urlFailed[cacheKey] = clock()
            return
        end
        urlPending[cacheKey] = true
        task.spawn(function()
            local body, ext = nil, nil
            if isChibiPool then
                populateChibiList(chibiIdx > #CHIBI_PRESETS)
                local n = #chibiUrls
                if n > 0 then
                    local tries = math.min(n, 4)
                    for step = 0, tries - 1 do
                        local idx = ((chibiIdx - 1 + step) % n) + 1
                        local cand = chibiUrls[idx]
                        local b = fetchUrlBytes(cand)
                        local e = b and detectImageExt(b, cand)
                        if e then
                            body, ext = b, e
                            break
                        end
                    end
                end
            else
                body = fetchUrlBytes(cacheKey)
                ext = body and detectImageExt(body, cacheKey)
            end
            if not ext then
                urlPending[cacheKey] = nil
                urlFailed[cacheKey] = clock()
                return
            end
            ensureBgDir()
            local path = BG_DIR .. "/" .. hashUrl(diskKeyFor(cacheKey)) .. ext
            local okW = pcall(writefile, path, body)
            local okA, assetId = false, nil
            if okW then okA, assetId = pcall(assetFn, path) end
            urlPending[cacheKey] = nil
            if okA and type(assetId) == "string" and assetId ~= "" then
                urlAssetCache[cacheKey] = assetId
                urlFailed[cacheKey] = nil
                local cur = cfg().UI
                local curNorm = UiBg.normalizeChibiId(cur.ChibiId)
                if cur.ChibiEris ~= false and curNorm == cacheKey then
                    pcall(UiBg.applyChibi)
                end
                if ext == ".gif" then
                    decodeGifToFramesAsync(cacheKey, body)
                end
            else
                urlFailed[cacheKey] = clock()
            end
        end)
    end

    local function findScreenGui()
        if screenGuiRef and screenGuiRef.Parent then return screenGuiRef end
        if Library and typeof(Library.ScreenGui) == "Instance" and Library.ScreenGui:IsA("ScreenGui") then
            screenGuiRef = Library.ScreenGui
            return screenGuiRef
        end
        for _, src in ipairs({ Tabs and Tabs.UI, Window }) do
            if type(src) == "table" then
                for _, v in pairs(src) do
                    if typeof(v) == "Instance" then
                        local sg = v:FindFirstAncestorWhichIsA("ScreenGui")
                        if sg then
                            screenGuiRef = sg
                            return sg
                        end
                    end
                end
            end
        end
        return nil
    end

    local function findMainFrame()
        if mainFrameRef and mainFrameRef.Parent then return mainFrameRef end
        local sg = findScreenGui()
        if not sg then return nil end
        if type(Window) == "table" then
            for _, key in ipairs({ "Holder", "MainFrame", "Container", "Frame", "Root", "Base", "WindowFrame" }) do
                local inst = Window[key]
                if typeof(inst) == "Instance" and inst:IsA("GuiObject") and inst:IsDescendantOf(sg) then
                    while inst.Parent and inst.Parent ~= sg do
                        if inst.Parent:IsA("GuiObject") then inst = inst.Parent else break end
                    end
                    mainFrameRef = inst
                    return inst
                end
            end
        end
        if Tabs and type(Tabs.UI) == "table" then
            for _, v in pairs(Tabs.UI) do
                if typeof(v) == "Instance" and v:IsDescendantOf(sg) then
                    local cur = v
                    while cur.Parent and cur.Parent ~= sg do
                        if cur.Parent:IsA("GuiObject") then cur = cur.Parent else break end
                    end
                    if cur:IsA("GuiObject") then
                        mainFrameRef = cur
                        return cur
                    end
                end
            end
        end
        local best, bestArea = nil, 0
        for _, ch in ipairs(sg:GetChildren()) do
            if ch:IsA("GuiObject") and (ch:IsA("Frame") or ch:IsA("CanvasGroup")) then
                local area = ch.AbsoluteSize.X * ch.AbsoluteSize.Y
                if area > bestArea and ch.AbsoluteSize.X >= 320 and ch.AbsoluteSize.Y >= 220 then
                    best, bestArea = ch, area
                end
            end
        end
        mainFrameRef = best
        return best
    end

    local function isPanelCandidate(inst)
        if not inst:IsA("Frame") and not inst:IsA("CanvasGroup") and not inst:IsA("ScrollingFrame") then
            return false
        end
        if inst == bgLayer or inst == bgImg or inst == bgWash or inst.Name == "NoPanelBg" then return false end
        if inst.Name == "PanelBg" then return true end
        local sz = inst.Size
        local abs = inst.AbsoluteSize
        if abs.X > 0 and abs.Y > 0 then
            if abs.X < 120 or abs.Y < 36 then return false end
            return true
        end
        local wideEnough = sz.X.Scale >= 0.35 or sz.X.Offset >= 140
        if not wideEnough then return false end
        if inst.AutomaticSize == Enum.AutomaticSize.Y or inst.AutomaticSize == Enum.AutomaticSize.XY then
            return true
        end
        return sz.Y.Scale >= 0.15 or sz.Y.Offset >= 44
    end

    local function collectPanels(root)
        for _, ch in ipairs(root:GetDescendants()) do
            if isPanelCandidate(ch) and origTransp[ch] == nil then
                if ch.BackgroundTransparency < 0.95 then
                    origTransp[ch] = ch.BackgroundTransparency
                end
            end
        end
    end

    local function restorePanels()
        for inst, tr in pairs(origTransp) do
            if inst and inst.Parent then
                pcall(function() inst.BackgroundTransparency = tr end)
            end
        end
    end

    local function layoutBgImage(img, mf, U, asset)
        if not (img and img.Parent and mf and mf.Parent) then return end
        local mode = (U and U.BgScale) or "Smart Cover"
        if mode == "Fit" or mode == "Stretch" or mode == "Tile" then
            img.AnchorPoint = v2(0.5, 0.5)
            img.Position = UDim2.fromScale(0.5, 0.5)
            img.Size = UDim2.fromScale(1, 1)
            img.ScaleType = SCALE_MODES[mode] or Enum.ScaleType.Fit
            if mode == "Tile" then img.TileSize = UDim2.fromOffset(256, 256) end
            return
        end

        local ay = ALIGN_Y[(U and U.BgAlign) or "Верх (Лица)"] or 0.14
        local zoom = clamp(tonumber(U and U.BgZoom) or 1.0, 1.0, 2.0)
        img.AnchorPoint = v2(0.5, ay)
        img.Position = UDim2.fromScale(0.5, ay)

        local dims = keyDims[asset] or (lastSourceKey and keyDims[lastSourceKey])
        local abs = mf.AbsoluteSize
        local cw = (abs.X > 10) and abs.X or 780
        local ch = (abs.Y > 10) and abs.Y or 520
        if mode == "Smart Cover" and dims and dims.w > 0 and dims.h > 0 then
            local boxR = cw / ch
            local imgR = dims.w / dims.h
            local sw, sh
            if imgR > boxR then
                sh = zoom
                sw = zoom * (imgR / boxR)
            else
                sw = zoom
                sh = zoom * (boxR / imgR)
            end
            img.ScaleType = Enum.ScaleType.Stretch
            img.Size = UDim2.fromScale(sw, sh)
        else
            img.ScaleType = Enum.ScaleType.Crop
            img.Size = UDim2.fromScale(zoom, zoom)
        end
    end

    function UiBg.syncTheme(theme)
        local th = theme or (Library and Library._theme)
        if not (th and bgWash and bgWash.Parent) then return end
        bgWash.BackgroundColor3 = th.Wash
        if bgWashGrad and bgWashGrad.Parent then
            if th.IsDark then
                bgWashGrad.Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.40),
                    NumberSequenceKeypoint.new(0.45, 0.62),
                    NumberSequenceKeypoint.new(1, 0.80),
                })
            else
                bgWashGrad.Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.36),
                    NumberSequenceKeypoint.new(0.45, 0.60),
                    NumberSequenceKeypoint.new(1, 0.82),
                })
            end
        end
    end

    local function ensureBgLayer(mf, sg)
        if bgLayer and bgLayer.Parent and bgImg and bgImg.Parent then return bgLayer, bgImg end
        if mf:FindFirstChildWhichIsA("UIListLayout") or mf:FindFirstChildWhichIsA("UIGridLayout") then
            return nil, nil
        end
        local clip = Instance.new("Frame")
        clip.Name = "GlupostCustomBg"
        clip.Size = UDim2.fromScale(1, 1)
        clip.Position = UDim2.fromScale(0, 0)
        clip.BackgroundTransparency = 1
        clip.BorderSizePixel = 0
        clip.ClipsDescendants = true
        clip.Visible = false
        local minZ = 1
        for _, ch in ipairs(mf:GetChildren()) do
            if ch:IsA("GuiObject") and ch.Size.X.Scale <= 1.01 and ch.Size.Y.Scale <= 1.01 then
                if ch.ZIndex < minZ then minZ = ch.ZIndex end
            end
        end
        if sg and sg.ZIndexBehavior == Enum.ZIndexBehavior.Sibling then
            clip.ZIndex = math.min(0, minZ - 1)
        else
            clip.ZIndex = mf.ZIndex
        end
        local srcCorner = mf:FindFirstChildWhichIsA("UICorner")
        if srcCorner then
            local c = Instance.new("UICorner")
            c.CornerRadius = srcCorner.CornerRadius
            c.Parent = clip
        end

        local img = Instance.new("ImageLabel")
        img.Name = "NoPanelBg"
        img.AnchorPoint = v2(0.5, 0.14)
        img.Position = UDim2.fromScale(0.5, 0.14)
        img.Size = UDim2.fromScale(1, 1)
        img.BackgroundTransparency = 1
        img.BorderSizePixel = 0
        img.ZIndex = clip.ZIndex
        img.Parent = clip

        local wash = Instance.new("Frame")
        wash.Name = "NoPanelBg"
        wash.Size = UDim2.fromScale(1, 1)
        wash.BackgroundColor3 = (Library and Library._theme and Library._theme.Wash) or rgb(11, 14, 22)
        wash.BackgroundTransparency = 0
        wash.BorderSizePixel = 0
        wash.ZIndex = clip.ZIndex + 1
        local wg = Instance.new("UIGradient")
        wg.Rotation = 18
        wg.Parent = wash
        wash.Parent = clip

        clip.Parent = mf
        bgLayer, bgImg, bgWash, bgWashGrad = clip, img, wash, wg
        UiBg.syncTheme()

        if not bgSizeConn then
            bgSizeConn = mf:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
                if isUnloaded then return end
                if bgLayer and bgLayer.Visible and bgImg and lastShownAsset then
                    layoutBgImage(bgImg, mf, cfg().UI, lastShownAsset)
                end
            end)
        end

        if not bgAnimConn then
            bgAnimConn = RunService.RenderStepped:Connect(function()
                if isUnloaded then return end
                if not (bgLayer and bgLayer.Parent and bgLayer.Visible and mainFrameRef and mainFrameRef.Visible) then return end
                if bgWashGrad and bgWashGrad.Parent then
                    local tt = clock()
                    bgWashGrad.Rotation = 16 + sin(tt * 0.45) * 14
                    bgWashGrad.Offset = v2(sin(tt * 0.32) * 0.04, cos(tt * 0.28) * 0.03)
                end
            end)
        end
        return clip, img
    end

    function UiBg.clearFailures()
        table.clear(urlFailed)
        erisFetchFailedAt = 0
        chibiFetchFailedAt = 0
    end

    function UiBg.clearChibiFailures()
        for k in pairs(urlFailed) do
            if type(k) == "string" and (k:match("^eris:chibi") or k == cfg().UI.ChibiId) then
                urlFailed[k] = nil
            end
        end
        chibiFetchFailedAt = 0
    end

    function UiBg.applyChibi()
        if not (Window and Window.SetChibiVisible and Window.SetChibiImage) then return end
        local U = cfg().UI
        local enabled = (U and U.ChibiEris ~= false)
        Window:SetChibiVisible(enabled)
        if not enabled then
            chibiLastShownAsset = nil
            Window:SetChibiImage(nil)
            return
        end
        local source, isUrl = UiBg.normalizeChibiId(U and U.ChibiId or "eris:chibi")
        local asset = nil
        if source then
            if isUrl then
                asset = findCachedChibiAsset(source)
                if not asset then
                    local chibiNum = tonumber(source:match("^eris:chibi:(%d+)$"))
                    downloadChibiAsync(source, chibiNum ~= nil, chibiNum or 1)
                end
            else
                asset = source
            end
        end
        if asset then
            if chibiLastShownAsset ~= asset then
                chibiLastShownAsset = asset
                Window:SetChibiImage(asset)
            end
        else
            chibiLastShownAsset = nil
            Window:SetChibiImage(nil)
        end
    end

    function UiBg.nextChibi()
        local U = cfg().UI
        local curNorm = UiBg.normalizeChibiId(U.ChibiId)
        local curIdx = tonumber(curNorm and curNorm:match("^eris:chibi:(%d+)$")) or 0
        local maxCycle = math.max(#chibiUrls, #CHIBI_PRESETS)
        local nextIdx = (curIdx % maxCycle) + 1
        local nextTok = "eris:chibi:" .. tostring(nextIdx)
        U.ChibiEris = true
        U.ChibiId = nextTok
        urlFailed[nextTok] = nil
        safeSet("UiChibiOn", true)
        safeSet("UiChibiId", nextTok)
        UiBg.applyChibi()
    end

    function UiBg.nextErisArt()
        local U = cfg().UI
        local curNorm = UiBg.normalizeId(U.BgId)
        local curIdx = tonumber(curNorm and curNorm:match("^eris:(%d+)$")) or ((curNorm == DEFAULT_ERIS_URL) and 1 or 0)
        local maxCycle = math.max(#erisUrls, 10)
        local nextIdx = (curIdx % maxCycle) + 1
        local nextTok = (nextIdx == 1) and DEFAULT_ERIS_URL or ("eris:" .. tostring(nextIdx))
        U.BgEnabled = true
        U.BgId = nextTok
        urlFailed[nextTok] = nil
        safeSet("UiBgOn", true)
        safeSet("UiBgId", nextTok)
        UiBg.apply()
        pcall(function()
            Library:Notify({
                Title = "Фон Эрис Грейрат",
                Description = "Загружаем арт #" .. tostring(nextIdx) .. "...",
                Time = 2.5,
            })
        end)
    end

    function UiBg.resetDefault()
        local U = cfg().UI
        U.BgEnabled = true
        U.BgId = DEFAULT_ERIS_URL
        U.BgScale = "Smart Cover"
        U.BgAlign = "Верх (Лица)"
        U.BgOpacity = 0.68
        U.BgPanelOpacity = 0.72
        U.BgZoom = 1.0
        U.BgTint = Color3.fromRGB(255, 255, 255)
        U.Theme = "Crimson Eris"
        U.UiAccent = rgb(242, 66, 94)
        urlFailed[DEFAULT_ERIS_URL] = nil
        safeSet("UiBgOn", true)
        safeSet("UiBgId", DEFAULT_ERIS_URL)
        safeSet("UiBgScale", "Smart Cover")
        safeSet("UiBgAlign", "Верх (Лица)")
        safeSet("UiBgOpacity", 0.68)
        safeSet("UiBgPanelOp", 0.72)
        safeSet("UiBgZoom", 1.0)
        safeSet("UiBgTint", Color3.fromRGB(255, 255, 255))
        safeSet("UiThemePreset", "Crimson Eris")
        safeSet("UiAccentCol", rgb(242, 66, 94))
        if Library and Library.ApplyTheme then
            Library:ApplyTheme("Crimson Eris", true)
        end
        UiBg.apply()
    end

    function UiBg.apply()
        local U = cfg().UI
        local sg = findScreenGui()
        local mf = findMainFrame()
        if not mf then return end

        local source, isUrl = nil, false
        if U and U.BgEnabled then
            source, isUrl = UiBg.normalizeId(U.BgId)
        end

        local asset = nil
        if source then
            if isUrl then
                asset = findCachedAsset(source)
                if not asset then
                    local erisNum = tonumber(source:match("^eris:(%d+)$"))
                    downloadSourceAsync(source, erisNum ~= nil, erisNum or 1)
                end
            else
                asset = source
            end
        end

        if not asset then
            if bgLayer and bgLayer.Parent then bgLayer.Visible = false end
            lastShownAsset, lastSourceKey = nil, nil
            restorePanels()
            return
        end

        local clip, img = ensureBgLayer(mf, sg)
        if not (clip and img) then return end
        collectPanels(mf)

        local panelTransp = 1 - clamp(U.BgPanelOpacity or 0.78, 0.05, 1)
        for inst, orig in pairs(origTransp) do
            if inst and inst.Parent then
                pcall(function()
                    inst.BackgroundTransparency = math.max(orig, panelTransp)
                end)
            end
        end

        lastSourceKey = source
        local targetTr = 1 - clamp(U.BgOpacity or 0.78, 0.05, 1)
        local changedAsset = (lastShownAsset ~= asset) or (not clip.Visible)
        img.Image = asset
        img.ImageColor3 = U.BgTint or Color3.new(1, 1, 1)
        layoutBgImage(img, mf, U, asset)
        if mf.AbsoluteSize.X < 10 then
            task.defer(function()
                if img and img.Parent and mf and mf.Parent and clip and clip.Visible then
                    layoutBgImage(img, mf, cfg().UI, asset)
                end
            end)
        end
        UiBg.syncTheme()
        clip.Visible = true
        if changedAsset then
            lastShownAsset = asset
            lastTargetTransp = targetTr
            img.ImageTransparency = 1
            pcall(function()
                TweenSvc:Create(img, TweenInfo.new(0.45, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { ImageTransparency = targetTr }):Play()
            end)
        elseif lastTargetTransp ~= targetTr then
            lastTargetTransp = targetTr
            pcall(function()
                TweenSvc:Create(img, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = targetTr }):Play()
            end)
        end
    end

    function UiBg.destroy()
        restorePanels()
        table.clear(origTransp)
        table.clear(keyDims)
        table.clear(urlPending)
        table.clear(urlFailed)
        table.clear(chibiFrameCache)
        table.clear(gifDecoding)
        safeDestroy(bgAnimConn); bgAnimConn = nil
        safeDestroy(bgSizeConn); bgSizeConn = nil
        if bgLayer then pcall(function() bgLayer:Destroy() end) bgLayer = nil end
        bgImg, bgWash, bgWashGrad = nil, nil, nil
        lastShownAsset, lastTargetTransp, lastSourceKey, chibiLastShownAsset = nil, nil, nil, nil
        mainFrameRef, screenGuiRef = nil, nil
    end
    return UiBg
end)()

if Library then
    Library._onThemeChanged = function(th)
        if UiBg and UiBg.syncTheme then pcall(UiBg.syncTheme, th) end
    end
end

local function syncUI()
    if isSyncingUI then return end
    isSyncingUI = true
    for _, e in ipairs(SYNC) do
        local t = cfg()
        for _, k in ipairs(e.path) do t = t[k] end
        safeSet(e.idx, t)
    end
    isSyncingUI = false
    local U = cfg().UI
    if Library and Library.ApplyTheme then
        Library:ApplyTheme(U.Theme or "Crimson Eris", false)
        if typeof(U.UiAccent) == "Color3" and Library.SetAccent then
            Library:SetAccent(U.UiAccent)
        end
    end
    if Window then
        if Window.ApplyUiScale then pcall(function() Window:ApplyUiScale() end) end
        if Window.SyncMenuBlur then pcall(function() Window:SyncMenuBlur() end) end
        if Window.SyncMiniButton then pcall(function() Window:SyncMiniButton() end) end
        if Window.SetChibiVisible then pcall(function() Window:SetChibiVisible(U.ChibiEris ~= false) end) end
    end
    if UiBg and UiBg.syncTheme then pcall(UiBg.syncTheme) end
    if UiBg and UiBg.apply then pcall(UiBg.apply) end
    if UiBg and UiBg.applyChibi then pcall(UiBg.applyChibi) end
end

local function applyESPSync()
    local e = cfg().ESP
    if not e.SyncWithESP then return end
    cfg().Proximity.IgnoreTeammates = e.HideTeammates
    cfg().LookingAlert.HideTeammates = e.HideTeammates
    cfg().FootstepRings.HideTeammates = e.HideTeammates
    safeSet("ProxTeams", e.HideTeammates)
    safeSet("LookAlertTeams", e.HideTeammates)
    safeSet("StepRingsTeams", e.HideTeammates)
end

do
local SEARCH_INDEX = {}
local CUR_TAB, CUR_GROUP = "", ""

local function regSearch(text, tip)
    if CUR_TAB ~= "" and text and text ~= "" then
        SEARCH_INDEX[#SEARCH_INDEX + 1] = {
            tab = CUR_TAB,
            group = CUR_GROUP,
            text = text,
            tip = tip or "",
            lower = string.lower(text .. " " .. (tip or "") .. " " .. CUR_TAB .. " " .. CUR_GROUP),
        }
    end
end

local function getPath(path)
    local t = cfg()
    for _, k in ipairs(path) do t = t[k] end
    return t
end

local function setPath(path, v)
    local t = cfg()
    for i = 1, #path - 1 do t = t[path[i]] end
    t[path[#path]] = v
end

local function addToggle(gb, idx, text, path, tip, cb)
    gb:AddToggle(idx, { Text = text, Default = getPath(path), Tooltip = tip,
        Callback = function(v) setPath(path, v) if cb then cb(v) end end })
    table.insert(SYNC, { idx = idx, path = path })
    regSearch(text, tip)
end

local function addSlider(gb, idx, text, path, min, max, rounding, tip, cb)
    gb:AddSlider(idx, { Text = text, Default = getPath(path), Min = min, Max = max, Rounding = rounding, Tooltip = tip,
        Callback = function(v) setPath(path, v) if cb then cb(v) end end })
    table.insert(SYNC, { idx = idx, path = path })
    regSearch(text, tip)
end

local function addDropdown(gb, idx, text, path, values, tip, cb)
    gb:AddDropdown(idx, { Text = text, Values = values, Default = getPath(path), Tooltip = tip,
        Callback = function(v) setPath(path, v) if cb then cb(v) end end })
    table.insert(SYNC, { idx = idx, path = path })
    regSearch(text, tip)
end

local function addColorPicker(gb, idx, text, path, cb)
    gb:AddLabel(text):AddColorPicker(idx, { Default = getPath(path), Title = text,
        Callback = function(c) setPath(path, c) if cb then cb(c) end end })
    table.insert(SYNC, { idx = idx, path = path })
    regSearch(text, "Цвет: " .. text)
end

local function addInput(gb, idx, text, path, placeholder, tip, cb)
    gb:AddInput(idx, { Text = text, Default = getPath(path), Placeholder = placeholder, Finished = true, Tooltip = tip,
        Callback = function(v) setPath(path, v) if cb then cb(v) end end })
    table.insert(SYNC, { idx = idx, path = path })
    regSearch(text, tip)
end

local function withDep(parentGb, refIdx, expected, fn)
    local ref = (Toggles and Toggles[refIdx]) or (Options and Options[refIdx])
    if ref and type(parentGb.AddDependencyBox) == "function" then
        local ok, dep = pcall(function() return parentGb:AddDependencyBox() end)
        if ok and dep and type(dep.SetupDependencies) == "function" and type(dep.AddToggle) == "function" then
            fn(dep)
            pcall(function() dep:SetupDependencies({ { ref, expected } }) end)
            return dep
        end
    end
    fn(parentGb)
    return parentGb
end

local function resyncChams()
    updateChamsBudget()
    for plr, d in pairs(playersData) do
        syncChams(plr, d, renderData[plr], chamsAllowed[plr] == true)
    end
end

do
    CUR_TAB, CUR_GROUP = "Аимбот", "Основные настройки"
    local am = Tabs.Aimbot:AddLeftGroupbox("Основные настройки")
    addToggle(am, "AimOn", "Включить Аимбот", { "Aimbot", "Enabled" },
        "Главный переключатель наведения камеры/мыши на врагов в радиусе FOV.",
        function(v)
            if not v and not cfg().Aimbot.SilentAim then Aimbot.cleanup() end
        end)
    addDropdown(am, "AimMode", "Метод наведения", { "Aimbot", "AimMode" },
        { "Авто (Auto)", "Мышь (mousemoverel)", "Камера (CFrame)" },
        "Авто — использует мышь (mousemoverel) в шутерах / 1-м лице и поворот камеры от 3-го лица; Мышь — всегда mousemoverel; Камера — прямой CFrame после рендера камеры.")
    am:AddLabel("Клавиша аимбота"):AddKeyPicker("KeyAim", {
        Default = "LeftShift", Mode = "Hold", NoUI = false, Text = "Клавиша аимбота",
    })
    regSearch("Клавиша аимбота (KeyAim)", "Бинд активации наведения (по умолчанию LeftShift)")
    addDropdown(am, "AimKeyMode", "Режим клавиши", { "Aimbot", "KeyMode" },
        { "Зажатие (Hold)", "Переключение (Toggle)", "Всегда (Always)" },
        "Зажатие — работает пока клавиша нажата; Переключение — вкл/выкл по нажатию; Всегда — без клавиши.")
    addSlider(am, "AimFOV", "FOV (радиус px)", { "Aimbot", "FOV" }, 30, 600, 0,
        "Радиус круга на экране в пикселях, внутри которого аимбот ищет цель.")
    addDropdown(am, "AimPart", "Часть тела", { "Aimbot", "TargetPart" },
        { "Head", "HumanoidRootPart", "UpperTorso", "Ближайшая (Nearest)" },
        "Приоритетная часть тела для наведения (Nearest выбирает ближайшую к прицелу кость).")
    addSlider(am, "AimMaxDist", "Макс. дистанция", { "Aimbot", "MaxDistance" }, 50, 5000, 0,
        "Максимальное расстояние до цели в стадах.")
    addToggle(am, "AimTeamCheck", "Проверка команды", { "Aimbot", "TeamCheck" },
        "Не наводится на игроков вашей команды.")
    addToggle(am, "AimWallCheck", "Проверка стен", { "Aimbot", "WallCheck" },
        "Игнорирует врагов за стенами (пробивает стекло/листву, если включено в ВХ).")
    addToggle(am, "AimAutoFire", "Авто-выстрел (Auto Fire)", { "Aimbot", "AutoFire" },
        "Автоматически активирует экипированное оружие (Tool:Activate), когда цель захвачена.")
    withDep(am, "AimAutoFire", true, function(d)
        addSlider(d, "AimFireRate", "Интервал огня (сек)", { "Aimbot", "FireRate" }, 0.01, 1.00, 2,
            "Задержка между выстрелами в секундах.")
    end)

    CUR_GROUP = "Silent Aim (Сайлент)"
    local sa = Tabs.Aimbot:AddLeftGroupbox("Silent Aim (Сайлент)")
    addToggle(sa, "AimSilent", "Включить Silent Aim", { "Aimbot", "SilentAim" },
        "Независимый сайлент-аимбот: перенаправляет пули (Raycast / FindPartOnRay / Camera Ray / Mouse.Hit) прямо в цель без поворота камеры.",
        function(v)
            if not v and not cfg().Aimbot.Enabled then Aimbot.cleanup() end
        end)
    addDropdown(sa, "AimSilentKeyMode", "Режим активации", { "Aimbot", "SilentKeyMode" },
        { "Всегда (Always)", "Зажатие (Hold)", "Переключение (Toggle)" },
        "Всегда — работает на каждом выстреле внутри круга Silent FOV; Зажатие/Переключение — по своей клавише.")
    sa:AddLabel("Клавиша Silent Aim"):AddKeyPicker("KeySilent", {
        Default = "E", Mode = "Hold", NoUI = false, Text = "Клавиша Silent Aim",
    })
    regSearch("Клавиша Silent Aim (KeySilent)", "Бинд активации Silent Aim в режимах Hold/Toggle")
    addSlider(sa, "AimSilentFOV", "FOV Silent Aim (px)", { "Aimbot", "SilentFOV" }, 30, 600, 0,
        "Отдельный радиус захвата целей для Silent Aim в пикселях.")
    addToggle(sa, "AimSilentShowFOV", "Показывать круг Silent FOV", { "Aimbot", "SilentShowFOV" },
        "Рисует отдельный круг FOV для Silent Aim.")
    withDep(sa, "AimSilentShowFOV", true, function(d)
        addColorPicker(d, "AimSilentFOVCol", "Цвет круга Silent", { "Aimbot", "SilentFOVColor" })
    end)
    addDropdown(sa, "AimSilentPart", "Часть тела Silent", { "Aimbot", "SilentTargetPart" },
        { "Как в Аимботе", "Head", "HumanoidRootPart", "UpperTorso", "Ближайшая (Nearest)" },
        "Куда направлять пули Silent Aim (или брать настройку из основного Аимбота).")
    addToggle(sa, "AimSilentTeam", "Проверка команды (Silent)", { "Aimbot", "SilentTeamCheck" },
        "Не перенаправляет пули в союзников.")
    addToggle(sa, "AimSilentWall", "Проверка стен (Silent)", { "Aimbot", "SilentWallCheck" },
        "Не стреляет через непробиваемые стены.")
    addDropdown(sa, "AimSilentMethod", "Метод перехвата", { "Aimbot", "SilentMethod" },
        { "Авто (Все)", "Только Raycast", "Только Camera Ray", "Только Mouse (Hit/Target)" },
        "Авто — перехватывает Raycast, FindPartOnRay, Camera Ray и Mouse.Hit/Target одновременно; можно выбрать конкретный способ под игру.")
    addSlider(sa, "AimSilentHit", "Шанс попадания (%)", { "Aimbot", "SilentHitChance" }, 10, 100, 0,
        "Вероятность срабатывания Silent Aim на выстрел (100% — всегда точно в цель).")
    addToggle(sa, "AimSilentAutoFire", "Авто-выстрел (Silent)", { "Aimbot", "SilentAutoFire" },
        "Автоматически стреляет, когда цель находится внутри Silent FOV.")
    withDep(sa, "AimSilentAutoFire", true, function(d)
        addSlider(d, "AimSilentFireRate", "Интервал огня Silent (сек)", { "Aimbot", "SilentFireRate" }, 0.01, 1.00, 2,
            "Задержка между авто-выстрелами Silent Aim в секундах.")
    end)

    CUR_GROUP = "Камера и курсор"
    local fp = Tabs.Aimbot:AddLeftGroupbox("Камера и курсор")
    addToggle(fp, "AimAutoFP", "Авто-лок в 1-м лице", { "Aimbot", "AutoFPLock" },
        "В виде от 1-го лица наводится моментально без задержки сглаживания.")
    addToggle(fp, "AimCursorLock", "Фиксация курсора (LockCenter)", { "Aimbot", "CursorLock" },
        "Удерживает курсор по центру экрана при захвате цели (возвращается при сбросе или открытии меню).")
    addToggle(fp, "AimHideCursor", "Скрывать курсор при захвате", { "Aimbot", "HideCursor" },
        "Скрывает системный указатель мыши во время активного наведения.")
    addSlider(fp, "AimMouseSens", "Чувствительность мыши", { "Aimbot", "MouseSens" }, 0.20, 3.00, 2,
        "Множитель шага mousemoverel для точной подгонки под сенсу конкретной игры.")

    CUR_GROUP = "Визуалы аимбота"
    local av = Tabs.Aimbot:AddLeftGroupbox("Визуалы аимбота")
    addToggle(av, "AimShowFOV", "Показывать круг FOV", { "Aimbot", "ShowFOV" },
        "Рисует радиус захвата целей вокруг центра экрана (прячется за открытым меню).")
    withDep(av, "AimShowFOV", true, function(d)
        addColorPicker(d, "AimFOVCol", "Цвет круга FOV", { "Aimbot", "FOVColor" })
    end)
    addToggle(av, "AimShowTarget", "Маркер на цели", { "Aimbot", "ShowTarget" },
        "Рисует круг на текущей захваченной цели.")
    withDep(av, "AimShowTarget", true, function(d)
        addColorPicker(d, "AimTargetCol", "Цвет маркера цели", { "Aimbot", "TargetColor" })
    end)
    addToggle(av, "AimTracer", "Трейсер к цели", { "Aimbot", "DrawTracer" },
        "Проводит линию от низа экрана к захваченной цели.")
    withDep(av, "AimTracer", true, function(d)
        addColorPicker(d, "AimTracerCol", "Цвет трейсера", { "Aimbot", "TracerColor" })
    end)

    CUR_GROUP = "Предикт и Баллистика"
    local pr = Tabs.Aimbot:AddRightGroupbox("Предикт и Баллистика")
    addDropdown(pr, "AimPredictMode", "Режим предикта", { "Aimbot", "PredictMode" },
        { "Авто (Auto)", "Ручной (Manual)", "Выкл (Off)" },
        "Авто — сам считает упреждение по текущему пингу, скорости/ускорению цели и дистанции; Ручной — точная ручная настройка в секундах; Выкл — без упреждения.")
    withDep(pr, "AimPredictMode", "Авто (Auto)", function(d)
        addSlider(d, "AimAutoPredictScale", "Сила автопредикта", { "Aimbot", "AutoPredictScale" }, 0.20, 2.50, 2,
            "Множитель автоматического упреждения (1.00 — оптимально по пингу; уменьшите до 0.35–0.65 для чистого хитскана или увеличьте при высоком пинге).")
    end)
    withDep(pr, "AimPredictMode", "Ручной (Manual)", function(d)
        addSlider(d, "AimManualPredict", "Ручной предикт (сек)", { "Aimbot", "ManualPredict" }, 0.000, 0.400, 3,
            "Точное время упреждения в секундах (например 0.115–0.145; можно ввести число вручную).")
        addSlider(d, "AimPredictYMult", "Множитель по Y (прыжки)", { "Aimbot", "PredictYMult" }, 0.00, 2.00, 2,
            "Отдельная подстройка вертикального упреждения при прыжках и падениях цели.")
        addSlider(d, "AimPredictDistScale", "Учёт дистанции", { "Aimbot", "PredictDistScale" }, 0.00, 2.00, 2,
            "Дополнительное упреждение с ростом дистанции до цели.")
    end)
    addSlider(pr, "AimBulletSpeed", "Скорость пули (0 = мгнов.)", { "Aimbot", "BulletSpeed" }, 0, 3000, 0,
        "Скорость полёта снаряда (стадов/сек) для игр с баллистикой, луками и снарядами; 0 — мгновенный хитскан.")
    addSlider(pr, "AimPredictGravity", "Падение пули (Drop Comp)", { "Aimbot", "PredictGravity" }, 0.00, 2.00, 2,
        "Поднимает точку наведения на дальних выстрелах при заданной скорости пули (компенсация гравитации).")
    addToggle(pr, "AimPredictResolver", "Резолвер (Anti-Desync)", { "Aimbot", "PredictResolver" },
        "Сглаживает дёрганную скорость и защищает от фейк-скорости / анти-аима по реальному смещению позиции.")
    addToggle(pr, "AimShowPredict", "Показывать точку предикта", { "Aimbot", "ShowPredictDot" },
        "Рисует голубую точку упреждения и линию от тела цели туда, куда реально пойдёт выстрел.")

    CUR_GROUP = "Плавность и Джиттер"
    local sm = Tabs.Aimbot:AddRightGroupbox("Плавность и Джиттер")
    addSlider(sm, "AimSmooth", "Плавность (Smoothness)", { "Aimbot", "Smoothness" }, 0.01, 0.95, 2,
        "Чем выше значение, тем мягче и медленнее камера доводится до цели.")
    addSlider(sm, "AimMaxSpeed", "Макс. скорость", { "Aimbot", "MaxSpeed" }, 0.10, 2.00, 2,
        "Множитель максимальной угловой скорости доводки.")
    addSlider(sm, "AimJitterX", "Джиттер X (°)", { "Aimbot", "JitterX" }, 0.00, 10.00, 2,
        "Горизонтальное микро-дрожание руки для имитации живого игрока.")
    addSlider(sm, "AimJitterY", "Джиттер Y (°)", { "Aimbot", "JitterY" }, 0.00, 10.00, 2,
        "Вертикальное микро-дрожание руки при наведении.")
    addSlider(sm, "AimJitterFreq", "Частота джиттера (Hz)", { "Aimbot", "JitterFreq" }, 0, 60, 0,
        "Частота колебаний джиттера в герцах.")

    CUR_GROUP = "Гуманизация (Humanization)"
    local hm = Tabs.Aimbot:AddRightGroupbox("Гуманизация (Humanization)")
    addSlider(hm, "AimCurveDrift", "Дрейф дуги (°)", { "Aimbot", "CurveDrift" }, 0.00, 5.00, 2,
        "Плавное дугообразное отклонение траектории наведения.")
    addSlider(hm, "AimDelayMs", "Задержка реакции (мс)", { "Aimbot", "DelayMs" }, 0, 300, 0,
        "Человеческая пауза в миллисекундах перед началом наведения на новую цель.")
    addSlider(hm, "AimMicroPause", "Микро-паузы (0-1)", { "Aimbot", "MicroPause" }, 0.00, 1.00, 2,
        "Вероятность короткой естественной остановки движения руки (30-120 мс).")
    addSlider(hm, "AimDeadzone", "Мёртвая зона (°)", { "Aimbot", "Deadzone" }, 0.00, 10.00, 2,
        "Угол в градусах, внутри которого камера не подёргивается у самого центра цели.")
    addSlider(hm, "AimOvershoot", "Перелёт (Overshoot)", { "Aimbot", "Overshoot" }, 0.00, 0.50, 2,
        "Редкое лёгкое проскакивание прицела перед корректировкой.")

    CUR_GROUP = "Симуляция ошибок"
    local er = Tabs.Aimbot:AddRightGroupbox("Симуляция ошибок")
    addSlider(er, "AimErrChance", "Шанс промаха (0-1)", { "Aimbot", "ErrorChance" }, 0.00, 1.00, 2,
        "Вероятность случайного отклонения прицела в сторону.")
    addSlider(er, "AimErrMag", "Сила ошибки (°)", { "Aimbot", "ErrorMagnitude" }, 0.0, 20.0, 1,
        "Максимальный угол случайной ошибки в градусах.")
    addToggle(er, "AimLagSpike", "Симуляция лага", { "Aimbot", "LagSpike" },
        "Имитирует редкие микро-подвисания аимбота для максимально естественного поведения.")
    withDep(er, "AimLagSpike", true, function(d)
        addSlider(d, "AimLagDur", "Длительность лага (сек)", { "Aimbot", "LagDuration" }, 0.05, 1.00, 2,
            "Длительность паузы наведения при срабатывании лага.")
    end)
end

do
    CUR_TAB, CUR_GROUP = "ВХ (ESP)", "Основные настройки"
    local g = Tabs.ESP:AddLeftGroupbox("Основные настройки")
    addToggle(g, "EspOn", "Включить ВХ", { "ESP", "Enabled" },
        "Главный переключатель подсветки игроков. Горячая клавиша настраивается в «Настройки UI → Горячие клавиши» (по умолчанию F1).")
    addToggle(g, "EspUnlimDist", "Без лимита дистанции", { "ESP", "UnlimitedDistance" },
        "Убирает ограничение дальности прорисовки ВХ (учтите: на картах со StreamingEnabled сам сервер выгружает далёких игроков).")
    withDep(g, "EspUnlimDist", false, function(d)
        addSlider(d, "MaxDist", "Макс. дистанция", { "ESP", "MaxDistance" }, 50, 50000, 0,
            "Максимальное расстояние (в стадах), на котором отображаются игроки.",
            function(v)
                if cfg().ESP.MinDistance >= v then
                    cfg().ESP.MinDistance = math.max(0, v - 10)
                    safeSet("MinDist", cfg().ESP.MinDistance)
                end
                applyESPSync()
            end)
    end)
    addSlider(g, "MinDist", "Мин. дистанция", { "ESP", "MinDistance" }, 0, 2000, 0,
        "Минимальное расстояние: игроки ближе этого порога не рисуются, чтобы не загромождать экран.",
        function(v)
            if v >= cfg().ESP.MaxDistance then
                cfg().ESP.MaxDistance = math.min(50000, v + 50)
                safeSet("MaxDist", cfg().ESP.MaxDistance)
                applyESPSync()
            end
        end)
    addDropdown(g, "BoxType", "Тип рамки", { "ESP", "BoxType" }, { "2D", "Corner", "3D Corner", "3D" },
        "Форма рамки вокруг игрока: 2D — прямоугольник, Corner — 2D-уголки, 3D Corner — объёмные 3D-уголки, 3D — полный куб. Клавиша переключения: F2.")
    addDropdown(g, "BoxFit", "Подгонка рамки", { "ESP", "BoxFit" }, { "Fixed", "Dynamic" },
        "Fixed — быстрая рамка по фиксированным габаритам, Dynamic — точный обхват всех частей тела в каждом кадре.")
    addSlider(g, "BoxThick", "Толщина рамки", { "ESP", "BoxThickness" }, 1, 6, 0,
        "Толщина линий рамки в пикселях.")
    addToggle(g, "TeamHide", "Скрывать союзников", { "ESP", "HideTeammates" },
        "Скрывает игроков вашей команды с ВХ (работает только в играх, где есть команды).",
        applyESPSync)
    withDep(g, "TeamHide", true, function(d)
        addToggle(d, "SyncESP", "Синхр. с Угрозами", { "ESP", "SyncWithESP" },
            "Автоматически применяет настройку «Скрывать союзников» к звуку приближения, тревоге взгляда и кольцам шагов.",
            applyESPSync)
    end)
    addToggle(g, "VisCheck", "Проверка видимости", { "ESP", "VisibleCheck" },
        "Проверяет лучами, находится ли игрок в прямой видимости (цвет Visible) или за стеной (цвет Occluded).")
    withDep(g, "VisCheck", true, function(d)
        addToggle(d, "SmartVis", "Сквозь стекло / листву", { "ESP", "SmartVisCheck" },
            "Пробивает полупрозрачные и неколлизионные препятствия (стёкла, листву, невидимые барьеры) при проверке видимости.")
    end)
    addToggle(g, "Prio", "Опасная цель (Priority)", { "ESP", "PriorityTarget" },
        "Отдельно подсвечивает цветом Priority самого опасного врага по дистанции, направлению взгляда и урону.")
    withDep(g, "Prio", true, function(d)
        addToggle(d, "PrioMark", "3D-маркер под целью", { "ESP", "PriorityMarker" },
            "Рисует вращающийся тактический 3D-ромб под ногами самой опасной цели, чтобы она мгновенно выделялась в толпе.")
        addToggle(d, "ThreatTxt", "Показывать % угрозы", { "ESP", "ShowThreatScore" },
            "Отображает расчётный процент угрозы рядом с целью (учитывает близость, взгляд в вашу сторону и активность).")
    end)
    addToggle(g, "AdaptiveLOD", "Адаптивный LOD (вдали)", { "ESP", "AdaptiveLOD" },
        "На большой дистанции автоматически упрощает детализацию ВХ (отключает лишние линии/текст) для экономии FPS.")
    addToggle(g, "SmoothCF", "Плавная позиция", { "ESP", "SmoothCF" },
        "Использует сглаженные координаты рендера, чтобы рамка и скелет меньше дрожали при движении цели.")
    addToggle(g, "DistFade", "Затухание дистанции", { "ESP", "DistanceFade" },
        "Плавно снижает прозрачность элементов ВХ по мере удаления игрока к максимальной дистанции.")

    CUR_GROUP = "Рамка и маркеры"
    local st = Tabs.ESP:AddLeftGroupbox("Рамка и маркеры")
    addToggle(st, "BoxOutline", "Обводка рамки", { "ESP", "Outline" },
        "Добавляет чёрную обводку вокруг рамки — сильно повышает читаемость на светлом фоне.")
    addToggle(st, "BoxGlow", "Неоновое свечение", { "ESP", "BoxGlow" },
        "Добавляет мягкое световое свечение вокруг рамки, скелета, трейсеров и линии взгляда.")
    addToggle(st, "BoxFill", "Заливка рамки", { "ESP", "BoxFill" },
        "Рисует объёмную стеклянную градиент-заливку с верхней полосой внутри рамки игрока.")
    withDep(st, "BoxFill", true, function(d)
        addSlider(d, "FillOp", "Плотность заливки", { "ESP", "FillOpacity" }, 0.05, 0.8, 2,
            "Насыщенность полупрозрачной заливки внутри рамки.")
    end)
    addToggle(st, "HpBar", "Полоса здоровья", { "ESP", "HealthBar" },
        "Рисует вертикальную полоску HP с рамкой и бликом слева от рамки (цвет плавно меняется от зелёного к красному).")
    withDep(st, "HpBar", true, function(d)
        addToggle(d, "HpTrail", "Шлейф урона (HP)", { "ESP", "HealthTrail" },
            "После получения врагом урона на полосе здоровья остаётся плавно исчезающий коралловый след.")
    end)
    addToggle(st, "HeadDot", "Точка на голове", { "ESP", "HeadDot" },
        "Рисует кружок на голове цели для точного наведения.")
    withDep(st, "HeadDot", true, function(d)
        addToggle(d, "HeadDotFill", "Заливка точки головы", { "ESP", "HeadDotFilled" },
            "Делает кружок на голове сплошным вместо пустого контура.")
    end)
    addToggle(st, "LookLine", "Линия взгляда", { "ESP", "LookLine" },
        "Показывает вектор, куда именно смотрит голова игрока в данный момент.")
    withDep(st, "LookLine", true, function(d)
        addToggle(d, "LookRay", "Упирать в стены", { "ESP", "LookRaycast" },
            "Обрезает линию взгляда о ближайшее препятствие, чтобы видеть точку, на которую смотрит враг.")
        addSlider(d, "LookLen", "Длина взгляда", { "ESP", "LookLength" }, 2, 20, 0,
            "Максимальная длина луча взгляда в стадах.")
    end)
    addToggle(st, "Rainbow", "Радужный режим", { "ESP", "Rainbow" },
        "Плавный перелив цветов ВХ по спектру радуги.")
    addToggle(st, "TeamColors", "Цвета команд игры", { "ESP", "TeamColors" },
        "Окрашивает ВХ в цвет команды игрока (TeamColor), заданный самим режимом.")

    CUR_GROUP = "Текст и урон"
    local inf = Tabs.ESP:AddLeftGroupbox("Текст и урон")
    addToggle(inf, "ShowName", "Имена игроков", { "ESP", "ShowName" },
        "Показывать никнейм над рамкой игрока.")
    addToggle(inf, "NamePlate", "Плашка под ником", { "ESP", "NamePlate" },
        "Рисует тёмную полупрозрачную подложку с цветной акцент-полосой под ником и бейдж под оружием.")
    withDep(inf, "ShowName", true, function(d)
        addSlider(d, "NameYOff", "Сдвиг имени Y", { "ESP", "NameYOffset" }, -50, 50, 0,
            "Поднимает или опускает никнейм относительно верхнего края рамки.")
    end)
    addToggle(inf, "ShowHP", "Текст здоровья", { "ESP", "ShowHealth" },
        "Показывать числовое значение HP рядом с игроком.")
    withDep(inf, "ShowHP", true, function(d)
        addDropdown(d, "HpFormat", "Формат здоровья", { "ESP", "HealthFormat" }, { "HP", "Fraction", "Percent", "Both" },
            "Вид отображения: HP (число), Fraction (текущее/макс), Percent (%), Both (число и %).")
    end)
    addToggle(inf, "ShowDist", "Дистанция", { "ESP", "ShowDistance" },
        "Показывать расстояние до игрока в стадах.")
    addToggle(inf, "ShowTool", "Предмет в руках", { "ESP", "ShowTool" },
        "Показывать название оружия или инструмента, который сейчас держит игрок.")
    addToggle(inf, "DmgPopups", "Всплывающий урон", { "ESP", "DamageNumbers" },
        "При потере HP врагом над ним всплывают цифры полученного урона (крупный урон >= 35 выделяется золотым критом).")
    addSlider(inf, "TextSize", "Размер текста", { "ESP", "TextSize" }, 10, 20, 0,
        "Размер шрифта всех подписей ВХ в пикселях.")
    addDropdown(inf, "FontName", "Шрифт ВХ", { "ESP", "FontName" }, { "UI", "System", "Plex", "Monospace" },
        "Стиль шрифта Drawing для подписей. На части экзекьюторов чётче всего читается Plex или UI.")
    addToggle(inf, "TextOutline", "Обводка текста", { "ESP", "TextOutline" },
        "Добавляет тёмный контур вокруг букв, чтобы текст не сливался с фоном.")
    addToggle(inf, "HideTags", "Скрыть родные ники", { "ESP", "HideDefaultTags" },
        "Скрывает встроенные в игру таблички ников (Humanoid DisplayDistance), чтобы они не накладывались на ВХ.")

    CUR_GROUP = "Скелет и трейсеры"
    local ln = Tabs.ESP:AddRightGroupbox("Скелет и трейсеры")
    addToggle(ln, "ShowSk", "Скелет", { "ESP", "Skeleton" },
        "Рисует кости персонажа (R6 и R15). Горячая клавиша настраивается в «Настройки UI» (по умолчанию F3).")
    withDep(ln, "ShowSk", true, function(d)
        addToggle(d, "SkOutline", "Обводка скелета", { "ESP", "SkeletonOutline" },
            "Чёрный контур вокруг линий скелета для контраста (немного нагружает Drawing).")
        addToggle(d, "SkJoints", "Суставы скелета", { "ESP", "SkeletonJoints" },
            "Добавляет светящиеся точки на суставах и голове скелета.")
        addSlider(d, "SkThick", "Толщина скелета", { "ESP", "SkeletonThickness" }, 1, 5, 0,
            "Толщина линий костей в пикселях.")
    end)
    addToggle(ln, "ShowTr", "Трейсеры к целям", { "ESP", "ShowTracer" },
        "Рисует прямые линии от выбранной точки экрана к игрокам.")
    withDep(ln, "ShowTr", true, function(d)
        addDropdown(d, "TrOrigin", "Начало трейсеров", { "ESP", "TracerOrigin" }, { "Bottom", "Center", "Top", "Mouse" },
            "Откуда тянутся линии: Bottom — низ экрана, Center — центр, Top — верх, Mouse — от курсора.")
        addSlider(d, "TrThick", "Толщина линий", { "ESP", "TracerThickness" }, 1, 4, 0,
            "Толщина линий трейсеров в пикселях.")
        addToggle(d, "TrOutline", "Обводка трейсеров", { "ESP", "TracerOutline" },
            "Добавляет чёрный контур линиям трейсеров.")
        addToggle(d, "TrFade", "Затухание линий", { "ESP", "TracerFade" },
            "Делает линии к далёким игрокам более прозрачными.")
    end)
    addToggle(ln, "Arrows", "Стрелки вне экрана", { "ESP", "OffscreenArrows" },
        "Рисует треугольные стрелки по кругу от центра экрана, указывая на игроков за пределами обзора.")
    withDep(ln, "Arrows", true, function(d)
        addSlider(d, "ArrowSize", "Размер стрелок", { "ESP", "ArrowSize" }, 10, 40, 0,
            "Размер боковых индикаторных стрелок в пикселях.")
    end)

    CUR_GROUP = "Чамсы врагов"
    local ch = Tabs.ESP:AddRightGroupbox("Чамсы врагов")
    addToggle(ch, "Chams", "Чамсы врагов", { "ESP", "Chams" },
        "Подсвечивает 3D-модель игроков через стены (Roblox Highlight). Лимит бюджета — до 28 ближайших игроков.",
        resyncChams)
    withDep(ch, "Chams", true, function(d)
        addSlider(d, "ChamsTr", "Прозр. заливки", { "ESP", "ChamsTransparency" }, 0, 1, 2,
            "Прозрачность заливки силуэта: 0 — плотный, 1 — прозрачный (поставь 1 при контуре 0 для режима только обводки).",
            function(x)
                for _, pd in pairs(playersData) do
                    if pd.highlight and pd.highlight.FillTransparency ~= x then
                        pd.highlight.FillTransparency = x
                    end
                end
            end)
        addSlider(d, "ChamsOutTr", "Прозр. контура", { "ESP", "ChamsOutlineTransparency" }, 0, 1, 2,
            "Прозрачность обводки Highlight: 0 — чёткий контур, 1 — убрать контур.",
            function(x)
                for _, pd in pairs(playersData) do
                    if pd.highlight and pd.highlight.OutlineTransparency ~= x then
                        pd.highlight.OutlineTransparency = x
                    end
                end
            end)
        addColorPicker(d, "ChamsVis", "Чамсы (видимый)", { "ESP", "Colors", "ChamsVis" })
        addColorPicker(d, "ChamsOcc", "Чамсы (за стеной)", { "ESP", "Colors", "ChamsOcc" })
    end)

    CUR_GROUP = "Цвета ВХ"
    local gc = Tabs.ESP:AddRightGroupbox("Цвета ВХ")
    addColorPicker(gc, "ColEnemy", "Враг", { "ESP", "Colors", "Enemy" })
    addColorPicker(gc, "ColAlly", "Союзник", { "ESP", "Colors", "Ally" })
    addColorPicker(gc, "ColPrio", "Опасная цель", { "ESP", "Colors", "Priority" })
    addColorPicker(gc, "ColVis", "Видимый", { "ESP", "Colors", "Visible" })
    addColorPicker(gc, "ColOcc", "За стеной", { "ESP", "Colors", "Occluded" })
    addColorPicker(gc, "ColDamage", "Цифры урона", { "ESP", "Colors", "Damage" })
    addColorPicker(gc, "ColSkel", "Скелет", { "ESP", "Colors", "Skeleton" })
    addColorPicker(gc, "ColTracer", "Трейсер", { "ESP", "Colors", "Tracer" })
    addColorPicker(gc, "ColArrow", "Стрелка", { "ESP", "Colors", "Arrow" })
    addColorPicker(gc, "ColLook", "Линия взгляда", { "ESP", "Colors", "Look" })
    addColorPicker(gc, "ColLookAlert", "Смотрит на вас", { "ESP", "Colors", "LookAlert" })

    CUR_GROUP = "Производительность"
    local pf = Tabs.ESP:AddRightGroupbox("Производительность")
    local optBtnTip = "Моментально отключает скелет, чамсы, трейсеры, свечение, плашки, проверку видимости, заливку и переключает рамку на лёгкий 2D-режим."
    pf:AddButton({
        Text = "Оптимизация: лёгкий режим",
        Tooltip = optBtnTip,
        Func = function()
            local e = cfg().ESP
            e.Skeleton, e.ShowTracer, e.Chams = false, false, false
            e.VisibleCheck, e.BoxType = false, "2D"
            e.BoxFill, e.BoxGlow, e.NamePlate, e.HeadDot, e.LookLine, e.Outline = false, false, false, false, false, false
            e.DamageNumbers, e.HealthTrail, e.SkeletonOutline, e.SkeletonJoints = false, false, false, false
            e.BoxFit = "Fixed"
            syncUI()
            resyncChams()
        end,
    })
    regSearch("Оптимизация: лёгкий режим", optBtnTip)
end

do
    CUR_TAB, CUR_GROUP = "Персонаж FX", "Чамсы на себя"
    local self = Tabs.SelfFX:AddLeftGroupbox("Жидкое стекло (Self Chams)")
    addToggle(self, "SelfChamsOn", "Жидкое стекло (на себя)", { "SelfChams", "Enabled" },
        "Делает вашего персонажа полупрозрачным жидким стеклом (Liquid Glass) с переливом, бликами и неоновым контуром.",
        function(v)
            if not v then Fx.destroySelfChams() end
        end)
    withDep(self, "SelfChamsOn", true, function(d)
        addDropdown(d, "SelfChamsStyle", "Пресет стекла", { "SelfChams", "Style" },
            { "Liquid Glass", "Frost", "Aurora", "Holographic", "Cyber", "Rainbow", "Sakura", "Flame", "Void", "Matrix", "Sunset", "Gold", "Obsidian", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Готовые пресеты жидкого стекла: Liquid Glass, Frost, Aurora, Cyber, Sakura, Flame, Void, Super Saiyan, Gojo Infinity, Domain, Ultra Instinct или свой цвет (Custom).")
        addSlider(d, "SelfChamsFillTr", "Прозр. стекла", { "SelfChams", "FillTransparency" }, 0.05, 0.95, 2,
            "Прозрачность стеклянного тела персонажа (0.05 — плотное тонированное стекло, 0.95 — почти прозрачное).")
        addSlider(d, "SelfChamsOutlineTr", "Прозр. контура", { "SelfChams", "OutlineTransparency" }, 0, 1, 2,
            "Яркость светящейся окантовки по краям модели (меньше — ярче контур).")
        addSlider(d, "SelfChamsRefl", "Блик стекла", { "SelfChams", "Reflectance" }, 0, 1, 2,
            "Сила зеркального блика и отражений на стеклянной поверхности.")
        addSlider(d, "SelfChamsSpeed", "Скорость перелива", { "SelfChams", "AnimationSpeed" }, 0, 3, 1,
            "Скорость перелива цвета и мерцания блика (0 — статичное стекло).")
        addToggle(d, "SelfChamsTools", "Стекло на оружие", { "SelfChams", "IncludeTools" },
            "Накладывает эффект жидкого стекла также на предмет, который вы держите в руках.")
        addToggle(d, "SelfChamsVM", "Руки от 1-го лица", { "SelfChams", "IncludeViewmodel" },
            "Применяет жидкое стекло к Viewmodel-рукам и оружию в шутерах от первого лица.")
        addColorPicker(d, "SelfChamsFillColor", "Цвет стекла", { "SelfChams", "FillColor" })
        addColorPicker(d, "SelfChamsOutlineColor", "Цвет контура", { "SelfChams", "OutlineColor" })
    end)

    CUR_GROUP = "Шлейф Sandevistan"
    local snd = Tabs.SelfFX:AddLeftGroupbox("Шлейф Sandevistan")
    addToggle(snd, "AfterimageOn", "Включить Sandevistan", { "Afterimage", "Enabled" },
        "Оставляет за вашим персонажем светящиеся силуэты при движении или рывках. Можно комбинировать с лентами.")
    withDep(snd, "AfterimageOn", true, function(d)
        addDropdown(d, "AfterimageTrig", "Условие срабатывания", { "Afterimage", "TriggerMode" }, { "Moving", "Dash/Air", "Always" },
            "Moving — при ходьбе/беге выше мин. скорости; Dash/Air — только в прыжке, падении или быстром рывке; Always — постоянно.")
        addDropdown(d, "AfterimageStyle", "Стиль силуэтов", { "Afterimage", "Style" }, { "Sandevistan", "Phantom", "Inferno", "Void", "Cyber", "Rainbow", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Цветовая палитра клонов: Sandevistan, Phantom, Inferno, Super Saiyan, Gojo Infinity, Domain, Ultra Instinct и др.")
        addDropdown(d, "AfterimageFade", "Исчезновение", { "Afterimage", "FadeMode" }, { "Static", "Ascend", "Expand", "Implode", "Glitch", "Spiral", "Shunpo" },
            "Static — на месте; Ascend — всплытие; Expand/Implode — разлёт/сжатие; Glitch — сбой; Spiral — вихрь; Shunpo — аниме-блинк.")
        addDropdown(d, "AfterimageMat", "Материал силуэта", { "Afterimage", "Material" }, { "Neon", "ForceField", "Glass", "Wireframe", "SmoothPlastic" },
            "Neon — яркое свечение; ForceField — энерго-сетка; Glass — ледяной силуэт; Wireframe — неоновый каркас линий; SmoothPlastic — матовый.")
        addToggle(d, "AfterimageArc", "Векторная нить", { "Afterimage", "ConnectArc" },
            "Рисует светящуюся неоновую линию, соединяющую все активные копии эха от самой старой к вашему персонажу.")
        addToggle(d, "AfterimageSolid", "Сплошное свечение", { "Afterimage", "SolidGlow" },
            "Скрывает текстуры одежды и наклейки на копиях, делая силуэт чистым монолитным.")
        addSlider(d, "AfterimageInterval", "Интервал эха", { "Afterimage", "Interval" }, 0.03, 0.4, 2,
            "Как часто появляется новый силуэт (меньше значение — плотнее шлейф).")
        addSlider(d, "AfterimageLife", "Время жизни", { "Afterimage", "Lifetime" }, 0.15, 1.5, 2,
            "Сколько секунд каждый след остаётся видимым перед растворением.")
        addSlider(d, "AfterimageTransparency", "Прозрачность эха", { "Afterimage", "Transparency" }, 0.1, 0.9, 2,
            "Прозрачность свежего силуэта сразу в момент появления.")
        addSlider(d, "AfterimageMinSpeed", "Мин. скорость", { "Afterimage", "MinSpeed" }, 0, 30, 0,
            "Минимальная скорость персонажа (для режима Moving), при которой начинает тянуться шлейф.")
        addSlider(d, "AfterimageMax", "Макс. копий", { "Afterimage", "MaxCopies" }, 4, 24, 0,
            "Ограничение числа активных силуэтов в мире ради стабильного FPS.")
        addToggle(d, "AfterimageAcc", "Копировать аксессуары", { "Afterimage", "IncludeAccessories" },
            "Включает шапки, крылья и другие аксессуары в состав оставляемых силуэтов.")
        addColorPicker(d, "AfterimageColor", "Свой цвет", { "Afterimage", "Color" })
    end)

    CUR_GROUP = "Энергетические ленты"
    local tr = Tabs.SelfFX:AddLeftGroupbox("Энергетические ленты")
    addToggle(tr, "TrailOn", "Включить ленты", { "ParticleTrail", "Enabled" },
        "Рисует светящиеся ленты (Trail) и шлейфы с разными узорами вокруг тела, за головой, спиной или конечностями.")
    withDep(tr, "TrailOn", true, function(d)
        addDropdown(d, "TrailMode", "Форма лент", { "ParticleTrail", "Mode" }, { "Orbit", "Helix", "Void Slash", "Spiral Halo", "Kagune", "Bankai", "Nine-Tails", "Angel Wings", "Hands", "Feet", "Wings", "Full" },
            "Orbit/Helix/Void Slash/Spiral Halo; аниме-режимы: Kagune (щупальца), Bankai (режущие дуги), Nine-Tails (9 хвостов), Angel Wings.")
        addDropdown(d, "TrailPattern", "Узор ленты", { "ParticleTrail", "Pattern" }, { "Smooth", "Pulse", "Starlight", "Blade", "Neon Core", "Chakra", "Slash Arc" },
            "Smooth, Pulse, Starlight, Blade, Neon Core, а также аниме-узоры: Chakra (волна чакры) и Slash Arc (лезвие катаны).")
        addDropdown(d, "TrailStyle", "Цветовой стиль", { "ParticleTrail", "Style" }, { "Holographic", "Aurora", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Цветовая палитра свечения шлейфа и искр.")
        addSlider(d, "TrailLife", "Длина шлейфа", { "ParticleTrail", "Lifetime" }, 0.1, 1.5, 2,
            "Как долго лента держится в воздухе за персонажем (в секундах).")
        addSlider(d, "TrailWidth", "Ширина ленты", { "ParticleTrail", "Width" }, 0.05, 0.6, 2,
            "Толщина светящейся полосы в стадах.")
        addSlider(d, "TrailSpeed", "Скорость лент", { "ParticleTrail", "Speed" }, 0.3, 2.5, 2,
            "Управляет скоростью движения орбит и анимации цвета лент.")
        addToggle(d, "TrailSparks", "Искры вдоль лент", { "ParticleTrail", "Sparks" },
            "Добавляет светящиеся микро-искры ParticleEmitter, осыпающиеся прямо с траектории движения лент.")
        addColorPicker(d, "TrailColor", "Свой цвет лент", { "ParticleTrail", "Color" })
    end)

    do
        CUR_GROUP = "Аниме крылья и хвосты"
        local awg = Tabs.SelfFX:AddLeftGroupbox("Аниме крылья и хвосты")
        addToggle(awg, "AwOn", "Включить крылья / хвосты", { "AnimeWings", "Enabled" },
            "Добавляет за спину анимированные неоновые крылья, кагуне из Tokyo Ghoul, 9 плавных хвостов кицунэ или крылья кибер-меха.")
        withDep(awg, "AwOn", true, function(d)
            addDropdown(d, "AwShape", "Форма за спиной", { "AnimeWings", "Shape" }, { "Seraph", "Demon", "Kagune", "Nine Tails", "Cyber Mecha" },
                "Seraph — 6 крыльев серафима; Demon — крылья демона; Kagune — 4 кагуне; Nine Tails — 9 хвостов кицунэ; Cyber Mecha — клинки.")
            addDropdown(d, "AwStyle", "Цветовой стиль", { "AnimeWings", "Style" }, { "Gojo Infinity", "Super Saiyan", "Domain", "Ultra Instinct", "Aurora", "Holographic", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Custom" },
                "Аниме и градиентные палитры свечения крыльев и хвостов.")
            addSlider(d, "AwSize", "Размер", { "AnimeWings", "Size" }, 0.5, 2.2, 2,
                "Масштаб крыльев, кагуне или хвостов за спиной.")
            addSlider(d, "AwSpeed", "Скорость взмахов", { "AnimeWings", "FlapSpeed" }, 0.2, 4.0, 1,
                "Скорость анимации взмахов крыльев и колыхания хвостов.")
            addSlider(d, "AwTransp", "Прозрачность", { "AnimeWings", "Transparency" }, 0.02, 0.9, 2,
                "Прозрачность неоновых сегментов (меньше — ярче и плотнее).")
            addToggle(d, "AwHideFP", "Скрывать в 1-м лице", { "AnimeWings", "HideFirstPerson" },
                "Автоматически прячет крылья и хвосты, когда камера вплотную к персонажу.")
            addColorPicker(d, "AwColor", "Свой цвет", { "AnimeWings", "Color" })
        end)
    end

    CUR_GROUP = "Камера от 3-го лица"
    local tp = Tabs.SelfFX:AddRightGroupbox("Камера от 3-го лица")
    addToggle(tp, "TpOn", "Включить 3-е лицо", { "ThirdPerson", "Enabled" },
        "Отдаляет камеру за спину персонажа даже в играх от 1-го лица. Горячая клавиша настраивается в «Настройки UI» (по умолчанию F5).")
    withDep(tp, "TpOn", true, function(d)
        addSlider(d, "TpDist", "Дистанция", { "ThirdPerson", "Distance" }, 2, 26, 0,
            "На сколько стадов камера отодвигается от персонажа.")
        addToggle(d, "TpScroll", "Зум колесом", { "ThirdPerson", "ScrollZoom" },
            "Позволяет приближать и отдалять камеру от 3-го лица колесом мыши прямо в игре.")
        addSlider(d, "TpOffX", "Сдвиг вбок (X)", { "ThirdPerson", "OffsetX" }, -4, 4, 1,
            "Сдвиг камеры влево/вправо для удобного обзора из-за плеча.")
        addSlider(d, "TpOffY", "Сдвиг вверх (Y)", { "ThirdPerson", "OffsetY" }, -3, 3, 1,
            "Поднимает или опускает точку обзора камеры.")
        addToggle(d, "TpBody", "Показывать тело", { "ThirdPerson", "ShowBody" },
            "Снимает невидимость (LocalTransparencyModifier) с вашего тела в шутерах, где игра прячет скин от 1-го лица.")
        addToggle(d, "TpForce", "Форс-камера игры", { "ThirdPerson", "ForceCamera" },
            "Включите, если сама игра жёстко фиксирует камеру на голове персонажа и обычное отдаление не срабатывает.")
    end)

    CUR_GROUP = "Шляпа / Нимб"
    local hat = Tabs.SelfFX:AddRightGroupbox("Шляпа / Нимб / Корона")
    addToggle(hat, "HatOn", "Включить шляпу / нимб", { "ChinaHat", "Enabled" },
        "Рисует объёмный конус, нимб, корону, кристалл, CyberRing, а также аниме-украшения: ушки кицунэ, крылатый нимб, рога демона и колесо богов (Oni Crown).")
    withDep(hat, "HatOn", true, function(d)
        addDropdown(d, "HatShape", "Форма", { "ChinaHat", "Shape" }, { "Cone", "Halo", "Crown", "Crystal", "CyberRing", "Kitsune Ears", "Angel Halo", "Demon Horns", "Oni Crown" },
            "Cone, Halo, Crown, Crystal, CyberRing + аниме: Kitsune Ears (ушки лисы), Angel Halo (нимб с крыльями), Demon Horns (рога), Oni Crown (божественный круг).")
        addDropdown(d, "HatStyle", "Цветовой стиль", { "ChinaHat", "Style" }, { "Holographic", "Aurora", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Выбор градиента, аниме-палитры или своего цвета для головного украшения.")
        addSlider(d, "HatSize", "Радиус", { "ChinaHat", "Size" }, 1, 3.2, 2,
            "Ширина украшения в стадах.")
        addSlider(d, "HatHeight", "Высота формы", { "ChinaHat", "Height" }, 0.3, 1.4, 2,
            "Высота вершины конуса, ушек, рогов или шипов короны.")
        addSlider(d, "HatOpacity", "Непрозрачность", { "ChinaHat", "Opacity" }, 0.1, 0.9, 2,
            "Плотность цвета заливки и линий.")
        addToggle(d, "HatHideFP", "Скрывать в 1-м лице", { "ChinaHat", "HideFirstPerson" },
            "Автоматически прячет объект, когда камера приближена вплотную к голове, чтобы не мешать обзору.")
        addColorPicker(d, "HatColor", "Свой цвет", { "ChinaHat", "Color" })
    end)

    CUR_GROUP = "Аура персонажа"
    local au = Tabs.SelfFX:AddRightGroupbox("Аура персонажа")
    addToggle(au, "AuraOn", "Включить ауру", { "PlayerAura", "Enabled" },
        "Создаёт объёмную энергетическую ауру вокруг персонажа, включая аниме-ауры Ki Burst, Magic Circle, Sakura Storm и Domain Sphere.")
    withDep(au, "AuraOn", true, function(d)
        addDropdown(d, "AuraShape", "Форма ауры", { "PlayerAura", "Shape" }, { "Orbitals", "Helix", "Crown", "Ground", "Sigil", "Galaxy", "Vortex", "Atom", "Ki Burst", "Magic Circle", "Sakura Storm", "Domain Sphere" },
            "Orbitals/Helix/Crown/Ground/Sigil/Galaxy/Vortex/Atom + аниме: Ki Burst (всплеск Ки), Magic Circle (печать), Sakura Storm (вихрь сакуры), Domain Sphere.")
        addDropdown(d, "AuraStyle", "Стиль ауры", { "PlayerAura", "Style" }, { "Aurora", "Holographic", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Цветовая схема свечения и частиц ауры.")
        addSlider(d, "AuraSize", "Размер ауры", { "PlayerAura", "Size" }, 1.8, 8, 1,
            "Радиус объёмной ауры вокруг персонажа.")
        addSlider(d, "AuraTransparency", "Прозрачность", { "PlayerAura", "Transparency" }, 0.1, 0.95, 2,
            "Насколько мягко и полупрозрачно выглядят линии ауры.")
        addToggle(d, "AuraParticles", "Частицы вокруг", { "PlayerAura", "Particles" },
            "Добавляет искры, поднимающиеся вокруг всего силуэта персонажа.")
        addToggle(d, "AuraLight", "Свет вокруг (Glow)", { "PlayerAura", "GlowLight" },
            "Добавляет мягкий клиентский свет (PointLight), подсвечивающий персонажа и землю в цвет ауры.")
        addColorPicker(d, "AuraColor", "Свой цвет ауры", { "PlayerAura", "Color" })
    end)

    CUR_GROUP = "Орбитальные спутники"
    local sat = Tabs.SelfFX:AddRightGroupbox("Орбитальные спутники")
    addToggle(sat, "SatOn", "Включить спутников", { "Satellites", "Enabled" },
        "Запускает вокруг персонажа 3D-спутников: звёзды, сакуру, лотос, а также аниме-предметы (кунаи, сюрикены, духи огня, катаны, карты мага) со шлейфами.")
    withDep(sat, "SatOn", true, function(d)
        addDropdown(d, "SatShape", "Узор спутников", { "Satellites", "Shape" }, { "Star", "Sakura", "Lotus", "Clover", "Crescent", "Snowflake", "Butterfly", "Planet", "Kunai", "Shuriken", "Spirit Flame", "Katana", "Magic Card" },
            "Star/Sakura/Lotus/Clover/Crescent/Snowflake/Butterfly/Planet + аниме: Kunai (кунай), Shuriken (сюрикен), Spirit Flame (огонёк духа), Katana, Magic Card.")
        addDropdown(d, "SatStyle", "Цветовой стиль", { "Satellites", "Style" }, { "Aurora", "Holographic", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Цветовая палитра орбитальных спутников.")
        addSlider(d, "SatCount", "Количество", { "Satellites", "Count" }, 1, 6, 0,
            "Сколько объектов одновременно вращается на орбите.")
        addSlider(d, "SatRadius", "Радиус орбиты", { "Satellites", "Radius" }, 1.5, 7, 1,
            "Дистанция орбиты от тела персонажа в стадах.")
        addSlider(d, "SatHeight", "Высота орбиты", { "Satellites", "Height" }, -2, 4, 1,
            "Поднимает или опускает плоскость орбит относительно центра персонажа.")
        addSlider(d, "SatSpeed", "Скорость", { "Satellites", "Speed" }, 0.3, 4, 1,
            "Как быстро спутники облетают вокруг вас.")
        addSlider(d, "SatSize", "Размер", { "Satellites", "Size" }, 0.2, 1.2, 2,
            "Физический размер каждого спутника.")
        addToggle(d, "SatTrail", "Шлейф спутников", { "Satellites", "Trail" },
            "Добавляет за каждым орбитальным спутником плавный светящийся шлейф в цвет палитры.")
        addColorPicker(d, "SatColor", "Свой цвет", { "Satellites", "Color" })
    end)

    CUR_GROUP = "Кольца прыжка"
    local jr = Tabs.SelfFX:AddRightGroupbox("Кольца прыжка")
    addToggle(jr, "JumpRingsOn", "Волны прыжка", { "JumpRings", "Enabled" },
        "При каждом вашем прыжке и приземлении под ногами расходится светящаяся ударная волна, магическая печать, сюрикен или цветок сакуры.")
    withDep(jr, "JumpRingsOn", true, function(d)
        addDropdown(d, "JumpRingsShape", "Форма волны", { "JumpRings", "Shape" }, { "Ring", "Magic Seal", "Shuriken", "Sakura" },
            "Ring — ударное кольцо; Magic Seal — гексаграмма-печать; Shuriken — волна сюрикена; Sakura — раскрытие лепестков сакуры.")
        addDropdown(d, "JumpRingsStyle", "Стиль волн", { "JumpRings", "Style" }, { "Aurora", "Holographic", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Цветовой стиль расширяющихся волн.")
        addSlider(d, "JumpRingsRad", "Макс. радиус", { "JumpRings", "MaxRadius" }, 2, 12, 1,
            "До какого размера расширяется волна перед исчезновением.")
        addSlider(d, "JumpRingsLife", "Время жизни", { "JumpRings", "Lifetime" }, 0.2, 1.5, 2,
            "Длительность анимации расширения волны в секундах.")
        addToggle(d, "JumpRingsSparks", "Двойная волна и искры", { "JumpRings", "Sparks" },
            "Добавляет внутреннюю задержную волну и 8 вертикальных искр при отрыве/приземлении.")
        addColorPicker(d, "JumpRingsCol", "Свой цвет волн", { "JumpRings", "Color" })
    end)
end

do
    CUR_TAB, CUR_GROUP = "HUD и Прицел", "HUD и индикаторы"
    local hud = Tabs.Overlay:AddLeftGroupbox("HUD и индикаторы")
    addToggle(hud, "Watermark", "Водяной знак (FPS)", { "Overlay", "Watermark" },
        "Компактная плашка вверху экрана с версией хаба, текущим FPS, пингом и счётчиком активных Drawing-объектов.")
    addToggle(hud, "Keybinds", "Список модулей", { "Overlay", "Keybinds" },
        "Показывает аккуратную боковую панель со списком всех включённых в данный момент модулей и их биндами.")
    addToggle(hud, "TargetHUD", "Панель цели", { "Overlay", "TargetHUD" },
        "Выводит карточку ближайшего/приоритетного врага: ник, здоровье, дистанция, оружие и статус видимости.")
    withDep(hud, "TargetHUD", true, function(d)
        addDropdown(d, "TargetHUDPos", "Позиция панели", { "Overlay", "TargetHUDPos" },
            { "BottomCenter", "TopCenter", "RightCenter" },
            "Место на экране для карточки цели: снизу по центру, сверху по центру или справа.",
            function()
                if not isSyncingUI then cfg().Overlay.TargetHUDX = -1 cfg().Overlay.TargetHUDY = -1 end
            end)
    end)
    addToggle(hud, "SpeedArcOn", "Спидометр (дуга)", { "Overlay", "Speedometer" },
        "Рисует дуговой спидометр и текущую скорость вашего персонажа в стадах/сек.")
    withDep(hud, "SpeedArcOn", true, function(d)
        addSlider(d, "SpeedArcMax", "Макс. скорость", { "Overlay", "SpeedometerMax" }, 20, 150, 0,
            "Скорость, при которой дуга спидометра заполняется на 100%.")
    end)
    addToggle(hud, "SpeedLinesOn", "Линии скорости", { "Overlay", "SpeedLines" },
        "При быстром беге или падении по краям экрана вспыхивают динамические радиальные линии скорости.")
    withDep(hud, "SpeedLinesOn", true, function(d)
        addSlider(d, "SpeedLinesMin", "Мин. скорость", { "Overlay", "SpeedLinesMinSpeed" }, 8, 60, 0,
            "Порог скорости в стадах/сек, с которого появляются линии по краям экрана.")
        addSlider(d, "SpeedLinesOp", "Прозрачность", { "Overlay", "SpeedLinesOpacity" }, 0.1, 1, 2,
            "Яркость и насыщенность боковых линий скорости.")
        addToggle(d, "SpeedLinesRb", "Радужные линии", { "Overlay", "SpeedLinesRainbow" },
            "Переливает линии скорости цветами радуги.")
        addColorPicker(d, "SpeedLinesCol", "Цвет линий", { "Overlay", "SpeedLinesColor" })
    end)
    addColorPicker(hud, "Accent", "Акцентный цвет HUD", { "Overlay", "Accent" })
    addToggle(hud, "DragHUD", "Двигать HUD мышкой", { "Overlay", "DragHUD" },
        "Разрешает хватать мышкой и свободно двигать Target HUD, Мини-радар и Список модулей прямо по экрану.")
    withDep(hud, "DragHUD", true, function(d)
        d:AddButton({
            Text = "Сбросить позиции HUD",
            Tooltip = "Возвращает Target HUD, Мини-радар и Список модулей на стандартные места.",
            Func = function()
                cfg().Radar.PosX, cfg().Radar.PosY = -1, -1
                cfg().Overlay.TargetHUDX, cfg().Overlay.TargetHUDY = -1, -1
                cfg().Overlay.KeybindsX, cfg().Overlay.KeybindsY = -1, -1
                pcall(function() Library:Notify({ Title = "HUD", Description = "Позиции HUD сброшены", Time = 2 }) end)
            end,
        })
    end)

    CUR_GROUP = "Виньетка экрана"
    local vg = Tabs.Overlay:AddLeftGroupbox("Виньетка экрана")
    addToggle(vg, "VigLowHP", "Пульс при низком HP", { "Vignette", "LowHP" },
        "Края экрана начинают тревожно пульсировать, когда ваше здоровье падает ниже заданного порога.")
    withDep(vg, "VigLowHP", true, function(d)
        addSlider(d, "VigLowHPThr", "Порог HP (%)", { "Vignette", "LowHPThreshold" }, 10, 75, 0,
            "Процент здоровья, с которого включается пульсирующая виньетка.")
        addColorPicker(d, "VigLowHPCol", "Цвет низкого HP", { "Vignette", "LowHPColor" })
    end)
    addToggle(vg, "VigKill", "Вспышка убийства", { "Vignette", "KillFlash" },
        "При смерти ближайшей отслеживаемой цели по краям экрана проходит короткая цветная вспышка.")
    withDep(vg, "VigKill", true, function(d)
        addColorPicker(d, "VigKillCol", "Цвет вспышки", { "Vignette", "KillColor" })
    end)
    addSlider(vg, "VigIntensity", "Яркость виньетки", { "Vignette", "Intensity" }, 0.2, 1.5, 2,
        "Общая интенсивность затемнения/подсветки краёв экрана.")

    CUR_GROUP = "Кастомный прицел"
    local xh = Tabs.Overlay:AddRightGroupbox("Кастомный прицел")
    addToggle(xh, "XhOn", "Включить прицел", { "Crosshair", "Enabled" },
        "Рисует собственный настраиваемый прицел поверх игры в центре экрана.")
    withDep(xh, "XhOn", true, function(d)
        addDropdown(d, "XhStyle", "Стиль прицела", { "Crosshair", "Style" }, { "Classic", "T-Cross", "X-Cross", "Sniper", "Circle", "Brackets", "Chevron", "Diamond" },
            "Classic — крест; T-Cross — без верха; X-Cross — диагональный крест; Sniper — дальномер с рисками; Circle/Brackets/Chevron/Diamond.")
        addSlider(d, "XhSize", "Размер прицела", { "Crosshair", "Size" }, 2, 30, 0,
            "Размер линий прицела или радиус круга.")
        addSlider(d, "XhGap", "Зазор от центра", { "Crosshair", "Gap" }, 0, 20, 0,
            "Отступ штрихов от самой центральной точки.")
        addSlider(d, "XhThick", "Толщина линий", { "Crosshair", "Thickness" }, 1, 4, 0,
            "Толщина линий прицела в пикселях.")
        addToggle(d, "XhDot", "Точка в центре", { "Crosshair", "Dot" },
            "Добавляет маленькую точку ровно по центру прицела.")
        addToggle(d, "XhOutline", "Обводка прицела", { "Crosshair", "Outline" },
            "Чёрная подложка под прицелом, чтобы не терялся на ярком небе или снегу.")
        addToggle(d, "XhDyn", "Динамический разброс", { "Crosshair", "Dynamic" },
            "Расширяет штрихи прицела при быстром беге или прыжке.")
        addToggle(d, "XhSpin", "Вращение", { "Crosshair", "Spin" },
            "Плавно вращает прицел вокруг своей оси.")
        addToggle(d, "XhRainbow", "Радужный цвет", { "Crosshair", "Rainbow" },
            "Прицел плавно переливается цветами радуги.")
        addColorPicker(d, "XhColor", "Цвет прицела", { "Crosshair", "Color" })
    end)

    CUR_GROUP = "Хитмаркер"
    local hm = Tabs.Overlay:AddRightGroupbox("Хитмаркер")
    addToggle(hm, "HmOn", "Включить хитмаркер", { "Hitmarker", "Enabled" },
        "Рисует хитмаркер по центру экрана при потере HP у отслеживаемой цели (визуальная реакция без модификации оружия).")
    withDep(hm, "HmOn", true, function(d)
        addDropdown(d, "HmStyle", "Стиль", { "Hitmarker", "Style" }, { "Cross", "Double", "Star", "Circle", "Diamond" },
            "Cross — X-крест; Double — двойной крест; Star — 8-лучевая звезда; Circle — расширяющееся кольцо; Diamond — ромб-вспышка.")
        addSlider(d, "HmSize", "Размер", { "Hitmarker", "Size" }, 4, 20, 0,
            "Длина лучей хитмаркера в пикселях.")
        addSlider(d, "HmThick", "Толщина", { "Hitmarker", "Thickness" }, 1, 4, 0,
            "Толщина линий хитмаркера.")
        addSlider(d, "HmDur", "Длительность (с)", { "Hitmarker", "Duration" }, 0.1, 0.7, 2,
            "Сколько секунд хитмаркер остаётся на экране после урона.")
        addColorPicker(d, "HmColor", "Цвет попадания", { "Hitmarker", "Color" })
        addColorPicker(d, "HmKillCol", "Цвет добивания", { "Hitmarker", "KillColor" })
    end)
    addToggle(hm, "KillFxOn", "3D-вспышка убийства", { "Hitmarker", "KillEffect" },
        "При добивании цели на её месте в 3D-мире вспыхивают расходящиеся энергетические лучи и ударное кольцо.")

    CUR_GROUP = "Мини-радар"
    local rd = Tabs.Overlay:AddRightGroupbox("Мини-радар")
    addToggle(rd, "RadarOn", "Включить радар", { "Radar", "Enabled" },
        "Включает 2D мини-карту с позициями игроков вокруг вас. Горячая клавиша настраивается в «Настройки UI» (по умолчанию F4).")
    withDep(rd, "RadarOn", true, function(d)
        addDropdown(d, "RadarPos", "Угол экрана", { "Radar", "Position" },
            { "TopLeft", "TopRight", "BottomLeft", "BottomRight" },
            "Угол экрана, в котором закрепляется окно радара (автоматически смещается ниже HUD, чтобы не перекрывать их).",
            function()
                if not isSyncingUI then cfg().Radar.PosX = -1 cfg().Radar.PosY = -1 end
            end)
        addSlider(d, "RadarSize", "Размер радара", { "Radar", "Size" }, 80, 260, 0,
            "Ширина и высота квадратного радара в пикселях.")
        addSlider(d, "RadarRange", "Радиус (стады)", { "Radar", "Range" }, 50, 25000, 0,
            "На какой дистанции игроки попадают в границы радара.")
        addSlider(d, "RadarOpacity", "Плотность фона", { "Radar", "Opacity" }, 0.1, 1, 2,
            "Насколько плотным будет тёмный фон мини-радара.")
        addSlider(d, "RadarDot", "Размер точек", { "Radar", "DotSize" }, 2, 6, 0,
            "Размер маркеров игроков на радаре.")
        addToggle(d, "RadarLook", "Направление взгляда", { "Radar", "ShowLookDir" },
            "Рисует короткую чёрточку от каждой точки на радаре в сторону, куда смотрит игрок.")
        addToggle(d, "RadarSweep", "Луч радара (Sweep)", { "Radar", "Sweep" },
            "Добавляет тактическую развёртку радара, кольца дистанции (33%/66%) и подсветку приоритетной цели.")
    end)
end

do
    CUR_TAB, CUR_GROUP = "Угрозы", "Звук приближения"
    local prox = Tabs.Awareness:AddLeftGroupbox("Звук приближения")
    addToggle(prox, "ProxOn", "Звуковой радар", { "Proximity", "Enabled" },
        "Проигрывает звуковой сигнал, когда противник подходит ближе заданной дистанции.")
    withDep(prox, "ProxOn", true, function(d)
        addSlider(d, "ProxDistance", "Дистанция (стады)", { "Proximity", "Distance" }, 5, 2000, 0,
            "Радиус вокруг вас, при входе в который сработает звуковое предупреждение.")
        addDropdown(d, "ProxPreset", "Пресет звука", { "Proximity", "SoundPreset" },
            { "Ping (Classic)", "Notification", "UI Beep", "Bass Thump", "Snap", "Hit", "Custom" },
            "Готовые встроенные звуки Roblox или выбор своего ID в режиме Custom.",
            function(v)
                local presetId = SOUND_PRESETS[v]
                if presetId then
                    cfg().Proximity.SoundId = presetId
                    safeSet("ProxSoundId", presetId)
                end
            end)
        addInput(d, "ProxSoundId", "Sound ID (свой)", { "Proximity", "SoundId" }, "rbxassetid://12221990",
            "Можно вставить числовой ID или rbxassetid://... любого звука из библиотеки Roblox.",
            function(v)
                local curPreset = cfg().Proximity.SoundPreset
                if curPreset ~= "Custom" and SOUND_PRESETS[curPreset] ~= v then
                    cfg().Proximity.SoundPreset = "Custom"
                    safeSet("ProxPreset", "Custom")
                end
            end)
        addSlider(d, "ProxVolume", "Громкость", { "Proximity", "Volume" }, 0, 2, 2,
            "Громкость сигнала предупреждения.")
        addSlider(d, "ProxCooldown", "Кулдаун (сек)", { "Proximity", "Cooldown" }, 0.5, 15, 1,
            "Пауза между повторными сигналами от одного и того же игрока, чтобы звук не спамил.")
        addDropdown(d, "ProxDirection", "Фильтр стороны", { "Proximity", "Direction" }, { "Any Direction", "Behind Only", "Front Only" },
            "Any Direction — со всех сторон, Behind Only — только когда враг сзади, Front Only — только спереди.")
        addToggle(d, "ProxSpatial", "3D позиционный звук", { "Proximity", "SpatialSound" },
            "Привязывает звук к позиции врага в 3D-пространстве: в наушниках слышно, слева он или справа.")
        addToggle(d, "ProxTeams", "Без союзников", { "Proximity", "IgnoreTeammates" },
            "Не реагировать на приближение тиммейтов.")
        d:AddButton({
            Text = "Проверить звук",
            Tooltip = "Воспроизводит выбранный звук сейчас, чтобы проверить громкость и пресет.",
            Func = function()
                local raw = SOUND_PRESETS[cfg().Proximity.SoundPreset] or cfg().Proximity.SoundId
                if not Aware.normalizeSoundId(raw) then
                    pcall(function()
                        Library:Notify({ Title = "Proximity", Description = "Выбери Sound Preset или укажи Sound ID", Time = 3 })
                    end)
                    return
                end
                Aware.playProximitySound(getRootPart(LP.Character))
            end,
        })
        regSearch("Проверить звук", "Воспроизводит выбранный звук приближения")
    end)

    CUR_GROUP = "Уведомления сервера"
    local nt = Tabs.Awareness:AddLeftGroupbox("Уведомления сервера")
    addToggle(nt, "JoinLeave", "Вход / выход", { "Misc", "JoinLeave" },
        "Показывает всплывающее уведомление, когда кто-то заходит на сервер или выходит с него.")

    CUR_GROUP = "Тревога «Смотрит на вас»"
    local la = Tabs.Awareness:AddRightGroupbox("Индикатор взгляда")
    addToggle(la, "LookAlertOn", "Индикатор взгляда", { "LookingAlert", "Enabled" },
        "Выводит направленную дугу со стрелкой и именем ближайшего врага, который смотрит прямо в вашу сторону.")
    withDep(la, "LookAlertOn", true, function(d)
        addSlider(d, "LookAlertDist", "Макс. дистанция", { "LookingAlert", "MaxDistance" }, 30, 1500, 0,
            "Дальность, на которой отслеживается взгляд врагов в вашу сторону.")
        addSlider(d, "LookAlertAng", "Угол допуска (°)", { "LookingAlert", "Angle" }, 5, 40, 0,
            "Насколько точно враг должен смотреть на вас: 5° — почти точно в прицеле, 40° — широкий конус.")
        addSlider(d, "LookAlertRad", "Радиус дуги (px)", { "LookingAlert", "Radius" }, 45, 160, 0,
            "На каком расстоянии от центра экрана рисуются направленные дуги (удобно развести со спидометром и прицелом).")
        addToggle(d, "LookAlertLoS", "Только без стен (LoS)", { "LookingAlert", "RequireLoS" },
            "Если включено, тревога сработает только если между вами и смотрящим врагом нет стены.")
        addToggle(d, "LookAlertTeams", "Без союзников", { "LookingAlert", "HideTeammates" },
            "Не показывать предупреждение, если на вас смотрит союзник.")
        addColorPicker(d, "LookAlertCol", "Цвет индикатора", { "LookingAlert", "Color" })
    end)

    CUR_GROUP = "Кольца шагов"
    local fr = Tabs.Awareness:AddRightGroupbox("Кольца шагов врагов")
    addToggle(fr, "StepRingsOn", "Кольца шагов", { "FootstepRings", "Enabled" },
        "Рисует 3D-волны на земле под ногами бегущих или приземляющихся врагов — помогает слышать/видеть фланги через стены.")
    withDep(fr, "StepRingsOn", true, function(d)
        addDropdown(d, "StepRingsStyle", "Стиль колец", { "FootstepRings", "Style" }, { "Pulse", "Solid" },
            "Pulse — двойная расходящаяся эхо-волна на земле; Solid — одиночное чёткое кольцо.")
        addSlider(d, "StepRingsDist", "Макс. дистанция", { "FootstepRings", "MaxDistance" }, 20, 400, 0,
            "Дальность, на которой появляются волны от шагов противников.")
        addSlider(d, "StepRingsMax", "Макс. колец", { "FootstepRings", "MaxRings" }, 4, 24, 0,
            "Лимит одновременно отображаемых колец шагов для защиты FPS.")
        addSlider(d, "StepRingsRad", "Радиус кольца", { "FootstepRings", "MaxRadius" }, 1.5, 8, 1,
            "Конечный размер волны от шага на земле.")
        addSlider(d, "StepRingsLife", "Длительность (с)", { "FootstepRings", "Lifetime" }, 0.25, 1.5, 2,
            "Сколько секунд волна от шага затухает на поверхности.")
        addToggle(d, "StepRingsTeams", "Без союзников", { "FootstepRings", "HideTeammates" },
            "Не рисовать кольца шагов от тиммейтов.")
        addColorPicker(d, "StepRingsCol", "Цвет колец шагов", { "FootstepRings", "Color" })
    end)
end

do
    CUR_TAB, CUR_GROUP = "Объекты", "Object ESP"
    local o = Tabs.Objects:AddLeftGroupbox("Поиск объектов")
    addToggle(o, "ObjOn", "Включить Object ESP", { "Objects", "Enabled" },
        "Ищет и подсвечивает на карте любые предметы, сундуки, монеты, двери или NPC по списку слов и исключений.")
    withDep(o, "ObjOn", true, function(d)
        addInput(d, "ObjFilter", "Фильтр (-исключение)", { "Objects", "Filter" }, "chest, key, -plate",
            "Можно писать несколько слов через запятую и исключения через минус, например: chest, coin, -chestplate.",
            function() Obj.last = 0 end)
        addToggle(d, "ObjUnlimDist", "Без лимита дальности", { "Objects", "UnlimitedDistance" },
            "Показывает найденные объекты на любом расстоянии без обрезки по дистанции.")
        withDep(d, "ObjUnlimDist", false, function(sd)
            addSlider(sd, "ObjDist", "Макс. дистанция", { "Objects", "MaxDistance" }, 50, 50000, 0,
                "Максимальное расстояние до подсвечиваемых объектов в стадах.")
        end)
        addSlider(d, "ObjMax", "Макс. объектов", { "Objects", "MaxCount" }, 5, 150, 0,
            "Сколько ближайших найденных объектов отображать одновременно.")
        addSlider(d, "ObjInt", "Интервал скана (с)", { "Objects", "Interval" }, 1, 15, 0,
            "Как часто скрипт сканирует карту заново для поиска новых заспавнившихся предметов.")
        addToggle(d, "ObjDistTxt", "Показывать дистанцию", { "Objects", "ShowDistance" },
            "Добавляет расстояние в стадах рядом с названием найденного объекта.")
        addToggle(d, "ObjTracer", "Трейсеры к объектам", { "Objects", "ShowTracer" },
            "Рисует линии от нижней части экрана к найденным объектам.")
        addColorPicker(d, "ObjColor", "Цвет объектов", { "Objects", "Color" })
        d:AddButton({
            Text = "Сканировать сейчас",
            Tooltip = "Запускает немедленный поиск объектов по указанному фильтру без ожидания таймера.",
            Func = function() Obj.last = 0 end,
        })
        regSearch("Сканировать сейчас", "Немедленный поиск объектов по фильтру")
    end)

    CUR_GROUP = "Быстрые фильтры"
    local oq = Tabs.Objects:AddRightGroupbox("Быстрые фильтры")
    local function setObjFilterPreset(filterStr, enableOn)
        cfg().Objects.Filter = filterStr
        if enableOn then cfg().Objects.Enabled = true end
        Obj.last = 0
        syncUI()
    end
    oq:AddLabel("В 1 клик подставляют популярные шаблоны поиска и сразу запускают скан.", true)
    oq:AddButton({
        Text = "Сундуки и лут",
        Tooltip = "Ищет chest, crate, loot, box, drop (исключая chestplate).",
        Func = function() setObjFilterPreset("chest, crate, loot, box, drop, -chestplate", true) end,
    })
    oq:AddButton({
        Text = "Монеты и гемы",
        Tooltip = "Ищет coin, gem, crystal, orb, star, cash, money.",
        Func = function() setObjFilterPreset("coin, gem, crystal, orb, star, cash, money", true) end,
    })
    oq:AddButton({
        Text = "Ключи и карты доступа",
        Tooltip = "Ищет key, keycard, card, pass, code (исключая keyboard).",
        Func = function() setObjFilterPreset("key, keycard, card, pass, code, -keyboard", true) end,
    })
    oq:AddButton({
        Text = "Двери, порталы и выходы",
        Tooltip = "Ищет door, exit, portal, gate, hatch, vent.",
        Func = function() setObjFilterPreset("door, exit, portal, gate, hatch, vent", true) end,
    })
    oq:AddButton({
        Text = "Очистить фильтр",
        Tooltip = "Очищает строку фильтра поиска объектов.",
        Func = function() setObjFilterPreset("", false) end,
    })
    regSearch("Быстрые фильтры объектов (Сундуки / Монеты / Ключи / Двери)", "Готовые шаблоны поиска для Object ESP")
end

do
    CUR_TAB, CUR_GROUP = "Мир и FOV", "Атмосфера и небо"
    local w = Tabs.World:AddLeftGroupbox("Атмосфера и небо")
    addDropdown(w, "WorldPreset", "Пресет атмосферы", { "World", "Preset" },
        { "None", "Clean Night", "Cyberpunk", "Cold Frost", "Warm Sunset", "Blood Moon", "Emerald Matrix", "Solar Gold", "Tokyo Neon", "Sakura Dusk", "Crimson Void", "Golden Dawn", "Midnight Mist" },
        "Готовая тема освещения: автоматически выставляет время суток, цветокоррекцию, туман и неон.",
        function(v)
            if isSyncingUI or (Library and Library._loadingConfig) then return end
            local p = WORLD_PRESETS[v]
            if not p then
                if v == "None" then
                    cfg().World.TimeEnabled = false
                    cfg().World.Grading = false
                    cfg().World.AmbientEnabled = false
                    cfg().World.BloomEnabled = false
                    syncUI()
                end
                return
            end
            for k, val in pairs(p) do
                if cfg().World[k] ~= nil then cfg().World[k] = val end
            end
            syncUI()
        end)
    addDropdown(w, "WorldSky", "Замена неба (Sky)", { "World", "SkyPreset" },
        { "Auto", "None", "Clean Night", "Cyberpunk", "Cold Frost", "Warm Sunset", "Blood Moon", "Emerald Matrix", "Solar Gold", "Tokyo Neon", "Sakura Dusk", "Crimson Void", "Golden Dawn", "Midnight Mist" },
        "Заменяет небо, атмосферу и цветные облака под выбранную тему (Auto — берёт из пресета; None — родное небо игры).")
    addToggle(w, "WorldClouds", "Объёмные облака (Sky)", { "World", "SkyClouds" },
        "Добавляет тонированные 3D-облака на заменённом небе для глубокого объёмного вида.")
    addDropdown(w, "WorldWeather", "Погодные частицы", { "World", "Weather" },
        { "None", "Rain", "Snow", "CyberDust", "Embers", "Fireflies", "Sakura", "MatrixRain", "Starfall", "BloodRain" },
        "Клиентские частицы: дождь, снег, CyberDust, Embers, Fireflies, Sakura, MatrixRain, звездопад Starfall и BloodRain.")
    addSlider(w, "WorldWeatherInt", "Сила погоды", { "World", "WeatherIntensity" }, 0.2, 1.5, 2,
        "Плотность и скорость появления частиц дождя, снега или пыли.")
    addToggle(w, "NoFog", "Убрать туман", { "World", "NoFog" },
        "Отключает стандартный Fog и Atmosphere-дымку на карте для максимально чистой видимости вдаль.")
    addToggle(w, "TimeOn", "Своё время суток", { "World", "TimeEnabled" },
        "Фиксирует выбранный час суток только у вас на клиенте (удобно сделать ночь или день для лучшей видимости).")
    withDep(w, "TimeOn", true, function(d)
        addSlider(d, "TimeVal", "Время (часы)", { "World", "Time" }, 0, 24, 1,
            "Время суток в Lighting.ClockTime: 0 — полночь, 12 — полдень, 18 — закат.")
    end)
    addToggle(w, "AmbientOn", "Цвет освещения", { "World", "AmbientEnabled" },
        "Переопределяет базовый цвет теней и уличного освещения на всей карте.")
    withDep(w, "AmbientOn", true, function(d)
        addColorPicker(d, "AmbientCol", "В помещении (Ambient)", { "World", "Ambient" })
        addColorPicker(d, "OutdoorCol", "На улице (Outdoor)", { "World", "OutdoorAmbient" })
    end)

    CUR_GROUP = "Отражения и шейдеры"
    local sh = Tabs.World:AddLeftGroupbox("Отражения (Шейдеры)")
    addToggle(sh, "ShadersOn", "Шейдерные отражения", { "World", "Shaders" },
        "Включает PBR-отражения окружения и неба, глянец поверхностей карты, отражения на воде и солнечные лучи (RTX/Shader-эффект).")
    withDep(sh, "ShadersOn", true, function(d)
        addDropdown(d, "ShaderMode", "Режим шейдера", { "World", "ShaderMode" },
            { "RTX Gloss", "Wet / Rain", "Chrome Mirror", "Cinematic" },
            "RTX Gloss — реалистичный глянец и блики; Wet / Rain — эффект мокрого пола; Chrome Mirror — зеркальный блеск; Cinematic — мягкие кино-шейдеры.")
        addSlider(d, "ShaderIntensity", "Сила отражений", { "World", "ShaderIntensity" }, 0.1, 1.0, 2,
            "Интенсивность отражения неба, глянца поверхностей, воды и световых лучей.")
        addToggle(d, "ShaderSurfaces", "Глянец поверхностей карты", { "World", "ShaderSurfaces" },
            "Добавляет зеркальное отражение неба на пол, стены и объекты карты (в режиме Wet / Rain делает поверхности мокрыми).")
        addToggle(d, "ShaderSunRays", "Солнечные лучи (SunRays)", { "World", "ShaderSunRays" },
            "Добавляет объёмные световые лучи (SunRaysEffect) от солнца или луны.")
    end)

    CUR_GROUP = "Fullbright и видимость"
    local fb = Tabs.World:AddRightGroupbox("Fullbright и видимость")
    addToggle(fb, "WorldFullbright", "Fullbright (фуллбрайт)", { "World", "Fullbright" },
        "Максимально осветляет тёмные карты, пещеры и помещения, убирает тёмные тени и ставит ясный свет.")
    withDep(fb, "WorldFullbright", true, function(d)
        addSlider(d, "WorldFullbrightLevel", "Яркость Fullbright", { "World", "FullbrightLevel" }, 1.0, 4.0, 1,
            "Сила освещения в режиме Fullbright (2.0 — комфортный баланс, 3.0–4.0 — для самых тёмных карт).")
    end)
    addToggle(fb, "WorldNoShadows", "Убрать тени (No Shadows)", { "World", "NoShadows" },
        "Отключает глобальные тени (GlobalShadows) для более чёткой картинки и прироста FPS.")
    addToggle(fb, "WorldNoEffects", "Убрать Blur / DoF / ослепление", { "World", "NoEffects" },
        "Отключает размытие экрана (Blur), глубину резкости (DepthOfField), слепящие лучи и чужие фильтры игры.")
    addToggle(fb, "WorldExposureOn", "Своя экспозиция (Exposure)", { "World", "ExposureEnabled" },
        "Ручная регулировка экспозиции Lighting (можно осветлить или затемнить карту без Fullbright).")
    withDep(fb, "WorldExposureOn", true, function(d)
        addSlider(d, "WorldExposure", "Экспозиция", { "World", "Exposure" }, -2.0, 2.5, 2,
            "Компенсация экспозиции от -2.0 (темнее) до +2.5 (ярче).")
    end)
    fb:AddButton({
        Text = "Макс. видимость (Всё сразу)",
        Tooltip = "В 1 клик включает Fullbright, Убрать туман, Убрать тени и Убрать Blur/эффекты.",
        Func = function()
            local W = cfg().World
            W.Fullbright = true
            W.NoFog = true
            W.NoShadows = true
            W.NoEffects = true
            syncUI()
        end,
    })
    regSearch("Макс. видимость (Всё сразу)", "Fullbright + NoFog + NoShadows + NoEffects в один клик")

    CUR_GROUP = "Камера и FOV"
    local camGb = Tabs.World:AddRightGroupbox("Камера и угол обзора")
    addToggle(camGb, "FovOn", "Свой FOV (обзор)", { "World", "FOVEnabled" },
        "Фиксирует желаемый угол обзора камеры (Field of View) даже если игра сбрасывает его при беге/прицеливании.")
    withDep(camGb, "FovOn", true, function(d)
        addSlider(d, "FovVal", "Базовый FOV", { "World", "FOV" }, 50, 120, 0,
            "Стандартное значение Roblox — 70. Чем больше число, тем шире обзор.")
    end)
    addToggle(camGb, "SpeedFovOn", "Динамический FOV", { "World", "SpeedFOV" },
        "Плавно расширяет угол обзора при быстром беге или рывках — добавляет ощущение высокой скорости.")
    withDep(camGb, "SpeedFovOn", true, function(d)
        addSlider(d, "SpeedFovMax", "Макс. бонус FOV", { "World", "SpeedFOVMax" }, 3, 35, 0,
            "Максимальная прибавка к базовому FOV на пиковой скорости.")
        addSlider(d, "SpeedFovSens", "Резкость FOV", { "World", "SpeedFOVSens" }, 0.3, 2.5, 2,
            "Насколько резко FOV реагирует на разгон персонажа.")
    end)

    CUR_GROUP = "Цветокоррекция и Bloom"
    local gr = Tabs.World:AddRightGroupbox("Цветокоррекция и Bloom")
    addToggle(gr, "GradeOn", "Цветокоррекция", { "World", "Grading" },
        "Создаёт клиентский ColorCorrectionEffect для настройки насыщенности, контраста и оттенка картинки.")
    withDep(gr, "GradeOn", true, function(d)
        addSlider(d, "GradeSat", "Насыщенность", { "World", "Saturation" }, -1, 1, 2,
            "-1 — чёрно-белая картинка, 0 — стандарт, +1 — максимально сочные цвета.")
        addSlider(d, "GradeCon", "Контраст", { "World", "Contrast" }, -1, 1, 2,
            "Регулировка контрастности света и теней.")
        addColorPicker(d, "GradeTint", "Оттенок (Tint)", { "World", "Tint" })
    end)
    addToggle(gr, "BloomOn", "Свечение (Bloom)", { "World", "BloomEnabled" },
        "Добавляет мягкое сияние вокруг ярких объектов, неона, чамсов и эффектов.")
    withDep(gr, "BloomOn", true, function(d)
        addSlider(d, "BloomInt", "Сила свечения", { "World", "BloomIntensity" }, 0, 2, 2,
            "Яркость ореола свечения.")
        addSlider(d, "BloomSize", "Радиус Bloom", { "World", "BloomSize" }, 4, 48, 0,
            "Насколько широко расходится светящийся ореол.")
        addSlider(d, "BloomThr", "Порог Bloom", { "World", "BloomThreshold" }, 0.5, 2, 2,
            "Чем ниже порог, тем больше светлых поверхностей начинают светиться.")
    end)
end

do
    CUR_TAB, CUR_GROUP = "Мувмент", "Полёт и Ноуклип"
    local fl = Tabs.Movement:AddLeftGroupbox("Полёт и Ноуклип")
    addToggle(fl, "MovFlyOn", "Включить полёт (Fly)", { "Movement", "FlyEnabled" },
        "Свободный полёт в сторону камеры (WASD + Space/E вверх + Ctrl/Q вниз). Горячая клавиша — X.")
    fl:AddLabel("Клавиша полёта"):AddKeyPicker("KeyFly", {
        Default = "X", Mode = "Toggle", NoUI = true, Text = "Полёт (Fly)",
    })
    regSearch("Клавиша полёта (KeyFly)", "Быстрое переключение полёта (по умолчанию X)")
    withDep(fl, "MovFlyOn", true, function(d)
        addDropdown(d, "MovFlyMode", "Режим полёта", { "Movement", "FlyMode" },
            { "Физика (Velocity)", "CFrame (Обход)" },
            "Физика — плавный полёт через скорость тела; CFrame — телепортация кадрами со стабилизацией (обходит многие античиты).")
        addSlider(d, "MovFlySpeed", "Скорость полёта", { "Movement", "FlySpeed" }, 8, 250, 0,
            "Скорость передвижения в полёте (стад/сек).")
        addToggle(d, "MovFlySmooth", "Плавный разгон полёта", { "Movement", "FlySmooth" },
            "Смягчает старт и торможение в физическом полёте.")
        addToggle(d, "MovFlyBoost", "Ускорение на Shift", { "Movement", "FlyBoost" },
            "При зажатом LeftShift в полёте временно ускоряет движение.")
        withDep(d, "MovFlyBoost", true, function(bd)
            addSlider(bd, "MovFlyBoostMult", "Множитель Shift", { "Movement", "FlyBoostMult" }, 1.2, 3.5, 1,
                "Во сколько раз быстрее полёт при зажатом LeftShift.")
        end)
        addToggle(d, "MovFlyNoClip", "Ноуклип при полёте", { "Movement", "FlyNoClip" },
            "Отключает коллизию персонажа во время полёта, чтобы свободно проходить сквозь стены.")
    end)
    addToggle(fl, "MovNoClipOn", "NoClip (Сквозь стены)", { "Movement", "NoClip" },
        "Позволяет проходить сквозь стены и объекты при обычной ходьбе. Горячая клавиша — N.")
    fl:AddLabel("Клавиша NoClip"):AddKeyPicker("KeyNoClip", {
        Default = "N", Mode = "Toggle", NoUI = true, Text = "NoClip",
    })
    regSearch("Клавиша NoClip (KeyNoClip)", "Быстрое переключение NoClip (по умолчанию N)")

    CUR_GROUP = "Скорость (SpeedHack)"
    local sp = Tabs.Movement:AddLeftGroupbox("Скорость (SpeedHack)")
    addToggle(sp, "MovSpeedOn", "Включить спидхак", { "Movement", "SpeedEnabled" },
        "Ускоряет бег через WalkSpeed или горизонтальную скорость Velocity.")
    withDep(sp, "MovSpeedOn", true, function(d)
        addDropdown(d, "MovSpeedMode", "Метод спидхака", { "Movement", "SpeedMode" },
            { "WalkSpeed (Стандарт)", "Velocity (Обход WalkSpeed)" },
            "WalkSpeed — меняет свойство персонажа; Velocity — ускоряет вектор скорости XZ без изменения WalkSpeed.")
        addSlider(d, "MovSpeedVal", "Скорость бега", { "Movement", "SpeedValue" }, 4, 200, 0,
            "Целевая скорость (стандарт в Roblox — 16).")
    end)
    addToggle(sp, "MovTPSpeedOn", "TP SpeedHack (CFrame)", { "Movement", "TPSpeedEnabled" },
        "Ускоряет движение микрошагами CFrame по направлению бега — работает даже если игра блокирует WalkSpeed.")
    withDep(sp, "MovTPSpeedOn", true, function(d)
        addSlider(d, "MovTPSpeedVal", "Скорость TP (стад/с)", { "Movement", "TPSpeedValue" }, 4, 200, 0,
            "Дополнительная скорость микро-телепорта в стадах/сек.")
        addToggle(d, "MovTPWall", "Защита от стен (TP)", { "Movement", "TPWallCheck" },
            "Не застревает и не телепортирует сквозь стены при выключенном NoClip.")
    end)
    addToggle(sp, "MovNoSlow", "Анти-замедление (No Slowdown)", { "Movement", "NoSlowdown" },
        "Не даёт игре опускать базовый WalkSpeed ниже 16 (при прицеливании/присяде/стрельбе).")

    CUR_GROUP = "Доп. мувмент (Dash / TP / Защита)"
    local mv = Tabs.Movement:AddLeftGroupbox("Доп. мувмент (Dash / TP / Защита)")
    addToggle(mv, "MovDashOn", "Рывок (Dash)", { "Movement", "DashEnabled" },
        "Быстрый направленный рывок вперёд или по WASD нажатием клавиши (по умолчанию C).")
    mv:AddLabel("Клавиша рывка"):AddKeyPicker("KeyDash", {
        Default = "C", Mode = "Toggle", NoUI = true, Text = "Рывок (Dash)",
    })
    regSearch("Клавиша рывка (KeyDash)", "Выполняет Dash при нажатии клавиши (по умолчанию C)")
    withDep(mv, "MovDashOn", true, function(d)
        addSlider(d, "MovDashPow", "Сила рывка", { "Movement", "DashPower" }, 25, 160, 0,
            "Импульс скорости при срабатывании рывка.")
        addSlider(d, "MovDashCD", "Перезарядка (сек)", { "Movement", "DashCooldown" }, 0.2, 4.0, 2,
            "Минимальная пауза между рывками.")
    end)
    addToggle(mv, "MovClickTPOn", "Click TP (Телепорт к курсору)", { "Movement", "ClickTPEnabled" },
        "Телепортирует персонажа в точку под прицелом/курсором.")
    withDep(mv, "MovClickTPOn", true, function(d)
        addDropdown(d, "MovClickTPMode", "Активация Click TP", { "Movement", "ClickTPMode" },
            { "По клавише (T)", "Ctrl + ЛКМ" },
            "По клавише — срабатывает по бинду; Ctrl + ЛКМ — телепорт по клику мыши с зажатым Ctrl.")
        d:AddLabel("Клавиша Click TP"):AddKeyPicker("KeyClickTP", {
            Default = "T", Mode = "Toggle", NoUI = true, Text = "Click TP",
        })
        regSearch("Клавиша Click TP (KeyClickTP)", "Телепорт в точку курсора (по умолчанию T)")
    end)
    addToggle(mv, "MovSpiderOn", "Spider (Лазанье по стенам)", { "Movement", "SpiderEnabled" },
        "Позволяет забираться вверх по вертикальным стенам при движении вперёд.")
    withDep(mv, "MovSpiderOn", true, function(d)
        addSlider(d, "MovSpiderSpd", "Скорость подъёма", { "Movement", "SpiderSpeed" }, 10, 75, 0,
            "Скорость скольжения вверх по стене.")
    end)
    addToggle(mv, "MovAntiVoid", "Anti-Void (Спасение от бездны)", { "Movement", "AntiVoid" },
        "При падении ниже уровня уничтожения карты возвращает на последнюю твёрдую позицию.")

    CUR_GROUP = "CS BunnyHop (Без ускорения)"
    local bh = Tabs.Movement:AddRightGroupbox("CS BunnyHop (Без ускорения)")
    addToggle(bh, "MovBhopOn", "Включить CS BunnyHop", { "Movement", "BhopEnabled" },
        "Автопрыжки в тайминг приземления (с обходом 0.1с задержки) + чистые автострейфы A/D для CS-клонов. НЕ добавляет искусственного ускорения.")
    withDep(bh, "MovBhopOn", true, function(d)
        addToggle(d, "MovBhopReqSpace", "Только при зажатом Space", { "Movement", "BhopRequireSpace" },
            "Прыгает и автострейфит только пока зажат Пробел (отпустите Space — мгновенно остановится).")
        addDropdown(d, "MovBhopTiming", "Тайминг прыжка", { "Movement", "BhopTiming" },
            { "Точный (Frame-Perfect)", "Легит (90%)", "Случайный (80%)" },
            "Frame-Perfect — прыжок в первый кадр касания земли; Легит/Случайный добавляют естественную погрешность.")
        addDropdown(d, "MovBhopStrafe", "Авто-стрейфы в воздухе", { "Movement", "BhopStrafeMode" },
            { "По мыши (Mouse Turn)", "Авто-зигзаг (A/D + камера)", "Выкл (Только прыжки)" },
            "По мыши — зажимает A/D по угловой скорости поворота мыши (работает на любом FPS); Авто-зигзаг — плавная синусоида A/D с доворотом камеры.")
        withDep(d, "MovBhopStrafe", "По мыши (Mouse Turn)", function(sd)
            addSlider(sd, "MovBhopSens", "Порог мыши (чувств.)", { "Movement", "BhopStrafeSens" }, 0.002, 0.035, 3,
                "Минимальная угловая скорость мыши для переключения A/D в воздухе.")
        end)
        withDep(d, "MovBhopStrafe", "Авто-зигзаг (A/D + камера)", function(zd)
            addSlider(zd, "MovBhopFreq", "Частота зигзага (Hz)", { "Movement", "BhopZigzagFreq" }, 1.2, 7.0, 1,
                "Как часто автострейф меняет сторону A / D в секунду.")
            addSlider(zd, "MovBhopTurn", "Поворот камеры", { "Movement", "BhopZigzagTurn" }, 0.2, 4.0, 2,
                "Амплитуда плавного доворота камеры под каждый стрейф (отключается во время захвата Аимботом).")
        end)
        addToggle(d, "MovBhopRelW", "Отпускать W при стрейфе", { "Movement", "BhopReleaseW" },
            "В воздухе при автострейфе отпускает W (и возвращает на земле) — для CS-клонов с физикой Source это усиливает разгон от стрейфов.")
        addToggle(d, "MovBhopEdge", "Edge Jump (Прыжок с края)", { "Movement", "BhopEdgeJump" },
            "Автоматически прыгает в последний кадр схода с уступа, если держите Пробел.")
        addToggle(d, "MovBhopTapSpace", "Имитация клавиши Space", { "Movement", "BhopTapSpace" },
            "Включите для CS-клонов, которые перехватывают нажатие Пробела напрямую вместо стандартного Humanoid.Jump.")
    end)

    CUR_GROUP = "Прыжки и гравитация"
    local jp = Tabs.Movement:AddRightGroupbox("Прыжки и гравитация")
    addToggle(jp, "MovInfJumpOn", "Бесконечный прыжок (Inf Jump)", { "Movement", "InfJump" },
        "Позволяет бесконечно прыгать в воздухе при нажатии Пробела.")
    addToggle(jp, "MovJumpOn", "Сильный прыжок (High Jump)", { "Movement", "JumpEnabled" },
        "Изменяет высоту/силу прыжка (работает с JumpPower и JumpHeight).")
    withDep(jp, "MovJumpOn", true, function(d)
        addSlider(d, "MovJumpPower", "Сила прыжка", { "Movement", "JumpPower" }, 25, 300, 0,
            "Целевое значение силы прыжка (стандарт в Roblox — 50).")
    end)
    addToggle(jp, "MovGravOn", "Кастомная гравитация", { "Movement", "GravityEnabled" },
        "Позволяет уменьшить гравитацию (эффект луны) или увеличить её.")
    withDep(jp, "MovGravOn", true, function(d)
        addSlider(d, "MovGravVal", "Гравитация (Gravity)", { "Movement", "Gravity" }, 5, 450, 1,
            "Уровень гравитации мира (стандарт в Roblox — 196.2).")
    end)
end

do
    local HELP_ORDER = {
        "Общее и быстрый старт",
        "ВХ (ESP) и проверка видимости",
        "Аимбот (Aimbot и Humanization)",
        "Мувмент и CS BunnyHop",
        "Персонаж и FX (Sandevistan / Стекло)",
        "Оверлей, TargetHUD и Хитмаркер",
        "Угрозы и звук (Proximity / Взгляд / Шаги)",
        "Мир, Погода и Speed FOV",
        "Поиск объектов (Object ESP)",
        "Горячие клавиши и пресеты",
        "Советы по FPS",
    }

    local HELP_TOPICS = {
        ["Общее и быстрый старт"] = table.concat({
            "glupost hub — это клиентский визуальный хаб (ESP, FX, радар, HUD и атмосфера).",
            "",
            "• При запуске все функции выключены по умолчанию — включите только то, что нужно сейчас (или нажмите F1 для ВХ).",
            "• Дополнительные настройки каждого модуля скрыты и раскрываются автоматически при его включении.",
            "• В верхней панели меню есть быстрый поиск по настройкам, кнопка «Превью» (живой предпросмотр ВХ справа) и выбор акцента в «Настройки UI».",
            "• Наведите курсор на любую настройку — появится всплывающая подсказка с описанием.",
            "• Скрыть или открыть меню: клавиша RightShift (меняется в «Настройки UI»).",
            "• Сбросить все включённые функции в 1 клик: кнопка «Выключить всё» в «Настройки UI».",
        }, "\n"),
        ["ВХ (ESP) и проверка видимости"] = table.concat({
            "• Включить ВХ (F1): рисует рамки с неоновым свечением, градиент-заливку, HP с бликом, плашки под никами и дистанцию.",
            "• Дальность прорисовки: до 50000 стадов либо переключатель «Без лимита дистанции».",
            "• Тип рамки (F2): 2D — быстрая; Corner — 2D-уголки; 3D Corner — объёмные 3D-уголки; 3D — полный куб (тяжелее для FPS).",
            "• Скелет и суставы: рисует кости (R6/R15) со светящимися точками суставов; неоновое свечение и плашки автоматически упрощаются вдали при Adaptive LOD.",
            "• Опасная цель (Priority): вычисляет % угрозы по расстоянию, взгляду врага на вас и полученному урону, выделяя цель цветом, вращающимся октагоном под ногами и кольцом на голове.",
            "• Чамсы врагов: работают через Roblox Highlight со светлой обводкой (до 28 ближайших игроков); прозрачность заливки и контура настраиваются раздельно.",
        }, "\n"),
        ["Аимбот (Aimbot и Humanization)"] = table.concat({
            "• Активация: включите «Включить Аимбот» и выберите режим клавиши — Зажатие (Hold, по умолчанию LeftShift), Переключение (Toggle) или Всегда.",
            "• Настройка захвата: круг FOV (радиус в px), выбор кости (Head / HumanoidRootPart / UpperTorso / Ближайшая), макс. дистанция, проверка команды и стен.",
            "• Предикт и Баллистика: Авто-режим сам адаптируется под текущий пинг, скорость/ускорение цели и баллистику; Ручной режим даёт точное значение в секундах (0.000–0.400), множитель Y, учёт дистанции, скорость пули, Drop Comp и резолвер с визуальной точкой предикта.",
            "• Дополнительно: отдельный блок «Silent Aim (Сайлент)» работает независимо от обычного аимбота (свой FOV, кость, клавиша/авторежим, шанс попадания и перехват Raycast/FindPartOnRay/Camera Ray/Mouse.Hit), а также авто-лок в 1-м лице и умная фиксация курсора.",
        }, "\n"),
        ["Мувмент и CS BunnyHop"] = table.concat({
            "• Полёт (Fly, бинд X): Физика (с плавным разгоном) и CFrame (со стабилизацией), ускорение на LeftShift и встроенный NoClip при полёте.",
            "• SpeedHack и TP SpeedHack: режим WalkSpeed или Velocity (обходит сброс WalkSpeed), TP SpeedHack с защитой от застревания в стенах и Анти-замедление.",
            "• Доп. мувмент: Рывок / Dash (бинд C), Click TP к курсору (T или Ctrl+ЛКМ), Spider (лазанье по стенам) и Anti-Void (возврат при падении в бездну).",
            "• CS BunnyHop (без искусственного ускорения): НЕ меняет WalkSpeed и не толкает вперёд — прыжки на 1-й кадр приземления, FPS-независимые автострейфы A/D, плавный синус-зигзаг, Edge Jump с уступа и умное отпускание W.",
        }, "\n"),
        ["Персонаж и FX (Sandevistan / Стекло)"] = table.concat({
            "• Чамсы на себя (Liquid Glass): настраиваемое жидкое стекло с бликом и 18 пресетами (включая Super Saiyan, Gojo Infinity, Domain, Ultra Instinct).",
            "• Sandevistan (клоны): стили эха (включая аниме-палитры), материалы ForceField/Glass/Wireframe, 7 режимов исчезновения включая Shunpo + векторная нить.",
            "• Ленты / Шлейф (Ribbons): 12 форм (Orbit, Helix, Void Slash, Spiral Halo, Kagune, Bankai, Nine-Tails, Angel Wings и др.) + 7 узоров + искры.",
            "• Аниме крылья и хвосты (AnimeWings): 5 анимированных форм за спиной — Seraph (6 крыльев), Demon, Kagune, Nine Tails (9 хвостов) и Cyber Mecha.",
            "• Орбитальные спутники (Satellites): 13 форм — Star, Sakura, Lotus, Clover, Crescent, Snowflake, Butterfly, Planet + аниме (Kunai, Shuriken, Spirit Flame, Katana, Magic Card) и шлейф.",
            "• Аура персонажа: 12 форм, включая Ki Burst (всплеск Ки), Magic Circle, Sakura Storm и Domain Sphere + частицы и PointLight.",
            "• Шляпы и волны прыжка: Kitsune Ears, Angel Halo, Demon Horns, Oni Crown; формы прыжка Magic Seal, Shuriken и Sakura + зум колесом в 3-м лице.",
        }, "\n"),
        ["Оверлей, TargetHUD и Хитмаркер"] = table.concat({
            "• Водяной знак: плашка с FPS, пингом и числом Drawing-объектов; дуговой 18-сегментный спидометр и аниме-линии скорости (Speed Lines).",
            "• Target HUD: отдельная карточка приоритетной цели (имя, статус-полоса видимости/угрозы, HP, дистанция, оружие).",
            "• Перетаскивание HUD: включите «Двигать HUD мышкой», чтобы двигать Target HUD, Радар и Список модулей прямо по экрану.",
            "• Виньетка экрана: 3-слойный градиент с тактическими уголками при низком HP и вспышкой при убийстве.",
            "• Кастомный прицел (8 стилей: Classic, T-Cross, X-Cross, Sniper, Circle, Brackets, Chevron, Diamond) + Хитмаркер (Cross, Double, Star, Circle, Diamond).",
            "• Мини-радар: 2D-радар с кольцами дистанции, вращающимся лучом (Sweep), точками игроков и выделением Priority-цели.",
        }, "\n"),
        ["Угрозы и звук (Proximity / Взгляд / Шаги)"] = table.concat({
            "• Звук приближения: проигрывает звук, когда враг заходит в радиус; режим «3D позиционный звук» позволяет в наушниках слышать сторону.",
            "• Тревога «Смотрит на вас»: рисует дугу со стрелкой в сторону смотрящего врага, имя ближайшего и позволяет настроить радиус дуги.",
            "• Кольца шагов: рисует двойную пульсирующую (Pulse) или одиночную (Solid) волну под ногами бегущих и прыгающих врагов.",
        }, "\n"),
        ["Мир, Погода и Speed FOV"] = table.concat({
            "• Fullbright и видимость: Fullbright с настройкой яркости, «Убрать тени (No Shadows)», «Убрать Blur / DoF / ослепление», своя экспозиция и кнопка «Макс. видимость (Всё сразу)».",
            "• Пресеты атмосферы и Замена неба (Sky): меняют небо, цветную дымку Atmosphere, объёмные облака Clouds, время суток и Bloom.",
            "• Отражения (Шейдеры): 4 режима (RTX Gloss, Wet / Rain, Chrome Mirror, Cinematic) — отражения неба на поверхностях, воде и солнечные лучи.",
            "• Погодные частицы: дождь, снег, CyberDust, Embers, Fireflies, Sakura, MatrixRain, звездопад Starfall и BloodRain.",
            "• Убрать туман: очищает стандартную дымку карты, сохраняя окраску неба.",
            "• Динамический FOV от скорости: расширяет угол обзора при быстром беге или рывках.",
        }, "\n"),
        ["Поиск объектов (Object ESP)"] = table.concat({
            "• Ищет на карте любые модели и детали по фильтру через запятую и с исключениями через «-» (например: chest, key, -chestplate).",
            "• Есть переключатель «Без лимита дальности» и слайдер дальности до 50000 стадов.",
            "• Показывает до 150 ближайших совпадений с расстоянием и опциональными трейсерами.",
        }, "\n"),
        ["Горячие клавиши и пресеты"] = table.concat({
            "Быстрые клавиши по умолчанию (все переназначаются в «Настройки UI → Горячие клавиши»):",
            "• RightShift — скрыть / открыть меню",
            "• F1 — включить / выключить ВХ (ESP)",
            "• F2 — переключить тип рамки (2D -> Corner -> 3D Corner -> 3D)",
            "• F3 — включить / выключить скелет",
            "• F4 — включить / выключить мини-радар",
            "• F5 — включить / выключить вид от 3-го лица",
            "• X / N / C / T — полёт (Fly) / NoClip / Рывок (Dash) / Click TP (меняются во вкладке «Мувмент»)",
            "• Вверху этой вкладки есть «Поиск по меню», а в «Настройки UI» — кнопка сброса автозагрузки (Autoload).",
        }, "\n"),
        ["Советы по FPS"] = table.concat({
            "Если на слабом ПК или в тяжёлой игре падает FPS:",
            "1. Во вкладке «ВХ (ESP)» нажмите кнопку «Оптимизация: лёгкий режим».",
            "2. Включите «Адаптивный LOD (вдали)» и выберите подгонку рамки Fixed.",
            "3. Отключите обводку скелета/трейсеров и «Проверка видимости», если игроков на сервере 30+.",
            "4. В Sandevistan уменьшите «Макс. копий» и увеличьте интервал.",
        }, "\n"),
    }

    local hs = Tabs.Help:AddLeftGroupbox("Поиск по меню")
    hs:AddInput("HelpSearch", {
        Text = "Найти настройку",
        Default = "",
        Placeholder = "скелет, дальность, зум, чамсы...",
        Finished = false,
        Tooltip = "Мгновенный поиск по названиям и описаниям всех функций хаба.",
        Callback = function(v) end,
    })
    local searchOut = hs:AddLabel("Введите слово — покажет, в какой вкладке и разделе лежит нужная настройка.", true)
    if Options.HelpSearch and Options.HelpSearch.OnChanged then
        pcall(function()
            Options.HelpSearch:OnChanged(function(v)
                local q = string.lower((v or ""):match("^%s*(.-)%s*$") or "")
                local msg
                if q == "" then
                    msg = "Введите слово — покажет, в какой вкладке и разделе лежит нужная настройка."
                else
                    local hits = {}
                    for _, item in ipairs(SEARCH_INDEX) do
                        if string.find(item.lower, q, 1, true) then
                            hits[#hits + 1] = string.format("• [%s → %s]\n  %s", item.tab, item.group, item.text)
                            if #hits >= 7 then break end
                        end
                    end
                    msg = #hits > 0 and table.concat(hits, "\n") or ("Ничего не найдено по запросу «" .. tostring(v) .. "».")
                end
                if searchOut and searchOut.SetText then
                    pcall(function() searchOut:SetText(msg) end)
                end
            end)
        end)
    end

    local hl = Tabs.Help:AddLeftGroupbox("Система пояснений")
    hl:AddLabel("Наведите мышку на любой переключатель, слайдер, список или кнопку в меню — появится краткая подсказка о том, что делает настройка.", true)

    local hr = Tabs.Help:AddRightGroupbox("Подробный справочник")
    local helpBody = hr:AddLabel(HELP_TOPICS[HELP_ORDER[1]], true)
    hl:AddDropdown("HelpTopic", {
        Text = "Раздел справки",
        Values = HELP_ORDER,
        Default = HELP_ORDER[1],
        Tooltip = "Выберите тему, чтобы прочитать подробное описание всех механик раздела.",
        Callback = function(v)
            local txt = HELP_TOPICS[v]
            if txt and helpBody and helpBody.SetText then
                pcall(function() helpBody:SetText(txt) end)
            end
        end,
    })
end

do
    local DISABLE_SECTIONS = { "Aimbot", "Radar", "Crosshair", "Objects", "SelfChams", "ThirdPerson", "ChinaHat", "JumpRings", "FootstepRings", "Proximity", "LookingAlert", "PlayerAura", "ParticleTrail", "Afterimage", "Satellites", "AnimeWings" }
    local function disableAll()
        local root = cfg()
        local E, H, O, W, V = root.ESP, root.Hitmarker, root.Overlay, root.World, root.Vignette
        E.Enabled, E.Skeleton, E.ShowTracer, E.OffscreenArrows, E.Chams, E.VisibleCheck = false, false, false, false, false, false
        E.PriorityTarget, E.BoxFill, E.HeadDot, E.LookLine, E.DamageNumbers, E.HideDefaultTags = false, false, false, false, false, false
        H.Enabled, H.KillEffect = false, false
        O.Watermark, O.Keybinds, O.TargetHUD, O.Speedometer, O.SpeedLines, O.DragHUD = false, false, false, false, false, false
        W.Preset, W.SkyPreset, W.Weather = "None", "Auto", "None"
        W.Shaders, W.TimeEnabled, W.FOVEnabled, W.SpeedFOV, W.NoFog, W.AmbientEnabled, W.Grading, W.BloomEnabled = false, false, false, false, false, false, false, false
        W.Fullbright, W.NoShadows, W.NoEffects, W.ExposureEnabled = false, false, false, false
        root.Aimbot.SilentAim = false
        local M = root.Movement
        M.FlyEnabled, M.SpeedEnabled, M.TPSpeedEnabled, M.NoClip, M.InfJump, M.JumpEnabled, M.GravityEnabled, M.BhopEnabled = false, false, false, false, false, false, false, false
        M.DashEnabled, M.ClickTPEnabled, M.SpiderEnabled, M.AntiVoid, M.NoSlowdown = false, false, false, false, false
        V.LowHP, V.KillFlash, root.Misc.JoinLeave = false, false, false
        for _, sec in ipairs(DISABLE_SECTIONS) do root[sec].Enabled = false end
        hudState.drag = nil
        destroyDamagePopups()
        Fx.destroySelfChams()
        Fx.clearLocalEffects()
        ThirdPerson.restore()
        Aimbot.cleanup()
        Movement.cleanup()
        WorldMod.restore()
        restoreTags()
        Aware.cleanup()
        syncUI()
        resyncChams()
    end

    CUR_TAB, CUR_GROUP = "Настройки UI", "Управление меню"
    local ui = Tabs.UI:AddLeftGroupbox("Управление меню")
    ui:AddLabel("Клавиша меню"):AddKeyPicker("MenuKey", {
        Default = "RightShift", Mode = "Toggle", NoUI = true, Text = "Клавиша меню",
    })
    regSearch("Клавиша открытия меню", "RightShift — скрыть или открыть окно меню")
    addToggle(ui, "UiPlexusOn", "Эффекты фона окна", { "UI", "Plexus" },
        "Анимированные частицы и сетка на фоне окна меню (работают только при открытом меню).")
    addDropdown(ui, "UiBgFxMode", "Режим эффекта фона", { "UI", "BgFxMode" }, { "Смешанный", "Сетка (Plexus)", "Искры Эрис" },
        "Смешанный — геометрия Plexus + искры Эрис; можно оставить только сетку или только летающие алые/золотые искры.")
    addToggle(ui, "UiMenuBlur", "Размытие мира (Blur)", { "UI", "MenuBlur" },
        "Мягко размывает игровой мир за окном (BlurEffect), пока открыто меню.",
        function()
            if Window and Window.SyncMenuBlur then Window:SyncMenuBlur() end
        end)
    addSlider(ui, "UiScale", "Масштаб интерфейса", { "UI", "UiScale" }, 0.80, 1.30, 2,
        "Плавно масштабирует главное окно и окно 3D превью под любое разрешение экрана.",
        function()
            if Window and Window.ApplyUiScale then Window:ApplyUiScale() end
        end)
    addToggle(ui, "UiSounds", "Звуки интерфейса", { "UI", "UiSounds" },
        "Тихий тактильный клик при переключении вкладок, тумблеров и кнопок.")
    addToggle(ui, "UiMiniBtn", "Мини-кнопка «✦ eris»", { "UI", "MiniButton" },
        "Показывает компактную перетаскиваемую кнопку на экране, когда меню скрыто.",
        function()
            if Window and Window.SyncMiniButton then Window:SyncMiniButton() end
        end)
    addToggle(ui, "UiChibiOn", "Чиби Эрис (маскот)", { "UI", "ChibiEris" },
        "Маленькая анимированная Чиби Эрис в углу окна меню (можно таскать по окну и тыкать для смены позы и фраз).",
        function()
            if UiBg and UiBg.applyChibi then UiBg.applyChibi() end
        end)
    withDep(ui, "UiChibiOn", true, function(d)
        addInput(d, "UiChibiId", "Гифка/Арт Чиби (URL/ID)", { "UI", "ChibiId" }, "eris:chibi, https://...gif или ID",
            "По умолчанию eris:chibi (готовые анимированные GIF и чиби-арты Эрис с покадровой анимацией), либо любая прямая ссылка на .gif/.png/.jpg или Roblox ID.",
            function()
                if not isSyncingUI and UiBg and UiBg.clearChibiFailures then UiBg.clearChibiFailures() end
                if UiBg and UiBg.applyChibi then UiBg.applyChibi() end
            end)
        d:AddButton({
            Text = "Следующая гифка / арт Чиби",
            Tooltip = "Переключает маскота на следующую анимированную гифку или чиби-арт Эрис.",
            Func = function()
                if UiBg and UiBg.nextChibi then UiBg.nextChibi() end
            end,
        })
    end)
    addToggle(ui, "UiPreviewOn", "Окно превью ВХ", { "UI", "ShowPreview" },
        "Пристыкованное справа окно с живым предпросмотром рамок, HP, скелета и плашек ВХ.",
        function(v)
            if Window and Window.SetPreviewVisible then Window:SetPreviewVisible(v) end
        end)
    addDropdown(ui, "UiThemePreset", "Тема меню", { "UI", "Theme" },
        (Library and Library._themeOrder) or { "Crimson Eris", "Obsidian Dark", "Midnight Violet", "Sakura Night", "Emerald Mint", "Frost Light" },
        "Готовые цветовые темы оформления для всего окна меню (по умолчанию — Crimson Eris).",
        function(v)
            local syncOrLoad = isSyncingUI or (Library and Library._loadingConfig)
            local th = Library and Library.ApplyTheme and Library:ApplyTheme(v, not syncOrLoad)
            if not syncOrLoad and th then
                cfg().UI.UiAccent = th.Accent
                safeSet("UiAccentCol", th.Accent)
            end
        end)
    addColorPicker(ui, "UiAccentCol", "Акцент меню", { "UI", "UiAccent" },
        function(c)
            if Library and Library.SetAccent then Library:SetAccent(c) end
        end)
    ui:AddButton({
        Text = "Выключить всё",
        Tooltip = "Моментально выключает все активные модули (ВХ, эффекты, радар, HUD и мир) без выгрузки самого хаба.",
        Func = function()
            disableAll()
            pcall(function()
                Library:Notify({ Title = "glupost hub", Description = "Все модули выключены", Time = 3 })
            end)
        end,
    })
    regSearch("Выключить всё", "Отключает все активные модули без выгрузки")
    ui:AddButton({
        Text = "Сбросить автоконфиг",
        Tooltip = "Удаляет файл автозагрузки SaveManager и выключает все модули, чтобы при следующем запуске всё точно стартовало с нуля.",
        Func = function()
            pcall(function()
                if isfile and delfile and isfile("glupost_hub/configs/settings/autoload.txt") then
                    delfile("glupost_hub/configs/settings/autoload.txt")
                end
            end)
            disableAll()
            pcall(function()
                Library:Notify({ Title = "Autoload", Description = "Автозагрузка сброшена, всё выключено", Time = 3 })
            end)
        end,
    })
    regSearch("Сбросить автоконфиг (Autoload)", "Удаляет автозагрузку и сбрасывает модули")
    ui:AddButton({
        Text = "Выгрузить скрипт",
        Tooltip = "Полностью останавливает все циклы, удаляет эффекты, чистит Drawing и возвращает стандартную камеру/освещение.",
        Func = function()
            if getgenv_()._GlupostUnload then getgenv_()._GlupostUnload() end
        end,
    })
    regSearch("Выгрузить скрипт", "Полная остановка и выгрузка хаба")
    if Options.MenuKey then Library.ToggleKeybind = Options.MenuKey end

    CUR_GROUP = "Горячие клавиши"
    local kb = Tabs.UI:AddLeftGroupbox("Горячие клавиши")
    kb:AddLabel("ВХ (ESP)"):AddKeyPicker("KeyESP", { Default = "F1", Mode = "Toggle", NoUI = true, Text = "ВХ (ESP)" })
    kb:AddLabel("Тип рамки"):AddKeyPicker("KeyBox", { Default = "F2", Mode = "Toggle", NoUI = true, Text = "Тип рамки" })
    kb:AddLabel("Скелет"):AddKeyPicker("KeySkel", { Default = "F3", Mode = "Toggle", NoUI = true, Text = "Скелет" })
    kb:AddLabel("Мини-радар"):AddKeyPicker("KeyRadar", { Default = "F4", Mode = "Toggle", NoUI = true, Text = "Мини-радар" })
    kb:AddLabel("3-е лицо"):AddKeyPicker("KeyTP", { Default = "F5", Mode = "Toggle", NoUI = true, Text = "3-е лицо" })
    regSearch("Горячие клавиши (F1-F5)", "Бинды ВХ, рамки, скелета, радара и 3-го лица")

    local function applyStylePreset(name, patch)
        local root = cfg()
        for sec, tbl in pairs(patch) do
            if type(tbl) == "table" and type(root[sec]) == "table" then
                for k, v in pairs(tbl) do
                    if type(v) == "table" and type(root[sec][k]) == "table" then
                        for ck, cv in pairs(v) do root[sec][k][ck] = cv end
                    else
                        root[sec][k] = v
                    end
                end
            end
        end
        if not root.SelfChams.Enabled then Fx.destroySelfChams() end
        syncUI()
        applyESPSync()
        resyncChams()
        pcall(function()
            Library:Notify({ Title = "Пресет", Description = "Применён стиль: " .. name, Time = 3 })
        end)
    end

    CUR_GROUP = "Быстрые пресеты стиля"
    local pr = Tabs.UI:AddRightGroupbox("Быстрые пресеты стиля")
    pr:AddButton({
        Text = "Чистый минимум (Minimal)",
        Tooltip = "Аккуратный лёгкий ВХ с уголками, классический прицел, хитмаркер и минимум эффектов для максимального FPS.",
        Func = function()
            applyStylePreset("Clean Minimal", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxGlow = false, NamePlate = false, SkeletonJoints = false, BoxFill = true, FillOpacity = 0.06, Chams = false, Skeleton = false, ShowTracer = false, LookLine = false, DamageNumbers = false },
                Radar = { Enabled = false },
                LookingAlert = { Enabled = false },
                FootstepRings = { Enabled = false },
                Proximity = { Enabled = false },
                ThirdPerson = { Enabled = false },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = false, SpeedLines = false, Accent = Color3.fromRGB(100, 185, 255) },
                Crosshair = { Enabled = true, Style = "Classic", Size = 6, Gap = 3, Dot = true, Dynamic = false, Spin = false, Color = Color3.fromRGB(235, 245, 255) },
                Hitmarker = { Enabled = true },
                Vignette = { LowHP = true, KillFlash = true },
                SelfChams = { Enabled = false },
                Afterimage = { Enabled = false },
                Satellites = { Enabled = false },
                ChinaHat = { Enabled = false },
                PlayerAura = { Enabled = false },
                ParticleTrail = { Enabled = false },
                JumpRings = { Enabled = false },
                AnimeWings = { Enabled = false },
                World = { Preset = "None", SkyPreset = "Auto", Weather = "None", Shaders = false, NoFog = false, FOVEnabled = false, SpeedFOV = false, TimeEnabled = false, Grading = false, AmbientEnabled = false, BloomEnabled = false },
            })
        end,
    })
    regSearch("Пресет: Чистый минимум / Киберпанк / Ледяное стекло / Тактический / Токио Неон / Кровавая луна / Сакура / Годзё / Кицунэ", "Готовые стили оформления и аниме-пресеты")
    local function worldFromPreset(presetName, extra)
        local w = { Preset = presetName }
        local wp, target = WORLD_PRESETS[presetName], cfg().World
        if wp then
            for k, val in pairs(wp) do
                if target[k] ~= nil then w[k] = val end
            end
        end
        if extra then for k, val in pairs(extra) do w[k] = val end end
        return w
    end

    pr:AddButton({
        Text = "Киберпанк (Edgerunner)",
        Tooltip = "Включает Liquid Glass чамсы на себя, шлейф Sandevistan, кибер-корону, 3D-ауру Orbitals, спидометр и атмосферу Cyberpunk.",
        Func = function()
            applyStylePreset("Cyberpunk Edgerunner", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08, Chams = true, ChamsTransparency = 0.5 },
                SelfChams = { Enabled = true, Style = "Liquid Glass", FillTransparency = 0.58, OutlineTransparency = 0.2, IncludeTools = true, FillColor = rgb(120, 225, 255), OutlineColor = rgb(220, 140, 255) },
                Afterimage = { Enabled = true, Style = "Sandevistan", FadeMode = "Glitch", Material = "Neon", ConnectArc = true, SolidGlow = true, TriggerMode = "Moving", Interval = 0.04, Lifetime = 0.48, Transparency = 0.36 },
                ParticleTrail = { Enabled = false },
                AnimeWings = { Enabled = false },
                Satellites = { Enabled = false },
                ChinaHat = { Enabled = true, Shape = "Crown", Style = "Cyber", Size = 1.45, Opacity = 0.65 },
                PlayerAura = { Enabled = true, Shape = "Orbitals", Style = "Cyber", Size = 2.6, Transparency = 0.72, Particles = true, GlowLight = true },
                JumpRings = { Enabled = true, Shape = "Ring", Style = "Cyber", MaxRadius = 5.0, Lifetime = 0.65, Sparks = true },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, Accent = rgb(0, 235, 200) },
                Hitmarker = { Enabled = true, KillEffect = true },
                Vignette = { LowHP = true, KillFlash = true, KillColor = rgb(0, 245, 205) },
                World = worldFromPreset("Cyberpunk", { SkyPreset = "Auto", Weather = "CyberDust", WeatherIntensity = 0.65, SpeedFOV = true, SpeedFOVMax = 16 }),
            })
        end,
    })
    pr:AddButton({
        Text = "Ледяное стекло (Liquid Frost)",
        Tooltip = "Холодная зимняя тема: ледяное стекло на персонаже, звёздная спираль шлейфа Frost, аура Helix, снег и Cold Frost.",
        Func = function()
            applyStylePreset("Liquid Frost", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08, Chams = false },
                SelfChams = { Enabled = true, Style = "Liquid Glass", FillTransparency = 0.55, OutlineTransparency = 0.16, IncludeTools = true, FillColor = rgb(150, 225, 255), OutlineColor = rgb(240, 252, 255) },
                Afterimage = { Enabled = false },
                AnimeWings = { Enabled = false },
                Satellites = { Enabled = false },
                ParticleTrail = { Enabled = true, Mode = "Helix", Pattern = "Starlight", Style = "Frost", Lifetime = 0.55, Width = 0.16, Speed = 1.15, Sparks = true },
                ChinaHat = { Enabled = true, Shape = "Halo", Style = "Aurora", Size = 1.45, Opacity = 0.65 },
                PlayerAura = { Enabled = true, Shape = "Helix", Style = "Aurora", Size = 2.6, Transparency = 0.72, Particles = true, GlowLight = false },
                JumpRings = { Enabled = true, Shape = "Ring", Style = "Aurora", MaxRadius = 4.8, Lifetime = 0.68, Sparks = true },
                Overlay = { Watermark = true, Keybinds = false, TargetHUD = true, Speedometer = false, Accent = rgb(130, 210, 255) },
                World = worldFromPreset("Cold Frost", { SkyPreset = "Auto", Weather = "Snow", WeatherIntensity = 0.7, SpeedFOV = false }),
            })
        end,
    })
    pr:AddButton({
        Text = "Тактический (Awareness)",
        Tooltip = "Боевой набор для контроля карты: скелет, линии взгляда, радар, тревога взгляда, кольца шагов и звук приближения.",
        Func = function()
            applyStylePreset("Tactical Awareness", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.07, Skeleton = true, LookLine = true, ShowTool = true, DamageNumbers = true },
                Radar = { Enabled = true, Size = 152, Range = 200, ShowLookDir = true },
                LookingAlert = { Enabled = true, MaxDistance = 320, Angle = 14, RequireLoS = true },
                FootstepRings = { Enabled = true, MaxDistance = 120, MaxRadius = 3.4, Lifetime = 0.58 },
                Proximity = { Enabled = true, Distance = 85, SpatialSound = true },
                Crosshair = { Enabled = true, Style = "Classic", Size = 6, Gap = 3, Dot = true, Dynamic = true },
                Hitmarker = { Enabled = true },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Accent = Color3.fromRGB(100, 185, 255) },
                Vignette = { LowHP = true, KillFlash = true },
            })
        end,
    })
    pr:AddButton({
        Text = "Токио Неон (Anime FX)",
        Tooltip = "3D-кристалл над головой, аура Galaxy, спутники-кристаллы со шлейфами, Speed Lines, лепестки Sakura и Tokyo Neon.",
        Func = function()
            applyStylePreset("Tokyo Neon Anime FX", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08, DamageNumbers = true },
                SelfChams = { Enabled = true, Style = "Liquid Glass", FillTransparency = 0.55, OutlineTransparency = 0.14, Reflectance = 0.42, IncludeTools = true, FillColor = rgb(110, 215, 255), OutlineColor = rgb(255, 115, 215) },
                Afterimage = { Enabled = false },
                ParticleTrail = { Enabled = false },
                AnimeWings = { Enabled = false },
                ChinaHat = { Enabled = true, Shape = "Crystal", Style = "Cyber", Size = 1.45, Height = 0.65, Opacity = 0.65 },
                PlayerAura = { Enabled = true, Shape = "Galaxy", Style = "Cyber", Size = 2.7, Transparency = 0.7, Particles = true, GlowLight = true },
                Satellites = { Enabled = true, Count = 3, Shape = "Star", Style = "Cyber", Radius = 3.2, Height = 0.8, Speed = 1.5, Size = 0.45, Trail = false },
                JumpRings = { Enabled = true, Shape = "Ring", Style = "Cyber", MaxRadius = 5.0, Lifetime = 0.65, Sparks = true },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, SpeedLines = true, SpeedLinesMinSpeed = 20, SpeedLinesOpacity = 0.65, SpeedLinesColor = rgb(0, 235, 255), Accent = rgb(0, 225, 255) },
                World = worldFromPreset("Tokyo Neon", { SkyPreset = "Auto", Weather = "Sakura", WeatherIntensity = 0.75, SpeedFOV = true, SpeedFOVMax = 15 }),
            })
        end,
    })
    pr:AddButton({
        Text = "Кровавая луна (Crimson)",
        Tooltip = "Агрессивная алая тема: алое стекло на скине, огненный Sandevistan, аура Sigil, спутники-полумесяцы, BloodRain и Crimson Void.",
        Func = function()
            applyStylePreset("Crimson Moon", {
                ESP = { Enabled = true, BoxType = "3D Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.07, DamageNumbers = true },
                SelfChams = { Enabled = true, Style = "Liquid Glass", FillTransparency = 0.58, OutlineTransparency = 0.12, Reflectance = 0.38, IncludeTools = true, FillColor = rgb(255, 65, 85), OutlineColor = rgb(255, 120, 135) },
                Afterimage = { Enabled = true, Style = "Inferno", FadeMode = "Ascend", Material = "Neon", ConnectArc = true, SolidGlow = true, TriggerMode = "Moving", Interval = 0.04, Lifetime = 0.48, Transparency = 0.38 },
                ParticleTrail = { Enabled = false },
                AnimeWings = { Enabled = false },
                ChinaHat = { Enabled = true, Shape = "Crown", Style = "Flame", Size = 1.45, Opacity = 0.65 },
                PlayerAura = { Enabled = true, Shape = "Sigil", Style = "Flame", Size = 2.8, Transparency = 0.72, Particles = true, GlowLight = true },
                Satellites = { Enabled = true, Count = 3, Shape = "Crescent", Style = "Flame", Radius = 3.2, Height = 0.7, Speed = 1.8, Size = 0.45, Trail = false },
                JumpRings = { Enabled = true, Shape = "Ring", Style = "Flame", MaxRadius = 5.2, Lifetime = 0.65, Sparks = true },
                Crosshair = { Enabled = true, Style = "X-Cross", Size = 6, Gap = 4, Dot = true, Color = rgb(255, 90, 110) },
                Hitmarker = { Enabled = true, Style = "Diamond", KillEffect = true, Color = rgb(255, 110, 125), KillColor = rgb(255, 45, 70) },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, Accent = rgb(255, 65, 88) },
                Vignette = { LowHP = true, KillFlash = true, KillColor = rgb(255, 55, 80) },
                World = worldFromPreset("Crimson Void", { SkyPreset = "Auto", Weather = "BloodRain", WeatherIntensity = 0.65, SpeedFOV = true, SpeedFOVMax = 15 }),
            })
        end,
    })
    pr:AddButton({
        Text = "Сакура Закат (Sakura)",
        Tooltip = "Аниме-эстетика: гекса-обруч CyberRing, атомная аура Atom, спутники-сакура, ленты Spiral Halo, сакура-стекло и Sakura Dusk.",
        Func = function()
            applyStylePreset("Sakura Dusk", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08 },
                SelfChams = { Enabled = true, Style = "Sakura", FillTransparency = 0.56, OutlineTransparency = 0.16, Reflectance = 0.38, IncludeTools = true, FillColor = rgb(255, 175, 215), OutlineColor = rgb(255, 240, 248) },
                Afterimage = { Enabled = false },
                ParticleTrail = { Enabled = true, Mode = "Spiral Halo", Pattern = "Starlight", Style = "Sakura", Lifetime = 0.58, Width = 0.16, Speed = 1.1, Sparks = true },
                ChinaHat = { Enabled = true, Shape = "CyberRing", Style = "Sakura", Size = 1.45, Height = 0.55, Opacity = 0.65 },
                PlayerAura = { Enabled = true, Shape = "Atom", Style = "Sakura", Size = 2.7, Transparency = 0.72, Particles = true, GlowLight = true },
                Satellites = { Enabled = true, Count = 3, Shape = "Sakura", Style = "Sakura", Radius = 3.2, Height = 0.8, Speed = 1.4, Size = 0.45, Trail = false },
                JumpRings = { Enabled = true, Shape = "Ring", Style = "Sakura", MaxRadius = 5.0, Lifetime = 0.68, Sparks = true },
                AnimeWings = { Enabled = false },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, SpeedLines = true, SpeedLinesMinSpeed = 22, SpeedLinesOpacity = 0.6, SpeedLinesColor = rgb(255, 170, 215), Accent = rgb(255, 130, 195) },
                World = worldFromPreset("Sakura Dusk", { SkyPreset = "Auto", Weather = "Sakura", WeatherIntensity = 0.78, SpeedFOV = true, SpeedFOVMax = 14 }),
            })
        end,
    })
    pr:AddButton({
        Text = "Годзё Бесконечность (Gojo Infinity)",
        Tooltip = "Аниме-сборка Бесконечности: сфера Domain Sphere, нимб Angel Halo, крылья серафима, карты мага со шлейфами, Shunpo и печать Magic Seal.",
        Func = function()
            applyStylePreset("Gojo Infinity", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08, DamageNumbers = true },
                SelfChams = { Enabled = true, Style = "Gojo Infinity", FillTransparency = 0.56, OutlineTransparency = 0.14, Reflectance = 0.44, IncludeTools = true, FillColor = rgb(85, 195, 255), OutlineColor = rgb(195, 110, 255) },
                Afterimage = { Enabled = true, Style = "Gojo Infinity", FadeMode = "Shunpo", Material = "Neon", ConnectArc = true, SolidGlow = true, TriggerMode = "Moving", Interval = 0.04, Lifetime = 0.45, Transparency = 0.36 },
                ParticleTrail = { Enabled = true, Mode = "Bankai", Pattern = "Slash Arc", Style = "Gojo Infinity", Lifetime = 0.52, Width = 0.16, Speed = 1.35, Sparks = true },
                AnimeWings = { Enabled = true, Shape = "Seraph", Style = "Gojo Infinity", Size = 1.15, FlapSpeed = 1.35, Transparency = 0.18, HideFirstPerson = true },
                ChinaHat = { Enabled = true, Shape = "Angel Halo", Style = "Gojo Infinity", Size = 1.45, Height = 0.55, Opacity = 0.68 },
                PlayerAura = { Enabled = true, Shape = "Domain Sphere", Style = "Gojo Infinity", Size = 2.8, Transparency = 0.7, Particles = true, GlowLight = true },
                Satellites = { Enabled = true, Count = 4, Shape = "Magic Card", Style = "Gojo Infinity", Radius = 3.2, Height = 0.8, Speed = 1.5, Size = 0.45, Trail = true },
                JumpRings = { Enabled = true, Shape = "Magic Seal", Style = "Gojo Infinity", MaxRadius = 5.4, Lifetime = 0.72, Sparks = true },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, SpeedLines = true, SpeedLinesMinSpeed = 20, SpeedLinesOpacity = 0.65, SpeedLinesColor = rgb(95, 200, 255), Accent = rgb(95, 175, 255) },
                World = worldFromPreset("Tokyo Neon", { SkyPreset = "Auto", Weather = "Starfall", WeatherIntensity = 0.7, SpeedFOV = true, SpeedFOVMax = 16 }),
            })
        end,
    })
    pr:AddButton({
        Text = "Девятихвостый (Kitsune / Ki Burst)",
        Tooltip = "Аниме-сборка: 9 хвостов кицунэ, ушки Kitsune Ears, аура Ki Burst, огненные духи Spirit Flame, сакура-ленты и Super Saiyan.",
        Func = function()
            applyStylePreset("Kitsune Ki Burst", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08, DamageNumbers = true },
                SelfChams = { Enabled = true, Style = "Super Saiyan", FillTransparency = 0.56, OutlineTransparency = 0.14, Reflectance = 0.4, IncludeTools = true, FillColor = rgb(255, 215, 70), OutlineColor = rgb(255, 248, 185) },
                Afterimage = { Enabled = true, Style = "Super Saiyan", FadeMode = "Shunpo", Material = "Neon", ConnectArc = false, SolidGlow = true, TriggerMode = "Dash/Air", Interval = 0.04, Lifetime = 0.45, Transparency = 0.34 },
                ParticleTrail = { Enabled = true, Mode = "Nine-Tails", Pattern = "Chakra", Style = "Super Saiyan", Lifetime = 0.58, Width = 0.18, Speed = 1.25, Sparks = true },
                AnimeWings = { Enabled = true, Shape = "Nine Tails", Style = "Super Saiyan", Size = 1.2, FlapSpeed = 1.5, Transparency = 0.16, HideFirstPerson = true },
                ChinaHat = { Enabled = true, Shape = "Kitsune Ears", Style = "Super Saiyan", Size = 1.35, Height = 0.65, Opacity = 0.72 },
                PlayerAura = { Enabled = true, Shape = "Ki Burst", Style = "Super Saiyan", Size = 2.9, Transparency = 0.68, Particles = true, GlowLight = true },
                Satellites = { Enabled = true, Count = 4, Shape = "Spirit Flame", Style = "Super Saiyan", Radius = 3.2, Height = 0.7, Speed = 1.7, Size = 0.45, Trail = true },
                JumpRings = { Enabled = true, Shape = "Sakura", Style = "Super Saiyan", MaxRadius = 5.4, Lifetime = 0.7, Sparks = true },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, SpeedLines = true, SpeedLinesMinSpeed = 18, SpeedLinesOpacity = 0.7, SpeedLinesColor = rgb(255, 225, 85), Accent = rgb(255, 195, 55) },
                World = worldFromPreset("Sakura Dusk", { SkyPreset = "Auto", Weather = "Sakura", WeatherIntensity = 0.75, SpeedFOV = true, SpeedFOVMax = 16 }),
            })
        end,
    })

    CUR_GROUP = "Кастомный фон UI"
    local bg = Tabs.UI:AddRightGroupbox("Кастомный фон UI")
    addToggle(bg, "UiBgOn", "Включить фон UI", { "UI", "BgEnabled" },
        "Ставит картинку на фон окна меню (по умолчанию Эрис Грейрат) и делает панели полупрозрачными.",
        function(v)
            if v and not isSyncingUI then UiBg.clearFailures() end
            UiBg.apply()
        end)
    withDep(bg, "UiBgOn", true, function(d)
        addInput(d, "UiBgId", "ID, URL или eris:default", { "UI", "BgId" }, "https://..., ID или eris:default",
            "По умолчанию стоит арт Эрис Грейрат (можно также ввести eris:default, Roblox ID, rbxassetid://... или любую прямую ссылку на PNG/JPG/WEBP).",
            function(v)
                if not isSyncingUI then UiBg.clearFailures() end
                local norm = UiBg.normalizeId(v)
                if norm and norm ~= v then
                    cfg().UI.BgId = norm
                    safeSet("UiBgId", norm)
                end
                UiBg.apply()
            end)
        addSlider(d, "UiBgOpacity", "Яркость картинки", { "UI", "BgOpacity" }, 0.05, 1.0, 2,
            "Насколько ярко картинка видна на фоне окна меню.",
            function() UiBg.apply() end)
        addSlider(d, "UiBgPanelOp", "Плотность панелей", { "UI", "BgPanelOpacity" }, 0.15, 0.95, 2,
            "Прозрачность внутренних секций и карточек: чем ниже, тем лучше видно фон за текстом.",
            function() UiBg.apply() end)
        addDropdown(d, "UiBgScale", "Режим масштаба", { "UI", "BgScale" }, { "Smart Cover", "Crop", "Fit", "Stretch", "Tile" },
            "Smart Cover — точное заполнение без искажений с фокусом и зумом; Crop — стандартная обрезка; Fit — целиком в окне; Stretch — растянуть; Tile — плиткой.",
            function() UiBg.apply() end)
        addDropdown(d, "UiBgAlign", "Фокус кадра", { "UI", "BgAlign" }, { "Верх (Лица)", "Центр", "Низ" },
            "Сдвиг кадра по вертикали для Smart Cover / Crop — чтобы лица персонажей не обрезались сверху.",
            function() UiBg.apply() end)
        addSlider(d, "UiBgZoom", "Зум картинки", { "UI", "BgZoom" }, 1.0, 2.0, 2,
            "Дополнительное увеличение картинки без появления пустых полей по краям.",
            function() UiBg.apply() end)
        addColorPicker(d, "UiBgTint", "Оттенок фона", { "UI", "BgTint" }, function() UiBg.apply() end)
        d:AddButton({
            Text = "Следующий арт Эрис",
            Tooltip = "Переключает фон на следующий арт Эрис Грейрат.",
            Func = function()
                UiBg.nextErisArt()
            end,
        })
        d:AddButton({
            Text = "Фон и тема Эрис по умолчанию",
            Tooltip = "Возвращает стандартный арт Эрис Грейрат и полную тему Crimson Eris.",
            Func = function()
                UiBg.resetDefault()
            end,
        })
        d:AddButton({
            Text = "Сбросить фон",
            Tooltip = "Выключает и очищает кастомную картинку фона.",
            Func = function()
                cfg().UI.BgEnabled = false
                cfg().UI.BgId = ""
                UiBg.clearFailures()
                safeSet("UiBgOn", false)
                safeSet("UiBgId", "")
                UiBg.apply()
            end,
        })
    end)
end

if SaveManager then pcall(function()
    SaveManager:SetLibrary(Library) SaveManager:SetFolder("glupost_hub/configs")
    SaveManager:IgnoreThemeSettings() SaveManager:SetIgnoreIndexes({ "MenuKey", "HelpTopic", "HelpSearch", "ConfigName", "ConfigList" })
    SaveManager:BuildConfigSection(Tabs.UI) SaveManager:LoadAutoloadConfig()
end) end
do
    local p = cfg()
    if p.ESP.BoxType == "Bracket" then p.ESP.BoxType = "3D Corner" end
    local satMap = {
        ["Cyber Drone"] = "Star", Shard = "Star", Seraph = "Sakura", Crystal = "Lotus",
        Lantern = "Clover", Blade = "Crescent", Disc = "Snowflake", Diamond = "Star", Ring = "Planet", Orb = "Planet",
    }
    if satMap[p.Satellites.Shape] then p.Satellites.Shape = satMap[p.Satellites.Shape] end
    local scMap = { Glass = "Liquid Glass", ["Energy Rim"] = "Liquid Glass", Scanline = "Liquid Glass", ForceField = "Liquid Glass", Pulse = "Liquid Glass" }
    if scMap[p.SelfChams.Style] then p.SelfChams.Style = scMap[p.SelfChams.Style] end
    if Library and Library._legacyThemes and Library._legacyThemes[p.UI.Theme] then
        p.UI.Theme = Library._legacyThemes[p.UI.Theme]
    end
    if not (Library and Library._themes and Library._themes[p.UI.Theme]) then p.UI.Theme = "Crimson Eris" end
    if not p.UI.BgScale or p.UI.BgScale == "" then p.UI.BgScale = "Smart Cover" end
    if not p.UI.BgAlign or p.UI.BgAlign == "" then p.UI.BgAlign = "Верх (Лица)" end
    if type(p.UI.BgZoom) ~= "number" or p.UI.BgZoom < 1 then p.UI.BgZoom = 1.0 end
    if not p.UI.BgFxMode or p.UI.BgFxMode == "" then p.UI.BgFxMode = "Смешанный" end
    if type(p.UI.UiScale) ~= "number" or p.UI.UiScale < 0.8 or p.UI.UiScale > 1.3 then p.UI.UiScale = 1.00 end
    if p.UI.MenuBlur == nil then p.UI.MenuBlur = true end
    if p.UI.UiSounds == nil then p.UI.UiSounds = true end
    if p.UI.MiniButton == nil then p.UI.MiniButton = true end
    if p.UI.ChibiEris == nil then p.UI.ChibiEris = true end
    if type(p.UI.ChibiId) ~= "string" or p.UI.ChibiId == "" then p.UI.ChibiId = "eris:chibi" end
    if typeof(p.UI.UiAccent) ~= "Color3" then
        p.UI.UiAccent = (Library and Library._themes and Library._themes[p.UI.Theme] and Library._themes[p.UI.Theme].Accent) or rgb(242, 66, 94)
    end
    if not p.Aimbot.AimMode or p.Aimbot.AimMode == "" then p.Aimbot.AimMode = "Авто (Auto)" end
    if type(p.Aimbot.MouseSens) ~= "number" or p.Aimbot.MouseSens <= 0 then p.Aimbot.MouseSens = 1.00 end
    if not p.Aimbot.SilentKeyMode or p.Aimbot.SilentKeyMode == "" then
        p.Aimbot.SilentKeyMode = (p.Aimbot.SilentAlways == false) and "Зажатие (Hold)" or "Всегда (Always)"
    end
    if type(p.Aimbot.SilentFOV) ~= "number" then p.Aimbot.SilentFOV = 180 end
    if p.Aimbot.SilentShowFOV == nil then p.Aimbot.SilentShowFOV = true end
    if typeof(p.Aimbot.SilentFOVColor) ~= "Color3" then p.Aimbot.SilentFOVColor = rgb(105, 235, 255) end
    if not p.Aimbot.SilentTargetPart or p.Aimbot.SilentTargetPart == "" then p.Aimbot.SilentTargetPart = "Как в Аимботе" end
    if p.Aimbot.SilentTeamCheck == nil then p.Aimbot.SilentTeamCheck = true end
    if p.Aimbot.SilentWallCheck == nil then p.Aimbot.SilentWallCheck = true end
    if not p.Aimbot.SilentMethod or p.Aimbot.SilentMethod == "" then p.Aimbot.SilentMethod = "Авто (Все)" end
    if type(p.Aimbot.SilentHitChance) ~= "number" then p.Aimbot.SilentHitChance = 100 end
    if p.Aimbot.SilentAlways == nil then p.Aimbot.SilentAlways = true end
    if p.Aimbot.SilentAutoFire == nil then p.Aimbot.SilentAutoFire = false end
    if type(p.Aimbot.SilentFireRate) ~= "number" then p.Aimbot.SilentFireRate = 0.10 end
    if not p.Aimbot.PredictMode or p.Aimbot.PredictMode == "" then p.Aimbot.PredictMode = "Авто (Auto)" end
    if type(p.Aimbot.AutoPredictScale) ~= "number" or p.Aimbot.AutoPredictScale <= 0 then p.Aimbot.AutoPredictScale = 1.00 end
    if type(p.Aimbot.ManualPredict) ~= "number" then p.Aimbot.ManualPredict = 0.125 end
    if type(p.Aimbot.PredictYMult) ~= "number" then p.Aimbot.PredictYMult = 1.00 end
    if type(p.Aimbot.PredictDistScale) ~= "number" then p.Aimbot.PredictDistScale = 0.25 end
    if type(p.Aimbot.BulletSpeed) ~= "number" then p.Aimbot.BulletSpeed = 0 end
    if type(p.Aimbot.PredictGravity) ~= "number" then p.Aimbot.PredictGravity = 0.00 end
    if p.Aimbot.PredictResolver == nil then p.Aimbot.PredictResolver = true end
    if p.Aimbot.ShowPredictDot == nil then p.Aimbot.ShowPredictDot = true end
    if p.World.Fullbright == nil then p.World.Fullbright = false end
    if type(p.World.FullbrightLevel) ~= "number" or p.World.FullbrightLevel < 1 then p.World.FullbrightLevel = 2.0 end
    if p.World.NoShadows == nil then p.World.NoShadows = false end
    if p.World.NoEffects == nil then p.World.NoEffects = false end
    if p.World.ExposureEnabled == nil then p.World.ExposureEnabled = false end
    if type(p.World.Exposure) ~= "number" then p.World.Exposure = 0.30 end
    if type(p.Movement) ~= "table" then p.Movement = {} end
    if p.Movement.FlyEnabled == nil then p.Movement.FlyEnabled = false end
    if not p.Movement.FlyMode or p.Movement.FlyMode == "" then p.Movement.FlyMode = "Физика (Velocity)" end
    if type(p.Movement.FlySpeed) ~= "number" then p.Movement.FlySpeed = 52 end
    if p.Movement.FlyNoClip == nil then p.Movement.FlyNoClip = true end
    if p.Movement.FlyBoost == nil then p.Movement.FlyBoost = true end
    if type(p.Movement.FlyBoostMult) ~= "number" then p.Movement.FlyBoostMult = 1.8 end
    if p.Movement.FlySmooth == nil then p.Movement.FlySmooth = true end
    if p.Movement.SpeedEnabled == nil then p.Movement.SpeedEnabled = false end
    if not p.Movement.SpeedMode or p.Movement.SpeedMode == "" then p.Movement.SpeedMode = "WalkSpeed (Стандарт)" end
    if type(p.Movement.SpeedValue) ~= "number" then p.Movement.SpeedValue = 32 end
    if p.Movement.TPSpeedEnabled == nil then p.Movement.TPSpeedEnabled = false end
    if type(p.Movement.TPSpeedValue) ~= "number" then p.Movement.TPSpeedValue = 36 end
    if p.Movement.TPWallCheck == nil then p.Movement.TPWallCheck = true end
    if p.Movement.NoClip == nil then p.Movement.NoClip = false end
    if p.Movement.InfJump == nil then p.Movement.InfJump = false end
    if p.Movement.JumpEnabled == nil then p.Movement.JumpEnabled = false end
    if type(p.Movement.JumpPower) ~= "number" then p.Movement.JumpPower = 75 end
    if p.Movement.GravityEnabled == nil then p.Movement.GravityEnabled = false end
    if type(p.Movement.Gravity) ~= "number" then p.Movement.Gravity = 196.2 end
    if p.Movement.BhopEnabled == nil then p.Movement.BhopEnabled = false end
    if p.Movement.BhopRequireSpace == nil then p.Movement.BhopRequireSpace = true end
    if not p.Movement.BhopTiming or p.Movement.BhopTiming == "" then p.Movement.BhopTiming = "Точный (Frame-Perfect)" end
    if not p.Movement.BhopStrafeMode or p.Movement.BhopStrafeMode == "" then p.Movement.BhopStrafeMode = "По мыши (Mouse Turn)" end
    if type(p.Movement.BhopStrafeSens) ~= "number" then p.Movement.BhopStrafeSens = 0.008 end
    if type(p.Movement.BhopZigzagFreq) ~= "number" then p.Movement.BhopZigzagFreq = 3.2 end
    if type(p.Movement.BhopZigzagTurn) ~= "number" then p.Movement.BhopZigzagTurn = 1.6 end
    if p.Movement.BhopTapSpace == nil then p.Movement.BhopTapSpace = false end
    if p.Movement.BhopReleaseW == nil then p.Movement.BhopReleaseW = false end
    if p.Movement.BhopEdgeJump == nil then p.Movement.BhopEdgeJump = false end
    if p.Movement.DashEnabled == nil then p.Movement.DashEnabled = false end
    if type(p.Movement.DashPower) ~= "number" then p.Movement.DashPower = 68 end
    if type(p.Movement.DashCooldown) ~= "number" then p.Movement.DashCooldown = 0.8 end
    if p.Movement.ClickTPEnabled == nil then p.Movement.ClickTPEnabled = false end
    if not p.Movement.ClickTPMode or p.Movement.ClickTPMode == "" then p.Movement.ClickTPMode = "По клавише (T)" end
    if p.Movement.SpiderEnabled == nil then p.Movement.SpiderEnabled = false end
    if type(p.Movement.SpiderSpeed) ~= "number" then p.Movement.SpiderSpeed = 32 end
    if p.Movement.AntiVoid == nil then p.Movement.AntiVoid = false end
    if p.Movement.NoSlowdown == nil then p.Movement.NoSlowdown = false end
end
end

local function cleanup()
    if cleaned then return end
    cleaned, isUnloaded = true, true

    for _, c in pairs(connections) do for _, conn in pairs(c) do safeDestroy(conn) end end
    table.clear(connections)

    for _, d in pairs(playersData) do destroyAll(d) end
    table.clear(playersData)
    table.clear(renderData)
    table.clear(chamsCandidates)
    table.clear(chamsAllowed)

    destroyObjects()
    destroyDamagePopups()
    restoreTags()
    getgenv_().GlupostObjects = nil

    Fx.destroySelfChams()
    Fx.clearLocalEffects()

    for _, p in pairs(POOLS) do
        for _, o in ipairs(p.free) do safeDestroy(o) end
        table.clear(p.free)
    end

    for _, o in pairs(overlayObjs) do safeDestroy(o) end
    table.clear(overlayObjs)

    Aware.cleanup()
    Aimbot.cleanup()
    Movement.cleanup()
    ThirdPerson.restore()
    WorldMod.restore()
    if UiBg and UiBg.destroy then UiBg.destroy() end

    for _, c in ipairs({ renderConn, inputBeginConn, inputChangedConn, inputEndedConn, playerAddedConn, playerRemovingConn }) do
        safeDestroy(c)
    end

    getgenv_()._GlupostHubActive = false
end

getgenv_()._GlupostUnload = function()
    cleanup()
    pcall(function() Library:Unload() end)
    getgenv_()._GlupostUnload = nil
end
Library:OnUnload(cleanup)

local function notify(title, text)
    pcall(function() Library:Notify({ Title = title, Description = text, Time = 3 }) end)
end

for _, p in ipairs(Players:GetPlayers()) do setupPlayer(p) end

playerAddedConn = Players.PlayerAdded:Connect(function(plr)
    setupPlayer(plr)
    if cfg().Misc.JoinLeave then notify("Зашёл", plr.DisplayName .. " (@" .. plr.Name .. ")") end
end)

playerRemovingConn = Players.PlayerRemoving:Connect(function(plr)
    if cfg().Misc.JoinLeave then notify("Вышел", plr.DisplayName .. " (@" .. plr.Name .. ")") end
    if connections[plr] then for _, c in pairs(connections[plr]) do safeDestroy(c) end connections[plr] = nil end
    if playersData[plr] then destroyAll(playersData[plr]) playersData[plr] = nil end
    renderData[plr] = nil
end)

local function matchesBind(input, optIdx, fallback)
    local o = Library and Library.Options and Library.Options[optIdx]
    local key = o and o.Value
    if key == "None" then return false end
    if type(key) ~= "string" or key == "" then key = fallback end
    if input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode.Name == key then return true end
    if (key == "MB1" or key == "MouseButton1") and input.UserInputType == Enum.UserInputType.MouseButton1 then return true end
    if (key == "MB2" or key == "MouseButton2") and input.UserInputType == Enum.UserInputType.MouseButton2 then return true end
    if (key == "MB3" or key == "MouseButton3") and input.UserInputType == Enum.UserInputType.MouseButton3 then return true end
    return false
end

inputBeginConn = UIS.InputBegan:Connect(function(input, gp)
    if isUnloaded or UIS:GetFocusedTextBox() or (Library and Library._listeningKey) then return end
    Movement.onInputBegan(input)
    if cfg().Aimbot.Enabled and cfg().Aimbot.KeyMode == "Переключение (Toggle)" and not (Library and Library._window and Library._window._visible) then
        if (not gp or input.UserInputType ~= Enum.UserInputType.MouseButton1) and matchesBind(input, "KeyAim", "LeftShift") then
            Aimbot.toggleState()
        end
    end
    if cfg().Aimbot.SilentAim and cfg().Aimbot.SilentKeyMode == "Переключение (Toggle)" and not (Library and Library._window and Library._window._visible) then
        if (not gp or input.UserInputType ~= Enum.UserInputType.MouseButton1) and matchesBind(input, "KeySilent", "E") then
            Aimbot.toggleSilentState()
        end
    end
    if gp then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 and cfg().Overlay.DragHUD then
        local mp = UIS:GetMouseLocation()
        for _, id in ipairs({ "th", "radar", "kb" }) do
            local r = hudState.rects[id]
            if r and mp.X >= r.x and mp.X <= r.x + r.w and mp.Y >= r.y and mp.Y <= r.y + r.h then
                hudState.drag = id
                hudState.offX = mp.X - r.x
                hudState.offY = mp.Y - r.y
                return
            end
        end
    end
    if matchesBind(input, "KeyESP", "F1") then
        cfg().ESP.Enabled = not cfg().ESP.Enabled safeSet("EspOn", cfg().ESP.Enabled)
    elseif matchesBind(input, "KeyBox", "F2") then
        local t = { "2D", "Corner", "3D Corner", "3D" }
        local i = (table.find(t, cfg().ESP.BoxType) or 1) % 4 + 1
        cfg().ESP.BoxType = t[i] safeSet("BoxType", t[i])
    elseif matchesBind(input, "KeySkel", "F3") then
        cfg().ESP.Skeleton = not cfg().ESP.Skeleton safeSet("ShowSk", cfg().ESP.Skeleton)
    elseif matchesBind(input, "KeyRadar", "F4") then
        cfg().Radar.Enabled = not cfg().Radar.Enabled safeSet("RadarOn", cfg().Radar.Enabled)
    elseif matchesBind(input, "KeyTP", "F5") then
        cfg().ThirdPerson.Enabled = not cfg().ThirdPerson.Enabled safeSet("TpOn", cfg().ThirdPerson.Enabled)
    elseif matchesBind(input, "KeyFly", "X") then
        local m = cfg().Movement
        m.FlyEnabled = not m.FlyEnabled
        safeSet("MovFlyOn", m.FlyEnabled)
    elseif matchesBind(input, "KeyNoClip", "N") then
        local m = cfg().Movement
        m.NoClip = not m.NoClip
        safeSet("MovNoClipOn", m.NoClip)
    elseif matchesBind(input, "KeyDash", "C") then
        Movement.triggerDash()
    elseif cfg().Movement.ClickTPEnabled and cfg().Movement.ClickTPMode == "По клавише (T)" and matchesBind(input, "KeyClickTP", "T") then
        Movement.triggerClickTP()
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 and cfg().Movement.ClickTPEnabled and cfg().Movement.ClickTPMode == "Ctrl + ЛКМ"
        and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then
        Movement.triggerClickTP()
    end
end)

inputChangedConn = UIS.InputChanged:Connect(function(input, gp)
    if isUnloaded then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement and hudState.drag and cfg().Overlay.DragHUD then
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or v2(1920, 1080)
        local mp = UIS:GetMouseLocation()
        local nx, ny = mp.X - hudState.offX, mp.Y - hudState.offY
        if hudState.drag == "radar" then
            local half = (cfg().Radar.Size or 148) * 0.5
            cfg().Radar.PosX = clamp(nx + half, half + 6, vp.X - half - 6)
            cfg().Radar.PosY = clamp(ny + half, half + 6, vp.Y - half - 6)
        elseif hudState.drag == "th" then
            cfg().Overlay.TargetHUDX = clamp(nx, 6, max(6, vp.X - 242))
            cfg().Overlay.TargetHUDY = clamp(ny, 6, max(6, vp.Y - 82))
        elseif hudState.drag == "kb" then
            local r = hudState.rects.kb
            local kh = r and r.h or 60
            cfg().Overlay.KeybindsX = clamp(nx, 6, max(6, vp.X - 192))
            cfg().Overlay.KeybindsY = clamp(ny, 6, max(6, vp.Y - kh - 6))
        end
        return
    end
    if not gp and input.UserInputType == Enum.UserInputType.MouseWheel then
        local T = cfg().ThirdPerson
        if T.Enabled and T.ScrollZoom then
            local delta = input.Position.Z > 0 and -2 or 2
            T.Distance = clamp((T.Distance or 9) + delta, 2, 26)
            safeSet("TpDist", T.Distance)
        end
    end
end)

inputEndedConn = UIS.InputEnded:Connect(function(input)
    Movement.onInputEnded(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        hudState.drag = nil
    end
end)

local run
do
    local errCount = 0
    run = function(name, fn, ...)
        local ok, err = pcall(fn, ...)
        if not ok and errCount < 8 then
            errCount += 1
            warn("[glupost] " .. name .. ": " .. tostring(err))
        end
    end
end

renderConn = RunService.RenderStepped:Connect(function(dt)
    if isUnloaded then return end

    local cam = workspace.CurrentCamera
    if not cam then return end
    cameraCF, cameraPos = cam.CFrame, cam.CFrame.Position

    updateRainbow()
    trackFPS(dt)
    GuiOcclude.beginFrame()

    run("world", WorldMod.update, dt)
    run("movement", Movement.update, dt)
    run("third person", ThirdPerson.update)
    run("aimbot", Aimbot.update, dt)
    run("self chams", Fx.updateSelfChams)
    run("local effects", Fx.updateLocalEffects, dt)
    run("proximity alert", Aware.updateProximityAlert)
    run("keybinds hud", HUD.updateKeybindsHUD)
    run("radar", updateRadarFrame)
    run("esp", updateESP, dt)
    run("looking alert", Aware.updateLookingAlert)
    run("footstep rings", Aware.updateFootstepRings)
    run("objects", updateObjects)
    run("tags", updateDefaultTags)
    run("vignette", HUD.updateVignette, dt)
    run("speed lines", HUD.updateSpeedLines, dt)
    run("crosshair", HUD.updateCrosshair, dt)
    run("hitmarker", HUD.updateHitmarker)
    run("speedometer", HUD.updateSpeedometer)
    run("target hud", HUD.updateTargetHUD, dt)
    run("watermark", HUD.updateWatermark)

    if Window and Window._visible and Tabs then
        local tDot = clock()
        if tDot - (ticks.dot or 0) >= 0.25 then
            ticks.dot = tDot
            local p = cfg()
            if Tabs.ESP and Tabs.ESP.SetActiveDot then Tabs.ESP:SetActiveDot(p.ESP.Enabled) end
            if Tabs.Aimbot and Tabs.Aimbot.SetActiveDot then Tabs.Aimbot:SetActiveDot(p.Aimbot.Enabled or p.Aimbot.SilentAim) end
            if Tabs.Movement and Tabs.Movement.SetActiveDot then
                local m = p.Movement
                Tabs.Movement:SetActiveDot(m.FlyEnabled or m.SpeedEnabled or m.TPSpeedEnabled or m.NoClip or m.InfJump or m.JumpEnabled or m.GravityEnabled or m.BhopEnabled or m.DashEnabled or m.ClickTPEnabled or m.SpiderEnabled or m.AntiVoid or m.NoSlowdown)
            end
            if Tabs.SelfFX and Tabs.SelfFX.SetActiveDot then
                Tabs.SelfFX:SetActiveDot(p.SelfChams.Enabled or p.Afterimage.Enabled or p.ParticleTrail.Enabled or p.ChinaHat.Enabled or p.PlayerAura.Enabled or p.Satellites.Enabled or p.JumpRings.Enabled or p.AnimeWings.Enabled)
            end
            if Tabs.Overlay and Tabs.Overlay.SetActiveDot then
                Tabs.Overlay:SetActiveDot(p.Overlay.Watermark or p.Overlay.Keybinds or p.Overlay.TargetHUD or p.Overlay.Speedometer or p.Overlay.SpeedLines or p.Crosshair.Enabled or p.Hitmarker.Enabled or p.Vignette.LowHP or p.Vignette.KillFlash)
            end
            if Tabs.Awareness and Tabs.Awareness.SetActiveDot then
                Tabs.Awareness:SetActiveDot(p.Radar.Enabled or p.LookingAlert.Enabled or p.FootstepRings.Enabled or p.Proximity.Enabled)
            end
            if Tabs.World and Tabs.World.SetActiveDot then
                local w = p.World
                Tabs.World:SetActiveDot(p.ThirdPerson.Enabled or w.NoFog or w.Fullbright or w.NoShadows or w.NoEffects or w.ExposureEnabled or w.TimeEnabled or w.FOVEnabled or w.SpeedFOV or w.Weather ~= "None" or w.Preset ~= "None" or w.Shaders or w.AmbientEnabled or w.Grading or w.BloomEnabled)
            end
            if Tabs.Objects and Tabs.Objects.SetActiveDot then Tabs.Objects:SetActiveDot(p.Objects.Enabled) end
        end
    end
end)

syncUI()
applyESPSync()
local autoNotice = ""
pcall(function()
    if isfile and readfile and isfile("glupost_hub/configs/settings/autoload.txt") then
        local n = readfile("glupost_hub/configs/settings/autoload.txt"):match("^%s*(.-)%s*$")
        if n and n ~= "" and n ~= "none" then
            autoNotice = " (автоконфиг: " .. n .. ")"
        end
    end
end)
Library:Notify({ Title = "glupost hub", Description = VERSION .. " загружен" .. autoNotice, Time = 4 })
print("[glupost hub] " .. VERSION .. " загружен" .. autoNotice)
