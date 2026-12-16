-- FROST HUB (3D White Halo + Winter Visuals + Stretch + FOV + Dynamic FOV + Config)
local okAll, errAll = pcall(function()
    local Players = game:GetService("Players")
    local Lighting = game:GetService("Lighting")
    local TweenService = game:GetService("TweenService")
    local UIS = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local StarterGui = game:GetService("StarterGui")
    local SoundService = game:GetService("SoundService")
    local HttpService = game:GetService("HttpService")

    local LP = Players.LocalPlayer
    local Terrain = workspace:FindFirstChildOfClass("Terrain")
    local C, U = Color3.fromRGB, UDim2.new
    local cfgFile = "FrostHub_Cfg.json"
    local M1, T, MM = Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch, Enum.UserInputType.MouseMovement

    local okUi, guiParent = pcall(function()
        return (gethui and gethui()) or game:GetService("CoreGui")
    end)
    if not okUi or not guiParent then
        guiParent = LP:WaitForChild("PlayerGui")
    end

    for _, name in ipairs({ "DeltaAtmoV4", "WinterHubUI", "FrostHubUI" }) do
        local old = guiParent:FindFirstChild(name)
        if old then old:Destroy() end
    end
    if workspace:FindFirstChild("DeltaV4_SnowBox") then
        workspace.DeltaV4_SnowBox:Destroy()
    end
    if getgenv and getgenv().FrostHubStop then
        pcall(getgenv().FrostHubStop)
    end

    local function applyFont(obj, bold)
        obj.Font = Enum.Font.Roboto
        pcall(function()
            obj.FontFace = Font.new(
                "rbxasset://fonts/families/Montserrat.json",
                bold and Enum.FontWeight.Bold or Enum.FontWeight.Medium
            )
        end)
    end

    local function mk(cls, name, parent)
        local o = parent:FindFirstChild(name) or Instance.new(cls, parent)
        o.Name = name
        return o
    end

    local function corner(parent, sx, ox)
        Instance.new("UICorner", parent).CornerRadius = UDim.new(sx or 0, ox or 0)
    end

    -- Исходные настройки мира
    local origL = {
        ClockTime = Lighting.ClockTime,
        Brightness = Lighting.Brightness,
        Ambient = Lighting.Ambient,
        OutdoorAmbient = Lighting.OutdoorAmbient,
        ExposureCompensation = Lighting.ExposureCompensation,
        FogStart = Lighting.FogStart,
        FogEnd = Lighting.FogEnd,
        FogColor = Lighting.FogColor,
    }
    local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or mk("Atmosphere", "Frost_Atmo", Lighting)
    local origA = {
        Density = atmo.Density,
        Offset = atmo.Offset,
        Color = atmo.Color,
        Decay = atmo.Decay,
        Glare = atmo.Glare,
        Haze = atmo.Haze,
    }
    local origFOV = workspace.CurrentCamera and workspace.CurrentCamera.FieldOfView or 70

    local bloom = mk("BloomEffect", "Frost_Bloom", Lighting)
    local cc = mk("ColorCorrectionEffect", "Frost_CC", Lighting)
    local clouds = Terrain and (Terrain:FindFirstChildOfClass("Clouds") or mk("Clouds", "Frost_Clouds", Terrain))

    -- Коробка снега
    local pBox = Instance.new("Part", workspace)
    pBox.Name = "DeltaV4_SnowBox"
    pBox.Size = Vector3.new(28, 18, 28)
    pBox.Anchored, pBox.CanCollide, pBox.CanQuery, pBox.CanTouch, pBox.Transparency = true, false, false, false, 1

    local em = Instance.new("ParticleEmitter", pBox)
    em.LightEmission, em.LightInfluence, em.LockedToPart = 1, 0, false
    em.Color = ColorSequence.new(C(245, 250, 255), C(190, 225, 255))
    em.Size = NumberSequence.new(0.24, 0.12)
    em.Rate = 95
    em.Lifetime = NumberRange.new(2.5, 4.2)
    em.Speed = NumberRange.new(4, 7)
    em.Acceleration = Vector3.new(2.5, -8, 1)

    local ringColors = {
        { "Ледяной", C(125, 211, 252) },
        { "Белый", C(245, 250, 255) },
        { "Фиолетовый", C(167, 139, 250) },
        { "Бирюзовый", C(45, 212, 191) },
    }

    local st = {
        winter = true,
        wBr = 2.2,
        snow = true,
        trail = true,
        halo = true,
        rings = true,
        rSize = 8,
        rCol = 1,
        strOn = false,
        strVal = 0.75,
        fovOn = false,
        fovVal = 90,
        dynFov = true,
        dynMax = 20,
        bar = true,
        snd = true,
        afk = true,
    }

    -- Автозагрузка конфига
    pcall(function()
        if isfile and readfile and isfile(cfgFile) then
            local data = HttpService:JSONDecode(readfile(cfgFile))
            if type(data) == "table" then
                for k, v in pairs(data) do
                    if st[k] ~= nil then st[k] = v end
                end
            end
        end
    end)

    local charObjs, stateConn = {}, nil

    local function clearCharObjs()
        for _, v in ipairs(charObjs) do
            if v and v.Parent then v:Destroy() end
        end
        table.clear(charObjs)
    end

    -- 3 тонких кольца при прыжке
    local function spawnJumpRings(pos)
        local col = ringColors[st.rCol][2]
        for i = 1, 3 do
            task.delay((i - 1) * 0.08, function()
                local p = Instance.new("Part")
                p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.Transparency = true, false, false, false, 1
                p.Size, p.CFrame, p.Parent = Vector3.new(1.2, 0.05, 1.2), CFrame.new(pos), workspace

                local sg = Instance.new("SurfaceGui", p)
                sg.Face, sg.LightInfluence, sg.Brightness = Enum.NormalId.Top, 0, 2
                sg.SizingMode, sg.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(200, 200)

                local fr = Instance.new("Frame", sg)
                fr.Size, fr.Position, fr.BackgroundTransparency = U(0.9, 0, 0.9, 0), U(0.05, 0, 0.05, 0), 1
                corner(fr, 1, 0)

                local sk = Instance.new("UIStroke", fr)
                sk.Thickness, sk.Color, sk.Transparency = 3.5, col, 0.05

                local targetSize = st.rSize * (0.72 + i * 0.14)
                TweenService:Create(p, TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Size = Vector3.new(targetSize, 0.05, targetSize)
                }):Play()
                TweenService:Create(sk, TweenInfo.new(0.48, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
                    Transparency = 1
                }):Play()
                task.delay(0.52, function()
                    if p and p.Parent then p:Destroy() end
                end)
            end)
        end
    end

    -- Настоящий 3D-нимб из 16 неоновых сегментов
    local function create3DHalo(char, head)
        local model = Instance.new("Model", char)
        model.Name = "Frost_3DHalo"

        local centerCF = head.CFrame * CFrame.new(0, 1.32, 0)
        local radius = 0.92
        local segCount = 16

        local hubPart = Instance.new("Part", model)
        hubPart.Size = Vector3.new(0.1, 0.1, 0.1)
        hubPart.CFrame = centerCF
        hubPart.Transparency = 1
        hubPart.CanCollide, hubPart.CanQuery, hubPart.CanTouch, hubPart.Massless = false, false, false, true

        local light = Instance.new("PointLight", hubPart)
        light.Color = C(255, 255, 255)
        light.Range = 7
        light.Brightness = 0.7

        local headWeld = Instance.new("WeldConstraint", hubPart)
        headWeld.Part0, headWeld.Part1 = head, hubPart

        for i = 1, segCount do
            local ang = (i / segCount) * math.pi * 2
            local seg = Instance.new("Part", model)
            seg.Material = Enum.Material.Neon
            seg.Color = C(255, 255, 255)
            seg.Size = Vector3.new(0.065, 0.065, 0.39)
            seg.CFrame = centerCF * CFrame.new(math.cos(ang) * radius, 0, math.sin(ang) * radius) * CFrame.Angles(0, -ang, 0)
            seg.CanCollide, seg.CanQuery, seg.CanTouch, seg.Massless = false, false, false, true
            seg.CastShadow = false

            local w = Instance.new("WeldConstraint", seg)
            w.Part0, w.Part1 = hubPart, seg
        end

        table.insert(charObjs, model)
    end

    local function setupChar()
        clearCharObjs()
        if stateConn then stateConn:Disconnect(); stateConn = nil end
        local char = LP.Character
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and char:FindFirstChild("Head")
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if not root then return end

        if st.trail and st.winter then
            local a0 = Instance.new("Attachment", root); a0.Position = Vector3.new(0, 0.8, 0)
            local a1 = Instance.new("Attachment", root); a1.Position = Vector3.new(0, -0.8, 0)
            local tr = Instance.new("Trail", root)
            tr.Attachment0, tr.Attachment1, tr.LightEmission, tr.Lifetime = a0, a1, 1, 0.4
            tr.Color = ColorSequence.new(C(255, 255, 255), C(115, 205, 255))
            tr.Transparency = NumberSequence.new(0.15, 1)
            tr.WidthScale = NumberSequence.new(1, 0)
            table.insert(charObjs, a0)
            table.insert(charObjs, a1)
            table.insert(charObjs, tr)
        end

        if st.halo and head then
            create3DHalo(char, head)
        end

        if hum then
            stateConn = hum.StateChanged:Connect(function(_, new)
                if st.rings and (new == Enum.HumanoidStateType.Jumping or new == Enum.HumanoidStateType.Landed) and root.Parent then
                    spawnJumpRings(root.Position - Vector3.new(0, 2.7, 0))
                end
            end)
        end
    end

    local function applyWinter()
        st.winter = true
        Lighting.ClockTime = 11
        Lighting.Brightness = st.wBr
        Lighting.ExposureCompensation = 0.2 + (st.wBr - 2.2) * 0.15
        Lighting.Ambient, Lighting.OutdoorAmbient = C(150, 170, 200), C(190, 210, 240)
        Lighting.FogStart, Lighting.FogEnd, Lighting.FogColor = 35, 360, C(205, 224, 245)

        atmo.Density, atmo.Offset, atmo.Glare, atmo.Haze = 0.52, 0, 0.2, 10
        atmo.Color, atmo.Decay = C(205, 224, 245), C(205, 224, 245)

        bloom.Enabled, bloom.Intensity, bloom.Size, bloom.Threshold = true, 0.9, 28, 0.95
        cc.Enabled, cc.Brightness, cc.Contrast, cc.Saturation, cc.TintColor = true, 0.04, 0.12, 0.05, C(232, 245, 255)
        if clouds then
            clouds.Enabled, clouds.Cover, clouds.Density, clouds.Color = true, 0.9, 0.8, C(235, 245, 255)
        end
        em.Enabled = st.snow
        setupChar()
    end

    local function resetVisuals()
        st.winter = false
        for k, v in pairs(origL) do Lighting[k] = v end
        for k, v in pairs(origA) do atmo[k] = v end
        bloom.Enabled, cc.Enabled, em.Enabled = false, false, false
        setupChar()
    end

    -- Камера: FOV + Dynamic FOV + Stretch
    local curDyn = 0
    RunService:BindToRenderStep("FrostHub_Cam", Enum.RenderPriority.Camera.Value + 1, function()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local base = st.fovOn and st.fovVal or origFOV
        if st.dynFov then
            local rt = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
            local spd = rt and rt.Velocity.Magnitude or 0
            curDyn = curDyn + (math.clamp((spd - 17) * (st.dynMax / 36), 0, st.dynMax) - curDyn) * 0.12
            cam.FieldOfView = base + curDyn
        elseif st.fovOn then
            cam.FieldOfView = base
        end
        if st.strOn and st.strVal < 1 then
            cam.CFrame = cam.CFrame * CFrame.new(0, 0, 0, 1, 0, 0, 0, st.strVal, 0, 0, 0, 1)
        end
    end)

    local idleConn = LP.Idled:Connect(function()
        if st.afk then
            pcall(function()
                local vu = game:GetService("VirtualUser")
                vu:CaptureController()
                vu:ClickButton2(Vector2.new())
            end)
        end
    end)

    -- Интерфейс
    local gui = Instance.new("ScreenGui", guiParent)
    gui.Name, gui.ResetOnSpawn, gui.IgnoreGuiInset = "FrostHubUI", false, true

    local clickSnd = Instance.new("Sound", SoundService)
    clickSnd.SoundId, clickSnd.Volume = "rbxassetid://6895079853", 0.35
    local function clk()
        if st.snd then pcall(function() clickSnd:Play() end) end
    end

    local function drag(frame, handle)
        local dr, di, ds, sp
        handle.InputBegan:Connect(function(i)
            if i.UserInputType == M1 or i.UserInputType == T then
                dr, ds, sp = true, i.Position, frame.Position
                i.Changed:Connect(function()
                    if i.UserInputState == Enum.UserInputState.End then dr = false end
                end)
            end
        end)
        handle.InputChanged:Connect(function(i)
            if i.UserInputType == MM or i.UserInputType == T then di = i end
        end)
        UIS.InputChanged:Connect(function(i)
            if i == di and dr then
                local d = i.Position - ds
                frame.Position = U(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
            end
        end)
    end

    local gBar = Instance.new("TextLabel", gui)
    gBar.Size, gBar.Position = U(0, 220, 0, 26), U(0.5, -110, 0, 8)
    gBar.BackgroundColor3, gBar.BackgroundTransparency, gBar.Visible = C(11, 13, 19), 0.14, st.bar
    gBar.Text, gBar.TextColor3, gBar.TextSize = "00:00  •  60 FPS  •  -- ms", C(220, 236, 255), 11
    applyFont(gBar, true); corner(gBar, 1, 0)
    local gbs = Instance.new("UIStroke", gBar); gbs.Thickness, gbs.Transparency, gbs.Color = 1.2, 0.3, C(56, 189, 248)
    drag(gBar, gBar)

    local pill = Instance.new("TextButton", gui)
    pill.Size, pill.Position = U(0, 126, 0, 34), U(1, -142, 0.14, 0)
    pill.BackgroundColor3, pill.BackgroundTransparency = C(13, 15, 22), 0.08
    pill.Text, pill.TextColor3, pill.TextSize, pill.Visible = "FROST • 60 FPS", C(225, 240, 255), 12, false
    applyFont(pill, true); corner(pill, 1, 0)
    Instance.new("UIStroke", pill).Color = C(56, 189, 248)
    drag(pill, pill)

    local main = Instance.new("Frame", gui)
    main.Size, main.Position = U(0, 415, 0, 244), U(0.5, -207, 0.5, -122)
    main.BackgroundColor3, main.BackgroundTransparency, main.BorderSizePixel = C(11, 13, 19), 0.04, 0
    corner(main, 0, 16)
    local ms = Instance.new("UIStroke", main); ms.Thickness, ms.Transparency, ms.Color = 1.5, 0.2, C(255, 255, 255)
    Instance.new("UIGradient", ms).Color = ColorSequence.new(C(56, 189, 248), C(139, 92, 246))

    local side = Instance.new("Frame", main)
    side.Size, side.Position, side.BackgroundColor3, side.BorderSizePixel = U(0, 128, 1, -12), U(0, 6, 0, 6), C(17, 20, 30), 0
    corner(side, 0, 12); drag(main, side)

    local logo = Instance.new("TextLabel", side)
    logo.Size, logo.Position, logo.BackgroundTransparency = U(1, -16, 0, 24), U(0, 12, 0, 12), 1
    logo.Text, logo.TextColor3, logo.TextSize, logo.TextXAlignment = "FROST HUB", C(255, 255, 255), 16, Enum.TextXAlignment.Left
    applyFont(logo, true); Instance.new("UIGradient", logo).Color = ColorSequence.new(C(125, 211, 252), C(167, 139, 250))

    local sub = Instance.new("TextLabel", side)
    sub.Size, sub.Position, sub.BackgroundTransparency = U(1, -16, 0, 14), U(0, 12, 0, 34), 1
    sub.Text, sub.TextColor3, sub.TextSize, sub.TextXAlignment = "CLIENT EDITION", C(110, 125, 160), 10, Enum.TextXAlignment.Left
    applyFont(sub, true)

    local ind = Instance.new("Frame", side)
    ind.Size, ind.Position, ind.BackgroundColor3, ind.BorderSizePixel = U(0, 3, 0, 22), U(0, 4, 0, 68), C(56, 189, 248), 0
    corner(ind, 1, 0)

    local function sTab(t, y)
        local b = Instance.new("TextButton", side)
        b.Size, b.Position, b.BackgroundColor3, b.BackgroundTransparency = U(1, -16, 0, 34), U(0, 10, 0, y), C(26, 31, 46), 1
        b.Text, b.TextColor3, b.TextSize, b.TextXAlignment = t, C(145, 158, 190), 13, Enum.TextXAlignment.Left
        applyFont(b, true); corner(b, 0, 8)
        Instance.new("UIPadding", b).PaddingLeft = UDim.new(0, 10)
        return b
    end
    local bVis, bCom = sTab("◈  Визуал", 62), sTab("⚡  Комфорт", 102)
    bVis.BackgroundTransparency, bVis.TextColor3 = 0, C(240, 248, 255)

    local sLbl = Instance.new("TextLabel", side)
    sLbl.Size, sLbl.Position, sLbl.BackgroundColor3 = U(1, -16, 0, 26), U(0, 8, 1, -34), C(22, 26, 38)
    sLbl.Text, sLbl.TextColor3, sLbl.TextSize = "60 FPS • -- ms", C(140, 200, 255), 11
    applyFont(sLbl, true); corner(sLbl, 0, 7)

    local rH = Instance.new("Frame", main)
    rH.Size, rH.Position, rH.BackgroundTransparency = U(1, -146, 0, 34), U(0, 140, 0, 8), 1
    drag(main, rH)

    local pT = Instance.new("TextLabel", rH)
    pT.Size, pT.BackgroundTransparency = U(1, -36, 1, 0), 1
    pT.Text, pT.TextColor3, pT.TextSize, pT.TextXAlignment = "Зимняя атмосфера", C(235, 242, 255), 15, Enum.TextXAlignment.Left
    applyFont(pT, true)

    local mB = Instance.new("TextButton", rH)
    mB.Size, mB.Position, mB.BackgroundColor3 = U(0, 28, 0, 26), U(1, -28, 0.5, -13), C(24, 28, 42)
    mB.Text, mB.TextColor3, mB.TextSize = "—", C(185, 205, 240), 13
    applyFont(mB, true); corner(mB, 0, 7)
    mB.MouseButton1Click:Connect(function() clk(); main.Visible = false; pill.Visible = true end)
    pill.MouseButton1Click:Connect(function() clk(); pill.Visible = false; main.Visible = true end)

    local function mkPage(h)
        local f = Instance.new("ScrollingFrame", main)
        f.Size, f.Position, f.BackgroundTransparency, f.BorderSizePixel = U(1, -146, 1, -50), U(0, 140, 0, 44), 1, 0
        f.ScrollBarThickness, f.CanvasSize = 2, U(0, 0, 0, h)
        local l = Instance.new("UIListLayout", f)
        l.Padding, l.SortOrder = UDim.new(0, 7), Enum.SortOrder.LayoutOrder
        return f
    end
    local pgV, pgC = mkPage(440), mkPage(545)
    pgC.Visible = false

    local function selT(v)
        clk()
        pgV.Visible, pgC.Visible = v, not v
        pT.Text = v and "Зимняя атмосфера" or "Настройки комфорта"
        TweenService:Create(ind, TweenInfo.new(0.2), { Position = U(0, 4, 0, v and 68 or 108) }):Play()
        bVis.BackgroundTransparency = v and 0 or 1
        bVis.TextColor3 = v and C(240, 248, 255) or C(145, 158, 190)
        bCom.BackgroundTransparency = (not v) and 0 or 1
        bCom.TextColor3 = (not v) and C(240, 248, 255) or C(145, 158, 190)
    end
    bVis.MouseButton1Click:Connect(function() selT(true) end)
    bCom.MouseButton1Click:Connect(function() selT(false) end)

    local function sw(par, txt, def, ord, cb)
        local c = Instance.new("TextButton", par)
        c.Size, c.BackgroundColor3, c.Text, c.LayoutOrder = U(1, -4, 0, 38), C(18, 21, 31), "", ord
        corner(c, 0, 10)
        local l = Instance.new("TextLabel", c)
        l.Size, l.Position, l.BackgroundTransparency = U(1, -60, 1, 0), U(0, 12, 0, 0), 1
        l.Text, l.TextColor3, l.TextSize, l.TextXAlignment = txt, C(228, 236, 255), 13, Enum.TextXAlignment.Left
        applyFont(l, false)
        local tr = Instance.new("Frame", c)
        tr.Size, tr.Position = U(0, 38, 0, 20), U(1, -48, 0.5, -10)
        tr.BackgroundColor3 = def and C(56, 189, 248) or C(40, 45, 62)
        corner(tr, 1, 0)
        local kn = Instance.new("Frame", tr)
        kn.Size, kn.Position, kn.BackgroundColor3 = U(0, 14, 0, 14), def and U(1, -17, 0.5, -7) or U(0, 3, 0.5, -7), C(255, 255, 255)
        corner(kn, 1, 0)
        local v = def
        local function upd()
            TweenService:Create(tr, TweenInfo.new(0.16), { BackgroundColor3 = v and C(56, 189, 248) or C(40, 45, 62) }):Play()
            TweenService:Create(kn, TweenInfo.new(0.16), { Position = v and U(1, -17, 0.5, -7) or U(0, 3, 0.5, -7) }):Play()
        end
        c.MouseButton1Click:Connect(function() clk(); v = not v; upd(); cb(v) end)
        return function(nv) v = nv; upd() end
    end

    local function sl(par, txt, mn, mx, stp, iv, fmt, ord, cb)
        local c = Instance.new("Frame", par)
        c.Size, c.BackgroundColor3, c.LayoutOrder = U(1, 
