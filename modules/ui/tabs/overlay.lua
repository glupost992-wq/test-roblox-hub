do
    CUR_TAB, CUR_GROUP = "HUD и Прицел", "HUD и индикаторы"
    local hud = Tabs.Overlay:AddLeftGroupbox("HUD и индикаторы")
    addToggle(hud, "Watermark", "Водяной знак (FPS)", { "Overlay", "Watermark" },
        "Компактная плашка вверху экрана с версией хаба, текущим FPS, пингом и счётчиком активных Drawing-объектов.")
    addToggle(hud, "Keybinds", "Список модулей", { "Overlay", "Keybinds" },
        "Показывает аккуратную боковую панель со списком всех включённых в данный момент модулей и их биндами.")
    addToggle(hud, "TargetHUD", "Панель цели", { "Overlay", "TargetHUD" },
        "Выводит карточку ближайшего/приоритетного врага: ник, здоровье, дистанция, оружие и статус видимости.")
    withDep(hud, "TargetHUD", true, function(d)
        addDropdown(d, "TargetHUDPos", "Позиция панели", { "Overlay", "TargetHUDPos" },
            { "BottomCenter", "TopCenter", "RightCenter" },
            "Место на экране для карточки цели: снизу по центру, сверху по центру или справа.",
            function()
                if not isSyncingUI then cfg().Overlay.TargetHUDX = -1 cfg().Overlay.TargetHUDY = -1 end
            end)
    end)
    addToggle(hud, "SpeedArcOn", "Спидометр (дуга)", { "Overlay", "Speedometer" },
        "Рисует дуговой спидометр и текущую скорость вашего персонажа в стадах/сек.")
    withDep(hud, "SpeedArcOn", true, function(d)
        addSlider(d, "SpeedArcMax", "Макс. скорость", { "Overlay", "SpeedometerMax" }, 20, 150, 0,
            "Скорость, при которой дуга спидометра заполняется на 100%.")
    end)
    addToggle(hud, "SpeedLinesOn", "Линии скорости", { "Overlay", "SpeedLines" },
        "При быстром беге или падении по краям экрана вспыхивают динамические радиальные линии скорости.")
    withDep(hud, "SpeedLinesOn", true, function(d)
        addSlider(d, "SpeedLinesMin", "Мин. скорость", { "Overlay", "SpeedLinesMinSpeed" }, 8, 60, 0,
            "Порог скорости в стадах/сек, с которого появляются линии по краям экрана.")
        addSlider(d, "SpeedLinesOp", "Прозрачность", { "Overlay", "SpeedLinesOpacity" }, 0.1, 1, 2,
            "Яркость и насыщенность боковых линий скорости.")
        addToggle(d, "SpeedLinesRb", "Радужные линии", { "Overlay", "SpeedLinesRainbow" },
            "Переливает линии скорости цветами радуги.")
        addColorPicker(d, "SpeedLinesCol", "Цвет линий", { "Overlay", "SpeedLinesColor" })
    end)
    addColorPicker(hud, "Accent", "Акцентный цвет HUD", { "Overlay", "Accent" })
    addToggle(hud, "DragHUD", "Двигать HUD мышкой", { "Overlay", "DragHUD" },
        "Разрешает хватать мышкой и свободно двигать Target HUD, Мини-радар и Список модулей прямо по экрану.")
    withDep(hud, "DragHUD", true, function(d)
        d:AddButton({
            Text = "Сбросить позиции HUD",
            Tooltip = "Возвращает Target HUD, Мини-радар и Список модулей на стандартные места.",
            Func = function()
                cfg().Radar.PosX, cfg().Radar.PosY = -1, -1
                cfg().Overlay.TargetHUDX, cfg().Overlay.TargetHUDY = -1, -1
                cfg().Overlay.KeybindsX, cfg().Overlay.KeybindsY = -1, -1
                pcall(function() Library:Notify({ Title = "HUD", Description = "Позиции HUD сброшены", Time = 2 }) end)
            end,
        })
    end)

    CUR_GROUP = "Виньетка экрана"
    local vg = Tabs.Overlay:AddLeftGroupbox("Виньетка экрана")
    addToggle(vg, "VigLowHP", "Пульс при низком HP", { "Vignette", "LowHP" },
        "Края экрана начинают тревожно пульсировать, когда ваше здоровье падает ниже заданного порога.")
    withDep(vg, "VigLowHP", true, function(d)
        addSlider(d, "VigLowHPThr", "Порог HP (%)", { "Vignette", "LowHPThreshold" }, 10, 75, 0,
            "Процент здоровья, с которого включается пульсирующая виньетка.")
        addColorPicker(d, "VigLowHPCol", "Цвет низкого HP", { "Vignette", "LowHPColor" })
    end)
    addToggle(vg, "VigKill", "Вспышка убийства", { "Vignette", "KillFlash" },
        "При смерти ближайшей отслеживаемой цели по краям экрана проходит короткая цветная вспышка.")
    withDep(vg, "VigKill", true, function(d)
        addColorPicker(d, "VigKillCol", "Цвет вспышки", { "Vignette", "KillColor" })
    end)
    addSlider(vg, "VigIntensity", "Яркость виньетки", { "Vignette", "Intensity" }, 0.2, 1.5, 2,
        "Общая интенсивность затемнения/подсветки краёв экрана.")

    CUR_GROUP = "Кастомный прицел"
    local xh = Tabs.Overlay:AddRightGroupbox("Кастомный прицел")
    addToggle(xh, "XhOn", "Включить прицел", { "Crosshair", "Enabled" },
        "Рисует собственный настраиваемый прицел поверх игры в центре экрана.")
    withDep(xh, "XhOn", true, function(d)
        addDropdown(d, "XhStyle", "Стиль прицела", { "Crosshair", "Style" }, { "Classic", "T-Cross", "X-Cross", "Sniper", "Circle", "Brackets", "Chevron", "Diamond" },
            "Classic — крест; T-Cross — без верха; X-Cross — диагональный крест; Sniper — дальномер с рисками; Circle/Brackets/Chevron/Diamond.")
        addSlider(d, "XhSize", "Размер прицела", { "Crosshair", "Size" }, 2, 30, 0,
            "Размер линий прицела или радиус круга.")
        addSlider(d, "XhGap", "Зазор от центра", { "Crosshair", "Gap" }, 0, 20, 0,
            "Отступ штрихов от самой центральной точки.")
        addSlider(d, "XhThick", "Толщина линий", { "Crosshair", "Thickness" }, 1, 4, 0,
            "Толщина линий прицела в пикселях.")
        addToggle(d, "XhDot", "Точка в центре", { "Crosshair", "Dot" },
            "Добавляет маленькую точку ровно по центру прицела.")
        addToggle(d, "XhOutline", "Обводка прицела", { "Crosshair", "Outline" },
            "Чёрная подложка под прицелом, чтобы не терялся на ярком небе или снегу.")
        addToggle(d, "XhDyn", "Динамический разброс", { "Crosshair", "Dynamic" },
            "Расширяет штрихи прицела при быстром беге или прыжке.")
        addToggle(d, "XhSpin", "Вращение", { "Crosshair", "Spin" },
            "Плавно вращает прицел вокруг своей оси.")
        addToggle(d, "XhRainbow", "Радужный цвет", { "Crosshair", "Rainbow" },
            "Прицел плавно переливается цветами радуги.")
        addToggle(d, "XhTargetReact", "Реакция на захват (Aimbot)", { "Crosshair", "TargetReact" },
            "Окрашивает и слегка сжимает кастомный прицел при захвате цели Аимботом или Silent Aim.")
        addColorPicker(d, "XhTargetReactCol", "Цвет реакции прицела", { "Crosshair", "TargetReactColor" })
        addColorPicker(d, "XhColor", "Цвет прицела", { "Crosshair", "Color" })
    end)

    CUR_GROUP = "Хитмаркер"
    local hm = Tabs.Overlay:AddRightGroupbox("Хитмаркер")
    addToggle(hm, "HmOn", "Включить хитмаркер", { "Hitmarker", "Enabled" },
        "Рисует хитмаркер по центру экрана при потере HP у отслеживаемой цели (визуальная реакция без модификации оружия).")
    withDep(hm, "HmOn", true, function(d)
        addDropdown(d, "HmStyle", "Стиль", { "Hitmarker", "Style" }, { "Cross", "Double", "Star", "Circle", "Diamond" },
            "Cross — X-крест; Double — двойной крест; Star — 8-лучевая звезда; Circle — расширяющееся кольцо; Diamond — ромб-вспышка.")
        addSlider(d, "HmSize", "Размер", { "Hitmarker", "Size" }, 4, 20, 0,
            "Длина лучей хитмаркера в пикселях.")
        addSlider(d, "HmThick", "Толщина", { "Hitmarker", "Thickness" }, 1, 4, 0,
            "Толщина линий хитмаркера.")
        addSlider(d, "HmDur", "Длительность (с)", { "Hitmarker", "Duration" }, 0.1, 0.7, 2,
            "Сколько секунд хитмаркер остаётся на экране после урона.")
        addColorPicker(d, "HmColor", "Цвет попадания", { "Hitmarker", "Color" })
        addColorPicker(d, "HmKillCol", "Цвет добивания", { "Hitmarker", "KillColor" })
    end)
    addToggle(hm, "KillFxOn", "3D-вспышка убийства", { "Hitmarker", "KillEffect" },
        "При добивании цели на её месте в 3D-мире вспыхивают расходящиеся энергетические лучи и ударное кольцо.")
end

