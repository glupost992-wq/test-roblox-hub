local function cleanup()
    if cleaned then return end
    cleaned, isUnloaded = true, true

    for _, c in pairs(connections) do for _, conn in pairs(c) do safeDestroy(conn) end end
    table.clear(connections)

    for _, d in pairs(playersData) do destroyAll(d) end
    table.clear(playersData)
    table.clear(renderData)
    ESPMain.clearChams()

    destroyObjects()
    VehSys.destroy()
    Grind.destroy()
    DamageFX.destroy()
    TagsFX.restore()
    getgenv_().GlupostObjects = nil

    Fx.destroySelfChams()
    Fx.clearLocalEffects()

    for _, p in pairs(POOLS) do
        for _, o in ipairs(p.free) do safeDestroy(o) end
        table.clear(p.free)
    end

    for _, o in pairs(overlayObjs) do safeDestroy(o) end
    table.clear(overlayObjs)

    Aware.cleanup()
    Aimbot.cleanup()
    Movement.cleanup()
    Combat.cleanup()
    ThirdPerson.restore()
    WorldMod.restore()
    if UiBg and UiBg.destroy then UiBg.destroy() end

    for _, c in pairs(Conns) do
        safeDestroy(c)
    end
    table.clear(Conns)

    getgenv_()._GlupostHubActive = false
end

getgenv_()._GlupostUnload = function()
    cleanup()
    pcall(function() Library:Unload() end)
    getgenv_()._GlupostUnload = nil
end
Library:OnUnload(cleanup)

local function notify(title, text)
    pcall(function() Library:Notify({ Title = title, Description = text, Time = 3 }) end)
end

for _, p in ipairs(Players:GetPlayers()) do setupPlayer(p) end

if LP then
    Conns.lpTeam = LP:GetPropertyChangedSignal("Team"):Connect(function() ticks.val = 0 end)
    Conns.lpTeamCol = LP:GetPropertyChangedSignal("TeamColor"):Connect(function() ticks.val = 0 end)
    Conns.lpNeut = LP:GetPropertyChangedSignal("Neutral"):Connect(function() ticks.val = 0 end)
end

Conns.playerAdded = Players.PlayerAdded:Connect(function(plr)
    setupPlayer(plr)
    ticks.mod = 0
    ticks.val = 0
    if Options then
        if Options.CmbTargetPlayer and Options.CmbTargetPlayer.SetValues then
            local lst = { "Авто / По бинду" }
            for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then tinsert(lst, p.Name) end end
            pcall(function() Options.CmbTargetPlayer:SetValues(lst) end)
        end
        if Options.PlrListSelect and Options.PlrListSelect.SetValues then
            local lst2 = { "— Выберите игрока —" }
            for _, p in ipairs(Players:GetPlayers()) do if p ~= LP then tinsert(lst2, p.Name) end end
            pcall(function() Options.PlrListSelect:SetValues(lst2) end)
        end
    end
    if cfg().Misc.JoinLeave then notify("Зашёл", plr.DisplayName .. " (@" .. plr.Name .. ")") end
end)

Conns.playerRemoving = Players.PlayerRemoving:Connect(function(plr)
    if cfg().Misc.JoinLeave then notify("Вышел", plr.DisplayName .. " (@" .. plr.Name .. ")") end
    if connections[plr] then for _, c in pairs(connections[plr]) do safeDestroy(c) end connections[plr] = nil end
    if playersData[plr] then destroyAll(playersData[plr]) playersData[plr] = nil end
    renderData[plr] = nil
    if Combat.getSpectate and Combat.getSpectate() == plr.Name then
        Combat.setSpectate(nil)
    end
    if Options then
        if Options.CmbTargetPlayer and Options.CmbTargetPlayer.SetValues then
            local lst = { "Авто / По бинду" }
            for _, p in ipairs(Players:GetPlayers()) do if p ~= LP and p ~= plr then tinsert(lst, p.Name) end end
            pcall(function()
                Options.CmbTargetPlayer:SetValues(lst)
                if Options.CmbTargetPlayer.Value == plr.Name then
                    Options.CmbTargetPlayer:SetValue("Авто / По бинду")
                end
            end)
        end
        if Options.PlrListSelect and Options.PlrListSelect.SetValues then
            local lst2 = { "— Выберите игрока —" }
            for _, p in ipairs(Players:GetPlayers()) do if p ~= LP and p ~= plr then tinsert(lst2, p.Name) end end
            pcall(function()
                Options.PlrListSelect:SetValues(lst2)
                if Options.PlrListSelect.Value == plr.Name then
                    Options.PlrListSelect:SetValue("— Выберите игрока —")
                end
            end)
        end
    end
end)

local function matchesBind(input, optIdx, fallback)
    local o = Library and Library.Options and Library.Options[optIdx]
    local key = o and o.Value
    if key == "None" then return false end
    if type(key) ~= "string" or key == "" then key = fallback end
    if input.KeyCode ~= Enum.KeyCode.Unknown and input.KeyCode.Name == key then return true end
    if (key == "MB1" or key == "MouseButton1") and input.UserInputType == Enum.UserInputType.MouseButton1 then return true end
    if (key == "MB2" or key == "MouseButton2") and input.UserInputType == Enum.UserInputType.MouseButton2 then return true end
    if (key == "MB3" or key == "MouseButton3") and input.UserInputType == Enum.UserInputType.MouseButton3 then return true end
    return false
end

Conns.inputBegin = UIS.InputBegan:Connect(function(input, gp)
    if isUnloaded then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 and Aimbot and Aimbot.onM1Input then
        Aimbot.onM1Input(input, gp)
    end
    if UIS:GetFocusedTextBox() or (Library and Library._listeningKey) then return end
    Movement.onInputBegan(input)
    if cfg().Aimbot.Enabled and cfg().Aimbot.KeyMode == "Переключение (Toggle)" and not (Library and Library._window and Library._window._visible) then
        if (not gp or input.UserInputType ~= Enum.UserInputType.MouseButton1) and matchesBind(input, "KeyAim", "None") then
            Aimbot.toggleState()
        end
    end
    if cfg().Aimbot.SilentAim and cfg().Aimbot.SilentKeyMode == "Переключение (Toggle)" and not (Library and Library._window and Library._window._visible) then
        if (not gp or input.UserInputType ~= Enum.UserInputType.MouseButton1) and matchesBind(input, "KeySilent", "None") then
            Aimbot.toggleSilentState()
        end
    end
    if cfg().Aimbot.TriggerEnabled and cfg().Aimbot.TriggerKeyMode == "Переключение (Toggle)" and not (Library and Library._window and Library._window._visible) then
        if (not gp or input.UserInputType ~= Enum.UserInputType.MouseButton1) and matchesBind(input, "KeyTrigger", "None") then
            Aimbot.toggleTriggerState()
        end
    end
    if cfg().Objects and cfg().Objects.PickMode and Obj and Obj.getHovered and Obj.getHovered() then
        local locked = (UIS.MouseBehavior == Enum.MouseBehavior.LockCenter)
        local mp = UIS:GetMouseLocation()
        local overMenu = (not locked) and Window and Window._visible and GuiOcclude and GuiOcclude.rectHit and GuiOcclude.rectHit(mp.X, mp.Y, mp.X, mp.Y)
        if not overMenu then
            if input.UserInputType == Enum.UserInputType.MouseButton1 then
                Obj.pickHovered(false)
                return
            elseif input.UserInputType == Enum.UserInputType.MouseButton2 then
                Obj.pickHovered(true)
                return
            end
        end
    end
    if gp then return end
    if input.UserInputType == Enum.UserInputType.MouseButton1 and cfg().Overlay.DragHUD then
        local mp = UIS:GetMouseLocation()
        for _, id in ipairs({ "th", "radar", "kb" }) do
            local r = hudState.rects[id]
            if r and mp.X >= r.x and mp.X <= r.x + r.w and mp.Y >= r.y and mp.Y <= r.y + r.h then
                hudState.drag = id
                hudState.offX = mp.X - r.x
                hudState.offY = mp.Y - r.y
                return
            end
        end
    end
    if matchesBind(input, "MenuKey", "None") then return end
    if matchesBind(input, "KeyESP", "None") then
        cfg().ESP.Enabled = not cfg().ESP.Enabled safeSet("EspOn", cfg().ESP.Enabled)
    elseif matchesBind(input, "KeyBox", "None") then
        local t = { "2D", "Corner", "3D Corner", "3D" }
        local i = (table.find(t, cfg().ESP.BoxType) or 1) % 4 + 1
        cfg().ESP.BoxType = t[i] safeSet("BoxType", t[i])
    elseif matchesBind(input, "KeySkel", "None") then
        cfg().ESP.Skeleton = not cfg().ESP.Skeleton safeSet("ShowSk", cfg().ESP.Skeleton)
    elseif matchesBind(input, "KeyRadar", "None") then
        cfg().Radar.Enabled = not cfg().Radar.Enabled safeSet("RadarOn", cfg().Radar.Enabled)
    elseif matchesBind(input, "KeyTP", "None") then
        cfg().ThirdPerson.Enabled = not cfg().ThirdPerson.Enabled safeSet("TpOn", cfg().ThirdPerson.Enabled)
    elseif matchesBind(input, "KeyFly", "None") then
        local m = cfg().Movement
        m.FlyEnabled = not m.FlyEnabled
        safeSet("MovFlyOn", m.FlyEnabled)
    elseif matchesBind(input, "KeyVehSpeed", "None") then
        local m = cfg().Movement
        m.VehSpeedEnabled = not m.VehSpeedEnabled
        safeSet("MovVehSpeedOn", m.VehSpeedEnabled)
    elseif matchesBind(input, "KeyVehFly", "None") then
        local m = cfg().Movement
        m.VehFlyEnabled = not m.VehFlyEnabled
        safeSet("MovVehFlyOn", m.VehFlyEnabled)
    elseif matchesBind(input, "KeyVehNoClip", "None") then
        local m = cfg().Movement
        m.VehNoClip = not m.VehNoClip
        safeSet("MovVehNoClipOn", m.VehNoClip)
    elseif matchesBind(input, "KeyNoClip", "None") then
        local m = cfg().Movement
        m.NoClip = not m.NoClip
        safeSet("MovNoClipOn", m.NoClip)
    elseif matchesBind(input, "KeyAirFreeze", "None") then
        local m = cfg().Movement
        m.AirFreeze = not m.AirFreeze
        safeSet("MovAirFreeze", m.AirFreeze)
    elseif matchesBind(input, "KeyDash", "None") then
        Movement.triggerDash()
    elseif matchesBind(input, "KeyCmbLock", "None") then
        Combat.toggleLock()
    elseif matchesBind(input, "KeyCmbDesync", "None") then
        local cm = cfg().Combat
        cm.DesyncEnabled = not cm.DesyncEnabled
        safeSet("CmbDesyncOn", cm.DesyncEnabled)
    elseif matchesBind(input, "KeyCmbStrafe", "None") then
        local cm = cfg().Combat
        cm.StrafeEnabled = not cm.StrafeEnabled
        safeSet("CmbStrafeOn", cm.StrafeEnabled)
    elseif matchesBind(input, "KeyCmbMelee", "None") then
        local cm = cfg().Combat
        cm.MeleeBackTP = not cm.MeleeBackTP
        safeSet("CmbMeleeTP", cm.MeleeBackTP)
    elseif matchesBind(input, "KeyCmbAutoPeek", "None") then
        local cm = cfg().Combat
        cm.AutoPeek = not cm.AutoPeek
        safeSet("CmbAutoPeek", cm.AutoPeek)
    elseif matchesBind(input, "KeyCmbFakeLag", "None") then
        local cm = cfg().Combat
        cm.FakeLag = not cm.FakeLag
        safeSet("CmbFakeLag", cm.FakeLag)
    elseif matchesBind(input, "KeyCmbLean", "None") then
        local cm = cfg().Combat
        cm.LeanEnabled = not cm.LeanEnabled
        safeSet("CmbLeanOn", cm.LeanEnabled)
    elseif matchesBind(input, "KeyCmbCrouch", "None") then
        local cm = cfg().Combat
        cm.CrouchEnabled = not cm.CrouchEnabled
        safeSet("CmbCrouchOn", cm.CrouchEnabled)
    elseif cfg().Movement.ClickTPEnabled and (cfg().Movement.ClickTPMode == "По клавише" or cfg().Movement.ClickTPMode == "По клавише (T)") and matchesBind(input, "KeyClickTP", "None") then
        Movement.triggerClickTP()
    elseif matchesBind(input, "KeyTimeSkip", "None") then
        local g = cfg().Grind
        g.TimeSkipEnabled = not g.TimeSkipEnabled
        safeSet("GrindTimeSkipOn", g.TimeSkipEnabled)
    elseif matchesBind(input, "KeyAutoPickup", "None") then
        local g = cfg().Grind
        g.AutoPickupEnabled = not g.AutoPickupEnabled
        safeSet("GrindPickupOn", g.AutoPickupEnabled)
    elseif matchesBind(input, "KeyLookPickup", "None") then
        Grind.pickupLookOnce()
    elseif matchesBind(input, "KeyAutoClick", "None") then
        local g = cfg().Grind
        g.AutoClickEnabled = not g.AutoClickEnabled
        safeSet("GrindAutoClickOn", g.AutoClickEnabled)
    elseif matchesBind(input, "KeyAutoFarm", "None") then
        local g = cfg().Grind
        g.AutoFarmEnabled = not g.AutoFarmEnabled
        safeSet("GrindFarmOn", g.AutoFarmEnabled)
    elseif matchesBind(input, "KeyObjPick", "None") then
        local ob = cfg().Objects
        ob.PickMode = not ob.PickMode
        safeSet("ObjPickMode", ob.PickMode)
    elseif matchesBind(input, "KeyObjTP", "None") then
        Obj.tpNext()
    elseif input.UserInputType == Enum.UserInputType.MouseButton1 and cfg().Movement.ClickTPEnabled and cfg().Movement.ClickTPMode == "Ctrl + ЛКМ"
        and (UIS:IsKeyDown(Enum.KeyCode.LeftControl) or UIS:IsKeyDown(Enum.KeyCode.RightControl)) then
        Movement.triggerClickTP()
    end
end)

Conns.inputChanged = UIS.InputChanged:Connect(function(input, gp)
    if isUnloaded then return end
    if input.UserInputType == Enum.UserInputType.MouseMovement and hudState.drag and cfg().Overlay.DragHUD then
        local cam = workspace.CurrentCamera
        local vp = cam and cam.ViewportSize or v2(1920, 1080)
        local mp = UIS:GetMouseLocation()
        local nx, ny = mp.X - hudState.offX, mp.Y - hudState.offY
        if hudState.drag == "radar" then
            local half = (cfg().Radar.Size or 148) * 0.5
            cfg().Radar.PosX = clamp(nx + half, half + 6, vp.X - half - 6)
            cfg().Radar.PosY = clamp(ny + half, half + 6, vp.Y - half - 6)
        elseif hudState.drag == "th" then
            cfg().Overlay.TargetHUDX = clamp(nx, 6, max(6, vp.X - 270))
            cfg().Overlay.TargetHUDY = clamp(ny, 6, max(6, vp.Y - 90))
        elseif hudState.drag == "kb" then
            local r = hudState.rects.kb
            local kh = r and r.h or 60
            cfg().Overlay.KeybindsX = clamp(nx, 6, max(6, vp.X - 216))
            cfg().Overlay.KeybindsY = clamp(ny, 6, max(6, vp.Y - kh - 6))
        end
        return
    end
    if not gp and input.UserInputType == Enum.UserInputType.MouseWheel then
        local T = cfg().ThirdPerson
        if T.Enabled and T.ScrollZoom then
            local delta = input.Position.Z > 0 and -2 or 2
            T.Distance = clamp((T.Distance or 9) + delta, 2, 26)
            safeSet("TpDist", T.Distance)
        end
    end
end)

Conns.inputEnded = UIS.InputEnded:Connect(function(input)
    Movement.onInputEnded(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        hudState.drag = nil
    end
end)

local run
do
    local errCount = 0
    run = function(name, fn, ...)
        local ok, err = pcall(fn, ...)
        if not ok and errCount < 8 then
            errCount += 1
            warn("[glupost] " .. name .. ": " .. tostring(err))
        end
    end
end

Conns.render = RunService.RenderStepped:Connect(function(dt)
    if isUnloaded then return end

    local cam = workspace.CurrentCamera
    if not cam then return end
    cameraCF, cameraPos = cam.CFrame, cam.CFrame.Position

    updateRainbow()
    trackFPS(dt)
    GuiOcclude.beginFrame()

    run("combat pre", Combat.beginFrame)
    run("world", WorldMod.update, dt)
    run("movement", Movement.update, dt)
    run("third person", ThirdPerson.update)
    run("aimbot", Aimbot.update, dt)
    run("combat", Combat.update, dt)
    run("self chams", Fx.updateSelfChams)
    run("local effects", Fx.updateLocalEffects, dt)
    run("proximity alert", Aware.updateProximityAlert)
    run("keybinds hud", HUD.updateKeybindsHUD)
    run("radar", RadarFX.update)
    run("esp", ESPMain.update, dt)
    run("looking alert", Aware.updateLookingAlert)
    run("footstep rings", Aware.updateFootstepRings)
    run("objects", updateObjects, dt)
    run("vehicles esp", VehSys.update)
    run("grind", Grind.update)
    run("tags", TagsFX.update)
    run("vignette", HUD.updateVignette, dt)
    run("speed lines", HUD.updateSpeedLines, dt)
    run("crosshair", HUD.updateCrosshair, dt)
    run("hitmarker", HUD.updateHitmarker)
    run("speedometer", HUD.updateSpeedometer)
    run("target hud", HUD.updateTargetHUD, dt)
    run("watermark", HUD.updateWatermark)

    if Window and Window._visible and Tabs then
        if UiBg and UiBg.stepBgWash then UiBg.stepBgWash() end
        local tDot = clock()
        if tDot - (ticks.dot or 0) >= 0.25 then
            ticks.dot = tDot
            local p = cfg()
            if Tabs.Aimbot and Tabs.Aimbot.SetActiveDot then
                Tabs.Aimbot:SetActiveDot(p.Aimbot.Enabled or p.Aimbot.TriggerEnabled)
            end
            if Tabs.RagePvP and Tabs.RagePvP.SetActiveDot then
                local c = p.Combat
                Tabs.RagePvP:SetActiveDot(p.Aimbot.SilentAim or c.HitboxEnabled or c.DesyncEnabled or c.AutoVoidOnHit or c.AutoVoidLowHP or c.StrafeEnabled or c.MeleeBackTP or c.TargetGlue or c.LookAtTarget or c.AutoClosest or c.SpinEnabled or c.JitterYaw or c.LeanEnabled or c.CrouchEnabled)
            end
            if Tabs.Weapon and Tabs.Weapon.SetActiveDot then
                local w, c = p.Weapon, p.Combat
                local wepOn = w and (w.NoRecoil or w.NoSpread or w.InfAmmo or w.FastReload or w.InstantReload or w.NoEquipDelay or w.RangeBoost or w.BulletSpeedBoost or w.NoBulletDrop)
                Tabs.Weapon:SetActiveDot(wepOn or p.Aimbot.SilentRapidFire or p.Aimbot.AutoFire or p.Aimbot.SilentAutoFire or (c and (c.AutoPeek or c.FakeLag)))
            end
            if Tabs.Movement and Tabs.Movement.SetActiveDot then
                local m, pr = p.Movement, p.Protection
                local prOn = pr and (pr.AntiFling or pr.AntiRagdoll or pr.AntiSit or pr.AntiAFK or pr.AutoRespawn or pr.RespawnTPBack or pr.NoFallDamage)
                Tabs.Movement:SetActiveDot(m.FlyEnabled or m.SpeedEnabled or m.TPSpeedEnabled or m.VehSpeedEnabled or m.VehFlyEnabled or m.VehNoClip or m.NoClip or m.InfJump or m.JumpEnabled or m.GravityEnabled or m.BhopEnabled or m.DashEnabled or m.ClickTPEnabled or m.SpiderEnabled or m.AntiVoid or m.NoSlowdown or m.AirControl or m.GlideEnabled or m.WalkOnWater or m.AirFreeze or prOn)
            end
            if Tabs.Farm and Tabs.Farm.SetActiveDot then
                local gr = p.Grind
                Tabs.Farm:SetActiveDot(gr and (gr.TimeSkipEnabled or gr.AutoPickupEnabled or gr.PickupShowESP or gr.PromptAuraEnabled or gr.ClickAuraEnabled or gr.AutoClickEnabled or gr.AutoRebirth or gr.AutoCollectorPads or gr.AutoFarmEnabled))
            end
            if Tabs.ESP and Tabs.ESP.SetActiveDot then
                Tabs.ESP:SetActiveDot(p.ESP.Enabled or p.Objects.Enabled or p.Objects.PickMode or (p.Vehicles and p.Vehicles.Enabled) or p.Radar.Enabled or p.LookingAlert.Enabled or p.FootstepRings.Enabled or p.Proximity.Enabled)
            end
            if Tabs.SelfFX and Tabs.SelfFX.SetActiveDot then
                Tabs.SelfFX:SetActiveDot(p.SelfChams.Enabled or p.Afterimage.Enabled or p.ParticleTrail.Enabled or p.ChinaHat.Enabled or p.PlayerAura.Enabled or p.Satellites.Enabled or p.JumpRings.Enabled or p.AnimeWings.Enabled)
            end
            if Tabs.Overlay and Tabs.Overlay.SetActiveDot then
                Tabs.Overlay:SetActiveDot(p.Overlay.Watermark or p.Overlay.Keybinds or p.Overlay.TargetHUD or p.Overlay.Speedometer or p.Overlay.SpeedLines or p.Crosshair.Enabled or p.Hitmarker.Enabled or p.Vignette.LowHP or p.Vignette.KillFlash)
            end
            if Tabs.World and Tabs.World.SetActiveDot then
                local w, o = p.World, p.Optimization
                local optOn = o and (o.FPSBoostLevel ~= "Выкл (Off)")
                Tabs.World:SetActiveDot(p.ThirdPerson.Enabled or w.NoFog or w.Fullbright or w.NoShadows or w.NoEffects or w.ExposureEnabled or w.TimeEnabled or w.FOVEnabled or w.SpeedFOV or w.Weather ~= "None" or w.Preset ~= "None" or w.Shaders or w.AmbientEnabled or w.Grading or w.BloomEnabled or optOn)
            end
        end
    end
end)

syncUI()
applyESPSync()
local autoNotice = ""
pcall(function()
    if isfile and readfile and isfile("glupost_hub/configs/settings/autoload.txt") then
        local n = readfile("glupost_hub/configs/settings/autoload.txt"):match("^%s*(.-)%s*$")
        if n and n ~= "" and n ~= "none" then
            autoNotice = " (автоконфиг: " .. n .. ")"
        end
    end
end)
Library:Notify({ Title = "glupost hub", Description = VERSION .. " загружен" .. autoNotice, Time = 4 })
print("[glupost hub] " .. VERSION .. " загружен" .. autoNotice)
