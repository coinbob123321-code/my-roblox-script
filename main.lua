-- language: Luau, executor: delta/arceus/fluxus/krnl/codex, mobile + pc, Leo Hub v5
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local lp = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.LeoHubUnload then pcall(env.LeoHubUnload) end

local alive = true
local conns = {}
local dbg = { targets = 0, lastErr = nil }
local function connect(sig, fn)
    local c = sig:Connect(fn)
    table.insert(conns, c)
    return c
end

local cfg = {
    -- aim
    aim = false, aimMethod = "Camera+Silent", aimPart = "Head", aimTrigger = "Always",
    fov = 140, smooth = 6, predict = 0, hitChance = 100,
    aimTeam = true, aimWall = false, showFov = true, showLock = true,
    -- visuals
    esp = false, box = true, chams = true, names = true, health = true, dist = true,
    tracers = false, espTeam = true, espDist = 2000, fullbright = false,
    -- player
    speedOn = false, speed = 32, jumpOn = false, jump = 80, infjump = false,
    noclip = false, fly = false, flySpeed = 60, fovOn = false, fovVal = 90,
    -- combat extras
    noRecoil = false, hitbox = false, hitSize = 8, antiAfk = true,
    -- ui
    theme = "Matrix",
}

local THEMES = {
    Matrix = Color3.fromRGB(0, 255, 140),
    Ice = Color3.fromRGB(80, 200, 255),
    Ember = Color3.fromRGB(255, 110, 55),
    Acid = Color3.fromRGB(190, 255, 60),
    Rose = Color3.fromRGB(255, 70, 130),
    Violet = Color3.fromRGB(165, 110, 255),
}
local themeNames = { "Matrix", "Ice", "Ember", "Acid", "Rose", "Violet" }
local accent = THEMES.Matrix
local BG = Color3.fromRGB(6, 8, 11)
local PANEL = Color3.fromRGB(15, 19, 25)
local TEXT = Color3.fromRGB(225, 240, 235)
local DIM = Color3.fromRGB(150, 165, 168)
local MUTED = Color3.fromRGB(95, 115, 120)
local OFF = Color3.fromRGB(32, 38, 46)

local accentBound, refreshers, gradBound, spinners = {}, {}, {}, {}

local function mkGrad(c)
    return ColorSequence.new({
        ColorSequenceKeypoint.new(0, c),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(24, 28, 36)),
        ColorSequenceKeypoint.new(1, c),
    })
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
local function setAccent(c)
    accent = c
    for i = #accentBound, 1, -1 do
        local b = accentBound[i]
        if b[1] and b[1].Parent then b[1][b[2]] = c else table.remove(accentBound, i) end
    end
    for _, g in ipairs(gradBound) do
        if g.Parent then g.Color = mkGrad(c) end
    end
    for _, f in ipairs(refreshers) do pcall(f) end
end
accent = THEMES[cfg.theme] or accent

-- helpers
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
    return i.UserInputType == Enum.UserInputType.MouseButton1
        or i.UserInputType == Enum.UserInputType.Touch
end
local function isMove(i)
    return i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch
end
local function setLine(f, a, b)
    local d = b - a
    f.Size = UDim2.fromOffset(math.max(d.Magnitude, 1), 1)
    f.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
    f.Rotation = math.deg(math.atan2(d.Y, d.X))
end
local function setRect(f, x, y, w, h)
    f.Position = UDim2.fromOffset(math.floor(x), math.floor(y))
    f.Size = UDim2.fromOffset(math.max(1, math.floor(w)), math.max(1, math.floor(h)))
end

local function getParent()
    local ok, ui = pcall(function() return gethui and gethui() end)
    if ok and ui then return ui end
    local ok2 = pcall(function() return game:GetService("CoreGui"):GetChildren() end)
    if ok2 then return game:GetService("CoreGui") end
    return lp:WaitForChild("PlayerGui")
end

local root = getParent()
local old = root:FindFirstChild("LeoHub")
if old then old:Destroy() end

local gui = new("ScreenGui", {
    Name = "LeoHub", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
}, root)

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

-- layers under the menu
local espLayer = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 }, gui)

local fovCircle = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1, Visible = false,
}, gui)
corner(fovCircle, 999)
local fovStroke = new("UIStroke", { Thickness = 1, Color = Color3.new(1, 1, 1), Transparency = 0.1 }, fovCircle)
bindGrad(new("UIGradient", {}, fovStroke), 90)

local lockRing = new("Frame", {
    Size = UDim2.fromOffset(18, 18), AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 1, Visible = false,
}, gui)
corner(lockRing, 999)
new("UIStroke", { Thickness = 2, Color = Color3.fromRGB(255, 60, 70) }, lockRing)
local lockLine = new("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 60, 70),
    BackgroundTransparency = 0.5, BorderSizePixel = 0, Visible = false,
}, gui)

-- notifications
local notifHolder = new("Frame", {
    Size = UDim2.fromOffset(230, 300), Position = UDim2.new(1, -240, 0, 10),
    BackgroundTransparency = 1,
}, gui)
new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, notifHolder)

local function notify(text)
    local outer = new("Frame", { Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1 }, notifHolder)
    local f = new("Frame", {
        Size = UDim2.fromScale(1, 1), Position = UDim2.new(1, 40, 0, 0),
        BackgroundColor3 = BG, BackgroundTransparency = 0.06, BorderSizePixel = 0,
    }, outer)
    corner(f, 4)
    local st = new("UIStroke", { Thickness = 1, Transparency = 0.55 }, f)
    bind(st, "Color")
    local bar = new("Frame", { Size = UDim2.new(0, 2, 1, 0), BorderSizePixel = 0 }, f)
    bind(bar, "BackgroundColor3")
    new("TextLabel", {
        Size = UDim2.new(1, -14, 1, 0), Position = UDim2.fromOffset(10, 0),
        BackgroundTransparency = 1, Text = "> " .. text, TextColor3 = TEXT,
        Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
    }, f)
    local prog = new("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1), BorderSizePixel = 0 }, f)
    bind(prog, "BackgroundColor3")
    tw(f, 0.35, { Position = UDim2.new(0, 0, 0, 0) }, Enum.EasingStyle.Back)
    tw(prog, 1.9, { Size = UDim2.new(0, 0, 0, 1) }, Enum.EasingStyle.Linear)
    task.delay(1.9, function()
        if f.Parent then
            tw(f, 0.25, { Position = UDim2.new(1, 40, 0, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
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
            notify("err " .. string.sub(msg, 1, 36))
        end
    end
    return ok, res
end

-- main window (canvas group = fade + scale animation)
local main = new("CanvasGroup", {
    Size = UDim2.fromOffset(480, 310), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = BG, BorderSizePixel = 0,
    GroupTransparency = 1, Visible = false, Active = true,
}, gui)
corner(main, 8)
local uiScale = new("UIScale", {}, main)
local baseScale = 1
local openT, openGoal = 0, 1

local function calcScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    baseScale = math.clamp(math.min(vp.X / 520, vp.Y / 340), 0.55, 1.1)
end
calcScale()
if workspace.CurrentCamera then
    connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), calcScale)
end

-- background
local bg = new("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0, ClipsDescendants = true,
}, main)
new("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 14, 16)),
        ColorSequenceKeypoint.new(0.5, Color3.fromRGB(5, 7, 10)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(11, 9, 18)),
    }),
    Rotation = 40,
}, bg)

-- matrix rain
local pool = {}
for c in ("01ABCDEF<>/{}[]#$%&*+=ZX"):gmatch(".") do pool[#pool + 1] = c end
local COLS, LEN = 24, 14
local rain = {}
for i = 1, COLS do
    local lbl = new("TextLabel", {
        Size = UDim2.fromOffset(20, LEN * 12), Position = UDim2.fromOffset((i - 1) * 20 + 2, -200),
        BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 10,
        TextTransparency = 0.7, TextYAlignment = Enum.TextYAlignment.Top,
    }, bg)
    bind(lbl, "TextColor3")
    new("UIGradient", {
        Rotation = 90,
        Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 0.1) }),
    }, lbl)
    rain[i] = { f = lbl, x = (i - 1) * 20 + 2, y = math.random() * 400 - 100, sp = 25 + math.random() * 45, acc = math.random() }
end

local orbOuter = new("Frame", {
    Size = UDim2.fromOffset(260, 260), AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 0.95, BorderSizePixel = 0,
}, bg)
corner(orbOuter, 130)
bind(orbOuter, "BackgroundColor3")
local orbInner = new("Frame", {
    Size = UDim2.fromOffset(140, 140), AnchorPoint = Vector2.new(0.5, 0.5),
    BackgroundTransparency = 0.91, BorderSizePixel = 0,
}, bg)
corner(orbInner, 70)
bind(orbInner, "BackgroundColor3")

-- header
local header = new("Frame", { Size = UDim2.new(1, 0, 0, 38), BackgroundTransparency = 1 }, main)
local mark = new("Frame", { Size = UDim2.fromOffset(6, 6), Position = UDim2.fromOffset(14, 16), BorderSizePixel = 0 }, header)
bind(mark, "BackgroundColor3")

local function titleLabel(color, trans)
    return new("TextLabel", {
        Size = UDim2.fromOffset(100, 38), Position = UDim2.fromOffset(26, 0),
        BackgroundTransparency = 1, Text = "LEO//HUB", TextColor3 = color, TextTransparency = trans,
        Font = Enum.Font.SciFi, TextSize = 16, TextXAlignment = Enum.TextXAlignment.Left,
    }, header)
end
local ghostA = titleLabel(Color3.fromRGB(0, 255, 255), 1)
local ghostB = titleLabel(Color3.fromRGB(255, 0, 90), 1)
local title = titleLabel(TEXT, 0)

local sub = new("TextLabel", {
    Size = UDim2.fromOffset(110, 38), Position = UDim2.fromOffset(130, 1),
    BackgroundTransparency = 1, Text = "", TextColor3 = MUTED,
    Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left,
}, header)
local tgtLabel = new("TextLabel", {
    Size = UDim2.fromOffset(60, 38), Position = UDim2.new(1, -176, 0, 0),
    BackgroundTransparency = 1, Text = "0 tgt", TextColor3 = MUTED,
    Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
}, header)
local fpsLabel = new("TextLabel", {
    Size = UDim2.fromOffset(70, 38), Position = UDim2.new(1, -114, 0, 0),
    BackgroundTransparency = 1, Text = "-- fps", TextColor3 = MUTED,
    Font = Enum.Font.Code, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Right,
}, header)
local minBtn = new("TextButton", {
    Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -34, 0, 7),
    BackgroundColor3 = PANEL, BackgroundTransparency = 0.2, Text = "-", TextColor3 = TEXT,
    Font = Enum.Font.GothamBold, TextSize = 14, AutoButtonColor = false, BorderSizePixel = 0,
}, header)
corner(minBtn, 4)
connect(minBtn.MouseEnter, function() tw(minBtn, 0.12, { BackgroundColor3 = Color3.fromRGB(255, 60, 70) }) end)
connect(minBtn.MouseLeave, function() tw(minBtn, 0.12, { BackgroundColor3 = PANEL }) end)
connect(minBtn.Activated, function() openGoal = 0 end)
makeDrag(header, main)

-- floating button + pulse ring
local fab = new("TextButton", {
    Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0, 10, 0.5, -20),
    Text = "L", TextColor3 = BG, Font = Enum.Font.SciFi, TextSize = 20,
    AutoButtonColor = false, BorderSizePixel = 0,
}, gui)
corner(fab, 8)
bind(fab, "BackgroundColor3")
local fabRing = new("Frame", {
    Size = UDim2.fromOffset(40, 40), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1,
}, fab)
corner(fabRing, 10)
local fabStroke = new("UIStroke", { Thickness = 1.5 }, fabRing)
bind(fabStroke, "Color")
makeDrag(fab, fab, function() openGoal = (openGoal == 1) and 0 or 1 end)

-- tabs
local tabBar = new("Frame", { Size = UDim2.new(1, -20, 0, 26), Position = UDim2.fromOffset(10, 40), BackgroundTransparency = 1 }, main)
new("Frame", {
    Size = UDim2.new(1, -20, 0, 1), Position = UDim2.fromOffset(10, 67),
    BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 0.92, BorderSizePixel = 0,
}, main)
local indicator = new("Frame", {
    Size = UDim2.new(0.25, -12, 0, 2), Position = UDim2.new(0, 6, 1, -2), BorderSizePixel = 0, ZIndex = 2,
}, tabBar)
bind(indicator, "BackgroundColor3")
local content = new("Frame", {
    Size = UDim2.new(1, -20, 1, -76), Position = UDim2.fromOffset(10, 72),
    BackgroundTransparency = 1, ClipsDescendants = true,
}, main)

local tabs, tabCount = {}, 0
local function selectTab(name)
    for n, t in pairs(tabs) do
        local on = n == name
        tw(t.btn, 0.15, { TextColor3 = on and TEXT or MUTED })
        if on then
            t.page.Visible = true
            t.page.Position = UDim2.fromOffset(18, 0)
            tw(t.page, 0.28, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quint)
        else
            t.page.Visible = false
        end
    end
    tw(indicator, 0.28, { Position = UDim2.new((tabs[name].idx - 1) * 0.25, 6, 1, -2) }, Enum.EasingStyle.Quint)
end

local function addTab(name)
    tabCount += 1
    local page = new("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
        ScrollBarThickness = 2, CanvasSize = UDim2.new(),
        AutomaticCanvasSize = Enum.AutomaticSize.Y, Visible = false,
    }, content)
    bind(page, "ScrollBarImageColor3")
    new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, page)
    new("UIPadding", { PaddingRight = UDim.new(0, 5), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 6) }, page)
    local b = new("TextButton", {
        Size = UDim2.fromScale(0.25, 1), Position = UDim2.fromScale((tabCount - 1) * 0.25, 0),
        BackgroundTransparency = 1, Text = name, TextColor3 = MUTED,
        Font = Enum.Font.Code, TextSize = 12, AutoButtonColor = false,
    }, tabBar)
    tabs[name] = { btn = b, page = page, idx = tabCount }
    connect(b.Activated, function() selectTab(name) end)
    return page
end

-- controls
local orderN = 0
local function nxt() orderN += 1 return orderN end

local function addSection(page, text)
    local l = new("TextLabel", {
        Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "// " .. string.lower(text),
        TextColor3 = MUTED, Font = Enum.Font.Code, TextSize = 11, LayoutOrder = nxt(),
        TextXAlignment = Enum.TextXAlignment.Left,
    }, page)
    local ln = new("Frame", {
        Size = UDim2.new(1, -(#text * 7 + 34), 0, 1), Position = UDim2.new(0, #text * 7 + 30, 0.5, 0),
        BorderSizePixel = 0, BackgroundTransparency = 0.6,
    }, l)
    bind(ln, "BackgroundColor3")
    new("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }) }, ln)
end

local function rowFrame(page, h)
    local r = new("Frame", {
        Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = PANEL, BackgroundTransparency = 0.35,
        BorderSizePixel = 0, LayoutOrder = nxt(),
    }, page)
    corner(r, 4)
    new("UIStroke", { Color = Color3.new(1, 1, 1), Transparency = 0.94, Thickness = 1 }, r)
    connect(r.MouseEnter, function() tw(r, 0.12, { BackgroundTransparency = 0.12 }) end)
    connect(r.MouseLeave, function() tw(r, 0.12, { BackgroundTransparency = 0.35 }) end)
    return r
end
local function rowLabel(r, text, h)
    return new("TextLabel", {
        Size = UDim2.new(1, -130, 0, h or 34), Position = UDim2.fromOffset(12, 0),
        BackgroundTransparency = 1, Text = text, TextColor3 = DIM,
        Font = Enum.Font.GothamMedium, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
    }, r)
end
local function flash(r)
    local f = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = accent, BackgroundTransparency = 0.7,
        BorderSizePixel = 0, ZIndex = 5,
    }, r)
    corner(f, 4)
    tw(f, 0.4, { BackgroundTransparency = 1 })
    task.delay(0.45, function() f:Destroy() end)
end

local function addToggle(page, text, key, cb)
    local r = rowFrame(page, 34)
    local lab = rowLabel(r, text)
    local ind = new("Frame", {
        Size = UDim2.new(0, 2, 0, 0), AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.fromScale(0, 0.5), BorderSizePixel = 0,
    }, r)
    bind(ind, "BackgroundColor3")
    local sw = new("TextButton", {
        Size = UDim2.fromOffset(34, 16), Position = UDim2.new(1, -44, 0.5, -8),
        Text = "", AutoButtonColor = false, BackgroundColor3 = OFF, BorderSizePixel = 0,
    }, r)
    corner(sw, 3)
    local glow = new("UIStroke", { Thickness = 1, Transparency = 1 }, sw)
    bind(glow, "Color")
    local knob = new("Frame", {
        Size = UDim2.fromOffset(12, 12), Position = UDim2.fromOffset(2, 2),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, sw)
    corner(knob, 2)
    local function render()
        local on = cfg[key]
        tw(sw, 0.18, { BackgroundColor3 = on and accent or OFF })
        tw(knob, 0.24, { Position = on and UDim2.fromOffset(20, 2) or UDim2.fromOffset(2, 2) }, Enum.EasingStyle.Back)
        tw(ind, 0.22, { Size = UDim2.new(0, 2, on and 0.6 or 0, 0) })
        tw(lab, 0.18, { TextColor3 = on and TEXT or DIM })
        tw(glow, 0.2, { Transparency = on and 0.3 or 1 })
    end
    table.insert(refreshers, render)
    connect(sw.Activated, function()
        cfg[key] = not cfg[key]
        render()
        flash(r)
        if cb then pcall(cb, cfg[key]) end
        notify(string.lower(text) .. "  " .. (cfg[key] and "on" or "off"))
    end)
    render()
end

local function addSlider(page, text, key, min, max, step, suffix)
    step = step or 1
    local r = rowFrame(page, 46)
    rowLabel(r, text, 26)
    local val = new("TextLabel", {
        Size = UDim2.fromOffset(80, 26), Position = UDim2.new(1, -90, 0, 0),
        BackgroundTransparency = 1, Font = Enum.Font.Code,
        TextSize = 12, TextXAlignment = Enum.TextXAlignment.Right,
    }, r)
    bind(val, "TextColor3")
    local hit = new("Frame", {
        Size = UDim2.new(1, -24, 0, 18), Position = UDim2.fromOffset(12, 25),
        BackgroundTransparency = 1, Active = true,
    }, r)
    local bar = new("Frame", {
        Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 0.5, -1),
        BackgroundColor3 = OFF, BorderSizePixel = 0,
    }, hit)
    local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BorderSizePixel = 0 }, bar)
    bind(fill, "BackgroundColor3")
    local thumb = new("Frame", {
        Size = UDim2.fromOffset(8, 12), AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, bar)
    corner(thumb, 2)
    local ts = new("UIStroke", { Thickness = 1, Transparency = 0.5 }, thumb)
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
            tw(thumb, 0.15, { Size = UDim2.fromOffset(8, 12) })
        end
    end)
    refresh()
end

local function addCycle(page, text, key, options, cb)
    local r = rowFrame(page, 34)
    rowLabel(r, text)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(108, 22), Position = UDim2.new(1, -118, 0.5, -11),
        BackgroundColor3 = OFF, Text = cfg[key], TextColor3 = TEXT,
        Font = Enum.Font.Code, TextSize = 11, AutoButtonColor = false, BorderSizePixel = 0,
    }, r)
    corner(b, 4)
    local st = new("UIStroke", { Thickness = 1, Transparency = 0.6 }, b)
    bind(st, "Color")
    connect(b.Activated, function()
        local idx = table.find(options, cfg[key]) or 1
        cfg[key] = options[idx % #options + 1]
        b.Text = cfg[key]
        flash(r)
        if cb then pcall(cb, cfg[key]) end
    end)
end

local function addButton(page, text, cb)
    local b = new("TextButton", {
        Size = UDim2.new(1, 0, 0, 32), Text = text, TextColor3 = BG, LayoutOrder = nxt(),
        Font = Enum.Font.GothamBold, TextSize = 12, AutoButtonColor = false, BorderSizePixel = 0,
    }, page)
    corner(b, 5)
    bind(b, "BackgroundColor3")
    connect(b.Activated, function()
        b.BackgroundTransparency = 0.6
        tw(b, 0.3, { BackgroundTransparency = 0 })
        pcall(cb)
    end)
end

-- game helpers
local function sameTeam(plr)
    if plr.Team ~= nil and lp.Team ~= nil then return plr.Team == lp.Team end
    if not plr.Neutral and not lp.Neutral then return plr.TeamColor == lp.TeamColor end
    return false
end

local function getParts(plr)
    local char = plr.Character
    if not char then return end
    local hum = char:FindFirstChildOfClass("Humanoid")
    local hrp = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("UpperTorso")
        or char:FindFirstChild("Torso") or char.PrimaryPart or char:FindFirstChildWhichIsA("BasePart")
    if not hrp then return end
    if hum and hum.Health <= 0 then return end
    local part = hrp
    if cfg.aimPart == "Head" then part = char:FindFirstChild("Head") or hrp end
    return char, hum, hrp, part
end

local function resetChar()
    local char = lp.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if hum then
        hum.WalkSpeed = 16
        hum.JumpPower = 50
    end
end

-- fly
local flyBV, flyBG
local flyUp, flyDown = false, false
local function stopFly()
    if flyBV then flyBV:Destroy() flyBV = nil end
    if flyBG then flyBG:Destroy() flyBG = nil end
end

-- fullbright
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

-- hitbox expander
local hbOrig = setmetatable({}, { __mode = "k" })
local function hitboxStep()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp then
            local char = plr.Character
            local hrp = char and char:FindFirstChild("HumanoidRootPart")
            if hrp then
                if cfg.hitbox and not (cfg.aimTeam and sameTeam(plr)) then
                    if not hbOrig[hrp] then hbOrig[hrp] = { hrp.Size, hrp.Transparency, hrp.CanCollide } end
                    hrp.Size = Vector3.new(cfg.hitSize, cfg.hitSize, cfg.hitSize)
                    hrp.Transparency = 0.75
                    hrp.CanCollide = false
                elseif hbOrig[hrp] then
                    hrp.Size, hrp.Transparency, hrp.CanCollide = hbOrig[hrp][1], hbOrig[hrp][2], hbOrig[hrp][3]
                    hbOrig[hrp] = nil
                end
            end
        end
    end
end

-- no recoil / no spread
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

local function restoreRecoil()
    for _, f in ipairs(recoilBackup) do pcall(f) end
    recoilBackup = {}
end

local function hookChar(char)
    connect(char.ChildAdded, function(c)
        if cfg.noRecoil and c:IsA("Tool") then
            task.delay(0.4, function()
                if alive and cfg.noRecoil then scanRecoil() end
            end)
        end
    end)
end
if lp.Character then hookChar(lp.Character) end
connect(lp.CharacterAdded, hookChar)

-- pages
local aimPage = addTab("AIM")
local espPage = addTab("ESP")
local plrPage = addTab("PLAYER")
local setPage = addTab("MISC")

addSection(aimPage, "aimbot")
addToggle(aimPage, "Aimbot", "aim")
addCycle(aimPage, "Method", "aimMethod", { "Camera+Silent", "Camera", "Mouse", "Silent" })
addCycle(aimPage, "Target", "aimPart", { "Head", "Torso" })
addCycle(aimPage, "Trigger", "aimTrigger", { "Always", "RMB", "LMB" })
addSection(aimPage, "tuning")
addSlider(aimPage, "FOV radius", "fov", 40, 600, 5, "px")
addSlider(aimPage, "Hit chance", "hitChance", 10, 100, 5, "%")
addSlider(aimPage, "Smoothness", "smooth", 1, 20, 1, "")
addSlider(aimPage, "Prediction", "predict", 0, 30, 1, "")
addSection(aimPage, "checks")
addToggle(aimPage, "Team check", "aimTeam")
addToggle(aimPage, "Wall check", "aimWall")
addToggle(aimPage, "Show FOV circle", "showFov")
addToggle(aimPage, "Show lock marker", "showLock")

addSection(espPage, "esp")
addToggle(espPage, "Enable ESP", "esp")
addToggle(espPage, "Corner box", "box")
addToggle(espPage, "Chams", "chams")
addToggle(espPage, "Name", "names")
addToggle(espPage, "Health bar", "health")
addToggle(espPage, "Distance", "dist")
addToggle(espPage, "Tracers", "tracers")
addToggle(espPage, "Hide teammates", "espTeam")
addSlider(espPage, "Max distance", "espDist", 100, 5000, 50, "st")
addSection(espPage, "world")
addToggle(espPage, "Fullbright", "fullbright", function(on) if not on then fullbrightStep(false) end end)

addSection(plrPage, "movement")
addToggle(plrPage, "Fly", "fly", function(on) if not on then stopFly() end end)
addSlider(plrPage, "Fly speed", "flySpeed", 20, 250, 5, "")
addToggle(plrPage, "Noclip", "noclip")
addToggle(plrPage, "Speed", "speedOn", function(on) if not on then resetChar() end end)
addSlider(plrPage, "Speed value", "speed", 16, 200, 1, "")
addToggle(plrPage, "Jump power", "jumpOn", function(on) if not on then resetChar() end end)
addSlider(plrPage, "Jump value", "jump", 50, 300, 5, "")
addToggle(plrPage, "Infinite jump", "infjump")
addSection(plrPage, "camera")
addToggle(plrPage, "Custom FOV", "fovOn", function(on)
    if not on and workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = 70 end
end)
addSlider(plrPage, "FOV value", "fovVal", 40, 120, 1, "")

addSection(setPage, "combat")
addToggle(setPage, "No recoil / spread", "noRecoil", function(on)
    if on then scanRecoil() else restoreRecoil() end
end)
addToggle(setPage, "Hitbox expander", "hitbox")
addSlider(setPage, "Hitbox size", "hitSize", 2, 25, 1, "")
addSection(setPage, "system")
addToggle(setPage, "Anti AFK", "antiAfk")
addCycle(setPage, "Theme", "theme", themeNames, function(v) setAccent(THEMES[v]) end)
new("TextLabel", {
    Size = UDim2.new(1, 0, 0, 30), BackgroundTransparency = 1, TextWrapped = true, LayoutOrder = nxt(),
    Text = "L button toggles the menu. PC: RightShift. Drag the header to move. Mouse method = PC executors only.",
    TextColor3 = MUTED, Font = Enum.Font.Code, TextSize = 10,
    TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
}, setPage)
addButton(setPage, "UNLOAD", function() if env.LeoHubUnload then env.LeoHubUnload() end end)

selectTab("AIM")

-- overlay decor: border, brackets, scanline
local borderFrame = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 10 }, main)
corner(borderFrame, 8)
local bStroke = new("UIStroke", { Thickness = 1.5, Color = Color3.new(1, 1, 1) }, borderFrame)
bindGrad(new("UIGradient", {}, bStroke), 45)

local brackets = {}
local function bracket(ax, ay)
    local px, py = ax == 0 and 5 or -5, ay == 0 and 5 or -5
    local h = new("Frame", {
        Size = UDim2.fromOffset(12, 2), AnchorPoint = Vector2.new(ax, ay),
        Position = UDim2.new(ax, px, ay, py), BorderSizePixel = 0, ZIndex = 11,
    }, main)
    local v = new("Frame", {
        Size = UDim2.fromOffset(2, 12), AnchorPoint = Vector2.new(ax, ay),
        Position = UDim2.new(ax, px, ay, py), BorderSizePixel = 0, ZIndex = 11,
    }, main)
    bind(h, "BackgroundColor3")
    bind(v, "BackgroundColor3")
    table.insert(brackets, h)
    table.insert(brackets, v)
end
bracket(0, 0) bracket(1, 0) bracket(0, 1) bracket(1, 1)

local scan = new("Frame", {
    Size = UDim2.new(1, 0, 0, 26), BackgroundTransparency = 0.92, BorderSizePixel = 0, ZIndex = 9,
}, main)
bind(scan, "BackgroundColor3")
new("UIGradient", {
    Rotation = 90,
    Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1),
    }),
}, scan)

-- fly buttons (mobile)
local function flyBtn(text, y, setter)
    local b = new("TextButton", {
        Size = UDim2.fromOffset(46, 46), Position = UDim2.new(1, -70, 1, y),
        BackgroundColor3 = BG, BackgroundTransparency = 0.25, Text = text, TextColor3 = TEXT,
        Font = Enum.Font.Code, TextSize = 12, AutoButtonColor = false, Visible = false, BorderSizePixel = 0,
    }, gui)
    corner(b, 6)
    local s = new("UIStroke", { Thickness = 1, Transparency = 0.2 }, b)
    bind(s, "Color")
    connect(b.InputBegan, function(i) if isPointer(i) then setter(true) end end)
    connect(b.InputEnded, function(i) if isPointer(i) then setter(false) end end)
    return b
end
local upBtn = flyBtn("UP", -190, function(v) flyUp = v end)
local dnBtn = flyBtn("DN", -136, function(v) flyDown = v end)

connect(UIS.InputBegan, function(i, gpe)
    if not gpe and i.KeyCode == Enum.KeyCode.RightShift then openGoal = (openGoal == 1) and 0 or 1 end
end)

-- esp
local espObjs = {}
local function makeEsp(plr)
    local o = { c = {}, hp = 1 }
    for i = 1, 8 do
        o.c[i] = new("Frame", { BorderSizePixel = 0, Visible = false }, espLayer)
    end
    o.name = new("TextLabel", {
        Size = UDim2.fromOffset(200, 14), BackgroundTransparency = 1, Visible = false,
        Font = Enum.Font.Code, TextSize = 12, TextStrokeTransparency = 0.3,
    }, espLayer)
    o.dist = new("TextLabel", {
        Size = UDim2.fromOffset(200, 14), BackgroundTransparency = 1, Visible = false,
        Font = Enum.Font.Code, TextSize = 11, TextStrokeTransparency = 0.3,
        TextColor3 = Color3.fromRGB(220, 230, 235),
    }, espLayer)
    o.hpBack = new("Frame", {
        BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.4,
        BorderSizePixel = 0, Visible = false,
    }, espLayer)
    o.hpFill = new("Frame", {
        Size = UDim2.fromScale(1, 1), AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.fromScale(0, 1), BorderSizePixel = 0,
    }, o.hpBack)
    o.tracer = new("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundTransparency = 0.35, Visible = false,
    }, espLayer)
    o.hl = new("Highlight", {
        FillTransparency = 0.6, OutlineTransparency = 0.1,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop, Enabled = false,
    }, gui)
    espObjs[plr] = o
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

local function destroyEsp(plr)
    local o = espObjs[plr]
    if o then
        for _, f in ipairs(o.c) do pcall(function() f:Destroy() end) end
        for _, k in ipairs({ "name", "dist", "hpBack", "tracer", "hl" }) do pcall(function() o[k]:Destroy() end) end
        espObjs[plr] = nil
    end
end
connect(Players.PlayerRemoving, destroyEsp)

local function espPlayer(plr, cam)
    local char, hum, hrp = getParts(plr)
    local o = espObjs[plr]
    local show, dist = false, 0
    if cfg.esp and char and not (cfg.espTeam and sameTeam(plr)) then
        dist = (hrp.Position - cam.CFrame.Position).Magnitude
        show = dist <= cfg.espDist
    end
    if not show then
        if o then hideEsp(o) end
        return false
    end
    o = o or makeEsp(plr)

    local _, size = char:GetBoundingBox()
    local hh = math.clamp(size.Y, 3, 10) / 2
    local top = cam:WorldToViewportPoint(hrp.Position + Vector3.new(0, hh, 0))
    local bot = cam:WorldToViewportPoint(hrp.Position - Vector3.new(0, hh, 0))
    if top.Z <= 0 or bot.Z <= 0 then
        hideEsp(o)
        return false
    end

    local col = sameTeam(plr) and Color3.fromRGB(70, 255, 130) or Color3.fromRGB(255, 70, 80)
    local h = math.abs(bot.Y - top.Y)
    local w = h * 0.55
    local cx = (top.X + bot.X) / 2
    local ty = math.min(top.Y, bot.Y)
    local x = cx - w / 2

    o.hl.Adornee = char
    o.hl.FillColor = col
    o.hl.OutlineColor = Color3.new(1, 1, 1)
    o.hl.Enabled = cfg.chams

    local L = math.max(4, math.min(w, h) * 0.3)
    local c = o.c
    for i = 1, 8 do
        c[i].Visible = cfg.box
        c[i].BackgroundColor3 = col
    end
    if cfg.box then
        setRect(c[1], x, ty, L, 1)
        setRect(c[2], x, ty, 1, L)
        setRect(c[3], x + w - L, ty, L, 1)
        setRect(c[4], x + w - 1, ty, 1, L)
        setRect(c[5], x, ty + h - 1, L, 1)
        setRect(c[6], x, ty + h - L, 1, L)
        setRect(c[7], x + w - L, ty + h - 1, L, 1)
        setRect(c[8], x + w - 1, ty + h - L, 1, L)
    end

    o.name.Visible = cfg.names
    o.name.Position = UDim2.fromOffset(cx - 100, ty - 16)
    o.name.Text = plr.DisplayName
    o.name.TextColor3 = col

    o.dist.Visible = cfg.dist
    o.dist.Position = UDim2.fromOffset(cx - 100, ty + h + 2)
    o.dist.Text = "[" .. math.floor(dist) .. "m]"

    local p = hum and math.clamp(hum.Health / math.max(hum.MaxHealth, 1), 0, 1) or 1
    o.hp = o.hp + (p - o.hp) * 0.25
    o.hpBack.Visible = cfg.health
    o.hpBack.Position = UDim2.fromOffset(x - 5, ty)
    o.hpBack.Size = UDim2.fromOffset(2, h)
    o.hpFill.Size = UDim2.fromScale(1, o.hp)
    o.hpFill.BackgroundColor3 = Color3.fromRGB(255, 60, 60):Lerp(Color3.fromRGB(70, 255, 110), o.hp)

    o.tracer.Visible = cfg.tracers
    if cfg.tracers then
        o.tracer.BackgroundColor3 = col
        setLine(o.tracer, Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y), Vector2.new(cx, ty + h))
    end
    return true
end

connect(RunService.RenderStepped, function()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local n = 0
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp then
            local ok, shown = safe("esp", espPlayer, plr, cam)
            if ok and shown then n += 1 end
        end
    end
    dbg.targets = n
end)

-- aimbot
local silentTarget, silentPos = nil, nil
local hooked = false

local function aimCenter(cam)
    if UIS.MouseBehavior ~= Enum.MouseBehavior.Default or (UIS.TouchEnabled and not UIS.MouseEnabled) then
        return cam.ViewportSize / 2
    end
    return UIS:GetMouseLocation()
end

local function triggerHeld()
    local t = cfg.aimTrigger
    if t == "RMB" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) end
    if t == "LMB" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) end
    return true
end

local function visible(cam, part)
    local origin = cam.CFrame.Position
    local ignore = { lp.Character, part.Parent }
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

local function getTarget(cam, center)
    local best, bestPos, bestDist = nil, nil, cfg.fov
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp and not (cfg.aimTeam and sameTeam(plr)) then
            local _, _, _, part = getParts(plr)
            if part then
                local pos = part.Position
                if cfg.predict > 0 then
                    pos = pos + part.AssemblyLinearVelocity * (cfg.predict / 100)
                end
                local sp, onScreen = cam:WorldToViewportPoint(pos)
                if onScreen then
                    local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
                    if d < bestDist and (not cfg.aimWall or visible(cam, part)) then
                        best, bestPos, bestDist = part, pos, d
                    end
                end
            end
        end
    end
    return best, bestPos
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

pcall(function() RunService:UnbindFromRenderStep("LeoHubAim") end)
RunService:BindToRenderStep("LeoHubAim", Enum.RenderPriority.Last.Value, function(dt)
    local cam = workspace.CurrentCamera
    if not cam then return end
    local c = aimCenter(cam)
    fovCircle.Visible = cfg.aim and cfg.showFov
    fovCircle.Position = UDim2.fromOffset(c.X, c.Y)
    fovCircle.Size = UDim2.fromOffset(cfg.fov * 2, cfg.fov * 2)
    if cfg.fovOn then cam.FieldOfView = cfg.fovVal end
    silentTarget, silentPos = nil, nil
    if cfg.aim then
        local ok, part, pos = pcall(getTarget, cam, c)
        if ok and part then
            silentTarget, silentPos = part, pos
            if triggerHeld() then
                local m = cfg.aimMethod
                if m == "Mouse" and mousemoverel then
                    pcall(mouseAim, cam, pos, c)
                elseif m == "Camera" or m == "Camera+Silent" or m == "Mouse" or (m == "Silent" and not hooked) then
                    pcall(camAim, cam, pos, dt)
                end
            end
        end
    end
    fovStroke.Thickness = silentTarget and 2 or 1
    if silentTarget and cfg.showLock then
        local sp = cam:WorldToViewportPoint(silentPos)
        local a = Vector2.new(sp.X, sp.Y)
        lockRing.Visible = true
        lockRing.Position = UDim2.fromOffset(a.X, a.Y)
        local s = 18 + 4 * math.sin(os.clock() * 9)
        lockRing.Size = UDim2.fromOffset(s, s)
        lockLine.Visible = true
        setLine(lockLine, c, a)
    else
        lockRing.Visible = false
        lockLine.Visible = false
    end
end)

-- silent aim hooks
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
    return alive and cfg.aim and silentTarget ~= nil and silentPos ~= nil
        and (cfg.aimMethod == "Silent" or cfg.aimMethod == "Camera+Silent")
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
if not hooked then notify("no hookmetamethod: aim uses camera") end

-- movement + misc loop
connect(RunService.Heartbeat, function()
    safe("move", function()
        local char = lp.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local hrp = char and char:FindFirstChild("HumanoidRootPart")

        upBtn.Visible = cfg.fly
        dnBtn.Visible = cfg.fly

        if cfg.fullbright then fullbrightStep(true) end
        hitboxStep()

        if not hum or not hrp then return end
        if cfg.speedOn then hum.WalkSpeed = cfg.speed end
        if cfg.jumpOn then
            hum.UseJumpPower = true
            hum.JumpPower = cfg.jump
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

-- animation loop
local fpsAcc, fpsN = 0, 0
connect(RunService.RenderStepped, function(dt)
    local t = os.clock()

    openT += (openGoal - openT) * math.min(dt * 14, 1)
    if math.abs(openGoal - openT) < 0.004 then openT = openGoal end
    main.Visible = openT > 0.01
    main.GroupTransparency = 1 - openT
    uiScale.Scale = baseScale * (0.88 + 0.12 * openT)

    for _, s in ipairs(spinners) do
        if s[1].Parent then s[1].Rotation = (s[1].Rotation + s[2] * dt) % 360 end
    end

    local rt = (t % 1.8) / 1.8
    fabRing.Size = UDim2.fromOffset(40 + 26 * rt, 40 + 26 * rt)
    fabStroke.Transparency = 0.2 + 0.8 * rt

    fpsAcc += dt
    fpsN += 1
    if fpsAcc >= 0.5 then
        fpsLabel.Text = math.floor(fpsN / fpsAcc + 0.5) .. " fps"
        tgtLabel.Text = dbg.targets .. " tgt"
        fpsAcc, fpsN = 0, 0
    end

    if not main.Visible then return end

    mark.BackgroundTransparency = (math.sin(t * 5) > 0) and 0 or 0.6
    local pulse = 0.15 + 0.3 * (0.5 + 0.5 * math.sin(t * 3))
    for _, b in ipairs(brackets) do b.BackgroundTransparency = pulse end
    scan.Position = UDim2.new(0, 0, ((t * 0.28) % 1) * 1.15 - 0.08, 0)

    local ox, oy = 0.5 + 0.38 * math.sin(t * 0.35), 0.5 + 0.32 * math.cos(t * 0.27)
    orbOuter.Position = UDim2.fromScale(ox, oy)
    orbInner.Position = UDim2.fromScale(ox, oy)

    for _, c in ipairs(rain) do
        c.y += c.sp * dt
        if c.y > 320 then
            c.y = -LEN * 12
            c.sp = 25 + math.random() * 45
        end
        c.f.Position = UDim2.fromOffset(c.x, c.y)
        c.acc += dt
        if c.acc > 0.12 then
            c.acc = 0
            local s = {}
            for k = 1, LEN do s[k] = pool[math.random(#pool)] end
            c.f.Text = table.concat(s, "\n")
        end
    end
end)

-- glitch title
task.spawn(function()
    while alive do
        task.wait(2 + math.random() * 3)
        if not alive then break end
        for _ = 1, 5 do
            local dx = math.random(-3, 3)
            ghostA.Position = UDim2.fromOffset(26 + dx, 0)
            ghostB.Position = UDim2.fromOffset(26 - dx, 0)
            ghostA.TextTransparency = 0.35
            ghostB.TextTransparency = 0.35
            title.Position = UDim2.fromOffset(26 + math.random(-1, 1), 0)
            task.wait(0.045)
        end
        ghostA.TextTransparency, ghostB.TextTransparency = 1, 1
        title.Position = UDim2.fromOffset(26, 0)
    end
end)

-- typewriter subtitle + blinking cursor
task.spawn(function()
    local str = "v5.0 // root"
    for i = 1, #str do
        if not alive then return end
        sub.Text = string.sub(str, 1, i) .. "_"
        task.wait(0.06)
    end
    local on = true
    while alive do
        sub.Text = str .. (on and "_" or " ")
        on = not on
        task.wait(0.5)
    end
end)

-- boot overlay
task.spawn(function()
    local overlay = new("Frame", {
        Size = UDim2.fromScale(1, 1), BackgroundColor3 = BG, BorderSizePixel = 0, ZIndex = 30,
    }, main)
    local boot = new("TextLabel", {
        Size = UDim2.new(1, -32, 1, -32), Position = UDim2.fromOffset(16, 16), BackgroundTransparency = 1,
        Text = "", Font = Enum.Font.Code, TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, ZIndex = 31,
    }, overlay)
    bind(boot, "TextColor3")
    local lines = {
        "> leo.hub v5.0 // boot",
        "> render hook ......... ok",
        "> entity scanner ...... ok",
        function() return "> silent hook ......... " .. (hooked and "ok" or "fallback: camera") end,
        function() return "> mouse input .......... " .. (mousemoverel and "ok" or "n/a") end,
        "> access granted",
    }
    local buf = ""
    for _, ln in ipairs(lines) do
        local s = type(ln) == "function" and ln() or ln
        for i = 3, #s + 2, 3 do
            if not alive then return end
            boot.Text = buf .. string.sub(s, 1, math.min(i, #s)) .. "_"
            task.wait(0.012)
        end
        buf = buf .. s .. "\n"
    end
    boot.Text = buf
    task.wait(0.3)
    tw(overlay, 0.45, { BackgroundTransparency = 1 })
    tw(boot, 0.45, { TextTransparency = 1 })
    task.wait(0.5)
    overlay:Destroy()
    notify("leo hub v5 loaded")
end)

-- unload
env.LeoHubUnload = function()
    alive = false
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    pcall(function() RunService:UnbindFromRenderStep("LeoHubAim") end)
    for plr in pairs(espObjs) do destroyEsp(plr) end
    cfg.hitbox = false
    hitboxStep()
    fullbrightStep(false)
    restoreRecoil()
    stopFly()
    resetChar()
    if workspace.CurrentCamera then workspace.CurrentCamera.FieldOfView = 70 end
    gui:Destroy()
    env.LeoHubUnload = nil
end

-- silent aim needs hookmetamethod; if the game computes shots server-side, use Camera or Mouse method
-- Mouse method uses mousemoverel (PC executors); mobile falls back to Camera automatically
-- no recoil edits gun config tables via getgc, works only where recoil is stored as a number field
