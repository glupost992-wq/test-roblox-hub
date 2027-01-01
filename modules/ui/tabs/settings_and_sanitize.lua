do
    local DISABLE_SECTIONS = { "Aimbot", "Radar", "Crosshair", "Objects", "Vehicles", "SelfChams", "ThirdPerson", "ChinaHat", "JumpRings", "FootstepRings", "Proximity", "LookingAlert", "PlayerAura", "ParticleTrail", "Afterimage", "Satellites", "AnimeWings" }
    local function disableAll()
        local root = cfg()
        local E, H, O, W, V = root.ESP, root.Hitmarker, root.Overlay, root.World, root.Vignette
        E.Enabled, E.Skeleton, E.ShowTracer, E.OffscreenArrows, E.Chams, E.VisibleCheck = false, false, false, false, false, false
        E.PriorityTarget, E.BoxFill, E.HeadDot, E.LookLine, E.DamageNumbers, E.HideDefaultTags, E.ShowNPCs = false, false, false, false, false, false, false
        H.Enabled, H.KillEffect = false, false
        O.Watermark, O.Keybinds, O.TargetHUD, O.Speedometer, O.SpeedLines, O.DragHUD = false, false, false, false, false, false
        W.Preset, W.SkyPreset, W.Weather = "None", "Auto", "None"
        W.Shaders, W.TimeEnabled, W.FOVEnabled, W.SpeedFOV, W.NoFog, W.AmbientEnabled, W.Grading, W.BloomEnabled = false, false, false, false, false, false, false, false
        W.Fullbright, W.NoShadows, W.NoEffects, W.ExposureEnabled = false, false, false, false
        root.Aimbot.SilentAim = false
        root.Aimbot.SilentWallbang = false
        root.Aimbot.SilentMagicBullet = false
        root.Aimbot.SilentRapidFire = false
        root.Aimbot.SilentAutoFire = false
        root.Aimbot.AutoFire = false
        root.Aimbot.TriggerEnabled = false
        if root.Weapon then
            local Wp = root.Weapon
            Wp.NoRecoil, Wp.NoSpread, Wp.InfAmmo = false, false, false
            Wp.FastReload, Wp.InstantReload, Wp.NoEquipDelay = false, false, false
            Wp.RangeBoost, Wp.BulletSpeedBoost, Wp.NoBulletDrop = false, false, false
        end
        if root.Westbound then
            local Wb = root.Westbound
            Wb.RapidFire, Wb.FullAuto, Wb.NoShotCooldown = false, false, false
            Wb.InfClip, Wb.FastReload, Wb.InstantReload = false, false, false
            Wb.NoRecoil, Wb.NoSpread, Wb.NoEquipDelay = false, false, false
            Wb.NoForceZoom, Wb.NoScopeOverlay = false, false
            Wb.DynMagnet, Wb.DynInfinite, Wb.DynCursorThrow, Wb.DynFastThrow, Wb.DynESP = false, false, false, false, false
            Wb.ServerInvisible, Wb.ServerInvisGun, Wb.GunVisual, Wb.CharVisual, Wb.AnimalESP = false, false, false, false, false
            Wb.ChestESP, Wb.ChestInstantLoot, Wb.ChestAutoFarm = false, false, false
        end
        if root.Protection then
            local Pr = root.Protection
            Pr.AntiFling, Pr.AntiRagdoll, Pr.AntiSit, Pr.AntiAFK = false, false, false, false
            Pr.AutoRespawn, Pr.RespawnTPBack, Pr.NoFallDamage = false, false, false
        end
        if root.Grind then
            local Gr = root.Grind
            Gr.TimeSkipEnabled = false
            Gr.AutoPickupEnabled = false
            Gr.PickupShowESP = false
            Gr.PromptAuraEnabled = false
            Gr.ClickAuraEnabled = false
            Gr.AutoClickEnabled = false
            Gr.AutoRebirth = false
            Gr.AutoCollectorPads = false
            Gr.AutoFarmEnabled = false
        end
        if root.Optimization then
            root.Optimization.FPSBoostLevel = "Выкл (Off)"
        end
        local M = root.Movement
        M.FlyEnabled, M.SpeedEnabled, M.TPSpeedEnabled, M.VehSpeedEnabled, M.VehFlyEnabled, M.VehNoClip, M.NoClip, M.InfJump, M.JumpEnabled, M.GravityEnabled, M.BhopEnabled = false, false, false, false, false, false, false, false, false, false, false
        M.DashEnabled, M.ClickTPEnabled, M.SpiderEnabled, M.AntiVoid, M.NoSlowdown, M.AirControl, M.GlideEnabled, M.WalkOnWater, M.AirFreeze = false, false, false, false, false, false, false, false, false
        local C = root.Combat
        C.AutoClosest, C.Tracer, C.LookAtTarget, C.TargetGlue, C.MeleeBackTP = false, false, false, false, false
        C.DesyncEnabled, C.DesyncRig, C.AutoVoidOnHit, C.AutoVoidLowHP, C.StrafeEnabled, C.StrafeVis = false, false, false, false, false, false
        C.HitboxEnabled, C.SpinEnabled, C.JitterYaw, C.LeanEnabled, C.CrouchEnabled, C.AutoPeek, C.FakeLag = false, false, false, false, false, false, false
        Combat.setSpectate(nil)
        V.LowHP, V.KillFlash, root.Misc.JoinLeave = false, false, false
        for _, sec in ipairs(DISABLE_SECTIONS) do root[sec].Enabled = false end
        if root.Objects then root.Objects.PickMode = false end
        if Obj and Obj.stopFly then Obj.stopFly() end
        hudState.drag = nil
        DamageFX.destroy()
        Fx.destroySelfChams()
        Fx.clearLocalEffects()
        ThirdPerson.restore()
        Aimbot.cleanup()
        if Westbound and Westbound.cleanup then Westbound.cleanup() end
        Movement.cleanup()
        Combat.cleanup()
        WorldMod.restore()
        TagsFX.restore()
        Aware.cleanup()
        syncUI()
        resyncChams()
    end

    CUR_TAB, CUR_GROUP = "Настройки UI", "Управление меню"
    local ui = Tabs.UI:AddLeftGroupbox("Управление меню")
    ui:AddLabel("Клавиша меню"):AddKeyPicker("MenuKey", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Клавиша меню",
    })
    regSearch("Клавиша открытия меню", "Назначьте клавишу, чтобы скрывать или открывать окно меню (по умолчанию выключена — None)")
    addToggle(ui, "UiPlexusOn", "Эффекты фона окна", { "UI", "Plexus" },
        "Анимированные частицы и сетка на фоне окна меню (работают только при открытом меню).")
    addDropdown(ui, "UiBgFxMode", "Режим эффекта фона", { "UI", "BgFxMode" }, { "Смешанный", "Сетка (Plexus)", "Искры Эрис" },
        "Смешанный — геометрия Plexus + искры Эрис; можно оставить только сетку или только летающие алые/золотые искры.")
    addToggle(ui, "UiMenuBlur", "Размытие мира (Blur)", { "UI", "MenuBlur" },
        "Мягко размывает игровой мир за окном (BlurEffect), пока открыто меню.",
        function()
            if Window and Window.SyncMenuBlur then Window:SyncMenuBlur() end
        end)
    addSlider(ui, "UiScale", "Масштаб интерфейса", { "UI", "UiScale" }, 0.80, 1.30, 2,
        "Плавно масштабирует главное окно и окно 3D превью под любое разрешение экрана.",
        function()
            if Window and Window.ApplyUiScale then Window:ApplyUiScale() end
        end)
    addToggle(ui, "UiSounds", "Звуки интерфейса", { "UI", "UiSounds" },
        "Тихий тактильный клик при переключении вкладок, тумблеров и кнопок.")
    addToggle(ui, "UiMiniBtn", "Мини-кнопка меню", { "UI", "MiniButton" },
        "Показывает компактную перетаскиваемую кнопку на экране, когда меню скрыто.",
        function()
            if Window and Window.SyncMiniButton then Window:SyncMiniButton() end
        end)
    addToggle(ui, "UiHideOtherGames", "Скрывать вкладки других игр", { "UI", "HideOtherGameTabs" },
        "Скрывает профильные вкладки игр (например, Westbound), если вы сейчас запущены на другом сервере.",
        function()
            if syncGameTabsVisibility then syncGameTabsVisibility() end
        end)
    addToggle(ui, "UiChibiOn", "Чиби Эрис (маскот)", { "UI", "ChibiEris" },
        "Анимированная Чиби Эрис в углу окна меню (можно перетаскивать по окну и нажимать для фраз).",
        function()
            if UiBg and UiBg.applyChibi then UiBg.applyChibi() end
        end)
    withDep(ui, "UiChibiOn", true, function(d)
        addInput(d, "UiChibiId", "Гифка/Арт Чиби (URL/ID)", { "UI", "ChibiId" }, "eris:chibi, https://...gif или ID",
            "По умолчанию одна встроенная GIF Эрис, либо прямая ссылка на .gif/.png/.jpg или Roblox ID.",
            function()
                if isSyncingUI or (UiBg and UiBg._suppressChibiCb) then return end
                if UiBg and UiBg.clearChibiFailures then UiBg.clearChibiFailures() end
                if UiBg and UiBg.applyChibi then UiBg.applyChibi() end
            end)
        addSlider(d, "UiChibiSize", "Размер Чиби (px)", { "UI", "ChibiSize" }, 64, 128, 0,
            "Размер рамки анимированной Чиби Эрис в окне меню.",
            function()
                if Window and Window.SyncChibiStyle then Window:SyncChibiStyle() end
            end)
        addSlider(d, "UiChibiSpeed", "Скорость GIF Чиби", { "UI", "ChibiSpeed" }, 0.50, 2.00, 2,
            "Множитель скорости воспроизведения кадров гифки Чиби Эрис.")
        addDropdown(d, "UiChibiClearMode", "Очистка кадров GIF", { "UI", "ChibiClearMode" },
            { "Авто", "Всегда очищать", "По стандарту GIF" },
            "Авто — исправляет наслоение прозрачных стикер-гифок (в т.ч. с disposal 0/1). Всегда очищать — принудительно стирает прошлый кадр.",
            function()
                if isSyncingUI then return end
                if UiBg and UiBg.invalidateChibiFrames then UiBg.invalidateChibiFrames() end
            end)
        d:AddButton({
            Text = "Очистить кэш гифок и фонов",
            Tooltip = "Удаляет кэшированные кадры GIF и арты с диска и загружает их заново.",
            Func = function()
                if UiBg and UiBg.clearDiskCache then UiBg.clearDiskCache() end
            end,
        })
    end)
    addDropdown(ui, "UiThemePreset", "Тема меню", { "UI", "Theme" },
        (Library and Library._themeOrder) or { "Crimson Eris", "Neverlose", "Obsidian Dark", "Midnight Violet", "Sakura Night", "Emerald Mint", "Frost Light" },
        "Готовые цветовые темы оформления для всего окна меню (по умолчанию — Crimson Eris).",
        function(v)
            local syncOrLoad = isSyncingUI or (Library and Library._loadingConfig)
            local th = Library and Library.ApplyTheme and Library:ApplyTheme(v, not syncOrLoad)
            if not syncOrLoad and th then
                cfg().UI.UiAccent = th.Accent
                safeSet("UiAccentCol", th.Accent)
            end
        end)
    addColorPicker(ui, "UiAccentCol", "Акцент меню", { "UI", "UiAccent" },
        function(c)
            if Library and Library.SetAccent then Library:SetAccent(c) end
        end)
    ui:AddButton({
        Text = "Выключить всё",
        Tooltip = "Моментально выключает все активные модули (ВХ, эффекты, радар, HUD и мир) без выгрузки самого хаба.",
        Func = function()
            disableAll()
            pcall(function()
                Library:Notify({ Title = "glupost hub", Description = "Все модули выключены", Time = 3 })
            end)
        end,
    })
    regSearch("Выключить всё", "Отключает все активные модули без выгрузки")
    ui:AddButton({
        Text = "Сбросить автоконфиг",
        Tooltip = "Удаляет файл автозагрузки SaveManager и выключает все модули, чтобы при следующем запуске всё точно стартовало с нуля.",
        Func = function()
            pcall(function()
                if isfile and delfile and isfile("glupost_hub/configs/settings/autoload.txt") then
                    delfile("glupost_hub/configs/settings/autoload.txt")
                end
            end)
            disableAll()
            pcall(function()
                Library:Notify({ Title = "Autoload", Description = "Автозагрузка сброшена, всё выключено", Time = 3 })
            end)
        end,
    })
    regSearch("Сбросить автоконфиг (Autoload)", "Удаляет автозагрузку и сбрасывает модули")
    ui:AddButton({
        Text = "Выгрузить скрипт",
        Tooltip = "Полностью останавливает все циклы, удаляет эффекты, чистит Drawing и возвращает стандартную камеру/освещение.",
        Func = function()
            if getgenv_()._GlupostUnload then getgenv_()._GlupostUnload() end
        end,
    })
    regSearch("Выгрузить скрипт", "Полная остановка и выгрузка хаба")
    if Options.MenuKey then
        Library.ToggleKeybind = Options.MenuKey
        Options.MenuKey:OnChanged(function(v)
            if Window and Window._keyHintLbl and Window._keyHintLbl.Parent then
                Window._keyHintLbl.Text = (v == "" or v == "None") and "" or ("[" .. v .. "]")
            end
            if Window and Window.SyncMiniButton then Window:SyncMiniButton() end
        end)
    end

    CUR_GROUP = "Горячие клавиши"
    local kb = Tabs.UI:AddLeftGroupbox("Горячие клавиши")
    kb:AddLabel("ВХ (ESP)"):AddKeyPicker("KeyESP", { Default = "None", Mode = "Toggle", NoUI = true, Text = "ВХ (ESP)" })
    kb:AddLabel("Тип рамки"):AddKeyPicker("KeyBox", { Default = "None", Mode = "Toggle", NoUI = true, Text = "Тип рамки" })
    kb:AddLabel("Скелет"):AddKeyPicker("KeySkel", { Default = "None", Mode = "Toggle", NoUI = true, Text = "Скелет" })
    kb:AddLabel("3-е лицо"):AddKeyPicker("KeyTP", { Default = "None", Mode = "Toggle", NoUI = true, Text = "3-е лицо" })
    regSearch("Горячие клавиши", "Бинды ВХ, рамки, скелета и 3-го лица (по умолчанию None)")

    local function applyStylePreset(name, patch)
        local root = cfg()
        for sec, tbl in pairs(patch) do
            if type(tbl) == "table" and type(root[sec]) == "table" then
                for k, v in pairs(tbl) do
                    if type(v) == "table" and type(root[sec][k]) == "table" then
                        for ck, cv in pairs(v) do root[sec][k][ck] = cv end
                    else
                        root[sec][k] = v
                    end
                end
            end
        end
        if not root.SelfChams.Enabled then Fx.destroySelfChams() end
        syncUI()
        applyESPSync()
        resyncChams()
        pcall(function()
            Library:Notify({ Title = "Пресет", Description = "Применён стиль: " .. name, Time = 3 })
        end)
    end

    CUR_GROUP = "Быстрые пресеты стиля"
    local pr = Tabs.UI:AddRightGroupbox("Быстрые пресеты стиля")
    pr:AddButton({
        Text = "Чистый минимум (Minimal)",
        Tooltip = "Аккуратный лёгкий ВХ с уголками, классический прицел, хитмаркер и минимум эффектов для максимального FPS.",
        Func = function()
            applyStylePreset("Clean Minimal", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxGlow = false, NamePlate = false, SkeletonJoints = false, BoxFill = true, FillOpacity = 0.06, Chams = false, Skeleton = false, ShowTracer = false, LookLine = false, DamageNumbers = false },
                Radar = { Enabled = false },
                LookingAlert = { Enabled = false },
                FootstepRings = { Enabled = false },
                Proximity = { Enabled = false },
                ThirdPerson = { Enabled = false },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = false, SpeedLines = false, Accent = Color3.fromRGB(100, 185, 255) },
                Crosshair = { Enabled = true, Style = "Classic", Size = 6, Gap = 3, Dot = true, Dynamic = false, Spin = false, Color = Color3.fromRGB(235, 245, 255) },
                Hitmarker = { Enabled = true },
                Vignette = { LowHP = true, KillFlash = true },
                SelfChams = { Enabled = false },
                Afterimage = { Enabled = false },
                Satellites = { Enabled = false },
                ChinaHat = { Enabled = false },
                PlayerAura = { Enabled = false },
                ParticleTrail = { Enabled = false },
                JumpRings = { Enabled = false },
                AnimeWings = { Enabled = false },
                World = { Preset = "None", SkyPreset = "Auto", Weather = "None", Shaders = false, NoFog = false, FOVEnabled = false, SpeedFOV = false, TimeEnabled = false, Grading = false, AmbientEnabled = false, BloomEnabled = false },
            })
        end,
    })
    regSearch("Пресет: Чистый минимум / Киберпанк / Ледяное стекло / Тактический / Токио Неон / Кровавая луна / Сакура / Годзё / Кицунэ", "Готовые стили оформления и аниме-пресеты")
    local function worldFromPreset(presetName, extra)
        local w = { Preset = presetName }
        local wp, target = C.WORLD_PRESETS[presetName], cfg().World
        if wp then
            for k, val in pairs(wp) do
                if target[k] ~= nil then w[k] = val end
            end
        end
        if extra then for k, val in pairs(extra) do w[k] = val end end
        return w
    end

    pr:AddButton({
        Text = "Киберпанк (Edgerunner)",
        Tooltip = "Включает Liquid Glass чамсы на себя, шлейф Sandevistan, кибер-корону, 3D-ауру Orbitals, спидометр и атмосферу Cyberpunk.",
        Func = function()
            applyStylePreset("Cyberpunk Edgerunner", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08, Chams = true, ChamsTransparency = 0.5 },
                SelfChams = { Enabled = true, Style = "Liquid Glass", FillTransparency = 0.58, OutlineTransparency = 0.2, IncludeTools = true, FillColor = rgb(120, 225, 255), OutlineColor = rgb(220, 140, 255) },
                Afterimage = { Enabled = true, Style = "Sandevistan", FadeMode = "Glitch", Material = "Neon", ConnectArc = true, SolidGlow = true, TriggerMode = "Moving", Interval = 0.04, Lifetime = 0.48, Transparency = 0.36 },
                ParticleTrail = { Enabled = false },
                AnimeWings = { Enabled = false },
                Satellites = { Enabled = false },
                ChinaHat = { Enabled = true, Shape = "Crown", Style = "Cyber", Size = 1.45, Opacity = 0.65 },
                PlayerAura = { Enabled = true, Shape = "Orbitals", Style = "Cyber", Size = 2.6, Transparency = 0.72, Particles = true, GlowLight = true },
                JumpRings = { Enabled = true, Shape = "Ring", Style = "Cyber", MaxRadius = 5.0, Lifetime = 0.65, Sparks = true },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, Accent = rgb(0, 235, 200) },
                Hitmarker = { Enabled = true, KillEffect = true },
                Vignette = { LowHP = true, KillFlash = true, KillColor = rgb(0, 245, 205) },
                World = worldFromPreset("Cyberpunk", { SkyPreset = "Auto", Weather = "CyberDust", WeatherIntensity = 0.65, SpeedFOV = true, SpeedFOVMax = 16 }),
            })
        end,
    })
    pr:AddButton({
        Text = "Ледяное стекло (Liquid Frost)",
        Tooltip = "Холодная зимняя тема: ледяное стекло на персонаже, звёздная спираль шлейфа Frost, аура Helix, снег и Cold Frost.",
        Func = function()
            applyStylePreset("Liquid Frost", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08, Chams = false },
                SelfChams = { Enabled = true, Style = "Liquid Glass", FillTransparency = 0.55, OutlineTransparency = 0.16, IncludeTools = true, FillColor = rgb(150, 225, 255), OutlineColor = rgb(240, 252, 255) },
                Afterimage = { Enabled = false },
                AnimeWings = { Enabled = false },
                Satellites = { Enabled = false },
                ParticleTrail = { Enabled = true, Mode = "Helix", Pattern = "Starlight", Style = "Frost", Lifetime = 0.55, Width = 0.16, Speed = 1.15, Sparks = true },
                ChinaHat = { Enabled = true, Shape = "Halo", Style = "Aurora", Size = 1.45, Opacity = 0.65 },
                PlayerAura = { Enabled = true, Shape = "Helix", Style = "Aurora", Size = 2.6, Transparency = 0.72, Particles = true, GlowLight = false },
                JumpRings = { Enabled = true, Shape = "Ring", Style = "Aurora", MaxRadius = 4.8, Lifetime = 0.68, Sparks = true },
                Overlay = { Watermark = true, Keybinds = false, TargetHUD = true, Speedometer = false, Accent = rgb(130, 210, 255) },
                World = worldFromPreset("Cold Frost", { SkyPreset = "Auto", Weather = "Snow", WeatherIntensity = 0.7, SpeedFOV = false }),
            })
        end,
    })
    pr:AddButton({
        Text = "Тактический (Awareness)",
        Tooltip = "Боевой набор для контроля карты: скелет, линии взгляда, радар, тревога взгляда, кольца шагов и звук приближения.",
        Func = function()
            applyStylePreset("Tactical Awareness", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.07, Skeleton = true, LookLine = true, ShowTool = true, DamageNumbers = true },
                Radar = { Enabled = true, Size = 152, Range = 200, ShowLookDir = true },
                LookingAlert = { Enabled = true, MaxDistance = 320, Angle = 14, RequireLoS = true },
                FootstepRings = { Enabled = true, MaxDistance = 120, MaxRadius = 3.4, Lifetime = 0.58 },
                Proximity = { Enabled = true, Distance = 85, SpatialSound = true },
                Crosshair = { Enabled = true, Style = "Classic", Size = 6, Gap = 3, Dot = true, Dynamic = true },
                Hitmarker = { Enabled = true },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Accent = Color3.fromRGB(100, 185, 255) },
                Vignette = { LowHP = true, KillFlash = true },
            })
        end,
    })
    pr:AddButton({
        Text = "Токио Неон (Anime FX)",
        Tooltip = "3D-кристалл над головой, аура Galaxy, спутники-кристаллы со шлейфами, Speed Lines, лепестки Sakura и Tokyo Neon.",
        Func = function()
            applyStylePreset("Tokyo Neon Anime FX", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08, DamageNumbers = true },
                SelfChams = { Enabled = true, Style = "Liquid Glass", FillTransparency = 0.55, OutlineTransparency = 0.14, Reflectance = 0.42, IncludeTools = true, FillColor = rgb(110, 215, 255), OutlineColor = rgb(255, 115, 215) },
                Afterimage = { Enabled = false },
                ParticleTrail = { Enabled = false },
                AnimeWings = { Enabled = false },
                ChinaHat = { Enabled = true, Shape = "Crystal", Style = "Cyber", Size = 1.45, Height = 0.65, Opacity = 0.65 },
                PlayerAura = { Enabled = true, Shape = "Galaxy", Style = "Cyber", Size = 2.7, Transparency = 0.7, Particles = true, GlowLight = true },
                Satellites = { Enabled = true, Count = 3, Shape = "Star", Style = "Cyber", Radius = 3.2, Height = 0.8, Speed = 1.5, Size = 0.45, Trail = false },
                JumpRings = { Enabled = true, Shape = "Ring", Style = "Cyber", MaxRadius = 5.0, Lifetime = 0.65, Sparks = true },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, SpeedLines = true, SpeedLinesMinSpeed = 20, SpeedLinesOpacity = 0.65, SpeedLinesColor = rgb(0, 235, 255), Accent = rgb(0, 225, 255) },
                World = worldFromPreset("Tokyo Neon", { SkyPreset = "Auto", Weather = "Sakura", WeatherIntensity = 0.75, SpeedFOV = true, SpeedFOVMax = 15 }),
            })
        end,
    })
    pr:AddButton({
        Text = "Кровавая луна (Crimson)",
        Tooltip = "Агрессивная алая тема: алое стекло на скине, огненный Sandevistan, аура Sigil, спутники-полумесяцы, BloodRain и Crimson Void.",
        Func = function()
            applyStylePreset("Crimson Moon", {
                ESP = { Enabled = true, BoxType = "3D Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.07, DamageNumbers = true },
                SelfChams = { Enabled = true, Style = "Liquid Glass", FillTransparency = 0.58, OutlineTransparency = 0.12, Reflectance = 0.38, IncludeTools = true, FillColor = rgb(255, 65, 85), OutlineColor = rgb(255, 120, 135) },
                Afterimage = { Enabled = true, Style = "Inferno", FadeMode = "Ascend", Material = "Neon", ConnectArc = true, SolidGlow = true, TriggerMode = "Moving", Interval = 0.04, Lifetime = 0.48, Transparency = 0.38 },
                ParticleTrail = { Enabled = false },
                AnimeWings = { Enabled = false },
                ChinaHat = { Enabled = true, Shape = "Crown", Style = "Flame", Size = 1.45, Opacity = 0.65 },
                PlayerAura = { Enabled = true, Shape = "Sigil", Style = "Flame", Size = 2.8, Transparency = 0.72, Particles = true, GlowLight = true },
                Satellites = { Enabled = true, Count = 3, Shape = "Crescent", Style = "Flame", Radius = 3.2, Height = 0.7, Speed = 1.8, Size = 0.45, Trail = false },
                JumpRings = { Enabled = true, Shape = "Ring", Style = "Flame", MaxRadius = 5.2, Lifetime = 0.65, Sparks = true },
                Crosshair = { Enabled = true, Style = "X-Cross", Size = 6, Gap = 4, Dot = true, Color = rgb(255, 90, 110) },
                Hitmarker = { Enabled = true, Style = "Diamond", KillEffect = true, Color = rgb(255, 110, 125), KillColor = rgb(255, 45, 70) },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, Accent = rgb(255, 65, 88) },
                Vignette = { LowHP = true, KillFlash = true, KillColor = rgb(255, 55, 80) },
                World = worldFromPreset("Crimson Void", { SkyPreset = "Auto", Weather = "BloodRain", WeatherIntensity = 0.65, SpeedFOV = true, SpeedFOVMax = 15 }),
            })
        end,
    })
    pr:AddButton({
        Text = "Сакура Закат (Sakura)",
        Tooltip = "Аниме-эстетика: гекса-обруч CyberRing, атомная аура Atom, спутники-сакура, ленты Spiral Halo, сакура-стекло и Sakura Dusk.",
        Func = function()
            applyStylePreset("Sakura Dusk", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08 },
                SelfChams = { Enabled = true, Style = "Sakura", FillTransparency = 0.56, OutlineTransparency = 0.16, Reflectance = 0.38, IncludeTools = true, FillColor = rgb(255, 175, 215), OutlineColor = rgb(255, 240, 248) },
                Afterimage = { Enabled = false },
                ParticleTrail = { Enabled = true, Mode = "Spiral Halo", Pattern = "Starlight", Style = "Sakura", Lifetime = 0.58, Width = 0.16, Speed = 1.1, Sparks = true },
                ChinaHat = { Enabled = true, Shape = "CyberRing", Style = "Sakura", Size = 1.45, Height = 0.55, Opacity = 0.65 },
                PlayerAura = { Enabled = true, Shape = "Atom", Style = "Sakura", Size = 2.7, Transparency = 0.72, Particles = true, GlowLight = true },
                Satellites = { Enabled = true, Count = 3, Shape = "Sakura", Style = "Sakura", Radius = 3.2, Height = 0.8, Speed = 1.4, Size = 0.45, Trail = false },
                JumpRings = { Enabled = true, Shape = "Ring", Style = "Sakura", MaxRadius = 5.0, Lifetime = 0.68, Sparks = true },
                AnimeWings = { Enabled = false },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, SpeedLines = true, SpeedLinesMinSpeed = 22, SpeedLinesOpacity = 0.6, SpeedLinesColor = rgb(255, 170, 215), Accent = rgb(255, 130, 195) },
                World = worldFromPreset("Sakura Dusk", { SkyPreset = "Auto", Weather = "Sakura", WeatherIntensity = 0.78, SpeedFOV = true, SpeedFOVMax = 14 }),
            })
        end,
    })
    pr:AddButton({
        Text = "Годзё Бесконечность (Gojo Infinity)",
        Tooltip = "Аниме-сборка Бесконечности: сфера Domain Sphere, нимб Angel Halo, крылья серафима, карты мага со шлейфами, Shunpo и печать Magic Seal.",
        Func = function()
            applyStylePreset("Gojo Infinity", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08, DamageNumbers = true },
                SelfChams = { Enabled = true, Style = "Gojo Infinity", FillTransparency = 0.56, OutlineTransparency = 0.14, Reflectance = 0.44, IncludeTools = true, FillColor = rgb(85, 195, 255), OutlineColor = rgb(195, 110, 255) },
                Afterimage = { Enabled = true, Style = "Gojo Infinity", FadeMode = "Shunpo", Material = "Neon", ConnectArc = true, SolidGlow = true, TriggerMode = "Moving", Interval = 0.04, Lifetime = 0.45, Transparency = 0.36 },
                ParticleTrail = { Enabled = true, Mode = "Bankai", Pattern = "Slash Arc", Style = "Gojo Infinity", Lifetime = 0.52, Width = 0.16, Speed = 1.35, Sparks = true },
                AnimeWings = { Enabled = true, Shape = "Seraph", Style = "Gojo Infinity", Size = 1.15, FlapSpeed = 1.35, Transparency = 0.18, HideFirstPerson = true },
                ChinaHat = { Enabled = true, Shape = "Angel Halo", Style = "Gojo Infinity", Size = 1.45, Height = 0.55, Opacity = 0.68 },
                PlayerAura = { Enabled = true, Shape = "Domain Sphere", Style = "Gojo Infinity", Size = 2.8, Transparency = 0.7, Particles = true, GlowLight = true },
                Satellites = { Enabled = true, Count = 4, Shape = "Magic Card", Style = "Gojo Infinity", Radius = 3.2, Height = 0.8, Speed = 1.5, Size = 0.45, Trail = true },
                JumpRings = { Enabled = true, Shape = "Magic Seal", Style = "Gojo Infinity", MaxRadius = 5.4, Lifetime = 0.72, Sparks = true },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, SpeedLines = true, SpeedLinesMinSpeed = 20, SpeedLinesOpacity = 0.65, SpeedLinesColor = rgb(95, 200, 255), Accent = rgb(95, 175, 255) },
                World = worldFromPreset("Tokyo Neon", { SkyPreset = "Auto", Weather = "Starfall", WeatherIntensity = 0.7, SpeedFOV = true, SpeedFOVMax = 16 }),
            })
        end,
    })
    pr:AddButton({
        Text = "Девятихвостый (Kitsune / Ki Burst)",
        Tooltip = "Аниме-сборка: 9 хвостов кицунэ, ушки Kitsune Ears, аура Ki Burst, огненные духи Spirit Flame, сакура-ленты и Super Saiyan.",
        Func = function()
            applyStylePreset("Kitsune Ki Burst", {
                ESP = { Enabled = true, BoxType = "Corner", BoxThickness = 1, BoxFill = true, FillOpacity = 0.08, DamageNumbers = true },
                SelfChams = { Enabled = true, Style = "Super Saiyan", FillTransparency = 0.56, OutlineTransparency = 0.14, Reflectance = 0.4, IncludeTools = true, FillColor = rgb(255, 215, 70), OutlineColor = rgb(255, 248, 185) },
                Afterimage = { Enabled = true, Style = "Super Saiyan", FadeMode = "Shunpo", Material = "Neon", ConnectArc = false, SolidGlow = true, TriggerMode = "Dash/Air", Interval = 0.04, Lifetime = 0.45, Transparency = 0.34 },
                ParticleTrail = { Enabled = true, Mode = "Nine-Tails", Pattern = "Chakra", Style = "Super Saiyan", Lifetime = 0.58, Width = 0.18, Speed = 1.25, Sparks = true },
                AnimeWings = { Enabled = true, Shape = "Nine Tails", Style = "Super Saiyan", Size = 1.2, FlapSpeed = 1.5, Transparency = 0.16, HideFirstPerson = true },
                ChinaHat = { Enabled = true, Shape = "Kitsune Ears", Style = "Super Saiyan", Size = 1.35, Height = 0.65, Opacity = 0.72 },
                PlayerAura = { Enabled = true, Shape = "Ki Burst", Style = "Super Saiyan", Size = 2.9, Transparency = 0.68, Particles = true, GlowLight = true },
                Satellites = { Enabled = true, Count = 4, Shape = "Spirit Flame", Style = "Super Saiyan", Radius = 3.2, Height = 0.7, Speed = 1.7, Size = 0.45, Trail = true },
                JumpRings = { Enabled = true, Shape = "Sakura", Style = "Super Saiyan", MaxRadius = 5.4, Lifetime = 0.7, Sparks = true },
                Overlay = { Watermark = true, Keybinds = true, TargetHUD = true, Speedometer = true, SpeedLines = true, SpeedLinesMinSpeed = 18, SpeedLinesOpacity = 0.7, SpeedLinesColor = rgb(255, 225, 85), Accent = rgb(255, 195, 55) },
                World = worldFromPreset("Sakura Dusk", { SkyPreset = "Auto", Weather = "Sakura", WeatherIntensity = 0.75, SpeedFOV = true, SpeedFOVMax = 16 }),
            })
        end,
    })

    CUR_GROUP = "Кастомный фон UI"
    local bg = Tabs.UI:AddRightGroupbox("Кастомный фон UI")
    addToggle(bg, "UiBgOn", "Включить фон UI", { "UI", "BgEnabled" },
        "Ставит картинку на фон окна меню (по умолчанию Эрис Грейрат) и делает панели полупрозрачными.",
        function(v)
            if v and not isSyncingUI then UiBg.clearFailures() end
            UiBg.apply()
        end)
    withDep(bg, "UiBgOn", true, function(d)
        addInput(d, "UiBgId", "ID, URL или eris:default", { "UI", "BgId" }, "https://..., ID или eris:default",
            "По умолчанию стоит арт Эрис Грейрат (можно также ввести eris:default, Roblox ID, rbxassetid://... или любую прямую ссылку на PNG/JPG/WEBP).",
            function(v)
                if not isSyncingUI then UiBg.clearFailures() end
                local norm = UiBg.normalizeId(v)
                if norm and norm ~= v then
                    cfg().UI.BgId = norm
                    safeSet("UiBgId", norm)
                end
                UiBg.apply()
            end)
        addSlider(d, "UiBgOpacity", "Яркость картинки", { "UI", "BgOpacity" }, 0.05, 1.0, 2,
            "Насколько ярко картинка видна на фоне окна меню.",
            function() UiBg.apply() end)
        addSlider(d, "UiBgPanelOp", "Плотность панелей", { "UI", "BgPanelOpacity" }, 0.15, 0.95, 2,
            "Прозрачность внутренних секций и карточек: чем ниже, тем лучше видно фон за текстом.",
            function() UiBg.apply() end)
        addDropdown(d, "UiBgScale", "Режим масштаба", { "UI", "BgScale" }, { "Smart Cover", "Crop", "Fit", "Stretch", "Tile" },
            "Smart Cover — точное заполнение без искажений с фокусом и зумом; Crop — стандартная обрезка; Fit — целиком в окне; Stretch — растянуть; Tile — плиткой.",
            function() UiBg.apply() end)
        addDropdown(d, "UiBgAlign", "Фокус кадра", { "UI", "BgAlign" }, { "Верх (Лица)", "Центр", "Низ" },
            "Сдвиг кадра по вертикали для Smart Cover / Crop — чтобы лица персонажей не обрезались сверху.",
            function() UiBg.apply() end)
        addSlider(d, "UiBgZoom", "Зум картинки", { "UI", "BgZoom" }, 1.0, 2.0, 2,
            "Дополнительное увеличение картинки без появления пустых полей по краям.",
            function() UiBg.apply() end)
        addColorPicker(d, "UiBgTint", "Оттенок фона", { "UI", "BgTint" }, function() UiBg.apply() end)
        d:AddButton({
            Text = "Следующий арт Эрис",
            Tooltip = "Переключает фон на следующий арт Эрис Грейрат.",
            Func = function()
                UiBg.nextErisArt()
            end,
        })
        d:AddButton({
            Text = "Фон и тема Эрис по умолчанию",
            Tooltip = "Возвращает стандартный арт Эрис Грейрат и полную тему Crimson Eris.",
            Func = function()
                UiBg.resetDefault()
            end,
        })
        d:AddButton({
            Text = "Сбросить фон",
            Tooltip = "Выключает и очищает кастомную картинку фона.",
            Func = function()
                cfg().UI.BgEnabled = false
                cfg().UI.BgId = ""
                UiBg.clearFailures()
                safeSet("UiBgOn", false)
                safeSet("UiBgId", "")
                UiBg.apply()
            end,
        })
    end)

    do
        CUR_GROUP = "Боевые пресеты (Rage / HvH)"
        local cp = Tabs.UI:AddLeftGroupbox("Боевые пресеты (Rage / HvH)")
        cp:AddButton({
            Text = "HvH Rage (Доминация)",
            Tooltip = "Максимум PvP-доминации: Magic Bullet 360°, Wallbang, Hitbox Head (7), Rapid x4, Inf Ammo, NoRecoil/NoSpread, Desync + SpinBot и Anti-Fling.",
            Func = function()
                applyStylePreset("HvH Rage", {
                    ESP = { Enabled = true, BoxType = "Corner", HealthBar = true, ShowName = true },
                    Aimbot = {
                        SilentAim = true, SilentKeyMode = "Всегда (Always)", SilentFOV = 360,
                        SilentWallCheck = false, SilentWallbang = true, SilentMagicBullet = true,
                        SilentMagicMode = "Агрессивный (360° Карта)", SilentMagicIgnoreFOV = true,
                        SilentMagicMultiPart = true, SilentLongRangeSnap = true, SilentPredict = false, SilentHitChance = 100,
                        SilentRapidFire = true, SilentRapidMult = 4.0, SilentAutoFire = true,
                        TriggerEnabled = true, TriggerKeyMode = "Всегда (Always)", TriggerDelayMs = 0, TriggerWallCheck = false,
                    },
                    Weapon = { NoRecoil = true, RecoilReducePct = 100, NoSpread = true, SpreadReducePct = 100, InfAmmo = true, InfAmmoNoReload = true, FastReload = true, NoEquipDelay = true, RangeBoost = true, NoBulletDrop = true },
                    Combat = { HitboxEnabled = true, HitboxPart = "Head", HitboxSize = 7, HitboxIgnoreFF = true, HitboxVisual = true, DesyncEnabled = true, DesyncMode = "Void", AutoVoidLowHP = true, SpinEnabled = true, SpinSpeed = 24, LeanEnabled = true, LeanMode = "Зигзаг (Jitter)", CrouchEnabled = true, CrouchMode = "Спам приседом (Fake Duck)" },
                    Protection = { AntiFling = true, AntiRagdoll = true, AntiSit = true },
                })
            end,
        })
        cp:AddButton({
            Text = "Aggressive Silent + Hitbox",
            Tooltip = "Умный Magic Bullet, TriggerBot, увеличенный торс (5), Inf Ammo и NoRecoil/NoSpread без жёсткого SpinBot.",
            Func = function()
                applyStylePreset("Aggressive Silent", {
                    ESP = { Enabled = true, BoxType = "Corner", HealthBar = true, Chams = true },
                    Aimbot = {
                        SilentAim = true, SilentKeyMode = "Всегда (Always)", SilentFOV = 240,
                        SilentWallCheck = false, SilentWallbang = true, SilentMagicBullet = true,
                        SilentMagicMode = "Умный (Сквозь стены)", SilentMagicIgnoreFOV = false,
                        SilentMagicMultiPart = true, SilentLongRangeSnap = true, SilentPredict = false, SilentHitChance = 100,
                        TriggerEnabled = true, TriggerKeyMode = "Всегда (Always)", TriggerDelayMs = 15, TriggerWallCheck = true,
                    },
                    Weapon = { NoRecoil = true, RecoilReducePct = 100, NoSpread = true, SpreadReducePct = 100, InfAmmo = true, FastReload = true, NoEquipDelay = true },
                    Combat = { HitboxEnabled = true, HitboxPart = "HumanoidRootPart", HitboxSize = 5, HitboxIgnoreFF = true, HitboxVisual = true, SpinEnabled = false, JitterYaw = false, DesyncEnabled = false },
                })
            end,
        })
        cp:AddButton({
            Text = "Clean Legit (Без палева)",
            Tooltip = "Плавный аим по Shift (FOV 120, Smooth 0.45), TriggerBot по зажатию F, частичная анти-отдача (50%) и аккуратный ESP.",
            Func = function()
                applyStylePreset("Clean Legit", {
                    ESP = { Enabled = true, BoxType = "Corner", VisibleCheck = true, HealthBar = true, Chams = false },
                    Aimbot = {
                        Enabled = true, KeyMode = "Зажатие (Hold)", FOV = 120, Smoothness = 0.45, MaxSpeed = 0.55,
                        WallCheck = true, PredictMode = "Авто (Auto)", SilentAim = false, SilentMagicBullet = false,
                        TriggerEnabled = true, TriggerKeyMode = "Зажатие (Hold)", TriggerDelayMs = 35, TriggerWallCheck = true,
                    },
                    Weapon = { NoRecoil = true, RecoilReducePct = 50, NoSpread = true, SpreadReducePct = 50, InfAmmo = false, FastReload = false, InstantReload = false, NoEquipDelay = false, RangeBoost = false, BulletSpeedBoost = false, NoBulletDrop = false },
                    Combat = { HitboxEnabled = false, DesyncEnabled = false, AutoVoidLowHP = false, AutoPeek = false, FakeLag = false, SpinEnabled = false, JitterYaw = false, LeanEnabled = false, CrouchEnabled = false, StrafeEnabled = false },
                })
            end,
        })
        cp:AddButton({
            Text = "Max FPS PvP",
            Tooltip = "Potato FPS Booster + облегчённый 2D ESP без скелета/чамсов для максимальной плавности стрельбы.",
            Func = function()
                applyStylePreset("Max FPS PvP", {
                    Optimization = { FPSBoostLevel = "Potato (Max FPS)", DisableParticles = true, DisableDecals = true, DisableShadows = true, SimplifyMaterials = true },
                    ESP = { Enabled = true, BoxType = "2D", BoxFit = "Fixed", Chams = false, Skeleton = false, ShowTracer = false, BoxFill = false, BoxGlow = false, NamePlate = false, Outline = false, HealthTrail = false },
                })
            end,
        })
        regSearch("Боевые пресеты (HvH Rage / Aggressive Silent / Clean Legit / Max FPS PvP)", "Быстрая настройка боя в 1 клик")
    end

    do
        CUR_GROUP = "Список игроков (Player List)"
        local pl = Tabs.UI:AddLeftGroupbox("Список игроков (Player List)")
        local selPlrName = nil
        local statusLbl
        local function buildPlrValues()
            local lst = { "— Выберите игрока —" }
            for _, p in ipairs(Players:GetPlayers()) do
                if p ~= LP then tinsert(lst, p.Name) end
            end
            return lst
        end
        local function refreshStatus()
            if not statusLbl or not statusLbl.SetText then return end
            if not selPlrName or selPlrName == "" or selPlrName == "— Выберите игрока —" then
                pcall(function() statusLbl:SetText("Статус: игрок не выбран") end)
                return
            end
            local plr = Players:FindFirstChild(selPlrName)
            if not plr then
                pcall(function() statusLbl:SetText("Статус: игрок вышел с сервера") end)
                return
            end
            local tags = {}
            if Module.isWhitelisted and Module.isWhitelisted(plr, getChar(plr)) then
                tags[#tags + 1] = "[ДРУГ]"
            end
            if Combat.getTarget and Combat.getTarget() == plr then
                tags[#tags + 1] = "[ЦЕЛЬ PVP]"
            end
            if Combat.getSpectate and Combat.getSpectate() == plr.Name then
                tags[#tags + 1] = "[НАБЛЮДЕНИЕ]"
            end
            local ch = getChar(plr) or plr.Character
            local hum = ch and ch:FindFirstChildOfClass("Humanoid")
            local hpStr = (hum and hum.MaxHealth > 0) and string.format(" | HP: %d/%d", math.floor(hum.Health + 0.5), math.floor(hum.MaxHealth + 0.5)) or ""
            local badge = (#tags > 0) and table.concat(tags, " ") or "[ИГРОК]"
            pcall(function() statusLbl:SetText(badge .. " " .. plr.DisplayName .. " (@" .. plr.Name .. ")" .. hpStr) end)
        end

        pl:AddDropdown("PlrListSelect", {
            Text = "Игрок на сервере",
            Values = buildPlrValues(),
            Default = "— Выберите игрока —",
            Tooltip = "Выберите игрока для добавления в Whitelist, захвата целью, TP или наблюдения.",
            Callback = function(v)
                selPlrName = (v and v ~= "— Выберите игрока —") and v or nil
                refreshStatus()
            end,
        })
        statusLbl = pl:AddLabel("Статус: игрок не выбран", true)
        pl:AddButton({
            Text = "Обновить список игроков",
            Tooltip = "Обновляет список игроков и статус выбранной цели.",
            Func = function()
                local vals = buildPlrValues()
                if Options.PlrListSelect and Options.PlrListSelect.SetValues then
                    pcall(function() Options.PlrListSelect:SetValues(vals) end)
                end
                if selPlrName and not Players:FindFirstChild(selPlrName) then
                    selPlrName = nil
                    safeSet("PlrListSelect", "— Выберите игрока —")
                end
                refreshStatus()
            end,
        })
        pl:AddButton({
            Text = "Друг (Whitelist Вкл/Выкл)",
            Tooltip = "Добавляет или убирает выбранного игрока в Whitelist (защита от Аима, Silent, Trigger и Hitbox).",
            Func = function()
                if not selPlrName then return end
                local added = Module.toggleWhitelist(selPlrName)
                refreshStatus()
                pcall(function()
                    Library:Notify({ Title = "Whitelist", Description = selPlrName .. (added and " добавлен в друзья" or " удалён из друзей"), Time = 2.5 })
                end)
            end,
        })
        pl:AddButton({
            Text = "Выбрать целью PvP",
            Tooltip = "Фиксирует выбранного игрока как цель для Strafe, LookAt, Glue и Melee Back-TP.",
            Func = function()
                if not selPlrName then return end
                Combat.setTargetByName(selPlrName)
                safeSet("CmbTargetPlayer", selPlrName)
                refreshStatus()
            end,
        })
        pl:AddButton({
            Text = "TP за спину игрока",
            Tooltip = "Мгновенно телепортирует вас за спину выбранного игрока.",
            Func = function()
                if not selPlrName then return end
                if not Combat.tpToPlayer(selPlrName) then
                    pcall(function() Library:Notify({ Title = "TP", Description = "Не удалось телепортироваться (персонаж недоступен)", Time = 2.5 }) end)
                end
            end,
        })
        pl:AddButton({
            Text = "Наблюдать / Сбросить камеру",
            Tooltip = "Переключает камеру на выбранного игрока (повторное нажатие возвращает камеру к вам).",
            Func = function()
                local cur = Combat.getSpectate and Combat.getSpectate()
                if not selPlrName or cur == selPlrName then
                    Combat.setSpectate(nil)
                else
                    Combat.setSpectate(selPlrName)
                end
                refreshStatus()
            end,
        })
        regSearch("Список игроков / Spectate / TP к игроку / Whitelist кнопка", "Управление игроками на текущем сервере")
    end

    do
        CUR_GROUP = "Сервер (Server Tools)"
        local sv = Tabs.UI:AddRightGroupbox("Сервер (Server Tools)")
        sv:AddButton({
            Text = "Перезайти на сервер (Rejoin)",
            Tooltip = "Переподключает вас к этому же серверу.",
            Func = function() WorldMod.rejoinServer() end,
        })
        sv:AddButton({
            Text = "Найти другой сервер (Server Hop)",
            Tooltip = "Ищет живой сервер того же режима со свободными слотами и переходит на него.",
            Func = function() WorldMod.hopServer() end,
        })
        sv:AddButton({
            Text = "Копировать JobId сервера",
            Tooltip = "Копирует ID текущего сервера (JobId) в буфер обмена.",
            Func = function() WorldMod.copyJobId() end,
        })
        regSearch("Rejoin / Server Hop / JobId", "Перезаход на сервер и прыжок по серверам")
    end
end

if SaveManager then pcall(function()
    SaveManager._getHudState = function()
        local p = cfg()
        return {
            KeybindsX = p.Overlay and p.Overlay.KeybindsX,
            KeybindsY = p.Overlay and p.Overlay.KeybindsY,
            TargetHUDX = p.Overlay and p.Overlay.TargetHUDX,
            TargetHUDY = p.Overlay and p.Overlay.TargetHUDY,
            RadarPosX = p.Radar and p.Radar.PosX,
            RadarPosY = p.Radar and p.Radar.PosY,
        }
    end
    SaveManager._applyHudState = function(h)
        if type(h) ~= "table" then return end
        local p = cfg()
        if p.Overlay then
            if type(h.KeybindsX) == "number" then p.Overlay.KeybindsX = h.KeybindsX end
            if type(h.KeybindsY) == "number" then p.Overlay.KeybindsY = h.KeybindsY end
            if type(h.TargetHUDX) == "number" then p.Overlay.TargetHUDX = h.TargetHUDX end
            if type(h.TargetHUDY) == "number" then p.Overlay.TargetHUDY = h.TargetHUDY end
        end
        if p.Radar then
            if type(h.RadarPosX) == "number" then p.Radar.PosX = h.RadarPosX end
            if type(h.RadarPosY) == "number" then p.Radar.PosY = h.RadarPosY end
        end
    end
    SaveManager._onAfterLoad = function()
        if UiBg and UiBg.syncTheme then pcall(UiBg.syncTheme) end
        if UiBg and UiBg.apply then pcall(UiBg.apply) end
        if UiBg and UiBg.applyChibi then pcall(UiBg.applyChibi) end
        if applyESPSync then pcall(applyESPSync) end
    end
    SaveManager:SetLibrary(Library) SaveManager:SetFolder("glupost_hub/configs")
    SaveManager:IgnoreThemeSettings() SaveManager:SetIgnoreIndexes({ "HelpTopic", "HelpSearch", "ConfigName", "ConfigList", "CmbTargetPlayer", "PlrListSelect" })
    SaveManager:BuildConfigSection(Tabs.UI) SaveManager:LoadAutoloadConfig()
end) end
do
    local p = cfg()
    if p.ESP.UnlimitedDistance == nil then p.ESP.UnlimitedDistance = false end
    if p.ESP.BoxType == "Bracket" then p.ESP.BoxType = "3D Corner" end
    if p.Combat then
        local validD = { ["Safe Jitter"] = true, ["Orbit Desync"] = true, ["Sky Flick"] = true, ["Spam Void"] = true, Void = true, Underground = true, Custom = true }
        if not validD[p.Combat.DesyncMode] then p.Combat.DesyncMode = "Safe Jitter" end
        if p.Combat.DesyncPitch ~= "Вниз (Down)" and p.Combat.DesyncPitch ~= "Вверх (Up)" then p.Combat.DesyncPitch = "Нет" end
        if p.Combat.DesyncAntiPredict == nil then p.Combat.DesyncAntiPredict = true end
        if p.Combat.DesyncPauseOnShoot == nil then p.Combat.DesyncPauseOnShoot = true end
        p.Combat.StrafeEnabled = false
        p.Combat.LeanEnabled = false
        p.Combat.CrouchEnabled = false
        p.Combat.JitterYaw = false
        p.Combat.AutoVoidOnHit = false
        p.Combat.AutoVoidLowHP = false
    end
    local scMap = { Glass = "Liquid Glass", ["Energy Rim"] = "Liquid Glass", Scanline = "Liquid Glass", ForceField = "Liquid Glass", Pulse = "Liquid Glass" }
    if scMap[p.SelfChams.Style] then p.SelfChams.Style = scMap[p.SelfChams.Style] end
    if Library and Library._legacyThemes and Library._legacyThemes[p.UI.Theme] then
        p.UI.Theme = Library._legacyThemes[p.UI.Theme]
    end
    if not (Library and Library._themes and Library._themes[p.UI.Theme]) then p.UI.Theme = "Crimson Eris" end
    if not p.UI.BgScale or p.UI.BgScale == "" then p.UI.BgScale = "Smart Cover" end
    if not p.UI.BgAlign or p.UI.BgAlign == "" then p.UI.BgAlign = "Верх (Лица)" end
    if type(p.UI.BgZoom) ~= "number" or p.UI.BgZoom < 1 then p.UI.BgZoom = 1.0 end
    if not p.UI.BgFxMode or p.UI.BgFxMode == "" then p.UI.BgFxMode = "Смешанный" end
    if type(p.UI.UiScale) ~= "number" or p.UI.UiScale < 0.8 or p.UI.UiScale > 1.3 then p.UI.UiScale = 1.00 end
    if p.UI.MenuBlur == nil then p.UI.MenuBlur = false end
    if p.UI.UiSounds == nil then p.UI.UiSounds = true end
    if p.UI.MiniButton == nil then p.UI.MiniButton = true end
    if p.UI.ChibiEris == nil then p.UI.ChibiEris = false end
    if type(p.UI.ChibiId) ~= "string" or p.UI.ChibiId == "" then p.UI.ChibiId = "eris:chibi" end
    if type(p.UI.ChibiSize) ~= "number" or p.UI.ChibiSize < 64 or p.UI.ChibiSize > 128 then p.UI.ChibiSize = 84 end
    if type(p.UI.ChibiSpeed) ~= "number" or p.UI.ChibiSpeed < 0.5 or p.UI.ChibiSpeed > 2.0 then p.UI.ChibiSpeed = 1.0 end
    if p.UI.ChibiClearMode ~= "Авто" and p.UI.ChibiClearMode ~= "Всегда очищать" and p.UI.ChibiClearMode ~= "По стандарту GIF" then p.UI.ChibiClearMode = "Авто" end
    if typeof(p.UI.UiAccent) ~= "Color3" then
        p.UI.UiAccent = (Library and Library._themes and Library._themes[p.UI.Theme] and Library._themes[p.UI.Theme].Accent) or rgb(242, 66, 94)
    end
    if not p.Aimbot.AimMode or p.Aimbot.AimMode == "" then p.Aimbot.AimMode = "Авто (Auto)" end
    if type(p.Aimbot.MouseSens) ~= "number" or p.Aimbot.MouseSens <= 0 then p.Aimbot.MouseSens = 1.00 end
    if not p.Aimbot.SilentKeyMode or p.Aimbot.SilentKeyMode == "" then
        p.Aimbot.SilentKeyMode = (p.Aimbot.SilentAlways == false) and "Зажатие (Hold)" or "Всегда (Always)"
    end
    if type(p.Aimbot.SilentFOV) ~= "number" then p.Aimbot.SilentFOV = 180 end
    if p.Aimbot.SilentShowFOV == nil then p.Aimbot.SilentShowFOV = true end
    if typeof(p.Aimbot.SilentFOVColor) ~= "Color3" then p.Aimbot.SilentFOVColor = rgb(105, 235, 255) end
    if not p.Aimbot.SilentTargetPart or p.Aimbot.SilentTargetPart == "" then p.Aimbot.SilentTargetPart = "Как в Аимботе" end
    if type(p.Aimbot.SilentMaxDistance) ~= "number" or p.Aimbot.SilentMaxDistance < 50 then p.Aimbot.SilentMaxDistance = 5000 end
    if p.Aimbot.TargetBots == nil then p.Aimbot.TargetBots = false end
    if p.Aimbot.SilentTeamCheck == nil then p.Aimbot.SilentTeamCheck = true end
    if p.Aimbot.SilentWallCheck == nil then p.Aimbot.SilentWallCheck = true end
    if p.Aimbot.SilentTargetBots == nil then p.Aimbot.SilentTargetBots = false end
    if p.Aimbot.SilentWallbang == nil then p.Aimbot.SilentWallbang = false end
    if p.Aimbot.SilentMagicBullet == nil then p.Aimbot.SilentMagicBullet = false end
    if not p.Aimbot.SilentMagicMode or p.Aimbot.SilentMagicMode == "" then p.Aimbot.SilentMagicMode = "Умный (Сквозь стены)" end
    if type(p.Aimbot.SilentMagicDist) ~= "number" then p.Aimbot.SilentMagicDist = 2.5 end
    if p.Aimbot.SilentMagicMultiPart == nil then p.Aimbot.SilentMagicMultiPart = true end
    if p.Aimbot.SilentMagicIgnoreFOV == nil then p.Aimbot.SilentMagicIgnoreFOV = false end
    if p.Aimbot.SilentMagicTightWalls == nil then p.Aimbot.SilentMagicTightWalls = true end
    if p.Aimbot.SilentLongRangeSnap == nil then p.Aimbot.SilentLongRangeSnap = true end
    if p.Aimbot.SilentPredict == nil then p.Aimbot.SilentPredict = false end
    if not p.Aimbot.SilentMethod or p.Aimbot.SilentMethod == "" then p.Aimbot.SilentMethod = "Авто (Все)" end
    if not p.Aimbot.SilentPriority or p.Aimbot.SilentPriority == "" then p.Aimbot.SilentPriority = "Прицел (FOV)" end
    if p.Aimbot.SilentFollowCursor == nil then p.Aimbot.SilentFollowCursor = true end
    if type(p.Aimbot.SilentHitChance) ~= "number" then p.Aimbot.SilentHitChance = 100 end
    if p.Aimbot.SilentAlways == nil then p.Aimbot.SilentAlways = true end
    if p.Aimbot.SilentAutoFire == nil then p.Aimbot.SilentAutoFire = false end
    if type(p.Aimbot.SilentFireRate) ~= "number" then p.Aimbot.SilentFireRate = 0.10 end
    if p.Aimbot.SilentRapidFire == nil then p.Aimbot.SilentRapidFire = false end
    if type(p.Aimbot.SilentRapidMult) ~= "number" or p.Aimbot.SilentRapidMult < 1.1 then p.Aimbot.SilentRapidMult = 3.0 end
    if type(p.Aimbot.SilentBurstCount) ~= "number" or p.Aimbot.SilentBurstCount < 1 then p.Aimbot.SilentBurstCount = 1 end
    if p.Aimbot.SilentRapidAutoClick == nil then p.Aimbot.SilentRapidAutoClick = true end
    if p.Aimbot.SilentRapidDeepScan == nil then p.Aimbot.SilentRapidDeepScan = true end
    if p.Aimbot.SilentRapidAnim == nil then p.Aimbot.SilentRapidAnim = true end
    if p.Aimbot.SilentRapidWaitBypass == nil then p.Aimbot.SilentRapidWaitBypass = false end
    if not p.Aimbot.PredictMode or p.Aimbot.PredictMode == "" then p.Aimbot.PredictMode = "Авто (Auto)" end
    if type(p.Aimbot.AutoPredictScale) ~= "number" or p.Aimbot.AutoPredictScale <= 0 then p.Aimbot.AutoPredictScale = 1.00 end
    if type(p.Aimbot.ManualPredict) ~= "number" then p.Aimbot.ManualPredict = 0.125 end
    if type(p.Aimbot.PredictYMult) ~= "number" then p.Aimbot.PredictYMult = 1.00 end
    if type(p.Aimbot.PredictDistScale) ~= "number" then p.Aimbot.PredictDistScale = 0.25 end
    if type(p.Aimbot.BulletSpeed) ~= "number" then p.Aimbot.BulletSpeed = 0 end
    if type(p.Aimbot.PredictGravity) ~= "number" then p.Aimbot.PredictGravity = 0.00 end
    if p.Aimbot.PredictResolver == nil then p.Aimbot.PredictResolver = true end
    if p.Aimbot.ShowPredictDot == nil then p.Aimbot.ShowPredictDot = true end
    if typeof(p.Aimbot.PredictColor) ~= "Color3" then p.Aimbot.PredictColor = rgb(105, 235, 255) end
    if not p.Aimbot.FOVStyle or p.Aimbot.FOVStyle == "" then p.Aimbot.FOVStyle = "Двойной (Glow)" end
    if typeof(p.Aimbot.FOVSecondColor) ~= "Color3" then p.Aimbot.FOVSecondColor = rgb(105, 235, 255) end
    if type(p.Aimbot.FOVThickness) ~= "number" then p.Aimbot.FOVThickness = 1.6 end
    if type(p.Aimbot.FOVAlpha) ~= "number" then p.Aimbot.FOVAlpha = 0.78 end
    if p.Aimbot.FOVFill == nil then p.Aimbot.FOVFill = true end
    if type(p.Aimbot.FOVFillAlpha) ~= "number" then p.Aimbot.FOVFillAlpha = 0.14 end
    if p.Aimbot.FOVFillCustom == nil then p.Aimbot.FOVFillCustom = false end
    if typeof(p.Aimbot.FOVFillColor) ~= "Color3" then p.Aimbot.FOVFillColor = rgb(242, 66, 94) end
    if p.Aimbot.FOVGlow == nil then p.Aimbot.FOVGlow = true end
    if type(p.Aimbot.FOVGlowAlpha) ~= "number" then p.Aimbot.FOVGlowAlpha = 0.24 end
    if p.Aimbot.FOVOutline == nil then p.Aimbot.FOVOutline = true end
    if type(p.Aimbot.FOVSpinSpeed) ~= "number" then p.Aimbot.FOVSpinSpeed = 1.0 end
    if p.Aimbot.FOVCenterCross == nil then p.Aimbot.FOVCenterCross = false end
    if p.Aimbot.FOVLockReact == nil then p.Aimbot.FOVLockReact = true end
    if not p.Aimbot.TargetStyle or p.Aimbot.TargetStyle == "" then p.Aimbot.TargetStyle = "Тактический (Ромб)" end
    if type(p.Aimbot.TargetSize) ~= "number" then p.Aimbot.TargetSize = 14 end
    if p.Aimbot.TargetInfo == nil then p.Aimbot.TargetInfo = true end
    if not p.Aimbot.TracerOrigin or p.Aimbot.TracerOrigin == "" then p.Aimbot.TracerOrigin = "Центр экрана (FOV)" end
    if type(p.Aimbot.TracerThickness) ~= "number" then p.Aimbot.TracerThickness = 1.5 end
    if type(p.Weapon) ~= "table" then p.Weapon = {} end
    if p.Weapon.NoRecoil == nil then p.Weapon.NoRecoil = false end
    if type(p.Weapon.RecoilReducePct) ~= "number" then p.Weapon.RecoilReducePct = 100 end
    if p.Weapon.NoRecoilCam == nil then p.Weapon.NoRecoilCam = true end
    if p.Weapon.NoRecoilTables == nil then p.Weapon.NoRecoilTables = true end
    if p.Weapon.NoSpread == nil then p.Weapon.NoSpread = false end
    if type(p.Weapon.SpreadReducePct) ~= "number" then p.Weapon.SpreadReducePct = 100 end
    if p.Weapon.NoSpreadDeep == nil then p.Weapon.NoSpreadDeep = true end
    if p.Weapon.NoSpreadRays == nil then p.Weapon.NoSpreadRays = true end
    if p.Weapon.InfAmmo == nil then p.Weapon.InfAmmo = false end
    if p.Weapon.InfAmmoNoReload == nil then p.Weapon.InfAmmoNoReload = true end
    if p.Weapon.InfAmmoDeep == nil then p.Weapon.InfAmmoDeep = true end
    if p.Weapon.FastReload == nil then p.Weapon.FastReload = false end
    if type(p.Weapon.ReloadMult) ~= "number" then p.Weapon.ReloadMult = 4.0 end
    if p.Weapon.InstantReload == nil then p.Weapon.InstantReload = false end
    if p.Weapon.NoEquipDelay == nil then p.Weapon.NoEquipDelay = false end
    if p.Weapon.RangeBoost == nil then p.Weapon.RangeBoost = false end
    if type(p.Weapon.RangeMult) ~= "number" then p.Weapon.RangeMult = 5.0 end
    if p.Weapon.BulletSpeedBoost == nil then p.Weapon.BulletSpeedBoost = false end
    if type(p.Weapon.BulletSpeedMult) ~= "number" then p.Weapon.BulletSpeedMult = 3.0 end
    if p.Weapon.NoBulletDrop == nil then p.Weapon.NoBulletDrop = false end
    if type(p.Westbound) ~= "table" then p.Westbound = {} end
    local wb = p.Westbound
    if wb.RapidFire == nil then wb.RapidFire = false end
    if type(wb.FireMult) ~= "number" or wb.FireMult < 1.1 then wb.FireMult = 3.0 end
    if wb.FullAuto == nil then wb.FullAuto = false end
    if wb.BypassFanCap == nil then wb.BypassFanCap = true end
    if wb.NoShotCooldown == nil then wb.NoShotCooldown = false end
    if wb.InfClip == nil then wb.InfClip = false end
    if wb.FastReload == nil then wb.FastReload = false end
    if type(wb.ReloadMult) ~= "number" or wb.ReloadMult < 1.1 then wb.ReloadMult = 3.0 end
    if wb.InstantReload == nil then wb.InstantReload = false end
    if wb.NoRecoil == nil then wb.NoRecoil = false end
    if type(wb.RecoilPct) ~= "number" then wb.RecoilPct = 100 end
    if wb.NoSpread == nil then wb.NoSpread = false end
    if type(wb.SpreadPct) ~= "number" then wb.SpreadPct = 100 end
    if wb.NoEquipDelay == nil then wb.NoEquipDelay = false end
    if wb.NoForceZoom == nil then wb.NoForceZoom = false end
    if wb.NoScopeOverlay == nil then wb.NoScopeOverlay = false end
    if wb.DynMagnet == nil then wb.DynMagnet = false end
    if not wb.DynTargetMode or wb.DynTargetMode == "" then wb.DynTargetMode = "Прицел (FOV)" end
    if type(wb.DynMaxDist) ~= "number" or wb.DynMaxDist < 40 then wb.DynMaxDist = 800 end
    if wb.DynTeamCheck == nil then wb.DynTeamCheck = true end
    if wb.DynTargetAnimals == nil then wb.DynTargetAnimals = true end
    if wb.DynCursorThrow == nil then wb.DynCursorThrow = false end
    if wb.DynFastThrow == nil then wb.DynFastThrow = false end
    if wb.DynInfinite == nil then wb.DynInfinite = false end
    if type(wb.DynBurstCount) ~= "number" or wb.DynBurstCount < 1 then wb.DynBurstCount = 1 end
    if wb.DynRestoreWeapon == nil then wb.DynRestoreWeapon = true end
    if wb.DynESP == nil then wb.DynESP = false end
    if wb.ServerInvisible == nil then wb.ServerInvisible = false end
    if wb.ServerInvisGhost == nil then wb.ServerInvisGhost = true end
    if wb.ServerInvisGun == nil then wb.ServerInvisGun = false end
    if wb.GunVisual == nil then wb.GunVisual = false end
    if typeof(wb.GunColor) ~= "Color3" then wb.GunColor = rgb(115, 225, 255) end
    if not wb.GunMaterial or wb.GunMaterial == "" then wb.GunMaterial = "Neon" end
    if wb.GunRainbow == nil then wb.GunRainbow = false end
    if wb.CharVisual == nil then wb.CharVisual = false end
    if typeof(wb.CharColor) ~= "Color3" then wb.CharColor = rgb(165, 130, 255) end
    if not wb.CharMaterial or wb.CharMaterial == "" then wb.CharMaterial = "ForceField" end
    if type(wb.CharTransp) ~= "number" then wb.CharTransp = 0 end
    if wb.AnimalESP == nil then wb.AnimalESP = false end
    if typeof(wb.AnimalESPColor) ~= "Color3" then wb.AnimalESPColor = rgb(255, 175, 65) end
    if wb.ChestESP == nil then wb.ChestESP = false end
    if typeof(wb.ChestESPColor) ~= "Color3" then wb.ChestESPColor = rgb(255, 215, 75) end
    if wb.ChestInstantLoot == nil then wb.ChestInstantLoot = false end
    if wb.ChestAutoFarm == nil then wb.ChestAutoFarm = false end
    if type(wb.ChestFarmDelay) ~= "number" or wb.ChestFarmDelay < 0.15 then wb.ChestFarmDelay = 0.35 end
    if wb.ChestReturnBack == nil then wb.ChestReturnBack = true end
    if type(p.Crosshair) ~= "table" then p.Crosshair = {} end
    if p.Crosshair.TargetReact == nil then p.Crosshair.TargetReact = false end
    if typeof(p.Crosshair.TargetReactColor) ~= "Color3" then p.Crosshair.TargetReactColor = rgb(242, 66, 94) end
    if p.World.Fullbright == nil then p.World.Fullbright = false end
    if type(p.World.FullbrightLevel) ~= "number" or p.World.FullbrightLevel < 1 then p.World.FullbrightLevel = 2.0 end
    if p.World.NoShadows == nil then p.World.NoShadows = false end
    if p.World.NoEffects == nil then p.World.NoEffects = false end
    if p.World.ExposureEnabled == nil then p.World.ExposureEnabled = false end
    if type(p.World.Exposure) ~= "number" then p.World.Exposure = 0.30 end
    if type(p.Movement) ~= "table" then p.Movement = {} end
    if p.Movement.FlyEnabled == nil then p.Movement.FlyEnabled = false end
    if not p.Movement.FlyMode or p.Movement.FlyMode == "" then p.Movement.FlyMode = "Физика (Velocity)" end
    if type(p.Movement.FlySpeed) ~= "number" then p.Movement.FlySpeed = 52 end
    if p.Movement.FlyNoClip == nil then p.Movement.FlyNoClip = true end
    if p.Movement.FlyBoost == nil then p.Movement.FlyBoost = true end
    if type(p.Movement.FlyBoostMult) ~= "number" then p.Movement.FlyBoostMult = 1.8 end
    if p.Movement.FlySmooth == nil then p.Movement.FlySmooth = true end
    if p.Movement.SpeedEnabled == nil then p.Movement.SpeedEnabled = false end
    if not p.Movement.SpeedMode or p.Movement.SpeedMode == "" then p.Movement.SpeedMode = "Pulse (Обход интервалов)" end
    if type(p.Movement.SpeedValue) ~= "number" then p.Movement.SpeedValue = 32 end
    if type(p.Movement.SpeedSafeMult) ~= "number" then p.Movement.SpeedSafeMult = 1.34 end
    if type(p.Movement.SpeedPulseOn) ~= "number" then p.Movement.SpeedPulseOn = 0.11 end
    if type(p.Movement.SpeedPulseOff) ~= "number" then p.Movement.SpeedPulseOff = 0.24 end
    if p.Movement.SpeedAntiRubberband == nil then p.Movement.SpeedAntiRubberband = true end
    if p.Movement.TPSpeedEnabled == nil then p.Movement.TPSpeedEnabled = false end
    if not p.Movement.TPSpeedMode or p.Movement.TPSpeedMode == "" then p.Movement.TPSpeedMode = "Плавный (Every Frame)" end
    if type(p.Movement.TPSpeedValue) ~= "number" then p.Movement.TPSpeedValue = 36 end
    if type(p.Movement.TPSpeedInterval) ~= "number" then p.Movement.TPSpeedInterval = 0.16 end
    if p.Movement.TPSubtractWalk == nil then p.Movement.TPSubtractWalk = true end
    if p.Movement.TPWallCheck == nil then p.Movement.TPWallCheck = true end
    if p.Movement.NoClip == nil then p.Movement.NoClip = false end
    if p.Movement.InfJump == nil then p.Movement.InfJump = false end
    if p.Movement.JumpEnabled == nil then p.Movement.JumpEnabled = false end
    if type(p.Movement.JumpPower) ~= "number" then p.Movement.JumpPower = 75 end
    if p.Movement.GravityEnabled == nil then p.Movement.GravityEnabled = false end
    if type(p.Movement.Gravity) ~= "number" then p.Movement.Gravity = 196.2 end
    if p.Movement.BhopEnabled == nil then p.Movement.BhopEnabled = false end
    if p.Movement.BhopRequireSpace == nil then p.Movement.BhopRequireSpace = true end
    if not p.Movement.BhopTiming or p.Movement.BhopTiming == "" then p.Movement.BhopTiming = "Точный (Frame-Perfect)" end
    if not p.Movement.BhopStrafeMode or p.Movement.BhopStrafeMode == "" then p.Movement.BhopStrafeMode = "По мыши (Mouse Turn)" end
    if type(p.Movement.BhopStrafeSens) ~= "number" then p.Movement.BhopStrafeSens = 0.008 end
    if type(p.Movement.BhopZigzagFreq) ~= "number" then p.Movement.BhopZigzagFreq = 3.2 end
    if type(p.Movement.BhopZigzagTurn) ~= "number" then p.Movement.BhopZigzagTurn = 1.6 end
    if p.Movement.BhopTapSpace == nil then p.Movement.BhopTapSpace = true end
    if p.Movement.BhopReleaseW == nil then p.Movement.BhopReleaseW = false end
    if p.Movement.BhopEdgeJump == nil then p.Movement.BhopEdgeJump = false end
    if p.Movement.DashEnabled == nil then p.Movement.DashEnabled = false end
    if not p.Movement.DashMode or p.Movement.DashMode == "" then p.Movement.DashMode = "По WASD" end
    if type(p.Movement.DashPower) ~= "number" then p.Movement.DashPower = 68 end
    if type(p.Movement.DashCooldown) ~= "number" then p.Movement.DashCooldown = 0.8 end
    if p.Movement.ClickTPEnabled == nil then p.Movement.ClickTPEnabled = false end
    if not p.Movement.ClickTPMode or p.Movement.ClickTPMode == "" or p.Movement.ClickTPMode == "По клавише (T)" then p.Movement.ClickTPMode = "По клавише" end
    if p.Movement.SpiderEnabled == nil then p.Movement.SpiderEnabled = false end
    if type(p.Movement.SpiderSpeed) ~= "number" then p.Movement.SpiderSpeed = 32 end
    if p.Movement.AntiVoid == nil then p.Movement.AntiVoid = false end
    if p.Movement.VehSpeedEnabled == nil then p.Movement.VehSpeedEnabled = false end
    if not p.Movement.VehMode or p.Movement.VehMode == "" then p.Movement.VehMode = "Умный (Velocity + Seat)" end
    if not p.Movement.VehDirMode or p.Movement.VehDirMode == "" then p.Movement.VehDirMode = "По камере (WASD)" end
    if type(p.Movement.VehSpeedValue) ~= "number" then p.Movement.VehSpeedValue = 110 end
    if p.Movement.VehFlyEnabled == nil then p.Movement.VehFlyEnabled = false end
    if not p.Movement.VehFlyMode or p.Movement.VehFlyMode == "" then p.Movement.VehFlyMode = "Умный (Velocity + Bypass)" end
    if type(p.Movement.VehFlySpeed) ~= "number" then p.Movement.VehFlySpeed = 110 end
    if p.Movement.VehFlySmooth == nil then p.Movement.VehFlySmooth = true end
    if p.Movement.VehFlyNoClip == nil then p.Movement.VehFlyNoClip = true end
    if p.Movement.VehFlyKeepSit == nil then p.Movement.VehFlyKeepSit = true end
    if p.Movement.VehNoClip == nil then p.Movement.VehNoClip = false end
    if p.Movement.VehAntiRubberband == nil then p.Movement.VehAntiRubberband = true end
    if p.Movement.VehAutoSit == nil then p.Movement.VehAutoSit = true end
    if not p.Movement.VehSeatFilter or p.Movement.VehSeatFilter == "" then p.Movement.VehSeatFilter = "Сначала VehicleSeat, затем Seat" end
    if type(p.Movement.VehSearchRadius) ~= "number" then p.Movement.VehSearchRadius = 400 end
    if p.Movement.VehAntiFlip == nil then p.Movement.VehAntiFlip = true end
    if p.Movement.VehBoost == nil then p.Movement.VehBoost = true end
    if not p.Movement.AntiVoidMode or p.Movement.AntiVoidMode == "" then p.Movement.AntiVoidMode = "Умный (Падение + Бездна)" end
    if type(p.Movement.AntiVoidDropDist) ~= "number" then p.Movement.AntiVoidDropDist = 65 end
    if p.Movement.NoSlowdown == nil then p.Movement.NoSlowdown = false end
    if type(p.Objects) ~= "table" then p.Objects = {} end
    local po = p.Objects
    if po.Enabled == nil then po.Enabled = false end
    if type(po.Filter) ~= "string" then po.Filter = "" end
    if type(po.MaxCount) ~= "number" then po.MaxCount = 35 end
    if type(po.MaxDistance) ~= "number" then po.MaxDistance = 1200 end
    if po.UnlimitedDistance == nil then po.UnlimitedDistance = false end
    if type(po.Interval) ~= "number" then po.Interval = 2 end
    if po.ShowDistance == nil then po.ShowDistance = true end
    if po.ShowTracer == nil then po.ShowTracer = false end
    if po.PickMode == nil then po.PickMode = false end
    if po.PickModel == nil then po.PickModel = true end
    if not po.TPMode or po.TPMode == "" then po.TPMode = "Полёт (CFrame)" end
    if type(po.TPSpeed) ~= "number" or po.TPSpeed < 5 then po.TPSpeed = 80 end
    if po.TPNoClip == nil then po.TPNoClip = true end
    if type(po.TPHeight) ~= "number" then po.TPHeight = 3.5 end
    if typeof(po.Color) ~= "Color3" then po.Color = rgb(85, 235, 255) end
    if type(p.Vehicles) ~= "table" then p.Vehicles = {} end
    local pv = p.Vehicles
    if pv.Enabled == nil then pv.Enabled = false end
    if type(pv.Filter) ~= "string" then pv.Filter = "" end
    if type(pv.MaxCount) ~= "number" then pv.MaxCount = 25 end
    if type(pv.MaxDistance) ~= "number" then pv.MaxDistance = 2500 end
    if pv.UnlimitedDistance == nil then pv.UnlimitedDistance = false end
    if pv.ShowBox == nil then pv.ShowBox = true end
    if pv.ShowName == nil then pv.ShowName = true end
    if pv.ShowStatus == nil then pv.ShowStatus = true end
    if pv.ShowDistance == nil then pv.ShowDistance = true end
    if pv.ShowSpeed == nil then pv.ShowSpeed = false end
    if pv.ShowTracer == nil then pv.ShowTracer = false end
    if pv.ShowChams == nil then pv.ShowChams = false end
    if pv.OnlyFree == nil then pv.OnlyFree = false end
    if pv.OnlyDriveable == nil then pv.OnlyDriveable = false end
    if typeof(pv.Color) ~= "Color3" then pv.Color = rgb(255, 195, 75) end
    if typeof(pv.OccupiedColor) ~= "Color3" then pv.OccupiedColor = rgb(255, 95, 95) end
    if type(p.Grind) ~= "table" then p.Grind = {} end
    local pg = p.Grind
    if pg.TimeSkipEnabled == nil then pg.TimeSkipEnabled = false end
    if pg.InstantPrompts == nil then pg.InstantPrompts = true end
    if pg.SkipClientTimers == nil then pg.SkipClientTimers = true end
    if pg.SkipAnimations == nil then pg.SkipAnimations = true end
    if pg.AutoClickSkip == nil then pg.AutoClickSkip = false end
    if pg.AutoOpenPrompts == nil then pg.AutoOpenPrompts = false end
    if pg.PromptAuraEnabled == nil then pg.PromptAuraEnabled = false end
    if type(pg.PromptAuraRadius) ~= "number" then pg.PromptAuraRadius = 20 end
    if pg.PromptAuraHoldZero == nil then pg.PromptAuraHoldZero = true end
    if type(pg.PromptAuraFilter) ~= "string" then pg.PromptAuraFilter = "" end
    if pg.ClickAuraEnabled == nil then pg.ClickAuraEnabled = false end
    if type(pg.ClickAuraRadius) ~= "number" then pg.ClickAuraRadius = 24 end
    if type(pg.ClickAuraFilter) ~= "string" then pg.ClickAuraFilter = "" end
    if pg.AutoClickEnabled == nil then pg.AutoClickEnabled = false end
    if not pg.AutoClickMode or pg.AutoClickMode == "" then pg.AutoClickMode = "Универсальный (Tool + Клик)" end
    if type(pg.AutoClickCPS) ~= "number" then pg.AutoClickCPS = 10 end
    if pg.AutoClickEquip == nil then pg.AutoClickEquip = false end
    if type(pg.AutoClickEquipName) ~= "string" then pg.AutoClickEquipName = "" end
    if pg.AutoRebirth == nil then pg.AutoRebirth = false end
    if pg.AutoCollectorPads == nil then pg.AutoCollectorPads = false end
    if pg.AutoFarmEnabled == nil then pg.AutoFarmEnabled = false end
    if not pg.FarmMode or pg.FarmMode == "" then pg.FarmMode = "TP к цели (Фарм)" end
    if type(pg.FarmFilter) ~= "string" then pg.FarmFilter = "" end
    if type(pg.FarmRadius) ~= "number" then pg.FarmRadius = 500 end
    if type(pg.FarmHeightOffset) ~= "number" then pg.FarmHeightOffset = 3.5 end
    if type(pg.FarmDelay) ~= "number" then pg.FarmDelay = 0.25 end
    if pg.FarmAutoAttack == nil then pg.FarmAutoAttack = true end
    if pg.ReturnToFarmSpot == nil then pg.ReturnToFarmSpot = false end
    if pg.AutoPickupEnabled == nil then pg.AutoPickupEnabled = false end
    if not pg.PickupMode or pg.PickupMode == "" then pg.PickupMode = "Гибрид (Сначала без TP, потом TP)" end
    if not pg.PickupScope or pg.PickupScope == "" then pg.PickupScope = "Все подходящие (Радиус)" end
    if type(pg.PickupLookFOV) ~= "number" or pg.PickupLookFOV < 25 then pg.PickupLookFOV = 110 end
    if pg.PickupLookAny == nil then pg.PickupLookAny = true end
    if pg.PickupLookHighlight == nil then pg.PickupLookHighlight = true end
    if pg.PickupBring == nil then pg.PickupBring = false end
    if pg.PickupShowESP == nil then pg.PickupShowESP = false end
    if pg.PickupShowESPTracer == nil then pg.PickupShowESPTracer = false end
    if typeof(pg.PickupESPColor) ~= "Color3" then pg.PickupESPColor = rgb(115, 255, 175) end
    if type(pg.PickupFilter) ~= "string" then pg.PickupFilter = "" end
    if pg.PickupToolsOnly == nil then pg.PickupToolsOnly = false end
    if type(pg.PickupRadius) ~= "number" then pg.PickupRadius = 350 end
    if pg.PickupUnlimited == nil then pg.PickupUnlimited = false end
    if type(pg.PickupTPDelay) ~= "number" then pg.PickupTPDelay = 0.16 end
    if pg.ReturnAfterTP == nil then pg.ReturnAfterTP = true end
    if type(p.Combat) ~= "table" then p.Combat = {} end
    local pc = p.Combat
    if pc.AutoClosest == nil then pc.AutoClosest = false end
    if not pc.TargetPart or pc.TargetPart == "" then pc.TargetPart = "Head" end
    if type(pc.FOV) ~= "number" then pc.FOV = 220 end
    if type(pc.MaxDistance) ~= "number" then pc.MaxDistance = 1500 end
    if pc.TeamCheck == nil then pc.TeamCheck = true end
    if pc.Tracer == nil then pc.Tracer = false end
    if typeof(pc.TracerColor) ~= "Color3" then pc.TracerColor = rgb(255, 70, 95) end
    if pc.LookAtTarget == nil then pc.LookAtTarget = false end
    if pc.TargetGlue == nil then pc.TargetGlue = false end
    if type(pc.GlueMaxDist) ~= "number" then pc.GlueMaxDist = 250 end
    if pc.MeleeBackTP == nil then pc.MeleeBackTP = false end
    if type(pc.MeleeDistance) ~= "number" then pc.MeleeDistance = 3 end
    if type(pc.MeleeMaxDist) ~= "number" then pc.MeleeMaxDist = 250 end
    if pc.DesyncEnabled == nil then pc.DesyncEnabled = false end
    if not pc.DesyncMode or pc.DesyncMode == "" then pc.DesyncMode = "Void" end
    if type(pc.DesyncRange) ~= "number" then pc.DesyncRange = 28 end
    if not pc.DesyncPitch or pc.DesyncPitch == "" then pc.DesyncPitch = "Нет" end
    if pc.DesyncToolCheck == nil then pc.DesyncToolCheck = false end
    if pc.DesyncRig == nil then pc.DesyncRig = false end
    if typeof(pc.DesyncRigColor) ~= "Color3" then pc.DesyncRigColor = rgb(90, 175, 255) end
    if type(pc.DesyncRigTrans) ~= "number" then pc.DesyncRigTrans = 0.5 end
    if type(pc.VoidTime) ~= "number" then pc.VoidTime = 0.4 end
    if type(pc.GroundTime) ~= "number" then pc.GroundTime = 0.13 end
    if type(pc.CustomX) ~= "number" then pc.CustomX = 0 end
    if type(pc.CustomY) ~= "number" then pc.CustomY = 0 end
    if type(pc.CustomZ) ~= "number" then pc.CustomZ = 0 end
    if pc.AutoVoidOnHit == nil then pc.AutoVoidOnHit = false end
    if type(pc.AutoVoidDuration) ~= "number" then pc.AutoVoidDuration = 2.0 end
    if pc.AutoVoidLowHP == nil then pc.AutoVoidLowHP = false end
    if type(pc.AutoVoidHPThresh) ~= "number" then pc.AutoVoidHPThresh = 35 end
    if pc.StrafeEnabled == nil then pc.StrafeEnabled = false end
    if not pc.StrafeMode or pc.StrafeMode == "" then pc.StrafeMode = "Orbit" end
    if pc.StrafeSpoof == nil then pc.StrafeSpoof = true end
    if pc.StrafeVis == nil then pc.StrafeVis = false end
    if typeof(pc.StrafeVisColor) ~= "Color3" then pc.StrafeVisColor = rgb(255, 90, 120) end
    if type(pc.StrafeSpeed) ~= "number" then pc.StrafeSpeed = 12 end
    if type(pc.StrafeDistance) ~= "number" then pc.StrafeDistance = 12 end
    if type(pc.StrafeHeight) ~= "number" then pc.StrafeHeight = 4 end
    if pc.HitboxEnabled == nil then pc.HitboxEnabled = false end
    if not pc.HitboxPart or pc.HitboxPart == "" then pc.HitboxPart = "Head" end
    if type(pc.HitboxSize) ~= "number" or pc.HitboxSize < 1 then pc.HitboxSize = 6 end
    if type(pc.HitboxTransparency) ~= "number" then pc.HitboxTransparency = 0.65 end
    if pc.HitboxTeamCheck == nil then pc.HitboxTeamCheck = true end
    if pc.HitboxIgnoreFF == nil then pc.HitboxIgnoreFF = true end
    if pc.HitboxVisual == nil then pc.HitboxVisual = true end
    if typeof(pc.HitboxColor) ~= "Color3" then pc.HitboxColor = rgb(255, 85, 110) end
    if pc.SpinEnabled == nil then pc.SpinEnabled = false end
    if type(pc.SpinSpeed) ~= "number" then pc.SpinSpeed = 24 end
    if pc.JitterYaw == nil then pc.JitterYaw = false end
    if type(pc.JitterRange) ~= "number" then pc.JitterRange = 75 end
    if pc.LeanEnabled == nil then pc.LeanEnabled = false end
    if not pc.LeanMode or pc.LeanMode == "" then pc.LeanMode = "Зигзаг (Jitter)" end
    if type(pc.LeanAngle) ~= "number" then pc.LeanAngle = 45 end
    if type(pc.LeanForward) ~= "number" then pc.LeanForward = 20 end
    if type(pc.LeanSpeed) ~= "number" then pc.LeanSpeed = 12 end
    if not pc.LeanWhen or pc.LeanWhen == "" then pc.LeanWhen = "Всегда (Always)" end
    if pc.CrouchEnabled == nil then pc.CrouchEnabled = false end
    if not pc.CrouchMode or pc.CrouchMode == "" then pc.CrouchMode = "Спам приседом (Fake Duck)" end
    if type(pc.CrouchDepth) ~= "number" then pc.CrouchDepth = 1.35 end
    if type(pc.CrouchSpeed) ~= "number" then pc.CrouchSpeed = 10 end
    if not pc.CrouchWhen or pc.CrouchWhen == "" then pc.CrouchWhen = "Всегда (Always)" end
    if pc.CrouchNoCamShake == nil then pc.CrouchNoCamShake = true end
    if pc.AutoPeek == nil then pc.AutoPeek = false end
    if type(pc.AutoPeekDelay) ~= "number" then pc.AutoPeekDelay = 0.35 end
    if type(pc.AutoPeekDist) ~= "number" then pc.AutoPeekDist = 10 end
    if pc.AutoPeekReturnOnKill == nil then pc.AutoPeekReturnOnKill = true end
    if pc.AutoPeekVis == nil then pc.AutoPeekVis = true end
    if typeof(pc.AutoPeekColor) ~= "Color3" then pc.AutoPeekColor = rgb(105, 235, 255) end
    if pc.FakeLag == nil then pc.FakeLag = false end
    if type(pc.FakeLagMs) ~= "number" then pc.FakeLagMs = 180 end
    if pc.FakeLagOnlyMoving == nil then pc.FakeLagOnlyMoving = true end
    if pc.FakeLagVis == nil then pc.FakeLagVis = true end
    if typeof(pc.FakeLagColor) ~= "Color3" then pc.FakeLagColor = rgb(255, 165, 80) end
    if p.ESP.ShowFriendESP == nil then p.ESP.ShowFriendESP = true end
    if typeof(p.ESP.Colors.Friend) ~= "Color3" then p.ESP.Colors.Friend = rgb(95, 215, 255) end
    if p.Aimbot.TriggerEnabled == nil then p.Aimbot.TriggerEnabled = false end
    if not p.Aimbot.TriggerKeyMode or p.Aimbot.TriggerKeyMode == "" then p.Aimbot.TriggerKeyMode = "Всегда (Always)" end
    if not p.Aimbot.TriggerPart or p.Aimbot.TriggerPart == "" then p.Aimbot.TriggerPart = "Любая (Any)" end
    if type(p.Aimbot.TriggerDelayMs) ~= "number" then p.Aimbot.TriggerDelayMs = 20 end
    if type(p.Aimbot.TriggerBurstMs) ~= "number" then p.Aimbot.TriggerBurstMs = 45 end
    if p.Aimbot.TriggerTeamCheck == nil then p.Aimbot.TriggerTeamCheck = true end
    if p.Aimbot.TriggerWallCheck == nil then p.Aimbot.TriggerWallCheck = true end
    if type(p.Whitelist) ~= "table" then p.Whitelist = {} end
    if p.Whitelist.Enabled == nil then p.Whitelist.Enabled = true end
    if type(p.Whitelist.NamesStr) ~= "string" then p.Whitelist.NamesStr = "" end
    if type(p.Protection) ~= "table" then p.Protection = {} end
    local prt = p.Protection
    if prt.AntiFling == nil then prt.AntiFling = false end
    if prt.AntiRagdoll == nil then prt.AntiRagdoll = false end
    if prt.AntiSit == nil then prt.AntiSit = false end
    if prt.AntiAFK == nil then prt.AntiAFK = false end
    if prt.AutoRespawn == nil then prt.AutoRespawn = false end
    if prt.RespawnTPBack == nil then prt.RespawnTPBack = false end
    if prt.NoFallDamage == nil then prt.NoFallDamage = false end
    if type(p.Optimization) ~= "table" then p.Optimization = {} end
    local opt = p.Optimization
    if not opt.FPSBoostLevel or opt.FPSBoostLevel == "" then opt.FPSBoostLevel = "Выкл (Off)" end
    if opt.DisableParticles == nil then opt.DisableParticles = true end
    if opt.DisableDecals == nil then opt.DisableDecals = true end
    if opt.DisableShadows == nil then opt.DisableShadows = true end
    if opt.SimplifyMaterials == nil then opt.SimplifyMaterials = true end
end
end

