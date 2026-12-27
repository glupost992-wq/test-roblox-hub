do
    CUR_TAB, CUR_GROUP = "ВХ и Угрозы", "ВХ игроков (ESP)"
    do
        local g = Tabs.ESP:AddLeftGroupbox("ВХ игроков (ESP)")
        addToggle(g, "EspOn", "Включить ВХ", { "ESP", "Enabled" },
            "Главный переключатель подсветки игроков. Горячую клавишу можно назначить в «Настройки UI → Горячие клавиши».")
        addToggle(g, "EspUnlimDist", "Без лимита дистанции", { "ESP", "UnlimitedDistance" },
            "Убирает ограничение дальности прорисовки ВХ (учтите: на картах со StreamingEnabled сам сервер выгружает далёких игроков).",
            function()
                ticks.val = 0
                ticks.mod = 0
            end)
        withDep(g, "EspUnlimDist", false, function(d)
            addSlider(d, "MaxDist", "Макс. дистанция", { "ESP", "MaxDistance" }, 50, 50000, 0,
                "Максимальное расстояние (в стадах), на котором отображаются игроки.",
                function(v)
                    if cfg().ESP.MinDistance >= v then
                        cfg().ESP.MinDistance = math.max(0, v - 10)
                        safeSet("MinDist", cfg().ESP.MinDistance)
                    end
                    applyESPSync()
                end)
        end)
        addSlider(g, "MinDist", "Мин. дистанция", { "ESP", "MinDistance" }, 0, 2000, 0,
            "Минимальное расстояние: игроки ближе этого порога не рисуются, чтобы не загромождать экран.",
            function(v)
                if v >= cfg().ESP.MaxDistance then
                    cfg().ESP.MaxDistance = math.min(50000, v + 50)
                    safeSet("MaxDist", cfg().ESP.MaxDistance)
                    applyESPSync()
                end
            end)
        addDropdown(g, "BoxType", "Тип рамки", { "ESP", "BoxType" }, { "2D", "Corner", "3D Corner", "3D" },
            "Форма рамки вокруг игрока: 2D — прямоугольник, Corner — 2D-уголки, 3D Corner — объёмные 3D-уголки, 3D — полный куб.")
        addDropdown(g, "BoxFit", "Подгонка рамки", { "ESP", "BoxFit" }, { "Fixed", "Dynamic" },
            "Fixed — быстрая рамка по фиксированным габаритам, Dynamic — точный обхват всех частей тела в каждом кадре.")
        addSlider(g, "BoxThick", "Толщина рамки", { "ESP", "BoxThickness" }, 1, 6, 0,
            "Толщина линий рамки в пикселях.")
        addToggle(g, "TeamHide", "Скрывать союзников", { "ESP", "HideTeammates" },
            "Скрывает игроков вашей команды с ВХ (работает только в играх, где есть команды).",
            applyESPSync)
        withDep(g, "TeamHide", true, function(d)
            addToggle(d, "SyncESP", "Синхр. с Угрозами", { "ESP", "SyncWithESP" },
                "Автоматически применяет настройку «Скрывать союзников» к звуку приближения, тревоге взгляда и кольцам шагов.",
                applyESPSync)
        end)
        addToggle(g, "EspShowNPCs", "Показывать ботов / NPC", { "ESP", "ShowNPCs" },
            "Дополнительно ищет и подсвечивает живых ботов, мобов и манекенов с Humanoid на карте (до 40 ближайших).",
            function()
                ticks.npc = 0
                ticks.mod = 0
                ticks.val = 0
            end)
        addToggle(g, "VisCheck", "Проверка видимости", { "ESP", "VisibleCheck" },
            "Проверяет лучами, находится ли игрок в прямой видимости (цвет Visible) или за стеной (цвет Occluded).")
        withDep(g, "VisCheck", true, function(d)
            addToggle(d, "SmartVis", "Сквозь стекло / листву", { "ESP", "SmartVisCheck" },
                "Пробивает полупрозрачные и неколлизионные препятствия (стёкла, листву, невидимые барьеры) при проверке видимости.")
        end)
        addToggle(g, "Prio", "Опасная цель (Priority)", { "ESP", "PriorityTarget" },
            "Отдельно подсвечивает цветом Priority самого опасного врага по дистанции, направлению взгляда и урону.")
        withDep(g, "Prio", true, function(d)
            addToggle(d, "PrioMark", "3D-маркер под целью", { "ESP", "PriorityMarker" },
                "Рисует вращающийся тактический 3D-ромб под ногами самой опасной цели, чтобы она мгновенно выделялась в толпе.")
            addToggle(d, "ThreatTxt", "Показывать % угрозы", { "ESP", "ShowThreatScore" },
                "Отображает расчётный процент угрозы рядом с целью (учитывает близость, взгляд в вашу сторону и активность).")
        end)
        addToggle(g, "AdaptiveLOD", "Адаптивный LOD (вдали)", { "ESP", "AdaptiveLOD" },
            "На большой дистанции автоматически упрощает детализацию ВХ (отключает лишние линии/текст) для экономии FPS.")
        addToggle(g, "SmoothCF", "Плавная позиция", { "ESP", "SmoothCF" },
            "Использует сглаженные координаты рендера, чтобы рамка и скелет меньше дрожали при движении цели.")
        addToggle(g, "DistFade", "Затухание дистанции", { "ESP", "DistanceFade" },
            "Плавно снижает прозрачность элементов ВХ по мере удаления игрока к максимальной дистанции.")
    end

    do
        CUR_GROUP = "Рамка и маркеры"
        local st = Tabs.ESP:AddLeftGroupbox("Рамка и маркеры")
        addToggle(st, "BoxOutline", "Обводка рамки", { "ESP", "Outline" },
            "Добавляет чёрную обводку вокруг рамки — сильно повышает читаемость на светлом фоне.")
        addToggle(st, "BoxGlow", "Неоновое свечение", { "ESP", "BoxGlow" },
            "Добавляет мягкое световое свечение вокруг рамки, скелета, трейсеров и линии взгляда.")
        addToggle(st, "BoxFill", "Заливка рамки", { "ESP", "BoxFill" },
            "Рисует объёмную стеклянную градиент-заливку с верхней полосой внутри рамки игрока.")
        withDep(st, "BoxFill", true, function(d)
            addSlider(d, "FillOp", "Плотность заливки", { "ESP", "FillOpacity" }, 0.05, 0.8, 2,
                "Насыщенность полупрозрачной заливки внутри рамки.")
        end)
        addToggle(st, "HpBar", "Полоса здоровья", { "ESP", "HealthBar" },
            "Рисует вертикальную полоску HP с рамкой и бликом слева от рамки (цвет плавно меняется от зелёного к красному).")
        withDep(st, "HpBar", true, function(d)
            addToggle(d, "HpTrail", "Шлейф урона (HP)", { "ESP", "HealthTrail" },
                "После получения врагом урона на полосе здоровья остаётся плавно исчезающий коралловый след.")
        end)
        addToggle(st, "HeadDot", "Точка на голове", { "ESP", "HeadDot" },
            "Рисует кружок на голове цели для точного наведения.")
        withDep(st, "HeadDot", true, function(d)
            addToggle(d, "HeadDotFill", "Заливка точки головы", { "ESP", "HeadDotFilled" },
                "Делает кружок на голове сплошным вместо пустого контура.")
        end)
        addToggle(st, "LookLine", "Линия взгляда", { "ESP", "LookLine" },
            "Показывает вектор, куда именно смотрит голова игрока в данный момент.")
        withDep(st, "LookLine", true, function(d)
            addToggle(d, "LookRay", "Упирать в стены", { "ESP", "LookRaycast" },
                "Обрезает линию взгляда о ближайшее препятствие, чтобы видеть точку, на которую смотрит враг.")
            addSlider(d, "LookLen", "Длина взгляда", { "ESP", "LookLength" }, 2, 20, 0,
                "Максимальная длина луча взгляда в стадах.")
        end)
        addToggle(st, "Rainbow", "Радужный режим", { "ESP", "Rainbow" },
            "Плавный перелив цветов ВХ по спектру радуги.")
        addToggle(st, "TeamColors", "Цвета команд игры", { "ESP", "TeamColors" },
            "Окрашивает ВХ в цвет команды игрока (TeamColor), заданный самим режимом.")
    end

    do
        CUR_GROUP = "Текст и урон"
        local inf = Tabs.ESP:AddLeftGroupbox("Текст и урон")
        addToggle(inf, "ShowName", "Имена игроков", { "ESP", "ShowName" },
            "Показывать никнейм над рамкой игрока.")
        addToggle(inf, "NamePlate", "Плашка под ником", { "ESP", "NamePlate" },
            "Рисует тёмную полупрозрачную подложку с цветной акцент-полосой под ником и бейдж под оружием.")
        withDep(inf, "ShowName", true, function(d)
            addSlider(d, "NameYOff", "Сдвиг имени Y", { "ESP", "NameYOffset" }, -50, 50, 0,
                "Поднимает или опускает никнейм относительно верхнего края рамки.")
        end)
        addToggle(inf, "ShowHP", "Текст здоровья", { "ESP", "ShowHealth" },
            "Показывать числовое значение HP рядом с игроком.")
        withDep(inf, "ShowHP", true, function(d)
            addDropdown(d, "HpFormat", "Формат здоровья", { "ESP", "HealthFormat" }, { "HP", "Fraction", "Percent", "Both" },
                "Вид отображения: HP (число), Fraction (текущее/макс), Percent (%), Both (число и %).")
        end)
        addToggle(inf, "ShowDist", "Дистанция", { "ESP", "ShowDistance" },
            "Показывать расстояние до игрока в стадах.")
        addToggle(inf, "ShowTool", "Предмет в руках", { "ESP", "ShowTool" },
            "Показывать название оружия или инструмента, который сейчас держит игрок.")
        addToggle(inf, "DmgPopups", "Всплывающий урон", { "ESP", "DamageNumbers" },
            "При потере HP врагом над ним всплывают цифры полученного урона (крупный урон >= 35 выделяется золотым критом).")
        addSlider(inf, "TextSize", "Размер текста", { "ESP", "TextSize" }, 10, 24, 0,
            "Размер шрифта всех подписей ВХ в пикселях.")
        addDropdown(inf, "FontName", "Шрифт ВХ", { "ESP", "FontName" }, { "UI", "System", "Plex", "Monospace" },
            "Стиль шрифта Drawing для подписей и HUD. UI — самый чёткий и читаемый шрифт.")
        addToggle(inf, "TextOutline", "Обводка текста", { "ESP", "TextOutline" },
            "Добавляет тёмный контур вокруг букв, чтобы текст не сливался с фоном.")
        addToggle(inf, "HideTags", "Скрыть родные ники", { "ESP", "HideDefaultTags" },
            "Скрывает встроенные в игру таблички ников (Humanoid DisplayDistance), чтобы они не накладывались на ВХ.")
    end

    do
        CUR_GROUP = "Цвета ВХ и FPS"
        local gc = Tabs.ESP:AddLeftGroupbox("Цвета ВХ и FPS")
        addColorPicker(gc, "ColEnemy", "Враг", { "ESP", "Colors", "Enemy" })
        addColorPicker(gc, "ColAlly", "Союзник", { "ESP", "Colors", "Ally" })
        addColorPicker(gc, "ColFriend", "Друг (Whitelist)", { "ESP", "Colors", "Friend" })
        addColorPicker(gc, "ColPrio", "Опасная цель", { "ESP", "Colors", "Priority" })
        addColorPicker(gc, "ColVis", "Видимый", { "ESP", "Colors", "Visible" })
        addColorPicker(gc, "ColOcc", "За стеной", { "ESP", "Colors", "Occluded" })
        addColorPicker(gc, "ColDamage", "Цифры урона", { "ESP", "Colors", "Damage" })
        addColorPicker(gc, "ColSkel", "Скелет", { "ESP", "Colors", "Skeleton" })
        addColorPicker(gc, "ColTracer", "Трейсер", { "ESP", "Colors", "Tracer" })
        addColorPicker(gc, "ColArrow", "Стрелка", { "ESP", "Colors", "Arrow" })
        addColorPicker(gc, "ColLook", "Линия взгляда", { "ESP", "Colors", "Look" })
        addColorPicker(gc, "ColLookAlert", "Смотрит на вас", { "ESP", "Colors", "LookAlert" })
        local optBtnTip = "Моментально отключает скелет, чамсы, трейсеры, свечение, плашки, проверку видимости, заливку и переключает рамку на лёгкий 2D-режим."
        gc:AddButton({
            Text = "Оптимизация: лёгкий режим",
            Tooltip = optBtnTip,
            Func = function()
                local e = cfg().ESP
                e.Skeleton, e.ShowTracer, e.Chams = false, false, false
                e.VisibleCheck, e.BoxType = false, "2D"
                e.BoxFill, e.BoxGlow, e.NamePlate, e.HeadDot, e.LookLine, e.Outline = false, false, false, false, false, false
                e.DamageNumbers, e.HealthTrail, e.SkeletonOutline, e.SkeletonJoints = false, false, false, false
                e.BoxFit = "Fixed"
                syncUI()
                resyncChams()
            end,
        })
        regSearch("Оптимизация: лёгкий режим", optBtnTip)
    end

    do
        CUR_GROUP = "Whitelist (Друзья)"
        local wl = Tabs.ESP:AddLeftGroupbox("Whitelist (Друзья)")
        addToggle(wl, "WlEnabled", "Включить Whitelist", { "Whitelist", "Enabled" },
            "Исключает друзей из Aimbot, Silent Aim, Magic Bullet, TriggerBot, Hitbox Expander и PvP-целей.",
            function()
                Module._wlStr = nil
                Module.rebuildWhitelist()
            end)
        addToggle(wl, "WlFriendESP", "Подсветка друзей на ВХ", { "ESP", "ShowFriendESP" },
            "Выделяет друзей отдельным цветом, чамсами и значком ★ на ESP вместо вражеского цвета.")
        addInput(wl, "WlNamesInput", "Ники друзей (через ,)", { "Whitelist", "NamesStr" }, "Player1, Player2",
            "Список никнеймов или DisplayName через запятую. Также можно добавлять в 1 клик в «Настройки UI → Список игроков».",
            function()
                Module._wlStr = nil
                Module.rebuildWhitelist()
            end)
        wl:AddButton({
            Text = "Очистить Whitelist",
            Tooltip = "Удаляет всех друзей из белого списка.",
            Func = function()
                Module.clearWhitelist()
                pcall(function() Library:Notify({ Title = "Whitelist", Description = "Список друзей очищен", Time = 2 }) end)
            end,
        })
        regSearch("Очистить Whitelist", "Полная очистка списка друзей")
    end

    do
        CUR_GROUP = "Скелет, Трейсеры и Чамсы"
        local ln = Tabs.ESP:AddRightGroupbox("Скелет, Трейсеры и Чамсы")
        addToggle(ln, "ShowSk", "Скелет", { "ESP", "Skeleton" },
            "Рисует кости персонажа (R6 и R15). Горячую клавишу можно назначить в «Настройки UI».")
        withDep(ln, "ShowSk", true, function(d)
            addToggle(d, "SkOutline", "Обводка скелета", { "ESP", "SkeletonOutline" },
                "Чёрный контур вокруг линий скелета для контраста (немного нагружает Drawing).")
            addToggle(d, "SkJoints", "Суставы скелета", { "ESP", "SkeletonJoints" },
                "Добавляет светящиеся точки на суставах и голове скелета.")
            addSlider(d, "SkThick", "Толщина скелета", { "ESP", "SkeletonThickness" }, 1, 5, 0,
                "Толщина линий костей в пикселях.")
        end)
        addToggle(ln, "ShowTr", "Трейсеры к целям", { "ESP", "ShowTracer" },
            "Рисует прямые линии от выбранной точки экрана к игрокам.")
        withDep(ln, "ShowTr", true, function(d)
            addDropdown(d, "TrOrigin", "Начало трейсеров", { "ESP", "TracerOrigin" }, { "Bottom", "Center", "Top", "Mouse" },
                "Откуда тянутся линии: Bottom — низ экрана, Center — центр, Top — верх, Mouse — от курсора.")
            addSlider(d, "TrThick", "Толщина линий", { "ESP", "TracerThickness" }, 1, 4, 0,
                "Толщина линий трейсеров в пикселях.")
            addToggle(d, "TrOutline", "Обводка трейсеров", { "ESP", "TracerOutline" },
                "Добавляет чёрный контур линиям трейсеров.")
            addToggle(d, "TrFade", "Затухание линий", { "ESP", "TracerFade" },
                "Делает линии к далёким игрокам более прозрачными.")
        end)
        addToggle(ln, "Arrows", "Стрелки вне экрана", { "ESP", "OffscreenArrows" },
            "Рисует треугольные стрелки по кругу от центра экрана, указывая на игроков за пределами обзора.")
        withDep(ln, "Arrows", true, function(d)
            addSlider(d, "ArrowSize", "Размер стрелок", { "ESP", "ArrowSize" }, 10, 40, 0,
                "Размер боковых индикаторных стрелок в пикселях.")
        end)
        addToggle(ln, "Chams", "Чамсы врагов (3D Highlight)", { "ESP", "Chams" },
            "Подсвечивает 3D-модель игроков через стены (Roblox Highlight). Лимит бюджета — до 48 ближайших игроков.",
            resyncChams)
        withDep(ln, "Chams", true, function(d)
            addDropdown(d, "ChamsDepthMode", "Видимость чамсов", { "ESP", "ChamsDepthMode" }, { "Сквозь стены", "Только видимые" },
                "Сквозь стены (AlwaysOnTop) или только когда часть тела в прямой видимости (Occluded).",
                resyncChams)
            addSlider(d, "ChamsTr", "Прозр. заливки", { "ESP", "ChamsTransparency" }, 0, 1, 2,
                "Прозрачность заливки силуэта: 0 — плотный, 1 — прозрачный (поставь 1 при контуре 0 для режима только обводки).",
                function(x)
                    for _, pd in pairs(playersData) do
                        if pd.highlight and pd.highlight.FillTransparency ~= x then
                            pd.highlight.FillTransparency = x
                        end
                    end
                end)
            addSlider(d, "ChamsOutTr", "Прозр. контура", { "ESP", "ChamsOutlineTransparency" }, 0, 1, 2,
                "Прозрачность обводки Highlight: 0 — чёткий контур, 1 — убрать контур.",
                function(x)
                    for _, pd in pairs(playersData) do
                        if pd.highlight and pd.highlight.OutlineTransparency ~= x then
                            pd.highlight.OutlineTransparency = x
                        end
                    end
                end)
            addColorPicker(d, "ChamsVis", "Чамсы (видимый)", { "ESP", "Colors", "ChamsVis" })
            addColorPicker(d, "ChamsOcc", "Чамсы (за стеной)", { "ESP", "Colors", "ChamsOcc" })
        end)
    end

    do
        CUR_GROUP = "Мини-радар (2D)"
        local rd = Tabs.ESP:AddRightGroupbox("Мини-радар (2D)")
        addToggle(rd, "RadarOn", "Включить радар", { "Radar", "Enabled" },
            "Включает 2D мини-карту с позициями игроков вокруг вас. Горячую клавишу можно назначить в «Настройки UI».")
        withDep(rd, "RadarOn", true, function(d)
            addDropdown(d, "RadarPos", "Угол экрана", { "Radar", "Position" },
                { "TopLeft", "TopRight", "BottomLeft", "BottomRight" },
                "Угол экрана, в котором закрепляется окно радара (автоматически смещается ниже HUD, чтобы не перекрывать их).",
                function()
                    if not isSyncingUI then cfg().Radar.PosX = -1 cfg().Radar.PosY = -1 end
                end)
            addSlider(d, "RadarSize", "Размер радара", { "Radar", "Size" }, 80, 260, 0,
                "Ширина и высота квадратного радара в пикселях.")
            addSlider(d, "RadarRange", "Радиус (стады)", { "Radar", "Range" }, 50, 25000, 0,
                "На какой дистанции игроки попадают в границы радара.")
            addSlider(d, "RadarOpacity", "Плотность фона", { "Radar", "Opacity" }, 0.1, 1, 2,
                "Насколько плотным будет тёмный фон мини-радара.")
            addSlider(d, "RadarDot", "Размер точек", { "Radar", "DotSize" }, 2, 6, 0,
                "Размер маркеров игроков на радаре.")
            addToggle(d, "RadarLook", "Направление взгляда", { "Radar", "ShowLookDir" },
                "Рисует короткую чёрточку от каждой точки на радаре в сторону, куда смотрит игрок.")
            addToggle(d, "RadarSweep", "Луч радара (Sweep)", { "Radar", "Sweep" },
                "Добавляет тактическую развёртку радара, кольца дистанции (33%/66%) и подсветку приоритетной цели.")
        end)
    end

    do
        CUR_GROUP = "Поиск объектов (Object ESP)"
        local o = Tabs.ESP:AddRightGroupbox("Поиск объектов (Object ESP)")
        local function setObjFilterPreset(filterStr, enableOn)
            cfg().Objects.Filter = filterStr
            if enableOn then cfg().Objects.Enabled = true end
            Obj.last = 0
            syncUI()
        end
        addToggle(o, "ObjOn", "Включить Object ESP", { "Objects", "Enabled" },
            "Ищет и подсвечивает на карте любые предметы, сундуки, монеты, двери или NPC по списку слов и исключений.")
        addInput(o, "ObjFilter", "Фильтр (-исключение, подсказки ▾)", { "Objects", "Filter" }, "начните ввод для подсказок...",
            "По мере ввода показывает выпадающий список реальных объектов на карте. Можно писать несколько слов через запятую и исключения через минус (-plate).",
            function() Obj.last = 0 end,
            {
                GetSuggestions = Obj.getSuggestions,
                OnLiveChange = function() Obj.last = 0 end,
            })
        Obj.setCatalogCallback(function()
            if Options and Options.ObjFilter and Options.ObjFilter.RefreshSuggestions then
                Options.ObjFilter:RefreshSuggestions()
            end
        end)
        addToggle(o, "ObjPickMode", "Выбор наводкой (ЛКМ / ПКМ)", { "Objects", "PickMode" },
            "Подсвечивает объект под прицелом/курсором: ЛКМ — добавить/убрать из фильтра, ПКМ — добавить в исключения (-Имя).")
        o:AddLabel("Клавиша выбора наводкой"):AddKeyPicker("KeyObjPick", {
            Default = "None", Mode = "Toggle", NoUI = false, Text = "Выбор объектов наводкой",
        })
        regSearch("Выбор объектов наводкой (KeyObjPick)", "Бинд включения режима выбора объектов под курсором")
        withDep(o, "ObjPickMode", true, function(pd)
            addToggle(pd, "ObjPickModel", "Выбирать всю Model (а не деталь)", { "Objects", "PickModel" },
                "При наведении на деталь внутри модели выбирает имя всей модели целиком (например Chest вместо Part).")
        end)
        withDep(o, "ObjOn", true, function(d)
            addToggle(d, "ObjUnlimDist", "Без лимита дальности", { "Objects", "UnlimitedDistance" },
                "Показывает найденные объекты на любом расстоянии без обрезки по дистанции.",
                function() Obj.last = 0 end)
            withDep(d, "ObjUnlimDist", false, function(sd)
                addSlider(sd, "ObjDist", "Макс. дистанция", { "Objects", "MaxDistance" }, 50, 50000, 0,
                    "Максимальное расстояние до подсвечиваемых объектов в стадах.")
            end)
            addSlider(d, "ObjMax", "Макс. объектов", { "Objects", "MaxCount" }, 5, 150, 0,
                "Сколько ближайших найденных объектов отображать одновременно.")
            addSlider(d, "ObjInt", "Интервал скана (с)", { "Objects", "Interval" }, 1, 15, 0,
                "Как часто скрипт сканирует карту заново для поиска новых заспавнившихся предметов.")
            addToggle(d, "ObjDistTxt", "Показывать дистанцию", { "Objects", "ShowDistance" },
                "Добавляет расстояние в стадах рядом с названием найденного объекта.")
            addToggle(d, "ObjTracer", "Трейсеры к объектам", { "Objects", "ShowTracer" },
                "Рисует линии от нижней части экрана к найденным объектам.")
            addColorPicker(d, "ObjColor", "Цвет объектов", { "Objects", "Color" })
            d:AddButton({
                Text = "Сканировать сейчас",
                Tooltip = "Запускает немедленный поиск объектов по указанному фильтру без ожидания таймера.",
                Func = function() Obj.last = 0 end,
            })
            regSearch("Сканировать сейчас", "Немедленный поиск объектов по фильтру")
        end)
        o:AddButton({
            Text = "Обновить список подсказок",
            Tooltip = "Заново сканирует карту и обновляет базу подсказок всех доступных на ней объектов.",
            Func = function() task.spawn(Obj.buildCatalog, true, true) end,
        })
        o:AddButton({
            Text = "Сундуки и лут",
            Tooltip = "Ищет chest, crate, loot, box, drop (исключая chestplate).",
            Func = function() setObjFilterPreset("chest, crate, loot, box, drop, -chestplate", true) end,
        })
        o:AddButton({
            Text = "Монеты и гемы",
            Tooltip = "Ищет coin, gem, crystal, orb, star, cash, money.",
            Func = function() setObjFilterPreset("coin, gem, crystal, orb, star, cash, money", true) end,
        })
        o:AddButton({
            Text = "Ключи и карты доступа",
            Tooltip = "Ищет key, keycard, card, pass, code (исключая keyboard).",
            Func = function() setObjFilterPreset("key, keycard, card, pass, code, -keyboard", true) end,
        })
        o:AddButton({
            Text = "Двери, порталы и выходы",
            Tooltip = "Ищет door, exit, portal, gate, hatch, vent.",
            Func = function() setObjFilterPreset("door, exit, portal, gate, hatch, vent", true) end,
        })
        o:AddButton({
            Text = "Очистить фильтр",
            Tooltip = "Очищает строку фильтра поиска объектов.",
            Func = function() setObjFilterPreset("", false) end,
        })
        regSearch("Быстрые фильтры объектов (Сундуки / Монеты / Ключи / Двери)", "Готовые шаблоны поиска для Object ESP")
    end

    do
        CUR_GROUP = "Телепорт к объектам (Object TP)"
        local otp = Tabs.ESP:AddRightGroupbox("Телепорт к объектам (Object TP)")
        addDropdown(otp, "ObjTPMode", "Режим TP к объектам", { "Objects", "TPMode" },
            { "Полёт (CFrame)", "Полёт (Физика)", "Мгновенный (Instant)" },
            "Полёт (CFrame) — плавно летит к цели с заданной скоростью для обхода античита на мгновенный TP; Полёт (Физика) — летит через скорость тела; Мгновенный — моментальный перенос.")
        addSlider(otp, "ObjTPSpeed", "Скорость полёта (st/s)", { "Objects", "TPSpeed" }, 5, 800, 0,
            "Скорость перелёта к выбранным объектам в стадах/сек (чем ниже, тем безопаснее от античита).")
        addSlider(otp, "ObjTPHeight", "Высота над целью (Y)", { "Objects", "TPHeight" }, 0, 25, 1,
            "На сколько стадов выше центра объекта останавливаться после перелёта.")
        addToggle(otp, "ObjTPNoClip", "NoClip во время полёта", { "Objects", "TPNoClip" },
            "Временно отключает коллизию персонажа на время полёта к объекту, чтобы пролетать сквозь стены.")
        otp:AddButton({
            Text = "TP к ближайшему объекту",
            Tooltip = "Отправляет к ближайшему объекту, найденному по фильтру Object ESP, в выбранном режиме и скорости.",
            Func = function() Obj.tpNearest() end,
        })
        otp:AddButton({
            Text = "TP к следующему объекту",
            Tooltip = "Перебирает найденные объекты по очереди от ближайшего к дальним.",
            Func = function() Obj.tpNext() end,
        })
        otp:AddButton({
            Text = "Остановить полёт",
            Tooltip = "Мгновенно прерывает текущий полёт к объекту и возвращает нормальную коллизию.",
            Func = function() Obj.stopFly("Полёт остановлен.") end,
        })
        otp:AddButton({
            Text = "Вернуться назад (после TP)",
            Tooltip = "Возвращает персонажа на позицию, с которой начался перелёт к объекту (учитывает режим и скорость).",
            Func = function() Obj.tpBack() end,
        })
        otp:AddLabel("Клавиша TP к объекту (След.)"):AddKeyPicker("KeyObjTP", {
            Default = "None", Mode = "Toggle", NoUI = false, Text = "TP к объекту ESP",
        })
        regSearch("Телепорт к объектам (Скорость полёта / Режим TP / KeyObjTP)", "Отдельные настройки скорости полёта и режима TP для обхода античита в Object ESP")
    end

    do
        CUR_GROUP = "ESP машин (Vehicle ESP)"
        local ve = Tabs.ESP:AddRightGroupbox("ESP машин (Vehicle ESP)")
        addToggle(ve, "VehEspOn", "Включить ESP машин", { "Vehicles", "Enabled" },
            "Автоматически находит и подсвечивает транспорт (авто, лодки, вертолёты, байки, танки) со статусом занятости, дистанцией и скоростью.")
        withDep(ve, "VehEspOn", true, function(d)
            addToggle(d, "VehEspOnlyFree", "Только свободные", { "Vehicles", "OnlyFree" },
                "Скрывает машины, в которых уже кто-то сидит.")
            addToggle(d, "VehEspOnlyDrive", "Только с водительским местом", { "Vehicles", "OnlyDriveable" },
                "Показывает только управляемый транспорт (VehicleSeat / DriverSeat / кастомный транспорт).")
            addToggle(d, "VehEspBox", "Рамка вокруг машины", { "Vehicles", "ShowBox" },
                "Рисует 2D-рамку по габаритам корпуса транспорта.")
            addToggle(d, "VehEspName", "Название и тип", { "Vehicles", "ShowName" },
                "Показывает тип ([Авто], [Лодка], [Вертолёт] и т.д.) и название машины.")
            addToggle(d, "VehEspStatus", "Статус (Свободна / Занята)", { "Vehicles", "ShowStatus" },
                "Отображает, свободна ли машина, или ник водителя.")
            addToggle(d, "VehEspDist", "Дистанция до машины", { "Vehicles", "ShowDistance" },
                "Показывает расстояние в стадах/метрах до транспорта.")
            addToggle(d, "VehEspSpeed", "Скорость машины", { "Vehicles", "ShowSpeed" },
                "Показывает текущую скорость движущегося транспорта.")
            addToggle(d, "VehEspTracer", "Трейсеры к машинам", { "Vehicles", "ShowTracer" },
                "Рисует линии от нижней части экрана к машинам.")
            addToggle(d, "VehEspChams", "Подсветка корпуса (Chams)", { "Vehicles", "ShowChams" },
                "Подсвечивает корпус ближайших 12 машин сквозь стены (Highlight).")
            addToggle(d, "VehEspUnlim", "Без лимита дальности", { "Vehicles", "UnlimitedDistance" },
                "Показывает транспорт на любой дистанции.")
            withDep(d, "VehEspUnlim", false, function(sd)
                addSlider(sd, "VehEspDistMax", "Макс. дистанция", { "Vehicles", "MaxDistance" }, 50, 25000, 0,
                    "Максимальная дальность отображения транспорта.")
            end)
            addSlider(d, "VehEspMax", "Макс. машин", { "Vehicles", "MaxCount" }, 1, 60, 0,
                "Сколько ближайших машин показывать одновременно.")
            addInput(d, "VehEspFilter", "Фильтр (-исключение)", { "Vehicles", "Filter" }, "heli, police, -broken",
                "Фильтр по названию или типу машины через запятую; минус исключает слово.")
            addColorPicker(d, "VehEspColor", "Цвет свободных машин", { "Vehicles", "Color" })
            addColorPicker(d, "VehEspOccColor", "Цвет занятых машин", { "Vehicles", "OccupiedColor" })
            d:AddButton({
                Text = "Обновить список машин",
                Tooltip = "Принудительно пересканирует транспорт на карте.",
                Func = function() VehSys.forceRescan() end,
            })
        end)
        regSearch("ESP машин / Транспорт / Лодки / Вертолёты (Vehicle ESP)", "Подсветка и поиск машин на карте")
    end

    do
        CUR_GROUP = "Угрозы и Уведомления"
        local th = Tabs.ESP:AddRightGroupbox("Угрозы и Уведомления")
        addToggle(th, "ProxOn", "Звуковой радар приближения", { "Proximity", "Enabled" },
            "Проигрывает звуковой сигнал, когда противник подходит ближе заданной дистанции.")
        withDep(th, "ProxOn", true, function(d)
            addSlider(d, "ProxDistance", "Дистанция (стады)", { "Proximity", "Distance" }, 5, 5000, 0,
                "Радиус вокруг вас, при входе в который сработает звуковое предупреждение.")
            addDropdown(d, "ProxPreset", "Пресет звука", { "Proximity", "SoundPreset" },
                { "Ping (Classic)", "Notification", "UI Beep", "Bass Thump", "Snap", "Hit", "Custom" },
                "Готовые встроенные звуки Roblox или выбор своего ID в режиме Custom.",
                function(v)
                    local presetId = C.SOUND_PRESETS[v]
                    if presetId then
                        cfg().Proximity.SoundId = presetId
                        safeSet("ProxSoundId", presetId)
                    end
                end)
            addInput(d, "ProxSoundId", "Sound ID (свой)", { "Proximity", "SoundId" }, "rbxassetid://12221990",
                "Можно вставить числовой ID или rbxassetid://... любого звука из библиотеки Roblox.",
                function(v)
                    local curPreset = cfg().Proximity.SoundPreset
                    if curPreset ~= "Custom" and C.SOUND_PRESETS[curPreset] ~= v then
                        cfg().Proximity.SoundPreset = "Custom"
                        safeSet("ProxPreset", "Custom")
                    end
                end)
            addSlider(d, "ProxVolume", "Громкость", { "Proximity", "Volume" }, 0, 2, 2,
                "Громкость сигнала предупреждения.")
            addSlider(d, "ProxCooldown", "Кулдаун (сек)", { "Proximity", "Cooldown" }, 0.5, 15, 1,
                "Пауза между повторными сигналами от одного и того же игрока, чтобы звук не спамил.")
            addDropdown(d, "ProxDirection", "Фильтр стороны", { "Proximity", "Direction" }, { "Any Direction", "Behind Only", "Front Only" },
                "Any Direction — со всех сторон, Behind Only — только когда враг сзади, Front Only — только спереди.")
            addToggle(d, "ProxSpatial", "3D позиционный звук", { "Proximity", "SpatialSound" },
                "Привязывает звук к позиции врага в 3D-пространстве: в наушниках слышно, слева он или справа.")
            addToggle(d, "ProxTeams", "Без союзников (Звук)", { "Proximity", "IgnoreTeammates" },
                "Не реагировать на приближение тиммейтов.")
            d:AddButton({
                Text = "Проверить звук",
                Tooltip = "Воспроизводит выбранный звук сейчас, чтобы проверить громкость и пресет.",
                Func = function()
                    local raw = C.SOUND_PRESETS[cfg().Proximity.SoundPreset] or cfg().Proximity.SoundId
                    if not Aware.normalizeSoundId(raw) then
                        pcall(function()
                            Library:Notify({ Title = "Proximity", Description = "Выбери Sound Preset или укажи Sound ID", Time = 3 })
                        end)
                        return
                    end
                    Aware.playProximitySound(getRootPart(LP.Character))
                end,
            })
            regSearch("Проверить звук", "Воспроизводит выбранный звук приближения")
        end)
        addToggle(th, "LookAlertOn", "Индикатор взгляда (Смотрит на вас)", { "LookingAlert", "Enabled" },
            "Выводит направленную дугу со стрелкой и именем ближайшего врага, который смотрит прямо в вашу сторону.")
        withDep(th, "LookAlertOn", true, function(d)
            addSlider(d, "LookAlertDist", "Макс. дистанция взгляда", { "LookingAlert", "MaxDistance" }, 30, 5000, 0,
                "Дальность, на которой отслеживается взгляд врагов в вашу сторону.")
            addSlider(d, "LookAlertAng", "Угол допуска (°)", { "LookingAlert", "Angle" }, 5, 40, 0,
                "Насколько точно враг должен смотреть на вас: 5° — почти точно в прицеле, 40° — широкий конус.")
            addSlider(d, "LookAlertRad", "Радиус дуги (px)", { "LookingAlert", "Radius" }, 45, 160, 0,
                "На каком расстоянии от центра экрана рисуются направленные дуги (удобно развести со спидометром и прицелом).")
            addToggle(d, "LookAlertLoS", "Только без стен (LoS)", { "LookingAlert", "RequireLoS" },
                "Если включено, тревога сработает только если между вами и смотрящим врагом нет стены.")
            addToggle(d, "LookAlertTeams", "Без союзников (Взгляд)", { "LookingAlert", "HideTeammates" },
                "Не показывать предупреждение, если на вас смотрит союзник.")
            addColorPicker(d, "LookAlertCol", "Цвет индикатора взгляда", { "LookingAlert", "Color" })
        end)
        addToggle(th, "StepRingsOn", "Кольца шагов врагов", { "FootstepRings", "Enabled" },
            "Рисует 3D-волны на земле под ногами бегущих или приземляющихся врагов — помогает слышать/видеть фланги через стены.")
        withDep(th, "StepRingsOn", true, function(d)
            addDropdown(d, "StepRingsStyle", "Стиль колец", { "FootstepRings", "Style" }, { "Pulse", "Solid" },
                "Pulse — двойная расходящаяся эхо-волна на земле; Solid — одиночное чёткое кольцо.")
            addSlider(d, "StepRingsDist", "Макс. дистанция шагов", { "FootstepRings", "MaxDistance" }, 20, 1500, 0,
                "Дальность, на которой появляются волны от шагов противников.")
            addSlider(d, "StepRingsMax", "Макс. колец", { "FootstepRings", "MaxRings" }, 4, 24, 0,
                "Лимит одновременно отображаемых колец шагов для защиты FPS.")
            addSlider(d, "StepRingsRad", "Радиус кольца", { "FootstepRings", "MaxRadius" }, 1.5, 8, 1,
                "Конечный размер волны от шага на земле.")
            addSlider(d, "StepRingsLife", "Длительность (с)", { "FootstepRings", "Lifetime" }, 0.25, 1.5, 2,
                "Сколько секунд волна от шага затухает на поверхности.")
            addToggle(d, "StepRingsTeams", "Без союзников (Шаги)", { "FootstepRings", "HideTeammates" },
                "Не рисовать кольца шагов от тиммейтов.")
            addColorPicker(d, "StepRingsCol", "Цвет колец шагов", { "FootstepRings", "Color" })
        end)
        addToggle(th, "JoinLeave", "Уведомления входа / выхода", { "Misc", "JoinLeave" },
            "Показывает всплывающее уведомление, когда кто-то заходит на сервер или выходит с него.")
    end
end

