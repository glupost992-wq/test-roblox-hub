do
    CUR_TAB, CUR_GROUP = "Westbound", "Темп стрельбы и Авто-огонь"
    local wbl = Tabs.Westbound:AddLeftGroupbox("Темп стрельбы и Авто-огонь")
    local wbStatusLbl = wbl:AddLabel("Статус: проверка Westbound...", true)

    addToggle(wbl, "WbRapidFire", "Rapid Fire (Скорострельность)", { "Westbound", "RapidFire" },
        "Уменьшает prepTime в GunStats — ускоряет выстрелы для винтовок, дробовиков, револьверов и снайперок Westbound.",
        function(v)
            if not v then Westbound.reset() end
        end)
    withDep(wbl, "WbRapidFire", true, function(d)
        addSlider(d, "WbFireMult", "Множитель скорострельности (x)", { "Westbound", "FireMult" }, 1.2, 10.0, 1,
            "Во сколько раз сократить задержку prepTime между выстрелами.")
        addToggle(d, "WbBypassFanCap", "Снять лимит FanFire (0.16s)", { "Westbound", "BypassFanCap" },
            "Отключает принудительный порог 0.16-0.20 сек у револьверов и позволяет зажимать из них даже в прицеле.")
        addToggle(d, "WbNoShotCooldown", "Сброс кулдауна (No Debounce)", { "Westbound", "NoShotCooldown" },
            "Моментально сбрасывает shotDebounce у текущего оружия, позволяя стрелять с максимальной частотой кликов.")
    end)
    addToggle(wbl, "WbFullAuto", "Авто-огонь для всех стволов (Full Auto)", { "Westbound", "FullAuto" },
        "Включает AutoFire на любых винтовках, дробовиках и револьверах — достаточно зажать ЛКМ.",
        function(v)
            if not v then Westbound.reset() end
        end)

    CUR_GROUP = "Боеприпасы и Перезарядка"
    local wba = Tabs.Westbound:AddLeftGroupbox("Боеприпасы и Перезарядка")
    addToggle(wba, "WbInfClip", "Бесконечный магазин (Без перезарядки)", { "Westbound", "InfClip" },
        "Мгновенно дозаряжает магазин через серверный ивент (без анимации перезарядки и без поломки регистрации урона).",
        function(v)
            if not v then Westbound.reset() end
        end)
    addToggle(wba, "WbFastReload", "Быстрая перезарядка (ReloadSpeed)", { "Westbound", "FastReload" },
        "Уменьшает задержку ReloadSpeed и ускоряет анимацию перезарядки (работает для полной и поштучной перезарядки).",
        function(v)
            if not v then Westbound.reset() end
        end)
    withDep(wba, "WbFastReload", true, function(d)
        addSlider(d, "WbReloadMult", "Ускорение перезарядки (x)", { "Westbound", "ReloadMult" }, 1.2, 12.0, 1,
            "Во сколько раз ускорить ReloadSpeed и ReloadAnimationSpeed.")
    end)
    addToggle(wba, "WbInstantReload", "Мгновенная перезарядка (0 сек)", { "Westbound", "InstantReload" },
        "Обнуляет ReloadSpeed и разгоняет анимацию перезарядки — полезно для Sharps / Gold Buffalo Rifle и дробовиков с полной синхронизацией патронов.",
        function(v)
            if not v then Westbound.reset() end
        end)

    CUR_GROUP = "Динамит (BIG Dynamite)"
    local wbd = Tabs.Westbound:AddLeftGroupbox("Динамит (BIG Dynamite)")
    addToggle(wbd, "WbDynMagnet", "Липучий магнит динамита (Sticky Bomb)", { "Westbound", "DynMagnet" },
        "Намертво приклеивает брошенный тобой DynamitePart к груди/телу выбранной цели — игрока или животного (удерживает на цели на каждом кадре вплоть до взрыва).",
        function(v)
            if not v then Westbound.reset() end
        end)
    withDep(wbd, "WbDynMagnet", true, function(d)
        addDropdown(d, "WbDynTargetMode", "Приоритет цели динамита", { "Westbound", "DynTargetMode" },
            { "Прицел (FOV)", "Ближайший (3D)", "Цель Aimbot/PvP" },
            "Кого преследует брошенный динамит: ближайшего к прицелу, ближайшего по дистанции или захваченную цель Аимбота/PvP.")
        addSlider(d, "WbDynMaxDist", "Дальность наведения (стады)", { "Westbound", "DynMaxDist" }, 50, 1500, 0,
            "Максимальная дистанция захвата цели для наведения динамита.")
        addToggle(d, "WbDynTeamCheck", "Не наводить на своих / Whitelist", { "Westbound", "DynTeamCheck" },
            "Игнорирует союзников по команде и игроков из списка друзей Whitelist.")
        addToggle(d, "WbDynTargetAnimals", "Липнуть к животным и NPC", { "Westbound", "DynTargetAnimals" },
            "Также приклеивает динамит к диким животным (медведи, бизоны, волки, олени и др.) и вражеским NPC.")
    end)
    addToggle(wbd, "WbDynCursorThrow", "Дальний бросок в прицел (Без лимита 45м)", { "Westbound", "DynCursorThrow" },
        "Отправляет брошенный динамит точно в точку под прицелом (до 1200 стадов), убирая стандартное ограничение в 45 стадов.")
    addToggle(wbd, "WbDynInfinite", "Бесконечный динамит (Inf Dynamite)", { "Westbound", "DynInfinite" },
        "Удерживает запас BIG Dynamite >= 99 на клиенте и снимает блокировку броска при 0 (работает, если сервер не проверяет реальный остаток при спавне).",
        function(v)
            if not v then Westbound.reset() end
        end)
    addToggle(wbd, "WbDynFastThrow", "Быстрый поджиг и бросок в руках", { "Westbound", "DynFastThrow" },
        "Ускоряет анимации доставания, поджигания и броска BIG Dynamite в 5 раз.")
    addToggle(wbd, "WbDynESP", "Подсветка динамита (Свой / Чужой)", { "Westbound", "DynESP" },
        "Подсвечивает сквозь стены все летящие шашки в мире: зелёным — твой динамит, красным — чужой.")
    wbd:AddLabel("Быстрый бросок динамита"):AddKeyPicker("KeyWbDynThrow", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Быстрый бросок динамита",
    })
    regSearch("Быстрый бросок динамита (KeyWbDynThrow)", "Мгновенно достаёт, поджигает и бросает динамит на врага или в прицел по кнопке")
    addSlider(wbd, "WbDynBurstCount", "Залп за нажатие (шашек)", { "Westbound", "DynBurstCount" }, 1, 5, 0,
        "Сколько шашек BIG Dynamite отправить за одно нажатие быстрого броска (при наличии в инвентаре).")
    addToggle(wbd, "WbDynRestoreWeapon", "Возвращать оружие после броска", { "Westbound", "DynRestoreWeapon" },
        "После быстрого броска автоматически возвращает предыдущий ствол обратно в руки.")
    wbd:AddButton({
        Text = "Кинуть динамит сейчас (Quick Bomb)",
        Tooltip = "Мгновенно поджигает и запускает BIG Dynamite на цель магнита или в точку прицела.",
        Func = function()
            Westbound.throwDynamiteQuick()
        end,
    })

    CUR_GROUP = "Сундуки (Treasure Chests)"
    local wbc = Tabs.Westbound:AddLeftGroupbox("Сундуки (Treasure Chests)")
    addToggle(wbc, "WbChestESP", "ESP только закрытых сундуков", { "Westbound", "ChestESP" },
        "Подсвечивает сквозь стены и показывает дистанцию только до НЕОТКРЫТЫХ сундуков в ChestFolder (исчезает сразу после лута).",
        function(v)
            if not v and Westbound.resetChests then Westbound.resetChests() end
        end)
    withDep(wbc, "WbChestESP", true, function(d)
        addColorPicker(d, "WbChestESPCol", "Цвет закрытых сундуков", { "Westbound", "ChestESPColor" })
    end)
    addToggle(wbc, "WbChestInstantLoot", "Мгновенный лут рядом (Без удержания)", { "Westbound", "ChestInstantLoot" },
        "Автоматически открывает любой закрытый сундук через RobEvent, как только ты подходишь к нему (в радиусе 11 стадов).")
    addToggle(wbc, "WbChestAutoFarm", "Авто-фарм закрытых сундуков (ТП)", { "Westbound", "ChestAutoFarm" },
        "По очереди телепортирует к каждому закрытому сундуку в ChestFolder и собирает их без удержания 1 секунды.",
        function(v)
            if not v and Westbound.resetChests then Westbound.resetChests() end
        end)
    withDep(wbc, "WbChestAutoFarm", true, function(d)
        addSlider(d, "WbChestFarmDelay", "Пауза между сундуками (сек)", { "Westbound", "ChestFarmDelay" }, 0.2, 2.5, 2,
            "Задержка перед переходом к следующему сундуку.")
        addToggle(d, "WbChestReturnBack", "Возвращаться обратно после сбора", { "Westbound", "ChestReturnBack" },
            "После того как все закрытые сундуки собраны, возвращает персонажа на исходную позицию.")
    end)
    wbc:AddLabel("Собрать ближайший сундук"):AddKeyPicker("KeyWbChestLoot", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Собрать ближайший сундук",
    })
    regSearch("Собрать ближайший сундук (KeyWbChestLoot)", "Мгновенно телепортирует к ближайшему закрытому сундуку и открывает его")
    wbc:AddButton({
        Text = "ТП и открыть ближайший сундук",
        Tooltip = "Телепортирует к ближайшему неоткрытому сундуку (Opened = false) и открывает его через RobEvent.",
        Func = function()
            if Westbound.lootNearestChest then Westbound.lootNearestChest() end
        end,
    })

    CUR_GROUP = "Точность и Отдача"
    local wbr = Tabs.Westbound:AddRightGroupbox("Точность и Отдача")
    addToggle(wbr, "WbNoRecoil", "Убрать отдачу камеры (No Recoil)", { "Westbound", "NoRecoil" },
        "Повышает camShakeResist и отключает shakeCam на активном оружии Westbound (убирает как вертикальный подброс, так и горизонтальную тряску).",
        function(v)
            if not v then Westbound.reset() end
        end)
    withDep(wbr, "WbNoRecoil", true, function(d)
        addSlider(d, "WbRecoilPct", "Снижение отдачи (%)", { "Westbound", "RecoilPct" }, 10, 100, 0,
            "100% — полное отключение shakeCam; меньше 100% — смягчение через camShakeResist.")
    end)
    addToggle(wbr, "WbNoSpread", "Убрать разброс пуль (No Spread)", { "Westbound", "NoSpread" },
        "Снижает или полностью обнуляет HipFireAccuracy, ZoomAccuracy и Spread — пули летят точно в перекрестие даже от бедра и на автомате.",
        function(v)
            if not v then Westbound.reset() end
        end)
    withDep(wbr, "WbNoSpread", true, function(d)
        addSlider(d, "WbSpreadPct", "Снижение разброса (%)", { "Westbound", "SpreadPct" }, 10, 100, 0,
            "100% — абсолютная точность 0; меньше 100% — пропорциональное сужение разброса.")
    end)

    CUR_GROUP = "Оптика и Удобство (Westbound)"
    local wbh = Tabs.Westbound:AddRightGroupbox("Оптика и Удобство (Westbound)")
    addToggle(wbh, "WbNoEquipDelay", "Мгновенное доставание (No Equip Delay)", { "Westbound", "NoEquipDelay" },
        "Обнуляет EquipDelay и equipTime при переключении оружия в руках.",
        function(v)
            if not v then Westbound.reset() end
        end)
    addToggle(wbh, "WbNoForceZoom", "Убрать принудительный зум (ForceZoom)", { "Westbound", "NoForceZoom" },
        "Отключает ForceZoom (например, на Henry Rifle), чтобы камера не дёргалась в прицел перед выстрелом.",
        function(v)
            if not v then Westbound.reset() end
        end)
    addToggle(wbh, "WbNoScopeOverlay", "Убрать чёрную рамку прицела (Scope)", { "Westbound", "NoScopeOverlay" },
        "Скрывает затемнённый оверлей ScopeGui у снайперских винтовок (Sharps Rifle, Gold Buffalo Rifle) во время прицеливания.",
        function(v)
            if not v then Westbound.reset() end
        end)

    CUR_GROUP = "Визуалы Westbound (ChangeProperty)"
    local wbv = Tabs.Westbound:AddRightGroupbox("Визуалы Westbound (ChangeProperty)")
    addToggle(wbv, "WbServerInvisible", "Невидимость персонажа (Server)", { "Westbound", "ServerInvisible" },
        "Скрывает все части тела, аксессуары и кобуру на сервере через ивент ChangeProperty (другие игроки не видят твоего персонажа).",
        function(v)
            if not v and Westbound.resetVisuals then Westbound.resetVisuals() end
        end)
    addToggle(wbv, "WbServerInvisGhost", "Призрачный вид для себя (Ghost)", { "Westbound", "ServerInvisGhost" },
        "Пока включена серверная невидимость себя или ствола, оставляет модели полупрозрачными только на твоём экране.")
    addToggle(wbv, "WbServerInvisGun", "Невидимое оружие (Server)", { "Westbound", "ServerInvisGun" },
        "Отправляет Transparency = 1 для оружия в руках и на теле через ChangeProperty, скрывая ствол от других игроков.",
        function(v)
            if not v and Westbound.resetVisuals then Westbound.resetVisuals() end
        end)
    addToggle(wbv, "WbGunVisual", "Скин / Материал оружия", { "Westbound", "GunVisual" },
        "Красит экипированное оружие и меняет его материал (Neon, ForceField и др.), пытаясь синхронизировать свойства через ChangeProperty.",
        function(v)
            if not v and Westbound.resetVisuals then Westbound.resetVisuals() end
        end)
    withDep(wbv, "WbGunVisual", true, function(d)
        addColorPicker(d, "WbGunColor", "Цвет оружия", { "Westbound", "GunColor" })
        addDropdown(d, "WbGunMaterial", "Материал оружия", { "Westbound", "GunMaterial" },
            { "Без смены", "Neon", "ForceField", "Glass", "Foil", "Ice", "SmoothPlastic" },
            "Материал деталей активного оружия в руках.")
        addToggle(d, "WbGunRainbow", "Радужный перелив (Rainbow)", { "Westbound", "GunRainbow" },
            "Плавно переливает цвет оружия по спектру (серверная отправка с ограничением частоты без флуда).")
    end)
    addToggle(wbv, "WbCharVisual", "Скин / Материал персонажа", { "Westbound", "CharVisual" },
        "Применяет цвет, материал и прозрачность к персонажу локально и отправляет через ChangeProperty.",
        function(v)
            if not v and Westbound.resetVisuals then Westbound.resetVisuals() end
        end)
    withDep(wbv, "WbCharVisual", true, function(d)
        addColorPicker(d, "WbCharColor", "Цвет персонажа", { "Westbound", "CharColor" })
        addDropdown(d, "WbCharMaterial", "Материал персонажа", { "Westbound", "CharMaterial" },
            { "Без смены", "Neon", "ForceField", "Glass", "Foil", "Ice", "SmoothPlastic" },
            "Материал частей тела и аксессуаров персонажа.")
        addSlider(d, "WbCharTransp", "Прозрачность тела (%)", { "Westbound", "CharTransp" }, 0, 95, 0,
            "Прозрачность частей персонажа через ChangeProperty (работает, когда не включена полная невидимость).")
    end)
    addToggle(wbv, "WbAnimalESP", "Подсветка животных (Охота ESP)", { "Westbound", "AnimalESP" },
        "Подсвечивает сквозь стены диких животных Westbound (медведей, бизонов, оленей, волков и др.) для быстрой охоты.",
        function(v)
            if not v and Westbound.resetVisuals then Westbound.resetVisuals() end
        end)
    withDep(wbv, "WbAnimalESP", true, function(d)
        addColorPicker(d, "WbAnimalESPCol", "Цвет подсветки животных", { "Westbound", "AnimalESPColor" })
    end)

    CUR_GROUP = "Управление Westbound"
    local wbm = Tabs.Westbound:AddRightGroupbox("Управление Westbound")
    wbm:AddButton({
        Text = "Пресет: Westbound PvP (Оптимальный)",
        Tooltip = "Включает Rapid x3, Full Auto, снятие лимита FanFire, мгновенную перезарядку, 100% No Recoil / No Spread, No Equip Delay, No ForceZoom и Магнит/Подсветку динамита.",
        Func = function()
            local W = cfg().Westbound
            W.RapidFire = true
            W.FireMult = 3.0
            W.FullAuto = true
            W.BypassFanCap = true
            W.NoShotCooldown = false
            W.InstantReload = true
            W.NoRecoil = true
            W.RecoilPct = 100
            W.NoSpread = true
            W.SpreadPct = 100
            W.NoEquipDelay = true
            W.NoForceZoom = true
            W.NoScopeOverlay = true
            W.DynMagnet = true
            W.DynCursorThrow = true
            W.DynFastThrow = true
            W.DynESP = true
            syncUI()
            Library:Notify({ Title = "Westbound", Description = "Оптимальный PvP-пресет Westbound включён", Time = 2.5 })
        end,
    })
    wbm:AddButton({
        Text = "Обновить статус и пересканировать",
        Tooltip = "Повторно привязывает текущее оружие в рюкзаке и руках к контроллерам GunLocalModule и обновляет строку статуса.",
        Func = function()
            Westbound.rescan()
            if wbStatusLbl and wbStatusLbl.SetText then
                pcall(function() wbStatusLbl:SetText(Westbound.getStatusText()) end)
            end
            Library:Notify({ Title = "Westbound", Description = "Оружие Westbound пересканировано", Time = 2.0 })
        end,
    })
    wbm:AddButton({
        Text = "Сбросить все моды Westbound",
        Tooltip = "Выключает все переключатели Westbound (оружие и динамит) и откатывает значения к оригиналу.",
        Func = function()
            local W = cfg().Westbound
            W.RapidFire = false
            W.FullAuto = false
            W.NoShotCooldown = false
            W.InfClip = false
            W.FastReload = false
            W.InstantReload = false
            W.NoRecoil = false
            W.NoSpread = false
            W.NoEquipDelay = false
            W.NoForceZoom = false
            W.NoScopeOverlay = false
            W.DynMagnet = false
            W.DynInfinite = false
            W.DynCursorThrow = false
            W.DynFastThrow = false
            W.DynESP = false
            W.ServerInvisible = false
            W.ServerInvisGun = false
            W.GunVisual = false
            W.CharVisual = false
            W.AnimalESP = false
            W.ChestESP = false
            W.ChestInstantLoot = false
            W.ChestAutoFarm = false
            Westbound.reset()
            syncUI()
            if wbStatusLbl and wbStatusLbl.SetText then
                pcall(function() wbStatusLbl:SetText(Westbound.getStatusText()) end)
            end
            Library:Notify({ Title = "Westbound", Description = "Моды Westbound отключены и сброшены", Time = 2.0 })
        end,
    })

    local function refreshWbStatus()
        if not (wbStatusLbl and wbStatusLbl.SetText) then return end
        local okSt, stTxt = pcall(Westbound.getStatusText)
        pcall(function()
            wbStatusLbl:SetText(okSt and stTxt or ("Статус: ошибка проверки (" .. tostring(stTxt) .. ")"))
        end)
    end
    refreshWbStatus()
    task.spawn(function()
        while not isUnloaded do
            if Window and Window._visible and Tabs.Westbound and Tabs.Westbound.page and Tabs.Westbound.page.Visible then
                refreshWbStatus()
            end
            task.wait(0.6)
        end
    end)
end
