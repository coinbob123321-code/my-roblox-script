-- language: Luau, executor: delta/arceus/fluxus/krnl/codex, mobile + pc, Leo Hub v17.1 (fix: local limit + full script)
if not game:IsLoaded() then game.Loaded:Wait() end
local env = (getgenv and getgenv()) or _G
if env.LeoHubUnload then pcall(env.LeoHubUnload) end

local function fatal(msg)
    warn("[LeoHub] " .. tostring(msg))
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "Leo Hub", Text = string.sub(tostring(msg), 1, 140), Duration = 20,
        })
    end)
end

local okMain, errMain = xpcall(function()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")
local TeleportService = game:GetService("TeleportService")
local Stats = game:GetService("Stats")
local GuiService = game:GetService("GuiService")
local SoundService = game:GetService("SoundService")

local lp = Players.LocalPlayer
while not lp do task.wait() lp = Players.LocalPlayer end

local alive = true
local conns = {}
local isTouch = UIS.TouchEnabled and not UIS.MouseEnabled
local C = Color3.fromRGB
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local function connect(sig, fn) local c = sig:Connect(fn) conns[#conns + 1] = c return c end
local function round(x) return math.floor(x + 0.5) end
local function rname(n)
    local t = {}
    for i = 1, n do t[i] = string.char(math.random(97, 122)) end
    return table.concat(t)
end
local RS_NAME = rname(10)

local cfg = {
    aim = false, aimMethod = "Камера+Тихий", aimPart = "Голова", aimTrigger = "Всегда", aimPriority = "К прицелу",
    aimCenter = "Центр", aimOffY = 0,
    fov = 160, smooth = 4, predict = 0, autoPredict = false, hitChance = 100, aimDist = 2000, humanize = 0,
    aimTeam = true, aimWall = false, sticky = true, skipFF = true, showFov = true, showLock = true,
    headRand = false, remoteSpoof = true, bots = true, botSkipAnch = false,
    bulletFix = true, fireSnap = true,
    esp = false, box = true, boxStyle = "Углы", chams = true, names = true, health = true, hpText = false,
    dist = true, tool = false, headDot = false, tracers = false, tracerFrom = "Снизу", espTeam = true,
    espDist = 3000, lineW = 2, espCoord = "Авто", espOffX = 0, espOffY = 0,
    espNameSize = 3, espInfoSize = 4,
    radar = false, radarRange = 250, fullbright = false,
    speedOn = false, speed = 60, speedMode = "CFrame", jumpOn = false, jump = 80, infjump = false, bhop = false,
    noclip = false, fly = false, flySpeed = 120, fovOn = false, fovVal = 90, gravOn = false, grav = 60,
    noRecoil = false, hitbox = false, hitSize = 8,
    antiAfk = true, antiKick = true, theme = "Матрица", uiScale = 100, sound = true, particles = true,
    rain = true, scanFx = true,
    -- графика
    gfx = false, gfxPreset = "Своя", gfxQuality = 10, gfxBright = 2, gfxExposure = 0, gfxAmb = 0,
    gfxShadows = true, gfxNoFog = false, gfxSat = 0, gfxContrast = 0, gfxTint = "Нет",
    gfxBloom = 0, gfxBloomSize = 24, gfxBlur = 0, gfxRays = 0, gfxRefl = 100,
    -- вращение
    spin = false, spinSpeed = 720, spinAxis = "Y (вбок)", spinDir = "Вправо", spinMode = "Плавно",
    spinRamp = true, spinSwing = 3, spinStep = 45,
}
local OPT = {
    method = { "Камера+Тихий", "Камера", "Мышь", "Тихий" },
    part = { "Голова", "Торс", "Авто" },
    trig = { "Всегда", "ПКМ", "ЛКМ", "Кнопка" },
    prio = { "К прицелу", "Ближайший", "Мало HP" },
    tracer = { "Снизу", "Центр" },
    speed = { "CFrame", "WalkSpeed" },
    coord = { "Авто", "+Inset", "-Inset" },
    center = { "Центр", "Мышь" },
    boxStyle = { "Углы", "Рамка" },
    gfxPreset = { "Своя", "Низкая", "Ультра", "Кино", "Мульт", "Ч/Б", "Ночь" },
    gfxTint = { "Нет", "Тёплый", "Холодный", "Матрица", "Закат" },
    spinAxis = { "Y (вбок)", "X (сальто)", "Z (бочка)", "Все оси" },
    spinDir = { "Вправо", "Влево", "Туда-сюда" },
    spinMode = { "Плавно", "Рывками" },
}
local THEMES = {
    ["Матрица"] = C(0, 255, 110), ["Неон"] = C(0, 235, 255), ["Кровь"] = C(255, 45, 75),
    ["Вирус"] = C(185, 95, 255), ["Янтарь"] = C(255, 176, 0), ["Призрак"] = C(215, 228, 255),
}
local themeNames = { "Матрица", "Неон", "Кровь", "Вирус", "Янтарь", "Призрак" }
local function mix2(c) return c:Lerp(C(12, 22, 30), 0.55) end
local accent = THEMES[cfg.theme]
local accent2 = mix2(accent)

local BG, PANEL, PANEL2 = C(4, 7, 6), C(9, 15, 13), C(18, 31, 26)
local TEXT, DIM, MUTED, OFF = C(210, 255, 228), C(122, 170, 142), C(66, 102, 82), C(26, 42, 35)
local C_ENEMY, C_TEAM, C_BOT, C_LOCK = C(255, 60, 80), C(70, 255, 140), C(80, 215, 255), C(255, 235, 90)
local FONT, FONTB, LOGO = Enum.Font.RobotoMono, Enum.Font.Code, Enum.Font.Arcade

-- ============ звуки ============
local SND = {
    click = "rbxasset://sounds/button.wav", sw = "rbxasset://sounds/switch.wav",
    ping = "rbxasset://sounds/electronicpingshort.wav", snap = "rbxasset://sounds/snap.wav",
}
local lastSfx = {}
local function sfx(id, vol, speed)
    if not cfg.sound or not alive then return end
    local now = os.clock()
    if lastSfx[id] and now - lastSfx[id] < 0.04 then return end
    lastSfx[id] = now
    pcall(function()
        local s = Instance.new("Sound")
        s.SoundId = id
        s.Volume = vol or 0.4
        s.PlaybackSpeed = speed or 1
        s.Parent = SoundService
        s:Play()
        task.delay(2.5, function() if s.Parent then s:Destroy() end end)
    end)
end

local renderers, accentObjs, gradObjs = {}, {}, {}
local function bind(obj, prop)
    accentObjs[#accentObjs + 1] = { obj, prop }
    obj[prop] = accent
end
local function bindGrad(g)
    gradObjs[#gradObjs + 1] = g
    g.Color = ColorSequence.new(accent, accent2)
end
local function setAccent(c)
    accent, accent2 = c, mix2(c)
    for i = #accentObjs, 1, -1 do
        local b = accentObjs[i]
        if b[1].Parent then b[1][b[2]] = c else table.remove(accentObjs, i) end
    end
    for i = #gradObjs, 1, -1 do
        local g = gradObjs[i]
        if g.Parent then g.Color = ColorSequence.new(accent, accent2) else table.remove(gradObjs, i) end
    end
    for _, f in ipairs(renderers) do pcall(f) end
end

local function new(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    o.Parent = parent
    return o
end
local function corner(o, r)
    if r >= 8 and r <= 14 then r = 3 end
    return new("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end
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

-- ============ gui + безопасный parent ============
local gui = new("ScreenGui", {
    Name = rname(12), ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)
pcall(function()
    if protectgui then protectgui(gui) elseif syn and syn.protect_gui then syn.protect_gui(gui) end
end)
do
    local cands = {
        function() return gethui and gethui() end,
        function() return game:GetService("CoreGui") end,
        function() return lp:WaitForChild("PlayerGui", 10) end,
    }
    local done = false
    for _, f in ipairs(cands) do
        if not done then
            local okp, p = pcall(f)
            if okp and p then
                local oka = pcall(function() gui.Parent = p end)
                if oka and gui.Parent == p then done = true end
            end
        end
    end
    if not done then gui.Parent = lp:WaitForChild("PlayerGui") end
end
local espFolder = new("Folder", { Name = rname(8) }, gui.Parent)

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

-- ============ уведомления ============
local notifHolder = new("Frame", {
    Size = UDim2.fromOffset(250, 300), Position = UDim2.new(1, -262, 0, 14), BackgroundTransparency = 1, ZIndex = 60,
}, gui)
new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, notifHolder)
local function notify(text)
    local outer = new("Frame", { Size = UDim2.new(1, 0, 0, 28), BackgroundTransparency = 1, ZIndex = 60 }, notifHolder)
    local f = new("Frame", {
        Size = UDim2.fromScale(1, 1), Position = UDim2.new(1, 60, 0, 0), BackgroundColor3 = BG,
        BackgroundTransparency = 0.05, BorderSizePixel = 0, ZIndex = 60,
    }, outer)
    corner(f, 3)
    local st = new("UIStroke", { Thickness = 1.2, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
    bind(st, "Color")
    local bar = new("Frame", { Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0, ZIndex = 61 }, f)
    bind(bar, "BackgroundColor3")
    new("TextLabel", {
        Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
        Text = "[+] " .. text, Font = FONT, TextSize = 11, TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 61,
    }, f)
    tw(f, 0.35, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
    sfx(SND.ping, 0.2, 1.4)
    task.delay(2.4, function()
        if f.Parent then
            tw(f, 0.25, { Position = UDim2.new(1, 60, 0, 0) })
            task.wait(0.3)
            outer:Destroy()
        end
    end)
end

local dbgErr = nil
local function safe(tag, fn, ...)
    local ok, res = pcall(fn, ...)
    if not ok then
        local msg = tag .. ": " .. tostring(res)
        if dbgErr ~= msg then
            dbgErr = msg
            warn("[LeoHub] " .. msg)
            notify("ошибка " .. string.sub(msg, 1, 34))
        end
    end
    return ok, res
end

-- ============ окно ============
local UI = {}
local W, H = 580, 350
local shell = new("Frame", {
    Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = BG, BorderSizePixel = 0, Active = true, ClipsDescendants = true, ZIndex = 10,
}, gui)
corner(shell, 4)
new("UIGradient", { Rotation = 90, Color = ColorSequence.new(C(6, 11, 9), C(2, 4, 3)) }, shell)
local uiScale = new("UIScale", {}, shell)
local baseScale = 1
local function calcScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    baseScale = math.clamp(math.min(vp.X / (W + 30), vp.Y / (H + 30)), 0.45, 1.2)
    uiScale.Scale = baseScale * (cfg.uiScale / 100)
end
calcScale()
if workspace.CurrentCamera then
    connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), calcScale)
end

local isOpen = true
local openTok, lastToggle = 0, 0
local function layoutFinal()
    shell.Size = UDim2.fromOffset(W, H)
    if UI.header then UI.header.Position = UDim2.fromOffset(0, 0) end
    if UI.sidebar then UI.sidebar.Position = UDim2.fromOffset(10, 64) end
    if UI.content then UI.content.Position = UDim2.fromOffset(128, 62) end
end
local function setOpen(v)
    local now = os.clock()
    if now - lastToggle < 0.4 then return end
    lastToggle = now
    isOpen = v
    openTok = openTok + 1
    local tok = openTok
    sfx(SND.snap, 0.25, v and 1.6 or 0.8)
    local target = baseScale * (cfg.uiScale / 100)
    local hd, sb, ct = UI.header, UI.sidebar, UI.content
    if v then
        shell.Visible = true
        uiScale.Scale = target
        shell.Size = UDim2.fromOffset(46, 4)
        if hd then hd.Position = UDim2.fromOffset(0, -60) end
        if sb then sb.Position = UDim2.fromOffset(-140, 64) end
        if ct then ct.Position = UDim2.fromOffset(W, 62) end
        tw(shell, 0.22, { Size = UDim2.fromOffset(W, 4) }, Enum.EasingStyle.Quint)
        task.delay(0.22, function()
            if tok ~= openTok or not isOpen then return end
            sfx(SND.sw, 0.2, 1.7)
            tw(shell, 0.4, { Size = UDim2.fromOffset(W, H) }, Enum.EasingStyle.Back)
            if hd then tw(hd, 0.35, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back) end
            task.delay(0.12, function()
                if tok == openTok and isOpen and sb then
                    tw(sb, 0.38, { Position = UDim2.fromOffset(10, 64) }, Enum.EasingStyle.Back)
                end
            end)
            task.delay(0.22, function()
                if tok == openTok and isOpen and ct then
                    tw(ct, 0.38, { Position = UDim2.fromOffset(128, 62) }, Enum.EasingStyle.Back)
                end
            end)
        end)
        task.delay(1.0, function()
            if tok == openTok and isOpen then layoutFinal() end
        end)
    else
        if sb then tw(sb, 0.2, { Position = UDim2.fromOffset(-140, 64) }) end
        if ct then tw(ct, 0.2, { Position = UDim2.fromOffset(W, 62) }) end
        if hd then tw(hd, 0.25, { Position = UDim2.fromOffset(0, -60) }) end
        task.delay(0.2, function()
            if tok == openTok and not isOpen then
                tw(shell, 0.25, { Size = UDim2.fromOffset(W, 4) }, Enum.EasingStyle.Quint)
            end
        end)
        task.delay(0.45, function()
            if tok == openTok and not isOpen then
                tw(shell, 0.17, { Size = UDim2.fromOffset(46, 4) })
            end
        end)
        task.delay(0.65, function()
            if tok == openTok and not isOpen then shell.Visible = false end
        end)
    end
end

do -- ===== декор: рамка, фон, дождь, частицы, CRT, шапка, робот-голова =====
local shellStroke = new("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, shell)
bind(shellStroke, "Color")
UI.strokeGrad = new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.5, C(50, 60, 55)),
        ColorSequenceKeypoint.new(1, WHITE),
    }),
}, shellStroke)

local bgLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 0 }, shell)

local orb1 = new("Frame", {
    Size = UDim2.fromOffset(300, 300), Position = UDim2.fromOffset(-90, -120), BackgroundTransparency = 0.9,
    BorderSizePixel = 0, ZIndex = 0,
}, bgLayer)
corner(orb1, 150)
bind(orb1, "BackgroundColor3")
local orb2 = new("Frame", {
    Size = UDim2.fromOffset(280, 280), Position = UDim2.fromOffset(W - 200, H - 160), BackgroundTransparency = 0.93,
    BorderSizePixel = 0, ZIndex = 0, BackgroundColor3 = accent2,
}, bgLayer)
corner(orb2, 140)
renderers[#renderers + 1] = function() orb2.BackgroundColor3 = accent2 end

local gridLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, bgLayer)
for x = 0, W, 36 do
    local l = new("Frame", {
        Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromOffset(x, 0), BackgroundTransparency = 0.94,
        BorderSizePixel = 0, ZIndex = 0,
    }, gridLayer)
    bind(l, "BackgroundColor3")
end
local hLines = {}
for i = 1, 11 do
    local l = new("Frame", {
        Size = UDim2.new(1, 0, 0, 1), BackgroundTransparency = 0.9, BorderSizePixel = 0, ZIndex = 0,
    }, gridLayer)
    bind(l, "BackgroundColor3")
    hLines[i] = { f = l, y = (i - 1) * (H / 11) }
end

local GLY = "01ABCDEF<>/\\|#$%&*+=?;:"
local function rch()
    local n = math.random(1, #GLY)
    return string.sub(GLY, n, n)
end
local rainLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, bgLayer)
local RLEN, RCOLS = 13, 28
local rain = {}
for i = 1, RCOLS do
    local cs = {}
    for k = 1, RLEN do cs[k] = rch() end
    local lab = new("TextLabel", {
        Size = UDim2.fromOffset(12, RLEN * 12), BackgroundTransparency = 1, Font = FONT, TextSize = 11,
        TextTransparency = 0.5, TextYAlignment = Enum.TextYAlignment.Top, Text = table.concat(cs, "\n"), ZIndex = 0,
    }, rainLayer)
    bind(lab, "TextColor3")
    new("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.75, 0.35), NumberSequenceKeypoint.new(1, 0),
        }),
    }, lab)
    rain[i] = { l = lab, cs = cs, x = (i - 1) * (W / RCOLS) + 3, y = math.random(-200, H), v = math.random(35, 110) }
    lab.Position = UDim2.fromOffset(rain[i].x, rain[i].y)
end

local fxLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 1 }, bgLayer)
local parts = {}
for i = 1, 18 do
    local s = math.random(2, 4)
    local p = new("Frame", {
        Size = UDim2.fromOffset(s, s), Position = UDim2.fromOffset(math.random(0, W), math.random(0, H)),
        BackgroundTransparency = math.random(45, 80) / 100, BorderSizePixel = 0, ZIndex = 1,
    }, fxLayer)
    bind(p, "BackgroundColor3")
    parts[i] = { f = p, x = math.random(0, W), y = math.random(0, H), v = math.random(8, 30) }
end

local scanFx = new("Frame", {
    Size = UDim2.new(1, 0, 0, 46), Position = UDim2.fromOffset(0, -50), BorderSizePixel = 0, ZIndex = 44,
}, shell)
bind(scanFx, "BackgroundColor3")
new("UIGradient", {
    Rotation = 90,
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.85, 0.9), NumberSequenceKeypoint.new(1, 0.55),
    }),
}, scanFx)

local crt = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 45 }, shell)
for y = 0, H, 4 do
    new("Frame", {
        Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromOffset(0, y), BackgroundColor3 = BLACK,
        BackgroundTransparency = 0.88, BorderSizePixel = 0, ZIndex = 45,
    }, crt)
end

local brackets = {}
for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
    local ax, ay = c[1], c[2]
    local hbar = new("Frame", {
        Size = UDim2.fromOffset(18, 2), AnchorPoint = Vector2.new(ax, ay), Position = UDim2.fromScale(ax, ay),
        BorderSizePixel = 0, ZIndex = 46,
    }, shell)
    local vbar = new("Frame", {
        Size = UDim2.fromOffset(2, 18), AnchorPoint = Vector2.new(ax, ay), Position = UDim2.fromScale(ax, ay),
        BorderSizePixel = 0, ZIndex = 46,
    }, shell)
    bind(hbar, "BackgroundColor3")
    bind(vbar, "BackgroundColor3")
    brackets[#brackets + 1] = hbar
    brackets[#brackets + 1] = vbar
end

local header = new("Frame", { Size = UDim2.new(1, 0, 0, 54), BackgroundTransparency = 1, ZIndex = 2 }, shell)
local logo = new("Frame", {
    Size = UDim2.fromOffset(36, 36), Position = UDim2.fromOffset(14, 12), BackgroundColor3 = BG, BorderSizePixel = 0, ZIndex = 3,
}, header)
corner(logo, 4)
local logoStroke = new("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, logo)
bind(logoStroke, "Color")

local function titleLabel(color, z)
    return new("TextLabel", {
        Size = UDim2.fromOffset(150, 24), Position = UDim2.fromOffset(60, 6), BackgroundTransparency = 1,
        Text = "LEO_HUB", Font = LOGO, TextSize = 20, TextColor3 = color,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z,
    }, header)
end
local titleR = titleLabel(C(255, 0, 70), 2)
local titleC = titleLabel(C(0, 255, 255), 2)
titleR.TextTransparency, titleC.TextTransparency = 1, 1
local title = titleLabel(WHITE, 3)
local titleGrad = new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.5, accent), ColorSequenceKeypoint.new(1, WHITE),
    }),
}, title)
renderers[#renderers + 1] = function()
    titleGrad.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.5, accent), ColorSequenceKeypoint.new(1, WHITE),
    })
end
local subLabel = new("TextLabel", {
    Size = UDim2.fromOffset(205, 14), Position = UDim2.fromOffset(61, 31), BackgroundTransparency = 1,
    Text = "unit@leo:~#", Font = FONT, TextSize = 10, TextColor3 = MUTED,
    TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
}, header)
bind(subLabel, "TextColor3")

local function chip(xRight, w)
    local f = new("Frame", {
        Size = UDim2.fromOffset(w, 24), Position = UDim2.new(1, -xRight, 0, 15), BackgroundColor3 = PANEL2,
        BackgroundTransparency = 0.2, BorderSizePixel = 0, ZIndex = 3,
    }, header)
    corner(f, 3)
    new("UIStroke", { Thickness = 1, Color = OFF, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
    return new("TextLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "--", Font = FONTB, TextSize = 11,
        TextColor3 = DIM, ZIndex = 4,
    }, f)
end
local tgtLabel = chip(268, 70)
local pingLabel = chip(190, 66)
local fpsLabel = chip(116, 68)
local minBtn = new("TextButton", {
    Size = UDim2.fromOffset(30, 30), Position = UDim2.new(1, -44, 0, 12), BackgroundColor3 = PANEL2,
    BackgroundTransparency = 0.2, Text = "_", TextColor3 = TEXT, Font = FONTB, TextSize = 16,
    AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 3,
}, header)
corner(minBtn, 3)
local minStroke = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, minBtn)
bind(minStroke, "Color")
makeDrag(header, shell)
local hline = new("Frame", {
    Size = UDim2.new(1, -28, 0, 1), Position = UDim2.fromOffset(14, 54), BorderSizePixel = 0, ZIndex = 2,
}, shell)
bind(hline, "BackgroundColor3")
local hlineGrad = new("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.1), NumberSequenceKeypoint.new(1, 1),
    }),
}, hline)
connect(minBtn.Activated, function() setOpen(false) end)

-- плавающая кнопка = голова робота
local fab = new("TextButton", {
    Size = UDim2.fromOffset(48, 48), Position = UDim2.new(0, 16, 0.5, -24), Text = "", TextColor3 = WHITE,
    Font = FONTB, TextSize = 15, AutoButtonColor = false, BorderSizePixel = 0,
    BackgroundColor3 = BG, BackgroundTransparency = 0.05, ZIndex = 20,
}, gui)
corner(fab, 4)
local fabStroke = new("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, fab)
bind(fabStroke, "Color")
makeDrag(fab, fab, function() setOpen(not isOpen) end)

local function mkFace(parent, s, z)
    local f = { eyes = {}, mouth = {}, s = s, eh = math.floor(s * 0.26), ew = math.floor(s * 0.2) }
    for i = 1, 2 do
        local e = new("Frame", {
            Size = UDim2.fromOffset(f.ew, f.eh),
            Position = UDim2.fromOffset(round(s * (i == 1 and 0.2 or 0.6)), round(s * 0.26)),
            BorderSizePixel = 0, ZIndex = z,
        }, parent)
        bind(e, "BackgroundColor3")
        f.eyes[i] = e
    end
    for i = 1, 4 do
        local m = new("Frame", {
            Size = UDim2.fromOffset(math.max(2, round(s * 0.1)), 3), AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromOffset(round(s * 0.22 + (i - 1) * s * 0.14), round(s * 0.84)),
            BorderSizePixel = 0, ZIndex = z,
        }, parent)
        bind(m, "BackgroundColor3")
        f.mouth[i] = m
    end
    return f
end
local function animFace(f, t, talk)
    local blink = (t % 3.6) < 0.13
    local h = blink and 2 or f.eh
    local oy = round(f.s * 0.26 + (f.eh - h) / 2)
    local look = round(math.sin(t * 0.9) * 1.5)
    for i, e in ipairs(f.eyes) do
        e.Size = UDim2.fromOffset(f.ew, h)
        e.Position = UDim2.fromOffset(round(f.s * (i == 1 and 0.2 or 0.6)) + look, oy)
    end
    local k = talk and 1 or 0.35
    for i, m in ipairs(f.mouth) do
        m.Size = UDim2.fromOffset(m.Size.X.Offset, 2 + math.floor((math.sin(t * 9 + i * 1.7) * 0.5 + 0.5) * 3 * k))
    end
end
local faceHead = mkFace(logo, 36, 5)
local faceFab = mkFace(fab, 48, 21)

local ant = new("Frame", { Size = UDim2.fromOffset(2, 4), Position = UDim2.fromOffset(31, 8), BorderSizePixel = 0, ZIndex = 3 }, header)
bind(ant, "BackgroundColor3")
local antDot = new("Frame", { Size = UDim2.fromOffset(6, 5), Position = UDim2.fromOffset(29, 3), BorderSizePixel = 0, ZIndex = 3 }, header)
bind(antDot, "BackgroundColor3")
corner(antDot, 2)
for _, x in ipairs({ 10, 50 }) do
    local ear = new("Frame", { Size = UDim2.fromOffset(4, 12), Position = UDim2.fromOffset(x, 24), BorderSizePixel = 0, ZIndex = 3 }, header)
    bind(ear, "BackgroundColor3")
end
for _, side in ipairs({ 0, 1 }) do
    for k = 1, 3 do
        local rv = new("Frame", {
            Size = UDim2.fromOffset(4, 4), AnchorPoint = Vector2.new(side, 0.5),
            Position = UDim2.new(side, side == 0 and 5 or -5, k * 0.25, 0),
            BackgroundColor3 = MUTED, BorderSizePixel = 0, ZIndex = 46,
        }, shell)
        corner(rv, 2)
    end
end

UI.animRobot = function(t)
    animFace(faceFab, t, false)
    if shell.Visible then
        animFace(faceHead, t, true)
        antDot.BackgroundTransparency = (math.floor(t * 2) % 2 == 0) and 0 or 0.7
    end
end
UI.header = header

UI.orb1, UI.orb2, UI.hLines, UI.rainLayer, UI.rain, UI.fxLayer = orb1, orb2, hLines, rainLayer, rain, fxLayer
UI.parts, UI.scanFx, UI.crt, UI.brackets, UI.RLEN, UI.rch = parts, scanFx, crt, brackets, RLEN, rch
UI.titleR, UI.titleC, UI.titleGrad, UI.subLabel = titleR, titleC, titleGrad, subLabel
UI.tgtLabel, UI.pingLabel, UI.fpsLabel, UI.hlineGrad, UI.fabStroke = tgtLabel, pingLabel, fpsLabel, hlineGrad, fabStroke
end

-- ============ сущности (игроки + боты всегда) ============
local function sameTeam(plr)
    if plr.Team ~= nil and lp.Team ~= nil then return plr.Team == lp.Team end
    if not plr.Neutral and not lp.Neutral and plr.TeamColor == lp.TeamColor then return true end
    local a, b = plr:GetAttribute("Team"), lp:GetAttribute("Team")
    if a ~= nil and b ~= nil then return a == b end
    return false
end
local BLACKW = { "rig", "dummy", "localchar", "viewmodel", "preview", "mannequin", "statue", "display", "tutorial" }
local function badName(n)
    n = string.lower(n)
    for _, w in ipairs(BLACKW) do
        if string.find(n, w, 1, true) then return true end
    end
    return false
end
local npcSet = {}
local entChars = {}
local ents, entList, entN, entGen = {}, {}, 0, 0
local camPosC, myPosC, camLookC, toolPosC = Vector3.zero, Vector3.zero, Vector3.new(0, 0, -1), Vector3.zero

local function getParts(char)
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso")
        or char:FindFirstChild("Torso") or char.PrimaryPart
    if hrp and not hrp:IsA("BasePart") then hrp = nil end
    local head = char:FindFirstChild("Head")
    if head and not head:IsA("BasePart") then head = nil end
    return hum, hrp, head
end
local function regNpc(h)
    if not alive or not h:IsA("Humanoid") then return end
    local m = h.Parent
    if m and m:IsA("Model") and not npcSet[m] and m ~= lp.Character and not Players:GetPlayerFromCharacter(m) then
        npcSet[m] = h
    end
end
task.spawn(function()
    local i = 0
    for _, d in ipairs(workspace:GetDescendants()) do
        if not alive then return end
        if d:IsA("Humanoid") then regNpc(d) end
        i = i + 1
        if i % 500 == 0 then task.wait() end
    end
end)
connect(workspace.DescendantAdded, function(d)
    if d:IsA("Humanoid") then task.defer(regNpc, d) end
end)

local function hpOf(e)
    local h = e.hum
    if h and h.Parent then return h.Health, math.max(h.MaxHealth, 1) end
    local ch = e.char
    local a = ch:GetAttribute("Health")
    if type(a) ~= "number" then a = ch:GetAttribute("health") end
    if type(a) ~= "number" then
        local plr = e.key
        if typeof(plr) == "Instance" and plr:IsA("Player") then a = plr:GetAttribute("Health") end
    end
    if type(a) == "number" then
        local m = ch:GetAttribute("MaxHealth")
        return a, math.max(type(m) == "number" and m or a, 1)
    end
    return 100, 100
end

local BODY = {
    Head = true, Torso = true, UpperTorso = true, LowerTorso = true,
    ["Left Arm"] = true, ["Right Arm"] = true, ["Left Leg"] = true, ["Right Leg"] = true,
    LeftUpperArm = true, LeftLowerArm = true, LeftHand = true, RightUpperArm = true, RightLowerArm = true, RightHand = true,
    LeftUpperLeg = true, LeftLowerLeg = true, LeftFoot = true, RightUpperLeg = true, RightLowerLeg = true, RightFoot = true,
}
local function measure(e)
    local hrp = e.hrp
    local baseY = hrp.Position.Y
    local minY, maxY, wr, n = math.huge, -math.huge, 0, 0
    local hcf = hrp.CFrame
    for _, p in ipairs(e.char:GetChildren()) do
        if BODY[p.Name] and p:IsA("BasePart") then
            n = n + 1
            local cf, s = p.CFrame, p.Size
            local _, py, _, _, _, _, r10, r11, r12 = cf:GetComponents()
            local hy = (math.abs(r10) * s.X + math.abs(r11) * s.Y + math.abs(r12) * s.Z) * 0.5
            if py - hy < minY then minY = py - hy end
            if py + hy > maxY then maxY = py + hy end
            local o = hcf:PointToObjectSpace(cf.Position)
            local ex = math.max(math.abs(o.X) + s.X * 0.5, math.abs(o.Z) + s.Z * 0.5)
            if ex > wr then wr = ex end
        end
    end
    if n < 3 or maxY - minY < 1 then
        local head = e.head
        local top = head and (head.Position.Y + head.Size.Y * 0.5) or (baseY + hrp.Size.Y * 0.5 + 1)
        local hip = (e.hum and e.hum.HipHeight) or 2
        minY, maxY = baseY - hrp.Size.Y * 0.5 - hip, top
        wr = math.max(hrp.Size.X, hrp.Size.Z) * 1.2
    end
    local bh = math.max(maxY - minY, 1)
    e.yt, e.yb = maxY - baseY, minY - baseY
    e.ar = math.clamp(wr * 1.7 / bh, 0.38, 0.72)
end

local espObjs = {}
local destroyEsp

local function mkEnt(key, bot, char, hum, hrp, head)
    local e = ents[key]
    if not e or e.char ~= char then
        e = { key = key, bot = bot, char = char, vT = 0, jitT = 0, jit = Vector3.zero, mT = 0, ffT = 0, ff = false,
            team = false, name = "?", yt = 2.7, yb = -3.1, ar = 0.52, rank = 1, dist = 0, vis = true }
        ents[key] = e
    end
    e.hum, e.hrp, e.head = hum, hrp, head
    return e
end

local function refreshEnts(camPos, now)
    entGen = entGen + 1
    table.clear(entChars)
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if plr ~= lp and char then
            local hum, hrp, head = getParts(char)
            if hrp and (not hum or hum.Health > 0) then
                local e = mkEnt(plr, false, char, hum, hrp, head)
                e.gen = entGen
                e.team = sameTeam(plr)
                e.name = plr.DisplayName
                if now - e.ffT > 0.25 then
                    e.ffT = now
                    e.ff = char:FindFirstChildOfClass("ForceField") ~= nil
                end
            end
        end
    end
    do
        for model, hum in pairs(npcSet) do
            if not model.Parent or hum.Parent ~= model then
                npcSet[model] = nil
            elseif model ~= lp.Character and hum.Health > 0 and not badName(model.Name)
                and not Players:GetPlayerFromCharacter(model) and model:IsDescendantOf(workspace) then
                local _, hrp, head = getParts(model)
                if hrp and head and not (cfg.botSkipAnch and hrp.Anchored) then
                    local e = mkEnt(model, true, model, hum, hrp, head)
                    e.gen = entGen
                    e.name = string.sub(model.Name, 1, 18)
                    if now - e.ffT > 0.25 then
                        e.ffT = now
                        e.ff = model:FindFirstChildOfClass("ForceField") ~= nil
                    end
                end
            end
        end
    end
    local n = 0
    for k, e in pairs(ents) do
        if e.gen ~= entGen then
            ents[k] = nil
            destroyEsp(k)
        else
            n = n + 1
            entList[n] = e
            entChars[e.char] = true
            e.dist = (e.hrp.Position - camPos).Magnitude
        end
    end
    for i = n + 1, #entList do entList[i] = nil end
    entN = n
end
local function byDist(a, b) return a.dist < b.dist end

-- ============ персонаж / мир ============
local flyVel, flyUp, flyDown, aimHeld = Vector3.zero, false, false, false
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
local origGrav, gravApplied = workspace.Gravity, false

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
do
local recoilBackup = {}
local function scanTool(tool)
    for _, d in ipairs(tool:GetDescendants()) do
        if d:IsA("NumberValue") or d:IsA("IntValue") then
            local n = d.Name:lower()
            if n:find("recoil") or n:find("spread") then
                local ov = d.Value
                recoilBackup[#recoilBackup + 1] = function() d.Value = ov end
                d.Value = 0
            end
        end
    end
    for k, v in pairs(tool:GetAttributes()) do
        local n = tostring(k):lower()
        if type(v) == "number" and (n:find("recoil") or n:find("spread")) then
            recoilBackup[#recoilBackup + 1] = function() tool:SetAttribute(k, v) end
            tool:SetAttribute(k, 0)
        end
    end
end
scanRecoil = function()
    if lp.Character then
        for _, t in ipairs(lp.Character:GetChildren()) do if t:IsA("Tool") then pcall(scanTool, t) end end
    end
    local bp = lp:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then pcall(scanTool, t) end end
    end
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
end

local function fpsBoost()
    task.spawn(function()
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        Lighting.GlobalShadows = false
        local i = 0
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire")
                or d:IsA("Sparkles") or d:IsA("Beam") then
                pcall(function() d.Enabled = false end)
            end
            i = i + 1
            if i % 400 == 0 then task.wait() end
        end
        notify("FPS boost готов")
    end)
end

-- ============ v17: графика + вращение (движок) ============
local EXT = {}
do
local TINTS = {
    ["Нет"] = C(255, 255, 255), ["Тёплый"] = C(255, 225, 190), ["Холодный"] = C(190, 220, 255),
    ["Матрица"] = C(170, 255, 200), ["Закат"] = C(255, 190, 160),
}
EXT.presets = {
    ["Низкая"] = { gfxQuality = 1, gfxShadows = false, gfxBloom = 0, gfxBloomSize = 24, gfxRays = 0, gfxBlur = 0, gfxSat = 0, gfxContrast = 0, gfxBright = 2, gfxExposure = 0, gfxAmb = 0, gfxRefl = 0, gfxTint = "Нет" },
    ["Ультра"] = { gfxQuality = 21, gfxShadows = true, gfxBloom = 8, gfxBloomSize = 30, gfxRays = 15, gfxBlur = 0, gfxSat = 15, gfxContrast = 10, gfxBright = 3, gfxExposure = 2, gfxAmb = 0, gfxRefl = 100, gfxTint = "Нет" },
    ["Кино"] = { gfxQuality = 21, gfxShadows = true, gfxBloom = 12, gfxBloomSize = 40, gfxRays = 10, gfxBlur = 0, gfxSat = -15, gfxContrast = 25, gfxBright = 2, gfxExposure = -3, gfxAmb = 0, gfxRefl = 100, gfxTint = "Тёплый" },
    ["Мульт"] = { gfxQuality = 15, gfxShadows = true, gfxBloom = 4, gfxBloomSize = 24, gfxRays = 5, gfxBlur = 0, gfxSat = 60, gfxContrast = 15, gfxBright = 2.5, gfxExposure = 0, gfxAmb = 0, gfxRefl = 50, gfxTint = "Нет" },
    ["Ч/Б"] = { gfxQuality = 10, gfxShadows = true, gfxBloom = 0, gfxBloomSize = 24, gfxRays = 0, gfxBlur = 0, gfxSat = -100, gfxContrast = 20, gfxBright = 2, gfxExposure = 0, gfxAmb = 0, gfxRefl = 100, gfxTint = "Нет" },
    ["Ночь"] = { gfxQuality = 15, gfxShadows = true, gfxBloom = 6, gfxBloomSize = 30, gfxRays = 0, gfxBlur = 0, gfxSat = -10, gfxContrast = 10, gfxBright = 1, gfxExposure = -10, gfxAmb = 40, gfxRefl = 100, gfxTint = "Холодный" },
}
local gfxFx, gfxOrig, gfxQL, gfxLastQ, gfxLastT = nil, nil, nil, nil, 0
local GFX_KEYS = { "Brightness", "GlobalShadows", "ExposureCompensation", "Ambient", "OutdoorAmbient",
    "FogEnd", "FogStart", "EnvironmentSpecularScale", "EnvironmentDiffuseScale" }

EXT.gfxRestore = function()
    if gfxOrig then
        for k, v in pairs(gfxOrig) do pcall(function() Lighting[k] = v end) end
        gfxOrig = nil
    end
    if gfxFx then
        for _, f in pairs(gfxFx) do pcall(function() f:Destroy() end) end
        gfxFx = nil
    end
    if gfxQL then
        pcall(function() settings().Rendering.QualityLevel = gfxQL end)
        gfxQL, gfxLastQ = nil, nil
    end
end

EXT.gfxStep = function(now)
    if now - gfxLastT < 0.25 then return end
    gfxLastT = now
    if not cfg.gfx then
        if gfxOrig or gfxFx then EXT.gfxRestore() end
        return
    end
    if not gfxOrig then
        gfxOrig = {}
        for _, k in ipairs(GFX_KEYS) do pcall(function() gfxOrig[k] = Lighting[k] end) end
    end
    if not gfxFx then
        gfxFx = {
            cc = new("ColorCorrectionEffect", { Name = rname(6) }, Lighting),
            bloom = new("BloomEffect", { Name = rname(6), Threshold = 0.9 }, Lighting),
            blur = new("BlurEffect", { Name = rname(6), Size = 0 }, Lighting),
            rays = new("SunRaysEffect", { Name = rname(6), Spread = 0.6 }, Lighting),
        }
    end
    Lighting.Brightness = cfg.gfxBright
    Lighting.ExposureCompensation = cfg.gfxExposure / 10
    Lighting.GlobalShadows = cfg.gfxShadows
    pcall(function()
        Lighting.EnvironmentSpecularScale = cfg.gfxRefl / 100
        Lighting.EnvironmentDiffuseScale = cfg.gfxRefl / 100
    end)
    if cfg.gfxAmb > 0 then
        local a = C(cfg.gfxAmb, cfg.gfxAmb, cfg.gfxAmb)
        Lighting.Ambient, Lighting.OutdoorAmbient = a, a
    elseif gfxOrig.Ambient then
        Lighting.Ambient, Lighting.OutdoorAmbient = gfxOrig.Ambient, gfxOrig.OutdoorAmbient
    end
    if cfg.gfxNoFog then
        Lighting.FogEnd = 1e9
    elseif gfxOrig.FogEnd then
        Lighting.FogEnd = gfxOrig.FogEnd
    end
    local fx = gfxFx
    fx.cc.Saturation = cfg.gfxSat / 100
    fx.cc.Contrast = cfg.gfxContrast / 100
    fx.cc.TintColor = TINTS[cfg.gfxTint] or WHITE
    fx.bloom.Intensity = cfg.gfxBloom / 10
    fx.bloom.Size = cfg.gfxBloomSize
    fx.blur.Size = cfg.gfxBlur
    fx.rays.Intensity = cfg.gfxRays / 100
    if cfg.gfxQuality ~= gfxLastQ then
        gfxLastQ = cfg.gfxQuality
        pcall(function()
            if not gfxQL then gfxQL = settings().Rendering.QualityLevel end
            settings().Rendering.QualityLevel = Enum.QualityLevel:FromValue(cfg.gfxQuality)
        end)
    end
end

local spinCur, spinAcc, spinWas = 0, 0, false
EXT.spinStep = function(hum, hrp, dt, now)
    if not cfg.spin then
        if spinWas then
            spinWas, spinCur, spinAcc = false, 0, 0
            hum.AutoRotate = true
        end
        return
    end
    spinWas = true
    hum.AutoRotate = false
    local dir = cfg.spinDir == "Влево" and -1 or 1
    if cfg.spinDir == "Туда-сюда" then dir = math.sin(now * cfg.spinSwing) >= 0 and 1 or -1 end
    if cfg.spinRamp then
        spinCur = spinCur + (cfg.spinSpeed - spinCur) * (1 - math.exp(-dt * 6))
    else
        spinCur = cfg.spinSpeed
    end
    local deg = spinCur * dt * dir
    if cfg.spinMode == "Рывками" then
        spinAcc = spinAcc + deg
        if math.abs(spinAcc) < cfg.spinStep then return end
        deg, spinAcc = spinAcc, 0
    end
    local r = math.rad(deg)
    local ax = cfg.spinAxis
    local rot
    if ax == "X (сальто)" then rot = CFrame.Angles(r, 0, 0)
    elseif ax == "Z (бочка)" then rot = CFrame.Angles(0, 0, r)
    elseif ax == "Все оси" then rot = CFrame.Angles(r, r * 0.7, r * 0.4)
    else rot = CFrame.Angles(0, r, 0) end
    hrp.CFrame = hrp.CFrame * rot
    hrp.AssemblyAngularVelocity = Vector3.zero
end
end
local function refreshAll() for _, f in ipairs(renderers) do pcall(f) end end

-- ============ вкладки + элементы + страницы ============
do
local TP = 34
local sidebar = new("Frame", {
    Size = UDim2.fromOffset(110, H - 70), Position = UDim2.fromOffset(10, 64), BackgroundTransparency = 1, ZIndex = 2,
}, shell)
local content = new("Frame", {
    Size = UDim2.fromOffset(W - 142, H - 70), Position = UDim2.fromOffset(128, 62),
    BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2,
}, shell)
UI.sidebar, UI.content = sidebar, content
local tabInd = new("Frame", { Size = UDim2.fromOffset(3, 20), Position = UDim2.fromOffset(0, 5), BorderSizePixel = 0, ZIndex = 6 }, sidebar)
bind(tabInd, "BackgroundColor3")
local tabs, tabCount, curTab = {}, 0, nil

local function popRows(page)
    local list = {}
    for _, ch in ipairs(page:GetChildren()) do
        local s = ch:FindFirstChild("pop")
        if s and s:IsA("UIScale") then list[#list + 1] = { s, ch.LayoutOrder } end
    end
    table.sort(list, function(a, b) return a[2] < b[2] end)
    for i, it in ipairs(list) do
        local s = it[1]
        s.Scale = 0.55
        task.delay(math.min(i, 14) * 0.022, function()
            if s.Parent then tw(s, 0.28, { Scale = 1 }, Enum.EasingStyle.Back) end
        end)
    end
end

local function selectTab(name, silent)
    curTab = name
    for n, t in pairs(tabs) do
        local on = n == name
        t.page.Visible = on
        tw(t.btn, 0.15, { BackgroundTransparency = on and 0.3 or 1 })
        t.btn.TextColor3 = on and TEXT or MUTED
        t.btn.Text = (on and "> " or "  ") .. n
        if on then
            tw(tabInd, 0.22, { Position = UDim2.fromOffset(0, (t.idx - 1) * TP + 5) }, Enum.EasingStyle.Quint)
            t.page.CanvasPosition = Vector2.zero
            if not silent then
                t.page.Position = UDim2.fromOffset(16, 0)
                tw(t.page, 0.28, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
                popRows(t.page)
            end
        end
    end
    if not silent then sfx(SND.click, 0.3, 1.3) end
end
local function addTab(name)
    tabCount = tabCount + 1
    local page = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
        CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
        ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 2,
    }, content)
    bind(page, "ScrollBarImageColor3")
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    new("UIPadding", { PaddingRight = UDim.new(0, 8), PaddingBottom = UDim.new(0, 10) }, page)
    local b = new("TextButton", {
        Size = UDim2.new(1, -8, 0, 30), Position = UDim2.fromOffset(8, (tabCount - 1) * TP),
        BackgroundColor3 = PANEL2, BackgroundTransparency = 1, Text = "  " .. name, TextColor3 = MUTED,
        Font = FONT, TextSize = 12, AutoButtonColor = false, BorderSizePixel = 0, ZIndex = 4,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, sidebar)
    new("UIPadding", { PaddingLeft = UDim.new(0, 8) }, b)
    corner(b, 3)
    tabs[name] = { btn = b, page = page, idx = tabCount }
    connect(b.Activated, function() selectTab(name) end)
    return page
end

-- ===== элементы =====
local orderN = 0
local function nxt() orderN = orderN + 1 return orderN end
local function addPop(o) new("UIScale", { Name = "pop" }, o) end

local function addSection(page, text)
    local l = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "// " .. text, Font = FONTB,
        TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nxt(), ZIndex = 2,
    }, page)
    new("UIPadding", { PaddingLeft = UDim.new(0, 4), PaddingTop = UDim.new(0, 4) }, l)
    bind(l, "TextColor3")
    addPop(l)
end
local function rowFrame(page, h)
    local r = new("Frame", {
        Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = PANEL, BackgroundTransparency = 0.2,
        BorderSizePixel = 0, LayoutOrder = nxt(), ZIndex = 2,
    }, page)
    corner(r, 3)
    local st = new("UIStroke", { Thickness = 1, Color = PANEL2, Transparency = 0.1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, r)
    addPop(r)
    return r, st
end
local function flash(st)
    st.Color = accent
    tw(st, 0.4, { Color = PANEL2 })
end
local function rowLabel(r, text, w, h)
    return new("TextLabel", {
        Size = UDim2.new(1, -(w or 70), 0, h or 30), Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1, Text = text, TextColor3 = DIM, Font = FONT,
        TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3,
    }, r)
end
local function hitBtn(r)
    return new("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 6, AutoButtonColor = false,
    }, r)
end

local function addToggle(page, text, key, cb)
    local r, st = rowFrame(page, 30)
    local strip = new("Frame", {
        Size = UDim2.fromOffset(3, 16), Position = UDim2.new(0, 0, 0.5, -8), BorderSizePixel = 0,
        BackgroundTransparency = 1, ZIndex = 4,
    }, r)
    bind(strip, "BackgroundColor3")
    local lab = rowLabel(r, text, 60)
    local pill = new("Frame", {
        Size = UDim2.fromOffset(34, 16), Position = UDim2.new(1, -44, 0.5, -8), BackgroundColor3 = OFF,
        BorderSizePixel = 0, ZIndex = 3,
    }, r)
    corner(pill, 3)
    local pst = new("UIStroke", { Thickness = 1, Color = MUTED, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, pill)
    local knob = new("Frame", {
        Size = UDim2.fromOffset(10, 10), Position = UDim2.new(0, 3, 0.5, -5), BackgroundColor3 = DIM,
        BorderSizePixel = 0, ZIndex = 4,
    }, pill)
    corner(knob, 2)
    local function render()
        local on = cfg[key]
        tw(pill, 0.18, { BackgroundColor3 = on and accent2 or OFF })
        tw(pst, 0.18, { Color = on and accent or MUTED })
        tw(knob, 0.18, {
            Position = on and UDim2.new(1, -13, 0.5, -5) or UDim2.new(0, 3, 0.5, -5),
            BackgroundColor3 = on and accent or DIM,
        }, Enum.EasingStyle.Back)
        tw(strip, 0.18, { BackgroundTransparency = on and 0 or 1 })
        lab.TextColor3 = on and TEXT or DIM
    end
    renderers[#renderers + 1] = render
    local hit = hitBtn(r)
    connect(hit.Activated, function()
        cfg[key] = not cfg[key]
        render()
        flash(st)
        sfx(SND.sw, 0.4, cfg[key] and 1.25 or 0.85)
        if cb then pcall(cb, cfg[key]) end
        notify(text .. ": " .. (cfg[key] and "ON" or "OFF"))
    end)
    render()
end

local function addSlider(page, text, key, min, max, step, suffix, cb)
    step = step or 1
    local r = rowFrame(page, 40)
    rowLabel(r, text, 90, 20)
    local chipF = new("Frame", {
        Size = UDim2.fromOffset(62, 16), Position = UDim2.new(1, -72, 0, 3), BackgroundColor3 = PANEL2,
        BorderSizePixel = 0, ZIndex = 3,
    }, r)
    corner(chipF, 3)
    local val = new("TextLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONTB, TextSize = 10, ZIndex = 4,
    }, chipF)
    bind(val, "TextColor3")
    local hit = new("Frame", {
        Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 20), BackgroundTransparency = 1, Active = true, ZIndex = 3,
    }, r)
    local bar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 0.5, -2), BackgroundColor3 = OFF, BorderSizePixel = 0, ZIndex = 3,
    }, hit)
    local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, BackgroundColor3 = WHITE, ZIndex = 4 }, bar)
    bindGrad(new("UIGradient", {}, fill))
    local thumb = new("Frame", {
        Size = UDim2.fromOffset(8, 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = BG, BorderSizePixel = 0, ZIndex = 5,
    }, bar)
    local ts = new("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, thumb)
    bind(ts, "Color")
    local function refresh()
        local p = (cfg[key] - min) / (max - min)
        fill.Size = UDim2.fromScale(p, 1)
        thumb.Position = UDim2.fromScale(p, 0.5)
        val.Text = tostring(cfg[key]) .. (suffix or "")
    end
    local dragging, curInput, lastV = false, nil, nil
    local function setX(x)
        local rel = math.clamp((x - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1), 0, 1)
        local v = min + (max - min) * rel
        cfg[key] = math.clamp(math.floor(v / step + 0.5) * step, min, max)
        if cfg[key] ~= lastV then
            lastV = cfg[key]
            sfx(SND.click, 0.08, 1.8 + rel)
            if cb then pcall(cb, cfg[key]) end
        end
        refresh()
    end
    connect(hit.InputBegan, function(i)
        if isPointer(i) then
            dragging, curInput = true, i
            page.ScrollingEnabled = false
            tw(thumb, 0.1, { Size = UDim2.fromOffset(10, 16) })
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
            tw(thumb, 0.1, { Size = UDim2.fromOffset(8, 12) })
        end
    end)
    renderers[#renderers + 1] = refresh
    refresh()
end

local function addCycle(page, text, key, options, cb)
    local r, st = rowFrame(page, 30)
    rowLabel(r, text, 130)
    local chipF = new("Frame", {
        Size = UDim2.fromOffset(112, 20), Position = UDim2.new(1, -122, 0.5, -10), BackgroundColor3 = PANEL2,
        BorderSizePixel = 0, ZIndex = 3,
    }, r)
    corner(chipF, 3)
    local chipT = new("TextLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "< " .. cfg[key] .. " >",
        Font = FONT, TextSize = 10, ZIndex = 4,
    }, chipF)
    bind(chipT, "TextColor3")
    renderers[#renderers + 1] = function() chipT.Text = "< " .. cfg[key] .. " >" end
    local hit = hitBtn(r)
    connect(hit.Activated, function()
        local idx = table.find(options, cfg[key]) or 0
        cfg[key] = options[idx % #options + 1]
        chipT.Text = "< " .. cfg[key] .. " >"
        flash(st)
        sfx(SND.click, 0.3, 1.1)
        if cb then pcall(cb, cfg[key]) end
    end)
end

local function addButton(page, text, cb, danger)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 28), Text = "[ " .. text .. " ]", Font = FONTB, TextSize = 12,
        AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = danger and C(200, 30, 50) or WHITE,
        TextColor3 = danger and WHITE or BG, LayoutOrder = nxt(), ZIndex = 3,
    }, page)
    corner(b, 3)
    addPop(b)
    if danger then
        new("UIGradient", { Rotation = 0, Color = ColorSequence.new(C(230, 40, 65), C(130, 20, 50)) }, b)
    else
        bindGrad(new("UIGradient", { Rotation = 0 }, b))
    end
    connect(b.Activated, function()
        b.BackgroundTransparency = 0.5
        tw(b, 0.3, { BackgroundTransparency = 0 })
        sfx(SND.sw, 0.4, 1)
        pcall(cb)
    end)
end
local function addInfo(page, text, h)
    local l = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, h or 36), BackgroundTransparency = 1, TextWrapped = true, LayoutOrder = nxt(),
        Text = text, TextColor3 = MUTED, Font = FONT, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2,
    }, page)
    addPop(l)
end

-- ===== страницы =====
local aimPage = addTab("Прицел")
local espPage = addTab("Визуал")
local plrPage = addTab("Игрок")
local fightPage = addTab("Бой")
local miscPage = addTab("Разное")
local setPage = addTab("Опции")

addSection(aimPage, "AIMBOT (игроки + боты)")
addToggle(aimPage, "Аимбот", "aim")
addCycle(aimPage, "Метод", "aimMethod", OPT.method)
addCycle(aimPage, "Центр прицела", "aimCenter", OPT.center)
addCycle(aimPage, "Часть тела", "aimPart", OPT.part)
addCycle(aimPage, "Приоритет", "aimPriority", OPT.prio)
addCycle(aimPage, "Активация", "aimTrigger", OPT.trig)
addSection(aimPage, "PRECISION")
addSlider(aimPage, "Радиус FOV", "fov", 40, 700, 5, "px")
addSlider(aimPage, "Шанс попадания", "hitChance", 10, 100, 5, "%")
addSlider(aimPage, "Плавность", "smooth", 1, 20, 1, "")
addSlider(aimPage, "Упреждение", "predict", 0, 30, 1, "")
addToggle(aimPage, "Авто-упреждение по пингу", "autoPredict")
addSlider(aimPage, "Поправка по высоте", "aimOffY", -30, 30, 1, " x0.1")
addSlider(aimPage, "Дальность аима", "aimDist", 100, 4000, 50, "м")
addSlider(aimPage, "Дрожь", "humanize", 0, 10, 1, "")
addToggle(aimPage, "Случайная точка в голове", "headRand")
addToggle(aimPage, "Спуф ремоутов (FireServer)", "remoteSpoof")
addSection(aimPage, "ПОПАДАНИЕ")
addToggle(aimPage, "Пули в цель во всех режимах", "bulletFix")
addToggle(aimPage, "Резкий доворот при стрельбе", "fireSnap")
addSection(aimPage, "CHECKS")
addToggle(aimPage, "Не целиться в своих", "aimTeam")
addToggle(aimPage, "Проверка стен (выкл = сквозь)", "aimWall")
addToggle(aimPage, "Залипание на цели", "sticky")
addToggle(aimPage, "Пропускать с щитом", "skipFF")
addToggle(aimPage, "Круг FOV", "showFov")
addToggle(aimPage, "Маркер цели", "showLock")
addInfo(aimPage, "Аим и ESP видят и игроков, и ботов. «Часть тела» теперь точная: Голова бьёт в голову, Торс в торс. Для стрельбы сквозь стены: «Проверка стен» выкл + «Пули в цель во всех режимах» вкл. Поправку по высоте, упреждение и дрожь держи на 0, иначе точка уезжает от выбранной части.", 78)

addSection(espPage, "ESP (игроки + боты)")
addToggle(espPage, "Включить ESP", "esp")
addToggle(espPage, "Рамка", "box")
addCycle(espPage, "Стиль рамки", "boxStyle", OPT.boxStyle)
addToggle(espPage, "Подсветка (чамсы)", "chams")
addToggle(espPage, "Имя", "names")
addToggle(espPage, "Полоска здоровья", "health")
addToggle(espPage, "Здоровье числом", "hpText")
addToggle(espPage, "Дистанция", "dist")
addToggle(espPage, "Оружие в руках", "tool")
addToggle(espPage, "Точка на голове", "headDot")
addToggle(espPage, "Линии к целям", "tracers")
addCycle(espPage, "Начало линий", "tracerFrom", OPT.tracer)
addToggle(espPage, "Скрывать союзников", "espTeam")
addSlider(espPage, "Дальность ESP", "espDist", 100, 6000, 50, "м")
addSlider(espPage, "Толщина линий", "lineW", 1, 4, 1, "px")
addSlider(espPage, "Размер ника", "espNameSize", 2, 14, 1, "")
addSlider(espPage, "Размер дист/HP/оружие", "espInfoSize", 2, 14, 1, "")
addSection(espPage, "2D LAYER")
addCycle(espPage, "Коррекция координат", "espCoord", OPT.coord)
addSlider(espPage, "Сдвиг по X", "espOffX", -150, 150, 1, "px")
addSlider(espPage, "Сдвиг по Y", "espOffY", -150, 150, 1, "px")
addInfo(espPage, "«Авто» = без сдвига (верно почти везде). Если уехали линии — попробуй +Inset или -Inset, либо подвинь ползунками.", 44)
addSection(espPage, "RADAR / WORLD")
addToggle(espPage, "Мини-радар", "radar")
addSlider(espPage, "Дальность радара", "radarRange", 50, 800, 10, "м")
addToggle(espPage, "Яркий свет", "fullbright", function(on) if not on then fullbrightStep(false) end end)

addSection(plrPage, "MOVEMENT")
addToggle(plrPage, "Полёт", "fly", function(on) if not on then flyVel = Vector3.zero end end)
addSlider(plrPage, "Скорость полёта", "flySpeed", 20, 1000, 10, "")
addToggle(plrPage, "Ноклип", "noclip")
addToggle(plrPage, "Скорость бега", "speedOn", function(on) if not on then resetChar() end end)
addCycle(plrPage, "Режим скорости", "speedMode", OPT.speed, function() resetChar() end)
addSlider(plrPage, "Значение скорости", "speed", 16, 500, 2, "")
addToggle(plrPage, "Сила прыжка", "jumpOn", function(on) if not on then resetChar() end end)
addSlider(plrPage, "Значение прыжка", "jump", 50, 10000, 50, "")
addToggle(plrPage, "Бесконечный прыжок", "infjump")
addToggle(plrPage, "Авто-прыжок (бхоп)", "bhop")
addSection(plrPage, "WORLD / CAMERA")
addToggle(plrPage, "Своя гравитация", "gravOn")
addSlider(plrPage, "Значение гравитации", "grav", 10, 300, 5, "")
addToggle(plrPage, "Свой FOV камеры", "fovOn", function(on)
    if not on and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = 70 end
end)
addSlider(plrPage, "Значение FOV", "fovVal", 40, 120, 1, "")

addSection(fightPage, "WEAPON")
addToggle(fightPage, "Без отдачи и разброса", "noRecoil", function(on)
    if on then scanRecoil() else restoreRecoil() end
end)
addSection(fightPage, "HITBOX")
addToggle(fightPage, "Увеличить хитбоксы", "hitbox")
addSlider(fightPage, "Размер хитбокса", "hitSize", 2, 25, 1, "")

-- ===== РАЗНОЕ =====
addSection(miscPage, "ГРАФИКА (в игре)")
addToggle(miscPage, "Включить свою графику", "gfx")
addCycle(miscPage, "Пресет", "gfxPreset", OPT.gfxPreset, function(v)
    local p = EXT.presets[v]
    if p then
        for k, val in pairs(p) do cfg[k] = val end
        cfg.gfx = true
        refreshAll()
    end
end)
addSlider(miscPage, "Качество рендера", "gfxQuality", 1, 21, 1, "")
addSlider(miscPage, "Яркость", "gfxBright", 0, 10, 0.5, "")
addSlider(miscPage, "Экспозиция", "gfxExposure", -30, 30, 1, " x0.1")
addSlider(miscPage, "Свет в тенях", "gfxAmb", 0, 200, 5, "")
addSlider(miscPage, "Насыщенность", "gfxSat", -100, 100, 5, "%")
addSlider(miscPage, "Контраст", "gfxContrast", -100, 100, 5, "%")
addCycle(miscPage, "Цветовой оттенок", "gfxTint", OPT.gfxTint)
addSlider(miscPage, "Свечение (bloom)", "gfxBloom", 0, 30, 1, " x0.1")
addSlider(miscPage, "Размер свечения", "gfxBloomSize", 0, 56, 2, "")
addSlider(miscPage, "Размытие", "gfxBlur", 0, 40, 1, "")
addSlider(miscPage, "Лучи солнца", "gfxRays", 0, 100, 5, "%")
addSlider(miscPage, "Отражения", "gfxRefl", 0, 100, 5, "%")
addToggle(miscPage, "Тени", "gfxShadows")
addToggle(miscPage, "Убрать туман", "gfxNoFog")
addButton(miscPage, "Сбросить графику", function()
    cfg.gfx = false
    EXT.gfxRestore()
    refreshAll()
end)
addSection(miscPage, "ВРАЩЕНИЕ")
addToggle(miscPage, "Крутиться", "spin")
addSlider(miscPage, "Скорость", "spinSpeed", 30, 5000, 10, "°/с")
addCycle(miscPage, "Ось", "spinAxis", OPT.spinAxis)
addCycle(miscPage, "Направление", "spinDir", OPT.spinDir)
addSlider(miscPage, "Период туда-сюда", "spinSwing", 1, 10, 1, "")
addCycle(miscPage, "Режим", "spinMode", OPT.spinMode)
addSlider(miscPage, "Шаг рывка", "spinStep", 15, 180, 5, "°")
addToggle(miscPage, "Плавный разгон", "spinRamp")
addInfo(miscPage, "Графика конфликтует с «Яркий свет» (оба пишут в Lighting) — пока включена своя графика, яркий свет не работает. Пресет сам включает графику, дальше можно подкрутить ползунки.", 56)

addSection(setPage, "INTERFACE")
addCycle(setPage, "Тема", "theme", themeNames, function(v) setAccent(THEMES[v]) end)
addSlider(setPage, "Размер меню", "uiScale", 50, 140, 5, "%", function()
    if isOpen then uiScale.Scale = baseScale * (cfg.uiScale / 100) end
end)
addToggle(setPage, "Звуки интерфейса", "sound")
addToggle(setPage, "Матричный дождь", "rain", function(on) UI.rainLayer.Visible = on end)
addToggle(setPage, "Скан-линия и CRT", "scanFx", function(on) UI.scanFx.Visible = on UI.crt.Visible = on end)
addToggle(setPage, "Частицы на фоне", "particles", function(on) UI.fxLayer.Visible = on end)
addSection(setPage, "SYSTEM")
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
addInfo(setPage, "Голова робота — открыть/закрыть меню (её можно таскать). ПК: RightShift или L. Активация «Кнопка» — экранная кнопка ЦЕЛЬ.", 44)
addButton(setPage, "Выгрузить скрипт", function() if env.LeoHubUnload then env.LeoHubUnload() end end, true)
selectTab("Прицел", true)
end

-- экранные кнопки (телефон)
local function holdBtn(text, y, setter)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(60, 52), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, y),
        BackgroundColor3 = BG, BackgroundTransparency = 0.15, Text = text, TextColor3 = TEXT,
        Font = FONTB, TextSize = 12, AutoButtonColor = false, Visible = false, BorderSizePixel = 0, ZIndex = 15,
    }, gui)
    corner(b, 4)
    local s = new("UIStroke", { Thickness = 1.5, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
    bind(s, "Color")
    connect(b.InputBegan, function(i) if isPointer(i) then setter(true) sfx(SND.click, 0.3, 1.5) end end)
    connect(b.InputEnded, function(i) if isPointer(i) then setter(false) end end)
    return b
end
local upBtn = holdBtn("ВВЕРХ", -80, function(v) flyUp = v end)
local dnBtn = holdBtn("ВНИЗ", -20, function(v) flyDown = v end)
local aimBtn = holdBtn("ЦЕЛЬ", 40, function(v) aimHeld = v end)

connect(UIS.InputBegan, function(i, gpe)
    if gpe then return end
    if i.KeyCode == Enum.KeyCode.RightShift or i.KeyCode == Enum.KeyCode.L then setOpen(not isOpen) end
end)

-- ============ 2D-слой (линии, FOV-круг) ============
local espLayer = new("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.new(), BackgroundTransparency = 1, ZIndex = 1 }, gui)
local eo = { x = 0, y = 0 }
local guiInsetC = Vector2.zero
local insetT = 0
local function calcOffset(now)
    if now - insetT > 1 then
        insetT = now
        local ok, ins = pcall(function() return GuiService:GetGuiInset() end)
        if ok and ins then guiInsetC = ins end
    end
    local m = cfg.espCoord
    local bx, by = 0, 0
    if m == "+Inset" then bx, by = guiInsetC.X, guiInsetC.Y
    elseif m == "-Inset" then bx, by = -guiInsetC.X, -guiInsetC.Y end
    local lpos = espLayer.AbsolutePosition
    eo.x, eo.y = bx + cfg.espOffX - lpos.X, by + cfg.espOffY - lpos.Y
end
local function setText(l, s) if l.Text ~= s then l.Text = s end end
local function sp(o, k, v) if o[k] ~= v then o[k] = v end end
local function setLine(f, a, b, th)
    local off = Vector2.new(eo.x, eo.y)
    a, b = a + off, b + off
    local d = b - a
    f.Size = UDim2.fromOffset(math.max(d.Magnitude, 1), th or 1)
    f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
    f.Rotation = math.deg(math.atan2(d.Y, d.X))
end

local fovCircle = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(320, 320), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
}, espLayer)
new("UICorner", { CornerRadius = UDim.new(0.5, 0) }, fovCircle)
local fovStroke = new("UIStroke", {
    Thickness = 2, Transparency = 0.3, Color = WHITE, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
}, fovCircle)
local fovGrad = new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, C(255, 0, 0)), ColorSequenceKeypoint.new(0.17, C(255, 255, 0)),
        ColorSequenceKeypoint.new(0.33, C(0, 255, 0)), ColorSequenceKeypoint.new(0.5, C(0, 255, 255)),
        ColorSequenceKeypoint.new(0.67, C(0, 0, 255)), ColorSequenceKeypoint.new(0.83, C(255, 0, 255)),
        ColorSequenceKeypoint.new(1, C(255, 0, 0)),
    }),
}, fovStroke)
local fovDot = new("Frame", {
    Size = UDim2.fromOffset(2, 2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BorderSizePixel = 0, BackgroundTransparency = 0.3, Visible = false, BackgroundColor3 = WHITE,
}, espLayer)

local lockBB = new("BillboardGui", {
    Name = rname(6), AlwaysOnTop = true, Size = UDim2.fromOffset(14, 14), LightInfluence = 0,
    ResetOnSpawn = false, Enabled = false, Active = false,
}, espFolder)
do
local lockRing = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
}, lockBB)
corner(lockRing, 999)
new("UIStroke", { Thickness = 1.5, Color = C(255, 60, 70) }, lockRing)
new("Frame", {
    Size = UDim2.fromOffset(2, 2), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = C(255, 60, 70), BorderSizePixel = 0,
}, lockBB)
end

-- ============ BILLBOARD ESP ============
local function makeEsp(e)
    local o = { hp = 1, toolT = 0, tool = "", yt = e.yt, yb = e.yb, ar = e.ar }
    o.bb = new("BillboardGui", {
        Name = rname(6), AlwaysOnTop = true, Size = UDim2.fromScale(2.6, 6), LightInfluence = 0,
        ResetOnSpawn = false, Enabled = false, Active = false,
    }, espFolder)
    o.full = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, o.bb)
    o.fullStroke = new("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o.full)
    o.hBars, o.vBars = {}, {}
    for _, c in ipairs({ { 0, 0 }, { 1, 0 }, { 0, 1 }, { 1, 1 } }) do
        local sx, sy = c[1], c[2]
        local hb = new("Frame", {
            Size = UDim2.new(0.34, 0, 0, 2), AnchorPoint = Vector2.new(sx, sy), Position = UDim2.fromScale(sx, sy),
            BorderSizePixel = 0,
        }, o.bb)
        local vb = new("Frame", {
            Size = UDim2.new(0, 2, 0.22, 0), AnchorPoint = Vector2.new(sx, sy), Position = UDim2.fromScale(sx, sy),
            BorderSizePixel = 0,
        }, o.bb)
        new("UIStroke", { Thickness = 1, Color = BLACK, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, hb)
        new("UIStroke", { Thickness = 1, Color = BLACK, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, vb)
        o.hBars[#o.hBars + 1] = hb
        o.vBars[#o.vBars + 1] = vb
    end
    o.hpBack = new("Frame", {
        Size = UDim2.new(0, 4, 1, 0), Position = UDim2.new(0, -8, 0, 0), BackgroundColor3 = BLACK,
        BackgroundTransparency = 0.35, BorderSizePixel = 0,
    }, o.bb)
    o.hpFill = new("Frame", {
        Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BorderSizePixel = 0,
    }, o.hpBack)
    o.top = new("BillboardGui", {
        Name = rname(6), AlwaysOnTop = true, Size = UDim2.fromOffset(240, 12), SizeOffset = Vector2.new(0, 0.5),
        LightInfluence = 0, ResetOnSpawn = false, Enabled = false, Active = false,
    }, espFolder)
    o.nameL = new("TextLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, TextSize = cfg.espNameSize,
        TextStrokeTransparency = 0.3, TextStrokeColor3 = BLACK, TextYAlignment = Enum.TextYAlignment.Bottom,
    }, o.top)
    o.bot = new("BillboardGui", {
        Name = rname(6), AlwaysOnTop = true, Size = UDim2.fromOffset(240, 16), SizeOffset = Vector2.new(0, -0.5),
        LightInfluence = 0, ResetOnSpawn = false, Enabled = false, Active = false,
    }, espFolder)
    o.infoL = new("TextLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = FONT, TextSize = cfg.espInfoSize,
        TextStrokeTransparency = 0.2, TextStrokeColor3 = BLACK, TextColor3 = C(236, 242, 250),
        TextYAlignment = Enum.TextYAlignment.Top,
    }, o.bot)
    o.dotG = new("BillboardGui", {
        Name = rname(6), AlwaysOnTop = true, Size = UDim2.fromOffset(8, 8), LightInfluence = 0,
        ResetOnSpawn = false, Enabled = false, Active = false,
    }, espFolder)
    o.dot = new("Frame", { Size = UDim2.fromScale(1, 1), BorderSizePixel = 0 }, o.dotG)
    new("UIStroke", { Thickness = 1, Color = BLACK, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o.dot)
    o.hl = new("Highlight", {
        FillTransparency = 0.65, OutlineTransparency = 0.2, DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Enabled = false,
    }, espFolder)
    o.tracer = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundTransparency = 0.45, Visible = false,
    }, espLayer)
    espObjs[e.key] = o
    return o
end
local function hideEsp(o)
    o.bb.Enabled = false
    o.top.Enabled = false
    o.bot.Enabled = false
    o.dotG.Enabled = false
    o.hl.Enabled = false
    o.tracer.Visible = false
end
destroyEsp = function(key)
    local o = espObjs[key]
    if o then
        for _, k in ipairs({ "bb", "top", "bot", "dotG", "hl", "tracer" }) do pcall(function() o[k]:Destroy() end) end
        espObjs[key] = nil
    end
end

local function drawEsp(e, cam, vp, lockKey, now)
    local o = espObjs[e.key]
    local hp, mhp = hpOf(e)
    local on = cfg.esp and e.hrp.Parent ~= nil and hp > 0 and not (cfg.espTeam and e.team) and e.dist <= cfg.espDist
    if not on then
        if o then hideEsp(o) end
        return
    end
    if now - e.mT > 0.3 then
        e.mT = now
        measure(e)
    end
    o = o or makeEsp(e)
    o.yt = o.yt + (e.yt - o.yt) * 0.25
    o.yb = o.yb + (e.yb - o.yb) * 0.25
    o.ar = o.ar + (e.ar - o.ar) * 0.25
    local yTop, yBot = o.yt + 0.2, o.yb - 0.15
    local height = math.max(yTop - yBot, 1)
    local center = (yTop + yBot) * 0.5
    local isLock = lockKey ~= nil and e.key == lockKey
    local col = isLock and C_LOCK or (e.bot and C_BOT or (e.team and C_TEAM or C_ENEMY))
    local th = cfg.lineW

    local bb = o.bb
    sp(bb, "Adornee", e.hrp)
    bb.Size = UDim2.fromScale(height * o.ar, height)
    bb.StudsOffsetWorldSpace = Vector3.new(0, center, 0)
    sp(bb, "MaxDistance", cfg.espDist)
    bb.Enabled = cfg.box or cfg.health
    local full = cfg.box and cfg.boxStyle == "Рамка"
    o.full.Visible = full
    o.fullStroke.Color = col
    o.fullStroke.Thickness = th
    local corners = cfg.box and cfg.boxStyle == "Углы"
    for i = 1, 4 do
        local hb, vb = o.hBars[i], o.vBars[i]
        hb.Visible, vb.Visible = corners, corners
        hb.BackgroundColor3, vb.BackgroundColor3 = col, col
        if hb.Size.Y.Offset ~= th then hb.Size = UDim2.new(0.34, 0, 0, th) end
        if vb.Size.X.Offset ~= th then vb.Size = UDim2.new(0, th, 0.22, 0) end
    end
    local p = math.clamp(hp / mhp, 0, 1)
    o.hp = o.hp + (p - o.hp) * 0.3
    o.hpBack.Visible = cfg.health
    if cfg.health then
        o.hpFill.Size = UDim2.fromScale(1, o.hp)
        o.hpFill.BackgroundColor3 = C(255, 60, 60):Lerp(C(80, 255, 120), o.hp)
    end

    o.top.Enabled = cfg.names
    if cfg.names then
        sp(o.top, "Adornee", e.hrp)
        sp(o.top, "MaxDistance", cfg.espDist)
        o.top.StudsOffsetWorldSpace = Vector3.new(0, yTop + 0.1, 0)
        setText(o.nameL, e.bot and ("[БОТ] " .. e.name) or e.name)
        sp(o.nameL, "TextSize", cfg.espNameSize)
        o.nameL.TextColor3 = col
    end

    local infoOn = cfg.dist or cfg.tool or cfg.hpText
    o.bot.Enabled = infoOn
    if infoOn then
        if cfg.tool and now - o.toolT > 0.5 then
            o.toolT = now
            local tl = e.char:FindFirstChildOfClass("Tool")
            o.tool = tl and tl.Name or ""
        end
        local s = cfg.dist and ("[" .. math.floor(e.dist) .. " м]") or ""
        if cfg.hpText then s = s .. (s ~= "" and " " or "") .. math.floor(hp) .. " HP" end
        if cfg.tool and o.tool ~= "" then s = s .. (s ~= "" and " " or "") .. o.tool end
        sp(o.bot, "Adornee", e.hrp)
        sp(o.bot, "MaxDistance", cfg.espDist)
        o.bot.StudsOffsetWorldSpace = Vector3.new(0, yBot - 0.1, 0)
        setText(o.infoL, s)
        sp(o.infoL, "TextSize", cfg.espInfoSize)
    end

    local head = e.head
    o.dotG.Enabled = cfg.headDot and head ~= nil
    if cfg.headDot and head then
        sp(o.dotG, "Adornee", head)
        sp(o.dotG, "MaxDistance", cfg.espDist)
        o.dot.BackgroundColor3 = col
    end

    local cham = cfg.chams and e.rank <= 31
    if cham then
        sp(o.hl, "Adornee", e.char)
        o.hl.FillColor = col
        o.hl.OutlineColor = WHITE
    end
    o.hl.Enabled = cham

    if cfg.tracers then
        local sp3 = cam:WorldToViewportPoint(e.hrp.Position + Vector3.new(0, o.yb, 0))
        if sp3.Z > 0 then
            o.tracer.Visible = true
            o.tracer.BackgroundColor3 = col
            local from = cfg.tracerFrom == "Центр" and Vector2.new(vp.X / 2, vp.Y / 2) or Vector2.new(vp.X / 2, vp.Y)
            setLine(o.tracer, from, Vector2.new(sp3.X, sp3.Y), th)
        else
            o.tracer.Visible = false
        end
    else
        o.tracer.Visible = false
    end
end

-- ============ радар ============
local updateRadar
do
local RAD = 60
local radar = new("Frame", {
    Size = UDim2.fromOffset(RAD * 2, RAD * 2), Position = UDim2.fromOffset(84, 64), BackgroundColor3 = BG,
    BackgroundTransparency = 0.25, BorderSizePixel = 0, Visible = false, Active = true, ZIndex = 8,
}, gui)
corner(radar, RAD)
local radarStroke = new("UIStroke", { Thickness = 1.5, Transparency = 0.2 }, radar)
bind(radarStroke, "Color")
local radarMe = new("Frame", {
    Size = UDim2.fromOffset(7, 7), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 9,
}, radar)
corner(radarMe, 4)
makeDrag(radar, radar)
local radarDots = {}
updateRadar = function(cam, lockKey)
    radar.Visible = cfg.radar
    if not cfg.radar then return end
    local camCF = cam.CFrame
    local range = cfg.radarRange
    local scale = (RAD - 5) / range
    local used = 0
    for i = 1, entN do
        local e = entList[i]
        if e.hrp.Parent and hpOf(e) > 0 and not (cfg.espTeam and e.team) then
            local rel = camCF:PointToObjectSpace(e.hrp.Position)
            local dx, dy = rel.X, rel.Z
            local m = math.sqrt(dx * dx + dy * dy)
            if m > range then dx, dy = dx / m * range, dy / m * range end
            used = used + 1
            local d = radarDots[used]
            if not d then
                d = new("Frame", {
                    Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 9,
                }, radar)
                corner(d, 3)
                radarDots[used] = d
            end
            d.Visible = true
            d.BackgroundColor3 = (lockKey ~= nil and e.key == lockKey) and C_LOCK or (e.bot and C_BOT or (e.team and C_TEAM or C_ENEMY))
            d.Position = UDim2.fromOffset(RAD + round(dx * scale), RAD + round(dy * scale))
        end
    end
    for i = used + 1, #radarDots do radarDots[i].Visible = false end
end
end

-- ============ аимбот ============
local silentTarget, silentPos, silentEnt, stickyKey = nil, nil, nil, nil
local silentFn = nil
local silentScrC = Vector2.zero
local trigHeld, hooked = true, false
local getPing

do
local aimCF = nil
local pingC, pingT = 0, 0
getPing = function(now)
    if now - pingT > 1 then
        pingT = now
        local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        pingC = (ok and type(v) == "number") and v / 1000 or 0
    end
    return pingC
end
local function aimCenter(cam)
    if cfg.aimCenter == "Мышь" and not isTouch and UIS.MouseBehavior == Enum.MouseBehavior.Default then
        return UIS:GetMouseLocation()
    end
    return cam.ViewportSize / 2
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
        if hit.CanCollide == false or hit.Transparency >= 0.9 or (model and model:FindFirstChildOfClass("Humanoid")) then
            table.insert(ignore, hit)
        else
            break
        end
    end
    e.vT, e.vis = now, res
    return res
end
local function torsoOf(e)
    local c = e.char
    local t = c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso")
    if t and t:IsA("BasePart") then return t end
    return e.hrp
end
local function pickPart(e, cam, center)
    local m = cfg.aimPart
    local head = e.head
    local torso = torsoOf(e)
    if m == "Голова" then return head or torso end
    if m == "Торс" then return torso end
    if head then
        local a = cam:WorldToViewportPoint(head.Position)
        local b = cam:WorldToViewportPoint(torso.Position)
        local da = (Vector2.new(a.X, a.Y) - center).Magnitude
        local db = (Vector2.new(b.X, b.Y) - center).Magnitude
        local cur = e.autoPart
        if not cur or not cur.Parent then cur = head end
        if cur == head and da > db + 25 then cur = torso
        elseif cur == torso and db > da + 25 then cur = head end
        e.autoPart = cur
        return cur
    end
    return torso
end
local function aimPos(e, part, now)
    local pos = part.Position
    if cfg.headRand and part == e.head then
        if now - e.jitT > 0.35 then
            e.jitT = now
            local s = part.Size
            e.jit = Vector3.new((math.random() - 0.5) * s.X * 0.5, (math.random() - 0.5) * s.Y * 0.4, (math.random() - 0.5) * s.Z * 0.5)
        end
        pos = pos + e.jit
    end
    local k = cfg.predict / 100
    if cfg.autoPredict then k = k + getPing(now) * 0.5 end
    k = math.min(k, 0.25)
    if k > 0 then
        local v = part.AssemblyLinearVelocity
        v = Vector3.new(v.X, 0, v.Z)
        if v.Magnitude > 80 then v = v.Unit * 80 end
        pos = pos + v * k
    end
    if cfg.aimOffY ~= 0 then pos = pos + Vector3.new(0, cfg.aimOffY * 0.1, 0) end
    return pos
end
local function getTarget(cam, center, now)
    local bestE, bestPart, bestPos, bestVal = nil, nil, nil, math.huge
    for i = 1, entN do
        local e = entList[i]
        local hp = hpOf(e)
        if e.hrp.Parent and hp > 0 and not (cfg.aimTeam and e.team) and not (cfg.skipFF and e.ff) then
            local dist = e.dist
            if dist <= cfg.aimDist then
                local part = pickPart(e, cam, center)
                if part then
                    local pos = aimPos(e, part, now)
                    local sp2, on = cam:WorldToViewportPoint(pos)
                    if on then
                        local d2 = (Vector2.new(sp2.X, sp2.Y) - center).Magnitude
                        local isSticky = cfg.sticky and stickyKey == e.key
                        if d2 <= cfg.fov then
                            local val = d2
                            if cfg.aimPriority == "Ближайший" then val = dist
                            elseif cfg.aimPriority == "Мало HP" then val = hp end
                            if isSticky then val = val - 1e6 end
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
local function firing()
    if not cfg.fireSnap then return false end
    if isTouch then return true end
    return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end
local function camAim(cam, pos, dt, now)
    local camPos = cam.CFrame.Position
    local cur = aimCF and (CFrame.new(camPos) * (aimCF - aimCF.Position)) or cam.CFrame
    if cfg.humanize > 0 then
        local d = (pos - camPos).Magnitude
        local k = cfg.humanize * 0.004 * d
        pos = pos + Vector3.new(math.noise(now * 2.1, 1, 0), math.noise(now * 1.7, 2, 0), math.noise(now * 2.4, 3, 0)) * k
    end
    local alpha = 1
    if cfg.smooth > 1 and not firing() then alpha = 1 - math.exp(-dt * (40 / cfg.smooth)) end
    local nw = cur:Lerp(CFrame.lookAt(camPos, pos), alpha)
    aimCF = nw
    cam.CFrame = nw
end
local mAccX, mAccY = 0, 0
local function mouseAim(cam, pos, center)
    local s = cam:WorldToViewportPoint(pos)
    local k = math.clamp(1 / cfg.smooth, 0.05, 1)
    if firing() then k = math.max(k, 0.8) end
    mAccX = mAccX + (s.X - center.X) * k
    mAccY = mAccY + (s.Y - center.Y) * k
    local ix = mAccX >= 0 and math.floor(mAccX) or math.ceil(mAccX)
    local iy = mAccY >= 0 and math.floor(mAccY) or math.ceil(mAccY)
    if ix ~= 0 or iy ~= 0 then
        mousemoverel(ix, iy)
        mAccX, mAccY = mAccX - ix, mAccY - iy
    end
end

local lastSort, espWasOn = 0, false
local function frameStep(dt)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local now = os.clock()
    calcOffset(now)
    local camPos = cam.CFrame.Position
    camPosC, camLookC = camPos, cam.CFrame.LookVector
    local myChar = lp.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if myHrp then myPosC = myHrp.Position end
    local myTool = myChar and myChar:FindFirstChildOfClass("Tool")
    local th = myTool and (myTool:FindFirstChild("Handle") or myTool:FindFirstChildWhichIsA("BasePart"))
    toolPosC = th and th.Position or myPosC

    refreshEnts(camPos, now)
    if now - lastSort > 0.25 then
        lastSort = now
        table.sort(entList, byDist)
        for i = 1, entN do entList[i].rank = i end
    end
    if cfg.fovOn then cam.FieldOfView = cfg.fovVal end

    local vp = cam.ViewportSize
    local c = aimCenter(cam)
    local showFov = cfg.aim and cfg.showFov
    fovCircle.Visible = showFov
    fovDot.Visible = showFov

    local lpos = espLayer.AbsolutePosition
    local mouseMode = cfg.aimCenter == "Мышь" and not isTouch
        and UIS.MouseBehavior == Enum.MouseBehavior.Default
    local centerL = mouseMode
        and Vector2.new(c.X - lpos.X, c.Y - lpos.Y)
        or (espLayer.AbsoluteSize / 2)
    if showFov then
        local pos = mouseMode
            and UDim2.fromOffset(round(centerL.X), round(centerL.Y))
            or UDim2.fromScale(0.5, 0.5)
        fovCircle.Position = pos
        fovDot.Position = pos
        local d = round(cfg.fov * 2)
        if fovCircle.Size.X.Offset ~= d then fovCircle.Size = UDim2.fromOffset(d, d) end
    end

    silentTarget, silentPos, silentEnt, silentFn = nil, nil, nil, nil
    trigHeld = triggerHeld()
    local aimedCam = false
    if cfg.aim then
        local ok, e, part, pos = pcall(getTarget, cam, c, now)
        if ok and e then
            silentTarget, silentPos, silentEnt = part, pos, e
            silentFn = function()
                if part.Parent and e.hrp.Parent then return aimPos(e, part, os.clock()) end
                return pos
            end
            stickyKey = e.key
            local ssp = cam:WorldToViewportPoint(pos)
            silentScrC = Vector2.new(ssp.X, ssp.Y)
            if trigHeld then
                local m = cfg.aimMethod
                local locked = UIS.MouseBehavior == Enum.MouseBehavior.LockCenter
                if mousemoverel and (m == "Мышь" or (locked and m ~= "Тихий")) then
                    pcall(mouseAim, cam, pos, c)
                elseif m == "Камера" or m == "Камера+Тихий" or m == "Мышь" or (m == "Тихий" and not hooked) then
                    camAim(cam, pos, dt, now)
                    aimedCam = true
                end
            end
        else
            stickyKey = nil
        end
    else
        stickyKey = nil
    end
    if not aimedCam then aimCF = nil end
    fovStroke.Transparency = silentTarget and 0.05 or 0.3
    fovGrad.Rotation = (now * 140) % 360
    fovDot.BackgroundColor3 = Color3.fromHSV((now * 0.5) % 1, 1, 1)

    local lockOn = silentTarget ~= nil and cfg.showLock and silentEnt ~= nil
    if lockOn then
        local hd = silentEnt.head
        if hd and hd.Parent then
            sp(lockBB, "Adornee", hd)
            sp(lockBB, "StudsOffsetWorldSpace", Vector3.zero)
        else
            sp(lockBB, "Adornee", silentEnt.hrp)
            sp(lockBB, "StudsOffsetWorldSpace", Vector3.new(0, math.max(silentEnt.yt - 0.6, 1.5), 0))
        end
    end
    sp(lockBB, "Enabled", lockOn)

    local lockKey = silentEnt and silentEnt.key or nil
    if cfg.esp then
        espWasOn = true
        for i = 1, entN do safe("esp", drawEsp, entList[i], cam, vp, lockKey, now) end
    elseif espWasOn then
        espWasOn = false
        for _, o in pairs(espObjs) do hideEsp(o) end
    end
    updateRadar(cam, lockKey)
end
RunService:BindToRenderStep(RS_NAME, Enum.RenderPriority.Last.Value, function(dt)
    safe("кадр", frameStep, dt)
end)
end

-- ============ тихий аим + пули в цель + анти-кик ============
do
local wrap = newcclosure or function(f) return f end
local mouse = lp:GetMouse()
local function curPos()
    if silentFn then
        local ok, p = pcall(silentFn)
        if ok and p then return p end
    end
    return silentPos
end
local function nearShooter(origin)
    return (origin - camPosC).Magnitude < 200 or (origin - myPosC).Magnitude < 200 or (origin - toolPosC).Magnitude < 200
end
local function bulletRay(origin, dir)
    if dir.Magnitude < 5 then return false end
    if dir.Unit:Dot(camLookC) < 0.55 then return false end
    return nearShooter(origin)
end
local function entOf(inst)
    local p, g = inst, 0
    while p and p ~= workspace and g < 14 do
        if entChars[p] then return true end
        p = p.Parent
        g = g + 1
    end
    return false
end
local function nearEnt(v)
    for i = 1, entN do
        local e = entList[i]
        if e.hrp.Parent and (v - e.hrp.Position).Magnitude < 10 then return true end
    end
    return false
end
local rollT, rollOk = 0, true
local function roll()
    local t = os.clock()
    if t - rollT > 0.25 then
        rollT = t
        rollOk = math.random(1, 100) <= cfg.hitChance
    end
    return rollOk
end
local function baseOn()
    return alive and cfg.aim and silentPos ~= nil and trigHeld
end
local function silentOn()
    if not baseOn() then return false end
    local m = cfg.aimMethod
    if m ~= "Тихий" and m ~= "Камера+Тихий" then return false end
    return roll()
end
local function rayOn()
    if not baseOn() then return false end
    local m = cfg.aimMethod
    if m == "Тихий" or m == "Камера+Тихий" or cfg.bulletFix then return roll() end
    return false
end
local function spoofArg(v, mp, depth, tp)
    local tv = typeof(v)
    if tv == "Instance" then
        if v:IsA("BasePart") and silentTarget and not (lp.Character and v:IsDescendantOf(lp.Character)) and entOf(v) then
            return silentTarget, true
        end
        if v:IsA("Model") and silentEnt and entChars[v] then
            return silentEnt.char, true
        end
    elseif tv == "Vector3" then
        if mp and (v - mp).Magnitude < 14 then return tp, true end
        if silentTarget and (v - silentTarget.Position).Magnitude < 25 then return tp, true end
        if nearEnt(v) then return tp, true end
        local mag = v.Magnitude
        if mag > 0.9 and mag < 1.1 and v:Dot(camLookC) > 0.85 then
            return (tp - camPosC).Unit, true
        end
        local rel = v - camPosC
        if rel.Magnitude > 10 and rel.Unit:Dot(camLookC) > 0.95 then
            return tp, true
        end
    elseif tv == "CFrame" then
        if (mp and (v.Position - mp).Magnitude < 14) or nearEnt(v.Position) then
            return CFrame.new(tp), true
        end
        if v.LookVector:Dot(camLookC) > 0.9 and (v.Position - camPosC).Magnitude < 20 then
            return CFrame.lookAt(v.Position, tp), true
        end
    elseif tv == "table" and depth < 3 then
        local copy, ch = {}, false
        for k, x in pairs(v) do
            local nv, c = spoofArg(x, mp, depth + 1, tp)
            copy[k] = nv
            if c then ch = true end
        end
        if ch then return copy, true end
    end
    return v, false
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
            if silentPos and cfg.aim then
                local full = silentOn()
                local ray = full or rayOn()
                if ray then
                    local tp = curPos()
                    if tp then
                        if m == "Raycast" and self == workspace then
                            local a = table.pack(...)
                            if typeof(a[1]) == "Vector3" and typeof(a[2]) == "Vector3" and bulletRay(a[1], a[2]) then
                                local toT = tp - a[1]
                                if toT.Magnitude > 0.5 then
                                    a[2] = toT.Unit * math.max(a[2].Magnitude, toT.Magnitude + 4)
                                    if not cfg.aimWall then
                                        local rp = RaycastParams.new()
                                        rp.FilterType = Enum.RaycastFilterType.Include
                                        rp.FilterDescendantsInstances = { silentTarget or silentEnt.char }
                                        a[3] = rp
                                        a.n = math.max(a.n, 3)
                                    end
                                    if setnamecallmethod then setnamecallmethod(m) end
                                    return oldNC(self, table.unpack(a, 1, a.n))
                                end
                            end
                        elseif (m == "FindPartOnRay" or m == "FindPartOnRayWithIgnoreList" or m == "FindPartOnRayWithWhitelist")
                            and self == workspace then
                            local a = table.pack(...)
                            if typeof(a[1]) == "Ray" and bulletRay(a[1].Origin, a[1].Direction) then
                                local r = a[1]
                                local toT = tp - r.Origin
                                if toT.Magnitude > 0.5 then
                                    a[1] = Ray.new(r.Origin, toT.Unit * math.max(r.Direction.Magnitude, toT.Magnitude + 4))
                                    if not cfg.aimWall then
                                        a[2] = { silentTarget or silentEnt.char }
                                        a[3], a[4] = nil, nil
                                        a.n = 2
                                        m = "FindPartOnRayWithWhitelist"
                                    end
                                    if setnamecallmethod then setnamecallmethod(m) end
                                    return oldNC(self, table.unpack(a, 1, a.n))
                                end
                            end
                        elseif full and (m == "ViewportPointToRay" or m == "ScreenPointToRay") and typeof(self) == "Instance" and self:IsA("Camera") then
                            return Ray.new(camPosC, (tp - camPosC).Unit)
                        elseif full and m == "GetMouseLocation" and self == UIS then
                            local sv = workspace.CurrentCamera and workspace.CurrentCamera:WorldToViewportPoint(tp)
                            if sv then return Vector2.new(sv.X, sv.Y) end
                            return silentScrC
                        elseif full and (m == "FireServer" or m == "InvokeServer") and cfg.remoteSpoof and typeof(self) == "Instance" then
                            local a = table.pack(...)
                            local okH, mh = pcall(function() return mouse.Hit end)
                            local mp = (okH and typeof(mh) == "CFrame") and mh.Position or nil
                            local ch = false
                            for i = 1, a.n do
                                local nv, c = spoofArg(a[i], mp, 0, tp)
                                if c then a[i] = nv ch = true end
                            end
                            if ch then
                                if setnamecallmethod then setnamecallmethod(m) end
                                return oldNC(self, table.unpack(a, 1, a.n))
                            end
                        end
                    end
                    if setnamecallmethod then setnamecallmethod(m) end
                end
            end
        end
        return oldNC(self, ...)
    end))
    hooked = true
end)
pcall(function()
    if not (hookmetamethod and checkcaller) then return end
    oldIdx = hookmetamethod(game, "__index", wrap(function(self, k)
        if self == mouse and alive and silentPos and type(k) == "string" and not checkcaller() and silentOn() then
            local tp = curPos()
            if tp then
                if k == "Hit" then return CFrame.new(tp)
                elseif k == "Target" then return silentTarget
                elseif k == "X" or k == "Y" then
                    local sv = workspace.CurrentCamera and workspace.CurrentCamera:WorldToViewportPoint(tp)
                    local sx, sy = silentScrC.X, silentScrC.Y
                    if sv then sx, sy = sv.X, sv.Y end
                    if k == "X" then return sx end
                    return sy - guiInsetC.Y
                elseif k == "UnitRay" then return Ray.new(camPosC, (tp - camPosC).Unit)
                end
            end
        end
        return oldIdx(self, k)
    end))
end)
if not hooked then notify("нет hookmetamethod: аим через камеру/мышь") end
end

-- ============ движение и прочее (ДОПИСАНО) ============
local lastFb = 0
local lastAntiAfk = 0
local lastAntiKick = 0

local function setNoclip(char, on)
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") and p.CanCollide then
            if on then
                p:SetAttribute("LeoHubCanCollide", true)
                p.CanCollide = false
            elseif p:GetAttribute("LeoHubCanCollide") then
                p.CanCollide = true
                p:SetAttribute("LeoHubCanCollide", nil)
            end
        end
    end
end

local function noclipStep(char)
    if not char then return end
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then
            if cfg.noclip then
                if p.CanCollide then
                    p:SetAttribute("LeoHubCanCollide", true)
                    p.CanCollide = false
                end
            elseif p:GetAttribute("LeoHubCanCollide") then
                p.CanCollide = true
                p:SetAttribute("LeoHubCanCollide", nil)
            end
        end
    end
end

local function flyStep(hum, hrp, dt)
    if not cfg.fly then return end
    local cam = workspace.CurrentCamera
    if not cam then return end
    local move = Vector3.zero
    local md = hum.MoveDirection
    if md.Magnitude > 0 then
        move = move + md.Unit
    end
    local look = cam.CFrame.LookVector
    local right = cam.CFrame.RightVector
    if UIS:IsKeyDown(Enum.KeyCode.W) then move = move + look end
    if UIS:IsKeyDown(Enum.KeyCode.S) then move = move - look end
    if UIS:IsKeyDown(Enum.KeyCode.A) then move = move - right end
    if UIS:IsKeyDown(Enum.KeyCode.D) then move = move + right end
    if flyUp then move = move + Vector3.new(0, 1, 0) end
    if flyDown then move = move - Vector3.new(0, 1, 0) end
    if move.Magnitude > 0 then move = move.Unit end
    local target = move * cfg.flySpeed
    flyVel = flyVel:Lerp(target, math.clamp(dt * 12, 0, 1))
    hrp.AssemblyLinearVelocity = Vector3.zero
    hrp.CFrame = hrp.CFrame + flyVel * dt
    hum.PlatformStand = false
end

local function infJumpStep(hum)
    if not cfg.infjump then return end
    if hum.JumpPower < 50 then
        hum.JumpPower = 50
    end
end

local function bhopStep(hum, dt)
    if not cfg.bhop then return end
    local state = hum:GetState()
    if state == Enum.HumanoidStateType.Landed or state == Enum.HumanoidStateType.Running then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end

connect(RunService.Heartbeat, function(dt)
    safe("движение", function()
        local char = lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        upBtn.Visible = cfg.fly
        dnBtn.Visible = cfg.fly
        aimBtn.Visible = cfg.aim and cfg.aimTrigger == "Кнопка"

        local now = os.clock()
        if cfg.fullbright and not cfg.gfx and now - lastFb > 0.5 then
            lastFb = now
            fullbrightStep(true)
        end
        hitboxStep()
        EXT.gfxStep(now)

        if cfg.gravOn then
            if workspace.Gravity ~= cfg.grav then workspace.Gravity = cfg.grav end
            gravApplied = true
        elseif gravApplied then
            workspace.Gravity = origGrav
            gravApplied = false
        end
        if not hum or not hrp then return end

        -- скорость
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

        -- прыжок
        if cfg.jumpOn then
            stat(hum)
            if hum.JumpPower ~= cfg.jump then hum.JumpPower = cfg.jump end
        end
        infJumpStep(hum)
        bhopStep(hum, dt)

        -- ноклип
        noclipStep(char)

        -- полёт
        if cfg.fly then
            flyStep(hum, hrp, dt)
        elseif flyVel.Magnitude > 0.1 then
            flyVel = Vector3.zero
        end

        -- вращение
        if cfg.spin then
            pcall(EXT.spinStep, hum, hrp, dt, now)
        else
            pcall(EXT.spinStep, hum, hrp, dt, now)
        end

        -- анти-афк
        if cfg.antiAfk and now - lastAntiAfk > 14 then
            lastAntiAfk = now
            pcall(function()
                local vu = lp:FindFirstChildOfClass("VirtualUser")
                if vu then vu:CaptureController() vu:ClickButton1(Vector2.zero) end
            end)
        end

        -- анти-кик (клиентский, на случай если хук не сработал)
        if cfg.antiKick and now - lastAntiKick > 1 then
            lastAntiKick = now
            -- дополнительный слой: сброс Kick-попыток через метатаблицу уже в hookmetamethod
        end
    end)
end)

-- ============ HUD: цель / пинг / фпс ============
do
local lastHud = 0
local fpsAvg = 60
connect(RunService.RenderStepped, function(dt)
    if dt > 0 then fpsAvg = fpsAvg * 0.9 + (1 / dt) * 0.1 end
    local now = os.clock()
    if now - lastHud < 0.5 then return end
    lastHud = now
    safe("hud", function()
        local t = UI.tgtLabel
        if t then
            if silentEnt and silentEnt.name then
                t.Text = string.sub(silentEnt.name, 1, 10)
            else
                t.Text = "--"
            end
        end
        local p = UI.pingLabel
        if p then
            local ok, v = pcall(function() return Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
            p.Text = (ok and type(v) == "number") and (math.floor(v) .. "ms") or "--"
        end
        local f = UI.fpsLabel
        if f then
            f.Text = math.floor(fpsAvg) .. "fps"
        end
    end)
end)
end

-- ============ анимация декора ============
do
local lastAnim = 0
connect(RunService.RenderStepped, function()
    local now = os.clock()
    if now - lastAnim < 1 / 30 then return end
    local t = now
    lastAnim = now
    safe("анимация", function()
        if UI.animRobot then UI.animRobot(t) end
        if UI.rain then
            for i, r in ipairs(UI.rain) do
                r.y = r.y + r.v * (1 / 30)
                if r.y > H + 20 then
                    r.y = -RLEN * 12 - math.random(0, 60)
                    for k = 1, RLEN do r.cs[k] = UI.rch() end
                    r.l.Text = table.concat(r.cs, "\n")
                end
                r.l.Position = UDim2.fromOffset(r.x, r.y)
            end
        end
        if UI.parts then
            for i, p in ipairs(UI.parts) do
                p.y = p.y + p.v * (1 / 30)
                if p.y > H + 4 then p.y = -4 p.x = math.random(0, W) end
                p.f.Position = UDim2.fromOffset(p.x, p.y)
            end
        end
        if UI.scanFx and UI.scanFx.Visible then
            local y = (t * 180) % (H + 100) - 60
            UI.scanFx.Position = UDim2.fromOffset(0, y)
        end
        if UI.hLines then
            for i, h in ipairs(UI.hLines) do
                local off = (t * 40 + i * 30) % H
                h.f.Position = UDim2.fromOffset(0, off)
            end
        end
    end)
end)
end

-- ============ выгрузка ============
local function unload()
    if not alive then return end
    alive = false
    pcall(function()
        RunService:UnbindFromRenderStep(RS_NAME)
    end)
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns = {}
    pcall(function()
        if cfg.noclip and lp.Character then setNoclip(lp.Character, false) end
        if cfg.fullbright then fullbrightStep(false) end
        if cfg.noRecoil then restoreRecoil() end
        if cfg.gravOn then workspace.Gravity = origGrav end
        if cfg.spin and lp.Character then
            local hum = lp.Character:FindFirstChildOfClass("Humanoid")
            if hum then hum.AutoRotate = true end
        end
        EXT.gfxRestore()
        resetChar()
    end)
    pcall(function() if gui and gui.Parent then gui:Destroy() end end)
    pcall(function() if espFolder and espFolder.Parent then espFolder:Destroy() end end)
    pcall(function() if env.LeoHubUnload then env.LeoHubUnload = nil end end)
    notify("Leo Hub выгружен")
end
env.LeoHubUnload = unload

notify("Leo Hub v17.1 загружен")
return true

end, function(e)
    return tostring(e) .. "\n" .. debug.traceback()
end)

if not okMain then
    fatal(errMain)
end
