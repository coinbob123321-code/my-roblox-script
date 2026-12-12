-- language: Luau (Roblox), executor: delta/arceus/fluxus/krnl/codex, mobile + pc, Leo Hub v6.2 (RU)
-- v6.2: лаунчер создаётся ПЕРВЫМ (до остального кода) и показывает ошибки на экране
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")

local lp = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.LeoHubUnload then pcall(env.LeoHubUnload) end
pcall(function() RunService:UnbindFromRenderStep("LeoHubAim") end)
pcall(function() RunService:UnbindFromRenderStep("LeoHubMain") end)

-- true = gethui/CoreGui (скрыто от игры, но на некоторых мобильных экзекьюторах не видно)
-- false = PlayerGui (точно рисуется везде)
local USE_HIDDEN_UI = false

local bootErrors = {}
local function section(name, fn)
    local ok, e = xpcall(fn, function(m) return tostring(m) end)
    if not ok then
        local msg = name .. ": " .. tostring(e)
        table.insert(bootErrors, msg)
        warn("[LeoHub] " .. msg)
    end
end

-- убрать старую копию из всех возможных мест
do
    local list = {}
    pcall(function() list[#list + 1] = lp:FindFirstChildOfClass("PlayerGui") end)
    pcall(function() if gethui then list[#list + 1] = gethui() end end)
    pcall(function() list[#list + 1] = game:GetService("CoreGui") end)
    for _, c in ipairs(list) do
        pcall(function()
            for _, o in ipairs(c:GetChildren()) do
                if o.Name == "LeoHub" then o:Destroy() end
            end
        end)
    end
end

local gui = Instance.new("ScreenGui")
gui.Name = "LeoHub"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 999
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)

local function tryParent(p)
    if not p then return false end
    local ok = pcall(function() gui.Parent = p end)
    return ok and gui.Parent ~= nil
end
do
    local parented = false
    if USE_HIDDEN_UI then
        local h
        pcall(function() h = gethui and gethui() end)
        parented = tryParent(h)
        if not parented then
            local cg
            pcall(function() cg = game:GetService("CoreGui") end)
            parented = tryParent(cg)
        end
    end
    if not parented then
        tryParent(lp:FindFirstChildOfClass("PlayerGui") or lp:WaitForChild("PlayerGui", 10))
    end
end

-- ---- лаунчер (простые Instance, без зависимостей от основного кода) ----
local C_BG, C_ACC = Color3.fromRGB(24, 26, 31), Color3.fromRGB(0, 162, 255)
local C_GREY, C_GREEN = Color3.fromRGB(176, 182, 192), Color3.fromRGB(80, 255, 140)
local C_RED, C_YEL = Color3.fromRGB(255, 100, 90), Color3.fromRGB(255, 205, 60)

local bootFrame = Instance.new("Frame")
bootFrame.Size = UDim2.fromOffset(290, 200)
bootFrame.AnchorPoint = Vector2.new(0.5, 0.5)
bootFrame.Position = UDim2.fromScale(0.5, 0.5)
bootFrame.BackgroundColor3 = C_BG
bootFrame.BorderSizePixel = 0
bootFrame.ZIndex = 100
bootFrame.Parent = gui
do
    local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 16); cr.Parent = bootFrame
    local st = Instance.new("UIStroke"); st.Color = C_ACC; st.Thickness = 1.5; st.Parent = bootFrame
end

local function bootLabel(text, y, h, size, font, color)
    local l = Instance.new("TextLabel")
    l.Size = UDim2.new(1, -32, 0, h)
    l.Position = UDim2.fromOffset(16, y)
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextColor3 = color
    l.Font = font
    l.TextSize = size
    l.TextWrapped = true
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Top
    l.ZIndex = 101
    l.Parent = bootFrame
    return l
end
bootLabel("LEO HUB", 12, 26, 22, Enum.Font.GothamBlack, Color3.new(1, 1, 1))
local bootStatus = bootLabel("загрузка...", 42, 70, 12, Enum.Font.GothamMedium, C_GREY)

local function setStatus(text, color)
    if bootStatus and bootStatus.Parent then
        bootStatus.Text = text
        bootStatus.TextColor3 = color or C_GREY
    end
end

local bootBtn = Instance.new("TextButton")
bootBtn.Size = UDim2.new(1, -32, 0, 46)
bootBtn.Position = UDim2.new(0, 16, 1, -62)
bootBtn.BackgroundColor3 = C_ACC
bootBtn.BorderSizePixel = 0
bootBtn.Text = "ОТКРЫТЬ ЧИТ-МЕНЮ"
bootBtn.TextColor3 = C_BG
bootBtn.Font = Enum.Font.GothamBlack
bootBtn.TextSize = 15
bootBtn.AutoButtonColor = true
bootBtn.ZIndex = 101
bootBtn.Parent = bootFrame
do
    local cr = Instance.new("UICorner"); cr.CornerRadius = UDim.new(0, 12); cr.Parent = bootBtn
end

local bootX = Instance.new("TextButton")
bootX.Size = UDim2.fromOffset(28, 28)
bootX.Position = UDim2.new(1, -38, 0, 10)
bootX.BackgroundTransparency = 1
bootX.Text = "X"
bootX.TextColor3 = C_GREY
bootX.Font = Enum.Font.GothamBold
bootX.TextSize = 16
bootX.ZIndex = 101
bootX.Parent = bootFrame

local function closeLauncher()
    if bootFrame and bootFrame.Parent then bootFrame:Destroy() end
end
bootX.Activated:Connect(closeLauncher)
bootBtn.Activated:Connect(function()
    if env.LeoHubOpen then
        env.LeoHubOpen()
        closeLauncher()
    else
        setStatus("меню не создалось — смотри ошибку выше / в консоли", C_RED)
    end
end)

env.LeoHubUnload = function()
    pcall(function() gui:Destroy() end)
    env.LeoHubUnload = nil
    env.LeoHubOpen = nil
end

-- ===================== ОСНОВНОЙ КОД (под защитой xpcall) =====================
local okRun, errRun = xpcall(function()

local alive = true
local conns = {}
local dbg = { targets = 0, lastErr = nil }
local isTouch = UIS.TouchEnabled and not UIS.MouseEnabled
local W, H = 540, 336

-- общее состояние аима (читают хуки и кадровый цикл)
local silentTarget, silentPos, silentEnt = nil, nil, nil
local stickyKey, trigHeld, hooked = nil, true, false

local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(conns, c)
    return c
end
local function round(x) return math.floor(x + 0.5) end
local CSK, NSK = ColorSequenceKeypoint.new, NumberSequenceKeypoint.new

local cfg = {
    -- прицел
    aim = false, aimMethod = "Камера+Тихий", aimPart = "Голова", aimTrigger = "Всегда",
    aimTargets = "Все", aimPriority = "К прицелу",
    fov = 140, smooth = 6, predict = 0, hitChance = 100, aimDist = 1500,
    aimTeam = true, aimWall = false, sticky = true, showFov = true, showLock = true,
    -- визуал
    esp = false, espTargets = "Все", box = true, chams = true, names = true, health = true,
    dist = true, tracers = false, espTeam = true, espDist = 2000, lineW = 1, corner = 22,
    radar = false, radarRange = 250, fullbright = false,
    -- игрок
    speedOn = false, speed = 32, jumpOn = false, jump = 80, infjump = false, bhop = false,
    noclip = false, fly = false, flySpeed = 60, fovOn = false, fovVal = 90,
    gravOn = false, grav = 60,
    -- бой
    noRecoil = false, hitbox = false, hitSize = 8,
    -- система
    antiAfk = true, theme = "Роблокс", uiScale = 100, icons = true,
}

local OPT = {
    method = { "Камера+Тихий", "Камера", "Мышь", "Тихий" },
    part = { "Голова", "Торс", "Авто" },
    trig = { "Всегда", "ПКМ", "ЛКМ", "Кнопка" },
    targets = { "Все", "Игроки", "Боты" },
    prio = { "К прицелу", "Ближайший", "Мало HP" },
}

local THEMES = {
    ["Роблокс"] = Color3.fromRGB(0, 162, 255),
    ["Зелёный"] = Color3.fromRGB(2, 183, 87),
    ["Красный"] = Color3.fromRGB(255, 72, 64),
    ["Жёлтый"] = Color3.fromRGB(255, 196, 30),
    ["Фиолет"] = Color3.fromRGB(150, 100, 255),
    ["Розовый"] = Color3.fromRGB(255, 90, 160),
}
local themeNames = { "Роблокс", "Зелёный", "Красный", "Жёлтый", "Фиолет", "Розовый" }
local accent = THEMES[cfg.theme]

local BG = Color3.fromRGB(24, 26, 31)
local PANEL = Color3.fromRGB(40, 43, 50)
local PANEL2 = Color3.fromRGB(58, 62, 70)
local TEXT = Color3.fromRGB(242, 245, 249)
local DIM = Color3.fromRGB(176, 182, 192)
local MUTED = Color3.fromRGB(124, 131, 143)
local OFF = Color3.fromRGB(78, 83, 93)
local WHITE = Color3.new(1, 1, 1)

local C_ENEMY = Color3.fromRGB(255, 85, 85)
local C_TEAM = Color3.fromRGB(80, 255, 140)
local C_BOT = Color3.fromRGB(80, 210, 255)
local C_LOCK = Color3.fromRGB(255, 235, 80)
local C_MARK = Color3.fromRGB(255, 60, 70)

local accentBound, refreshers, gradBound, spinners = {}, {}, {}, {}

local function mkGrad(c)
    return ColorSequence.new({ CSK(0, c), CSK(0.5, c:Lerp(WHITE, 0.75)), CSK(1, c) })
end
local function bind(obj, prop)
    table.insert(accentBound, { obj, prop })
    obj[prop] = accent
end
local function bindGrad(g, speed)
    table.insert(gradBound, g)
    g.Color = mkGrad(accent)
    if speed then table.insert(spinners, { g, speed }) end
end

-- ============ хелперы ============
local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function corner(o, r) return new("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function tw(o, t, p, style, dir)
    local tr = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), p)
    tr:Play()
    return tr
end
local function isPointer(i)
    return i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch
end
local function isMove(i)
    return i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch
end
local function setLine(f, a, b, th)
    local d = b - a
    f.Size = UDim2.fromOffset(math.max(d.Magnitude, 1), th or 1)
    f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
    f.Rotation = math.deg(math.atan2(d.Y, d.X))
end
local function setRect(f, x, y, w, h)
    f.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
    f.Size = UDim2.fromOffset(math.max(1, math.floor(w)), math.max(1, math.floor(h)))
end

local function setAccent(c)
    accent = c
    for i = #accentBound, 1, -1 do
        local b = accentBound[i]
        if b[1] and b[1].Parent then tw(b[1], 0.3, { [b[2]] = c }) else table.remove(accentBound, i) end
    end
    for _, g in ipairs(gradBound) do
        if g.Parent then g.Color = mkGrad(c) end
    end
    for _, f in ipairs(refreshers) do pcall(f) end
end

local function makeDrag(handle, target, onTap)
    local dragging, curInput, startIn, startPos, moved = false, nil, nil, nil, false
    connect(handle.InputBegan, function(i)
        if isPointer(i) then
            dragging, curInput, startIn, startPos, moved = true, i, i.Position, target.Position, false
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and isMove(i) and (i == curInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
            local d = i.Position - startIn
            if d.Magnitude > 8 then moved = true end
            if moved then
                target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X,
                    startPos.Y.Scale, startPos.Y.Offset + d.Y)
            end
        end
    end)
    connect(handle.InputEnded, function(i)
        if dragging and isPointer(i) then
            dragging = false
            if not moved and onTap then onTap() end
        end
    end)
end

-- ============ слои под меню ============
local espLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)

local fovCircle = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
}, gui)
corner(fovCircle, 999)
local fovStroke = new("UIStroke", { Thickness = 1, Color = WHITE, Transparency = 0.35 }, fovCircle)
bindGrad(new("UIGradient", {}, fovStroke), 90)

-- маркер цели: только контур (внутри прозрачно), чётные размеры + целые пиксели = ровный круг
local lockRing, lockRing2, lockRing2Stroke, lockDot, lockLine
do
    local function ring(size, thick, trans)
        local f = new("Frame", {
            Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
        }, gui)
        corner(f, size / 2)
        local s = new("UIStroke", {
            Thickness = thick, Color = C_MARK, Transparency = trans,
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        }, f)
        return f, s
    end
    lockRing = ring(20, 1, 0.05)
    lockRing2, lockRing2Stroke = ring(32, 1, 0.5)
    lockDot = new("Frame", {
        Size = UDim2.fromOffset(2, 2), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = C_MARK, BorderSizePixel = 0, Visible = false,
    }, gui)
    corner(lockDot, 1)
    lockLine = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C_MARK,
        BackgroundTransparency = 0.6, BorderSizePixel = 0, Visible = false,
    }, gui)
end

-- ============ уведомления ============
local notify
do
    local notifHolder = new("Frame", {
        Size = UDim2.fromOffset(240, 300), Position = UDim2.new(1, -252, 0, 14), BackgroundTransparency = 1,
    }, gui)
    new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, notifHolder)

    notify = function(text)
        local outer = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, notifHolder)
        local f = new("Frame", {
            Size = UDim2.fromScale(1, 1), Position = UDim2.new(1, 50, 0, 0),
            BackgroundColor3 = BG, BackgroundTransparency = 0.05, BorderSizePixel = 0,
        }, outer)
        corner(f, 10)
        local st = new("UIStroke", { Thickness = 1, Transparency = 0.6 }, f)
        bind(st, "Color")
        local dot = new("Frame", {
            Size = UDim2.fromOffset(8, 8), AnchorPoint = Vector2.new(0, 0.5),
            Position = UDim2.new(0, 12, 0.5, 0), BorderSizePixel = 0,
        }, f)
        corner(dot, 4)
        bind(dot, "BackgroundColor3")
        new("TextLabel", {
            Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(28, 0),
            BackgroundTransparency = 1, Text = text, TextColor3 = TEXT, Font = Enum.Font.GothamMedium,
            TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
        }, f)
        local prog = new("Frame", { Size = UDim2.new(1, -20, 0, 2), Position = UDim2.new(0, 10, 1, -3), BorderSizePixel = 0 }, f)
        bind(prog, "BackgroundColor3")
        tw(f, 0.4, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
        tw(prog, 2.1, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
        task.delay(2.1, function()
            if f.Parent then
                tw(f, 0.25, { Position = UDim2.new(1, 50, 0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
                task.wait(0.3)
                outer:Destroy()
            end
        end)
    end
end

local function safe(tag, fn, ...)
    local ok, res = pcall(fn, ...)
    if not ok then
        local msg = tag .. ": " .. tostring(res)
        if dbg.lastErr ~= msg then
            dbg.lastErr = msg
            warn("[LeoHub] " .. msg)
            notify("ошибка " .. string.sub(msg, 1, 34))
        end
    end
    return ok, res
end

-- ============ окно ============
-- меню стартует закрытым: сначала лаунчер, кнопка в нём открывает чит-меню
local openT, openV, openGoal = 0, 0, 0
env.LeoHubOpen = function() openGoal = 1 end
local baseScale = 1

local shell = new("Frame", {
    Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false,
}, gui)
local uiScale = new("UIScale", {}, shell)
local shadow = new("Frame", {
    Size = UDim2.new(1, 28, 1, 28), Position = UDim2.fromOffset(-14, -8),
    BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
}, shell)
corner(shadow, 24)
local main = new("CanvasGroup", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = BG, BorderSizePixel = 0,
    GroupTransparency = 1, Active = true,
}, shell)
corner(main, 14)

do
    local function calcScale()
        local cam = workspace.CurrentCamera
        if not cam then return end
        local vp = cam.ViewportSize
        baseScale = math.clamp(math.min(vp.X / (W + 40), vp.Y / (H + 30)), 0.5, 1.2)
    end
    calcScale()
    if workspace.CurrentCamera then
        connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), calcScale)
    end
end

-- логотип-рамка (квадрат с дыркой)
local function buildLogo(parent, s, color, tr, z, bound)
    local g = new("Frame", { Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, ZIndex = z or 1 }, parent)
    local k = math.max(2, round(s * 0.3))
    local function bar(x, y, w, h)
        local p = new("Frame", {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color,
            BackgroundTransparency = tr or 0, BorderSizePixel = 0, ZIndex = z or 1,
        }, g)
        if bound then bind(p, "BackgroundColor3") end
    end
    bar(0, 0, s, k)
    bar(0, s - k, s, k)
    bar(0, k, k, s - 2 * k)
    bar(s - k, k, k, s - 2 * k)
    return g
end

-- фон + летающие роблокс-иконки (только из фреймов, без ассетов)
local orbA, orbB, iconLayer
local respawnIcon = function() end
local icons = {}
do
    local bg = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true,
    }, main)
    new("UIGradient", {
        Color = ColorSequence.new({ CSK(0, Color3.fromRGB(32, 35, 43)), CSK(1, Color3.fromRGB(17, 18, 23)) }),
        Rotation = 60,
    }, bg)

    orbA = new("Frame", {
        Size = UDim2.fromOffset(240, 240), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 0.94, BorderSizePixel = 0,
    }, bg)
    corner(orbA, 120)
    bind(orbA, "BackgroundColor3")
    orbB = new("Frame", {
        Size = UDim2.fromOffset(150, 150), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 0.92, BorderSizePixel = 0,
    }, bg)
    corner(orbB, 75)
    bind(orbB, "BackgroundColor3")

    iconLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, bg)
end

section("иконки", function()
    local ICON_T = 0.8
    local PAL = {
        Color3.fromRGB(0, 162, 255), Color3.fromRGB(255, 75, 70), Color3.fromRGB(255, 200, 40),
        Color3.fromRGB(2, 183, 87), Color3.fromRGB(150, 100, 255), Color3.fromRGB(255, 140, 40),
    }
    local function ipart(parent, x, y, w, h, color, r)
        local p = new("Frame", {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color,
            BackgroundTransparency = ICON_T, BorderSizePixel = 0,
        }, parent)
        if r then corner(p, r) end
        return p
    end
    local IK = {
        function(f, c) -- кирпичик
            ipart(f, 0, 13, 40, 22, c, 4)
            ipart(f, 7, 6, 10, 7, c, 3)
            ipart(f, 23, 6, 10, 7, c, 3)
        end,
        function(f) -- нуб
            local Y = Color3.fromRGB(245, 205, 48)
            local B = Color3.fromRGB(13, 105, 172)
            local G = Color3.fromRGB(40, 127, 71)
            local D = Color3.fromRGB(30, 30, 30)
            ipart(f, 13, 0, 14, 12, Y, 3)
            ipart(f, 5, 13, 6, 14, Y, 2)
            ipart(f, 29, 13, 6, 14, Y, 2)
            ipart(f, 11, 13, 18, 14, B, 2)
            ipart(f, 11, 27, 8, 12, G, 2)
            ipart(f, 21, 27, 8, 12, G, 2)
            ipart(f, 16, 4, 2, 3, D)
            ipart(f, 22, 4, 2, 3, D)
        end,
        function(f, c) -- рамка-лого
            local g = buildLogo(f, 30, c, ICON_T, 1, false)
            g.Position = UDim2.fromOffset(5, 5)
            g.Rotation = -14
        end,
        function(f, c) -- монетка
            local r = ipart(f, 5, 5, 30, 30, c, 15)
            r.BackgroundTransparency = 1
            new("UIStroke", { Thickness = 5, Color = c, Transparency = ICON_T }, r)
            ipart(f, 16, 16, 8, 8, c, 4)
        end,
        function(f, c) -- плюс
            ipart(f, 14, 14, 12, 12, c, 2)
            ipart(f, 14, 0, 12, 13, c, 2)
            ipart(f, 14, 27, 12, 13, c, 2)
            ipart(f, 0, 14, 13, 12, c, 2)
            ipart(f, 27, 14, 13, 12, c, 2)
        end,
        function(f, c) -- кристалл
            local d = ipart(f, 8, 8, 24, 24, c, 3)
            d.Rotation = 45
        end,
    }
    respawnIcon = function(ic, initial)
        ic.x = math.random() * W
        ic.y = initial and (math.random() * (H + 60) - 20) or (H + 50)
        ic.vy = 12 + math.random() * 24
        ic.amp = 6 + math.random() * 16
        ic.fr = 0.4 + math.random() * 0.9
        ic.ph = math.random() * 6.28
        ic.rot = math.random() * 360
        ic.spin = (math.random() * 2 - 1) * 45
        ic.sc.Scale = 0.55 + math.random() * 0.85
    end
    for i = 1, (isTouch and 11 or 15) do
        local f = new("Frame", {
            Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
        }, iconLayer)
        IK[(i - 1) % #IK + 1](f, PAL[math.random(#PAL)])
        local ic = { f = f, sc = new("UIScale", {}, f) }
        respawnIcon(ic, true)
        icons[i] = ic
    end
end)

-- шапка
local logo, statusDot, tgtLabel, fpsLabel, titleGrad, hshineG
section("шапка", function()
    local header = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1 }, main)
    logo = buildLogo(header, 24, accent, 0, 2, true)
    logo.Position = UDim2.fromOffset(14, 11)
    logo.Rotation = -14
    local title = new("TextLabel", {
        Size = UDim2.fromOffset(120, 28), Position = UDim2.fromOffset(48, 5), BackgroundTransparency = 1,
        Text = "LEO HUB", TextColor3 = WHITE, Font = Enum.Font.GothamBlack, TextSize = 18,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
    }, header)
    titleGrad = new("UIGradient", {}, title)
    table.insert(refreshers, function()
        titleGrad.Color = ColorSequence.new({
            CSK(0, WHITE), CSK(0.4, WHITE), CSK(0.5, accent), CSK(0.6, WHITE), CSK(1, WHITE),
        })
    end)
    titleGrad.Color = ColorSequence.new({ CSK(0, WHITE), CSK(0.4, WHITE), CSK(0.5, accent), CSK(0.6, WHITE), CSK(1, WHITE) })
    statusDot = new("Frame", {
        Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(49, 31), BackgroundColor3 = Color3.fromRGB(2, 200, 90),
        BorderSizePixel = 0,
    }, header)
    corner(statusDot, 3)
    new("TextLabel", {
        Size = UDim2.fromOffset(150, 12), Position = UDim2.fromOffset(60, 28), BackgroundTransparency = 1,
        Text = "v6.1 · на русском", TextColor3 = MUTED, Font = Enum.Font.GothamMedium, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, header)
    tgtLabel = new("TextLabel", {
        Size = UDim2.fromOffset(80, 46), Position = UDim2.new(1, -214, 0, 0), BackgroundTransparency = 1,
        Text = "цели: 0", TextColor3 = DIM, Font = Enum.Font.GothamMedium, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, header)
    fpsLabel = new("TextLabel", {
        Size = UDim2.fromOffset(70, 46), Position = UDim2.new(1, -128, 0, 0), BackgroundTransparency = 1,
        Text = "-- fps", TextColor3 = DIM, Font = Enum.Font.GothamMedium, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, header)
    local minBtn = new("TextButton", {
        Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -42, 0, 8),
        BackgroundColor3 = PANEL2, BackgroundTransparency = 0.2, Text = "-", TextColor3 = TEXT,
        Font = Enum.Font.GothamBold, TextSize = 16, AutoButtonColor = false, BorderSizePixel = 0,
    }, header)
    corner(minBtn, 15)
    connect(minBtn.MouseEnter, function() tw(minBtn, 0.12, { BackgroundColor3 = Color3.fromRGB(226, 60, 55) }) end)
    connect(minBtn.MouseLeave, function() tw(minBtn, 0.12, { BackgroundColor3 = PANEL2 }) end)
    connect(minBtn.Activated, function() openGoal = 0 end)
    makeDrag(header, shell)

    new("Frame", {
        Size = UDim2.new(1, -20, 0, 1), Position = UDim2.fromOffset(10, 46), BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.9, BorderSizePixel = 0,
    }, main)
    local hshine = new("Frame", {
        Size = UDim2.new(1, -20, 0, 2), Position = UDim2.fromOffset(10, 45), BorderSizePixel = 0,
    }, main)
    bind(hshine, "BackgroundColor3")
    hshineG = new("UIGradient", {
        Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.42, 1), NSK(0.5, 0), NSK(0.58, 1), NSK(1, 1) }),
    }, hshine)
end)

-- плавающая кнопка
local fabRing, fabStroke, fabLogo
section("кнопка", function()
    local fab = new("TextButton", {
        Size = UDim2.fromOffset(48, 48), Position = UDim2.new(0, 16, 0.5, -24), Text = "",
        AutoButtonColor = false, BorderSizePixel = 0,
    }, gui)
    corner(fab, 14)
    bind(fab, "BackgroundColor3")
    fabLogo = buildLogo(fab, 22, BG, 0, 2, false)
    fabLogo.AnchorPoint = Vector2.new(0.5, 0.5)
    fabLogo.Position = UDim2.fromScale(0.5, 0.5)
    fabLogo.Rotation = -14
    fabRing = new("Frame", {
        Size = UDim2.fromOffset(48, 48), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1,
    }, fab)
    corner(fabRing, 14)
    fabStroke = new("UIStroke", { Thickness = 2 }, fabRing)
    bind(fabStroke, "Color")
    makeDrag(fab, fab, function()
        openGoal = (openGoal == 1) and 0 or 1
        closeLauncher()
    end)
end)

-- ============ вкладки ============
local sidebar = new("Frame", {
    Size = UDim2.fromOffset(116, H - 62), Position = UDim2.fromOffset(10, 54), BackgroundTransparency = 1,
}, main)
local pill = new("Frame", {
    Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = PANEL2, BackgroundTransparency = 0.1, BorderSizePixel = 0,
}, sidebar)
corner(pill, 10)
do
    local pillBar = new("Frame", {
        Size = UDim2.fromOffset(3, 20), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5),
        BorderSizePixel = 0,
    }, pill)
    corner(pillBar, 2)
    bind(pillBar, "BackgroundColor3")
end
new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 14), Position = UDim2.new(0, 0, 1, -16), BackgroundTransparency = 1,
    Text = "L — меню · ПК: RShift", TextColor3 = MUTED, Font = Enum.Font.GothamMedium, TextSize = 9,
}, sidebar)

local content = new("Frame", {
    Size = UDim2.fromOffset(W - 146, H - 64), Position = UDim2.fromOffset(136, 54),
    BackgroundTransparency = 1, ClipsDescendants = true,
}, main)

local tabs, tabCount, curTab = {}, 0, nil

local function tabIcon(kind, parent)
    local box = new("Frame", { Size = UDim2.fromOffset(24, 24), Position = UDim2.fromOffset(10, 10), BackgroundTransparency = 1 }, parent)
    local ps = {}
    local function solid(x, y, w, h, r)
        local f = new("Frame", {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = MUTED, BorderSizePixel = 0,
        }, box)
        if r then corner(f, r) end
        ps[#ps + 1] = { f, "BackgroundColor3" }
    end
    local function rng(x, y, w, h, r, th)
        local f = new("Frame", {
            Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1, BorderSizePixel = 0,
        }, box)
        corner(f, r)
        local s = new("UIStroke", { Thickness = th, Color = MUTED }, f)
        ps[#ps + 1] = { s, "Color" }
    end
    if kind == "aim" then
        rng(6, 6, 12, 12, 6, 2)
        solid(10, 10, 4, 4, 2)
        solid(11, 0, 2, 4); solid(11, 20, 2, 4); solid(0, 11, 4, 2); solid(20, 11, 4, 2)
    elseif kind == "eye" then
        rng(4, 7, 16, 10, 5, 2)
        solid(9, 9, 6, 6, 3)
    elseif kind == "user" then
        solid(8, 2, 8, 8, 4)
        solid(4, 12, 16, 10, 4)
    elseif kind == "plus" then
        solid(10, 3, 4, 18, 1)
        solid(3, 10, 18, 4, 1)
    else
        solid(2, 5, 7, 2); solid(10, 3, 4, 6, 2); solid(15, 5, 7, 2)
        solid(2, 11, 12, 2); solid(15, 9, 4, 6, 2); solid(20, 11, 2, 2)
        solid(2, 17, 4, 2); solid(7, 15, 4, 6, 2); solid(12, 17, 10, 2)
    end
    return ps
end

local function selectTab(name)
    curTab = name
    for n, t in pairs(tabs) do
        local on = n == name
        tw(t.lbl, 0.2, { TextColor3 = on and TEXT or MUTED })
        for _, p in ipairs(t.icon) do tw(p[1], 0.2, { [p[2]] = on and accent or MUTED }) end
        if on then
            t.page.CanvasPosition = Vector2.zero
            t.page.Visible = true
            t.page.Position = UDim2.fromOffset(26, 0)
            tw(t.page, 0.34, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
        else
            t.page.Visible = false
        end
    end
    tw(pill, 0.34, { Position = UDim2.fromOffset(0, (tabs[name].idx - 1) * 50) }, Enum.EasingStyle.Back)
end
table.insert(refreshers, function()
    local t = curTab and tabs[curTab]
    if t then for _, p in ipairs(t.icon) do tw(p[1], 0.3, { [p[2]] = accent }) end end
end)

local function addTab(name, iconKind)
    tabCount += 1
    local idx = tabCount
    local page = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
        ScrollingDirection = Enum.ScrollingDirection.Y,
    }, content)
    bind(page, "ScrollBarImageColor3")
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    new("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 8) }, page)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, (idx - 1) * 50),
        BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
    }, sidebar)
    local lbl = new("TextLabel", {
        Size = UDim2.new(1, -44, 1, 0), Position = UDim2.fromOffset(42, 0), BackgroundTransparency = 1,
        Text = name, TextColor3 = MUTED, Font = Enum.Font.GothamBold, TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, b)
    tabs[name] = { btn = b, lbl = lbl, icon = tabIcon(iconKind, b), page = page, idx = idx }
    connect(b.Activated, function() selectTab(name) end)
    return page
end

-- ============ элементы управления ============
local orderN = 0
local function nxt() orderN += 1; return orderN end

local function addSection(page, text)
    local l = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 24), BackgroundTransparency = 1, Text = text, Font = Enum.Font.GothamBold,
        TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nxt(),
    }, page)
    bind(l, "TextColor3")
    local px = (utf8.len(text) or #text) * 8 + 10
    local ln = new("Frame", {
        Size = UDim2.new(1, -(px + 4), 0, 1), Position = UDim2.new(0, px, 0.5, 0),
        BorderSizePixel = 0, BackgroundTransparency = 0.5,
    }, l)
    bind(ln, "BackgroundColor3")
    new("UIGradient", { Transparency = NumberSequence.new({ NSK(0, 0), NSK(1, 1) }) }, ln)
end

local function rowFrame(page, h)
    local r = new("Frame", {
        Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = PANEL, BackgroundTransparency = 0.3,
        BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = nxt(),
    }, page)
    corner(r, 9)
    connect(r.MouseEnter, function() tw(r, 0.12, { BackgroundTransparency = 0.12 }) end)
    connect(r.MouseLeave, function() tw(r, 0.12, { BackgroundTransparency = 0.3 }) end)
    return r
end
local function rowLabel(r, text, w, h)
    return new("TextLabel", {
        Size = UDim2.new(1, -(w or 70), 0, h or 44), Position = UDim2.fromOffset(14, 0),
        BackgroundTransparency = 1, Text = text, TextColor3 = DIM, Font = Enum.Font.GothamMedium,
        TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, r)
end
-- вся строка = кнопка (удобно пальцем)
local function hitBtn(r)
    local b = new("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 6, AutoButtonColor = false,
    }, r)
    local lastX = 0
    connect(b.InputBegan, function(i) if isPointer(i) then lastX = i.Position.X end end)
    return b, function() return lastX end
end
local function ripple(r, px, col, tr)
    local fx = math.clamp((px - r.AbsolutePosition.X) / math.max(r.AbsoluteSize.X, 1), 0, 1)
    local c = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(fx, 0.5), Size = UDim2.fromOffset(0, 0),
        BackgroundColor3 = col or accent, BackgroundTransparency = tr or 0.6, BorderSizePixel = 0, ZIndex = 4,
    }, r)
    corner(c, 999)
    tw(c, 0.5, { Size = UDim2.fromOffset(520, 520), BackgroundTransparency = 1 })
    task.delay(0.55, function() c:Destroy() end)
end

local function addToggle(page, text, key, cb)
    local r = rowFrame(page, 44)
    local lab = rowLabel(r, text, 70)
    local ind = new("Frame", {
        Size = UDim2.fromOffset(3, 0), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), BorderSizePixel = 0,
    }, r)
    corner(ind, 2)
    bind(ind, "BackgroundColor3")
    local sw = new("Frame", {
        Size = UDim2.fromOffset(44, 24), Position = UDim2.new(1, -56, 0.5, -12), BackgroundColor3 = OFF, BorderSizePixel = 0,
    }, r)
    corner(sw, 12)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0,
    }, sw)
    corner(knob, 9)
    local function render()
        local on = cfg[key]
        tw(sw, 0.2, { BackgroundColor3 = on and accent or OFF })
        tw(knob, 0.28, { Position = on and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) }, Enum.EasingStyle.Back)
        tw(ind, 0.22, { Size = UDim2.new(0, 3, on and 0.55 or 0, 0) })
        tw(lab, 0.2, { TextColor3 = on and TEXT or DIM })
    end
    table.insert(refreshers, render)
    local hit, lx = hitBtn(r)
    connect(hit.Activated, function()
        cfg[key] = not cfg[key]
        render()
        ripple(r, lx())
        if cb then pcall(cb, cfg[key]) end
        notify(text .. ": " .. (cfg[key] and "вкл" or "выкл"))
    end)
    render()
end

local function addSlider(page, text, key, min, max, step, suffix)
    step = step or 1
    local r = rowFrame(page, 58)
    rowLabel(r, text, 110, 34)
    local val = new("TextLabel", {
        Size = UDim2.fromOffset(90, 34), Position = UDim2.new(1, -102, 0, 0), BackgroundTransparency = 1,
        Font = Enum.Font.GothamBold, TextSize = 13, TextXAlignment = Enum.TextXAlignment.Right,
    }, r)
    bind(val, "TextColor3")
    local hit = new("Frame", {
        Size = UDim2.new(1, -28, 0, 28), Position = UDim2.fromOffset(14, 28), BackgroundTransparency = 1, Active = true,
    }, r)
    local bar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 0.5, -2), BackgroundColor3 = OFF, BorderSizePixel = 0,
    }, hit)
    corner(bar, 2)
    local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, bar)
    corner(fill, 2)
    bind(fill, "BackgroundColor3")
    local thumb = new("Frame", {
        Size = UDim2.fromOffset(16, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3,
    }, bar)
    corner(thumb, 8)
    local ts = new("UIStroke", { Thickness = 2 }, thumb)
    bind(ts, "Color")
    local function refresh()
        local p = (cfg[key] - min) / (max - min)
        tw(fill, 0.06, { Size = UDim2.fromScale(p, 1) })
        tw(thumb, 0.06, { Position = UDim2.fromScale(p, 0.5) })
        val.Text = tostring(cfg[key]) .. (suffix or "")
    end
    local dragging, curInput = false, nil
    local function setX(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        local v = min + (max - min) * rel
        cfg[key] = math.clamp(math.floor(v / step + 0.5) * step, min, max)
        refresh()
    end
    connect(hit.InputBegan, function(i)
        if isPointer(i) then
            dragging, curInput = true, i
            page.ScrollingEnabled = false
            tw(thumb, 0.1, { Size = UDim2.fromOffset(21, 21) })
            setX(i.Position.X)
        end
    end)
    connect(UIS.InputChanged, function(i)
        if dragging and isMove(i) and (i == curInput or i.UserInputType == Enum.UserInputType.MouseMovement) then
            setX(i.Position.X)
        end
    end)
    connect(UIS.InputEnded, function(i)
        if dragging and isPointer(i) then
            dragging = false
            page.ScrollingEnabled = true
            tw(thumb, 0.15, { Size = UDim2.fromOffset(16, 16) })
        end
    end)
    refresh()
end

local function addCycle(page, text, key, options, cb)
    local r = rowFrame(page, 44)
    rowLabel(r, text, 150)
    local chip = new("TextLabel", {
        Size = UDim2.fromOffset(128, 28), Position = UDim2.new(1, -140, 0.5, -14), BackgroundColor3 = PANEL2,
        BackgroundTransparency = 0.2, Text = cfg[key], Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0,
    }, r)
    corner(chip, 8)
    bind(chip, "TextColor3")
    local hit, lx = hitBtn(r)
    connect(hit.Activated, function()
        local idx = table.find(options, cfg[key]) or 0
        cfg[key] = options[idx % #options + 1]
        chip.Text = cfg[key]
        ripple(r, lx())
        if cb then pcall(cb, cfg[key]) end
    end)
end

local function addButton(page, text, cb, danger)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 42), Text = text, TextColor3 = danger and WHITE or BG, LayoutOrder = nxt(),
        Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = false, BorderSizePixel = 0, ClipsDescendants = true,
    }, page)
    corner(b, 10)
    if danger then b.BackgroundColor3 = Color3.fromRGB(226, 60, 55) else bind(b, "BackgroundColor3") end
    local lastX = 0
    connect(b.InputBegan, function(i) if isPointer(i) then lastX = i.Position.X end end)
    connect(b.Activated, function()
        ripple(b, lastX, WHITE, 0.55)
        pcall(cb)
    end)
end

local function addInfo(page, text, h)
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, h or 44), BackgroundTransparency = 1, TextWrapped = true, LayoutOrder = nxt(),
        Text = text, TextColor3 = MUTED, Font = Enum.Font.GothamMedium, TextSize = 11,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
    }, page)
end

-- ============ сущности: игроки + боты ============
local ents, entN = {}, 0
local refreshEntities
section("сущности", function()
    local npcSet = {}
    local lastPrune = 0

    local function sameTeam(plr)
        if plr.Team ~= nil and lp.Team ~= nil then return plr.Team == lp.Team end
        if not plr.Neutral and not lp.Neutral then return plr.TeamColor == lp.TeamColor end
        return false
    end

    local function entParts(char)
        local hum = char:FindFirstChildOfClass("Humanoid")
        local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso")
            or char:FindFirstChild("Torso") or char.PrimaryPart or char:FindFirstChildWhichIsA("BasePart")
        return hum, hrp
    end

    local function regNpc(h)
        if not alive or not h:IsA("Humanoid") then return end
        local m = h.Parent
        if m and m:IsA("Model") and not npcSet[m] and m ~= lp.Character then npcSet[m] = h end
    end

    task.spawn(function()
        local i = 0
        for _, d in ipairs(workspace:GetDescendants()) do
            if not alive then return end
            if d:IsA("Humanoid") then regNpc(d) end
            i += 1
            if i % 500 == 0 then task.wait() end
        end
    end)
    connect(workspace.DescendantAdded, function(d)
        if d:IsA("Humanoid") then task.defer(regNpc, d) end
    end)

    refreshEntities = function()
        local now = os.clock()
        if now - lastPrune > 1.5 then
            lastPrune = now
            for m in pairs(npcSet) do
                if not m:IsDescendantOf(workspace) then npcSet[m] = nil end
            end
        end
        local n = 0
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp then
                local char = plr.Character
                if char then
                    local hum, hrp = entParts(char)
                    if hrp and not (hum and hum.Health <= 0) then
                        n += 1
                        ents[n] = {
                            key = plr, plr = plr, char = char, hum = hum, hrp = hrp,
                            bot = false, team = sameTeam(plr), name = plr.DisplayName,
                        }
                    end
                end
            end
        end
        for model, hum in pairs(npcSet) do
            if model.Parent and hum.Parent == model and hum.Health > 0 and model ~= lp.Character
                and not Players:GetPlayerFromCharacter(model) then
                local _, hrp = entParts(model)
                if hrp then
                    n += 1
                    ents[n] = {
                        key = model, char = model, hum = hum, hrp = hrp,
                        bot = true, team = false, name = string.sub(model.Name, 1, 18),
                    }
                end
            end
        end
        for i = n + 1, #ents do ents[i] = nil end
        return n
    end
end)

local function modeOk(e, mode)
    if mode == "Игроки" then return not e.bot end
    if mode == "Боты" then return e.bot end
    return true
end

-- ============ полёт / свет / хитбоксы / отдача ============
local flyBV, flyBG
local flyUp, flyDown, aimHeld = false, false, false
local function stopFly()
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
end

local origStat = setmetatable({}, { __mode = "k" })
local function stat(hum)
    local s = origStat[hum]
    if not s then
        s = { ws = hum.WalkSpeed, jp = hum.JumpPower }
        origStat[hum] = s
    end
    return s
end
local function resetChar()
    local char = lp.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        local s = origStat[hum]
        hum.WalkSpeed = s and s.ws or 16
        hum.JumpPower = s and s.jp or 50
    end
end

local origGrav = workspace.Gravity
local gravApplied = false

local lightOrig
local function fullbrightStep(on)
    if on then
        lightOrig = lightOrig or {
            Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
            GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient,
        }
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 1e9
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(170, 170, 170)
    elseif lightOrig then
        for k, v in pairs(lightOrig) do pcall(function() Lighting[k] = v end) end
        lightOrig = nil
    end
end

local hbOrig = setmetatable({}, { __mode = "k" })
local function hitboxStep()
    local seen = {}
    if cfg.hitbox then
        for i = 1, entN do
            local e = ents[i]
            local hrp = e.char:FindFirstChild("HumanoidRootPart")
            if hrp and modeOk(e, cfg.aimTargets) and not (cfg.aimTeam and e.team) then
                seen[hrp] = true
                if not hbOrig[hrp] then hbOrig[hrp] = { hrp.Size, hrp.Transparency, hrp.CanCollide } end
                hrp.Size = Vector3.new(cfg.hitSize, cfg.hitSize, cfg.hitSize)
                hrp.Transparency = 0.8
                hrp.CanCollide = false
            end
        end
    end
    for hrp, o in pairs(hbOrig) do
        if not seen[hrp] then
            if hrp.Parent then hrp.Size, hrp.Transparency, hrp.CanCollide = o[1], o[2], o[3] end
            hbOrig[hrp] = nil
        end
    end
end

local scanRecoil, restoreRecoil
section("отдача", function()
    local RK = {
        "Recoil", "recoil", "RecoilMax", "RecoilMin", "recoilMax", "recoilMin", "RecoilPower", "RecoilAmount",
        "RecoilX", "RecoilY", "VerticalRecoil", "HorizontalRecoil", "CameraRecoil", "Kick", "kick",
        "Spread", "spread", "SpreadMax", "MaxSpread", "BaseSpread", "MinSpread", "BulletSpread",
    }
    local recoilBackup = {}
    local scanning = false
    local function backupSet(setter, restore)
        table.insert(recoilBackup, restore)
        pcall(setter)
    end
    local function scanTool(tool)
        for _, d in ipairs(tool:GetDescendants()) do
            if d:IsA("NumberValue") or d:IsA("IntValue") then
                local n = d.Name:lower()
                if n:find("recoil") or n:find("spread") then
                    local ov = d.Value
                    backupSet(function() d.Value = 0 end, function() d.Value = ov end)
                end
            end
        end
        for k, v in pairs(tool:GetAttributes()) do
            local n = tostring(k):lower()
            if type(v) == "number" and (n:find("recoil") or n:find("spread")) then
                backupSet(function() tool:SetAttribute(k, 0) end, function() tool:SetAttribute(k, v) end)
            end
        end
    end
    scanRecoil = function()
        if scanning then return end
        scanning = true
        task.spawn(function()
            if lp.Character then
                for _, t in ipairs(lp.Character:GetChildren()) do if t:IsA("Tool") then scanTool(t) end end
            end
            for _, t in ipairs(lp.Backpack:GetChildren()) do if t:IsA("Tool") then scanTool(t) end end
            if getgc then
                local ok, list = pcall(getgc, true)
                if ok and type(list) == "table" then
                    for idx, t in ipairs(list) do
                        if type(t) == "table" then
                            for _, k in ipairs(RK) do
                                local v = rawget(t, k)
                                if type(v) == "number" and v ~= 0 then
                                    backupSet(function() t[k] = 0 end, function() t[k] = v end)
                                end
                            end
                        end
                        if idx % 3000 == 0 then task.wait() end
                    end
                end
            end
            scanning = false
        end)
    end
    restoreRecoil = function()
        for _, f in ipairs(recoilBackup) do pcall(f) end
        recoilBackup = {}
    end
    local function hookChar(char)
        connect(char.ChildAdded, function(c)
            if cfg.noRecoil and c:IsA("Tool") then
                task.delay(0.4, function() if alive and cfg.noRecoil then scanRecoil() end end)
            end
        end)
    end
    if lp.Character then hookChar(lp.Character) end
    connect(lp.CharacterAdded, hookChar)
end)

local function fpsBoost()
    task.spawn(function()
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        Lighting.GlobalShadows = false
        for _, e in ipairs(Lighting:GetChildren()) do
            if e:IsA("BlurEffect") or e:IsA("SunRaysEffect") or e:IsA("BloomEffect") or e:IsA("DepthOfFieldEffect") then
                pcall(function() e.Enabled = false end)
            end
        end
        local i = 0
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire")
                or d:IsA("Sparkles") or d:IsA("Beam") then
                pcall(function() d.Enabled = false end)
            end
            i += 1
            if i % 400 == 0 then task.wait() end
        end
        notify("FPS повышен")
    end)
end

-- ============ страницы ============
section("страницы", function()
    local aimPage = addTab("ПРИЦЕЛ", "aim")
    local espPage = addTab("ВИЗУАЛ", "eye")
    local plrPage = addTab("ИГРОК", "user")
    local fightPage = addTab("БОЙ", "plus")
    local setPage = addTab("ОПЦИИ", "sliders")

    addSection(aimPage, "АИМБОТ")
    addToggle(aimPage, "Аимбот", "aim")
    addCycle(aimPage, "Метод", "aimMethod", OPT.method)
    addCycle(aimPage, "Цели", "aimTargets", OPT.targets)
    addCycle(aimPage, "Часть тела", "aimPart", OPT.part)
    addCycle(aimPage, "Приоритет", "aimPriority", OPT.prio)
    addCycle(aimPage, "Активация", "aimTrigger", OPT.trig)
    addSection(aimPage, "НАСТРОЙКА")
    addSlider(aimPage, "Радиус FOV", "fov", 40, 600, 5, "px")
    addSlider(aimPage, "Шанс попадания", "hitChance", 10, 100, 5, "%")
    addSlider(aimPage, "Плавность", "smooth", 1, 20, 1, "")
    addSlider(aimPage, "Упреждение", "predict", 0, 30, 1, "")
    addSlider(aimPage, "Дальность аима", "aimDist", 100, 3000, 50, "м")
    addSection(aimPage, "ПРОВЕРКИ")
    addToggle(aimPage, "Не целиться в своих", "aimTeam")
    addToggle(aimPage, "Проверка стен", "aimWall")
    addToggle(aimPage, "Залипание на цели", "sticky")
    addToggle(aimPage, "Круг FOV", "showFov")
    addToggle(aimPage, "Маркер цели", "showLock")

    addSection(espPage, "ESP")
    addToggle(espPage, "Включить ESP", "esp")
    addCycle(espPage, "Цели ESP", "espTargets", OPT.targets)
    addToggle(espPage, "Рамка", "box")
    addToggle(espPage, "Подсветка (чамсы)", "chams")
    addToggle(espPage, "Имя", "names")
    addToggle(espPage, "Здоровье", "health")
    addToggle(espPage, "Дистанция", "dist")
    addToggle(espPage, "Линии к целям", "tracers")
    addToggle(espPage, "Скрывать союзников", "espTeam")
    addSlider(espPage, "Дальность ESP", "espDist", 100, 5000, 50, "м")
    addSection(espPage, "ЛИНИИ")
    addSlider(espPage, "Толщина линий", "lineW", 1, 3, 1, "px")
    addSlider(espPage, "Размер уголков", "corner", 10, 50, 2, "%")
    addSection(espPage, "РАДАР")
    addToggle(espPage, "Мини-радар", "radar")
    addSlider(espPage, "Дальность радара", "radarRange", 50, 600, 10, "м")
    addSection(espPage, "МИР")
    addToggle(espPage, "Яркий свет", "fullbright", function(on) if not on then fullbrightStep(false) end end)

    addSection(plrPage, "ДВИЖЕНИЕ")
    addToggle(plrPage, "Полёт", "fly", function(on) if not on then stopFly() end end)
    addSlider(plrPage, "Скорость полёта", "flySpeed", 20, 250, 5, "")
    addToggle(plrPage, "Ноклип", "noclip")
    addToggle(plrPage, "Скорость бега", "speedOn", function(on) if not on then resetChar() end end)
    addSlider(plrPage, "Значение скорости", "speed", 16, 200, 1, "")
    addToggle(plrPage, "Сила прыжка", "jumpOn", function(on) if not on then resetChar() end end)
    addSlider(plrPage, "Значение прыжка", "jump", 50, 300, 5, "")
    addToggle(plrPage, "Бесконечный прыжок", "infjump")
    addToggle(plrPage, "Авто-прыжок (бхоп)", "bhop")
    addSection(plrPage, "МИР И КАМЕРА")
    addToggle(plrPage, "Своя гравитация", "gravOn")
    addSlider(plrPage, "Значение гравитации", "grav", 10, 300, 5, "")
    addToggle(plrPage, "Свой FOV камеры", "fovOn", function(on)
        if not on and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = 70 end
    end)
    addSlider(plrPage, "Значение FOV", "fovVal", 40, 120, 1, "")

    addSection(fightPage, "ОРУЖИЕ")
    addToggle(fightPage, "Без отдачи и разброса", "noRecoil", function(on)
        if on then scanRecoil() else restoreRecoil() end
    end)
    addSection(fightPage, "ХИТБОКСЫ")
    addToggle(fightPage, "Увеличить хитбоксы", "hitbox")
    addSlider(fightPage, "Размер хитбокса", "hitSize", 2, 25, 1, "")
    addInfo(fightPage, "Хитбоксы и аим берут цели из выбора «Цели» на вкладке ПРИЦЕЛ (игроки / боты / все).", 36)

    addSection(setPage, "ИНТЕРФЕЙС")
    addCycle(setPage, "Тема", "theme", themeNames, function(v) setAccent(THEMES[v]) end)
    addSlider(setPage, "Размер меню", "uiScale", 60, 140, 5, "%")
    addToggle(setPage, "Летающие иконки", "icons")
    addSection(setPage, "СИСТЕМА")
    addToggle(setPage, "Анти-АФК", "antiAfk")
    addButton(setPage, "Повысить FPS", fpsBoost)
    addButton(setPage, "Перезайти на сервер", function()
        notify("перезаход...")
        pcall(function()
            if #Players:GetPlayers() <= 1 then
                TeleportService:Teleport(game.PlaceId, lp)
            else
                TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp)
            end
        end)
    end)
    addInfo(setPage, "Кнопка-логотип слева — открыть/закрыть меню (её можно таскать). ПК: RightShift. Шапку тоже можно таскать. Метод «Мышь» — только для ПК-экзекьюторов. Активация «Кнопка» — экранная кнопка ЦЕЛЬ на телефоне.", 58)
    addButton(setPage, "ВЫГРУЗИТЬ СКРИПТ", function() if env.LeoHubUnload then env.LeoHubUnload() end end, true)
end)

pcall(selectTab, "ПРИЦЕЛ")

-- рамка окна
do
    local borderFrame = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 10 }, main)
    corner(borderFrame, 14)
    local bStroke = new("UIStroke", { Thickness = 1, Transparency = 0.55 }, borderFrame)
    bind(bStroke, "Color")
end

-- экранные кнопки (телефон)
local upBtn, dnBtn, aimBtn
section("экранные кнопки", function()
    local function holdBtn(text, y, setter)
        local b = new("TextButton", {
            Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, y),
            BackgroundColor3 = BG, BackgroundTransparency = 0.25, Text = text, TextColor3 = TEXT,
            Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, Visible = false, BorderSizePixel = 0,
        }, gui)
        corner(b, 30)
        local s = new("UIStroke", { Thickness = 2, Transparency = 0.2 }, b)
        bind(s, "Color")
        connect(b.InputBegan, function(i)
            if isPointer(i) then setter(true); tw(b, 0.1, { BackgroundTransparency = 0.02 }) end
        end)
        connect(b.InputEnded, function(i)
            if isPointer(i) then setter(false); tw(b, 0.1, { BackgroundTransparency = 0.25 }) end
        end)
        return b
    end
    upBtn = holdBtn("ВВЕРХ", -80, function(v) flyUp = v end)
    dnBtn = holdBtn("ВНИЗ", -12, function(v) flyDown = v end)
    aimBtn = holdBtn("ЦЕЛЬ", 56, function(v) aimHeld = v end)
end)

connect(UIS.InputBegan, function(i, gpe)
    if not gpe and i.KeyCode == Enum.KeyCode.RightShift then
        openGoal = (openGoal == 1) and 0 or 1
        closeLauncher()
    end
end)

-- ============ ESP ============
local espObjs = {}
local chamBudget = 31

local function makeEsp(key)
    local o = { c = {}, hp = 1, miss = 0 }
    for i = 1, 8 do
        o.c[i] = new("Frame", { BorderSizePixel = 0, Visible = false }, espLayer)
    end
    o.name = new("TextLabel", {
        Size = UDim2.fromOffset(200, 14), BackgroundTransparency = 1, Visible = false,
        Font = Enum.Font.GothamMedium, TextSize = 11, TextStrokeTransparency = 0.45,
    }, espLayer)
    o.dist = new("TextLabel", {
        Size = UDim2.fromOffset(200, 14), BackgroundTransparency = 1, Visible = false,
        Font = Enum.Font.GothamMedium, TextSize = 10, TextStrokeTransparency = 0.45,
        TextColor3 = Color3.fromRGB(225, 232, 238),
    }, espLayer)
    o.hpBack = new("Frame", {
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, BorderSizePixel = 0, Visible = false,
    }, espLayer)
    o.hpFill = new("Frame", {
        Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BorderSizePixel = 0,
    }, o.hpBack)
    o.tracer = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundTransparency = 0.4, Visible = false,
    }, espLayer)
    o.hl = new("Highlight", {
        FillTransparency = 0.65, OutlineTransparency = 0.2,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Enabled = false,
    }, gui)
    espObjs[key] = o
    return o
end

local function hideEsp(o)
    for _, f in ipairs(o.c) do f.Visible = false end
    o.name.Visible = false
    o.dist.Visible = false
    o.hpBack.Visible = false
    o.tracer.Visible = false
    o.hl.Enabled = false
end

local function destroyEsp(key)
    local o = espObjs[key]
    if o then
        for _, f in ipairs(o.c) do pcall(function() f:Destroy() end) end
        for _, k in ipairs({ "name", "dist", "hpBack", "tracer", "hl" }) do pcall(function() o[k]:Destroy() end) end
        espObjs[key] = nil
    end
end
connect(Players.PlayerRemoving, destroyEsp)

local function drawEsp(e, cam, lockKey)
    local o = espObjs[e.key]
    local on = cfg.esp and modeOk(e, cfg.espTargets) and not (cfg.espTeam and e.team)
    local dist = 0
    if on then
        dist = (e.hrp.Position - cam.CFrame.Position).Magnitude
        on = dist <= cfg.espDist
    end
    if not on then
        if o then hideEsp(o) end
        return false
    end

    local cf, size = e.char:GetBoundingBox()
    local hh = math.clamp(size.Y, 3, 40) / 2
    local up = Vector3.new(0, hh, 0)
    local top = cam:WorldToViewportPoint(cf.Position + up)
    local bot = cam:WorldToViewportPoint(cf.Position - up)
    if top.Z <= 0 or bot.Z <= 0 then
        if o then hideEsp(o) end
        return false
    end
    o = o or makeEsp(e.key)

    local isLock = lockKey ~= nil and e.key == lockKey
    local col = isLock and C_LOCK or (e.bot and C_BOT or (e.team and C_TEAM or C_ENEMY))
    local h = math.abs(bot.Y - top.Y)
    local w = h * math.clamp(size.X / math.max(size.Y, 0.1) * 0.8, 0.35, 1.4)
    local cx = (top.X + bot.X) / 2
    local ty = math.min(top.Y, bot.Y)
    local x = cx - w / 2
    local t = cfg.lineW

    local cham = cfg.chams and chamBudget > 0
    if cham then
        chamBudget -= 1
        o.hl.Adornee = e.char
        o.hl.FillColor = col
        o.hl.OutlineColor = WHITE
    end
    o.hl.Enabled = cham

    local c = o.c
    local L = math.max(3, math.min(w, h) * cfg.corner / 100)
    for i = 1, 8 do
        c[i].Visible = cfg.box
        c[i].BackgroundColor3 = col
    end
    if cfg.box then
        setRect(c[1], x, ty, L, t)
        setRect(c[2], x, ty, t, L)
        setRect(c[3], x + w - L, ty, L, t)
        setRect(c[4], x + w - t, ty, t, L)
        setRect(c[5], x, ty + h - t, L, t)
        setRect(c[6], x, ty + h - L, t, L)
        setRect(c[7], x + w - L, ty + h - t, L, t)
        setRect(c[8], x + w - t, ty + h - L, t, L)
    end

    o.name.Visible = cfg.names
    if cfg.names then
        o.name.Position = UDim2.fromOffset(round(cx - 100), round(ty - 15))
        o.name.Text = e.bot and ("[БОТ] " .. e.name) or e.name
        o.name.TextColor3 = col
    end

    o.dist.Visible = cfg.dist
    if cfg.dist then
        o.dist.Position = UDim2.fromOffset(round(cx - 100), round(ty + h + 2))
        o.dist.Text = "[" .. math.floor(dist) .. " м]"
    end

    local p = e.hum and math.clamp(e.hum.Health / math.max(e.hum.MaxHealth, 1), 0, 1) or 1
    o.hp += (p - o.hp) * 0.25
    o.hpBack.Visible = cfg.health
    if cfg.health then
        o.hpBack.Position = UDim2.fromOffset(round(x - 4 - t), round(ty))
        o.hpBack.Size = UDim2.fromOffset(t + 1, math.max(1, round(h)))
        o.hpFill.Size = UDim2.fromScale(1, o.hp)
        o.hpFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(70, 255, 110), o.hp)
    end

    o.tracer.Visible = cfg.tracers
    if cfg.tracers then
        o.tracer.BackgroundColor3 = col
        setLine(o.tracer, Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y), Vector2.new(cx, ty + h), t)
    end
    return true
end

-- ============ радар ============
local updateRadar
section("радар", function()
    local RAD = 62
    local radar = new("Frame", {
        Size = UDim2.fromOffset(RAD * 2, RAD * 2), Position = UDim2.fromOffset(84, 64), BackgroundColor3 = BG,
        BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false, Active = true,
    }, gui)
    corner(radar, RAD)
    local radarStroke = new("UIStroke", { Thickness = 1, Transparency = 0.3 }, radar)
    bind(radarStroke, "Color")
    local sweep = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = accent, BorderSizePixel = 0 }, radar)
    corner(sweep, RAD)
    local sweepG = new("UIGradient", {
        Color = ColorSequence.new(accent),
        Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.5, 0.8), NSK(1, 1) }),
    }, sweep)
    table.insert(refreshers, function() sweepG.Color = ColorSequence.new(accent) end)
    new("Frame", { Size = UDim2.fromOffset(RAD * 2 - 10, 1), Position = UDim2.fromOffset(5, RAD), BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0 }, radar)
    new("Frame", { Size = UDim2.fromOffset(1, RAD * 2 - 10), Position = UDim2.fromOffset(RAD, 5), BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, BorderSizePixel = 0 }, radar)
    local radarMid = new("Frame", {
        Size = UDim2.fromOffset(RAD, RAD), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, radar)
    corner(radarMid, RAD / 2)
    new("UIStroke", { Thickness = 1, Color = WHITE, Transparency = 0.9 }, radarMid)
    local radarMe = new("Frame", {
        Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3,
    }, radar)
    corner(radarMe, 3)
    makeDrag(radar, radar)

    local radarDots = {}
    local function makeDot()
        local d = new("Frame", {
            Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 3,
        }, radar)
        corner(d, 3)
        return d
    end

    updateRadar = function(cam, n, t, lockKey)
        radar.Visible = cfg.radar
        if not cfg.radar then return end
        sweepG.Rotation = (t * 100) % 360
        local camCF = cam.CFrame
        local range = cfg.radarRange
        local scale = (RAD - 5) / range
        local used = 0
        for i = 1, n do
            local e = ents[i]
            if modeOk(e, cfg.espTargets) and not (cfg.espTeam and e.team) then
                local rel = camCF:PointToObjectSpace(e.hrp.Position)
                local dx, dy = rel.X, rel.Z
                local m = math.sqrt(dx * dx + dy * dy)
                if m > range then dx, dy = dx / m * range, dy / m * range end
                used += 1
                local d = radarDots[used]
                if not d then
                    d = makeDot()
                    radarDots[used] = d
                end
                d.Visible = true
                d.BackgroundColor3 = (lockKey ~= nil and e.key == lockKey) and C_LOCK or (e.bot and C_BOT or (e.team and C_TEAM or C_ENEMY))
                d.Position = UDim2.fromOffset(RAD + round(dx * scale), RAD + round(dy * scale))
            end
        end
        for i = used + 1, #radarDots do radarDots[i].Visible = false end
    end
end)

-- ============ аимбот + кадровый цикл ============
section("аимбот", function()
    local function aimCenter(cam)
        if UIS.MouseBehavior ~= Enum.MouseBehavior.Default or isTouch then
            return cam.ViewportSize / 2
        end
        return UIS:GetMouseLocation()
    end

    local function triggerHeld()
        local t = cfg.aimTrigger
        if t == "ПКМ" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) end
        if t == "ЛКМ" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) end
        if t == "Кнопка" then return aimHeld end
        return true
    end

    local function visible(cam, part)
        local origin = cam.CFrame.Position
        local ignore = { part.Parent }
        if lp.Character then table.insert(ignore, lp.Character) end
        local rp = RaycastParams.new()
        rp.FilterType = Enum.RaycastFilterType.Exclude
        for _ = 1, 8 do
            rp.FilterDescendantsInstances = ignore
            local res = workspace:Raycast(origin, part.Position - origin, rp)
            if not res then return true end
            local hit = res.Instance
            local model = hit:FindFirstAncestorOfClass("Model")
            if hit.CanCollide == false or hit.Transparency >= 0.9
                or (model and model:FindFirstChildOfClass("Humanoid")) then
                table.insert(ignore, hit)
            else
                return false
            end
        end
        return false
    end

    local function pickPart(e, cam, center)
        local m = cfg.aimPart
        local head = e.char:FindFirstChild("Head")
        local hasHead = head and head:IsA("BasePart")
        if m == "Голова" then return hasHead and head or e.hrp end
        if m == "Торс" then return e.hrp end
        if hasHead then
            local a = cam:WorldToViewportPoint(head.Position)
            local b = cam:WorldToViewportPoint(e.hrp.Position)
            local da = (Vector2.new(a.X, a.Y) - center).Magnitude
            local db = (Vector2.new(b.X, b.Y) - center).Magnitude
            return da <= db and head or e.hrp
        end
        return e.hrp
    end

    local function getTarget(cam, center, n)
        local camPos = cam.CFrame.Position
        local bestE, bestPart, bestPos, bestVal = nil, nil, nil, math.huge
        for i = 1, n do
            local e = ents[i]
            if modeOk(e, cfg.aimTargets) and not (cfg.aimTeam and e.team) then
                local dist = (e.hrp.Position - camPos).Magnitude
                if dist <= cfg.aimDist then
                    local part = pickPart(e, cam, center)
                    if part then
                        local pos = part.Position
                        if cfg.predict > 0 then pos += part.AssemblyLinearVelocity * (cfg.predict / 100) end
                        local sp, on = cam:WorldToViewportPoint(pos)
                        if on then
                            local d2 = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                            local isSticky = cfg.sticky and stickyKey == e.key
                            local lim = isSticky and cfg.fov * 1.3 or cfg.fov
                            if d2 <= lim then
                                local val
                                if cfg.aimPriority == "Ближайший" then
                                    val = dist
                                elseif cfg.aimPriority == "Мало HP" then
                                    val = e.hum and e.hum.Health or 100
                                else
                                    val = d2
                                end
                                if isSticky then val -= 1e6 end
                                if val < bestVal and (not cfg.aimWall or visible(cam, part)) then
                                    bestE, bestPart, bestPos, bestVal = e, part, pos, val
                                end
                            end
                        end
                    end
                end
            end
        end
        return bestPart, bestPos, bestE
    end

    local function camAim(cam, pos, dt)
        local alpha = 1
        if cfg.smooth > 1 then alpha = 1 - math.exp(-dt * (36 / cfg.smooth)) end
        cam.CFrame = cam.CFrame:Lerp(CFrame.lookAt(cam.CFrame.Position, pos), alpha)
    end

    local function mouseAim(cam, pos, center)
        local sp = cam:WorldToViewportPoint(pos)
        local k = math.clamp(1 / cfg.smooth, 0.05, 0.6)
        mousemoverel((sp.X - center.X) * k, (sp.Y - center.Y) * k)
    end

    local function frameStep(dt)
        local cam = workspace.CurrentCamera
        if not cam then return end
        local t = os.clock()
        local n = refreshEntities()
        entN = n
        dbg.targets = n
        if cfg.fovOn then cam.FieldOfView = cfg.fovVal end

        local c = aimCenter(cam)
        local showFov = cfg.aim and cfg.showFov
        fovCircle.Visible = showFov
        if showFov then
            fovCircle.Position = UDim2.fromOffset(round(c.X), round(c.Y))
            local d = round(cfg.fov * 2)
            fovCircle.Size = UDim2.fromOffset(d, d)
        end

        silentTarget, silentPos, silentEnt = nil, nil, nil
        trigHeld = triggerHeld()
        if cfg.aim then
            local ok, part, pos, ent = pcall(getTarget, cam, c, n)
            if ok and part then
                silentTarget, silentPos, silentEnt = part, pos, ent
                stickyKey = ent.key
                if trigHeld then
                    local m = cfg.aimMethod
                    if m == "Мышь" and mousemoverel then
                        pcall(mouseAim, cam, pos, c)
                    elseif m == "Камера" or m == "Камера+Тихий" or m == "Мышь" or (m == "Тихий" and not hooked) then
                        pcall(camAim, cam, pos, dt)
                    end
                end
            else
                stickyKey = nil
            end
        else
            stickyKey = nil
        end
        fovStroke.Transparency = silentTarget and 0 or 0.35

        -- маркер цели (после движения камеры, целые пиксели)
        local drawn = false
        if silentTarget and cfg.showLock then
            local sp = cam:WorldToViewportPoint(silentPos)
            if sp.Z > 0 then
                drawn = true
                local ax, ay = round(sp.X), round(sp.Y)
                local mp = UDim2.fromOffset(ax, ay)
                lockRing.Visible, lockRing2.Visible, lockDot.Visible, lockLine.Visible = true, true, true, true
                lockRing.Position = mp
                lockRing2.Position = mp
                lockDot.Position = mp
                lockRing2Stroke.Transparency = 0.35 + 0.45 * (0.5 + 0.5 * math.sin(t * 8))
                setLine(lockLine, Vector2.new(c.X, c.Y), Vector2.new(ax, ay), 1)
            end
        end
        if not drawn then
            lockRing.Visible, lockRing2.Visible, lockDot.Visible, lockLine.Visible = false, false, false, false
        end

        -- ESP
        chamBudget = 31
        local lockKey = silentEnt and silentEnt.key or nil
        if cfg.esp or next(espObjs) ~= nil then
            local seen = {}
            for i = 1, n do
                local e = ents[i]
                seen[e.key] = true
                safe("esp", drawEsp, e, cam, lockKey)
            end
            for key, o in pairs(espObjs) do
                if seen[key] then
                    o.miss = 0
                else
                    hideEsp(o)
                    o.miss += dt
                    if o.miss > 3 then destroyEsp(key) end
                end
            end
        end

        updateRadar(cam, n, t, lockKey)
    end

    RunService:BindToRenderStep("LeoHubMain", Enum.RenderPriority.Last.Value, function(dt)
        safe("кадр", frameStep, dt)
    end)
end)

-- ============ тихий аим (хуки) ============
section("хуки", function()
    local wrap = newcclosure or function(f) return f end
    local mouse = lp:GetMouse()

    local function nearShooter(origin)
        local cam = workspace.CurrentCamera
        if cam and (origin - cam.CFrame.Position).Magnitude < 40 then return true end
        local char = lp.Character
        local hrp = char and char:FindFirstChild("HumanoidRootPart")
        return hrp ~= nil and (origin - hrp.Position).Magnitude < 40
    end

    local function silentOn()
        return alive and cfg.aim and silentTarget ~= nil and silentPos ~= nil and trigHeld
            and (cfg.aimMethod == "Тихий" or cfg.aimMethod == "Камера+Тихий")
            and math.random(1, 100) <= cfg.hitChance
    end

    pcall(function()
        if not (hookmetamethod and getnamecallmethod and checkcaller) then return end

        local oldNC
        oldNC = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            local m = getnamecallmethod()
            if (m == "Raycast" or m == "FindPartOnRay" or m == "FindPartOnRayWithIgnoreList"
                or m == "FindPartOnRayWithWhitelist" or m == "ViewportPointToRay" or m == "ScreenPointToRay")
                and alive and silentTarget and not checkcaller() and silentOn() then
                local a = table.pack(...)
                if m == "Raycast" then
                    if self == workspace and typeof(a[1]) == "Vector3" and typeof(a[2]) == "Vector3" and nearShooter(a[1]) then
                        a[2] = (silentPos - a[1]).Unit * math.max(a[2].Magnitude, 1)
                        if setnamecallmethod then setnamecallmethod(m) end
                        return oldNC(self, table.unpack(a, 1, a.n))
                    end
                elseif m == "ViewportPointToRay" or m == "ScreenPointToRay" then
                    local cam = workspace.CurrentCamera
                    if self == cam then
                        return Ray.new(cam.CFrame.Position, (silentPos - cam.CFrame.Position).Unit)
                    end
                else
                    if self == workspace and typeof(a[1]) == "Ray" and nearShooter(a[1].Origin) then
                        local r = a[1]
                        a[1] = Ray.new(r.Origin, (silentPos - r.Origin).Unit * math.max(r.Direction.Magnitude, 1))
                        if setnamecallmethod then setnamecallmethod(m) end
                        return oldNC(self, table.unpack(a, 1, a.n))
                    end
                end
                if setnamecallmethod then setnamecallmethod(m) end
            end
            return oldNC(self, ...)
        end))

        local oldIdx
        oldIdx = hookmetamethod(game, "__index", wrap(function(self, key)
            if (key == "Hit" or key == "Target" or key == "UnitRay") and self == mouse and alive and silentTarget
                and not checkcaller() and silentOn() then
                if key == "Hit" then return CFrame.new(silentPos) end
                if key == "UnitRay" then
                    local cam = workspace.CurrentCamera
                    return Ray.new(cam.CFrame.Position, (silentPos - cam.CFrame.Position).Unit)
                end
                return silentTarget
            end
            return oldIdx(self, key)
        end))

        hooked = true
    end)
end)
if not hooked then notify("нет hookmetamethod: аим через камеру") end

-- ============ движение и прочее ============
connect(RunService.Heartbeat, function()
    safe("движение", function()
        local char = lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        if upBtn then upBtn.Visible = cfg.fly end
        if dnBtn then dnBtn.Visible = cfg.fly end
        if aimBtn then aimBtn.Visible = cfg.aim and cfg.aimTrigger == "Кнопка" end

        if cfg.fullbright then fullbrightStep(true) end
        hitboxStep()

        if cfg.gravOn then
            workspace.Gravity = cfg.grav
            gravApplied = true
        elseif gravApplied then
            workspace.Gravity = origGrav
            gravApplied = false
        end

        if not hum or not hrp then return end
        if cfg.speedOn then
            stat(hum)
            hum.WalkSpeed = cfg.speed
        end
        if cfg.jumpOn then
            stat(hum)
            hum.UseJumpPower = true
            hum.JumpPower = cfg.jump
        end
        if cfg.bhop and hum.MoveDirection.Magnitude > 0 and hum.FloorMaterial ~= Enum.Material.Air then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end

        if cfg.fly then
            local cam = workspace.CurrentCamera
            if not flyBV or flyBV.Parent ~= hrp then
                stopFly()
                flyBV = new("BodyVelocity", { MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero }, hrp)
                flyBG = new("BodyGyro", { MaxTorque = Vector3.new(9e9, 9e9, 9e9), P = 9e4, D = 1e3, CFrame = cam.CFrame }, hrp)
            end
            local dir = hum.MoveDirection
            local look, right = cam.CFrame.LookVector, cam.CFrame.RightVector
            local flatL = Vector3.new(look.X, 0, look.Z)
            local flatR = Vector3.new(right.X, 0, right.Z)
            flatL = flatL.Magnitude > 0.01 and flatL.Unit or Vector3.zero
            flatR = flatR.Magnitude > 0.01 and flatR.Unit or Vector3.zero
            local vel = Vector3.zero
            if dir.Magnitude > 0 then
                vel = (look * dir:Dot(flatL) + flatR * dir:Dot(flatR)) * cfg.flySpeed
            end
            if flyUp or UIS:IsKeyDown(Enum.KeyCode.Space) then vel += Vector3.new(0, cfg.flySpeed, 0) end
            if flyDown or UIS:IsKeyDown(Enum.KeyCode.LeftControl) then vel -= Vector3.new(0, cfg.flySpeed, 0) end
            flyBV.Velocity = vel
            flyBG.CFrame = cam.CFrame
        end
    end)
end)

connect(RunService.Stepped, function()
    if cfg.noclip and lp.Character then
        for _, part in ipairs(lp.Character:GetDescendants()) do
            if part:IsA("BasePart") then part.CanCollide = false end
        end
    end
end)

connect(UIS.JumpRequest, function()
    if cfg.infjump then
        local char = lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        if hum then hum:ChangeState(Enum.HumanoidStateType.Jumping) end
    end
end)

connect(lp.Idled, function()
    if cfg.antiAfk then
        pcall(function()
            local vu = game:GetService("VirtualUser")
            vu:CaptureController()
            vu:ClickButton2(Vector2.new())
        end)
    end
end)

-- ============ анимации интерфейса ============
do
    local fpsAcc, fpsN = 0, 0

    local function extras(rdt, dt, t)
        if fabRing then
            local rt = (t % 1.8) / 1.8
            fabRing.Size = UDim2.fromOffset(round(48 + 28 * rt), round(48 + 28 * rt))
            fabStroke.Transparency = 0.2 + 0.8 * rt
            fabLogo.Rotation = -14 + 10 * math.sin(t * 1.5)
        end

        fpsAcc += rdt
        fpsN += 1
        if fpsAcc >= 0.5 then
            if fpsLabel then fpsLabel.Text = math.floor(fpsN / fpsAcc + 0.5) .. " fps" end
            if tgtLabel then tgtLabel.Text = "цели: " .. dbg.targets end
            fpsAcc, fpsN = 0, 0
        end

        if not shell.Visible then return end

        if logo then logo.Rotation = -14 + 8 * math.sin(t * 1.6) end
        if statusDot then statusDot.BackgroundTransparency = 0.5 - 0.5 * math.sin(t * 4) end
        if hshineG then hshineG.Offset = Vector2.new(((t * 0.45) % 2) - 1, 0) end
        if titleGrad then titleGrad.Offset = Vector2.new(((t * 0.5) % 2.4) - 1.2, 0) end

        local ox, oy = 0.5 + 0.38 * math.sin(t * 0.35), 0.5 + 0.32 * math.cos(t * 0.27)
        if orbA then orbA.Position = UDim2.fromScale(ox, oy) end
        if orbB then orbB.Position = UDim2.fromScale(1 - ox, 1 - oy) end

        if iconLayer then
            iconLayer.Visible = cfg.icons
            if cfg.icons then
                for _, ic in ipairs(icons) do
                    ic.y -= ic.vy * dt
                    if ic.y < -50 then respawnIcon(ic, false) end
                    ic.rot += ic.spin * dt
                    ic.f.Position = UDim2.fromOffset(ic.x + math.sin(t * ic.fr + ic.ph) * ic.amp, ic.y)
                    ic.f.Rotation = ic.rot
                end
            end
        end
    end

    connect(RunService.RenderStepped, function(rdt)
        local dt = math.min(rdt, 1 / 30)
        local t = os.clock()

        -- пружина открытия/закрытия (ядро: только shell, main, shadow, uiScale)
        local a = 230 * (openGoal - openT) - 25 * openV
        openV += a * dt
        openT += openV * dt
        if openGoal == 0 and openT < 0.002 and math.abs(openV) < 0.1 then openT, openV = 0, 0 end
        if openGoal == 1 and math.abs(1 - openT) < 0.002 and math.abs(openV) < 0.05 then openT, openV = 1, 0 end
        shell.Visible = openT > 0.01 or openGoal == 1
        local o = math.clamp(openT, 0, 1)
        main.GroupTransparency = 1 - o
        shadow.BackgroundTransparency = 1 - 0.55 * o
        uiScale.Scale = baseScale * (cfg.uiScale / 100) * (0.84 + 0.16 * openT)

        for _, s in ipairs(spinners) do
            if s[1].Parent then s[1].Rotation = (s[1].Rotation + s[2] * rdt) % 360 end
        end

        safe("интерфейс", extras, rdt, dt, t)
    end)
end

-- ============ загрузочный экран (внутри чит-меню) ============
task.spawn(function()
    local overlay = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BG, BorderSizePixel = 0, ZIndex = 40 }, main)
    local lg = buildLogo(overlay, 44, accent, 0, 41, true)
    lg.AnchorPoint = Vector2.new(0.5, 0.5)
    lg.Position = UDim2.fromScale(0.5, 0.36)
    local spin = true
    task.spawn(function()
        while spin and alive do
            lg.Rotation = (lg.Rotation + 5) % 360
            RunService.RenderStepped:Wait()
        end
    end)
    new("TextLabel", {
        Size = UDim2.fromOffset(300, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56),
        BackgroundTransparency = 1, Text = "Загрузка Leo Hub", TextColor3 = TEXT, Font = Enum.Font.GothamBold,
        TextSize = 16, ZIndex = 41,
    }, overlay)
    local stepL = new("TextLabel", {
        Size = UDim2.fromOffset(300, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.64),
        BackgroundTransparency = 1, Text = "", TextColor3 = MUTED, Font = Enum.Font.GothamMedium,
        TextSize = 11, ZIndex = 41,
    }, overlay)
    local barBack = new("Frame", {
        Size = UDim2.fromOffset(240, 6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.74),
        BackgroundColor3 = OFF, BorderSizePixel = 0, ZIndex = 41,
    }, overlay)
    corner(barBack, 3)
    local barFill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, ZIndex = 42 }, barBack)
    corner(barFill, 3)
    bind(barFill, "BackgroundColor3")

    local steps = {
        "Проверка окружения...",
        "Поиск игроков и ботов...",
        hooked and "Хуки тихого аима: ок" or "Хуки недоступны: аим через камеру",
        mousemoverel and "Ввод мыши: ок" or "Ввод мыши: нет (телефон)",
        "Готово!",
    }
    for i, s in ipairs(steps) do
        if not alive then return end
        stepL.Text = s
        tw(barFill, 0.3, { Size = UDim2.fromScale(i / #steps, 1) })
        task.wait(0.28)
    end
    task.wait(0.15)
    spin = false
    tw(overlay, 0.45, { BackgroundTransparency = 1 })
    for _, d in ipairs(overlay:GetDescendants()) do
        if d:IsA("TextLabel") then tw(d, 0.4, { TextTransparency = 1 }) end
        if d:IsA("Frame") then tw(d, 0.4, { BackgroundTransparency = 1 }) end
    end
    task.wait(0.5)
    overlay:Destroy()
    notify("Leo Hub v6.1 загружен")
end)

-- ============ выгрузка ============
env.LeoHubUnload = function()
    alive = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() RunService:UnbindFromRenderStep("LeoHubMain") end)
    for key in pairs(espObjs) do destroyEsp(key) end
    cfg.hitbox = false
    hitboxStep()
    fullbrightStep(false)
    if restoreRecoil then restoreRecoil() end
    stopFly()
    resetChar()
    if gravApplied then workspace.Gravity = origGrav end
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = 70 end
    gui:Destroy()
    env.LeoHubUnload = nil
end

-- боты: ищу Humanoid без игрока (DescendantAdded + стартовый скан). ботов без Humanoid (своё хп) скрипт не увидит
-- тихий аим привязан к «Активации»: ПКМ/ЛКМ/Кнопка — работает только пока держишь; «Всегда» = как раньше
-- без отдачи правит конфиг-таблицы через getgc, работает только где отдача лежит числом в поле

end, function(e) return tostring(e) .. "\n" .. tostring(debug.traceback()) end)

-- ===================== итог загрузки =====================
local function copyErr(msg)
    pcall(function() if setclipboard then setclipboard(msg) end end)
end
if not okRun then
    local full = tostring(errRun)
    warn("[LeoHub] FATAL: " .. full)
    setStatus("ОШИБКА: " .. string.sub(full:match("^[^\n]*") or full, 1, 200) .. "\n(полный текст скопирован в буфер)", C_RED)
    copyErr(full)
elseif #bootErrors > 0 then
    setStatus("запущено, но есть ошибки (" .. #bootErrors .. "): " .. string.sub(bootErrors[1], 1, 150), C_YEL)
    copyErr(table.concat(bootErrors, "\n"))
else
    setStatus("готово — жми кнопку ниже", C_GREEN)
end
