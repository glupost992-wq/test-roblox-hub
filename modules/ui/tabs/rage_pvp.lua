do
    CUR_TAB, CUR_GROUP = "Silent и PvP", "Silent Aim и Magic Bullet"
    do
        local sa = Tabs.RagePvP:AddLeftGroupbox("Silent Aim и Magic Bullet")
        addToggle(sa, "AimSilent", "Включить Silent Aim", { "Aimbot", "SilentAim" },
            "Независимый сайлент-аимбот: перенаправляет пули (Raycast / FindPartOnRay / Camera Ray / Mouse.Hit) прямо в цель без поворота камеры.",
            function(v)
                if not v and not cfg().Aimbot.Enabled then Aimbot.cleanup() end
            end)
        addDropdown(sa, "AimSilentKeyMode", "Режим активации", { "Aimbot", "SilentKeyMode" },
            { "Всегда (Always)", "Зажатие (Hold)", "Переключение (Toggle)" },
            "Всегда — работает на каждом выстреле внутри круга Silent FOV; Зажатие/Переключение — по своей клавише.")
        sa:AddLabel("Клавиша Silent Aim"):AddKeyPicker("KeySilent", {
            Default = "None", Mode = "Hold", NoUI = false, Text = "Клавиша Silent Aim",
        })
        regSearch("Клавиша Silent Aim (KeySilent)", "Бинд активации Silent Aim в режимах Hold/Toggle")
        addSlider(sa, "AimSilentFOV", "Радиус FOV Silent (px)", { "Aimbot", "SilentFOV" }, 30, 600, 0,
            "Отдельный радиус захвата целей для Silent Aim в пикселях (внешний вид кругов настраивается в «Визуалы аимбота»).")
        addDropdown(sa, "AimSilentPart", "Часть тела Silent", { "Aimbot", "SilentTargetPart" },
            { "Как в Аимботе", "Head", "HumanoidRootPart", "UpperTorso", "Ближайшая (Nearest)" },
            "Куда направлять пули Silent Aim (или брать настройку из основного Аимбота).")
        addDropdown(sa, "AimSilentPriority", "Приоритет цели Silent", { "Aimbot", "SilentPriority" },
            { "Прицел (FOV)", "Дистанция (3D)", "Минимум HP", "Видимый + Близко" },
            "Критерий выбора цели в радиусе Silent FOV: ближе к прицелу, ближе в 3D, с наименьшим HP или сначала видимые.")
        addToggle(sa, "AimSilentCursor", "Круг FOV за курсором", { "Aimbot", "SilentFollowCursor" },
            "Когда мышь свободна, центрирует Silent FOV на курсоре. Выключите, чтобы всегда держать Silent FOV в центре экрана.")
        addSlider(sa, "AimSilentMaxDist", "Дистанция Silent (стады)", { "Aimbot", "SilentMaxDistance" }, 100, 25000, 0,
            "Отдельная максимальная дальность работы Silent Aim (до 25000 стадов для дальних карт и снайперок).")
        addToggle(sa, "AimSilentTeam", "Проверка команды (Silent)", { "Aimbot", "SilentTeamCheck" },
            "Не перенаправляет пули в союзников.")
        addToggle(sa, "AimSilentWall", "Проверка стен (Silent)", { "Aimbot", "SilentWallCheck" },
            "Не стреляет через стены (автоматически игнорируется при включении Wallbang или Magic Bullet).")
        addToggle(sa, "AimSilentBots", "Silent Aim на ботов / NPC", { "Aimbot", "SilentTargetBots" },
            "Позволяет Silent Aim, Wallbang и Magic Bullet перенаправлять пули в ботов, мобов и манекенов.",
            function()
                ticks.npc = 0
                ticks.mod = 0
            end)
        addToggle(sa, "AimSilentWallbang", "Wallbang (Прострел стен)", { "Aimbot", "SilentWallbang" },
            "Игнорирует препятствия и стены для лучей Raycast / FindPartOnRay — пули проходят прямо к выбранной цели.")
        addToggle(sa, "AimSilentMagic", "Magic Bullet (Улучшенный)", { "Aimbot", "SilentMagicBullet" },
            "Спавнит выстрел в чистой зоне прямо у хитбокса врага с автоподбором углов и резервных костей — пробивает стены, щиты и укрытия.")
        withDep(sa, "AimSilentMagic", true, function(d)
            addDropdown(d, "AimSilentMagicMode", "Режим Magic Bullet", { "Aimbot", "SilentMagicMode" },
                { "Умный (Сквозь стены)", "Агрессивный (360° Карта)", "Вплотную к хитбоксу" },
                "Умный — обходит стены и гигантские хитбоксы; Агрессивный — бьёт 360° по всей карте без ограничений FOV; Вплотную — минимальный отступ прямо у цели.")
            addSlider(d, "AimSilentMagicDist", "Дистанция спавна Magic Bullet", { "Aimbot", "SilentMagicDist" }, 0.4, 8.0, 1,
                "Желаемый отступ луча перед целью в стадах (скрипт сам увеличит его до границы хитбокса, чтобы не застревать внутри).")
            addToggle(d, "AimSilentMagicFullFOV", "Игнорировать FOV (360°)", { "Aimbot", "SilentMagicIgnoreFOV" },
                "Позволяет Magic Bullet попадать в ближайшего врага в любом направлении, даже вне круга FOV или за спиной.")
            addToggle(d, "AimSilentMagicMultiPart", "Мульти-часть тела (Anti-Miss)", { "Aimbot", "SilentMagicMultiPart" },
                "Если луч не зацепил выбранную кость (щит/аксессуар/кривой меш), автоматически пробует Head, Torso и HRP врага.")
            addToggle(d, "AimSilentMagicWalls", "Умный обход стен (Cam / Mouse)", { "Aimbot", "SilentMagicTightWalls" },
                "Для игр на Camera Ray и Mouse.Hit ищет чистую сторону вокруг врага (спереди/сверху/сбоку), чтобы укрытие не блокировало пулю.")
        end)
        addToggle(sa, "AimSilentLongSnap", "Дальний довод (Anti-Miss)", { "Aimbot", "SilentLongRangeSnap" },
            "Автоматически удлиняет луч до 25000 стадов и при промахе предикта на большой дистанции точно доводит хитскан в хитбокс.")
        addDropdown(sa, "AimSilentMethod", "Метод перехвата", { "Aimbot", "SilentMethod" },
            { "Авто (Все)", "Только Raycast", "Только Camera Ray", "Только Mouse (Hit/Target)" },
            "Авто — перехватывает Raycast, FindPartOnRay, Camera Ray и Mouse.Hit/Target одновременно; можно выбрать конкретный способ под игру.")
        addSlider(sa, "AimSilentHit", "Шанс попадания (%)", { "Aimbot", "SilentHitChance" }, 10, 100, 0,
            "Вероятность срабатывания Silent Aim на выстрел (100% — всегда точно в цель).")
    end

    do
        CUR_GROUP = "Hitbox Expander"
        local hb = Tabs.RagePvP:AddLeftGroupbox("Hitbox Expander (Rage)")
        addToggle(hb, "CmbHitboxOn", "Увеличить хитбоксы (Rage)", { "Combat", "HitboxEnabled" },
            "Увеличивает реальный размер частей тела врагов (Head/HRP/Torso) для лёгкого попадания в HvH и PvP.",
            function(v)
                if not v then Combat.update(0) end
            end)
        withDep(hb, "CmbHitboxOn", true, function(d)
            addDropdown(d, "CmbHitboxPart", "Часть тела хитбокса", { "Combat", "HitboxPart" },
                { "Head", "HumanoidRootPart", "UpperTorso", "Head+Torso", "All" },
                "Какие части тела врагов увеличивать (Head+Torso — голова и торс, All — голова, торс и корень).")
            addSlider(d, "CmbHitboxSize", "Размер хитбокса", { "Combat", "HitboxSize" }, 2, 30, 1,
                "Новый размер увеличенного хитбокса в стадах (6-12 — оптимум, до 30 — жёсткий Rage).")
            addSlider(d, "CmbHitboxTrans", "Прозрачность хитбокса", { "Combat", "HitboxTransparency" }, 0, 1, 2,
                "Прозрачность увеличенных частей тела (1 — полностью невидимые, 0.65 — полупрозрачные).")
            addToggle(d, "CmbHitboxTeam", "Не трогать союзников", { "Combat", "HitboxTeamCheck" },
                "Исключать тиммейтов и друзей из Whitelist.")
            addToggle(d, "CmbHitboxIgnoreFF", "Пропускать со щитом (ForceField)", { "Combat", "HitboxIgnoreFF" },
                "Не расширяет хитбоксы у неуязвимых игроков со щитом спавна (ForceField).")
            addToggle(d, "CmbHitboxVis", "Контур хитбокса (Box)", { "Combat", "HitboxVisual" },
                "Рисует цветную рамку SelectionBox вокруг расширенных хитбоксов.")
            withDep(hb, "CmbHitboxVis", true, function(vd)
                addColorPicker(vd, "CmbHitboxCol", "Цвет контура хитбокса", { "Combat", "HitboxColor" })
            end)
        end)
    end

    do
        CUR_GROUP = "Уклонение: Наклон и Присед (AA)"
        local ev = Tabs.RagePvP:AddLeftGroupbox("Уклонение: Наклон и Присед (AA)")
        addToggle(ev, "CmbLeanOn", "Наклон тела (Lean / Tilt AA)", { "Combat", "LeanEnabled" },
            "Наклоняет верхнюю часть тела и голову (влево/вправо/вперёд), сбивая прицел вражеского аимбота и хедшоты.")
        ev:AddLabel("Клавиша наклона"):AddKeyPicker("KeyCmbLean", {
            Default = "None", Mode = "Toggle", NoUI = true, Text = "Lean AA",
        })
        regSearch("Клавиша наклона тела (KeyCmbLean)", "Вкл/выкл наклона персонажа Anti-Aim")
        withDep(ev, "CmbLeanOn", true, function(d)
            addDropdown(d, "CmbLeanMode", "Режим наклона", { "Combat", "LeanMode" },
                { "Зигзаг (Jitter)", "Волна (Sway)", "Влево (Left)", "Вправо (Right)", "Случайный (Random)" },
                "Зигзаг — быстрый переброс наклона влево/вправо; Волна — плавное качание; Случайный — непредсказуемый угол.")
            addSlider(d, "CmbLeanAngle", "Угол наклона (°)", { "Combat", "LeanAngle" }, 5, 85, 0,
                "На сколько градусов заваливать торс и голову в сторону.")
            addSlider(d, "CmbLeanFwd", "Наклон вперёд (°)", { "Combat", "LeanForward" }, -45, 70, 0,
                "Сгибает корпус вперёд (или назад при отрицательном значении), опуская голову ниже линии огня.")
            addSlider(d, "CmbLeanSpd", "Скорость наклона (Гц)", { "Combat", "LeanSpeed" }, 1, 30, 0,
                "Частота смены стороны для режимов Зигзаг и Волна.")
            addDropdown(d, "CmbLeanWhen", "Когда наклоняться", { "Combat", "LeanWhen" },
                { "Всегда (Always)", "При стрельбе / Аимботе", "Только с Anti-Aim" },
                "Можно включить постоянно или только во время перестрелки / захвата цели аимботом.")
        end)
        addToggle(ev, "CmbCrouchOn", "Присед / Fake Duck (Crouch AA)", { "Combat", "CrouchEnabled" },
            "Приседает или спамит приседом, резко меняя высоту хитбокса головы и усложняя попадание по вам.")
        ev:AddLabel("Клавиша приседа"):AddKeyPicker("KeyCmbCrouch", {
            Default = "None", Mode = "Toggle", NoUI = true, Text = "Crouch AA",
        })
        regSearch("Клавиша приседа / Fake Duck (KeyCmbCrouch)", "Вкл/выкл приседа и спама приседом")
        withDep(ev, "CmbCrouchOn", true, function(d)
            addDropdown(d, "CmbCrouchMode", "Режим приседа", { "Combat", "CrouchMode" },
                { "Спам приседом (Fake Duck)", "Постоянный (Hold)", "Пульс (Random)" },
                "Спам приседом (Fake Duck) — быстрые рывки вверх-вниз; Постоянный — держит присед; Пульс — рваная высота.")
            addSlider(d, "CmbCrouchDepth", "Глубина приседа (стады)", { "Combat", "CrouchDepth" }, 0.2, 2.4, 2,
                "Насколько низко опускать корпус и голову.")
            addSlider(d, "CmbCrouchSpd", "Скорость приседа (Гц)", { "Combat", "CrouchSpeed" }, 1, 30, 0,
                "Частота срабатывания спама приседом в секунду.")
            addDropdown(d, "CmbCrouchWhen", "Когда приседать", { "Combat", "CrouchWhen" },
                { "Всегда (Always)", "При стрельбе / Аимботе", "Только с Anti-Aim" },
                "Включать присед постоянно, в момент стрельбы/аима или только с активным Anti-Aim.")
            addToggle(d, "CmbCrouchNoShake", "Стабилизация камеры (1-е лицо)", { "Combat", "CrouchNoCamShake" },
                "Компенсирует высоту камеры от 1-го лица, чтобы экран не дёргался при спаме приседом.")
        end)
    end

    do
        CUR_GROUP = "Захват цели и PvP"
        local tl = Tabs.RagePvP:AddRightGroupbox("Захват цели и PvP")
        tl:AddLabel("Клавиша захвата цели"):AddKeyPicker("KeyCmbLock", {
            Default = "None", Mode = "Toggle", NoUI = true, Text = "Захват цели",
        })
        regSearch("Клавиша захвата цели PvP (KeyCmbLock)", "Фиксирует или сбрасывает цель под курсором")
        addToggle(tl, "CmbAutoClosest", "Авто-захват ближайшей", { "Combat", "AutoClosest" },
            "Автоматически выбирает и обновляет цель ближе всего к курсору в радиусе FOV.")
        tl:AddDropdown("CmbTargetPlayer", {
            Text = "Цель вручную",
            Values = { "Авто / По бинду" },
            Default = "Авто / По бинду",
            Tooltip = "Позволяет зафиксировать конкретного игрока на сервере для Strafe / LookAt / Melee.",
            Callback = function(v) Combat.setTargetByName(v) end,
        })
        regSearch("Цель вручную (CmbTargetPlayer)", "Выбор конкретного игрока для Strafe / LookAt / Glue")
        addDropdown(tl, "CmbPart", "Кость цели", { "Combat", "TargetPart" },
            { "Head", "UpperTorso", "HumanoidRootPart", "LowerTorso" },
            "Часть тела цели для LookAt, Glue, Melee Back-TP и трейсера.")
        addSlider(tl, "CmbFOV", "FOV захвата (px)", { "Combat", "FOV" }, 40, 600, 0,
            "Радиус вокруг прицела/курсора для захвата цели.")
        addSlider(tl, "CmbMaxDist", "Макс. дистанция", { "Combat", "MaxDistance" }, 50, 10000, 0,
            "Максимальная дальность захвата цели в стадах.")
        addToggle(tl, "CmbTeamChk", "Проверка команды (PvP)", { "Combat", "TeamCheck" },
            "Не захватывает игроков вашей команды.")
        addToggle(tl, "CmbTracer", "Трейсер к захваченной цели", { "Combat", "Tracer" },
            "Линия от курсора/прицела к текущей захваченной PvP-цели.")
        withDep(tl, "CmbTracer", true, function(td)
            addColorPicker(td, "CmbTracerCol", "Цвет трейсера PvP", { "Combat", "TracerColor" })
        end)
        addToggle(tl, "CmbLookAt", "Смотреть на цель (LookAt)", { "Combat", "LookAtTarget" },
            "Поворачивает персонажа и голову прямо на захваченную цель (универсально).")
        addToggle(tl, "CmbGlue", "Приклейка к цели (Glue)", { "Combat", "TargetGlue" },
            "Привязывает PhysicsRepRootPart к ближайшей/захваченной цели (полезно для ближнего боя).")
        withDep(tl, "CmbGlue", true, function(d)
            addSlider(d, "CmbGlueMaxD", "Макс. радиус Glue", { "Combat", "GlueMaxDist" }, 0, 2000, 0,
                "Максимальная дистанция привязки (0 = без лимита).")
        end)
        addToggle(tl, "CmbMeleeTP", "Ближний бой: TP за спину", { "Combat", "MeleeBackTP" },
            "Телепортируется за спину цели и активирует текущее оружие в руках (меч/нож/кулаки).")
        tl:AddLabel("Клавиша Melee Back-TP"):AddKeyPicker("KeyCmbMelee", {
            Default = "None", Mode = "Toggle", NoUI = true, Text = "Melee Back-TP",
        })
        regSearch("Клавиша Melee Back-TP (KeyCmbMelee)", "Вкл/выкл телепорта за спину для ближнего боя")
        withDep(tl, "CmbMeleeTP", true, function(d)
            addSlider(d, "CmbMeleeDist", "Дистанция за спиной", { "Combat", "MeleeDistance" }, 1, 15, 1,
                "Дистанция TP за спиной врага.")
            addSlider(d, "CmbMeleeMaxD", "Макс. радиус поиска", { "Combat", "MeleeMaxDist" }, 0, 2000, 0,
                "Максимальная дистанция поиска цели (0 = без лимита).")
        end)
        tl:AddButton({
            Text = "Мгновенный ресет (Force Reset)",
            Tooltip = "Моментально перезапускает персонажа без ожидания задержки меню.",
            Func = function() Combat.forceReset() end,
        })
        regSearch("Мгновенный ресет (Force Reset)", "Быстрый сброс персонажа в любой игре")
    end

    do
        CUR_GROUP = "Desync и Strafe (Anti-Aim)"
        local ds = Tabs.RagePvP:AddRightGroupbox("Desync и Strafe (Anti-Aim)")
        addToggle(ds, "CmbDesyncOn", "Включить Desync (Anti-Aim)", { "Combat", "DesyncEnabled" },
            "Сдвигает серверный хитбокс (CFrame Desync) при неподвижной камере, сбивая вражеские читы.")
        ds:AddLabel("Клавиша Desync"):AddKeyPicker("KeyCmbDesync", {
            Default = "None", Mode = "Toggle", NoUI = true, Text = "Desync AA",
        })
        regSearch("Клавиша Desync (KeyCmbDesync)", "Быстрое переключение Anti-Aim")
        withDep(ds, "CmbDesyncOn", true, function(d)
            addDropdown(d, "CmbDesyncMode", "Режим Desync", { "Combat", "DesyncMode" },
                { "Void", "Spam Void", "Safe Jitter", "Orbit Desync", "Sky Flick", "Chaos", "Epilepsy", "Underground", "Custom" },
                "Safe Jitter / Orbit / Sky Flick — сдвиги в ближней зоне без анти-войда; Void / Spam Void — увод в пустоту; Chaos/Epilepsy — хаос; Underground — под пол.")
            addSlider(d, "CmbDesyncRange", "Радиус Safe / Orbit / Sky", { "Combat", "DesyncRange" }, 4, 150, 0,
                "Амплитуда сдвига (в стадах) для режимов Safe Jitter, Orbit Desync и Sky Flick.")
            addDropdown(d, "CmbDesyncPitch", "Наклон Pitch (Anti-Aim)", { "Combat", "DesyncPitch" },
                { "Нет", "Вниз (Down)", "Вверх (Up)", "Случайный (Random)" },
                "Ломает угол головы серверного хитбокса (вниз / вверх / случайно), сбивая хедшоты врагов.")
            withDep(d, "CmbDesyncMode", "Spam Void", function(sd)
                addSlider(sd, "CmbVoidTime", "Время в Void (с)", { "Combat", "VoidTime" }, 0.05, 2.0, 2, "Длительность фазы в пустоте.")
                addSlider(sd, "CmbGroundTime", "Время на земле (с)", { "Combat", "GroundTime" }, 0.05, 2.0, 2, "Длительность возврата на место.")
            end)
            withDep(d, "CmbDesyncMode", "Custom", function(cd)
                addSlider(cd, "CmbCustX", "Смещение X", { "Combat", "CustomX" }, -25, 25, 1, "Сдвиг по оси X.")
                addSlider(cd, "CmbCustY", "Смещение Y", { "Combat", "CustomY" }, -25, 25, 1, "Сдвиг по оси Y.")
                addSlider(cd, "CmbCustZ", "Смещение Z", { "Combat", "CustomZ" }, -25, 25, 1, "Сдвиг по оси Z.")
            end)
            addToggle(d, "CmbDesyncToolChk", "Пауза с оружием в руках", { "Combat", "DesyncToolCheck" },
                "Временно отключает Desync, пока в руках предмет.")
            addToggle(d, "CmbDesyncRig", "Подсветка фейк-модели (Rig)", { "Combat", "DesyncRig" },
                "Показывает неоновую копию вашего серверного положения.")
            withDep(d, "CmbDesyncRig", true, function(rd)
                addColorPicker(rd, "CmbDesyncRigCol", "Цвет Rig", { "Combat", "DesyncRigColor" })
                addSlider(rd, "CmbDesyncRigTr", "Прозрачность Rig", { "Combat", "DesyncRigTrans" }, 0, 0.95, 2, "Прозрачность визуала Desync.")
            end)
        end)
        addToggle(ds, "CmbAutoVoidHit", "Авто-Void при уроне", { "Combat", "AutoVoidOnHit" },
            "Автоматически уводит хитбокс в Void на несколько секунд при получении урона.")
        withDep(ds, "CmbAutoVoidHit", true, function(d)
            addSlider(d, "CmbAutoVoidDur", "Длительность Void (с)", { "Combat", "AutoVoidDuration" }, 0.3, 6.0, 1,
                "Сколько секунд держать защиту после попадания по вам.")
        end)
        addToggle(ds, "CmbAutoVoidLowHP", "Авто-Void при низком HP", { "Combat", "AutoVoidLowHP" },
            "Автоматически включает защиту в Void, пока ваше здоровье ниже выбранного порога (%).")
        withDep(ds, "CmbAutoVoidLowHP", true, function(d)
            addSlider(d, "CmbAutoVoidHP", "Порог HP для Auto-Void (%)", { "Combat", "AutoVoidHPThresh" }, 5, 95, 0,
                "Процент здоровья, при котором срабатывает аварийный увод в Void.")
        end)
        addToggle(ds, "CmbStrafeOn", "Включить Target Strafe", { "Combat", "StrafeEnabled" },
            "Движение/орбита вокруг захваченной цели с обходом попаданий.")
        ds:AddLabel("Клавиша Strafe"):AddKeyPicker("KeyCmbStrafe", {
            Default = "None", Mode = "Toggle", NoUI = true, Text = "Target Strafe",
        })
        regSearch("Клавиша Target Strafe (KeyCmbStrafe)", "Вкл/выкл орбиты вокруг цели")
        withDep(ds, "CmbStrafeOn", true, function(d)
            addDropdown(d, "CmbStrafeMode", "Режим стрейфа", { "Combat", "StrafeMode" },
                { "Orbit", "Random", "Spiral", "ZigZag", "Void Shoot" },
                "Orbit — круг; Random — хаотичный шум; Spiral — меняющийся радиус; ZigZag — синусоида по фронту; Void Shoot — прыжок в пустоту при стрельбе.")
            addToggle(d, "CmbStrafeSpoof", "Спуф камеры (Spoof Strafe)", { "Combat", "StrafeSpoof" },
                "Ваша камера остаётся на месте, пока сервер видит ваш персонаж летающим вокруг цели.")
            addToggle(d, "CmbStrafeVis", "Визуал позиции стрейфа", { "Combat", "StrafeVis" },
                "Показывает призрак там, где находится серверный хитбокс.")
            withDep(d, "CmbStrafeVis", true, function(vd)
                addColorPicker(vd, "CmbStrafeVisCol", "Цвет стрейфа", { "Combat", "StrafeVisColor" })
            end)
            addSlider(d, "CmbStrafeSpd", "Скорость вращения", { "Combat", "StrafeSpeed" }, 1, 30, 1, "Скорость орбиты вокруг цели.")
            addSlider(d, "CmbStrafeDist", "Радиус орбиты", { "Combat", "StrafeDistance" }, 2, 30, 1, "Дистанция до цели в стадах.")
            addSlider(d, "CmbStrafeH", "Высота (Offset Y)", { "Combat", "StrafeHeight" }, -10, 20, 1, "Смещение по высоте относительно цели.")
        end)
        addToggle(ds, "CmbSpinOn", "SpinBot (Вращение AA)", { "Combat", "SpinEnabled" },
            "Быстро вращает модель персонажа вокруг своей оси для сбивания предикта и хедшотов врагов.")
        withDep(ds, "CmbSpinOn", true, function(d)
            addSlider(d, "CmbSpinSpd", "Скорость SpinBot", { "Combat", "SpinSpeed" }, 1, 80, 0,
                "Скорость вращения модели (рад/сек).")
        end)
        addToggle(ds, "CmbJitterYaw", "Jitter Yaw (Дёргание AA)", { "Combat", "JitterYaw" },
            "Быстро переключает угол разворота персонажа влево-вправо относительно камеры.")
        withDep(ds, "CmbJitterYaw", true, function(d)
            addSlider(d, "CmbJitterRange", "Амплитуда Jitter (°)", { "Combat", "JitterRange" }, 5, 180, 0,
                "Угол разброса разворота в градусах (90-180° для HvH).")
        end)
    end

    local initList = { "Авто / По бинду" }
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then tinsert(initList, plr.Name) end
    end
    if Options.CmbTargetPlayer and Options.CmbTargetPlayer.SetValues then
        pcall(function() Options.CmbTargetPlayer:SetValues(initList) end)
    end
end

