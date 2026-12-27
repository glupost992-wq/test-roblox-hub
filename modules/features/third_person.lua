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

