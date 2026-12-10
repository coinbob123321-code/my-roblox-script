-- Leo UI v20 — ВСЕ ФУНКЦИИ ВОЗВРАЩЕНЫ (ВинФарм удален)
-- Для: +1 Jump Keyboard Obbies | ASMR

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local TeleportService = game:GetService("TeleportService")

local LocalPlayer = Players.LocalPlayer or Players:WaitForChild("LocalPlayer", 10)
if not LocalPlayer then warn("[Leo] LocalPlayer не найден"); return end
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
if not PlayerGui then warn("[Leo] PlayerGui не найден"); return end
local Camera = Workspace.CurrentCamera

local old = PlayerGui:FindFirstChild("LeoUI")
if old then old:Destroy() end

local state = {
    esp = {enabled=false, box=false, name=false, health=false, distance=false, lines=false, teamCheck=true, maxDist=1000, boxColor=Color3.fromRGB(0,255,255), nameColor=Color3.fromRGB(255,255,255), lineColor=Color3.fromRGB(255,0,0), thickness=1},
    silent = {enabled=false, radius=150, hitbox="Head", moveCamera=true, autoKill=false, killDelay=0.5, wallCheck=false},
    speedEnabled=false, speedValue=16, jumpEnabled=false, jumpValue=50,
    fly={enabled=false, speed=60}, infJump=false, noclip=false,
    fun = {rgb=false, invert=false, blur=false, nightVision=false, spin=false, spinSpeed=15},
    connections={}
}
local flyConn, noclipConn, infJumpConn
local fovCircle, silentConn
local drawingESP = {}
local funConns = {}
local selectedPlayer = nil

local gui = Instance.new("ScreenGui")
gui.Name = "LeoUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.Parent = PlayerGui

-- ============================================================
-- Плавающая кнопка
-- ============================================================
local floatBtn = Instance.new("TextButton")
floatBtn.Size = UDim2.new(0, 46, 0, 46)
floatBtn.Position = UDim2.new(0, 14, 0.5, -23)
floatBtn.BackgroundColor3 = Color3.fromRGB(15, 8, 25)
floatBtn.Text = "L"
floatBtn.TextColor3 = Color3.fromRGB(180, 100, 255)
floatBtn.TextSize = 22
floatBtn.Font = Enum.Font.GothamBold
floatBtn.Parent = gui
Instance.new("UICorner", floatBtn).CornerRadius = UDim.new(1, 0)
local fStroke = Instance.new("UIStroke")
fStroke.Color = Color3.fromRGB(180, 100, 255)
fStroke.Thickness = 1.5
fStroke.Parent = floatBtn

-- ============================================================
-- Меню + анимированный фон
-- ============================================================
local menu = Instance.new("Frame")
menu.Size = UDim2.new(0, 340, 0, 320)
menu.Position = UDim2.new(0.5, -170, 0.5, -160)
menu.BackgroundColor3 = Color3.fromRGB(10, 5, 20)
menu.BorderSizePixel = 0
menu.Visible = false
menu.Active = true
menu.ClipsDescendants = true
menu.Parent = gui
Instance.new("UICorner", menu).CornerRadius = UDim.new(0, 12)
local mStroke = Instance.new("UIStroke")
mStroke.Color = Color3.fromRGB(100, 50, 150)
mStroke.Thickness = 1
mStroke.Parent = menu

local menuBg = Instance.new("Frame")
menuBg.Name = "MenuBG"
menuBg.Size = UDim2.new(1, 0, 1, 0)
menuBg.BackgroundColor3 = Color3.fromRGB(8, 4, 16)
menuBg.BorderSizePixel = 0
menuBg.ZIndex = 0
menuBg.Parent = menu
Instance.new("UICorner", menuBg).CornerRadius = UDim.new(0, 12)

local menuBgGrad = Instance.new("UIGradient")
menuBgGrad.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(15, 5, 35)),
    ColorSequenceKeypoint.new(0.35, Color3.fromRGB(45, 15, 80)),
    ColorSequenceKeypoint.new(0.6, Color3.fromRGB(25, 10, 50)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 4, 25)),
}
menuBgGrad.Parent = menuBg

local menuGlow = Instance.new("Frame")
menuGlow.Name = "MenuGlow"
menuGlow.Size = UDim2.new(1, 0, 1, 0)
menuGlow.BackgroundColor3 = Color3.fromRGB(180, 100, 255)
menuGlow.BackgroundTransparency = 0.88
menuGlow.BorderSizePixel = 0
menuGlow.ZIndex = 1
menuGlow.Parent = menu
Instance.new("UICorner", menuGlow).CornerRadius = UDim.new(0, 12)

local waves = {}
for i = 1, 4 do
    local wave = Instance.new("Frame")
    wave.Size = UDim2.new(1.5, 0, 0, 30)
    wave.Position = UDim2.new(-0.25, 0, (i - 1) * 0.25, 0)
    wave.BackgroundColor3 = Color3.fromRGB(140, 80, 255)
    wave.BackgroundTransparency = 0.9
    wave.BorderSizePixel = 0
    wave.Rotation = -8
    wave.ZIndex = 1
    wave.Parent = menuBg
    Instance.new("UICorner", wave).CornerRadius = UDim.new(1, 0)
    waves[#waves + 1] = {obj=wave, baseY=(i-1)*0.25, phase=math.random()*math.pi*2, speed=0.25+math.random()*0.35}
end

local menuParticles = {}
for i = 1, 18 do
    local dot = Instance.new("Frame")
    dot.Size = UDim2.new(0, math.random(2, 5), 0, math.random(2, 5))
    dot.Position = UDim2.new(math.random(), 0, math.random(), 0)
    dot.BackgroundColor3 = Color3.fromRGB(200, 140, 255)
    dot.BackgroundTransparency = math.random(45, 88) / 100
    dot.BorderSizePixel = 0
    dot.ZIndex = 2
    dot.Parent = menuBg
    Instance.new("UICorner", dot).CornerRadius = UDim.new(1, 0)
    menuParticles[#menuParticles + 1] = {
        obj=dot, speed=math.random(15,80)/1000, phase=math.random()*math.pi*2,
        baseX=dot.Position.X.Scale, wobble=0.02+math.random()*0.04
    }
end

local menuBgConn = RunService.RenderStepped:Connect(function(dt)
    if not menu.Visible then return end
    menuBgGrad.Rotation = (menuBgGrad.Rotation + dt * 25) % 360
    menuGlow.BackgroundTransparency = 0.82 + math.sin(tick() * 1.5) * 0.05
    for _, w in ipairs(waves) do
        if w.obj and w.obj.Parent then
            w.phase = w.phase + dt * w.speed
            w.obj.Position = UDim2.new(-0.25, 0, w.baseY + math.sin(w.phase)*0.08, 0)
            w.obj.Rotation = -8 + math.sin(w.phase * 0.7) * 6
        end
    end
    for _, p in ipairs(menuParticles) do
        if p.obj and p.obj.Parent then
            p.phase = p.phase + dt
            p.obj.Position = UDim2.new(math.clamp(p.baseX + math.sin(p.phase)*p.wobble, 0, 1), 0, (p.obj.Position.Y.Scale + p.speed) % 1, 0)
        end
    end
end)

local accent = Instance.new("Frame")
accent.Size = UDim2.new(1, 0, 0, 3)
accent.BackgroundColor3 = Color3.fromRGB(180, 100, 255)
accent.BorderSizePixel = 0
accent.ZIndex = 3
accent.Parent = menu
Instance.new("UICorner", accent).CornerRadius = UDim.new(0, 12)

local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 30)
topBar.Position = UDim2.new(0, 0, 0, 3)
topBar.BackgroundColor3 = Color3.fromRGB(20, 10, 35)
topBar.BackgroundTransparency = 0.2
topBar.ZIndex = 3
topBar.Parent = menu

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -50, 1, 0)
title.Position = UDim2.new(0, 10, 0, 0)
title.BackgroundTransparency = 1
title.Text = "LEO"
title.TextColor3 = Color3.fromRGB(180, 100, 255)
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 13
title.ZIndex = 4
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 20, 0, 20)
closeBtn.Position = UDim2.new(1, -26, 0, 5)
closeBtn.BackgroundColor3 = Color3.fromRGB(50, 15, 30)
closeBtn.Text = "X"
closeBtn.TextColor3 = Color3.fromRGB(255, 80, 120)
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 10
closeBtn.ZIndex = 4
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 4)

local tabsFrame = Instance.new("Frame")
tabsFrame.Size = UDim2.new(0, 90, 1, -33)
tabsFrame.Position = UDim2.new(0, 0, 0, 33)
tabsFrame.BackgroundColor3 = Color3.fromRGB(16, 8, 30)
tabsFrame.BackgroundTransparency = 0.4
tabsFrame.ZIndex = 3
tabsFrame.Parent = menu

local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, -90, 1, -33)
content.Position = UDim2.new(0, 90, 0, 33)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 2
content.ScrollBarImageColor3 = Color3.fromRGB(180, 100, 255)
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.ZIndex = 3
content.Parent = menu
local contentPad = Instance.new("UIPadding")
contentPad.PaddingTop = UDim.new(0, 5)
contentPad.PaddingLeft = UDim.new(0, 6)
contentPad.PaddingRight = UDim.new(0, 6)
contentPad.Parent = content

local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 2)
layout.Parent = content

local function clearContent()
    for _, c in ipairs(content:GetChildren()) do
        if c:IsA("Frame") or c:IsA("TextLabel") or c:IsA("TextButton") then c:Destroy() end
    end
    content.CanvasSize = UDim2.new(0, 0, 0, 0)
end

local function updateCanvas()
    content.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 10)
end

local function addBtn(text, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 24)
    b.BackgroundColor3 = Color3.fromRGB(25, 15, 45)
    b.Text = text
    b.TextColor3 = Color3.fromRGB(220, 200, 240)
    b.Font = Enum.Font.Gotham
    b.TextSize = 10
    b.ZIndex = 4
    b.Parent = content
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
    b.MouseButton1Click:Connect(cb)
    updateCanvas()
    return b
end

local function addToggle(text, default, cb)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 24)
    holder.BackgroundColor3 = Color3.fromRGB(25, 15, 45)
    holder.ZIndex = 4
    holder.Parent = content
    Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 4)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -40, 1, 0); lbl.Position = UDim2.new(0, 8, 0, 0)
    lbl.BackgroundTransparency = 1; lbl.Text = text; lbl.TextColor3 = Color3.fromRGB(220, 200, 240)
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Font = Enum.Font.Gotham; lbl.TextSize = 10; lbl.ZIndex = 4; lbl.Parent = holder
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 28, 0, 14); btn.Position = UDim2.new(1, -34, 0.5, -7)
    btn.BackgroundColor3 = default and Color3.fromRGB(180, 100, 255) or Color3.fromRGB(50, 30, 80)
    btn.Text = ""; btn.ZIndex = 4; btn.Parent = holder
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 7)
    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 10, 0, 10)
    knob.Position = default and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)
    knob.BackgroundColor3 = Color3.fromRGB(240, 240, 240); knob.ZIndex = 4; knob.Parent = btn
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)
    local on = default
    btn.MouseButton1Click:Connect(function()
        on = not on
        btn.BackgroundColor3 = on and Color3.fromRGB(180, 100, 255) or Color3.fromRGB(50, 30, 80)
        knob.Position = on and UDim2.new(1, -12, 0.5, -5) or UDim2.new(0, 2, 0.5, -5)
        cb(on)
    end)
    updateCanvas()
end

local function addSlider(text, min, max, default, cb)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 34); holder.BackgroundColor3 = Color3.fromRGB(25, 15, 45)
    holder.ZIndex = 4; holder.Parent = content
    Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 4)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -16, 0, 16); lbl.Position = UDim2.new(0, 8, 0, 2)
    lbl.BackgroundTransparency = 1; lbl.Text = text..": "..default
    lbl.TextColor3 = Color3.fromRGB(220, 200, 240); lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.Gotham; lbl.TextSize = 10; lbl.ZIndex = 4; lbl.Parent = holder
    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -16, 0, 4); bar.Position = UDim2.new(0, 8, 0, 22)
    bar.BackgroundColor3 = Color3.fromRGB(50, 30, 80); bar.ZIndex = 4; bar.Parent = holder
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)
    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((default-min)/(max-min), 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(180, 100, 255); fill.ZIndex = 4; fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)
    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local moving = true
            local function update(x)
                local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
                local v = math.floor(min + (max - min) * rel)
                fill.Size = UDim2.new(rel, 0, 1, 0)
                lbl.Text = text..": "..v
                cb(v)
            end
            update(input.Position.X)
            local c1 = UserInputService.InputChanged:Connect(function(i)
                if moving and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then update(i.Position.X) end
            end)
            local c2
            c2 = UserInputService.InputEnded:Connect(function(i)
                if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
                    moving = false; c1:Disconnect(); c2:Disconnect()
                end
            end)
        end
    end)
    updateCanvas()
end

local function addDropdown(text, options, cb)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 24); holder.BackgroundColor3 = Color3.fromRGB(25, 15, 45)
    holder.ZIndex = 4; holder.Parent = content
    Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 4)
    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -16, 1, 0); btn.Position = UDim2.new(0, 8, 0, 0)
    btn.BackgroundTransparency = 1; btn.Text = text..": "..options[1]
    btn.TextColor3 = Color3.fromRGB(220, 200, 240); btn.Font = Enum.Font.Gotham
    btn.TextSize = 10; btn.TextXAlignment = Enum.TextXAlignment.Left; btn.ZIndex = 4; btn.Parent = holder
    local idx = 1
    btn.MouseButton1Click:Connect(function()
        idx = idx % #options + 1
        btn.Text = text..": "..options[idx]
        cb(options[idx])
    end)
    updateCanvas()
end

-- ============================================================
-- Drawing ESP
-- ============================================================
local function createDrawingESP(player)
    if player == LocalPlayer or drawingESP[player] then return end
    drawingESP[player] = {
        box=Drawing.new("Square"), name=Drawing.new("Text"),
        healthBg=Drawing.new("Square"), healthFill=Drawing.new("Square"),
        distance=Drawing.new("Text"), line=Drawing.new("Line"),
    }
end
local function removeDrawingESP(player)
    if drawingESP[player] then
        for _, v in pairs(drawingESP[player]) do if v and v.Remove then v:Remove() end end
        drawingESP[player] = nil
    end
end

local function updateDrawingESP()
    local vp = Camera.ViewportSize
    local origin = Vector2.new(vp.X / 2, vp.Y)
    for player, d in pairs(drawingESP) do
        if player == LocalPlayer or not state.esp.enabled then
            for _, v in pairs(d) do if v then v.Visible = false end end
            continue
        end
        local char = player.Character
        if not char then for _, v in pairs(d) do if v then v.Visible = false end end; continue end
        local hrp = char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then for _, v in pairs(d) do if v then v.Visible = false end end; continue end
        if state.esp.teamCheck and player.Team == LocalPlayer.Team and player.Team ~= nil then
            for _, v in pairs(d) do if v then v.Visible = false end end; continue
        end
        local dist = (Camera.CFrame.Position - hrp.Position).Magnitude
        if dist > state.esp.maxDist then for _, v in pairs(d) do if v then v.Visible = false end end; continue end
        local sp, on = Camera:WorldToViewportPoint(hrp.Position)
        if not on then for _, v in pairs(d) do if v then v.Visible = false end end; continue end
        local hp, hon = Camera:WorldToViewportPoint(hrp.Position + Vector3.new(0, 3, 0))
        if not hon then for _, v in pairs(d) do if v then v.Visible = false end end; continue end
        local h = math.abs(hp.Y - sp.Y); local w = h * 0.6
        local x = sp.X - w / 2; local y = sp.Y - h / 2
        d.box.Visible = state.esp.box
        d.box.Size = Vector2.new(w, h); d.box.Position = Vector2.new(x, y)
        d.box.Color = state.esp.boxColor; d.box.Thickness = state.esp.thickness
        d.name.Visible = state.esp.name
        d.name.Text = player.Name; d.name.Position = Vector2.new(sp.X, y - 18)
        d.name.Color = state.esp.nameColor; d.name.Size = 14; d.name.Center = true; d.name.Outline = true
        d.healthBg.Visible = state.esp.health; d.healthFill.Visible = state.esp.health
        local hpVal = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        d.healthBg.Size = Vector2.new(3, h); d.healthBg.Position = Vector2.new(x - 6, y)
        d.healthBg.Color = Color3.fromRGB(30, 30, 30); d.healthBg.Filled = true
        d.healthFill.Size = Vector2.new(3, h * hpVal); d.healthFill.Position = Vector2.new(x - 6, y + h - h * hpVal)
        d.healthFill.Color = Color3.fromRGB(255 * (1 - hpVal), 255 * hpVal, 0); d.healthFill.Filled = true
        d.distance.Visible = state.esp.distance
        d.distance.Text = math.floor(dist).."м"; d.distance.Position = Vector2.new(sp.X, y + h + 4)
        d.distance.Color = state.esp.boxColor; d.distance.Size = 12; d.distance.Center = true; d.distance.Outline = true
        d.line.Visible = state.esp.lines
        d.line.From = origin; d.line.To = Vector2.new(sp.X, sp.Y)
        d.line.Color = state.esp.lineColor; d.line.Thickness = 1.5; d.line.Transparency = 0.25
    end
end

-- ============================================================
-- FOV & Silent
-- ============================================================
local function createFOVCircle()
    if fovCircle then fovCircle:Destroy() end
    fovCircle = Instance.new("Frame")
    fovCircle.Size = UDim2.new(0, 0, 0, 0)
    fovCircle.Position = UDim2.new(0.5, 0, 0.5, 0)
    fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
    fovCircle.BackgroundTransparency = 1
    fovCircle.BorderSizePixel = 2
    fovCircle.BorderColor3 = Color3.fromRGB(180, 100, 255)
    fovCircle.ZIndex = 1
    fovCircle.Parent = gui
    Instance.new("UICorner", fovCircle).CornerRadius = UDim.new(1, 0)
end
local function updateFOVCircle()
    if not fovCircle then return end
    if state.silent.enabled then
        local r = state.silent.radius
        fovCircle.Size = UDim2.new(0, r * 2, 0, r * 2)
        fovCircle.Visible = true
    else fovCircle.Visible = false end
end
createFOVCircle()

local function startSilent()
    if silentConn then silentConn:Disconnect() end
    silentConn = RunService.RenderStepped:Connect(function()
        if not state.silent.enabled then return end
        local best, bestD, bestPlayer = nil, state.silent.radius, nil
        local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)
        for _, p in ipairs(Players:GetPlayers()) do
            if p == LocalPlayer then continue end
            if state.esp.teamCheck and p.Team == LocalPlayer.Team and p.Team ~= nil then continue end
            local ch = p.Character
            if not ch or ch == LocalPlayer.Character then continue end
            local part = ch:FindFirstChild(state.silent.hitbox) or ch:FindFirstChild("Head")
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if not part or not hum or hum.Health <= 0 then continue end
            if state.silent.wallCheck then
                local ray = Ray.new(Camera.CFrame.Position, (part.Position - Camera.CFrame.Position).Unit * 500)
                local hit = Workspace:FindPartOnRayWithIgnoreList(ray, {LocalPlayer.Character, Camera, part})
                if hit then continue end
            end
            local sp, on = Camera:WorldToViewportPoint(part.Position)
            if not on then continue end
            local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
            if d < bestD then best, bestD, bestPlayer = part, d, p end
        end
        if best then
            if state.silent.moveCamera then Camera.CFrame = CFrame.new(Camera.CFrame.Position, best.Position) end
            if state.silent.autoKill and bestPlayer then
                local hum = bestPlayer.Character and bestPlayer.Character:FindFirstChildOfClass("Humanoid")
                if hum then task.delay(state.silent.killDelay, function() if hum and hum.Health > 0 then hum.Health = 0 end end) end
            end
        end
    end)
end

-- ============================================================
-- ВКЛАДКИ
-- ============================================================
local tabOrder = {"ESP", "Сайлент", "Игрок", "ТП", "Приколы", "Мир", "Разное"}
local tabBuilders, tabButtons = {}, {}

local function selectTab(name)
    for _, b in pairs(tabButtons) do
        b.BackgroundColor3 = Color3.fromRGB(25, 15, 45)
        b.TextColor3 = Color3.fromRGB(150, 120, 180)
    end
    if tabButtons[name] then
        tabButtons[name].BackgroundColor3 = Color3.fromRGB(60, 30, 100)
        tabButtons[name].TextColor3 = Color3.fromRGB(180, 100, 255)
    end
    clearContent()
    if tabBuilders[name] then tabBuilders[name]() end
    updateCanvas()
end

for i, name in ipairs(tabOrder) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 26); b.Position = UDim2.new(0, 0, 0, (i - 1) * 28)
    b.BackgroundColor3 = Color3.fromRGB(25, 15, 45); b.Text = name
    b.TextColor3 = Color3.fromRGB(150, 120, 180); b.Font = Enum.Font.Gotham; b.TextSize = 10
    b.ZIndex = 4; b.Parent = tabsFrame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 4)
    b.MouseButton1Click:Connect(function() selectTab(name) end)
    tabButtons[name] = b
end

-- ===== ESP =====
tabBuilders["ESP"] = function()
    addToggle("ESP ВКЛ", false, function(v)
        state.esp.enabled = v
        if v then for _, p in ipairs(Players:GetPlayers()) do createDrawingESP(p) end
        else for p, _ in pairs(drawingESP) do removeDrawingESP(p) end end
    end)
    addToggle("Бокс", false, function(v) state.esp.box = v end)
    addToggle("Имя", false, function(v) state.esp.name = v end)
    addToggle("Здоровье", false, function(v) state.esp.health = v end)
    addToggle("Дистанция", false, function(v) state.esp.distance = v end)
    addToggle("Линии (красные)", false, function(v) state.esp.lines = v end)
    addToggle("Проверка команды", true, function(v) state.esp.teamCheck = v end)
    addSlider("Макс. дистанция", 100, 5000, 1000, function(v) state.esp.maxDist = v end)
end

-- ===== САЙЛЕНТ =====
tabBuilders["Сайлент"] = function()
    addToggle("Сайлент-аим", false, function(v)
        state.silent.enabled = v
        updateFOVCircle()
        if v then startSilent() elseif silentConn then silentConn:Disconnect(); silentConn = nil end
    end)
    addSlider("Радиус FOV", 50, 500, 150, function(v) state.silent.radius = v; updateFOVCircle() end)
    addDropdown("Хитбокс", {"Head", "HumanoidRootPart", "UpperTorso", "LowerTorso"}, function(v) state.silent.hitbox = v end)
    addToggle("Двигать камеру", true, function(v) state.silent.moveCamera = v end)
    addToggle("Авто-убийство", false, function(v) state.silent.autoKill = v end)
    addSlider("Задержка убийства", 0.1, 2, 0.5, function(v) state.silent.killDelay = v end)
    addToggle("Сквозь стены", false, function(v) state.silent.wallCheck = v end)
end

-- ===== ИГРОК =====
tabBuilders["Игрок"] = function()
    addToggle("Скорость ВКЛ", false, function(v)
        state.speedEnabled = v
        local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if h then h.WalkSpeed = v and state.speedValue or 16 end
    end)
    addSlider("Скорость", 16, 1000, 16, function(v)
        state.speedValue = v
        if state.speedEnabled then
            local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if h then h.WalkSpeed = v end
        end
    end)
    addToggle("Прыжок ВКЛ", false, function(v)
        state.jumpEnabled = v
        local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if h then h.UseJumpPower = true; h.JumpPower = v and state.jumpValue or 50 end
    end)
    addSlider("Прыжок", 50, 500, 50, function(v)
        state.jumpValue = v
        if state.jumpEnabled then
            local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if h then h.UseJumpPower = true; h.JumpPower = v end
        end
    end)
    addToggle("Бесконечный прыжок", false, function(v)
        state.infJump = v
        if v then
            if infJumpConn then infJumpConn:Disconnect() end
            infJumpConn = UserInputService.JumpRequest:Connect(function()
                local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
            end)
        elseif infJumpConn then infJumpConn:Disconnect(); infJumpConn = nil end
    end)
    addToggle("Ноклип", false, function(v)
        state.noclip = v
        if v then
            if noclipConn then noclipConn:Disconnect() end
            noclipConn = RunService.Stepped:Connect(function()
                local ch = LocalPlayer.Character
                if ch then for _, p in ipairs(ch:GetDescendants()) do
                    if p:IsA("BasePart") then p.CanCollide = false end
                end end
            end)
        elseif noclipConn then noclipConn:Disconnect(); noclipConn = nil end
    end)
    addToggle("Полёт", false, function(v)
        state.fly.enabled = v
        local ch = LocalPlayer.Character
        if v then
            if not ch then return end
            local hrp = ch:FindFirstChild("HumanoidRootPart")
            if not hrp then return end
            local hum = ch:FindFirstChildOfClass("Humanoid")
            if hum then hum.PlatformStand = true end
            local bv = Instance.new("BodyVelocity")
            bv.Name = "LeoFlyBV"; bv.MaxForce = Vector3.new(1e6, 1e6, 1e6); bv.Velocity = Vector3.zero; bv.Parent = hrp
            local bg = Instance.new("BodyGyro")
            bg.Name = "LeoFlyBG"; bg.MaxTorque = Vector3.new(1e6, 1e6, 1e6); bg.P = 2000; bg.D = 200; bg.Parent = hrp
            if flyConn then flyConn:Disconnect() end
            flyConn = RunService.RenderStepped:Connect(function()
                if not state.fly.enabled then return end
                local cam = Workspace.CurrentCamera
                local move = Vector3.zero
                local UIS = UserInputService
                if UIS:IsKeyDown(Enum.KeyCode.W) then move = move + cam.CFrame.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.S) then move = move - cam.CFrame.LookVector end
                if UIS:IsKeyDown(Enum.KeyCode.A) then move = move - cam.CFrame.RightVector end
                if UIS:IsKeyDown(Enum.KeyCode.D) then move = move + cam.CFrame.RightVector end
                if UIS:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
                if UIS:IsKeyDown(Enum.KeyCode.LeftShift) then move = move - Vector3.new(0, 1, 0) end
                if move.Magnitude > 0 then move = move.Unit * state.fly.speed end
                bv.Velocity = move
                bg.CFrame = CFrame.new(hrp.Position) * cam.CFrame.Rotation
            end)
        else
            if flyConn then flyConn:Disconnect(); flyConn = nil end
            if ch then
                local hrp = ch:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local bv = hrp:FindFirstChild("LeoFlyBV"); if bv then bv:Destroy() end
                    local bg = hrp:FindFirstChild("LeoFlyBG"); if bg then bg:Destroy() end
                end
                local hum = ch:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.PlatformStand = false
                    hum.WalkSpeed = state.speedEnabled and state.speedValue or 16
                    hum.JumpPower = state.jumpEnabled and state.jumpValue or 50
                end
            end
        end
    end)
    addSlider("Скорость полёта", 10, 300, 60, function(v) state.fly.speed = v end)
end

-- ===== ТП =====
tabBuilders["ТП"] = function()
    for _, p in ipairs(Players:GetPlayers()) do
        if p == LocalPlayer then continue end
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 26); row.BackgroundColor3 = Color3.fromRGB(25, 15, 45)
        row.ZIndex = 4; row.Parent = content
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 4)
        local nameBtn = Instance.new("TextButton")
        nameBtn.Size = UDim2.new(1, -50, 1, 0); nameBtn.Position = UDim2.new(0, 6, 0, 0)
        nameBtn.BackgroundTransparency = 1; nameBtn.Text = p.Name
        nameBtn.TextColor3 = Color3.fromRGB(220, 200, 240); nameBtn.TextXAlignment = Enum.TextXAlignment.Left
        nameBtn.Font = Enum.Font.Gotham; nameBtn.TextSize = 10; nameBtn.ZIndex = 4; nameBtn.Parent = row
        local tpBtn = Instance.new("TextButton")
        tpBtn.Size = UDim2.new(0, 36, 0, 20); tpBtn.Position = UDim2.new(1, -42, 0.5, -10)
        tpBtn.BackgroundColor3 = Color3.fromRGB(40, 80, 50)
        tpBtn.Text = "→"; tpBtn.TextColor3 = Color3.fromRGB(100, 255, 150)
        tpBtn.Font = Enum.Font.GothamBold; tpBtn.TextSize = 12; tpBtn.ZIndex = 4; tpBtn.Parent = row
        Instance.new("UICorner", tpBtn).CornerRadius = UDim.new(0, 4)
        tpBtn.MouseButton1Click:Connect(function()
            local hrp = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
            local myHrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
            if hrp and myHrp then myHrp.CFrame = hrp.CFrame + Vector3.new(0, 3, 0) end
        end)
    end
    updateCanvas()
end

-- ===== ПРИКОЛЫ =====
tabBuilders["Приколы"] = function()
    addToggle("RGB освещение", false, function(v)
        state.fun.rgb = v
        if v then
            if funConns.rgb then funConns.rgb:Disconnect() end
            funConns.rgb = RunService.RenderStepped:Connect(function()
                if not state.fun.rgb then return end
                local hue = tick() % 1
                Lighting.Ambient = Color3.fromHSV(hue, 0.5, 1)
                Lighting.OutdoorAmbient = Color3.fromHSV(hue, 0.5, 0.8)
            end)
        else
            if funConns.rgb then funConns.rgb:Disconnect(); funConns.rgb = nil end
            Lighting.Ambient = Color3.fromRGB(70, 70, 70)
            Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
        end
    end)
    addToggle("Инверсия", false, function(v)
        state.fun.invert = v
        if v then
            local cc = Instance.new("ColorCorrectionEffect")
            cc.Saturation = -1; cc.Contrast = 1.5; cc.Name = "LeoInvert"; cc.Parent = Lighting
        else
            local cc = Lighting:FindFirstChild("LeoInvert"); if cc then cc:Destroy() end
        end
    end)
    addToggle("Размытие", false, function(v)
        state.fun.blur = v
        if v then
            local blur = Instance.new("BlurEffect")
            blur.Size = 20; blur.Name = "LeoBlur"; blur.Parent = Lighting
        else
            local blur = Lighting:FindFirstChild("LeoBlur"); if blur then blur:Destroy() end
        end
    end)
    addToggle("Ночное видение", false, function(v)
        state.fun.nightVision = v
        if v then
            local cc = Instance.new("ColorCorrectionEffect")
            cc.TintColor = Color3.fromRGB(0, 255, 0)
            cc.Brightness = 0.2; cc.Name = "LeoNV"; cc.Parent = Lighting
        else
            local cc = Lighting:FindFirstChild("LeoNV"); if cc then cc:Destroy() end
        end
    end)
    addToggle("Бесконечный поворот", false, function(v)
        state.fun.spin = v
        if v then
            if funConns.spin then funConns.spin:Disconnect() end
            funConns.spin = RunService.RenderStepped:Connect(function()
                if not state.fun.spin then return end
                local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if hrp then hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(state.fun.spinSpeed), 0) end
            end)
        else
            if funConns.spin then funConns.spin:Disconnect(); funConns.spin = nil end
        end
    end)
    addSlider("Скорость поворота", 5, 60, 15, function(v) state.fun.spinSpeed = v end)
    addBtn("Подбросить себя", function()
        local hrp = LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then hrp.Velocity = Vector3.new(0, 300, 0) end
    end)
    addBtn("Рандомный FOV", function() Camera.FieldOfView = math.random(20, 120) end)
    addBtn("Сброс FOV", function() Camera.FieldOfView = 70 end)
    addBtn("Сброс всех приколов", function()
        state.fun.rgb = false; state.fun.invert = false; state.fun.blur = false
        state.fun.nightVision = false; state.fun.spin = false
        for _, c in pairs(funConns) do pcall(function() c:Disconnect() end) end
        funConns = {}
        for _, name in ipairs({"LeoInvert", "LeoBlur", "LeoNV"}) do
            local e = Lighting:FindFirstChild(name); if e then e:Destroy() end
        end
        Lighting.Ambient = Color3.fromRGB(70, 70, 70)
        Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
        Camera.FieldOfView = 70
    end)
end

-- ===== МИР =====
tabBuilders["Мир"] = function()
    addBtn("Полная яркость", function()
        Lighting.Ambient = Color3.fromRGB(255, 255, 255)
        Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
        Lighting.Brightness = 2; Lighting.ClockTime = 12; Lighting.FogEnd = 100000
    end)
    addBtn("Ночное зрение (мир)", function()
        Lighting.Ambient = Color3.fromRGB(80, 80, 80)
        Lighting.Brightness = 0.5; Lighting.ClockTime = 0
    end)
    addBtn("Убрать туман", function() Lighting.FogEnd = 100000 end)
    addBtn("Сброс", function()
        Lighting.Ambient = Color3.fromRGB(70, 70, 70)
        Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
        Lighting.Brightness = 2; Lighting.ClockTime = 14; Lighting.FogEnd = 1000
    end)
end

-- ===== РАЗНОЕ =====
tabBuilders["Разное"] = function()
    addBtn("Перезайти на сервер", function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    addBtn("Копировать JobId", function() if setclipboard then setclipboard(game.JobId) end end)
    addBtn("Копировать PlaceId", function() if setclipboard then setclipboard(tostring(game.PlaceId)) end end)
    addBtn("Убить себя", function()
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.Health = 0 end
    end)
    addBtn("Сбросить соединения", function()
        for _, c in ipairs(state.connections) do pcall(function() c:Disconnect() end) end
        state.connections = {}
    end)
    addBtn("Выгрузить UI", function()
        if menuBgConn then menuBgConn:Disconnect() end
        gui:Destroy()
    end)
end

selectTab("ESP")

-- ============================================================
-- События
-- ============================================================
Players.PlayerAdded:Connect(function(p) if state.esp.enabled then createDrawingESP(p) end end)
Players.PlayerRemoving:Connect(removeDrawingESP)
for _, p in ipairs(Players:GetPlayers()) do if state.esp.enabled then createDrawingESP(p) end end

RunService.RenderStepped:Connect(function()
    updateDrawingESP()
    updateFOVCircle()
end)

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    local h = char:FindFirstChildOfClass("Humanoid")
    if h then
        h.WalkSpeed = state.speedEnabled and state.speedValue or 16
        h.UseJumpPower = true
        h.JumpPower = state.jumpEnabled and state.jumpValue or 50
    end
end)

local function drag(frame, area)
    local dragging, ds, sp
    area.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true; ds = i.Position; sp = frame.Position
            i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dragging = false end end)
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - ds
            frame.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
        end
    end)
end
drag(floatBtn, floatBtn)
drag(menu, topBar)

floatBtn.MouseButton1Click:Connect(function() menu.Visible = not menu.Visible end)
closeBtn.MouseButton1Click:Connect(function() menu.Visible = false end)

print("Leo UI v20 загружен. ВинФарм удален, все остальные функции на месте. 6767, baby.")
