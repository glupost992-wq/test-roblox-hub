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
    local function closeActivePopup()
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
            elseif lowT:find("эрис") or lowT:find("eris") or lowT:find("пресет") then iconTxt = "i"
            else iconTxt = "✓" end
        end

        local activeCards = {}
        for _, ch in ipairs(notifHolder:GetChildren()) do
            if ch:IsA("TextButton") or ch:IsA("Frame") then tinsert(activeCards, ch) end
        end
        if #activeCards >= 5 and activeCards[1] and activeCards[1].Parent then
            pcall(function() activeCards[1]:Destroy() end)
        end

        local card = mk("TextButton", {
            Size = UDim2.fromOffset(284, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = TH.DropBg,
            BackgroundTransparency = 0.18,
            Text = "",
            AutoButtonColor = false,
            ClipsDescendants = true,
            ZIndex = 82,
        }, notifHolder)
        corner(card, 4)
        local cStroke = stroke(card, TH.BorderStrong, 1, 0.25)
        local cScale = mk("UIScale", { Scale = 0.96 }, card)
        local bar = mk("Frame", {
            Size = UDim2.new(0, 2, 1, 0),
            BackgroundColor3 = TH.Accent,
            BorderSizePixel = 0,
            ZIndex = 83,
        }, card)
        tinsert(lib._accentRefs, { inst = bar, prop = "BackgroundColor3", kind = "solid" })
        local badge = mk("Frame", {
            Position = UDim2.fromOffset(10, 10),
            Size = UDim2.fromOffset(18, 18),
            BackgroundColor3 = TH.AccentSoft,
            BorderSizePixel = 0,
            ZIndex = 84,
        }, card)
        corner(badge, 3)
        local badgeSt = stroke(badge, TH.Accent, 1, 0.22)
        tinsert(lib._accentRefs, { inst = badge, prop = "BackgroundColor3", kind = "soft" })
        tinsert(lib._accentRefs, { inst = badgeSt, prop = "Color", kind = "solid" })
        local badgeLbl = mk("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            Font = F_BOLD,
            TextSize = 12,
            TextColor3 = TH.Accent,
            Text = tostring(iconTxt),
            ZIndex = 85,
        }, badge)
        tinsert(lib._accentRefs, { inst = badgeLbl, prop = "TextColor3", kind = "solid" })
        local prog = mk("Frame", {
            AnchorPoint = v2(0, 1),
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 2),
            BackgroundColor3 = TH.Accent,
            BackgroundTransparency = 0.12,
            BorderSizePixel = 0,
            ZIndex = 84,
        }, card)
        tinsert(lib._accentRefs, { inst = prog, prop = "BackgroundColor3", kind = "solid" })
        local inner = mk("Frame", {
            Position = UDim2.fromOffset(44, 8),
            Size = UDim2.new(1, -46, 0, 0),
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            ZIndex = 83,
        }, card)
        mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, inner)
        mk("TextLabel", {
            Size = UDim2.new(1, 0, 0, 16),
            BackgroundTransparency = 1,
            Font = F_BOLD,
            TextSize = 13,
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
            TextSize = 12,
            TextColor3 = TH.SubText,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextWrapped = true,
            Text = tostring(opts.Description or ""),
            LayoutOrder = 2,
            ZIndex = 84,
        }, inner)
        mk("Frame", { Size = UDim2.fromOffset(1, 8), BackgroundTransparency = 1, LayoutOrder = 3 }, inner)
        local dur = clamp(tonumber(opts.Time) or 3, 1, 10)
        local dismissed = false
        local function dismissCard()
            if dismissed or not card or not card.Parent then return end
            dismissed = true
            tw(card, 0.18, { BackgroundTransparency = 1 })
            tw(cStroke, 0.18, { Transparency = 1 })
            tw(bar, 0.18, { BackgroundTransparency = 1 })
            tw(badge, 0.18, { BackgroundTransparency = 1 })
            tw(badgeSt, 0.18, { Transparency = 1 })
            tw(badgeLbl, 0.18, { TextTransparency = 1 })
            tw(prog, 0.18, { BackgroundTransparency = 1 })
            tw(cScale, 0.18, { Scale = 0.94 })
            task.delay(0.20, function()
                if card and card.Parent then card:Destroy() end
            end)
        end
        conn(card.MouseButton1Click, dismissCard)
        tw(card, 0.14, { BackgroundTransparency = 0.02 })
        tw(cStroke, 0.14, { Transparency = 0.06 })
        twS(cScale, 0.16, Enum.EasingStyle.Quart, { Scale = 1 })
        twS(inner, 0.16, Enum.EasingStyle.Quart, { Position = UDim2.fromOffset(36, 8) })
        pcall(function()
            TweenSvc:Create(prog, TweenInfo.new(dur, Enum.EasingStyle.Linear), { Size = UDim2.new(0, 0, 0, 2) }):Play()
        end)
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
            pushGui(w.PreviewFrame)
        end
        if w and w.MiniButton then pushGui(w.MiniButton) end
        pushGui(activePopup)
        pushGui(lib._searchPopup)
        pushGui(lib._inputPopup)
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
        corner(mainGlow, 5)
        stroke(mainGlow, BLACK, 4, 0.72)
        local mainGlowMid = mk("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ZIndex = 1,
        }, mainGlow)
        corner(mainGlowMid, 4)
        stroke(mainGlowMid, BLACK, 1.5, 0.60)
        local mainGlowScale = mk("UIScale", { Scale = uiSc * 0.96 }, mainGlow)
        twS(mainGlowScale, 0.16, Enum.EasingStyle.Quart, { Scale = uiSc })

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
        themedStroke(main, "BorderStrong", 1, 0.08)
        local mainScale = mk("UIScale", { Scale = uiSc * 0.96 }, main)
        twS(mainScale, 0.16, Enum.EasingStyle.Quart, { Scale = uiSc })

        -- Clean crisp 2px Neverlose accent gradient bar at top of MainWindow
        local mainTopAccent = mk("Frame", {
            Name = "NoPanelBg",
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 0, 2),
            BackgroundColor3 = WHITE,
            BorderSizePixel = 0,
            ZIndex = 10,
        }, main)
        local mainTopGrad = attachAccentGradient(mainTopAccent, 0)

        local prevGlow = mk("Frame", {
            Name = "PrevGlow",
            Position = UDim2.fromOffset(startX + winW + 8, startY),
            Size = UDim2.fromOffset(prevW, winH),
            BackgroundTransparency = 1,
            Visible = showPrev,
            ZIndex = 1,
        }, sg)
        corner(prevGlow, 5)
        stroke(prevGlow, BLACK, 4, 0.72)
        local prevGlowMid = mk("Frame", {
            Size = UDim2.fromScale(1, 1),
            BackgroundTransparency = 1,
            ZIndex = 1,
        }, prevGlow)
        corner(prevGlowMid, 4)
        stroke(prevGlowMid, BLACK, 1.5, 0.60)
        local prevGlowScale = mk("UIScale", { Scale = showPrev and (uiSc * 0.96) or uiSc }, prevGlow)
        if showPrev then twS(prevGlowScale, 0.16, Enum.EasingStyle.Quart, { Scale = uiSc }) end

        local previewWin = regTheme(mk("Frame", {
            Name = "PreviewWindow",
            Position = UDim2.fromOffset(startX + winW + 8, startY),
            Size = UDim2.fromOffset(prevW, winH),
            BackgroundColor3 = TH.WinBg,
            BackgroundTransparency = 0,
            Visible = showPrev,
            Active = true,
            ClipsDescendants = true,
            ZIndex = 2,
        }, sg), "BackgroundColor3", "WinBg")
        corner(previewWin, 4)
        themedStroke(previewWin, "BorderStrong", 1, 0.08)
        local previewScale = mk("UIScale", { Scale = showPrev and (uiSc * 0.96) or uiSc }, previewWin)
        if showPrev then twS(previewScale, 0.16, Enum.EasingStyle.Quart, { Scale = uiSc }) end
        local prevTopAccent = mk("Frame", {
            Name = "NoPanelBg",
            Position = UDim2.fromOffset(0, 0),
            Size = UDim2.new(1, 0, 0, 2),
            BackgroundColor3 = WHITE,
            BorderSizePixel = 0,
            ZIndex = 10,
        }, previewWin)
        local prevTopGrad = attachAccentGradient(prevTopAccent, 0)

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
            local brandBadge = mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(0, 0.5),
                Position = UDim2.new(0, 10, 0.5, 1),
                Size = UDim2.fromOffset(22, 22),
                BackgroundColor3 = WHITE,
                BorderSizePixel = 0,
                ZIndex = 6,
            }, compactBox)
            corner(brandBadge, 4)
            attachAccentGradient(brandBadge, 35)
            stroke(brandBadge, WHITE, 1, 0.72)
            mk("TextLabel", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 13,
                TextColor3 = WHITE,
                Text = "G",
                ZIndex = 7,
            }, brandBadge)
            regTheme(mk("TextLabel", {
                Position = UDim2.fromOffset(38, 0),
                Size = UDim2.new(1, -86, 1, 0),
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
            local mBadge = mk("Frame", {
                Name = "NoPanelBg",
                Position = UDim2.fromOffset(0, 18),
                Size = UDim2.fromOffset(20, 20),
                BackgroundColor3 = WHITE,
                BorderSizePixel = 0,
                ZIndex = 6,
            }, rightCol)
            corner(mBadge, 4)
            attachAccentGradient(mBadge, 35)
            stroke(mBadge, WHITE, 1, 0.72)
            mk("TextLabel", {
                Size = UDim2.fromScale(1, 1),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 12,
                TextColor3 = WHITE,
                Text = "G",
                ZIndex = 7,
            }, mBadge)
            regTheme(mk("TextLabel", {
                Position = UDim2.fromOffset(25, 20),
                Size = UDim2.new(1, -26, 0, 16),
                BackgroundTransparency = 1,
                Font = F_MONO,
                TextSize = 11,
                TextColor3 = TH.Muted,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = tostring(winOpts.Footer or VERSION),
                ZIndex = 6,
            }, rightCol), "TextColor3", "Muted")
            local wordBox = mk("Frame", {
                Position = UDim2.fromOffset(0, 44),
                Size = UDim2.new(1, 0, 0, 36),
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
                Position = UDim2.fromOffset(0, 17),
                Size = UDim2.new(1, 0, 0, 15),
                BackgroundTransparency = 1,
                Font = F_BOLD,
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
        local avatarRing = mk("Frame", {
            Name = "NoPanelBg",
            AnchorPoint = v2(0, 0.5),
            Position = UDim2.new(0, 10, 0.5, 0),
            Size = UDim2.fromOffset(28, 28),
            BackgroundTransparency = 1,
            ZIndex = 6,
        }, profBar)
        corner(avatarRing, 99)
        regAccent(stroke(avatarRing, TH.Accent, 1.4, 0.25), "Color", "solid")
        local avatarImg = regTheme(mk("ImageLabel", {
            AnchorPoint = v2(0.5, 0.5),
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(24, 24),
            BackgroundColor3 = TH.CtrlBg,
            BorderSizePixel = 0,
            Image = "",
            ZIndex = 7,
        }, avatarRing), "BackgroundColor3", "CtrlBg")
        corner(avatarImg, 99)
        do
            local onDot = mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(1, 1),
                Position = UDim2.new(1, 1, 1, 1),
                Size = UDim2.fromOffset(7, 7),
                BackgroundColor3 = rgb(56, 214, 130),
                BorderSizePixel = 0,
                ZIndex = 8,
            }, avatarRing)
            corner(onDot, 99)
            regTheme(stroke(onDot, TH.SideBg, 1.5, 0), "Color", "SideBg")
        end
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
            Position = UDim2.new(1, -120, 0.5, 0),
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

        local prevBtn = mk("TextButton", {
            AnchorPoint = v2(1, 0.5),
            Position = UDim2.new(1, -40, 0.5, 0),
            Size = UDim2.fromOffset(74, 26),
            BackgroundColor3 = showPrev and TH.AccentSoft or TH.CtrlBg,
            BackgroundTransparency = TH.CtrlAlpha,
            TextColor3 = showPrev and TH.Accent or TH.SubText,
            Font = F_MED,
            TextSize = 12,
            Text = "Превью",
            AutoButtonColor = false,
            ZIndex = 6,
        }, topbar)
        corner(prevBtn, 4)
        local prevBtnStroke = stroke(prevBtn, showPrev and TH.Accent or TH.Border, 1, showPrev and 0.15 or 0.08)
        tinsert(lib._accentRefs, {
            fn = function()
                if prevBtn and prevBtn.Parent then
                    local on = cfg().UI.ShowPreview ~= false
                    prevBtn.BackgroundColor3 = on and TH.AccentSoft or TH.CtrlBg
                    prevBtn.BackgroundTransparency = TH.CtrlAlpha
                    prevBtn.TextColor3 = on and TH.Accent or TH.SubText
                    prevBtnStroke.Color = on and TH.Accent or TH.Border
                    prevBtnStroke.Transparency = on and 0.15 or 0.08
                end
            end,
        })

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
            conn(brandHdr.InputBegan, function(inp)
                if inp.UserInputType == Enum.UserInputType.MouseButton1 then
                    local mp = UIS:GetMouseLocation()
                    if win and win._mascotAnchor and win._mascotAnchor.Visible and pointInGui(win._mascotAnchor, mp) then return end
                    beginDrag(inp)
                end
            end)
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
                BackgroundTransparency = 0.04,
                Text = "",
                AutoButtonColor = false,
                Visible = false,
                ZIndex = 70,
            }, overlay), "BackgroundColor3", "WinBg")
            corner(miniBtn, 4)
            local miniSt = themedStroke(miniBtn, "BorderStrong", 1, 0.12)
            local miniScale = mk("UIScale", { Scale = 1 }, miniBtn)
            local miniBar = mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.new(0, 2, 1, -8),
                BackgroundColor3 = TH.Accent,
                BorderSizePixel = 0,
                ZIndex = 71,
            }, miniBtn)
            corner(miniBar, 1)
            regAccent(miniBar, "BackgroundColor3", "solid")
            local miniDot = mk("Frame", {
                AnchorPoint = v2(0, 0.5),
                Position = UDim2.new(0, 10, 0.5, 0),
                Size = UDim2.fromOffset(7, 7),
                BackgroundColor3 = TH.Accent,
                BorderSizePixel = 0,
                ZIndex = 71,
            }, miniBtn)
            corner(miniDot, 2)
            regAccent(miniDot, "BackgroundColor3", "solid")
            regTheme(mk("TextLabel", {
                Position = UDim2.fromOffset(23, 0),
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
            conn(miniBtn.MouseEnter, function()
                tw(miniBtn, 0.12, { BackgroundTransparency = 0 })
                tw(miniSt, 0.12, { Color = TH.Accent, Transparency = 0.12 })
                twS(miniScale, 0.12, Enum.EasingStyle.Quart, { Scale = 1.03 })
            end)
            conn(miniBtn.MouseLeave, function()
                tw(miniBtn, 0.12, { BackgroundTransparency = 0.04 })
                tw(miniSt, 0.12, { Color = TH.BorderStrong, Transparency = 0.12 })
                tw(miniScale, 0.12, { Scale = 1 })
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
                syncPreviewPos()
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
        function win:SetPreviewVisible(v)
            cfg().UI.ShowPreview = v and true or false
            local curSc = clamp(tonumber(cfg().UI.UiScale) or 1.0, 0.80, 1.30)
            local want = win._visible and cfg().UI.ShowPreview
            if want then
                syncPreviewPos()
                previewScale.Scale = curSc * 0.96
                prevGlowScale.Scale = curSc * 0.96
                previewWin.Visible = true
                prevGlow.Visible = true
                twS(previewScale, 0.15, Enum.EasingStyle.Quart, { Scale = curSc })
                twS(prevGlowScale, 0.15, Enum.EasingStyle.Quart, { Scale = curSc })
            else
                previewWin.Visible = false
                prevGlow.Visible = false
            end
            tw(prevBtn, 0.12, {
                BackgroundColor3 = cfg().UI.ShowPreview and TH.AccentSoft or TH.CtrlBg,
                TextColor3 = cfg().UI.ShowPreview and TH.Accent or TH.SubText,
            })
            prevBtnStroke.Color = cfg().UI.ShowPreview and TH.Accent or TH.Border
            prevBtnStroke.Transparency = cfg().UI.ShowPreview and 0.15 or 0.08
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
            if win._keyHintLbl and win._keyHintLbl.Parent then
                local kn = (lib.ToggleKeybind and lib.ToggleKeybind.Value) or "None"
                win._keyHintLbl.Text = (kn == "" or kn == "None") and "" or ("[" .. kn .. "]")
            end
            if win._visible then
                mainScale.Scale = curSc * 0.96
                mainGlowScale.Scale = curSc * 0.96
                main.Visible = true
                mainGlow.Visible = true
                twS(mainScale, 0.15, Enum.EasingStyle.Quart, { Scale = curSc })
                twS(mainGlowScale, 0.15, Enum.EasingStyle.Quart, { Scale = curSc })
                if cfg().UI.ShowPreview ~= false then
                    syncPreviewPos()
                    previewScale.Scale = curSc * 0.96
                    prevGlowScale.Scale = curSc * 0.96
                    previewWin.Visible = true
                    prevGlow.Visible = true
                    twS(previewScale, 0.15, Enum.EasingStyle.Quart, { Scale = curSc })
                    twS(prevGlowScale, 0.15, Enum.EasingStyle.Quart, { Scale = curSc })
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
                if on then
                    t.bar.Size = UDim2.new(0, 2, 0, 2)
                    t.bar.Visible = true
                    twS(t.bar, 0.16, Enum.EasingStyle.Quart, { Size = UDim2.new(0, 2, 1, -8) })
                    if t.iconScale then
                        t.iconScale.Scale = 1.16
                        twS(t.iconScale, 0.18, Enum.EasingStyle.Back, { Scale = 1 })
                    end
                    if t.leftCol then
                        t.leftCol.Position = UDim2.fromOffset(0, 6)
                        twS(t.leftCol, 0.14, Enum.EasingStyle.Quart, { Position = UDim2.fromOffset(0, 0) })
                    end
                    if t.rightCol then
                        t.rightCol.Position = UDim2.new(0.5, 5, 0, 8)
                        twS(t.rightCol, 0.16, Enum.EasingStyle.Quart, { Position = UDim2.new(0.5, 5, 0, 0) })
                    end
                else
                    t.bar.Visible = false
                    if t.iconScale then t.iconScale.Scale = 1 end
                end
                tw(t.btn, 0.12, {
                    BackgroundColor3 = on and TH.AccentSoft or TH.SideBg,
                    BackgroundTransparency = on and 0.12 or 1,
                })
                if t.btnStroke then
                    t.btnStroke.Color = on and TH.Accent or TH.Border
                    tw(t.btnStroke, 0.12, { Transparency = on and 0.35 or 1 })
                end
                tw(t.lbl, 0.12, { Position = UDim2.fromOffset(on and 34 or 30, 0) })
                t.lbl.TextColor3 = on and TH.Text or TH.SubText
                t.lbl.Font = on and F_BOLD or F_MED
                if t.icon then
                    t.icon.setColor(on and TH.Accent or TH.SubText)
                end
            end
            win._activeTab = tabObj
            topTitle.TextTransparency = 0.45
            topTitle.Text = tabObj.name
            tw(topTitle, 0.12, { TextTransparency = 0 })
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
            local function closeSearchPopup()
                if searchPopup then pcall(function() searchPopup:Destroy() end) searchPopup = nil end
                lib._searchPopup = nil
            end
            local function rebuildSearchPopup()
                closeSearchPopup()
                local raw = searchBox.Text or ""
                searchClear.Visible = (#raw > 0)
                local q = string.lower(raw:match("^%s*(.-)%s*$") or "")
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
                corner(searchPopup, 4)
                themedStroke(searchPopup, "BorderStrong", 1, 0.08)
                pad(searchPopup, 4, 4, 4, 4)
                mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, searchPopup)
                local sPopScale = mk("UIScale", { Scale = 0.96 }, searchPopup)
                twS(sPopScale, 0.12, Enum.EasingStyle.Quart, { Scale = 1 })
                for _, hItem in ipairs(hits) do
                    local row = mk("TextButton", {
                        Size = UDim2.new(1, 0, 0, 34),
                        BackgroundColor3 = TH.CtrlHover,
                        BackgroundTransparency = 1,
                        Text = "",
                        AutoButtonColor = false,
                        ZIndex = 76,
                    }, searchPopup)
                    corner(row, 3)
                    local rowBar = mk("Frame", {
                        Name = "NoPanelBg",
                        AnchorPoint = v2(0, 0.5),
                        Position = UDim2.new(0, 0, 0.5, 0),
                        Size = UDim2.fromOffset(2, 20),
                        BackgroundColor3 = TH.Accent,
                        BackgroundTransparency = 1,
                        BorderSizePixel = 0,
                        ZIndex = 77,
                    }, row)
                    corner(rowBar, 1)
                    regAccent(rowBar, "BackgroundColor3", "solid")
                    mk("TextLabel", {
                        Position = UDim2.fromOffset(8, 2),
                        Size = UDim2.new(1, -16, 0, 16),
                        BackgroundTransparency = 1,
                        Font = F_BOLD,
                        TextSize = 12,
                        TextColor3 = TH.Text,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Text = hItem.text,
                        ZIndex = 77,
                    }, row)
                    mk("TextLabel", {
                        Position = UDim2.fromOffset(8, 18),
                        Size = UDim2.new(1, -16, 0, 13),
                        BackgroundTransparency = 1,
                        Font = F_REG,
                        TextSize = 11,
                        TextColor3 = TH.SubText,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        TextTruncate = Enum.TextTruncate.AtEnd,
                        Text = hItem.tab .. " · " .. hItem.group,
                        ZIndex = 77,
                    }, row)
                    conn(row.MouseEnter, function()
                        tw(row, 0.08, { BackgroundTransparency = 0.20 })
                        tw(rowBar, 0.08, { BackgroundTransparency = 0 })
                    end)
                    conn(row.MouseLeave, function()
                        tw(row, 0.08, { BackgroundTransparency = 1 })
                        tw(rowBar, 0.08, { BackgroundTransparency = 1 })
                    end)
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
            conn(searchClear.MouseEnter, function() tw(searchClear, 0.08, { TextColor3 = TH.Accent }) end)
            conn(searchClear.MouseLeave, function() tw(searchClear, 0.08, { TextColor3 = TH.Muted }) end)
            conn(searchClear.MouseButton1Down, function()
                playUiClick(0.96)
                searchBox.Text = ""
                closeSearchPopup()
            end)
            conn(searchBox.Focused, function()
                tw(searchGlyph, 0.12, { TextColor3 = TH.Accent })
                tw(searchStroke, 0.12, { Color = TH.Accent, Transparency = 0.04 })
                twS(searchWrap, 0.14, Enum.EasingStyle.Quart, { Size = UDim2.fromOffset(186, 26) })
                rebuildSearchPopup()
            end)
            conn(searchBox.FocusLost, function()
                tw(searchGlyph, 0.12, { TextColor3 = TH.Muted })
                tw(searchStroke, 0.12, { Color = TH.BorderStrong, Transparency = 0.15 })
                tw(searchWrap, 0.14, { Size = UDim2.fromOffset(154, 26) })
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

            local cDrag, cMoved, cStart, cPosStart = false, false, nil, nil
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
                    cDrag, cMoved = true, false
                    cStart = inp.Position
                    cPosStart = mascotAnchor.Position
                elseif inp.UserInputType == Enum.UserInputType.MouseButton2 then
                    playUiClick(1.22)
                    hopUntil = clock() + 0.42
                    sayEris()
                    if UiBg and UiBg.nextChibi then pcall(UiBg.nextChibi) end
                end
            end)
            conn(UIS.InputChanged, function(inp)
                if cDrag and (inp.UserInputType == Enum.UserInputType.MouseMovement or inp.UserInputType == Enum.UserInputType.Touch) then
                    local d = inp.Position - cStart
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
            end)
            conn(UIS.InputEnded, function(inp)
                if cDrag and (inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch) then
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
                        local rawId = string.lower((cfg().UI.ChibiId or ""):match("^%s*(.-)%s*$") or "")
                        local isPool = (rawId == "" or rawId == "chibi" or rawId == "чиби" or rawId:match("^eris:") ~= nil)
                        if isPool and UiBg and UiBg.nextChibi then pcall(UiBg.nextChibi) end
                    end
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
                if not on then cDrag = false end
                brandUi.sync(on, chibiAnim.sz or 84)
            end

            conn(RunService.RenderStepped, function(dt)
                if win._visible then
                    local tUi = clock()
                    if mainTopGrad then mainTopGrad.Offset = v2(sin(tUi * 1.1) * 0.35, 0) end
                    if prevTopGrad then prevTopGrad.Offset = v2(sin(tUi * 1.1 + 1.2) * 0.35, 0) end
                    -- Animated GIF frame stepper & gentle float for Chibi Eris (only when enabled)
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
                Size = UDim2.new(1, 0, 0, 46),
                BackgroundColor3 = TH.TopBg,
                BackgroundTransparency = 0,
                ZIndex = 4,
            }, previewWin), "BackgroundColor3", "TopBg")
            regTheme(mk("Frame", {
                Position = UDim2.new(0, 0, 1, -1),
                Size = UDim2.new(1, 0, 0, 1),
                BackgroundColor3 = TH.Border,
                BackgroundTransparency = 0.15,
                BorderSizePixel = 0,
                ZIndex = 5,
            }, pHead), "BackgroundColor3", "Border")
            regTheme(mk("TextLabel", {
                Position = UDim2.fromOffset(12, 0),
                Size = UDim2.new(1, -116, 1, 0),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 14,
                TextColor3 = TH.Text,
                TextXAlignment = Enum.TextXAlignment.Left,
                Text = "3D Превью",
                ZIndex = 5,
            }, pHead), "TextColor3", "Text")

            local autoSpin = true
            local pRefresh = regTheme(regTheme(regTheme(mk("TextButton", {
                AnchorPoint = v2(1, 0.5),
                Position = UDim2.new(1, -82, 0.5, 0),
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
            corner(pRefresh, 4)
            themedStroke(pRefresh, "Border", 1, 0.08)
            bindTooltip(pRefresh, "Обновить 3D модель скина")

            local pOrbit = mk("TextButton", {
                AnchorPoint = v2(1, 0.5),
                Position = UDim2.new(1, -56, 0.5, 0),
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
            corner(pOrbit, 4)
            local pOrbitSt = stroke(pOrbit, TH.Accent, 1, 0.15)
            tinsert(lib._accentRefs, {
                fn = function()
                    if pOrbit and pOrbit.Parent then
                        pOrbit.BackgroundColor3 = autoSpin and TH.AccentSoft or TH.CtrlBg
                        pOrbit.BackgroundTransparency = TH.CtrlAlpha
                        pOrbit.TextColor3 = autoSpin and TH.Accent or TH.SubText
                        pOrbitSt.Color = autoSpin and TH.Accent or TH.Border
                        pOrbitSt.Transparency = autoSpin and 0.15 or 0.08
                    end
                end,
            })
            bindTooltip(pOrbit, "Автовращение 3D модели")

            local pToggle = mk("TextButton", {
                AnchorPoint = v2(1, 0.5),
                Position = UDim2.new(1, -10, 0.5, 0),
                Size = UDim2.fromOffset(42, 22),
                BackgroundColor3 = TH.CtrlBg,
                BackgroundTransparency = TH.CtrlAlpha,
                Font = F_BOLD,
                TextSize = 11,
                TextColor3 = TH.SubText,
                Text = "ВХ",
                AutoButtonColor = false,
                ZIndex = 5,
            }, pHead)
            corner(pToggle, 4)
            local pToggleSt = stroke(pToggle, TH.Border, 1, 0.08)
            conn(pToggle.MouseButton1Click, function()
                cfg().ESP.Enabled = not cfg().ESP.Enabled
                if lib.Toggles and lib.Toggles.EspOn then
                    pcall(function() lib.Toggles.EspOn:SetValue(cfg().ESP.Enabled) end)
                end
            end)

            local stage = regTheme(mk("Frame", {
                Name = "NoPanelBg",
                Position = UDim2.fromOffset(10, 56),
                Size = UDim2.new(1, -20, 1, -92),
                BackgroundColor3 = TH.StageMid,
                BackgroundTransparency = 0,
                Active = true,
                ClipsDescendants = true,
                ZIndex = 4,
            }, previewWin), "BackgroundColor3", "StageMid")
            corner(stage, 4)
            themedStroke(stage, "Border", 1, 0.08)
            local stageGrad = mk("UIGradient", {
                Rotation = 90,
                Color = ColorSequence.new({
                    ColorSequenceKeypoint.new(0, TH.StageTop),
                    ColorSequenceKeypoint.new(0.65, TH.StageMid),
                    ColorSequenceKeypoint.new(1, TH.StageBot),
                }),
            }, stage)

            -- Subtle studio backdrop glow behind character
            local stageAuraGlow = mk("Frame", {
                Name = "NoPanelBg",
                AnchorPoint = v2(0.5, 0.5),
                Position = UDim2.fromScale(0.5, 0.48),
                Size = UDim2.fromOffset(170, 170),
                BackgroundColor3 = TH.AccentSoft,
                BackgroundTransparency = 0.78,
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
                TextSize = 11,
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
            local pvHpFill = mk("Frame", { Name = "NoPanelBg", AnchorPoint = v2(0, 1), Position = UDim2.fromScale(0, 1), BackgroundColor3 = C.HP_GREEN, BorderSizePixel = 0, ZIndex = 12 }, pvHpBg)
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
            corner(pvNameBg, 3)
            local pvNameBar = mk("Frame", { Name = "NoPanelBg", Position = UDim2.new(0, 1, 1, -2), Size = UDim2.new(1, -2, 0, 2), BorderSizePixel = 0, ZIndex = 12 }, pvNameBg)
            local pvNameLbl = mk("TextLabel", {
                AnchorPoint = v2(0.5, 1),
                Size = UDim2.fromOffset(130, 16),
                BackgroundTransparency = 1,
                Font = F_BOLD,
                TextSize = 12,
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
                TextSize = 11,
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
                    Size = UDim2.new(1, 0, 0, 27),
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundColor3 = TH.CtrlHover,
                    BackgroundTransparency = 1,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 6,
                }, parentContainer), "BackgroundColor3", "CtrlHover")
                corner(row, 4)
                local rowSt = stroke(row, TH.Border, 1, 1)
                regTheme(rowSt, "Color", "Border")
                pad(row, 5, 5, 3, 3)
                mk("UISizeConstraint", { MinSize = v2(0, 27) }, row)
                local lbl = mk("TextLabel", {
                    Position = UDim2.fromOffset(0, 0),
                    Size = UDim2.new(1, -40, 0, 20),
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
                    Size = UDim2.fromOffset(32, 16),
                    BackgroundColor3 = val and TH.AccentSoft or TH.CtrlBg,
                    BackgroundTransparency = 0,
                    BorderSizePixel = 0,
                    ZIndex = 7,
                }, row)
                corner(sw, 99)
                local swSt = stroke(sw, val and TH.Accent or TH.BorderStrong, 1, 0)
                local knob = mk("Frame", {
                    AnchorPoint = v2(0, 0.5),
                    Position = UDim2.new(0, val and 18 or 2, 0.5, 0),
                    Size = UDim2.fromOffset(12, 12),
                    BackgroundColor3 = val and WHITE or TH.SubText,
                    BorderSizePixel = 0,
                    ZIndex = 8,
                }, sw)
                corner(knob, 99)

                local obj = { Value = val, _cbs = {} }
                local function refresh(animate)
                    tw(sw, 0.12, { BackgroundColor3 = obj.Value and TH.AccentSoft or TH.CtrlBg, BackgroundTransparency = 0 })
                    tw(swSt, 0.12, { Color = obj.Value and TH.Accent or TH.BorderStrong, Transparency = 0 })
                    if animate then
                        twS(knob, 0.16, Enum.EasingStyle.Back, { Position = UDim2.new(0, obj.Value and 18 or 2, 0.5, 0), BackgroundColor3 = obj.Value and WHITE or TH.SubText })
                    else
                        knob.Position = UDim2.new(0, obj.Value and 18 or 2, 0.5, 0)
                        knob.BackgroundColor3 = obj.Value and WHITE or TH.SubText
                    end
                    tw(lbl, 0.12, { TextColor3 = obj.Value and TH.Text or TH.SubText })
                end
                tinsert(lib._accentRefs, {
                    fn = function()
                        if sw and sw.Parent then
                            sw.BackgroundColor3 = obj.Value and TH.AccentSoft or TH.CtrlBg
                            swSt.Color = obj.Value and TH.Accent or TH.BorderStrong
                        end
                    end,
                })
                regThemeFn(function()
                    if lbl and lbl.Parent then lbl.TextColor3 = obj.Value and TH.Text or TH.SubText end
                    if sw and sw.Parent then
                        sw.BackgroundColor3 = obj.Value and TH.AccentSoft or TH.CtrlBg
                        swSt.Color = obj.Value and TH.Accent or TH.BorderStrong
                    end
                    if knob and knob.Parent then
                        knob.BackgroundColor3 = obj.Value and WHITE or TH.SubText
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
                    tw(row, 0.10, { BackgroundTransparency = 0.45 })
                    tw(rowSt, 0.10, { Transparency = 0.55 })
                end)
                conn(row.MouseLeave, function()
                    tw(row, 0.10, { BackgroundTransparency = 1 })
                    tw(rowSt, 0.10, { Transparency = 1 })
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
                    Size = UDim2.new(1, 0, 0, 39),
                    BackgroundTransparency = 1,
                    ZIndex = 6,
                }, parentContainer)
                regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(2, 0),
                    Size = UDim2.new(1, -62, 0, 18),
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
                    Size = UDim2.fromOffset(54, 19),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    Font = F_MONO,
                    TextSize = 12,
                    TextColor3 = TH.Text,
                    Text = fmtVal(val),
                    ClearTextOnFocus = false,
                    ZIndex = 7,
                }, wrap), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha"), "TextColor3", "Text")
                corner(valBox, 3)
                local valBoxStroke = themedStroke(valBox, "Border", 1, 0.08)

                local hit = mk("TextButton", {
                    Position = UDim2.fromOffset(2, 22),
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
                themedStroke(track, "Border", 1, 0.12)
                local fill = mk("Frame", {
                    Name = "NoPanelBg",
                    Size = UDim2.fromScale(0.5, 1),
                    BackgroundColor3 = WHITE,
                    BackgroundTransparency = 0,
                    BorderSizePixel = 0,
                    ZIndex = 8,
                }, track)
                corner(fill, 2)
                attachAccentGradient(fill, 0)
                local knobHalo = mk("Frame", {
                    Name = "NoPanelBg",
                    AnchorPoint = v2(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(18, 18),
                    BackgroundColor3 = TH.Accent,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ZIndex = 8,
                }, track)
                corner(knobHalo, 99)
                regAccent(knobHalo, "BackgroundColor3", "solid")
                local knob = mk("Frame", {
                    AnchorPoint = v2(0.5, 0.5),
                    Position = UDim2.fromScale(0.5, 0.5),
                    Size = UDim2.fromOffset(10, 10),
                    BackgroundColor3 = WHITE,
                    BorderSizePixel = 0,
                    ZIndex = 9,
                }, track)
                corner(knob, 99)
                stroke(knob, TH.Accent, 1.5, 0.08)
                regAccent(knob:FindFirstChildWhichIsA("UIStroke"), "Color", "solid")

                local obj = { Value = val, Min = mn, Max = mx, _cbs = {} }
                local function refresh()
                    local p = (mx > mn) and clamp((obj.Value - mn) / (mx - mn), 0, 1) or 0
                    tw(fill, 0.06, { Size = UDim2.fromScale(p, 1) })
                    tw(knob, 0.06, { Position = UDim2.fromScale(p, 0.5) })
                    tw(knobHalo, 0.06, { Position = UDim2.fromScale(p, 0.5) })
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
                conn(hit.MouseEnter, function()
                    tw(knob, 0.12, { Size = UDim2.fromOffset(12, 12) })
                    tw(knobHalo, 0.12, { BackgroundTransparency = 0.78 })
                end)
                conn(hit.MouseLeave, function()
                    if not dragging then
                        tw(knob, 0.12, { Size = UDim2.fromOffset(10, 10) })
                        tw(knobHalo, 0.12, { BackgroundTransparency = 1 })
                    end
                end)
                conn(hit.InputBegan, function(inp)
                    if inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.Touch then
                        playUiClick(1.0)
                        dragging = true
                        tw(knob, 0.10, { Size = UDim2.fromOffset(13, 13) })
                        tw(knobHalo, 0.10, { BackgroundTransparency = 0.68 })
                        tw(valBoxStroke, 0.10, { Color = TH.Accent, Transparency = 0.04 })
                        tw(valBox, 0.10, { TextColor3 = TH.Accent })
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
                        tw(knob, 0.12, { Size = UDim2.fromOffset(10, 10) })
                        tw(knobHalo, 0.12, { BackgroundTransparency = 1 })
                        tw(valBoxStroke, 0.12, { Color = TH.Border, Transparency = 0.08 })
                        tw(valBox, 0.12, { TextColor3 = TH.Text })
                    end
                end)
                conn(valBox.Focused, function()
                    tw(valBoxStroke, 0.10, { Color = TH.Accent, Transparency = 0.04 })
                    tw(valBox, 0.10, { TextColor3 = TH.Accent })
                end)
                conn(valBox.FocusLost, function()
                    tw(valBoxStroke, 0.12, { Color = TH.Border, Transparency = 0.08 })
                    tw(valBox, 0.12, { TextColor3 = TH.Text })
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
                local btn = regTheme(regTheme(mk("TextButton", {
                    Position = UDim2.fromOffset(2, 18),
                    Size = UDim2.new(1, -4, 0, 26),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    Text = "",
                    AutoButtonColor = false,
                    ZIndex = 7,
                }, wrap), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha")
                corner(btn, 4)
                local bStroke = themedStroke(btn, "Border", 1, 0.08)
                local valLbl = regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(9, 0),
                    Size = UDim2.new(1, -28, 1, 0),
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
                    TextSize = 11,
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
                    tw(bStroke, 0.10, { Color = TH.Border, Transparency = 0.08 })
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
                    local itemH, gap, padY = 24, 2, 10
                    local cnt = #obj.Values
                    local hasSearch = (cnt >= 8)
                    local topOff = hasSearch and 28 or 0
                    local totalCanvasH = max(itemH + padY, cnt * itemH + max(0, cnt - 1) * gap + padY)
                    local maxListH = clamp(floor(maxH * 0.44), 160, 290)
                    local listH = clamp(totalCanvasH + topOff, 32 + topOff, maxListH)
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
                    local scrollable = (totalCanvasH > (listH - topOff) + 1)

                    local pop = mk("Frame", {
                        Name = "Drop_" .. idx,
                        Position = UDim2.fromOffset(px, py),
                        Size = UDim2.fromOffset(bs.X, max(24, listH - 10)),
                        BackgroundColor3 = TH.DropBg,
                        BackgroundTransparency = 0,
                        Active = true,
                        ClipsDescendants = true,
                        ZIndex = 76,
                    }, overlay)
                    corner(pop, 4)
                    themedStroke(pop, "BorderStrong", 1, 0.08)
                    local popScale = mk("UIScale", { Scale = 0.96 }, pop)
                    twS(popScale, 0.13, Enum.EasingStyle.Quart, { Scale = 1 })
                    twS(pop, 0.14, Enum.EasingStyle.Quart, { Size = UDim2.fromOffset(bs.X, listH) })
                    twS(arrowLbl, 0.14, Enum.EasingStyle.Quart, { Rotation = 180 })
                    popupBackdrop.Visible = true
                    activePopup = pop
                    activePopupTrigger = btn
                    openedPopupAt = clock()
                    closePopupFn = function()
                        if arrowLbl and arrowLbl.Parent then tw(arrowLbl, 0.12, { Rotation = 0 }) end
                    end

                    local optRows = {}
                    local scroll = mk("ScrollingFrame", {
                        Position = UDim2.fromOffset(0, topOff),
                        Size = UDim2.new(1, 0, 1, -topOff),
                        BackgroundTransparency = 1,
                        Active = true,
                        ScrollingEnabled = scrollable,
                        ScrollingDirection = Enum.ScrollingDirection.Y,
                        ElasticBehavior = Enum.ElasticBehavior.Never,
                        ScrollBarThickness = scrollable and 4 or 0,
                        ScrollBarImageColor3 = TH.BorderStrong,
                        CanvasSize = UDim2.fromOffset(0, totalCanvasH),
                        AutomaticCanvasSize = Enum.AutomaticSize.None,
                        BorderSizePixel = 0,
                        ClipsDescendants = true,
                        ZIndex = 76,
                    }, pop)
                    pad(scroll, 4, scrollable and 10 or 4, 4, 4)
                    mk("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder }, scroll)

                    if hasSearch then
                        local sWrap = mk("Frame", {
                            Position = UDim2.fromOffset(4, 4),
                            Size = UDim2.new(1, -8, 0, 22),
                            BackgroundColor3 = TH.CtrlBg,
                            BackgroundTransparency = 0,
                            ZIndex = 77,
                        }, pop)
                        corner(sWrap, 3)
                        local sSt = themedStroke(sWrap, "Border", 1, 0.12)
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
                        conn(sInp.Focused, function() tw(sSt, 0.10, { Color = TH.Accent, Transparency = 0.05 }) end)
                        conn(sInp.FocusLost, function() tw(sSt, 0.10, { Color = TH.Border, Transparency = 0.12 }) end)
                        conn(sInp:GetPropertyChangedSignal("Text"), function()
                            local fq = string.lower((sInp.Text or ""):match("^%s*(.-)%s*$") or "")
                            local visCount = 0
                            for _, r in ipairs(optRows) do
                                local m = (fq == "" or string.find(r.low, fq, 1, true) ~= nil)
                                r.btn.Visible = m
                                if m then visCount += 1 end
                            end
                            local newH = max(itemH + padY, visCount * itemH + max(0, visCount - 1) * gap + padY)
                            scroll.CanvasSize = UDim2.fromOffset(0, newH)
                            scroll.CanvasPosition = v2(0, 0)
                        end)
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
                            TextSize = 12,
                            TextColor3 = isCur and TH.Accent or TH.Text,
                            TextXAlignment = Enum.TextXAlignment.Left,
                            TextTruncate = Enum.TextTruncate.AtEnd,
                            Text = (isCur and "✓ " or "  ") .. tostring(vItem),
                            AutoButtonColor = false,
                            LayoutOrder = iVal,
                            ZIndex = 77,
                        }, scroll)
                        corner(opt, 3)
                        tinsert(optRows, { btn = opt, low = string.lower(tostring(vItem)) })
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
                local ignoreChange = false
                local debounceGen = 0

                local function closeSuggest()
                    local prev = suggestPop
                    if prev then
                        pcall(function() prev:Destroy() end)
                        suggestPop = nil
                    end
                    if lib._inputPopup == prev or (lib._inputPopup and not lib._inputPopup.Parent) then
                        lib._inputPopup = nil
                    end
                    if lib._closeInputPopup == closeSuggest then
                        lib._closeInputPopup = nil
                    end
                    if dropBtn and dropBtn.Parent then tw(dropBtn, 0.12, { Rotation = 0 }) end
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
                    local rowCnt = (#items > 0) and min(8, #items) or 1
                    local estH = 22 + rowCnt * 25 + max(0, rowCnt - 1) * 2 + 10
                    local px = clamp(relX, 6, max(6, maxW - ss.X - 6))
                    local py = relY + ss.Y + 4
                    if py + estH > maxH - 8 and (relY - estH - 4) >= 8 then
                        py = relY - estH - 4
                    end

                    suggestPop = mk("Frame", {
                        Name = "InputSuggest",
                        Position = UDim2.fromOffset(px, py),
                        Size = UDim2.fromOffset(ss.X, 0),
                        AutomaticSize = Enum.AutomaticSize.Y,
                        BackgroundColor3 = TH.DropBg,
                        BackgroundTransparency = 0,
                        Active = true,
                        ClipsDescendants = true,
                        ZIndex = 76,
                    }, overlay)
                    lib._inputPopup = suggestPop
                    lib._closeInputPopup = closeSuggest
                    corner(suggestPop, 4)
                    themedStroke(suggestPop, "BorderStrong", 1, 0.08)
                    pad(suggestPop, 4, 4, 4, 4)
                    mk("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }, suggestPop)
                    local sScale = mk("UIScale", { Scale = 0.96 }, suggestPop)
                    twS(sScale, 0.12, Enum.EasingStyle.Quart, { Scale = 1 })
                    if dropBtn and dropBtn.Parent then twS(dropBtn, 0.12, Enum.EasingStyle.Quart, { Rotation = 180 }) end

                    local hdrText
                    if res.scanning and #items == 0 then
                        hdrText = "Сканирование объектов на карте..."
                    elseif #items == 0 then
                        hdrText = (res.query and res.query ~= "") and "Совпадений не найдено" or "Объекты не найдены"
                    else
                        hdrText = string.format("Подсказки (%d типов в мире)", res.totalCatalog or #items)
                    end
                    regTheme(mk("TextLabel", {
                        Size = UDim2.new(1, 0, 0, 18),
                        BackgroundTransparency = 1,
                        Font = F_REG,
                        TextSize = 11,
                        TextColor3 = TH.Muted,
                        TextXAlignment = Enum.TextXAlignment.Left,
                        Text = "  " .. hdrText,
                        LayoutOrder = 0,
                        ZIndex = 77,
                    }, suggestPop), "TextColor3", "Muted")

                    for i = 1, min(8, #items) do
                        local it = items[i]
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
                        local rowBar = mk("Frame", {
                            Name = "NoPanelBg",
                            AnchorPoint = v2(0, 0.5),
                            Position = UDim2.new(0, 0, 0.5, 0),
                            Size = UDim2.fromOffset(2, 15),
                            BackgroundColor3 = TH.Accent,
                            BackgroundTransparency = 1,
                            BorderSizePixel = 0,
                            ZIndex = 78,
                        }, row)
                        corner(rowBar, 1)
                        regAccent(rowBar, "BackgroundColor3", "solid")
                        regTheme(mk("TextLabel", {
                            Position = UDim2.fromOffset(8, 0),
                            Size = UDim2.new(1, -92, 1, 0),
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
                            Size = UDim2.fromOffset(80, 25),
                            BackgroundTransparency = 1,
                            Font = F_REG,
                            TextSize = 11,
                            TextColor3 = TH.SubText,
                            TextXAlignment = Enum.TextXAlignment.Right,
                            Text = (it.kind == "Model" and "Model · " or "") .. "×" .. tostring(it.count or 1),
                            ZIndex = 78,
                        }, row), "TextColor3", "SubText")
                        conn(row.MouseEnter, function()
                            tw(row, 0.08, { BackgroundTransparency = 0.20 })
                            tw(rowBar, 0.08, { BackgroundTransparency = 0 })
                        end)
                        conn(row.MouseLeave, function()
                            tw(row, 0.08, { BackgroundTransparency = 1 })
                            tw(rowBar, 0.08, { BackgroundTransparency = 1 })
                        end)
                        conn(row.MouseButton1Down, function()
                            playUiClick(1.10)
                            ignoreChange = true
                            obj:SetValue(it.insertText)
                            ignoreChange = false
                            closeSuggest()
                        end)
                    end
                end

                function obj:RefreshSuggestions()
                    if suggestPop and suggestPop.Parent then
                        rebuildSuggest()
                    end
                end

                conn(dropBtn.MouseEnter, function() tw(dropBtn, 0.08, { TextColor3 = TH.Accent }) end)
                conn(dropBtn.MouseLeave, function() tw(dropBtn, 0.08, { TextColor3 = TH.SubText }) end)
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
                            task.delay(0.30, function()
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
                    task.delay(0.16, function()
                        if tb and not tb:IsFocused() then closeSuggest() end
                    end)
                end)
                conn(UIS.InputBegan, function(inp)
                    if lib._unloaded or not (suggestPop and suggestPop.Parent) then return end
                    if inp.UserInputType == Enum.UserInputType.Keyboard and inp.KeyCode == Enum.KeyCode.Escape then
                        closeSuggest()
                    elseif inp.UserInputType == Enum.UserInputType.MouseButton1 or inp.UserInputType == Enum.UserInputType.MouseButton2 then
                        local mp = UIS:GetMouseLocation()
                        if not pointInGui(suggestPop, mp) and not pointInGui(tbWrap, mp) then
                            closeSuggest()
                        end
                    end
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
                    if not tb:IsFocused() then tw(tStroke, 0.10, { Color = TH.BorderStrong, Transparency = 0.04 }) end
                end)
                conn(tbWrap.MouseLeave, function()
                    if not tb:IsFocused() then tw(tStroke, 0.10, { Color = TH.Border, Transparency = 0.08 }) end
                end)
                conn(tb.Focused, function() tw(tStroke, 0.12, { Color = TH.Accent, Transparency = 0.04 }) end)
                conn(tb.FocusLost, function()
                    tw(tStroke, 0.12, { Color = TH.Border, Transparency = 0.08 })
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
                    Size = UDim2.new(1, 0, 0, 29),
                    BackgroundColor3 = TH.CtrlBg,
                    BackgroundTransparency = TH.CtrlAlpha,
                    Font = F_MED,
                    TextSize = 13,
                    TextColor3 = TH.Text,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    Text = tostring(o.Text or "Button"),
                    AutoButtonColor = false,
                    ZIndex = 7,
                }, parentContainer), "BackgroundColor3", "CtrlBg"), "BackgroundTransparency", "CtrlAlpha"), "TextColor3", "Text")
                corner(btn, 4)
                local st = themedStroke(btn, "Border", 1, 0.08)
                local btnScale = mk("UIScale", { Scale = 1 }, btn)
                local btnBar = mk("Frame", {
                    Name = "NoPanelBg",
                    AnchorPoint = v2(0, 0.5),
                    Position = UDim2.new(0, 0, 0.5, 0),
                    Size = UDim2.new(0, 2, 1, -12),
                    BackgroundColor3 = TH.Accent,
                    BackgroundTransparency = 1,
                    BorderSizePixel = 0,
                    ZIndex = 8,
                }, btn)
                corner(btnBar, 1)
                regAccent(btnBar, "BackgroundColor3", "solid")
                conn(btn.MouseEnter, function()
                    tw(btn, 0.10, { BackgroundColor3 = TH.CtrlHover, BackgroundTransparency = 0 })
                    tw(st, 0.10, { Color = TH.Accent, Transparency = 0.04 })
                    tw(btnBar, 0.10, { BackgroundTransparency = 0 })
                end)
                conn(btn.MouseLeave, function()
                    tw(btn, 0.10, { BackgroundColor3 = TH.CtrlBg, BackgroundTransparency = TH.CtrlAlpha })
                    tw(st, 0.10, { Color = TH.Border, Transparency = 0.08 })
                    tw(btnBar, 0.10, { BackgroundTransparency = 1 })
                end)
                conn(btn.MouseButton1Click, function()
                    playUiClick(1.06)
                    btnScale.Scale = 0.97
                    twS(btnScale, 0.14, Enum.EasingStyle.Back, { Scale = 1 })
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
                            BackgroundTransparency = 0,
                            Active = true,
                            ZIndex = 75,
                        }, overlay)
                        corner(pop, 4)
                        themedStroke(pop, "BorderStrong", 1, 0.08)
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
                            TextSize = 12,
                            TextColor3 = TH.Text,
                            Text = "#" .. cObj.Value:ToHex(),
                            ClearTextOnFocus = false,
                            ZIndex = 76,
                        }, pop)
                        corner(hexBox, 3)
                        stroke(hexBox, TH.BorderStrong, 1, 0.12)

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
                        Size = UDim2.fromOffset(64, 20),
                        BackgroundColor3 = TH.CtrlBg,
                        BackgroundTransparency = TH.CtrlAlpha,
                        Font = F_MONO,
                        TextSize = 12,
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
            if order == 1 or order == 6 or order == 7 or order == 10 then
                local secTxt = (order == 1 and "БОЙ И ФАРМ") or (order == 6 and "ВХ И УГРОЗЫ") or (order == 7 and "ВИЗУАЛ И МИР") or "СИСТЕМА"
                regTheme(mk("TextLabel", {
                    Size = UDim2.new(1, 0, 0, 16),
                    BackgroundTransparency = 1,
                    Font = F_BOLD,
                    TextSize = 10,
                    TextColor3 = TH.Muted,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    Text = "  " .. secTxt,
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
            local btnStroke = stroke(btn, TH.Border, 1, 1)

            local bar = mk("Frame", {
                AnchorPoint = v2(0, 0.5),
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.new(0, 2, 1, -6),
                BackgroundColor3 = TH.Accent,
                BorderSizePixel = 0,
                Visible = false,
                ZIndex = 8,
            }, btn)
            corner(bar, 1)
            regAccent(bar, "BackgroundColor3", "solid")

            local ic = buildIcon(btn, iconKind, TH.SubText)
            ic.box.Position = UDim2.fromOffset(10, 6)
            local iconScale = mk("UIScale", { Scale = 1 }, ic.box)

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

            local tabObj = { name = name, btn = btn, btnStroke = btnStroke, bar = bar, lbl = lbl, activeDot = activeDot, icon = ic, iconScale = iconScale, page = page, leftCol = leftCol, rightCol = rightCol }
            function tabObj:SetActiveDot(v)
                if activeDot and activeDot.Parent then
                    activeDot.Visible = v and true or false
                end
            end
            tinsert(win._tabs, tabObj)

            conn(btn.MouseEnter, function()
                if win._activeTab ~= tabObj then
                    tw(btn, 0.10, { BackgroundColor3 = TH.CtrlHover, BackgroundTransparency = 0.48 })
                    tw(lbl, 0.10, { Position = UDim2.fromOffset(33, 0) })
                end
            end)
            conn(btn.MouseLeave, function()
                if win._activeTab ~= tabObj then
                    tw(btn, 0.10, { BackgroundTransparency = 1 })
                    tw(lbl, 0.10, { Position = UDim2.fromOffset(30, 0) })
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
                corner(card, 4)
                local cst = themedStroke(card, "Border", 1, 0.10)
                conn(card.MouseEnter, function() tw(cst, 0.12, { Color = TH.BorderStrong, Transparency = 0.04 }) end)
                conn(card.MouseLeave, function() tw(cst, 0.12, { Color = TH.Border, Transparency = 0.10 }) end)
                local hdr = regTheme(mk("Frame", {
                    Name = "CardHdr",
                    Size = UDim2.new(1, 0, 0, 28),
                    BackgroundColor3 = TH.CardHead,
                    BackgroundTransparency = 0.08,
                    ZIndex = 6,
                }, card), "BackgroundColor3", "CardHead")
                corner(hdr, 4)
                do
                    local hBar = mk("Frame", {
                        Name = "NoPanelBg",
                        AnchorPoint = v2(0, 0.5),
                        Position = UDim2.new(0, 0, 0.5, 0),
                        Size = UDim2.fromOffset(2, 14),
                        BackgroundColor3 = TH.Accent,
                        BorderSizePixel = 0,
                        ZIndex = 7,
                    }, hdr)
                    corner(hBar, 1)
                    regAccent(hBar, "BackgroundColor3", "solid")
                    mk("UIGradient", {
                        Rotation = 90,
                        Color = ColorSequence.new({
                            ColorSequenceKeypoint.new(0, WHITE),
                            ColorSequenceKeypoint.new(1, rgb(225, 225, 232)),
                        }),
                    }, hdr)
                end
                local hdrLine = regTheme(mk("Frame", {
                    Position = UDim2.new(0, 0, 1, -1),
                    Size = UDim2.new(1, 0, 0, 1),
                    BackgroundColor3 = TH.Border,
                    BackgroundTransparency = 0.18,
                    BorderSizePixel = 0,
                    ZIndex = 7,
                }, hdr), "BackgroundColor3", "Border")
                regTheme(mk("TextLabel", {
                    Position = UDim2.fromOffset(11, 0),
                    Size = UDim2.new(1, -31, 1, 0),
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
                    Position = UDim2.fromOffset(0, 28),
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
                    twS(chev, 0.16, Enum.EasingStyle.Quart, { Rotation = collapsed and -90 or 0 })
                    task.defer(syncPageCanvas)
                    if not silent then playUiClick(collapsed and 0.94 or 1.08) end
                end
                local function expandGroup()
                    if collapsed then setCollapsed(false, true) end
                end
                conn(hdrBtn.MouseEnter, function()
                    tw(chev, 0.12, { TextColor3 = TH.Text })
                    tw(hdr, 0.12, { BackgroundTransparency = 0 })
                end)
                conn(hdrBtn.MouseLeave, function()
                    tw(chev, 0.12, { TextColor3 = TH.SubText })
                    tw(hdr, 0.12, { BackgroundTransparency = 0.08 })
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

