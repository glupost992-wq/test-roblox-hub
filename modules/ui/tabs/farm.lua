do
    CUR_TAB, CUR_GROUP = "Автоподбор", "Автоподбор и взгляд"
    local gp = Tabs.Farm:AddLeftGroupbox("Автоподбор лута")
    addToggle(gp, "GrindPickupOn", "Автоподбор вещей / лута", { "Grind", "AutoPickupEnabled" },
        "Находит дропнутые Tool, предметы с Touch/Prompt/ClickDetector и дропы в папках/тегах (Coins/Drops/Loot/Orbs) и собирает их.")
    gp:AddLabel("Клавиша автоподбора"):AddKeyPicker("KeyAutoPickup", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Auto Pickup",
    })
    withDep(gp, "GrindPickupOn", true, function(d)
        addDropdown(d, "GrindPickupMode", "Режим подбора", { "Grind", "PickupMode" },
            { "Гибрид (Сначала без TP, потом TP)", "Притягивание (Bring к себе)", "Авто (Touch / Prompt / Click)", "TP к вещи и подбор" },
            "Гибрид — сначала пробует подобрать без перемещения, затем TP и возврат; Притягивание — подтягивает физические дропы к ногам; TP — телепортирует к вещам.")
        addToggle(d, "GrindPickupBring", "Подтягивать физический лут", { "Grind", "PickupBring" },
            "Локально притягивает незакреплённые дропы/монеты к ногам персонажа для срабатывания подбора.")
        addToggle(d, "GrindReturnAfterTP", "Возвращаться обратно после TP", { "Grind", "ReturnAfterTP" },
            "После сбора всех доступных вещей возвращает персонажа на исходную позицию.")
    end)
    addDropdown(gp, "GrindPickupScope", "Что подбирать (Область)", { "Grind", "PickupScope" },
        { "Все подходящие (Радиус)", "На которые смотрю (Прицел / Курсор)", "Сначала под прицелом, затем остальные" },
        "Позволяет подбирать либо все вещи в радиусе, либо только конкретный объект, на который вы смотрите / навели курсор.")
    gp:AddLabel("Подбор взглядом (1 нажатие)"):AddKeyPicker("KeyLookPickup", {
        Default = "None", Mode = "Toggle", NoUI = false, Text = "Подбор по взгляду",
    })
    regSearch("Подбор взглядом (KeyLookPickup)", "Клавиша мгновенного подбора объекта, на который смотрите")
    addToggle(gp, "GrindLookHighlight", "Подсвечивать цель под взглядом", { "Grind", "PickupLookHighlight" },
        "Подсвечивает объект под прицелом/курсором и показывает подсказку [Взгляд].")
    addToggle(gp, "GrindLookAny", "Подбирать любой объект под взглядом", { "Grind", "PickupLookAny" },
        "Разрешает в режиме взгляда поднимать или активировать любой предмет/модель под прицелом (кроме стен, игроков и техники).")
    addSlider(gp, "GrindLookFOV", "Радиус прицела взгляда (px)", { "Grind", "PickupLookFOV" }, 25, 400, 0,
        "Допуск в пикселях вокруг прицела/курсора для удобного захвата мелкого лута.")

    CUR_GROUP = "Фильтр, ESP и действия"
    local gf = Tabs.Farm:AddRightGroupbox("Фильтр, ESP и действия")
    addToggle(gf, "GrindPickupESP", "Показывать найденный лут (ESP)", { "Grind", "PickupShowESP" },
        "Отображает на экране до 15 ближайших найденных вещей с дистанцией (работает даже без включённого автоподбора).")
    withDep(gf, "GrindPickupESP", true, function(ed)
        addToggle(ed, "GrindPickupESPTr", "Трейсеры к ближайшему луту", { "Grind", "PickupShowESPTracer" },
            "Рисует линии от низа экрана к 5 ближайшим найденным предметам.")
        addColorPicker(ed, "GrindPickupESPCol", "Цвет подсветки лута", { "Grind", "PickupESPColor" })
    end)
    addInput(gf, "GrindPickupFilter", "Фильтр лута (-исключение)", { "Grind", "PickupFilter" }, "пусто = все, либо: coin, gem, -fake",
        "Пусто — умный подбор Tool и дропов. Можно указать слова через запятую и исключения через минус.")
    addToggle(gf, "GrindToolsOnly", "Только предметы Tool (в инвентарь)", { "Grind", "PickupToolsOnly" },
        "Фильтрует исключительно экземпляры Tool, которые попадают прямо в рюкзак/инвентарь.")
    addToggle(gf, "GrindPickupUnlim", "Без лимита радиуса", { "Grind", "PickupUnlimited" },
        "Ищет и подбирает подходящие вещи по всей карте.")
    withDep(gf, "GrindPickupUnlim", false, function(rd)
        addSlider(rd, "GrindPickupRadius", "Радиус поиска лута (стады)", { "Grind", "PickupRadius" }, 25, 5000, 0,
            "Максимальная дистанция поиска подбираемых вещей.")
    end)
    addSlider(gf, "GrindPickupDelay", "Задержка между подбором (с)", { "Grind", "PickupTPDelay" }, 0.08, 0.80, 2,
        "Пауза между попытками подбора/телепорта к следующей вещи.")
    gf:AddButton({
        Text = "Подобрать всё рядом (1 раз)",
        Tooltip = "Разово пробует подобрать все доступные вещи в радиусе без включения цикла.",
        Func = function()
            local n = Grind.pickupOnce(false)
            pcall(function() Library:Notify({ Title = "Auto Pickup", Description = "Попыток подбора: " .. tostring(n), Time = 2.5 }) end)
        end,
    })
    gf:AddButton({
        Text = "TP к ближайшей вещи",
        Tooltip = "Мгновенно телепортирует к ближайшему предмету и пытается его подобрать.",
        Func = function()
            if not Grind.tpToNearest() then
                pcall(function() Library:Notify({ Title = "Auto Pickup", Description = "Подходящие вещи не найдены", Time = 2.5 }) end)
            end
        end,
    })
    gf:AddButton({
        Text = "Пересканировать лут",
        Tooltip = "Принудительно обновляет кэш предметов на карте.",
        Func = function()
            Grind.forceRescan()
            pcall(function() Library:Notify({ Title = "Auto Pickup", Description = "Кэш лута обновлён", Time = 2.0 }) end)
        end,
    })
    regSearch("Автоподбор / Лут ESP / Трейсеры / Bring / TP к вещам", "Компактный подбор дропов, подбор взглядом и ESP лута")
end
