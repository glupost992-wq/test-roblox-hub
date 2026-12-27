local playersData, connections, renderData = {}, {}, {}
local isUnloaded, cleaned = false, false
local ticks = { val = 0, txt = 0, pool = 0, wm = 0, mod = 0, tags = 0, dot = 0, esp = Profile.ESP.Enabled, poolUsed = 0, prioRd = nil, rawRayDepth = 0 }

local cameraCF, cameraPos = cfNew(), v3()
local fps = 60
local rainbow = Color3.new(1, 0, 0)

local Conns = {}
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

C.KEYCLS = {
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
C.ZI = {
    fill = 1, fillgrad = 1, fill3d = 1, outline = 2, lines3dbg = 2, linesglow = 2, fillbar = 2,
    hpbdr = 3, hpbg = 3, hp3dbdr = 3, hp3dbg = 3, tracerbg = 3, tracerglow = 3, skeletonbg = 3, skeletonglow = 3, lookglow = 3, arrowbg = 3, priomarkbg = 3,
    hptrail = 4, hp3dtrail = 4, lines = 4, corners = 4, lines3d = 4, skeleton = 4, look = 4, tracer = 4, arrows = 4, arrowtri = 4, headdotring = 4, priomark = 4, radarbg = 4,
    hpfill = 5, hpgloss = 5, hp3dfill = 5, hp3dgloss = 5, headdot = 5, lookdot = 5, lookring = 5, skeljoints = 5, tracerdot = 5, tracerring = 5, arrowglow = 5, radar = 5, radarlook = 5, namebg = 5, toolbg = 5,
    hpticks = 6, hp3dticks = 6, headdotcross = 6, namebar = 6, namepin = 6, namepindot = 6, toolbar = 6,
    texts = 7, radarprio = 7,
}

local function newObj(key)
    local o = poolGet(C.KEYCLS[key])
    local z = C.ZI[key]
    if z then pcall(function() o.ZIndex = z end) end
    return o
end

