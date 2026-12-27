do
    CUR_TAB, CUR_GROUP = "Мир и Камера", "Атмосфера и небо"
    local w = Tabs.World:AddLeftGroupbox("Атмосфера и небо")
    addDropdown(w, "WorldPreset", "Пресет атмосферы", { "World", "Preset" },
        { "None", "Clean Night", "Cyberpunk", "Cold Frost", "Warm Sunset", "Blood Moon", "Emerald Matrix", "Solar Gold", "Tokyo Neon", "Sakura Dusk", "Crimson Void", "Golden Dawn", "Midnight Mist" },
        "Готовая тема освещения: автоматически выставляет время суток, цветокоррекцию, туман и неон.",
        function(v)
            if isSyncingUI or (Library and Library._loadingConfig) then return end
            local p = C.WORLD_PRESETS[v]
            if not p then
                if v == "None" then
                    cfg().World.TimeEnabled = false
                    cfg().World.Grading = false
                    cfg().World.AmbientEnabled = false
                    cfg().World.BloomEnabled = false
                    syncUI()
                end
                return
            end
            for k, val in pairs(p) do
                if cfg().World[k] ~= nil then cfg().World[k] = val end
            end
            syncUI()
        end)
    addDropdown(w, "WorldSky", "Замена неба (Sky)", { "World", "SkyPreset" },
        { "Auto", "None", "Clean Night", "Cyberpunk", "Cold Frost", "Warm Sunset", "Blood Moon", "Emerald Matrix", "Solar Gold", "Tokyo Neon", "Sakura Dusk", "Crimson Void", "Golden Dawn", "Midnight Mist" },
        "Заменяет небо, атмосферу и цветные облака под выбранную тему (Auto — берёт из пресета; None — родное небо игры).")
    addToggle(w, "WorldClouds", "Объёмные облака (Sky)", { "World", "SkyClouds" },
        "Добавляет тонированные 3D-облака на заменённом небе для глубокого объёмного вида.")
    addDropdown(w, "WorldWeather", "Погодные частицы", { "World", "Weather" },
        { "None", "Rain", "Snow", "CyberDust", "Embers", "Fireflies", "Sakura", "MatrixRain", "Starfall", "BloodRain" },
        "Клиентские частицы: дождь, снег, CyberDust, Embers, Fireflies, Sakura, MatrixRain, звездопад Starfall и BloodRain.")
    addSlider(w, "WorldWeatherInt", "Сила погоды", { "World", "WeatherIntensity" }, 0.2, 1.5, 2,
        "Плотность и скорость появления частиц дождя, снега или пыли.")
    addToggle(w, "NoFog", "Убрать туман", { "World", "NoFog" },
        "Отключает стандартный Fog и Atmosphere-дымку на карте для максимально чистой видимости вдаль.")
    addToggle(w, "TimeOn", "Своё время суток", { "World", "TimeEnabled" },
        "Фиксирует выбранный час суток только у вас на клиенте (удобно сделать ночь или день для лучшей видимости).")
    withDep(w, "TimeOn", true, function(d)
        addSlider(d, "TimeVal", "Время (часы)", { "World", "Time" }, 0, 24, 1,
            "Время суток в Lighting.ClockTime: 0 — полночь, 12 — полдень, 18 — закат.")
    end)
    addToggle(w, "AmbientOn", "Цвет освещения", { "World", "AmbientEnabled" },
        "Переопределяет базовый цвет теней и уличного освещения на всей карте.")
    withDep(w, "AmbientOn", true, function(d)
        addColorPicker(d, "AmbientCol", "В помещении (Ambient)", { "World", "Ambient" })
        addColorPicker(d, "OutdoorCol", "На улице (Outdoor)", { "World", "OutdoorAmbient" })
    end)

    CUR_GROUP = "Отражения и шейдеры"
    local sh = Tabs.World:AddLeftGroupbox("Отражения (Шейдеры)")
    addToggle(sh, "ShadersOn", "Шейдерные отражения", { "World", "Shaders" },
        "Включает PBR-отражения окружения и неба, глянец поверхностей карты, отражения на воде и солнечные лучи (RTX/Shader-эффект).")
    withDep(sh, "ShadersOn", true, function(d)
        addDropdown(d, "ShaderMode", "Режим шейдера", { "World", "ShaderMode" },
            { "RTX Gloss", "Wet / Rain", "Chrome Mirror", "Cinematic" },
            "RTX Gloss — реалистичный глянец и блики; Wet / Rain — эффект мокрого пола; Chrome Mirror — зеркальный блеск; Cinematic — мягкие кино-шейдеры.")
        addSlider(d, "ShaderIntensity", "Сила отражений", { "World", "ShaderIntensity" }, 0.1, 1.0, 2,
            "Интенсивность отражения неба, глянца поверхностей, воды и световых лучей.")
        addToggle(d, "ShaderSurfaces", "Глянец поверхностей карты", { "World", "ShaderSurfaces" },
            "Добавляет зеркальное отражение неба на пол, стены и объекты карты (в режиме Wet / Rain делает поверхности мокрыми).")
        addToggle(d, "ShaderSunRays", "Солнечные лучи (SunRays)", { "World", "ShaderSunRays" },
            "Добавляет объёмные световые лучи (SunRaysEffect) от солнца или луны.")
    end)

    CUR_GROUP = "Fullbright и видимость"
    local fb = Tabs.World:AddLeftGroupbox("Fullbright и видимость")
    addToggle(fb, "WorldFullbright", "Fullbright (фуллбрайт)", { "World", "Fullbright" },
        "Максимально осветляет тёмные карты, пещеры и помещения, убирает тёмные тени и ставит ясный свет.")
    withDep(fb, "WorldFullbright", true, function(d)
        addSlider(d, "WorldFullbrightLevel", "Яркость Fullbright", { "World", "FullbrightLevel" }, 1.0, 4.0, 1,
            "Сила освещения в режиме Fullbright (2.0 — комфортный баланс, 3.0–4.0 — для самых тёмных карт).")
    end)
    addToggle(fb, "WorldNoShadows", "Убрать тени (No Shadows)", { "World", "NoShadows" },
        "Отключает глобальные тени (GlobalShadows) для более чёткой картинки и прироста FPS.")
    addToggle(fb, "WorldNoEffects", "Убрать Blur / DoF / ослепление", { "World", "NoEffects" },
        "Отключает размытие экрана (Blur), глубину резкости (DepthOfField), слепящие лучи и чужие фильтры игры.")
    addToggle(fb, "WorldExposureOn", "Своя экспозиция (Exposure)", { "World", "ExposureEnabled" },
        "Ручная регулировка экспозиции Lighting (можно осветлить или затемнить карту без Fullbright).")
    withDep(fb, "WorldExposureOn", true, function(d)
        addSlider(d, "WorldExposure", "Экспозиция", { "World", "Exposure" }, -2.0, 2.5, 2,
            "Компенсация экспозиции от -2.0 (темнее) до +2.5 (ярче).")
    end)
    fb:AddButton({
        Text = "Макс. видимость (Всё сразу)",
        Tooltip = "В 1 клик включает Fullbright, Убрать туман, Убрать тени и Убрать Blur/эффекты.",
        Func = function()
            local W = cfg().World
            W.Fullbright = true
            W.NoFog = true
            W.NoShadows = true
            W.NoEffects = true
            syncUI()
        end,
    })
    regSearch("Макс. видимость (Всё сразу)", "Fullbright + NoFog + NoShadows + NoEffects в один клик")

    do
        CUR_GROUP = "Оптимизация (FPS Booster)"
        local opt = Tabs.World:AddLeftGroupbox("Оптимизация (FPS Booster)")
        addDropdown(opt, "OptFPSLevel", "Режим FPS Booster", { "Optimization", "FPSBoostLevel" },
            { "Выкл (Off)", "Мягкий (Soft)", "Сильный (High)", "Potato (Max FPS)" },
            "Soft — убирает частицы и глобальные тени; High — дополнительно скрывает декали, тени деталей и упрощает материалы; Potato — добавляет Beams и отражения (всё обратимо).")
        addToggle(opt, "OptParticles", "Отключить частицы и лучи", { "Optimization", "DisableParticles" },
            "Выключает ParticleEmitter, Trail, Beam, Fire, Smoke и Sparkles на карте.")
        addToggle(opt, "OptDecals", "Скрыть декали и текстуры", { "Optimization", "DisableDecals" },
            "Скрывает Decal и Texture на окружении (в режимах Сильный и Potato).")
        addToggle(opt, "OptShadows", "Отключить тени деталей", { "Optimization", "DisableShadows" },
            "Снимает CastShadow с объектов и отключает GlobalShadows.")
        addToggle(opt, "OptMaterials", "Упростить материалы (Plastic)", { "Optimization", "SimplifyMaterials" },
            "В режиме Сильный/Potato заменяет тяжёлые материалы на SmoothPlastic.")
        opt:AddButton({
            Text = "Макс. FPS (Potato)",
            Tooltip = "В 1 клик включает максимальный буст FPS + лёгкие настройки.",
            Func = function()
                local o = cfg().Optimization
                o.FPSBoostLevel = "Potato (Max FPS)"
                o.DisableParticles = true
                o.DisableDecals = true
                o.DisableShadows = true
                o.SimplifyMaterials = true
                syncUI()
            end,
        })
        opt:AddButton({
            Text = "Сбросить FPS Booster",
            Tooltip = "Выключает оптимизацию и полностью возвращает исходные материалы, тени и эффекты карты.",
            Func = function()
                cfg().Optimization.FPSBoostLevel = "Выкл (Off)"
                syncUI()
            end,
        })
        regSearch("FPS Booster / Potato / Сбросить FPS", "Обратимое ускорение FPS карты")
    end

    CUR_GROUP = "Камера от 3-го лица"
    local tp = Tabs.World:AddRightGroupbox("Камера от 3-го лица")
    addToggle(tp, "TpOn", "Включить 3-е лицо", { "ThirdPerson", "Enabled" },
        "Отдаляет камеру за спину персонажа даже в играх от 1-го лица. Горячую клавишу можно назначить в «Настройки UI».")
    withDep(tp, "TpOn", true, function(d)
        addSlider(d, "TpDist", "Дистанция", { "ThirdPerson", "Distance" }, 2, 26, 0,
            "На сколько стадов камера отодвигается от персонажа.")
        addToggle(d, "TpScroll", "Зум колесом", { "ThirdPerson", "ScrollZoom" },
            "Позволяет приближать и отдалять камеру от 3-го лица колесом мыши прямо в игре.")
        addSlider(d, "TpOffX", "Сдвиг вбок (X)", { "ThirdPerson", "OffsetX" }, -4, 4, 1,
            "Сдвиг камеры влево/вправо для удобного обзора из-за плеча.")
        addSlider(d, "TpOffY", "Сдвиг вверх (Y)", { "ThirdPerson", "OffsetY" }, -3, 3, 1,
            "Поднимает или опускает точку обзора камеры.")
        addToggle(d, "TpBody", "Показывать тело", { "ThirdPerson", "ShowBody" },
            "Снимает невидимость (LocalTransparencyModifier) с вашего тела в шутерах, где игра прячет скин от 1-го лица.")
        addToggle(d, "TpForce", "Форс-камера игры", { "ThirdPerson", "ForceCamera" },
            "Включите, если сама игра жёстко фиксирует камеру на голове персонажа и обычное отдаление не срабатывает.")
    end)

    CUR_GROUP = "Угол обзора (FOV)"
    local camGb = Tabs.World:AddRightGroupbox("Угол обзора (FOV)")
    addToggle(camGb, "FovOn", "Свой FOV (обзор)", { "World", "FOVEnabled" },
        "Фиксирует желаемый угол обзора камеры (Field of View) даже если игра сбрасывает его при беге/прицеливании.")
    withDep(camGb, "FovOn", true, function(d)
        addSlider(d, "FovVal", "Базовый FOV", { "World", "FOV" }, 50, 120, 0,
            "Стандартное значение Roblox — 70. Чем больше число, тем шире обзор.")
    end)
    addToggle(camGb, "SpeedFovOn", "Динамический FOV", { "World", "SpeedFOV" },
        "Плавно расширяет угол обзора при быстром беге или рывках — добавляет ощущение высокой скорости.")
    withDep(camGb, "SpeedFovOn", true, function(d)
        addSlider(d, "SpeedFovMax", "Макс. бонус FOV", { "World", "SpeedFOVMax" }, 3, 35, 0,
            "Максимальная прибавка к базовому FOV на пиковой скорости.")
        addSlider(d, "SpeedFovSens", "Резкость FOV", { "World", "SpeedFOVSens" }, 0.3, 2.5, 2,
            "Насколько резко FOV реагирует на разгон персонажа.")
    end)

    CUR_GROUP = "Цветокоррекция и Bloom"
    local gr = Tabs.World:AddRightGroupbox("Цветокоррекция и Bloom")
    addToggle(gr, "GradeOn", "Цветокоррекция", { "World", "Grading" },
        "Создаёт клиентский ColorCorrectionEffect для настройки насыщенности, контраста и оттенка картинки.")
    withDep(gr, "GradeOn", true, function(d)
        addSlider(d, "GradeSat", "Насыщенность", { "World", "Saturation" }, -1, 1, 2,
            "-1 — чёрно-белая картинка, 0 — стандарт, +1 — максимально сочные цвета.")
        addSlider(d, "GradeCon", "Контраст", { "World", "Contrast" }, -1, 1, 2,
            "Регулировка контрастности света и теней.")
        addColorPicker(d, "GradeTint", "Оттенок (Tint)", { "World", "Tint" })
    end)
    addToggle(gr, "BloomOn", "Свечение (Bloom)", { "World", "BloomEnabled" },
        "Добавляет мягкое сияние вокруг ярких объектов, неона, чамсов и эффектов.")
    withDep(gr, "BloomOn", true, function(d)
        addSlider(d, "BloomInt", "Сила свечения", { "World", "BloomIntensity" }, 0, 2, 2,
            "Яркость ореола свечения.")
        addSlider(d, "BloomSize", "Радиус Bloom", { "World", "BloomSize" }, 4, 48, 0,
            "Насколько широко расходится светящийся ореол.")
        addSlider(d, "BloomThr", "Порог Bloom", { "World", "BloomThreshold" }, 0.5, 2, 2,
            "Чем ниже порог, тем больше светлых поверхностей начинают светиться.")
    end)
end

