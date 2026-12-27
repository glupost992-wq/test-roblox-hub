local visParams = RaycastParams.new()
do
    local okFilter = pcall(function()
        visParams.FilterType = Enum.RaycastFilterType.Exclude
    end)
    if not okFilter then
        pcall(function() visParams.FilterType = Enum.RaycastFilterType.Blacklist end)
    end
end
local visIgnore = {}

local origWsRaycast = workspace and workspace.Raycast
local function rawRay(origin, dir, params)
    ticks.rawRayDepth += 1
    local ok, res = pcall(origWsRaycast or workspace.Raycast, workspace, origin, dir, params)
    ticks.rawRayDepth -= 1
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

