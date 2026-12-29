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
        addToggle(hat, "HatHideFP", "Скрывать в 1-м лице", { "ChinaHat", "HideFirstPerson" },
            "Автоматически прячет объект, когда камера приближена вплотную к голове, чтобы не мешать обзору.")
        addColorPicker(d, "HatColor", "Свой цвет", { "ChinaHat", "Color" })
    end)
end
