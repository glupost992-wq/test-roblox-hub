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
        "Удерживает Shots >= 5 и MaxShots >= 6, чтобы однозарядные и обычные стволы не уходили в перезарядку (для полной серверной синхронизации можно использовать Instant Reload).",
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

    CUR_GROUP = "Управление Westbound"
    local wbm = Tabs.Westbound:AddRightGroupbox("Управление Westbound")
    wbm:AddButton({
        Text = "Пресет: Westbound PvP (Оптимальный)",
        Tooltip = "Включает Rapid x3, Full Auto, снятие лимита FanFire, мгновенную перезарядку, 100% No Recoil / No Spread, No Equip Delay и No ForceZoom.",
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
        Tooltip = "Выключает все переключатели Westbound и откатывает GunStats и контроллеры оружия к оригинальным значениям.",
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
            Westbound.reset()
            syncUI()
            if wbStatusLbl and wbStatusLbl.SetText then
                pcall(function() wbStatusLbl:SetText(Westbound.getStatusText()) end)
            end
            Library:Notify({ Title = "Westbound", Description = "Моды Westbound отключены и сброшены", Time = 2.0 })
        end,
    })

    if wbStatusLbl and wbStatusLbl.SetText then
        pcall(function() wbStatusLbl:SetText(Westbound.getStatusText()) end)
    end
    task.spawn(function()
        while not isUnloaded do
            if Window and Window._visible and Tabs.Westbound and Tabs.Westbound.page and Tabs.Westbound.page.Visible then
                if wbStatusLbl and wbStatusLbl.SetText then
                    pcall(function() wbStatusLbl:SetText(Westbound.getStatusText()) end)
                end
            end
            task.wait(0.6)
        end
    end)
end
