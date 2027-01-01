local Aimbot = (function()
    local UP_AXIS = v3(0, 1, 0)
    local FALLBACK_RIGHT = v3(1, 0, 0)
    local NEAREST_CANDIDATES = { "Head", "UpperTorso", "Torso", "Chest", "HumanoidRootPart" }
    local AIM_BIND_NAME = "GlupostAimActuation"

    local aimTarget = nil
    local visState = {
        fovOut = nil, fovMain = nil, fovGlow = nil, fovFill = nil, fovSegs = {}, fovArcs = {}, fovCross = {},
        sFovOut = nil, sFovMain = nil, sFovGlow = nil, sFovFill = nil, sFovSegs = {}, sFovArcs = {}, sFovCross = {},
        tgtOut = {}, tgtMain = {}, tgtRingOut = nil, tgtRing = nil, tgtFill = nil, tgtLbl = nil,
        tracerOut = nil, tracerMain = nil, tracerDotOut = nil, tracerDot = nil,
        predLineOut = nil, predLine = nil, predDotOut = nil, predDot = nil, predRingOut = nil, predRing = nil,
        lastFireInput = 0,
        pendingManualBurst = false,
        m1Down = false,
        autoHeldM1 = false,
        autoPressAt = 0,
        autoReleaseAt = 0,
        checkingPhysM1 = false,
        m1PressWorks = nil,
        vuHeld = false,
        m1InputObj = nil,
        rotAngle = 0,
        lastFrame = 0,
        lastTargetPart = nil,
        lockAnimAt = 0,
        lastShotAt = 0,
        recoilAnchorPitch = nil,
        recoilAnchorYaw = nil,
        recoilFrameAt = 0,
        recoilBindActive = false,
        recoilRsConn = nil,
        syntheticClick = false,
        vimSvc = nil,
        vimHeld = false,
    }
    local aimStartTime = 0
    local lastPause = 0
    local driftPhase = 0
    local jitterTime = 0
    local lastFire = 0
    local lastSilentFire = 0
    local lagUntil = 0
    local nextLagCheck = 0
    local overshootUntil = 0
    local errAngleVal, errUntil, nextErrRoll = 0, 0, 0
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
        targetChar = nil,
        aimLocalOffset = nil,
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
        lastRollShotAt = 0,
        lastRollOk = true,
        inHook = false,
        spreadRays = false,
        frameId = 0,
        cacheFrame = -1,
        cachePart = nil,
        cacheOrigin = nil,
        cachePredPos = nil,
        cacheBasePos = nil,
        magicCacheFrame = -1,
        magicCachePart = nil,
        magicCacheOrigin = nil,
        magicSpawn = nil,
        magicDir = nil,
        magicHit = nil,
        fallbackParts = {},
        wsIgnList = {},
        wsIgnAt = -10,
        isWestbound = false,
    }
    local wbFilter = {}
    local wbRayParams = RaycastParams.new()
    wbRayParams.FilterType = Enum.RaycastFilterType.Include
    wbRayParams.IgnoreWater = true
    wbRayParams.RespectCanCollide = false

    local origFindRayIgnore = workspace and workspace.FindPartOnRayWithIgnoreList
    local vuSvc = nil
    local rapidPatched = setmetatable({}, { __mode = "k" })
    local rapidLastPoll = 0
    local rapidLastMult = nil

    local rapidLastGcAt = 0
    local rapidScanGen = 0
    local rapidPerf = {
        char = nil,
        tool = nil,
        hadQuickTool = false,
        vmSig = "",
        scanAt = 0,
        foundChar = nil,
        foundTool = nil,
        hadFoundTool = false,
        findAt = 0,
        equipAt = 0,
        animAt = 0,
        animChar = nil,
        animTool = nil,
        anims = nil,
        animsChar = nil,
        animsTool = nil,
        animsSig = "",
        animsAt = 0,
        bpAt = 0,
        bpState = "",
    }
    local rapidApiCache = nil
    local function getRapidApi()
        if rapidApiCache then return rapidApiCache end
        local g = getgenv_()
        rapidApiCache = {
            getgc = getgc or (g and g.getgc),
            getsenv = getsenv or (g and g.getsenv),
            getupvalues = getupvalues or (debug and debug.getupvalues) or (g and g.getupvalues),
            islclosure = islclosure or (g and g.islclosure),
            getrawmetatable = getrawmetatable or (g and g.getrawmetatable),
            isreadonly = isreadonly or (g and g.isreadonly),
            setreadonly = setreadonly or (g and g.setreadonly),
            makewriteable = make_writeable or (g and g.make_writeable),
            getrenv = getrenv or (g and g.getrenv),
        }
        return rapidApiCache
    end
    local function getRequireFn()
        if type(require) == "function" then return require end
        local api = getRapidApi()
        if api.getrenv then
            local okR, renv = pcall(api.getrenv)
            if okR and type(renv) == "table" and type(renv.require) == "function" then
                return renv.require
            end
        end
        return nil
    end
    local function setValObjSafe(o, v) o.Value = v end
    local function setAttrObjSafe(o, k, v) o:SetAttribute(k, v) end
    local function getTblKeySafe(t, k) return t[k] end
    local function setTblKeySafe(t, k, v) t[k] = v end
    local function setToolEnabledSafe(t, v) t.Enabled = v end
    local function activateToolSafe(t) t:Activate() end

    local function isUnsafeWeaponKey(lowerKey)
        local hasRecSpr = lowerKey:find("recoil", 1, true) or lowerKey:find("spread", 1, true)
            or lowerKey:find("kick", 1, true) or lowerKey:find("punch", 1, true)
            or lowerKey:find("shake", 1, true)
            or lowerKey:find("bloom", 1, true) or lowerKey:find("inaccuracy", 1, true)
            or lowerKey:find("deviation", 1, true) or lowerKey:find("dispersion", 1, true)
            or lowerKey:find("cone", 1, true) or lowerKey:find("sway", 1, true)
        return lowerKey:find("respawn", 1, true) or lowerKey:find("despawn", 1, true)
            or lowerKey:find("destroy", 1, true) or lowerKey:find("fade", 1, true)
            or lowerKey:find("cleanup", 1, true) or lowerKey:find("regen", 1, true)
            or lowerKey:find("heal", 1, true)
            or ((not hasRecSpr) and (lowerKey:find("walk", 1, true) or lowerKey:find("run", 1, true)
                or lowerKey:find("jump", 1, true) or lowerKey:find("zoom", 1, true)
                or lowerKey:find("fov", 1, true)))
            or lowerKey:find("damage", 1, true) or lowerKey:find("dmg", 1, true)
            or lowerKey:find("maxammo", 1, true) or lowerKey:find("ammo", 1, true)
            or lowerKey:find("magazine", 1, true) or lowerKey == "mag" or lowerKey == "mags"
            or lowerKey:find("magsize", 1, true) or lowerKey:find("maxmag", 1, true)
            or lowerKey:find("clip", 1, true)
            or lowerKey:find("equip", 1, true) or lowerKey:find("holster", 1, true)
            or lowerKey:find("crit", 1, true) or lowerKey:find("health", 1, true)
            or lowerKey:find("stamina", 1, true) or lowerKey:find("armor", 1, true)
            or lowerKey:find("shield", 1, true) or lowerKey:find("color", 1, true)
            or lowerKey:find("sound", 1, true) or lowerKey:find("volume", 1, true)
            or lowerKey:find("pitch", 1, true) or lowerKey:find("weight", 1, true)
            or lowerKey:find("mass", 1, true) or lowerKey:find("price", 1, true)
            or lowerKey:find("cost", 1, true) or lowerKey:find("dir", 1, true)
            or lowerKey:find("axis", 1, true) or lowerKey:find("normal", 1, true)
            or lowerKey == "ui" or lowerKey:find("gui", 1, true) or lowerKey:find("uiscale", 1, true)
            or lowerKey:find("hud", 1, true)
            or lowerKey:find("icon", 1, true) or lowerKey:find("image", 1, true)
            or lowerKey:find("mesh", 1, true) or lowerKey:find("anim", 1, true)
            or lowerKey == "bulletcount" or lowerKey == "roundcount" or lowerKey == "shellcount"
            or lowerKey == "shotid" or lowerKey == "shotsfired" or lowerKey:find("pellet", 1, true)
            or lowerKey:find("token", 1, true) or lowerKey:find("nonce", 1, true)
            or lowerKey:find("checksum", 1, true) or lowerKey:find("verify", 1, true)
    end

    local function isAmmoBlockedKey(lk)
        return lk:find("price", 1, true) or lk:find("cost", 1, true) or lk:find("shop", 1, true)
            or lk:find("store", 1, true) or lk:find("buy", 1, true) or lk:find("purchase", 1, true)
            or lk:find("unlock", 1, true) or lk == "ui" or lk:find("gui", 1, true)
            or lk:find("hud", 1, true) or lk:find("icon", 1, true) or lk:find("image", 1, true)
            or lk:find("color", 1, true) or lk:find("sound", 1, true) or lk:find("audio", 1, true)
            or lk:find("volume", 1, true) or lk:find("pitch", 1, true) or lk:find("damage", 1, true)
            or lk:find("dmg", 1, true) or lk:find("crit", 1, true) or lk:find("health", 1, true)
            or lk:find("stamina", 1, true) or lk:find("armor", 1, true) or lk:find("shield", 1, true)
            or lk:find("equip", 1, true) or lk:find("holster", 1, true) or lk:find("weight", 1, true)
            or lk:find("mass", 1, true) or lk:find("mesh", 1, true) or lk:find("anim", 1, true)
            or lk:find("pellet", 1, true) or lk:find("multishot", 1, true) or lk:find("burst", 1, true)
            or lk:find("pierce", 1, true) or lk:find("penetration", 1, true) or lk:find("ricochet", 1, true)
            or lk:find("pershot", 1, true) or lk:find("perfire", 1, true) or lk:find("perburst", 1, true)
            or lk:find("perclick", 1, true) or lk:find("bulletsper", 1, true) or lk:find("roundsper", 1, true)
            or lk:find("ammoper", 1, true) or lk:find("ammo_per", 1, true) or lk:find("ammouse", 1, true)
            or lk:find("ammoloss", 1, true) or lk:find("ammoweight", 1, true)
            or lk:find("bulletcount", 1, true) or lk:find("roundcount", 1, true) or lk:find("shellcount", 1, true)
            or lk == "shotid" or lk == "shotsfired" or lk == "shotcount"
            or lk:find("usage", 1, true) or lk:find("consume", 1, true) or lk:find("drain", 1, true)
            or lk:find("deduct", 1, true) or lk:find("caliber", 1, true) or lk:find("ammotype", 1, true)
            or lk:find("shelltype", 1, true) or lk:find("speed", 1, true) or lk:find("velocity", 1, true)
            or lk:find("gravity", 1, true) or lk:find("drop", 1, true) or lk:find("range", 1, true)
            or lk:find("distance", 1, true) or lk:find("lifetime", 1, true) or lk:find("radius", 1, true)
            or lk:find("scale", 1, true) or lk:find("trail", 1, true) or lk:find("tracer", 1, true)
            or lk:find("muzzle", 1, true) or lk:find("casing", 1, true) or lk:find("eject", 1, true)
            or lk:find("recoil", 1, true) or lk:find("spread", 1, true) or lk:find("kick", 1, true)
            or lk:find("bloom", 1, true) or lk:find("sway", 1, true) or lk:find("shake", 1, true)
            or lk:find("punch", 1, true) or lk:find("rate", 1, true) or lk:find("rpm", 1, true)
            or lk:find("rps", 1, true) or lk:find("delay", 1, true) or lk:find("cooldown", 1, true)
            or lk:find("interval", 1, true) or lk:find("regen", 1, true) or lk:find("heal", 1, true)
            or lk:find("time", 1, true) or lk:find("duration", 1, true) or lk:find("name", 1, true)
            or lk:find("text", 1, true) or lk:find("label", 1, true) or lk:find("model", 1, true)
            or lk:find("part", 1, true) or lk:find("slot", 1, true)
    end

    local function isAmmoSubtableKey(lk)
        return lk:find("ammo", 1, true) or lk == "mag" or lk == "mags"
            or lk == "magazine" or lk == "magazines" or lk == "clip" or lk == "clips"
            or lk == "bullets" or lk == "rounds" or lk == "shells"
            or lk == "reserve" or lk == "reload"
    end

    local function isRecoilRecoveryKey(lk)
        return lk:find("recover", 1, true) or lk:find("damp", 1, true)
            or lk:find("reset", 1, true) or lk:find("decay", 1, true)
            or lk:find("return", 1, true) or lk:find("lerp", 1, true)
            or lk:find("smooth", 1, true) or lk:find("decrease", 1, true)
            or lk:find("speed", 1, true)
    end

    local function tryUnlockTable(tbl)
        if type(tbl) ~= "table" then return true end
        local api = getRapidApi()
        local isFrozen = (type(table.isfrozen) == "function" and table.isfrozen(tbl)) == true
        local isRO = (api.isreadonly and api.isreadonly(tbl)) == true
        if not isFrozen and not isRO then return true end
        if rawequal(tbl, _G) then return false end
        if api.setreadonly then
            pcall(api.setreadonly, tbl, false)
        elseif api.makewriteable then
            pcall(api.makewriteable, tbl)
        end
        isFrozen = (type(table.isfrozen) == "function" and table.isfrozen(tbl)) == true
        isRO = (api.isreadonly and api.isreadonly(tbl)) == true
        return (not isFrozen) and (not isRO)
    end

    local function getTblMetaIndex(tbl)
        if type(tbl) ~= "table" then return nil end
        local api = getRapidApi()
        local mt = nil
        if api.getrawmetatable then
            local okM, resM = pcall(api.getrawmetatable, tbl)
            if okM then mt = resM end
        end
        if mt == nil then
            local okM, resM = pcall(getmetatable, tbl)
            if okM then mt = resM end
        end
        if type(mt) == "table" then
            local idx = rawget(mt, "__index")
            if (type(idx) == "table" and idx ~= tbl) or type(idx) == "function" then
                return idx
            end
        end
        return nil
    end

    local function classifyWeaponKey(lowerKey, val, subMode)
        local t = type(val)
        local vt = typeof(val)
        local inWeaponTable = (subMode == "weapon" or subMode == "recoil" or subMode == "recoil_spring" or subMode == "spread" or subMode == "ammo")

        if t == "boolean" then
            if lowerKey == "auto" or lowerKey == "automatic" or lowerKey == "fullauto" or lowerKey == "full_auto"
                or lowerKey == "isauto" or lowerKey == "is_auto" or lowerKey == "isautomatic"
                or lowerKey == "autofire" or lowerKey == "auto_fire" or lowerKey == "canauto"
                or lowerKey == "automaticfire" or lowerKey == "isautofire" or lowerKey == "fullyautomatic"
                or lowerKey == "fully_automatic" or lowerKey == "allowauto" or lowerKey == "allowfullauto"
                or lowerKey == "automaticmode" or lowerKey == "isautomaticfire" or lowerKey == "fullautomatic"
                or lowerKey == "enableauto" or lowerKey == "autoswing"
                or lowerKey == "holdtofire" or lowerKey == "holdfire" or lowerKey == "holdshoot" then
                return "auto", "rapid"
            elseif lowerKey == "semi" or lowerKey == "semiauto" or lowerKey == "semi_auto"
                or lowerKey == "issemi" or lowerKey == "is_semi"
                or lowerKey == "singlefire" or lowerKey == "single_fire"
                or lowerKey == "singleshot" or lowerKey == "tapfire" or lowerKey == "manualfire"
                or lowerKey == "isburst" or lowerKey == "burstfire" or lowerKey == "fanfire" then
                return "semi", "rapid"
            elseif lowerKey == "infiniteammo" or lowerKey == "infammo" or lowerKey == "unlimitedammo"
                or lowerKey == "infinite_ammo" or lowerKey == "inf_ammo" or lowerKey == "unlimited_ammo" then
                return "deb_true", "ammo"
            elseif lowerKey == "reloading" or lowerKey == "isreloading" or lowerKey == "needreload"
                or lowerKey == "needsreload" or lowerKey == "mustreload" or lowerKey == "outofammo"
                or lowerKey == "noammo" or lowerKey == "is_reloading" or lowerKey == "need_reload"
                or lowerKey == "needs_reload"
                or (inWeaponTable and (lowerKey == "empty" or lowerKey == "isempty" or lowerKey == "equipping" or lowerKey == "isequipping")) then
                return "deb_false", ((lowerKey == "equipping" or lowerKey == "isequipping") and "noequip" or "noreload")
            elseif inWeaponTable then
                if lowerKey == "debounce" or lowerKey == "db" or lowerKey == "firing"
                    or lowerKey == "shooting" or lowerKey == "isshooting" or lowerKey == "isfiring"
                    or lowerKey == "oncooldown" or lowerKey == "coolingdown"
                    or lowerKey == "attacking" or lowerKey == "swinging" or lowerKey == "cooldown"
                    or lowerKey == "firedelay" or lowerKey == "busy"
                    or ((lowerKey:find("debounce", 1, true) or lowerKey:find("cooldown", 1, true)) and (not lowerKey:find("reload", 1, true))) then
                    return "deb_false", "deb"
                elseif lowerKey == "canfire" or lowerKey == "canshoot" or lowerKey == "canattack"
                    or lowerKey == "canswing" or lowerKey == "canuse" or lowerKey == "isready"
                    or lowerKey == "ready" or lowerKey == "canshot" then
                    return "deb_true", "deb"
                end
            end
            return nil, nil
        end
        if t == "string" then
            if lowerKey == "firemode" or lowerKey == "shootmode" or lowerKey == "firingmode"
                or lowerKey == "selectfire" or lowerKey == "gunmode" or lowerKey == "weaponmode"
                or lowerKey == "currentmode" or lowerKey == "selectedmode" or lowerKey == "defaultmode"
                or lowerKey == "activefiremode" or lowerKey == "gunfiremode" or lowerKey == "selectfiremode"
                or lowerKey == "firetype" or lowerKey == "shoottype" or lowerKey == "firingtype"
                or lowerKey == "triggertype" or lowerKey == "fire_mode" or lowerKey == "shoot_mode"
                or (inWeaponTable and lowerKey == "mode") then
                local lv = string.lower(val)
                if not lv:find("auto", 1, true) and (
                    lv == "semi" or lv == "single" or lv == "manual" or lv == "bolt" or lv == "pump"
                    or lv == "tap" or lv == "click" or lv == "burst"
                    or lv:find("semi", 1, true) or lv:find("single", 1, true) or lv:find("burst", 1, true)
                    or lv:find("bolt", 1, true) or lv:find("pump", 1, true)
                ) then
                    return "strmode", "rapid"
                elseif lv == "semi-auto" or lv == "semiauto" or lv == "semi auto" then
                    return "strmode", "rapid"
                end
            end
            return nil, nil
        end

        -- 0. Ammo & NoReload / FastReload / Equip / Ballistics numbers
        if t == "number" and val == val and val >= 0 and val < 100000 then
            local exactRel = (lowerKey == "reloadtime" or lowerKey == "reload_time"
                or lowerKey == "reloadduration" or lowerKey == "reload_duration"
                or lowerKey == "reloaddelay" or lowerKey == "reload_delay"
                or lowerKey == "reloadcooldown" or lowerKey == "reload_cooldown"
                or lowerKey == "tacticalreloadtime" or lowerKey == "emptyreloadtime"
                or lowerKey == "tacticalreloadduration" or lowerKey == "emptyreloadduration"
                or lowerKey == "tacticalreload" or lowerKey == "tactical_reload"
                or lowerKey == "emptyreload" or lowerKey == "empty_reload"
                or lowerKey == "fullreloadtime" or lowerKey == "shellreloadtime"
                or lowerKey == "timetoreload" or lowerKey == "reload_length" or lowerKey == "reloadlength"
                or lowerKey == "reloadwait" or lowerKey == "reload_speed" or lowerKey == "reloadspeed"
                or lowerKey == "reload_rate" or lowerKey == "reloadrate"
                or lowerKey == "reload_mult" or lowerKey == "reloadmult"
                or lowerKey == "reloadmultiplier" or lowerKey == "reloadanimspeed")
            if val > 0 and val < 1000 then
                if exactRel or (inWeaponTable and (lowerKey == "reload" or lowerKey == "insertdelay" or lowerKey == "inserttime")) then
                    local isSpd = (lowerKey:find("speed", 1, true) ~= nil)
                        or (lowerKey:find("rate", 1, true) ~= nil)
                        or (lowerKey:find("mult", 1, true) ~= nil)
                    if (lowerKey == "reloadspeed" or lowerKey == "reload_speed") and val < 1 then
                        isSpd = false
                    end
                    return (isSpd and "reload_rate" or "zero_num"), "noreload"
                end
                local exactEquip = (lowerKey == "equiptime" or lowerKey == "equip_time" or lowerKey == "equipdelay"
                    or lowerKey == "equip_delay" or lowerKey == "equipspeed" or lowerKey == "equip_speed"
                    or lowerKey == "drawtime" or lowerKey == "draw_time" or lowerKey == "drawdelay"
                    or lowerKey == "deploytime" or lowerKey == "deploy_time" or lowerKey == "deploydelay"
                    or lowerKey == "pullouttime" or lowerKey == "pullout_time" or lowerKey == "unholstertime"
                    or lowerKey == "adstime" or lowerKey == "ads_time" or lowerKey == "adsspeed" or lowerKey == "ads_speed"
                    or lowerKey == "adsduration" or lowerKey == "aimtime" or lowerKey == "aim_time"
                    or lowerKey == "aimspeed" or lowerKey == "aim_speed" or lowerKey == "aimintime" or lowerKey == "aimouttime"
                    or lowerKey == "aimdowntime" or lowerKey == "scopetime" or lowerKey == "scope_time"
                    or lowerKey == "scopespeed" or lowerKey == "zoomtime" or lowerKey == "zoom_time" or lowerKey == "zoomspeed")
                if exactEquip or (inWeaponTable and val < 30 and (lowerKey == "equip" or lowerKey == "draw" or lowerKey == "deploy")) then
                    local isSpd = (lowerKey:find("speed", 1, true) ~= nil)
                        or (lowerKey:find("rate", 1, true) ~= nil)
                    return (isSpd and "equip_rate" or "zero_num"), "noequip"
                end
            end
            local exactRange = (lowerKey == "maxrange" or lowerKey == "max_range"
                or lowerKey == "bulletrange" or lowerKey == "bullet_range"
                or lowerKey == "attackrange" or lowerKey == "weaponrange" or lowerKey == "weapon_range"
                or lowerKey == "effectiverange" or lowerKey == "effective_range"
                or lowerKey == "shotrange" or lowerKey == "shootrange" or lowerKey == "firerange"
                or lowerKey == "hitrange" or lowerKey == "rayrange" or lowerKey == "raydistance"
                or lowerKey == "projectilerange" or lowerKey == "projectile_range"
                or lowerKey == "bulletdistance" or lowerKey == "bullet_distance" or lowerKey == "maxtravel")
            if val >= 4 and val < 25000 and (
                exactRange
                or (inWeaponTable and val >= 10 and (lowerKey == "range" or lowerKey == "maxdistance" or lowerKey == "max_distance" or lowerKey == "distance" or lowerKey == "traveldistance"))
            ) then
                return "range_mult", "range"
            end
            local exactBSpd = (lowerKey == "bulletspeed" or lowerKey == "bullet_speed"
                or lowerKey == "projectilespeed" or lowerKey == "projectile_speed"
                or lowerKey == "muzzlevelocity" or lowerKey == "muzzle_velocity"
                or lowerKey == "bulletvelocity" or lowerKey == "bullet_velocity"
                or lowerKey == "shotvelocity" or lowerKey == "shotspeed" or lowerKey == "shot_speed"
                or lowerKey == "projectilevelocity" or lowerKey == "projectile_velocity"
                or lowerKey == "muzzlespeed" or lowerKey == "muzzle_speed"
                or lowerKey == "arrowspeed" or lowerKey == "arrowvelocity" or lowerKey == "rocketspeed")
            if val >= 10 and val < 50000 and (
                exactBSpd
                or (inWeaponTable and (lowerKey == "velocity" or lowerKey == "launchspeed" or lowerKey == "initialvelocity" or lowerKey == "startvelocity"))
            ) then
                return "bspeed_mult", "bspeed"
            end
            local exactDrop = (lowerKey == "bulletdrop" or lowerKey == "bullet_drop"
                or lowerKey == "dropgravity" or lowerKey == "gravityscale" or lowerKey == "gravity_scale"
                or lowerKey == "gravitymult" or lowerKey == "gravitymultiplier"
                or lowerKey == "projectilegravity" or lowerKey == "projectile_gravity"
                or lowerKey == "bulletgravity" or lowerKey == "bullet_gravity"
                or lowerKey == "arrowdrop" or lowerKey == "gravityeffect")
            if val > 0 and val < 5000 and (
                exactDrop
                or (inWeaponTable and (lowerKey == "drop" or lowerKey == "gravity" or lowerKey == "dropfactor" or lowerKey == "dropamount" or lowerKey == "verticaldrop"))
            ) then
                return "zero_num", "bdrop"
            end
            if not isAmmoBlockedKey(lowerKey) then
                if val > 0 and (
                    lowerKey:find("maxammo", 1, true) or lowerKey:find("max_ammo", 1, true)
                    or lowerKey:find("ammo_max", 1, true) or lowerKey:find("ammomax", 1, true)
                    or lowerKey:find("clipsize", 1, true) or lowerKey:find("clip_size", 1, true)
                    or lowerKey:find("maxclip", 1, true) or lowerKey:find("max_clip", 1, true)
                    or lowerKey:find("clipmax", 1, true) or lowerKey:find("clipcap", 1, true) or lowerKey:find("clip_cap", 1, true)
                    or lowerKey:find("magsize", 1, true) or lowerKey:find("mag_size", 1, true)
                    or lowerKey:find("maxmag", 1, true) or lowerKey:find("max_mag", 1, true)
                    or lowerKey:find("magmax", 1, true) or lowerKey:find("magcap", 1, true) or lowerKey:find("mag_cap", 1, true)
                    or lowerKey:find("magazinesize", 1, true)
                    or lowerKey:find("maxmagazine", 1, true) or lowerKey:find("ammocapacity", 1, true)
                    or lowerKey:find("ammocap", 1, true) or lowerKey:find("ammo_cap", 1, true)
                    or lowerKey:find("maxbullets", 1, true) or lowerKey:find("maxrounds", 1, true)
                    or lowerKey:find("maxshells", 1, true) or lowerKey:find("maxreserve", 1, true)
                    or lowerKey:find("maxstored", 1, true) or lowerKey:find("maxshots", 1, true)
                    or ((inWeaponTable or subMode == "ammo") and (lowerKey == "capacity" or (subMode == "ammo" and (lowerKey == "max" or lowerKey == "cap" or lowerKey == "limit" or lowerKey == "size"))))
                ) then
                    return "ammo_max", "ammo_ref"
                elseif lowerKey:find("storedammo", 1, true) or lowerKey:find("stored_ammo", 1, true)
                    or lowerKey:find("backupammo", 1, true) or lowerKey:find("spareammo", 1, true)
                    or lowerKey:find("extraammo", 1, true) or lowerKey:find("totalammo", 1, true)
                    or lowerKey:find("ammopool", 1, true) or lowerKey:find("ammo_pool", 1, true)
                    or lowerKey:find("poolammo", 1, true)
                    or lowerKey:find("reserveammo", 1, true) or lowerKey:find("ammoreserve", 1, true)
                    or lowerKey:find("reserve_ammo", 1, true) or lowerKey:find("ammo_reserve", 1, true)
                    or lowerKey:find("reservebullets", 1, true) or lowerKey:find("reserverounds", 1, true)
                    or lowerKey:find("totalbullets", 1, true) or lowerKey:find("totalrounds", 1, true)
                    or lowerKey == "mags" or lowerKey == "clips" or lowerKey == "magazines"
                    or lowerKey == "spare" or lowerKey == "spareclips" or lowerKey == "sparemags"
                    or lowerKey == "extramags" or lowerKey == "extraclips" or lowerKey == "storedmags" or lowerKey == "storedclips"
                    or ((inWeaponTable or subMode == "ammo") and (lowerKey == "reserve" or lowerKey == "reserves"
                        or lowerKey == "stored" or lowerKey == "backup" or lowerKey == "pool" or lowerKey == "total")) then
                    return "ammo_res", "ammo"
                elseif lowerKey == "ammo" or lowerKey == "currentammo" or lowerKey == "curammo"
                    or lowerKey == "current_ammo" or lowerKey == "cur_ammo" or lowerKey == "curr_ammo" or lowerKey == "ammo_cur"
                    or lowerKey == "ammoinclip" or lowerKey == "ammo_in_clip" or lowerKey == "ammoinmagazine" or lowerKey == "ammo_in_magazine"
                    or lowerKey == "ammoinmag" or lowerKey == "ammo_in_mag"
                    or lowerKey == "clipammo" or lowerKey == "clip_ammo" or lowerKey == "currentclip" or lowerKey == "curclip" or lowerKey == "current_clip"
                    or lowerKey == "magammo" or lowerKey == "mag_ammo" or lowerKey == "currentmag" or lowerKey == "curmag" or lowerKey == "current_mag"
                    or lowerKey == "bulletsinmag" or lowerKey == "bullets_in_mag" or lowerKey == "bulletsinclip"
                    or lowerKey == "roundsinmag" or lowerKey == "roundsinclip" or lowerKey == "shellsinmag"
                    or lowerKey == "ammocount" or lowerKey == "ammo_count" or lowerKey == "ammoamount" or lowerKey == "ammo_amount"
                    or lowerKey == "ammoleft" or lowerKey == "ammo_left"
                    or lowerKey == "remainingammo" or lowerKey == "bulletsleft"
                    or lowerKey == "roundsleft" or lowerKey == "shotsleft"
                    or lowerKey == "loaded" or lowerKey == "loadedammo" or lowerKey == "loadedbullets" or lowerKey == "loadedrounds"
                    or lowerKey == "chambered" or lowerKey == "chamberammo" or lowerKey == "inmag" or lowerKey == "inclip"
                    or lowerKey == "magbullets" or lowerKey == "clipbullets"
                    or lowerKey == "clip" or lowerKey == "mag" or lowerKey == "magazine"
                    or (inWeaponTable and (
                        ((lowerKey == "bullets" or lowerKey == "shells") and val > 1)
                        or lowerKey == "rounds" or lowerKey == "shots"
                        or lowerKey == "curshots" or lowerKey == "currentshots"
                        or lowerKey == "charges" or lowerKey == "bolts" or lowerKey == "arrows"
                        or lowerKey == "curbullets" or lowerKey == "currentbullets"
                        or lowerKey == "currounds" or lowerKey == "currentrounds"
                    ))
                    or (subMode == "ammo" and (lowerKey == "current" or lowerKey == "cur" or lowerKey == "value"
                        or lowerKey == "amount" or lowerKey == "count" or lowerKey == "left" or lowerKey == "remaining"))
                    or (lowerKey:find("ammo", 1, true) and not lowerKey:find("inf", 1, true) and not lowerKey:find("unlim", 1, true)) then
                    return "ammo_cur", "ammo"
                end
            end
        end

        local inRecSub = (subMode == "recoil" or subMode == "recoil_spring")
        if isUnsafeWeaponKey(lowerKey) then
            if not (inRecSub and (lowerKey == "pitch" or lowerKey:find("pitch", 1, true))) then
                return nil, nil
            end
        end

        local isNum = (t == "number" and val > 0 and val == val)
        local isSignedNum = (t == "number" and val == val and val ~= 0 and abs(val) < 10000)
        local isZeroVec = (vt == "Vector2" or vt == "Vector3" or vt == "NumberRange" or (inWeaponTable and vt == "CFrame"))

        -- 1. Recoil keys (allow positive, negative horizontal/min bounds, and 0-resting springs)
        if isNum and val < 100000 and (lowerKey == "camshakeresist" or lowerKey == "recoilresist"
            or lowerKey:find("shakeresist", 1, true) or lowerKey:find("recoilresist", 1, true)) then
            return "big_num", "recoil"
        end
        if not isRecoilRecoveryKey(lowerKey) and (isSignedNum or isZeroVec or (subMode == "recoil_spring" and t == "number" and val == val)) then
            local isRecKey = lowerKey:find("recoil", 1, true) or lowerKey:find("kick", 1, true)
                or lowerKey:find("camerapunch", 1, true) or lowerKey:find("viewpunch", 1, true)
                or lowerKey:find("camshake", 1, true) or lowerKey:find("camerashake", 1, true)
                or lowerKey:find("screenshake", 1, true) or lowerKey:find("gunshake", 1, true)
                or lowerKey:find("muzzlerise", 1, true) or lowerKey:find("viewkick", 1, true)
                or lowerKey:find("camkick", 1, true) or lowerKey:find("camerakick", 1, true)
                or lowerKey:find("screenkick", 1, true) or lowerKey:find("punchangle", 1, true)
                or lowerKey:find("gunpunch", 1, true) or lowerKey:find("aimpunch", 1, true)
                or lowerKey:find("aimkick", 1, true) or lowerKey:find("gunclimb", 1, true)
                or lowerKey:find("muzzleclimb", 1, true) or lowerKey:find("camrecoil", 1, true)
                or lowerKey == "climb" or lowerKey == "gunrise" or lowerKey == "bump" or lowerKey == "jolt"
                or lowerKey == "vrecoil" or lowerKey == "hrecoil" or lowerKey == "vmrecoil"
                or (inWeaponTable and (lowerKey == "shake" or lowerKey == "punch" or lowerKey:find("shakeamount", 1, true) or lowerKey:find("shakeintensity", 1, true)))
            if (not isRecKey) and inRecSub then
                if lowerKey == "x" or lowerKey == "y" or lowerKey == "z" or lowerKey == "min" or lowerKey == "max"
                    or lowerKey == "minx" or lowerKey == "maxx" or lowerKey == "miny" or lowerKey == "maxy"
                    or lowerKey == "minz" or lowerKey == "maxz"
                    or lowerKey == "up" or lowerKey == "down" or lowerKey == "left" or lowerKey == "right"
                    or lowerKey == "side" or lowerKey == "back" or lowerKey == "vertical" or lowerKey == "horizontal"
                    or lowerKey == "vert" or lowerKey == "horiz" or lowerKey == "amount" or lowerKey == "force"
                    or lowerKey == "power" or lowerKey == "strength" or lowerKey == "angle" or lowerKey == "mult"
                    or lowerKey == "multiplier" or lowerKey == "factor" or lowerKey == "intensity"
                    or lowerKey == "amplitude" or lowerKey == "scale" or lowerKey == "hip" or lowerKey == "hipfire"
                    or lowerKey == "aim" or lowerKey == "aimed" or lowerKey == "ads"
                    or lowerKey == "crouch" or lowerKey == "crouched" or lowerKey == "stand" or lowerKey == "standing"
                    or lowerKey == "walk" or lowerKey == "walking" or lowerKey == "run" or lowerKey == "running"
                    or lowerKey == "sprint" or lowerKey == "sprinting" or lowerKey == "jump" or lowerKey == "jumping"
                    or lowerKey == "base" or lowerKey == "value" or lowerKey == "pitch" or lowerKey == "yaw"
                    or lowerKey == "roll" or lowerKey == "rot" or lowerKey == "rotation" or lowerKey == "tilt"
                    or lowerKey == "shake" or lowerKey == "punch" or lowerKey == "cam" or lowerKey == "gun"
                    or lowerKey == "viewmodel" or lowerKey:find("horizontal", 1, true) or lowerKey:find("vertical", 1, true)
                    or lowerKey:find("upm", 1, true) or lowerKey:find("sidem", 1, true) then
                    isRecKey = true
                elseif subMode == "recoil_spring" and (lowerKey == "target" or lowerKey == "position"
                    or lowerKey == "velocity" or lowerKey == "goal" or lowerKey == "current"
                    or lowerKey == "offset" or lowerKey == "p" or lowerKey == "v" or lowerKey == "t") then
                    isRecKey = true
                end
            end
            if isRecKey then
                local zk = (t == "number") and "zero_num" or (vt == "Vector2" and "zero_v2") or (vt == "Vector3" and "zero_v3") or (vt == "CFrame" and "zero_cf") or "zero_nr"
                return zk, "recoil"
            end
        end

        if (not isNum) and (not isZeroVec) and (not (subMode == "spread" and isSignedNum)) then return nil, nil end

        -- 2. Spread keys
        if not isRecoilRecoveryKey(lowerKey) and not lowerKey:find("range", 1, true) and not lowerKey:find("reload", 1, true) then
            if isNum and (lowerKey == "hipfireaccuracy" or lowerKey == "zoomaccuracy"
                or lowerKey == "adsaccuracy" or lowerKey == "scopedaccuracy") then
                if val <= 200 then
                    return "zero_num", "spread"
                end
            end
            if isNum and (lowerKey == "accuracy" or lowerKey == "gunaccuracy" or lowerKey == "weaponaccuracy"
                or lowerKey == "baseaccuracy" or lowerKey == "hipaccuracy" or lowerKey == "aimaccuracy") then
                if val >= 0.5 and val < 1 then
                    return "one_num", "spread"
                elseif val >= 50 and val < 100 then
                    return "hundred_num", "spread"
                elseif val > 0 and (val < 0.5 or (inWeaponTable and val <= 45)) then
                    return "zero_num", "spread"
                end
            end
            local isSprKey = lowerKey:find("spread", 1, true) or lowerKey:find("bloom", 1, true)
                or lowerKey:find("inaccuracy", 1, true) or lowerKey:find("deviation", 1, true)
                or lowerKey:find("dispersion", 1, true) or lowerKey:find("errorangle", 1, true)
                or lowerKey:find("cone", 1, true) or lowerKey:find("scatter", 1, true)
                or lowerKey:find("spray", 1, true) or lowerKey:find("sway", 1, true)
                or lowerKey:find("hiperror", 1, true) or lowerKey:find("aimerror", 1, true)
                or lowerKey:find("randomangle", 1, true) or lowerKey:find("pelletangle", 1, true)
                or lowerKey:find("accuracyoffset", 1, true)
            if (not isSprKey) and subMode == "spread" then
                if lowerKey == "min" or lowerKey == "max" or lowerKey == "minx" or lowerKey == "maxx"
                    or lowerKey == "miny" or lowerKey == "maxy" or lowerKey == "base" or lowerKey == "hip"
                    or lowerKey == "hipfire" or lowerKey == "aim" or lowerKey == "aiming" or lowerKey == "ads"
                    or lowerKey == "scoped" or lowerKey == "crouch" or lowerKey == "crouching"
                    or lowerKey == "stand" or lowerKey == "air" or lowerKey == "jump" or lowerKey == "jumping"
                    or lowerKey == "fall" or lowerKey == "falling" or lowerKey == "move" or lowerKey == "moving"
                    or lowerKey == "walk" or lowerKey == "walking" or lowerKey == "run" or lowerKey == "running"
                    or lowerKey == "sprint" or lowerKey == "sprinting" or lowerKey == "amount" or lowerKey == "angle"
                    or lowerKey == "radius" or lowerKey == "mult" or lowerKey == "multiplier" or lowerKey == "factor"
                    or lowerKey == "penalty" or lowerKey == "scale" or lowerKey == "increase" or lowerKey == "pellet"
                    or lowerKey == "current" or lowerKey == "cur" or lowerKey == "start" or lowerKey == "final"
                    or lowerKey == "random" or lowerKey == "variance" or lowerKey == "error"
                    or lowerKey == "x" or lowerKey == "y" or lowerKey == "z" or lowerKey == "value" then
                    isSprKey = true
                end
            end
            if isSprKey then
                local zk = (t == "number") and "zero_num" or (vt == "Vector2" and "zero_v2") or (vt == "Vector3" and "zero_v3") or (vt == "CFrame" and "zero_cf") or "zero_nr"
                return zk, "spread"
            end
        end

        -- 3. Rapid fire keys (numbers only)
        if not isNum then return nil, nil end
        if lowerKey:find("reload", 1, true) or lowerKey:find("range", 1, true)
            or lowerKey:find("spread", 1, true) or lowerKey:find("recoil", 1, true)
            or lowerKey:find("kick", 1, true) or lowerKey:find("recover", 1, true)
            or lowerKey:find("damp", 1, true) or lowerKey:find("reset", 1, true)
            or lowerKey:find("bullet", 1, true) or lowerKey:find("projectile", 1, true)
            or lowerKey:find("muzzle", 1, true) or lowerKey:find("velocity", 1, true)
            or lowerKey:find("travel", 1, true) then
            return nil, nil
        end
        if lowerKey:find("rpm", 1, true) or lowerKey:find("rps", 1, true)
            or lowerKey == "rof" or lowerKey == "bps"
            or lowerKey:find("shotsper", 1, true) or lowerKey:find("roundsper", 1, true)
            or lowerKey:find("cadence", 1, true) or lowerKey:find("tempo", 1, true)
            or lowerKey:find("attackspeed", 1, true) or lowerKey:find("attackrate", 1, true)
            or lowerKey:find("firespeed", 1, true) or lowerKey:find("fire_speed", 1, true)
            or lowerKey:find("shootspeed", 1, true) or lowerKey:find("shoot_speed", 1, true)
            or lowerKey:find("shootrate", 1, true) or lowerKey:find("maxfirerate", 1, true)
            or lowerKey:find("firecap", 1, true) or lowerKey:find("fireratecap", 1, true)
            or lowerKey:find("swingspeed", 1, true) or lowerKey:find("swingrate", 1, true)
            or lowerKey:find("slashspeed", 1, true) or lowerKey:find("slashrate", 1, true) then
            return "rate", "rapid"
        end
        if lowerKey:find("firerate", 1, true) or lowerKey:find("fire_rate", 1, true) or lowerKey:find("rateoffire", 1, true) or lowerKey:find("rate_of_fire", 1, true) then
            if lowerKey:find("ms", 1, true) or lowerKey:find("milli", 1, true) then
                return "delay", "rapid"
            end
            return ((val >= 4.5) and "rate" or "delay"), "rapid"
        end
        if subMode == "weapon" and lowerKey == "rate" then
            return ((val >= 4.5) and "rate" or "delay"), "rapid"
        end
        if lowerKey:find("cooldown", 1, true) or lowerKey:find("debounce", 1, true)
            or lowerKey:find("firetime", 1, true) or lowerKey:find("cycletime", 1, true) or lowerKey:find("cycle_time", 1, true)
            or lowerKey:find("firedelay", 1, true) or lowerKey:find("fire_delay", 1, true) or lowerKey:find("firedelaytime", 1, true)
            or lowerKey:find("shootdelay", 1, true) or lowerKey:find("shoot_delay", 1, true)
            or lowerKey:find("shotdelay", 1, true) or lowerKey:find("shot_delay", 1, true)
            or lowerKey:find("shotcooldown", 1, true) or lowerKey:find("shootcooldown", 1, true) or lowerKey:find("firecooldown", 1, true)
            or lowerKey:find("timebetweenshots", 1, true) or lowerKey:find("timebetweenfire", 1, true)
            or lowerKey:find("fireinterval", 1, true) or lowerKey:find("shootinterval", 1, true)
            or lowerKey:find("shotinterval", 1, true) or lowerKey:find("attackinterval", 1, true)
            or lowerKey:find("triggerinterval", 1, true) or lowerKey:find("autointerval", 1, true)
            or lowerKey:find("refire", 1, true)
            or lowerKey:find("attackdelay", 1, true) or lowerKey:find("attackcooldown", 1, true)
            or lowerKey:find("attacktime", 1, true) or lowerKey:find("usecooldown", 1, true)
            or lowerKey:find("usedelay", 1, true)
            or lowerKey:find("swingdelay", 1, true) or lowerKey:find("swingcooldown", 1, true)
            or lowerKey:find("swingtime", 1, true)
            or lowerKey:find("slashdelay", 1, true) or lowerKey:find("slashcooldown", 1, true)
            or lowerKey:find("slashtime", 1, true)
            or lowerKey:find("shoottime", 1, true) or lowerKey:find("shottime", 1, true) or lowerKey:find("shotwait", 1, true)
            or lowerKey:find("fire_time", 1, true) or lowerKey:find("shoot_time", 1, true) or lowerKey:find("shot_time", 1, true)
            or lowerKey:find("burstdelay", 1, true) or lowerKey:find("burstcooldown", 1, true)
            or lowerKey:find("bursttime", 1, true) or lowerKey:find("burstinterval", 1, true)
            or lowerKey:find("triggerdelay", 1, true) or lowerKey:find("triggercooldown", 1, true)
            or lowerKey:find("actioncooldown", 1, true) or lowerKey:find("actiondelay", 1, true)
            or lowerKey:find("chambertime", 1, true) or lowerKey:find("rechamber", 1, true)
            or lowerKey:find("bolttime", 1, true) or lowerKey:find("bolt_time", 1, true)
            or lowerKey:find("pumpdelay", 1, true) or lowerKey:find("pumptime", 1, true) or lowerKey:find("pump_time", 1, true)
            or lowerKey:find("cocktime", 1, true) or lowerKey:find("cock_time", 1, true)
            or lowerKey:find("firewait", 1, true) or lowerKey:find("shootwait", 1, true)
            or lowerKey:find("waitbetween", 1, true) or lowerKey:find("readytime", 1, true)
            or lowerKey:find("fire_cd", 1, true) or lowerKey:find("shot_cd", 1, true)
            or lowerKey:find("shoot_cd", 1, true) or lowerKey:find("attack_cd", 1, true)
            or lowerKey:find("swing_cd", 1, true) or lowerKey:find("cooldowntime", 1, true)
            or lowerKey:find("cooldown_time", 1, true) or lowerKey:find("cooltime", 1, true) or lowerKey:find("cool_down", 1, true)
            or lowerKey:find("firegap", 1, true) or lowerKey:find("shotgap", 1, true)
            or lowerKey:find("waittime", 1, true) or lowerKey:find("wait_time", 1, true)
            or lowerKey:find("delaytime", 1, true) or lowerKey:find("delay_time", 1, true)
            or lowerKey == "preptime" or lowerKey == "prep_time" or lowerKey:find("preptime", 1, true)
            or (inWeaponTable and (lowerKey == "cd" or lowerKey == "cd_time" or lowerKey == "delay" or lowerKey == "interval" or lowerKey == "wait")) then
            return "delay", "rapid"
        end
        if inWeaponTable and (lowerKey == "lastshot" or lowerKey == "lastfire" or lowerKey == "lastshoot"
            or lowerKey == "lastattack" or lowerKey == "lastswing" or lowerKey == "nextshot"
            or lowerKey == "nextfire" or lowerKey == "nextattack" or lowerKey == "firetimestamp"
            or lowerKey == "shoottimestamp") then
            return "deb_zero", "deb"
        end
        return nil, nil
    end

    local function isWeaponSubtableKey(lk)
        return lk:find("stat", 1, true) or lk:find("config", 1, true) or lk:find("setting", 1, true)
            or lk:find("data", 1, true) or lk:find("weapon", 1, true) or lk:find("gun", 1, true)
            or lk:find("fire", 1, true) or lk:find("shoot", 1, true) or lk:find("attack", 1, true)
            or lk:find("mode", 1, true) or lk:find("prop", 1, true) or lk:find("ballistic", 1, true)
            or lk:find("handling", 1, true) or lk:find("melee", 1, true) or lk:find("combat", 1, true)
            or lk:find("info", 1, true) or lk:find("primary", 1, true) or lk:find("secondary", 1, true)
            or lk:find("recoil", 1, true) or lk:find("spread", 1, true) or lk:find("accuracy", 1, true)
            or lk:find("bloom", 1, true) or lk:find("kick", 1, true) or lk:find("punch", 1, true)
            or lk:find("shake", 1, true) or lk:find("sway", 1, true) or lk:find("dispersion", 1, true)
            or lk:find("inaccuracy", 1, true) or lk:find("deviation", 1, true) or lk:find("cam", 1, true)
            or lk:find("viewmodel", 1, true) or lk:find("spring", 1, true) or lk:find("offset", 1, true)
            or lk:find("ammo", 1, true) or lk == "mag" or lk == "mags"
            or lk == "magazine" or lk == "magazines" or lk == "clip" or lk == "clips"
            or lk == "bullets" or lk == "rounds" or lk == "shells" or lk:find("reload", 1, true)
            or lk:find("bullet", 1, true) or lk:find("projectile", 1, true)
            or lk:find("ads", 1, true) or lk:find("equip", 1, true) or lk:find("scope", 1, true)
            or lk == "auto" or lk == "semi" or lk == "camera" or lk == "self" or lk == "state" or lk == "var" or lk == "vars"
    end

    local function matchesNameSet(nameSet, rawStr)
        if type(rawStr) ~= "string" or rawStr == "" or not next(nameSet) then return false end
        local ls = string.lower(rawStr)
        if nameSet[ls] then return true end
        local stripped = ls:gsub("%s*%b[]", ""):gsub("%s*%b()", ""):gsub("^%s+", ""):gsub("%s+$", "")
        if stripped ~= "" and nameSet[stripped] then return true end
        local compact = (stripped ~= "" and stripped or ls):gsub("[%s_%-]", "")
        return compact ~= "" and nameSet[compact] == true
    end

    local function hasWeaponSignature(tbl, nameSet)
        local hasMod = false
        local hasWeapon = false
        local hasStrongGunKey = false
        local hasShopNoise = false
        local sigCount = 0
        local inspected = 0
        for k, v in next, tbl do
            inspected = inspected + 1
            if inspected > 96 then break end
            if type(k) == "string" then
                local lk = string.lower(k)
                if lk == "tween" or lk == "easingstyle" or lk == "easingdirection"
                    or lk == "vehicle" or lk == "maxseats" or lk == "quest" or lk == "rarity" then
                    return false
                elseif lk == "price" or lk == "cost" or lk == "shop" or lk == "buy" or lk == "purchase" then
                    hasShopNoise = true
                end
                local matchedThisKey = false
                local mk, mc = classifyWeaponKey(lk, v, "none")
                if mk ~= nil and mc ~= "deb" and mc ~= "ammo_ref" then
                    if not hasMod then hasMod = true end
                    matchedThisKey = true
                    sigCount = sigCount + 1
                    if lk == "firerate" or lk == "fire_rate" or lk == "autofire" or lk == "auto_fire"
                        or lk == "reloadtime" or lk == "reload_time" or lk == "currentammo" or lk == "bulletspeed" then
                        hasStrongGunKey = true
                    end
                end
                if (not hasWeapon) or (not matchedThisKey) then
                    if (lk == "name" or lk == "weaponname" or lk == "gunname" or lk == "toolname" or lk == "id" or lk == "title")
                        and matchesNameSet(nameSet, v) then
                        hasWeapon = true
                        hasStrongGunKey = true
                        if not matchedThisKey then sigCount = sigCount + 1 end
                    elseif lk:find("damage", 1, true) or lk == "dmg" or lk:find("bulletspeed", 1, true)
                        or lk:find("projectilespeed", 1, true) or lk:find("muzzlevelocity", 1, true)
                        or lk:find("reload", 1, true) or lk:find("muzzle", 1, true) or lk:find("headshot", 1, true)
                        or lk:find("pellet", 1, true) or lk == "range" or lk == "maxrange" or lk == "automatic"
                        or lk == "fullauto" or lk == "autofire" or lk == "firemode" or lk == "firerate" or lk == "rpm"
                        or lk:find("maxammo", 1, true) or lk:find("clipsize", 1, true) or lk:find("magsize", 1, true)
                        or lk:find("storedammo", 1, true) or lk:find("currentammo", 1, true) then
                        hasWeapon = true
                        hasStrongGunKey = true
                        if not matchedThisKey then sigCount = sigCount + 1 end
                    elseif (not matchedThisKey) and (lk:find("ammo", 1, true) or lk == "mag" or lk == "clip"
                        or lk == "magazine" or lk:find("reserve", 1, true)) then
                        hasWeapon = true
                        sigCount = sigCount + 1
                    end
                end
                if type(v) == "table" and v ~= tbl and isWeaponSubtableKey(lk) then
                    local subMode = (lk:find("recoil", 1, true) or lk:find("kick", 1, true) or lk:find("punch", 1, true) or lk:find("shake", 1, true)) and "recoil"
                        or ((lk:find("spread", 1, true) or lk:find("bloom", 1, true) or lk:find("dispersion", 1, true) or lk:find("inaccuracy", 1, true)) and "spread"
                        or (isAmmoSubtableKey(lk) and "ammo" or "weapon"))
                    for sk, sv in next, v do
                        if type(sk) == "string" then
                            local slk = string.lower(sk)
                            local subMatched = false
                            local smk, smc = classifyWeaponKey(slk, sv, subMode)
                            if smk ~= nil and smc ~= "deb" and smc ~= "ammo_ref" then
                                if not hasMod then hasMod = true end
                                subMatched = true
                                sigCount = sigCount + 1
                            end
                            if (not hasWeapon) or (not subMatched) then
                                if (slk == "name" or slk == "weaponname" or slk == "gunname")
                                    and matchesNameSet(nameSet, sv) then
                                    hasWeapon = true
                                    hasStrongGunKey = true
                                    if not subMatched then sigCount = sigCount + 1 end
                                elseif slk:find("damage", 1, true) or slk == "dmg" or slk:find("reload", 1, true)
                                    or slk:find("pellet", 1, true) or slk == "range" or slk == "automatic"
                                    or slk == "fullauto" or slk == "autofire" or slk == "firemode" or slk == "firerate"
                                    or slk:find("maxammo", 1, true) or slk:find("clipsize", 1, true) or slk:find("magsize", 1, true) then
                                    hasWeapon = true
                                    hasStrongGunKey = true
                                    if not subMatched then sigCount = sigCount + 1 end
                                elseif (not subMatched) and (slk:find("ammo", 1, true) or slk == "mag" or slk == "clip"
                                    or slk == "magazine" or slk:find("reserve", 1, true) or (subMode == "ammo" and (slk == "max" or slk == "cap"))) then
                                    hasWeapon = true
                                    sigCount = sigCount + 1
                                end
                            end
                            if hasMod and hasWeapon and (not hasShopNoise or hasStrongGunKey) and (sigCount >= 3 or (hasStrongGunKey and sigCount >= 2)) then return true end
                        end
                    end
                end
                if hasMod and hasWeapon and (not hasShopNoise or hasStrongGunKey) and (sigCount >= 3 or (hasStrongGunKey and sigCount >= 2)) then return true end
            end
        end
        return false
    end

    local function isSpringObj(tbl)
        if type(tbl) ~= "table" then return false end
        local pos = rawget(tbl, "Position") or rawget(tbl, "p")
        local vel = rawget(tbl, "Velocity") or rawget(tbl, "v")
        local tgt = rawget(tbl, "Target") or rawget(tbl, "t")
        if pos ~= nil and vel ~= nil and tgt ~= nil then
            local pt = typeof(pos)
            if pt == "Vector3" or pt == "Vector2" or pt == "number" then
                return true
            end
        end
        return false
    end

    local function tableHasExplicitAmmoKey(tbl)
        for k in next, tbl do
            if type(k) == "string" then
                local lk = string.lower(k)
                if lk:find("ammo", 1, true) or lk:find("clip", 1, true) or lk == "mag" or lk == "magazine" then
                    return true
                end
            end
        end
        return false
    end

    local function scanRapidTable(entry, tbl, depth, visited, subMode, noGlobalMax)
        if type(tbl) ~= "table" or depth > 7 or visited[tbl] then return end
        if not tryUnlockTable(tbl) then return end
        visited[tbl] = true
        if subMode == "recoil" and isSpringObj(tbl) then
            subMode = "recoil_spring"
        end
        local hasExplicitAmmo = tableHasExplicitAmmoKey(tbl)
        local keyMap = entry.modules[tbl]
        for k, v in next, tbl do
            if type(k) == "string" then
                local lk = string.lower(k)
                local kind, cat = classifyWeaponKey(lk, v, subMode)
                if kind and hasExplicitAmmo and (lk == "bullets" or lk == "shells") then
                    kind, cat = nil, nil
                end
                if kind then
                    if cat == "ammo_ref" then
                        if type(v) == "number" and v > 0 then
                            if (not entry.ammoMaxTbl[tbl]) or v > entry.ammoMaxTbl[tbl] then
                                entry.ammoMaxTbl[tbl] = v
                            end
                            if (not noGlobalMax) and ((not entry.ammoMaxVal) or v > entry.ammoMaxVal) then
                                entry.ammoMaxVal = v
                            end
                        end
                    else
                        if kind == "auto" and v == true then entry.nativeAuto = true end
                        if entry.cats and cat ~= "deb" then entry.cats[cat] = true end
                        if cat == "ammo" then
                            entry.hasAmmo = true
                            if kind == "ammo_cur" and type(v) == "number" and v > 0 then
                                if (not entry.ammoCurMax) or v > entry.ammoCurMax then
                                    entry.ammoCurMax = v
                                end
                            end
                        end
                        if not keyMap then keyMap = {} end
                        if not keyMap[k] then
                            keyMap[k] = { orig = v, kind = kind, cat = cat }
                        end
                    end
                elseif type(v) == "table" and depth < 7 then
                    if (lk:find("spring", 1, true) and (lk:find("recoil", 1, true) or lk:find("kick", 1, true)
                        or lk:find("punch", 1, true) or lk:find("shake", 1, true) or lk:find("cam", 1, true) or lk:find("gun", 1, true) or lk:find("view", 1, true)))
                        or ((subMode == "recoil" or subMode == "weapon") and isSpringObj(v) and (lk:find("recoil", 1, true) or lk:find("kick", 1, true) or lk:find("punch", 1, true) or lk:find("shake", 1, true) or subMode == "recoil")) then
                        scanRapidTable(entry, v, depth + 1, visited, "recoil_spring", noGlobalMax)
                    elseif (not isRecoilRecoveryKey(lk)) and (lk:find("recoil", 1, true) or lk:find("kick", 1, true)
                        or lk:find("punch", 1, true) or lk:find("shake", 1, true) or lk:find("camrecoil", 1, true)) then
                        scanRapidTable(entry, v, depth + 1, visited, "recoil", noGlobalMax)
                    elseif (not isRecoilRecoveryKey(lk)) and (lk:find("spread", 1, true) or lk:find("bloom", 1, true)
                        or lk:find("inaccuracy", 1, true) or lk:find("deviation", 1, true)
                        or lk:find("dispersion", 1, true) or lk:find("cone", 1, true)
                        or lk:find("scatter", 1, true) or lk:find("sway", 1, true)) then
                        scanRapidTable(entry, v, depth + 1, visited, "spread", noGlobalMax)
                    elseif (not isAmmoBlockedKey(lk)) and isAmmoSubtableKey(lk) then
                        scanRapidTable(entry, v, depth + 1, visited, "ammo", noGlobalMax)
                    elseif (not isUnsafeWeaponKey(lk)) and isWeaponSubtableKey(lk) then
                        scanRapidTable(entry, v, depth + 1, visited, "weapon", noGlobalMax)
                    end
                end
            elseif type(k) == "number" and (subMode == "recoil" or subMode == "spread") then
                local vt = typeof(v)
                if type(v) == "number" and v ~= 0 and v == v and abs(v) < 10000 then
                    if entry.cats then entry.cats[subMode] = true end
                    if not keyMap then keyMap = {} end
                    if not keyMap[k] then keyMap[k] = { orig = v, kind = "zero_num", cat = subMode } end
                elseif vt == "Vector2" or vt == "Vector3" or vt == "NumberRange" or vt == "CFrame" then
                    if entry.cats then entry.cats[subMode] = true end
                    if not keyMap then keyMap = {} end
                    local zk = (vt == "Vector2" and "zero_v2") or (vt == "Vector3" and "zero_v3") or (vt == "CFrame" and "zero_cf") or "zero_nr"
                    if not keyMap[k] then keyMap[k] = { orig = v, kind = zk, cat = subMode } end
                elseif type(v) == "table" and depth < 7 then
                    scanRapidTable(entry, v, depth + 1, visited, subMode, noGlobalMax)
                end
            elseif type(v) == "table" and depth < 6 and (subMode == "weapon" or subMode == "recoil" or subMode == "recoil_spring" or subMode == "spread" or subMode == "ammo") then
                scanRapidTable(entry, v, depth + 1, visited, subMode, noGlobalMax)
            end
        end
        if keyMap then entry.modules[tbl] = keyMap end
        if depth < 7 then
            local metaIdx = getTblMetaIndex(tbl)
            if type(metaIdx) == "table" and not visited[metaIdx] then
                scanRapidTable(entry, metaIdx, depth + 1, visited, subMode, noGlobalMax)
            elseif type(metaIdx) == "function" then
                local api = getRapidApi()
                if api.getupvalues then
                    local okU, ups = pcall(api.getupvalues, metaIdx)
                    if okU and type(ups) == "table" then
                        for _, uv in pairs(ups) do
                            if type(uv) == "table" and not visited[uv] then
                                scanRapidTable(entry, uv, depth + 1, visited, subMode, noGlobalMax)
                            end
                        end
                    end
                end
            end
        end
    end

    local function scanRapidContainer(entry, root, visitedInst, visitedTbl, reqFn)
        if not root or visitedInst[root] then return end
        visitedInst[root] = true
        pcall(function()
            for attrName, attrVal in pairs(root:GetAttributes()) do
                local kind, cat = classifyWeaponKey(string.lower(tostring(attrName)), attrVal, "weapon")
                if kind then
                    if cat == "ammo_ref" then
                        if type(attrVal) == "number" and attrVal > 0 and ((not entry.ammoMaxVal) or attrVal > entry.ammoMaxVal) then
                            entry.ammoMaxVal = attrVal
                        end
                    else
                        if kind == "auto" and attrVal == true then entry.nativeAuto = true end
                        if entry.cats and cat ~= "deb" then entry.cats[cat] = true end
                        if cat == "ammo" then
                            entry.hasAmmo = true
                            if kind == "ammo_cur" and type(attrVal) == "number" and attrVal > 0 and ((not entry.ammoCurMax) or attrVal > entry.ammoCurMax) then
                                entry.ammoCurMax = attrVal
                            end
                        end
                        if not entry.attrs[root] then entry.attrs[root] = {} end
                        if not entry.attrs[root][attrName] then
                            entry.attrs[root][attrName] = { orig = attrVal, kind = kind, cat = cat }
                        end
                    end
                end
            end
        end)
        for _, desc in ipairs(root:GetDescendants()) do
            pcall(function()
                for attrName, attrVal in pairs(desc:GetAttributes()) do
                    local kind, cat = classifyWeaponKey(string.lower(tostring(attrName)), attrVal, "weapon")
                    if kind then
                        if cat == "ammo_ref" then
                            if type(attrVal) == "number" and attrVal > 0 and ((not entry.ammoMaxVal) or attrVal > entry.ammoMaxVal) then
                                entry.ammoMaxVal = attrVal
                            end
                        else
                            if kind == "auto" and attrVal == true then entry.nativeAuto = true end
                            if entry.cats and cat ~= "deb" then entry.cats[cat] = true end
                            if cat == "ammo" then
                                entry.hasAmmo = true
                                if kind == "ammo_cur" and type(attrVal) == "number" and attrVal > 0 and ((not entry.ammoCurMax) or attrVal > entry.ammoCurMax) then
                                    entry.ammoCurMax = attrVal
                                end
                            end
                            if not entry.attrs[desc] then entry.attrs[desc] = {} end
                            if not entry.attrs[desc][attrName] then
                                entry.attrs[desc][attrName] = { orig = attrVal, kind = kind, cat = cat }
                            end
                        end
                    end
                end
            end)
            if desc:IsA("NumberValue") or desc:IsA("IntValue") or desc:IsA("BoolValue") or desc:IsA("StringValue") or desc:IsA("Vector3Value") or desc:IsA("CFrameValue") then
                local kind, cat = classifyWeaponKey(string.lower(desc.Name), desc.Value, "weapon")
                if kind then
                    if cat == "ammo_ref" then
                        if type(desc.Value) == "number" and desc.Value > 0 and ((not entry.ammoMaxVal) or desc.Value > entry.ammoMaxVal) then
                            entry.ammoMaxVal = desc.Value
                        end
                    else
                        if kind == "auto" and desc.Value == true then entry.nativeAuto = true end
                        if entry.cats and cat ~= "deb" then entry.cats[cat] = true end
                        if cat == "ammo" then
                            entry.hasAmmo = true
                            if kind == "ammo_cur" and type(desc.Value) == "number" and desc.Value > 0 and ((not entry.ammoCurMax) or desc.Value > entry.ammoCurMax) then
                                entry.ammoCurMax = desc.Value
                            end
                        end
                        if not entry.values[desc] then
                            entry.values[desc] = { orig = desc.Value, kind = kind, cat = cat }
                        end
                    end
                end
            elseif reqFn and desc:IsA("ModuleScript") then
                local okM, tbl = pcall(reqFn, desc)
                if okM and type(tbl) == "table" then
                    scanRapidTable(entry, tbl, 1, visitedTbl, "weapon", false)
                end
            end
        end
    end

    local function scanExtraAmmoContainer(entry, root, visitedInst)
        if not root or visitedInst[root] then return end
        visitedInst[root] = true
        local function checkAttrInst(inst)
            pcall(function()
                for attrName, attrVal in pairs(inst:GetAttributes()) do
                    local kind, cat = classifyWeaponKey(string.lower(tostring(attrName)), attrVal, "weapon")
                    if kind then
                        if cat == "ammo_ref" then
                            if type(attrVal) == "number" and attrVal > 0 and ((not entry.ammoMaxVal) or attrVal > entry.ammoMaxVal) then
                                entry.ammoMaxVal = attrVal
                            end
                        elseif cat == "ammo" or cat == "noreload" then
                            if entry.cats then entry.cats[cat] = true end
                            if cat == "ammo" then
                                entry.hasAmmo = true
                                if kind == "ammo_cur" and type(attrVal) == "number" and attrVal > 0 and ((not entry.ammoCurMax) or attrVal > entry.ammoCurMax) then
                                    entry.ammoCurMax = attrVal
                                end
                            end
                            if not entry.attrs[inst] then entry.attrs[inst] = {} end
                            if not entry.attrs[inst][attrName] then
                                entry.attrs[inst][attrName] = { orig = attrVal, kind = kind, cat = cat }
                            end
                        end
                    end
                end
            end)
        end
        local function checkValInst(valObj)
            local kind, cat = classifyWeaponKey(string.lower(valObj.Name), valObj.Value, "weapon")
            if kind then
                if cat == "ammo_ref" then
                    if type(valObj.Value) == "number" and valObj.Value > 0 and ((not entry.ammoMaxVal) or valObj.Value > entry.ammoMaxVal) then
                        entry.ammoMaxVal = valObj.Value
                    end
                elseif cat == "ammo" or cat == "noreload" then
                    if entry.cats then entry.cats[cat] = true end
                    if cat == "ammo" then
                        entry.hasAmmo = true
                        if kind == "ammo_cur" and type(valObj.Value) == "number" and valObj.Value > 0 and ((not entry.ammoCurMax) or valObj.Value > entry.ammoCurMax) then
                            entry.ammoCurMax = valObj.Value
                        end
                    end
                    if not entry.values[valObj] then
                        entry.values[valObj] = { orig = valObj.Value, kind = kind, cat = cat }
                    end
                end
            end
        end
    local function isSkippedChild(ch)
        if ch:IsA("Tool") or ch:IsA("Accessory") or ch:IsA("Humanoid")
            or ch:IsA("Backpack") or ch:IsA("PlayerGui") or ch:IsA("PlayerScripts")
            or ch:IsA("StarterGui") or ch:IsA("StarterGear") then
            return true
        end
        local cn = string.lower(ch.Name)
        return cn:find("leaderstat", 1, true) or cn:find("shop", 1, true) or cn:find("store", 1, true)
            or cn:find("inventory", 1, true) or cn:find("currency", 1, true) or cn:find("cash", 1, true)
            or cn:find("coin", 1, true) or cn:find("money", 1, true) or cn:find("gold", 1, true)
            or cn:find("gem", 1, true) or cn:find("point", 1, true) or cn:find("score", 1, true)
            or cn == "xp" or cn:find("level", 1, true)
    end
    checkAttrInst(root)
    for _, ch in ipairs(root:GetChildren()) do
        if not isSkippedChild(ch) then
            if ch:IsA("NumberValue") or ch:IsA("IntValue") or ch:IsA("BoolValue") then
                checkValInst(ch)
            elseif ch:IsA("Folder") or ch:IsA("Configuration") then
                checkAttrInst(ch)
                for _, desc in ipairs(ch:GetDescendants()) do
                    checkAttrInst(desc)
                    if desc:IsA("NumberValue") or desc:IsA("IntValue") or desc:IsA("BoolValue") then
                        checkValInst(desc)
                    end
                end
            end
        end
    end
end

local function computeScaledWeaponVal(orig, kind, keepFrac, isInt)
    if kind == "zero_num" then
        local tgt = orig * keepFrac
        return isInt and floor(tgt + 0.5) or tgt
    elseif kind == "big_num" then
        local frac = max(0.0001, keepFrac)
        local tgt = min(999999, orig / frac)
        return isInt and floor(tgt + 0.5) or tgt
    elseif kind == "one_num" then
        return orig + (1 - orig) * (1 - keepFrac)
    elseif kind == "hundred_num" then
        local tgt = orig + (100 - orig) * (1 - keepFrac)
        return isInt and floor(tgt + 0.5) or tgt
    elseif kind == "zero_v2" then
        return v2(orig.X * keepFrac, orig.Y * keepFrac)
    elseif kind == "zero_v3" then
        return v3(orig.X * keepFrac, orig.Y * keepFrac, orig.Z * keepFrac)
    elseif kind == "zero_cf" then
        return cfNew():Lerp(orig, keepFrac)
    elseif kind == "zero_nr" then
        return NumberRange.new(orig.Min * keepFrac, orig.Max * keepFrac)
    end
    return orig
end

local function computeTargetFieldVal(info, curVal, rapidOn, mult, recoilOn, recoilKeep, spreadOn, spreadKeep, infAmmoOn, noReloadOn, fastReloadOn, reloadMult, instantReload, noEquipOn, rangeOn, rangeMult, bspeedOn, bspeedMult, bdropOn, siblingMax, curMax, isInt)
    if info.cat == "rapid" then
        if not rapidOn then return info.orig end
        if info.kind == "auto" then return true
        elseif info.kind == "semi" then return false
        elseif info.kind == "strmode" then
            return (type(info.orig) == "string" and info.orig == string.lower(info.orig)) and "auto" or "Auto"
        elseif info.kind == "delay" then
            local tgt = max(0.005, info.orig / mult)
            return isInt and floor(tgt + 0.5) or tgt
        elseif info.kind == "rate" then
            local tgt = min(20000, info.orig * mult)
            return isInt and max(1, floor(tgt + 0.5)) or tgt
        end
    elseif info.cat == "recoil" then
        if not recoilOn then return info.orig end
        return computeScaledWeaponVal(info.orig, info.kind, recoilKeep, isInt)
    elseif info.cat == "spread" then
        if not spreadOn then return info.orig end
        return computeScaledWeaponVal(info.orig, info.kind, spreadKeep, isInt)
    elseif info.cat == "ammo" then
        if info.kind == "deb_true" then
            return infAmmoOn and true or info.orig
        elseif info.kind == "ammo_cur" then
            if not infAmmoOn then return curVal end
            local bestMax = (siblingMax and siblingMax > 0) and siblingMax or ((curMax and curMax > 0) and curMax or nil)
            local tgt
            if bestMax then
                tgt = max(info.orig, bestMax)
            elseif info.orig > 0 then
                tgt = info.orig
            else
                tgt = 30
            end
            if type(curVal) == "number" and curVal > tgt then
                tgt = curVal
            end
            return isInt and floor(tgt + 0.5) or tgt
        elseif info.kind == "ammo_res" then
            if not infAmmoOn then return curVal end
            local tgt = max(info.orig, 999)
            if type(curVal) == "number" and curVal > tgt then
                tgt = curVal
            end
            return isInt and floor(tgt + 0.5) or tgt
        end
    elseif info.cat == "noreload" then
        local wantNoRel = (infAmmoOn and noReloadOn) or (fastReloadOn and instantReload)
        if (not wantNoRel) and (not fastReloadOn) then return info.orig end
        if info.kind == "deb_false" then
            return wantNoRel and false or info.orig
        elseif info.kind == "zero_num" then
            if wantNoRel then return 0 end
            local tgt = max(0.04, info.orig / max(1.1, reloadMult))
            return isInt and floor(tgt + 0.5) or tgt
        elseif info.kind == "reload_rate" then
            local multVal = wantNoRel and 12 or max(1.1, reloadMult)
            local tgt = min(500, info.orig * multVal)
            return isInt and floor(tgt + 0.5) or tgt
        end
    elseif info.cat == "noequip" then
        if not noEquipOn then return info.orig end
        if info.kind == "deb_false" then return false
        elseif info.kind == "equip_rate" then
            local tgt = min(500, info.orig * 10)
            return isInt and floor(tgt + 0.5) or tgt
        end
        return isInt and 0 or 0.02
    elseif info.cat == "range" then
        if not rangeOn then return info.orig end
        local tgt = min(50000, info.orig * rangeMult)
        return isInt and floor(tgt + 0.5) or tgt
    elseif info.cat == "bspeed" then
        if not bspeedOn then return info.orig end
        local tgt = min(60000, info.orig * bspeedMult)
        return isInt and floor(tgt + 0.5) or tgt
    elseif info.cat == "bdrop" then
        if not bdropOn then return info.orig end
        return 0
    end
    return info.orig
end

local function applyRapidEntry(tool, entry, mult, rapidOn, recoilOn, recoilKeep, spreadOn, spreadKeep, infAmmoOn, noReloadOn, fastReloadOn, reloadMult, instantReload, noEquipOn, rangeOn, rangeMult, bspeedOn, bspeedMult, bdropOn)
    if not (tool and tool.Parent and entry) then return end
    local maxInstAmmo = entry.ammoMaxVal
    for valObj, info in pairs(entry.values) do
        if info.cat ~= "deb" and valObj and valObj.Parent then
            local curVal = valObj.Value
            if infAmmoOn and info.kind == "ammo_cur" and type(curVal) == "number" and curVal > (entry.ammoCurMax or 0) and curVal < 10000 then
                entry.ammoCurMax = curVal
            end
            local isInt = valObj:IsA("IntValue")
            local tgt = computeTargetFieldVal(info, curVal, rapidOn, mult, recoilOn, recoilKeep, spreadOn, spreadKeep, infAmmoOn, noReloadOn, fastReloadOn, reloadMult, instantReload, noEquipOn, rangeOn, rangeMult, bspeedOn, bspeedMult, bdropOn, maxInstAmmo, entry.ammoCurMax, isInt)
            local diff
            if type(tgt) == "number" and type(curVal) == "number" then
                diff = abs(curVal - tgt) > (isInt and 0 or 0.0005)
            else
                diff = (curVal ~= tgt)
            end
            if diff then pcall(setValObjSafe, valObj, tgt) end
        end
    end
    for inst, attrMap in pairs(entry.attrs) do
        if inst and inst.Parent then
            for attrName, info in pairs(attrMap) do
                if info.cat ~= "deb" then
                    local cur = inst:GetAttribute(attrName)
                    if infAmmoOn and info.kind == "ammo_cur" and type(cur) == "number" and cur > (entry.ammoCurMax or 0) and cur < 10000 then
                        entry.ammoCurMax = cur
                    end
                    local tgt = computeTargetFieldVal(info, cur, rapidOn, mult, recoilOn, recoilKeep, spreadOn, spreadKeep, infAmmoOn, noReloadOn, fastReloadOn, reloadMult, instantReload, noEquipOn, rangeOn, rangeMult, bspeedOn, bspeedMult, bdropOn, maxInstAmmo, entry.ammoCurMax, false)
                    local diff
                    if type(tgt) == "number" and type(cur) == "number" then
                        diff = abs(cur - tgt) > 0.0005
                    else
                        diff = (cur ~= tgt)
                    end
                    if diff then pcall(setAttrObjSafe, inst, attrName, tgt) end
                end
            end
        end
    end
    if not entry.roFail then entry.roFail = {} end
    for tbl, keys in pairs(entry.modules) do
        if not entry.roFail[tbl] then
            local tblMax = (entry.ammoMaxTbl and entry.ammoMaxTbl[tbl]) or maxInstAmmo
            for k, info in pairs(keys) do
                if info.cat ~= "deb" then
                    local cur = rawget(tbl, k)
                    if cur == nil and info.orig ~= nil then
                        local okG, pv = pcall(getTblKeySafe, tbl, k)
                        if okG then cur = pv end
                    end
                    if infAmmoOn and info.kind == "ammo_cur" and type(cur) == "number" and cur > (entry.ammoCurMax or 0) and cur < 10000 then
                        entry.ammoCurMax = cur
                    end
                    local tgt = computeTargetFieldVal(info, cur, rapidOn, mult, recoilOn, recoilKeep, spreadOn, spreadKeep, infAmmoOn, noReloadOn, fastReloadOn, reloadMult, instantReload, noEquipOn, rangeOn, rangeMult, bspeedOn, bspeedMult, bdropOn, tblMax, entry.ammoCurMax, false)
                    local diff
                    if type(tgt) == "number" and type(cur) == "number" then
                        diff = abs(cur - tgt) > 0.0005
                    else
                        diff = (cur ~= tgt)
                    end
                    if diff then
                        local okW = pcall(setTblKeySafe, tbl, k, tgt)
                        if okW then
                            local afterV = rawget(tbl, k)
                            if afterV == nil then
                                local okG, pv = pcall(getTblKeySafe, tbl, k)
                                if okG then afterV = pv end
                            end
                            local stuck = (type(tgt) == "number")
                                and (type(afterV) == "number" and abs(afterV - tgt) <= 0.001)
                                or (afterV == tgt)
                            if not stuck and tryUnlockTable(tbl) then
                                pcall(rawset, tbl, k, tgt)
                            end
                        else
                            if tryUnlockTable(tbl) then
                                okW = pcall(setTblKeySafe, tbl, k, tgt)
                            end
                            if not okW then
                                okW = pcall(rawset, tbl, k, tgt)
                            end
                        end
                        if not okW then
                            entry.roFail[tbl] = true
                            break
                        end
                    end
                end
            end
        end
    end
end

local function applyDebounceBypass(tool, entry)
    if not (tool and tool.Parent) then return end
    if tool:IsA("Tool") and tool.Enabled == false then
        pcall(setToolEnabledSafe, tool, true)
    end
    if not entry then return end
    for valObj, info in pairs(entry.values) do
        if info.cat == "deb" and valObj and valObj.Parent then
            local tgt = (info.kind == "deb_true") and true or ((info.kind == "deb_false") and false or 0)
            if valObj.Value ~= tgt then pcall(setValObjSafe, valObj, tgt) end
        end
    end
    for inst, attrMap in pairs(entry.attrs) do
        if inst and inst.Parent then
            for attrName, info in pairs(attrMap) do
                if info.cat == "deb" then
                    local tgt = (info.kind == "deb_true") and true or ((info.kind == "deb_false") and false or 0)
                    if inst:GetAttribute(attrName) ~= tgt then pcall(setAttrObjSafe, inst, attrName, tgt) end
                end
            end
        end
    end
    for tbl, keys in pairs(entry.modules) do
        if not (entry.roFail and entry.roFail[tbl]) then
            for k, info in pairs(keys) do
                if info.cat == "deb" then
                    local tgt = (info.kind == "deb_true") and true or ((info.kind == "deb_false") and false or 0)
                    if rawget(tbl, k) ~= tgt then pcall(setTblKeySafe, tbl, k, tgt) end
                end
            end
        end
    end
end

    local function isViewModelName(cn)
        return cn:find("viewmodel", 1, true) or cn == "vm" or cn:find("vm_", 1, true)
            or cn:find("gun", 1, true) or cn:find("weapon", 1, true)
            or cn:find("arms", 1, true) or cn:find("firstperson", 1, true)
            or cn:find("fp_", 1, true) or cn:find("equipped", 1, true)
    end

    local function isWeaponModelCandidate(ch)
        if not (ch and ch:IsA("Model")) then return false end
        local cn = string.lower(ch.Name)
        if isViewModelName(cn) then return true end
        if ch:FindFirstChildOfClass("AnimationController")
            or ch:FindFirstChildOfClass("Animator")
            or ch:FindFirstChildWhichIsA("Animator", true)
            or ch:FindFirstChildOfClass("LocalScript")
            or ch:FindFirstChildOfClass("Configuration")
            or ch:FindFirstChild("Handle")
            or ch:FindFirstChild("Muzzle", true)
            or ch:FindFirstChild("FirePoint", true) then
            return true
        end
        if ch:GetAttribute("Weapon") ~= nil or ch:GetAttribute("WeaponName") ~= nil
            or ch:GetAttribute("Gun") ~= nil or ch:GetAttribute("FireRate") ~= nil
            or ch:GetAttribute("Ammo") ~= nil then
            return true
        end
        return false
    end

    local function getAnimTracksSafe(a) return a:GetPlayingAnimationTracks() end
    local function adjAnimSpeedSafe(tr, spd) tr:AdjustSpeed(spd) end

    local function boostRapidAnims(char, tool, mult, rapidOn, fastRelMult, noEquipOn, now, vmSig)
        local cam = workspace.CurrentCamera
        local animators = rapidPerf.anims
        if (not animators) or rapidPerf.animsChar ~= char or rapidPerf.animsTool ~= tool or rapidPerf.animsSig ~= vmSig or (now - rapidPerf.animsAt) >= 0.45 then
            animators = {}
            local seenAnim = {}
            local hum = char and char:FindFirstChildOfClass("Humanoid")
            if hum then
                local ha = hum:FindFirstChildOfClass("Animator") or hum
                if ha and not seenAnim[ha] then seenAnim[ha] = true; animators[#animators + 1] = ha end
            end
            if tool then
                for _, d in ipairs(tool:GetDescendants()) do
                    if (d:IsA("Animator") or d:IsA("AnimationController")) and not seenAnim[d] then
                        seenAnim[d] = true
                        animators[#animators + 1] = d
                    end
                end
            end
            if cam then
                for _, ch in ipairs(cam:GetChildren()) do
                    if ch:IsA("Model") and (ch == tool or isWeaponModelCandidate(ch)) then
                        for _, d in ipairs(ch:GetDescendants()) do
                            if (d:IsA("Animator") or d:IsA("AnimationController")) and not seenAnim[d] then
                                seenAnim[d] = true
                                animators[#animators + 1] = d
                            end
                        end
                    end
                end
            end
            rapidPerf.anims = animators
            rapidPerf.animsChar = char
            rapidPerf.animsTool = tool
            rapidPerf.animsSig = vmSig
            rapidPerf.animsAt = now
        end
        for ai = 1, #animators do
            local animObj = animators[ai]
            if animObj and animObj.Parent then
                local okT, tracks = pcall(getAnimTracksSafe, animObj)
                if okT and type(tracks) == "table" then
                    for i = 1, #tracks do
                        local tr = tracks[i]
                        local anim = tr and tr.Animation
                        if anim then
                            local ln = string.lower(anim.Name or "")
                            if fastRelMult and fastRelMult > 1 and ln:find("reload", 1, true) then
                                if tr.Speed < fastRelMult * 0.9 then
                                    pcall(adjAnimSpeedSafe, tr, fastRelMult)
                                end
                            elseif noEquipOn and (ln:find("equip", 1, true) or ln:find("draw", 1, true) or ln:find("deploy", 1, true) or ln:find("aim", 1, true)) then
                                if tr.Speed < 5.5 then
                                    pcall(adjAnimSpeedSafe, tr, 6)
                                end
                            elseif rapidOn then
                                local isBlocked = ln:find("idle", 1, true) or ln:find("walk", 1, true)
                                    or ln:find("run", 1, true) or ln:find("jump", 1, true)
                                    or ln:find("fall", 1, true) or ln:find("reload", 1, true)
                                    or ln:find("equip", 1, true) or ln:find("holster", 1, true)
                                    or ln:find("inspect", 1, true) or ln:find("aim", 1, true)
                                local isWeaponAnim = (not isBlocked) and (
                                    (tool and anim:IsDescendantOf(tool))
                                    or (cam and anim:IsDescendantOf(cam))
                                    or ln:find("fire", 1, true) or ln:find("shoot", 1, true) or ln:find("attack", 1, true)
                                    or ln:find("swing", 1, true) or ln:find("slash", 1, true) or ln:find("punch", 1, true)
                                    or ln:find("strike", 1, true) or ln:find("bolt", 1, true) or ln:find("pump", 1, true)
                                    or ln:find("cock", 1, true) or ln:find("shot", 1, true) or ln:find("recoil", 1, true)
                                )
                                if isWeaponAnim and tr.Speed < mult * 0.9 then
                                    pcall(adjAnimSpeedSafe, tr, mult)
                                end
                            end
                        end
                    end
                end
            end
        end
    end

    local function findEquippedWeaponKey(char)
        if char then
            local tool = char:FindFirstChildOfClass("Tool")
            if tool then
                rapidPerf.foundChar, rapidPerf.foundTool, rapidPerf.hadFoundTool = char, tool, true
                return tool
            end
            for _, ch in ipairs(char:GetChildren()) do
                if ch:IsA("Folder") then
                    local t = ch:FindFirstChildOfClass("Tool")
                    if t then
                        rapidPerf.foundChar, rapidPerf.foundTool, rapidPerf.hadFoundTool = char, t, true
                        return t
                    end
                end
            end
        end
        local nowF = clock()
        if rapidPerf.foundChar == char and (not rapidPerf.hadFoundTool) and (nowF - rapidPerf.findAt) < 0.14
            and (rapidPerf.foundTool == nil or rapidPerf.foundTool.Parent ~= nil) then
            return rapidPerf.foundTool
        end
        rapidPerf.hadFoundTool = false
        local found = nil
        local cam = workspace.CurrentCamera
        if cam then
            for _, ch in ipairs(cam:GetChildren()) do
                if isWeaponModelCandidate(ch) then
                    found = ch
                    break
                end
            end
        end
        if not found then
            for _, vmFolderName in ipairs({ "ViewModels", "Viewmodels", "FirstPerson" }) do
                local vmFolder = workspace:FindFirstChild(vmFolderName)
                if vmFolder then
                    for _, ch in ipairs(vmFolder:GetChildren()) do
                        if isWeaponModelCandidate(ch) then found = ch; break end
                    end
                end
                if found then break end
            end
        end
        if not found and char then
            for _, ch in ipairs(char:GetChildren()) do
                if ch:IsA("Model") and not ch:IsA("Accessory") and isWeaponModelCandidate(ch) then
                    found = ch
                    break
                end
            end
        end
        rapidPerf.foundChar, rapidPerf.foundTool, rapidPerf.findAt = char, found, nowF
        return found
    end

    local function isWeaponControllerName(sn)
        local isWepWord = sn:find("gun", 1, true) or sn:find("weapon", 1, true) or sn:find("shoot", 1, true)
            or sn:find("fire", 1, true) or sn:find("combat", 1, true) or sn:find("fps", 1, true)
            or sn:find("viewmodel", 1, true) or sn == "acs" or sn:find("acs_", 1, true)
            or sn:find("melee", 1, true) or sn:find("sword", 1, true) or sn:find("knife", 1, true)
            or sn:find("rifle", 1, true) or sn:find("pistol", 1, true) or sn:find("shotgun", 1, true)
            or sn:find("sniper", 1, true) or sn:find("recoil", 1, true) or sn:find("spread", 1, true)
            or sn:find("bullet", 1, true) or sn:find("projectile", 1, true) or sn:find("ballistic", 1, true)
            or sn:find("ammo", 1, true) or sn:find("reload", 1, true)
            or sn:find("armory", 1, true) or sn:find("arsenal", 1, true) or sn:find("blaster", 1, true)
            or sn:find("bow", 1, true) or sn:find("carbon", 1, true) or sn:find("fegun", 1, true)
            or sn:find("loadout", 1, true) or sn:find("rivals", 1, true)
            or sn:find("tool", 1, true) or sn:find("equip", 1, true)
        if isWepWord then return true end
        if sn:find("chat", 1, true) or sn:find("bubble", 1, true) or sn:find("emote", 1, true)
            or sn == "controlmodule" or sn == "cameramodule" or sn == "playerscriptsloader"
            or sn == "rbxcharacter" or sn:find("admin", 1, true) or sn:find("shop", 1, true)
            or sn:find("store", 1, true) or sn:find("badge", 1, true) or sn:find("music", 1, true)
            or sn:find("sound", 1, true) or sn:find("leader", 1, true) or sn:find("quest", 1, true)
            or sn:find("gui", 1, true) or sn == "ui" or sn:find("hud", 1, true) then
            return false
        end
        return sn:find("client", 1, true) or sn:find("handler", 1, true) or sn:find("controller", 1, true)
            or sn:find("framework", 1, true) or sn:find("inventory", 1, true) or sn:find("hotbar", 1, true)
            or sn:find("item", 1, true) or sn:find("raycast", 1, true) or sn:find("fastcast", 1, true)
            or sn:find("gear", 1, true) or sn:find("system", 1, true)
    end

    local function findSubByNameSet(tbl, nameSet, depth, seen)
        if type(tbl) ~= "table" or depth > 3 or seen[tbl] then return nil end
        seen[tbl] = true
        for k, v in next, tbl do
            if type(k) == "string" and type(v) == "table" and matchesNameSet(nameSet, k) then
                return v
            end
        end
        if depth < 3 then
            local checked = 0
            for _, v in next, tbl do
                if type(v) == "table" and not seen[v] then
                    checked = checked + 1
                    if checked > 192 then break end
                    local found = findSubByNameSet(v, nameSet, depth + 1, seen)
                    if found then return found end
                end
            end
        end
        return nil
    end

    local function addWeaponAliases(nameSet, rawName)
        if type(rawName) ~= "string" or rawName == "" then return end
        local ln = string.lower((rawName:gsub("^%s+", ""):gsub("%s+$", "")))
        if ln == "" then return end
        nameSet[ln] = true
        local stripped = ln:gsub("%s*%b[]", ""):gsub("%s*%b()", ""):gsub("^%s+", ""):gsub("%s+$", "")
        if stripped ~= "" and stripped ~= ln then
            nameSet[stripped] = true
        end
        local compact = (stripped ~= "" and stripped or ln):gsub("[%s_%-]", "")
        if compact ~= "" and #compact >= 2 then
            nameSet[compact] = true
        end
    end

    local function collectWeaponMetaNames(inst, nameSet)
        if not inst then return end
        addWeaponAliases(nameSet, inst.Name)
        pcall(function()
            for _, attrKey in ipairs({ "Weapon", "WeaponName", "Gun", "GunName", "ToolName", "ItemName", "DisplayName", "BaseName", "BaseWeapon", "Config", "Preset", "Id" }) do
                local v = inst:GetAttribute(attrKey)
                if type(v) == "string" then addWeaponAliases(nameSet, v) end
            end
        end)
        for _, ch in ipairs(inst:GetChildren()) do
            if ch:IsA("StringValue") then
                local ln = string.lower(ch.Name)
                if ln == "weapon" or ln == "weaponname" or ln == "gun" or ln == "gunname"
                    or ln == "toolname" or ln == "itemname" or ln == "basename" or ln == "config" or ln == "preset" then
                    addWeaponAliases(nameSet, ch.Value)
                end
            end
        end
    end

    local function buildViewModelSig(char, cam)
        local parts = {}
        if cam then
            for _, ch in ipairs(cam:GetChildren()) do
                if isWeaponModelCandidate(ch) then
                    parts[#parts + 1] = ch.Name
                end
            end
        end
        if char then
            for _, ch in ipairs(char:GetChildren()) do
                if ch:IsA("Tool") or (ch:IsA("Model") and not ch:IsA("Accessory") and isWeaponModelCandidate(ch)) then
                    parts[#parts + 1] = ch.Name
                end
            end
        end
        return table.concat(parts, "|")
    end

    local function restoreRapidEntry(entry)
        if not entry then return end
        for valObj, info in pairs(entry.values) do
            if info.cat ~= "deb" and info.kind ~= "ammo_cur" and info.kind ~= "ammo_res" and valObj and valObj.Parent then
                pcall(setValObjSafe, valObj, info.orig)
            end
        end
        for inst, attrMap in pairs(entry.attrs) do
            if inst and inst.Parent then
                for attrName, info in pairs(attrMap) do
                    if info.cat ~= "deb" and info.kind ~= "ammo_cur" and info.kind ~= "ammo_res" then
                        pcall(setAttrObjSafe, inst, attrName, info.orig)
                    end
                end
            end
        end
        for tbl, keys in pairs(entry.modules) do
            if not (entry.roFail and entry.roFail[tbl]) then
                for k, info in pairs(keys) do
                    if info.cat ~= "deb" and info.kind ~= "ammo_cur" and info.kind ~= "ammo_res" then
                        pcall(setTblKeySafe, tbl, k, info.orig)
                    end
                end
            end
        end
    end

    local function restoreRapidTools()
        rapidScanGen = rapidScanGen + 1
        rapidPerf.tool = nil
        rapidPerf.hadQuickTool = false
        rapidPerf.vmSig = ""
        rapidPerf.scanAt = 0
        rapidPerf.foundTool = nil
        rapidPerf.hadFoundTool = false
        rapidPerf.findAt = 0
        rapidPerf.equipAt = 0
        rapidPerf.animAt = 0
        rapidPerf.anims = nil
        rapidPerf.animsAt = 0
        rapidPerf.bpAt = 0
        rapidPerf.bpState = ""
        if next(rapidPatched) == nil then
            rapidLastMult = nil
            return
        end
        for _, entry in pairs(rapidPatched) do
            restoreRapidEntry(entry)
        end
        table.clear(rapidPatched)
        rapidLastMult = nil
    end

    local function startAsyncDeepWeaponScan(tool, entry, char, cam, isFallbackChar, nameSet, visitedInst, visitedTbl, wantCats, skipLocalPass)
        if entry.deepRunning then return end
        entry.deepRunning = true
        entry.deepTries = (entry.deepTries or 0) + 1
        entry.lastDeepAt = clock()
        rapidLastGcAt = entry.lastDeepAt
        local myGen = rapidScanGen
        task.spawn(function()
            local function aborted()
                return isUnloaded or myGen ~= rapidScanGen or rapidPatched[tool] ~= entry
            end
            local api = getRapidApi()
            local reqFn = getRequireFn()
            local toolScripts = {}
            local sliceT = clock()
            local function maybeYield(i)
                if (i % 180) == 0 and (clock() - sliceT) > 0.0025 then
                    task.wait()
                    sliceT = clock()
                    return aborted()
                end
                return false
            end

            local function scanTargetTable(tbl, onlyMatchedSub)
                if type(tbl) ~= "table" then return end
                local byTool = rawget(tbl, tool)
                if type(byTool) == "table" then
                    scanRapidTable(entry, byTool, 1, visitedTbl, "weapon", false)
                    return
                end
                if rawget(tbl, "Tool") == tool or rawget(tbl, "Weapon") == tool or rawget(tbl, "Gun") == tool or rawget(tbl, "Item") == tool then
                    scanRapidTable(entry, tbl, 1, visitedTbl, "weapon", false)
                    return
                end
                if next(nameSet) ~= nil then
                    local sub = findSubByNameSet(tbl, nameSet, 0, {})
                    if type(sub) == "table" then
                        scanRapidTable(entry, sub, 1, visitedTbl, "weapon", false)
                        return
                    end
                end
                if (not onlyMatchedSub) or hasWeaponSignature(tbl, nameSet) then
                    scanRapidTable(entry, tbl, 1, visitedTbl, "weapon", onlyMatchedSub == true)
                end
            end

            if not skipLocalPass then
                local rs = game:GetService("ReplicatedStorage")
                if rs and not aborted() then
                    local rsDesc = rs:GetDescendants()
                    for i = 1, #rsDesc do
                        if maybeYield(i) then entry.deepRunning = false return end
                        local desc = rsDesc[i]
                        local dn = string.lower(desc.Name)
                        local pn = desc.Parent and string.lower(desc.Parent.Name) or ""
                        local isBlockedRs = dn:find("admin", 1, true) or dn:find("anti", 1, true) or dn:find("cheat", 1, true)
                            or dn:find("ban", 1, true) or dn:find("kick", 1, true) or dn:find("security", 1, true)
                            or dn:find("server", 1, true) or dn:find("cmd", 1, true) or dn:find("log", 1, true)
                            or dn:find("analytics", 1, true) or dn:find("shop", 1, true) or dn:find("store", 1, true)
                            or dn:find("gui", 1, true) or dn == "ui" or dn:find("badge", 1, true)
                            or dn:find("music", 1, true) or dn:find("chat", 1, true) or dn:find("emote", 1, true)
                        local isWepRsName = dn:find("weapon", 1, true) or dn:find("gun", 1, true) or dn:find("armory", 1, true)
                            or dn:find("arsenal", 1, true) or dn:find("firearm", 1, true) or dn:find("melee", 1, true)
                            or dn:find("ballistic", 1, true) or dn:find("acs", 1, true) or dn:find("carbon", 1, true)
                            or dn:find("fegun", 1, true) or dn:find("weaponry", 1, true) or dn:find("ammo", 1, true)
                            or dn:find("tooldata", 1, true) or dn:find("toolstat", 1, true) or dn:find("itemstat", 1, true)
                            or dn:find("itemdata", 1, true) or dn:find("config", 1, true) or dn:find("setting", 1, true)
                            or dn:find("combat", 1, true) or dn:find("shoot", 1, true) or dn:find("gear", 1, true)
                            or dn:find("stat", 1, true) or dn:find("item", 1, true) or dn:find("tool", 1, true)
                            or pn:find("weapon", 1, true) or pn:find("gun", 1, true) or pn:find("armory", 1, true)
                            or pn:find("firearm", 1, true) or pn:find("ballistic", 1, true) or pn:find("tools", 1, true)
                            or pn:find("items", 1, true) or pn:find("configs", 1, true) or pn:find("combat", 1, true)
                        if matchesNameSet(nameSet, desc.Name) then
                            if desc:IsA("ModuleScript") and reqFn then
                                toolScripts[desc] = true
                                local okM, tbl = pcall(reqFn, desc)
                                if okM and type(tbl) == "table" then
                                    scanTargetTable(tbl, false)
                                end
                            elseif desc:IsA("Folder") or desc:IsA("Configuration") or desc:IsA("Model") or desc:IsA("Tool") then
                                scanRapidContainer(entry, desc, visitedInst, visitedTbl, reqFn)
                            end
                        elseif reqFn and desc:IsA("ModuleScript") and (not isBlockedRs) and isWepRsName then
                            toolScripts[desc] = true
                            local okM, tbl = pcall(reqFn, desc)
                            if okM and type(tbl) == "table" then
                                scanTargetTable(tbl, true)
                            end
                        end
                    end
                end

                local function collectScriptContainer(root, filterByName)
                    if not root or aborted() then return end
                    local list = root:GetDescendants()
                    for i = 1, #list do
                        if maybeYield(i) then return end
                        local desc = list[i]
                        if desc:IsA("LocalScript") then
                            if (not filterByName) or isWeaponControllerName(string.lower(desc.Name)) then
                                toolScripts[desc] = true
                                if api.getsenv then
                                    local okE, env = pcall(api.getsenv, desc)
                                    if okE and type(env) == "table" then
                                        scanTargetTable(env, filterByName)
                                    end
                                end
                            end
                        elseif desc:IsA("ModuleScript") then
                            if (not filterByName) or isWeaponControllerName(string.lower(desc.Name)) then
                                toolScripts[desc] = true
                                if reqFn then
                                    local okM, tbl = pcall(reqFn, desc)
                                    if okM and type(tbl) == "table" then
                                        scanTargetTable(tbl, filterByName)
                                    end
                                end
                            end
                        end
                    end
                end

                if not isFallbackChar and not aborted() then
                    collectScriptContainer(tool, false)
                end
                if cam and not aborted() then
                    for _, ch in ipairs(cam:GetChildren()) do
                        if ch:IsA("Model") and ch ~= tool and isWeaponModelCandidate(ch) then
                            collectScriptContainer(ch, false)
                        end
                    end
                end
                if LP and not aborted() then
                    collectScriptContainer(LP:FindFirstChildOfClass("PlayerScripts"), true)
                    collectScriptContainer(LP:FindFirstChildOfClass("Backpack"), true)
                    collectScriptContainer(LP:FindFirstChildOfClass("PlayerGui"), true)
                end
                local rf = game:GetService("ReplicatedFirst")
                if rf and not aborted() then
                    collectScriptContainer(rf, true)
                end
                if char and (isFallbackChar or char ~= tool) and not aborted() then
                    collectScriptContainer(char, true)
                end

                if aborted() then entry.deepRunning = false return end

                if api.getgc and api.getupvalues and next(toolScripts) ~= nil and not aborted() then
                    local okF, fns = pcall(api.getgc, false)
                    if okF and type(fns) == "table" then
                        local isLua = api.islclosure
                        local seenFn = {}
                        local function scanFnUps(fnNode, depthUp)
                            if depthUp > 3 or seenFn[fnNode] then return end
                            seenFn[fnNode] = true
                            local okU, ups = pcall(api.getupvalues, fnNode)
                            if okU and type(ups) == "table" then
                                for _, uv in pairs(ups) do
                                    if type(uv) == "table" then
                                        scanTargetTable(uv, false)
                                    elseif type(uv) == "function" and (not isLua or isLua(uv)) and depthUp < 3 then
                                        scanFnUps(uv, depthUp + 1)
                                    end
                                end
                            end
                        end
                        sliceT = clock()
                        for i = 1, #fns do
                            if (i % 700) == 0 and (clock() - sliceT) > 0.0025 then
                                task.wait()
                                sliceT = clock()
                                if aborted() then entry.deepRunning = false return end
                            end
                            local fn = fns[i]
                            if type(fn) == "function" and (not isLua or isLua(fn)) then
                                local okEnv, fenv = pcall(getfenv, fn)
                                local fscr = okEnv and type(fenv) == "table" and (rawget(fenv, "script") or fenv.script) or nil
                                if fscr and toolScripts[fscr] then
                                    scanFnUps(fn, 1)
                                end
                            end
                        end
                    end
                end
            end

            local needGcStill = false
            if wantCats and ((not entry.gcDone) or (not entry.gcDone2 and skipLocalPass)) then
                for _, isWanted in pairs(wantCats) do
                    if isWanted then
                        needGcStill = true
                        break
                    end
                end
            end

            if api.getgc and needGcStill and not aborted() then
                local okG, objs = pcall(api.getgc, true)
                if okG and type(objs) == "table" then
                    local hasNames = next(nameSet) ~= nil
                    local seenSub = {}
                    sliceT = clock()
                    for i = 1, #objs do
                        if (i % 900) == 0 and (clock() - sliceT) > 0.0025 then
                            task.wait()
                            sliceT = clock()
                            if aborted() then entry.deepRunning = false return end
                        end
                        local obj = objs[i]
                        if type(obj) == "table" and not visitedTbl[obj] then
                            local sub = rawget(obj, tool)
                            if type(sub) ~= "table" then sub = nil end
                            if (not sub) and (rawget(obj, "Tool") == tool or rawget(obj, "Weapon") == tool or rawget(obj, "Gun") == tool or rawget(obj, "Item") == tool) then
                                scanRapidTable(entry, obj, 1, visitedTbl, "weapon", false)
                            else
                                if (not sub) and hasNames then
                                    for k, v in next, obj do
                                        if type(k) == "string" and type(v) == "table" and matchesNameSet(nameSet, k) then
                                            sub = v
                                            break
                                        end
                                    end
                                    if not sub then
                                        table.clear(seenSub)
                                        sub = findSubByNameSet(obj, nameSet, 0, seenSub)
                                    end
                                end
                                if type(sub) == "table" then
                                    scanRapidTable(entry, sub, 1, visitedTbl, "weapon", false)
                                elseif hasWeaponSignature(obj, nameSet) then
                                    scanRapidTable(entry, obj, 1, visitedTbl, "weapon", true)
                                end
                            end
                        end
                    end
                end
                if entry.gcDone then
                    entry.gcDone2 = true
                else
                    entry.gcDone = true
                end
            end

            entry.deepDone = true
            entry.deepRunning = false
            rapidLastMult = nil
        end)
    end

    local function applyRapidToChar(char, A, W, now)
        if Westbound and ((Westbound.isModActive and Westbound.isModActive()) or (Westbound.isSupported and Westbound.isSupported())) then
            if next(rapidPatched) ~= nil then
                restoreRapidTools()
            end
            return
        end
        local rapidOn = (A.SilentRapidFire == true)
        local mult = clamp(A.SilentRapidMult or 3.0, 1.1, 15.0)
        local recoilOn = (W and W.NoRecoil == true and W.NoRecoilTables ~= false) or false
        local recoilKeep = recoilOn and clamp(1 - (W.RecoilReducePct or 100) / 100, 0, 1) or 1
        local spreadOn = (W and W.NoSpread == true) or false
        local spreadKeep = spreadOn and clamp(1 - (W.SpreadReducePct or 100) / 100, 0, 1) or 1
        local infAmmoOn = (W and W.InfAmmo == true) or false
        local noReloadOn = (W and W.InfAmmoNoReload ~= false) or false
        local fastReloadOn = (W and W.FastReload == true) or false
        local reloadMult = clamp((W and W.ReloadMult) or 4.0, 1.5, 10.0)
        local instantReload = (W and W.InstantReload == true) or false
        local noEquipOn = (W and W.NoEquipDelay == true) or false
        local rangeOn = (W and W.RangeBoost == true) or false
        local rangeMult = clamp((W and W.RangeMult) or 5.0, 1.5, 20.0)
        local bspeedOn = (W and W.BulletSpeedBoost == true) or false
        local bspeedMult = clamp((W and W.BulletSpeedMult) or 3.0, 1.5, 10.0)
        local bdropOn = (W and W.NoBulletDrop == true) or false

        local stateKey = string.format("%s:%.3f:%.3f:%.3f:%s:%s:%s:%.2f:%s:%s:%s:%.2f:%s:%.2f:%s",
            rapidOn and "1" or "0", mult, recoilKeep, spreadKeep,
            infAmmoOn and "1" or "0", noReloadOn and "1" or "0", fastReloadOn and "1" or "0", reloadMult,
            instantReload and "1" or "0", noEquipOn and "1" or "0", rangeOn and "1" or "0", rangeMult,
            bspeedOn and "1" or "0", bspeedMult, bdropOn and "1" or "0")

        if (now - (rapidPerf.bpAt or 0)) >= 0.45 or rapidPerf.bpState ~= stateKey then
            local stateChanged = (rapidPerf.bpState ~= stateKey)
            rapidPerf.bpAt = now
            rapidPerf.bpState = stateKey
            local bp = LP and LP:FindFirstChildOfClass("Backpack")
            if bp then
                local reqFnBp = getRequireFn()
                for _, bpTool in ipairs(bp:GetChildren()) do
                    if bpTool:IsA("Tool") then
                        local bpEntry = rapidPatched[bpTool]
                        if not bpEntry then
                            bpEntry = { values = {}, attrs = {}, modules = {}, cats = {}, roFail = {}, ammoMaxTbl = {}, ammoMaxVal = nil, ammoCurMax = nil, hasAmmo = false, lastAmmoRetry = now, nativeAuto = false, deepDone = false, gcDone = false, gcDone2 = false, camScanned = false, deepRunning = false, deepTries = 0, lastDeepAt = 0, vmSig = nil }
                            scanRapidContainer(bpEntry, bpTool, {}, {}, reqFnBp)
                            rapidPatched[bpTool] = bpEntry
                            applyRapidEntry(bpTool, bpEntry, mult, rapidOn, recoilOn, recoilKeep, spreadOn, spreadKeep, infAmmoOn, noReloadOn, fastReloadOn, reloadMult, instantReload, noEquipOn, rangeOn, rangeMult, bspeedOn, bspeedMult, bdropOn)
                        elseif stateChanged then
                            applyRapidEntry(bpTool, bpEntry, mult, rapidOn, recoilOn, recoilKeep, spreadOn, spreadKeep, infAmmoOn, noReloadOn, fastReloadOn, reloadMult, instantReload, noEquipOn, rangeOn, rangeMult, bspeedOn, bspeedMult, bdropOn)
                        end
                    end
                end
            end
        end

        local cam = workspace.CurrentCamera
        local tool = findEquippedWeaponKey(char)
        local isFallbackChar = false
        if not tool then
            if char and char.Parent then
                tool = char
                isFallbackChar = true
            else
                return
            end
        end
        local justEquipped = (rapidPerf.tool ~= tool or rapidPerf.char ~= char)
        local vmSig = rapidPerf.vmSig
        if justEquipped or (now - rapidPerf.scanAt) >= 0.25 then
            vmSig = buildViewModelSig(char, cam)
            if justEquipped then
                rapidPerf.equipAt = now
            end
            rapidPerf.char = char
            rapidPerf.tool = tool
            rapidPerf.vmSig = vmSig
            rapidPerf.scanAt = now
        end
        local entry = rapidPatched[tool]
        if entry and (isFallbackChar or (tool:IsA("Model") and not tool:IsA("Tool"))) and entry.vmSig ~= nil and entry.vmSig ~= vmSig then
            restoreRapidEntry(entry)
            rapidPatched[tool] = nil
            entry = nil
        end

        local debBypassOn = (rapidOn and A.SilentRapidWaitBypass == true and (visState.m1Down or visState.autoHeldM1))
        if not isFallbackChar then
            local wantRapidAnim = rapidOn and A.SilentRapidAnim ~= false
            local fastRelMult = fastReloadOn and (instantReload and 12 or reloadMult) or ((infAmmoOn and noReloadOn) and 10 or 0)
            local activeAnimWindow = (visState.m1Down or visState.autoHeldM1 or (now - visState.lastShotAt) <= 0.65 or (now - (rapidPerf.equipAt or 0)) <= 0.85)
            local animInterval = activeAnimWindow and 0.08 or (fastRelMult > 1 and 0.16 or nil)
            if animInterval and (wantRapidAnim or fastRelMult > 1 or noEquipOn)
                and (rapidPerf.animTool ~= tool or rapidPerf.animChar ~= char or (now - rapidPerf.animAt) >= animInterval) then
                rapidPerf.animAt = now
                rapidPerf.animTool = tool
                rapidPerf.animChar = char
                boostRapidAnims(char, tool, mult, wantRapidAnim, fastRelMult, noEquipOn, now, vmSig)
            end
        end
        local deepOn = (rapidOn and A.SilentRapidDeepScan ~= false)
            or recoilOn
            or (spreadOn and W.NoSpreadDeep ~= false)
            or (infAmmoOn and W.InfAmmoDeep ~= false)
            or fastReloadOn or noEquipOn or rangeOn or bspeedOn or bdropOn
        local wantCats = {
            rapid = (rapidOn and A.SilentRapidDeepScan ~= false) or false,
            recoil = recoilOn,
            spread = (spreadOn and W.NoSpreadDeep ~= false) or false,
            ammo = (infAmmoOn and W.InfAmmoDeep ~= false) or false,
            noreload = fastReloadOn or (infAmmoOn and noReloadOn) or false,
            noequip = noEquipOn or false,
            range = rangeOn or false,
            bspeed = bspeedOn or false,
            bdrop = bdropOn or false,
        }
        local needGc = (entry ~= nil) and deepOn and (
            (not entry.gcDone)
            or ((not entry.gcDone2) and (now - (rapidPerf.equipAt or 0)) >= 1.25 and (
                (wantCats.rapid and not entry.cats.rapid)
                or (wantCats.recoil and not entry.cats.recoil)
                or (wantCats.spread and not entry.cats.spread)
                or (wantCats.ammo and not entry.cats.ammo)
                or (wantCats.noreload and not entry.cats.noreload)
            ))
        )
        local retryContainers = (entry ~= nil and (not entry.deepRunning) and infAmmoOn and (not entry.hasAmmo) and (now - (entry.lastAmmoRetry or 0)) >= 3.0)
        local emptyDeepRetry = (entry ~= nil and (not entry.deepRunning) and deepOn and entry.deepDone and (entry.deepTries or 1) < 2
            and next(entry.values) == nil and next(entry.attrs) == nil and next(entry.modules) == nil
            and (now - (entry.lastDeepAt or 0)) >= 3.5)
        if not entry or retryContainers or emptyDeepRetry or ((deepOn and (not entry.deepDone or needGc)) and not entry.deepRunning and (now - rapidLastGcAt) >= 0.65) then
            local isNew = (entry == nil)
            if isNew then
                entry = { values = {}, attrs = {}, modules = {}, cats = {}, roFail = {}, ammoMaxTbl = {}, ammoMaxVal = nil, ammoCurMax = nil, hasAmmo = false, lastAmmoRetry = now, nativeAuto = false, deepDone = false, gcDone = false, gcDone2 = false, camScanned = false, deepRunning = false, deepTries = 0, lastDeepAt = 0, vmSig = vmSig }
            else
                if retryContainers then entry.lastAmmoRetry = now end
                if emptyDeepRetry then entry.deepDone = false; entry.gcDone = false; entry.gcDone2 = false end
                entry.vmSig = vmSig
            end
            local reqFn = getRequireFn()
            local visitedInst, visitedTbl = {}, {}
            local nameSet = {}
            if not isFallbackChar then
                collectWeaponMetaNames(tool, nameSet)
            end
            if isNew or retryContainers or emptyDeepRetry or (not isFallbackChar and not entry.camScanned) then
                if not isFallbackChar and (isNew or retryContainers or emptyDeepRetry) then
                    scanRapidContainer(entry, tool, visitedInst, visitedTbl, reqFn)
                end
                if infAmmoOn or isFallbackChar then
                    scanExtraAmmoContainer(entry, char, visitedInst)
                    scanExtraAmmoContainer(entry, LP, visitedInst)
                end
                if cam then
                    for _, ch in ipairs(cam:GetChildren()) do
                        if ch:IsA("Model") then
                            local cn = string.lower(ch.Name)
                            if ch == tool or ((not isFallbackChar) and cn == string.lower(tool.Name)) or isWeaponModelCandidate(ch) then
                                if ch ~= tool then
                                    collectWeaponMetaNames(ch, nameSet)
                                    scanRapidContainer(entry, ch, visitedInst, visitedTbl, reqFn)
                                end
                                for _, vmChild in ipairs(ch:GetChildren()) do
                                    if vmChild:IsA("Model") or vmChild:IsA("Tool") or vmChild:IsA("Configuration") then
                                        local vmn = string.lower(vmChild.Name)
                                        if not (vmn:find("arm", 1, true) or vmn:find("hand", 1, true) or vmn:find("sleeve", 1, true)
                                            or vmn:find("glove", 1, true) or vmn:find("rig", 1, true) or vmn:find("torso", 1, true)
                                            or vmn:find("head", 1, true) or vmn:find("humanoid", 1, true)) then
                                            collectWeaponMetaNames(vmChild, nameSet)
                                        end
                                    end
                                end
                            end
                        end
                    end
                    if not isFallbackChar then entry.camScanned = true end
                end
            elseif cam then
                for _, ch in ipairs(cam:GetChildren()) do
                    if ch:IsA("Model") and (ch == tool or isWeaponModelCandidate(ch)) then
                        for _, vmChild in ipairs(ch:GetChildren()) do
                            if vmChild:IsA("Model") or vmChild:IsA("Tool") then
                                local vmn = string.lower(vmChild.Name)
                                if not (vmn:find("arm", 1, true) or vmn:find("hand", 1, true) or vmn:find("sleeve", 1, true)
                                    or vmn:find("glove", 1, true) or vmn:find("rig", 1, true)) then
                                    addWeaponAliases(nameSet, vmChild.Name)
                                end
                            end
                        end
                    end
                end
            end
            rapidPatched[tool] = entry
            applyRapidEntry(tool, entry, mult, rapidOn, recoilOn, recoilKeep, spreadOn, spreadKeep, infAmmoOn, noReloadOn, fastReloadOn, reloadMult, instantReload, noEquipOn, rangeOn, rangeMult, bspeedOn, bspeedMult, bdropOn)
            if debBypassOn then applyDebounceBypass(tool, entry) end
            rapidLastMult = stateKey
            rapidLastPoll = now
            local needGcNow = deepOn and (not entry.gcDone)
            if ((deepOn and not entry.deepDone) or needGcNow) and not entry.deepRunning then
                local skipLocal = (entry.deepDone == true)
                startAsyncDeepWeaponScan(tool, entry, char, cam, isFallbackChar, nameSet, visitedInst, visitedTbl, wantCats, skipLocal)
            end
        else
            local isShootingNow = (visState.m1Down or visState.autoHeldM1 or (now - visState.lastShotAt) <= 0.28)
            local pollRate = ((infAmmoOn or recoilOn or spreadOn) and isShootingNow) and 0.04
                or (infAmmoOn and 0.14)
                or (fastReloadOn and isShootingNow and 0.04)
                or 0.28
            if justEquipped or rapidLastMult ~= stateKey or (now - rapidLastPoll) >= pollRate then
                applyRapidEntry(tool, entry, mult, rapidOn, recoilOn, recoilKeep, spreadOn, spreadKeep, infAmmoOn, noReloadOn, fastReloadOn, reloadMult, instantReload, noEquipOn, rangeOn, rangeMult, bspeedOn, bspeedMult, bdropOn)
                if debBypassOn then applyDebounceBypass(tool, entry) end
                rapidLastMult = stateKey
                rapidLastPoll = now
            elseif debBypassOn then
                applyDebounceBypass(tool, entry)
            end
        end
    end

    local function isToolAuto(tool)
        if not tool then return false end
        local e = rapidPatched[tool]
        return (e ~= nil and e.nativeAuto == true)
    end
    local pingState = { pingMs = 60, lastPoll = 0 }
    local function newPredTracker()
        return {
            part = nil,
            char = nil,
            lastPos = nil,
            lastTime = 0,
            smoothVel = v3(0, 0, 0),
            prevVel = v3(0, 0, 0),
            accel = v3(0, 0, 0),
        }
    end
    local aimPredTrack = newPredTracker()
    local silentPredTrack = newPredTracker()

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

    local function getMouse1Press()
        local g = getgenv_()
        if type(mouse1press) == "function" then return mouse1press end
        if g and type(g.mouse1press) == "function" then return g.mouse1press end
        return nil
    end

    local function getMouse1Release()
        local g = getgenv_()
        if type(mouse1release) == "function" then return mouse1release end
        if g and type(g.mouse1release) == "function" then return g.mouse1release end
        return nil
    end

    local function getVirtualUser()
        if vuSvc == false then return nil end
        if vuSvc == nil then
            local ok, v = pcall(function() return game:GetService("VirtualUser") end)
            vuSvc = (ok and v) or false
        end
        return vuSvc or nil
    end

    local function getVirtualInput()
        if visState.vimSvc == false then return nil end
        if visState.vimSvc == nil then
            local ok, v = pcall(function() return game:GetService("VirtualInputManager") end)
            visState.vimSvc = (ok and v) or false
        end
        return visState.vimSvc or nil
    end

    local function getClickXY(cam)
        local c = cam or workspace.CurrentCamera
        if UIS.MouseBehavior == Enum.MouseBehavior.Default then
            local ml = UIS:GetMouseLocation()
            return floor(ml.X + 0.5), floor(ml.Y + 0.5)
        end
        local vp = c and c.ViewportSize or v2(1280, 720)
        return floor(vp.X * 0.5), floor(vp.Y * 0.5)
    end

    local function getFireSignal()
        local g = getgenv_()
        if type(firesignal) == "function" then return firesignal end
        if g and type(g.firesignal) == "function" then return g.firesignal end
        return nil
    end

    local function releaseAutoM1(cam)
        if visState.autoHeldM1 then
            visState.autoHeldM1 = false
            visState.autoReleaseAt = 0
            local rel = getMouse1Release()
            if rel then pcall(rel) end
            if visState.vimHeld then
                visState.vimHeld = false
                local vim = getVirtualInput()
                if vim then
                    local cx, cy = getClickXY(cam)
                    visState.syntheticClick = true
                    pcall(function() vim:SendMouseButtonEvent(cx, cy, 0, false, game, 0) end)
                    visState.syntheticClick = false
                end
            end
            if visState.vuHeld then
                visState.vuHeld = false
                local vu = getVirtualUser()
                if vu then
                    local c = cam or workspace.CurrentCamera
                    pcall(function() vu:Button1Up(v2(0, 0), c and c.CFrame or cfNew()) end)
                end
            end
            if visState.m1PressWorks == false then
                local fs = getFireSignal()
                if fs then
                    if silentState.mouse then pcall(fs, silentState.mouse.Button1Up) end
                    if visState.m1InputObj then
                        visState.syntheticClick = true
                        pcall(fs, UIS.InputEnded, visState.m1InputObj, false)
                        visState.syntheticClick = false
                    end
                end
            end
        end
    end

    local function ensureSilentMouse()
        if silentState.mouse == nil and LP then
            local okM, m = pcall(function() return LP:GetMouse() end)
            if okM and m then silentState.mouse = m end
        end
    end

    local function fireRapidPulse(tool, burstCount, fs)
        fs = fs or getFireSignal()
        ensureSilentMouse()
        local isAuto = isToolAuto(tool)
        local isToolInst = (tool ~= nil and tool:IsA("Tool"))
        local needsClickSignal = (not isToolInst) or (not isAuto)
        local firedAny = isToolInst
        for _ = 1, burstCount do
            if isToolInst then
                pcall(activateToolSafe, tool)
                if fs and tool.ManualActivationOnly then
                    pcall(fs, tool.Activated)
                end
            end
            if needsClickSignal then
                if fs and (silentState.mouse or visState.m1InputObj) then
                    if silentState.mouse then
                        pcall(fs, silentState.mouse.Button1Up)
                        pcall(fs, silentState.mouse.Button1Down)
                        firedAny = true
                    end
                    if visState.m1InputObj then
                        visState.syntheticClick = true
                        pcall(fs, UIS.InputEnded, visState.m1InputObj, false)
                        pcall(fs, UIS.InputBegan, visState.m1InputObj, false)
                        visState.syntheticClick = false
                        firedAny = true
                    end
                else
                    local vu = getVirtualUser()
                    if vu then
                        local c = workspace.CurrentCamera
                        pcall(function()
                            vu:CaptureController()
                            vu:Button1Down(v2(0, 0), c and c.CFrame or cfNew())
                            vu:Button1Up(v2(0, 0), c and c.CFrame or cfNew())
                        end)
                        firedAny = true
                    end
                end
            end
        end
        return firedAny
    end

    local function fireAutoInput(tool, burstCount, holdRate, nowFrame, cam)
        local fs = getFireSignal()
        ensureSilentMouse()
        local isToolInst = (tool ~= nil and tool:IsA("Tool"))
        if isToolInst then
            for _ = 1, burstCount do
                pcall(activateToolSafe, tool)
                if fs and tool.ManualActivationOnly then
                    pcall(fs, tool.Activated)
                end
            end
        end
        local m1p, m1r = getMouse1Press(), getMouse1Release()
        local didSignal = false
        if m1p and m1r then
            pcall(m1p)
            didSignal = true
        elseif not isToolInst then
            local m1 = getMouse1Click()
            if m1 then
                for _ = 1, burstCount do pcall(m1) end
                didSignal = true
            end
        end
        if (not m1p) or (not m1r) or visState.m1PressWorks == false then
            local vim = getVirtualInput()
            if vim then
                local cx, cy = getClickXY(cam)
                visState.syntheticClick = true
                local okV = pcall(function() vim:SendMouseButtonEvent(cx, cy, 0, true, game, 0) end)
                visState.syntheticClick = false
                if okV then
                    visState.vimHeld = true
                    didSignal = true
                end
            end
            local vu = getVirtualUser()
            if vu then
                local c = cam or workspace.CurrentCamera
                pcall(function()
                    vu:CaptureController()
                    vu:Button1Down(v2(0, 0), c and c.CFrame or cfNew())
                end)
                visState.vuHeld = true
                didSignal = true
            end
            if fs then
                if silentState.mouse then
                    pcall(fs, silentState.mouse.Button1Down)
                    didSignal = true
                end
                if visState.m1InputObj then
                    visState.syntheticClick = true
                    pcall(fs, UIS.InputBegan, visState.m1InputObj, false)
                    visState.syntheticClick = false
                    didSignal = true
                end
            end
        end
        if didSignal or (not isToolInst) then
            visState.autoHeldM1 = true
            visState.autoPressAt = nowFrame
            visState.autoReleaseAt = nowFrame + clamp(holdRate * 0.62, 0.025, 0.085)
            return true
        end
        return isToolInst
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
        local menuOpen = (Library and Library._window and Library._window._visible) == true
        local useMouse = shouldUseMouse(cam, A)
        if useMouse and (not menuOpen) and UIS.MouseEnabled and A.AimMode == "Мышь (mousemoverel)" and UIS.MouseBehavior == Enum.MouseBehavior.Default then
            return UIS:GetMouseLocation()
        end
        return v2(vp.X * 0.5, vp.Y * 0.5)
    end

    local function getSilentFovCenter(cam, A)
        if A and A.SilentFollowCursor == false then
            local vp = cam.ViewportSize
            return v2(vp.X * 0.5, vp.Y * 0.5)
        end
        local menuOpen = (Library and Library._window and Library._window._visible) == true
        if (not menuOpen) and UIS.MouseEnabled and UIS.MouseBehavior == Enum.MouseBehavior.Default then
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
        local keyName = (o and type(o.Value) == "string" and o.Value ~= "") and o.Value or "None"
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
        local keyName = (o and type(o.Value) == "string" and o.Value ~= "") and o.Value or "None"
        if mode == "Всегда (Always)" or keyName == "None" then
            return true
        elseif mode == "Переключение (Toggle)" then
            return silentToggleActive
        end
        return isKeyHeld(keyName, true)
    end

    local function isSegmentVisibleToChar(origin, targetPos, char, smart)
        local delta = targetPos - origin
        if delta.Magnitude < 0.01 then return true end
        local cam = silentState.cam or workspace.CurrentCamera
        tclear(visIgnore)
        if cam then visIgnore[#visIgnore + 1] = cam end
        if LP and LP.Character then visIgnore[#visIgnore + 1] = LP.Character end
        local myCustom = LP and getChar(LP)
        if myCustom and myCustom ~= (LP and LP.Character) then visIgnore[#visIgnore + 1] = myCustom end
        local nowIgn = clock()
        if (nowIgn - silentState.wsIgnAt) > 1.0 then
            silentState.wsIgnAt = nowIgn
            tclear(silentState.wsIgnList)
            for _, ignName in ipairs({ "Effects", "Debris", "RayIgnore" }) do
                local ign = workspace:FindFirstChild(ignName)
                if ign then silentState.wsIgnList[#silentState.wsIgnList + 1] = ign end
            end
        end
        local ignList = silentState.wsIgnList
        for i = 1, #ignList do
            visIgnore[#visIgnore + 1] = ignList[i]
        end
        visParams.FilterDescendantsInstances = visIgnore
        local totalLen = delta.Magnitude
        local unitDir = delta / totalLen
        local traveled = 0
        while traveled < totalLen do
            local segLen = min(14000, totalLen - traveled)
            local segOrigin = origin + unitDir * traveled
            local segDelta = unitDir * segLen
            local segClear = false
            for _ = 1, (smart and 16 or 1) do
                local hit = rawRay(segOrigin, segDelta, visParams)
                if not hit then
                    segClear = true
                    break
                end
                local inst = hit.Instance
                if inst:IsDescendantOf(char) then return true end
                if inst:IsA("Terrain") then return false end
                local canSkip = smart and (inst.Transparency >= 0.85 or (inst.Transparency >= 0.35 and (inst.Material == Enum.Material.Glass or not inst.CanCollide)))
                if canSkip then
                    visIgnore[#visIgnore + 1] = inst
                    visParams.FilterDescendantsInstances = visIgnore
                else
                    return false
                end
            end
            if not segClear then
                local finalHit = rawRay(segOrigin, segDelta, visParams)
                if finalHit then
                    if finalHit.Instance:IsDescendantOf(char) then return true end
                    return false
                end
            elseif origFindRayIgnore then
                for _ = 1, 4 do
                    ticks.rawRayDepth += 1
                    local okF, hitF = pcall(origFindRayIgnore, workspace, Ray.new(segOrigin, segDelta), visIgnore, false, true)
                    ticks.rawRayDepth -= 1
                    if not (okF and hitF) then break end
                    if hitF:IsDescendantOf(char) then return true end
                    if hitF:IsA("Terrain") then return false end
                    local canSkipF = smart and (hitF.Transparency >= 0.85 or (hitF.Transparency >= 0.35 and (hitF.Material == Enum.Material.Glass or not hitF.CanCollide)))
                    if (not smart and hitF.Transparency < 0.85) or (not canSkipF and hitF.Transparency < 0.35) then
                        return false
                    end
                    visIgnore[#visIgnore + 1] = hitF
                end
            end
            traveled += segLen
        end
        return true
    end

    local function isAimVisible(cam, char, part, A)
        if not A.WallCheck then return true end
        return isSegmentVisibleToChar(cam.CFrame.Position, partPos(part), char, cfg().ESP.SmartVisCheck)
    end

    local function boxSurfaceLocal(cf, hx, hy, hz, worldDir)
        local ld = cf:VectorToObjectSpace(worldDir)
        local m = max(abs(ld.X) / hx, abs(ld.Y) / hy, abs(ld.Z) / hz)
        if m < 1e-5 then return v3(0, 0, 0) end
        return v3(ld.X / m, ld.Y / m, ld.Z / m)
    end

    local function findBigHitboxPeekPoint(cam, char, part, A, center, fovRad, ignoreFov)
        if not A._allowBigHitboxPeek then return nil, nil end
        local sz = part.Size
        if max(sz.X, sz.Y, sz.Z) < 1.95 then return nil, nil end
        local cf = part.CFrame
        local cPos = cf.Position
        local camPos = cam.CFrame.Position
        local deltaC = cPos - camPos
        local distC = deltaC.Magnitude
        if distC < 0.05 then return v3(0, 0, 0), 0 end

        local halfDiag = 0.5 * sz.Magnitude
        local scrC = cam:WorldToViewportPoint(cPos)
        if scrC.Z < -halfDiag then return nil, nil end
        if (not ignoreFov) and scrC.Z > 0.5 then
            local vpH = cam.ViewportSize.Y
            local tanHalf = math.tan(math.rad(clamp(cam.FieldOfView or 70, 10, 120) * 0.5))
            local projRad = (halfDiag / max(0.5, scrC.Z)) * (vpH * 0.5 / max(0.05, tanHalf))
            if (v2(scrC.X, scrC.Y) - center).Magnitude > (fovRad + projRad + 24) then
                return nil, nil
            end
        end

        local mX = min(0.06, sz.X * 0.03)
        local mY = min(0.06, sz.Y * 0.03)
        local mZ = min(0.06, sz.Z * 0.03)
        local hx = max(0.02, sz.X * 0.5 - mX)
        local hy = max(0.02, sz.Y * 0.5 - mY)
        local hz = max(0.02, sz.Z * 0.5 - mZ)

        local toTarget = deltaC / distC
        local camR = safeUnit(toTarget:Cross(UP_AXIS), cam.CFrame.RightVector)
        local camU = safeUnit(camR:Cross(toTarget), cam.CFrame.UpVector)

        local probeDirs = {
            camR, -camR, camU, -camU, -toTarget,
            camR + camU, camR - camU, -camR + camU, -camR - camU,
            camR - toTarget * 0.65, -camR - toTarget * 0.65,
            camU - toTarget * 0.65, -camU - toTarget * 0.65,
        }

        local smart = cfg().ESP.SmartVisCheck
        local checkWall = (A.WallCheck == true)
        local bestOff, bestD2 = nil, math.huge

        for pi = 1, #probeDirs do
            local locOff = boxSurfaceLocal(cf, hx, hy, hz, probeDirs[pi])
            local wPos = cf:PointToWorldSpace(locOff)
            local scr, on = cam:WorldToViewportPoint(wPos)
            if on and scr.Z > 0 then
                local d2 = (v2(scr.X, scr.Y) - center).Magnitude
                if (ignoreFov or d2 <= fovRad) and d2 < bestD2 then
                    if (not checkWall) or isSegmentVisibleToChar(camPos, wPos, char, smart) then
                        bestOff, bestD2 = locOff, d2
                    end
                end
            elseif ignoreFov and (not checkWall) then
                bestOff, bestD2 = locOff, 10000 + distC
                break
            end
        end

        if not bestOff then
            for sx = -1, 1, 2 do
                for sy = -1, 1, 2 do
                    for szSign = -1, 1, 2 do
                        local locOff = v3(sx * hx, sy * hy, szSign * hz)
                        local wPos = cf:PointToWorldSpace(locOff)
                        local scr, on = cam:WorldToViewportPoint(wPos)
                        if on and scr.Z > 0 then
                            local d2 = (v2(scr.X, scr.Y) - center).Magnitude
                            if (ignoreFov or d2 <= fovRad) and d2 < bestD2 then
                                if (not checkWall) or isSegmentVisibleToChar(camPos, wPos, char, smart) then
                                    bestOff, bestD2 = locOff, d2
                                end
                            end
                        end
                    end
                end
            end
        end

        if not bestOff then return nil, nil end

        if checkWall then
            local lo, hi = 0.0, 1.0
            for _ = 1, 4 do
                local mid = (lo + hi) * 0.5
                local mOff = bestOff * mid
                local mPos = cf:PointToWorldSpace(mOff)
                local scr, on = cam:WorldToViewportPoint(mPos)
                local okFov = ignoreFov or (on and scr.Z > 0 and (v2(scr.X, scr.Y) - center).Magnitude <= fovRad)
                if okFov and isSegmentVisibleToChar(camPos, mPos, char, smart) then
                    hi = mid
                else
                    lo = mid
                end
            end
            local safeT = clamp(hi + (1.0 - hi) * 0.22, hi, 1.0)
            local candOff = bestOff * safeT
            local candW = cf:PointToWorldSpace(candOff)
            local scrF, onF = cam:WorldToViewportPoint(candW)
            if (ignoreFov or (onF and scrF.Z > 0 and (v2(scrF.X, scrF.Y) - center).Magnitude <= fovRad))
                and isSegmentVisibleToChar(camPos, candW, char, smart) then
                bestOff = candOff
                if onF and scrF.Z > 0 then
                    bestD2 = (v2(scrF.X, scrF.Y) - center).Magnitude
                end
            else
                bestOff = bestOff * hi
                local hiW = cf:PointToWorldSpace(bestOff)
                local scrH, onH = cam:WorldToViewportPoint(hiW)
                if onH and scrH.Z > 0 then
                    bestD2 = (v2(scrH.X, scrH.Y) - center).Magnitude
                end
            end
        end

        return bestOff, bestD2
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

    local function validTargetEntry(key, parts, A, isNpc)
        if key == LP then return nil end
        if isNpc then
            local allowBots = (A._targetBots ~= nil) and (A._targetBots == true) or (A.TargetBots == true)
            if A._targetBots ~= nil then
                allowBots = (A._targetBots == true)
            end
            if not allowBots then return nil end
        end
        local char = (parts and parts.Character) or getChar(key)
        if not char or not char.Parent then return nil end
        if Module.isValidTargetRig then
            if not Module.isValidTargetRig(char) then return nil end
        elseif Module.isInvalidRigModel and Module.isInvalidRigModel(char) then
            return nil
        end
        if A.TeamCheck and Module.isEntryTeammate(key, char) then return nil end
        if Module.isWhitelisted and Module.isWhitelisted(key, char) then return nil end
        local hum = (parts and parts.humanoid) or char:FindFirstChildOfClass("Humanoid")
        local _, _, alive = Module.getHealth(char, hum)
        if not alive then return nil end
        return char
    end

    local function pickPart(char, A, cam, center, fovRad, maxDist, camPos)
        local ignoreFov = (A._ignoreFov == true)
        local allowPeek = (A._allowBigHitboxPeek == true)
        if A.TargetPart == "Ближайшая (Nearest)" then
            local bestVis, bestVisD, bestVisOff = nil, math.huge, nil
            local bestAny, bestAnyD = nil, math.huge
            local bestOff, bestOffD = nil, math.huge
            for _, name in ipairs(NEAREST_CANDIDATES) do
                local p = findNamedPart(char, name)
                if isPartValid(p) then
                    local pPos = partPos(p)
                    local d3 = (pPos - camPos).Magnitude
                    local halfDiag = (allowPeek and 0.5 * p.Size.Magnitude) or 0
                    local qPen = (p.CanQuery == false) and 400 or 0
                    if d3 <= maxDist + halfDiag then
                        local scr, on = cam:WorldToViewportPoint(pPos)
                        local centerMatched = false
                        if on and scr.Z > 0 and d3 <= maxDist then
                            local d = (v2(scr.X, scr.Y) - center).Magnitude
                            if ignoreFov or d <= fovRad then
                                local dq = d + qPen
                                if dq < bestAnyD then bestAny, bestAnyD = p, dq end
                                if isAimVisible(cam, char, p, A) then
                                    centerMatched = true
                                    if dq < bestVisD then
                                        bestVis, bestVisD, bestVisOff = p, dq, nil
                                    end
                                end
                            end
                        elseif ignoreFov and (not A.WallCheck) and d3 <= maxDist then
                            local offScore = 10000 + d3 + qPen
                            if offScore < bestOffD then bestOff, bestOffD = p, offScore end
                        end
                        if (not centerMatched) and allowPeek then
                            local peekOff, peekD = findBigHitboxPeekPoint(cam, char, p, A, center, fovRad, ignoreFov)
                            if peekOff and peekD and (peekD + qPen) < bestVisD then
                                bestVis, bestVisD, bestVisOff = p, peekD + qPen, peekOff
                            end
                        end
                    end
                end
            end
            if bestVis then return bestVis, bestVisD, true, bestVisOff end
            if not A.WallCheck and bestAny then return bestAny, bestAnyD, true, nil end
            if ignoreFov and (not A.WallCheck) and bestOff then return bestOff, bestOffD, true, nil end
            local fbRt = getRootPart(char)
            if isPartValid(fbRt) then
                local pPos = partPos(fbRt)
                local d3 = (pPos - camPos).Magnitude
                if d3 <= maxDist then
                    local scr, on = cam:WorldToViewportPoint(pPos)
                    if on and scr.Z > 0 then
                        local d = (v2(scr.X, scr.Y) - center).Magnitude
                        if (ignoreFov or d <= fovRad) and isAimVisible(cam, char, fbRt, A) then
                            return fbRt, d, true, nil
                        end
                    elseif ignoreFov and (not A.WallCheck) then
                        return fbRt, 10000 + d3, true, nil
                    end
                end
            end
            return nil, math.huge, false, nil
        else
            local p = findNamedPart(char, A.TargetPart)
                or Module.findHead(char)
                or getRootPart(char)
            if not isPartValid(p) then return nil, math.huge, false, nil end
            local pPos = partPos(p)
            local d3 = (pPos - camPos).Magnitude
            local halfDiag = (allowPeek and 0.5 * p.Size.Magnitude) or 0
            if d3 > maxDist + halfDiag then return nil, math.huge, false, nil end
            local scr, on = cam:WorldToViewportPoint(pPos)
            if on and scr.Z > 0 and d3 <= maxDist then
                local d = (v2(scr.X, scr.Y) - center).Magnitude
                if (ignoreFov or d <= fovRad) and isAimVisible(cam, char, p, A) then
                    return p, d, true, nil
                end
            elseif ignoreFov and (not A.WallCheck) and d3 <= maxDist then
                return p, 10000 + d3, true, nil
            end
            if allowPeek then
                local peekOff, peekD = findBigHitboxPeekPoint(cam, char, p, A, center, fovRad, ignoreFov)
                if peekOff then
                    return p, peekD or 0, true, peekOff
                end
            end
            return nil, math.huge, false, nil
        end
    end

    local function closestToFov(cam, A, overrideCenter)
        local center = overrideCenter or getFovCenter(cam, A)
        local camPos = cam.CFrame.Position
        local fovRad = clamp(A.FOV or 200, 10, 2000)
        local maxDist = clamp(A.MaxDistance or 2500, 10, 25000)
        local pMode = A._priorityMode
        local best, bestDist, bestOffset, bestChar = nil, math.huge, nil, nil

        local function evalScore(char, part, dist2D, off)
            if not pMode or pMode == "Прицел (FOV)" then
                return dist2D
            elseif pMode == "Дистанция (3D)" then
                local aimPos = off and part.CFrame:PointToWorldSpace(off) or partPos(part)
                return (aimPos - camPos).Magnitude
            elseif pMode == "Минимум HP" then
                local hum = char:FindFirstChildOfClass("Humanoid")
                local hp = Module.getHealth(char, hum)
                return (hp or 100) + dist2D * 0.005
            elseif pMode == "Видимый + Близко" then
                local aimPos = off and part.CFrame:PointToWorldSpace(off) or partPos(part)
                local d3 = (aimPos - camPos).Magnitude
                local vis = A.WallCheck and true or isSegmentVisibleToChar(camPos, aimPos, char, cfg().ESP.SmartVisCheck)
                return vis and d3 or (50000 + d3)
            end
            return dist2D
        end

        local seenPlrs = {}
        for key, d in pairs(playersData) do
            seenPlrs[key] = true
            local char = validTargetEntry(key, d.parts, A, d._isNPC == true)
            if char then
                local part, dist2D, _, off = pickPart(char, A, cam, center, fovRad, maxDist, camPos)
                if part then
                    local sc = evalScore(char, part, dist2D, off)
                    if sc < bestDist then
                        best, bestDist, bestOffset, bestChar = part, sc, off, char
                    end
                end
            end
        end
        for _, plr in ipairs(Players:GetPlayers()) do
            if not seenPlrs[plr] then
                local char = validTargetEntry(plr, nil, A, false)
                if char then
                    local part, dist2D, _, off = pickPart(char, A, cam, center, fovRad, maxDist, camPos)
                    if part then
                        local sc = evalScore(char, part, dist2D, off)
                        if sc < bestDist then
                            best, bestDist, bestOffset, bestChar = part, sc, off, char
                        end
                    end
                end
            end
        end
        return best, bestOffset, bestChar
    end

    local function pickSilentTarget(cam, A)
        local C = cfg().Combat
        silentCfg.FOV = A.SilentFOV or 180
        silentCfg.MaxDistance = clamp(A.SilentMaxDistance or 5000, 50, 25000)
        local sp = A.SilentTargetPart
        silentCfg.TargetPart = (sp and sp ~= "Как в Аимботе" and sp ~= "") and sp or A.TargetPart
        silentCfg.TeamCheck = (A.SilentTeamCheck ~= false)
        silentCfg._targetBots = (A.SilentTargetBots == true)
        silentCfg.WallCheck = (A.SilentWallCheck ~= false) and (A.SilentWallbang ~= true) and (A.SilentMagicBullet ~= true)
        silentCfg._ignoreFov = (A.SilentMagicBullet == true) and ((A.SilentMagicIgnoreFOV == true) or (A.SilentMagicMode == "Агрессивный (360° Карта)"))
        silentCfg._allowBigHitboxPeek = (C ~= nil and C.HitboxEnabled == true)
        silentCfg._priorityMode = A.SilentPriority or "Прицел (FOV)"
        return closestToFov(cam, silentCfg, getSilentFovCenter(cam, A))
    end

    local function humanizedDirection(camDir, desired, dt, A, now)
        driftPhase = driftPhase + dt * randRange(0.7, 1.6)
        local right = safeUnit(camDir:Cross(UP_AXIS), FALLBACK_RIGHT)
        if (A.CurveDrift or 0) > 0 then
            desired = safeUnit(desired + right * sin(driftPhase) * math.rad(A.CurveDrift), desired)
        end

        if (A.JitterFreq or 0) > 0 and ((A.JitterX or 0) > 0 or (A.JitterY or 0) > 0) then
            jitterTime = jitterTime + dt * A.JitterFreq
            local jx = sin(jitterTime * 2 * math.pi) * math.rad(A.JitterX or 0)
            local jy = cos(jitterTime * 2 * math.pi) * math.rad(A.JitterY or 0)
            desired = safeUnit(desired + right * jx + UP_AXIS * jy, desired)
        end

        local dtScale = clamp(dt * 60, 0.2, 2.5)
        if (A.Overshoot or 0) > 0 then
            if now >= overshootUntil and math.random() < 0.015 * dtScale then
                overshootUntil = now + 0.09
            end
            if now < overshootUntil then
                local swing = desired - camDir
                if swing.Magnitude > 1e-4 then
                    desired = safeUnit(desired + swing * A.Overshoot, desired)
                end
            end
        end

        if (A.ErrorChance or 0) > 0 and (A.ErrorMagnitude or 0) > 0 then
            if now >= nextErrRoll then
                nextErrRoll = now + randRange(0.16, 0.30)
                if math.random() < A.ErrorChance then
                    errAngleVal = math.rad(A.ErrorMagnitude * randRange(-1, 1))
                    errUntil = now + randRange(0.12, 0.26)
                else
                    errAngleVal = 0
                    errUntil = 0
                end
            end
            if now < errUntil and errAngleVal ~= 0 then
                local side2 = safeUnit(desired:Cross(UP_AXIS), right)
                desired = safeUnit(desired + side2 * sin(errAngleVal), desired)
            end
        else
            errAngleVal, errUntil = 0, 0
        end

        return desired
    end

    local function pollPredPing(now)
        if now - pingState.lastPoll < 0.4 then return end
        pingState.lastPoll = now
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
            pingState.pingMs = pingState.pingMs + (pMs - pingState.pingMs) * 0.45
        end
    end

    local function resetPredTracker(tr)
        tr.part = nil
        tr.char = nil
        tr.lastPos = nil
        tr.smoothVel = v3(0, 0, 0)
        tr.prevVel = v3(0, 0, 0)
        tr.accel = v3(0, 0, 0)
    end

    local function updatePredTrack(tr, target, curPos, now, A, targetChar)
        if not target or not curPos then
            resetPredTracker(tr)
            return
        end
        local sameCharSwap = (tr.part ~= target and targetChar ~= nil and tr.char == targetChar and tr.lastPos ~= nil)
        if (tr.part ~= target and not sameCharSwap) or not tr.lastPos then
            tr.part = target
            tr.char = targetChar
            tr.lastPos = curPos
            tr.lastTime = now
            local initVel = target.AssemblyLinearVelocity or target.Velocity or v3(0, 0, 0)
            if initVel.Magnitude > 140 then initVel = v3(0, 0, 0) end
            tr.smoothVel = initVel
            tr.prevVel = initVel
            tr.accel = v3(0, 0, 0)
            return
        end
        if sameCharSwap then
            tr.part = target
            tr.lastPos = curPos
            tr.lastTime = now
            return
        end
        local el = now - tr.lastTime
        if el < 0.004 then return end
        if el > 0.35 then
            tr.lastPos = curPos
            tr.lastTime = now
            tr.accel = v3(0, 0, 0)
            return
        end
        local derivedVel = (curPos - tr.lastPos) / el
        local rawVel = target.AssemblyLinearVelocity or target.Velocity or derivedVel
        if derivedVel.Magnitude > 165 then
            -- Target teleported / desync-flicked this frame: avoid poisoning smoothed velocity
            tr.lastPos = curPos
            tr.lastTime = now
            tr.accel = v3(0, 0, 0)
            return
        end
        local chosenVel
        if A and A.PredictResolver ~= false then
            local rawMag, drvMag = rawVel.Magnitude, derivedVel.Magnitude
            if rawMag > 140
                or (rawMag < 1.5 and drvMag > 3.5)
                or (rawMag > 10 and drvMag < 2.2)
                or (rawMag > 22 and (rawVel - derivedVel).Magnitude > max(24, drvMag * 1.15)) then
                chosenVel = derivedVel
            else
                chosenVel = rawVel * 0.65 + derivedVel * 0.35
            end
        else
            chosenVel = rawVel
        end
        local alpha = (chosenVel.Magnitude < 1.2) and clamp(el * 28, 0.35, 1) or clamp(el * 18, 0.15, 0.75)
        local newSmooth = tr.smoothVel:Lerp(chosenVel, alpha)
        local rawAccel = (newSmooth - tr.prevVel) / el
        local clAccel = v3(clamp(rawAccel.X, -80, 80), clamp(rawAccel.Y, -120, 120), clamp(rawAccel.Z, -80, 80))
        tr.accel = tr.accel:Lerp(clAccel, clamp(el * 10, 0.1, 0.5))
        tr.prevVel = tr.smoothVel
        tr.smoothVel = newSmooth
        tr.lastPos = curPos
        tr.lastTime = now
    end

    local function computePredictedPos(part, originPos, A, basePos, tr)
        if not part or not basePos then return basePos end
        local mode = (A and A.PredictMode) or "Авто (Auto)"
        local bSpeed = (A and A.BulletSpeed) or 0
        if mode == "Выкл (Off)" and bSpeed <= 10 then
            return basePos
        end

        local vel
        local accel = v3(0, 0, 0)
        local activeTr = tr or aimPredTrack
        if activeTr and activeTr.part == part then
            vel = activeTr.smoothVel
            accel = activeTr.accel
        elseif silentPredTrack.part == part then
            vel = silentPredTrack.smoothVel
            accel = silentPredTrack.accel
        else
            vel = part.AssemblyLinearVelocity or part.Velocity or v3(0, 0, 0)
            if vel.Magnitude > 165 then vel = v3(0, 0, 0) end
        end

        local dist = (basePos - originPos).Magnitude
        local gravMult = (A and A.PredictGravity) or 0
        local grav = silentState.gravity or 196.2
        local tProj = 0
        if bSpeed > 10 then
            tProj = dist / bSpeed
            for _ = 1, 3 do
                local tAcc = min(tProj, 0.8)
                local dropEst = (gravMult > 0) and (0.5 * grav * (tProj * tProj) * clamp(gravMult, 0, 2.0)) or 0
                local estPos = basePos + vel * tProj + accel * (0.35 * tAcc * tAcc) + v3(0, dropEst, 0)
                tProj = (estPos - originPos).Magnitude / bSpeed
            end
        end

        local tPing = 0
        if mode == "Авто (Auto)" then
            local pingMs = clamp(pingState.pingMs or 60, 5, 500)
            local distBias = (bSpeed <= 10) and clamp(dist / 3000, 0, 0.085) or clamp(dist / 8000, 0, 0.035)
            local autoBase = 0.078 + pingMs * 0.00052 + distBias
            tPing = autoBase * clamp((A and A.AutoPredictScale) or 1.0, 0.10, 2.50)
        elseif mode == "Ручной (Manual)" then
            local manualBase = clamp((A and A.ManualPredict) or 0.125, 0, 0.600)
            local distAdd = ((A and A.PredictDistScale) or 0) > 0 and (dist / 1000) * 0.045 * A.PredictDistScale or 0
            tPing = manualBase + distAdd
        end

        local tTotal = tPing + tProj
        local yMult = (mode == "Ручной (Manual)") and clamp((A and A.PredictYMult) or 1.0, 0, 2.5) or 1.0
        local tY = tTotal * yMult

        local leadX, leadY, leadZ = 0, 0, 0
        if vel.Magnitude >= 1.1 and tTotal > 0 then
            local t2 = tTotal * tTotal * 0.35
            local ty2 = tY * tY * 0.35
            leadX = vel.X * tTotal + 0.5 * accel.X * t2
            leadZ = vel.Z * tTotal + 0.5 * accel.Z * t2
            leadY = vel.Y * tY + 0.5 * accel.Y * ty2
        end

        local leadVec = v3(leadX, leadY, leadZ)
        if leadVec.Magnitude > 300 then
            leadVec = leadVec.Unit * 300
        end

        local dropY = 0
        local gravMult = (A and A.PredictGravity) or 0
        if tProj > 0 and gravMult > 0 then
            local grav = silentState.gravity or 196.2
            dropY = 0.5 * grav * (tProj * tProj) * clamp(gravMult, 0, 2.0)
        end

        return basePos + leadVec + v3(0, dropY, 0)
    end

    local function newDraw(kind, z)
        local o = Drawing.new(kind)
        if z then pcall(function() o.ZIndex = z end) end
        return o
    end

    local function hideArcPool(arcs)
        if not arcs then return end
        for i = 1, #arcs do
            local s = arcs[i]
            if s.g then s.g.Visible = false end
            if s.o then s.o.Visible = false end
            if s.l then s.l.Visible = false end
        end
    end

    local FOV_SLOTS = {
        aim = { out = "fovOut", main = "fovMain", glow = "fovGlow", fill = "fovFill", segs = "fovSegs", arcs = "fovArcs", cross = "fovCross" },
        silent = { out = "sFovOut", main = "sFovMain", glow = "sFovGlow", fill = "sFovFill", segs = "sFovSegs", arcs = "sFovArcs", cross = "sFovCross" },
    }

    local function hideFovGroup(slot)
        if visState[slot.out] then visState[slot.out].Visible = false end
        if visState[slot.main] then visState[slot.main].Visible = false end
        if visState[slot.glow] then visState[slot.glow].Visible = false end
        if visState[slot.fill] then visState[slot.fill].Visible = false end
        local segs = visState[slot.segs]
        if segs then
            for i = 1, #segs do
                local s = segs[i]
                if s.o then s.o.Visible = false end
                if s.l then s.l.Visible = false end
            end
        end
        hideArcPool(visState[slot.arcs])
        local crs = visState[slot.cross]
        if crs then
            for i = 1, #crs do
                if crs[i].o then crs[i].o.Visible = false end
                if crs[i].l then crs[i].l.Visible = false end
            end
        end
    end

    local function hideVisuals()
        hideFovGroup(FOV_SLOTS.aim)
        hideFovGroup(FOV_SLOTS.silent)
        for i = 1, #visState.tgtOut do if visState.tgtOut[i] then visState.tgtOut[i].Visible = false end end
        for i = 1, #visState.tgtMain do if visState.tgtMain[i] then visState.tgtMain[i].Visible = false end end
        if visState.tgtRingOut then visState.tgtRingOut.Visible = false end
        if visState.tgtRing then visState.tgtRing.Visible = false end
        if visState.tgtFill then visState.tgtFill.Visible = false end
        if visState.tgtLbl then visState.tgtLbl.Visible = false end
        if visState.tracerOut then visState.tracerOut.Visible = false end
        if visState.tracerMain then visState.tracerMain.Visible = false end
        if visState.tracerDotOut then visState.tracerDotOut.Visible = false end
        if visState.tracerDot then visState.tracerDot.Visible = false end
        if visState.predLineOut then visState.predLineOut.Visible = false end
        if visState.predLine then visState.predLine.Visible = false end
        if visState.predDotOut then visState.predDotOut.Visible = false end
        if visState.predDot then visState.predDot.Visible = false end
        if visState.predRingOut then visState.predRingOut.Visible = false end
        if visState.predRing then visState.predRing.Visible = false end
        if HUD and HUD.setAimLocked then HUD.setAimLocked(false, false) end
    end

    local function drawClippedRing(arcs, center, rad, col, col2, mode, rotAng, baseAlpha, glowAlpha, thick, wantOut, wantGlow)
        local sides = 48
        local step = (math.pi * 2) / sides
        local prevPt = v2(center.X + rad, center.Y)
        for i = 1, sides do
            local s = arcs[i]
            if not s then
                s = {
                    g = newDraw("Line", 2),
                    o = newDraw("Line", 3),
                    l = newDraw("Line", 4),
                }
                arcs[i] = s
            end
            local ang = i * step
            local curPt = v2(center.X + cos(ang) * rad, center.Y + sin(ang) * rad)
            local segCol = col
            if mode == "rainbow" then
                segCol = hsv(((rotAng / (math.pi * 2)) + (i / sides)) % 1, 0.85, 1)
            elseif mode == "gradient" then
                local blend = (sin(ang + rotAng) + 1) * 0.5
                segCol = col:Lerp(col2, blend)
            end
            if wantGlow then
                GuiOcclude.setLine(s.g, prevPt, curPt, segCol, thick + 4.5, glowAlpha)
            elseif s.g then
                s.g.Visible = false
            end
            if wantOut then
                GuiOcclude.setLine(s.o, prevPt, curPt, BLACK, thick + 2.0, baseAlpha * 0.65)
            elseif s.o then
                s.o.Visible = false
            end
            GuiOcclude.setLine(s.l, prevPt, curPt, segCol, thick, baseAlpha)
            prevPt = curPt
        end
    end

    local function drawFovGroup(center, rad, col, A, lockBoost, slot, rotAng, baseAlpha, now)
        local style = A.FOVStyle or "Двойной (Glow)"
        local drawCol = (style == "Радужный") and rainbow or col
        local col2 = A.FOVSecondColor or rgb(105, 235, 255)
        local ringAlpha = clamp((A.FOVAlpha or 0.78) * (baseAlpha / 0.70), 0.12, 1.0)
        local glowAlpha = clamp(A.FOVGlowAlpha or 0.24, 0.04, 0.65)
        local fillAlpha = clamp(A.FOVFillAlpha or 0.14, 0.02, 0.65)
        local thick = clamp(A.FOVThickness or 1.6, 0.8, 4.5)
        if lockBoost then
            drawCol = drawCol:Lerp(WHITE, 0.22)
            col2 = col2:Lerp(WHITE, 0.18)
            ringAlpha = min(0.98, ringAlpha + 0.16)
            glowAlpha = min(0.72, glowAlpha + 0.10)
            fillAlpha = min(0.72, fillAlpha + 0.05)
            thick = thick + 0.45
            rad = rad + sin(now * 8) * 1.4
        elseif style == "Неон (Pulse)" then
            local pWave = (sin(now * 3.2) + 1) * 0.5
            rad = rad + (pWave - 0.5) * 3.4
            glowAlpha = clamp(glowAlpha * (0.75 + pWave * 0.65), 0.04, 0.72)
            ringAlpha = clamp(ringAlpha * (0.86 + pWave * 0.14), 0.12, 1.0)
        end

        local wantOut = (A.FOVOutline ~= false)
        local wantGlow = (A.FOVGlow ~= false) or style == "Двойной (Glow)" or style == "Неон (Pulse)"
        local wantFill = (A.FOVFill ~= false) or style == "Закрашенный"
        local fillCol = (A.FOVFillCustom and A.FOVFillColor) or drawCol
        local fillBlocked = GuiOcclude.rectHit(center.X - rad * 0.60, center.Y - rad * 0.60, center.X + rad * 0.60, center.Y + rad * 0.60)
        if wantFill and not fillBlocked then
            if not visState[slot.fill] then visState[slot.fill] = newDraw("Circle", 1) end
            local f = visState[slot.fill]
            f.Position, f.Radius, f.NumSides, f.Filled = center, rad, 72, true
            f.Color, f.Transparency, f.Visible = fillCol, fillAlpha, true
        elseif visState[slot.fill] then
            visState[slot.fill].Visible = false
        end

        local crs = visState[slot.cross]
        if A.FOVCenterCross and not GuiOcclude.rectHit(center.X - 6, center.Y - 6, center.X + 6, center.Y + 6) then
            for ci = 1, 2 do
                if not crs[ci] then crs[ci] = { o = newDraw("Line", 4), l = newDraw("Line", 5) } end
            end
            local crLen = 4.5
            GuiOcclude.setLine(crs[1].o, center - v2(crLen + 1, 0), center + v2(crLen + 1, 0), BLACK, 3.0, ringAlpha * 0.65)
            GuiOcclude.setLine(crs[1].l, center - v2(crLen, 0), center + v2(crLen, 0), drawCol, 1.2, ringAlpha)
            GuiOcclude.setLine(crs[2].o, center - v2(0, crLen + 1), center + v2(0, crLen + 1), BLACK, 3.0, ringAlpha * 0.65)
            GuiOcclude.setLine(crs[2].l, center - v2(0, crLen), center + v2(0, crLen), drawCol, 1.2, ringAlpha)
        else
            for ci = 1, #crs do
                if crs[ci].o then crs[ci].o.Visible = false end
                if crs[ci].l then crs[ci].l.Visible = false end
            end
        end

        local needClip = GuiOcclude.rectHit(center.X - rad - 6, center.Y - rad - 6, center.X + rad + 6, center.Y + rad + 6)
        local segs = visState[slot.segs]

        if style == "Градиент (Dual Color)" or style == "Радужный" then
            if visState[slot.out] then visState[slot.out].Visible = false end
            if visState[slot.glow] then visState[slot.glow].Visible = false end
            if visState[slot.main] then visState[slot.main].Visible = false end
            for i = 1, #segs do
                if segs[i].o then segs[i].o.Visible = false end
                if segs[i].l then segs[i].l.Visible = false end
            end
            local mode = (style == "Радужный") and "rainbow" or "gradient"
            drawClippedRing(visState[slot.arcs], center, rad, col, col2, mode, rotAng, ringAlpha, glowAlpha, thick, wantOut, wantGlow)
            return
        end

        if style == "Сегменты (Spin)" then
            if visState[slot.out] then visState[slot.out].Visible = false end
            if visState[slot.glow] then visState[slot.glow].Visible = false end
            if needClip then
                if visState[slot.main] then visState[slot.main].Visible = false end
                drawClippedRing(visState[slot.arcs], center, rad, drawCol, col2, "solid", rotAng, ringAlpha * 0.25, glowAlpha * 0.5, 1, false, false)
            else
                hideArcPool(visState[slot.arcs])
                if not visState[slot.main] then visState[slot.main] = newDraw("Circle", 4) end
                GuiOcclude.setCircle(visState[slot.main], center, rad, 64, false, drawCol, ringAlpha * 0.25, 1)
            end

            local count = 10
            local step = (math.pi * 2) / count
            local arcSpan = step * 0.56
            for i = 1, count do
                local s = segs[i]
                if not s then
                    s = { o = newDraw("Line", 3), l = newDraw("Line", 4) }
                    segs[i] = s
                end
                local a0 = rotAng + (i - 1) * step
                local a1 = a0 + arcSpan
                local p0 = v2(center.X + cos(a0) * rad, center.Y + sin(a0) * rad)
                local p1 = v2(center.X + cos(a1) * rad, center.Y + sin(a1) * rad)
                if wantOut then
                    GuiOcclude.setLine(s.o, p0, p1, BLACK, thick + 2.0, ringAlpha * 0.65)
                elseif s.o then
                    s.o.Visible = false
                end
                GuiOcclude.setLine(s.l, p0, p1, drawCol, thick, ringAlpha)
            end
            return
        end

        local usedSegs = 0
        if style == "Тактический (Риски)" then
            local inOff = lockBoost and 8 or 5
            local outOff = lockBoost and 4 or 6
            for ti = 1, 4 do
                local ang = (ti - 1) * (math.pi * 0.5)
                local ux, uy = cos(ang), sin(ang)
                local pA = v2(center.X + ux * max(4, rad - inOff), center.Y + uy * max(4, rad - inOff))
                local pB = v2(center.X + ux * (rad + outOff), center.Y + uy * (rad + outOff))
                usedSegs += 1
                local s = segs[usedSegs]
                if not s then s = { o = newDraw("Line", 3), l = newDraw("Line", 4) }; segs[usedSegs] = s end
                if wantOut then GuiOcclude.setLine(s.o, pA, pB, BLACK, thick + 2.2, ringAlpha * 0.68) elseif s.o then s.o.Visible = false end
                GuiOcclude.setLine(s.l, pA, pB, drawCol:Lerp(WHITE, 0.25), thick + 0.4, min(1, ringAlpha + 0.1))
            end
            for ti = 1, 4 do
                local ang = (ti - 0.5) * (math.pi * 0.5)
                local ux, uy = cos(ang), sin(ang)
                local pA = v2(center.X + ux * max(4, rad - 3.5), center.Y + uy * max(4, rad - 3.5))
                local pB = v2(center.X + ux * (rad + 3.5), center.Y + uy * (rad + 3.5))
                usedSegs += 1
                local s = segs[usedSegs]
                if not s then s = { o = newDraw("Line", 3), l = newDraw("Line", 4) }; segs[usedSegs] = s end
                if wantOut then GuiOcclude.setLine(s.o, pA, pB, BLACK, thick + 1.8, ringAlpha * 0.55) elseif s.o then s.o.Visible = false end
                GuiOcclude.setLine(s.l, pA, pB, drawCol, thick, ringAlpha * 0.85)
            end
        end
        for i = usedSegs + 1, #segs do
            if segs[i].o then segs[i].o.Visible = false end
            if segs[i].l then segs[i].l.Visible = false end
        end

        if needClip then
            if visState[slot.glow] then visState[slot.glow].Visible = false end
            if visState[slot.out] then visState[slot.out].Visible = false end
            if visState[slot.main] then visState[slot.main].Visible = false end
            drawClippedRing(visState[slot.arcs], center, rad, drawCol, col2, "solid", rotAng, ringAlpha, glowAlpha, thick, wantOut, wantGlow)
            return
        end
        hideArcPool(visState[slot.arcs])

        if wantGlow then
            if not visState[slot.glow] then visState[slot.glow] = newDraw("Circle", 2) end
            GuiOcclude.setCircle(visState[slot.glow], center, rad, 72, false, drawCol, glowAlpha, thick + 4.8)
        elseif visState[slot.glow] then
            visState[slot.glow].Visible = false
        end

        if wantOut then
            if not visState[slot.out] then visState[slot.out] = newDraw("Circle", 3) end
            GuiOcclude.setCircle(visState[slot.out], center, rad, 72, false, BLACK, ringAlpha * 0.62, thick + 2.0)
        elseif visState[slot.out] then
            visState[slot.out].Visible = false
        end

        if not visState[slot.main] then visState[slot.main] = newDraw("Circle", 4) end
        GuiOcclude.setCircle(visState[slot.main], center, rad, 72, false, drawCol, ringAlpha, thick)
    end

    local function setTgtSeg(idx, a, b, col, thick, alpha)
        local o = visState.tgtOut[idx]
        if not o then o = newDraw("Line", 9); visState.tgtOut[idx] = o end
        GuiOcclude.setLine(o, a, b, BLACK, thick + 2.0, alpha * 0.72)
        local l = visState.tgtMain[idx]
        if not l then l = newDraw("Line", 10); visState.tgtMain[idx] = l end
        GuiOcclude.setLine(l, a, b, col, thick, alpha)
    end

    local function projectSeg3D(cam, p0, p1)
        local cf = cam.CFrame
        local inv = cf:Inverse()
        local c0 = inv * p0
        local c1 = inv * p1
        local nearZ = -0.15
        if c0.Z > nearZ and c1.Z > nearZ then return nil, nil end
        if c0.Z > nearZ then
            local dz = c1.Z - c0.Z
            if abs(dz) < 1e-5 then return nil, nil end
            c0 = c0:Lerp(c1, (nearZ - c0.Z) / dz)
        elseif c1.Z > nearZ then
            local dz = c0.Z - c1.Z
            if abs(dz) < 1e-5 then return nil, nil end
            c1 = c1:Lerp(c0, (nearZ - c1.Z) / dz)
        end
        local sp0, on0 = cam:WorldToViewportPoint(cf * c0)
        local sp1, on1 = cam:WorldToViewportPoint(cf * c1)
        if sp0.Z <= 0.05 or sp1.Z <= 0.05 then return nil, nil end
        if (not on0) and (not on1) then
            local vp = cam.ViewportSize
            local x0, y0, x1, y1 = sp0.X, sp0.Y, sp1.X, sp1.Y
            if (x0 < -40 and x1 < -40) or (x0 > vp.X + 40 and x1 > vp.X + 40)
                or (y0 < -40 and y1 < -40) or (y0 > vp.Y + 40 and y1 > vp.Y + 40) then
                return nil, nil
            end
        end
        return v2(sp0.X, sp0.Y), v2(sp1.X, sp1.Y)
    end

    local function drawVisuals(cam, A, visTarget, visAimTgt, visSilentTgt, isSilentTrack)
        if not A.Enabled and not A.SilentAim then
            hideVisuals()
            return
        end
        local now = clock()
        local dtVis = (visState.lastFrame > 0) and clamp(now - visState.lastFrame, 0.001, 0.08) or 0.016
        visState.lastFrame = now

        local drawTgt = visTarget
        if not isPartValid(drawTgt) then
            drawTgt = isPartValid(aimTarget) and aimTarget or (isPartValid(silentState.target) and silentState.target or nil)
        end
        local hasLock = isPartValid(drawTgt)
        local hasAimL = isPartValid(visAimTgt) or isPartValid(aimTarget)
        local hasSilentL = isPartValid(visSilentTgt) or isPartValid(silentState.target)
        local isSilentTgt = hasLock and ((isSilentTrack == true) or ((drawTgt == silentState.target or drawTgt == visSilentTgt) and not hasAimL))
        local isBothTgt = hasLock and hasAimL and hasSilentL and ((visAimTgt or aimTarget) == (visSilentTgt or silentState.target))
        if drawTgt ~= visState.lastTargetPart then
            visState.lastTargetPart = drawTgt
            if hasLock then visState.lockAnimAt = now end
        end
        local spinSpd = clamp(A.FOVSpinSpeed or 1.0, 0.0, 4.0)
        visState.rotAngle = (visState.rotAngle + dtVis * spinSpd * (hasLock and 1.85 or 0.85)) % (math.pi * 2)

        if HUD and HUD.setAimLocked then
            HUD.setAimLocked(hasLock, isSilentTgt)
        end

        local vp = cam.ViewportSize
        local center = getFovCenter(cam, A)
        local sCenter = getSilentFovCenter(cam, A)
        local lockReact = (A.FOVLockReact ~= false)

        if A.Enabled and A.ShowFOV then
            local aimLocked = lockReact and hasAimL
            drawFovGroup(center, clamp(A.FOV or 200, 10, 2000), A.FOVColor or rgb(242, 66, 94),
                A, aimLocked, FOV_SLOTS.aim, visState.rotAngle, 0.70, now)
        else
            hideFovGroup(FOV_SLOTS.aim)
        end

        if A.SilentAim and A.SilentShowFOV ~= false then
            local sLocked = lockReact and hasSilentL
            drawFovGroup(sCenter, clamp(A.SilentFOV or 180, 10, 2000), A.SilentFOVColor or rgb(105, 235, 255),
                A, sLocked, FOV_SLOTS.silent, -visState.rotAngle * 1.15, 0.72, now)
        else
            hideFovGroup(FOV_SLOTS.silent)
        end

        local targetOn, scr, rawPos = false, nil, nil
        if hasLock then
            rawPos = (isSilentTgt and silentState.aimLocalOffset and drawTgt == silentState.target)
                and drawTgt.CFrame:PointToWorldSpace(silentState.aimLocalOffset)
                or partPos(drawTgt)
            if A.ShowTarget or A.DrawTracer or A.ShowPredictDot then
                local sp, on = cam:WorldToViewportPoint(rawPos)
                if sp.Z > 0.05 and (on or (sp.X >= -24 and sp.X <= vp.X + 24 and sp.Y >= -24 and sp.Y <= vp.Y + 24)) then
                    targetOn = true
                    scr = v2(sp.X, sp.Y)
                end
            end
        end

        local usedTgtLines = 0
        if A.ShowTarget and targetOn then
            local tCol = A.TargetColor or rgb(255, 80, 80)
            local tStyle = A.TargetStyle or "Тактический (Ромб)"
            local baseSz = clamp(A.TargetSize or 14, 8, 28)
            local pop = clamp(1 - (now - visState.lockAnimAt) / 0.16, 0, 1) * (baseSz * 0.55)
            local pulse = sin(now * 6) * 1.2
            local rad = baseSz + pop + pulse

            if tStyle == "Кольцо (Circle)" then
                if not visState.tgtRingOut then visState.tgtRingOut = newDraw("Circle", 9) end
                if not visState.tgtRing then visState.tgtRing = newDraw("Circle", 10) end
                if not visState.tgtFill then visState.tgtFill = newDraw("Circle", 10) end
                GuiOcclude.setCircle(visState.tgtRingOut, scr, rad, 36, false, BLACK, 0.72, 3.8)
                GuiOcclude.setCircle(visState.tgtRing, scr, rad, 36, false, tCol, 0.90, 1.8)
                GuiOcclude.setCircle(visState.tgtFill, scr, 2.8, 12, true, tCol:Lerp(WHITE, 0.35), 0.92, 1)
            elseif tStyle == "Прицел (Reticle)" then
                if not visState.tgtRingOut then visState.tgtRingOut = newDraw("Circle", 9) end
                if not visState.tgtRing then visState.tgtRing = newDraw("Circle", 10) end
                if visState.tgtFill then visState.tgtFill.Visible = false end
                GuiOcclude.setCircle(visState.tgtRingOut, scr, rad * 0.68, 28, false, BLACK, 0.72, 3.2)
                GuiOcclude.setCircle(visState.tgtRing, scr, rad * 0.68, 28, false, tCol, 0.88, 1.4)
                local inR = rad * 0.45
                local outR = rad * 1.15
                usedTgtLines = 4
                setTgtSeg(1, scr + v2(0, -outR), scr + v2(0, -inR), tCol, 1.7, 0.92)
                setTgtSeg(2, scr + v2(0, inR), scr + v2(0, outR), tCol, 1.7, 0.92)
                setTgtSeg(3, scr + v2(-outR, 0), scr + v2(-inR, 0), tCol, 1.7, 0.92)
                setTgtSeg(4, scr + v2(inR, 0), scr + v2(outR, 0), tCol, 1.7, 0.92)
            elseif tStyle == "Квадрат (Box)" then
                if visState.tgtRingOut then visState.tgtRingOut.Visible = false end
                if visState.tgtRing then visState.tgtRing.Visible = false end
                if not visState.tgtFill then visState.tgtFill = newDraw("Circle", 10) end
                GuiOcclude.setCircle(visState.tgtFill, scr, 2.4, 12, true, tCol:Lerp(WHITE, 0.35), 0.92, 1)
                local r = rad
                usedTgtLines = 4
                setTgtSeg(1, scr + v2(-r, -r), scr + v2(r, -r), tCol, 1.6, 0.92)
                setTgtSeg(2, scr + v2(r, -r), scr + v2(r, r), tCol, 1.6, 0.92)
                setTgtSeg(3, scr + v2(r, r), scr + v2(-r, r), tCol, 1.6, 0.92)
                setTgtSeg(4, scr + v2(-r, r), scr + v2(-r, -r), tCol, 1.6, 0.92)
            elseif tStyle == "Уголки (Brackets)" then
                if visState.tgtRingOut then visState.tgtRingOut.Visible = false end
                if visState.tgtRing then visState.tgtRing.Visible = false end
                if not visState.tgtFill then visState.tgtFill = newDraw("Circle", 10) end
                GuiOcclude.setCircle(visState.tgtFill, scr, 2.5, 12, true, tCol:Lerp(WHITE, 0.35), 0.90, 1)
                local r = rad
                local arm = max(5.5, r * 0.42)
                usedTgtLines = 8
                setTgtSeg(1, scr + v2(-r, -r), scr + v2(-r + arm, -r), tCol, 1.7, 0.92)
                setTgtSeg(2, scr + v2(-r, -r), scr + v2(-r, -r + arm), tCol, 1.7, 0.92)
                setTgtSeg(3, scr + v2(r, -r), scr + v2(r - arm, -r), tCol, 1.7, 0.92)
                setTgtSeg(4, scr + v2(r, -r), scr + v2(r, -r + arm), tCol, 1.7, 0.92)
                setTgtSeg(5, scr + v2(-r, r), scr + v2(-r + arm, r), tCol, 1.7, 0.92)
                setTgtSeg(6, scr + v2(-r, r), scr + v2(-r, r - arm), tCol, 1.7, 0.92)
                setTgtSeg(7, scr + v2(r, r), scr + v2(r - arm, r), tCol, 1.7, 0.92)
                setTgtSeg(8, scr + v2(r, r), scr + v2(r, r - arm), tCol, 1.7, 0.92)
            else
                if visState.tgtRingOut then visState.tgtRingOut.Visible = false end
                if visState.tgtRing then visState.tgtRing.Visible = false end
                if not visState.tgtFill then visState.tgtFill = newDraw("Circle", 10) end
                GuiOcclude.setCircle(visState.tgtFill, scr, 2.6, 12, true, tCol:Lerp(WHITE, 0.4), 0.94, 1)
                local spin = sin(now * 2.2) * 0.14
                local pA = scr + v2(cos(spin - math.pi * 0.5) * rad, sin(spin - math.pi * 0.5) * rad)
                local pB = scr + v2(cos(spin) * rad, sin(spin) * rad)
                local pC = scr + v2(cos(spin + math.pi * 0.5) * rad, sin(spin + math.pi * 0.5) * rad)
                local pD = scr + v2(cos(spin + math.pi) * rad, sin(spin + math.pi) * rad)
                usedTgtLines = 8
                setTgtSeg(1, pA, pB, tCol, 1.6, 0.92)
                setTgtSeg(2, pB, pC, tCol, 1.6, 0.92)
                setTgtSeg(3, pC, pD, tCol, 1.6, 0.92)
                setTgtSeg(4, pD, pA, tCol, 1.6, 0.92)
                local tickIn, tickOut = rad * 0.66, rad * 1.18
                setTgtSeg(5, scr + v2(0, -tickOut), scr + v2(0, -tickIn), tCol:Lerp(WHITE, 0.3), 1.4, 0.88)
                setTgtSeg(6, scr + v2(0, tickIn), scr + v2(0, tickOut), tCol:Lerp(WHITE, 0.3), 1.4, 0.88)
                setTgtSeg(7, scr + v2(-tickOut, 0), scr + v2(-tickIn, 0), tCol:Lerp(WHITE, 0.3), 1.4, 0.88)
                setTgtSeg(8, scr + v2(tickIn, 0), scr + v2(tickOut, 0), tCol:Lerp(WHITE, 0.3), 1.4, 0.88)
            end

            if A.TargetInfo ~= false then
                local tChar = (Module.resolveRigModel and Module.resolveRigModel(drawTgt)) or drawTgt:FindFirstAncestorOfClass("Model")
                local tPlr = tChar and Players:GetPlayerFromCharacter(tChar)
                local dispName = tPlr and Module.getName(tPlr, tChar) or (tChar and tChar.Name or drawTgt.Name)
                dispName = utf8Trunc(tostring(dispName or "?"), 14)
                local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
                local hpCur = tChar and select(1, Module.getHealth(tChar, tHum))
                local distSt = floor((rawPos - cam.CFrame.Position).Magnitude + 0.5)
                local tagMode = isBothTgt and "AIM+SILENT" or (isSilentTgt and "SILENT" or "AIM")
                local hpStr = (type(hpCur) == "number" and hpCur > 0) and string.format(" | %d HP", floor(hpCur + 0.5)) or ""
                local infoStr = string.format("[%s] %s | %d ст%s", tagMode, dispName, distSt, hpStr)
                if not visState.tgtLbl then visState.tgtLbl = newDraw("Text", 11) end
                GuiOcclude.setText(visState.tgtLbl, v2(floor(scr.X + 0.5), floor(scr.Y + rad + 7)),
                    infoStr, 13, C.FONTS[cfg().ESP.FontName] or 0, tCol:Lerp(WHITE, 0.55), 0.95, true, true)
            elseif visState.tgtLbl then
                visState.tgtLbl.Visible = false
            end
        else
            if visState.tgtRingOut then visState.tgtRingOut.Visible = false end
            if visState.tgtRing then visState.tgtRing.Visible = false end
            if visState.tgtFill then visState.tgtFill.Visible = false end
            if visState.tgtLbl then visState.tgtLbl.Visible = false end
        end
        for i = usedTgtLines + 1, #visState.tgtOut do
            if visState.tgtOut[i] then visState.tgtOut[i].Visible = false end
            if visState.tgtMain[i] then visState.tgtMain[i].Visible = false end
        end

        if A.DrawTracer and targetOn then
            local orig = A.TracerOrigin or "Центр экрана (FOV)"
            local tStart
            local menuOpen = (Library and Library._window and Library._window._visible) == true
            if orig == "Низ экрана" then
                tStart = v2(vp.X * 0.5, vp.Y - 4)
            elseif orig == "Курсор" then
                tStart = ((not menuOpen) and UIS.MouseEnabled and UIS.MouseBehavior == Enum.MouseBehavior.Default) and UIS:GetMouseLocation() or center
            else
                tStart = isSilentTgt and sCenter or center
            end
            local trCol = A.TracerColor or WHITE
            local trW = clamp(A.TracerThickness or 1.5, 0.8, 4.0)
            if not visState.tracerOut then visState.tracerOut = newDraw("Line", 5) end
            if not visState.tracerMain then visState.tracerMain = newDraw("Line", 6) end
            if not visState.tracerDotOut then visState.tracerDotOut = newDraw("Circle", 7) end
            if not visState.tracerDot then visState.tracerDot = newDraw("Circle", 8) end
            GuiOcclude.setLine(visState.tracerOut, tStart, scr, BLACK, trW + 1.8, 0.52)
            GuiOcclude.setLine(visState.tracerMain, tStart, scr, trCol, trW, 0.82)
            GuiOcclude.setCircle(visState.tracerDotOut, scr, trW + 2.5, 12, true, BLACK, 0.65, 1)
            GuiOcclude.setCircle(visState.tracerDot, scr, trW + 1.0, 12, true, trCol, 0.92, 1)
        else
            if visState.tracerOut then visState.tracerOut.Visible = false end
            if visState.tracerMain then visState.tracerMain.Visible = false end
            if visState.tracerDotOut then visState.tracerDotOut.Visible = false end
            if visState.tracerDot then visState.tracerDot.Visible = false end
        end

        local predShown = false
        local canShowPred = A.ShowPredictDot and rawPos and (A.PredictMode ~= "Выкл (Off)" or (A.BulletSpeed or 0) > 10)
            and ((not isSilentTgt) or (A.SilentPredict == true))
        if canShowPred then
            local tr = isSilentTgt and silentPredTrack or aimPredTrack
            local predPos = computePredictedPos(drawTgt, cam.CFrame.Position, A, rawPos, tr)
            if predPos and (predPos - rawPos).Magnitude > 0.16 then
                local psp, pon = cam:WorldToViewportPoint(predPos)
                if psp.Z > 0.05 and (pon or (psp.X >= -24 and psp.X <= vp.X + 24 and psp.Y >= -24 and psp.Y <= vp.Y + 24)) then
                    local p2 = v2(psp.X, psp.Y)
                    local pCol = A.PredictColor or rgb(105, 235, 255)
                    if targetOn then
                        if not visState.predLineOut then visState.predLineOut = newDraw("Line", 5) end
                        if not visState.predLine then visState.predLine = newDraw("Line", 6) end
                        GuiOcclude.setLine(visState.predLineOut, scr, p2, BLACK, 3.2, 0.55)
                        GuiOcclude.setLine(visState.predLine, scr, p2, pCol, 1.4, 0.82)
                    else
                        if visState.predLineOut then visState.predLineOut.Visible = false end
                        if visState.predLine then visState.predLine.Visible = false end
                    end
                    if not visState.predRingOut then visState.predRingOut = newDraw("Circle", 7) end
                    if not visState.predRing then visState.predRing = newDraw("Circle", 8) end
                    if not visState.predDotOut then visState.predDotOut = newDraw("Circle", 7) end
                    if not visState.predDot then visState.predDot = newDraw("Circle", 8) end
                    GuiOcclude.setCircle(visState.predRingOut, p2, 7.2, 20, false, BLACK, 0.65, 2.8)
                    GuiOcclude.setCircle(visState.predRing, p2, 7.2, 20, false, pCol, 0.78, 1.3)
                    GuiOcclude.setCircle(visState.predDotOut, p2, 4.4, 16, true, BLACK, 0.82, 1)
                    GuiOcclude.setCircle(visState.predDot, p2, 3.0, 16, true, pCol:Lerp(WHITE, 0.25), 0.96, 1)
                    predShown = true
                end
            end
        end
        if not predShown then
            if visState.predLineOut then visState.predLineOut.Visible = false end
            if visState.predLine then visState.predLine.Visible = false end
            if visState.predRingOut then visState.predRingOut.Visible = false end
            if visState.predRing then visState.predRing.Visible = false end
            if visState.predDotOut then visState.predDotOut.Visible = false end
            if visState.predDot then visState.predDot.Visible = false end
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
        local origFindRayWhite = workspace and workspace.FindPartOnRayWithWhitelist
        local initCam = workspace and workspace.CurrentCamera
        local origCamVpr = initCam and initCam.ViewportPointToRay
        local origCamSpr = initCam and initCam.ScreenPointToRay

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
            local shotAt = visState.lastShotAt or 0
            if (now - silentState.lastRollAt > 0.035) or (shotAt ~= silentState.lastRollShotAt) then
                silentState.lastRollAt = now
                silentState.lastRollShotAt = shotAt
                silentState.lastRollOk = (math.random() * 100) <= hc
            end
            return silentState.lastRollOk
        end

        local function getSilentTargetPos(A, refOrigin)
            local t = silentState.target
            if not isPartValid(t) then return nil, nil, nil, nil end
            local orig = refOrigin or silentState.camPos
            if silentState.cacheFrame == silentState.frameId and silentState.cachePart == t
                and silentState.cacheOrigin and (orig - silentState.cacheOrigin).Magnitude <= 1.25 then
                return silentState.cachePredPos, t, silentState.targetChar, silentState.cacheBasePos
            end
            local basePos = silentState.aimLocalOffset and t.CFrame:PointToWorldSpace(silentState.aimLocalOffset) or t.Position
            local predPos = (A.SilentPredict == true)
                and computePredictedPos(t, orig, A, basePos, silentPredTrack)
                or basePos
            if (A.SilentPredict == true) and silentState.aimLocalOffset and predPos and (predPos - basePos).Magnitude > 0.05
                and A.SilentWallCheck ~= false and A.SilentWallbang ~= true and A.SilentMagicBullet ~= true then
                local tChar = silentState.targetChar
                if tChar and not isSegmentVisibleToChar(orig, predPos, tChar, cfg().ESP.SmartVisCheck) then
                    predPos = basePos
                end
            end
            silentState.cacheFrame = silentState.frameId
            silentState.cachePart = t
            silentState.cacheOrigin = orig
            silentState.cachePredPos = predPos
            silentState.cacheBasePos = basePos
            return predPos, t, silentState.targetChar, basePos
        end

        local function safeGetSilentTarget(A, refOrigin)
            local t = silentState.target
            if not isPartValid(t) then return nil, nil, nil, nil end
            local okC, resC = pcall(passesHitChance, A)
            if not (okC and resC == true) then
                return nil, nil, nil, nil
            end
            silentState.inHook = true
            local ok, tPos, tPart, targetChar, basePos = pcall(getSilentTargetPos, A, refOrigin)
            silentState.inHook = false
            if ok and tPos and isPartValid(tPart) then
                return tPos, tPart, targetChar, basePos
            end
            return nil, nil, nil, nil
        end

        local function isAimRayValid(origin, dir)
            if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then return false end
            if origin ~= origin or dir ~= dir then return false end
            local mag = dir.Magnitude
            if mag < 0.05 then return false end
            if silentState.isWestbound then
                if mag < 35 then
                    local t = silentState.target
                    if not isPartValid(t) or (t.Position - origin).Magnitude > max(mag * 1.8, 14) then
                        return false
                    end
                end
            elseif mag < 3.5 then
                local t = silentState.target
                if not isPartValid(t) or (t.Position - origin).Magnitude > 12 then
                    return false
                end
            end
            local uDir = dir / mag
            local look = silentState.camLook
            local dotLook = uDir.X * look.X + uDir.Y * look.Y + uDir.Z * look.Z
            if uDir.Y < -0.94 and look.Y > -0.55 and mag <= 40 then
                local t = silentState.target
                local shootDownAtTarget = false
                if isPartValid(t) then
                    local td = t.Position - origin
                    local tm = td.Magnitude
                    if tm > 0.05 and (td.Y / tm) < -0.78 then
                        shootDownAtTarget = true
                    end
                end
                if not shootDownAtTarget then return false end
            end
            if dotLook < -0.55 and mag <= 48 and (origin - silentState.camPos).Magnitude <= 55 then return false end
            if (origin - silentState.camPos).Magnitude <= 260 then return true end
            local rp = silentState.myRootPos
            if rp and (origin - rp).Magnitude <= 200 then return true end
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

        local function buildWbParams(params, inst)
            wbFilter[1] = inst
            wbRayParams.FilterDescendantsInstances = wbFilter
            if typeof(params) == "RaycastParams" then
                wbRayParams.IgnoreWater = params.IgnoreWater
                local cg = (params.CollisionGroup and params.CollisionGroup ~= "") and params.CollisionGroup or "Default"
                if wbRayParams.CollisionGroup ~= cg then
                    pcall(function() wbRayParams.CollisionGroup = cg end)
                end
            else
                wbRayParams.IgnoreWater = true
                if wbRayParams.CollisionGroup ~= "Default" then
                    pcall(function() wbRayParams.CollisionGroup = "Default" end)
                end
            end
            return wbRayParams
        end

        local function castMagicInclude(ws, origin, tPart, targetChar, baseDir, params, A, castFn, ncMethod, isFindRay)
            local mode = A.SilentMagicMode or "Умный (Сквозь стены)"
            local mbOff = clamp(A.SilentMagicDist or 2.5, 0.4, 8.0)
            local tightOnly = (mode == "Вплотную к хитбоксу")
            local isShootingNow = visState.m1Down or visState.autoHeldM1 or (clock() - max(visState.lastShotAt or 0, visState.lastFireInput or 0)) <= 0.25

            local function trySingle(inst, orig, vec)
                if isFindRay then
                    local hp, hpos, hn, hm = castFn(ws, Ray.new(orig, vec), { inst })
                    if hp then return true, hp, hpos, hn, hm end
                    return false
                else
                    local p = buildWbParams(params, inst)
                    if ncMethod and setNCM then setNCM(ncMethod) end
                    local res = castFn(ws, orig, vec, p)
                    if res ~= nil then return true, res end
                    return false
                end
            end

            local function tryPart(inst, ptPos, sz, u)
                local dirPad = clamp((abs(u.X * sz.X) + abs(u.Y * sz.Y) + abs(u.Z * sz.Z)) * 0.52 + 0.35, 0.35, 7.5)
                local maxHalf = max(sz.X, sz.Y, sz.Z) * 0.55 + 5.0
                local o1 = tightOnly and min(mbOff, dirPad + 0.15) or max(mbOff, dirPad)
                if o1 < dirPad then o1 = dirPad end
                local ok1, r1, r2, r3, r4 = trySingle(inst, ptPos - u * o1, u * (o1 + maxHalf))
                if ok1 or not isShootingNow then
                    return ok1, r1, r2, r3, r4
                end
                if o1 > dirPad + 0.08 then
                    ok1, r1, r2, r3, r4 = trySingle(inst, ptPos - u * dirPad, u * (dirPad + maxHalf))
                    if ok1 then return true, r1, r2, r3, r4 end
                end
                ok1, r1, r2, r3, r4 = trySingle(inst, ptPos + v3(0, sz.Y * 0.55 + 0.85, 0), v3(0, -(sz.Y + 4.5), 0))
                if ok1 then return true, r1, r2, r3, r4 end
                ok1, r1, r2, r3, r4 = trySingle(inst, ptPos + u * dirPad, -u * (dirPad + maxHalf))
                if ok1 then return true, r1, r2, r3, r4 end
                if not tightOnly then
                    local right = safeUnit(u:Cross(UP_AXIS), FALLBACK_RIGHT)
                    local sidePad = clamp(max(sz.X, sz.Z) * 0.55 + 0.45, 0.45, 6.0)
                    ok1, r1, r2, r3, r4 = trySingle(inst, ptPos + right * sidePad, -right * (sidePad + maxHalf))
                    if ok1 then return true, r1, r2, r3, r4 end
                    ok1, r1, r2, r3, r4 = trySingle(inst, ptPos - right * sidePad, right * (sidePad + maxHalf))
                    if ok1 then return true, r1, r2, r3, r4 end
                end
                return false
            end

            local fallbackPos = tPart.Position
            do
                local delta = fallbackPos - origin
                local dist = delta.Magnitude
                local u = (dist > 1e-4) and (delta / dist) or safeUnit(baseDir, silentState.camLook)
                if isFindRay then
                    local okH, hp, hpos, hn, hm = tryPart(tPart, fallbackPos, tPart.Size, u)
                    if okH then return hp, hpos, hn, hm end
                else
                    local okH, res = tryPart(tPart, fallbackPos, tPart.Size, u)
                    if okH then return res end
                end
            end

            if isShootingNow and (A.SilentMagicMultiPart ~= false) then
                local fbParts = silentState.fallbackParts
                for idx = 1, #fbParts do
                    local cp = fbParts[idx]
                    if cp ~= tPart and isPartValid(cp) then
                        local cpPos = cp.Position
                        local delta = cpPos - origin
                        local dist = delta.Magnitude
                        local u = (dist > 1e-4) and (delta / dist) or safeUnit(baseDir, silentState.camLook)
                        if isFindRay then
                            local okH, hp, hpos, hn, hm = tryPart(cp, cpPos, cp.Size, u)
                            if okH then return hp, hpos, hn, hm end
                        else
                            local okH, res = tryPart(cp, cpPos, cp.Size, u)
                            if okH then return res end
                        end
                    end
                end
            end

            if isShootingNow and targetChar and targetChar ~= tPart then
                local delta = fallbackPos - origin
                local dist = delta.Magnitude
                local u = (dist > 1e-4) and (delta / dist) or safeUnit(baseDir, silentState.camLook)
                if isFindRay then
                    local hp, hpos, hn, hm = castFn(ws, Ray.new(fallbackPos - u * max(mbOff, 1.5), u * (max(mbOff, 1.5) + 8)), { targetChar })
                    if hp then return hp, hpos, hn, hm end
                else
                    local p = buildWbParams(params, targetChar)
                    if ncMethod and setNCM then setNCM(ncMethod) end
                    local res = castFn(ws, fallbackPos - u * max(mbOff, 1.5), u * (max(mbOff, 1.5) + 8), p)
                    if res ~= nil then return res end
                end
            end
            return nil
        end

        local function findMagicClearOrigin(camOrigin, tPart, targetChar, A, basePos)
            if silentState.magicCacheFrame == silentState.frameId and silentState.magicCachePart == tPart
                and silentState.magicCacheOrigin and (camOrigin - silentState.magicCacheOrigin).Magnitude <= 1.25 then
                return silentState.magicSpawn, silentState.magicDir, silentState.magicHit
            end

            local rawPos = basePos or tPart.Position
            local u = safeUnit(rawPos - camOrigin, silentState.camLook)
            local sz = tPart.Size
            local dirPad = clamp((abs(u.X * sz.X) + abs(u.Y * sz.Y) + abs(u.Z * sz.Z)) * 0.52 + 0.30, 0.35, 7.5)
            local mbOff = clamp(A.SilentMagicDist or 2.5, 0.4, 8.0)
            local mode = A.SilentMagicMode or "Умный (Сквозь стены)"
            local prefOff = (mode == "Вплотную к хитбоксу") and dirPad or max(mbOff, dirPad)

            local function cacheAndReturn(sp, dr, ht)
                silentState.magicCacheFrame = silentState.frameId
                silentState.magicCachePart = tPart
                silentState.magicCacheOrigin = camOrigin
                silentState.magicSpawn = sp
                silentState.magicDir = dr
                silentState.magicHit = ht
                return sp, dr, ht
            end

            if A.SilentMagicTightWalls == false or not origWsRaycast then
                return cacheAndReturn(rawPos - u * prefOff, u, rawPos)
            end

            local right = safeUnit(u:Cross(UP_AXIS), FALLBACK_RIGHT)
            local sidePad = clamp(max(sz.X, sz.Z) * 0.55 + 0.40, 0.45, 5.5)
            local topPad = clamp(sz.Y * 0.55 + 0.45, 0.45, 5.5)
            local probes = {}
            if abs(prefOff - dirPad) > 0.15 then
                probes[1] = { rawPos - u * prefOff, u, prefOff + 5 }
            end
            probes[#probes + 1] = { rawPos - u * dirPad, u, dirPad + 5 }
            probes[#probes + 1] = { rawPos + v3(0, topPad, 0), v3(0, -1, 0), topPad + 5 }
            probes[#probes + 1] = { rawPos - v3(0, topPad, 0), v3(0, 1, 0), topPad + 5 }
            probes[#probes + 1] = { rawPos + u * dirPad, -u, dirPad + 5 }
            probes[#probes + 1] = { rawPos + right * sidePad, -right, sidePad + 5 }
            probes[#probes + 1] = { rawPos - right * sidePad, right, sidePad + 5 }

            local prevInHook = silentState.inHook
            silentState.inHook = true
            tclear(visIgnore)
            if silentState.cam then visIgnore[#visIgnore + 1] = silentState.cam end
            if LP and LP.Character then visIgnore[#visIgnore + 1] = LP.Character end
            local nowIgn = clock()
            if (nowIgn - silentState.wsIgnAt) > 1.0 then
                silentState.wsIgnAt = nowIgn
                tclear(silentState.wsIgnList)
                for _, ignName in ipairs({ "Effects", "Debris", "RayIgnore" }) do
                    local ign = workspace:FindFirstChild(ignName)
                    if ign then silentState.wsIgnList[#silentState.wsIgnList + 1] = ign end
                end
            end
            local ignList = silentState.wsIgnList
            for idx = 1, #ignList do
                visIgnore[#visIgnore + 1] = ignList[idx]
            end
            visParams.FilterDescendantsInstances = visIgnore

            for i = 1, #probes do
                local pr = probes[i]
                local hit = nil
                for _ = 1, 3 do
                    local okR, hRes = pcall(origWsRaycast, workspace, pr[1], pr[2] * pr[3], visParams)
                    if not (okR and hRes and hRes.Instance) then hit = nil; break end
                    local hInst = hRes.Instance
                    if hInst == tPart or (targetChar and hInst:IsDescendantOf(targetChar)) then
                        hit = hRes
                        break
                    end
                    if hInst:IsA("Terrain") then hit = nil; break end
                    if hInst.Transparency >= 0.85 or (hInst.Transparency >= 0.35 and (hInst.Material == Enum.Material.Glass or not hInst.CanCollide)) then
                        visIgnore[#visIgnore + 1] = hInst
                        visParams.FilterDescendantsInstances = visIgnore
                    else
                        hit = nil
                        break
                    end
                end
                if hit then
                    silentState.inHook = prevInHook
                    return cacheAndReturn(pr[1], pr[2], hit.Position)
                end
            end
            silentState.inHook = prevInHook
            return cacheAndReturn(rawPos - u * dirPad, u, rawPos)
        end

        local function isHitOnTarget(inst, tPart, targetChar)
            return inst ~= nil and (inst == tPart or (targetChar ~= nil and inst:IsDescendantOf(targetChar)))
        end

        local function runSilentRaycast(ws, origin, dir, params, A, castFn, ncMethod)
            local tPos, tPart, targetChar, basePos = safeGetSilentTarget(A, origin)
            if not (tPos and tPart) then return nil, false end

            local shortStep = silentState.isWestbound and (dir.Magnitude < 35)
            local isMB = (not shortStep) and (A.SilentMagicBullet == true)
            local isWB = (not shortStep) and ((A.SilentWallbang == true) or isMB)
            local isHitscan = (not shortStep) and ((A.BulletSpeed or 0) <= 10)
            local useSnap = (not shortStep) and (isWB or ((A.SilentLongRangeSnap ~= false) and isHitscan))
            local rawPos = basePos or tPart.Position
            local aimPos = isMB and tPart.Position or tPos
            local delta = aimPos - origin
            local targetDist = delta.Magnitude
            local u = (targetDist > 1e-4) and (delta / targetDist) or safeUnit(dir, silentState.camLook)

            if isMB then
                local res = castMagicInclude(ws, origin, tPart, targetChar, dir, params, A, castFn, ncMethod, false)
                return res, true
            elseif isWB then
                local firstPos = isHitscan and rawPos or aimPos
                local d1 = firstPos - origin
                local dist1 = d1.Magnitude
                local u1 = (dist1 > 1e-4) and (d1 / dist1) or u
                local startOff = (dist1 > 14500) and (dist1 - 14000) or 0
                local castOrigin = (startOff > 0) and (origin + u1 * startOff) or origin
                local rayLen = min(14990, max(dir.Magnitude, dist1 - startOff + 16))
                local p = buildWbParams(params, tPart)
                if ncMethod and setNCM then setNCM(ncMethod) end
                local res = castFn(ws, castOrigin, u1 * rayLen, p)
                if res == nil and useSnap then
                    if (firstPos - tPart.Position).Magnitude > 0.05 then
                        local d2 = tPart.Position - origin
                        local dist2 = d2.Magnitude
                        local u2 = (dist2 > 1e-4) and (d2 / dist2) or u1
                        local off2 = (dist2 > 14500) and (dist2 - 14000) or 0
                        local orig2 = (off2 > 0) and (origin + u2 * off2) or origin
                        local len2 = min(14990, max(dir.Magnitude, dist2 - off2 + 16))
                        if ncMethod and setNCM then setNCM(ncMethod) end
                        res = castFn(ws, orig2, u2 * len2, p)
                    end
                    if res == nil and targetChar and targetChar ~= tPart then
                        p = buildWbParams(params, targetChar)
                        local d3 = tPart.Position - origin
                        local dist3 = d3.Magnitude
                        local u3 = (dist3 > 1e-4) and (d3 / dist3) or u1
                        local off3 = (dist3 > 14500) and (dist3 - 14000) or 0
                        local orig3 = (off3 > 0) and (origin + u3 * off3) or origin
                        local len3 = min(14990, max(dir.Magnitude, dist3 - off3 + 16))
                        if ncMethod and setNCM then setNCM(ncMethod) end
                        res = castFn(ws, orig3, u3 * len3, p)
                    end
                end
                return res, true
            else
                local startOff = (useSnap and targetDist > 14500) and (targetDist - 14000) or 0
                local castOrigin = (startOff > 0) and (origin + u * startOff) or origin
                local rayLen = shortStep and min(max(dir.Magnitude * 1.6, 18), targetDist + 6) or min(14990, max(dir.Magnitude, targetDist - startOff + 16))
                if ncMethod and setNCM then setNCM(ncMethod) end
                local res = (params ~= nil) and castFn(ws, castOrigin, u * rayLen, params) or castFn(ws, castOrigin, u * rayLen)
                local hitTarget = res ~= nil and isHitOnTarget(res.Instance, tPart, targetChar)
                local isShootingNow = visState.m1Down or visState.autoHeldM1 or (clock() - max(visState.lastShotAt or 0, visState.lastFireInput or 0)) <= 0.25
                if (not hitTarget) and useSnap and isShootingNow then
                    local function tryCastPos(pt)
                        local d2 = pt - origin
                        local dist2 = d2.Magnitude
                        local u2 = (dist2 > 1e-4) and (d2 / dist2) or u
                        local off2 = (dist2 > 14500) and (dist2 - 14000) or 0
                        local orig2 = (off2 > 0) and (origin + u2 * off2) or origin
                        local len2 = min(14990, max(dir.Magnitude, dist2 - off2 + 16))
                        if ncMethod and setNCM then setNCM(ncMethod) end
                        local r2 = (params ~= nil) and castFn(ws, orig2, u2 * len2, params) or castFn(ws, orig2, u2 * len2)
                        local h2 = r2 ~= nil and isHitOnTarget(r2.Instance, tPart, targetChar)
                        if h2 or (res == nil and r2 ~= nil) then
                            res = r2
                            hitTarget = h2
                        end
                        return h2
                    end
                    if (rawPos - aimPos).Magnitude > 0.05 or targetDist > 14500 then
                        tryCastPos(rawPos)
                    end
                    if (not hitTarget) and isPartValid(tPart) then
                        local topPt = tPart.Position + v3(0, tPart.Size.Y * 0.30, 0)
                        if (topPt - rawPos).Magnitude > 0.1 then
                            tryCastPos(topPt)
                        end
                        if (not hitTarget) and (tPart.Position - rawPos).Magnitude > 0.1 then
                            tryCastPos(tPart.Position)
                        end
                    end
                    if (not hitTarget) and (A.SilentMagicMultiPart ~= false) then
                        local fbParts = silentState.fallbackParts
                        for idx = 1, #fbParts do
                            local cp = fbParts[idx]
                            if cp ~= tPart and isPartValid(cp) then
                                if tryCastPos(cp.Position) then break end
                            end
                        end
                    end
                end
                return res, true
            end
        end

        local function runSilentFindRay(ws, ray, A, castFn, ncMethod, nArgs, a2, a3, a4)
            local tPos, tPart, targetChar, basePos = safeGetSilentTarget(A, ray.Origin)
            if not (tPos and tPart) then return false end

            local shortStep = silentState.isWestbound and (ray.Direction.Magnitude < 35)
            local isMB = (not shortStep) and (A.SilentMagicBullet == true)
            local isWB = (not shortStep) and ((A.SilentWallbang == true) or isMB)
            local isHitscan = (not shortStep) and ((A.BulletSpeed or 0) <= 10)
            local useSnap = (not shortStep) and (isWB or ((A.SilentLongRangeSnap ~= false) and isHitscan))
            local rawPos = basePos or tPart.Position
            local aimPos = isMB and tPart.Position or tPos
            local d = aimPos - ray.Origin
            local targetDist = d.Magnitude
            local u = (targetDist > 1e-4) and (d / targetDist) or safeUnit(ray.Direction, silentState.camLook)

            local function callLegacy(rObj)
                if ncMethod and setNCM then setNCM(ncMethod) end
                if nArgs >= 4 then return castFn(ws, rObj, a2, a3, a4)
                elseif nArgs == 3 then return castFn(ws, rObj, a2, a3)
                elseif nArgs == 2 then return castFn(ws, rObj, a2)
                else return castFn(ws, rObj) end
            end

            if isWB and origFindRayWhite then
                if isMB then
                    local hp, hpos, hn, hm = castMagicInclude(ws, ray.Origin, tPart, targetChar, ray.Direction, nil, A, origFindRayWhite, nil, true)
                    return true, hp, hpos, hn, hm
                end
                local firstPos = isHitscan and rawPos or aimPos
                local d1 = firstPos - ray.Origin
                local dist1 = d1.Magnitude
                local u1 = (dist1 > 1e-4) and (d1 / dist1) or u
                local off1 = (dist1 > 14500) and (dist1 - 14000) or 0
                local wbRay = Ray.new(ray.Origin + u1 * off1, u1 * min(14990, max(ray.Direction.Magnitude, dist1 - off1 + 16)))
                local hp, hpos, hn, hm = origFindRayWhite(ws, wbRay, { tPart })
                if not hp and useSnap and (firstPos - tPart.Position).Magnitude > 0.05 then
                    local d2 = tPart.Position - ray.Origin
                    local dist2 = d2.Magnitude
                    local u2 = (dist2 > 1e-4) and (d2 / dist2) or u1
                    local off2 = (dist2 > 14500) and (dist2 - 14000) or 0
                    wbRay = Ray.new(ray.Origin + u2 * off2, u2 * min(14990, max(ray.Direction.Magnitude, dist2 - off2 + 16)))
                    hp, hpos, hn, hm = origFindRayWhite(ws, wbRay, { tPart })
                end
                if not hp and targetChar and targetChar ~= tPart then
                    hp, hpos, hn, hm = origFindRayWhite(ws, wbRay, { targetChar })
                end
                return true, hp, hpos, hn, hm
            end

            local off1 = (useSnap and targetDist > 14500) and (targetDist - 14000) or 0
            local findLen = shortStep and min(max(ray.Direction.Magnitude * 1.6, 18), targetDist + 6) or min(14990, max(ray.Direction.Magnitude, targetDist - off1 + 16))
            local hp, hpos, hn, hm = callLegacy(Ray.new(ray.Origin + u * off1, u * findLen))
            local hitTarget = isHitOnTarget(hp, tPart, targetChar)
            local isShootingNow = visState.m1Down or visState.autoHeldM1 or (clock() - max(visState.lastShotAt or 0, visState.lastFireInput or 0)) <= 0.25
            if (not hitTarget) and useSnap and isShootingNow then
                local function tryLegacyPos(pt)
                    local d2 = pt - ray.Origin
                    local dist2 = d2.Magnitude
                    local u2 = (dist2 > 1e-4) and (d2 / dist2) or u
                    local off2 = (dist2 > 14500) and (dist2 - 14000) or 0
                    local hp2, hpos2, hn2, hm2 = callLegacy(Ray.new(ray.Origin + u2 * off2, u2 * min(14990, max(ray.Direction.Magnitude, dist2 - off2 + 16))))
                    local h2 = isHitOnTarget(hp2, tPart, targetChar)
                    if h2 or (hp == nil and hp2 ~= nil) then
                        hp, hpos, hn, hm = hp2, hpos2, hn2, hm2
                        hitTarget = h2
                    end
                    return h2
                end
                if (rawPos - aimPos).Magnitude > 0.05 or targetDist > 14500 then
                    tryLegacyPos(rawPos)
                end
                if (not hitTarget) and isPartValid(tPart) then
                    local topPt = tPart.Position + v3(0, tPart.Size.Y * 0.30, 0)
                    if (topPt - rawPos).Magnitude > 0.1 then tryLegacyPos(topPt) end
                    if (not hitTarget) and (tPart.Position - rawPos).Magnitude > 0.1 then tryLegacyPos(tPart.Position) end
                end
                if (not hitTarget) and (A.SilentMagicMultiPart ~= false) then
                    local fbParts = silentState.fallbackParts
                    for idx = 1, #fbParts do
                        local cp = fbParts[idx]
                        if cp ~= tPart and isPartValid(cp) then
                            if tryLegacyPos(cp.Position) then break end
                        end
                    end
                end
            end
            return true, hp, hpos, hn, hm
        end

        local function straightenSpreadRay(ws, origin, dir, params)
            local W = Profile and Profile.Weapon
            if not (W and W.NoSpread and W.NoSpreadRays ~= false) then return nil end
            local lastTrig = max(visState.lastShotAt or 0, visState.lastFireInput or 0)
            if not (visState.m1Down or visState.autoHeldM1 or (clock() - lastTrig) <= 0.40) then return nil end
            if typeof(origin) ~= "Vector3" or typeof(dir) ~= "Vector3" then return nil end
            local dMag = dir.Magnitude
            if dMag < 10 or not isAimRayValid(origin, dir) then return nil end
            local cam = silentState.cam or workspace.CurrentCamera
            if not cam then return nil end
            local A = Profile and Profile.Aimbot
            local center = getFovCenter(cam, A)
            local vpRay = cam:ViewportPointToRay(center.X, center.Y)
            local refDir = safeUnit(vpRay.Direction, silentState.camLook)
            local uDir = dir / dMag
            if uDir:Dot(refDir) < 0.88 then return nil end
            local baseDir = refDir
            if (origin - vpRay.Origin).Magnitude > 0.45 and origWsRaycast then
                local traceDist = min(2000, max(dMag, 500))
                local prevH = silentState.inHook
                silentState.inHook = true
                local hit = nil
                if typeof(params) == "RaycastParams" then
                    hit = origWsRaycast(ws, vpRay.Origin, refDir * traceDist, params)
                else
                    tclear(visIgnore)
                    visIgnore[1] = cam
                    if LP and LP.Character then visIgnore[#visIgnore + 1] = LP.Character end
                    local myCustom = LP and getChar(LP)
                    if myCustom and myCustom ~= (LP and LP.Character) then visIgnore[#visIgnore + 1] = myCustom end
                    visParams.FilterDescendantsInstances = visIgnore
                    hit = origWsRaycast(ws, vpRay.Origin, refDir * traceDist, visParams)
                end
                silentState.inHook = prevH
                local aimPt = hit and hit.Position or (vpRay.Origin + refDir * traceDist)
                baseDir = safeUnit(aimPt - origin, refDir)
            end
            local dot = clamp(uDir:Dot(baseDir), -1, 1)
            if dot >= 0.999999 or dot < 0.88 then return nil end
            local keep = clamp(1 - (W.SpreadReducePct or 100) / 100, 0, 1)
            local finalDir = (keep <= 0.001) and baseDir or safeUnit(baseDir:Lerp(uDir, keep), baseDir)
            return finalDir * dMag
        end

        local wsRaycastProxy = newCC(function(ws, origin, dir, params, ...)
            if not silentState.dead and not silentState.inHook and ticks.rawRayDepth == 0
                and rawequal(ws, workspace) and not (chkCaller and chkCaller()) then
                if silentState.active then
                    local A = Profile and Profile.Aimbot
                    if A and methodAllows(A, "ray") and isAimRayValid(origin, dir) then
                        local res, handled = runSilentRaycast(ws, origin, dir, params, A, origWsRaycast, nil)
                        if handled then return res end
                    end
                elseif silentState.spreadRays then
                    local newDir = straightenSpreadRay(ws, origin, dir, params)
                    if newDir then
                        return origWsRaycast(ws, origin, newDir, params, ...)
                    end
                end
            end
            return origWsRaycast(ws, origin, dir, params, ...)
        end)

        local function makeFindRayProxy(origFn)
            return newCC(function(ws, ray, a2, a3, a4, ...)
                if not silentState.dead and not silentState.inHook and ticks.rawRayDepth == 0
                    and rawequal(ws, workspace) and typeof(ray) == "Ray" and not (chkCaller and chkCaller()) then
                    if silentState.active then
                        local A = Profile and Profile.Aimbot
                        if A and methodAllows(A, "ray") and isAimRayValid(ray.Origin, ray.Direction) then
                            local nArgs = (a4 ~= nil and 4) or (a3 ~= nil and 3) or (a2 ~= nil and 2) or 1
                            local handled, hp, hpos, hn, hm = runSilentFindRay(ws, ray, A, origFn, nil, nArgs, a2, a3, a4)
                            if handled then return hp, hpos, hn, hm end
                        end
                    elseif silentState.spreadRays then
                        local newDir = straightenSpreadRay(ws, ray.Origin, ray.Direction, nil)
                        if newDir then
                            return origFn(ws, Ray.new(ray.Origin, newDir), a2, a3, a4, ...)
                        end
                    end
                end
                return origFn(ws, ray, a2, a3, a4, ...)
            end)
        end
        local wsFindRayProxy = origFindRay and makeFindRayProxy(origFindRay) or nil
        local wsFindRayIgnoreProxy = origFindRayIgnore and makeFindRayProxy(origFindRayIgnore) or nil
        local wsFindRayWhiteProxy = origFindRayWhite and makeFindRayProxy(origFindRayWhite) or nil

        local function makeCamRayProxy(methodName, origFn)
            return newCC(function(camSelf, ...)
                if silentState.dead or silentState.inHook or not silentState.active
                    or typeof(camSelf) ~= "Instance" or not camSelf:IsA("Camera")
                    or (chkCaller and chkCaller()) then
                    if origFn then return origFn(camSelf, ...) end
                    local prevH = silentState.inHook
                    silentState.inHook = true
                    local r = (methodName == "ScreenPointToRay") and camSelf:ScreenPointToRay(...) or camSelf:ViewportPointToRay(...)
                    silentState.inHook = prevH
                    return r
                end
                local origRay
                if origFn then
                    origRay = origFn(camSelf, ...)
                else
                    local prevH = silentState.inHook
                    silentState.inHook = true
                    origRay = (methodName == "ScreenPointToRay") and camSelf:ScreenPointToRay(...) or camSelf:ViewportPointToRay(...)
                    silentState.inHook = prevH
                end
                local A = Profile and Profile.Aimbot
                if A and methodAllows(A, "cam") and typeof(origRay) == "Ray" then
                    local tPos, tPart, targetChar, basePos = safeGetSilentTarget(A, origRay.Origin)
                    if tPos and tPart then
                        if A.SilentMagicBullet and not silentState.isWestbound then
                            local spOrig, spDir = findMagicClearOrigin(origRay.Origin, tPart, targetChar, A, basePos)
                            return Ray.new(spOrig, spDir)
                        end
                        return Ray.new(origRay.Origin, safeUnit(tPos - origRay.Origin, origRay.Direction))
                    end
                end
                return origRay
            end)
        end
        local camVprProxy = makeCamRayProxy("ViewportPointToRay", origCamVpr)
        local camSprProxy = makeCamRayProxy("ScreenPointToRay", origCamSpr)

        local function makeNamecallWrapper(getOld)
            return newCC(function(self, ...)
                local oldNC = getOld()
                if silentState.dead or silentState.inHook or ticks.rawRayDepth > 0 or visState.checkingPhysM1 or (chkCaller and chkCaller()) then
                    return oldNC(self, ...)
                end
                local m = getNCM and getNCM() or ""
                local cpEv = Module._cpEvent
                if cpEv and rawequal(self, cpEv) and (m == "FireServer" or m == "fireServer") then
                    local obs = Module._cpObserver
                    if type(obs) == "function" then
                        pcall(obs, ...)
                    end
                end
                if visState.autoHeldM1 and rawequal(self, UIS) then
                    if m == "IsMouseButtonPressed" or m == "isMouseButtonPressed" then
                        local btn = ...
                        if btn == Enum.UserInputType.MouseButton1 then
                            return true
                        end
                    elseif m == "GetMouseButtonsPressed" or m == "getMouseButtonsPressed" then
                        if setNCM then setNCM(m) end
                        local res = oldNC(self, ...)
                        if type(res) == "table" and visState.m1InputObj then
                            local has = false
                            for i = 1, #res do
                                if res[i].UserInputType == Enum.UserInputType.MouseButton1 then has = true break end
                            end
                            if not has then res[#res + 1] = visState.m1InputObj end
                        end
                        return res
                    end
                    if setNCM then setNCM(m) end
                    return oldNC(self, ...)
                end
                if (not silentState.active) and (not silentState.spreadRays) then
                    return oldNC(self, ...)
                end
                local isWs = rawequal(self, workspace)
                local isCam = (not isWs) and silentState.active and silentState.cam ~= nil and rawequal(self, silentState.cam)
                if not isWs and not isCam then
                    return oldNC(self, ...)
                end
                if isWs then
                    if m == "Raycast" or m == "raycast" then
                        local origin, dir, params = ...
                        if silentState.active then
                            local A = Profile and Profile.Aimbot
                            if A and methodAllows(A, "ray") and isAimRayValid(origin, dir) then
                                local res, handled = runSilentRaycast(self, origin, dir, params, A, oldNC, m)
                                if handled then return res end
                            end
                        elseif silentState.spreadRays then
                            local newDir = straightenSpreadRay(self, origin, dir, params)
                            if newDir then
                                if setNCM then setNCM(m) end
                                return oldNC(self, origin, newDir, params)
                            end
                        end
                        if setNCM then setNCM(m) end
                    elseif m == "FindPartOnRay" or m == "FindPartOnRayWithIgnoreList" or m == "FindPartOnRayWithWhitelist"
                        or m == "findPartOnRay" or m == "findPartOnRayWithIgnoreList" or m == "findPartOnRayWithWhitelist" then
                        local ray = ...
                        if typeof(ray) == "Ray" and (not silentState.active) and silentState.spreadRays then
                            local newDir = straightenSpreadRay(self, ray.Origin, ray.Direction, nil)
                            if newDir then
                                if setNCM then setNCM(m) end
                                local newRay = Ray.new(ray.Origin, newDir)
                                local nArgs = select("#", ...)
                                local a2, a3, a4 = select(2, ...)
                                if nArgs >= 4 then return oldNC(self, newRay, a2, a3, a4)
                                elseif nArgs == 3 then return oldNC(self, newRay, a2, a3)
                                elseif nArgs == 2 then return oldNC(self, newRay, a2)
                                else return oldNC(self, newRay) end
                            end
                        end
                        local A = Profile and Profile.Aimbot
                        if silentState.active and typeof(ray) == "Ray" and A and methodAllows(A, "ray") and isAimRayValid(ray.Origin, ray.Direction) then
                            local nArgs = select("#", ...)
                            local a2, a3, a4 = select(2, ...)
                            local handled, hp, hpos, hn, hm = runSilentFindRay(self, ray, A, oldNC, m, nArgs, a2, a3, a4)
                            if handled then return hp, hpos, hn, hm end
                        end
                        if setNCM then setNCM(m) end
                    end
                elseif isCam and (m == "ViewportPointToRay" or m == "ScreenPointToRay" or m == "viewportPointToRay" or m == "screenPointToRay") then
                    local A = Profile and Profile.Aimbot
                    if setNCM then setNCM(m) end
                    local origRay = oldNC(self, ...)
                    if A and methodAllows(A, "cam") and typeof(origRay) == "Ray" then
                        local tPos, tPart, targetChar, basePos = safeGetSilentTarget(A, origRay.Origin)
                        if tPos and tPart then
                            if A.SilentMagicBullet and not silentState.isWestbound then
                                local spOrig, spDir = findMagicClearOrigin(origRay.Origin, tPart, targetChar, A, basePos)
                                return Ray.new(spOrig, spDir)
                            end
                            return Ray.new(origRay.Origin, safeUnit(tPos - origRay.Origin, origRay.Direction))
                        end
                    end
                    return origRay
                end
                return oldNC(self, ...)
            end)
        end

        local function makeIndexWrapper(getOld)
            return newCC(function(self, key)
                local oldIdx = getOld()
                if silentState.dead or silentState.inHook or ((not silentState.active) and (not silentState.spreadRays)) or ticks.rawRayDepth > 0 or (chkCaller and chkCaller()) then
                    return oldIdx(self, key)
                end
                if silentState.active and silentState.mouse ~= nil and rawequal(self, silentState.mouse) then
                    if key == "Hit" or key == "Target" or key == "UnitRay" or key == "Origin"
                        or key == "hit" or key == "target" or key == "unitRay" or key == "origin" then
                        local A = Profile and Profile.Aimbot
                        if A and methodAllows(A, "mouse") then
                            local tPos, tPart, targetChar, basePos = safeGetSilentTarget(A, silentState.camPos)
                            if tPos and tPart then
                                if key == "Target" or key == "target" then
                                    return tPart
                                end
                                local isMB = (A.SilentMagicBullet == true) and not silentState.isWestbound
                                local spawnPos, dir, aimPt
                                if isMB then
                                    spawnPos, dir, aimPt = findMagicClearOrigin(silentState.camPos, tPart, targetChar, A, basePos)
                                else
                                    aimPt = tPos
                                    dir = safeUnit(aimPt - silentState.camPos, silentState.camLook)
                                    spawnPos = silentState.camPos
                                end
                                if key == "Hit" or key == "hit" then
                                    return cfNew(aimPt, aimPt + dir)
                                elseif key == "Origin" or key == "origin" then
                                    return cfNew(spawnPos, spawnPos + dir)
                                else
                                    return Ray.new(spawnPos, dir)
                                end
                            end
                        end
                    end
                elseif silentState.active and silentState.cam ~= nil and rawequal(self, silentState.cam) then
                    if key == "ViewportPointToRay" or key == "viewportPointToRay" then
                        return camVprProxy
                    elseif key == "ScreenPointToRay" or key == "screenPointToRay" then
                        return camSprProxy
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
            silentState.spreadRays = false
            silentState.target = nil
            silentState.targetChar = nil
            silentState.aimLocalOffset = nil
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
        local targetPos = computePredictedPos(st.target, camPos, A, partPos(st.target), aimPredTrack)

        local useMouse, mmr = shouldUseMouse(cam, A)
        local vp = cam.ViewportSize
        local freeCursor = (useMouse and mmr ~= nil and UIS.MouseBehavior == Enum.MouseBehavior.Default and A.AimMode == "Мышь (mousemoverel)")
        local ref = freeCursor and UIS:GetMouseLocation() or v2(vp.X * 0.5, vp.Y * 0.5)
        local curAimDir = freeCursor and safeUnit(cam:ViewportPointToRay(ref.X, ref.Y).Direction, camCF.LookVector) or camCF.LookVector
        local desired = safeUnit(targetPos - camPos, curAimDir)
        local aimAngle = math.acos(clamp(curAimDir:Dot(desired), -1, 1))
        if aimAngle < math.rad(A.Deadzone or 0) then
            remX, remY = 0, 0
            return
        end

        local stepDt = st.dt
        local nowAct = clock()
        desired = humanizedDirection(curAimDir, desired, stepDt, A, nowAct)

        if useMouse and mmr then
            local lookProjDist = clamp((targetPos - camPos).Magnitude, 50, 25000)
            local scr, _ = cam:WorldToViewportPoint(camPos + desired * lookProjDist)
            local errX, errY
            if scr.Z > 0 then
                errX = scr.X - ref.X
                errY = scr.Y - ref.Y
            else
                local rel = camCF:VectorToObjectSpace(desired)
                errX = rel.X * vp.X * 0.5
                errY = -rel.Y * vp.Y * 0.5
            end
            local speed = clamp(1 - A.Smoothness, 0.01, 1) * A.MaxSpeed
            local sf = (A.AutoFPLock and isFirstPerson(cam))
                and 0.95
                or ((A.Smoothness <= 0.03) and clamp(speed, 0.45, 1) or clamp(speed * stepDt * 24, 0.03, 1))
            local sens = getMouseSens()
            local gain = clamp(sf * 0.65 * clamp(A.MouseSens or 1, 0.2, 3) / sens, 0.008, 1.0)
            local rawDx = clamp(errX * gain, -180, 180)
            local rawDy = clamp(errY * gain, -180, 180)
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
                local sf = clamp(clamp(1 - A.Smoothness, 0.01, 1) * A.MaxSpeed * stepDt * 18, 0.005, 1)
                cam.CFrame = cfNew(camPos, camPos + safeUnit(curAimDir:Lerp(desired, sf), desired))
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

    local function applyCamAntiRecoil()
        if isUnloaded then return end
        local P = cfg()
        local W = P and P.Weapon
        if not (W and W.NoRecoil and W.NoRecoilCam ~= false) then
            visState.recoilAnchorPitch = nil
            visState.recoilAnchorYaw = nil
            return
        end
        local cam = workspace.CurrentCamera
        if not cam or cam.CameraType == Enum.CameraType.Scriptable then
            visState.recoilAnchorPitch = nil
            visState.recoilAnchorYaw = nil
            return
        end
        if (Library and Library._window and Library._window._visible) or (UIS:GetFocusedTextBox() ~= nil) then
            visState.recoilAnchorPitch = nil
            visState.recoilAnchorYaw = nil
            return
        end
        local myChar = (LP and getChar(LP)) or (LP and LP.Character)
        local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if myHum and myHum.MaxHealth > 0 and myHum.Health <= 0 then
            visState.recoilAnchorPitch = nil
            visState.recoilAnchorYaw = nil
            return
        end
        local A = P.Aimbot
        if A and A.Enabled and isAimKeyActive(A) and isPartValid(aimTarget) then
            visState.recoilAnchorPitch = nil
            visState.recoilAnchorYaw = nil
            return
        end
        local now = clock()
        local shootingNow = visState.m1Down or visState.autoHeldM1 or (now - visState.lastShotAt) <= 0.14
        if not shootingNow then
            visState.recoilAnchorPitch = nil
            visState.recoilAnchorYaw = nil
            return
        end
        if UIS.MouseBehavior == Enum.MouseBehavior.Default and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
            and not (visState.m1Down or visState.autoHeldM1) then
            visState.recoilAnchorPitch = nil
            visState.recoilAnchorYaw = nil
            return
        end
        local red = clamp((W.RecoilReducePct or 100) / 100, 0.1, 1.0)
        if myHum and (not (P.ThirdPerson and P.ThirdPerson.Enabled))
            and not (P.Combat and P.Combat.CrouchEnabled and P.Combat.CrouchNoCamShake) then
            local co = myHum.CameraOffset
            if co.Magnitude > 0.008 and co.Magnitude < 2.5 then
                myHum.CameraOffset = co * (1 - red)
            end
        end
        local camCF = cam.CFrame
        local look = camCF.LookVector
        local right = camCF.RightVector
        local curPitch = math.asin(clamp(look.Y, -0.999, 0.999))
        local curYaw = math.atan2(-look.X, -look.Z)
        local md = UIS:GetMouseDelta()
        if visState.recoilAnchorPitch == nil or visState.recoilAnchorYaw == nil then
            visState.recoilAnchorPitch = curPitch
            visState.recoilAnchorYaw = curYaw
            visState.recoilFrameAt = now
            return
        end
        if (now - (visState.recoilFrameAt or 0)) > 0.001 then
            visState.recoilFrameAt = now
            if md.Y > 0.15 then
                visState.recoilAnchorPitch = min(visState.recoilAnchorPitch, curPitch)
            elseif md.Y < -0.15 then
                visState.recoilAnchorPitch = curPitch
            end
            if abs(md.X) > 0.15 then
                visState.recoilAnchorYaw = curYaw
            end
        end
        local pitchKick = curPitch - visState.recoilAnchorPitch
        local yawDiff = ((curYaw - visState.recoilAnchorYaw + math.pi) % (2 * math.pi)) - math.pi
        local fixPitch = (abs(md.Y) <= 0.15 and abs(pitchKick) > 0.0005 and abs(pitchKick) < 0.35)
            or (md.Y > 0.15 and pitchKick > 0.0005 and pitchKick < 0.35)
        local fixYaw = (abs(md.X) <= 0.15 and abs(yawDiff) > 0.0005 and abs(yawDiff) < 0.30)
        local fixRoll = (abs(right.Y) > 0.0008 and abs(right.Y) < 0.45)
        if fixPitch or fixYaw or fixRoll then
            local targetPitch = fixPitch and clamp(curPitch - pitchKick * red, -1.52, 1.52) or curPitch
            local targetYaw = fixYaw and (curYaw - yawDiff * red) or curYaw
            local cosP = cos(targetPitch)
            local newLook = v3(-math.sin(targetYaw) * cosP, sin(targetPitch), -cos(targetYaw) * cosP)
            local flatCF = cfNew(camCF.Position, camCF.Position + newLook)
            if red >= 0.99 or not fixRoll then
                cam.CFrame = flatCF
            else
                cam.CFrame = camCF:Lerp(flatCF, red)
            end
            visState.recoilAnchorPitch = targetPitch
            visState.recoilAnchorYaw = targetYaw
        end
    end

    local function ensureRecoilBound(wantBind)
        if wantBind and not visState.recoilBindActive then
            local ok = pcall(function()
                RunService:BindToRenderStep("GlupostAntiRecoil", Enum.RenderPriority.Last.Value + 50, applyCamAntiRecoil)
            end)
            visState.recoilBindActive = ok
            if not ok and not visState.recoilRsConn then
                visState.recoilRsConn = RunService.RenderStepped:Connect(applyCamAntiRecoil)
            end
        elseif not wantBind and (visState.recoilBindActive or visState.recoilRsConn) then
            if visState.recoilBindActive then
                pcall(function() RunService:UnbindFromRenderStep("GlupostAntiRecoil") end)
                visState.recoilBindActive = false
            end
            if visState.recoilRsConn then
                pcall(function() visState.recoilRsConn:Disconnect() end)
                visState.recoilRsConn = nil
            end
            visState.recoilAnchorPitch = nil
            visState.recoilAnchorYaw = nil
        end
    end

    local trigState = {
        firstSeen = 0,
        lastShot = 0,
        toggleActive = false,
        keyStr = nil,
        keyCode = nil,
        params = RaycastParams.new(),
        ignore = {},
    }
    trigState.params.FilterType = Enum.RaycastFilterType.Exclude
    trigState.params.IgnoreWater = true

    local function isTriggerKeyActive(A)
        local mode = A.TriggerKeyMode or "Всегда (Always)"
        local o = Library and Library.Options and Library.Options.KeyTrigger
        local keyName = (o and type(o.Value) == "string" and o.Value ~= "") and o.Value or "None"
        if mode == "Всегда (Always)" or keyName == "None" then
            return true
        elseif mode == "Переключение (Toggle)" then
            return trigState.toggleActive
        end
        if keyName == "MB1" or keyName == "MouseButton1" then
            return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
        elseif keyName == "MB2" or keyName == "MouseButton2" then
            return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
        elseif keyName == "MB3" or keyName == "MouseButton3" then
            return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton3)
        end
        if trigState.keyStr ~= keyName then
            trigState.keyStr = keyName
            local okK, kc = pcall(function() return Enum.KeyCode[keyName] end)
            trigState.keyCode = (okK and typeof(kc) == "EnumItem") and kc or nil
        end
        return trigState.keyCode ~= nil and UIS:IsKeyDown(trigState.keyCode)
    end

    local function matchTriggerPart(inst, pref)
        if pref == "Любая (Any)" or not pref or pref == "" then return true end
        local ln = string.lower(inst.Name)
        if pref == "Голова (Head)" then
            return ln == "head"
        elseif pref == "Торс (Torso)" then
            return ln:find("torso", 1, true) ~= nil or ln == "chest" or ln == "humanoidrootpart"
        end
        return true
    end

    local function updateTriggerBot(cam, A, myChar, blocked, isPhysM1, nowFrame)
        if not A.TriggerEnabled then
            trigState.firstSeen = 0
            trigState.toggleActive = false
            return false
        end
        if blocked or not isTriggerKeyActive(A) then
            trigState.firstSeen = 0
            return false
        end
        local origin, dirVec
        if UIS.MouseEnabled and UIS.MouseBehavior == Enum.MouseBehavior.Default then
            local mp = UIS:GetMouseLocation()
            local r = cam:ViewportPointToRay(mp.X, mp.Y)
            origin, dirVec = r.Origin, r.Direction
        else
            origin, dirVec = cam.CFrame.Position, cam.CFrame.LookVector
        end
        tclear(trigState.ignore)
        trigState.ignore[1] = cam
        if LP and LP.Character then trigState.ignore[#trigState.ignore + 1] = LP.Character end
        if myChar and myChar ~= (LP and LP.Character) then trigState.ignore[#trigState.ignore + 1] = myChar end
        for _, nm in ipairs({ "Effects", "Debris", "RayIgnore" }) do
            local f = workspace:FindFirstChild(nm)
            if f then trigState.ignore[#trigState.ignore + 1] = f end
        end

        local wallCheck = (A.TriggerWallCheck ~= false)
        local hitEnemy = false
        local maxSteps = wallCheck and 3 or 8
        local rayOrigin = origin
        local remDist = clamp(A.MaxDistance or 2500, 50, 25000)

        for _ = 1, maxSteps do
            trigState.params.FilterDescendantsInstances = trigState.ignore
            local segLen = min(14000, remDist)
            local res = rawRay(rayOrigin, dirVec * segLen, trigState.params)
            if not res and remDist > segLen then
                remDist -= segLen
                rayOrigin = rayOrigin + dirVec * segLen
                res = rawRay(rayOrigin, dirVec * min(14000, remDist), trigState.params)
            end
            if not res or not res.Instance then break end
            local inst = res.Instance
            local isItemHit = inst:FindFirstAncestorOfClass("Tool")
                or inst:FindFirstAncestorOfClass("HopperBin")
                or inst:FindFirstAncestorOfClass("Accessory")
                or inst:FindFirstAncestorOfClass("Accoutrement")
            local model = (not isItemHit) and ((Module.resolveRigModel and Module.resolveRigModel(inst)) or inst:FindFirstAncestorOfClass("Model")) or nil
            if model and Module.isValidTargetRig then
                if not Module.isValidTargetRig(model) then model = nil end
            elseif model and Module.isInvalidRigModel and Module.isInvalidRigModel(model) then
                model = nil
            end
            local targetChar, targetKey = nil, nil
            if model then
                local plr = Players:GetPlayerFromCharacter(model)
                if not plr then
                    local ov = model:FindFirstChild("Player")
                    if ov and ov:IsA("ObjectValue") and ov.Value and ov.Value:IsA("Player") then
                        plr = ov.Value
                    end
                end
                if plr then
                    if plr ~= LP then
                        targetChar, targetKey = model, plr
                    end
                else
                    local hum = model:FindFirstChildOfClass("Humanoid")
                    if (hum or playersData[model] ~= nil) and model ~= myChar and (not LP or model ~= LP.Character) then
                        targetChar, targetKey = model, model
                    end
                end
            end
            if targetChar then
                local hum = targetChar:FindFirstChildOfClass("Humanoid")
                local _, _, alive = Module.getHealth(targetChar, hum)
                local isTeam = (A.TriggerTeamCheck ~= false) and Module.isEntryTeammate(targetKey, targetChar)
                local isFriend = Module.isWhitelisted and Module.isWhitelisted(targetKey, targetChar)
                if alive and (not isTeam) and (not isFriend) and matchTriggerPart(inst, A.TriggerPart) then
                    hitEnemy = true
                    break
                else
                    trigState.ignore[#trigState.ignore + 1] = targetChar
                    local adv = (res.Position - rayOrigin).Magnitude + 0.05
                    remDist -= adv
                    if remDist <= 1 then break end
                    rayOrigin = res.Position + dirVec * 0.05
                end
            elseif (not wallCheck) or inst.Transparency >= 0.85 or (not inst.CanCollide and inst.Transparency >= 0.35) then
                trigState.ignore[#trigState.ignore + 1] = inst
                local adv = (res.Position - rayOrigin).Magnitude + 0.05
                remDist -= adv
                if remDist <= 1 then break end
                rayOrigin = res.Position + dirVec * 0.05
            else
                break
            end
        end

        if not hitEnemy then
            trigState.firstSeen = 0
            return false
        end
        if trigState.firstSeen == 0 then
            trigState.firstSeen = nowFrame
        end
        local delaySec = clamp(A.TriggerDelayMs or 0, 0, 500) / 1000
        if (nowFrame - trigState.firstSeen) < delaySec then
            return false
        end
        local burstSec = clamp(A.TriggerBurstMs or 45, 15, 400) / 1000
        if (not isPhysM1) and (not visState.autoHeldM1) and (nowFrame - trigState.lastShot) >= burstSec then
            local eqWep = findEquippedWeaponKey(myChar)
            local rapidOn = (A.SilentRapidFire == true)
            local burst = rapidOn and clamp(floor((A.SilentBurstCount or 1) + 0.5), 1, 8) or 1
            if fireAutoInput(eqWep, burst, burstSec, nowFrame, cam) then
                visState.lastFireInput = nowFrame
                trigState.lastShot = nowFrame
                return true
            end
        end
        return false
    end

    local function update(dt)
        local P = cfg()
        local A = P.Aimbot
        local W = P.Weapon
        local cam = workspace.CurrentCamera
        if not cam then
            silentState.active = false
            silentState.spreadRays = false
            silentState.target = nil
            silentState.targetChar = nil
            silentState.aimLocalOffset = nil
            releaseAutoM1()
            visState.m1Down = false
            pendingAimState = nil
            remX, remY = 0, 0
            setCursorLocked(false, A)
            hideVisuals()
            return
        end

        silentState.cam = cam
        silentState.gravity = workspace.Gravity or 196.2
        silentState.frameId = silentState.frameId + 1

        local aimEnabled = (A.Enabled == true)
        local silentEnabled = (A.SilentAim == true)
        local rapidEnabled = (A.SilentRapidFire == true)
        local triggerEnabled = (A.TriggerEnabled == true)
        local noRecoilEnabled = (W and W.NoRecoil == true) or false
        local noSpreadEnabled = (W and W.NoSpread == true) or false
        local infAmmoEnabled = (W and W.InfAmmo == true) or false
        local extraWepEnabled = W and (W.FastReload == true or W.NoEquipDelay == true or W.RangeBoost == true or W.BulletSpeedBoost == true or W.NoBulletDrop == true) or false
        local weaponModsEnabled = rapidEnabled or noRecoilEnabled or noSpreadEnabled or infAmmoEnabled or extraWepEnabled
        local anyEnabled = aimEnabled or silentEnabled or triggerEnabled or weaponModsEnabled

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
        local isWb = (Westbound and Westbound.isSupported and Westbound.isSupported()) == true
        silentState.isWestbound = isWb
        local spreadRayOn = (not isWb) and noSpreadEnabled and (W and W.NoSpreadRays ~= false) and (not blocked)
        silentState.spreadRays = spreadRayOn

        if silentEnabled and not blocked then
            ensureSilentHooks(true)
        elseif spreadRayOn then
            ensureSilentHooks(false)
            silentState.dead = false
            silentState.active = false
            silentState.target = nil
            silentState.targetChar = nil
            silentState.aimLocalOffset = nil
        else
            silentState.active = false
            silentState.target = nil
            silentState.targetChar = nil
            silentState.aimLocalOffset = nil
        end

        local nowFrame = clock()
        visState.checkingPhysM1 = true
        local rawM1 = UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
        visState.checkingPhysM1 = false
        if visState.autoHeldM1 and (nowFrame - visState.autoPressAt) >= 0.015 then
            if rawM1 then
                visState.m1PressWorks = true
            elseif visState.m1PressWorks == nil then
                visState.m1PressWorks = false
            end
        end
        local isPhysM1 = (not blocked) and (not visState.autoHeldM1) and rawM1
        if visState.autoHeldM1 and (blocked or nowFrame >= visState.autoReleaseAt or not (A.SilentAutoFire or A.AutoFire or A.TriggerEnabled)) then
            releaseAutoM1(cam)
        end
        visState.m1Down = (not blocked) and (visState.autoHeldM1 or isPhysM1)
        if visState.m1Down then visState.lastShotAt = nowFrame end
        do
            local camCF = cam.CFrame
            silentState.camPos = camCF.Position
            silentState.camLook = camCF.LookVector
            local myRt = myChar and getRootPart(myChar)
            silentState.myRootPos = isPartValid(myRt) and partPos(myRt) or nil
        end
        ensureRecoilBound(noRecoilEnabled and (W.NoRecoilCam ~= false) and (not selfDead) and (not isUnloaded))
        if weaponModsEnabled and not selfDead and not isUnloaded then
            applyRapidToChar(myChar, A, W, nowFrame)
        else
            restoreRapidTools()
        end

        local trigFired = updateTriggerBot(cam, A, myChar, blocked, isPhysM1, nowFrame)

        local effSilentRate = rapidEnabled
            and max(0.006, (A.SilentFireRate or 0.10) / clamp(A.SilentRapidMult or 3.0, 1.1, 15.0))
            or (A.SilentFireRate or 0.10)
        local silentBurst = rapidEnabled and clamp(floor((A.SilentBurstCount or 1) + 0.5), 1, 8) or 1

        local wantPreview = (aimEnabled or silentEnabled) and (not selfDead) and (A.ShowTarget or A.DrawTracer or A.ShowPredictDot or (A.FOVLockReact ~= false) or cfg().Crosshair.TargetReact)

        if (not aimActive) and (not silentActive) then
            aimTarget = nil
            silentState.active = false
            silentState.target = nil
            silentState.targetChar = nil
            silentState.aimLocalOffset = nil
            if not trigFired and not (triggerEnabled and visState.autoHeldM1) then
                releaseAutoM1(cam)
            end
            pendingAimState = nil
            lastPause = 0
            lagUntil = 0
            overshootUntil = 0
            errAngleVal, errUntil = 0, 0
            remX, remY = 0, 0
            setCursorLocked(false, A)
            ensureBound(false)
            if rapidEnabled and not blocked then
                if A.SilentRapidAutoClick and isPhysM1 and (nowFrame - lastSilentFire) >= effSilentRate then
                    local eqWep = findEquippedWeaponKey(myChar)
                    if fireRapidPulse(eqWep, silentBurst, nil) then
                        lastSilentFire = nowFrame
                    end
                elseif visState.pendingManualBurst and silentBurst > 1 then
                    local eqWep = findEquippedWeaponKey(myChar)
                    fireRapidPulse(eqWep, silentBurst - 1, nil)
                end
            end
            local prevAim, prevSil, prevAimChar, prevSilChar = nil, nil, nil, nil
            if wantPreview then
                if aimEnabled then prevAim, _, prevAimChar = closestToFov(cam, A) end
                if silentEnabled then prevSil, _, prevSilChar = pickSilentTarget(cam, A) end
                if isPartValid(prevAim) then
                    updatePredTrack(aimPredTrack, prevAim, partPos(prevAim), nowFrame, A, prevAimChar)
                else
                    resetPredTracker(aimPredTrack)
                end
                if (A.SilentPredict == true) and isPartValid(prevSil) then
                    updatePredTrack(silentPredTrack, prevSil, partPos(prevSil), nowFrame, A, prevSilChar)
                else
                    resetPredTracker(silentPredTrack)
                end
            else
                resetPredTracker(aimPredTrack)
                resetPredTracker(silentPredTrack)
            end
            local visTgt = isPartValid(prevAim) and prevAim or prevSil
            drawVisuals(cam, A, visTgt, prevAim, prevSil, isPartValid(prevSil) and not isPartValid(prevAim))
            visState.pendingManualBurst = false
            return
        end

        pollPredPing(nowFrame)

        local camCF = cam.CFrame
        silentState.camPos = camCF.Position
        silentState.camLook = camCF.LookVector
        local myRt = myChar and getRootPart(myChar)
        silentState.myRootPos = isPartValid(myRt) and partPos(myRt) or nil

        local firedThisFrame = false
        if silentActive then
            local prevSTgt, prevSChar = silentState.target, silentState.targetChar
            local newSilent, newSilentOffset, newSilentChar = pickSilentTarget(cam, A)
            if isPartValid(newSilent) then
                silentState.target = newSilent
                silentState.targetChar = newSilentChar or (Module.resolveRigModel and Module.resolveRigModel(newSilent)) or newSilent:FindFirstAncestorOfClass("Model")
                silentState.aimLocalOffset = newSilentOffset
                silentState.active = true
                if prevSTgt ~= newSilent or prevSChar ~= silentState.targetChar then
                    tclear(silentState.fallbackParts)
                    local tc = silentState.targetChar
                    if tc then
                        for _, cname in ipairs({ "UpperTorso", "HumanoidRootPart", "Head", "Torso" }) do
                            local cp = findNamedPart(tc, cname)
                            if cp and cp ~= newSilent and isPartValid(cp) then
                                silentState.fallbackParts[#silentState.fallbackParts + 1] = cp
                                if #silentState.fallbackParts >= 2 then break end
                            end
                        end
                    end
                end
                if A.SilentPredict == true then
                    updatePredTrack(silentPredTrack, newSilent, partPos(newSilent), nowFrame, A, silentState.targetChar)
                else
                    resetPredTracker(silentPredTrack)
                end
                if A.SilentAutoFire and (not isPhysM1) and (not visState.autoHeldM1) and (nowFrame - lastSilentFire) >= effSilentRate then
                    local eqWep = findEquippedWeaponKey(myChar)
                    if fireAutoInput(eqWep, silentBurst, effSilentRate, nowFrame, cam) then
                        visState.lastFireInput = nowFrame
                        lastSilentFire = nowFrame
                        firedThisFrame = true
                    end
                elseif (not A.SilentAutoFire) and not (A.AutoFire and aimActive) and not (trigFired or (triggerEnabled and visState.autoHeldM1)) then
                    releaseAutoM1(cam)
                end
            else
                silentState.active = false
                silentState.target = nil
                silentState.targetChar = nil
                silentState.aimLocalOffset = nil
                if not (A.AutoFire and aimActive) and not (trigFired or (triggerEnabled and visState.autoHeldM1)) then releaseAutoM1(cam) end
                resetPredTracker(silentPredTrack)
            end
        else
            silentState.active = false
            silentState.target = nil
            silentState.targetChar = nil
            silentState.aimLocalOffset = nil
            if not (A.AutoFire and aimActive) and not (trigFired or (triggerEnabled and visState.autoHeldM1)) then releaseAutoM1(cam) end
            if wantPreview and silentEnabled and (A.SilentPredict == true) then
                local prevSil, _, prevSilChar = pickSilentTarget(cam, A)
                if isPartValid(prevSil) then updatePredTrack(silentPredTrack, prevSil, partPos(prevSil), nowFrame, A, prevSilChar)
                else resetPredTracker(silentPredTrack) end
            else
                resetPredTracker(silentPredTrack)
            end
        end

        if (not firedThisFrame) and rapidEnabled and (not blocked) then
            if A.SilentRapidAutoClick and isPhysM1 and (nowFrame - lastSilentFire) >= effSilentRate then
                local eqWep = findEquippedWeaponKey(myChar)
                if fireRapidPulse(eqWep, silentBurst, nil) then
                    lastSilentFire = nowFrame
                end
            elseif visState.pendingManualBurst and silentBurst > 1 then
                local eqWep = findEquippedWeaponKey(myChar)
                fireRapidPulse(eqWep, silentBurst - 1, nil)
            end
        end

        if not aimActive then
            aimTarget = nil
            pendingAimState = nil
            lastPause = 0
            lagUntil = 0
            overshootUntil = 0
            remX, remY = 0, 0
            setCursorLocked(false, A)
            ensureBound(false)
            local prevAim = (wantPreview and aimEnabled) and closestToFov(cam, A) or nil
            if isPartValid(prevAim) then
                updatePredTrack(aimPredTrack, prevAim, partPos(prevAim), nowFrame, A)
            else
                resetPredTracker(aimPredTrack)
            end
            local visTgt = isPartValid(prevAim) and prevAim or silentState.target
            drawVisuals(cam, A, visTgt, prevAim, silentState.target, isPartValid(silentState.target) and not isPartValid(prevAim))
            visState.pendingManualBurst = false
            return
        end

        ensureBound(true)
        local newTarget = closestToFov(cam, A)
        if not isPartValid(newTarget) then
            aimTarget = nil
            pendingAimState = nil
            lastPause = 0
            overshootUntil = 0
            remX, remY = 0, 0
            setCursorLocked(false, A)
            resetPredTracker(aimPredTrack)
            drawVisuals(cam, A, silentState.target, nil, silentState.target, isPartValid(silentState.target))
            visState.pendingManualBurst = false
            return
        end

        if newTarget ~= aimTarget then
            aimTarget = newTarget
            aimStartTime = nowFrame
            lastPause = 0
            remX, remY = 0, 0
            if (A.Overshoot or 0) > 0 then
                overshootUntil = nowFrame + 0.09
            end
        end

        updatePredTrack(aimPredTrack, newTarget, partPos(newTarget), nowFrame, A)

        setCursorLocked(true, A)
        drawVisuals(cam, A, aimTarget, aimTarget, silentState.target, false)
        visState.pendingManualBurst = false

        local now = nowFrame
        if (now - aimStartTime) * 1000 < (A.DelayMs or 0) then
            pendingAimState = nil
            return
        end

        local stepDt = min(dt or 0.016, 0.1)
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

        if lastPause == 0 and A.MicroPause > 0 and math.random() < A.MicroPause * 0.02 * clamp(stepDt * 60, 0.2, 2.5) then
            lastPause = now
        end
        if lastPause > 0 then
            if now - lastPause < randRange(0.03, 0.12) then
                pendingAimState = nil
                return
            end
            lastPause = 0
        end

        local st = { target = aimTarget, dt = stepDt }
        if bindActive then
            pendingAimState = st
        else
            performActuation(st)
        end

        local effAutoRate = rapidEnabled
            and max(0.006, (A.FireRate or 0.10) / clamp(A.SilentRapidMult or 3.0, 1.1, 15.0))
            or (A.FireRate or 0.10)
        if A.AutoFire and (not isPhysM1) and (not visState.autoHeldM1) and (now - lastFire) >= effAutoRate then
            local canShoot = false
            if isPartValid(aimTarget) then
                local rawTPos = partPos(aimTarget)
                local predTPos = computePredictedPos(aimTarget, camCF.Position, A, rawTPos, aimPredTrack)
                local center = getFovCenter(cam, A)
                local refDir = (A.AimMode == "Мышь (mousemoverel)" and UIS.MouseBehavior == Enum.MouseBehavior.Default)
                    and safeUnit(cam:ViewportPointToRay(center.X, center.Y).Direction, camCF.LookVector)
                    or camCF.LookVector
                local dir = safeUnit(predTPos - camCF.Position, refDir)
                local ang = math.acos(clamp(refDir:Dot(dir), -1, 1))
                if ang <= math.rad(2.5) then
                    canShoot = true
                else
                    local sp, on = cam:WorldToViewportPoint(predTPos)
                    if on and sp.Z > 0 and (v2(sp.X, sp.Y) - center).Magnitude <= 24 then
                        canShoot = true
                    end
                end
            end
            if canShoot then
                local eqWep = findEquippedWeaponKey(myChar)
                if fireAutoInput(eqWep, silentBurst, effAutoRate, now, cam) then
                    visState.lastFireInput = now
                    lastFire = now
                end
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
        silentState.spreadRays = false
        silentState.target = nil
        silentState.targetChar = nil
        silentState.aimLocalOffset = nil
        releaseAutoM1(nil)
        visState.m1Down = false
        visState.pendingManualBurst = false
        resetPredTracker(aimPredTrack)
        resetPredTracker(silentPredTrack)
        pendingAimState = nil
        lastPause = 0
        lagUntil = 0
        overshootUntil = 0
        errAngleVal, errUntil = 0, 0
        remX, remY = 0, 0
        toggleActive = false
        silentToggleActive = false
        ensureBound(false)
        setCursorLocked(false, cfg().Aimbot)
        for _, k in ipairs({ "fovOut", "fovMain", "fovGlow", "fovFill", "sFovOut", "sFovMain", "sFovGlow", "sFovFill",
            "tgtRingOut", "tgtRing", "tgtFill", "tgtLbl", "tracerOut", "tracerMain", "tracerDotOut", "tracerDot",
            "predLineOut", "predLine", "predDotOut", "predDot", "predRingOut", "predRing" }) do
            if visState[k] then safeDestroy(visState[k]); visState[k] = nil end
        end
        for _, segKey in ipairs({ "fovSegs", "sFovSegs" }) do
            for _, s in ipairs(visState[segKey]) do
                safeDestroy(s.o); safeDestroy(s.l)
            end
            table.clear(visState[segKey])
        end
        for _, arcKey in ipairs({ "fovArcs", "sFovArcs" }) do
            for _, s in ipairs(visState[arcKey]) do
                safeDestroy(s.g); safeDestroy(s.o); safeDestroy(s.l)
            end
            table.clear(visState[arcKey])
        end
        for _, crKey in ipairs({ "fovCross", "sFovCross" }) do
            for _, s in ipairs(visState[crKey]) do
                safeDestroy(s.o); safeDestroy(s.l)
            end
            table.clear(visState[crKey])
        end
        for _, o in ipairs(visState.tgtOut) do safeDestroy(o) end
        for _, o in ipairs(visState.tgtMain) do safeDestroy(o) end
        table.clear(visState.tgtOut); table.clear(visState.tgtMain)
        visState.lastTargetPart = nil
        if HUD and HUD.setAimLocked then HUD.setAimLocked(false, false) end
        ensureRecoilBound(false)
        restoreRapidTools()
        if isUnloaded or cleaned then
            Module._cpEvent = nil
            Module._cpObserver = nil
            restoreSilentHooks()
        end
    end

    local function toggleTriggerState()
        trigState.toggleActive = not trigState.toggleActive
    end

    return {
        update = update,
        toggleState = toggleState,
        toggleSilentState = toggleSilentState,
        toggleTriggerState = toggleTriggerState,
        cleanup = cleanup,
        ensureObserverHook = function()
            return ensureSilentHooks(false)
        end,
        resetWeaponMods = function()
            restoreRapidTools()
        end,
        onM1Input = function(inp, gp)
            if visState.syntheticClick then return end
            visState.m1InputObj = inp
            if (not gp) and not (Library and Library._window and Library._window._visible) then
                local now = clock()
                visState.lastFireInput = now
                visState.lastShotAt = now
                visState.pendingManualBurst = true
            end
        end,
        getTarget = function() return aimTarget or silentState.target end,
        getLastShotAt = function()
            return max(visState.lastShotAt or 0, visState.lastFireInput or 0, lastFire or 0, lastSilentFire or 0)
        end,
    }
end)()

