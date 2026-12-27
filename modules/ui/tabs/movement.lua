do
    CUR_TAB, CUR_GROUP = "Мувмент", "Полёт и Ноуклип"
    local fl = Tabs.Movement:AddLeftGroupbox("Полёт и Ноуклип")
    addToggle(fl, "MovFlyOn", "Включить полёт (Fly)", { "Movement", "FlyEnabled" },
        "Свободный полёт в сторону камеры (WASD + Space/E вверх + Ctrl/Q вниз).")
    fl:AddLabel("Клавиша полёта"):AddKeyPicker("KeyFly", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Полёт (Fly)",
    })
    regSearch("Клавиша полёта (KeyFly)", "Быстрое переключение полёта")
    withDep(fl, "MovFlyOn", true, function(d)
        addDropdown(d, "MovFlyMode", "Режим полёта", { "Movement", "FlyMode" },
            { "Физика (Velocity)", "Стелс (Без PlatformStand)", "CFrame (Обход)" },
            "Физика — плавный полёт без проседания; Стелс — не включает PlatformStand (обход античитов); CFrame — шаги без физики.")
        addSlider(d, "MovFlySpeed", "Скорость полёта", { "Movement", "FlySpeed" }, 8, 250, 0,
            "Скорость передвижения в полёте (стад/сек).")
        addToggle(d, "MovFlySmooth", "Плавный разгон полёта", { "Movement", "FlySmooth" },
            "Смягчает старт и торможение в физическом полёте.")
        addToggle(d, "MovFlyAutoHover", "Точное удержание высоты", { "Movement", "FlyAutoHover" },
            "Фиксирует высоту полёта в воздухе без медленного проседания в физическом и стелс-режимах.")
        addToggle(d, "MovFlyBoost", "Ускорение на Shift", { "Movement", "FlyBoost" },
            "При зажатом LeftShift в полёте временно ускоряет движение.")
        withDep(d, "MovFlyBoost", true, function(bd)
            addSlider(bd, "MovFlyBoostMult", "Множитель Shift", { "Movement", "FlyBoostMult" }, 1.2, 3.5, 1,
                "Во сколько раз быстрее полёт при зажатом LeftShift.")
        end)
        addToggle(d, "MovFlyNoClip", "Ноуклип при полёте", { "Movement", "FlyNoClip" },
            "Отключает коллизию персонажа во время полёта, чтобы свободно проходить сквозь стены.")
    end)
    addToggle(fl, "MovNoClipOn", "NoClip (Сквозь стены)", { "Movement", "NoClip" },
        "Позволяет проходить сквозь стены и объекты при обычной ходьбе.")
    fl:AddLabel("Клавиша NoClip"):AddKeyPicker("KeyNoClip", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "NoClip",
    })
    regSearch("Клавиша NoClip (KeyNoClip)", "Быстрое переключение NoClip")
    addToggle(fl, "MovAirFreeze", "Зависание в воздухе (Air Freeze)", { "Movement", "AirFreeze" },
        "Мгновенно замораживает позицию персонажа на месте и в воздухе (позволяя осматриваться камерой).")
    fl:AddLabel("Клавиша Air Freeze"):AddKeyPicker("KeyAirFreeze", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Air Freeze",
    })
    regSearch("Клавиша Air Freeze (KeyAirFreeze)", "Зависание персонажа в воздухе по клавише")

    CUR_GROUP = "Скорость (SpeedHack)"
    local sp = Tabs.Movement:AddLeftGroupbox("Скорость (SpeedHack)")
    addToggle(sp, "MovSpeedOn", "Включить спидхак", { "Movement", "SpeedEnabled" },
        "Ускорение бега с режимами обхода клиентских и серверных проверок скорости за интервал времени.")
    withDep(sp, "MovSpeedOn", true, function(d)
        addDropdown(d, "MovSpeedMode", "Метод спидхака", { "Movement", "SpeedMode" },
            { "Pulse (Обход интервалов)", "Safe +35% (Без флага)", "LowHop (Прыжки + Воздух)", "Velocity (Обход WalkSpeed)", "CFrame (Кастом мувмент)", "WalkSpeed (Стандарт)" },
            "Pulse/Safe/LowHop/Velocity сами подключают CFrame-помощь в играх с кастомным мувментом; CFrame (Кастом мувмент) — прямой обход контроллера.")
        addSlider(d, "MovSpeedVal", "Скорость бега", { "Movement", "SpeedValue" }, 4, 200, 0,
            "Целевая скорость для Pulse / LowHop / Velocity / WalkSpeed (стандарт — 16).")
        withDep(d, "MovSpeedMode", "Safe +35% (Без флага)", function(sd)
            addSlider(sd, "MovSpeedSafeMult", "Множитель Safe (x базовой)", { "Movement", "SpeedSafeMult" }, 1.15, 1.65, 2,
                "Во сколько раз быстрее базовой скорости бегать постоянно (1.28–1.38 почти не откатывает сервер).")
        end)
        withDep(d, "MovSpeedMode", "Pulse (Обход интервалов)", function(pd)
            addSlider(pd, "MovPulseOn", "Длительность рывка (с)", { "Movement", "SpeedPulseOn" }, 0.05, 0.40, 2,
                "Короткий импульс ускорения, укладывающийся в окно допуска сервера.")
            addSlider(pd, "MovPulseOff", "Пауза восстановления (с)", { "Movement", "SpeedPulseOff" }, 0.08, 0.70, 2,
                "Нормальная ходьба между импульсами для сброса счётчика нарушений.")
        end)
    end)
    addToggle(sp, "MovAntiRub", "Анти-откат (Anti-Rubberband)", { "Movement", "SpeedAntiRubberband" },
        "Если сервер откинул вас назад, автоматически ставит паузу ускорению на 0.35с, чтобы не застревать и не словить кик.")
    addToggle(sp, "MovStepAssist", "Авто-ступеньки (Step Assist)", { "Movement", "SpeedStepAssist" },
        "Автоматически закидывает персонажа на невысокие бордюры и ступеньки при быстром беге.")
    addToggle(sp, "MovWalkWater", "Ходьба по воде (Jesus)", { "Movement", "WalkOnWater" },
        "Позволяет бегать и прыгать по поверхности воды Terrain вместо медленного плавания.")
    addToggle(sp, "MovTPSpeedOn", "TP SpeedHack (CFrame)", { "Movement", "TPSpeedEnabled" },
        "Ускоряет движение шагами CFrame по направлению бега (с плавным подъёмом по ступенькам).")
    withDep(sp, "MovTPSpeedOn", true, function(d)
        addDropdown(d, "MovTPMode", "Режим TP Speed", { "Movement", "TPSpeedMode" },
            { "Плавный (Every Frame)", "Импульсный (Interval Step)" },
            "Плавный — каждый кадр; Импульсный — накапливает шаг и двигается короткими тиками для обхода frame-проверок.")
        withDep(d, "MovTPMode", "Импульсный (Interval Step)", function(td)
            addSlider(td, "MovTPInt", "Интервал тика (с)", { "Movement", "TPSpeedInterval" }, 0.06, 0.50, 2,
                "Пауза между шагами CFrame в импульсном режиме.")
        end)
        addSlider(d, "MovTPSpeedVal", "Целевая скорость TP", { "Movement", "TPSpeedValue" }, 4, 200, 0,
            "Итоговая скорость движения в стадах/сек.")
        addToggle(d, "MovTPSubWalk", "Вычитать базовый шаг", { "Movement", "TPSubtractWalk" },
            "Вычитает обычный бег (16), чтобы итоговая скорость точно равнялась значению слайдера.")
        addToggle(d, "MovTPWall", "Защита от стен (TP)", { "Movement", "TPWallCheck" },
            "Не телепортирует сквозь стены и мягко поднимает по лестницам.")
    end)
    addToggle(sp, "MovNoSlow", "Анти-замедление (No Slowdown)", { "Movement", "NoSlowdown" },
        "Не даёт игре снижать скорость ниже 16 при стрельбе, прицеливании или присяде (работает вместе с Velocity/TP).")

    CUR_GROUP = "Доп. мувмент (Dash / TP / Защита)"
    local mv = Tabs.Movement:AddLeftGroupbox("Доп. мувмент (Dash / TP / Защита)")
    addToggle(mv, "MovDashOn", "Рывок (Dash)", { "Movement", "DashEnabled" },
        "Быстрый направленный рывок вперёд, по WASD или по камере в 3D (назначьте удобную клавишу ниже).")
    mv:AddLabel("Клавиша рывка"):AddKeyPicker("KeyDash", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Рывок (Dash)",
    })
    regSearch("Клавиша рывка (KeyDash)", "Выполняет Dash при нажатии назначенной клавиши")
    withDep(mv, "MovDashOn", true, function(d)
        addDropdown(d, "MovDashMode", "Направление рывка", { "Movement", "DashMode" },
            { "По WASD", "По камере (3D / Воздух)" },
            "По WASD — горизонтальный рывок; По камере — рывок даже вверх по направлению взгляда.")
        addSlider(d, "MovDashPow", "Сила рывка", { "Movement", "DashPower" }, 25, 160, 0,
            "Импульс скорости при срабатывании рывка.")
        addSlider(d, "MovDashCD", "Перезарядка (сек)", { "Movement", "DashCooldown" }, 0.2, 4.0, 2,
            "Минимальная пауза между рывками.")
    end)
    addToggle(mv, "MovClickTPOn", "Click TP (Телепорт к курсору)", { "Movement", "ClickTPEnabled" },
        "Телепортирует персонажа к поверхности под курсором с безопасным отступом от потолков и стен.")
    withDep(mv, "MovClickTPOn", true, function(d)
        addDropdown(d, "MovClickTPMode", "Активация Click TP", { "Movement", "ClickTPMode" },
            { "По клавише", "Ctrl + ЛКМ" },
            "По клавише — срабатывает по назначенному бинду; Ctrl + ЛКМ — телепорт по клику мыши с зажатым Ctrl.")
        d:AddLabel("Клавиша Click TP"):AddKeyPicker("KeyClickTP", {
            Default = "None", Mode = "Toggle", NoUI = true, Text = "Click TP",
        })
        regSearch("Клавиша Click TP (KeyClickTP)", "Телепорт в точку курсора по назначенной клавише")
    end)
    addToggle(mv, "MovSpiderOn", "Spider (Лазанье по стенам)", { "Movement", "SpiderEnabled" },
        "Забирается вверх по стенам в любом направлении (боком/вперёд) и мягко перепрыгивает край сверху.")
    withDep(mv, "MovSpiderOn", true, function(d)
        addSlider(d, "MovSpiderSpd", "Скорость подъёма", { "Movement", "SpiderSpeed" }, 10, 75, 0,
            "Скорость скольжения вверх по стене.")
    end)
    addToggle(mv, "MovAntiVoid", "Anti-Void (Спасение от бездны)", { "Movement", "AntiVoid" },
        "Возвращает на твёрдую землю до падения в бездну или триггер смерти.")
    withDep(mv, "MovAntiVoid", true, function(d)
        addDropdown(d, "MovAntiVoidMode", "Режим Anti-Void", { "Movement", "AntiVoidMode" },
            { "Умный (Падение + Бездна)", "Только порог карты" },
            "Умный режим спасает также при затяжном падении с островов/башен до нижнего килл-брика.")
        withDep(d, "MovAntiVoidMode", "Умный (Падение + Бездна)", function(ad)
            addSlider(ad, "MovAntiVoidDrop", "Порог падения (стады)", { "Movement", "AntiVoidDropDist" }, 25, 200, 0,
                "Через сколько стадов свободного падения без пола вернуть на безопасную точку.")
        end)
    end)

    do
        CUR_GROUP = "Защита персонажа (Protections)"
        local prt = Tabs.Movement:AddLeftGroupbox("Защита персонажа (Protections)")
        addToggle(prt, "ProtAntiFling", "Anti-Fling (Защита от раскидки)", { "Protection", "AntiFling" },
            "Отключает коллизию с чужими игроками и гасит резкие импульсы, чтобы вас не могли сбить или выкинуть с карты.")
        addToggle(prt, "ProtAntiRagdoll", "Anti-Ragdoll (Анти-рэгдолл)", { "Protection", "AntiRagdoll" },
            "Блокирует состояния Ragdoll и FallingDown и не даёт персонажу падать на землю от ударов.")
        addToggle(prt, "ProtAntiSit", "Anti-Sit (Не садиться на стулья)", { "Protection", "AntiSit" },
            "Автоматически поднимает с чужих сидений и защищает от ловушек со стульями (выключайте при езде на авто).")
        addToggle(prt, "ProtAntiAFK", "Anti-AFK (Не кикать за простой)", { "Protection", "AntiAFK" },
            "Перехватывает сигнал Idled через VirtualUser, чтобы сервер не кикнул за 20 минут бездействия.")
        addToggle(prt, "ProtAutoRespawn", "Auto-Respawn (Мгновенный респавн)", { "Protection", "AutoRespawn" },
            "Автоматически вызывает респавн сразу после смерти персонажа.")
        addToggle(prt, "ProtRespawnTPBack", "TP на место смерти после респавна", { "Protection", "RespawnTPBack" },
            "Запоминает точку гибели и возвращает персонажа обратно сразу после появления.")
        addToggle(prt, "ProtNoFallDmg", "No Fall Damage (Без урона от падения)", { "Protection", "NoFallDamage" },
            "Смягчает вертикальную скорость у самой земли, защищая от урона при падении с высоты.")
    end

    CUR_GROUP = "CS BunnyHop (Без ускорения)"
    local bh = Tabs.Movement:AddRightGroupbox("CS BunnyHop (Без ускорения)")
    addToggle(bh, "MovBhopOn", "Включить CS BunnyHop", { "Movement", "BhopEnabled" },
        "Автопрыжки в тайминг приземления (с обходом 0.1с задержки) + чистые автострейфы A/D для CS-клонов. НЕ добавляет искусственного ускорения.")
    withDep(bh, "MovBhopOn", true, function(d)
        addToggle(d, "MovBhopReqSpace", "Только при зажатом Space", { "Movement", "BhopRequireSpace" },
            "Прыгает и автострейфит только пока зажат Пробел (отпустите Space — мгновенно остановится).")
        addDropdown(d, "MovBhopTiming", "Тайминг прыжка", { "Movement", "BhopTiming" },
            { "Точный (Frame-Perfect)", "Легит (90%)", "Случайный (80%)" },
            "Frame-Perfect — прыжок в первый кадр касания земли; Легит/Случайный добавляют естественную погрешность.")
        addDropdown(d, "MovBhopStrafe", "Авто-стрейфы в воздухе", { "Movement", "BhopStrafeMode" },
            { "По мыши (Mouse Turn)", "Авто-зигзаг (A/D + камера)", "Выкл (Только прыжки)" },
            "По мыши — зажимает A/D по угловой скорости поворота мыши (работает на любом FPS); Авто-зигзаг — плавная синусоида A/D с доворотом камеры.")
        withDep(d, "MovBhopStrafe", "По мыши (Mouse Turn)", function(sd)
            addSlider(sd, "MovBhopSens", "Порог мыши (чувств.)", { "Movement", "BhopStrafeSens" }, 0.002, 0.035, 3,
                "Минимальная угловая скорость мыши для переключения A/D в воздухе.")
        end)
        withDep(d, "MovBhopStrafe", "Авто-зигзаг (A/D + камера)", function(zd)
            addSlider(zd, "MovBhopFreq", "Частота зигзага (Hz)", { "Movement", "BhopZigzagFreq" }, 1.2, 7.0, 1,
                "Как часто автострейф меняет сторону A / D в секунду.")
            addSlider(zd, "MovBhopTurn", "Поворот камеры", { "Movement", "BhopZigzagTurn" }, 0.2, 4.0, 2,
                "Амплитуда плавного доворота камеры под каждый стрейф (отключается во время захвата Аимботом).")
        end)
        addToggle(d, "MovBhopRelW", "Отпускать W при стрейфе", { "Movement", "BhopReleaseW" },
            "В воздухе при автострейфе отпускает W (и возвращает на земле) — для CS-клонов с физикой Source это усиливает разгон от стрейфов.")
        addToggle(d, "MovBhopEdge", "Edge Jump (Прыжок с края)", { "Movement", "BhopEdgeJump" },
            "Автоматически прыгает в последний кадр схода с уступа, если держите Пробел.")
        addToggle(d, "MovBhopTapSpace", "Имитация клавиши Space", { "Movement", "BhopTapSpace" },
            "По умолчанию включено: переподжимает Пробел при приземлении для игр с кастомным мувментом (Defuse Division и др.).")
    end)

    CUR_GROUP = "Прыжки и гравитация"
    local jp = Tabs.Movement:AddRightGroupbox("Прыжки и гравитация")
    addToggle(jp, "MovInfJumpOn", "Бесконечный прыжок (Inf Jump)", { "Movement", "InfJump" },
        "Позволяет бесконечно прыгать в воздухе при нажатии Пробела.")
    addToggle(jp, "MovJumpOn", "Сильный прыжок (High Jump)", { "Movement", "JumpEnabled" },
        "Изменяет высоту/силу прыжка (работает с JumpPower и JumpHeight).")
    withDep(jp, "MovJumpOn", true, function(d)
        addSlider(d, "MovJumpPower", "Сила прыжка", { "Movement", "JumpPower" }, 25, 300, 0,
            "Целевое значение силы прыжка (стандарт в Roblox — 50).")
    end)
    addToggle(jp, "MovGravOn", "Кастомная гравитация", { "Movement", "GravityEnabled" },
        "Позволяет уменьшить гравитацию (эффект луны) или увеличить её.")
    withDep(jp, "MovGravOn", true, function(d)
        addSlider(d, "MovGravVal", "Гравитация (Gravity)", { "Movement", "Gravity" }, 5, 450, 1,
            "Уровень гравитации мира (стандарт в Roblox — 196.2).")
    end)
    addToggle(jp, "MovAirControl", "Контроль в воздухе (Air Control)", { "Movement", "AirControl" },
        "Убирает инерцию в полёте после прыжка — персонаж мгновенно поворачивает и тормозит по WASD в воздухе.")
    withDep(jp, "MovAirControl", true, function(d)
        addSlider(d, "MovAirCtrlForce", "Резкость контроля", { "Movement", "AirControlForce" }, 0.2, 2.5, 2,
            "Насколько резко WASD меняют траекторию в воздухе (1.0 — стандарт, 2.0+ — мгновенный разворот).")
    end)
    addToggle(jp, "MovGlideOn", "Планирование (Slow Fall)", { "Movement", "GlideEnabled" },
        "Замедляет скорость падения в воздухе (удобно для перелётов и защиты от падения).")
    withDep(jp, "MovGlideOn", true, function(d)
        addDropdown(d, "MovGlideMode", "Режим планирования", { "Movement", "GlideMode" },
            { "При зажатом Space", "Всегда в падении" },
            "При зажатом Space — замедляет падение только пока держите Пробел; Всегда — постоянный парашют.")
        addSlider(d, "MovGlideSpd", "Макс. скорость спуска", { "Movement", "GlideSpeed" }, 4, 55, 0,
            "Максимальная вертикальная скорость падения при планировании (стад/сек).")
    end)

    CUR_GROUP = "Транспорт (Обход АЧ)"
    local vh = Tabs.Movement:AddRightGroupbox("Транспорт (Обход АЧ)")
    addToggle(vh, "MovVehSpeedOn", "Спидхак на транспорте (Обход)", { "Movement", "VehSpeedEnabled" },
        "Ищет ближайший свободный транспорт, сажает персонажа и ускоряет сам транспорт вместо игрока — античиты на скорость бега почти всегда игнорируют транспорт.")
    vh:AddLabel("Клавиша спидхака авто"):AddKeyPicker("KeyVehSpeed", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Vehicle Speed",
    })
    regSearch("Клавиша спидхака авто (KeyVehSpeed)", "Включает или выключает спидхак на транспорте")
    withDep(vh, "MovVehSpeedOn", true, function(d)
        addDropdown(d, "MovVehMode", "Режим ускорения", { "Movement", "VehMode" },
            { "Умный (Velocity + Seat)", "Pulse (Обход интервалов)", "Параметры Seat (Легит)", "Velocity (Физика)", "CFrame (Все транспорты)" },
            "Умный — повышает лимиты VehicleSeat + физика; Pulse — импульсы с паузами для обхода серверных проверок; CFrame — работает даже на статичных/скриптовых сиденьях.")
        addSlider(d, "MovVehSpeed", "Скорость транспорта", { "Movement", "VehSpeedValue" }, 16, 400, 0,
            "Целевая скорость разгона транспорта в стадах/сек.")
    end)

    addToggle(vh, "MovVehFlyOn", "Полёт на транспорте (Vehicle Fly)", { "Movement", "VehFlyEnabled" },
        "Свободный 3D-полёт на машине/лодке/любом сиденье (WASD + Space/E вверх + Ctrl/Q вниз) с обходом античитов и стабилизацией корпуса.")
    vh:AddLabel("Клавиша полёта авто"):AddKeyPicker("KeyVehFly", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Vehicle Fly",
    })
    regSearch("Клавиша полёта авто (KeyVehFly)", "Включает или выключает полёт на транспорте")
    withDep(vh, "MovVehFlyOn", true, function(d)
        addDropdown(d, "MovVehFlyMode", "Режим полёта авто", { "Movement", "VehFlyMode" },
            { "Умный (Velocity + Bypass)", "Pulse (Обход интервалов)", "CFrame (Обход физики)" },
            "Умный — плавный полёт с авто-переходом на CFrame при перехвате скриптом машины; Pulse — импульсный обход проверок; CFrame — чистый телепорт-полёт без физики.")
        addSlider(d, "MovVehFlySpeed", "Скорость полёта авто", { "Movement", "VehFlySpeed" }, 16, 400, 0,
            "Скорость 3D-полёта транспорта в стадах/сек.")
        addToggle(d, "MovVehFlySmooth", "Плавный разгон полёта", { "Movement", "VehFlySmooth" },
            "Смягчает старт и торможение при физическом полёте на транспорте.")
        addToggle(d, "MovVehFlyNoClip", "Ноуклип при полёте авто", { "Movement", "VehFlyNoClip" },
            "Отключает коллизию всего транспорта и игрока во время полёта на авто для пролёта сквозь стены.")
        addToggle(d, "MovVehFlyKeepSit", "Не выпрыгивать на Space", { "Movement", "VehFlyKeepSit" },
            "Блокирует прыжок из сиденья при нажатии Space во время полёта авто (чтобы Space летел вверх; выключите, если летаете через E/Q).")
    end)

    addToggle(vh, "MovVehNoClipOn", "NoClip транспорта (Сквозь стены)", { "Movement", "VehNoClip" },
        "Отключает коллизию всей машины/транспорта при езде и удерживает от проваливания сквозь дорогу.")
    vh:AddLabel("Клавиша NoClip авто"):AddKeyPicker("KeyVehNoClip", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Vehicle NoClip",
    })
    regSearch("Клавиша NoClip авто (KeyVehNoClip)", "Включает или выключает NoClip для транспорта")

    addDropdown(vh, "MovVehDir", "Управление движением", { "Movement", "VehDirMode" },
        { "По камере (WASD)", "По курсу транспорта (Руль)" },
        "По камере — транспорт едет/летит по взгляду камеры с автоповоротом; По курсу — газ/назад по носу транспорта и руль A/D.")
    addToggle(vh, "MovVehBoost", "Ускорение на LeftShift (x1.5)", { "Movement", "VehBoost" },
        "При зажатом LeftShift временно ускоряет транспорт в 1.5 раза (работает для езды и полёта).")
    addToggle(vh, "MovVehAntiFlip", "Стабилизация (Не переворачиваться)", { "Movement", "VehAntiFlip" },
        "Не даёт транспорту перевернуться на кочках при высокой скорости.")
    addToggle(vh, "MovVehAntiRub", "Анти-откат транспорта (Bypass)", { "Movement", "VehAntiRubberband" },
        "Если сервер откинул транспорт назад, автоматически ставит короткую паузу ускорению на 0.35с, чтобы не ловить кик.")
    addToggle(vh, "MovVehAutoSit", "Авто-посадка в ближайший транспорт", { "Movement", "VehAutoSit" },
        "Автоматически находит ближайший свободный транспорт в радиусе и сажает персонажа (через Sit, Touch и ProximityPrompt).")
    withDep(vh, "MovVehAutoSit", true, function(sd)
        addDropdown(sd, "MovVehSeatType", "Тип сидений", { "Movement", "VehSeatFilter" },
            { "Сначала VehicleSeat, затем Seat", "Только VehicleSeat", "Любое сиденье (Seat)" },
            "Приоритет поиска: водительские VehicleSeat (машины/лодки/вертолёты) или любые свободные сиденья Seat.")
        addSlider(sd, "MovVehRadius", "Радиус поиска (стады)", { "Movement", "VehSearchRadius" }, 25, 2500, 0,
            "Максимальное расстояние поиска ближайшего свободного транспорта.")
    end)

end

