-- language: Luau, executor: delta/arceus/fluxus/krnl/codex, mobile + pc, Leo Hub v11 (hacker UI, fixed ESP/aim, players+bots only)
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
    fov = 160, smooth = 4, predict = 0, autoPredict = false, hitChance = 100, aimDist = 2000, humanize = 0,
    aimTeam = true, aimWall = false, sticky = true, skipFF = true, showFov = true, showLock = true,
    headRand = false, remoteSpoof = true, bots = true, botSkipAnch = true,
    esp = false, box = true, chams = true, names = true, health = true, hpText = false, dist = true, tool = false,
    headDot = false, tracers = false, tracerFrom = "Снизу", espTeam = true, espDist = 3000, lineW = 1,
    espCoord = "Авто", espOffX = 0, espOffY = 0,
    radar = false, radarRange = 250, fullbright = false,
    speedOn = false, speed = 60, speedMode = "CFrame", jumpOn = false, jump = 80, infjump = false, bhop = false,
    noclip = false, fly = false, flySpeed = 120, fovOn = false, fovVal = 90, gravOn = false, grav = 60,
    noRecoil = false, hitbox = false, hitSize = 8,
    antiAfk = true, antiKick = true, theme = "Матрица", uiScale = 100, sound = true, rain = true,
}
local OPT = {
    method = { "Камера+Тихий", "Камера", "Мышь", "Тихий" },
    part = { "Голова", "Торс", "Авто" },
    trig = { "Всегда", "ПКМ", "ЛКМ", "Кнопка" },
    prio = { "К прицелу", "Ближайший", "Мало HP" },
    tracer = { "Снизу", "Центр" },
    speed = { "CFrame", "WalkSpeed" },
    coord = { "Авто", "Viewport", "Экран" },
}
local THEMES = {
    ["Матрица"] = C(0, 255, 120), ["Кибер"] = C(0, 220, 255), ["Кровь"] = C(255, 50, 70),
    ["Неон"] = C(190, 80, 255), ["Янтарь"] = C(255, 176, 0), ["Лёд"] = C(150, 205, 255),
}
local themeNames = { "Матрица", "Кибер", "Кровь", "Неон", "Янтарь", "Лёд" }
local accent = THEMES[cfg.theme]

local BG, PANEL, PANEL2 = C(4, 7, 9), C(10, 16, 18), C(22, 34, 38)
local TEXT, DIM, MUTED, OFF = C(224, 244, 236), C(150, 176, 170), C(88, 110, 108), C(40, 54, 56)
local WHITE = Color3.new(1, 1, 1)
local C_ENEMY, C_TEAM, C_BOT, C_LOCK = C(255, 70, 80), C(80, 255, 140), C(80, 210, 255), C(255, 235, 80)
local MONO = Enum.Font.RobotoMono

-- ============ звуки (встроенные rbxasset, без внешних id) ============
local SND = {
    click = "rbxasset://sounds/button.wav",
    sw = "rbxasset://sounds/switch.wav",
    ping = "rbxasset://sounds/electronicpingshort.wav",
    snap = "rbxasset://sounds/snap.wav",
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

local renderers = {}
local accentObjs = {}
local function bind(obj, prop)
    accentObjs[#accentObjs + 1] = { obj, prop }
    obj[prop] = accent
end
local function setAccent(c)
    accent = c
    for i = #accentObjs, 1, -1 do
        local b = accentObjs[i]
        if b[1].Parent then b[1][b[2]] = c else table.remove(accentObjs, i) end
    end
    for _, f in ipairs(renderers) do pcall(f) end
end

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

-- ============ gui + безопасный parent (gethui -> CoreGui -> PlayerGui) ============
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

-- ============ уведомления (терминальные) ============
local notifHolder = new("Frame", {
    Size = UDim2.fromOffset(250, 300), Position = UDim2.new(1, -262, 0, 14), BackgroundTransparency = 1,
}, gui)
new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, notifHolder)
local function notify(text)
    local outer = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, notifHolder)
    local f = new("Frame", {
        Size = UDim2.fromScale(1, 1), Position = UDim2.new(1, 60, 0, 0),
        BackgroundColor3 = BG, BackgroundTransparency = 0.08, BorderSizePixel = 0,
    }, outer)
    corner(f, 4)
    local st = new("UIStroke", { Thickness = 1, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, f)
    bind(st, "Color")
    local bar = new("Frame", { Size = UDim2.new(0, 3, 1, 0), BorderSizePixel = 0 }, f)
    bind(bar, "BackgroundColor3")
    local lb = new("TextLabel", {
        Size = UDim2.new(1, -20, 1, 0), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
        Text = "", Font = MONO, TextSize = 12, TextColor3 = TEXT,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, f)
    tw(f, 0.35, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
    sfx(SND.ping, 0.25, 1.4)
    task.spawn(function()
        local full = "[+] " .. text
        for i = 1, #full do
            if not f.Parent then return end
            lb.Text = string.sub(full, 1, i)
            task.wait(0.012)
        end
    end)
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
local W, H = 540, 330
local shell = new("Frame", {
    Size = UDim2.fromOffset(W, H), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = BG, BorderSizePixel = 0, Active = true, ClipsDescendants = true,
}, gui)
corner(shell, 6)
local shellStroke = new("UIStroke", { Thickness = 1.8, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, shell)
bind(shellStroke, "Color")
local strokeGrad = new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, WHITE), ColorSequenceKeypoint.new(0.5, C(50, 50, 50)),
        ColorSequenceKeypoint.new(1, WHITE),
    }),
}, shellStroke)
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

-- ============ хакерский фон: матричный дождь + затемнение + сканлайн ============
local rainCols = {}
local rainLayer
do
    rainLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 0 }, shell)
    local CH = "01ABCDEF<>/\\|{}[]#$%&*+=?"
    local function rtext(n)
        local t = {}
        for i = 1, n do
            local k = math.random(1, #CH)
            t[i] = CH:sub(k, k)
        end
        return table.concat(t, "\n")
    end
    env.__leoRText = rtext
    local cols = isTouch and 14 or 22
    local cw = W / cols
    for i = 1, cols do
        local l = new("TextLabel", {
            Size = UDim2.fromOffset(cw, 250), Position = UDim2.fromOffset((i - 1) * cw, -math.random(0, H)),
            BackgroundTransparency = 1, Text = rtext(20), Font = MONO, TextSize = 11, TextTransparency = 0.68,
            TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 0,
        }, rainLayer)
        bind(l, "TextColor3")
        new("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.8, 0.25), NumberSequenceKeypoint.new(1, 0),
            }),
        }, l)
        rainCols[i] = { l = l, y = -math.random(0, H), v = math.random(45, 130) }
    end
    local ov = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = BG, BackgroundTransparency = 0.22,
        BorderSizePixel = 0, ZIndex = 1,
    }, shell)
    corner(ov, 6)
end
local scan = new("Frame", {
    Size = UDim2.new(1, 0, 0, 30), Position = UDim2.fromOffset(0, -30), BorderSizePixel = 0, ZIndex = 3,
}, shell)
bind(scan, "BackgroundColor3")
new("UIGradient", {
    Rotation = 90,
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.9), NumberSequenceKeypoint.new(1, 1),
    }),
}, scan)

local header = new("Frame", { Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, ZIndex = 2 }, shell)
local function titleLabel(col, tr, dx)
    return new("TextLabel", {
        Size = UDim2.fromOffset(150, 28), Position = UDim2.fromOffset(14 + dx, 3), BackgroundTransparency = 1,
        Text = "LEO//HUB", TextColor3 = col, TextTransparency = tr, Font = Enum.Font.Arcade, TextSize = 22,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
    }, header)
end
local titleR = titleLabel(C(255, 40, 70), 1, 0)
local titleC = titleLabel(C(0, 230, 255), 1, 0)
local title = titleLabel(WHITE, 0, 0)
local subLabel = new("TextLabel", {
    Size = UDim2.fromOffset(180, 12), Position = UDim2.fromOffset(15, 28), BackgroundTransparency = 1,
    Text = "root@leo:~$ v11_", Font = MONO, TextSize = 10, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 2,
}, header)
bind(subLabel, "TextColor3")
local tgtLabel = new("TextLabel", {
    Size = UDim2.fromOffset(86, 44), Position = UDim2.new(1, -216, 0, 0), BackgroundTransparency = 1,
    Text = "цели:0", TextColor3 = DIM, Font = MONO, TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2,
}, header)
local fpsLabel = new("TextLabel", {
    Size = UDim2.fromOffset(70, 44), Position = UDim2.new(1, -128, 0, 0), BackgroundTransparency = 1,
    Text = "-- fps", TextColor3 = DIM, Font = MONO, TextSize = 11,
    TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 2,
}, header)
local minBtn = new("TextButton", {
    Size = UDim2.fromOffset(28, 26), Position = UDim2.new(1, -40, 0, 9), BackgroundColor3 = PANEL2,
    Text = "_", TextColor3 = TEXT, Font = MONO, TextSize = 16, AutoButtonColor = false,
    BorderSizePixel = 0, ZIndex = 3,
}, header)
corner(minBtn, 4)
makeDrag(header, shell)
local hline = new("Frame", {
    Size = UDim2.new(1, -20, 0, 1), Position = UDim2.fromOffset(10, 44), BorderSizePixel = 0, ZIndex = 2,
}, shell)
bind(hline, "BackgroundColor3")
local hlineGrad = new("UIGradient", {
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.9), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 0.9),
    }),
}, hline)

-- ============ открытие/закрытие ============
local isOpen = true
local function setOpen(v)
    isOpen = v
    sfx(SND.snap, 0.25, v and 1.6 or 0.8)
    if v then
        shell.Visible = true
        uiScale.Scale = 0.01
        tw(uiScale, 0.3, { Scale = baseScale * (cfg.uiScale / 100) }, Enum.EasingStyle.Back)
    else
        tw(uiScale, 0.18, { Scale = 0.01 })
        task.delay(0.2, function() if not isOpen then shell.Visible = false end end)
    end
end
connect(minBtn.Activated, function() setOpen(false) end)

local fab = new("TextButton", {
    Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 16, 0.5, -23), Text = "L", TextColor3 = WHITE,
    Font = Enum.Font.Arcade, TextSize = 22, AutoButtonColor = false, BorderSizePixel = 0,
    BackgroundColor3 = BG, BackgroundTransparency = 0.1,
}, gui)
corner(fab, 8)
local fabStroke = new("UIStroke", { Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, fab)
bind(fabStroke, "Color")
makeDrag(fab, fab, function() setOpen(not isOpen) end)

-- ============ вкладки ============
local sidebar = new("Frame", {
    Size = UDim2.fromOffset(104, H - 58), Position = UDim2.fromOffset(8, 52), BackgroundTransparency = 1, ZIndex = 2,
}, shell)
local content = new("Frame", {
    Size = UDim2.fromOffset(W - 130, H - 58), Position = UDim2.fromOffset(120, 52),
    BackgroundTransparency = 1, ClipsDescendants = true, ZIndex = 2,
}, shell)
local tabs, tabCount, curTab = {}, 0, nil

local function selectTab(name, silent)
    curTab = name
    for n, t in pairs(tabs) do
        local on = n == name
        t.page.Visible = on
        tw(t.btn, 0.15, { BackgroundTransparency = on and 0.1 or 1 })
        t.btn.TextColor3 = on and accent or MUTED
        t.bar.Visible = on
        if on then
            t.page.CanvasPosition = Vector2.zero
            if not silent then
                t.page.Position = UDim2.fromOffset(18, 0)
                tw(t.page, 0.28, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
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
    new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    new("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 8) }, page)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 38), Position = UDim2.fromOffset(0, (tabCount - 1) * 44),
        BackgroundColor3 = PANEL2, BackgroundTransparency = 1, Text = "  > " .. name, TextColor3 = MUTED,
        Font = MONO, TextSize = 12, AutoButtonColor = false, BorderSizePixel = 0,
        TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 3,
    }, sidebar)
    corner(b, 4)
    local bar = new("Frame", { Size = UDim2.new(0, 3, 0.7, 0), Position = UDim2.new(0, 0, 0.15, 0), BorderSizePixel = 0, Visible = false, ZIndex = 4 }, b)
    bind(bar, "BackgroundColor3")
    tabs[name] = { btn = b, page = page, bar = bar }
    connect(b.Activated, function() selectTab(name) end)
    return page
end
renderers[#renderers + 1] = function() if curTab then selectTab(curTab, true) end end

-- ============ элементы ============
local orderN = 0
local function nxt() orderN = orderN + 1 return orderN end

local function addSection(page, text)
    local l = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 22), BackgroundTransparency = 1, Text = "// " .. text, Font = MONO,
        TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = nxt(), ZIndex = 2,
    }, page)
    bind(l, "TextColor3")
end
local function rowFrame(page, h)
    local r = new("Frame", {
        Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = PANEL, BackgroundTransparency = 0.25,
        BorderSizePixel = 0, LayoutOrder = nxt(), ZIndex = 2,
    }, page)
    corner(r, 5)
    local st = new("UIStroke", { Thickness = 1, Color = PANEL2, Transparency = 0.2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, r)
    return r, st
end
local function flash(st)
    st.Color = accent
    tw(st, 0.35, { Color = PANEL2 })
end
local function rowLabel(r, text, w, h)
    return new("TextLabel", {
        Size = UDim2.new(1, -(w or 70), 0, h or 40), Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1, Text = text, TextColor3 = DIM, Font = MONO,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 3,
    }, r)
end
local function hitBtn(r)
    return new("TextButton", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 6, AutoButtonColor = false,
    }, r)
end

local function addToggle(page, text, key, cb)
    local r, st = rowFrame(page, 40)
    local lab = rowLabel(r, text, 80)
    local chip = new("Frame", {
        Size = UDim2.fromOffset(52, 22), Position = UDim2.new(1, -62, 0.5, -11), BackgroundColor3 = accent,
        BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 3,
    }, r)
    corner(chip, 4)
    local cs = new("UIStroke", { Thickness = 1, Color = OFF, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, chip)
    local ct = new("TextLabel", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Font = MONO, TextSize = 11, Text = "OFF", ZIndex = 4,
    }, chip)
    local function render()
        local on = cfg[key]
        ct.Text = on and "ON" or "OFF"
        tw(chip, 0.18, { BackgroundTransparency = on and 0.7 or 1, BackgroundColor3 = accent })
        tw(cs, 0.18, { Color = on and accent or OFF })
        tw(ct, 0.18, { TextColor3 = on and accent or MUTED })
        lab.TextColor3 = on and TEXT or DIM
    end
    renderers[#renderers + 1] = render
    local hit = hitBtn(r)
    connect(hit.Activated, function()
        cfg[key] = not cfg[key]
        render()
        flash(st)
        sfx(SND.sw, 0.45, cfg[key] and 1.25 or 0.85)
        if cb then pcall(cb, cfg[key]) end
        notify(text .. ": " .. (cfg[key] and "ON" or "OFF"))
    end)
    render()
end

local function addSlider(page, text, key, min, max, step, suffix, cb)
    step = step or 1
    local r = rowFrame(page, 54)
    rowLabel(r, text, 110, 30)
    local val = new("TextLabel", {
        Size = UDim2.fromOffset(90, 30), Position = UDim2.new(1, -102, 0, 0), BackgroundTransparency = 1,
        Font = MONO, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 3,
    }, r)
    bind(val, "TextColor3")
    local hit = new("Frame", {
        Size = UDim2.new(1, -28, 0, 24), Position = UDim2.fromOffset(14, 28), BackgroundTransparency = 1, Active = true, ZIndex = 3,
    }, r)
    local bar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 4), Position = UDim2.new(0, 0, 0.5, -2), BackgroundColor3 = OFF, BorderSizePixel = 0, ZIndex = 3,
    }, hit)
    corner(bar, 2)
    local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0, ZIndex = 4 }, bar)
    corner(fill, 2)
    bind(fill, "BackgroundColor3")
    local thumb = new("Frame", {
        Size = UDim2.fromOffset(10, 16), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 5,
    }, bar)
    corner(thumb, 3)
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
        end
    end)
    refresh()
end

local function addCycle(page, text, key, options, cb)
    local r, st = rowFrame(page, 40)
    rowLabel(r, text, 150)
    local chip = new("TextLabel", {
        Size = UDim2.fromOffset(130, 24), Position = UDim2.new(1, -142, 0.5, -12), BackgroundColor3 = PANEL2,
        Text = "< " .. cfg[key] .. " >", Font = MONO, TextSize = 11, BorderSizePixel = 0, ZIndex = 3,
    }, r)
    corner(chip, 4)
    bind(chip, "TextColor3")
    local hit = hitBtn(r)
    connect(hit.Activated, function()
        local idx = table.find(options, cfg[key]) or 0
        cfg[key] = options[idx % #options + 1]
        chip.Text = "< " .. cfg[key] .. " >"
        flash(st)
        sfx(SND.click, 0.3, 1.1)
        if cb then pcall(cb, cfg[key]) end
    end)
end

local function addButton(page, text, cb, danger)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 38), Text = "[ " .. text .. " ]", Font = MONO, TextSize = 12,
        AutoButtonColor = false, BorderSizePixel = 0, BackgroundColor3 = danger and C(190, 30, 40) or accent,
        BackgroundTransparency = 0.82, TextColor3 = danger and C(255, 90, 100) or accent, LayoutOrder = nxt(), ZIndex = 3,
    }, page)
    corner(b, 5)
    local bs = new("UIStroke", { Thickness = 1, Color = danger and C(255, 70, 80) or accent, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, b)
    if not danger then
        bind(b, "BackgroundColor3")
        bind(b, "TextColor3")
        bind(bs, "Color")
    end
    connect(b.Activated, function()
        b.BackgroundTransparency = 0.3
        tw(b, 0.3, { BackgroundTransparency = 0.82 })
        sfx(SND.sw, 0.4, 1)
        pcall(cb)
    end)
end
local function addInfo(page, text, h)
    new("TextLabel", {
        Size = UDim2.new(1, 0, 0, h or 44), BackgroundTransparency = 1, TextWrapped = true, LayoutOrder = nxt(),
        Text = text, TextColor3 = MUTED, Font = MONO, TextSize = 10,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 2,
    }, page)
end

-- ============ сущности: ТОЛЬКО игроки и боты (Humanoid-NPC) ============
local function sameTeam(plr)
    if plr.Team ~= nil and lp.Team ~= nil then return plr.Team == lp.Team end
    return false
end
local BLACK = { rig = true, localchar = true, dummy = true, viewmodel = true, preview = true, mannequin = true }
local npcSet = {}
local ents, entList, entN, lastScan = {}, {}, 0, 0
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

-- здоровье: Humanoid, либо атрибут/Value у модели
local function hpOf(e)
    local h = e.hum
    if h and h.Parent then return h.Health, math.max(h.MaxHealth, 1) end
    local ch = e.char
    local a = ch:GetAttribute("Health")
    if type(a) == "number" then
        local m = ch:GetAttribute("MaxHealth")
        return a, math.max(type(m) == "number" and m or a, 1)
    end
    return 100, 100
end

-- ИСПРАВЛЕНО: габариты считаются ТОЛЬКО по частям тела (аксессуары, ауры, питомцы, эффекты игнорируются)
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

local function mkEnt(key, bot, char, hum, hrp, head)
    local e = ents[key]
    if not e or e.char ~= char then
        e = { key = key, bot = bot, char = char, vT = 0, jitT = 0, jit = Vector3.zero, mT = 0,
            yt = 3, yb = -3, ar = 0.52, team = false, ff = false, name = "?" }
        ents[key] = e
    end
    e.hum, e.hrp, e.head = hum, hrp, head
    return e
end

local function scanEntities(camPos)
    local seen = {}
    for _, plr in ipairs(Players:GetPlayers()) do
        local char = plr.Character
        if plr ~= lp and char then
            local hum, hrp, head = getParts(char)
            if hrp then
                local e = mkEnt(plr, false, char, hum, hrp, head)
                e.team = sameTeam(plr)
                e.name = plr.DisplayName
                e.ff = char:FindFirstChildOfClass("ForceField") ~= nil
                seen[plr] = true
            end
        end
    end
    for model, hum in pairs(npcSet) do
        if not model.Parent or hum.Parent ~= model then
            npcSet[model] = nil
        elseif cfg.bots and model ~= lp.Character and not Players:GetPlayerFromCharacter(model)
            and not BLACK[string.lower(model.Name)] and hum.Health > 0 and model:IsDescendantOf(workspace) then
            local _, hrp, head = getParts(model)
            if hrp and head and not (cfg.botSkipAnch and hrp.Anchored) then
                local e = mkEnt(model, true, model, hum, hrp, head)
                e.name = string.sub(model.Name, 1, 18)
                e.ff = model:FindFirstChildOfClass("ForceField") ~= nil
                seen[model] = true
            end
        end
    end
    for k in pairs(ents) do
        if not seen[k] then ents[k] = nil end
    end
    local n = 0
    for _, e in pairs(ents) do
        n = n + 1
        entList[n] = e
        e.dist = (e.hrp.Position - camPos).Magnitude
    end
    for i = n + 1, #entList do entList[i] = nil end
    table.sort(entList, function(a, b) return a.dist < b.dist end)
    entN = n
end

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

-- без отдачи: только значения внутри Tool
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
local function scanRecoil()
    if lp.Character then
        for _, t in ipairs(lp.Character:GetChildren()) do if t:IsA("Tool") then pcall(scanTool, t) end end
    end
    local bp = lp:FindFirstChildOfClass("Backpack")
    if bp then
        for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then pcall(scanTool, t) end end
    end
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
        local i = 0
        for _, d in ipairs(workspace:GetDescendants()) do
            if d:IsA("ParticleEmitter") or d:IsA("Trail") or d:IsA("Smoke") or d:IsA("Fire")
                or d:IsA("Sparkles") or d:IsA("Beam") then
                pcall(function() d.Enabled = false end)
            end
            i = i + 1
            if i % 400 == 0 then task.wait() end
        end
        notify("FPS boost done")
    end)
end

-- ============ страницы ============
do
local aimPage = addTab("ПРИЦЕЛ")
local espPage = addTab("ВИЗУАЛ")
local plrPage = addTab("ИГРОК")
local fightPage = addTab("БОЙ")
local setPage = addTab("ОПЦИИ")

addSection(aimPage, "AIMBOT")
addToggle(aimPage, "Аимбот", "aim")
addCycle(aimPage, "Метод", "aimMethod", OPT.method)
addCycle(aimPage, "Часть тела", "aimPart", OPT.part)
addCycle(aimPage, "Приоритет", "aimPriority", OPT.prio)
addCycle(aimPage, "Активация", "aimTrigger", OPT.trig)
addSection(aimPage, "ЦЕЛИ (только игроки и боты)")
addToggle(aimPage, "Боты (NPC с Humanoid)", "bots")
addToggle(aimPage, "Боты: пропуск anchored", "botSkipAnch")
addSection(aimPage, "ТОЧНОСТЬ")
addSlider(aimPage, "Радиус FOV", "fov", 40, 700, 5, "px")
addSlider(aimPage, "Шанс попадания", "hitChance", 10, 100, 5, "%")
addSlider(aimPage, "Плавность", "smooth", 1, 20, 1, "")
addSlider(aimPage, "Упреждение", "predict", 0, 30, 1, "")
addToggle(aimPage, "Авто-упреждение по пингу", "autoPredict")
addSlider(aimPage, "Дальность аима", "aimDist", 100, 4000, 50, "м")
addSlider(aimPage, "Дрожь", "humanize", 0, 10, 1, "")
addToggle(aimPage, "Случайная точка в голове", "headRand")
addToggle(aimPage, "Спуф ремоутов (FireServer)", "remoteSpoof")
addSection(aimPage, "ПРОВЕРКИ")
addToggle(aimPage, "Не целиться в своих", "aimTeam")
addToggle(aimPage, "Проверка стен", "aimWall")
addToggle(aimPage, "Залипание на цели", "sticky")
addToggle(aimPage, "Пропускать с щитом", "skipFF")
addToggle(aimPage, "Круг FOV", "showFov")
addToggle(aimPage, "Маркер цели", "showLock")

addSection(espPage, "ESP")
addToggle(espPage, "Включить ESP", "esp")
addToggle(espPage, "Рамка", "box")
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
addSlider(espPage, "Толщина линий", "lineW", 1, 3, 1, "px")
addSection(espPage, "КООРДИНАТЫ")
addCycle(espPage, "Режим координат", "espCoord", OPT.coord)
addSlider(espPage, "Сдвиг по X", "espOffX", -150, 150, 1, "px")
addSlider(espPage, "Сдвиг по Y", "espOffY", -150, 150, 1, "px")
addInfo(espPage, "Режим «Авто» сам выравнивает рамки. Если вдруг сместились — жми «Режим координат» по кругу.", 40)
addSection(espPage, "РАДАР / МИР")
addToggle(espPage, "Мини-радар", "radar")
addSlider(espPage, "Дальность радара", "radarRange", 50, 800, 10, "м")
addToggle(espPage, "Яркий свет", "fullbright", function(on) if not on then fullbrightStep(false) end end)

addSection(plrPage, "ДВИЖЕНИЕ")
addToggle(plrPage, "Полёт", "fly", function(on) if not on then flyVel = Vector3.zero end end)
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

addSection(setPage, "ИНТЕРФЕЙС")
addCycle(setPage, "Тема", "theme", themeNames, function(v) setAccent(THEMES[v]) end)
addSlider(setPage, "Размер меню", "uiScale", 50, 140, 5, "%", function()
    if isOpen then uiScale.Scale = baseScale * (cfg.uiScale / 100) end
end)
addToggle(setPage, "Звуки интерфейса", "sound")
addToggle(setPage, "Матричный дождь", "rain", function(on) rainLayer.Visible = on end)
addSection(setPage, "СИСТЕМА")
addToggle(setPage, "Анти-АФК", "antiAfk")
addToggle(setPage, "Анти-кик (клиентский)", "antiKick")
addButton(setPage, "ПОВЫСИТЬ FPS", fpsBoost)
addButton(setPage, "ПЕРЕЗАЙТИ НА СЕРВЕР", function()
    notify("rejoin...")
    pcall(function()
        if #Players:GetPlayers() <= 1 then
            TeleportService:Teleport(game.PlaceId, lp)
        else
            TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp)
        end
    end)
end)
addInfo(setPage, "Кнопка L — открыть/закрыть меню (её можно таскать). ПК: RightShift. Активация «Кнопка» — экранная кнопка ЦЕЛЬ.", 40)
addButton(setPage, "ВЫГРУЗИТЬ СКРИПТ", function() if env.LeoHubUnload then env.LeoHubUnload() end end, true)
selectTab("ПРИЦЕЛ", true)
end

-- экранные кнопки (телефон)
local function holdBtn(text, y, setter)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(58, 52), AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, y),
        BackgroundColor3 = BG, BackgroundTransparency = 0.2, Text = text, TextColor3 = TEXT,
        Font = MONO, TextSize = 11, AutoButtonColor = false, Visible = false, BorderSizePixel = 0,
    }, gui)
    corner(b, 6)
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

-- ============ слой ESP ============
local espLayer = new("Frame", { Size = UDim2.fromScale(1, 1), Position = UDim2.new(), BackgroundTransparency = 1 }, gui)
-- ИСПРАВЛЕНО: смещение viewport -> координаты gui считается автоматически (AbsolutePosition слоя)
local eo = { x = 0, y = 0 }
local function calcOffset()
    local m = cfg.espCoord
    local bx, by = 0, 0
    if m == "Авто" then
        local ap = espLayer.AbsolutePosition
        bx, by = -ap.X, -ap.Y
    elseif m == "Экран" then
        local ok, ins = pcall(function() return GuiService:GetGuiInset() end)
        if ok and ins then bx, by = -ins.X, -ins.Y end
    end
    eo.x, eo.y = bx + cfg.espOffX, by + cfg.espOffY
end
local function vpos(x, y) return UDim2.fromOffset(x + eo.x, y + eo.y) end
local function setText(l, s) if l.Text ~= s then l.Text = s end end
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
    BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
}, espLayer)
corner(fovCircle, 999)
local fovStroke = new("UIStroke", { Thickness = 1, Transparency = 0.5 }, fovCircle)
bind(fovStroke, "Color")
local lockRing = new("Frame", {
    Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Visible = false,
}, espLayer)
corner(lockRing, 9)
new("UIStroke", { Thickness = 1.5, Color = C(255, 60, 70) }, lockRing)
local lockLine = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = C(255, 60, 70),
    BackgroundTransparency = 0.8, BorderSizePixel = 0, Visible = false,
}, espLayer)

local espObjs = {}
local chamBudget = 31
local function makeEsp(key)
    local o = { hp = 1, toolT = 0, tool = "" }
    o.out = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, espLayer)
    o.outStroke = new("UIStroke", {
        Thickness = 3, Color = Color3.new(0, 0, 0), Transparency = 0.35, ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, o.out)
    o.box = new("Frame", { BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false }, espLayer)
    o.stroke = new("UIStroke", { Thickness = 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o.box)
    o.name = new("TextLabel", {
        Size = UDim2.fromOffset(200, 14), BackgroundTransparency = 1, Visible = false,
        Font = MONO, TextSize = 12, TextStrokeTransparency = 0.25,
    }, espLayer)
    o.info = new("TextLabel", {
        Size = UDim2.fromOffset(200, 14), BackgroundTransparency = 1, Visible = false,
        Font = MONO, TextSize = 11, TextStrokeTransparency = 0.25, TextColor3 = C(235, 240, 248),
    }, espLayer)
    o.hpBack = new("Frame", {
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4, BorderSizePixel = 0, Visible = false,
    }, espLayer)
    o.hpFill = new("Frame", {
        Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), BorderSizePixel = 0,
    }, o.hpBack)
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
    o.out.Visible = false
    o.box.Visible = false
    o.name.Visible = false
    o.info.Visible = false
    o.hpBack.Visible = false
    o.tracer.Visible = false
    o.dot.Visible = false
    o.hl.Enabled = false
end
local function destroyEsp(key)
    local o = espObjs[key]
    if o then
        for _, k in ipairs({ "out", "box", "name", "info", "hpBack", "tracer", "dot", "hl" }) do pcall(function() o[k]:Destroy() end) end
        espObjs[key] = nil
    end
end

local function drawEsp(e, cam, camPos, vp, lockKey, now)
    local o = espObjs[e.key]
    local hrp = e.hrp
    local hp, mhp = hpOf(e)
    local on = hrp.Parent ~= nil and hp > 0 and not (cfg.espTeam and e.team)
    local dist = 0
    if on then
        dist = (hrp.Position - camPos).Magnitude
        on = dist <= cfg.espDist
    end
    if not on then
        if o then hideEsp(o) end
        return
    end
    if now - e.mT > 0.4 then
        e.mT = now
        measure(e)
    end
    local rp = hrp.Position
    local t = cam:WorldToViewportPoint(rp + Vector3.new(0, e.yt + 0.15, 0))
    local b = cam:WorldToViewportPoint(rp + Vector3.new(0, e.yb - 0.1, 0))
    if t.Z <= 0 or b.Z <= 0 then
        if o then hideEsp(o) end
        return
    end
    local h = math.abs(b.Y - t.Y)
    if h < 2 or h > 4000 then
        if o then hideEsp(o) end
        return
    end
    local w = h * e.ar
    local x = round((t.X + b.X) * 0.5 - w * 0.5)
    local y = round(math.min(t.Y, b.Y))
    w, h = math.max(2, round(w)), math.max(2, round(h))
    if x + w < 0 or x > vp.X or y + h < 0 or y > vp.Y then
        if o then hideEsp(o) end
        return
    end
    local cx = x + w * 0.5
    o = o or makeEsp(e.key)
    local isLock = lockKey ~= nil and e.key == lockKey
    local col = isLock and C_LOCK or (e.bot and C_BOT or (e.team and C_TEAM or C_ENEMY))
    local th = cfg.lineW

    local cham = cfg.chams and chamBudget > 0
    if cham then
        chamBudget = chamBudget - 1
        o.hl.Adornee = e.char
        o.hl.FillColor = col
        o.hl.OutlineColor = WHITE
    end
    o.hl.Enabled = cham

    o.box.Visible = cfg.box
    o.out.Visible = cfg.box
    if cfg.box then
        o.box.Position = vpos(x, y)
        o.box.Size = UDim2.fromOffset(w, h)
        o.stroke.Thickness = th
        o.stroke.Color = col
        o.out.Position = o.box.Position
        o.out.Size = o.box.Size
        o.outStroke.Thickness = th + 2
    end

    o.name.Visible = cfg.names
    if cfg.names then
        o.name.Position = vpos(round(cx - 100), y - 16)
        setText(o.name, e.bot and ("[БОТ] " .. e.name) or e.name)
        o.name.TextColor3 = col
    end

    local infoOn = cfg.dist or cfg.tool or cfg.hpText
    o.info.Visible = infoOn
    if infoOn then
        if cfg.tool and now - o.toolT > 0.5 then
            o.toolT = now
            local tl = e.char:FindFirstChildOfClass("Tool")
            o.tool = tl and tl.Name or ""
        end
        local s = cfg.dist and ("[" .. math.floor(dist) .. " м]") or ""
        if cfg.hpText then s = s .. (s ~= "" and " " or "") .. math.floor(hp) .. " HP" end
        if cfg.tool and o.tool ~= "" then s = s .. (s ~= "" and " " or "") .. o.tool end
        o.info.Position = vpos(round(cx - 100), y + h + 2)
        setText(o.info, s)
    end

    local p = math.clamp(hp / mhp, 0, 1)
    o.hp = o.hp + (p - o.hp) * 0.3
    o.hpBack.Visible = cfg.health
    if cfg.health then
        o.hpBack.Position = vpos(x - 5 - th, y)
        o.hpBack.Size = UDim2.fromOffset(th + 2, h)
        o.hpFill.Size = UDim2.fromScale(1, o.hp)
        o.hpFill.BackgroundColor3 = C(255, 60, 60):Lerp(C(70, 255, 110), o.hp)
    end

    o.tracer.Visible = cfg.tracers
    if cfg.tracers then
        o.tracer.BackgroundColor3 = col
        local from = cfg.tracerFrom == "Центр" and Vector2.new(vp.X / 2, vp.Y / 2) or Vector2.new(vp.X / 2, vp.Y)
        setLine(o.tracer, from, Vector2.new(cx, y + h), th)
    end

    local head = e.head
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
local RAD = 60
local radar = new("Frame", {
    Size = UDim2.fromOffset(RAD * 2, RAD * 2), Position = UDim2.fromOffset(84, 64), BackgroundColor3 = BG,
    BackgroundTransparency = 0.3, BorderSizePixel = 0, Visible = false, Active = true,
}, gui)
corner(radar, RAD)
local radarStroke = new("UIStroke", { Thickness = 1, Transparency = 0.3 }, radar)
bind(radarStroke, "Color")
local radarMe = new("Frame", {
    Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = WHITE, BorderSizePixel = 0, ZIndex = 3,
}, radar)
corner(radarMe, 3)
makeDrag(radar, radar)
local radarDots = {}
local function updateRadar(cam, lockKey)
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
                    Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, ZIndex = 3,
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

-- ============ аимбот ============
local silentTarget, silentPos, silentEnt, stickyKey = nil, nil, nil, nil
local trigHeld, hooked = true, false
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
    if UIS.MouseBehavior ~= Enum.MouseBehavior.Default or isTouch then return cam.ViewportSize / 2 end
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
        if hit.CanCollide == false or hit.Transparency >= 0.9 or (model and model:FindFirstChildOfClass("Humanoid")) then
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
-- ИСПРАВЛЕНО: упреждение только по горизонтали, с жёстким лимитом (раньше задирало аим вверх на дистанции)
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
    return pos
end
local function getTarget(cam, center, now)
    local camPos = cam.CFrame.Position
    local bestE, bestPart, bestPos, bestVal = nil, nil, nil, math.huge
    for i = 1, entN do
        local e = entList[i]
        local hp = hpOf(e)
        if e.hrp.Parent and hp > 0 and not (cfg.aimTeam and e.team) and not (cfg.skipFF and e.ff) then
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
local function camAim(cam, pos, dt, now)
    local cf = cam.CFrame
    if cfg.humanize > 0 then
        local d = (pos - cf.Position).Magnitude
        local k = cfg.humanize * 0.004 * d
        pos = pos + Vector3.new(math.noise(now * 2.1, 1, 0), math.noise(now * 1.7, 2, 0), math.noise(now * 2.4, 3, 0)) * k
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

local lastFb, espWasOn = 0, false
local function frameStep(dt)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local now = os.clock()
    calcOffset()
    local camPos = cam.CFrame.Position
    camPosC, camLookC = camPos, cam.CFrame.LookVector
    local myChar = lp.Character
    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
    if myHrp then myPosC = myHrp.Position end
    local myTool = myChar and myChar:FindFirstChildOfClass("Tool")
    local th = myTool and (myTool:FindFirstChild("Handle") or myTool:FindFirstChildWhichIsA("BasePart"))
    toolPosC = th and th.Position or myPosC

    if now - lastScan > 0.25 then
        lastScan = now
        scanEntities(camPos)
    end
    if cfg.fovOn then cam.FieldOfView = cfg.fovVal end

    local vp = cam.ViewportSize
    local c = aimCenter(cam)
    local showFov = cfg.aim and cfg.showFov
    fovCircle.Visible = showFov
    if showFov then
        fovCircle.Position = vpos(round(c.X), round(c.Y))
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

    local drawn = false
    if silentTarget and cfg.showLock then
        local sp = cam:WorldToViewportPoint(silentPos)
        if sp.Z > 0 then
            drawn = true
            local ax, ay = round(sp.X), round(sp.Y)
            lockRing.Visible, lockLine.Visible = true, true
            lockRing.Position = vpos(ax, ay)
            setLine(lockLine, Vector2.new(c.X, c.Y), Vector2.new(ax, ay), 1)
        end
    end
    if not drawn then lockRing.Visible, lockLine.Visible = false, false end

    chamBudget = 31
    local lockKey = silentEnt and silentEnt.key or nil
    if cfg.esp then
        espWasOn = true
        for i = 1, entN do safe("esp", drawEsp, entList[i], cam, camPos, vp, lockKey, now) end
        for key in pairs(espObjs) do
            if not ents[key] then destroyEsp(key) end
        end
    elseif espWasOn then
        espWasOn = false
        for _, o in pairs(espObjs) do hideEsp(o) end
    end
    updateRadar(cam, lockKey)
end
RunService:BindToRenderStep(RS_NAME, Enum.RenderPriority.Last.Value, function(dt)
    safe("кадр", frameStep, dt)
end)

-- ============ тихий аим + анти-кик (хуки; если экзекьютор не умеет — камера) ============
local wrap = newcclosure or function(f) return f end
local mouse = lp:GetMouse()
local function nearShooter(origin)
    return (origin - camPosC).Magnitude < 70 or (origin - myPosC).Magnitude < 70 or (origin - toolPosC).Magnitude < 70
end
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
local oldNC
pcall(function()
    if not (hookmetamethod and getnamecallmethod and checkcaller) then return end
    oldNC = hookmetamethod(game, "__namecall", wrap(function(self, ...)
        local m = getnamecallmethod()
        if alive and not checkcaller() then
            if cfg.antiKick and self == lp and type(m) == "string" and string.lower(m) == "kick" then
                return nil
            end
            if silentPos and silentOn() then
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
                elseif (m == "ViewportPointToRay" or m == "ScreenPointToRay") and typeof(self) == "Instance" and self:IsA("Camera") then
                    return Ray.new(camPosC, (silentPos - camPosC).Unit)
                elseif m == "GetMouseLocation" and self == UIS then
                    local cam = workspace.CurrentCamera
                    if cam then
                        local sp = cam:WorldToViewportPoint(silentPos)
                        return Vector2.new(sp.X, sp.Y)
                    end
                elseif (m == "FireServer" or m == "InvokeServer") and cfg.remoteSpoof and typeof(self) == "Instance" then
                    local a = table.pack(...)
                    local okH, mh = pcall(function() return mouse.Hit end)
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
    hooked = true
end)
if not hooked then notify("no hookmetamethod: camera aim") end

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
            if flyUp or UIS:IsKeyDown(Enum.KeyCode.Space) then vel = vel + Vector3.new(0, cfg.flySpeed, 0) end
            if flyDown or UIS:IsKeyDown(Enum.KeyCode.LeftControl) then vel = vel - Vector3.new(0, cfg.flySpeed, 0) end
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

-- ============ анимации хакерского интерфейса ============
local fpsAcc, fpsN = 0, 0
local nextGlitch, glitchEnd, rainRR = 2.5, 0, 1
local rtext = env.__leoRText
env.__leoRText = nil
connect(RunService.RenderStepped, function(rdt)
    local dt = math.min(rdt, 1 / 30)
    fpsAcc = fpsAcc + rdt
    fpsN = fpsN + 1
    if fpsAcc >= 0.5 then
        fpsLabel.Text = math.floor(fpsN / fpsAcc + 0.5) .. " fps"
        tgtLabel.Text = "цели:" .. entN
        fpsAcc, fpsN = 0, 0
    end
    local t = os.clock()
    fabStroke.Thickness = 2 + math.sin(t * 3) * 0.9
    if not shell.Visible then return end

    strokeGrad.Rotation = (t * 80) % 360
    hlineGrad.Offset = Vector2.new(((t * 0.6) % 2) - 1, 0)
    scan.Position = UDim2.fromOffset(0, ((t * 90) % (H + 80)) - 40)
    subLabel.Text = "root@leo:~$ v11" .. ((math.floor(t * 2) % 2 == 0) and "_" or " ")

    if rainLayer.Visible then
        for _, c in ipairs(rainCols) do
            c.y = c.y + c.v * dt
            if c.y > H then
                c.y = -250
                c.v = math.random(45, 130)
            end
            c.l.Position = UDim2.new(c.l.Position.X.Scale, c.l.Position.X.Offset, 0, round(c.y))
        end
        rainRR = rainRR % #rainCols + 1
        if rtext then rainCols[rainRR].l.Text = rtext(20) end
    end

    if t > nextGlitch then
        nextGlitch = t + math.random(25, 60) / 10
        glitchEnd = t + 0.14
        sfx(SND.snap, 0.12, 2.4)
    end
    local g = t < glitchEnd
    titleR.TextTransparency = g and 0.2 or 1
    titleC.TextTransparency = g and 0.2 or 1
    titleR.Position = UDim2.fromOffset(14 + (g and math.random(-5, -1) or 0), 3 + (g and math.random(-2, 2) or 0))
    titleC.Position = UDim2.fromOffset(14 + (g and math.random(1, 5) or 0), 3 + (g and math.random(-2, 2) or 0))
end)

-- ============ выгрузка ============
env.LeoHubUnload = function()
    alive = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() RunService:UnbindFromRenderStep(RS_NAME) end)
    pcall(restoreRecoil)
    pcall(resetChar)
    pcall(function() fullbrightStep(false) end)
    pcall(function() if gravApplied then workspace.Gravity = origGrav end end)
    pcall(function()
        for hrp, o in pairs(hbOrig) do
            if hrp.Parent then hrp.Size, hrp.Transparency, hrp.CanCollide = o[1], o[2], o[3] end
        end
    end)
    pcall(function()
        for part in pairs(ncParts) do if part.Parent then part.CanCollide = true end end
    end)
    pcall(function() if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = 70 end end)
    for key in pairs(espObjs) do pcall(destroyEsp, key) end
    pcall(function() gui:Destroy() end)
    env.LeoHubUnload = nil
end

-- ============ загрузочная последовательность (терминал) ============
task.spawn(function()
    uiScale.Scale = 0.01
    tw(uiScale, 0.4, { Scale = baseScale * (cfg.uiScale / 100) }, Enum.EasingStyle.Back)
    local boot = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = C(2, 4, 5), BorderSizePixel = 0, ZIndex = 100,
    }, shell)
    local bl = new("TextLabel", {
        Size = UDim2.new(1, -24, 1, -20), Position = UDim2.fromOffset(12, 10), BackgroundTransparency = 1, Text = "",
        Font = MONO, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        ZIndex = 101,
    }, boot)
    bind(bl, "TextColor3")
    local lines = {
        "> LEO//HUB v11 :: boot sequence",
        "[ OK ] core.ui ............ mounted",
        "[ OK ] render.esp ......... calibrated",
        "[ OK ] solver.aim ......... armed",
        "[ OK ] hook.namecall ...... " .. (hooked and "attached" or "unavailable"),
        "[ OK ] targets ............ players + bots",
        "> access granted_",
    }
    local acc = ""
    for _, ln in ipairs(lines) do
        for i = 1, #ln, 2 do
            if not alive then return end
            bl.Text = acc .. string.sub(ln, 1, i)
            if i % 6 == 1 then sfx(SND.click, 0.05, 2.2) end
            task.wait(0.01)
        end
        acc = acc .. ln .. "\n"
        bl.Text = acc
        task.wait(0.07)
    end
    task.wait(0.2)
    for _ = 1, 3 do
        if not alive then return end
        boot.BackgroundTransparency = 0.5
        task.wait(0.04)
        boot.BackgroundTransparency = 0
        task.wait(0.04)
    end
    sfx(SND.snap, 0.3, 1.5)
    tw(boot, 0.45, { BackgroundTransparency = 1 })
    tw(bl, 0.45, { TextTransparency = 1 })
    task.wait(0.5)
    boot:Destroy()
    notify("Leo Hub v11 online")
end)

end, function(e) return tostring(e) .. " | " .. tostring(debug.traceback()) end)

if not okMain then fatal(errMain) end
