local Window = Library:CreateWindow({
    Title = "glupost hub", Footer = VERSION,
})
Options = Library.Options
Toggles = Library.Toggles

local Tabs = {
    Aimbot    = Window:AddTab("Аимбот", "crosshair", "БОЙ"),
    RagePvP   = Window:AddTab("Silent и PvP", "skull"),
    Weapon    = Window:AddTab("Оружие и HvH", "weapon"),

    ESP       = Window:AddTab("ВХ и Угрозы", "eye", "ВИЗУАЛ И МИР"),
    SelfFX    = Window:AddTab("Персонаж FX", "sparkles"),
    Overlay   = Window:AddTab("HUD и Прицел", "layers"),
    World     = Window:AddTab("Мир и Камера", "globe"),

    Movement  = Window:AddTab("Мувмент", "bolt", "ГЕЙМПЛЕЙ И РЕЖИМЫ"),
    Farm      = Window:AddTab("Фарм и Гринд", "farm"),
    Westbound = Window:AddTab("Westbound", "star"),

    Help      = Window:AddTab("Справка", "info", "СИСТЕМА"),
    UI        = Window:AddTab("Настройки UI", "settings"),
}

local SYNC = {}
local isSyncingUI = false

local function safeSet(idx, value)
    local o = (Toggles and Toggles[idx]) or (Options and Options[idx])
    if not o then return end
    pcall(function()
        if typeof(value) == "Color3" and o.SetValueRGB then o:SetValueRGB(value)
        elseif o.SetValue then o:SetValue(value) end
    end)
end

