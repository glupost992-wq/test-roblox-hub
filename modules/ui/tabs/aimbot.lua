do
    CUR_TAB, CUR_GROUP = "Аимбот", "Основной Аимбот"
    do
        local am = Tabs.Aimbot:AddLeftGroupbox("Основной Аимбот")
        addToggle(am, "AimOn", "Включить Аимбот", { "Aimbot", "Enabled" },
            "Главный переключатель наведения камеры/мыши на врагов в радиусе FOV.",
            function(v)
                if not v and not cfg().Aimbot.SilentAim then Aimbot.cleanup() end
            end)
        addDropdown(am, "AimMode", "Метод наведения", { "Aimbot", "AimMode" },
            { "Авто (Auto)", "Мышь (mousemoverel)", "Камера (CFrame)" },
            "Авто — использует мышь (mousemoverel) в шутерах / 1-м лице и поворот камеры от 3-го лица; Мышь — всегда mousemoverel; Камера — прямой CFrame после рендера камеры.")
        am:AddLabel("Клавиша аимбота"):AddKeyPicker("KeyAim", {
            Default = "None", Mode = "Hold", NoUI = false, Text = "Клавиша аимбота",
        })
        regSearch("Клавиша аимбота (KeyAim)", "Бинд активации наведения (по умолчанию выключен — None)")
        addDropdown(am, "AimKeyMode", "Режим клавиши", { "Aimbot", "KeyMode" },
            { "Зажатие (Hold)", "Переключение (Toggle)", "Всегда (Always)" },
            "Зажатие — работает пока клавиша нажата; Переключение — вкл/выкл по нажатию; Всегда — без клавиши.")
        addSlider(am, "AimFOV", "Радиус FOV аимбота (px)", { "Aimbot", "FOV" }, 30, 600, 0,
            "Радиус круга на экране в пикселях, внутри которого обычный аимбот ищет цель.")
        addDropdown(am, "AimPart", "Часть тела", { "Aimbot", "TargetPart" },
            { "Head", "HumanoidRootPart", "UpperTorso", "Ближайшая (Nearest)" },
            "Приоритетная часть тела для наведения (Nearest выбирает ближайшую к прицелу кость).")
        addSlider(am, "AimMaxDist", "Макс. дистанция", { "Aimbot", "MaxDistance" }, 50, 25000, 0,
            "Максимальное расстояние до цели в стадах.")
        addToggle(am, "AimTeamCheck", "Проверка команды", { "Aimbot", "TeamCheck" },
            "Не наводится на игроков вашей команды.")
        addToggle(am, "AimWallCheck", "Проверка стен", { "Aimbot", "WallCheck" },
            "Игнорирует врагов за стенами (пробивает стекло/листву, если включено в ВХ).")
        addToggle(am, "AimTargetBots", "Аимбот на ботов / NPC", { "Aimbot", "TargetBots" },
            "Позволяет обычному аимботу наводиться на живых ботов, мобов и манекенов (работает даже при выключенном ESP).",
            function()
                ticks.npc = 0
                ticks.mod = 0
            end)
        addToggle(am, "AimAutoFP", "Авто-лок в 1-м лице", { "Aimbot", "AutoFPLock" },
            "В виде от 1-го лица наводится моментально без задержки сглаживания.")
        addToggle(am, "AimCursorLock", "Фиксация курсора (LockCenter)", { "Aimbot", "CursorLock" },
            "Удерживает курсор по центру экрана при захвате цели (возвращается при сбросе или открытии меню).")
        addToggle(am, "AimHideCursor", "Скрывать курсор при захвате", { "Aimbot", "HideCursor" },
            "Скрывает системный указатель мыши во время активного наведения.")
        addSlider(am, "AimMouseSens", "Чувствительность мыши", { "Aimbot", "MouseSens" }, 0.20, 3.00, 2,
            "Множитель шага mousemoverel для точной подгонки под сенсу конкретной игры.")
    end

    do
        CUR_GROUP = "TriggerBot"
        local tg = Tabs.Aimbot:AddLeftGroupbox("TriggerBot (Автовыстрел)")
        addToggle(tg, "AimTrigOn", "Включить TriggerBot", { "Aimbot", "TriggerEnabled" },
            "Автоматически стреляет, когда прицел/курсор наводится на врага (работает отдельно от Аимбота и Silent Aim).",
            function(v)
                if not v and not cfg().Aimbot.Enabled and not cfg().Aimbot.SilentAim then Aimbot.cleanup() end
            end)
        tg:AddLabel("Клавиша TriggerBot"):AddKeyPicker("KeyTrigger", {
            Default = "None", Mode = "Hold", NoUI = false, Text = "TriggerBot",
        })
        regSearch("Клавиша TriggerBot (KeyTrigger)", "Бинд активации TriggerBot в режимах Hold/Toggle")
        withDep(tg, "AimTrigOn", true, function(d)
            addDropdown(d, "AimTrigKeyMode", "Режим активации", { "Aimbot", "TriggerKeyMode" },
                { "Всегда (Always)", "Зажатие (Hold)", "Переключение (Toggle)" },
                "Всегда — стреляет при любом наведении; Зажатие/Переключение — по клавише TriggerBot.")
            addDropdown(d, "AimTrigPart", "Зона тела", { "Aimbot", "TriggerPart" },
                { "Любая (Any)", "Голова (Head)", "Торс (Torso)" },
                "Стрелять по любой части тела, только в голову или только в торс.")
            addSlider(d, "AimTrigDelay", "Задержка реакции (мс)", { "Aimbot", "TriggerDelayMs" }, 0, 500, 0,
                "Пауза в миллисекундах перед выстрелом (0 — мгновенно для Rage, 40-120 — легитно).")
            addSlider(d, "AimTrigBurst", "Интервал кликов (мс)", { "Aimbot", "TriggerBurstMs" }, 15, 400, 0,
                "Минимальный интервал между выстрелами TriggerBot в миллисекундах.")
            addToggle(d, "AimTrigTeam", "Проверка команды (Trigger)", { "Aimbot", "TriggerTeamCheck" },
                "Не стрелять в союзников и друзей из Whitelist.")
            addToggle(d, "AimTrigWall", "Проверка стен (Trigger)", { "Aimbot", "TriggerWallCheck" },
                "Проверять прямую видимость до части тела перед выстрелом.")
        end)
    end

    do
        CUR_GROUP = "Плавность и Гуманизация"
        local sm = Tabs.Aimbot:AddLeftGroupbox("Плавность и Гуманизация")
        addSlider(sm, "AimSmooth", "Плавность (Smoothness)", { "Aimbot", "Smoothness" }, 0.01, 0.95, 2,
            "Чем выше значение, тем мягче и медленнее камера доводится до цели.")
        addSlider(sm, "AimMaxSpeed", "Макс. скорость", { "Aimbot", "MaxSpeed" }, 0.10, 2.00, 2,
            "Множитель максимальной угловой скорости доводки.")
        addSlider(sm, "AimJitterX", "Джиттер X (°)", { "Aimbot", "JitterX" }, 0.00, 10.00, 2,
            "Горизонтальное микро-дрожание руки для имитации живого игрока.")
        addSlider(sm, "AimJitterY", "Джиттер Y (°)", { "Aimbot", "JitterY" }, 0.00, 10.00, 2,
            "Вертикальное микро-дрожание руки при наведении.")
        addSlider(sm, "AimJitterFreq", "Частота джиттера (Hz)", { "Aimbot", "JitterFreq" }, 0, 60, 0,
            "Частота колебаний джиттера в герцах.")
        addSlider(sm, "AimCurveDrift", "Дрейф дуги (°)", { "Aimbot", "CurveDrift" }, 0.00, 5.00, 2,
            "Плавное дугообразное отклонение траектории наведения.")
        addSlider(sm, "AimDelayMs", "Задержка реакции (мс)", { "Aimbot", "DelayMs" }, 0, 300, 0,
            "Человеческая пауза в миллисекундах перед началом наведения на новую цель.")
        addSlider(sm, "AimMicroPause", "Микро-паузы (0-1)", { "Aimbot", "MicroPause" }, 0.00, 1.00, 2,
            "Вероятность короткой естественной остановки движения руки (30-120 мс).")
        addSlider(sm, "AimDeadzone", "Мёртвая зона (°)", { "Aimbot", "Deadzone" }, 0.00, 10.00, 2,
            "Угол в градусах, внутри которого камера не подёргивается у самого центра цели.")
        addSlider(sm, "AimOvershoot", "Перелёт (Overshoot)", { "Aimbot", "Overshoot" }, 0.00, 0.50, 2,
            "Редкое лёгкое проскакивание прицела перед корректировкой.")
        addSlider(sm, "AimErrChance", "Шанс промаха (0-1)", { "Aimbot", "ErrorChance" }, 0.00, 1.00, 2,
            "Вероятность случайного отклонения прицела в сторону.")
        addSlider(sm, "AimErrMag", "Сила ошибки (°)", { "Aimbot", "ErrorMagnitude" }, 0.0, 20.0, 1,
            "Максимальный угол случайной ошибки в градусах.")
        addToggle(sm, "AimLagSpike", "Симуляция лага", { "Aimbot", "LagSpike" },
            "Имитирует редкие микро-подвисания аимбота для максимально естественного поведения.")
        withDep(sm, "AimLagSpike", true, function(d)
            addSlider(d, "AimLagDur", "Длительность лага (сек)", { "Aimbot", "LagDuration" }, 0.05, 1.00, 2,
                "Длительность паузы наведения при срабатывании лага.")
        end)
    end

    do
        CUR_GROUP = "Предикт и Баллистика"
        local pr = Tabs.Aimbot:AddRightGroupbox("Предикт и Баллистика")
        addDropdown(pr, "AimPredictMode", "Режим предикта", { "Aimbot", "PredictMode" },
            { "Авто (Auto)", "Ручной (Manual)", "Выкл (Off)" },
            "Авто — сам считает упреждение по текущему пингу, скорости/ускорению цели и дистанции; Ручной — точная ручная настройка в секундах; Выкл — без упреждения.")
        withDep(pr, "AimPredictMode", "Авто (Auto)", function(d)
            addSlider(d, "AimAutoPredictScale", "Сила автопредикта", { "Aimbot", "AutoPredictScale" }, 0.20, 2.50, 2,
                "Множитель автоматического упреждения (1.00 — оптимально по пингу; уменьшите до 0.35–0.65 для чистого хитскана или увеличьте при высоком пинге).")
        end)
        withDep(pr, "AimPredictMode", "Ручной (Manual)", function(d)
            addSlider(d, "AimManualPredict", "Ручной предикт (сек)", { "Aimbot", "ManualPredict" }, 0.000, 0.400, 3,
                "Точное время упреждения в секундах (например 0.115–0.145; можно ввести число вручную).")
            addSlider(d, "AimPredictYMult", "Множитель по Y (прыжки)", { "Aimbot", "PredictYMult" }, 0.00, 2.00, 2,
                "Отдельная подстройка вертикального упреждения при прыжках и падениях цели.")
            addSlider(d, "AimPredictDistScale", "Учёт дистанции", { "Aimbot", "PredictDistScale" }, 0.00, 2.00, 2,
                "Дополнительное упреждение с ростом дистанции до цели.")
        end)
        addSlider(pr, "AimBulletSpeed", "Скорость пули (0 = мгнов.)", { "Aimbot", "BulletSpeed" }, 0, 5000, 0,
            "Скорость полёта снаряда (стадов/сек) для игр с баллистикой, луками и снарядами; 0 — мгновенный хитскан.")
        addSlider(pr, "AimPredictGravity", "Падение пули (Drop Comp)", { "Aimbot", "PredictGravity" }, 0.00, 2.00, 2,
            "Поднимает точку наведения на дальних выстрелах при заданной скорости пули (компенсация гравитации).")
        addToggle(pr, "AimPredictResolver", "Резолвер (Anti-Desync)", { "Aimbot", "PredictResolver" },
            "Сглаживает дёрганную скорость и защищает от фейк-скорости / анти-аима по реальному смещению позиции.")
        addToggle(pr, "AimShowPredict", "Показывать точку предикта", { "Aimbot", "ShowPredictDot" },
            "Рисует прицельное кольцо упреждения и линию от тела цели туда, куда реально пойдёт выстрел.")
        withDep(pr, "AimShowPredict", true, function(d)
            addColorPicker(d, "AimPredictCol", "Цвет точки предикта", { "Aimbot", "PredictColor" })
        end)
    end

    do
        CUR_GROUP = "Визуалы аимбота"
        local av = Tabs.Aimbot:AddRightGroupbox("Визуалы аимбота")
        addToggle(av, "AimShowFOV", "Круг FOV (Аимбот)", { "Aimbot", "ShowFOV" },
            "Рисует радиус захвата обычного аимбота вокруг центра экрана.")
        withDep(av, "AimShowFOV", true, function(d)
            addColorPicker(d, "AimFOVCol", "Цвет круга Аимбота", { "Aimbot", "FOVColor" })
        end)
        addToggle(av, "AimSilentShowFOV", "Круг FOV (Silent Aim)", { "Aimbot", "SilentShowFOV" },
            "Рисует отдельный круг радиуса Silent Aim.")
        withDep(av, "AimSilentShowFOV", true, function(d)
            addColorPicker(d, "AimSilentFOVCol", "Цвет круга Silent", { "Aimbot", "SilentFOVColor" })
        end)
        addDropdown(av, "AimFOVStyle", "Стиль кругов FOV", { "Aimbot", "FOVStyle" },
            { "Двойной (Glow)", "Градиент (Dual Color)", "Тактический (Риски)", "Сегменты (Spin)", "Неон (Pulse)", "Радужный", "Классический", "Закрашенный" },
            "Стиль отображения кругов FOV: градиент из 2 цветов, тактические риски, вращающиеся дуги, пульсация или радуга.")
        withDep(av, "AimFOVStyle", "Градиент (Dual Color)", function(d)
            addColorPicker(d, "AimFOVSecondCol", "Второй цвет (Градиент)", { "Aimbot", "FOVSecondColor" })
        end)
        addSlider(av, "AimFOVThick", "Толщина круга FOV", { "Aimbot", "FOVThickness" }, 0.8, 4.5, 1,
            "Толщина контура кругов Aimbot и Silent FOV в пикселях.")
        addSlider(av, "AimFOVAlpha", "Яркость контура FOV", { "Aimbot", "FOVAlpha" }, 0.15, 1.00, 2,
            "Видимость и насыщенность обводки кругов FOV.")
        addToggle(av, "AimFOVFill", "Заливка кругов FOV", { "Aimbot", "FOVFill" },
            "Добавляет полупрозрачную внутреннюю заливку внутрь круга FOV.")
        withDep(av, "AimFOVFill", true, function(d)
            addSlider(d, "AimFOVFillAlpha", "Прозрачность заливки FOV", { "Aimbot", "FOVFillAlpha" }, 0.02, 0.65, 2,
                "Плотность внутренней заливки круга FOV (от лёгкой дымки до яркой подложки).")
            addToggle(d, "AimFOVFillCustom", "Свой цвет заливки", { "Aimbot", "FOVFillCustom" },
                "Использовать отдельный цвет заливки вместо цвета круга.")
            withDep(d, "AimFOVFillCustom", true, function(sub)
                addColorPicker(sub, "AimFOVFillCol", "Цвет заливки FOV", { "Aimbot", "FOVFillColor" })
            end)
        end)
        addToggle(av, "AimFOVGlow", "Свечение FOV (Glow)", { "Aimbot", "FOVGlow" },
            "Добавляет мягкий внешний неон вокруг круга FOV.")
        withDep(av, "AimFOVGlow", true, function(d)
            addSlider(d, "AimFOVGlowAlpha", "Сила свечения", { "Aimbot", "FOVGlowAlpha" }, 0.05, 0.65, 2,
                "Яркость неонового ореола вокруг круга FOV.")
        end)
        addToggle(av, "AimFOVOutline", "Тёмная обводка FOV", { "Aimbot", "FOVOutline" },
            "Тёмная контрастная обводка, чтобы круги FOV не терялись на ярком фоне.")
        addSlider(av, "AimFOVSpin", "Скорость анимации FOV", { "Aimbot", "FOVSpinSpeed" }, 0.0, 4.0, 1,
            "Скорость вращения градиента, сегментов и радуги круга FOV.")
        addToggle(av, "AimFOVCross", "Метка центра FOV", { "Aimbot", "FOVCenterCross" },
            "Рисует компактное перекрестие в центре круга FOV.")
        addToggle(av, "AimFOVLockReact", "Реакция FOV на цель", { "Aimbot", "FOVLockReact" },
            "Подсвечивает, уплотняет и слегка пульсирует круг FOV при захвате цели.")
        addToggle(av, "AimShowTarget", "Маркер на цели", { "Aimbot", "ShowTarget" },
            "Рисует тактический индикатор на текущей захваченной цели.")
        withDep(av, "AimShowTarget", true, function(d)
            addDropdown(d, "AimTargetStyle", "Стиль маркера", { "Aimbot", "TargetStyle" },
                { "Тактический (Ромб)", "Уголки (Brackets)", "Прицел (Reticle)", "Кольцо (Circle)", "Квадрат (Box)" },
                "Форма прицельного маркера на захваченной цели.")
            addSlider(d, "AimTargetSize", "Размер маркера цели", { "Aimbot", "TargetSize" }, 8, 28, 0,
                "Базовый размер прицельного маркера вокруг захваченной цели.")
            addToggle(d, "AimTargetInfo", "Инфо о цели (Имя/Дист/HP)", { "Aimbot", "TargetInfo" },
                "Показывает режим захвата [AIM]/[SILENT], имя, дистанцию и HP прямо под маркером.")
            addColorPicker(d, "AimTargetCol", "Цвет маркера цели", { "Aimbot", "TargetColor" })
        end)
        addToggle(av, "AimTracer", "Трейсер к цели", { "Aimbot", "DrawTracer" },
            "Проводит контрастную линию с точкой к захваченной цели.")
        withDep(av, "AimTracer", true, function(d)
            addDropdown(d, "AimTracerOrigin", "Откуда рисовать", { "Aimbot", "TracerOrigin" },
                { "Центр экрана (FOV)", "Низ экрана", "Курсор" },
                "Начальная точка линии трейсера аимбота.")
            addSlider(d, "AimTracerThick", "Толщина трейсера", { "Aimbot", "TracerThickness" }, 0.8, 4.0, 1,
                "Толщина линии трейсера к цели в пикселях.")
            addColorPicker(d, "AimTracerCol", "Цвет трейсера", { "Aimbot", "TracerColor" })
        end)
    end
end

