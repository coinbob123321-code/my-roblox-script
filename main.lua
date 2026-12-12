-- language: Luau, executor: delta/arceus/fluxus/krnl/codex, mobile + pc, Leo Hub v8 COSMOS 3D (RU)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local Stats = game:GetService("Stats")

local lp = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.LeoHubUnload then pcall(env.LeoHubUnload) end

local function rname(n)
    local s = ""
    for _ = 1, n do s ..= string.char(math.random(97, 122)) end
    return s
end
local RS_NAME = rname(10)

local alive = true
local conns = {}
local dbg = { targets = 0, lastErr = nil }
local isTouch = UIS.TouchEnabled and not UIS.MouseEnabled
local W, H = 560, 348

local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(conns, c)
    return c
end
local function round(x) return math.floor(x + 0.5) end
local CSK, NSK = ColorSequenceKeypoint.new, NumberSequenceKeypoint.new
local C = Color3.fromRGB

local cfg = {
    -- прицел (цели всегда: игроки + боты + всё живое)
    aim = false, aimMethod = "Камера+Тихий", aimPart = "Голова", aimTrigger = "Всегда", aimPriority = "К прицелу",
    fov = 160, smooth = 4, predict = 0, autoPredict = true, hitChance = 100, aimDist = 2000, humanize = 0,
    aimTeam = true, aimWall = false, sticky = true, skipFF = true, showFov = true, showLock = true,
    headRand = false, remoteSpoof = true,
    -- визуал
    esp = false, boxStyle = "Уголки", box = true, chams = true, names = true, health = true,
    hpText = false, dist = true, tool = false, headDot = false, tracers = false, tracerFrom = "Снизу",
    espTeam = true, espDist = 3000, lineW = 1, corner = 25, radar = false, radarRange = 250, fullbright = false,
    -- игрок
    speedOn = false, speed = 60, speedMode = "CFrame", jumpOn = false, jump = 80, infjump = false, bhop = false,
    noclip = false, fly = false, flySpeed = 120, fovOn = false, fovVal = 90, gravOn = false, grav = 60,
    -- бой
    noRecoil = false, hitbox = false, hitSize = 8,
    -- система
    antiAfk = true, antiKick = true, theme = "Туманность", uiScale = 100, space = true, fx = true,
}

local OPT = {
    method = { "Камера+Тихий", "Камера", "Мышь", "Тихий" },
    part = { "Голова", "Торс", "Авто" },
    trig = { "Всегда", "ПКМ", "ЛКМ", "Кнопка" },
    prio = { "К прицелу", "Ближайший", "Мало HP" },
    box = { "Уголки", "Рамка" },
    tracer = { "Снизу", "Центр" },
    speed = { "CFrame", "WalkSpeed" },
}

local THEMES = {
    ["Туманность"] = C(150, 100, 255),
    ["Квазар"] = C(255, 90, 160),
    ["Нова"] = C(0, 200, 255),
    ["Солнце"] = C(255, 170, 40),
    ["Пульсар"] = C(60, 230, 140),
    ["Марс"] = C(255, 80, 64),
}
local themeNames = { "Туманность", "Квазар", "Нова", "Солнце", "Пульсар", "Марс" }
local accent = THEMES[cfg.theme]

local BG = C(9, 9, 24)
local PANEL = C(18, 18, 44)
local PANEL2 = C(40, 42, 84)
local TEXT = C(240, 243, 255)
local DIM = C(184, 190, 224)
local MUTED = C(128, 134, 178)
local OFF = C(54, 58, 100)
local WHITE = Color3.new(1, 1, 1)

local C_ENEMY = C(255, 85, 85)
local C_TEAM = C(80, 255, 140)
local C_BOT = C(80, 210, 255)
local C_LOCK = C(255, 235, 80)
local C_MARK = C(255, 60, 70)

local accentBound, refreshers, gradBound, spinners, sheens = {}, {}, {}, {}, {}

local function mkGrad(c)
    return ColorSequence.new({ CSK(0, c), CSK(0.5, c:Lerp(WHITE, 0.7)), CSK(1, c) })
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
local AO = Vector2.zero -- смещение слоя ESP (компенсация GuiInset на любом экзекьюторе)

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
    a, b = a - AO, b - AO
    local d = b - a
    f.Size = UDim2.fromOffset(math.max(d.Magnitude, 1), th or 1)
    f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
    f.Rotation = math.deg(math.atan2(d.Y, d.X))
end
local function setRect(f, x, y, w, h)
    f.Position = UDim2.fromOffset(x - AO.X, y - AO.Y)
    f.Size = UDim2.fromOffset(math.max(1, w), math.max(1, h))
end
local function vpos(x, y) return UDim2.fromOffset(x - AO.X, y - AO.Y) end
local function setText(l, s) if l.Text ~= s then l.Text = s end end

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

local function getParent()
    local ok, ui = pcall(function() return gethui and gethui() end)
    if ok and ui then return ui end
    local ok2 = pcall(function() return game:GetService("CoreGui"):GetChildren() end)
    if ok2 then return game:GetService("CoreGui") end
    return lp:WaitForChild("PlayerGui")
end

local root = getParent()
local gui = new("ScreenGui", {
    Name = rname(12), ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
pcall(function()
    if protectgui then protectgui(gui) elseif syn and syn.protect_gui then syn.protect_gui(gui) end
end)
gui.Parent = root
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)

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

-- ============ слой ESP + маркеры (всё в одном слое, с компенсацией смещения) ============
local espLayer = new("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.new(), BackgroundTransparency = 1 }, gui)

local fovCircle = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
}, espLayer)
corner(fovCircle, 999)
local fovStroke = new("UIStroke", { Thickness = 1, Color = WHITE, Transparency = 0.5 }, fovCircle)
bindGrad(new("UIGradient", {}, fovStroke), 90)

local function ring(size, thick, trans)
    local f = new("Frame", {
        Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
    }, espLayer)
    corner(f, size / 2)
    local s = new("UIStroke", {
        Thickness = thick, Color = C_MARK, Transparency = trans,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, f)
    return f, s
end
local lockRing = ring(18, 1, 0.1)
local lockRing2, lockRing2Stroke = ring(30, 1, 0.5)
local lockDot = new("Frame", {
    Size = UDim2.fromOffset(2, 2), AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundColor3 = C_MARK, BorderSizePixel = 0, Visible = false,
}, espLayer)
corner(lockDot, 1)
local lockLine = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C_MARK,
    BackgroundTransparency = 0.8, BorderSizePixel = 0, Visible = false,
}, espLayer)

-- ============ ЭПИЧНЫЙ КОСМИЧЕСКИЙ ЭФФЕКТ НА ВЕСЬ ЭКРАН (варп-прыжок + ударные волны + туманность) ============
local openT, openV, openGoal = 0, 0, 1
local baseScale = 1

local fx = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, Visible = false,
}, gui)
local fxNeb = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0,
}, fx)
local fxNebG = new("UIGradient", { Rotation = 35 }, fxNeb)
local function nebColors()
    fxNebG.Color = ColorSequence.new({ CSK(0, accent), CSK(0.5, C(90, 40, 200)), CSK(1, C(20, 90, 255)) })
end
nebColors()
table.insert(refreshers, nebColors)
local fxFlash = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 1, BorderSizePixel = 0,
}, fx)

local vig = {}
local function vigEdge(size, pos, anchor, rot)
    local f = new("Frame", {
        Size = size, Position = pos, AnchorPoint = anchor, BackgroundColor3 = C(6, 2, 22),
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, fx)
    new("UIGradient", { Transparency = NumberSequence.new({ NSK(0, 0), NSK(1, 1) }), Rotation = rot }, f)
    vig[#vig + 1] = f
end
vigEdge(UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 0), Vector2.new(0, 0), 90)
vigEdge(UDim2.fromScale(1, 0.3), UDim2.fromScale(0, 1), Vector2.new(0, 1), 270)
vigEdge(UDim2.fromScale(0.25, 1), UDim2.fromScale(0, 0), Vector2.new(0, 0), 0)
vigEdge(UDim2.fromScale(0.25, 1), UDim2.fromScale(1, 0), Vector2.new(1, 0), 180)

local STREAK_COLS = { WHITE, C(180, 210, 255), C(255, 225, 180), WHITE }
local streaks = {}
for i = 1, (isTouch and 40 or 64) do
    local f = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = STREAK_COLS[i % 4 + 1],
        BorderSizePixel = 0, Visible = false,
    }, fx)
    new("UIGradient", { Transparency = NumberSequence.new({ NSK(0, 1), NSK(1, 0) }) }, f)
    streaks[i] = {
        f = f, a = math.random() * 6.2832, d = math.random() * 0.6, life = 0.7 + math.random() * 0.5,
        k = 0.6 + math.random() * 0.9, th = math.random(1, 3), acc = i % 5 == 0,
    }
end

local fxRings = {}
for i = 1, 3 do
    local f = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
    }, fx)
    corner(f, 9999)
    local st = new("UIStroke", { Thickness = 4, Color = accent }, f)
    fxRings[i] = { f = f, st = st, d = 0.08 + 0.2 * (i - 1) }
end

local fxTitle = new("TextLabel", {
    Size = UDim2.fromOffset(560, 60), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46),
    BackgroundTransparency = 1, Text = "L E O   H U B", TextColor3 = WHITE, Font = Enum.Font.GothamBlack,
    TextSize = 44, TextTransparency = 1, TextStrokeTransparency = 1, Visible = false,
}, fx)
local fxTitleScale = new("UIScale", {}, fxTitle)
local fxSub = new("TextLabel", {
    Size = UDim2.fromOffset(560, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46),
    BackgroundTransparency = 1, Text = "C O S M O S   ·   V 8   ·   3 D", Font = Enum.Font.GothamBold,
    TextSize = 16, TextTransparency = 1, Visible = false,
}, fx)
bind(fxSub, "TextColor3")
local fxSubScale = new("UIScale", {}, fxSub)

local fxT, fxMode, vigV = nil, "open", 0
local function hideFx()
    for _, s in ipairs(streaks) do s.f.Visible = false end
    for _, r in ipairs(fxRings) do r.f.Visible = false end
    fxTitle.Visible, fxSub.Visible = false, false
    fxFlash.BackgroundTransparency, fxNeb.BackgroundTransparency = 1, 1
end
local function playFx(open)
    if not cfg.fx then return end
    fxT, fxMode = 0, open and "open" or "close"
    fx.Visible = true
end
local function fxStep(dt)
    local goal = (cfg.fx and openGoal == 1) and 1 or 0
    vigV += (goal - vigV) * math.min(1, dt * 4)
    local vt = 1 - 0.85 * vigV
    for _, v in ipairs(vig) do v.BackgroundTransparency = vt end
    fx.Visible = (fxT ~= nil) or vigV > 0.01
    if fxT == nil then return end

    fxT += dt
    local open = fxMode == "open"
    local T = open and 1.8 or 0.75
    local p = fxT / T
    if p >= 1 then
        fxT = nil
        hideFx()
        return
    end
    local vs = fx.AbsoluteSize
    local cx, cy = vs.X / 2, vs.Y / 2
    local maxR = math.sqrt(vs.X * vs.X + vs.Y * vs.Y) / 2

    for i, s in ipairs(streaks) do
        if not open and i > 28 then
            s.f.Visible = false
            continue
        end
        local life = open and s.life or 0.55
        local tt = fxT - (open and s.d or s.d * 0.3)
        if tt <= 0 or tt >= life then
            s.f.Visible = false
        else
            local q = tt / life
            local qq = open and q or (1 - q)
            local r = 8 + (qq ^ 2.2) * maxR * 1.2
            local len = 10 + (qq ^ 2) * 320 * s.k
            local vis = math.sin(math.pi * q) ^ 0.7
            s.f.Visible = true
            s.f.Position = UDim2.fromOffset(cx + math.cos(s.a) * r, cy + math.sin(s.a) * r)
            s.f.Rotation = math.deg(s.a)
            s.f.Size = UDim2.fromOffset(len, s.th)
            s.f.BackgroundTransparency = 1 - vis * 0.95
            if s.acc then s.f.BackgroundColor3 = accent end
        end
    end

    for _, rg in ipairs(fxRings) do
        local tt = open and ((fxT - rg.d) / 0.95) or ((fxT - rg.d * 0.4) / 0.5)
        if tt <= 0 or tt >= 1 then
            rg.f.Visible = false
        else
            local qq = open and tt or (1 - tt)
            local d = 30 + (qq ^ 0.6) * maxR * 2.4
            rg.f.Visible = true
            rg.f.Size = UDim2.fromOffset(d, d)
            rg.st.Thickness = 1 + 6 * (1 - tt)
            rg.st.Transparency = 0.05 + 0.95 * tt
            rg.st.Color = accent
        end
    end

    local fl = open and math.max(0, 1 - p * 5) or math.max(0, 1 - p * 3) * 0.5
    fxFlash.BackgroundColor3 = accent:Lerp(WHITE, 0.6)
    fxFlash.BackgroundTransparency = 1 - 0.6 * fl
    fxNeb.BackgroundTransparency = 1 - 0.4 * (math.sin(math.pi * p) ^ 1.5)

    local ta = open and math.sin(math.pi * math.clamp((p - 0.12) / 0.78, 0, 1)) or 0
    local sc = math.clamp(vs.X / 900, 0.55, 1.2)
    fxTitle.Visible, fxSub.Visible = ta > 0.01, ta > 0.01
    fxTitle.TextTransparency = 1 - ta
    fxTitle.TextStrokeColor3 = accent
    fxTitle.TextStrokeTransparency = 1 - 0.6 * ta
    fxSub.TextTransparency = 1 - ta
    fxSub.Position = UDim2.new(0.5, 0, 0.46, 46 * sc)
    local pop = 1.35 - 0.35 * math.min(1, p * 2.2)
    fxTitleScale.Scale = sc * pop
    fxSubScale.Scale = sc
end

-- ============ уведомления ============
local notifHolder = new("Frame", {
    Size = UDim2.fromOffset(240, 300), Position = UDim2.new(1, -252, 0, 14), BackgroundTransparency = 1,
}, gui)
new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, notifHolder)

local function notify(text)
    local outer = new("Frame", { Size = UDim2.new(1, 0, 0, 34), BackgroundTransparency = 1 }, notifHolder)
    local f = new("Frame", {
        Size = UDim2.fromScale(1, 1), Position = UDim2.new(1, 50, 0, 0),
        BackgroundColor3 = BG, BackgroundTransparency = 0.05, BorderSizePixel = 0,
    }, outer)
    corner(f, 10)
    new("UIGradient", { Color = ColorSequence.new(WHITE, C(140, 140, 170)), Rotation = 90 }, f)
    local st = new("UIStroke", { Thickness = 1, Transparency = 0.45 }, f)
    bind(st, "Color")
    local dot = new("Frame", {
        Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0, 0.5),
        Position = UDim2.new(0, 12, 0.5, 0), BorderSizePixel = 0,
    }, f)
    corner(dot, 3)
    bind(dot, "BackgroundColor3")
    new("TextLabel", {
        Size = UDim2.new(1, -34, 1, 0), Position = UDim2.fromOffset(28, 0),
        BackgroundTransparency = 1, Text = text, TextColor3 = TEXT, Font = Enum.Font.GothamMedium,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, f)
    local prog = new("Frame", { Size = UDim2.new(1, -20, 0, 1), Position = UDim2.new(0, 10, 1, -3), BorderSizePixel = 0 }, f)
    bind(prog, "BackgroundColor3")
    tw(f, 0.4, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
    tw(prog, 2.1, { Size = UDim2.new(0, 0, 0, 1) }, Enum.EasingStyle.Linear)
    task.delay(2.1, function()
        if f.Parent then
            tw(f, 0.25, { Position = UDim2.new(1, 50, 0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
            task.wait(0.3)
            outer:Destroy()
        end
    end)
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
local shell = new("Frame", {
    Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Visible = false,
}, gui)
local uiScale = new("UIScale", {}, shell)

-- многослойная мягкая тень (глубина)
local shadows = {}
for i = 1, 3 do
    local s = new("Frame", {
        Size = UDim2.new(1, 14 * i, 1, 14 * i), Position = UDim2.fromOffset(-7 * i, -4 * i + 6),
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 1, BorderSizePixel = 0,
    }, shell)
    corner(s, 16 + 7 * i)
    shadows[i] = s
end
local main = new("CanvasGroup", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = BG, BorderSizePixel = 0,
    GroupTransparency = 1, Active = true,
}, shell)
corner(main, 16)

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

-- ============ космический фон ============
local bg = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0, ClipsDescendants = true,
}, main)
local bgGrad = new("UIGradient", {
    Color = ColorSequence.new({ CSK(0, C(16, 10, 44)), CSK(0.55, C(7, 9, 28)), CSK(1, C(24, 8, 46)) }),
    Rotation = 60,
}, bg)

local function glowOrb(size, color, tr, bound)
    local c = new("Frame", {
        Size = UDim2.fromOffset(size, size), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1,
    }, bg)
    for i = 1, 3 do
        local s = size * (1 - (i - 1) * 0.3)
        local f = new("Frame", {
            Size = UDim2.fromOffset(s, s), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
            BackgroundColor3 = color, BackgroundTransparency = tr, BorderSizePixel = 0,
        }, c)
        corner(f, s)
        if bound then bind(f, "BackgroundColor3") end
    end
    return c
end
local orbA = glowOrb(260, accent, 0.93, true)
local orbB = glowOrb(200, C(110, 60, 255), 0.93, false)
local orbC = glowOrb(170, C(30, 120, 255), 0.94, false)

-- НАСТОЯЩИЙ 3D: ViewportFrame с вращающейся планетой, кольцом из астероидов и лунами
local scene = new("ViewportFrame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ImageTransparency = 0.22,
    Ambient = C(95, 85, 150), LightColor = C(255, 244, 232), LightDirection = Vector3.new(-1, -0.35, -0.7),
}, bg)
local scam = new("Camera", { FieldOfView = 38 }, scene)
scene.CurrentCamera = scam

local function mkPart(shape, size, color, mat, trans)
    local p = Instance.new("Part")
    p.Anchored, p.CanCollide, p.CastShadow = true, false, false
    p.Shape = shape or Enum.PartType.Block
    p.Size = size
    p.Color = color
    p.Material = mat or Enum.Material.SmoothPlastic
    p.Transparency = trans or 0
    p.Parent = scene
    return p
end
local PC = Vector3.new(12, -1.5, 0)
local planetP = mkPart(Enum.PartType.Ball, Vector3.new(11, 11, 11), accent, Enum.Material.Slate)
local atmoP = mkPart(Enum.PartType.Ball, Vector3.new(12.6, 12.6, 12.6), accent, Enum.Material.Neon, 0.86)
local cloudP = mkPart(Enum.PartType.Ball, Vector3.new(11.6, 11.6, 11.6), WHITE, Enum.Material.Glass, 0.88)
local function planetColors()
    planetP.Color = accent:Lerp(C(20, 16, 60), 0.4)
    atmoP.Color = accent
end
planetColors()
table.insert(refreshers, planetColors)

local ringParts = {}
for i = 1, (isTouch and 44 or 80) do
    local ang = (i / (isTouch and 44 or 80)) * 6.2832 + math.random() * 0.1
    local rad = 8.6 + math.random() * 4.2
    local s = 0.16 + math.random() * 0.36
    local col = C(235, 215, 170):Lerp(C(150, 130, 200), math.random())
    local p = mkPart(Enum.PartType.Block, Vector3.new(s, s * (0.5 + math.random()), s), col,
        math.random() < 0.5 and Enum.Material.Slate or Enum.Material.SmoothPlastic)
    ringParts[i] = { p = p, base = Vector3.new(math.cos(ang) * rad, (math.random() - 0.5) * 0.3, math.sin(ang) * rad), spin = math.random() * 3 }
end
local moons = {
    { p = mkPart(Enum.PartType.Ball, Vector3.new(1.8, 1.8, 1.8), C(200, 205, 225), Enum.Material.Slate), R = 15, sp = 0.35, ph = 0 },
    { p = mkPart(Enum.PartType.Ball, Vector3.new(1.1, 1.1, 1.1), C(255, 170, 130), Enum.Material.Slate), R = 18.5, sp = 0.22, ph = 2.1 },
}

local spaceLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, bg)

-- звёзды (3 слоя параллакса)
local stars = {}
local STAR_COLS = { WHITE, C(190, 215, 255), C(255, 236, 190) }
for i = 1, (isTouch and 36 or 56) do
    local layer = i % 3 + 1
    local s = layer == 3 and 2 or 1
    local f = new("Frame", {
        Size = UDim2.fromOffset(s, s), BackgroundColor3 = STAR_COLS[math.random(#STAR_COLS)],
        BorderSizePixel = 0, BackgroundTransparency = 0.3,
    }, spaceLayer)
    if s > 1 then corner(f, 1) end
    stars[i] = { f = f, x = math.random() * W, y = math.random() * H, v = 2 + layer * 5, ph = math.random() * 6.28, sp = 1 + math.random() * 2.5 }
end

-- кометы
local comets = {}
for i = 1, 2 do
    local f = new("Frame", {
        Size = UDim2.fromOffset(90, 2), AnchorPoint = Vector2.new(0, 0.5), BackgroundColor3 = WHITE,
        BorderSizePixel = 0, Visible = false,
    }, spaceLayer)
    new("UIGradient", { Transparency = NumberSequence.new({ NSK(0, 0), NSK(1, 1) }) }, f)
    local head = new("Frame", {
        Size = UDim2.fromOffset(4, 4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = WHITE, BorderSizePixel = 0,
    }, f)
    corner(head, 2)
    comets[i] = { f = f, wait = 1 + math.random() * 5, on = false, x = 0, y = 0, a = 25 }
end

-- стеклянный блик сверху окна
local glass = new("Frame", {
    Size = UDim2.fromScale(1, 0.45), BackgroundColor3 = WHITE, BackgroundTransparency = 0, BorderSizePixel = 0,
}, bg)
new("UIGradient", { Transparency = NumberSequence.new({ NSK(0, 0.93), NSK(1, 1) }), Rotation = 90 }, glass)

-- логотип: планета с кольцом
local function buildLogo(parent, s, color, z, bound)
    local g = new("Frame", { Size = UDim2.fromOffset(s, s), BackgroundTransparency = 1, ZIndex = z or 1 }, parent)
    local body = new("Frame", {
        Size = UDim2.fromOffset(s * 0.56, s * 0.56), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = color, BorderSizePixel = 0, ZIndex = z or 1,
    }, g)
    corner(body, s)
    new("UIGradient", { Color = ColorSequence.new(WHITE, C(120, 120, 150)), Rotation = 55 }, body)
    local rg = new("Frame", {
        Size = UDim2.fromOffset(s, s * 0.34), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Rotation = -28, ZIndex = (z or 1) + 1,
    }, g)
    corner(rg, s)
    local st = new("UIStroke", { Thickness = math.max(1, s / 16), Color = color }, rg)
    if bound then
        bind(body, "BackgroundColor3")
        bind(st, "Color")
    end
    return g
end

-- шапка
local header = new("Frame", { Size = UDim2.new(1, 0, 0, 46), BackgroundTransparency = 1 }, main)
local logo = buildLogo(header, 26, accent, 2, true)
logo.Position = UDim2.fromOffset(14, 10)
local title = new("TextLabel", {
    Size = UDim2.fromOffset(120, 28), Position = UDim2.fromOffset(48, 5), BackgroundTransparency = 1,
    Text = "LEO HUB", TextColor3 = WHITE, Font = Enum.Font.GothamBlack, TextSize = 18,
    TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
}, header)
local titleGrad = new("UIGradient", {}, title)
local function titleColors()
    titleGrad.Color = ColorSequence.new({
        CSK(0, WHITE), CSK(0.4, WHITE), CSK(0.5, accent), CSK(0.6, WHITE), CSK(1, WHITE),
    })
end
titleColors()
table.insert(refreshers, titleColors)
local statusDot = new("Frame", {
    Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(49, 31), BackgroundColor3 = C(2, 200, 90),
    BorderSizePixel = 0,
}, header)
corner(statusDot, 3)
new("TextLabel", {
    Size = UDim2.fromOffset(150, 12), Position = UDim2.fromOffset(60, 28), BackgroundTransparency = 1,
    Text = "cosmos v8 · 3D · на русском", TextColor3 = MUTED, Font = Enum.Font.GothamMedium, TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left,
}, header)
local tgtLabel = new("TextLabel", {
    Size = UDim2.fromOffset(80, 46), Position = UDim2.new(1, -214, 0, 0), BackgroundTransparency = 1,
    Text = "цели: 0", TextColor3 = DIM, Font = Enum.Font.GothamMedium, TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Right,
}, header)
local fpsLabel = new("TextLabel", {
    Size = UDim2.fromOffset(70, 46), Position = UDim2.new(1, -128, 0, 0), BackgroundTransparency = 1,
    Text = "-- fps", TextColor3 = DIM, Font = Enum.Font.GothamMedium, TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Right,
}, header)
local minBtn = new("TextButton", {
    Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -42, 0, 8),
    BackgroundColor3 = PANEL2, BackgroundTransparency = 0.1, Text = "-", TextColor3 = TEXT,
    Font = Enum.Font.GothamBold, TextSize = 16, AutoButtonColor = false, BorderSizePixel = 0,
}, header)
corner(minBtn, 15)
new("UIGradient", { Color = ColorSequence.new(WHITE, C(130, 130, 160)), Rotation = 90 }, minBtn)
new("UIStroke", { Thickness = 1, Color = WHITE, Transparency = 0.8 }, minBtn)
connect(minBtn.MouseEnter, function() tw(minBtn, 0.12, { BackgroundColor3 = C(226, 60, 55) }) end)
connect(minBtn.MouseLeave, function() tw(minBtn, 0.12, { BackgroundColor3 = PANEL2 }) end)
connect(minBtn.Activated, function() openGoal = 0 end)
makeDrag(header, shell)

new("Frame", {
    Size = UDim2.new(1, -20, 0, 1), Position = UDim2.fromOffset(10, 46), BackgroundColor3 = WHITE,
    BackgroundTransparency = 0.92, BorderSizePixel = 0,
}, main)
local hshine = new("Frame", {
    Size = UDim2.new(1, -20, 0, 1), Position = UDim2.fromOffset(10, 46), BorderSizePixel = 0,
}, main)
bind(hshine, "BackgroundColor3")
local hshineG = new("UIGradient", {
    Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.42, 1), NSK(0.5, 0), NSK(0.58, 1), NSK(1, 1) }),
}, hshine)

-- плавающая кнопка-планета
local fab = new("TextButton", {
    Size = UDim2.fromOffset(50, 50), Position = UDim2.new(0, 16, 0.5, -25), Text = "",
    AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = C(14, 12, 36),
}, gui)
corner(fab, 25)
new("UIGradient", { Color = ColorSequence.new(WHITE, C(110, 110, 150)), Rotation = 90 }, fab)
local fabStroke = new("UIStroke", { Thickness = 1.5 }, fab)
bindGrad(new("UIGradient", {}, fabStroke), 120)
local fabLogo = buildLogo(fab, 28, accent, 2, true)
fabLogo.AnchorPoint = Vector2.new(0.5, 0.5)
fabLogo.Position = UDim2.fromScale(0.5, 0.5)
local fabRing = new("Frame", {
    Size = UDim2.fromOffset(50, 50), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1,
}, fab)
corner(fabRing, 999)
local fabPulse = new("UIStroke", { Thickness = 1 }, fabRing)
bind(fabPulse, "Color")
local fabSat = new("Frame", {
    Size = UDim2.fromOffset(5, 5), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = WHITE, BorderSizePixel = 0,
}, fab)
corner(fabSat, 3)
makeDrag(fab, fab, function() openGoal = (openGoal == 1) and 0 or 1 end)

-- ============ вкладки ============
local sidebar = new("Frame", {
    Size = UDim2.fromOffset(116, H - 62), Position = UDim2.fromOffset(10, 54), BackgroundTransparency = 1,
}, main)
local pill = new("Frame", {
    Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = PANEL2, BackgroundTransparency = 0.1, BorderSizePixel = 0,
}, sidebar)
corner(pill, 10)
new("UIGradient", { Color = ColorSequence.new(WHITE, C(120, 120, 150)), Rotation = 90 }, pill)
local pillStroke = new("UIStroke", { Thickness = 1, Transparency = 0.4 }, pill)
bind(pillStroke, "Color")
local pillBar = new("Frame", {
    Size = UDim2.fromOffset(3, 20), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5),
    BorderSizePixel = 0,
}, pill)
corner(pillBar, 2)
bind(pillBar, "BackgroundColor3")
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
        solid(11, 0, 2, 4) solid(11, 20, 2, 4) solid(0, 11, 4, 2) solid(20, 11, 4, 2)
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
        solid(2, 5, 7, 2) solid(10, 3, 4, 6, 2) solid(15, 5, 7, 2)
        solid(2, 11, 12, 2) solid(15, 9, 4, 6, 2) solid(20, 11, 2, 2)
        solid(2, 17, 4, 2) solid(7, 15, 4, 6, 2) solid(12, 17, 10, 2)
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
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 2,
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

-- ============ элементы управления (объёмные: градиент, блик, «клавиша» с глубиной) ============
local orderN = 0
local function nxt() orderN += 1 return orderN end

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
        Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = PANEL, BackgroundTransparency = 0.25,
        BorderSizePixel = 0, ClipsDescendants = true, LayoutOrder = nxt(),
    }, page)
    corner(r, 10)
    new("UIGradient", { Color = ColorSequence.new(WHITE, C(135, 138, 168)), Rotation = 90 }, r)
    local st = new("UIStroke", { Thickness = 1, Color = PANEL2, Transparency = 0.4 }, r)
    new("Frame", {
        Size = UDim2.new(1, -20, 0, 1), Position = UDim2.fromOffset(10, 0), BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.8, BorderSizePixel = 0,
    }, r)
    connect(r.MouseEnter, function()
        tw(r, 0.12, { BackgroundTransparency = 0.1 })
        tw(st, 0.12, { Color = accent, Transparency = 0.25 })
    end)
    connect(r.MouseLeave, function()
        tw(r, 0.12, { BackgroundTransparency = 0.25 })
        tw(st, 0.12, { Color = PANEL2, Transparency = 0.4 })
    end)
    return r
end
local function rowLabel(r, text, w, h)
    return new("TextLabel", {
        Size = UDim2.new(1, -(w or 70), 0, h or 44), Position = UDim2.fromOffset(14, 0),
        BackgroundTransparency = 1, Text = text, TextColor3 = DIM, Font = Enum.Font.GothamMedium,
        TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, r)
end
local function hitBtn(r)
    local b = new("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 6, AutoButtonColor = false,
    }, r)
    local lastX = 0
    connect(b.InputBegan, function(i) if isPointer(i) then lastX = i.Position.X end end)
    return b, function() return lastX end
end
local function ripple(r, px, col, tr)
    local fx2 = math.clamp((px - r.AbsolutePosition.X) / math.max(r.AbsoluteSize.X, 1), 0, 1)
    local c = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(fx2, 0.5), Size = UDim2.fromOffset(0, 0),
        BackgroundColor3 = col or accent, BackgroundTransparency = tr or 0.6, BorderSizePixel = 0, ZIndex = 4,
    }, r)
    corner(c, 999)
    tw(c, 0.5, { Size = UDim2.fromOffset(520, 520), BackgroundTransparency = 1 })
    task.delay(0.55, function() c:Destroy() end)
end
local function burst(r, px)
    local fx2 = math.clamp((px - r.AbsolutePosition.X) / math.max(r.AbsoluteSize.X, 1), 0, 1)
    for i = 1, 6 do
        local s = math.random(2, 3)
        local p = new("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(fx2, 0, 0.5, 0), Size = UDim2.fromOffset(s, s),
            BackgroundColor3 = i % 2 == 0 and accent or WHITE, BorderSizePixel = 0, ZIndex = 5,
        }, r)
        corner(p, 2)
        local ang = math.random() * 6.28
        local d = 16 + math.random() * 26
        tw(p, 0.45, { Position = UDim2.new(fx2, math.cos(ang) * d, 0.5, math.sin(ang) * d * 0.6), BackgroundTransparency = 1 })
        task.delay(0.5, function() p:Destroy() end)
    end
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
    new("UIGradient", { Color = ColorSequence.new(C(150, 150, 170), WHITE), Rotation = 90 }, sw)
    local swStroke = new("UIStroke", { Thickness = 1, Color = accent, Transparency = 1 }, sw)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(18, 18), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = WHITE, BorderSizePixel = 0,
    }, sw)
    corner(knob, 9)
    new("UIGradient", { Color = ColorSequence.new(WHITE, C(180, 186, 210)), Rotation = 90 }, knob)
    new("UIStroke", { Thickness = 1, Color = Color3.new(0, 0, 0), Transparency = 0.6 }, knob)
    local function render()
        local on = cfg[key]
        tw(sw, 0.2, { BackgroundColor3 = on and accent or OFF })
        tw(swStroke, 0.2, { Color = accent, Transparency = on and 0.35 or 1 })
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
        burst(r, lx())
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
    new("UIGradient", { Color = ColorSequence.new(C(110, 110, 135), WHITE), Rotation = 90 }, bar)
    local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, bar)
    corner(fill, 2)
    bind(fill, "BackgroundColor3")
    new("UIGradient", { Color = ColorSequence.new(WHITE, C(170, 170, 190)), Rotation = 90 }, fill)
    local thumb = new("Frame", {
        Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3,
    }, bar)
    corner(thumb, 7)
    new("UIGradient", { Color = ColorSequence.new(WHITE, C(175, 180, 205)), Rotation = 90 }, thumb)
    local ts = new("UIStroke", { Thickness = 1.5 }, thumb)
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
            tw(thumb, 0.1, { Size = UDim2.fromOffset(19, 19) })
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
            tw(thumb, 0.15, { Size = UDim2.fromOffset(14, 14) })
        end
    end)
    refresh()
end

local function addCycle(page, text, key, options, cb)
    local r = rowFrame(page, 44)
    rowLabel(r, text, 150)
    local chip = new("TextLabel", {
        Size = UDim2.fromOffset(128, 28), Position = UDim2.new(1, -140, 0.5, -14), BackgroundColor3 = PANEL2,
        BackgroundTransparency = 0.15, Text = cfg[key], Font = Enum.Font.GothamBold, TextSize = 12, BorderSizePixel = 0,
    }, r)
    corner(chip, 8)
    new("UIGradient", { Color = ColorSequence.new(WHITE, C(125, 125, 155)), Rotation = 90 }, chip)
    new("UIStroke", { Thickness = 1, Color = WHITE, Transparency = 0.85 }, chip)
    bind(chip, "TextColor3")
    local hit, lx = hitBtn(r)
    connect(hit.Activated, function()
        local idx = table.find(options, cfg[key]) or 0
        cfg[key] = options[idx % #options + 1]
        chip.Text = cfg[key]
        ripple(r, lx())
        burst(r, lx())
        if cb then pcall(cb, cfg[key]) end
    end)
end

local function addButton(page, text, cb, danger)
    local wrap = new("Frame", { Size = UDim2.new(1, 0, 0, 48), BackgroundTransparency = 1, LayoutOrder = nxt() }, page)
    local base = new("Frame", {
        Size = UDim2.new(1, 0, 0, 44), Position = UDim2.fromOffset(0, 4),
        BackgroundColor3 = danger and C(150, 30, 34) or WHITE, BorderSizePixel = 0,
    }, wrap)
    corner(base, 11)
    if not danger then bind(base, "BackgroundColor3") end
    local ov = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0,
    }, base)
    corner(ov, 11)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 44), Text = text, TextColor3 = danger and WHITE or BG,
        Font = Enum.Font.GothamBold, TextSize = 13, AutoButtonColor = false, BorderSizePixel = 0,
        ClipsDescendants = true, BackgroundColor3 = WHITE,
    }, wrap)
    corner(b, 11)
    local g = new("UIGradient", {}, b)
    if danger then
        local d = C(226, 60, 55)
        g.Color = ColorSequence.new({ CSK(0, d), CSK(0.5, d:Lerp(WHITE, 0.45)), CSK(1, d) })
    else
        bindGrad(g)
    end
    table.insert(sheens, g)
    new("Frame", {
        Size = UDim2.new(1, -16, 0, 1), Position = UDim2.fromOffset(8, 1), BackgroundColor3 = WHITE,
        BackgroundTransparency = 0.45, BorderSizePixel = 0, ZIndex = 3,
    }, b)
    local lastX = 0
    connect(b.InputBegan, function(i)
        if isPointer(i) then
            lastX = i.Position.X
            tw(b, 0.07, { Position = UDim2.fromOffset(0, 3) })
        end
    end)
    connect(b.InputEnded, function(i)
        if isPointer(i) then tw(b, 0.15, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back) end
    end)
    connect(b.Activated, function()
        ripple(b, lastX, WHITE, 0.55)
        burst(b, lastX)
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

-- ============ сущности: игроки + боты (кэш, без мусора каждый кадр) ============
local function sameTeam(plr)
    if plr.Team ~= nil and lp.Team ~= nil then return plr.Team == lp.Team end
    if not plr.Neutral and not lp.Neutral then return plr.TeamColor == lp.TeamColor end
    return false
end

local npcSet = {}
local ents, entList, entN = {}, {}, 0
local lastScan = 0
local camPosC, myPosC, camLookC, toolPosC = Vector3.zero, Vector3.zero, Vector3.new(0, 0, -1), Vector3.zero

local function getParts(char)
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso")
        or char:FindFirstChild("Torso") or char.PrimaryPart
    local head = char:FindFirstChild("Head")
    if head and not head:IsA("BasePart") then head = nil end
    return hum, hrp, head
end

-- части тела для точной высоты бокса (голова, торс, ноги — руки не считаем, чтобы бокс не прыгал)
local function bodyParts(char)
    local list = {}
    for _, p in ipairs(char:GetChildren()) do
        if p:IsA("BasePart") and p.Name ~= "HumanoidRootPart" then
            local n = p.Name
            if n == "Head" or n:find("Torso") or n:find("Leg") or n:find("Foot") then list[#list + 1] = p end
        end
    end
    return list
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
connect(Players.PlayerRemoving, function() lastScan = 0 end)

local function scanEntities(camPos)
    local seen = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if plr ~= lp and char then
            local hum, hrp, head = getParts(char)
            if hum and hrp then
                local e = ents[plr]
                if not e or e.char ~= char then
                    e = { key = plr, plr = plr, bot = false, char = char, vT = 0, jitT = 0, jit = Vector3.zero }
                    ents[plr] = e
                end
                e.hum, e.hrp, e.head = hum, hrp, head
                e.parts = bodyParts(char)
                e.team = sameTeam(plr)
                e.name = plr.DisplayName
                e.ff = char:FindFirstChildOfClass("ForceField") ~= nil
                seen[plr] = true
            end
        end
    end
    for model, hum in pairs(npcSet) do
        if model.Parent and hum.Parent == model and model ~= lp.Character
            and not Players:GetPlayerFromCharacter(model) then
            local _, hrp, head = getParts(model)
            if hrp then
                local e = ents[model]
                if not e then
                    e = {
                        key = model, bot = true, char = model, team = false, vT = 0, jitT = 0, jit = Vector3.zero,
                        name = string.sub(model.Name, 1, 18),
                    }
                    ents[model] = e
                end
                e.hum, e.hrp, e.head = hum, hrp, head
                e.parts = bodyParts(model)
                e.ff = model:FindFirstChildOfClass("ForceField") ~= nil
                seen[model] = true
            end
        else
            npcSet[model] = nil
        end
    end
    for k in pairs(ents) do
        if not seen[k] then ents[k] = nil end
    end
    local n = 0
    for _, e in pairs(ents) do
        n += 1
        entList[n] = e
        e.dist = (e.hrp.Position - camPos).Magnitude
    end
    for i = n + 1, #entList do entList[i] = nil end
    table.sort(entList, function(a, b) return a.dist < b.dist end)
    entN = n
end

-- ============ свет / хитбоксы / отдача / персонаж ============
local flyVel = Vector3.zero
local flyUp, flyDown, aimHeld = false, false, false
local function stopFly() flyVel = Vector3.zero end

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
        Lighting.Ambient = C(170, 170, 170)
    elseif lightOrig then
        for k, v in pairs(lightOrig) do pcall(function() Lighting[k] = v end) end
        lightOrig = nil
    end
end

local hbOrig = setmetatable({}, { __mode = "k" })
local function hitboxStep()
    local seen = {}
    if cfg.hitbox then
        local sz = Vector3.new(cfg.hitSize, cfg.hitSize, cfg.hitSize)
        for i = 1, entN do
            local e = entList[i]
            local hrp = e.char:FindFirstChild("HumanoidRootPart")
            if hrp and not (cfg.aimTeam and e.team) then
                seen[hrp] = true
                if not hbOrig[hrp] then hbOrig[hrp] = { hrp.Size, hrp.Transparency, hrp.CanCollide } end
                if hrp.Size ~= sz then hrp.Size = sz end
                if hrp.Transparency ~= 0.8 then hrp.Transparency = 0.8 end
                if hrp.CanCollide then hrp.CanCollide = false end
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
local function scanRecoil()
    if scanning then return end
    scanning = true
    task.spawn(function()
        if lp.Character then
            for _, t in ipairs(lp.Character:GetChildren()) do if t:IsA("Tool") then scanTool(t) end end
        end
        local bp = lp:FindFirstChildOfClass("Backpack")
        if bp then
            for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then scanTool(t) end end
        end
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
local function restoreRecoil()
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
local aimPage = addTab("ПРИЦЕЛ", "aim")
local espPage = addTab("ВИЗУАЛ", "eye")
local plrPage = addTab("ИГРОК", "user")
local fightPage = addTab("БОЙ", "plus")
local setPage = addTab("ОПЦИИ", "sliders")

addSection(aimPage, "АИМБОТ (все цели: игроки + боты)")
addToggle(aimPage, "Аимбот", "aim")
addCycle(aimPage, "Метод", "aimMethod", OPT.method)
addCycle(aimPage, "Часть тела", "aimPart", OPT.part)
addCycle(aimPage, "Приоритет", "aimPriority", OPT.prio)
addCycle(aimPage, "Активация", "aimTrigger", OPT.trig)
addSection(aimPage, "ТОЧНОСТЬ")
addSlider(aimPage, "Радиус FOV", "fov", 40, 700, 5, "px")
addSlider(aimPage, "Шанс попадания", "hitChance", 10, 100, 5, "%")
addSlider(aimPage, "Плавность", "smooth", 1, 20, 1, "")
addSlider(aimPage, "Упреждение", "predict", 0, 30, 1, "")
addToggle(aimPage, "Авто-упреждение по пингу", "autoPredict")
addSlider(aimPage, "Дальность аима", "aimDist", 100, 4000, 50, "м")
addSlider(aimPage, "Человечность (дрожь)", "humanize", 0, 10, 1, "")
addToggle(aimPage, "Случайная точка в голове", "headRand")
addSection(aimPage, "ТИХИЙ АИМ")
addToggle(aimPage, "Спуф ремоутов (FireServer)", "remoteSpoof")
addSection(aimPage, "ПРОВЕРКИ")
addToggle(aimPage, "Не целиться в своих", "aimTeam")
addToggle(aimPage, "Проверка стен", "aimWall")
addToggle(aimPage, "Залипание на цели", "sticky")
addToggle(aimPage, "Пропускать с щитом", "skipFF")
addToggle(aimPage, "Круг FOV", "showFov")
addToggle(aimPage, "Маркер цели", "showLock")

addSection(espPage, "ESP (игроки + боты)")
addToggle(espPage, "Включить ESP", "esp")
addCycle(espPage, "Стиль рамки", "boxStyle", OPT.box)
addToggle(espPage, "Рамка", "box")
addToggle(espPage, "Подсветка (чамсы)", "chams")
addToggle(espPage, "Имя", "names")
addToggle(espPage, "Здоровье", "health")
addToggle(espPage, "Число HP", "hpText")
addToggle(espPage, "Дистанция", "dist")
addToggle(espPage, "Оружие в руках", "tool")
addToggle(espPage, "Точка на голове", "headDot")
addToggle(espPage, "Линии к целям", "tracers")
addCycle(espPage, "Начало линий", "tracerFrom", OPT.tracer)
addToggle(espPage, "Скрывать союзников", "espTeam")
addSlider(espPage, "Дальность ESP", "espDist", 100, 6000, 50, "м")
addSection(espPage, "ЛИНИИ")
addSlider(espPage, "Толщина линий", "lineW", 1, 3, 1, "px")
addSlider(espPage, "Размер уголков", "corner", 10, 50, 2, "%")
addSection(espPage, "РАДАР")
addToggle(espPage, "Мини-радар", "radar")
addSlider(espPage, "Дальность радара", "radarRange", 50, 800, 10, "м")
addSection(espPage, "МИР")
addToggle(espPage, "Яркий свет", "fullbright", function(on) if not on then fullbrightStep(false) end end)

addSection(plrPage, "ДВИЖЕНИЕ")
addToggle(plrPage, "Полёт", "fly", function(on) if not on then stopFly() end end)
addSlider(plrPage, "Скорость полёта", "flySpeed", 20, 1000, 10, "")
addToggle(plrPage, "Ноклип", "noclip")
addToggle(plrPage, "Скорость бега", "speedOn", function(on) if not on then resetChar() end end)
addCycle(plrPage, "Режим скорости", "speedMode", OPT.speed, function() resetChar() end)
addSlider(plrPage, "Значение скорости", "speed", 16, 500, 2, "")
addToggle(plrPage, "Сила прыжка", "jumpOn", function(on) if not on then resetChar() end end)
addSlider(plrPage, "Значение прыжка", "jump", 50, 400, 5, "")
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
addInfo(fightPage, "Хитбоксы и аим работают по всем целям сразу: игроки, боты, любые гуманоиды.", 36)

addSection(setPage, "ИНТЕРФЕЙС")
addCycle(setPage, "Тема", "theme", themeNames, function(v) setAccent(THEMES[v]) end)
addSlider(setPage, "Размер меню", "uiScale", 60, 140, 5, "%")
addToggle(setPage, "Космос (3D планета, звёзды)", "space")
addToggle(setPage, "Космический эффект меню", "fx")
addSection(setPage, "СИСТЕМА")
addToggle(setPage, "Анти-АФК", "antiAfk")
addToggle(setPage, "Анти-кик (клиентский)", "antiKick")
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
addInfo(setPage, "Кнопка-планета — открыть/закрыть меню (её можно таскать). ПК: RightShift или L. Шапку тоже можно таскать. Метод «Мышь» — только для ПК-экзекьюторов. Активация «Кнопка» — экранная кнопка ЦЕЛЬ на телефоне.", 58)
addButton(setPage, "ВЫГРУЗИТЬ СКРИПТ", function() if env.LeoHubUnload then env.LeoHubUnload() end end, true)

selectTab("ПРИЦЕЛ")

-- рамка окна (тонкая, с бегущим градиентом)
local borderFrame = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 10 }, main)
corner(borderFrame, 16)
local bStroke = new("UIStroke", { Thickness = 1.5, Transparency = 0.1 }, borderFrame)
bindGrad(new("UIGradient", {}, bStroke), 60)

-- экранные кнопки (телефон)
local function holdBtn(text, y, setter)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(60, 60), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, y),
        BackgroundColor3 = BG, BackgroundTransparency = 0.2, Text = text, TextColor3 = TEXT,
        Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, Visible = false, BorderSizePixel = 0,
    }, gui)
    corner(b, 30)
    new("UIGradient", { Color = ColorSequence.new(WHITE, C(110, 110, 150)), Rotation = 90 }, b)
    local s = new("UIStroke", { Thickness = 1.5, Transparency = 0.2 }, b)
    bind(s, "Color")
    connect(b.InputBegan, function(i)
        if isPointer(i) then setter(true) tw(b, 0.1, { BackgroundTransparency = 0.02 }) end
    end)
    connect(b.InputEnded, function(i)
        if isPointer(i) then setter(false) tw(b, 0.1, { BackgroundTransparency = 0.2 }) end
    end)
    return b
end
local upBtn = holdBtn("ВВЕРХ", -80, function(v) flyUp = v end)
local dnBtn = holdBtn("ВНИЗ", -12, function(v) flyDown = v end)
local aimBtn = holdBtn("ЦЕЛЬ", 56, function(v) aimHeld = v end)

connect(UIS.InputBegan, function(i, gpe)
    if gpe then return end
    if i.KeyCode == Enum.KeyCode.RightShift or i.KeyCode == Enum.KeyCode.L then
        openGoal = (openGoal == 1) and 0 or 1
    end
end)

-- ============ ESP v8: бокс от макушки до подошв по реальным частям тела, компенсация GuiInset ============
local espObjs = {}
local chamBudget = 31

local function makeEsp(key)
    local o = { c = {}, hp = 1, toolT = 0, tool = "" }
    for i = 1, 8 do
        o.c[i] = new("Frame", { BorderSizePixel = 0, Visible = false, BackgroundTransparency = 0.05 }, espLayer)
    end
    o.name = new("TextLabel", {
        Size = UDim2.fromOffset(200, 14), BackgroundTransparency = 1, Visible = false,
        Font = Enum.Font.GothamMedium, TextSize = 11, TextStrokeTransparency = 0.5,
    }, espLayer)
    o.info = new("TextLabel", {
        Size = UDim2.fromOffset(200, 14), BackgroundTransparency = 1, Visible = false,
        Font = Enum.Font.GothamMedium, TextSize = 10, TextStrokeTransparency = 0.5,
        TextColor3 = C(225, 232, 238),
    }, espLayer)
    o.hpBack = new("Frame", {
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.5, BorderSizePixel = 0, Visible = false,
    }, espLayer)
    o.hpFill = new("Frame", {
        Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BorderSizePixel = 0,
    }, o.hpBack)
    o.hpTxt = new("TextLabel", {
        Size = UDim2.fromOffset(30, 10), BackgroundTransparency = 1, Visible = false, Font = Enum.Font.GothamMedium,
        TextSize = 9, TextXAlignment = Enum.TextXAlignment.Right, TextStrokeTransparency = 0.5, TextColor3 = WHITE,
    }, espLayer)
    o.tracer = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundTransparency = 0.55, Visible = false,
    }, espLayer)
    o.dot = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundTransparency = 0.2, Visible = false,
    }, espLayer)
    corner(o.dot, 99)
    o.hl = new("Highlight", {
        FillTransparency = 0.65, OutlineTransparency = 0.25,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Enabled = false,
    }, gui)
    espObjs[key] = o
    return o
end

local function hideEsp(o)
    for _, f in ipairs(o.c) do f.Visible = false end
    o.name.Visible = false
    o.info.Visible = false
    o.hpBack.Visible = false
    o.hpTxt.Visible = false
    o.tracer.Visible = false
    o.dot.Visible = false
    o.hl.Enabled = false
end

local function destroyEsp(key)
    local o = espObjs[key]
    if o then
        for _, f in ipairs(o.c) do pcall(function() f:Destroy() end) end
        for _, k in ipairs({ "name", "info", "hpBack", "hpTxt", "tracer", "dot", "hl" }) do pcall(function() o[k]:Destroy() end) end
        espObjs[key] = nil
    end
end

-- вертикальный размах тела в мире (голова/торс/ноги), по ориентации частей
local function vertExtent(e)
    local minY, maxY = math.huge, -math.huge
    for _, p in ipairs(e.parts) do
        if p.Parent then
            local cf, s = p.CFrame, p.Size
            local half = (math.abs(cf.RightVector.Y) * s.X + math.abs(cf.UpVector.Y) * s.Y + math.abs(cf.LookVector.Y) * s.Z) * 0.5
            local y = cf.Position.Y
            if y + half > maxY then maxY = y + half end
            if y - half < minY then minY = y - half end
        end
    end
    return minY, maxY
end

local function drawEsp(e, cam, camPos, vp, lockKey, now)
    local o = espObjs[e.key]
    local hrp = e.hrp
    local on = hrp.Parent ~= nil and e.hum.Health > 0 and not (cfg.espTeam and e.team)
    local dist = 0
    if on then
        dist = (hrp.Position - camPos).Magnitude
        on = dist <= cfg.espDist
    end
    if not on then
        if o then hideEsp(o) end
        return
    end

    local rp = hrp.Position
    local minY, maxY = vertExtent(e)
    if not (maxY > minY) then
        minY = rp.Y - (hrp.Size.Y * 0.5 + math.max(e.hum.HipHeight, 2))
        maxY = rp.Y + hrp.Size.Y * 0.5 + 1.2
    end
    local t = cam:WorldToViewportPoint(Vector3.new(rp.X, maxY + 0.15, rp.Z))
    local b = cam:WorldToViewportPoint(Vector3.new(rp.X, minY - 0.05, rp.Z))
    if t.Z <= 0 or b.Z <= 0 then
        if o then hideEsp(o) end
        return
    end
    local h = math.abs(b.Y - t.Y)
    if h < 2 or h > 4000 then
        if o then hideEsp(o) end
        return
    end
    local w = h * 0.56
    local x = round((t.X + b.X) * 0.5 - w * 0.5)
    local y = round(math.min(t.Y, b.Y))
    w, h = math.max(2, round(w)), math.max(2, round(h))
    if x + w < 0 or x > vp.X or y + h < 0 or y > vp.Y then
        if o then hideEsp(o) end
        return
    end
    local cx = x + w * 0.5
    o = o or makeEsp(e.key)
    local head = e.head

    local isLock = lockKey ~= nil and e.key == lockKey
    local col = isLock and C_LOCK or (e.bot and C_BOT or (e.team and C_TEAM or C_ENEMY))
    local th = cfg.lineW

    local cham = cfg.chams and chamBudget > 0
    if cham then
        chamBudget -= 1
        o.hl.Adornee = e.char
        o.hl.FillColor = col
        o.hl.OutlineColor = WHITE
    end
    o.hl.Enabled = cham

    local c = o.c
    if cfg.box then
        if cfg.boxStyle == "Рамка" then
            for i = 1, 4 do c[i].Visible = true end
            for i = 5, 8 do c[i].Visible = false end
            setRect(c[1], x, y, w, th)
            setRect(c[2], x, y, th, h)
            setRect(c[3], x + w - th, y, th, h)
            setRect(c[4], x, y + h - th, w, th)
        else
            local L = math.max(3, round(math.min(w, h) * cfg.corner / 100))
            for i = 1, 8 do c[i].Visible = true end
            setRect(c[1], x, y, L, th)
            setRect(c[2], x, y, th, L)
            setRect(c[3], x + w - L, y, L, th)
            setRect(c[4], x + w - th, y, th, L)
            setRect(c[5], x, y + h - th, L, th)
            setRect(c[6], x, y + h - L, th, L)
            setRect(c[7], x + w - L, y + h - th, L, th)
            setRect(c[8], x + w - th, y + h - L, th, L)
        end
        for i = 1, 8 do c[i].BackgroundColor3 = col end
    else
        for i = 1, 8 do c[i].Visible = false end
    end

    o.name.Visible = cfg.names
    if cfg.names then
        o.name.Position = vpos(round(cx - 100), y - 15)
        setText(o.name, e.bot and ("[БОТ] " .. e.name) or e.name)
        o.name.TextColor3 = col
    end

    local infoOn = cfg.dist or cfg.tool
    o.info.Visible = infoOn
    if infoOn then
        if cfg.tool and now - o.toolT > 0.5 then
            o.toolT = now
            local tl = e.char:FindFirstChildOfClass("Tool")
            o.tool = tl and tl.Name or ""
        end
        local s = cfg.dist and ("[" .. math.floor(dist) .. " м]") or ""
        if cfg.tool and o.tool ~= "" then s = s .. (s ~= "" and " " or "") .. o.tool end
        o.info.Position = vpos(round(cx - 100), y + h + 2)
        setText(o.info, s)
    end

    local p = math.clamp(e.hum.Health / math.max(e.hum.MaxHealth, 1), 0, 1)
    o.hp += (p - o.hp) * 0.3
    o.hpBack.Visible = cfg.health
    o.hpTxt.Visible = cfg.health and cfg.hpText
    if cfg.health then
        local bx = x - 3 - th
        o.hpBack.Position = vpos(bx, y)
        o.hpBack.Size = UDim2.fromOffset(th + 1, h)
        o.hpFill.Size = UDim2.fromScale(1, o.hp)
        o.hpFill.BackgroundColor3 = C(255, 60, 60):Lerp(C(70, 255, 110), o.hp)
        if cfg.hpText then
            o.hpTxt.Position = vpos(bx - 32, y + h - round(h * o.hp) - 5)
            setText(o.hpTxt, tostring(math.floor(e.hum.Health)))
        end
    end

    o.tracer.Visible = cfg.tracers
    if cfg.tracers then
        o.tracer.BackgroundColor3 = col
        local from = cfg.tracerFrom == "Центр" and Vector2.new(vp.X / 2, vp.Y / 2) or Vector2.new(vp.X / 2, vp.Y)
        setLine(o.tracer, from, Vector2.new(cx, y + h), th)
    end

    o.dot.Visible = cfg.headDot and head ~= nil
    if cfg.headDot and head then
        local hp2 = cam:WorldToViewportPoint(head.Position)
        local d = math.max(3, 2 * round(h * 0.035))
        o.dot.Size = UDim2.fromOffset(d, d)
        o.dot.Position = vpos(round(hp2.X), round(hp2.Y))
        o.dot.BackgroundColor3 = col
    end
end

-- ============ радар ============
local RAD = 62
local radar = new("Frame", {
    Size = UDim2.fromOffset(RAD * 2, RAD * 2), Position = UDim2.fromOffset(84, 64), BackgroundColor3 = BG,
    BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false, Active = true,
}, gui)
corner(radar, RAD)
local radarStroke = new("UIStroke", { Thickness = 1, Transparency = 0.3 }, radar)
bind(radarStroke, "Color")
local sweep = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, radar)
corner(sweep, RAD)
local sweepG = new("UIGradient", {
    Color = ColorSequence.new(accent),
    Transparency = NumberSequence.new({ NSK(0, 1), NSK(0.5, 0.82), NSK(1, 1) }),
}, sweep)
table.insert(refreshers, function() sweepG.Color = ColorSequence.new(accent) end)
new("Frame", { Size = UDim2.fromOffset(RAD * 2 - 10, 1), Position = UDim2.fromOffset(5, RAD), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0 }, radar)
new("Frame", { Size = UDim2.fromOffset(1, RAD * 2 - 10), Position = UDim2.fromOffset(RAD, 5), BackgroundColor3 = WHITE, BackgroundTransparency = 0.9, BorderSizePixel = 0 }, radar)
local radarMid = new("Frame", {
    Size = UDim2.fromOffset(RAD, RAD), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1, BorderSizePixel = 0,
}, radar)
corner(radarMid, RAD / 2)
new("UIStroke", { Thickness = 1, Color = WHITE, Transparency = 0.92 }, radarMid)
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

local function updateRadar(cam, t, lockKey)
    radar.Visible = cfg.radar
    if not cfg.radar then return end
    sweepG.Rotation = (t * 100) % 360
    local camCF = cam.CFrame
    local range = cfg.radarRange
    local scale = (RAD - 5) / range
    local used = 0
    for i = 1, entN do
        local e = entList[i]
        if e.hrp.Parent and e.hum.Health > 0 and not (cfg.espTeam and e.team) then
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

-- ============ аимбот (цели: ВСЕ — игроки, боты, любые гуманоиды) ============
local silentTarget, silentPos, silentEnt = nil, nil, nil
local stickyKey = nil
local trigHeld = true
local hooked = false
local pingC, pingT = 0, 0

local function getPing(now)
    if now - pingT > 1 then
        pingT = now
        local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        pingC = (ok and type(v) == "number") and v / 1000 or 0
    end
    return pingC
end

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

local function visible(e, cam, part, now)
    if now - e.vT < 0.1 then return e.vis end
    local origin = cam.CFrame.Position
    local ignore = { e.char }
    if lp.Character then table.insert(ignore, lp.Character) end
    local rp = RaycastParams.new()
    rp.FilterType = Enum.RaycastFilterType.Exclude
    local res = false
    for _ = 1, 6 do
        rp.FilterDescendantsInstances = ignore
        local hitR = workspace:Raycast(origin, part.Position - origin, rp)
        if not hitR then res = true break end
        local hit = hitR.Instance
        local model = hit:FindFirstAncestorOfClass("Model")
        if hit.CanCollide == false or hit.Transparency >= 0.9
            or (model and model:FindFirstChildOfClass("Humanoid")) then
            table.insert(ignore, hit)
        else
            break
        end
    end
    e.vT, e.vis = now, res
    return res
end

local function pickPart(e, cam, center)
    local m = cfg.aimPart
    local head = e.head
    if m == "Голова" then return head or e.hrp end
    if m == "Торс" then return e.hrp end
    if head then
        local a = cam:WorldToViewportPoint(head.Position)
        local b = cam:WorldToViewportPoint(e.hrp.Position)
        local da = (Vector2.new(a.X, a.Y) - center).Magnitude
        local db = (Vector2.new(b.X, b.Y) - center).Magnitude
        return da <= db and head or e.hrp
    end
    return e.hrp
end

-- точка прицеливания: центр головы + упреждение (скорость ограничена от флинга)
local function aimPos(e, part, now)
    local pos = part.Position
    if cfg.headRand and part == e.head then
        if now - e.jitT > 0.35 then
            e.jitT = now
            local s = part.Size
            e.jit = Vector3.new((math.random() - 0.5) * s.X * 0.5, (math.random() - 0.5) * s.Y * 0.4, (math.random() - 0.5) * s.Z * 0.5)
        end
        pos += e.jit
    end
    local k = cfg.predict / 100
    if cfg.autoPredict then k += getPing(now) * 0.5 end
    if k > 0 then
        local v = part.AssemblyLinearVelocity
        if v.Magnitude > 120 then v = v.Unit * 120 end
        pos += v * k
    end
    return pos
end

local function getTarget(cam, center, now)
    local camPos = cam.CFrame.Position
    local bestE, bestPart, bestPos, bestVal = nil, nil, nil, math.huge
    for i = 1, entN do
        local e = entList[i]
        if e.hrp.Parent and e.hum.Health > 0
            and not (cfg.aimTeam and e.team) and not (cfg.skipFF and e.ff) then
            local dist = (e.hrp.Position - camPos).Magnitude
            if dist <= cfg.aimDist then
                local part = pickPart(e, cam, center)
                if part then
                    local pos = aimPos(e, part, now)
                    local sp, on = cam:WorldToViewportPoint(pos)
                    if on then
                        local d2 = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                        local isSticky = cfg.sticky and stickyKey == e.key
                        if d2 <= (isSticky and cfg.fov * 1.35 or cfg.fov) then
                            local val
                            if cfg.aimPriority == "Ближайший" then
                                val = dist
                            elseif cfg.aimPriority == "Мало HP" then
                                val = e.hum.Health
                            else
                                val = d2
                            end
                            if isSticky then val -= 1e6 end
                            if val < bestVal and (not cfg.aimWall or visible(e, cam, part, now)) then
                                bestE, bestPart, bestPos, bestVal = e, part, pos, val
                            end
                        end
                    end
                end
            end
        end
    end
    return bestE, bestPart, bestPos
end

local function camAim(cam, pos, dt, now)
    local cf = cam.CFrame
    if cfg.humanize > 0 then
        local d = (pos - cf.Position).Magnitude
        local k = cfg.humanize * 0.004 * d
        pos += Vector3.new(math.noise(now * 2.1, 1, 0), math.noise(now * 1.7, 2, 0), math.noise(now * 2.4, 3, 0)) * k
    end
    local alpha = 1
    if cfg.smooth > 1 then alpha = 1 - math.exp(-dt * (40 / cfg.smooth)) end
    cam.CFrame = cf:Lerp(CFrame.lookAt(cf.Position, pos), alpha)
end

local function mouseAim(cam, pos, center)
    local sp = cam:WorldToViewportPoint(pos)
    local k = math.clamp(1 / cfg.smooth, 0.05, 1)
    mousemoverel((sp.X - center.X) * k, (sp.Y - center.Y) * k)
end

local lastFb = 0
local espWasOn = false

local function frameStep(dt)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local now = os.clock()
    AO = espLayer.AbsolutePosition
    local camPos = cam.CFrame.Position
    camPosC, camLookC = camPos, cam.CFrame.LookVector
    local myChar = lp.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if myHrp then myPosC = myHrp.Position end
    local myTool = myChar and myChar:FindFirstChildOfClass("Tool")
    local th = myTool and (myTool:FindFirstChild("Handle") or myTool:FindFirstChildWhichIsA("BasePart"))
    toolPosC = th and th.Position or myPosC

    if now - lastScan > 0.35 then
        lastScan = now
        scanEntities(camPos)
    end
    dbg.targets = entN
    if cfg.fovOn then cam.FieldOfView = cfg.fovVal end

    local vp = cam.ViewportSize
    local c = aimCenter(cam)
    local showFov = cfg.aim and cfg.showFov
    fovCircle.Visible = showFov
    if showFov then
        fovCircle.Position = UDim2.fromOffset(round(c.X - AO.X), round(c.Y - AO.Y))
        local d = round(cfg.fov * 2)
        fovCircle.Size = UDim2.fromOffset(d, d)
    end

    silentTarget, silentPos, silentEnt = nil, nil, nil
    trigHeld = triggerHeld()
    if cfg.aim then
        local ok, e, part, pos = pcall(getTarget, cam, c, now)
        if ok and e then
            silentTarget, silentPos, silentEnt = part, pos, e
            stickyKey = e.key
            if trigHeld then
                local m = cfg.aimMethod
                if m == "Мышь" and mousemoverel then
                    pcall(mouseAim, cam, pos, c)
                elseif m == "Камера" or m == "Камера+Тихий" or m == "Мышь" or (m == "Тихий" and not hooked) then
                    camAim(cam, pos, dt, now)
                end
            end
        else
            stickyKey = nil
        end
    else
        stickyKey = nil
    end
    fovStroke.Transparency = silentTarget and 0.1 or 0.5

    -- маркер цели (после движения камеры, целые пиксели)
    local drawn = false
    if silentTarget and cfg.showLock then
        local sp = cam:WorldToViewportPoint(silentPos)
        if sp.Z > 0 then
            drawn = true
            local ax, ay = round(sp.X), round(sp.Y)
            local p = vpos(ax, ay)
            lockRing.Visible, lockRing2.Visible, lockDot.Visible, lockLine.Visible = true, true, true, true
            lockRing.Position = p
            lockRing2.Position = p
            lockDot.Position = p
            lockRing2Stroke.Transparency = 0.4 + 0.4 * (0.5 + 0.5 * math.sin(now * 8))
            setLine(lockLine, Vector2.new(c.X, c.Y), Vector2.new(ax, ay), 1)
        end
    end
    if not drawn then
        lockRing.Visible, lockRing2.Visible, lockDot.Visible, lockLine.Visible = false, false, false, false
    end

    -- ESP
    chamBudget = 31
    local lockKey = silentEnt and silentEnt.key or nil
    if cfg.esp then
        espWasOn = true
        for i = 1, entN do
            safe("esp", drawEsp, entList[i], cam, camPos, vp, lockKey, now)
        end
        for key in pairs(espObjs) do
            if not ents[key] then destroyEsp(key) end
        end
    elseif espWasOn then
        espWasOn = false
        for _, o in pairs(espObjs) do hideEsp(o) end
    end

    updateRadar(cam, now, lockKey)
end

RunService:BindToRenderStep(RS_NAME, Enum.RenderPriority.Last.Value, function(dt)
    safe("кадр", frameStep, dt)
end)

-- ============ ТИХИЙ АИМ v8 + анти-кик (хуки как в топовых софтах) ============
-- перехват: Raycast / FindPartOnRay* / Viewport/ScreenPointToRay / GetMouseLocation / Mouse.Hit,Target,UnitRay,X,Y / FireServer
local wrap = newcclosure or function(f) return f end
local mouse = lp:GetMouse()

local function nearShooter(origin)
    return (origin - camPosC).Magnitude < 70 or (origin - myPosC).Magnitude < 70 or (origin - toolPosC).Magnitude < 70
end
-- пуля: длинный луч, направленный примерно туда, куда смотрит камера (отсекает проверки земли и прочий мусор)
local function bulletRay(origin, dir)
    return dir.Magnitude >= 25 and dir.Unit:Dot(camLookC) > 0.85 and nearShooter(origin)
end

local rollT, rollOk = 0, true
local function silentOn()
    if not (alive and cfg.aim and silentPos and trigHeld) then return false end
    local m = cfg.aimMethod
    if m ~= "Тихий" and m ~= "Камера+Тихий" then return false end
    local t = os.clock()
    if t - rollT > 0.25 then
        rollT = t
        rollOk = math.random(1, 100) <= cfg.hitChance
    end
    return rollOk
end

local oldNC, oldIdx
pcall(function()
    if not (hookmetamethod and getnamecallmethod and checkcaller) then return end

    oldNC = hookmetamethod(game, "__namecall", wrap(function(self, ...)
        local m = getnamecallmethod()
        if alive and not checkcaller() then
            if cfg.antiKick and self == lp and type(m) == "string" and string.lower(m) == "kick" then
                return nil
            end
            if silentPos and silentOn() then
                -- 1) Raycast / FindPartOnRay*
                if m == "Raycast" and self == workspace then
                    local a = table.pack(...)
                    if typeof(a[1]) == "Vector3" and typeof(a[2]) == "Vector3" and bulletRay(a[1], a[2]) then
                        local toT = silentPos - a[1]
                        a[2] = toT.Unit * math.max(a[2].Magnitude, toT.Magnitude + 3)
                        if setnamecallmethod then setnamecallmethod(m) end
                        return oldNC(self, table.unpack(a, 1, a.n))
                    end
                elseif (m == "FindPartOnRay" or m == "FindPartOnRayWithIgnoreList" or m == "FindPartOnRayWithWhitelist")
                    and self == workspace then
                    local a = table.pack(...)
                    if typeof(a[1]) == "Ray" and bulletRay(a[1].Origin, a[1].Direction) then
                        local r = a[1]
                        local toT = silentPos - r.Origin
                        a[1] = Ray.new(r.Origin, toT.Unit * math.max(r.Direction.Magnitude, toT.Magnitude + 3))
                        if setnamecallmethod then setnamecallmethod(m) end
                        return oldNC(self, table.unpack(a, 1, a.n))
                    end
                -- 2) лучи камеры и позиция мыши
                elseif (m == "ViewportPointToRay" or m == "ScreenPointToRay") and typeof(self) == "Instance" and self:IsA("Camera") then
                    return Ray.new(camPosC, (silentPos - camPosC).Unit)
                elseif m == "GetMouseLocation" and self == UIS then
                    local cam = workspace.CurrentCamera
                    if cam then
                        local sp = cam:WorldToViewportPoint(silentPos)
                        return Vector2.new(sp.X, sp.Y)
                    end
                -- 3) ремоуты: подмена цели/точки попадания в аргументах выстрела
                elseif (m == "FireServer" or m == "InvokeServer") and cfg.remoteSpoof and typeof(self) == "Instance" then
                    local a = table.pack(...)
                    local okH, mh = pcall(oldIdx, mouse, "Hit")
                    local mp = (okH and typeof(mh) == "CFrame") and mh.Position or nil
                    local ch = false
                    for i = 1, a.n do
                        local v = a[i]
                        local tv = typeof(v)
                        if tv == "Instance" and v:IsA("BasePart") then
                            local mdl = v:FindFirstAncestorOfClass("Model")
                            if mdl and silentTarget and mdl:FindFirstChildOfClass("Humanoid")
                                and not (lp.Character and v:IsDescendantOf(lp.Character)) then
                                a[i] = silentTarget
                                ch = true
                            end
                        elseif tv == "Vector3" and mp and (v - mp).Magnitude < 12 then
                            a[i] = silentPos
                            ch = true
                        elseif tv == "CFrame" and mp and (v.Position - mp).Magnitude < 12 then
                            a[i] = CFrame.new(silentPos)
                            ch = true
                        end
                    end
                    if ch then
                        if setnamecallmethod then setnamecallmethod(m) end
                        return oldNC(self, table.unpack(a, 1, a.n))
                    end
                end
                if setnamecallmethod then setnamecallmethod(m) end
            end
        end
        return oldNC(self, ...)
    end))

    oldIdx = hookmetamethod(game, "__index", wrap(function(self, key)
        if self == mouse and alive and silentPos and not checkcaller() and silentOn() then
            if key == "Hit" then return CFrame.new(silentPos) end
            if key == "Target" then return silentTarget end
            if key == "UnitRay" then return Ray.new(camPosC, (silentPos - camPosC).Unit) end
            if key == "X" or key == "Y" then
                local cam = workspace.CurrentCamera
                if cam then
                    local sp = cam:WorldToViewportPoint(silentPos)
                    return key == "X" and sp.X or sp.Y
                end
            end
        end
        return oldIdx(self, key)
    end))

    hooked = true
end)
if not hooked then notify("нет hookmetamethod: аим через камеру") end

-- ============ движение и прочее ============
local ncParts = {}
connect(RunService.Heartbeat, function(dt)
    safe("движение", function()
        local char = lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        upBtn.Visible = cfg.fly
        dnBtn.Visible = cfg.fly
        aimBtn.Visible = cfg.aim and cfg.aimTrigger == "Кнопка"

        local now = os.clock()
        if cfg.fullbright and now - lastFb > 0.5 then
            lastFb = now
            fullbrightStep(true)
        end
        hitboxStep()

        if cfg.gravOn then
            if workspace.Gravity ~= cfg.grav then workspace.Gravity = cfg.grav end
            gravApplied = true
        elseif gravApplied then
            workspace.Gravity = origGrav
            gravApplied = false
        end

        if not hum or not hrp then return end

        if cfg.speedOn then
            stat(hum)
            if cfg.speedMode == "WalkSpeed" then
                if hum.WalkSpeed ~= cfg.speed then hum.WalkSpeed = cfg.speed end
            elseif not cfg.fly then
                local md = hum.MoveDirection
                local extra = cfg.speed - (stat(hum).ws or 16)
                if md.Magnitude > 0 and extra > 0 and not hum.Sit then
                    hrp.CFrame = hrp.CFrame + md.Unit * extra * dt
                end
            end
        end
        if cfg.jumpOn then
            stat(hum)
            if hum.JumpPower ~= cfg.jump then
                hum.UseJumpPower = true
                hum.JumpPower = cfg.jump
            end
        end
        if cfg.bhop and hum.MoveDirection.Magnitude > 0 and hum.FloorMaterial ~= Enum.Material.Air then
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end

        -- полёт без лишних инстансов в персонаже: только скорость корня (до 1000)
        if cfg.fly then
            local cam = workspace.CurrentCamera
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
            flyVel = flyVel:Lerp(vel, 1 - math.exp(-dt * 14))
            hrp.AssemblyLinearVelocity = flyVel
            if flatL ~= Vector3.zero then
                hrp.CFrame = hrp.CFrame:Lerp(CFrame.lookAt(hrp.Position, hrp.Position + flatL), 0.25)
            end
        end
    end)
end)

connect(RunService.Stepped, function()
    local char = lp.Character
    if cfg.noclip and char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and part.CanCollide then
                ncParts[part] = true
                part.CanCollide = false
            end
        end
    elseif next(ncParts) ~= nil then
        for part in pairs(ncParts) do
            if part.Parent then part.CanCollide = true end
        end
        ncParts = {}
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
local fpsAcc, fpsN = 0, 0
local lastGoal = 0
connect(RunService.RenderStepped, function(rdt)
    local dt = math.min(rdt, 1 / 30)
    local t = os.clock()

    -- космический эффект на весь экран: старт при открытии/закрытии меню
    if openGoal ~= lastGoal then
        lastGoal = openGoal
        playFx(openGoal == 1)
    end
    fxStep(dt)

    -- пружина открытия/закрытия
    local a = 230 * (openGoal - openT) - 25 * openV
    openV += a * dt
    openT += openV * dt
    if openGoal == 0 and openT < 0.002 and math.abs(openV) < 0.1 then openT, openV = 0, 0 end
    if openGoal == 1 and math.abs(1 - openT) < 0.002 and math.abs(openV) < 0.05 then openT, openV = 1, 0 end
    shell.Visible = openT > 0.01 or openGoal == 1
    local o = math.clamp(openT, 0, 1)
    main.GroupTransparency = 1 - o
    for i, s in ipairs(shadows) do s.BackgroundTransparency = 1 - (0.3 / i) * o end
    uiScale.Scale = baseScale * (cfg.uiScale / 100) * (0.84 + 0.16 * openT)

    for _, s in ipairs(spinners) do
        if s[1].Parent then s[1].Rotation = (s[1].Rotation + s[2] * rdt) % 360 end
    end

    -- кнопка-планета: пульс + спутник
    local rt = (t % 1.8) / 1.8
    local ps = round(50 + 26 * rt)
    fabRing.Size = UDim2.fromOffset(ps, ps)
    fabPulse.Transparency = 0.2 + 0.8 * rt
    fabLogo.Rotation = 8 * math.sin(t * 1.5)
    fabSat.Position = UDim2.new(0.5, math.cos(t * 2.2) * 28, 0.5, math.sin(t * 2.2) * 28)

    fpsAcc += rdt
    fpsN += 1
    if fpsAcc >= 0.5 then
        fpsLabel.Text = math.floor(fpsN / fpsAcc + 0.5) .. " fps"
        tgtLabel.Text = "цели: " .. dbg.targets
        fpsAcc, fpsN = 0, 0
    end

    if not shell.Visible then return end

    logo.Rotation = 8 * math.sin(t * 1.6)
    statusDot.BackgroundTransparency = 0.5 - 0.5 * math.sin(t * 4)
    hshineG.Offset = Vector2.new(((t * 0.45) % 2) - 1, 0)
    titleGrad.Offset = Vector2.new(((t * 0.5) % 2.4) - 1.2, 0)
    for _, g in ipairs(sheens) do
        if g.Parent then g.Offset = Vector2.new(((t * 0.55) % 2) - 1, 0) end
    end

    bgGrad.Rotation = 55 + 14 * math.sin(t * 0.2)
    local ox, oy = 0.5 + 0.38 * math.sin(t * 0.35), 0.5 + 0.32 * math.cos(t * 0.27)
    orbA.Position = UDim2.fromScale(ox, oy)
    orbB.Position = UDim2.fromScale(1 - ox, 1 - oy * 0.9)
    orbC.Position = UDim2.fromScale(0.5 + 0.4 * math.cos(t * 0.22), 0.3 + 0.35 * math.sin(t * 0.31))

    scene.Visible = cfg.space
    spaceLayer.Visible = cfg.space
    if cfg.space then
        -- 3D сцена: вращение планеты, кольца, луны, лёгкое покачивание камеры
        local pcf = CFrame.new(PC) * CFrame.Angles(0.25, t * 0.22, 0.1)
        planetP.CFrame = pcf
        atmoP.CFrame = pcf
        cloudP.CFrame = CFrame.new(PC) * CFrame.Angles(0.1, -t * 0.34, 0.2)
        local rcf = CFrame.new(PC) * CFrame.Angles(0.5, 0, -0.38) * CFrame.Angles(0, t * 0.07, 0)
        for _, rp in ipairs(ringParts) do
            rp.p.CFrame = rcf * CFrame.new(rp.base) * CFrame.Angles(t * rp.spin * 0.3, t * rp.spin * 0.2, 0)
        end
        for _, mn in ipairs(moons) do
            local ang = t * mn.sp + mn.ph
            mn.p.CFrame = CFrame.new(PC + Vector3.new(math.cos(ang) * mn.R, math.sin(ang * 0.7) * 3, math.sin(ang) * mn.R))
                * CFrame.Angles(0, t * 0.5, 0)
        end
        scam.CFrame = CFrame.lookAt(
            Vector3.new(math.sin(t * 0.15) * 1.4, 1.5 + math.cos(t * 0.1), 32),
            Vector3.new(4, 0, 0)
        )

        for _, s in ipairs(stars) do
            s.x -= s.v * dt
            if s.x < -2 then s.x = W + 2 s.y = math.random() * H end
            s.f.Position = UDim2.fromOffset(round(s.x), round(s.y))
            s.f.BackgroundTransparency = 0.15 + 0.65 * (0.5 + 0.5 * math.sin(t * s.sp + s.ph))
        end
        for _, cm in ipairs(comets) do
            if not cm.on then
                cm.wait -= dt
                if cm.wait <= 0 then
                    cm.on = true
                    cm.a = 15 + math.random() * 20
                    cm.x = W * (0.45 + math.random() * 0.55)
                    cm.y = -8
                    cm.f.Rotation = -cm.a
                    cm.f.Visible = true
                end
            else
                local ar = math.rad(cm.a)
                cm.x -= math.cos(ar) * 260 * dt
                cm.y += math.sin(ar) * 260 * dt
                cm.f.Position = UDim2.fromOffset(round(cm.x), round(cm.y))
                if cm.x < -100 or cm.y > H + 20 then
                    cm.on = false
                    cm.f.Visible = false
                    cm.wait = 3 + math.random() * 7
                end
            end
        end
    end
end)

-- ============ загрузочный экран ============
task.spawn(function()
    local overlay = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = BG, BorderSizePixel = 0, ZIndex = 40 }, main)
    local lg = buildLogo(overlay, 48, accent, 41, true)
    lg.AnchorPoint = Vector2.new(0.5, 0.5)
    lg.Position = UDim2.fromScale(0.5, 0.36)
    local spin = true
    task.spawn(function()
        while spin and alive do
            lg.Rotation = (lg.Rotation + 4) % 360
            RunService.RenderStepped:Wait()
        end
    end)
    new("TextLabel", {
        Size = UDim2.fromOffset(300, 24), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.56),
        BackgroundTransparency = 1, Text = "Запуск Leo Hub 3D", TextColor3 = TEXT, Font = Enum.Font.GothamBold,
        TextSize = 16, ZIndex = 41,
    }, overlay)
    local stepL = new("TextLabel", {
        Size = UDim2.fromOffset(300, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.64),
        BackgroundTransparency = 1, Text = "", TextColor3 = MUTED, Font = Enum.Font.GothamMedium,
        TextSize = 11, ZIndex = 41,
    }, overlay)
    local barBack = new("Frame", {
        Size = UDim2.fromOffset(240, 4), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.74),
        BackgroundColor3 = OFF, BorderSizePixel = 0, ZIndex = 41,
    }, overlay)
    corner(barBack, 2)
    local barFill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, ZIndex = 42 }, barBack)
    corner(barFill, 2)
    bind(barFill, "BackgroundColor3")

    local steps = {
        "Запуск двигателей...",
        "Сканирование орбиты: игроки и боты...",
        hooked and "Хуки тихого аима: ок" or "Хуки недоступны: аим через камеру",
        mousemoverel and "Ввод мыши: ок" or "Ввод мыши: нет (телефон)",
        "Готов к взлёту!",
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
        if d:IsA("UIStroke") then tw(d, 0.4, { Transparency = 1 }) end
    end
    task.wait(0.5)
    overlay:Destroy()
    notify("Leo Hub v8 Cosmos 3D загружен")
end)

-- ============ выгрузка ============
env.LeoHubUnload = function()
    alive = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() RunService:UnbindFromRenderStep(RS_NAME) end)
    for key in pairs(esp
