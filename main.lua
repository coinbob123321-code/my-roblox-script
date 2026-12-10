-- Leo UI v28 — Рабочие настройки цвета/неона + названия вкладок
-- Для: +1 Jump Keyboard Obbies | ASMR

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local TeleportService = game:GetService("TeleportService")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer or Players:WaitForChild("LocalPlayer", 10)
if not LocalPlayer then warn("[Leo] LocalPlayer не найден"); return end
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
if not PlayerGui then warn("[Leo] PlayerGui не найден"); return end
local Camera = Workspace.CurrentCamera

local old = PlayerGui:FindFirstChild("LeoUI")
if old then old:Destroy() end

-- ============================================================
-- STATE
-- ============================================================
local state = {
    esp = {
        enabled=false, box=false, name=false, health=false, distance=false, lines=false,
        teamCheck=true, maxDist=1000,
        boxColor=Color3.fromRGB(0,255,255), nameColor=Color3.fromRGB(255,255,255), lineColor=Color3.fromRGB(255,0,0),
        thickness=1
    },
    silent = {
        enabled=false, radius=150, hitbox="Head", moveCamera=true, autoKill=false,
        killDelay=0.5, wallCheck=false, showCircle=true, maxDist=500
    },
    speedEnabled=false, speedValue=16, jumpEnabled=false, jumpValue=50,
    fly={enabled=false, speed=60}, infJump=false, noclip=false,
    fun = {rgb=false, invert=false, blur=false, nightVision=false, spin=false, spinSpeed=15},
    settings = {accent = "Красный", neon = false},
    connections={}
}
local flyConn, noclipConn, infJumpConn
local silentConn
local drawingESP = {}
local funConns = {}

-- ============================================================
-- ACCENTS
-- ============================================================
local ACCENTS = {
    ["Красный"] = Color3.fromRGB(255, 55, 85),
    ["Синий"] = Color3.fromRGB(60, 130, 255),
    ["Зелёный"] = Color3.fromRGB(60, 220, 130),
    ["Фиолетовый"] = Color3.fromRGB(180, 80, 255),
    ["Оранжевый"] = Color3.fromRGB(255, 140, 50),
    ["Голубой"] = Color3.fromRGB(60, 220, 255),
    ["Розовый"] = Color3.fromRGB(255, 100, 180),
    ["Белый"] = Color3.fromRGB(240, 240, 240),
}

local Theme = {
    bg = Color3.fromRGB(14, 14, 18),
    bg2 = Color3.fromRGB(20, 20, 26),
    bg3 = Color3.fromRGB(28, 28, 36),
    bgHover = Color3.fromRGB(38, 38, 48),
    accent = ACCENTS["Красный"],
    text = Color3.fromRGB(240, 240, 248),
    textDim = Color3.fromRGB(130, 130, 155),
    success = Color3.fromRGB(55, 220, 130),
    stroke = Color3.fromRGB(44, 44, 56),
    knob = Color3.fromRGB(255, 255, 255),
}

-- Регистры ссылок на элементы для перекраски
local UIRefs = {
    toggles = {},     -- {btn = , knob = }
    sliders = {},     -- {fill = , knob = }
    tabs = {},        -- все кнопки вкладок
}

-- ============================================================
-- APPLY ACCENT / NEON
-- ============================================================
local function applyAccentToAll()
    local a = Theme.accent
    -- float button
    if floatBtn then floatBtn.TextColor3 = a; fStroke.Color = a end
    -- top bar accent line
    if accentBar then accentBar.BackgroundColor3 = a end
    -- close button text
    if closeBtn then closeBtn.TextColor3 = a end
    -- scrollbar
    if content then content.ScrollBarImageColor3 = a end
    -- tabs active
    for name, b in pairs(tabButtons) do
        if b:GetAttribute("active") then
            b.BackgroundColor3 = a
        end
    end
    -- toggles
    for _, ref in ipairs(UIRefs.toggles) do
        if ref.btn and ref.on then
            ref.btn.BackgroundColor3 = a
        end
    end
    -- sliders
    for _, ref in ipairs(UIRefs.sliders) do
        if ref.fill then ref.fill.BackgroundColor3 = a end
    end
    -- FOV
    if fovDrawing then fovDrawing.Color = a end
    if fovDrawing2 then fovDrawing2.Color = a end
end

local function applyNeon()
    if state.settings.neon then
        mStroke.Color = Theme.accent
        mStroke.Thickness = 2
        fStroke.Color = Theme.accent
        fStroke.Thickness = 3
    else
        mStroke.Color = Theme.stroke
        mStroke.Thickness = 1
        fStroke.Color = Theme.accent
        fStroke.Thickness = 2
    end
end

local function setAccent(name)
    if ACCENTS[name] then
        Theme.accent = ACCENTS[name]
        state.settings.accent = name
        applyAccentToAll()
        applyNeon()
    end
end

-- ============================================================
-- GUI ROOT
-- ============================================================
local gui = Instance.new("ScreenGui")
gui.Name = "LeoUI"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 999999
gui.Parent = PlayerGui

-- ============================================================
-- FLOAT BUTTON
-- ============================================================
local floatBtn = Instance.new("TextButton")
floatBtn.Size = UDim2.new(0, 46, 0, 46)
floatBtn.Position = UDim2.new(0, 16, 0.5, -23)
floatBtn.BackgroundColor3 = Theme.bg2
floatBtn.Text = "L"
floatBtn.TextColor3 = Theme.accent
floatBtn.TextSize = 22
floatBtn.Font = Enum.Font.GothamBold
floatBtn.AutoButtonColor = false
floatBtn.Parent = gui
Instance.new("UICorner", floatBtn).CornerRadius = UDim.new(0, 12)
local fStroke = Instance.new("UIStroke")
fStroke.Color = Theme.accent
fStroke.Thickness = 2
fStroke.Parent = floatBtn

-- ============================================================
-- MENU
-- ============================================================
local menu = Instance.new("Frame")
menu.Size = UDim2.new(0, 520, 0, 380)
menu.Position = UDim2.new(0.5, -260, 0.5, -190)
menu.BackgroundColor3 = Theme.bg
menu.BorderSizePixel = 0
menu.Visible = false
menu.Active = true
menu.ClipsDescendants = true
menu.Parent = gui
Instance.new("UICorner", menu).CornerRadius = UDim.new(0, 14)

local mStroke = Instance.new("UIStroke")
mStroke.Color = Theme.stroke
mStroke.Thickness = 1
mStroke.Parent = menu

local bgGrad = Instance.new("UIGradient")
bgGrad.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(18, 18, 24)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(10, 10, 14)),
}
bgGrad.Rotation = 135
bgGrad.Parent = menu

-- TOP BAR
local topBar = Instance.new("Frame")
topBar.Size = UDim2.new(1, 0, 0, 44)
topBar.Position = UDim2.new(0, 0, 0, 0)
topBar.BackgroundColor3 = Theme.bg2
topBar.BorderSizePixel = 0
topBar.ZIndex = 3
topBar.Parent = menu
Instance.new("UICorner", topBar).CornerRadius = UDim.new(0, 14)

local topBarFix = Instance.new("Frame")
topBarFix.Size = UDim2.new(1, 0, 0, 18)
topBarFix.Position = UDim2.new(0, 0, 1, -18)
topBarFix.BackgroundColor3 = Theme.bg2
topBarFix.BorderSizePixel = 0
topBarFix.ZIndex = 3
topBarFix.Parent = topBar

local accentBar = Instance.new("Frame")
accentBar.Size = UDim2.new(1, 0, 0, 2)
accentBar.Position = UDim2.new(0, 0, 1, -2)
accentBar.BackgroundColor3 = Theme.accent
accentBar.BorderSizePixel = 0
accentBar.ZIndex = 4
accentBar.Parent = topBar

local title = Instance.new("TextLabel")
title.Size = UDim2.new(1, -100, 1, 0)
title.Position = UDim2.new(0, 18, 0, 0)
title.BackgroundTransparency = 1
title.Text = "LEO  ·  v28"
title.TextColor3 = Theme.text
title.TextXAlignment = Enum.TextXAlignment.Left
title.Font = Enum.Font.GothamBold
title.TextSize = 15
title.ZIndex = 4
title.Parent = topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size = UDim2.new(0, 28, 0, 28)
closeBtn.Position = UDim2.new(1, -38, 0.5, -14)
closeBtn.BackgroundColor3 = Theme.bg3
closeBtn.Text = "×"
closeBtn.TextColor3 = Theme.accent
closeBtn.Font = Enum.Font.GothamBold
closeBtn.TextSize = 18
closeBtn.AutoButtonColor = false
closeBtn.ZIndex = 4
closeBtn.Parent = topBar
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 8)

-- TABS
local tabsFrame = Instance.new("Frame")
tabsFrame.Size = UDim2.new(0, 110, 1, -44)
tabsFrame.Position = UDim2.new(0, 0, 0, 44)
tabsFrame.BackgroundColor3 = Theme.bg2
tabsFrame.BorderSizePixel = 0
tabsFrame.ZIndex = 3
tabsFrame.Parent = menu
local tabsPad = Instance.new("UIPadding")
tabsPad.PaddingTop = UDim.new(0, 8)
tabsPad.PaddingLeft = UDim.new(0, 8)
tabsPad.PaddingRight = UDim.new(0, 8)
tabsPad.Parent = tabsFrame
local tabsLayout = Instance.new("UIListLayout")
tabsLayout.Padding = UDim.new(0, 4)
tabsLayout.Parent = tabsFrame

-- CONTENT
local content = Instance.new("ScrollingFrame")
content.Size = UDim2.new(1, -110, 1, -44)
content.Position = UDim2.new(0, 110, 0, 44)
content.BackgroundTransparency = 1
content.BorderSizePixel = 0
content.ScrollBarThickness = 3
content.ScrollBarImageColor3 = Theme.accent
content.CanvasSize = UDim2.new(0, 0, 0, 0)
content.ZIndex = 3
content.Parent = menu
local contentPad = Instance.new("UIPadding")
contentPad.PaddingTop = UDim.new(0, 10)
contentPad.PaddingLeft = UDim.new(0, 10)
contentPad.PaddingRight = UDim.new(0, 10)
contentPad.PaddingBottom = UDim.new(0, 10)
contentPad.Parent = content
local layout = Instance.new("UIListLayout")
layout.Padding = UDim.new(0, 4)
layout.Parent = content

-- ============================================================
-- UI HELPERS
-- ============================================================
local function clearContent()
    for _, c in ipairs(content:GetChildren()) do
        if c:IsA("Frame") or c:IsA("TextLabel") or c:IsA("TextButton") then c:Destroy() end
    end
    content.CanvasSize = UDim2.new(0, 0, 0, 0)
    UIRefs.toggles = {}
    UIRefs.sliders = {}
end

local function updateCanvas()
    content.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 20)
end

local function addSection(text)
    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, 0, 0, 18)
    lbl.BackgroundTransparency = 1
    lbl.Text = text:upper()
    lbl.TextColor3 = Theme.textDim
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.GothamBold
    lbl.TextSize = 10
    lbl.ZIndex = 4
    lbl.Parent = content
    updateCanvas()
end

local function addBtn(text, cb)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 32)
    b.BackgroundColor3 = Theme.bg3
    b.Text = text
    b.TextColor3 = Theme.text
    b.Font = Enum.Font.GothamMedium
    b.TextSize = 12
    b.AutoButtonColor = false
    b.ZIndex = 4
    b.Parent = content
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke")
    stroke.Color = Theme.stroke
    stroke.Thickness = 1
    stroke.Parent = b
    b.MouseEnter:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.1), {BackgroundColor3 = Theme.bgHover}):Play()
    end)
    b.MouseLeave:Connect(function()
        TweenService:Create(b, TweenInfo.new(0.1), {BackgroundColor3 = Theme.bg3}):Play()
    end)
    b.MouseButton1Click:Connect(cb)
    updateCanvas()
    return b
end

local function addToggle(text, default, cb)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 32)
    holder.BackgroundColor3 = Theme.bg3
    holder.ZIndex = 4
    holder.Parent = content
    Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke")
    stroke.Color = Theme.stroke
    stroke.Thickness = 1
    stroke.Parent = holder

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -60, 1, 0); lbl.Position = UDim2.new(0, 12, 0, 0)
    lbl.BackgroundTransparency = 1; lbl.Text = text; lbl.TextColor3 = Theme.text
    lbl.TextXAlignment = Enum.TextXAlignment.Left; lbl.Font = Enum.Font.GothamMedium
    lbl.TextSize = 12; lbl.ZIndex = 4; lbl.Parent = holder

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(0, 36, 0, 18); btn.Position = UDim2.new(1, -46, 0.5, -9)
    btn.BackgroundColor3 = default and Theme.accent or Theme.bg
    btn.Text = ""; btn.AutoButtonColor = false; btn.ZIndex = 4; btn.Parent = holder
    Instance.new("UICorner", btn).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 14, 0, 14)
    knob.Position = default and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
    knob.BackgroundColor3 = Theme.knob
    knob.ZIndex = 5; knob.Parent = btn
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    local on = default
    table.insert(UIRefs.toggles, {btn = btn, on = function() return on end, set = function(v) on = v end})

    btn.MouseButton1Click:Connect(function()
        on = not on
        TweenService:Create(btn, TweenInfo.new(0.12), {BackgroundColor3 = on and Theme.accent or Theme.bg}):Play()
        TweenService:Create(knob, TweenInfo.new(0.12), {
            Position = on and UDim2.new(1, -16, 0.5, -7) or UDim2.new(0, 2, 0.5, -7)
        }):Play()
        cb(on)
    end)
    updateCanvas()
end

local function addSlider(text, min, max, default, cb)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 44)
    holder.BackgroundColor3 = Theme.bg3
    holder.ZIndex = 4
    holder.Parent = content
    Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke")
    stroke.Color = Theme.stroke
    stroke.Thickness = 1
    stroke.Parent = holder

    local lbl = Instance.new("TextLabel")
    lbl.Size = UDim2.new(1, -20, 0, 18); lbl.Position = UDim2.new(0, 12, 0, 4)
    lbl.BackgroundTransparency = 1
    lbl.Text = text..": "..default
    lbl.TextColor3 = Theme.text
    lbl.TextXAlignment = Enum.TextXAlignment.Left
    lbl.Font = Enum.Font.GothamMedium; lbl.TextSize = 12; lbl.ZIndex = 4; lbl.Parent = holder

    local bar = Instance.new("Frame")
    bar.Size = UDim2.new(1, -24, 0, 5); bar.Position = UDim2.new(0, 12, 0, 28)
    bar.BackgroundColor3 = Theme.bg
    bar.ZIndex = 4; bar.Parent = holder
    Instance.new("UICorner", bar).CornerRadius = UDim.new(1, 0)

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new((default-min)/(max-min), 0, 1, 0)
    fill.BackgroundColor3 = Theme.accent
    fill.ZIndex = 4; fill.Parent = bar
    Instance.new("UICorner", fill).CornerRadius = UDim.new(1, 0)

    local knob = Instance.new("Frame")
    knob.Size = UDim2.new(0, 12, 0, 12)
    knob.Position = UDim2.new((default-min)/(max-min), -6, 0.5, -6)
    knob.BackgroundColor3 = Theme.knob
    knob.ZIndex = 5; knob.Parent = bar
    Instance.new("UICorner", knob).CornerRadius = UDim.new(1, 0)

    table.insert(UIRefs.sliders, {fill = fill, knob = knob})

    bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            local moving = true
            local function update(x)
                local rel = math.clamp((x - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
                local v = math.floor(min + (max - min) * rel)
                fill.Size = UDim2.new(rel, 0, 1, 0)
                knob.Position = UDim2.new(rel, -6, 0.5, -6)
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

local function addDropdown(text, options, default, cb)
    local holder = Instance.new("Frame")
    holder.Size = UDim2.new(1, 0, 0, 32); holder.BackgroundColor3 = Theme.bg3
    holder.ZIndex = 4; holder.Parent = content
    Instance.new("UICorner", holder).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke")
    stroke.Color = Theme.stroke
    stroke.Thickness = 1
    stroke.Parent = holder

    local btn = Instance.new("TextButton")
    btn.Size = UDim2.new(1, -20, 1, 0); btn.Position = UDim2.new(0, 12, 0, 0)
    btn.BackgroundTransparency = 1; btn.Text = text..": "..(default or options[1])
    btn.TextColor3 = Theme.text; btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 12; btn.TextXAlignment = Enum.TextXAlignment.Left
    btn.AutoButtonColor = false; btn.ZIndex = 4; btn.Parent = holder

    local idx = 1
    for i, o in ipairs(options) do
        if o == default then idx = i break end
    end

    btn.MouseButton1Click:Connect(function()
        idx = idx % #options + 1
        btn.Text = text..": "..options[idx]
        cb(options[idx])
    end)
    updateCanvas()
end

-- ============================================================
-- ESP
-- ============================================================
local function createDrawingESP(player)
    if player == LocalPlayer or drawingESP[player] then return end
    drawingESP[player] = {
        box=Drawing.new("Square"),
        name=Drawing.new("Text"),
        healthBg=Drawing.new("Square"), healthFill=Drawing.new("Square"),
        distance=Drawing.new("Text"),
        line=Drawing.new("Line"),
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
        d.name.Text = player.Name
        d.name.Position = Vector2.new(sp.X, y - 24)
        d.name.Color = state.esp.nameColor
        d.name.Size = 18
        d.name.Center = true
        d.name.Outline = true
        d.name.OutlineColor = Color3.fromRGB(0, 0, 0)

        d.healthBg.Visible = state.esp.health; d.healthFill.Visible = state.esp.health
        local hpVal = math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1)
        d.healthBg.Size = Vector2.new(4, h); d.healthBg.Position = Vector2.new(x - 8, y)
        d.healthBg.Color = Color3.fromRGB(30, 30, 30); d.healthBg.Filled = true
        d.healthFill.Size = Vector2.new(4, h * hpVal); d.healthFill.Position = Vector2.new(x - 8, y + h - h * hpVal)
        d.healthFill.Color = Color3.fromRGB(255 * (1 - hpVal), 255 * hpVal, 0); d.healthFill.Filled = true

        d.distance.Visible = state.esp.distance
        d.distance.Text = math.floor(dist).."м"
        d.distance.Position = Vector2.new(sp.X, y + h + 6)
        d.distance.Color = state.esp.boxColor
        d.distance.Size = 14
        d.distance.Center = true
        d.distance.Outline = true
        d.distance.OutlineColor = Color3.fromRGB(0, 0, 0)

        d.line.Visible = state.esp.lines
        d.line.From = origin; d.line.To = Vector2.new(sp.X, sp.Y)
        d.line.Color = state.esp.lineColor; d.line.Thickness = 1.5; d.line.Transparency = 0.25
    end
end

-- ============================================================
-- FOV CIRCLE
-- ============================================================
local fovDrawing = nil
local fovDrawing2 = nil

local function createFOVCircle()
    if fovDrawing then fovDrawing:Remove() end
    if fovDrawing2 then fovDrawing2:Remove() end

    fovDrawing = Drawing.new("Circle")
    fovDrawing.Color = Theme.accent
    fovDrawing.Thickness = 1.5
    fovDrawing.Transparency = 0.95
    fovDrawing.Filled = false
    fovDrawing.NumSides = 60
    fovDrawing.Visible = false

    fovDrawing2 = Drawing.new("Circle")
    fovDrawing2.Color = Theme.accent
    fovDrawing2.Thickness = 1
    fovDrawing2.Transparency = 0.2
    fovDrawing2.Filled = false
    fovDrawing2.NumSides = 60
    fovDrawing2.Visible = false
end

local function updateFOVCircle()
    if not fovDrawing then return end
    local show = (state.silent.enabled or state.silent.showCircle) and state.silent.showCircle ~= false
    if not show then
        fovDrawing.Visible = false
        if fovDrawing2 then fovDrawing2.Visible = false end
        return
    end

    local r = state.silent.radius
    local center = Vector2.new(Camera.ViewportSize.X / 2, Camera.ViewportSize.Y / 2)

    fovDrawing.Position = center
    fovDrawing.Radius = r
    fovDrawing.Color = Theme.accent
    fovDrawing.Thickness = 1.5
    fovDrawing.Transparency = 0.95
    fovDrawing.Visible = true

    if fovDrawing2 then
        fovDrawing2.Position = center
        fovDrawing2.Radius = r + math.sin(tick() * 3) * 1.5
        fovDrawing2.Color = Theme.accent
        fovDrawing2.Transparency = 0.2
        fovDrawing2.Visible = true
    end
end

createFOVCircle()

-- ============================================================
-- SILENT
-- ============================================================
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

            local worldDist = (Camera.CFrame.Position - part.Position).Magnitude
            if worldDist > state.silent.maxDist then continue end

            if state.silent.wallCheck then
                local ray = Ray.new(Camera.CFrame.Position, (part.Position - Camera.CFrame.Position).Unit * 500)
                local hit = Workspace:FindPartOnRayWithIgnoreList(ray, {LocalPlayer.Character, Camera, part})
                if hit then continue end
            end

            local sp, on = Camera:WorldToViewportPoint(part.Position)
            if not on then continue end
            local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
            if d < bestD then
                best, bestD, bestPlayer = part, d, p
            end
        end

        if best then
            if state.silent.moveCamera then
                Camera.CFrame = CFrame.new(Camera.CFrame.Position, best.Position)
            end
            if state.silent.autoKill and bestPlayer then
                local hum = bestPlayer.Character and bestPlayer.Character:FindFirstChildOfClass("Humanoid")
                if hum then
                    task.delay(state.silent.killDelay, function()
                        if hum and hum.Health > 0 then hum.Health = 0 end
                    end)
                end
            end
        end
    end)
end

-- ============================================================
-- TABS (названия + стекло)
-- ============================================================
local tabOrder = {"ESP", "Сайлент", "Игрок", "ТП", "Приколы", "Мир", "Настройки", "Разное"}
local tabBuilders, tabButtons = {}, {}

local function applyGlassStyle(btn)
    btn.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
    btn.BackgroundTransparency = 0.25
    btn.TextColor3 = Theme.textDim
    btn.Font = Enum.Font.GothamMedium
    btn.TextSize = 12
    btn.AutoButtonColor = false
end

local function selectTab(name)
    for tabName, b in pairs(tabButtons) do
        if b:GetAttribute("active") then
            b:SetAttribute("active", false)
            b.BackgroundColor3 = Color3.fromRGB(30, 30, 38)
            b.BackgroundTransparency = 0.25
            b.TextColor3 = Theme.textDim
        end
    end
    if tabButtons[name] then
        tabButtons[name]:SetAttribute("active", true)
        tabButtons[name].BackgroundColor3 = Theme.accent
        tabButtons[name].BackgroundTransparency = 0.1
        tabButtons[name].TextColor3 = Color3.new(1,1,1)
    end
    clearContent()
    if tabBuilders[name] then tabBuilders[name]() end
    updateCanvas()
end

for i, name in ipairs(tabOrder) do
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, 30)
    b.Text = name                 -- вернул название
    b.Parent = tabsFrame
    Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromRGB(255, 255, 255)
    stroke.Transparency = 0.85
    stroke.Thickness = 1
    stroke.Parent = b
    b.ZIndex = 4
    applyGlassStyle(b)
    b.MouseEnter:Connect(function()
        if not b:GetAttribute("active") then
            TweenService:Create(b, TweenInfo.new(0.12), {
                BackgroundColor3 = Color3.fromRGB(45, 45, 55),
                BackgroundTransparency = 0.15,
                TextColor3 = Theme.text
            }):Play()
        end
    end)
    b.MouseLeave:Connect(function()
        if not b:GetAttribute("active") then
            TweenService:Create(b, TweenInfo.new(0.12), {
                BackgroundColor3 = Color3.fromRGB(30, 30, 38),
                BackgroundTransparency = 0.25,
                TextColor3 = Theme.textDim
            }):Play()
        end
    end)
    b.MouseButton1Click:Connect(function() selectTab(name) end)
    tabButtons[name] = b
end

-- ===== ESP =====
tabBuilders["ESP"] = function()
    addSection("Основное")
    addToggle("ESP ВКЛ", false, function(v)
        state.esp.enabled = v
        if v then for _, p in ipairs(Players:GetPlayers()) do createDrawingESP(p) end
        else for p, _ in pairs(drawingESP) do removeDrawingESP(p) end end
    end)
    addToggle("Проверка команды", true, function(v) state.esp.teamCheck = v end)
    addSection("Элементы")
    addToggle("Бокс", false, function(v) state.esp.box = v end)
    addToggle("Имя", false, function(v) state.esp.name = v end)
    addToggle("Здоровье", false, function(v) state.esp.health = v end)
    addToggle("Дистанция", false, function(v) state.esp.distance = v end)
    addToggle("Линии (красные)", false, function(v) state.esp.lines = v end)
    addSection("Настройки")
    addSlider("Макс. дистанция ESP", 100, 5000, 1000, function(v) state.esp.maxDist = v end)
end

-- ===== САЙЛЕНТ =====
tabBuilders["Сайлент"] = function()
    addSection("Основное")
    addToggle("Сайлент-аим", false, function(v)
        state.silent.enabled = v
        updateFOVCircle()
        if v then startSilent() elseif silentConn then silentConn:Disconnect(); silentConn = nil end
    end)
    addToggle("Двигать камеру", true, function(v) state.silent.moveCamera = v end)
    addSection("FOV")
    addSlider("Радиус FOV", 50, 500, 150, function(v) state.silent.radius = v; updateFOVCircle() end)
    addToggle("Показать круг FOV", true, function(v) state.silent.showCircle = v; updateFOVCircle() end)
    addSection("Цель")
    addDropdown("Хитбокс", {"Head", "HumanoidRootPart", "UpperTorso", "LowerTorso"}, "Head", function(v) state.silent.hitbox = v end)
    addSlider("Макс. дистанция сайлента", 50, 2000, 500, function(v) state.silent.maxDist = v end)
    addToggle("Сквозь стены", false, function(v) state.silent.wallCheck = v end)
    addToggle("Авто-убийство", false, function(v) state.silent.autoKill = v end)
    addSlider("Задержка убийства", 0.1, 2, 0.5, function(v) state.silent.killDelay = v end)
end

-- ===== ИГРОК =====
tabBuilders["Игрок"] = function()
    addSection("Движение")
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
    addSection("Полёт")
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
    addSection("Прочее")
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
end

-- ===== ТП =====
tabBuilders["ТП"] = function()
    addSection("Телепорт к игроку")
    for _, p in ipairs(Players:GetPlayers()) do
        if p == LocalPlayer then continue end
        local row = Instance.new("Frame")
        row.Size = UDim2.new(1, 0, 0, 32); row.BackgroundColor3 = Theme.bg3
        row.ZIndex = 4; row.Parent = content
        Instance.new("UICorner", row).CornerRadius = UDim.new(0, 8)
        local stroke = Instance.new("UIStroke")
        stroke.Color = Theme.stroke
        stroke.Thickness = 1
        stroke.Parent = row

        local nameLbl = Instance.new("TextLabel")
        nameLbl.Size = UDim2.new(1, -70, 1, 0); nameLbl.Position = UDim2.new(0, 12, 0, 0)
        nameLbl.BackgroundTransparency = 1; nameLbl.Text = p.Name
        nameLbl.TextColor3 = Theme.text; nameLbl.TextXAlignment = Enum.TextXAlignment.Left
        nameLbl.Font = Enum.Font.GothamMedium; nameLbl.TextSize = 12
        nameLbl.ZIndex = 4; nameLbl.Parent = row

        local tpBtn = Instance.new("TextButton")
        tpBtn.Size = UDim2.new(0, 50, 0, 22); tpBtn.Position = UDim2.new(1, -60, 0.5, -11)
        tpBtn.BackgroundColor3 = Theme.success
        tpBtn.Text = "TP"; tpBtn.TextColor3 = Color3.new(1,1,1)
        tpBtn.Font = Enum.Font.GothamBold; tpBtn.TextSize = 11
        tpBtn.AutoButtonColor = false; tpBtn.ZIndex = 4; tpBtn.Parent = row
        Instance.new("UICorner", tpBtn).CornerRadius = UDim.new(0, 6)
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
    addSection("Освещение")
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
    addSection("Эффекты")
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
    addSection("Действия")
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
    addSection("Освещение")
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
    addSection("Сброс")
    addBtn("Сброс", function()
        Lighting.Ambient = Color3.fromRGB(70, 70, 70)
        Lighting.OutdoorAmbient = Color3.fromRGB(128, 128, 128)
        Lighting.Brightness = 2; Lighting.ClockTime = 14; Lighting.FogEnd = 1000
    end)
end

-- ===== НАСТРОЙКИ =====
tabBuilders["Настройки"] = function()
    addSection("Цвет меню")
    addDropdown("Акцент", {"Красный", "Синий", "Зелёный", "Фиолетовый", "Оранжевый", "Голубой", "Розовый", "Белый"}, state.settings.accent, function(v)
        setAccent(v)
    end)
    addSection("Эффекты")
    addToggle("Неон", state.settings.neon, function(v)
        state.settings.neon = v
        applyNeon()
    end)
    addSection("Сброс")
    addBtn("Сброс настроек", function()
        setAccent("Красный")
        state.settings.neon = false
        applyNeon()
    end)
end

-- ===== РАЗНОЕ =====
tabBuilders["Разное"] = function()
    addSection("Сервер")
    addBtn("Перезайти на сервер", function() TeleportService:Teleport(game.PlaceId, LocalPlayer) end)
    addBtn("Копировать JobId", function() if setclipboard then setclipboard(game.JobId) end end)
    addBtn("Копировать PlaceId", function() if setclipboard then setclipboard(tostring(game.PlaceId)) end end)
    addSection("Игрок")
    addBtn("Убить себя", function()
        local hum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.Health = 0 end
    end)
    addSection("Система")
    addBtn("Сбросить соединения", function()
        for _, c in ipairs(state.connections) do pcall(function() c:Disconnect() end) end
        state.connections = {}
    end)
    addBtn("Выгрузить UI", function()
        gui:Destroy()
    end)
end

selectTab("ESP")

-- ============================================================
-- EVENTS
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

-- ============================================================
-- DRAG
-- ============================================================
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

print("Leo UI v28 загружен. Цвет и неон работают. 6767, baby.")
