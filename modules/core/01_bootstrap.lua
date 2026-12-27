local getgenv_ = getgenv or function() return shared end

if getgenv_()._GlupostUnload then pcall(getgenv_()._GlupostUnload) end
if getgenv_()._GlupostScreenGui then
    pcall(function() getgenv_()._GlupostScreenGui:Destroy() end)
    getgenv_()._GlupostScreenGui = nil
end
getgenv_()._GlupostHubActive = false

do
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

local VERSION = "v21.0.0"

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
    VALIDATE_INTERVAL = 0.08,
    TEXT_INTERVAL     = 0.05,
    POOL_STAT         = 0.5,
    WATERMARK_TICK    = 0.25,
    MAX_CHAMS         = 48,
    HAT_SEGMENTS      = 16,
    RING_SEGMENTS     = 24,
    STEP_SEGMENTS     = 16,
    MAX_JUMP_RINGS    = 6,
    MAX_DMG_POPUPS    = 24,
    GETHUI            = gethui,
    GRAY              = Color3.fromRGB(205, 205, 205),
    TOOL_COLOR        = Color3.fromRGB(150, 200, 255),
    HP_RED            = Color3.fromRGB(255, 65, 75),
    HP_GREEN          = Color3.fromRGB(70, 255, 130),
    FONTS             = { UI = 0, System = 1, Plex = 2, Monospace = 3 },
    SOUND_PRESETS     = {
        ["Ping (Classic)"] = "rbxassetid://12221990",
        ["Notification"]   = "rbxassetid://4590657391",
        ["UI Beep"]        = "rbxassetid://12221967",
        ["Bass Thump"]     = "rbxassetid://12221831",
        ["Snap"]           = "rbxassetid://12222140",
        ["Hit"]            = "rbxassetid://12222046",
    },
    HAS_RCF           = false,
}

local BLACK      = Color3.new(0, 0, 0)
local WHITE      = Color3.new(1, 1, 1)

C.WORLD_PRESETS = {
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

local function healthColor(p) return C.HP_RED:Lerp(C.HP_GREEN, clamp(p, 0, 1)) end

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

C.HAS_RCF = pcall(function()
    local p = Instance.new("Part")
    local _ = p:GetRenderCFrame()
    p:Destroy()
end)
local function partCF(p)
    if C.useRCF then return p:GetRenderCFrame() end
    return p.CFrame
end
local function partPos(p)
    if C.useRCF then return p:GetRenderCFrame().Position end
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
    if char:IsA("Model") then
        local anyPart = char:FindFirstChildWhichIsA("BasePart", true)
        if anyPart then return anyPart end
    end
    return nil
end

