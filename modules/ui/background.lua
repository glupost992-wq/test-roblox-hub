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
        "https://media.tenor.com/amjG0T26598AAAAM/eris-mushoku-tensei.gif",
        "https://media.tenor.com/nx0-0_QhHgIAAAAM/mushoku-tensei-eris.gif",
        "https://media.tenor.com/VG7sXqxrbV0AAAAM/eris-mushoku-tensei.gif",
        "https://media.tenor.com/IK8Jp7jaMnMAAAAM/eris-greyrat.gif",
        "https://media.tenor.com/syoFqolv230AAAAM/eris-eris-boreas-greyrat.gif",
        "https://media.tenor.com/t02NweN43-0AAAAM/eris-boreas-greyrat-mushoku-tensei.gif",
        "https://media.tenor.com/kgCoKiHDrD8AAAAM/eris-greyrat-mushoku-tensei.gif",
        "https://media.tenor.com/MecCyD9sGGsAAAAM/eris-boreas-greyrat-mushoku-tensei.gif",
        "https://media.tenor.com/SOlubuFJa74AAAAM/eris-greyrat-mushoku-tensei.gif",
        "https://media.tenor.com/5bG-KKkKfv8AAAAM/eris-mushoku-tensei.gif",
    }
    local CHIBI_STATIC_FALLBACKS = {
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
    local chibiLastSourceKey = nil
    local chibiReqGen = 0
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

    local function chibiModeTag()
        local cm = cfg().UI and cfg().UI.ChibiClearMode
        if cm == "Всегда очищать" then return "clr" end
        if cm == "По стандарту GIF" then return "std" end
        return "auto"
    end

    local function diskKeyFor(key)
        if type(key) == "string" and key:match("^eris:chibi") then
            local idx = tonumber(key:match("^eris:chibi:(%d+)$"))
            local resolvedUrl = idx and (chibiUrls[idx] or CHIBI_PRESETS[idx])
            if resolvedUrl then
                return "chibi_v5:" .. resolvedUrl
            end
            return "chibi_v5:" .. key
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

    local function chibiFrameHash(key)
        return "v5_" .. chibiModeTag() .. "_" .. hashUrl(diskKeyFor(key))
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
                local rowStr
                if rowLen <= 128 then
                    rowStr = schar(table.unpack(rowBuf, 1, rowLen))
                else
                    local rParts = {}
                    for rs = 1, rowLen, 128 do
                        tinsert(rParts, schar(table.unpack(rowBuf, rs, math.min(rowLen, rs + 127))))
                    end
                    rowStr = table.concat(rParts)
                end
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

        decodeGifToFramesAsync = function(cacheKey, gifBytes, fallbackAsset)
            if not b32 or type(gifBytes) ~= "string" or #gifBytes < 14 or ssub(gifBytes, 1, 3) ~= "GIF" then return false end
            if chibiFrameCache[cacheKey] then return true end
            if gifDecoding[cacheKey] then return true end
            local assetFn = getCustomAssetFn()
            if type(assetFn) ~= "function" or type(writefile) ~= "function" then return false end
            local frameDir = ensureFrameDir(chibiFrameHash(cacheKey))
            if not frameDir then return false end

            gifDecoding[cacheKey] = true
            task.spawn(function()
                local decodedOk = false
                local okRun = pcall(function()
                    local len = #gifBytes
                    local function u16(p)
                        local a, b = sbyte(gifBytes, p, p + 1)
                        return (a or 0) + (b or 0) * 256
                    end

                    if isfile and delfile then
                        pcall(function()
                            if isfile(frameDir .. "/meta.txt") then delfile(frameDir .. "/meta.txt") end
                            for fi = 1, 80 do
                                local oldF = frameDir .. string.format("/f_%03d.png", fi)
                                if isfile(oldF) then delfile(oldF) end
                            end
                        end)
                    end

                    local lsdW, lsdH = u16(7), u16(9)
                    if lsdW < 1 or lsdH < 1 or lsdW > 1200 or lsdH > 1200 then return end
                    local packed = sbyte(gifBytes, 11) or 0
                    local bgIdx = sbyte(gifBytes, 12) or 0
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
                    local scale = (maxDim > 230) and math.ceil(maxDim / 230) or 1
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
                    local canvasHasTrans = false

                    while pos <= len and frameCount < 64 do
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
                                if frameCount == 1 then
                                    for pi = 1, nPix do
                                        if canA[pi] == 0 then
                                            canvasHasTrans = true
                                            break
                                        end
                                    end
                                end
                                local pngBytes = buildPngRGBA(outW, outH, scale, lsdW, canR, canG, canB, canA)
                                local fPath = frameDir .. string.format("/f_%03d.png", frameCount)
                                local okW = pcall(writefile, fPath, pngBytes)
                                local okA, fAsset = false, nil
                                if okW then okA, fAsset = pcall(assetFn, fPath) end
                                if okA and type(fAsset) == "string" and fAsset ~= "" then
                                    local dSec = (delayCs and delayCs >= 2) and (delayCs / 100) or 0.06
                                    tinsert(frames, fAsset)
                                    tinsert(delays, dSec)
                                    tinsert(delayStrs, string.format("%.3f", dSec))
                                else
                                    break
                                end

                                local clearMode = (cfg().UI and cfg().UI.ChibiClearMode) or "Авто"
                                local doClear = false
                                if clearMode == "Всегда очищать" then
                                    doClear = true
                                elseif clearMode == "По стандарту GIF" then
                                    doClear = (disposal == 2)
                                else
                                    if disposal == 2 or (disposal == 0 and canvasHasTrans) then
                                        doClear = true
                                    elseif disposal == 1 and canvasHasTrans and hasTrans and ix == 0 and iy == 0 and iw == lsdW and ih == lsdH then
                                        local frameAlpha = 0
                                        local maxY = math.min(lsdH - 1, iy + ih - 1)
                                        local maxX = math.min(lsdW - 1, ix + iw - 1)
                                        for cy = iy, maxY do
                                            local rowOff = cy * lsdW
                                            for cx = ix, maxX do
                                                if (canA[rowOff + cx + 1] or 0) > 0 then frameAlpha += 1 end
                                            end
                                        end
                                        local ratio = frameAlpha / math.max(1, iw * ih)
                                        if ratio >= 0.08 and ratio <= 0.92 then
                                            doClear = true
                                        end
                                    end
                                end
                                if doClear then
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
                        decodedOk = true
                        pcall(writefile, frameDir .. "/meta.txt", table.concat(delayStrs, ","))
                        chibiFrameCache[cacheKey] = { frames = frames, delays = delays }
                        local cur = cfg().UI
                        if cur.ChibiEris ~= false and UiBg.normalizeChibiId(cur.ChibiId) == cacheKey then
                            pcall(UiBg.applyChibi)
                        end
                    elseif #frames == 1 and not fallbackAsset then
                        decodedOk = true
                        urlAssetCache[cacheKey] = frames[1]
                        local cur = cfg().UI
                        if cur.ChibiEris ~= false and UiBg.normalizeChibiId(cur.ChibiId) == cacheKey then
                            pcall(UiBg.applyChibi)
                        end
                    end
                end)
                gifDecoding[cacheKey] = nil
                if not (okRun and decodedOk) then
                    if fallbackAsset and type(fallbackAsset) == "string" and fallbackAsset ~= "" then
                        urlAssetCache[cacheKey] = fallbackAsset
                    end
                    local cur = cfg().UI
                    if cur.ChibiEris ~= false and UiBg.normalizeChibiId(cur.ChibiId) == cacheKey then
                        pcall(UiBg.applyChibi)
                    elseif Window and Window.SetChibiLoading then
                        Window:SetChibiLoading(false)
                    end
                end
            end)
            return true
        end
    end

    local function findCachedChibiAsset(key)
        if chibiFrameCache[key] then return chibiFrameCache[key] end
        local assetFn = getCustomAssetFn()
        if type(assetFn) == "function" and type(isfile) == "function" and type(readfile) == "function" then
            local h = hashUrl(diskKeyFor(key))
            local frameDir = CHIBI_FRAMES_DIR .. "/" .. chibiFrameHash(key)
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
                    if decodeGifToFramesAsync(key, gifRaw, findCachedAsset(key)) then
                        return nil
                    end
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

        local added = 0
        for _, searchUrl in ipairs({
            "https://tenor.com/search/eris-greyrat-gifs",
            "https://tenor.com/search/eris-mushoku-tensei-gifs",
        }) do
            local html = fetchUrlBytes(searchUrl, { ["Accept"] = "text/html" })
            if html then
                for gifU in html:gmatch("https://media%.tenor%.com/[%w%-%_]+/[^\"'<>%s]+%.gif") do
                    local lowU = string.lower(gifU)
                    if not seen[gifU] and lowU:find("eris", 1, true) and not lowU:find("epstein", 1, true) then
                        seen[gifU] = true
                        tinsert(chibiUrls, gifU)
                        added += 1
                        if added >= 10 then break end
                    end
                end
            end
            if added >= 10 then break end
        end

        if added == 0 then
            local raw = fetchUrlBytes("https://safebooru.org/index.php?page=dapi&s=post&q=index&tags=eris_greyrat+animated&limit=20&json=1", { ["Accept"] = "application/json" })
            if raw then
                local ok, data = pcall(HttpSvc.JSONDecode, HttpSvc, raw)
                if ok and type(data) == "table" then
                    for _, post in ipairs(data) do
                        if type(post) == "table" then
                            local u = normalizeNetUrl(post.file_url or post.sample_url)
                            if u and not seen[u] and string.lower(u):match("%.gif$") then
                                seen[u] = true
                                tinsert(chibiUrls, u)
                                added += 1
                            end
                        end
                    end
                end
            end
        end
        chibiFetchFailedAt = (added == 0) and clock() or 0
        return #chibiUrls > 0
    end

    local function resolveDirectMediaUrl(rawUrl, body)
        if type(body) ~= "string" then return nil end
        local head = string.lower(body:sub(1, 256))
        if not (head:find("<html", 1, true) or head:find("<!doctype", 1, true)) then
            return nil
        end
        local cand = body:match("https://media1?%.tenor%.com/[^\"'<>%s\\]+%.gif")
            or body:match("https://i%.giphy%.com/[^\"'<>%s\\]+%.gif")
            or body:match("property=[\"']og:image[\"'][^>]+content=[\"'](https://[^\"']+)[\"']")
            or body:match("content=[\"'](https://[^\"']+%.gif[^\"']*)[\"'][^>]+property=[\"']og:image[\"']")
        return normalizeNetUrl(cand)
    end

    local function downloadChibiAsync(cacheKey, isChibiPool, chibiIdx, reqGen)
        local failAt = urlFailed[cacheKey]
        if urlPending[cacheKey] then
            if reqGen then urlPending[cacheKey] = reqGen end
            return
        end
        if failAt and clock() - failAt < 10 then
            if (not reqGen or reqGen == chibiReqGen) and Window and Window.SetChibiLoading then Window:SetChibiLoading(false) end
            return
        end
        local assetFn = getCustomAssetFn()
        if type(assetFn) ~= "function" or type(writefile) ~= "function" then
            urlFailed[cacheKey] = clock()
            if (not reqGen or reqGen == chibiReqGen) and Window and Window.SetChibiLoading then Window:SetChibiLoading(false) end
            return
        end
        urlPending[cacheKey] = reqGen or true
        task.spawn(function()
            local body, ext = nil, nil
            local actualIdx, actualKey = chibiIdx, cacheKey
            local usedFallback = false
            if isChibiPool then
                populateChibiList(chibiIdx > #CHIBI_PRESETS)
                local n = #chibiUrls
                if n > 0 then
                    local tries = math.min(n, 6)
                    for step = 0, tries - 1 do
                        local idx = ((chibiIdx - 1 + step) % n) + 1
                        local cand = chibiUrls[idx]
                        local cFail = urlFailed[cand]
                        if not (cFail and clock() - cFail < 10) then
                            local b = fetchUrlBytes(cand)
                            local e = b and detectImageExt(b, cand)
                            if e then
                                body, ext, actualIdx = b, e, idx
                                actualKey = "eris:chibi:" .. tostring(idx)
                                break
                            else
                                urlFailed[cand] = clock()
                            end
                        end
                    end
                end
                if not ext then
                    for _, fb in ipairs(CHIBI_STATIC_FALLBACKS) do
                        local b = fetchUrlBytes(fb)
                        local e = b and detectImageExt(b, fb)
                        if e then
                            body, ext, usedFallback = b, e, true
                            break
                        end
                    end
                end
            else
                body = fetchUrlBytes(cacheKey)
                ext = body and detectImageExt(body, cacheKey)
                if not ext and body then
                    local directUrl = resolveDirectMediaUrl(cacheKey, body)
                    if directUrl then
                        local b2 = fetchUrlBytes(directUrl)
                        local e2 = b2 and detectImageExt(b2, directUrl)
                        if e2 then body, ext = b2, e2 end
                    end
                end
            end

            local activeGen = urlPending[cacheKey]
            urlPending[cacheKey] = nil
            local isCurrentReq = (type(activeGen) ~= "number") or (activeGen == chibiReqGen)
            if not ext then
                urlFailed[cacheKey] = clock()
                if isCurrentReq and Window and Window.SetChibiLoading then Window:SetChibiLoading(false) end
                return
            end

            if isChibiPool and actualKey ~= cacheKey then
                local existing = findCachedChibiAsset(actualKey)
                local cur = cfg().UI
                if isCurrentReq and cur.ChibiEris ~= false and UiBg.normalizeChibiId(cur.ChibiId) == cacheKey then
                    cur.ChibiId = actualKey
                    chibiLastSourceKey = actualKey
                    UiBg._suppressChibiCb = true
                    safeSet("UiChibiId", actualKey)
                    UiBg._suppressChibiCb = false
                end
                if existing then
                    if isCurrentReq then
                        if Window and Window.SetChibiLoading then Window:SetChibiLoading(false) end
                        pcall(UiBg.applyChibi)
                    end
                    return
                end
            end

            ensureBgDir()
            local diskName = usedFallback and ("chibi_fb_" .. hashUrl(actualKey)) or hashUrl(diskKeyFor(actualKey))
            local path = BG_DIR .. "/" .. diskName .. ext
            local okW = pcall(writefile, path, body)
            local okA, assetId = false, nil
            if okW then okA, assetId = pcall(assetFn, path) end
            if okA and type(assetId) == "string" and assetId ~= "" then
                if not usedFallback then
                    urlFailed[actualKey] = nil
                    urlFailed[cacheKey] = nil
                end
                if ext == ".gif" and decodeGifToFramesAsync(actualKey, body, assetId) then
                    return
                end
                urlAssetCache[actualKey] = assetId
                local cur = cfg().UI
                local curNorm = UiBg.normalizeChibiId(cur.ChibiId)
                if isCurrentReq and cur.ChibiEris ~= false and curNorm == actualKey then
                    pcall(UiBg.applyChibi)
                elseif isCurrentReq and Window and Window.SetChibiLoading then
                    Window:SetChibiLoading(false)
                end
            else
                urlFailed[actualKey] = clock()
                if isCurrentReq and Window and Window.SetChibiLoading then Window:SetChibiLoading(false) end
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

        return clip, img
    end

    function UiBg.stepBgWash()
        if not (bgLayer and bgLayer.Parent and bgLayer.Visible and mainFrameRef and mainFrameRef.Visible) then return end
        if bgWashGrad and bgWashGrad.Parent then
            local tt = clock()
            bgWashGrad.Rotation = 16 + sin(tt * 0.45) * 14
            bgWashGrad.Offset = v2(sin(tt * 0.32) * 0.04, cos(tt * 0.28) * 0.03)
        end
    end

    local function removePathRecursive(path)
        if not path or path == "" then return end
        if isfolder and listfiles and isfolder(path) then
            local okL, entries = pcall(listfiles, path)
            if okL and type(entries) == "table" then
                for _, entry in ipairs(entries) do
                    removePathRecursive(tostring(entry))
                end
            end
            if delfolder then pcall(delfolder, path) end
        elseif isfile and delfile and isfile(path) then
            pcall(delfile, path)
        end
    end

    function UiBg.pruneStaleChibiCache()
        if not (isfolder and listfiles and isfolder(CHIBI_FRAMES_DIR)) then return end
        local okL, entries = pcall(listfiles, CHIBI_FRAMES_DIR)
        if not okL or type(entries) ~= "table" then return end
        for _, entry in ipairs(entries) do
            local eStr = tostring(entry)
            local base = eStr:match("([^/\\]+)$") or eStr
            if not base:match("^v5_") then
                removePathRecursive(eStr)
            end
        end
    end

    function UiBg.clearDiskCache()
        chibiReqGen += 1
        table.clear(urlAssetCache)
        table.clear(chibiFrameCache)
        table.clear(gifDecoding)
        table.clear(urlFailed)
        table.clear(urlPending)
        table.clear(keyDims)
        chibiFetchFailedAt = 0
        erisFetchFailedAt = 0
        lastShownAsset, lastSourceKey, chibiLastShownAsset, chibiLastSourceKey = nil, nil, nil, nil
        removePathRecursive(CHIBI_FRAMES_DIR)
        removePathRecursive(BG_DIR)
        pcall(function()
            Library:Notify({
                Title = "Кэш UI",
                Description = "Кэш гифок и фонов очищен, загружаем заново",
                Time = 2.5,
            })
        end)
        pcall(UiBg.apply)
        pcall(UiBg.applyChibi)
    end

    function UiBg.invalidateChibiFrames()
        chibiReqGen += 1
        table.clear(chibiFrameCache)
        chibiLastShownAsset = nil
        chibiLastSourceKey = nil
        pcall(UiBg.applyChibi)
    end

    task.defer(function()
        if not isUnloaded then pcall(UiBg.pruneStaleChibiCache) end
    end)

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
            chibiReqGen += 1
            chibiLastShownAsset = nil
            chibiLastSourceKey = nil
            if Window.SetChibiLoading then Window:SetChibiLoading(false) end
            Window:SetChibiImage(nil)
            return
        end
        if Window.SyncChibiStyle then Window:SyncChibiStyle() end
        local source, isUrl = UiBg.normalizeChibiId(U and U.ChibiId or "eris:chibi")
        if source ~= chibiLastSourceKey then
            chibiReqGen += 1
            chibiLastSourceKey = source
            chibiLastShownAsset = nil
            Window:SetChibiImage(nil)
        end
        local reqGen = chibiReqGen
        local asset = nil
        if source then
            if isUrl then
                asset = findCachedChibiAsset(source)
                if not asset then
                    if Window.SetChibiLoading then Window:SetChibiLoading(true) end
                    if not gifDecoding[source] then
                        local chibiNum = tonumber(source:match("^eris:chibi:(%d+)$"))
                        downloadChibiAsync(source, chibiNum ~= nil, chibiNum or 1, reqGen)
                    end
                end
            else
                asset = source
            end
        end
        if asset then
            if Window.SetChibiLoading then Window:SetChibiLoading(false) end
            if chibiLastShownAsset ~= asset then
                chibiLastShownAsset = asset
                Window:SetChibiImage(asset)
            end
        elseif not chibiLastShownAsset then
            Window:SetChibiImage(nil)
        end
    end

    function UiBg.nextChibi()
        populateChibiList(false)
        local U = cfg().UI
        local curNorm = UiBg.normalizeChibiId(U.ChibiId)
        local curIdx = tonumber(curNorm and curNorm:match("^eris:chibi:(%d+)$")) or 0
        local maxCycle = math.max(#chibiUrls, #CHIBI_PRESETS)
        local nextIdx = (curIdx % maxCycle) + 1
        local nextTok = "eris:chibi:" .. tostring(nextIdx)
        U.ChibiEris = true
        U.ChibiId = nextTok
        urlFailed[nextTok] = nil
        UiBg._suppressChibiCb = true
        safeSet("UiChibiOn", true)
        safeSet("UiChibiId", nextTok)
        UiBg._suppressChibiCb = false
        UiBg.applyChibi()
        pcall(function()
            Library:Notify({
                Title = "Чиби Эрис",
                Description = "Гифка #" .. tostring(nextIdx) .. " / " .. tostring(maxCycle),
                Time = 2,
            })
        end)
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
        U.BgOpacity = 0.72
        U.BgPanelOpacity = 0.68
        U.BgZoom = 1.0
        U.BgTint = Color3.fromRGB(255, 255, 255)
        U.Theme = "Crimson Eris"
        U.UiAccent = rgb(242, 66, 94)
        U.Plexus = true
        U.ChibiEris = true
        urlFailed[DEFAULT_ERIS_URL] = nil
        safeSet("UiBgOn", true)
        safeSet("UiBgId", DEFAULT_ERIS_URL)
        safeSet("UiBgScale", "Smart Cover")
        safeSet("UiBgAlign", "Верх (Лица)")
        safeSet("UiBgOpacity", 0.72)
        safeSet("UiBgPanelOp", 0.68)
        safeSet("UiBgZoom", 1.0)
        safeSet("UiBgTint", Color3.fromRGB(255, 255, 255))
        safeSet("UiThemePreset", "Crimson Eris")
        safeSet("UiAccentCol", rgb(242, 66, 94))
        safeSet("UiPlexusOn", true)
        safeSet("UiChibiOn", true)
        if Library and Library.ApplyTheme then
            Library:ApplyTheme("Crimson Eris", true)
        end
        UiBg.apply()
        UiBg.applyChibi()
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
        table.clear(urlAssetCache)
        table.clear(urlPending)
        table.clear(urlFailed)
        table.clear(chibiFrameCache)
        table.clear(gifDecoding)
        safeDestroy(bgAnimConn); bgAnimConn = nil
        safeDestroy(bgSizeConn); bgSizeConn = nil
        if bgLayer then pcall(function() bgLayer:Destroy() end) bgLayer = nil end
        bgImg, bgWash, bgWashGrad = nil, nil, nil
        lastShownAsset, lastTargetTransp, lastSourceKey, chibiLastShownAsset, chibiLastSourceKey = nil, nil, nil, nil, nil
        chibiReqGen += 1
        mainFrameRef, screenGuiRef = nil, nil
    end
    return UiBg
end)()

if Library then
    Library._onThemeChanged = function(th)
        if UiBg and UiBg.syncTheme then pcall(UiBg.syncTheme, th) end
    end
end

