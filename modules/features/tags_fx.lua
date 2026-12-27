local TagsFX = (function()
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

return {
    update = updateDefaultTags,
    restore = restoreTags,
}
end)()

