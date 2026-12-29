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
        addToggle(sa, "AimSilentPredict", "Предикт для Silent Aim", { "Aimbot", "SilentPredict" },
            "Выключено по умолчанию: хитскан-лучи Silent Aim бьют ровно в хитбокс без смещения. Включайте только для игр с баллистикой/снарядами (использует настройки из «Предикт и Баллистика»).")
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
                "Рисует цветную рамку SelectionBox вокруг расширенных хитбосов.")
            withDep(hb, "CmbHitboxVis", true, function(vd)
                addColorPicker(vd, "CmbHitboxCol", "Цвет контура хитбокса", { "Combat", "HitboxColor" })
            end)
        end)
    end

    do
        CUR_GROUP = "Desync (HvH)"
        local ds = Tabs.RagePvP:AddRightGroupbox("Desync (HvH)")
        addToggle(ds, "CmbDesyncOn", "Включить Desync", { "Combat", "DesyncEnabled" },
            "Сдвигает серверный хитбокс (CFrame Desync) при неподвижной камере с безопасным откатом и защитой от предикта.")
        ds:AddLabel("Клавиша Desync"):AddKeyPicker("KeyCmbDesync", {
            Default = "None", Mode = "Toggle", NoUI = true, Text = "Desync AA",
        })
        regSearch("Клавиша Desync (KeyCmbDesync)", "Быстрое переключение Desync")
        withDep(ds, "CmbDesyncOn", true, function(d)
            addDropdown(d, "CmbDesyncMode", "Режим Desync", { "Combat", "DesyncMode" },
                { "Safe Jitter", "Orbit Desync", "Sky Flick", "Spam Void", "Void", "Underground", "Custom" },
                "Safe Jitter / Orbit / Sky Flick — безопасные сдвиги в ближней зоне; Spam Void / Void — увод в пустоту; Underground — под пол.")
            addSlider(d, "CmbDesyncRange", "Радиус Safe / Orbit / Sky", { "Combat", "DesyncRange" }, 4, 150, 0,
                "Амплитуда сдвига (в стадах) для режимов Safe Jitter, Orbit Desync и Sky Flick.")
            withDep(d, "CmbDesyncMode", "Spam Void", function(sd)
                addSlider(sd, "CmbVoidTime", "Время в Void (с)", { "Combat", "VoidTime" }, 0.05, 2.0, 2, "Базовая длительность фазы в пустоте.")
                addSlider(sd, "CmbGroundTime", "Время на земле (с)", { "Combat", "GroundTime" }, 0.05, 2.0, 2, "Базовая длительность возврата на место.")
            end)
            withDep(d, "CmbDesyncMode", "Custom", function(cd)
                addSlider(cd, "CmbCustX", "Смещение X", { "Combat", "CustomX" }, -25, 25, 1, "Сдвиг по оси X.")
                addSlider(cd, "CmbCustY", "Смещение Y", { "Combat", "CustomY" }, -25, 25, 1, "Сдвиг по оси Y.")
                addSlider(cd, "CmbCustZ", "Смещение Z", { "Combat", "CustomZ" }, -25, 25, 1, "Сдвиг по оси Z.")
            end)
            addToggle(d, "CmbDesyncAntiPred", "Анти-предикт (джиттер фаз)", { "Combat", "DesyncAntiPredict" },
                "Добавляет случайную вариацию углов, высоты и интервалов VoidTime/GroundTime, чтобы противник не ловил тайминги.")
            addToggle(d, "CmbDesyncPauseShoot", "Авто-пауза при выстреле", { "Combat", "DesyncPauseOnShoot" },
                "На долю секунды приостанавливает Desync во время выстрела (ЛКМ / аим), чтобы ваши пули точно регистрировались на сервере.")
            addToggle(d, "CmbDesyncToolChk", "Пауза с оружием в руках", { "Combat", "DesyncToolCheck" },
                "Временно отключает Desync, пока в руках предмет.")
            addToggle(d, "CmbDesyncRig", "Призрак серверной позиции", { "Combat", "DesyncRig" },
                "Показывает лёгкую переиспользуемую копию вашего серверного положения без лагов.")
            withDep(d, "CmbDesyncRig", true, function(rd)
                addColorPicker(rd, "CmbDesyncRigCol", "Цвет Rig", { "Combat", "DesyncRigColor" })
                addSlider(rd, "CmbDesyncRigTr", "Прозрачность Rig", { "Combat", "DesyncRigTrans" }, 0, 0.95, 2, "Прозрачность визуала Desync.")
            end)
        end)
    end

    do
        CUR_GROUP = "Визуальный Anti-Aim"
        local vaa = Tabs.RagePvP:AddRightGroupbox("Визуальный Anti-Aim")
        addToggle(vaa, "CmbSpinOn", "SpinBot (визуальная крутилка)", { "Combat", "SpinEnabled" },
            "Визуально вращает модель персонажа вокруг своей оси, не мешая камере и Desync.")
        withDep(vaa, "CmbSpinOn", true, function(d)
            addSlider(d, "CmbSpinSpd", "Скорость SpinBot", { "Combat", "SpinSpeed" }, 1, 80, 0,
                "Скорость вращения модели (рад/сек).")
        end)
        addDropdown(vaa, "CmbDesyncPitch", "Наклон взгляда (визуал)", { "Combat", "DesyncPitch" },
            { "Нет", "Вниз (Down)", "Вверх (Up)" },
            "Чисто визуальный наклон головы/корпуса вниз или вверх, без конфликта с камерой и Desync.")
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
            Tooltip = "Позволяет зафиксировать конкретного игрока на сервере для LookAt / Glue / Melee.",
            Callback = function(v) Combat.setTargetByName(v) end,
        })
        regSearch("Цель вручную (CmbTargetPlayer)", "Выбор конкретного игрока для LookAt / Glue / Melee")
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

    local initList = { "Авто / По бинду" }
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LP then tinsert(initList, plr.Name) end
    end
    if Options.CmbTargetPlayer and Options.CmbTargetPlayer.SetValues then
        pcall(function() Options.CmbTargetPlayer:SetValues(initList) end)
    end
end
