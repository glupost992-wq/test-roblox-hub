local SaveManager
Library, SaveManager = (function()
    local TweenSvc = game:GetService("TweenService")
    local GuiSvc = game:GetService("GuiService")

    local function pickFont(primary, fallback)
        local ok, f = pcall(function() return Enum.Font[primary] end)
        if ok and typeof(f) == "EnumItem" then return f end
        return Enum.Font[fallback]
    end
    local F_REG  = pickFont("GothamMedium", "SourceSansSemibold")
    local F_MED  = pickFont("GothamMedium", "SourceSansSemibold")
    local F_BOLD = pickFont("GothamBold", "SourceSansBold")
    local F_MONO = pickFont("RobotoMono", "Code")

    local THEME_ORDER = {
        "Crimson Eris", "Neverlose", "Obsidian Dark", "Midnight Violet", "Sakura Night", "Emerald Mint", "Frost Light",
    }
    local LEGACY_THEME_MAP = {
        ["Obsidian Glass"] = "Obsidian Dark",
        ["Sakura Glass"] = "Sakura Night",
        ["Emerald Cyber"] = "Emerald Mint",
        ["Frost Pearl"] = "Frost Light",
    }
    local GUI_THEMES = {
        ["Neverlose"] = {
            IsDark = true,
            WinBg = rgb(9, 13, 21), SideBg = rgb(13, 18, 28), TopBg = rgb(11, 16, 25),
            CardBg = rgb(14, 20, 31), CardHead = rgb(17, 24, 37), DropBg = rgb(12, 17, 27),
            CtrlBg = rgb(8, 12, 20), CtrlHover = rgb(20, 29, 45),
            Border = rgb(26, 37, 56), BorderStrong = rgb(40, 56, 84),
            Text = rgb(240, 246, 255), SubText = rgb(160, 176, 202), Muted = rgb(98, 116, 146),
            Accent = rgb(0, 149, 255), Plexus = rgb(60, 145, 230), Wash = rgb(8, 11, 18),
            StageTop = rgb(20, 28, 44), StageMid = rgb(13, 18, 29), StageBot = rgb(8, 12, 20), StageAmb = rgb(155, 172, 204),
            CardAlpha = 0, CtrlAlpha = 0,
        },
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
            WinBg = rgb(12, 7, 11), SideBg = rgb(16, 9, 14), TopBg = rgb(14, 8, 13),
            CardBg = rgb(19, 11, 17), CardHead = rgb(24, 14, 21), DropBg = rgb(16, 9, 14),
            CtrlBg = rgb(10, 6, 10), CtrlHover = rgb(34, 17, 26),
            Border = rgb(54, 24, 38), BorderStrong = rgb(126, 44, 70),
            Text = rgb(252, 243, 246), SubText = rgb(210, 174, 188), Muted = rgb(146, 102, 120),
            Accent = rgb(242, 66, 94), Plexus = rgb(236, 90, 122), Wash = rgb(13, 6, 10),
            StageTop = rgb(36, 15, 25), StageMid = rgb(21, 10, 16), StageBot = rgb(12, 6, 10), StageAmb = rgb(214, 158, 174),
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
        _inputPopup = nil,
        _closeInputPopup = nil,
        _unloaded = false,
    }

    local function conn(sig, fn)
        local c = sig:Connect(fn)
        tinsert(lib._conns, c)
        return c
    end

    local _tiCache = {}
    local function getTI(dur, style)
        local key = tostring(dur) .. "_" .. tostring(style or 0)
        local ti = _tiCache[key]
        if not ti then
            ti = TweenInfo.new(dur, style or Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
            _tiCache[key] = ti
        end
        return ti
    end

    local function tw(inst, dur, props)
        if not (inst and inst.Parent) then return end
        pcall(function() TweenSvc:Create(inst, getTI(dur, Enum.EasingStyle.Quad), props):Play() end)
    end

    local function twS(inst, dur, style, props)
        if not (inst and inst.Parent) then return end
        pcall(function() TweenSvc:Create(inst, getTI(dur, style or Enum.EasingStyle.Quart), props):Play() end)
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
        if C.GETHUI then
            local ok, res = pcall(C.GETHUI)
            if ok and typeof(res) == "Instance" then return res end
        end
        local okC, cg = pcall(function() return game:GetService("CoreGui") end)
        if okC and cg then return cg end
        return LP and LP:FindFirstChildOfClass("PlayerGui")
    end

    local guiParent = getGuiParent()
    if guiParent then
        for _, ch in ipairs(guiParent:GetChildren()) do
            if ch:IsA("ScreenGui") then
                local okAttr, isOld = pcall(function() return ch:GetAttribute("GlupostHubGui") end)
                if okAttr and isOld == true then
                    pcall(function() ch:Destroy() end)
                end
            end
        end
    end

    local sg = mk("ScreenGui", {
        Name = HttpSvc:GenerateGUID(false),
        ResetOnSpawn = false,
        IgnoreGuiInset = true,
        ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        DisplayOrder = 2147483640,
    }, guiParent)
    pcall(function() sg:SetAttribute("GlupostHubGui", true) end)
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
        ClipsDescendants = true,
        ZIndex = 95,
    }, overlay), "BackgroundColor3", "DropBg")
    corner(tipFrame, 4)
    themedStroke(tipFrame, "BorderStrong", 1, 0.10)
    local tipBar = mk("Frame", {
        Size = UDim2.new(0, 2, 1, 0),
        BackgroundColor3 = TH.Accent,
        BorderSizePixel = 0,
        ZIndex = 96,
    }, tipFrame)
    tinsert(lib._accentRefs, { inst = tipBar, prop = "BackgroundColor3", kind = "solid" })
    pad(tipFrame, 11, 9, 6, 6)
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
            task.delay(0.24, function()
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
    local _disp = { drag = nil, key = nil, suggestClose = nil, suggestCheck = nil, suggestKey = nil, searchKey = nil }
    local function clearActiveDrag(tag)
        local d = _disp.drag
        if d and (tag == nil or d.tag == tag) then
            _disp.drag = nil
            if d.onCancel then pcall(d.onCancel) end
        end
    end
    local function setActiveDrag(def)
        clearActiveDrag()
        _disp.drag = def
    end
    local function closeActivePopup()
        clearActiveDrag("popup")
        popupBackdrop.Visible = false
        if activePopup then
            if closePopupFn then pcall(closePopupFn) end
            pcall(function() activePopup:Destroy() end)
            activePopup, activePopupTrigger, closePopupFn = nil, nil, nil
        end
        if lib._closeInputPopup then pcall(lib._closeInputPopup) end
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

    -- Single centralized input dispatcher (replaces hundreds of per-widget UIS connections)
    conn(UIS.InputBegan, function(inp)
        if lib._unloaded then return end
        local ut = inp.UserInputType
        if _disp.key then
            local kfn = _disp.key
            kfn(inp)
            return
        end
        if ut == Enum.UserInputType.Keyboard then
            local kc = inp.KeyCode
            if _disp.searchKey and _disp.searchKey(kc) then return end
            if _disp.suggestKey and _disp.suggestKey(kc) then return end
            if kc == Enum.KeyCode.Escape then
                if activePopup then
                    closeActivePopup()
                elseif _disp.suggestClose then
                    pcall(_disp.suggestClose)
                end
            end
        elseif _disp.suggestCheck and (ut == Enum.UserInputType.MouseButton1 or ut == Enum.UserInputType.MouseButton2 or ut == Enum.UserInputType.Touch) then
            _disp.suggestCheck(UIS:GetMouseLocation())
        end
    end)
    conn(UIS.InputChanged, function(inp)
        if lib._unloaded then return end
        local d = _disp.drag
        if d and d.onMove then
            d.onMove(inp)
        end
    end)
    conn(UIS.InputEnded, function(inp)
        local d = _disp.drag
        if not d then return end
        local ut = inp.UserInputType
        if ut == Enum.UserInputType.MouseButton1 or ut == Enum.UserInputType.Touch then
            _disp.drag = nil
            if d.onEnd then d.onEnd(inp) end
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
        local desc = tostring(opts.Description or "")
        local isErr = string.lower(ttl):find("ошиб") or string.lower(ttl):find("error")

        local activeCards = {}
        for _, ch in ipairs(notifHolder:GetChildren()) do
            if ch:IsA("TextButton") or ch:IsA("Frame") then tinsert(activeCards, ch) end
        end
        if #activeCards >= 4 and activeCards[1] and activeCards[1].Parent then
            pcall(function() activeCards[1]:Destroy() end)
        end

        local card = mk("TextButton", {
            Size = UDim2.fromOffset(268, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = TH.DropBg,
            BackgroundTransparency = 0.08,
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            ZIndex = 82,
        }, notifHolder)
        corner(card, 4)
        local cStroke = stroke(card, TH.BorderStrong, 1, 0.12)
        local barCol = isErr and rgb(235, 78, 92) or TH.Accent
        local bar = mk("Frame", {
            Size = UDim2.new(0, 2, 1, 0),
            BackgroundColor3 = barCol,
            BorderSizePixel = 0,
            ZIndex = 83,
        }, card)
        if not isErr then
            tinsert(lib._accentRefs, { inst = bar, prop = "BackgroundColor3", kind = "solid" })
        end
        local inner = mk("Frame", {
            Position = UDim2.fromOffset(12, 8),
            Size = UDim2.new(1, -20, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 83,
        }, card)
        mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, inner)
        local ttlLbl = mk("TextLabel", {
            Size = UDim2.new(1, 0, 0, 15),
            BackgroundTransparency = 1,
            Font = F_BOLD,
            TextSize = 12,
            TextColor3 = TH.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = ttl,
            LayoutOrder = 1,
            ZIndex = 84,
        }, inner)
        local descLbl = (desc ~= "") and mk("TextLabel", {
            Size = UDim2.new(1, 0, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Font = F_REG,
            TextSize = 11,
            TextColor3 = TH.SubText,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            Text = desc,
            LayoutOrder = 2,
            ZIndex = 84,
        }, inner) or nil
        mk("Frame", { Size = UDim2.fromOffset(1, 8), BackgroundTransparency = 1, LayoutOrder = 3 }, inner)

        local dur = clamp(tonumber(opts.Time) or 3, 1, 10)
        local dismissed = false
        local function dismissCard()
            if dismissed or not card or not card.Parent then return end
            dismissed = true
            tw(card, 0.14, { BackgroundTransparency = 1 })
            tw(cStroke, 0.14, { Transparency = 1 })
            tw(bar, 0.14, { BackgroundTransparency = 1 })
            tw(ttlLbl, 0.14, { TextTransparency = 1 })
            if descLbl then tw(descLbl, 0.14, { TextTransparency = 1 }) end
            task.delay(0.16, function()
                if card and card.Parent then card:Destroy() end
            end)
        end
        conn(card.MouseButton1Click, dismissCard)
        task.delay(dur, dismissCard)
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
                local lightA = TH.Accent:Lerp(WHITE, 0.30)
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
        end
        if w and w.MiniButton then pushGui(w.MiniButton) end
        pushGui(activePopup)
        pushGui(lib._searchPopup)
        pushGui(lib._inputPopup)
        pushGui(tipFrame)
        for _, ch in ipairs(notifHolder:GetChildren()) do
            if ch:IsA("Frame") or ch:IsA("TextButton") then pushGui(ch) end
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
        elseif kind == "weapon" then
            part(1.2, 3.6, 11.4, 2.8, 1)
            part(9.2, 2.7, 2.2, 1.0, 0)
            part(2.2, 6.2, 3.0, 5.4, 1, -12)
            part(5.2, 6.2, 2.6, 1.8, 1)
        elseif kind == "skull" then
            ring(2, 1, 10, 9, 4, 1.3)
            part(4.2, 4.2, 2.0, 2.2, 99); part(7.8, 4.2, 2.0, 2.2, 99)
            part(4.5, 9.5, 1.4, 3.2, 1); part(6.3, 9.5, 1.4, 3.2, 1); part(8.1, 9.5, 1.4, 3.2, 1)
        elseif kind == "farm" then
            part(3.5, 3.5, 7.0, 7.0, 1, 45)
            ring(1.5, 1.5, 11, 11, 99, 1.1)
        elseif kind == "star" then
            ring(1, 1, 12, 12, 99, 1.2)
            part(6.1, 2.6, 1.8, 8.8, 1)
            part(2.6, 6.1, 8.8, 1.8, 1)
            part(4.0, 4.0, 6.0, 6.0, 1, 45).BackgroundTransparency = 0.25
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
        local startX = clamp(floor((vp.X - winW) * 0.5), 10, max(10, vp.X - winW - 10))
        local startY = clamp(floor((vp.Y - winH) * 0.5), 10, max(10, vp.Y - winH - 10))

        local uiSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
        local main = regTheme(mk("Frame", {
            Name = "MainWindow",
            Position = UDim2.fromOffset(startX, startY),
            Size = UDim2.fromOffset(winW, winH),
            BackgroundColor3 = TH.WinBg,
            BackgroundTransparency = 0,
            Active = true,
            ClipsDescendants = true,
            ZIndex = 2,
        }, sg), "BackgroundColor3", "WinBg")
        corner(main, 4)
        themedStroke(main, "BorderStrong", 1, 0)
        local mainScale = mk("UIScale", { Scale = uiSc }, main)

        -- Subtle 1px solid top accent line
        regAccent(mk("Frame", {
            Name = "NoPanelBg",
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = TH.Accent,
            BorderSizePixel = 0,
            ZIndex = 10,
        }, main), "BackgroundColor3", "solid")

        local sideW = 188
        local sidebar = regTheme(mk("Frame", {
            Name = "PanelBg",
            Size = UDim2.new(0, sideW, 1, 0),
            BackgroundColor3 = TH.SideBg,
            BackgroundTransparency = 0,
            ZIndex = 4,
        }, main), "BackgroundColor3", "SideBg")
        regTheme(mk("Frame", {
            Position = UDim2.new(1, -1, 0, 0),
            Size = UDim2.new(0, 1, 1, 0),
            BackgroundColor3 = TH.Border,
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            ZIndex = 5,
        }, sidebar), "BackgroundColor3", "Border")

        local initChibiOn = (cfg().UI.ChibiEris ~= false)
        local initChibiSz = clamp(tonumber(cfg().UI.ChibiSize) or 84, 64, 128)
        local initHdrH = initChibiOn and clamp(initChibiSz + 20, 86, 144) or 46

        -- Adaptive Brand Header (46px compact or mascot-aligned top-left showcase)
        local brandHdr = mk("Frame", {
            Size = UDim2.new(1, 0, 0, initHdrH),
            BackgroundTransparency = 1,
            ZIndex = 5,
        }, sidebar)
        regTheme(mk("Frame", {
            Position = UDim2.new(0, 0, 1, -1),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = TH.Border,
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            ZIndex = 5,
        }, brandHdr), "BackgroundColor3", "Border")
        local brandUi = {}
        do
            local compactBox = mk("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Visible = (not initChibiOn),
                ZIndex = 6,
            }, brandHdr)
            regTheme(mk("TextLabel", {
                Position = UDim2.fromOffset(12, 0),
                Size = UDim2.new(1, -60, 1, 0),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 14,
                TextColor3 = TH.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Text = tostring(winOpts.Title or "glupost hub"),
                ZIndex = 6,
            }, compactBox), "TextColor3", "Text")
            regTheme(mk("TextLabel", {
                AnchorPoint = v2(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(44, 16),
                BackgroundTransparency = 1,
                Font = F_MONO,
                TextSize = 11,
                TextColor3 = TH.Muted,
                TextXAlignment = Enum.TextXAlignment.Right,
                Text = tostring(winOpts.Footer or VERSION),
                ZIndex = 6,
            }, compactBox), "TextColor3", "Muted")

            local mascotBox = mk("Frame", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Visible = initChibiOn,
                ZIndex = 6,
            }, brandHdr)
            local rxInit = clamp(initChibiSz + 22, 90, sideW - 32)
            local rightCol = mk("Frame", {
                Position = UDim2.fromOffset(rxInit, 0),
                Size = UDim2.new(1, -(rxInit + 6), 1, 0),
                BackgroundTransparency = 1,
                ZIndex = 6,
            }, mascotBox)
            regTheme(mk("TextLabel", {
                Position = UDim2.fromOffset(0, 22),
                Size = UDim2.new(1, -4, 0, 15),
                BackgroundTransparency = 1,
                Font = F_MONO,
                TextSize = 11,
                TextColor3 = TH.Muted,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = tostring(winOpts.Footer or VERSION),
                ZIndex = 6,
            }, rightCol), "TextColor3", "Muted")
            local wordBox = mk("Frame", {
                Position = UDim2.fromOffset(0, 42),
                Size = UDim2.new(1, 0, 0, 34),
                BackgroundTransparency = 1,
                Visible = (initChibiSz <= 102),
                ZIndex = 6,
            }, rightCol)
            regTheme(mk("TextLabel", {
                Position = UDim2.fromOffset(0, 0),
                Size = UDim2.new(1, 0, 0, 17),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 14,
                TextColor3 = TH.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextTruncate = Enum.TextTruncate.AtEnd,
                Text = "glupost",
                ZIndex = 6,
            }, wordBox), "TextColor3", "Text")
            regAccent(mk("TextLabel", {
                Position = UDim2.fromOffset(0, 16),
                Size = UDim2.new(1, 0, 0, 14),
                BackgroundTransparency = 1,
                Font = F_MED,
                TextSize = 12,
                TextColor3 = TH.Accent,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = "hub",
                ZIndex = 6,
            }, wordBox), "TextColor3", "solid")

            brandUi.compact = compactBox
            brandUi.mascot = mascotBox
            brandUi.rightCol = rightCol
            brandUi.wordBox = wordBox
        end

        local tabScroll = regTheme(mk("ScrollingFrame", {
            Position = UDim2.fromOffset(8, initHdrH + 6),
            Size = UDim2.new(1, -16, 1, -(initHdrH + 56)),
            BackgroundTransparency = 1,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = TH.BorderStrong,
            CanvasSize = UDim2.fromOffset(0, 0),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            BorderSizePixel = 0,
            ZIndex = 5,
        }, sidebar), "ScrollBarImageColor3", "BorderStrong")
        mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, tabScroll)

        function brandUi.sync(chibiOn, sz)
            local on = chibiOn and true or false
            local curSz = clamp(tonumber(sz) or 84, 64, 128)
            local hdrH = on and clamp(curSz + 20, 86, 144) or 46
            brandHdr.Size = UDim2.new(1, 0, 0, hdrH)
            tabScroll.Position = UDim2.fromOffset(8, hdrH + 6)
            tabScroll.Size = UDim2.new(1, -16, 1, -(hdrH + 56))
            brandUi.compact.Visible = (not on)
            brandUi.mascot.Visible = on
            if on then
                local rx = clamp(curSz + 22, 90, sideW - 32)
                brandUi.rightCol.Position = UDim2.fromOffset(rx, 0)
                brandUi.rightCol.Size = UDim2.new(1, -(rx + 6), 1, 0)
                brandUi.wordBox.Visible = (curSz <= 102)
            end
        end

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
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            ZIndex = 5,
        }, profBar), "BackgroundColor3", "Border")
        local avatarImg = regTheme(mk("ImageLabel", {
            AnchorPoint = v2(0, 0.5),
            Position = UDim2.new(0, 10, 0.5, 0),
            Size = UDim2.fromOffset(26, 26),
            BackgroundColor3 = TH.CtrlBg,
            BorderSizePixel = 0,
            Image = "",
            ZIndex = 6,
        }, profBar), "BackgroundColor3", "CtrlBg")
        corner(avatarImg, 99)
        themedStroke(avatarImg, "Border", 1, 0)
        task.spawn(function()
            if LP and LP.UserId then
                local ok, imgUrl = pcall(Players.GetUserThumbnailAsync, Players, LP.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size150x150)
                if ok and type(imgUrl) == "string" and avatarImg and avatarImg.Parent then
                    avatarImg.Image = imgUrl
                end
            end
        end)
        regTheme(mk("TextLabel", {
            Position = UDim2.fromOffset(44, 7),
            Size = UDim2.new(1, -84, 0, 15),
            BackgroundTransparency = 1,
            Font = F_BOLD,
            TextSize = 12,
            TextColor3 = TH.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = LP and LP.DisplayName or "Player",
            ZIndex = 6,
        }, profBar), "TextColor3", "Text")
        regTheme(mk("TextLabel", {
            Position = UDim2.fromOffset(44, 23),
            Size = UDim2.new(1, -84, 0, 14),
            BackgroundTransparency = 1,
            Font = F_MONO,
            TextSize = 11,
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
            Size = UDim2.new(1, 0, 0, 46),
            BackgroundColor3 = TH.TopBg,
            BackgroundTransparency = 0,
            ZIndex = 5,
        }, contentWrap), "BackgroundColor3", "TopBg")
        regTheme(mk("Frame", {
            Position = UDim2.new(0, 0, 1, -1),
            Size = UDim2.new(1, 0, 0, 1),
            BackgroundColor3 = TH.Border,
            BackgroundTransparency = 0.15,
            BorderSizePixel = 0,
            ZIndex = 6,
        }, topbar), "BackgroundColor3", "Border")

        local topTitle = regTheme(mk("TextLabel", {
            Position = UDim2.fromOffset(14, 0),
            Size = UDim2.new(1, -304, 1, 0),
            BackgroundTransparency = 1,
            Font = F_BOLD,
            TextSize = 15,
            TextColor3 = TH.Text,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Text = "ВХ (ESP)",
            ZIndex = 6,
        }, topbar), "TextColor3", "Text")

        local searchWrap = regTheme(regTheme(mk("Frame", {
            AnchorPoint = v2(1, 0.5),
            Position = UDim2.new(1, -44, 0.5, 0),
            Size = UDim2.fromOffset(154, 26),
            BackgroundColor3 = TH.CtrlBg,
            BackgroundTransparency = TH.CtrlAlpha,
            ZIndex = 6,
        }, topbar), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha")
        corner(searchWrap, 4)
        local searchStroke = themedStroke(searchWrap, "Border", 1, 0.08)
        local searchBox = regTheme(regTheme(mk("TextBox", {
            Position = UDim2.fromOffset(22, 0),
            Size = UDim2.new(1, -40, 1, 0),
            BackgroundTransparency = 1,
            Font = F_REG,
            TextSize = 12,
            TextColor3 = TH.Text,
            PlaceholderColor3 = TH.Muted,
            PlaceholderText = "Поиск... (Ctrl+F)",
            Text = "",
            ClearTextOnFocus = false,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 7,
        }, searchWrap), "TextColor3", "Text"), "PlaceholderColor3", "Muted")

        local closeBtn = regTheme(regTheme(regTheme(mk("TextButton", {
            AnchorPoint = v2(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(26, 26),
            BackgroundColor3 = TH.CtrlBg,
            BackgroundTransparency = TH.CtrlAlpha,
            TextColor3 = TH.SubText,
            Font = F_BOLD,
            TextSize = 15,
            Text = "×",
            AutoButtonColor = false,
            ZIndex = 6,
        }, topbar), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha"), "TextColor3", "SubText")
        corner(closeBtn, 4)
        local closeBtnSt = themedStroke(closeBtn, "Border", 1, 0.08)

        local pagesHolder = mk("Frame", {
            Name = "Pages",
            Position = UDim2.fromOffset(0, 46),
            Size = UDim2.new(1, 0, 1, -46),
            BackgroundTransparency = 1,
            ZIndex = 4,
        }, contentWrap)

        local resizeGrip = regTheme(mk("TextButton", {
            AnchorPoint = v2(1, 1),
            Position = UDim2.new(1, -2, 1, -2),
            Size = UDim2.fromOffset(14, 14),
            BackgroundTransparency = 1,
            Text = "◢",
            TextSize = 11,
            Font = F_MONO,
            TextColor3 = TH.Muted,
            AutoButtonColor = false,
            ZIndex = 8,
        }, main), "TextColor3", "Muted")

        do
            local function beginDrag(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    closeActivePopup()
                    local dStart = input.Position
                    local pStart = main.Position
                    setActiveDrag({
                        tag = "win",
                        onMove = function(inp)
                            if inp.UserInputType ~= Enum.UserInputType.MouseMovement and inp.UserInputType ~= Enum.UserInputType.Touch then return end
                            local d = inp.Position - dStart
                            local curCam = workspace.CurrentCamera
                            local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                            local nx = clamp(pStart.X.Offset + d.X, 4, max(4, cvp.X - main.AbsoluteSize.X - 4))
                            local ny = clamp(pStart.Y.Offset + d.Y, 4, max(4, cvp.Y - main.AbsoluteSize.Y - 4))
                            main.Position = UDim2.fromOffset(nx, ny)
                        end,
                    })
                end
            end
            conn(topbar.InputBegan, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    local mp = UIS:GetMouseLocation()
                    if pointInGui(searchWrap, mp) or pointInGui(closeBtn, mp) then return end
                    beginDrag(inp)
                end
            end)
            conn(brandHdr.InputBegan, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    local mp = UIS:GetMouseLocation()
                    if win and win._mascotAnchor and win._mascotAnchor.Visible and pointInGui(win._mascotAnchor, mp) then return end
                    beginDrag(inp)
                end
            end)
            conn(resizeGrip.InputBegan, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    local dStart = inp.Position
                    local sStart = v2(main.Size.X.Offset, main.Size.Y.Offset)
                    setActiveDrag({
                        tag = "resize",
                        onMove = function(mInp)
                            if mInp.UserInputType ~= Enum.UserInputType.MouseMovement and mInp.UserInputType ~= Enum.UserInputType.Touch then return end
                            local d = mInp.Position - dStart
                            local curCam = workspace.CurrentCamera
                            local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                            local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
                            local nw = clamp(sStart.X + d.X / curSc, 560, floor((cvp.X - 40) / curSc))
                            local nh = clamp(sStart.Y + d.Y / curSc, 400, floor((cvp.Y - 40) / curSc))
                            main.Size = UDim2.fromOffset(nw, nh)
                        end,
                    })
                end
            end)
        end

        local win = {
            MainFrame = main,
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
                BackgroundTransparency = 0.04,
                Text = "",
                AutoButtonColor = false,
                Visible = false,
                ZIndex = 70,
            }, overlay), "BackgroundColor3", "WinBg")
            corner(miniBtn, 4)
            local miniSt = themedStroke(miniBtn, "BorderStrong", 1, 0.10)
            local miniDot = mk("Frame", {
                AnchorPoint = v2(0, 0.5),
                Position = UDim2.new(0, 10, 0.5, 0),
                Size = UDim2.fromOffset(6, 6),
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
                TextSize = 12,
                TextColor3 = TH.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = "glupost",
                ZIndex = 71,
            }, miniBtn), "TextColor3", "Text")
            win.MiniButton = miniBtn
            win._keyHintLbl = regTheme(mk("TextLabel", {
                AnchorPoint = v2(1, 0.5),
                Position = UDim2.new(1, -8, 0.5, 0),
                Size = UDim2.fromOffset(36, 16),
                BackgroundTransparency = 1,
                Font = F_MONO,
                TextSize = 11,
                TextColor3 = TH.Muted,
                TextXAlignment = Enum.TextXAlignment.Right,
                Text = "",
                ZIndex = 6,
            }, profBar), "TextColor3", "Muted")

            conn(miniBtn.InputBegan, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    local mMoved = false
                    local mStart = inp.Position
                    local mPosStart = miniBtn.Position
                    setActiveDrag({
                        tag = "mini",
                        onMove = function(mInp)
                            if mInp.UserInputType == Enum.UserInputType.MouseMovement or mInp.UserInputType == Enum.UserInputType.Touch then
                                local d = mInp.Position - mStart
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
                        end,
                        onEnd = function()
                            if not mMoved then
                                playUiClick(1.12)
                                win:SetVisible(true)
                            end
                        end,
                    })
                end
            end)
            conn(miniBtn.MouseEnter, function()
                tw(miniBtn, 0.10, { BackgroundTransparency = 0 })
                tw(miniSt, 0.10, { Color = TH.Accent, Transparency = 0.08 })
            end)
            conn(miniBtn.MouseLeave, function()
                tw(miniBtn, 0.10, { BackgroundTransparency = 0.04 })
                tw(miniSt, 0.10, { Color = TH.BorderStrong, Transparency = 0.10 })
            end)
            bindTooltip(miniBtn, "Нажмите чтобы открыть меню (или перетащите)")
        end

        function win:SyncMiniButton()
            if win.MiniButton then
                local kn = (lib.ToggleKeybind and lib.ToggleKeybind.Value) or "None"
                local hasMenuKey = (kn ~= "" and kn ~= "None")
                win.MiniButton.Visible = (not win._visible) and ((cfg().UI.MiniButton ~= false) or (not hasMenuKey))
            end
        end

        function win:SyncMenuBlur()
            setMenuBlur(win._visible)
        end

        function win:ApplyUiScale()
            local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
            if win._visible then
                twS(mainScale, 0.14, Enum.EasingStyle.Quart, { Scale = curSc })
            else
                mainScale.Scale = curSc
            end
        end

        function win:GetLayoutState()
            local st = {}
            if main and main.Parent then
                st.winX = main.Position.X.Offset
                st.winY = main.Position.Y.Offset
                st.winW = main.Size.X.Offset
                st.winH = main.Size.Y.Offset
            end
            if win.MiniButton and win.MiniButton.Parent then
                st.miniX = win.MiniButton.Position.X.Offset
                st.miniY = win.MiniButton.Position.Y.Offset
            end
            if win._mascotAnchor and win._mascotAnchor.Parent then
                st.chibiX = win._mascotAnchor.Position.X.Offset
                st.chibiY = win._mascotAnchor.Position.Y.Offset
            end
            return st
        end

        function win:ApplyLayoutState(st)
            if type(st) ~= "table" then return end
            local curCam = workspace.CurrentCamera
            local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
            local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
            local nw = main and main.Size.X.Offset or 760
            local nh = main and main.Size.Y.Offset or 560
            if main and main.Parent then
                if type(st.winW) == "number" and type(st.winH) == "number" then
                    nw = clamp(st.winW, 560, max(560, floor((cvp.X - 40) / curSc)))
                    nh = clamp(st.winH, 400, max(400, floor((cvp.Y - 40) / curSc)))
                    main.Size = UDim2.fromOffset(nw, nh)
                end
                if type(st.winX) == "number" and type(st.winY) == "number" then
                    local nx = clamp(st.winX, 4, max(4, cvp.X - nw * curSc - 4))
                    local ny = clamp(st.winY, 4, max(4, cvp.Y - nh * curSc - 4))
                    main.Position = UDim2.fromOffset(nx, ny)
                end
            end
            if win.MiniButton and win.MiniButton.Parent and type(st.miniX) == "number" and type(st.miniY) == "number" then
                win.MiniButton.Position = UDim2.fromOffset(
                    clamp(st.miniX, 6, max(6, cvp.X - 104)),
                    clamp(st.miniY, 6, max(6, cvp.Y - 36))
                )
            end
            if win._mascotAnchor and win._mascotAnchor.Parent and type(st.chibiX) == "number" and type(st.chibiY) == "number" then
                local aw = clamp(tonumber(cfg().UI.ChibiSize) or 84, 64, 128) + 14
                win._mascotAnchor.Position = UDim2.new(
                    0, clamp(st.chibiX, 4, max(4, nw - aw - 4)),
                    0, clamp(st.chibiY, 4, max(4, nh - aw - 4))
                )
            end
        end

        local visToken = 0
        function win:SetVisible(v)
            win._visible = v and true or false
            visToken += 1
            local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
            setMenuBlur(win._visible)
            win:SyncMiniButton()
            if win._keyHintLbl and win._keyHintLbl.Parent then
                local kn = (lib.ToggleKeybind and lib.ToggleKeybind.Value) or "None"
                win._keyHintLbl.Text = (kn == "" or kn == "None") and "" or ("[" .. kn .. "]")
            end
            if win._visible then
                mainScale.Scale = curSc
                main.Visible = true
            else
                clearActiveDrag()
                if lib._cancelKeyListen then pcall(lib._cancelKeyListen) end
                closeActivePopup()
                hideTip()
                main.Visible = false
            end
        end

        conn(closeBtn.MouseEnter, function()
            tw(closeBtn, 0.12, { BackgroundColor3 = TH.IsDark and rgb(95, 28, 42) or rgb(253, 232, 235), BackgroundTransparency = 0, TextColor3 = rgb(245, 78, 98) })
            tw(closeBtnSt, 0.12, { Color = rgb(245, 78, 98) })
        end)
        conn(closeBtn.MouseLeave, function()
            tw(closeBtn, 0.12, { BackgroundColor3 = TH.CtrlBg, BackgroundTransparency = TH.CtrlAlpha, TextColor3 = TH.SubText })
            tw(closeBtnSt, 0.12, { Color = TH.Border })
        end)
        conn(closeBtn.MouseButton1Click, function()
            playUiClick(0.92)
            win:SetVisible(false)
        end)
        setMenuBlur(win._visible)

        conn(UIS.InputBegan, function(inp, gp)
            if lib._unloaded or gp then return end
            if UIS:GetFocusedTextBox() then return end
            if lib._listeningKey then return end
            if win._visible and inp.KeyCode == Enum.KeyCode.F and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then
                pcall(function() searchBox:CaptureFocus() end)
                return
            end
            local kb = lib.ToggleKeybind
            local keyName = kb and kb.Value or "None"
            if win._keyHintLbl and win._keyHintLbl.Parent then
                win._keyHintLbl.Text = (keyName == "" or keyName == "None") and "" or ("[" .. keyName .. "]")
            end
            if keyName == "None" or keyName == "" then return end
            if inp.KeyCode ~= Enum.KeyCode.Unknown and inp.KeyCode.Name == keyName then
                win:SetVisible(not win._visible)
            end
        end)

        local function selectTab(tabObj)
            if win._activeTab == tabObj then return end
            closeActivePopup()
            hideTip()
            for _, t in ipairs(win._tabs) do
                local on = (t == tabObj)
                t.page.Visible = on
                t.bar.Visible = on
                t.btn.BackgroundColor3 = on and TH.AccentSoft or TH.SideBg
                t.btn.BackgroundTransparency = on and 0.18 or 1
                t.lbl.TextColor3 = on and TH.Text or TH.SubText
                t.lbl.Font = on and F_BOLD or F_MED
                if t.icon then t.icon.setColor(on and TH.Accent or TH.SubText) end
            end
            win._activeTab = tabObj
            topTitle.Text = tabObj.name
        end
        tinsert(lib._accentRefs, {
            fn = function()
                if win._activeTab and win._activeTab.icon then
                    win._activeTab.icon.setColor(TH.Accent)
                end
                if win._activeTab and win._activeTab.btn then
                    win._activeTab.btn.BackgroundColor3 = TH.AccentSoft
                end
            end,
        })
        regThemeFn(function()
            for _, t in ipairs(win._tabs) do
                local on = (t == win._activeTab)
                t.btn.BackgroundColor3 = on and TH.AccentSoft or TH.SideBg
                t.btn.BackgroundTransparency = on and 0.18 or 1
                t.lbl.TextColor3 = on and TH.Text or TH.SubText
                if t.icon then t.icon.setColor(on and TH.Accent or TH.SubText) end
            end
        end)

        do
            local searchGlyph = regTheme(mk("TextLabel", {
                Position = UDim2.fromOffset(6, 0),
                Size = UDim2.fromOffset(14, 26),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 12,
                TextColor3 = TH.Muted,
                Text = "⌕",
                ZIndex = 7,
            }, searchWrap), "TextColor3", "Muted")
            local searchClear = regTheme(mk("TextButton", {
                AnchorPoint = v2(1, 0.5),
                Position = UDim2.new(1, -3, 0.5, 0),
                Size = UDim2.fromOffset(16, 16),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 12,
                TextColor3 = TH.Muted,
                Text = "×",
                Visible = false,
                AutoButtonColor = false,
                ZIndex = 7,
            }, searchWrap), "TextColor3", "Muted")
            local searchPopup = nil
            local searchRows = {}
            local searchHits = {}
            local searchSelIdx = 0

            local function setSearchRowSel(idx)
                searchSelIdx = idx
                for i, r in ipairs(searchRows) do
                    local on = (i == idx)
                    r.btn.BackgroundTransparency = on and 0.12 or 1
                    r.bar.Visible = on
                end
            end

            local function closeSearchPopup()
                if searchPopup then pcall(function() searchPopup:Destroy() end) searchPopup = nil end
                table.clear(searchRows)
                table.clear(searchHits)
                searchSelIdx = 0
                lib._searchPopup = nil
                _disp.searchKey = nil
            end

            local function activateSearchItem(hItem)
                if not hItem then return end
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
                    task.delay(0.85, function()
                        if hItem.cardStroke and hItem.cardStroke.Parent then
                            hItem.cardStroke.Color = TH.Border
                        end
                    end)
                end
                if hItem.ctrl and hItem.ctrl.Parent then
                    local hi = mk("UIStroke", {
                        Color = TH.Accent,
                        Thickness = 1.5,
                        Transparency = 0.08,
                        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
                    }, hItem.ctrl)
                    task.delay(0.85, function()
                        if hi and hi.Parent then hi:Destroy() end
                    end)
                end
                closeSearchPopup()
                pcall(function() searchBox:ReleaseFocus() end)
            end

            local function rankSearch(item, q)
                local tl = string.lower(item.text or "")
                local pos = string.find(tl, q, 1, true)
                if pos == 1 then return 0 end
                if pos and (tl:sub(pos - 1, pos - 1):match("[%s%-%_/(]")) then return 1 end
                if pos then return 2 end
                if string.find(item.lower, q, 1, true) then return 3 end
                return nil
            end

            local function rebuildSearchPopup()
                closeSearchPopup()
                local raw = searchBox.Text or ""
                searchClear.Visible = (#raw > 0)
                local q = string.lower(raw:match("^%s*(.-)%s*$") or "")
                if #q < 2 then return end
                local scored = {}
                for _, item in ipairs(lib._searchItems) do
                    local sc = rankSearch(item, q)
                    if sc ~= nil then
                        scored[#scored + 1] = { item = item, score = sc, len = #(item.text or "") }
                    end
                end
                table.sort(scored, function(a, b)
                    if a.score ~= b.score then return a.score < b.score end
                    return a.len < b.len
                end)
                local sp = searchWrap.AbsolutePosition
                local ss = searchWrap.AbsoluteSize
                local ovPos, ovSize = overlay.AbsolutePosition, overlay.AbsoluteSize
                local curCam = workspace.CurrentCamera
                local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                local maxW = (ovSize.X > 100) and ovSize.X or cvp.X
                local sx = clamp((sp.X - ovPos.X) - 70, 8, max(8, maxW - 268))
                searchPopup = mk("Frame", {
                    Position = UDim2.fromOffset(sx, (sp.Y - ovPos.Y) + ss.Y + 4),
                    Size = UDim2.fromOffset(260, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = TH.DropBg,
                    BackgroundTransparency = 0,
                    Active = true,
                    ZIndex = 75,
                }, overlay)
                lib._searchPopup = searchPopup
                corner(searchPopup, 4)
                themedStroke(searchPopup, "BorderStrong", 1, 0.06)
                pad(searchPopup, 4, 4, 4, 4)
                mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, searchPopup)

                if #scored == 0 then
                    mk("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 28),
                        BackgroundTransparency = 1,
                        Font = F_REG,
                        TextSize = 11,
                        TextColor3 = TH.Muted,
                        Text = "Ничего не найдено",
                        ZIndex = 76,
                    }, searchPopup)
                    _disp.searchKey = function(kc)
                        if kc == Enum.KeyCode.Escape then
                            closeSearchPopup()
                            pcall(function() searchBox:ReleaseFocus() end)
                            return true
                        end
                        return false
                    end
                    return
                end

                local limit = min(8, #scored)
                for i = 1, limit do
                    local hItem = scored[i].item
                    searchHits[i] = hItem
                    local row = mk("TextButton", {
                        Size = UDim2.new(1, 0, 0, 32),
                        BackgroundColor3 = TH.CtrlHover,
                        BackgroundTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        LayoutOrder = i,
                        ZIndex = 76,
                    }, searchPopup)
                    corner(row, 3)
                    local bar = mk("Frame", {
                        Name = "NoPanelBg",
                        AnchorPoint = v2(0, 0.5),
                        Position = UDim2.new(0, 0, 0.5, 0),
                        Size = UDim2.fromOffset(2, 18),
                        BackgroundColor3 = TH.Accent,
                        BorderSizePixel = 0,
                        Visible = false,
                        ZIndex = 77,
                    }, row)
                    regAccent(bar, "BackgroundColor3", "solid")
                    mk("TextLabel", {
                        Position = UDim2.fromOffset(8, 2),
                        Size = UDim2.new(1, -16, 0, 15),
                        BackgroundTransparency = 1,
                        Font = F_MED,
                        TextSize = 12,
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
                        TextColor3 = TH.Muted,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Text = hItem.tab .. " · " .. hItem.group,
                        ZIndex = 77,
                    }, row)
                    searchRows[i] = { btn = row, bar = bar }
                    conn(row.MouseEnter, function()
                        setSearchRowSel(i)
                    end)
                    conn(row.MouseButton1Down, function()
                        activateSearchItem(hItem)
                    end)
                end
                setSearchRowSel(1)
                _disp.searchKey = function(kc)
                    if not (searchPopup and searchPopup.Parent) then return false end
                    if kc == Enum.KeyCode.Down then
                        setSearchRowSel((searchSelIdx % #searchHits) + 1)
                        return true
                    elseif kc == Enum.KeyCode.Up then
                        setSearchRowSel(((searchSelIdx - 2) % #searchHits) + 1)
                        return true
                    elseif kc == Enum.KeyCode.Escape then
                        closeSearchPopup()
                        pcall(function() searchBox:ReleaseFocus() end)
                        return true
                    elseif kc == Enum.KeyCode.Return or kc == Enum.KeyCode.KeypadEnter then
                        if searchHits[searchSelIdx] then
                            activateSearchItem(searchHits[searchSelIdx])
                            return true
                        end
                    end
                    return false
                end
            end

            conn(searchClear.MouseEnter, function() searchClear.TextColor3 = TH.Accent end)
            conn(searchClear.MouseLeave, function() searchClear.TextColor3 = TH.Muted end)
            conn(searchClear.MouseButton1Down, function()
                playUiClick(0.96)
                searchBox.Text = ""
                closeSearchPopup()
            end)
            conn(searchBox.Focused, function()
                searchGlyph.TextColor3 = TH.Accent
                searchStroke.Color = TH.Accent
                searchStroke.Transparency = 0
                tw(searchWrap, 0.09, { Size = UDim2.fromOffset(186, 26) })
                rebuildSearchPopup()
            end)
            conn(searchBox.FocusLost, function(enterPressed)
                searchGlyph.TextColor3 = TH.Muted
                searchStroke.Color = TH.Border
                searchStroke.Transparency = 0.08
                tw(searchWrap, 0.09, { Size = UDim2.fromOffset(154, 26) })
                if enterPressed and searchHits[searchSelIdx] then
                    activateSearchItem(searchHits[searchSelIdx])
                    return
                end
                task.delay(0.14, function()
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

            -- Animated Chibi Eris Mascot inside main (top-left corner of UI)
            local mascotAnchor = mk("TextButton", {
                Name = "NoPanelBg",
                AnchorPoint = v2(0, 0),
                Position = UDim2.new(0, 6, 0, 5),
                Size = UDim2.fromOffset(initChibiSz + 14, initChibiSz + 14),
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                Visible = initChibiOn,
                ZIndex = 24,
            }, main)
            win._mascotAnchor = mascotAnchor
            local mascotScale = mk("UIScale", { Scale = 1 }, mascotAnchor)
            local mascotAura = mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(initChibiSz + 8, initChibiSz + 8),
                BackgroundColor3 = TH.Accent,
                BackgroundTransparency = 0.84,
                BorderSizePixel = 0,
                ZIndex = 24,
            }, mascotAnchor)
            local auraCorner = corner(mascotAura, max(14, floor((initChibiSz + 8) * 0.24)))
            regAccent(mascotAura, "BackgroundColor3", "solid")
            local mascotRig = mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(initChibiSz, initChibiSz),
                BackgroundColor3 = TH.WinBg,
                BackgroundTransparency = 0.12,
                BorderSizePixel = 0,
                ZIndex = 25,
            }, mascotAnchor)
            local rigCorner = corner(mascotRig, max(12, floor(initChibiSz * 0.22)))
            local mascotRingSt = stroke(mascotRig, TH.Accent, 2.2, 0.12)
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
                ZIndex = 25,
            }, mascotRig)
            local chibiPreload2 = mk("ImageLabel", {
                Name = "NoPanelBg",
                Position = UDim2.fromOffset(1, 0),
                Size = UDim2.fromOffset(1, 1),
                BackgroundTransparency = 1,
                ImageTransparency = 0.99,
                Image = "",
                ZIndex = 25,
            }, mascotRig)

            local chibiClip = mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(initChibiSz - 6, initChibiSz - 6),
                BackgroundColor3 = TH.CardBg,
                BackgroundTransparency = 0.08,
                ClipsDescendants = true,
                BorderSizePixel = 0,
                ZIndex = 26,
            }, mascotRig)
            local clipCorner = corner(chibiClip, max(10, floor((initChibiSz - 6) * 0.21)))

            -- Minimal Crimson Eris loading emblem while GIF/art downloads
            local chibiPlaceholder = mk("Frame", {
                Name = "NoPanelBg",
                Size = UDim2.fromScale(1, 1),
                BackgroundColor3 = rgb(32, 12, 18),
                BorderSizePixel = 0,
                ZIndex = 26,
            }, chibiClip)
            local phCorner = corner(chibiPlaceholder, max(10, floor((initChibiSz - 6) * 0.21)))
            regAccent(mk("TextLabel", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 22,
                TextColor3 = TH.Accent,
                Text = "✦",
                ZIndex = 27,
            }, chibiPlaceholder), "TextColor3", "solid")

            -- Real Chibi Eris GIF / Art ImageLabel
            local chibiImg = mk("ImageLabel", {
                Name = "NoPanelBg",
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                ScaleType = Enum.ScaleType.Crop,
                Image = "",
                Visible = false,
                ZIndex = 28,
            }, chibiClip)
            local imgCorner = corner(chibiImg, max(10, floor((initChibiSz - 6) * 0.21)))

            -- 4 Animated Sparkles orbiting Chibi Eris
            local chibiSparks = {}
            for sIdx = 1, 4 do
                local spLbl = mk("TextLabel", {
                    AnchorPoint = v2(0.5, 0.5),
                    Size = UDim2.fromOffset(12, 12),
                    BackgroundTransparency = 1,
                    Font = F_BOLD,
                    TextSize = (sIdx % 2 == 0) and 11 or 9,
                    TextColor3 = (sIdx % 2 == 0) and rgb(255, 205, 130) or TH.Accent,
                    Text = (sIdx == 3) and "♥" or "✦",
                    ZIndex = 29,
                }, mascotAnchor)
                chibiSparks[sIdx] = spLbl
            end

            -- Cute Tsundere Speech Bubble
            local chibiBubble = regTheme(mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(0, 0),
                Position = UDim2.new(1, 6, 0, 4),
                Size = UDim2.fromOffset(164, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundColor3 = TH.DropBg,
                BackgroundTransparency = 0.05,
                Visible = false,
                ZIndex = 30,
            }, mascotAnchor), "BackgroundColor3", "DropBg")
            corner(chibiBubble, 5)
            local bubbleSt = stroke(chibiBubble, TH.Accent, 1.2, 0.14)
            regAccent(bubbleSt, "Color", "solid")
            pad(chibiBubble, 8, 8, 5, 5)
            local chibiQuote = regTheme(mk("TextLabel", {
                Size = UDim2.new(1, 0, 0, 0),
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Font = F_MED,
                TextSize = 11,
                TextColor3 = TH.Text,
                TextWrapped = true,
                Text = "",
                ZIndex = 31,
            }, chibiBubble), "TextColor3", "Text")

            local ERIS_QUOTES = {
                "Хмпф! Чего тыкаешь?!",
                "Я — Великая Эрис Грейрат!",
                "Не смей промахиваться!",
                "Бака... ладно, я помогу!",
                "Выглядит шикарно же?!",
                "Всех разнесём!",
                "Только не пялься слишком долго!",
                "Попробуй только проиграть!",
                "Семь раз отмерь — один ударь!",
                "Что?! Я вовсе не краснею!",
                "Этот режим просто огонь!",
                "Держи темп, а не спи!",
            }
            local quoteToken, hopUntil, quoteIdx = 0, 0, 0
            local chibiAnim = { frames = nil, delays = nil, idx = 1, acc = 0, hovered = false, loading = false, curRef = nil, fadeUntil = 0, fadeTw = nil, preloadGen = 0, sz = initChibiSz }

            local function clampMascotPos()
                local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
                local mw = max(240, main.AbsoluteSize.X / curSc)
                local mh = max(200, main.AbsoluteSize.Y / curSc)
                local aw = (chibiAnim.sz or 84) + 14
                mascotAnchor.Position = UDim2.new(
                    0, clamp(mascotAnchor.Position.X.Offset, 4, max(4, mw - aw - 4)),
                    0, clamp(mascotAnchor.Position.Y.Offset, 4, max(4, mh - aw - 4))
                )
            end
            conn(main:GetPropertyChangedSignal("AbsoluteSize"), clampMascotPos)

            function win:SyncChibiStyle()
                local sz = clamp(tonumber(cfg().UI.ChibiSize) or 84, 64, 128)
                chibiAnim.sz = sz
                mascotAnchor.Size = UDim2.fromOffset(sz + 14, sz + 14)
                mascotAura.Size = UDim2.fromOffset(sz + 8, sz + 8)
                chibiClip.Size = UDim2.fromOffset(sz - 6, sz - 6)
                auraCorner.CornerRadius = UDim.new(0, max(14, floor((sz + 8) * 0.24)))
                rigCorner.CornerRadius = UDim.new(0, max(12, floor(sz * 0.22)))
                local innerRad = UDim.new(0, max(10, floor((sz - 6) * 0.21)))
                clipCorner.CornerRadius = innerRad
                phCorner.CornerRadius = innerRad
                imgCorner.CornerRadius = innerRad
                brandUi.sync(mascotAnchor.Visible, sz)
                clampMascotPos()
            end

            local function sayEris(txt)
                quoteToken += 1
                local qt = quoteToken
                if not txt then
                    quoteIdx = (quoteIdx % #ERIS_QUOTES) + 1
                    txt = ERIS_QUOTES[quoteIdx]
                end
                local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
                local mw = max(240, main.AbsoluteSize.X / curSc)
                local mh = max(200, main.AbsoluteSize.Y / curSc)
                local aw = (chibiAnim.sz or 84) + 14
                local px, py = mascotAnchor.Position.X.Offset, mascotAnchor.Position.Y.Offset
                local openLeft = (px + aw + 174) > mw
                local openUp = py > (mh * 0.65)
                chibiBubble.AnchorPoint = v2(openLeft and 1 or 0, openUp and 1 or 0)
                chibiBubble.Position = UDim2.new(openLeft and 0 or 1, openLeft and -6 or 6, openUp and 1 or 0, openUp and -4 or 4)
                chibiQuote.Text = txt
                chibiBubble.Visible = true
                task.delay(2.5, function()
                    if quoteToken == qt and chibiBubble and chibiBubble.Parent then
                        chibiBubble.Visible = false
                    end
                end)
            end

            local cDrag = false
            conn(mascotAnchor.MouseEnter, function()
                chibiAnim.hovered = true
                if not cDrag then twS(mascotScale, 0.16, Enum.EasingStyle.Back, { Scale = 1.06 }) end
            end)
            conn(mascotAnchor.MouseLeave, function()
                chibiAnim.hovered = false
                if not cDrag then tw(mascotScale, 0.16, { Scale = 1 }) end
            end)
            conn(mascotAnchor.InputBegan, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                    cDrag = true
                    local cMoved = false
                    local cStart = inp.Position
                    local cPosStart = mascotAnchor.Position
                    setActiveDrag({
                        tag = "chibi",
                        onMove = function(mInp)
                            if mInp.UserInputType == Enum.UserInputType.MouseMovement or mInp.UserInputType == Enum.UserInputType.Touch then
                                local d = mInp.Position - cStart
                                if d.Magnitude > 9 then cMoved = true end
                                if cMoved then
                                    local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
                                    local mw = max(240, main.AbsoluteSize.X / curSc)
                                    local mh = max(200, main.AbsoluteSize.Y / curSc)
                                    local aw = (chibiAnim.sz or 84) + 14
                                    mascotAnchor.Position = UDim2.new(
                                        0, clamp(cPosStart.X.Offset + d.X / curSc, 4, max(4, mw - aw - 4)),
                                        0, clamp(cPosStart.Y.Offset + d.Y / curSc, 4, max(4, mh - aw - 4))
                                    )
                                end
                            end
                        end,
                        onEnd = function()
                            cDrag = false
                            if not cMoved then
                                playUiClick(1.22)
                                hopUntil = clock() + 0.44
                                mascotScale.Scale = 0.88
                                twS(mascotScale, 0.18, Enum.EasingStyle.Back, { Scale = chibiAnim.hovered and 1.06 or 1.04 })
                                task.delay(0.18, function()
                                    if mascotScale and mascotScale.Parent and not cDrag then
                                        tw(mascotScale, 0.14, { Scale = chibiAnim.hovered and 1.06 or 1 })
                                    end
                                end)
                                sayEris()
                            end
                        end,
                        onCancel = function()
                            cDrag = false
                        end,
                    })
                elseif inp.UserInputType == Enum.UserInputType.MouseButton2 then
                    playUiClick(1.22)
                    hopUntil = clock() + 0.42
                    sayEris()
                end
            end)

            function win:SetChibiLoading(v)
                chibiAnim.loading = v and true or false
            end
            local function stopChibiFadeTw()
                local ft = chibiAnim.fadeTw
                if ft then
                    chibiAnim.fadeTw = nil
                    pcall(function() ft:Cancel() end)
                end
            end
            function win:SetChibiImage(assetOrList, delays)
                if type(assetOrList) == "table" then
                    local fr = assetOrList.frames or assetOrList
                    local dl = delays or assetOrList.delays
                    if type(fr) == "table" and #fr >= 1 then
                        local changed = (chibiAnim.curRef ~= assetOrList)
                        chibiAnim.curRef = assetOrList
                        chibiAnim.frames = fr
                        chibiAnim.delays = dl
                        chibiAnim.loading = false
                        if changed then
                            stopChibiFadeTw()
                            chibiAnim.idx = 1
                            chibiAnim.acc = 0
                            chibiAnim.preloadGen = (chibiAnim.preloadGen or 0) + 1
                            local pGen = chibiAnim.preloadGen
                            chibiAnim.fadeUntil = clock() + 0.22
                            hopUntil = max(hopUntil, clock() + 0.36)
                            chibiImg.Image = ""
                            chibiImg.ImageTransparency = 0.45
                            chibiImg.Image = fr[1]
                            chibiImg.Visible = true
                            chibiPlaceholder.Visible = false
                            local okTw, ft = pcall(function()
                                local t = TweenSvc:Create(chibiImg, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0 })
                                t:Play()
                                return t
                            end)
                            if okTw then chibiAnim.fadeTw = ft end
                            mascotScale.Scale = 0.88
                            twS(mascotScale, 0.22, Enum.EasingStyle.Back, { Scale = chibiAnim.hovered and 1.06 or 1 })
                            chibiPreload.Image = fr[2] or fr[1]
                            chibiPreload2.Image = fr[3] or fr[2] or fr[1]
                            if #fr > 1 then
                                task.spawn(function()
                                    if chibiAnim.preloadGen ~= pGen then return end
                                    pcall(function()
                                        local cp = game:GetService("ContentProvider")
                                        cp:PreloadAsync(fr)
                                    end)
                                end)
                            end
                        else
                            chibiImg.Image = fr[chibiAnim.idx] or fr[1]
                            chibiImg.Visible = true
                            chibiPlaceholder.Visible = false
                            chibiPreload.Image = fr[2] or fr[1]
                            chibiPreload2.Image = fr[3] or fr[2] or fr[1]
                        end
                        return
                    end
                elseif type(assetOrList) == "string" and assetOrList ~= "" then
                    local changed = (chibiAnim.curRef ~= assetOrList)
                    chibiAnim.curRef = assetOrList
                    chibiAnim.frames = nil
                    chibiAnim.delays = nil
                    chibiAnim.idx = 1
                    chibiAnim.acc = 0
                    chibiAnim.loading = false
                    if changed then
                        stopChibiFadeTw()
                        chibiAnim.preloadGen = (chibiAnim.preloadGen or 0) + 1
                        chibiAnim.fadeUntil = clock() + 0.22
                        chibiImg.Image = ""
                        chibiImg.ImageTransparency = 0.45
                        chibiImg.Image = assetOrList
                        chibiImg.Visible = true
                        chibiPlaceholder.Visible = false
                        local okTw, ft = pcall(function()
                            local t = TweenSvc:Create(chibiImg, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { ImageTransparency = 0 })
                            t:Play()
                            return t
                        end)
                        if okTw then chibiAnim.fadeTw = ft end
                    else
                        chibiImg.Image = assetOrList
                        chibiImg.Visible = true
                        chibiPlaceholder.Visible = false
                    end
                    chibiPreload.Image = ""
                    chibiPreload2.Image = ""
                    return
                end
                stopChibiFadeTw()
                chibiAnim.preloadGen = (chibiAnim.preloadGen or 0) + 1
                chibiAnim.curRef = nil
                chibiAnim.frames = nil
                chibiAnim.delays = nil
                chibiAnim.idx = 1
                chibiAnim.acc = 0
                chibiAnim.fadeUntil = 0
                chibiImg.Image = ""
                chibiImg.ImageTransparency = 0
                chibiImg.Visible = false
                chibiPlaceholder.Visible = true
                chibiPreload.Image = ""
                chibiPreload2.Image = ""
            end
            function win:SetChibiVisible(v)
                local on = v and true or false
                mascotAnchor.Visible = on
                if not on then clearActiveDrag("chibi") end
                brandUi.sync(on, chibiAnim.sz or 84)
            end

            local fxAcc = 0
            conn(RunService.RenderStepped, function(dt)
                if not win._visible then
                    if plexusLayer.Visible then plexusLayer.Visible = false end
                    return
                end
                local fxOn = (cfg().UI.Plexus ~= false)
                if plexusLayer.Visible ~= fxOn then plexusLayer.Visible = fxOn end
                if not mascotAnchor.Visible and not fxOn then return end
                fxAcc += min(dt or 0.016, 0.1)
                if fxAcc < 0.033 then return end
                dt = fxAcc
                fxAcc = 0
                local tUi = clock()
                if mascotAnchor.Visible then
                        local spinSpd = chibiAnim.loading and -180 or (chibiAnim.hovered and -96 or -58)
                        mascotRingGrad.Rotation = (tUi * spinSpd) % 360
                        mascotAura.BackgroundTransparency = chibiAnim.loading and (0.64 + sin(tUi * 8) * 0.14)
                            or (chibiAnim.hovered and 0.72 or (0.82 + sin(tUi * 3.2) * 0.06))
                        if tUi >= (chibiAnim.fadeUntil or 0) then
                            local wantTr = chibiAnim.loading and 0.22 or 0
                            if abs(chibiImg.ImageTransparency - wantTr) > 0.03 then
                                chibiImg.ImageTransparency = wantTr
                            end
                        end
                        local fr = chibiAnim.frames
                        if chibiImg.Visible and fr and #fr > 1 then
                            local dl = chibiAnim.delays
                            local spd = clamp(tonumber(cfg().UI.ChibiSpeed) or 1.0, 0.50, 2.00)
                            chibiAnim.acc += min(dt or 0.016, 0.1) * spd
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
                                local n1 = (chibiAnim.idx % #fr) + 1
                                local n2 = (n1 % #fr) + 1
                                chibiPreload.Image = fr[n1]
                                chibiPreload2.Image = fr[n2]
                            end
                        end
                        local sz = chibiAnim.sz or 84
                        local hopPhase = (tUi < hopUntil) and abs(sin((hopUntil - tUi) * 14)) * 9 or 0
                        local idleBob = sin(tUi * 3.8) * 3.2 - hopPhase
                        local sway = sin(tUi * 2.3) * (chibiAnim.hovered and 5.2 or 3.6)
                        local squash = sin(tUi * 3.8) * 0.026
                        mascotRig.Position = UDim2.new(0.5, 0, 0.5, idleBob)
                        mascotRig.Rotation = sway
                        mascotAura.Position = mascotRig.Position
                        mascotAura.Rotation = sway
                        if tUi >= hopUntil then
                            mascotRig.Size = UDim2.fromOffset(sz * (1 - squash * 0.6), sz * (1 + squash))
                        else
                            mascotRig.Size = UDim2.fromOffset(sz, sz)
                        end
                        local orbitR = (sz * 0.56)
                        local orbitRate = chibiAnim.loading and 3.4 or 1.9
                        for sIdx = 1, 4 do
                            local sp = chibiSparks[sIdx]
                            local ang = tUi * orbitRate + sIdx * 1.57
                            local rx = orbitR + sin(tUi * 2.4 + sIdx) * 4
                            local ry = orbitR + cos(tUi * 2.1 + sIdx) * 4
                            sp.Position = UDim2.new(0.5, cos(ang) * rx, 0.5, sin(ang) * ry + idleBob * 0.4)
                            sp.TextTransparency = 0.14 + (sin(tUi * 4.5 + sIdx * 1.4) + 1) * 0.32
                            sp.TextColor3 = (sIdx % 2 == 0) and rgb(255, 205, 130) or TH.Accent
                        end
                end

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
                    BackgroundColor3 = TH.CtrlHover,
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 6,
                }, parentContainer), "BackgroundColor3", "CtrlHover")
                corner(row, 4)
                pad(row, 5, 5, 3, 3)
                mk("UISizeConstraint", { MinSize = v2(0, 26) }, row)
                local lbl = mk("TextLabel", {
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, -38, 0, 19),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = F_MED,
                    TextSize = 13,
                    TextColor3 = TH.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextWrapped = true,
                    Text = tostring(o.Text or idx),
                    ZIndex = 7,
                }, row)
                local sw = mk("Frame", {
                    AnchorPoint = v2(1, 0.5),
                    Position = UDim2.new(1, 0, 0.5, 0),
                    Size = UDim2.fromOffset(30, 15),
                    BackgroundColor3 = val and TH.AccentSoft or TH.CtrlBg,
                    BorderSizePixel = 0,
                    ZIndex = 7,
                }, row)
                corner(sw, 99)
                local swSt = stroke(sw, val and TH.Accent or TH.BorderStrong, 1, 0)
                local knob = mk("Frame", {
                    AnchorPoint = v2(0, 0.5),
                    Position = UDim2.new(0, val and 17 or 2, 0.5, 0),
                    Size = UDim2.fromOffset(11, 11),
                    BackgroundColor3 = val and WHITE or TH.SubText,
                    BorderSizePixel = 0,
                    ZIndex = 8,
                }, sw)
                corner(knob, 99)

                local obj = { Value = val, _cbs = {} }
                local function refresh(animate)
                    local swCol = obj.Value and TH.AccentSoft or TH.CtrlBg
                    local stCol = obj.Value and TH.Accent or TH.BorderStrong
                    local knPos = UDim2.new(0, obj.Value and 17 or 2, 0.5, 0)
                    local knCol = obj.Value and WHITE or TH.SubText
                    local txCol = obj.Value and TH.Text or TH.SubText
                    if animate then
                        tw(sw, 0.10, { BackgroundColor3 = swCol })
                        tw(swSt, 0.10, { Color = stCol })
                        tw(knob, 0.11, { Position = knPos, BackgroundColor3 = knCol })
                        tw(lbl, 0.10, { TextColor3 = txCol })
                    else
                        sw.BackgroundColor3 = swCol
                        swSt.Color = stCol
                        knob.Position = knPos
                        knob.BackgroundColor3 = knCol
                        lbl.TextColor3 = txCol
                    end
                end
                tinsert(lib._accentRefs, {
                    fn = function()
                        if sw and sw.Parent then
                            sw.BackgroundColor3 = obj.Value and TH.AccentSoft or TH.CtrlBg
                            swSt.Color = obj.Value and TH.Accent or TH.BorderStrong
                        end
                    end,
                })
                regThemeFn(function() refresh(false) end)

                function obj:OnChanged(fn) tinsert(obj._cbs, fn) end
                function obj:SetValue(nv)
                    nv = nv and true or false
                    if obj.Value == nv then return end
                    obj.Value = nv
                    refresh(true)
                    if o.Callback then o.Callback(nv) end
                    for _, fn in ipairs(obj._cbs) do pcall(fn, nv) end
                end
                conn(row.MouseEnter, function() tw(row, 0.08, { BackgroundTransparency = 0.55 }) end)
                conn(row.MouseLeave, function() tw(row, 0.08, { BackgroundTransparency = 1 }) end)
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
                local rnd = max(0, floor(tonumber(o.Rounding) or 0))
                local mult = 10 ^ rnd
                local step = (rnd > 0) and (1 / mult) or 1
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
                    Size = UDim2.new(1, -62, 0, 17),
                    BackgroundTransparency = 1,
                    Font = F_MED,
                    TextSize = 13,
                    TextColor3 = TH.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = tostring(o.Text or idx),
                    ZIndex = 7,
                }, wrap), "TextColor3", "Text")
                local valBox = regTheme(regTheme(regTheme(mk("TextBox", {
                    AnchorPoint = v2(1, 0),
                    Position = UDim2.new(1, -2, 0, 0),
                    Size = UDim2.fromOffset(54, 18),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    Font = F_MONO,
                    TextSize = 11,
                    TextColor3 = TH.SubText,
                    Text = fmtVal(val),
                    ClearTextOnFocus = false,
                    ZIndex = 7,
                }, wrap), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha"), "TextColor3", "SubText")
                corner(valBox, 3)
                local valBoxStroke = themedStroke(valBox, "Border", 1, 0.08)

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
                    Size = UDim2.new(1, 0, 0, 4),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    BorderSizePixel = 0,
                    ZIndex = 7,
                }, hit), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha")
                corner(track, 2)
                themedStroke(track, "Border", 1, 0.14)
                local fill = mk("Frame", {
                    Name = "NoPanelBg",
                    Size = UDim2.fromScale(0, 1),
                    BackgroundColor3 = TH.Accent,
                    BorderSizePixel = 0,
                    ZIndex = 8,
                }, track)
                corner(fill, 2)
                regAccent(fill, "BackgroundColor3", "solid")
                local knob = mk("Frame", {
                    AnchorPoint = v2(0.5, 0.5),
                    Position = UDim2.fromScale(0, 0.5),
                    Size = UDim2.fromOffset(10, 10),
                    BackgroundColor3 = TH.Text,
                    BorderSizePixel = 0,
                    ZIndex = 9,
                }, track)
                corner(knob, 99)
                local knobSt = stroke(knob, TH.Accent, 1.5, 0.05)
                regAccent(knobSt, "Color", "solid")
                regThemeFn(function()
                    if knob and knob.Parent then knob.BackgroundColor3 = TH.Text end
                end)

                local obj = { Value = val, Min = mn, Max = mx, _cbs = {} }
                local function applyVisual(instant)
                    local p = (mx > mn) and clamp((obj.Value - mn) / (mx - mn), 0, 1) or 0
                    local fs, kp = UDim2.fromScale(p, 1), UDim2.fromScale(p, 0.5)
                    if instant then
                        fill.Size = fs
                        knob.Position = kp
                    else
                        tw(fill, 0.07, { Size = fs })
                        tw(knob, 0.07, { Position = kp })
                    end
                    valBox.Text = fmtVal(obj.Value)
                end

                local dragging = false
                function obj:OnChanged(fn) tinsert(obj._cbs, fn) end
                function obj:SetValue(nv, instant)
                    local raw = nv
                    if type(raw) == "string" then
                        raw = raw:gsub(",", "."):match("%-?%d+%.?%d*")
                    end
                    local num = tonumber(raw)
                    if not num or num ~= num then
                        applyVisual(true)
                        return
                    end
                    num = clamp(floor(num * mult + 0.5) / mult, mn, mx)
                    if obj.Value == num then
                        applyVisual(instant or dragging)
                        return
                    end
                    obj.Value = num
                    applyVisual(instant or dragging)
                    if o.Callback then o.Callback(num) end
                    for _, fn in ipairs(obj._cbs) do pcall(fn, num) end
                end

                local function setFocusStyle(active)
                    valBoxStroke.Color = active and TH.Accent or TH.Border
                    valBox.TextColor3 = active and TH.Text or TH.SubText
                    knob.Size = active and UDim2.fromOffset(12, 12) or UDim2.fromOffset(10, 10)
                end
                local function updateFromX(px, fine)
                    local ax, aw = track.AbsolutePosition.X, max(1, track.AbsoluteSize.X)
                    local p = clamp((px - ax) / aw, 0, 1)
                    local nextVal = mn + (mx - mn) * p
                    if fine then
                        local curP = (mx > mn) and ((obj.Value - mn) / (mx - mn)) or 0
                        nextVal = mn + (mx - mn) * clamp(curP + (p - curP) * 0.2, 0, 1)
                    end
                    obj:SetValue(nextVal, true)
                end

                local hovering = false
                conn(hit.MouseEnter, function()
                    hovering = true
                    if not dragging then knob.Size = UDim2.fromOffset(11, 11) end
                end)
                conn(hit.MouseLeave, function()
                    hovering = false
                    if not dragging then knob.Size = UDim2.fromOffset(10, 10) end
                end)
                conn(hit.InputBegan, function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                        dragging = true
                        setFocusStyle(true)
                        updateFromX(inp.Position.X, false)
                        setActiveDrag({
                            tag = "slider",
                            onMove = function(mInp)
                                if not (hit.Parent and win._visible) then
                                    clearActiveDrag("slider")
                                    return
                                end
                                if mInp.UserInputType == Enum.UserInputType.MouseMovement or mInp.UserInputType == Enum.UserInputType.Touch then
                                    local fine = UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)
                                    updateFromX(mInp.Position.X, fine)
                                end
                            end,
                            onEnd = function()
                                dragging = false
                                setFocusStyle(false)
                            end,
                            onCancel = function()
                                dragging = false
                                setFocusStyle(false)
                            end,
                        })
                    end
                end)
                conn(hit.InputChanged, function(inp)
                    if hovering and inp.UserInputType == Enum.UserInputType.MouseWheel then
                        local dir = (inp.Position.Z > 0) and 1 or -1
                        local fine = UIS:IsKeyDown(Enum.KeyCode.LeftShift) or UIS:IsKeyDown(Enum.KeyCode.RightShift)
                        local delta = fine and step or max(step, floor(((mx - mn) / 40) * mult + 0.5) / mult)
                        obj:SetValue(obj.Value + dir * delta, true)
                    end
                end)
                conn(valBox.Focused, function()
                    valBoxStroke.Color = TH.Accent
                    valBox.TextColor3 = TH.Text
                end)
                conn(valBox.FocusLost, function()
                    valBoxStroke.Color = TH.Border
                    valBox.TextColor3 = TH.SubText
                    obj:SetValue(valBox.Text, false)
                end)
                bindTooltip(wrap, o.Tooltip)
                applyVisual(true)
                lib.Options[idx] = obj
                regS(o.Text, o.Tooltip, wrap)
                return obj
            end

            function box:AddDropdown(idx, o)
                o = o or {}
                local vals = o.Values or {}
                local val = o.Default ~= nil and o.Default or vals[1] or ""
                local wrap = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 43),
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                }, parentContainer)
                regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(2, 0),
                    Size = UDim2.new(1, -4, 0, 17),
                    BackgroundTransparency = 1,
                    Font = F_MED,
                    TextSize = 13,
                    TextColor3 = TH.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = tostring(o.Text or idx),
                    ZIndex = 7,
                }, wrap), "TextColor3", "Text")
                local btn = regTheme(regTheme(mk("TextButton", {
                    Position = UDim2.fromOffset(2, 18),
                    Size = UDim2.new(1, -4, 0, 25),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 7,
                }, wrap), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha")
                corner(btn, 4)
                local bStroke = themedStroke(btn, "Border", 1, 0.08)
                local valLbl = regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(8, 0),
                    Size = UDim2.new(1, -26, 1, 0),
                    BackgroundTransparency = 1,
                    Font = F_REG,
                    TextSize = 12,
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
                    bStroke.Color = TH.BorderStrong
                    btn.BackgroundColor3 = TH.CtrlHover
                    btn.BackgroundTransparency = 0
                end)
                conn(btn.MouseLeave, function()
                    bStroke.Color = TH.Border
                    btn.BackgroundColor3 = TH.CtrlBg
                    btn.BackgroundTransparency = TH.CtrlAlpha
                end)
                conn(btn.MouseButton1Click, function()
                    if activePopup and activePopup.Name == "Drop_" .. idx then
                        closeActivePopup()
                        return
                    end
                    closeActivePopup()
                    playUiClick(1.04)

                    local bp, bs = btn.AbsolutePosition, btn.AbsoluteSize
                    local ovPos, ovSize = overlay.AbsolutePosition, overlay.AbsoluteSize
                    local curCam = workspace.CurrentCamera
                    local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                    local maxW = (ovSize.X > 100) and ovSize.X or cvp.X
                    local maxH = (ovSize.Y > 100) and ovSize.Y or cvp.Y
                    local relX, relY = bp.X - ovPos.X, bp.Y - ovPos.Y

                    local itemH, gap, padY = 23, 2, 8
                    local cnt = #obj.Values
                    local hasSearch = (cnt >= 7)
                    local topOff = hasSearch and 28 or 0
                    local maxListH = clamp(floor(maxH * 0.42), 140, 280)
                    local function calcHeight(visibleCnt)
                        local ch = max(itemH + padY, visibleCnt * itemH + max(0, visibleCnt - 1) * gap + padY)
                        local lh = clamp(ch + topOff, 31 + topOff, maxListH)
                        return ch, lh, (ch > (lh - topOff) + 1)
                    end
                    local totalCanvasH, listH, scrollable = calcHeight(cnt)
                    local px = clamp(relX, 6, max(6, maxW - bs.X - 6))
                    local openUp = (relY + bs.Y + 4 + listH > maxH - 8) and (relY - listH - 4 >= 8)
                    local py = openUp and (relY - listH - 4) or (relY + bs.Y + 4)
                    if not openUp and py + listH > maxH - 8 then
                        listH = max(64, maxH - py - 8)
                        scrollable = (totalCanvasH > (listH - topOff) + 1)
                    end

                    local pop = mk("Frame", {
                        Name = "Drop_" .. idx,
                        Position = UDim2.fromOffset(px, py),
                        Size = UDim2.fromOffset(bs.X, listH),
                        BackgroundColor3 = TH.DropBg,
                        BackgroundTransparency = 0,
                        Active = true,
                        ClipsDescendants = true,
                        ZIndex = 76,
                    }, overlay)
                    corner(pop, 4)
                    themedStroke(pop, "BorderStrong", 1, 0)
                    arrowLbl.Rotation = 180
                    popupBackdrop.Visible = true
                    activePopup = pop
                    activePopupTrigger = btn
                    openedPopupAt = clock()
                    closePopupFn = function()
                        if arrowLbl and arrowLbl.Parent then arrowLbl.Rotation = 0 end
                    end

                    local scroll = mk("ScrollingFrame", {
                        Position = UDim2.fromOffset(0, topOff),
                        Size = UDim2.new(1, 0, 1, -topOff),
                        BackgroundTransparency = 1,
                        Active = true,
                        ScrollingEnabled = scrollable,
                        ScrollingDirection = Enum.ScrollingDirection.Y,
                        ElasticBehavior = Enum.ElasticBehavior.Never,
                        ScrollBarThickness = scrollable and 3 or 0,
                        ScrollBarImageColor3 = TH.BorderStrong,
                        CanvasSize = UDim2.fromOffset(0, totalCanvasH),
                        AutomaticCanvasSize = Enum.AutomaticSize.None,
                        BorderSizePixel = 0,
                        ClipsDescendants = true,
                        ZIndex = 76,
                    }, pop)
                    pad(scroll, 4, scrollable and 8 or 4, 4, 4)
                    mk("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

                    local emptyLbl = mk("TextLabel", {
                        Size = UDim2.new(1, 0, 0, itemH),
                        BackgroundTransparency = 1,
                        Font = F_REG,
                        TextSize = 11,
                        TextColor3 = TH.Muted,
                        Text = "Ничего не найдено",
                        Visible = (cnt == 0),
                        LayoutOrder = 99999,
                        ZIndex = 77,
                    }, scroll)

                    local optRows = {}
                    local function selectValue(vItem)
                        playUiClick(1.10)
                        obj:SetValue(vItem)
                        closeActivePopup()
                    end

                    local curIdx = 1
                    for iVal, vItem in ipairs(obj.Values) do
                        local isCur = (vItem == obj.Value)
                        if isCur then curIdx = iVal end
                        local opt = mk("TextButton", {
                            Size = UDim2.new(1, 0, 0, itemH),
                            BackgroundColor3 = isCur and TH.AccentSoft or TH.CtrlHover,
                            BackgroundTransparency = isCur and 0.14 or 1,
                            Text = "",
                            AutoButtonColor = false,
                            LayoutOrder = iVal,
                            ZIndex = 77,
                        }, scroll)
                        corner(opt, 3)
                        if isCur then
                            mk("Frame", {
                                AnchorPoint = v2(0, 0.5),
                                Position = UDim2.new(0, 0, 0.5, 0),
                                Size = UDim2.fromOffset(2, itemH - 8),
                                BackgroundColor3 = TH.Accent,
                                BorderSizePixel = 0,
                                ZIndex = 78,
                            }, opt)
                        end
                        mk("TextLabel", {
                            Position = UDim2.fromOffset(8, 0),
                            Size = UDim2.new(1, -12, 1, 0),
                            BackgroundTransparency = 1,
                            Font = isCur and F_BOLD or F_REG,
                            TextSize = 12,
                            TextColor3 = isCur and TH.Text or TH.SubText,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            Text = tostring(vItem),
                            ZIndex = 78,
                        }, opt)
                        tinsert(optRows, { btn = opt, val = vItem, low = string.lower(tostring(vItem)) })

                        local pressPos = nil
                        opt.MouseEnter:Connect(function()
                            if vItem ~= obj.Value then opt.BackgroundTransparency = 0.25 end
                        end)
                        opt.MouseLeave:Connect(function()
                            if vItem ~= obj.Value then opt.BackgroundTransparency = 1 end
                            pressPos = nil
                        end)
                        opt.InputBegan:Connect(function(inp)
                            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                                pressPos = inp.Position
                            end
                        end)
                        opt.InputEnded:Connect(function(inp)
                            if pressPos and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
                                local moved = (inp.Position - pressPos).Magnitude
                                pressPos = nil
                                if moved <= 6 then selectValue(vItem) end
                            end
                        end)
                    end

                    if hasSearch then
                        local sWrap = mk("Frame", {
                            Position = UDim2.fromOffset(4, 4),
                            Size = UDim2.new(1, -8, 0, 22),
                            BackgroundColor3 = TH.CtrlBg,
                            ZIndex = 77,
                        }, pop)
                        corner(sWrap, 3)
                        local sSt = themedStroke(sWrap, "Border", 1, 0.10)
                        local sInp = mk("TextBox", {
                            Position = UDim2.fromOffset(7, 0),
                            Size = UDim2.new(1, -14, 1, 0),
                            BackgroundTransparency = 1,
                            Font = F_REG,
                            TextSize = 11,
                            TextColor3 = TH.Text,
                            PlaceholderColor3 = TH.Muted,
                            PlaceholderText = "Фильтр...",
                            Text = "",
                            ClearTextOnFocus = false,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            ZIndex = 78,
                        }, sWrap)
                        sInp.Focused:Connect(function() sSt.Color = TH.Accent end)
                        sInp.FocusLost:Connect(function(enterPressed)
                            sSt.Color = TH.Border
                            if enterPressed then
                                for _, r in ipairs(optRows) do
                                    if r.btn.Visible then
                                        selectValue(r.val)
                                        break
                                    end
                                end
                            end
                        end)
                        sInp:GetPropertyChangedSignal("Text"):Connect(function()
                            local fq = string.lower((sInp.Text or ""):match("^%s*(.-)%s*$") or "")
                            local visCount = 0
                            for _, r in ipairs(optRows) do
                                local m = (fq == "" or string.find(r.low, fq, 1, true) ~= nil)
                                r.btn.Visible = m
                                if m then visCount += 1 end
                            end
                            emptyLbl.Visible = (visCount == 0)
                            local newCH, newLH, newScr = calcHeight(max(1, visCount))
                            scroll.CanvasSize = UDim2.fromOffset(0, newCH)
                            scroll.CanvasPosition = v2(0, 0)
                            scroll.ScrollingEnabled = newScr
                            scroll.ScrollBarThickness = newScr and 3 or 0
                            local nextY = openUp and (relY - newLH - 4) or py
                            pop.Position = UDim2.fromOffset(px, nextY)
                            pop.Size = UDim2.fromOffset(bs.X, newLH)
                        end)
                    end

                    if scrollable and curIdx > 1 then
                        local targetY = clamp((curIdx - 2) * (itemH + gap), 0, max(0, totalCanvasH - (listH - topOff)))
                        scroll.CanvasPosition = v2(0, targetY)
                    end
                end)
                bindTooltip(wrap, o.Tooltip)
                lib.Options[idx] = obj
                regS(o.Text, o.Tooltip, wrap)
                return obj
            end

            local function attachInputSuggest(o, tbWrap, tb, obj)
                if type(o.GetSuggestions) ~= "function" then return end
                tb.Size = UDim2.new(1, -32, 1, 0)
                local dropBtn = regTheme(mk("TextButton", {
                    AnchorPoint = v2(1, 0.5),
                    Position = UDim2.new(1, -4, 0.5, 0),
                    Size = UDim2.fromOffset(20, 20),
                    BackgroundTransparency = 1,
                    Font = F_BOLD,
                    TextSize = 11,
                    TextColor3 = TH.SubText,
                    Text = "▾",
                    AutoButtonColor = false,
                    ZIndex = 9,
                }, tbWrap), "TextColor3", "SubText")

                local suggestPop = nil
                local suggestRows = {}
                local suggestItems = {}
                local suggestSel = 0
                local ignoreChange = false
                local debounceGen = 0

                local function setSuggestSel(i)
                    suggestSel = i
                    for idxR, r in ipairs(suggestRows) do
                        local on = (idxR == i)
                        r.btn.BackgroundTransparency = on and 0.14 or 1
                        r.bar.Visible = on
                    end
                end

                local function closeSuggest()
                    debounceGen += 1
                    local prev = suggestPop
                    if prev then
                        pcall(function() prev:Destroy() end)
                        suggestPop = nil
                    end
                    table.clear(suggestRows)
                    table.clear(suggestItems)
                    suggestSel = 0
                    if lib._inputPopup == prev or (lib._inputPopup and not lib._inputPopup.Parent) then
                        lib._inputPopup = nil
                    end
                    if lib._closeInputPopup == closeSuggest then
                        lib._closeInputPopup = nil
                        _disp.suggestClose = nil
                        _disp.suggestCheck = nil
                        _disp.suggestKey = nil
                    end
                    if dropBtn and dropBtn.Parent then dropBtn.Rotation = 0 end
                end

                local function pickSuggest(it)
                    if not it then return end
                    playUiClick(1.10)
                    ignoreChange = true
                    obj:SetValue(it.insertText)
                    ignoreChange = false
                    closeSuggest()
                end

                local function rebuildSuggest()
                    closeSuggest()
                    local res = o.GetSuggestions(tb.Text)
                    if not res then return end
                    local items = res.items or {}
                    local sp, ss = tbWrap.AbsolutePosition, tbWrap.AbsoluteSize
                    local ovPos, ovSize = overlay.AbsolutePosition, overlay.AbsoluteSize
                    local curCam = workspace.CurrentCamera
                    local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                    local maxW = (ovSize.X > 100) and ovSize.X or cvp.X
                    local maxH = (ovSize.Y > 100) and ovSize.Y or cvp.Y
                    local relX = sp.X - ovPos.X
                    local relY = sp.Y - ovPos.Y
                    local rowCnt = min(8, #items)
                    local estH = 22 + rowCnt * 25 + max(0, rowCnt - 1) * 2 + 8
                    local px = clamp(relX, 6, max(6, maxW - ss.X - 6))
                    local py = relY + ss.Y + 4
                    if py + estH > maxH - 8 and (relY - estH - 4) >= 8 then
                        py = relY - estH - 4
                    end

                    suggestPop = mk("Frame", {
                        Name = "InputSuggest",
                        Position = UDim2.fromOffset(px, py),
                        Size = UDim2.fromOffset(ss.X, estH),
                        BackgroundColor3 = TH.DropBg,
                        BackgroundTransparency = 0,
                        Active = true,
                        ClipsDescendants = true,
                        ZIndex = 76,
                    }, overlay)
                    lib._inputPopup = suggestPop
                    lib._closeInputPopup = closeSuggest
                    _disp.suggestClose = closeSuggest
                    _disp.suggestCheck = function(mp)
                        if suggestPop and suggestPop.Parent then
                            if not pointInGui(suggestPop, mp) and not pointInGui(tbWrap, mp) then
                                closeSuggest()
                            end
                        end
                    end
                    _disp.suggestKey = function(kc)
                        if not (suggestPop and suggestPop.Parent) then return false end
                        if kc == Enum.KeyCode.Escape then
                            closeSuggest()
                            return true
                        elseif #suggestItems > 0 and kc == Enum.KeyCode.Down then
                            setSuggestSel((suggestSel % #suggestItems) + 1)
                            return true
                        elseif #suggestItems > 0 and kc == Enum.KeyCode.Up then
                            setSuggestSel(((suggestSel - 2) % #suggestItems) + 1)
                            return true
                        elseif #suggestItems > 0 and (kc == Enum.KeyCode.Return or kc == Enum.KeyCode.KeypadEnter) and suggestItems[suggestSel] then
                            pickSuggest(suggestItems[suggestSel])
                            return true
                        end
                        return false
                    end
                    corner(suggestPop, 4)
                    themedStroke(suggestPop, "BorderStrong", 1, 0.06)
                    pad(suggestPop, 4, 4, 4, 4)
                    mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, suggestPop)
                    if dropBtn and dropBtn.Parent then dropBtn.Rotation = 180 end

                    local hdrText
                    if res.scanning and #items == 0 then
                        hdrText = "Сканирование..."
                    elseif #items == 0 then
                        hdrText = (res.query and res.query ~= "") and "Совпадений нет" or "Пусто"
                    else
                        hdrText = string.format("Подсказки (%d)", res.totalCatalog or #items)
                    end
                    regTheme(mk("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 16),
                        BackgroundTransparency = 1,
                        Font = F_REG,
                        TextSize = 10,
                        TextColor3 = TH.Muted,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        Text = "  " .. hdrText,
                        LayoutOrder = 0,
                        ZIndex = 77,
                    }, suggestPop), "TextColor3", "Muted")

                    for i = 1, rowCnt do
                        local it = items[i]
                        suggestItems[i] = it
                        local row = mk("TextButton", {
                            Size = UDim2.new(1, 0, 0, 25),
                            BackgroundColor3 = TH.CtrlHover,
                            BackgroundTransparency = 1,
                            Text = "",
                            AutoButtonColor = false,
                            LayoutOrder = i,
                            ZIndex = 77,
                        }, suggestPop)
                        corner(row, 3)
                        local bar = mk("Frame", {
                            Name = "NoPanelBg",
                            AnchorPoint = v2(0, 0.5),
                            Position = UDim2.new(0, 0, 0.5, 0),
                            Size = UDim2.fromOffset(2, 14),
                            BackgroundColor3 = TH.Accent,
                            BorderSizePixel = 0,
                            Visible = false,
                            ZIndex = 78,
                        }, row)
                        regAccent(bar, "BackgroundColor3", "solid")
                        regTheme(mk("TextLabel", {
                            Position = UDim2.fromOffset(8, 0),
                            Size = UDim2.new(1, -86, 1, 0),
                            BackgroundTransparency = 1,
                            Font = F_MED,
                            TextSize = 12,
                            TextColor3 = TH.Text,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            Text = tostring(it.name),
                            ZIndex = 78,
                        }, row), "TextColor3", "Text")
                        regTheme(mk("TextLabel", {
                            AnchorPoint = v2(1, 0),
                            Position = UDim2.new(1, -6, 0, 0),
                            Size = UDim2.fromOffset(74, 25),
                            BackgroundTransparency = 1,
                            Font = F_MONO,
                            TextSize = 10,
                            TextColor3 = TH.Muted,
                            TextXAlignment = Enum.TextXAlignment.Right,
                            Text = (it.kind == "Model" and "M · " or "") .. "×" .. tostring(it.count or 1),
                            ZIndex = 78,
                        }, row), "TextColor3", "Muted")
                        suggestRows[i] = { btn = row, bar = bar }
                        conn(row.MouseEnter, function() setSuggestSel(i) end)
                        conn(row.MouseButton1Down, function() pickSuggest(it) end)
                    end
                    if rowCnt > 0 then setSuggestSel(1) end
                end

                function obj:RefreshSuggestions()
                    if suggestPop and suggestPop.Parent then
                        rebuildSuggest()
                    end
                end

                conn(dropBtn.MouseEnter, function() dropBtn.TextColor3 = TH.Accent end)
                conn(dropBtn.MouseLeave, function() dropBtn.TextColor3 = TH.SubText end)
                conn(dropBtn.MouseButton1Down, function()
                    playUiClick(1.04)
                    if suggestPop and suggestPop.Parent then
                        closeSuggest()
                    else
                        closeActivePopup()
                        rebuildSuggest()
                        pcall(function() tb:CaptureFocus() end)
                    end
                end)
                conn(tb.Focused, function()
                    if activePopup then
                        popupBackdrop.Visible = false
                        if closePopupFn then pcall(closePopupFn) end
                        pcall(function() activePopup:Destroy() end)
                        activePopup, activePopupTrigger, closePopupFn = nil, nil, nil
                    end
                    rebuildSuggest()
                end)
                conn(tb:GetPropertyChangedSignal("Text"), function()
                    if ignoreChange then return end
                    if tb:IsFocused() then
                        rebuildSuggest()
                        if type(o.OnLiveChange) == "function" then
                            debounceGen += 1
                            local g = debounceGen
                            local curTxt = tb.Text
                            task.delay(0.28, function()
                                if not lib._unloaded and g == debounceGen and tb and tb.Parent then
                                    obj.Value = curTxt
                                    if o.Callback then o.Callback(curTxt) end
                                    for _, fn in ipairs(obj._cbs) do pcall(fn, curTxt) end
                                    pcall(o.OnLiveChange, curTxt)
                                end
                            end)
                        end
                    end
                end)
                conn(tb.FocusLost, function()
                    debounceGen += 1
                    task.delay(0.14, function()
                        if tb and not tb:IsFocused() then closeSuggest() end
                    end)
                end)
                conn(tbWrap.AncestryChanged, function()
                    if not tbWrap.Parent then closeSuggest() end
                end)
            end

            function box:AddInput(idx, o)
                o = o or {}
                local val = tostring(o.Default or "")
                local wrap = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 44),
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                }, parentContainer)
                regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(2, 0),
                    Size = UDim2.new(1, -4, 0, 17),
                    BackgroundTransparency = 1,
                    Font = F_MED,
                    TextSize = 13,
                    TextColor3 = TH.Text,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = tostring(o.Text or idx),
                    ZIndex = 7,
                }, wrap), "TextColor3", "Text")
                local tbWrap = regTheme(regTheme(mk("Frame", {
                    Position = UDim2.fromOffset(2, 18),
                    Size = UDim2.new(1, -4, 0, 26),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    ZIndex = 7,
                }, wrap), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha")
                corner(tbWrap, 4)
                local tStroke = themedStroke(tbWrap, "Border", 1, 0.08)
                local tb = regTheme(regTheme(mk("TextBox", {
                    Position = UDim2.fromOffset(9, 0),
                    Size = UDim2.new(1, -18, 1, 0),
                    BackgroundTransparency = 1,
                    Font = F_REG,
                    TextSize = 12,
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
                conn(tbWrap.MouseEnter, function()
                    if not tb:IsFocused() then tStroke.Color = TH.BorderStrong; tStroke.Transparency = 0.04 end
                end)
                conn(tbWrap.MouseLeave, function()
                    if not tb:IsFocused() then tStroke.Color = TH.Border; tStroke.Transparency = 0.08 end
                end)
                conn(tb.Focused, function() tStroke.Color = TH.Accent; tStroke.Transparency = 0 end)
                conn(tb.FocusLost, function()
                    tStroke.Color = TH.Border; tStroke.Transparency = 0.08
                    if o.Finished ~= false then obj:SetValue(tb.Text) end
                end)
                if o.Finished == false then
                    conn(tb:GetPropertyChangedSignal("Text"), function()
                        obj:SetValue(tb.Text)
                    end)
                end
                attachInputSuggest(o, tbWrap, tb, obj)
                bindTooltip(wrap, o.Tooltip)
                lib.Options[idx] = obj
                regS(o.Text, o.Tooltip, wrap)
                return obj
            end

            function box:AddButton(o)
                o = o or {}
                local btn = regTheme(regTheme(regTheme(mk("TextButton", {
                    Size = UDim2.new(1, 0, 0, 27),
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
                corner(btn, 4)
                local st = themedStroke(btn, "Border", 1, 0.08)
                conn(btn.MouseEnter, function()
                    btn.BackgroundColor3 = TH.CtrlHover
                    btn.BackgroundTransparency = 0
                    st.Color = TH.BorderStrong
                end)
                conn(btn.MouseLeave, function()
                    btn.BackgroundColor3 = TH.CtrlBg
                    btn.BackgroundTransparency = TH.CtrlAlpha
                    st.Color = TH.Border
                end)
                conn(btn.MouseButton1Down, function()
                    st.Color = TH.Accent
                end)
                conn(btn.MouseButton1Up, function()
                    st.Color = TH.BorderStrong
                end)
                conn(btn.MouseButton1Click, function()
                    playUiClick(1.06)
                    if o.Func then o.Func() end
                end)
                bindTooltip(btn, o.Tooltip)
                regS(o.Text, o.Tooltip, btn)
                return btn
            end

            function box:AddLabel(text, doesWrap)
                local row = mk("Frame", {
                    Size = UDim2.new(1, 0, 0, 21),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                }, parentContainer)
                local lbl = regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(2, 1),
                    Size = UDim2.new(1, -4, 0, 19),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Font = doesWrap and F_REG or F_MED,
                    TextSize = doesWrap and 12 or 13,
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
                    corner(swatch, 3)
                    local swStroke = themedStroke(swatch, "BorderStrong", 1, 0.10)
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

                    local defaultCol = co.Default or WHITE
                    conn(swatch.MouseButton1Click, function()
                        playUiClick(1.04)
                        if activePopup and activePopup.Name == "Col_" .. idx then
                            closeActivePopup()
                            return
                        end
                        closeActivePopup()
                        local oldCol = cObj.Value
                        local popW, popH = 216, 224
                        local sp, ss = swatch.AbsolutePosition, swatch.AbsoluteSize
                        local ovPos, ovSize = overlay.AbsolutePosition, overlay.AbsoluteSize
                        local curCam = workspace.CurrentCamera
                        local cvp = curCam and curCam.ViewportSize or v2(1280, 720)
                        local maxW = (ovSize.X > 100) and ovSize.X or cvp.X
                        local maxH = (ovSize.Y > 100) and ovSize.Y or cvp.Y
                        local relX = sp.X - ovPos.X
                        local relY = sp.Y - ovPos.Y
                        local px = clamp(relX - popW + ss.X, 8, max(8, maxW - popW - 8))
                        local py = relY + ss.Y + 4
                        if py + popH > maxH - 8 and (relY - popH - 4) >= 8 then
                            py = relY - popH - 4
                        else
                            py = clamp(py, 8, max(8, maxH - popH - 8))
                        end

                        local pop = mk("Frame", {
                            Name = "Col_" .. idx,
                            Position = UDim2.fromOffset(px, py),
                            Size = UDim2.fromOffset(popW, popH),
                            BackgroundColor3 = TH.DropBg,
                            BackgroundTransparency = 0,
                            Active = true,
                            ZIndex = 75,
                        }, overlay)
                        corner(pop, 4)
                        themedStroke(pop, "BorderStrong", 1, 0.06)
                        popupBackdrop.Visible = true
                        activePopup = pop
                        activePopupTrigger = swatch
                        openedPopupAt = clock()

                        local ch, cs, cv = Color3.toHSV(cObj.Value)
                        local svBox = mk("TextButton", {
                            Position = UDim2.fromOffset(10, 10),
                            Size = UDim2.fromOffset(162, 138),
                            BackgroundColor3 = hsv(ch, 1, 1),
                            Text = "",
                            AutoButtonColor = false,
                            ZIndex = 76,
                        }, pop)
                        corner(svBox, 3)
                        local wGrad = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 77 }, svBox)
                        corner(wGrad, 3)
                        mk("UIGradient", { Transparency = NumberSequence.new(0, 1) }, wGrad)
                        local bGrad = mk("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BLACK, BorderSizePixel = 0, ZIndex = 78 }, svBox)
                        corner(bGrad, 3)
                        mk("UIGradient", { Rotation = 90, Transparency = NumberSequence.new(1, 0) }, bGrad)
                        local svDot = mk("Frame", {
                            AnchorPoint = v2(0.5, 0.5),
                            Position = UDim2.fromScale(cs, 1 - cv),
                            Size = UDim2.fromOffset(9, 9),
                            BackgroundColor3 = WHITE,
                            ZIndex = 79,
                        }, svBox)
                        corner(svDot, 99)
                        stroke(svDot, BLACK, 1.3, 0)

                        local hueBar = mk("TextButton", {
                            Position = UDim2.fromOffset(182, 10),
                            Size = UDim2.fromOffset(22, 138),
                            BackgroundColor3 = WHITE,
                            Text = "",
                            AutoButtonColor = false,
                            ZIndex = 76,
                        }, pop)
                        corner(hueBar, 3)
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

                        -- Old vs New comparison swatch (click Old to revert)
                        local cmpWrap = mk("Frame", {
                            Position = UDim2.fromOffset(10, 156),
                            Size = UDim2.fromOffset(44, 24),
                            BackgroundTransparency = 1,
                            ClipsDescendants = true,
                            ZIndex = 76,
                        }, pop)
                        corner(cmpWrap, 3)
                        stroke(cmpWrap, TH.BorderStrong, 1, 0)
                        local oldSw = mk("TextButton", {
                            Size = UDim2.fromScale(0.5, 1),
                            BackgroundColor3 = oldCol,
                            BorderSizePixel = 0,
                            Text = "",
                            AutoButtonColor = false,
                            ZIndex = 77,
                        }, cmpWrap)
                        local newSw = mk("Frame", {
                            Position = UDim2.fromScale(0.5, 0),
                            Size = UDim2.fromScale(0.5, 1),
                            BackgroundColor3 = cObj.Value,
                            BorderSizePixel = 0,
                            ZIndex = 77,
                        }, cmpWrap)

                        local hexBox = mk("TextBox", {
                            Position = UDim2.fromOffset(60, 156),
                            Size = UDim2.fromOffset(108, 24),
                            BackgroundColor3 = TH.CtrlBg,
                            BackgroundTransparency = 0,
                            Font = F_MONO,
                            TextSize = 11,
                            TextColor3 = TH.Text,
                            Text = "#" .. string.upper(cObj.Value:ToHex()),
                            ClearTextOnFocus = false,
                            ZIndex = 76,
                        }, pop)
                        corner(hexBox, 3)
                        local hexSt = stroke(hexBox, TH.Border, 1, 0.08)

                        local resetBtn = mk("TextButton", {
                            Position = UDim2.fromOffset(174, 156),
                            Size = UDim2.fromOffset(30, 24),
                            BackgroundColor3 = TH.CtrlBg,
                            BackgroundTransparency = 0,
                            Font = F_BOLD,
                            TextSize = 12,
                            TextColor3 = TH.SubText,
                            Text = "↺",
                            AutoButtonColor = false,
                            ZIndex = 76,
                        }, pop)
                        corner(resetBtn, 3)
                        stroke(resetBtn, TH.Border, 1, 0.08)

                        local presets = { TH.Accent, WHITE, rgb(242, 66, 94), rgb(245, 166, 35), rgb(52, 211, 153), rgb(96, 165, 250) }
                        local presetConns = {}
                        for pi, pCol in ipairs(presets) do
                            local pBtn = mk("TextButton", {
                                Position = UDim2.fromOffset(10 + (pi - 1) * 33, 190),
                                Size = UDim2.fromOffset(29, 20),
                                BackgroundColor3 = pCol,
                                Text = "",
                                AutoButtonColor = false,
                                ZIndex = 76,
                            }, pop)
                            corner(pBtn, 3)
                            stroke(pBtn, TH.BorderStrong, 1, 0.25)
                            presetConns[#presetConns + 1] = pBtn.MouseButton1Click:Connect(function()
                                ch, cs, cv = Color3.toHSV(pCol)
                                local nc = hsv(ch, cs, cv)
                                svBox.BackgroundColor3 = hsv(ch, 1, 1)
                                svDot.Position = UDim2.fromScale(cs, 1 - cv)
                                hueMark.Position = UDim2.fromScale(0.5, ch)
                                newSw.BackgroundColor3 = nc
                                hexBox.Text = "#" .. string.upper(nc:ToHex())
                                cObj:SetValueRGB(nc)
                            end)
                        end

                        local function applyHSV()
                            local nc = hsv(ch, cs, cv)
                            svBox.BackgroundColor3 = hsv(ch, 1, 1)
                            svDot.Position = UDim2.fromScale(cs, 1 - cv)
                            hueMark.Position = UDim2.fromScale(0.5, ch)
                            newSw.BackgroundColor3 = nc
                            hexBox.Text = "#" .. string.upper(nc:ToHex())
                            cObj:SetValueRGB(nc)
                        end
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
                            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                                updSV()
                                setActiveDrag({
                                    tag = "popup",
                                    onMove = function(mInp)
                                        if mInp.UserInputType == Enum.UserInputType.MouseMovement or mInp.UserInputType == Enum.UserInputType.Touch then
                                            updSV()
                                        end
                                    end,
                                })
                            end
                        end)
                        local c2 = hueBar.InputBegan:Connect(function(inp)
                            if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                                updHue()
                                setActiveDrag({
                                    tag = "popup",
                                    onMove = function(mInp)
                                        if mInp.UserInputType == Enum.UserInputType.MouseMovement or mInp.UserInputType == Enum.UserInputType.Touch then
                                            updHue()
                                        end
                                    end,
                                })
                            end
                        end)
                        local c3 = oldSw.MouseButton1Click:Connect(function()
                            ch, cs, cv = Color3.toHSV(oldCol)
                            applyHSV()
                        end)
                        local c4 = resetBtn.MouseButton1Click:Connect(function()
                            ch, cs, cv = Color3.toHSV(defaultCol)
                            applyHSV()
                        end)
                        local c5 = hexBox.Focused:Connect(function() hexSt.Color = TH.Accent end)
                        local c6 = hexBox.FocusLost:Connect(function()
                            hexSt.Color = TH.Border
                            local hx = (hexBox.Text or ""):match("^%s*(.-)%s*$") or ""
                            hx = hx:gsub("^#", ""):upper()
                            if #hx == 3 then
                                hx = hx:sub(1, 1):rep(2) .. hx:sub(2, 2):rep(2) .. hx:sub(3, 3):rep(2)
                            end
                            if #hx == 6 and hx:match("^[0-9A-F]+$") then
                                local ok, nc = pcall(Color3.fromHex, hx)
                                if ok and typeof(nc) == "Color3" then
                                    ch, cs, cv = Color3.toHSV(nc)
                                    applyHSV()
                                    return
                                end
                            end
                            hexBox.Text = "#" .. string.upper(cObj.Value:ToHex())
                        end)
                        closePopupFn = function()
                            clearActiveDrag("popup")
                            for _, cc in ipairs({ c1, c2, c3, c4, c5, c6 }) do pcall(function() cc:Disconnect() end) end
                            for _, cc in ipairs(presetConns) do pcall(function() cc:Disconnect() end) end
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
                        Size = UDim2.fromOffset(64, 20),
                        BackgroundColor3 = TH.CtrlBg,
                        BackgroundTransparency = TH.CtrlAlpha,
                        Font = F_MONO,
                        TextSize = 11,
                        TextColor3 = TH.Text,
                        Text = curKey,
                        AutoButtonColor = false,
                        ZIndex = 7,
                    }, row), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha"), "TextColor3", "Text")
                    corner(kbBtn, 3)
                    local kStroke = themedStroke(kbBtn, "Border", 1, 0.08)

                    local kObj = { Value = curKey, Mode = ko.Mode or "Toggle", _cbs = {} }
                    function kObj:OnChanged(fn) tinsert(kObj._cbs, fn) end
                    function kObj:SetValue(nv)
                        if type(nv) == "table" then
                            local rawK = nv[1]
                            if rawK == nil then rawK = nv.key end
                            if rawK == nil then rawK = nv.value end
                            local ks = tostring(rawK or "")
                            kObj.Value = (ks ~= "" and ks) or "None"
                            local rawM = nv[2]
                            if rawM == nil then rawM = nv.mode end
                            if type(rawM) == "string" and rawM ~= "" then kObj.Mode = rawM end
                        else
                            local ks = tostring(nv or "")
                            kObj.Value = (ks ~= "" and ks) or "None"
                        end
                        kbBtn.Text = kObj.Value
                        for _, fn in ipairs(kObj._cbs) do pcall(fn, kObj.Value) end
                    end

                    local listening = false
                    conn(kbBtn.MouseEnter, function()
                        if not listening then
                            kbBtn.BackgroundColor3 = TH.CtrlHover
                            kbBtn.BackgroundTransparency = 0
                            kStroke.Color = TH.Accent
                        end
                    end)
                    conn(kbBtn.MouseLeave, function()
                        if not listening then
                            kbBtn.BackgroundColor3 = TH.CtrlBg
                            kbBtn.BackgroundTransparency = TH.CtrlAlpha
                            kStroke.Color = TH.Border
                        end
                    end)
                    conn(kbBtn.MouseButton1Click, function()
                        if listening then return end
                        playUiClick(1.05)
                        if lib._cancelKeyListen then pcall(lib._cancelKeyListen) end
                        listening = true
                        lib._listeningKey = true
                        kbBtn.Text = "..."
                        kStroke.Color = TH.Accent
                        kbBtn.BackgroundColor3 = TH.AccentSoft
                        kbBtn.BackgroundTransparency = 0
                        local function finishListen(newK)
                            _disp.key = nil
                            lib._cancelKeyListen = nil
                            listening = false
                            kStroke.Color = TH.Border
                            kbBtn.BackgroundColor3 = TH.CtrlBg
                            kbBtn.BackgroundTransparency = TH.CtrlAlpha
                            if newK ~= nil then
                                kObj:SetValue(newK)
                            else
                                kbBtn.Text = kObj.Value
                            end
                            task.defer(function() lib._listeningKey = false end)
                        end
                        lib._cancelKeyListen = function() finishListen(nil) end
                        _disp.key = function(inp)
                            local ut = inp.UserInputType
                            if ut == Enum.UserInputType.Keyboard then
                                local kc = inp.KeyCode
                                if kc == Enum.KeyCode.Unknown then return end
                                if kc == Enum.KeyCode.Escape then
                                    finishListen(nil)
                                elseif kc == Enum.KeyCode.Backspace or kc == Enum.KeyCode.Delete then
                                    finishListen("None")
                                else
                                    finishListen(kc.Name)
                                end
                            elseif ut == Enum.UserInputType.MouseButton1 then
                                if idx == "MenuKey" then finishListen(nil) return end
                                finishListen("MB1")
                            elseif ut == Enum.UserInputType.MouseButton2 then
                                if idx == "MenuKey" then finishListen(nil) return end
                                finishListen("MB2")
                            elseif ut == Enum.UserInputType.MouseButton3 then
                                if idx == "MenuKey" then finishListen(nil) return end
                                finishListen("MB3")
                            end
                        end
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

        function win:AddTab(name, iconKind, sectionTitle)
            local order = #win._tabs + 1
            if type(sectionTitle) == "string" and sectionTitle ~= "" then
                if order > 1 then
                    local sepWrap = mk("Frame", {
                        Size = UDim2.new(1, 0, 0, 5),
                        BackgroundTransparency = 1,
                        LayoutOrder = order * 10 - 7,
                        ZIndex = 6,
                    }, tabScroll)
                    regTheme(mk("Frame", {
                        AnchorPoint = v2(0.5, 0.5),
                        Position = UDim2.fromScale(0.5, 0.5),
                        Size = UDim2.new(1, -16, 0, 1),
                        BackgroundColor3 = TH.Border,
                        BackgroundTransparency = 0.5,
                        BorderSizePixel = 0,
                        ZIndex = 6,
                    }, sepWrap), "BackgroundColor3", "Border")
                end
                regTheme(mk("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 16),
                    BackgroundTransparency = 1,
                    Font = F_BOLD,
                    TextSize = 10,
                    TextColor3 = TH.Muted,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Text = "  " .. sectionTitle,
                    LayoutOrder = order * 10 - 5,
                    ZIndex = 6,
                }, tabScroll), "TextColor3", "Muted")
            end

            local btn = mk("TextButton", {
                Size = UDim2.new(1, 0, 0, 26),
                BackgroundColor3 = TH.SideBg,
                BackgroundTransparency = 1,
                Text = "",
                AutoButtonColor = false,
                LayoutOrder = order * 10,
                ZIndex = 6,
            }, tabScroll)
            corner(btn, 4)

            local bar = mk("Frame", {
                AnchorPoint = v2(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.new(0, 2, 1, -10),
                BackgroundColor3 = TH.Accent,
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 8,
            }, btn)
            regAccent(bar, "BackgroundColor3", "solid")

            local ic = buildIcon(btn, iconKind, TH.SubText)
            ic.box.Position = UDim2.fromOffset(10, 6)

            local lbl = mk("TextLabel", {
                Position = UDim2.fromOffset(30, 0),
                Size = UDim2.new(1, -46, 1, 0),
                BackgroundTransparency = 1,
                Font = F_MED,
                TextSize = 13,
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

            local tabObj = { name = name, btn = btn, bar = bar, lbl = lbl, activeDot = activeDot, icon = ic, page = page, leftCol = leftCol, rightCol = rightCol }
            function tabObj:SetActiveDot(v)
                if activeDot and activeDot.Parent then
                    activeDot.Visible = v and true or false
                end
            end
            function tabObj:SetVisible(v)
                local vis = v and true or false
                if btn and btn.Parent then
                    btn.Visible = vis
                end
                if not vis and win._activeTab == tabObj then
                    for _, t in ipairs(win._tabs) do
                        if t ~= tabObj and t.btn and t.btn.Visible then
                            selectTab(t)
                            break
                        end
                    end
                end
            end
            tinsert(win._tabs, tabObj)

            conn(btn.MouseEnter, function()
                if win._activeTab ~= tabObj then
                    btn.BackgroundColor3 = TH.CtrlHover
                    btn.BackgroundTransparency = 0.52
                end
            end)
            conn(btn.MouseLeave, function()
                if win._activeTab ~= tabObj then
                    btn.BackgroundTransparency = 1
                end
            end)
            conn(btn.MouseButton1Click, function()
                playUiClick(1.06)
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
                corner(card, 4)
                local cst = themedStroke(card, "Border", 1, 0.10)
                conn(card.MouseEnter, function() tw(cst, 0.12, { Color = TH.BorderStrong, Transparency = 0.04 }) end)
                conn(card.MouseLeave, function() tw(cst, 0.12, { Color = TH.Border, Transparency = 0.10 }) end)
                local hdr = regTheme(mk("Frame", {
                    Name = "CardHdr",
                    Size = UDim2.new(1, 0, 0, 26),
                    BackgroundColor3 = TH.CardHead,
                    BackgroundTransparency = 0.05,
                    ZIndex = 6,
                }, card), "BackgroundColor3", "CardHead")
                corner(hdr, 4)
                local hdrLine = regTheme(mk("Frame", {
                    Position = UDim2.new(0, 0, 1, -1),
                    Size = UDim2.new(1, 0, 0, 1),
                    BackgroundColor3 = TH.Border,
                    BackgroundTransparency = 0.15,
                    BorderSizePixel = 0,
                    ZIndex = 7,
                }, hdr), "BackgroundColor3", "Border")
                regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(10, 0),
                    Size = UDim2.new(1, -28, 1, 0),
                    BackgroundTransparency = 1,
                    Font = F_BOLD,
                    TextSize = 12,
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
                    TextSize = 11,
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
                    Position = UDim2.fromOffset(0, 26),
                    Size = UDim2.new(1, 0, 0, 0),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                }, card)
                pad(body, 8, 8, 7, 8)
                mk("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, body)

                local collapsed = false
                local function setCollapsed(c, silent)
                    collapsed = c and true or false
                    body.Visible = not collapsed
                    hdrLine.Visible = not collapsed
                    chev.Rotation = collapsed and -90 or 0
                    task.defer(syncPageCanvas)
                    if not silent then playUiClick(collapsed and 0.94 or 1.08) end
                end
                local function expandGroup()
                    if collapsed then setCollapsed(false, true) end
                end
                conn(hdrBtn.MouseEnter, function()
                    chev.TextColor3 = TH.Text
                    hdr.BackgroundTransparency = 0
                end)
                conn(hdrBtn.MouseLeave, function()
                    chev.TextColor3 = TH.SubText
                    hdr.BackgroundTransparency = 0.05
                end)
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
        local data = { objects = {}, meta = { version = 2 } }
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
        if lib._window and lib._window.GetLayoutState then
            local okL, lay = pcall(function() return lib._window:GetLayoutState() end)
            if okL and type(lay) == "table" then data.layout = lay end
        end
        if sm._getHudState then
            local okH, hud = pcall(sm._getHudState)
            if okH and type(hud) == "table" then data.hud = hud end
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
        local hasAccent = (type(objs.UiAccentCol) == "table" and objs.UiAccentCol.value ~= nil)
        lib._loadingConfig = true
        pcall(function()
            local themeEntry = objs.UiThemePreset
            if not sm.ignore.UiThemePreset and type(themeEntry) == "table" and themeEntry.value ~= nil and lib.Options.UiThemePreset then
                pcall(function() lib.Options.UiThemePreset:SetValue(themeEntry.value) end)
                if not hasAccent and lib.ApplyTheme then
                    local okT, th = pcall(function() return lib:ApplyTheme(themeEntry.value, true) end)
                    if okT and th and th.Accent and lib.Options.UiAccentCol then
                        pcall(function() lib.Options.UiAccentCol:SetValueRGB(th.Accent) end)
                    end
                end
            end
            local accentEntry = objs.UiAccentCol
            if not sm.ignore.UiAccentCol and type(accentEntry) == "table" and accentEntry.value ~= nil and lib.Options.UiAccentCol then
                local okC, col = pcall(Color3.fromHex, tostring(accentEntry.value))
                if okC then pcall(function() lib.Options.UiAccentCol:SetValueRGB(col) end) end
            end
            for idx, entry in pairs(objs) do
                if idx ~= "UiThemePreset" and idx ~= "UiAccentCol" and not sm.ignore[idx] and type(entry) == "table" then
                    if entry.type == "Toggle" and lib.Toggles[idx] then
                        pcall(function() lib.Toggles[idx]:SetValue(entry.value) end)
                    elseif entry.type == "ColorPicker" and lib.Options[idx] and entry.value then
                        local okC, col = pcall(Color3.fromHex, tostring(entry.value))
                        if okC then pcall(function() lib.Options[idx]:SetValueRGB(col) end) end
                    elseif entry.type == "KeyPicker" and lib.Options[idx] then
                        local rawK = entry.key
                        if rawK == nil then rawK = entry.value end
                        local ks = tostring(rawK or "")
                        if ks == "" then ks = "None" end
                        local ms = (type(entry.mode) == "string" and entry.mode ~= "") and entry.mode or lib.Options[idx].Mode
                        pcall(function() lib.Options[idx]:SetValue({ ks, ms }) end)
                    elseif lib.Options[idx] and entry.value ~= nil then
                        pcall(function() lib.Options[idx]:SetValue(entry.value) end)
                    end
                end
            end
        end)
        lib._loadingConfig = false
        if lib._window then
            local w = lib._window
            if w.ApplyUiScale then pcall(function() w:ApplyUiScale() end) end
            if type(data.layout) == "table" and w.ApplyLayoutState then
                pcall(function() w:ApplyLayoutState(data.layout) end)
            end
            if w.SyncMenuBlur then pcall(function() w:SyncMenuBlur() end) end
            if w.SyncChibiStyle then pcall(function() w:SyncChibiStyle() end) end
            if w._keyHintLbl and w._keyHintLbl.Parent and lib.ToggleKeybind then
                local kv = tostring(lib.ToggleKeybind.Value or "None")
                w._keyHintLbl.Text = (kv == "" or kv == "None") and "" or ("[" .. kv .. "]")
            end
            if w.SyncMiniButton then pcall(function() w:SyncMiniButton() end) end
        end
        if type(data.hud) == "table" and sm._applyHudState then
            pcall(sm._applyHudState, data.hud)
        end
        if sm._onAfterLoad then
            pcall(sm._onAfterLoad)
        end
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
        sm:SetIgnoreIndexes({ "ConfigName", "ConfigList", "HelpTopic", "HelpSearch", "CmbTargetPlayer", "PlrListSelect" })
    end

    return lib, sm
end)()

