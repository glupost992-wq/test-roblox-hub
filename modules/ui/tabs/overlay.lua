do
    CUR_TAB, CUR_GROUP = "HUD и Прицел", "HUD и индикаторы"
    local hud = Tabs.Overlay:AddLeftGroupbox("HUD и индикаторы")
    addToggle(hud, "Watermark", "Инфо-панель сервера", { "Overlay", "Watermark" },
        "Компактная плашка вверху экрана: версия, FPS, пинг, онлайн/лимит слотов, время сессии, короткий ID сервера и текущее время.")
    addToggle(hud, "SpeedArcOn", "Спидометр (компактный)", { "Overlay", "Speedometer" },
        "Рисует минималистичную компактную дугу скорости и текущее значение в стадах/сек.")
    withDep(hud, "SpeedArcOn", true, function(d)
        addSlider(d, "SpeedArcMax", "Макс. скорость", { "Overlay", "SpeedometerMax" }, 20, 150, 0,
            "Скорость, при которой дуга спидометра заполняется на 100%.")
    end)
    addColorPicker(hud, "Accent", "Акцентный цвет HUD", { "Overlay", "Accent" })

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
end
