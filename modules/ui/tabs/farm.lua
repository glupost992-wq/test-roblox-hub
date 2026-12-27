do
    CUR_TAB, CUR_GROUP = "Фарм и Гринд", "Авто-фарм целей и Кликер"
    local gf = Tabs.Farm:AddLeftGroupbox("Авто-фарм целей и Кликер")
    addToggle(gf, "GrindFarmOn", "Авто-фарм объектов / целей", { "Grind", "AutoFarmEnabled" },
        "Находит ближайшие фарм-объекты (сундуки, руду, деревья, кристаллы, мобов и др.), держится у цели до разрушения и атакует.")
    gf:AddLabel("Клавиша авто-фарма"):AddKeyPicker("KeyAutoFarm", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Auto Farm",
    })
    withDep(gf, "GrindFarmOn", true, function(fm)
        addDropdown(fm, "GrindFarmMode", "Способ фарма", { "Grind", "FarmMode" },
            { "TP к цели (Фарм)", "Орбита вокруг цели", "На месте (Атака / Промпт)" },
            "TP — переносит к цели с видом сверху/сбоку; Орбита — вращается вокруг цели; На месте — бьёт ближайшие цели без телепорта.")
        addInput(fm, "GrindFarmFilter", "Фильтр целей (-исключение)", { "Grind", "FarmFilter" }, "ore, chest, tree, -boss",
            "Пусто — умный поиск по стандартным папкам/тегам фарма; либо слова через запятую и исключения через минус.")
        addSlider(fm, "GrindFarmRad", "Радиус поиска целей (стады)", { "Grind", "FarmRadius" }, 25, 5000, 0,
            "Максимальная дистанция поиска целей фарма.")
        addSlider(fm, "GrindFarmHeight", "Высота / дистанция до цели", { "Grind", "FarmHeightOffset" }, -4, 16, 1,
            "Вертикальный отступ над целью (или радиус орбиты).")
        addSlider(fm, "GrindFarmDelay", "Интервал шага фарма (сек)", { "Grind", "FarmDelay" }, 0.08, 1.20, 2,
            "Пауза между проверками и переключениями на следующую цель.")
        addToggle(fm, "GrindFarmAtk", "Авто-атака / Юз предмета у цели", { "Grind", "FarmAutoAttack" },
            "Автоматически активирует инструмент в руках (и при необходимости берёт из рюкзака), пока персонаж у цели.")
        addToggle(fm, "GrindFarmRetSpot", "Возвращаться на точку фарма", { "Grind", "ReturnToFarmSpot" },
            "Если цели закончились или после сбора лута — возвращает на сохранённую точку фарма.")
    end)

    addToggle(gf, "GrindAutoClickOn", "Авто-кликер / Юз предмета", { "Grind", "AutoClickEnabled" },
        "Активирует инструмент в руках и/или кликает с заданной частотой (безопасно пропускает окно меню и кнопки покупок).")
    gf:AddLabel("Клавиша авто-кликера"):AddKeyPicker("KeyAutoClick", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Auto Clicker",
    })
    withDep(gf, "GrindAutoClickOn", true, function(ac)
        addDropdown(ac, "GrindClickMode", "Режим авто-кликера", { "Grind", "AutoClickMode" },
            { "Универсальный (Tool + Клик)", "Только инструмент (Без курсора)", "Только левый клик (Экран)" },
            "«Только инструмент» работает в фоне без эмуляции мыши; «Только левый клик» подходит для кликеров без Tool.")
        addSlider(ac, "GrindAutoClickCPS", "Кликов в секунду (CPS)", { "Grind", "AutoClickCPS" }, 1, 25, 0,
            "Частота срабатываний авто-кликера и активации Tool в секунду.")
        addToggle(ac, "GrindAutoEquip", "Авто-экип инструмента", { "Grind", "AutoClickEquip" },
            "Автоматически берёт инструмент из рюкзака, если в руках ничего нет.")
        withDep(ac, "GrindAutoEquip", true, function(eq)
            addInput(eq, "GrindAutoEquipName", "Имя инструмента (необяз.)", { "Grind", "AutoClickEquipName" }, "pickaxe, sword...",
                "Пусто — берёт первый Tool из рюкзака; иначе ищет инструмент по части названия.")
        end)
    end)
    regSearch("Авто-фарм / Авто-кликер / Кирка / Руда / Сундуки / Auto Farm / CPS", "Автоматический фарм объектов и умный авто-кликер")

    CUR_GROUP = "Ауры, Промпты и Tycoon"
    local ga = Tabs.Farm:AddLeftGroupbox("Ауры, Промпты и Tycoon")
    addToggle(ga, "GrindPromptAuraOn", "Аура промптов (Prompt Aura)", { "Grind", "PromptAuraEnabled" },
        "Автоматически активирует подходящие ProximityPrompt рядом (через fireproximityprompt или эмуляцию клавиши).")
    withDep(ga, "GrindPromptAuraOn", true, function(pa)
        addSlider(pa, "GrindPromptAuraRad", "Радиус ауры промптов", { "Grind", "PromptAuraRadius" }, 6, 80, 0,
            "Максимальная дистанция срабатывания ауры промптов.")
        addToggle(pa, "GrindPromptAuraHold", "Мгновенное нажатие (Hold = 0)", { "Grind", "PromptAuraHoldZero" },
            "Обнуляет длительность удержания у промптов в радиусе ауры.")
        addInput(pa, "GrindPromptAuraFilter", "Фильтр промптов (-исключение)", { "Grind", "PromptAuraFilter" }, "egg, chest, -shop",
            "Пусто — все безопасные промпты рядом; либо слова через запятую и исключения через минус.")
    end)
    addToggle(ga, "GrindClickAuraOn", "Аура кликов (ClickDetector Aura)", { "Grind", "ClickAuraEnabled" },
        "Автоматически нажимает ближайшие ClickDetector в мире (кнопки, ресурсы, петы, дропперы), кроме магазинов.")
    withDep(ga, "GrindClickAuraOn", true, function(ca)
        addSlider(ca, "GrindClickAuraRad", "Радиус Click Aura", { "Grind", "ClickAuraRadius" }, 6, 80, 0,
            "Максимальная дистанция срабатывания ClickDetector.")
        addInput(ca, "GrindClickAuraFilter", "Фильтр ClickDetector (-исключение)", { "Grind", "ClickAuraFilter" }, "tree, coin, -buy",
            "Пусто — все безопасные ClickDetector в радиусе; либо фильтр по названию.")
    end)
    addToggle(ga, "GrindCollectorPads", "Авто-сбор кассы / Падов (Tycoon)", { "Grind", "AutoCollectorPads" },
        "Удалённо активирует площадки сбора денег (Collector / Cash / Claim / Checkpoint), игнорируя кнопки покупки.")
    addToggle(ga, "GrindAutoRebirth", "Авто-перерождение (Auto Rebirth)", { "Grind", "AutoRebirth" },
        "Автоматически нажимает доступные кнопки Rebirth / Ascend / Prestige в интерфейсе (кроме покупок за Robux).")
    regSearch("Аура промптов / ClickDetector Aura / Tycoon касса / Auto Rebirth", "Автоматизация промптов, клик-детекторов, падов и перерождений")

    CUR_GROUP = "Автоподбор лута и ESP"
    local gp = Tabs.Farm:AddRightGroupbox("Автоподбор лута и ESP")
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
            "После сбора всех доступных вещей возвращает персонажа на исходную позицию (или на сохранённую точку фарма).")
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
    addToggle(gp, "GrindPickupESP", "Показывать найденный лут (ESP)", { "Grind", "PickupShowESP" },
        "Отображает на экране до 15 ближайших найденных вещей с дистанцией (работает даже без включённого автоподбора).")
    withDep(gp, "GrindPickupESP", true, function(ed)
        addToggle(ed, "GrindPickupESPTr", "Трейсеры к ближайшему луту", { "Grind", "PickupShowESPTracer" },
            "Рисует линии от низа экрана к 5 ближайшим найденным предметам.")
        addColorPicker(ed, "GrindPickupESPCol", "Цвет подсветки лута", { "Grind", "PickupESPColor" })
    end)
    addInput(gp, "GrindPickupFilter", "Фильтр лута (-исключение)", { "Grind", "PickupFilter" }, "пусто = все, либо: coin, gem, -fake",
        "Пусто — умный подбор Tool и дропов. Можно указать слова через запятую и исключения через минус.")
    addToggle(gp, "GrindToolsOnly", "Только предметы Tool (в инвентарь)", { "Grind", "PickupToolsOnly" },
        "Фильтрует исключительно экземпляры Tool, которые попадают прямо в рюкзак/инвентарь.")
    addToggle(gp, "GrindPickupUnlim", "Без лимита радиуса", { "Grind", "PickupUnlimited" },
        "Ищет и подбирает подходящие вещи по всей карте.")
    withDep(gp, "GrindPickupUnlim", false, function(rd)
        addSlider(rd, "GrindPickupRadius", "Радиус поиска лута (стады)", { "Grind", "PickupRadius" }, 25, 5000, 0,
            "Максимальная дистанция поиска подбираемых вещей.")
    end)
    addSlider(gp, "GrindPickupDelay", "Задержка между подбором (с)", { "Grind", "PickupTPDelay" }, 0.08, 0.80, 2,
        "Пауза между попытками подбора/телепорта к следующей вещи.")
    gp:AddButton({
        Text = "Подобрать всё рядом (1 раз)",
        Tooltip = "Разово пробует подобрать все доступные вещи в радиусе без включения цикла.",
        Func = function()
            local n = Grind.pickupOnce(false)
            pcall(function() Library:Notify({ Title = "Auto Pickup", Description = "Попыток подбора: " .. tostring(n), Time = 2.5 }) end)
        end,
    })
    gp:AddButton({
        Text = "TP к ближайшей вещи",
        Tooltip = "Мгновенно телепортирует к ближайшему предмету и пытается его подобрать.",
        Func = function()
            if not Grind.tpToNearest() then
                pcall(function() Library:Notify({ Title = "Auto Pickup", Description = "Подходящие вещи не найдены", Time = 2.5 }) end)
            end
        end,
    })
    regSearch("Автоподбор / Лут ESP / Трейсеры / Bring / Притягивание / Инвентарь / TP к вещам", "Универсальный подбор дропов, ESP лута и телепорт к предметам")

    CUR_GROUP = "Скип времени и Точка фарма"
    local gt = Tabs.Farm:AddRightGroupbox("Скип времени и Точка фарма")
    addToggle(gt, "GrindTimeSkipOn", "Авто-скип времени (Клиент)", { "Grind", "TimeSkipEnabled" },
        "Универсально ускоряет клиентские таймеры, промпты, анимации вылупления яиц и кнопки пропуска (серверные таймеры на стороне сервера обойти нельзя).")
    gt:AddLabel("Клавиша скипа времени"):AddKeyPicker("KeyTimeSkip", {
        Default = "None", Mode = "Toggle", NoUI = true, Text = "Auto Time Skip",
    })
    withDep(gt, "GrindTimeSkipOn", true, function(d)
        addToggle(d, "GrindInstantPrompt", "Мгновенные промпты (Hold = 0)", { "Grind", "InstantPrompts" },
            "Обнуляет длительность удержания (HoldDuration) у всех ProximityPrompt для мгновенного открытия и сбора.")
        addToggle(d, "GrindSkipTimers", "Сброс локальных таймеров / КД", { "Grind", "SkipClientTimers" },
            "Обнуляет клиентские NumberValue/IntValue и атрибуты таймеров/кулдаунов (egg/hatch/cooldown/timer и т.д.).")
        addToggle(d, "GrindSkipAnims", "Ускорение анимаций и частиц", { "Grind", "SkipAnimations" },
            "Ускоряет анимации и частицы эффектов открытия яиц, кейсов, рулеток и наград.")
        addToggle(d, "GrindAutoClickSkip", "Авто-клик Skip / Claim в GUI", { "Grind", "AutoClickSkip" },
            "Автоматически нажимает кнопки Skip / Claim / Open / OK внутри окон яиц и наград (игнорируя покупки за Robux/магазин).")
        addToggle(d, "GrindAutoOpenP", "Авто-открытие промптов (яйца/лут)", { "Grind", "AutoOpenPrompts" },
            "Автоматически активирует ближайшие промпты открытия яиц, сундуков и сбора наград (кроме покупок).")
        d:AddButton({
            Text = "Скипнуть таймеры сейчас",
            Tooltip = "Разово обнуляет найденные клиентские таймеры и кулдауны.",
            Func = function()
                local n = Grind.skipTimersOnce()
                pcall(function() Library:Notify({ Title = "Time Skip", Description = "Сброшено таймеров: " .. tostring(n), Time = 2.5 }) end)
            end,
        })
    end)
    gt:AddButton({
        Text = "Сохранить текущую точку фарма",
        Tooltip = "Запоминает вашу позицию как базу фарма для быстрого возврата и опции «Возвращаться на точку фарма».",
        Func = function()
            if Grind.setFarmSpot() then
                pcall(function() Library:Notify({ Title = "Точка фарма", Description = "Позиция сохранена", Time = 2.2 }) end)
            end
        end,
    })
    gt:AddButton({
        Text = "TP на сохранённую точку фарма",
        Tooltip = "Телепортирует персонажа обратно на сохранённую точку фарма.",
        Func = function()
            if not Grind.tpFarmSpot() then
                pcall(function() Library:Notify({ Title = "Точка фарма", Description = "Сначала сохраните точку фарма", Time = 2.2 }) end)
            end
        end,
    })
    gt:AddButton({
        Text = "Пересканировать карту (лут и цели)",
        Tooltip = "Принудительно обновляет кэш предметов, целей фарма, промптов, клик-детекторов и таймеров.",
        Func = function()
            Grind.forceRescan()
            pcall(function() Library:Notify({ Title = "Сканирование", Description = "Кэш фарма и лута обновлён", Time = 2.2 }) end)
        end,
    })
    regSearch("Скип времени / Таймеры / Яйца / Точка фарма / Пересканировать карту", "Ускорение клиентских таймеров, вылупления яиц и управление точкой фарма")
end

