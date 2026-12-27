local Grind = (function()
    local HARD_BAD_PARENTS = {
        shop = true, dealership = true, showroom = true, display = true,
        preview = true, previews = true, template = true, templates = true,
        storage = true, ui = true, cutscene = true, cutscenes = true,
        viewmodels = true, lighting = true, replicatedstorage = true,
        serverstorage = true, starterpack = true, startergui = true,
        starterplayer = true, coregui = true,
    }
    local SOFT_BAD_PARENTS = {
        debris = true, ignore = true, rayignore = true, effects = true, lobby = true,
    }
    local ITEM_FOLDER_WORDS = {
        "drop", "loot", "item", "pickup", "coin", "gem", "orb", "collect",
        "reward", "gift", "egg", "crate", "chest", "candy", "star", "cash",
        "money", "resource", "ore", "fruit", "herb", "mushroom", "berry",
        "scrap", "ammo", "medkit", "potion", "relic", "shard", "crystal",
        "ticket", "token", "key", "artifact", "tool", "gear", "supply",
        "bag", "present", "pumpkin", "flower", "mineral", "wood", "log",
        "rock", "pearl", "shell", "apple", "clover", "gold", "silver",
        "diamond", "emerald", "ruby", "sapphire", "iron", "copper", "coal",
        "meat", "fish", "bread", "cheese", "pizza", "burger", "cola",
        "water", "milk", "drink", "food", "heal", "bandage", "med",
        "armor", "shield", "helmet", "sword", "gun", "knife", "weapon",
        "bullet", "battery", "fuel", "gas", "oil", "card", "keycard",
        "chip", "disk", "paper", "note", "book", "scroll", "bone",
        "skull", "feather", "seed", "plant", "wool", "pet", "box",
        "pack", "bundle", "trash", "junk", "metal", "steel", "wire",
        "bolt", "soul", "essence", "fragment", "core", "монет", "кристалл",
        "алмаз", "золот", "сундук", "ящик", "ключ", "аптечк", "еда",
        "патрон", "оружи", "лут", "вещ", "дроп", "предмет", "руда",
    }
    local SCENERY_WORDS = {
        rock = true, stone = true, tree = true, wood = true, log = true,
        wall = true, floor = true, ground = true, baseplate = true, road = true,
        bridge = true, roof = true, water = true, grass = true, leaves = true,
        foliage = true, terrain = true, pillar = true,
    }
    local NON_ITEM_WORDS = {
        "door", "gate", "elevator", "lift", "ladder", "trampoline", "bounce",
        "checkpoint", "finish", "obby", "teleporter", "warp", "conveyor",
        "bench", "chair", "table", "wall", "floor", "ground", "baseplate",
        "road", "bridge", "roof", "water",
    }
    local PICKUP_ATTRS = {
        "Pickup", "Collectible", "IsDrop", "Drop", "Loot", "Item", "ItemId",
        "ItemName", "Reward", "Currency", "Rarity", "Amount", "Worth",
    }
    local FARM_NODE_WORDS = {
        "ore", "rock", "stone", "tree", "wood", "log", "crystal", "chest",
        "crate", "barrel", "coin", "gem", "candy", "present", "pumpkin",
        "berry", "fruit", "crop", "wheat", "node", "breakable", "resource",
        "safe", "vault", "gift", "mineral", "mob", "enemy", "dummy", "target",
        "руда", "дерев", "кристалл", "сундук", "ящик", "монет", "босс",
    }
    local PAD_WORDS = {
        "collect", "collector", "cash", "money", "claim", "dropper", "giver",
        "checkpoint", "tycoon", "касса", "сбор", "чекпоинт",
    }
    local BAD_ITEM_WORDS = {
        "kill", "lava", "acid", "spike", "void", "trap", "laser", "damage",
        "hurt", "burn", "poison", "death", "dead", "portal", "teleport",
        "spawn", "conveyor", "hazard", "danger", "obstruct", "wall", "floor",
        "ground", "baseplate", "road", "bridge", "roof", "water",
    }
    local PICKUP_PROMPT_WORDS = {
        "pick", "take", "grab", "collect", "loot", "claim", "harvest",
        "gather", "equip", "open", "search", "interact", "use", "eat",
        "drink", "wear", "steal", "rob", "extract", "mine", "chop",
        "obtain", "get", "dig", "взять", "подобрать", "взаимодейств",
        "собрать", "забрать", "лут", "открыть", "обыскать", "использоват",
        "съест", "выпит",
    }
    local SKIP_OPEN_PROMPT_WORDS = {
        "hatch", "egg", "open", "claim", "collect", "harvest", "skip",
        "вылуп", "яйц", "открыт", "забрат", "собрат", "пропуст",
    }
    local FORBIDDEN_ACTION_WORDS = {
        "buy", "purchase", "robux", "r$", "shop", "store", "gamepass", "pass",
        "sell", "delete", "discard", "trash", "trade", "drive", "enter", "sit",
        "ride", "pilot", "reset", "leave", "quit", "logout", "product", "vip",
        "donate", "купить", "магазин", "продать", "удалить", "обмен", "сесть",
        "водить", "выйти", "сброс", "донат",
    }
    local TIMER_NAME_WORDS = {
        "hatchtime", "hatchtimer", "eggtimer", "opentime", "opendelay",
        "cooldown", "cooldowntime", "remaintime", "remainingtime", "waittime",
        "waitdelay", "hatchdelay", "spintime", "rolltime", "timeleft",
        "claimtime", "rewtime", "crafttime", "brewtime", "growtime",
        "respawntime", "unboxtime", "timer", "hatchcd", "eggcd",
    }
    local TIMER_BAD_WORDS = {
        "health", "hp", "maxhealth", "damage", "dmg", "walkspeed", "jumppower",
        "fov", "money", "cash", "coin", "gem", "price", "cost", "level", "lvl",
        "xp", "exp", "count", "amount", "volume", "size", "clocktime", "daytime",
        "timeofday", "lifetime", "gravity", "sensitivity",
    }
    local ANIM_SKIP_WORDS = {
        "hatch", "egg", "open", "spin", "roll", "unbox", "crate", "reward", "shake",
    }
    local GUI_CONTEXT_WORDS = {
        "egg", "hatch", "pet", "crate", "box", "chest", "unbox", "spin", "roll",
        "reward", "daily", "claim", "gift", "open", "timer", "cooldown", "craft",
        "яйц", "вылуп", "наград", "кейс", "сундук", "открыт",
    }
    local GUI_BTN_WORDS = {
        "skip", "claim", "collect", "continue", "done", "finish", "open", "ok",
        "redeem", "пропуст", "забрат", "собрат", "дальше", "готово", "открыт",
    }
    local REBIRTH_BTN_WORDS = {
        "rebirth", "ascend", "prestige", "reincarnate", "перерод",
    }

    local promptSet = setmetatable({}, { __mode = "k" })
    local clickSet = setmetatable({}, { __mode = "k" })
    local padSet = setmetatable({}, { __mode = "k" })
    local nodeSet = setmetatable({}, { __mode = "k" })
    local origHold = setmetatable({}, { __mode = "k" })
    local timerValSet = setmetatable({}, { __mode = "k" })
    local origTimerVals = setmetatable({}, { __mode = "k" })
    local timerAttrObjs = setmetatable({}, { __mode = "k" })
    local itemSet = setmetatable({}, { __mode = "k" })
    local folderDropSet = setmetatable({}, { __mode = "k" })
    local badItems = setmetatable({}, { __mode = "k" })
    local badNodes = setmetatable({}, { __mode = "k" })
    local remoteTried = setmetatable({}, { __mode = "k" })
    local btnCooldown = setmetatable({}, { __mode = "k" })
    local promptCooldown = setmetatable({}, { __mode = "k" })
    local clickCooldown = setmetatable({}, { __mode = "k" })
    local padCooldown = setmetatable({}, { __mode = "k" })
    local filterCache = {}
    local cands = {}
    local espDraws = {}
    local espLines = {}
    local customFilterList = {}
    local lookRayParams = RaycastParams.new()
    lookRayParams.FilterType = Enum.RaycastFilterType.Exclude
    lookRayParams.IgnoreWater = true
    local lookFilterCache, lookFilterTick = {}, 0
    local lookHighlight, lookTextDraw = nil, nil

    local seededPrompts, seededTimers, seededItems, seededClicks, seededFarm, seededPads = false, false, false, false, false, false
    local lastTimerTick, lastAnimTick, lastGuiTick, lastSkipPromptTick, lastAuraPromptTick = 0, 0, 0, 0, 0
    local lastClickAuraTick, lastPadTick, lastPickupTick, lastClickTick, lastFarmTick = 0, 0, 0, 0, 0
    local lastCustomScan, customScanKey, customScanning = 0, "", false
    local savedReturnCF, farmSpotCF, activeFarmNode = nil, nil, nil
    local returnPending, farmNodeStart, orbitAng = false, 0, 0
    local vuSvc, vimSvc = nil, nil

    local function hasAny(str, list)
        if not str or str == "" then return false end
        for i = 1, #list do
            if string.find(str, list[i], 1, true) then return true end
        end
        return false
    end

    local function hasPickupAttr(inst)
        if not inst then return false end
        for i = 1, #PICKUP_ATTRS do
            if inst:GetAttribute(PICKUP_ATTRS[i]) ~= nil then return true end
        end
        return false
    end

    local function hasBadAncestor(inst, allowSoft)
        local p = inst and inst.Parent
        for _ = 1, 5 do
            if not p or p == workspace then return false end
            local ln = string.lower(p.Name)
            if HARD_BAD_PARENTS[ln] then return true end
            if not allowSoft and SOFT_BAD_PARENTS[ln] then return true end
            p = p.Parent
        end
        return false
    end

    local function isPlayerDescendant(inst)
        for _, plr in ipairs(Players:GetPlayers()) do
            local ch = plr.Character
            if ch and (inst == ch or inst:IsDescendantOf(ch)) then return true end
        end
        return false
    end

    local function isTimerName(name)
        if type(name) ~= "string" or name == "" then return false end
        local ln = string.lower(name)
        if hasAny(ln, TIMER_BAD_WORDS) then return false end
        return hasAny(ln, TIMER_NAME_WORDS)
    end

    local function isItemFolderName(name)
        if type(name) ~= "string" or name == "" then return false end
        local ln = string.lower(name)
        if HARD_BAD_PARENTS[ln] or SOFT_BAD_PARENTS[ln] or ln == "workspace" or ln == "map" or ln == "world" then return false end
        return hasAny(ln, ITEM_FOLDER_WORDS)
    end

    local function isFarmFolderName(name)
        if type(name) ~= "string" or name == "" then return false end
        local ln = string.lower(name)
        if HARD_BAD_PARENTS[ln] or SOFT_BAD_PARENTS[ln] or ln == "workspace" or ln == "map" or ln == "world" then return false end
        return hasAny(ln, FARM_NODE_WORDS) or hasAny(ln, { "farm", "zone", "stage", "area", "spawn" })
    end

    local function getExecFn(name)
        local g = getgenv_()
        local fn = g and g[name]
        if type(fn) == "function" then return fn end
        return nil
    end

    local function getVIM()
        if vimSvc then return vimSvc end
        local ok, s = pcall(function() return game:GetService("VirtualInputManager") end)
        if ok and s then vimSvc = s end
        return vimSvc
    end

    local function getVU()
        if vuSvc then return vuSvc end
        local ok, s = pcall(function() return game:GetService("VirtualUser") end)
        if ok and s then vuSvc = s end
        return vuSvc
    end

    local function getFilter(key, raw)
        local rec = filterCache[key]
        if not rec then
            rec = { raw = nil, inc = {}, exc = {} }
            filterCache[key] = rec
        end
        if raw ~= rec.raw then
            rec.raw = raw
            tclear(rec.inc); tclear(rec.exc)
            for token in string.gmatch(string.lower(raw or ""), "[^,;]+") do
                local t = token:match("^%s*(.-)%s*$")
                if t and t ~= "" then
                    local first = t:sub(1, 1)
                    if (first == "-" or first == "!") and #t > 1 then
                        local ex = t:sub(2):match("^%s*(.-)%s*$")
                        if ex and ex ~= "" then rec.exc[#rec.exc + 1] = ex end
                    elseif first ~= "-" and first ~= "!" then
                        rec.inc[#rec.inc + 1] = t
                    end
                end
            end
        end
        return rec.inc, rec.exc
    end

    local function matchesFilter(str, inc, exc)
        if #inc > 0 then
            local ok = false
            for i = 1, #inc do
                if string.find(str, inc[i], 1, true) then ok = true break end
            end
            if not ok then return false end
        end
        for i = 1, #exc do
            if string.find(str, exc[i], 1, true) then return false end
        end
        return true
    end

    local function resolvePartOf(inst)
        if not (inst and inst.Parent) then return nil end
        if inst:IsA("BasePart") then return inst end
        if inst:IsA("Attachment") then
            local p = inst.Parent
            return (p and p:IsA("BasePart")) and p or nil
        end
        if inst:IsA("Model") then
            return inst.PrimaryPart or inst:FindFirstChild("HumanoidRootPart") or inst:FindFirstChild("Handle") or inst:FindFirstChildWhichIsA("BasePart", true)
        end
        return inst:FindFirstChildWhichIsA("BasePart", true)
    end

    local function resolveItemTarget(inst)
        if not inst or not inst.Parent then return nil, nil, nil end
        if inst:IsA("Tool") then
            local h = inst:FindFirstChild("Handle")
            if h and h:IsA("BasePart") then return inst, h, "Tool" end
            local bp = inst:FindFirstChildWhichIsA("BasePart", true)
            if bp then return inst, bp, "Tool" end
            return nil, nil, nil
        elseif inst:IsA("ProximityPrompt") then
            local bp = resolvePartOf(inst.Parent)
            if bp then return inst, bp, "Prompt" end
        elseif inst:IsA("ClickDetector") then
            local bp = resolvePartOf(inst.Parent)
            if bp then return inst, bp, "Click" end
        elseif inst:IsA("TouchTransmitter") then
            local p = inst.Parent
            if p and p:IsA("BasePart") then return inst, p, "Touch" end
        elseif inst:IsA("BasePart") then
            return inst, inst, "Part"
        elseif inst:IsA("Model") then
            local bp = resolvePartOf(inst)
            if bp then return inst, bp, "Model" end
        end
        return nil, nil, nil
    end

    local function isPickableCandidate(inst, inc, exc, toolsOnly, isFolderDrop)
        if not inst or not inst.Parent or not inst:IsDescendantOf(workspace) then return false end
        local cam = workspace.CurrentCamera
        if cam and (inst == cam or inst:IsDescendantOf(cam)) then return false end
        if isPlayerDescendant(inst) then return false end

        local isTool = inst:IsA("Tool")
        if toolsOnly and not isTool then return false end

        local nameLower = string.lower(inst.Name)
        local pNameLower = inst.Parent and string.lower(inst.Parent.Name) or ""
        local gpNameLower = (inst.Parent and inst.Parent.Parent and inst.Parent.Parent ~= workspace) and string.lower(inst.Parent.Parent.Name) or ""
        local hasUserFilter = (#inc > 0 or #exc > 0)

        if hasBadAncestor(inst, isTool or inst:IsA("ProximityPrompt") or inst:IsA("ClickDetector") or inst:IsA("TouchTransmitter") or (#inc > 0)) then
            return false
        end

        if isTool then
            if hasUserFilter and not matchesFilter(nameLower .. " " .. pNameLower, inc, exc) then return false end
            return true
        end

        if inst:IsA("ProximityPrompt") then
            if not inst.Enabled then return false end
            local txt = string.lower((inst.ActionText or "") .. " " .. (inst.ObjectText or "") .. " " .. pNameLower .. " " .. gpNameLower)
            if hasAny(txt, FORBIDDEN_ACTION_WORDS) then return false end
            if hasUserFilter then return matchesFilter(txt, inc, exc) end
            if hasAny(txt, PICKUP_PROMPT_WORDS) or hasAny(pNameLower .. " " .. gpNameLower, ITEM_FOLDER_WORDS) or hasPickupAttr(inst.Parent) then
                return true
            end
            if (inst.ActionText == "" and inst.ObjectText == "") and not hasAny(txt, NON_ITEM_WORDS) then
                return true
            end
            return false
        end

        if inst:IsA("ClickDetector") then
            local full = string.lower(inst.Name .. " " .. pNameLower .. " " .. gpNameLower)
            if hasAny(full, FORBIDDEN_ACTION_WORDS) or hasAny(full, BAD_ITEM_WORDS) then return false end
            if hasUserFilter then return matchesFilter(full, inc, exc) end
            if hasAny(full, ITEM_FOLDER_WORDS) or hasPickupAttr(inst.Parent) then return true end
            if not hasAny(full, NON_ITEM_WORDS) then
                local bp = resolvePartOf(inst.Parent)
                if bp and ((not bp.Anchored) or max(bp.Size.X, bp.Size.Y, bp.Size.Z) <= 8) then
                    return true
                end
            end
            return false
        end

        if inst:IsA("TouchTransmitter") then
            local bp = inst.Parent
            if not bp or not bp:IsA("BasePart") then return false end
            if bp:IsA("VehicleSeat") or bp:IsA("Seat") then return false end
            if bp:FindFirstAncestorOfClass("Tool") then return false end
            local sz = bp.Size
            if max(sz.X, sz.Y, sz.Z) > 22 and not hasUserFilter then return false end
            local full = string.lower(bp.Name .. " " .. (bp.Parent and bp.Parent.Name or ""))
            if hasAny(full, BAD_ITEM_WORDS) or hasAny(full, FORBIDDEN_ACTION_WORDS) then return false end
            if hasUserFilter then return matchesFilter(full, inc, exc) end
            if (not bp.Anchored) or hasPickupAttr(bp) or hasPickupAttr(bp.Parent) or hasAny(full, ITEM_FOLDER_WORDS) then
                return true
            end
            if not hasAny(full, NON_ITEM_WORDS) and max(sz.X, sz.Y, sz.Z) <= 10 and bp.Parent ~= workspace then
                return true
            end
            return false
        end

        if isFolderDrop and (inst:IsA("BasePart") or inst:IsA("Model")) then
            if inst:IsA("VehicleSeat") or inst:IsA("Seat") or inst:FindFirstChildOfClass("Humanoid") then return false end
            if inst:IsA("BasePart") and inst.Parent and inst.Parent:IsA("Model") and folderDropSet[inst.Parent] then
                return false
            end
            if inst:IsA("BasePart") and max(inst.Size.X, inst.Size.Y, inst.Size.Z) > 16 and not hasUserFilter then return false end
            local full = string.lower(inst.Name .. " " .. pNameLower)
            if hasAny(full, BAD_ITEM_WORDS) or hasAny(full, FORBIDDEN_ACTION_WORDS) then return false end
            if hasUserFilter then return matchesFilter(full, inc, exc) end
            local bp = resolvePartOf(inst)
            if bp and bp.Anchored and SCENERY_WORDS[nameLower] and not hasPickupAttr(inst) then
                return false
            end
            return true
        end

        if (inst:IsA("BasePart") or inst:IsA("Model")) and hasUserFilter then
            if inst:IsA("VehicleSeat") or inst:IsA("Seat") then return false end
            local full = string.lower(inst.Name .. " " .. pNameLower .. " " .. gpNameLower)
            if hasAny(full, BAD_ITEM_WORDS) then return false end
            return matchesFilter(full, inc, exc)
        end
        return false
    end

    local function trackDescendant(inst)
        if not inst or not inst.Parent then return end
        if inst:IsA("ProximityPrompt") then
            promptSet[inst] = true
            itemSet[inst] = true
        elseif inst:IsA("ClickDetector") then
            clickSet[inst] = true
            itemSet[inst] = true
        elseif inst:IsA("Tool") then
            itemSet[inst] = true
        elseif inst:IsA("TouchTransmitter") then
            itemSet[inst] = true
            local bp = inst.Parent
            if bp and bp:IsA("BasePart") then
                local full = string.lower(bp.Name .. " " .. (bp.Parent and bp.Parent.Name or ""))
                if hasAny(full, PAD_WORDS) and not hasAny(full, FORBIDDEN_ACTION_WORDS) then
                    padSet[bp] = true
                end
            end
        elseif inst:IsA("Model") or inst:IsA("BasePart") then
            local p = inst.Parent
            if p ~= workspace then
                local gp = p and p.Parent
                local validCont = p:IsA("Folder") or (p:IsA("Model") and gp == workspace and not p:FindFirstChildOfClass("Humanoid"))
                if validCont and (isItemFolderName(p.Name) or (gp and gp ~= workspace and isItemFolderName(gp.Name))) then
                    folderDropSet[inst] = true
                elseif hasPickupAttr(inst) then
                    folderDropSet[inst] = true
                elseif inst:IsA("Model") and not inst:FindFirstChildOfClass("Humanoid") then
                    local ln = string.lower(inst.Name)
                    if (not SCENERY_WORDS[ln]) and hasAny(ln, ITEM_FOLDER_WORDS) then
                        folderDropSet[inst] = true
                    end
                elseif inst:IsA("BasePart") and p and (p:IsA("Folder") or p == workspace) then
                    local ln = string.lower(inst.Name)
                    if ((not inst.Anchored) or not SCENERY_WORDS[ln]) and hasAny(ln, ITEM_FOLDER_WORDS) and max(inst.Size.X, inst.Size.Y, inst.Size.Z) <= 14 then
                        folderDropSet[inst] = true
                    end
                end
                if validCont and isFarmFolderName(p.Name) then
                    nodeSet[inst] = true
                end
            else
                local ln = string.lower(inst.Name)
                if hasPickupAttr(inst) or (hasAny(ln, ITEM_FOLDER_WORDS) and not (inst:IsA("BasePart") and inst.Anchored and SCENERY_WORDS[ln])) then
                    folderDropSet[inst] = true
                end
            end
        end
        if (inst:IsA("NumberValue") or inst:IsA("IntValue")) and isTimerName(inst.Name) then
            timerValSet[inst] = true
        end
        if seededTimers then
            local ok, attrs = pcall(inst.GetAttributes, inst)
            if ok and type(attrs) == "table" then
                for k, v in pairs(attrs) do
                    if type(v) == "number" and isTimerName(k) then
                        timerAttrObjs[inst] = true
                        break
                    end
                end
            end
        end
    end

    local function untrackDescendant(inst)
        if not inst then return end
        promptSet[inst] = nil
        clickSet[inst] = nil
        padSet[inst] = nil
        nodeSet[inst] = nil
        itemSet[inst] = nil
        folderDropSet[inst] = nil
        timerValSet[inst] = nil
        timerAttrObjs[inst] = nil
        if activeFarmNode == inst then activeFarmNode = nil end
    end

    local function ensurePool(needTimers, needItems, needPrompts, needClicks, needFarm, needPads)
        if not Conns.grindAdd then
            Conns.grindAdd = workspace.DescendantAdded:Connect(trackDescendant)
        end
        if not Conns.grindRem then
            Conns.grindRem = workspace.DescendantRemoving:Connect(untrackDescendant)
        end
        local needSeed = (needPrompts and not seededPrompts)
            or (needTimers and not seededTimers)
            or (needItems and not seededItems)
            or (needClicks and not seededClicks)
            or (needFarm and not seededFarm)
            or (needPads and not seededPads)
        if not needSeed then return end
        if needPrompts then seededPrompts = true end
        if needTimers then seededTimers = true end
        if needItems then seededItems = true end
        if needClicks then seededClicks = true end
        if needFarm then seededFarm = true end
        if needPads then seededPads = true end

        for _, inst in ipairs(workspace:GetDescendants()) do
            trackDescendant(inst)
        end
        if needItems or needFarm then
            pcall(function()
                local cs = game:GetService("CollectionService")
                if needItems then
                    for _, tag in ipairs({ "Drop", "Pickup", "Collectible", "Coin", "Gem", "Loot", "Item", "Orb", "Egg", "Chest", "Ore", "Tool", "Weapon", "Currency", "Money", "Cash", "Food", "Resource", "Star", "Candy", "Gift" }) do
                        for _, obj in ipairs(cs:GetTagged(tag)) do
                            if (obj:IsA("Model") or obj:IsA("BasePart") or obj:IsA("Tool")) and obj:IsDescendantOf(workspace) then
                                folderDropSet[obj] = true
                            end
                        end
                    end
                end
                if needFarm then
                    for _, tag in ipairs({ "Breakable", "Ore", "Chest", "Node", "Resource", "Tree", "Crystal", "Enemy", "Mob", "Crate", "Farm" }) do
                        for _, obj in ipairs(cs:GetTagged(tag)) do
                            if (obj:IsA("Model") or obj:IsA("BasePart")) and obj:IsDescendantOf(workspace) then
                                nodeSet[obj] = true
                            end
                        end
                    end
                end
            end)
        end
        if needTimers and LP then
            for _, inst in ipairs(LP:GetDescendants()) do
                if (inst:IsA("NumberValue") or inst:IsA("IntValue")) and isTimerName(inst.Name) then
                    timerValSet[inst] = true
                end
            end
            timerAttrObjs[LP] = true
        end
    end

    local function restorePrompts()
        for p, orig in pairs(origHold) do
            if p and p.Parent then
                pcall(function() p.HoldDuration = orig end)
            end
            origHold[p] = nil
        end
    end

    local function restoreTimers()
        for obj, orig in pairs(origTimerVals) do
            if obj and obj.Parent then
                pcall(function() obj.Value = orig end)
            end
            origTimerVals[obj] = nil
        end
    end

    local function firePromptSmart(p)
        if not (p and p.Parent and p.Enabled) then return false end
        local fpp = getExecFn("fireproximityprompt")
        if fpp then
            if pcall(fpp, p) then return true end
        end
        local vim = getVIM()
        if vim and p.KeyboardKeyCode and p.KeyboardKeyCode ~= Enum.KeyCode.Unknown and not UIS:GetFocusedTextBox() then
            local hold = clamp(tonumber(p.HoldDuration) or 0, 0, 0.25)
            pcall(vim.SendKeyEvent, vim, true, p.KeyboardKeyCode, false, game)
            task.delay(hold + 0.03, function()
                if not isUnloaded then
                    pcall(vim.SendKeyEvent, vim, false, p.KeyboardKeyCode, false, game)
                end
            end)
            return true
        end
        return false
    end

    local function triggerGuiButton(btn)
        local fireSig = getExecFn("firesignal")
        if fireSig then
            pcall(fireSig, btn.Activated)
            pcall(fireSig, btn.MouseButton1Click)
            return true
        end
        local getConns = getExecFn("getconnections")
        if getConns then
            local okA, ca = pcall(getConns, btn.Activated)
            if okA and type(ca) == "table" and #ca > 0 then
                for _, cn in ipairs(ca) do pcall(cn.Fire, cn) end
                return true
            end
            local okM, cm = pcall(getConns, btn.MouseButton1Click)
            if okM and type(cm) == "table" and #cm > 0 then
                for _, cn in ipairs(cm) do pcall(cn.Fire, cn) end
                return true
            end
        end
        local vim = getVIM()
        if vim and not (Window and Window._visible) then
            local pos, sz = btn.AbsolutePosition, btn.AbsoluteSize
            if sz.X > 4 and sz.Y > 4 then
                local cx, cy = pos.X + sz.X * 0.5, pos.Y + sz.Y * 0.5
                pcall(vim.SendMouseButtonEvent, vim, cx, cy, 0, true, game, 1)
                task.delay(0.03, function()
                    if not isUnloaded then pcall(vim.SendMouseButtonEvent, vim, cx, cy, 0, false, game, 1) end
                end)
                return true
            end
        end
        return false
    end

    local function skipTimersOnce()
        ensurePool(true, false, false, false, false, false)
        local changed = 0
        for valObj in pairs(timerValSet) do
            if not (valObj and valObj.Parent) then
                timerValSet[valObj] = nil
            else
                local v = valObj.Value
                if type(v) == "number" and v > 0 and v <= 86400 then
                    if origTimerVals[valObj] == nil then origTimerVals[valObj] = v end
                    if pcall(function() valObj.Value = 0 end) then changed += 1 end
                end
            end
        end
        for obj in pairs(timerAttrObjs) do
            if not (obj and obj.Parent) then
                timerAttrObjs[obj] = nil
            else
                local ok, attrs = pcall(obj.GetAttributes, obj)
                if ok and type(attrs) == "table" then
                    for k, v in pairs(attrs) do
                        if type(v) == "number" and v > 0 and v <= 86400 and isTimerName(k) then
                            pcall(obj.SetAttribute, obj, k, 0)
                            changed += 1
                        end
                    end
                end
            end
        end
        return changed
    end

    local function speedUpAnims()
        local myCh = LP and LP.Character
        if myCh then
            local hum = myCh:FindFirstChildOfClass("Humanoid")
            local an = hum and hum:FindFirstChildOfClass("Animator")
            if an then
                local ok, tracks = pcall(an.GetPlayingAnimationTracks, an)
                if ok and type(tracks) == "table" then
                    for _, tr in ipairs(tracks) do
                        local nm = string.lower(tr.Name or (tr.Animation and tr.Animation.Name) or "")
                        if hasAny(nm, ANIM_SKIP_WORDS) then
                            pcall(tr.AdjustSpeed, tr, 10)
                        end
                    end
                end
            end
        end
        local cam = workspace.CurrentCamera
        if cam then
            for _, d in ipairs(cam:GetDescendants()) do
                if d:IsA("Animator") then
                    local ok, tracks = pcall(d.GetPlayingAnimationTracks, d)
                    if ok and type(tracks) == "table" then
                        for _, tr in ipairs(tracks) do
                            pcall(tr.AdjustSpeed, tr, 10)
                        end
                    end
                elseif d:IsA("ParticleEmitter") then
                    pcall(function() d.TimeScale = 5 end)
                end
            end
        end
    end

    local function processGuiButtons(now, wantSkip, wantRebirth)
        if not LP or (not wantSkip and not wantRebirth) then return end
        local pg = LP:FindFirstChildOfClass("PlayerGui")
        if not pg then return end
        for _, obj in ipairs(pg:GetDescendants()) do
            if (obj:IsA("TextButton") or obj:IsA("ImageButton")) and obj.Visible then
                local lastC = btnCooldown[obj]
                if not (lastC and (now - lastC) < 1.1) then
                    local btnTxt = string.lower((obj:IsA("TextButton") and obj.Text or "") .. " " .. obj.Name)
                    if not hasAny(btnTxt, FORBIDDEN_ACTION_WORDS) then
                        local hitRebirth = wantRebirth and hasAny(btnTxt, REBIRTH_BTN_WORDS)
                        local hitSkip = wantSkip and hasAny(btnTxt, GUI_BTN_WORDS)
                        if hitRebirth or hitSkip then
                            local ctx = hitRebirth
                            if not ctx then
                                local p = obj.Parent
                                for _ = 1, 5 do
                                    if not p or p == pg then break end
                                    local pn = string.lower(p.Name)
                                    if hasAny(pn, FORBIDDEN_ACTION_WORDS) then ctx = false break end
                                    if hasAny(pn, GUI_CONTEXT_WORDS) then ctx = true end
                                    p = p.Parent
                                end
                            end
                            if ctx then
                                btnCooldown[obj] = now
                                triggerGuiButton(obj)
                            end
                        end
                    end
                end
            end
        end
    end

    local function bringPartToPlayer(part, hrp, rawInst)
        if not (part and part.Parent and hrp and hrp.Parent) then return false end
        local targetCF = hrp.CFrame
        if rawInst and rawInst:IsA("Model") and rawInst ~= part then
            local movedAny = false
            local baseCF = part.CFrame
            for _, p in ipairs(rawInst:GetDescendants()) do
                if p:IsA("BasePart") and not p.Anchored and not (p.AssemblyRootPart and p.AssemblyRootPart.Anchored) then
                    local okP = pcall(function()
                        p.AssemblyLinearVelocity = ZERO_VEC
                        p.AssemblyAngularVelocity = ZERO_VEC
                        p.CFrame = targetCF * baseCF:ToObjectSpace(p.CFrame)
                    end)
                    if okP then movedAny = true end
                end
            end
            if movedAny then return true end
        end
        if part.Anchored then return false end
        if part.AssemblyRootPart and part.AssemblyRootPart.Anchored then return false end
        local ok = pcall(function()
            part.AssemblyLinearVelocity = ZERO_VEC
            part.AssemblyAngularVelocity = ZERO_VEC
            part.CFrame = targetCF
        end)
        return ok
    end

    local function fireTouchPart(fti, hrp, part, myCh)
        if not (fti and hrp and hrp.Parent and part and part.Parent) then return false end
        local function pulse(toucher)
            if not (toucher and toucher.Parent) then return end
            pcall(fti, toucher, part, 0)
            task.delay(0.03, function()
                if not isUnloaded and toucher and toucher.Parent and part and part.Parent then
                    pcall(fti, toucher, part, 1)
                end
            end)
        end
        pulse(hrp)
        if myCh then
            local hand = myCh:FindFirstChild("RightHand") or myCh:FindFirstChild("Right Arm") or myCh:FindFirstChild("LowerTorso")
            if hand and hand:IsA("BasePart") and hand ~= hrp then pulse(hand) end
        end
        return true
    end

    local function interactItem(rawInst, part, kind, hrp, hum, allowBring)
        local fti = getExecFn("firetouchinterest")
        local fcd = getExecFn("fireclickdetector")
        local myCh = hrp and hrp.Parent
        local did = false

        if allowBring and part and (kind == "Tool" or kind == "Touch" or kind == "Part" or kind == "Model") then
            if bringPartToPlayer(part, hrp, rawInst) then did = true end
        end

        if kind == "Tool" then
            if fireTouchPart(fti, hrp, part, myCh) then did = true end
            if rawInst and rawInst.Parent and rawInst:IsDescendantOf(workspace) then
                if fti then
                    for _, d in ipairs(rawInst:GetDescendants()) do
                        if d:IsA("TouchTransmitter") and d.Parent and d.Parent:IsA("BasePart") and d.Parent ~= part then
                            if fireTouchPart(fti, hrp, d.Parent, myCh) then did = true end
                        end
                    end
                end
                local pp = rawInst:FindFirstChildWhichIsA("ProximityPrompt", true)
                if pp then
                    if pp.HoldDuration > 0 then
                        if origHold[pp] == nil then origHold[pp] = pp.HoldDuration end
                        pcall(function() pp.HoldDuration = 0 end)
                    end
                    if pp.RequiresLineOfSight then pcall(function() pp.RequiresLineOfSight = false end) end
                    if firePromptSmart(pp) then did = true end
                end
                local cd = rawInst:FindFirstChildWhichIsA("ClickDetector", true)
                if cd and fcd then pcall(fcd, cd); did = true end
            end
        elseif kind == "Touch" then
            if fireTouchPart(fti, hrp, part, myCh) then did = true end
        elseif kind == "Prompt" then
            if rawInst and rawInst.Parent and rawInst.Enabled then
                if rawInst.HoldDuration > 0 then
                    if origHold[rawInst] == nil then origHold[rawInst] = rawInst.HoldDuration end
                    pcall(function() rawInst.HoldDuration = 0 end)
                end
                if rawInst.RequiresLineOfSight then pcall(function() rawInst.RequiresLineOfSight = false end) end
                if firePromptSmart(rawInst) then did = true end
            end
        elseif kind == "Click" then
            if fcd and rawInst and rawInst.Parent then
                pcall(fcd, rawInst)
                did = true
            end
        else
            if fireTouchPart(fti, hrp, part, myCh) then did = true end
            local parent = (rawInst and rawInst.Parent and rawInst) or part
            if parent then
                for _, d in ipairs(parent:GetDescendants()) do
                    if fti and d:IsA("TouchTransmitter") and d.Parent and d.Parent:IsA("BasePart") and d.Parent ~= part then
                        if fireTouchPart(fti, hrp, d.Parent, myCh) then did = true end
                    elseif d:IsA("ProximityPrompt") and d.Enabled then
                        if d.HoldDuration > 0 then
                            if origHold[d] == nil then origHold[d] = d.HoldDuration end
                            pcall(function() d.HoldDuration = 0 end)
                        end
                        if d.RequiresLineOfSight then pcall(function() d.RequiresLineOfSight = false end) end
                        if firePromptSmart(d) then did = true end
                    elseif fcd and d:IsA("ClickDetector") then
                        pcall(fcd, d)
                        did = true
                    end
                end
            end
        end
        return did
    end

    local function scheduleCustomFilterScan(rawFilter, inc, exc)
        if customScanning then return end
        customScanning = true
        customScanKey = rawFilter
        local myInc, myExc = {}, {}
        for i = 1, #inc do myInc[i] = inc[i] end
        for i = 1, #exc do myExc[i] = exc[i] end
        task.spawn(function()
            local res = {}
            pcall(function()
                for i, inst in ipairs(workspace:GetDescendants()) do
                    if i % 3500 == 0 then
                        task.wait()
                        if isUnloaded then return end
                    end
                    if (inst:IsA("BasePart") or inst:IsA("Model") or inst:IsA("Tool") or inst:IsA("ProximityPrompt") or inst:IsA("ClickDetector")) then
                        if isPickableCandidate(inst, myInc, myExc, false, false) then
                            res[#res + 1] = inst
                        end
                    end
                end
            end)
            if not isUnloaded then
                tclear(customFilterList)
                for i = 1, min(#res, 400) do
                    customFilterList[i] = res[i]
                end
                lastCustomScan = clock()
            end
            customScanning = false
        end)
    end

    local function collectCandidates(hrp, G)
        ensurePool(false, true, false, false, false, false)
        local rawFilter = G.PickupFilter or ""
        local inc, exc = getFilter("pickup", rawFilter)
        local maxDist = G.PickupUnlimited and math.huge or clamp(tonumber(G.PickupRadius) or 350, 15, 25000)
        local toolsOnly = G.PickupToolsOnly == true
        local myPos = hrp.Position
        local now = clock()
        tclear(cands)
        local seenPart = {}

        local function push(inst, isFolderDrop)
            if not isPickableCandidate(inst, inc, exc, toolsOnly, isFolderDrop) then return end
            local badUntil = badItems[inst]
            if badUntil and now < badUntil then return end
            local raw, part, kind = resolveItemTarget(inst)
            if not (raw and part and part.Parent) or seenPart[part] then return end
            local d = (part.Position - myPos).Magnitude
            if d <= maxDist then
                seenPart[part] = true
                local label = (raw:IsA("ProximityPrompt") or raw:IsA("ClickDetector") or raw:IsA("TouchTransmitter")) and (raw.Parent and raw.Parent.Name or raw.Name) or raw.Name
                cands[#cands + 1] = { raw = raw, part = part, kind = kind, dist = d, label = label }
            end
        end

        for inst in pairs(itemSet) do
            if not (inst and inst.Parent and inst:IsDescendantOf(workspace)) then
                itemSet[inst] = nil
            else
                push(inst, false)
            end
        end
        for inst in pairs(folderDropSet) do
            if not (inst and inst.Parent and inst:IsDescendantOf(workspace)) then
                folderDropSet[inst] = nil
            else
                push(inst, true)
            end
        end
        if #inc > 0 and not toolsOnly then
            if rawFilter ~= customScanKey or (now - lastCustomScan) >= 1.1 then
                scheduleCustomFilterScan(rawFilter, inc, exc)
            end
            for i = 1, #customFilterList do
                local inst = customFilterList[i]
                if inst and inst.Parent and not seenPart[inst] then
                    push(inst, false)
                end
            end
            for _, ch in ipairs(workspace:GetChildren()) do
                if (ch:IsA("BasePart") or ch:IsA("Model")) and not seenPart[ch] then
                    push(ch, false)
                end
            end
        end

        table.sort(cands, function(a, b) return a.dist < b.dist end)
        return cands
    end

    local function resolveLookHit(hitInst, hrp, G)
        if not (hitInst and hitInst.Parent) then return nil end
        if hitInst == workspace.Terrain or hitInst.Name:sub(1, 7) == "Glupost" or isPlayerDescendant(hitInst) then
            return nil
        end
        local cam = workspace.CurrentCamera
        if cam and (hitInst == cam or hitInst:IsDescendantOf(cam)) then return nil end
        local inc, exc = getFilter("pickup", G.PickupFilter)
        local hasFilter = (#inc > 0 or #exc > 0)
        local toolsOnly = G.PickupToolsOnly == true
        local myPos = hrp.Position
        local maxDist = G.PickupUnlimited and math.huge or clamp(tonumber(G.PickupRadius) or 350, 15, 25000)

        local cur = hitInst
        for _ = 1, 5 do
            if not cur or cur == workspace then break end
            if cur:IsA("Tool") then
                if isPickableCandidate(cur, inc, exc, toolsOnly, false) then
                    local raw, part, kind = resolveItemTarget(cur)
                    if raw and part and (part.Position - myPos).Magnitude <= maxDist then
                        return { raw = raw, part = part, kind = kind, dist = (part.Position - myPos).Magnitude, label = cur.Name }
                    end
                end
                break
            end
            if itemSet[cur] or folderDropSet[cur] then
                if isPickableCandidate(cur, inc, exc, toolsOnly, folderDropSet[cur] == true) then
                    local raw, part, kind = resolveItemTarget(cur)
                    if raw and part and (part.Position - myPos).Magnitude <= maxDist then
                        local lbl = (raw:IsA("ProximityPrompt") or raw:IsA("ClickDetector") or raw:IsA("TouchTransmitter")) and (raw.Parent and raw.Parent.Name or raw.Name) or raw.Name
                        return { raw = raw, part = part, kind = kind, dist = (part.Position - myPos).Magnitude, label = lbl }
                    end
                end
            end
            local pp = cur:FindFirstChildOfClass("ProximityPrompt")
            if pp and isPickableCandidate(pp, inc, exc, toolsOnly, false) then
                local raw, part, kind = resolveItemTarget(pp)
                if raw and part and (part.Position - myPos).Magnitude <= maxDist then
                    return { raw = raw, part = part, kind = kind, dist = (part.Position - myPos).Magnitude, label = cur.Name }
                end
            end
            local cd = cur:FindFirstChildOfClass("ClickDetector")
            if cd and isPickableCandidate(cd, inc, exc, toolsOnly, false) then
                local raw, part, kind = resolveItemTarget(cd)
                if raw and part and (part.Position - myPos).Magnitude <= maxDist then
                    return { raw = raw, part = part, kind = kind, dist = (part.Position - myPos).Magnitude, label = cur.Name }
                end
            end
            local tt = cur:FindFirstChildOfClass("TouchTransmitter")
            if tt and isPickableCandidate(tt, inc, exc, toolsOnly, false) then
                local raw, part, kind = resolveItemTarget(tt)
                if raw and part and (part.Position - myPos).Magnitude <= maxDist then
                    return { raw = raw, part = part, kind = kind, dist = (part.Position - myPos).Magnitude, label = cur.Name }
                end
            end
            cur = cur.Parent
        end

        if G.PickupLookAny ~= false and not toolsOnly then
            if hasBadAncestor(hitInst, true) then return nil end
            local m = hitInst:FindFirstAncestorOfClass("Model")
            local cand = hitInst
            if m and m ~= workspace then
                local mLow = string.lower(m.Name)
                if not HARD_BAD_PARENTS[mLow] and not m:FindFirstChildOfClass("Humanoid") and not m:FindFirstChildWhichIsA("VehicleSeat", true) then
                    local okSz, ext = pcall(m.GetExtentsSize, m)
                    if okSz and ext and ext.Magnitude <= 50 then
                        cand = m
                    end
                end
            end
            if cand:IsA("Seat") or cand:IsA("VehicleSeat") then return nil end
            local bp = resolvePartOf(cand)
            if not (bp and bp.Parent) then return nil end
            local sz = bp.Size
            if max(sz.X, sz.Y, sz.Z) > 35 then return nil end
            local pName = cand.Parent and string.lower(cand.Parent.Name) or ""
            local full = string.lower(cand.Name .. " " .. pName)
            if hasAny(full, BAD_ITEM_WORDS) or hasAny(full, FORBIDDEN_ACTION_WORDS) then return nil end
            if hasFilter and not matchesFilter(full, inc, exc) then return nil end
            local d = (bp.Position - myPos).Magnitude
            if d > maxDist then return nil end
            local kind = cand:IsA("Model") and "Model" or "Part"
            local pp = cand:FindFirstChildWhichIsA("ProximityPrompt", true)
            if pp and pp.Enabled then
                local pTxt = string.lower((pp.ActionText or "") .. " " .. (pp.ObjectText or ""))
                if hasAny(pTxt, FORBIDDEN_ACTION_WORDS) then return nil end
                return { raw = pp, part = bp, kind = "Prompt", dist = d, label = cand.Name }
            end
            local cd = cand:FindFirstChildWhichIsA("ClickDetector", true)
            if cd then
                return { raw = cd, part = bp, kind = "Click", dist = d, label = cand.Name }
            end
            local tt = cand:FindFirstChildWhichIsA("TouchTransmitter", true)
            if tt then
                return { raw = tt, part = bp, kind = "Touch", dist = d, label = cand.Name }
            end
            if (not bp.Anchored) or (not SCENERY_WORDS[string.lower(cand.Name)]) then
                return { raw = cand, part = bp, kind = kind, dist = d, label = cand.Name }
            end
        end
        return nil
    end

    local function findLookTarget(hrp, G, list)
        local cam = workspace.CurrentCamera
        if not cam or not hrp then return nil end
        local vp = cam.ViewportSize
        local locked = (UIS.MouseBehavior == Enum.MouseBehavior.LockCenter)
        local mp = UIS:GetMouseLocation()
        if (not locked) and Window and Window._visible and GuiOcclude and GuiOcclude.rectHit and GuiOcclude.rectHit(mp.X, mp.Y, mp.X, mp.Y) then
            return nil
        end
        local aimX = locked and (vp.X * 0.5) or mp.X
        local aimY = locked and (vp.Y * 0.5) or mp.Y

        local now = clock()
        if now - lookFilterTick >= 0.35 then
            lookFilterTick = now
            tclear(lookFilterCache)
            lookFilterCache[1] = cam
            for _, plr in ipairs(Players:GetPlayers()) do
                if plr.Character then lookFilterCache[#lookFilterCache + 1] = plr.Character end
            end
            lookRayParams.FilterDescendantsInstances = lookFilterCache
        end

        local rayMax = G.PickupUnlimited and 14000 or clamp(tonumber(G.PickupRadius) or 350, 15, 14000)
        local ray = cam:ViewportPointToRay(aimX, aimY)
        local hit = workspace:Raycast(ray.Origin, ray.Direction * rayMax, lookRayParams)
        if hit and hit.Instance then
            local direct = resolveLookHit(hit.Instance, hrp, G)
            if direct and (not badItems[direct.raw] or now >= badItems[direct.raw]) then
                return direct
            end
        end

        local fovPx = clamp(tonumber(G.PickupLookFOV) or 110, 25, 450)
        local best, bestPx = nil, fovPx
        if list then
            for i = 1, #list do
                local it = list[i]
                if it.part and it.part.Parent then
                    local sp = cam:WorldToViewportPoint(it.part.Position)
                    if sp.Z > 0.1 then
                        local dx, dy = sp.X - aimX, sp.Y - aimY
                        local px = math.sqrt(dx * dx + dy * dy)
                        if px < bestPx then
                            bestPx = px
                            best = it
                        end
                    end
                end
            end
        end
        return best
    end

    local function hideLookVisuals()
        if lookHighlight then
            pcall(function()
                lookHighlight.Enabled = false
                lookHighlight.Adornee = nil
            end)
        end
        if lookTextDraw then lookTextDraw.Visible = false end
    end

    local function drawLookVisuals(target, G)
        if not (target and target.part and target.part.Parent) or G.PickupLookHighlight == false then
            hideLookVisuals()
            return
        end
        local cam = workspace.CurrentCamera
        if not cam then hideLookVisuals() return end
        local col = (typeof(G.PickupESPColor) == "Color3") and G.PickupESPColor or rgb(115, 255, 175)
        local adornee = target.raw
        if adornee and (adornee:IsA("ProximityPrompt") or adornee:IsA("ClickDetector") or adornee:IsA("TouchTransmitter")) then
            adornee = (adornee.Parent and (adornee.Parent:IsA("Model") or adornee.Parent:IsA("BasePart"))) and adornee.Parent or target.part
        end
        if not lookHighlight or not lookHighlight.Parent then
            local hl = Instance.new("Highlight")
            hl.Name = "GlupostGrindLookHL"
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.FillTransparency = 0.58
            hl.OutlineTransparency = 0
            hl.OutlineColor = WHITE
            local ok = pcall(function() hl.Parent = game:GetService("CoreGui") end)
            if not ok then pcall(function() hl.Parent = LP:FindFirstChildOfClass("PlayerGui") or workspace end) end
            lookHighlight = hl
        end
        lookHighlight.FillColor = col
        lookHighlight.Adornee = adornee or target.part
        lookHighlight.Enabled = true

        local sp = cam:WorldToViewportPoint(target.part.Position)
        if sp.Z > 0.1 then
            if not lookTextDraw then
                lookTextDraw = poolGet("Text")
                lookTextDraw.Center, lookTextDraw.OutlineColor = true, BLACK
                pcall(function() lookTextDraw.ZIndex = 9 end)
            end
            local e = cfg().ESP
            local sz = max(12, (e and e.TextSize) or 14)
            local fontId = (e and C.FONTS[e.FontName]) or 0
            local txt = string.format("[Взгляд] %s [%dм]", tostring(target.label or "Объект"), math.floor(target.dist + 0.5))
            GuiOcclude.setText(lookTextDraw, v2(math.floor(sp.X + 0.5), math.floor(sp.Y - sz - 10 + 0.5)), txt, sz, fontId, col, 1, true, true)
        elseif lookTextDraw then
            lookTextDraw.Visible = false
        end
    end

    local function hideLootESP()
        for i = 1, #espDraws do espDraws[i].Visible = false end
        for i = 1, #espLines do espLines[i].Visible = false end
    end

    local function drawLootESP(list, G)
        local cam = workspace.CurrentCamera
        if not cam then hideLootESP() return end
        local e = cfg().ESP
        local fontId = C.FONTS[e.FontName] or 0
        local txtSz = max(11, (e.TextSize or 13) - 1)
        local col = (typeof(G.PickupESPColor) == "Color3") and G.PickupESPColor or rgb(115, 255, 175)
        local vp = cam.ViewportSize
        local origin = v2(vp.X * 0.5, vp.Y - 12)
        local showTr = G.PickupShowESPTracer == true
        local drawn, lineDrawn = 0, 0
        for i = 1, min(#list, 15) do
            local it = list[i]
            if it.part and it.part.Parent then
                local sp = cam:WorldToViewportPoint(it.part.Position)
                if sp.Z > 0.1 then
                    drawn += 1
                    local t = espDraws[drawn]
                    if not t then
                        t = poolGet("Text")
                        t.Center, t.OutlineColor = true, BLACK
                        pcall(function() t.ZIndex = 6 end)
                        espDraws[drawn] = t
                    end
                    local px, py = math.floor(sp.X + 0.5), math.floor(sp.Y + 0.5)
                    local txt = string.format("[Лут] %s [%dм]", tostring(it.label or "Item"), math.floor(it.dist + 0.5))
                    GuiOcclude.setText(t, v2(px, py - txtSz), txt, txtSz, fontId, col, 1, e.TextOutline, true)
                    if showTr and lineDrawn < 5 then
                        lineDrawn += 1
                        local ln = espLines[lineDrawn]
                        if not ln then
                            ln = poolGet("Line")
                            pcall(function() ln.ZIndex = 5 end)
                            espLines[lineDrawn] = ln
                        end
                        GuiOcclude.setLine(ln, origin, v2(px, py), col, 1.2, 0.72)
                    end
                end
            end
        end
        for i = drawn + 1, #espDraws do espDraws[i].Visible = false end
        for i = lineDrawn + 1, #espLines do espLines[i].Visible = false end
    end

    local function runPromptAura(now, G, hrp, onlySkipWords)
        local auraMaxR = clamp(tonumber(G.PromptAuraRadius) or 20, 6, 120)
        local inc, exc = getFilter("aura", G.PromptAuraFilter)
        local hasFilter = (#inc > 0 or #exc > 0)
        local myPos = hrp.Position
        for p in pairs(promptSet) do
            if not (p and p.Parent) then
                promptSet[p] = nil
            elseif p.Enabled then
                local pName = p.Parent and string.lower(p.Parent.Name) or ""
                local txt = string.lower((p.ActionText or "") .. " " .. (p.ObjectText or "") .. " " .. pName)
                if not hasAny(txt, FORBIDDEN_ACTION_WORDS) then
                    local matchOk
                    if onlySkipWords then
                        matchOk = hasAny(txt, SKIP_OPEN_PROMPT_WORDS)
                    else
                        matchOk = (not hasFilter) or matchesFilter(txt, inc, exc)
                    end
                    if matchOk then
                        local bp = resolvePartOf(p.Parent)
                        local maxD = onlySkipWords and max(12, (p.MaxActivationDistance or 10) + 4) or auraMaxR
                        if bp and (bp.Position - myPos).Magnitude <= maxD then
                            if (not onlySkipWords) and G.PromptAuraHoldZero and p.HoldDuration > 0 then
                                if origHold[p] == nil then origHold[p] = p.HoldDuration end
                                pcall(function() p.HoldDuration = 0 end)
                            end
                            local lastP = promptCooldown[p]
                            if not (lastP and (now - lastP) < 0.50) then
                                promptCooldown[p] = now
                                firePromptSmart(p)
                            end
                        end
                    end
                end
            end
        end
    end

    local function runClickAura(now, G, hrp)
        local fcd = getExecFn("fireclickdetector")
        if not fcd then return end
        local maxR = clamp(tonumber(G.ClickAuraRadius) or 24, 6, 120)
        local inc, exc = getFilter("clickAura", G.ClickAuraFilter)
        local hasFilter = (#inc > 0 or #exc > 0)
        local myPos = hrp.Position
        for cd in pairs(clickSet) do
            if not (cd and cd.Parent) then
                clickSet[cd] = nil
            else
                local lastC = clickCooldown[cd]
                if not (lastC and (now - lastC) < 0.40) then
                    local pName = cd.Parent and string.lower(cd.Parent.Name) or ""
                    local gpName = (cd.Parent and cd.Parent.Parent and cd.Parent.Parent ~= workspace) and string.lower(cd.Parent.Parent.Name) or ""
                    local full = string.lower(cd.Name .. " " .. pName .. " " .. gpName)
                    if not hasAny(full, FORBIDDEN_ACTION_WORDS) and (not hasFilter or matchesFilter(full, inc, exc)) then
                        local bp = resolvePartOf(cd.Parent)
                        if bp and (bp.Position - myPos).Magnitude <= maxR then
                            clickCooldown[cd] = now
                            pcall(fcd, cd)
                        end
                    end
                end
            end
        end
    end

    local function runCollectorPads(now, hrp)
        local fti = getExecFn("firetouchinterest")
        if not fti then return end
        for bp in pairs(padSet) do
            if not (bp and bp.Parent and bp:IsDescendantOf(workspace)) then
                padSet[bp] = nil
            else
                local lastP = padCooldown[bp]
                if not (lastP and (now - lastP) < 0.85) then
                    local full = string.lower(bp.Name .. " " .. (bp.Parent and bp.Parent.Name or ""))
                    if not hasAny(full, FORBIDDEN_ACTION_WORDS) and not hasAny(full, BAD_ITEM_WORDS) then
                        padCooldown[bp] = now
                        fireTouchPart(fti, hrp, bp)
                    end
                end
            end
        end
    end

    local function resolveEquipTool(G, myCh, hum)
        local tool = myCh:FindFirstChildOfClass("Tool")
        if tool then return tool end
        if not (G.AutoClickEquip and LP and hum) then return nil end
        local bp = LP:FindFirstChildOfClass("Backpack")
        if not bp then return nil end
        local want = string.lower((G.AutoClickEquipName or ""):match("^%s*(.-)%s*$") or "")
        local pick = nil
        for _, ch in ipairs(bp:GetChildren()) do
            if ch:IsA("Tool") then
                if want == "" or string.find(string.lower(ch.Name), want, 1, true) then
                    pick = ch
                    break
                end
            end
        end
        if pick then
            pcall(hum.EquipTool, hum, pick)
            return pick
        end
        return nil
    end

    local function isUnsafeGuiUnderMouse(mp)
        if not LP then return false end
        local pg = LP:FindFirstChildOfClass("PlayerGui")
        if not (pg and pg.GetGuiObjectsAtPosition) then return false end
        local ok, objs = pcall(pg.GetGuiObjectsAtPosition, pg, mp.X, mp.Y)
        if not ok or type(objs) ~= "table" then return false end
        for _, g in ipairs(objs) do
            if g.Visible and (g:IsA("TextButton") or g:IsA("ImageButton")) then
                local txt = string.lower((g:IsA("TextButton") and g.Text or "") .. " " .. g.Name)
                if hasAny(txt, FORBIDDEN_ACTION_WORDS) then return true end
            end
        end
        return false
    end

    local function performAttackPulse(G, myCh, hum, forceToolOnly)
        local mode = G.AutoClickMode or "Универсальный (Tool + Клик)"
        local doTool = forceToolOnly or (mode ~= "Только левый клик (Экран)")
        local doScreenClick = (not forceToolOnly) and (mode ~= "Только инструмент (Без курсора)")
        if doTool then
            local tool = resolveEquipTool(G, myCh, hum)
            if tool then pcall(tool.Activate, tool) end
        end
        if not doScreenClick then return end
        if UIS:GetFocusedTextBox() then return end
        local mp = UIS:GetMouseLocation()
        if Window and Window._visible and GuiOcclude.rectHit(mp.X, mp.Y, mp.X, mp.Y) then return end
        if isUnsafeGuiUnderMouse(mp) then return end
        local vu = getVU()
        if vu then
            pcall(vu.CaptureController, vu)
            pcall(vu.ClickButton1, vu, v2(mp.X, mp.Y))
            return
        end
        local vim = getVIM()
        if vim then
            pcall(vim.SendMouseButtonEvent, vim, mp.X, mp.Y, 0, true, game, 1)
            pcall(vim.SendMouseButtonEvent, vim, mp.X, mp.Y, 0, false, game, 1)
        end
    end

    local function stepAutoClicker(now, G, myCh, hum)
        local cps = clamp(tonumber(G.AutoClickCPS) or 10, 1, 25)
        if (now - lastClickTick) < (1 / cps) then return end
        lastClickTick = now
        performAttackPulse(G, myCh, hum, false)
    end

    local function isFarmNodeValid(node, inc, exc, myPos, maxDist)
        if not (node and node.Parent and node:IsDescendantOf(workspace)) then return false, nil end
        if hasBadAncestor(node) or isPlayerDescendant(node) then return false, nil end
        if node:IsA("Seat") or node:IsA("VehicleSeat") then return false, nil end
        local hum = node:FindFirstChildOfClass("Humanoid")
        if hum and hum.Health <= 0 then return false, nil end
        local bp = resolvePartOf(node)
        if not (bp and bp.Parent) then return false, nil end
        if (bp.Position - myPos).Magnitude > maxDist then return false, nil end
        local pName = node.Parent and string.lower(node.Parent.Name) or ""
        local full = string.lower(node.Name .. " " .. pName)
        if hasAny(full, BAD_ITEM_WORDS) or hasAny(full, FORBIDDEN_ACTION_WORDS) then return false, nil end
        if #inc > 0 or #exc > 0 then
            if not matchesFilter(full, inc, exc) then return false, nil end
        else
            if not (nodeSet[node] or hasAny(full, FARM_NODE_WORDS)) then return false, nil end
        end
        return true, bp
    end

    local function pickNextFarmNode(now, inc, exc, myPos, maxDist)
        local best, bestPart, bestD = nil, nil, math.huge
        local function check(inst)
            local bn = badNodes[inst]
            if bn and now < bn then return end
            local ok, bp = isFarmNodeValid(inst, inc, exc, myPos, maxDist)
            if ok and bp then
                local d = (bp.Position - myPos).Magnitude
                if d < bestD then
                    bestD, best, bestPart = d, inst, bp
                end
            end
        end
        for inst in pairs(nodeSet) do
            if not (inst and inst.Parent and inst:IsDescendantOf(workspace)) then nodeSet[inst] = nil else check(inst) end
        end
        for inst in pairs(folderDropSet) do
            if not (inst and inst.Parent and inst:IsDescendantOf(workspace)) then folderDropSet[inst] = nil else check(inst) end
        end
        if #inc > 0 then
            for _, ch in ipairs(workspace:GetChildren()) do
                if (ch:IsA("Model") or ch:IsA("BasePart")) then check(ch) end
            end
        end
        return best, bestPart
    end

    local function stepAutoFarm(now, G, myCh, hum, hrp)
        local delay = clamp(tonumber(G.FarmDelay) or 0.25, 0.08, 1.5)
        if (now - lastFarmTick) < delay then return end
        lastFarmTick = now

        local inc, exc = getFilter("farm", G.FarmFilter)
        local maxDist = clamp(tonumber(G.FarmRadius) or 500, 20, 15000)
        local myPos = hrp.Position

        local okCur, curPart = isFarmNodeValid(activeFarmNode, inc, exc, myPos, maxDist)
        if (not okCur) or (now - farmNodeStart) > 9.0 then
            if activeFarmNode and okCur and (now - farmNodeStart) > 9.0 then
                badNodes[activeFarmNode] = now + 4.5
            end
            activeFarmNode, curPart = pickNextFarmNode(now, inc, exc, myPos, maxDist)
            farmNodeStart = now
        end

        if not (activeFarmNode and curPart) then
            if G.ReturnToFarmSpot and (not returnPending) and farmSpotCF and (hrp.Position - farmSpotCF.Position).Magnitude > 6 then
                hrp.AssemblyLinearVelocity = ZERO_VEC
                hrp.CFrame = farmSpotCF
            end
            return
        end

        local mode = G.FarmMode or "TP к цели (Фарм)"
        local hOff = clamp(tonumber(G.FarmHeightOffset) or 3.5, -4, 18)
        local targetPos = curPart.Position
        if mode == "TP к цели (Фарм)" then
            local goalPos = targetPos + v3(0, hOff, 0)
            hrp.AssemblyLinearVelocity = ZERO_VEC
            hrp.CFrame = ((goalPos - targetPos).Magnitude > 0.05) and CFrame.lookAt(goalPos, targetPos) or cfNew(goalPos)
        elseif mode == "Орбита вокруг цели" then
            orbitAng = (orbitAng + 0.55) % (math.pi * 2)
            local r = max(4, math.abs(hOff) + 2)
            local goalPos = targetPos + v3(math.cos(orbitAng) * r, max(1.5, hOff * 0.6), math.sin(orbitAng) * r)
            hrp.AssemblyLinearVelocity = ZERO_VEC
            hrp.CFrame = ((goalPos - targetPos).Magnitude > 0.05) and CFrame.lookAt(goalPos, targetPos) or cfNew(goalPos)
        end

        local pp = activeFarmNode:FindFirstChildWhichIsA("ProximityPrompt", true)
        if pp and pp.Enabled then
            if pp.HoldDuration > 0 then
                if origHold[pp] == nil then origHold[pp] = pp.HoldDuration end
                pcall(function() pp.HoldDuration = 0 end)
            end
            firePromptSmart(pp)
        end
        local cd = activeFarmNode:FindFirstChildWhichIsA("ClickDetector", true)
        local fcd = cd and getExecFn("fireclickdetector")
        if cd and fcd then pcall(fcd, cd) end

        if G.FarmAutoAttack then
            performAttackPulse(G, myCh, hum, G.AutoClickEnabled ~= true)
        end
    end

    local function pickupOnce(allowTP)
        local myCh = LP and LP.Character
        local hum = myCh and myCh:FindFirstChildOfClass("Humanoid")
        local hrp = myCh and getRootPart(myCh)
        if not (hrp and hum and hum.Health > 0) then return 0 end
        local G = cfg().Grind
        local list = collectCandidates(hrp, G)
        local scope = G.PickupScope or "Все подходящие (Радиус)"
        if scope == "На которые смотрю (Прицел / Курсор)" then
            local tgt = findLookTarget(hrp, G, list)
            if not tgt then return 0 end
            list = { tgt }
        elseif scope == "Сначала под прицелом, затем остальные" then
            local tgt = findLookTarget(hrp, G, list)
            if tgt then
                local reordered = { tgt }
                for i = 1, #list do
                    if list[i].part ~= tgt.part then reordered[#reordered + 1] = list[i] end
                end
                list = reordered
            end
        end
        local count = 0
        for i = 1, min(#list, 20) do
            local it = list[i]
            if it.raw and it.raw.Parent and it.part and it.part.Parent then
                if allowTP and it.dist > 10 then
                    hrp.AssemblyLinearVelocity = ZERO_VEC
                    hrp.CFrame = cfNew(it.part.Position + v3(0, clamp(it.part.Size.Y * 0.35 + 1.2, 1.5, 3.0), 0))
                end
                if interactItem(it.raw, it.part, it.kind, hrp, hum, G.PickupBring) then
                    count += 1
                end
            end
        end
        return count
    end

    local function pickupLookOnce()
        local myCh = LP and LP.Character
        local hum = myCh and myCh:FindFirstChildOfClass("Humanoid")
        local hrp = myCh and getRootPart(myCh)
        if not (hrp and hum and hum.Health > 0) then return false end
        local G = cfg().Grind
        local list = collectCandidates(hrp, G)
        local tgt = findLookTarget(hrp, G, list)
        if not (tgt and tgt.part and tgt.part.Parent) then return false end
        local prevCF = hrp.CFrame
        local didTP = false
        local canRemote = (tgt.kind == "Click") or (tgt.kind == "Prompt" and tgt.dist <= 16) or (G.PickupBring and not tgt.part.Anchored)
        if tgt.dist > 12 and not canRemote then
            didTP = true
            hrp.AssemblyLinearVelocity = ZERO_VEC
            hrp.CFrame = cfNew(tgt.part.Position + v3(0, clamp(tgt.part.Size.Y * 0.35 + 1.2, 1.5, 3.0), 0))
        end
        interactItem(tgt.raw, tgt.part, tgt.kind, hrp, hum, G.PickupBring)
        if didTP and G.ReturnAfterTP then
            task.delay(0.12, function()
                if not isUnloaded and hrp and hrp.Parent then
                    hrp.AssemblyLinearVelocity = ZERO_VEC
                    hrp.CFrame = (G.ReturnToFarmSpot and farmSpotCF) or prevCF
                end
            end)
        end
        return true
    end

    local function tpToNearest()
        local myCh = LP and LP.Character
        local hum = myCh and myCh:FindFirstChildOfClass("Humanoid")
        local hrp = myCh and getRootPart(myCh)
        if not (hrp and hum and hum.Health > 0) then return false end
        local G = cfg().Grind
        local list = collectCandidates(hrp, G)
        local scope = G.PickupScope or "Все подходящие (Радиус)"
        local it = (scope ~= "Все подходящие (Радиус)") and findLookTarget(hrp, G, list) or nil
        if not it and scope ~= "На которые смотрю (Прицел / Курсор)" then
            it = list[1]
        end
        if not (it and it.part and it.part.Parent) then return false end
        hrp.AssemblyLinearVelocity = ZERO_VEC
        hrp.CFrame = cfNew(it.part.Position + v3(0, clamp(it.part.Size.Y * 0.35 + 1.2, 1.5, 3.0), 0))
        interactItem(it.raw, it.part, it.kind, hrp, hum, G.PickupBring)
        return true
    end

    local function setFarmSpot()
        local myCh = LP and LP.Character
        local hrp = myCh and getRootPart(myCh)
        if not hrp then return false end
        farmSpotCF = hrp.CFrame
        return true
    end

    local function tpFarmSpot()
        if not farmSpotCF then return false end
        local myCh = LP and LP.Character
        local hrp = myCh and getRootPart(myCh)
        if not hrp then return false end
        hrp.AssemblyLinearVelocity = ZERO_VEC
        hrp.CFrame = farmSpotCF
        return true
    end

    local function update()
        local G = cfg().Grind
        if not G then return end
        local tsOn = G.TimeSkipEnabled == true
        local pkOn = G.AutoPickupEnabled == true
        local espOn = G.PickupShowESP == true
        local auraOn = G.PromptAuraEnabled == true
        local clickAuraOn = G.ClickAuraEnabled == true
        local clickOn = G.AutoClickEnabled == true
        local rebOn = G.AutoRebirth == true
        local padsOn = G.AutoCollectorPads == true
        local farmOn = G.AutoFarmEnabled == true
        local scope = G.PickupScope or "Все подходящие (Радиус)"
        local lookBind = Options and Options.KeyLookPickup and Options.KeyLookPickup.Value
        local wantLookPreview = (scope ~= "Все подходящие (Радиус)") or (type(lookBind) == "string" and lookBind ~= "" and lookBind ~= "None")

        if not tsOn then
            if not (auraOn and G.PromptAuraHoldZero) and next(origHold) ~= nil then restorePrompts() end
            if next(origTimerVals) ~= nil then restoreTimers() end
        end
        if not pkOn and returnPending then
            returnPending = false
            savedReturnCF = nil
        end
        if not espOn and (#espDraws > 0 or #espLines > 0) then
            hideLootESP()
        end
        if not (pkOn or espOn or wantLookPreview) then
            hideLookVisuals()
        end
        if not farmOn then activeFarmNode = nil end
        if not (tsOn or pkOn or espOn or wantLookPreview or auraOn or clickAuraOn or clickOn or rebOn or padsOn or farmOn) then return end

        local now = clock()
        ensurePool(
            tsOn and G.SkipClientTimers,
            pkOn or espOn or wantLookPreview,
            (tsOn and (G.InstantPrompts or G.AutoOpenPrompts)) or auraOn,
            clickAuraOn,
            farmOn,
            padsOn
        )

        local myCh = LP and LP.Character
        local hum = myCh and myCh:FindFirstChildOfClass("Humanoid")
        local hrp = myCh and getRootPart(myCh)

        if tsOn then
            if G.InstantPrompts then
                for p in pairs(promptSet) do
                    if not (p and p.Parent) then
                        promptSet[p] = nil
                    elseif p.HoldDuration > 0 then
                        if origHold[p] == nil then origHold[p] = p.HoldDuration end
                        pcall(function() p.HoldDuration = 0 end)
                    end
                end
            elseif not (auraOn and G.PromptAuraHoldZero) and next(origHold) ~= nil then
                restorePrompts()
            end
            if G.SkipClientTimers and (now - lastTimerTick) >= 1.1 then
                lastTimerTick = now
                skipTimersOnce()
            end
            if G.SkipAnimations and (now - lastAnimTick) >= 0.25 then
                lastAnimTick = now
                speedUpAnims()
            end
            if G.AutoOpenPrompts and hrp and (now - lastSkipPromptTick) >= 0.35 then
                lastSkipPromptTick = now
                runPromptAura(now, G, hrp, true)
            end
        end

        if auraOn and hrp and (now - lastAuraPromptTick) >= 0.26 then
            lastAuraPromptTick = now
            runPromptAura(now, G, hrp, false)
        end

        if clickAuraOn and hrp and (now - lastClickAuraTick) >= 0.28 then
            lastClickAuraTick = now
            runClickAura(now, G, hrp)
        end

        if padsOn and hrp and (now - lastPadTick) >= 0.75 then
            lastPadTick = now
            runCollectorPads(now, hrp)
        end

        if ((tsOn and G.AutoClickSkip) or rebOn) and (now - lastGuiTick) >= 0.45 then
            lastGuiTick = now
            processGuiButtons(now, tsOn and G.AutoClickSkip, rebOn)
        end

        if clickOn and myCh and hum and hum.Health > 0 then
            stepAutoClicker(now, G, myCh, hum)
        end

        if farmOn and myCh and hum and hum.Health > 0 and hrp then
            stepAutoFarm(now, G, myCh, hum, hrp)
        end

        if (pkOn or espOn or wantLookPreview) and hrp and hum and hum.Health > 0 then
            local list = collectCandidates(hrp, G)
            local lookTarget = (wantLookPreview or pkOn) and findLookTarget(hrp, G, list) or nil
            if wantLookPreview and G.PickupLookHighlight ~= false then
                drawLookVisuals(lookTarget, G)
            else
                hideLookVisuals()
            end
            if espOn then
                drawLootESP(list, G)
            end
            if not pkOn then return end
            local delay = clamp(tonumber(G.PickupTPDelay) or 0.16, 0.06, 1.0)
            if (now - lastPickupTick) < delay then return end
            lastPickupTick = now

            local effList = list
            if scope == "На которые смотрю (Прицел / Курсор)" then
                effList = lookTarget and { lookTarget } or {}
            elseif scope == "Сначала под прицелом, затем остальные" and lookTarget then
                effList = { lookTarget }
                for i = 1, #list do
                    if list[i].part ~= lookTarget.part then
                        effList[#effList + 1] = list[i]
                    end
                end
            end

            local it = effList[1]
            if not it then
                if returnPending and G.ReturnAfterTP and savedReturnCF then
                    hrp.AssemblyLinearVelocity = ZERO_VEC
                    hrp.CFrame = (G.ReturnToFarmSpot and farmSpotCF) or savedReturnCF
                end
                returnPending = false
                savedReturnCF = nil
                return
            end

            local function batchNear(pos)
                for i = 1, min(#effList, 12) do
                    local near = effList[i]
                    if near ~= it and near.part and near.part.Parent and (near.part.Position - pos).Magnitude <= 18 then
                        interactItem(near.raw, near.part, near.kind, hrp, hum, G.PickupBring)
                    end
                end
            end

            local mode = G.PickupMode or "Гибрид (Сначала без TP, потом TP)"
            if mode == "Авто (Touch / Prompt / Click)" then
                for i = 1, min(#effList, 12) do
                    local c = effList[i]
                    interactItem(c.raw, c.part, c.kind, hrp, hum, G.PickupBring)
                    badItems[c.raw] = now + 0.25
                end
            elseif mode == "Притягивание (Bring к себе)" then
                for i = 1, min(#effList, 16) do
                    local c = effList[i]
                    interactItem(c.raw, c.part, c.kind, hrp, hum, true)
                    local tries = (remoteTried[c.raw] or 0) + 1
                    remoteTried[c.raw] = tries
                    if tries >= 6 then
                        badItems[c.raw] = now + 2.5
                        remoteTried[c.raw] = 0
                    end
                end
            elseif mode == "TP к вещи и подбор" then
                if not savedReturnCF then
                    savedReturnCF = hrp.CFrame
                    returnPending = true
                end
                local tPos = it.part.Position
                hrp.AssemblyLinearVelocity = ZERO_VEC
                hrp.CFrame = cfNew(tPos + v3(0, clamp(it.part.Size.Y * 0.35 + 1.2, 1.5, 3.0), 0))
                interactItem(it.raw, it.part, it.kind, hrp, hum, G.PickupBring)
                batchNear(tPos)
                local tries = (remoteTried[it.raw] or 0) + 1
                remoteTried[it.raw] = tries
                if tries >= 5 then
                    badItems[it.raw] = now + 5.0
                    remoteTried[it.raw] = 0
                end
            else
                local rt = remoteTried[it.raw] or 0
                local canTryRemote = (it.dist <= 16) or (it.kind == "Click") or (it.kind == "Prompt") or (G.PickupBring and not it.part.Anchored)
                if rt < 2 and canTryRemote then
                    interactItem(it.raw, it.part, it.kind, hrp, hum, G.PickupBring)
                    remoteTried[it.raw] = rt + 1
                else
                    if not savedReturnCF then
                        savedReturnCF = hrp.CFrame
                        returnPending = true
                    end
                    local tPos = it.part.Position
                    hrp.AssemblyLinearVelocity = ZERO_VEC
                    hrp.CFrame = cfNew(tPos + v3(0, clamp(it.part.Size.Y * 0.35 + 1.2, 1.5, 3.0), 0))
                    interactItem(it.raw, it.part, it.kind, hrp, hum, G.PickupBring)
                    batchNear(tPos)
                    local nextRt = (rt < 2) and 2 or (rt + 1)
                    remoteTried[it.raw] = nextRt
                    if nextRt >= 6 then
                        badItems[it.raw] = now + 5.0
                        remoteTried[it.raw] = 0
                    end
                end
            end
        end
    end

    local function forceRescan()
        seededPrompts, seededTimers, seededItems, seededClicks, seededFarm, seededPads = false, false, false, false, false, false
        lastCustomScan = 0
        tclear(badItems)
        tclear(remoteTried)
        ensurePool(true, true, true, true, true, true)
    end

    local function destroy()
        restorePrompts()
        restoreTimers()
        hideLookVisuals()
        if lookHighlight then safeDestroy(lookHighlight); lookHighlight = nil end
        if lookTextDraw then poolPut("Text", lookTextDraw); lookTextDraw = nil end
        for i = 1, #espDraws do poolPut("Text", espDraws[i]) end
        for i = 1, #espLines do poolPut("Line", espLines[i]) end
        tclear(espDraws)
        tclear(espLines)
        tclear(customFilterList)
        if Conns.grindAdd then safeDestroy(Conns.grindAdd); Conns.grindAdd = nil end
        if Conns.grindRem then safeDestroy(Conns.grindRem); Conns.grindRem = nil end
        tclear(cands)
        seededPrompts, seededTimers, seededItems, seededClicks, seededFarm, seededPads = false, false, false, false, false, false
        savedReturnCF, farmSpotCF, activeFarmNode, returnPending = nil, nil, nil, false
    end

    return {
        update = update,
        skipTimersOnce = skipTimersOnce,
        pickupOnce = pickupOnce,
        pickupLookOnce = pickupLookOnce,
        tpToNearest = tpToNearest,
        setFarmSpot = setFarmSpot,
        tpFarmSpot = tpFarmSpot,
        clearFarmSpot = function() farmSpotCF = nil end,
        forceRescan = forceRescan,
        destroy = destroy,
    }
end)()

