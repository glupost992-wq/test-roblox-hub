do
    CUR_TAB, CUR_GROUP = "Персонаж FX", "Чамсы на себя"
    local self = Tabs.SelfFX:AddLeftGroupbox("Жидкое стекло (Self Chams)")
    addToggle(self, "SelfChamsOn", "Жидкое стекло (на себя)", { "SelfChams", "Enabled" },
        "Делает вашего персонажа полупрозрачным жидким стеклом (Liquid Glass) с переливом, бликами и неоновым контуром.",
        function(v)
            if not v then Fx.destroySelfChams() end
        end)
    withDep(self, "SelfChamsOn", true, function(d)
        addDropdown(d, "SelfChamsStyle", "Пресет стекла", { "SelfChams", "Style" },
            { "Liquid Glass", "Frost", "Aurora", "Holographic", "Cyber", "Rainbow", "Sakura", "Flame", "Void", "Matrix", "Sunset", "Gold", "Obsidian", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Готовые пресеты жидкого стекла: Liquid Glass, Frost, Aurora, Cyber, Sakura, Flame, Void, Super Saiyan, Gojo Infinity, Domain, Ultra Instinct или свой цвет (Custom).")
        addSlider(d, "SelfChamsFillTr", "Прозр. стекла", { "SelfChams", "FillTransparency" }, 0.05, 0.95, 2,
            "Прозрачность стеклянного тела персонажа (0.05 — плотное тонированное стекло, 0.95 — почти прозрачное).")
        addSlider(d, "SelfChamsOutlineTr", "Прозр. контура", { "SelfChams", "OutlineTransparency" }, 0, 1, 2,
            "Яркость светящейся окантовки по краям модели (меньше — ярче контур).")
        addSlider(d, "SelfChamsRefl", "Блик стекла", { "SelfChams", "Reflectance" }, 0, 1, 2,
            "Сила зеркального блика и отражений на стеклянной поверхности.")
        addSlider(d, "SelfChamsSpeed", "Скорость перелива", { "SelfChams", "AnimationSpeed" }, 0, 3, 1,
            "Скорость перелива цвета и мерцания блика (0 — статичное стекло).")
        addToggle(d, "SelfChamsTools", "Стекло на оружие", { "SelfChams", "IncludeTools" },
            "Накладывает эффект жидкого стекла также на предмет, который вы держите в руках.")
        addToggle(d, "SelfChamsVM", "Руки от 1-го лица", { "SelfChams", "IncludeViewmodel" },
            "Применяет жидкое стекло к Viewmodel-рукам и оружию в шутерах от первого лица.")
        addColorPicker(d, "SelfChamsFillColor", "Цвет стекла", { "SelfChams", "FillColor" })
        addColorPicker(d, "SelfChamsOutlineColor", "Цвет контура", { "SelfChams", "OutlineColor" })
    end)

    CUR_GROUP = "Шлейф Sandevistan"
    local snd = Tabs.SelfFX:AddLeftGroupbox("Шлейф Sandevistan")
    addToggle(snd, "AfterimageOn", "Включить Sandevistan", { "Afterimage", "Enabled" },
        "Оставляет за вашим персонажем светящиеся силуэты при движении или рывках. Можно комбинировать с лентами.")
    withDep(snd, "AfterimageOn", true, function(d)
        addDropdown(d, "AfterimageTrig", "Условие срабатывания", { "Afterimage", "TriggerMode" }, { "Moving", "Dash/Air", "Always" },
            "Moving — при ходьбе/беге выше мин. скорости; Dash/Air — только в прыжке, падении или быстром рывке; Always — постоянно.")
        addDropdown(d, "AfterimageStyle", "Стиль силуэтов", { "Afterimage", "Style" }, { "Sandevistan", "Phantom", "Inferno", "Void", "Cyber", "Rainbow", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Цветовая палитра клонов: Sandevistan, Phantom, Inferno, Super Saiyan, Gojo Infinity, Domain, Ultra Instinct и др.")
        addDropdown(d, "AfterimageFade", "Исчезновение", { "Afterimage", "FadeMode" }, { "Static", "Ascend", "Expand", "Implode", "Glitch", "Spiral", "Shunpo" },
            "Static — на месте; Ascend — всплытие; Expand/Implode — разлёт/сжатие; Glitch — сбой; Spiral — вихрь; Shunpo — аниме-блинк.")
        addDropdown(d, "AfterimageMat", "Материал силуэта", { "Afterimage", "Material" }, { "Neon", "ForceField", "Glass", "Wireframe", "SmoothPlastic" },
            "Neon — яркое свечение; ForceField — энерго-сетка; Glass — ледяной силуэт; Wireframe — неоновый каркас линий; SmoothPlastic — матовый.")
        addToggle(d, "AfterimageArc", "Векторная нить", { "Afterimage", "ConnectArc" },
            "Рисует светящуюся неоновую линию, соединяющую все активные копии эха от самой старой к вашему персонажу.")
        addToggle(d, "AfterimageSolid", "Сплошное свечение", { "Afterimage", "SolidGlow" },
            "Скрывает текстуры одежды и наклейки на копиях, делая силуэт чистым монолитным.")
        addSlider(d, "AfterimageInterval", "Интервал эха", { "Afterimage", "Interval" }, 0.03, 0.4, 2,
            "Как часто появляется новый силуэт (меньше значение — плотнее шлейф).")
        addSlider(d, "AfterimageLife", "Время жизни", { "Afterimage", "Lifetime" }, 0.15, 1.5, 2,
            "Сколько секунд каждый след остаётся видимым перед растворением.")
        addSlider(d, "AfterimageTransparency", "Прозрачность эха", { "Afterimage", "Transparency" }, 0.1, 0.9, 2,
            "Прозрачность свежего силуэта сразу в момент появления.")
        addSlider(d, "AfterimageMinSpeed", "Мин. скорость", { "Afterimage", "MinSpeed" }, 0, 30, 0,
            "Минимальная скорость персонажа (для режима Moving), при которой начинает тянуться шлейф.")
        addSlider(d, "AfterimageMax", "Макс. копий", { "Afterimage", "MaxCopies" }, 4, 24, 0,
            "Ограничение числа активных силуэтов в мире ради стабильного FPS.")
        addToggle(d, "AfterimageAcc", "Копировать аксессуары", { "Afterimage", "IncludeAccessories" },
            "Включает шапки, крылья и другие аксессуары в состав оставляемых силуэтов.")
        addColorPicker(d, "AfterimageColor", "Свой цвет", { "Afterimage", "Color" })
    end)

    CUR_GROUP = "Энергетические ленты"
    local tr = Tabs.SelfFX:AddLeftGroupbox("Энергетические ленты")
    addToggle(tr, "TrailOn", "Включить ленты", { "ParticleTrail", "Enabled" },
        "Рисует светящиеся ленты (Trail) и шлейфы с разными узорами вокруг тела, за головой, спиной или конечностями.")
    withDep(tr, "TrailOn", true, function(d)
        addDropdown(d, "TrailMode", "Форма лент", { "ParticleTrail", "Mode" }, { "Orbit", "Helix", "Void Slash", "Spiral Halo", "Kagune", "Bankai", "Nine-Tails", "Angel Wings", "Hands", "Feet", "Wings", "Full" },
            "Orbit/Helix/Void Slash/Spiral Halo; аниме-режимы: Kagune (щупальца), Bankai (режущие дуги), Nine-Tails (9 хвостов), Angel Wings.")
        addDropdown(d, "TrailPattern", "Узор ленты", { "ParticleTrail", "Pattern" }, { "Smooth", "Pulse", "Starlight", "Blade", "Neon Core", "Chakra", "Slash Arc" },
            "Smooth, Pulse, Starlight, Blade, Neon Core, а также аниме-узоры: Chakra (волна чакры) и Slash Arc (лезвие катаны).")
        addDropdown(d, "TrailStyle", "Цветовой стиль", { "ParticleTrail", "Style" }, { "Holographic", "Aurora", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Цветовая палитра свечения шлейфа и искр.")
        addSlider(d, "TrailLife", "Длина шлейфа", { "ParticleTrail", "Lifetime" }, 0.1, 1.5, 2,
            "Как долго лента держится в воздухе за персонажем (в секундах).")
        addSlider(d, "TrailWidth", "Ширина ленты", { "ParticleTrail", "Width" }, 0.05, 0.6, 2,
            "Толщина светящейся полосы в стадах.")
        addSlider(d, "TrailSpeed", "Скорость лент", { "ParticleTrail", "Speed" }, 0.3, 2.5, 2,
            "Управляет скоростью движения орбит и анимации цвета лент.")
        addToggle(d, "TrailSparks", "Искры вдоль лент", { "ParticleTrail", "Sparks" },
            "Добавляет светящиеся микро-искры ParticleEmitter, осыпающиеся прямо с траектории движения лент.")
        addColorPicker(d, "TrailColor", "Свой цвет лент", { "ParticleTrail", "Color" })
    end)

    do
        CUR_GROUP = "Аниме крылья и хвосты"
        local awg = Tabs.SelfFX:AddLeftGroupbox("Аниме крылья и хвосты")
        addToggle(awg, "AwOn", "Включить крылья / хвосты", { "AnimeWings", "Enabled" },
            "Добавляет за спину анимированные неоновые крылья, кагуне из Tokyo Ghoul, 9 плавных хвостов кицунэ или крылья кибер-меха.")
        withDep(awg, "AwOn", true, function(d)
            addDropdown(d, "AwShape", "Форма за спиной", { "AnimeWings", "Shape" }, { "Seraph", "Demon", "Kagune", "Nine Tails", "Cyber Mecha" },
                "Seraph — 6 крыльев серафима; Demon — крылья демона; Kagune — 4 кагуне; Nine Tails — 9 хвостов кицунэ; Cyber Mecha — клинки.")
            addDropdown(d, "AwStyle", "Цветовой стиль", { "AnimeWings", "Style" }, { "Gojo Infinity", "Super Saiyan", "Domain", "Ultra Instinct", "Aurora", "Holographic", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Custom" },
                "Аниме и градиентные палитры свечения крыльев и хвостов.")
            addSlider(d, "AwSize", "Размер", { "AnimeWings", "Size" }, 0.5, 2.2, 2,
                "Масштаб крыльев, кагуне или хвостов за спиной.")
            addSlider(d, "AwSpeed", "Скорость взмахов", { "AnimeWings", "FlapSpeed" }, 0.2, 4.0, 1,
                "Скорость анимации взмахов крыльев и колыхания хвостов.")
            addSlider(d, "AwTransp", "Прозрачность", { "AnimeWings", "Transparency" }, 0.02, 0.9, 2,
                "Прозрачность неоновых сегментов (меньше — ярче и плотнее).")
            addToggle(d, "AwHideFP", "Скрывать в 1-м лице", { "AnimeWings", "HideFirstPerson" },
                "Автоматически прячет крылья и хвосты, когда камера вплотную к персонажу.")
            addColorPicker(d, "AwColor", "Свой цвет", { "AnimeWings", "Color" })
        end)
    end

    CUR_GROUP = "Шляпа / Нимб"
    local hat = Tabs.SelfFX:AddRightGroupbox("Шляпа / Нимб / Корона")
    addToggle(hat, "HatOn", "Включить шляпу / нимб", { "ChinaHat", "Enabled" },
        "Рисует объёмный конус, нимб, корону, кристалл, CyberRing, а также аниме-украшения: ушки кицунэ, крылатый нимб, рога демона и колесо богов (Oni Crown).")
    withDep(hat, "HatOn", true, function(d)
        addDropdown(d, "HatShape", "Форма", { "ChinaHat", "Shape" }, { "Cone", "Halo", "Crown", "Crystal", "CyberRing", "Kitsune Ears", "Angel Halo", "Demon Horns", "Oni Crown" },
            "Cone, Halo, Crown, Crystal, CyberRing + аниме: Kitsune Ears (ушки лисы), Angel Halo (нимб с крыльями), Demon Horns (рога), Oni Crown (божественный круг).")
        addDropdown(d, "HatStyle", "Цветовой стиль", { "ChinaHat", "Style" }, { "Holographic", "Aurora", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Выбор градиента, аниме-палитры или своего цвета для головного украшения.")
        addSlider(d, "HatSize", "Радиус", { "ChinaHat", "Size" }, 1, 3.2, 2,
            "Ширина украшения в стадах.")
        addSlider(d, "HatHeight", "Высота формы", { "ChinaHat", "Height" }, 0.3, 1.4, 2,
            "Высота вершины конуса, ушек, рогов или шипов короны.")
        addSlider(d, "HatOpacity", "Непрозрачность", { "ChinaHat", "Opacity" }, 0.1, 0.9, 2,
            "Плотность цвета заливки и линий.")
        addToggle(d, "HatHideFP", "Скрывать в 1-м лице", { "ChinaHat", "HideFirstPerson" },
            "Автоматически прячет объект, когда камера приближена вплотную к голове, чтобы не мешать обзору.")
        addColorPicker(d, "HatColor", "Свой цвет", { "ChinaHat", "Color" })
    end)

    CUR_GROUP = "Аура персонажа"
    local au = Tabs.SelfFX:AddRightGroupbox("Аура персонажа")
    addToggle(au, "AuraOn", "Включить ауру", { "PlayerAura", "Enabled" },
        "Создаёт объёмную энергетическую ауру вокруг персонажа, включая аниме-ауры Ki Burst, Magic Circle, Sakura Storm и Domain Sphere.")
    withDep(au, "AuraOn", true, function(d)
        addDropdown(d, "AuraShape", "Форма ауры", { "PlayerAura", "Shape" }, { "Orbitals", "Helix", "Crown", "Ground", "Sigil", "Galaxy", "Vortex", "Atom", "Ki Burst", "Magic Circle", "Sakura Storm", "Domain Sphere" },
            "Orbitals/Helix/Crown/Ground/Sigil/Galaxy/Vortex/Atom + аниме: Ki Burst (всплеск Ки), Magic Circle (печать), Sakura Storm (вихрь сакуры), Domain Sphere.")
        addDropdown(d, "AuraStyle", "Стиль ауры", { "PlayerAura", "Style" }, { "Aurora", "Holographic", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Цветовая схема свечения и частиц ауры.")
        addSlider(d, "AuraSize", "Размер ауры", { "PlayerAura", "Size" }, 1.8, 8, 1,
            "Радиус объёмной ауры вокруг персонажа.")
        addSlider(d, "AuraTransparency", "Прозрачность", { "PlayerAura", "Transparency" }, 0.1, 0.95, 2,
            "Насколько мягко и полупрозрачно выглядят линии ауры.")
        addToggle(d, "AuraParticles", "Частицы вокруг", { "PlayerAura", "Particles" },
            "Добавляет искры, поднимающиеся вокруг всего силуэта персонажа.")
        addToggle(d, "AuraLight", "Свет вокруг (Glow)", { "PlayerAura", "GlowLight" },
            "Добавляет мягкий клиентский свет (PointLight), подсвечивающий персонажа и землю в цвет ауры.")
        addColorPicker(d, "AuraColor", "Свой цвет ауры", { "PlayerAura", "Color" })
    end)

    CUR_GROUP = "Орбитальные спутники"
    local sat = Tabs.SelfFX:AddRightGroupbox("Орбитальные спутники")
    addToggle(sat, "SatOn", "Включить спутников", { "Satellites", "Enabled" },
        "Запускает вокруг персонажа 3D-спутников: звёзды, сакуру, лотос, а также аниме-предметы (кунаи, сюрикены, духи огня, катаны, карты мага) со шлейфами.")
    withDep(sat, "SatOn", true, function(d)
        addDropdown(d, "SatShape", "Узор спутников", { "Satellites", "Shape" }, { "Star", "Sakura", "Lotus", "Clover", "Crescent", "Snowflake", "Butterfly", "Planet", "Kunai", "Shuriken", "Spirit Flame", "Katana", "Magic Card" },
            "Star/Sakura/Lotus/Clover/Crescent/Snowflake/Butterfly/Planet + аниме: Kunai (кунай), Shuriken (сюрикен), Spirit Flame (огонёк духа), Katana, Magic Card.")
        addDropdown(d, "SatStyle", "Цветовой стиль", { "Satellites", "Style" }, { "Aurora", "Holographic", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Цветовая палитра орбитальных спутников.")
        addSlider(d, "SatCount", "Количество", { "Satellites", "Count" }, 1, 6, 0,
            "Сколько объектов одновременно вращается на орбите.")
        addSlider(d, "SatRadius", "Радиус орбиты", { "Satellites", "Radius" }, 1.5, 7, 1,
            "Дистанция орбиты от тела персонажа в стадах.")
        addSlider(d, "SatHeight", "Высота орбиты", { "Satellites", "Height" }, -2, 4, 1,
            "Поднимает или опускает плоскость орбит относительно центра персонажа.")
        addSlider(d, "SatSpeed", "Скорость", { "Satellites", "Speed" }, 0.3, 4, 1,
            "Как быстро спутники облетают вокруг вас.")
        addSlider(d, "SatSize", "Размер", { "Satellites", "Size" }, 0.2, 1.2, 2,
            "Физический размер каждого спутника.")
        addToggle(d, "SatTrail", "Шлейф спутников", { "Satellites", "Trail" },
            "Добавляет за каждым орбитальным спутником плавный светящийся шлейф в цвет палитры.")
        addColorPicker(d, "SatColor", "Свой цвет", { "Satellites", "Color" })
    end)

    CUR_GROUP = "Кольца прыжка"
    local jr = Tabs.SelfFX:AddRightGroupbox("Кольца прыжка")
    addToggle(jr, "JumpRingsOn", "Волны прыжка", { "JumpRings", "Enabled" },
        "При каждом вашем прыжке и приземлении под ногами расходится светящаяся ударная волна, магическая печать, сюрикен или цветок сакуры.")
    withDep(jr, "JumpRingsOn", true, function(d)
        addDropdown(d, "JumpRingsShape", "Форма волны", { "JumpRings", "Shape" }, { "Ring", "Magic Seal", "Shuriken", "Sakura" },
            "Ring — ударное кольцо; Magic Seal — гексаграмма-печать; Shuriken — волна сюрикена; Sakura — раскрытие лепестков сакуры.")
        addDropdown(d, "JumpRingsStyle", "Стиль волн", { "JumpRings", "Style" }, { "Aurora", "Holographic", "Rainbow", "Cyber", "Flame", "Void", "Frost", "Sakura", "Matrix", "Sunset", "Gold", "Super Saiyan", "Gojo Infinity", "Domain", "Ultra Instinct", "Custom" },
            "Цветовой стиль расширяющихся волн.")
        addSlider(d, "JumpRingsRad", "Макс. радиус", { "JumpRings", "MaxRadius" }, 2, 12, 1,
            "До какого размера расширяется волна перед исчезновением.")
        addSlider(d, "JumpRingsLife", "Время жизни", { "JumpRings", "Lifetime" }, 0.2, 1.5, 2,
            "Длительность анимации расширения волны в секундах.")
        addToggle(d, "JumpRingsSparks", "Двойная волна и искры", { "JumpRings", "Sparks" },
            "Добавляет внутреннюю задержную волну и 8 вертикальных искр при отрыве/приземлении.")
        addColorPicker(d, "JumpRingsCol", "Свой цвет волн", { "JumpRings", "Color" })
    end)
end

