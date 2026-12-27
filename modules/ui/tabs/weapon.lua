do
    CUR_TAB, CUR_GROUP = "Оружие и HvH", "Отдача и Разброс"
    local wr = Tabs.Weapon:AddLeftGroupbox("Отдача и Разброс")
    addToggle(wr, "WepNoRecoil", "Убрать отдачу (No Recoil)", { "Weapon", "NoRecoil" },
        "Убирает или ослабляет отдачу оружия: патчит конфиги/таблицы оружия и гасит подброс/тряску камеры во время стрельбы.",
        function(v)
            if not v then Aimbot.resetWeaponMods() end
        end)
    withDep(wr, "WepNoRecoil", true, function(d)
        addSlider(d, "WepRecoilPct", "Снижение отдачи (%)", { "Weapon", "RecoilReducePct" }, 10, 100, 0,
            "100% — полное выключение отдачи; меньшее значение даёт легитное смягчение.")
        addToggle(d, "WepRecoilCam", "Анти-отдача камеры (Camera Lock)", { "Weapon", "NoRecoilCam" },
            "Удерживает прицел и гасит вертикальный подброс и тряску камеры при зажиме ЛКМ (работает даже без таблиц отдачи).")
        addToggle(d, "WepRecoilDeep", "Патчить конфиги отдачи оружия", { "Weapon", "NoRecoilTables" },
            "Обнуляет параметры отдачи (Recoil, Kick, Punch, Shake) в Tool, ViewModel, ReplicatedStorage и памяти игры.")
    end)
    addToggle(wr, "WepNoSpread", "Убрать разброс (No Spread)", { "Weapon", "NoSpread" },
        "Сводит разброс пуль и блум прицела к минимуму (работает в том числе при обычной стрельбе без Silent Aim).",
        function(v)
            if not v then Aimbot.resetWeaponMods() end
        end)
    withDep(wr, "WepNoSpread", true, function(d)
        addSlider(d, "WepSpreadPct", "Снижение разброса (%)", { "Weapon", "SpreadReducePct" }, 10, 100, 0,
            "100% — пули летят точно в точку; меньше 100% — сужает круг разброса.")
        addToggle(d, "WepSpreadRays", "Выравнивать разброс лучей (Hook)", { "Weapon", "NoSpreadRays" },
            "При стрельбе выравнивает лучи Raycast/FindPartOnRay в центр прицела, даже если разброс зашит в коде или заморожен.")
        addToggle(d, "WepSpreadDeep", "Глубокий поиск разброса (GC / RS)", { "Weapon", "NoSpreadDeep" },
            "Ищет скрытые параметры Spread / Bloom / Inaccuracy / Cone / Dispersion в ReplicatedStorage, ViewModel и getgc.")
    end)

    CUR_GROUP = "Авто-огонь (Auto Fire)"
    local waf = Tabs.Weapon:AddLeftGroupbox("Авто-огонь (Auto Fire)")
    addToggle(waf, "AimAutoFire", "Авто-выстрел (Аимбот)", { "Aimbot", "AutoFire" },
        "Автоматически активирует экипированное оружие, когда обычный Аимбот навёлся на цель.")
    withDep(waf, "AimAutoFire", true, function(d)
        addSlider(d, "AimFireRate", "Интервал огня Аимбота (сек)", { "Aimbot", "FireRate" }, 0.01, 1.00, 2,
            "Задержка между авто-выстрелами обычного аимбота в секундах.")
    end)
    addToggle(waf, "AimSilentAutoFire", "Авто-выстрел (Silent Aim)", { "Aimbot", "SilentAutoFire" },
        "Автоматически стреляет, когда цель находится внутри круга Silent FOV.")
    withDep(waf, "AimSilentAutoFire", true, function(d)
        addSlider(d, "AimSilentFireRate", "Интервал огня Silent (сек)", { "Aimbot", "SilentFireRate" }, 0.01, 1.00, 2,
            "Задержка между авто-выстрелами Silent Aim в секундах.")
    end)

    CUR_GROUP = "Баллистика (Дальность и Пули)"
    local wbl = Tabs.Weapon:AddLeftGroupbox("Баллистика (Дальность и Пули)")
    addToggle(wbl, "WepRangeBoost", "Увеличить дальность (Range Boost)", { "Weapon", "RangeBoost" },
        "Умножает параметры Range / Distance / MaxDistance в конфигах оружия и ViewModel.",
        function(v)
            if not v then Aimbot.resetWeaponMods() end
        end)
    withDep(wbl, "WepRangeBoost", true, function(d)
        addSlider(d, "WepRangeMult", "Множитель дальности (x)", { "Weapon", "RangeMult" }, 1.5, 10.0, 1,
            "Во сколько раз увеличить дальность стрельбы/поражения.")
    end)
    addToggle(wbl, "WepBulletSpeedBoost", "Ускорить пули (Projectile Speed)", { "Weapon", "BulletSpeedBoost" },
        "Увеличивает скорость полёта снарядов (BulletSpeed / Velocity / MuzzleVelocity) в оружии.",
        function(v)
            if not v then Aimbot.resetWeaponMods() end
        end)
    withDep(wbl, "WepBulletSpeedBoost", true, function(d)
        addSlider(d, "WepBulletSpeedMult", "Множитель скорости пуль (x)", { "Weapon", "BulletSpeedMult" }, 1.2, 8.0, 1,
            "Во сколько раз ускорить физические пули и ракеты.")
    end)
    addToggle(wbl, "WepNoBulletDrop", "Убрать падение пули (No Drop)", { "Weapon", "NoBulletDrop" },
        "Обнуляет параметры BulletDrop / ProjectileGravity в таблицах и конфигах оружия.",
        function(v)
            if not v then Aimbot.resetWeaponMods() end
        end)

    CUR_GROUP = "Rapid Fire (Темп стрельбы)"
    local wrp = Tabs.Weapon:AddRightGroupbox("Rapid Fire (Темп стрельбы)")
    addToggle(wrp, "AimSilentRapid", "Rapid Fire (Улучшенный Рапид)", { "Aimbot", "SilentRapidFire" },
        "Ускоряет скорострельность и переводит полуавтомат в автоматический режим (работает независимо от Аимбота и Silent Aim).",
        function(v)
            if not v then Aimbot.resetWeaponMods() end
        end)
    withDep(wrp, "AimSilentRapid", true, function(d)
        addSlider(d, "AimSilentRapidMult", "Множитель Rapid Fire", { "Aimbot", "SilentRapidMult" }, 1.5, 15.0, 1,
            "Во сколько раз ускорить темп стрельбы/ударов оружия и авто-выстрела (откатывается при выключении).")
        addSlider(d, "AimSilentBurst", "Мульти-выстрел (Burst)", { "Aimbot", "SilentBurstCount" }, 1, 8, 0,
            "Сколько раз срабатывает выстрел за один цикл (для полуавтомата и быстрого урона).")
        addToggle(d, "AimSilentRapidHold", "Авто-клик при зажатии (Semi / VM)", { "Aimbot", "SilentRapidAutoClick" },
            "При зажатии ЛКМ повторяет активацию Tool, Mouse.Button1Down, UIS.InputBegan и VirtualUser/VirtualInput для полуавтоматов и ViewModel.")
        addToggle(d, "AimSilentRapidDeep", "Глубокий поиск конфигов (GC / RS)", { "Aimbot", "SilentRapidDeepScan" },
            "Ищет таблицы статов оружия (включая замороженные и метатаблицы) в Tool, ViewModel, ReplicatedStorage, Backpack, PlayerScripts и getgc.")
        addToggle(d, "AimSilentRapidAnim", "Ускорять анимации оружия", { "Aimbot", "SilentRapidAnim" },
            "Ускоряет анимации выстрела/удара, чтобы обойти задержки на анимациях.")
        addToggle(d, "AimSilentRapidWait", "Сброс кулдауна (Debounce Bypass)", { "Aimbot", "SilentRapidWaitBypass" },
            "Безопасно сбрасывает Tool.Enabled, Debounce, CanFire и таймеры выстрела в оружии при зажатии ЛКМ (без крашей).")
    end)

    CUR_GROUP = "Боеприпасы и Перезарядка"
    local wia = Tabs.Weapon:AddRightGroupbox("Боеприпасы и Перезарядка")
    addToggle(wia, "WepInfAmmo", "Бесконечные патроны (Inf Ammo)", { "Weapon", "InfAmmo" },
        "Универсальные бесконечные патроны: восполняет текущий магазин и резерв в Tool, ViewModel, Character, Backpack, скриптах/модулях и памяти игры с учётом MaxAmmo.",
        function(v)
            if not v then Aimbot.resetWeaponMods() end
        end)
    withDep(wia, "WepInfAmmo", true, function(d)
        addToggle(d, "WepInfAmmoNoReload", "Без перезарядки (No Reload)", { "Weapon", "InfAmmoNoReload" },
            "Сбрасывает флаги перезарядки/пустого магазина (Reloading, Empty) и обнуляет ReloadTime.")
        addToggle(d, "WepInfAmmoDeep", "Глубокий поиск патронов (GC / RS)", { "Weapon", "InfAmmoDeep" },
            "Ищет скрытые переменные и таблицы патронов в скриптах и модулях (getsenv / getupvalues), ViewModel, ReplicatedStorage и памяти (getgc).")
    end)
    addToggle(wia, "WepFastReload", "Быстрая перезарядка (Fast Reload)", { "Weapon", "FastReload" },
        "Ускоряет время и анимацию перезарядки (работает независимо от Inf Ammo).",
        function(v)
            if not v then Aimbot.resetWeaponMods() end
        end)
    withDep(wia, "WepFastReload", true, function(d)
        addSlider(d, "WepReloadMult", "Ускорение перезарядки (x)", { "Weapon", "ReloadMult" }, 1.5, 12.0, 1,
            "Во сколько раз ускорить ReloadTime и анимацию перезарядки.")
    end)
    addToggle(wia, "WepInstantReload", "Мгновенная перезарядка (Instant)", { "Weapon", "InstantReload" },
        "Обнуляет ReloadTime и моментально сбрасывает состояние перезарядки.",
        function(v)
            if not v then Aimbot.resetWeaponMods() end
        end)
    addToggle(wia, "WepNoEquipDelay", "Мгновенное доставание / Прицел", { "Weapon", "NoEquipDelay" },
        "Убирает задержку доставания оружия (Equip/Deploy) и ускоряет вход в прицел (ADS/Scope).",
        function(v)
            if not v then Aimbot.resetWeaponMods() end
        end)

    CUR_GROUP = "HvH Механики (Auto-Peek и Fake Lag)"
    local whvh = Tabs.Weapon:AddRightGroupbox("HvH Механики (Auto-Peek и Fake Lag)")
    addToggle(whvh, "CmbAutoPeek", "Auto-Peek (Пик за стену)", { "Combat", "AutoPeek" },
        "Подходишь к стене — после выстрела телепортирует за стену для убийства и автоматически возвращает обратно за укрытие.")
    whvh:AddLabel("Клавиша Auto-Peek"):AddKeyPicker("KeyCmbAutoPeek", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Auto-Peek",
    })
    regSearch("Клавиша Auto-Peek (KeyCmbAutoPeek)", "Вкл/выкл автоматического пика за стену после выстрела")
    withDep(whvh, "CmbAutoPeek", true, function(d)
        addSlider(d, "CmbAutoPeekDelay", "Время за стеной (сек)", { "Combat", "AutoPeekDelay" }, 0.05, 1.50, 2,
            "Сколько секунд персонаж остаётся за стеной перед возвратом на исходную точку.")
        addSlider(d, "CmbAutoPeekDist", "Дистанция пика (стады)", { "Combat", "AutoPeekDist" }, 4, 30, 0,
            "Шаг при пике из-за угла; если впереди стена, точка выхода вычисляется сразу за ней.")
        addToggle(d, "CmbAutoPeekKillRet", "Возврат сразу после убийства", { "Combat", "AutoPeekReturnOnKill" },
            "Мгновенно возвращает назад за укрытие, как только цель умерла во время пика.")
        addToggle(d, "CmbAutoPeekVis", "Показывать точку пика / возврата", { "Combat", "AutoPeekVis" },
            "Рисует кольцо в точке выхода за стену (и зелёный круг возврата во время активного пика).")
        withDep(d, "CmbAutoPeekVis", true, function(vd)
            addColorPicker(vd, "CmbAutoPeekCol", "Цвет кольца Auto-Peek", { "Combat", "AutoPeekColor" })
        end)
        d:AddButton({
            Text = "Вернуть / Сбросить Auto-Peek",
            Tooltip = "Немедленно возвращает персонажа (если он за стеной) и сбрасывает цикл пика.",
            Func = function()
                Combat.resetAutoPeek()
                Library:Notify({ Title = "Оружие и HvH", Description = "Цикл Auto-Peek сброшен", Time = 1.8 })
            end,
        })
    end)
    addToggle(whvh, "CmbFakeLag", "Fake Lag (Удержание пакета позиции)", { "Combat", "FakeLag" },
        "Имитирует сетевые лаги на сервере: ваша камера двигается плавно, а серверный хитбокс обновляется рывками.")
    whvh:AddLabel("Клавиша Fake Lag"):AddKeyPicker("KeyCmbFakeLag", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Fake Lag",
    })
    regSearch("Клавиша Fake Lag (KeyCmbFakeLag)", "Быстрое переключение Fake Lag")
    withDep(whvh, "CmbFakeLag", true, function(d)
        addSlider(d, "CmbFakeLagMs", "Задержка пакета (мс)", { "Combat", "FakeLagMs" }, 40, 500, 0,
            "Интервал заморозки серверной позиции в миллисекундах (120-250 мс оптимально для HvH).")
        addToggle(d, "CmbFakeLagMove", "Только при движении", { "Combat", "FakeLagOnlyMoving" },
            "Применяет лаг-импульсы только пока персонаж бежит или прыгает.")
        addToggle(d, "CmbFakeLagVis", "Призрак серверной позиции", { "Combat", "FakeLagVis" },
            "Показывает неоновый силуэт там, где вас в последний раз видел сервер.")
        withDep(d, "CmbFakeLagVis", true, function(vd)
            addColorPicker(vd, "CmbFakeLagCol", "Цвет призрака Fake Lag", { "Combat", "FakeLagColor" })
        end)
    end)

    CUR_GROUP = "Управление оружием"
    local wu = Tabs.Weapon:AddRightGroupbox("Управление оружием")
    wu:AddLabel("Модификации работают с Tool, ViewModel в Camera/Workspace, моделями на персонаже, скриптами/модулями (ACS/Carbon/FE и др.), Spring-пружинами и замороженными таблицами; автоматически пересканируют при смене оружия и откатывают значения при выключении.", true)
    wu:AddButton({
        Text = "Пересканировать и сбросить оружие",
        Tooltip = "Откатывает текущие патчи оружия к оригиналу и заново сканирует активный ствол в следующем кадре.",
        Func = function()
            Aimbot.resetWeaponMods()
            Library:Notify({ Title = "Оружие и HvH", Description = "Кэш оружия сброшен — повторное сканирование выполнено", Time = 2.5 })
        end,
    })
end

