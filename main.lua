-- Leo UI v37 — Mobile-Safe Silent + Full Suite
-- ESP Workspace-scan + Aimbot Pro + Trigger + Silent v5 + MoveCore v4

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local LocalPlayer = Players.LocalPlayer or Players:WaitForChild("LocalPlayer", 10)
if not LocalPlayer then warn("[Leo] LocalPlayer не найден"); return end
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
if not PlayerGui then warn("[Leo] PlayerGui не найден"); return end
local Camera = Workspace.CurrentCamera

local old = PlayerGui:FindFirstChild("LeoUI")
if old then old:Destroy() end

local isMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

-- ============================================================
-- STATE
-- ============================================================
local state = {
    esp = {
        enabled=false, box=false, name=false, health=false, distance=false,
        lines=false, skeleton=false, chams=false, hpText=false, trail=false,
        teamCheck=true, maxDist=2000,
        boxColor=Color3.fromRGB(0,255,255), nameColor=Color3.fromRGB(255,255,255),
        lineColor=Color3.fromRGB(255,0,0), skeletonColor=Color3.fromRGB(255,255,0),
        chamsColor=Color3.fromRGB(255,0,255),
        thickness=1, nameSize=11
    },
    aimbot = {
        enabled=false, radius=200, smooth=8, hitbox="Head",
        prediction=0.16, wallCheck=false, autoFire=false, maxDist=2000,
        fovColor=Color3.fromRGB(255,55,85), showFov=true, hitMarker=true,
        smoothing="Bezier"
    },
    trigger = {enabled=false, delay=0.05, maxDist=300, hitbox="Head"},
    silent = {
        enabled=false, radius=250, hitbox="Head", moveCamera=false, autoKill=false,
        killDelay=0.5, wallCheck=false, showCircle=true, maxDist=2000,
        fovColor=Color3.fromRGB(255,55,85), prediction=true
    },
    speedEnabled=false, speedValue=16,
    jumpEnabled=false, jumpValue=50,
    fly={enabled=false, speed=60},
    infJump=false, noclip=false, bhop=false,
    antiVoid=false, antiAfk=false, autoRespawn=false,
    fun = {rgb=false, invert=false, blur=false, nightVision=false, spin=false, spinSpeed=15},
    settings = {accent = "Красный", neon = false},
    connections={}
}

local flyConn, noclipConn, infJumpConn, bhopConn
local aimConn, triggerConn
local antiVoidConn, antiAfkConn, autoRespawnConn
local drawingESP = {}
local funConns = {}
local currentTarget = nil
local lastHitT = 0

-- ============================================================
-- MOVECORE v4
-- ============================================================
local MoveCore = {
    active=false, targetSpeed=16, currentSpeed=16,
    conn=nil, originalWalkSpeed=16, rampRate=3
}
local function cleanMoveCore()
    MoveCore.active = false
    if MoveCore.conn then pcall(function() MoveCore.conn:Disconnect() end); MoveCore.conn=nil end
    local ch = LocalPlayer.Character
    if ch then
        local hum = ch:FindFirstChildOfClass("Humanoid")
        if hum then hum.WalkSpeed = MoveCore.originalWalkSpeed end
    end
    state.speedEnabled = false
end
local function startMoveCore(spd)
    cleanMoveCore()
    local ch = LocalPlayer.Character
    if not ch then return end
    local hum = ch:FindFirstChildOfClass("Humanoid")
    if not hum then return end
    MoveCore.originalWalkSpeed = hum.WalkSpeed
    MoveCore.targetSpeed = spd
    MoveCore.currentSpeed = hum.WalkSpeed
    MoveCore.active = true
    state.speedEnabled = true
    MoveCore.conn = RunService.Heartbeat:Connect(function(dt)
        if not MoveCore.active then return end
        local curHum = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if not curHum then return end
        if MoveCore.currentSpeed < MoveCore.targetSpeed then
            MoveCore.currentSpeed = math.min(MoveCore.currentSpeed + MoveCore.rampRate*dt*60, MoveCore.targetSpeed)
        elseif MoveCore.currentSpeed > MoveCore.targetSpeed then
            MoveCore.currentSpeed = math.max(MoveCore.currentSpeed - MoveCore.rampRate*dt*60, MoveCore.targetSpeed)
        end
        curHum.WalkSpeed = MoveCore.currentSpeed
    end)
end
local function setMoveSpeed(v) MoveCore.targetSpeed = v end

-- ============================================================
-- ACCENTS
-- ============================================================
local ACCENTS = {
    ["Красный"]=Color3.fromRGB(255,55,85), ["Синий"]=Color3.fromRGB(60,130,255),
    ["Зелёный"]=Color3.fromRGB(60,220,130), ["Фиолетовый"]=Color3.fromRGB(180,80,255),
    ["Оранжевый"]=Color3.fromRGB(255,140,50), ["Голубой"]=Color3.fromRGB(60,220,255),
    ["Розовый"]=Color3.fromRGB(255,100,180), ["Белый"]=Color3.fromRGB(240,240,240),
}
local Theme = {
    bg=Color3.fromRGB(14,14,18), bg2=Color3.fromRGB(20,20,26), bg3=Color3.fromRGB(28,28,36),
    bgHover=Color3.fromRGB(38,38,48), accent=ACCENTS["Красный"],
    text=Color3.fromRGB(240,240,248), textDim=Color3.fromRGB(130,130,155),
    success=Color3.fromRGB(55,220,130), stroke=Color3.fromRGB(44,44,56),
    knob=Color3.fromRGB(255,255,255),
}
local UIRefs = { toggles={}, sliders={}, tabs={} }

local function applyAccentToAll()
    local a = Theme.accent
    if floatBtn then floatBtn.TextColor3=a; fStroke.Color=a end
    if accentBar then accentBar.BackgroundColor3=a end
    if closeBtn then closeBtn.TextColor3=a end
    if content then content.ScrollBarImageColor3=a end
    for _, b in pairs(tabButtons) do if b:GetAttribute("active") then b.BackgroundColor3=a end end
    for _, ref in ipairs(UIRefs.toggles) do if ref.btn and ref.on() then ref.btn.BackgroundColor3=a end end
    for _, ref in ipairs(UIRefs.sliders) do if ref.fill then ref.fill.BackgroundColor3=a end end
end
local function applyNeon()
    if state.settings.neon then
        mStroke.Color=Theme.accent; mStroke.Thickness=2
        fStroke.Color=Theme.accent; fStroke.Thickness=3
    else
        mStroke.Color=Theme.stroke; mStroke.Thickness=1
        fStroke.Color=Theme.accent; fStroke.Thickness=2
    end
end
local function setAccent(name)
    if ACCENTS[name] then Theme.accent=ACCENTS[name]; state.settings.accent=name; applyAccentToAll(); applyNeon() end
end

-- ============================================================
-- GUI
-- ============================================================
local gui = Instance.new("ScreenGui")
gui.Name="LeoUI"; gui.ResetOnSpawn=false; gui.IgnoreGuiInset=true
gui.DisplayOrder=999999; gui.Parent=PlayerGui

local floatBtn = Instance.new("TextButton")
floatBtn.Size=UDim2.new(0, isMobile and 40 or 46, 0, isMobile and 40 or 46)
floatBtn.Position=UDim2.new(0, 14, 0.5, -20)
floatBtn.BackgroundColor3=Theme.bg2; floatBtn.Text="L"
floatBtn.TextColor3=Theme.accent; floatBtn.TextSize=isMobile and 18 or 22
floatBtn.Font=Enum.Font.GothamBold; floatBtn.AutoButtonColor=false
floatBtn.Parent=gui
Instance.new("UICorner", floatBtn).CornerRadius=UDim.new(0,12)
local fStroke = Instance.new("UIStroke"); fStroke.Color=Theme.accent; fStroke.Thickness=2; fStroke.Parent=floatBtn

local menuWidth = isMobile and 340 or 560
local menuHeight = isMobile and 280 or 420
local menu = Instance.new("Frame")
menu.Size=UDim2.new(0, menuWidth, 0, menuHeight)
menu.Position=UDim2.new(0.5,-menuWidth/2,0.5,-menuHeight/2)
menu.BackgroundColor3=Theme.bg; menu.BorderSizePixel=0; menu.Visible=false
menu.Active=true; menu.ClipsDescendants=true; menu.Parent=gui
Instance.new("UICorner", menu).CornerRadius=UDim.new(0,12)
local mStroke = Instance.new("UIStroke"); mStroke.Color=Theme.stroke; mStroke.Thickness=1; mStroke.Parent=menu

local bgGrad = Instance.new("UIGradient")
bgGrad.Color=ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(18,18,24)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(10,10,14))
}
bgGrad.Rotation=135; bgGrad.Parent=menu

local topBar = Instance.new("Frame")
topBar.Size=UDim2.new(1,0,0, isMobile and 36 or 44)
topBar.BackgroundColor3=Theme.bg2; topBar.BorderSizePixel=0; topBar.ZIndex=3
topBar.Parent=menu
Instance.new("UICorner", topBar).CornerRadius=UDim.new(0,12)
local topBarFix = Instance.new("Frame")
topBarFix.Size=UDim2.new(1,0,0,18); topBarFix.Position=UDim2.new(0,0,1,-18)
topBarFix.BackgroundColor3=Theme.bg2; topBarFix.BorderSizePixel=0
topBarFix.ZIndex=3; topBarFix.Parent=topBar
local accentBar = Instance.new("Frame")
accentBar.Size=UDim2.new(1,0,0,2); accentBar.Position=UDim2.new(0,0,1,-2)
accentBar.BackgroundColor3=Theme.accent; accentBar.BorderSizePixel=0
accentBar.ZIndex=4; accentBar.Parent=topBar

local title = Instance.new("TextLabel")
title.Size=UDim2.new(1,-80,1,0); title.Position=UDim2.new(0,14,0,0)
title.BackgroundTransparency=1; title.Text="LEO · v37"
title.TextColor3=Theme.text; title.TextXAlignment=Enum.TextXAlignment.Left
title.Font=Enum.Font.GothamBold; title.TextSize=isMobile and 12 or 15
title.ZIndex=4; title.Parent=topBar

local closeBtn = Instance.new("TextButton")
closeBtn.Size=UDim2.new(0, isMobile and 24 or 28, 0, isMobile and 24 or 28)
closeBtn.Position=UDim2.new(1, isMobile and -30 or -38, 0.5, isMobile and -12 or -14)
closeBtn.BackgroundColor3=Theme.bg3; closeBtn.Text="×"
closeBtn.TextColor3=Theme.accent; closeBtn.Font=Enum.Font.GothamBold
closeBtn.TextSize=isMobile and 15 or 18; closeBtn.AutoButtonColor=false
closeBtn.ZIndex=4; closeBtn.Parent=topBar
Instance.new("UICorner", closeBtn).CornerRadius=UDim.new(0,8)

local tabsFrame = Instance.new("ScrollingFrame")
if isMobile then
    tabsFrame.Size=UDim2.new(1,0,0,32)
    tabsFrame.Position=UDim2.new(0,0,0, 36)
    tabsFrame.ScrollingDirection=Enum.ScrollingDirection.X
    tabsFrame.ScrollBarThickness=2
else
    tabsFrame.Size=UDim2.new(0,120,1,-44)
    tabsFrame.Position=UDim2.new(0,0,0,44)
    tabsFrame.ScrollingDirection=Enum.ScrollingDirection.Y
    tabsFrame.ScrollBarThickness=0
end
tabsFrame.BackgroundColor3=Theme.bg2; tabsFrame.BorderSizePixel=0
tabsFrame.ZIndex=3; tabsFrame.Parent=menu
tabsFrame.CanvasSize=UDim2.new(0,0,0,0)

local tabsPad = Instance.new("UIPadding")
tabsPad.PaddingTop=UDim.new(0,isMobile and 4 or 8)
tabsPad.PaddingLeft=UDim.new(0,isMobile and 4 or 8)
tabsPad.PaddingRight=UDim.new(0,isMobile and 4 or 8)
tabsPad.Parent=tabsFrame
local tabsLayout = Instance.new("UIListLayout"); tabsLayout.Padding=UDim.new(0,4)
if isMobile then tabsLayout.FillDirection=Enum.FillDirection.Horizontal
else tabsLayout.FillDirection=Enum.FillDirection.Vertical end
tabsLayout.Parent=tabsFrame

local content = Instance.new("ScrollingFrame")
if isMobile then
    content.Size=UDim2.new(1,0,1,-(36+32))
    content.Position=UDim2.new(0,0,0,36+32)
else
    content.Size=UDim2.new(1,-120,1,-44)
    content.Position=UDim2.new(0,120,0,44)
end
content.BackgroundTransparency=1; content.BorderSizePixel=0
content.ScrollBarThickness=3; content.ScrollBarImageColor3=Theme.accent
content.CanvasSize=UDim2.new(0,0,0,0); content.ZIndex=3; content.Parent=menu
local contentPad = Instance.new("UIPadding")
contentPad.PaddingTop=UDim.new(0,8); contentPad.PaddingLeft=UDim.new(0,8)
contentPad.PaddingRight=UDim.new(0,8); contentPad.PaddingBottom=UDim.new(0,8)
contentPad.Parent=content
local layout = Instance.new("UIListLayout"); layout.Padding=UDim.new(0,3); layout.Parent=content

local ROW_H = isMobile and 26 or 32
local SLIDER_H = isMobile and 38 or 44
local FONT_SZ = isMobile and 11 or 12

local function clearContent()
    for _, c in ipairs(content:GetChildren()) do
        if c:IsA("Frame") or c:IsA("TextLabel") or c:IsA("TextButton") then c:Destroy() end
    end
    content.CanvasSize=UDim2.new(0,0,0,0)
    UIRefs.toggles={}; UIRefs.sliders={}
end
local function updateCanvas()
    content.CanvasSize=UDim2.new(0,0,0,layout.AbsoluteContentSize.Y+20)
end
local function addSection(text)
    local l=Instance.new("TextLabel")
    l.Size=UDim2.new(1,0,0, isMobile and 14 or 18); l.BackgroundTransparency=1
    l.Text=text:upper(); l.TextColor3=Theme.textDim
    l.TextXAlignment=Enum.TextXAlignment.Left; l.Font=Enum.Font.GothamBold
    l.TextSize=isMobile and 9 or 10; l.ZIndex=4; l.Parent=content
    updateCanvas()
end
local function addBtn(text, cb)
    local b=Instance.new("TextButton")
    b.Size=UDim2.new(1,0,0,ROW_H); b.BackgroundColor3=Theme.bg3
    b.Text=text; b.TextColor3=Theme.text; b.Font=Enum.Font.GothamMedium
    b.TextSize=FONT_SZ; b.AutoButtonColor=false; b.ZIndex=4; b.Parent=content
    Instance.new("UICorner", b).CornerRadius=UDim.new(0,8)
    local s=Instance.new("UIStroke"); s.Color=Theme.stroke; s.Thickness=1; s.Parent=b
    b.MouseButton1Click:Connect(cb); updateCanvas(); return b
end
local function addToggle(text, default, cb)
    local h=Instance.new("Frame"); h.Size=UDim2.new(1,0,0,ROW_H)
    h.BackgroundColor3=Theme.bg3; h.ZIndex=4; h.Parent=content
    Instance.new("UICorner", h).CornerRadius=UDim.new(0,8)
    local s=Instance.new("UIStroke"); s.Color=Theme.stroke; s.Thickness=1; s.Parent=h
    local l=Instance.new("TextLabel")
    l.Size=UDim2.new(1,-56,1,0); l.Position=UDim2.new(0,10,0,0)
    l.BackgroundTransparency=1; l.Text=text; l.TextColor3=Theme.text
    l.TextXAlignment=Enum.TextXAlignment.Left; l.Font=Enum.Font.GothamMedium
    l.TextSize=FONT_SZ; l.ZIndex=4; l.Parent=h
    local b=Instance.new("TextButton")
    b.Size=UDim2.new(0, isMobile and 32 or 36, 0, isMobile and 16 or 18)
    b.Position=UDim2.new(1, isMobile and -42 or -46, 0.5, isMobile and -8 or -9)
    b.BackgroundColor3=default and Theme.accent or Theme.bg
    b.Text=""; b.AutoButtonColor=false; b.ZIndex=4; b.Parent=h
    Instance.new("UICorner", b).CornerRadius=UDim.new(1,0)
    local kw = isMobile and 12 or 14
    local k=Instance.new("Frame")
    k.Size=UDim2.new(0,kw,0,kw)
    k.Position=default and UDim2.new(1,-(kw+2),0.5,-kw/2) or UDim2.new(0,2,0.5,-kw/2)
    k.BackgroundColor3=Theme.knob; k.ZIndex=5; k.Parent=b
    Instance.new("UICorner", k).CornerRadius=UDim.new(1,0)
    local on=default
    table.insert(UIRefs.toggles,{btn=b,on=function() return on end})
    b.MouseButton1Click:Connect(function()
        on=not on
        TweenService:Create(b,TweenInfo.new(0.12),{BackgroundColor3=on and Theme.accent or Theme.bg}):Play()
        TweenService:Create(k,TweenInfo.new(0.12),{
            Position=on and UDim2.new(1,-(kw+2),0.5,-kw/2) or UDim2.new(0,2,0.5,-kw/2)
        }):Play()
        cb(on)
    end)
    updateCanvas()
end
local function addSlider(text, min, max, default, cb)
    local h=Instance.new("Frame"); h.Size=UDim2.new(1,0,0,SLIDER_H)
    h.BackgroundColor3=Theme.bg3; h.ZIndex=4; h.Parent=content
    Instance.new("UICorner", h).CornerRadius=UDim.new(0,8)
    local s=Instance.new("UIStroke"); s.Color=Theme.stroke; s.Thickness=1; s.Parent=h
    local l=Instance.new("TextLabel")
    l.Size=UDim2.new(1,-16,0, isMobile and 14 or 18); l.Position=UDim2.new(0,10,0,3)
    l.BackgroundTransparency=1; l.Text=text..": "..default
    l.TextColor3=Theme.text; l.TextXAlignment=Enum.TextXAlignment.Left
    l.Font=Enum.Font.GothamMedium; l.TextSize=FONT_SZ; l.ZIndex=4; l.Parent=h
    local bar=Instance.new("Frame")
    bar.Size=UDim2.new(1,-20,0,5); bar.Position=UDim2.new(0,10,0, isMobile and 26 or 28)
    bar.BackgroundColor3=Theme.bg; bar.ZIndex=4; bar.Parent=h
    Instance.new("UICorner", bar).CornerRadius=UDim.new(1,0)
    local fill=Instance.new("Frame")
    fill.Size=UDim2.new((default-min)/(max-min),0,1,0)
    fill.BackgroundColor3=Theme.accent; fill.ZIndex=4; fill.Parent=bar
    Instance.new("UICorner", fill).CornerRadius=UDim.new(1,0)
    local k=Instance.new("Frame")
    k.Size=UDim2.new(0,12,0,12)
    k.Position=UDim2.new((default-min)/(max-min),-6,0.5,-6)
    k.BackgroundColor3=Theme.knob; k.ZIndex=5; k.Parent=bar
    Instance.new("UICorner", k).CornerRadius=UDim.new(1,0)
    table.insert(UIRefs.sliders,{fill=fill,knob=k})
    bar.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then
            local moving=true
            local function upd(x)
                local rel=math.clamp((x-bar.AbsolutePosition.X)/bar.AbsoluteSize.X,0,1)
                local v=math.floor(min+(max-min)*rel)
                fill.Size=UDim2.new(rel,0,1,0)
                k.Position=UDim2.new(rel,-6,0.5,-6)
                l.Text=text..": "..v; cb(v)
            end
            upd(input.Position.X)
            local c1=UserInputService.InputChanged:Connect(function(i)
                if moving and (i.UserInputType==Enum.UserInputType.MouseMovement
                    or i.UserInputType==Enum.UserInputType.Touch) then upd(i.Position.X) end
            end)
            local c2
            c2=UserInputService.InputEnded:Connect(function(i)
                if i.UserInputType==Enum.UserInputType.MouseButton1
                    or i.UserInputType==Enum.UserInputType.Touch then
                    moving=false; c1:Disconnect(); c2:Disconnect()
                end
            end)
        end
    end)
    updateCanvas()
end
local function addDropdown(text, options, default, cb)
    local h=Instance.new("Frame"); h.Size=UDim2.new(1,0,0,ROW_H)
    h.BackgroundColor3=Theme.bg3; h.ZIndex=4; h.Parent=content
    Instance.new("UICorner", h).CornerRadius=UDim.new(0,8)
    local s=Instance.new("UIStroke"); s.Color=Theme.stroke; s.Thickness=1; s.Parent=h
    local b=Instance.new("TextButton")
    b.Size=UDim2.new(1,-16,1,0); b.Position=UDim2.new(0,10,0,0)
    b.BackgroundTransparency=1; b.Text=text..": "..(default or options[1])
    b.TextColor3=Theme.text; b.Font=Enum.Font.GothamMedium
    b.TextSize=FONT_SZ; b.TextXAlignment=Enum.TextXAlignment.Left
    b.AutoButtonColor=false; b.ZIndex=4; b.Parent=h
    local idx=1
    for i,o in ipairs(options) do if o==default then idx=i break end end
    b.MouseButton1Click:Connect(function()
        idx=idx%#options+1; b.Text=text..": "..options[idx]; cb(options[idx])
    end)
    updateCanvas()
end

-- ============================================================
-- HELPERS + CACHE
-- ============================================================
local charCache = {}
local charCacheTime = 0

local function isLocalChar(char)
    if not LocalPlayer.Character then return false end
    if char == LocalPlayer.Character then return true end
    local firstPart = char:FindFirstChild("HumanoidRootPart")
        or char:FindFirstChild("Head")
        or char:FindFirstChildWhichIsA("BasePart")
    if not firstPart then return false end
    for _, c in ipairs(LocalPlayer.Character:GetChildren()) do
        if c:IsA("BasePart") and c.Position == firstPart.Position then return true end
    end
    return false
end
local function isTeammate(p)
    return state.esp.teamCheck and p.Team~=nil and p.Team==LocalPlayer.Team
end
local function collectAllCharacters()
    local now = tick()
    if now - charCacheTime < 0.15 then return charCache end
    charCacheTime = now
    charCache = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then charCache[p.Character] = p end
    end
    for _, obj in ipairs(Workspace:GetChildren()) do
        if obj:IsA("Model") and not charCache[obj] and not isLocalChar(obj) then
            local hum = obj:FindFirstChildOfClass("Humanoid")
            local hrp = obj:FindFirstChild("HumanoidRootPart")
            if hum and hrp and hum.Health > 0 then charCache[obj] = nil end
        end
    end
    return charCache
end

local function hideAllESP(d)
    for _,v in pairs(d) do
        if type(v)=="userdata" and v.Visible~=nil then v.Visible=false
        elseif type(v)=="table" then
            for _,l in ipairs(v) do if l and l.Visible~=nil then l.Visible=false end end
        end
    end
    if d.chams then d.chams.Enabled=false end
end

local function createESPFor(char)
    if drawingESP[char] then return drawingESP[char] end
    local d = {
        box=Drawing.new("Square"), name=Drawing.new("Text"),
        healthBg=Drawing.new("Square"), healthFill=Drawing.new("Square"),
        hpText=Drawing.new("Text"), distance=Drawing.new("Text"),
        line=Drawing.new("Line"), trail=Drawing.new("Line"),
        skeletonLines={}, chams=nil, trailHistory={}
    }
    drawingESP[char] = d
    return d
end
local function removeESPFor(char)
    local d = drawingESP[char]
    if not d then return end
    for k,v in pairs(d) do
        if k=="skeletonLines" then
            for _,l in ipairs(v) do if l and l.Remove then l:Remove() end end
        elseif v and v.Remove then v:Remove() end
    end
    drawingESP[char] = nil
end
local function getSkeletonPoints(char)
    local parts={}
    local function add(name)
        local p=char:FindFirstChild(name)
        if p and p:IsA("BasePart") then parts[name]=p end
    end
    add("Head"); add("UpperTorso"); add("LowerTorso")
    add("LeftUpperArm"); add("LeftLowerArm"); add("LeftHand")
    add("RightUpperArm"); add("RightLowerArm"); add("RightHand")
    add("LeftUpperLeg"); add("LeftLowerLeg"); add("LeftFoot")
    add("RightUpperLeg"); add("RightLowerLeg"); add("RightFoot")
    return parts
end

-- ============================================================
-- ESP
-- ============================================================
local function updateDrawingESP()
    local vp=Camera.ViewportSize
    local origin=Vector2.new(vp.X/2,vp.Y)
    local allChars = collectAllCharacters()

    for char, player in pairs(allChars) do
        if not state.esp.enabled then
            if drawingESP[char] then hideAllESP(drawingESP[char]) end
            continue
        end
        if player and isTeammate(player) then
            if drawingESP[char] then hideAllESP(drawingESP[char]) end
            continue
        end
        local hrp=char:FindFirstChild("HumanoidRootPart")
        local hum=char:FindFirstChildOfClass("Humanoid")
        if not hrp or not hum then
            if drawingESP[char] then hideAllESP(drawingESP[char]) end
            continue
        end
        local dist=(Camera.CFrame.Position-hrp.Position).Magnitude
        if dist>state.esp.maxDist then
            if drawingESP[char] then hideAllESP(drawingESP[char]) end
            continue
        end
        local sp,on=Camera:WorldToViewportPoint(hrp.Position)
        if not on then
            if drawingESP[char] then hideAllESP(drawingESP[char]) end
            continue
        end
        local d = createESPFor(char)
        local hp,hon=Camera:WorldToViewportPoint(hrp.Position+Vector3.new(0,3,0))
        if not hon then hideAllESP(d); continue end

        local h=math.abs(hp.Y-sp.Y); local w=h*0.6
        local x=sp.X-w/2; local y=sp.Y-h/2

        d.box.Visible=state.esp.box
        d.box.Size=Vector2.new(w,h); d.box.Position=Vector2.new(x,y)
        d.box.Color=state.esp.boxColor; d.box.Thickness=state.esp.thickness
        d.box.Filled=false

        d.name.Visible=state.esp.name
        d.name.Text = player and player.Name or (char.Name ~= "" and char.Name or "NPC")
        d.name.Position=Vector2.new(sp.X, y-14)
        d.name.Color=state.esp.nameColor
        d.name.Size=state.esp.nameSize
        d.name.Center=true; d.name.Outline=true; d.name.OutlineColor=Color3.fromRGB(0,0,0)

        d.healthBg.Visible=state.esp.health; d.healthFill.Visible=state.esp.health
        local hpVal=math.clamp(hum.Health/math.max(hum.MaxHealth,1),0,1)
        d.healthBg.Size=Vector2.new(4,h); d.healthBg.Position=Vector2.new(x-8,y)
        d.healthBg.Color=Color3.fromRGB(30,30,30); d.healthBg.Filled=true
        d.healthFill.Size=Vector2.new(4,h*hpVal)
        d.healthFill.Position=Vector2.new(x-8,y+h-h*hpVal)
        d.healthFill.Color=Color3.fromRGB(255*(1-hpVal),255*hpVal,0)
        d.healthFill.Filled=true

        d.hpText.Visible=state.esp.hpText
        d.hpText.Text=math.floor(hum.Health).."/"..math.floor(hum.MaxHealth)
        d.hpText.Position=Vector2.new(x-30,y+h+4)
        d.hpText.Color=Color3.fromRGB(255,255,255); d.hpText.Size=10
        d.hpText.Center=true; d.hpText.Outline=true; d.hpText.OutlineColor=Color3.fromRGB(0,0,0)

        d.distance.Visible=state.esp.distance
        d.distance.Text=math.floor(dist).."м"
        d.distance.Position=Vector2.new(sp.X,y+h+4)
        d.distance.Color=state.esp.boxColor; d.distance.Size=11
        d.distance.Center=true; d.distance.Outline=true; d.distance.OutlineColor=Color3.fromRGB(0,0,0)

        d.line.Visible=state.esp.lines
        d.line.From=origin; d.line.To=Vector2.new(sp.X,sp.Y)
        d.line.Color=state.esp.lineColor; d.line.Thickness=1.5; d.line.Transparency=0.25

        if state.esp.trail then
            table.insert(d.trailHistory, {pos=hrp.Position, t=tick()})
            while #d.trailHistory>0 and tick()-d.trailHistory[1].t > 1.2 do
                table.remove(d.trailHistory, 1)
            end
            local prev=nil; local lastVis=false
            for _,p in ipairs(d.trailHistory) do
                local vsp,von=Camera:WorldToViewportPoint(p.pos)
                if von and prev then
                    local alpha=1-(tick()-p.t)/1.2
                    if alpha>0 then
                        d.trail.From=prev
                        d.trail.To=Vector2.new(vsp.X,vsp.Y)
                        d.trail.Color=state.esp.boxColor
                        d.trail.Thickness=2
                        d.trail.Transparency=math.clamp(alpha,0,1)
                        d.trail.Visible=true; lastVis=true
                    end
                end
                if von then prev=Vector2.new(vsp.X,vsp.Y) end
            end
            if not lastVis then d.trail.Visible=false end
        else
            d.trail.Visible=false; d.trailHistory={}
        end

        if state.esp.skeleton then
            local parts=getSkeletonPoints(char)
            local bones={
                {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},
                {"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},
                {"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},
                {"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},
                {"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"},
            }
            while #d.skeletonLines<#bones do table.insert(d.skeletonLines,Drawing.new("Line")) end
            for i,b in ipairs(bones) do
                local a=parts[b[1]]; local bb=parts[b[2]]
                if a and bb then
                    local p1,o1=Camera:WorldToViewportPoint(a.Position)
                    local p2,o2=Camera:WorldToViewportPoint(bb.Position)
                    local line=d.skeletonLines[i]
                    if o1 and o2 then
                        line.Visible=true
                        line.From=Vector2.new(p1.X,p1.Y); line.To=Vector2.new(p2.X,p2.Y)
                        line.Color=state.esp.skeletonColor; line.Thickness=1.5; line.Transparency=0.9
                    else line.Visible=false end
                else d.skeletonLines[i].Visible=false end
            end
            for i=#bones+1,#d.skeletonLines do d.skeletonLines[i].Visible=false end
        else
            for _,l in ipairs(d.skeletonLines) do l.Visible=false end
        end

        if state.esp.chams then
            if not d.chams then
                local h2=Instance.new("Highlight")
                h2.FillTransparency=0.5; h2.OutlineTransparency=0
                h2.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
                h2.Parent=char
                d.chams=h2
            end
            d.chams.Adornee=char
            d.chams.FillColor=state.esp.chamsColor
            d.chams.OutlineColor=state.esp.chamsColor
            d.chams.Enabled=true
        elseif d.chams then d.chams.Enabled=false end
    end

    for char, d in pairs(drawingESP) do
        if not allChars[char] then removeESPFor(char) end
    end
end

-- ============================================================
-- FOV PRO
-- ============================================================
local aimFov, aimFov2, aimFov3, aimLine, aimTargetDot = nil,nil,nil,nil,nil
local hitMarker = nil

local function createAimFov()
    if aimFov then aimFov:Remove() end
    if aimFov2 then aimFov2:Remove() end
    if aimFov3 then aimFov3:Remove() end
    if aimLine then aimLine:Remove() end
    if aimTargetDot then aimTargetDot:Remove() end
    if hitMarker then hitMarker:Remove() end
    aimFov=Drawing.new("Circle")
    aimFov.Thickness=2; aimFov.Transparency=0.95
    aimFov.Filled=false; aimFov.NumSides=100; aimFov.Visible=false
    aimFov2=Drawing.new("Circle")
    aimFov2.Thickness=1; aimFov2.Transparency=0.15
    aimFov2.Filled=false; aimFov2.NumSides=100; aimFov2.Visible=false
    aimFov3=Drawing.new("Circle")
    aimFov3.Thickness=1; aimFov3.Transparency=0.3
    aimFov3.Filled=false; aimFov3.NumSides=100; aimFov3.Visible=false
    aimLine=Drawing.new("Line")
    aimLine.Thickness=1.2; aimLine.Transparency=0.5; aimLine.Visible=false
    aimTargetDot=Drawing.new("Circle")
    aimTargetDot.Thickness=1.5; aimTargetDot.Transparency=1
    aimTargetDot.Filled=false; aimTargetDot.NumSides=6; aimTargetDot.Visible=false
    hitMarker=Drawing.new("Circle")
    hitMarker.Thickness=2.5; hitMarker.Transparency=1
    hitMarker.Filled=false; hitMarker.NumSides=4; hitMarker.Visible=false
    hitMarker.Color=Color3.fromRGB(255,255,255)
end
createAimFov()

local function updateAimFov()
    if not aimFov then return end
    local show=state.aimbot.enabled and state.aimbot.showFov
    local center=Vector2.new(Camera.ViewportSize.X/2,Camera.ViewportSize.Y/2)
    aimFov.Position=center; aimFov.Radius=state.aimbot.radius
    aimFov.Color=state.aimbot.fovColor; aimFov.Visible=show
    if aimFov2 then
        aimFov2.Position=center
        aimFov2.Radius=state.aimbot.radius+math.sin(tick()*3)*2
        aimFov2.Color=state.aimbot.fovColor; aimFov2.Visible=show
    end
    if aimFov3 and show and currentTarget then
        aimFov3.Position=center; aimFov3.Radius=state.aimbot.radius*0.5
        aimFov3.Color=state.aimbot.fovColor; aimFov3.Visible=true
    elseif aimFov3 then aimFov3.Visible=false end
    if aimLine then
        if state.aimbot.enabled and currentTarget then
            local charPart = currentTarget:FindFirstChild(state.aimbot.hitbox)
                or currentTarget:FindFirstChild("Head")
            if charPart then
                local sp,on=Camera:WorldToViewportPoint(charPart.Position)
                if on then
                    aimLine.From=center; aimLine.To=Vector2.new(sp.X,sp.Y)
                    aimLine.Color=state.aimbot.fovColor; aimLine.Visible=true
                    if aimTargetDot then
                        aimTargetDot.Position=Vector2.new(sp.X,sp.Y)
                        aimTargetDot.Radius=8
                        aimTargetDot.Color=state.aimbot.fovColor
                        aimTargetDot.Visible=true
                    end
                    return
                end
            end
        end
        aimLine.Visible=false
        if aimTargetDot then aimTargetDot.Visible=false end
    end
end

-- ============================================================
-- TARGET SEARCH
-- ============================================================
local function getBestTarget(hitbox, radius, maxDist, wallCheck, fovCheck)
    local center=Vector2.new(Camera.ViewportSize.X/2,Camera.ViewportSize.Y/2)
    local best,bestChar,bestD=nil,nil,radius
    local chars=collectAllCharacters()
    for char, player in pairs(chars) do
        if player and isTeammate(player) then continue end
        local part = char:FindFirstChild(hitbox)
            or char:FindFirstChild("Head")
            or char:FindFirstChild("HumanoidRootPart")
        local hum = char:FindFirstChildOfClass("Humanoid")
        if not part or not hum or hum.Health <= 0 then continue end
        local wd = (Camera.CFrame.Position - part.Position).Magnitude
        if wd > maxDist then continue end
        if wallCheck then
            local params = RaycastParams.new()
            params.FilterDescendantsInstances = {LocalPlayer.Character, Camera}
            params.FilterType = Enum.RaycastFilterType.Exclude
            local result = Workspace:Raycast(Camera.CFrame.Position, (part.Position - Camera.CFrame.Position).Unit * (wd + 1), params)
            if result and not result.Instance:IsDescendantOf(char) then continue end
        end
        local sp, on = Camera:WorldToViewportPoint(part.Position)
        if not on then continue end
        local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
        if fovCheck and d > radius then continue end
        if d < bestD then best = part; bestChar = char; bestD = d end
    end
    return best, bestChar
end

local function predictPosition(part, prediction)
    if prediction <= 0 then return part.Position end
    local vel = part.AssemblyLinearVelocity or Vector3.zero
    return part.Position + vel * prediction
end

-- ============================================================
-- AIMBOT
-- ============================================================
local function showHitMarker()
    if not state.aimbot.hitMarker or not hitMarker then return end
    lastHitT = tick()
    hitMarker.Visible = true
end
local function updateHitMarker()
    if not hitMarker then return end
    if tick() - lastHitT < 0.15 then
        local c = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
        hitMarker.Position = c; hitMarker.Radius = 14
        hitMarker.Color = state.aimbot.fovColor
        hitMarker.Visible = true
    else hitMarker.Visible = false end
end

local function startAimbot()
    if aimConn then aimConn:Disconnect() end
    aimConn = RunService.RenderStepped:Connect(function()
        if not state.aimbot.enabled then currentTarget = nil; return end
        local part, char = getBestTarget(
            state.aimbot.hitbox, state.aimbot.radius,
            state.aimbot.maxDist, state.aimbot.wallCheck, true
        )
        currentTarget = char
        if part then
            local tp = predictPosition(part, state.aimbot.prediction)
            local curCF = Camera.CFrame
            local goalCF = CFrame.new(curCF.Position, tp)
            local sm = math.max(state.aimbot.smooth, 1)
            local alpha = math.clamp(1/sm, 0.005, 1)
            Camera.CFrame = curCF:Lerp(goalCF, alpha)
            if state.aimbot.autoFire then
                local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
                if tool then
                    pcall(function() tool:Activate() end)
                    showHitMarker()
                end
            end
        end
    end)
end

-- ============================================================
-- TRIGGER
-- ============================================================
local function startTrigger()
    if triggerConn then triggerConn:Disconnect() end
    triggerConn = RunService.RenderStepped:Connect(function()
        if not state.trigger.enabled then return end
        local part = getBestTarget(state.trigger.hitbox, 15, state.trigger.maxDist, true, false)
        if part then
            local tool = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Tool")
            if tool then
                task.delay(state.trigger.delay, function()
                    pcall(function() tool:Activate() end); showHitMarker()
                end)
            end
        end
    end)
end

-- ============================================================
-- SILENT v5 — mobile-safe, без хуков
-- ============================================================
local silentFovDrawing, silentFovDrawing2 = nil, nil

local function createSilentFov()
    if silentFovDrawing then silentFovDrawing:Remove() end
    if silentFovDrawing2 then silentFovDrawing2:Remove() end
    silentFovDrawing = Drawing.new("Circle")
    silentFovDrawing.Thickness = 2
    silentFovDrawing.Transparency = 0.95
    silentFovDrawing.Filled = false
    silentFovDrawing.NumSides = 80
    silentFovDrawing.Visible = false
    silentFovDrawing2 = Drawing.new("Circle")
    silentFovDrawing2.Thickness = 1
    silentFovDrawing2.Transparency = 0.2
    silentFovDrawing2.Filled = false
    silentFovDrawing2.NumSides = 80
    silentFovDrawing2.Visible = false
end
createSilentFov()

local function updateSilentFov()
    if not silentFovDrawing then return end
    if not state.silent.enabled or not state.silent.showCircle then
        silentFovDrawing.Visible = false
        if silentFovDrawing2 then silentFovDrawing2.Visible = false end
        return
    end
    local center = Vector2.new(Camera.ViewportSize.X/2, Camera.ViewportSize.Y/2)
    silentFovDrawing.Position = center
    silentFovDrawing.Radius = state.silent.radius
    silentFovDrawing.Color = state.silent.fovColor
    silentFovDrawing.Visible = true
    if silentFovDrawing2 then
        silentFovDrawing2.Position = center
        silentFovDrawing2.Radius = state.silent.radius + math.sin(tick()*3)*2
        silentFovDrawing2.Color = state.silent.fovColor
        silentFovDrawing2.Visible = true
    end
end

local function doSilentShot()
    if not state.silent.enabled then return end
    local part = getBestTarget(
        state.silent.hitbox, state.silent.radius,
        state.silent.maxDist, state.silent.wallCheck, true
    )
    if not part then return end
    local tp = part.Position
    if state.silent.prediction then
        local vel = part.AssemblyLinearVelocity or Vector3.zero
        tp = tp + vel * 0.05
    end
    local savedCF = Camera.CFrame
    Camera.CFrame = CFrame.new(savedCF.Position, tp)
    if state.silent.autoKill then
        local hum = part.Parent and part.Parent:FindFirstChildOfClass("Humanoid")
        if hum then
            task.delay(state.silent.killDelay, function()
                if hum and hum.Health > 0 then
                    hum.Health = 0
                    showHitMarker()
                end
            end)
        end
    end
    task.spawn(function()
        for i = 1, 4 do
            RunService.RenderStepped:Wait()
            if not state.silent.enabled then break end
            Camera.CFrame = CFrame.new(savedCF.Position, tp)
        end
        if state.silent.enabled and not state.silent.moveCamera then
            Camera.CFrame = savedCF
        end
    end)
end

local silentInputConn = nil
local silentKeepConn = nil

local function startSilent()
    if silentInputConn then silentInputConn:Disconnect() end
    if silentKeepConn then silentKeepConn:Disconnect() end
    silentInputConn = UserInputService.InputBegan:Connect(function(input, gp)
        if gp then return end
        if not state.silent.enabled then return end
        local isShot = (input.UserInputType == Enum.UserInputType.MouseButton1)
            or (input.UserInputType == Enum.UserInputType.Touch)
        if not isShot then return end
        doSilentShot()
    end)
    if state.silent.moveCamera then
        silentKeepConn = RunService.RenderStepped:Connect(function()
            if not state.silent.enabled then return end
            local part = getBestTarget(
                state.silent.hitbox, state.silent.radius,
                state.silent.maxDist, state.silent.wallCheck, true
            )
            if part then
                Camera.CFrame = CFrame.new(Camera.CFrame.Position, part.Position)
            end
        end)
    end
end

local function stopSilent()
    if silentInputConn then silentInputConn:Disconnect(); silentInputConn = nil end
    if silentKeepConn then silentKeepConn:Disconnect(); silentKeepConn = nil end
end

-- ============================================================
-- TABS
-- ============================================================
local tabOrder={"ESP","Aimbot","Trigger","Сайлент","Игрок","Приколы","Мир","Настройки","Разное"}
local tabBuilders, tabButtons = {}, {}

local function applyGlassStyle(b)
    b.BackgroundColor3=Color3.fromRGB(30,30,38); b.BackgroundTransparency=0.25
    b.TextColor3=Theme.textDim; b.Font=Enum.Font.GothamMedium
    b.TextSize=isMobile and 10 or 12; b.AutoButtonColor=false
end
local function selectTab(name)
    for _,b in pairs(tabButtons) do
        if b:GetAttribute("active") then
            b:SetAttribute("active",false)
            b.BackgroundColor3=Color3.fromRGB(30,30,38)
            b.BackgroundTransparency=0.25; b.TextColor3=Theme.textDim
        end
    end
    if tabButtons[name] then
        tabButtons[name]:SetAttribute("active",true)
        tabButtons[name].BackgroundColor3=Theme.accent
        tabButtons[name].BackgroundTransparency=0.1
        tabButtons[name].TextColor3=Color3.new(1,1,1)
    end
    clearContent()
    if tabBuilders[name] then tabBuilders[name]() end
    updateCanvas()
end
for i,name in ipairs(tabOrder) do
    local b=Instance.new("TextButton")
    if isMobile then b.Size=UDim2.new(0,60,1,-8)
    else b.Size=UDim2.new(1,0,0,30) end
    b.Text=name; b.Parent=tabsFrame
    Instance.new("UICorner", b).CornerRadius=UDim.new(0,8)
    local s=Instance.new("UIStroke")
    s.Color=Color3.fromRGB(255,255,255); s.Transparency=0.85; s.Thickness=1; s.Parent=b
    b.ZIndex=4; applyGlassStyle(b)
    b.MouseButton1Click:Connect(function() selectTab(name) end)
    tabButtons[name]=b
end
task.defer(function()
    if isMobile then tabsFrame.CanvasSize=UDim2.new(0,#tabOrder*64,0,0) end
end)

tabBuilders["ESP"]=function()
    addSection("Основное")
    addToggle("ESP ВКЛ",state.esp.enabled,function(v)
        state.esp.enabled=v
        if not v then for c,_ in pairs(drawingESP) do removeESPFor(c) end end
    end)
    addToggle("Проверка команды",state.esp.teamCheck,function(v) state.esp.teamCheck=v end)
    addSection("Элементы")
    addToggle("Бокс",state.esp.box,function(v) state.esp.box=v end)
    addToggle("Имя",state.esp.name,function(v) state.esp.name=v end)
    addToggle("Здоровье",state.esp.health,function(v) state.esp.health=v end)
    addToggle("HP текст",state.esp.hpText,function(v) state.esp.hpText=v end)
    addToggle("Дистанция",state.esp.distance,function(v) state.esp.distance=v end)
    addToggle("Линии",state.esp.lines,function(v) state.esp.lines=v end)
    addToggle("Trail",state.esp.trail,function(v) state.esp.trail=v end)
    addToggle("Скелет",state.esp.skeleton,function(v) state.esp.skeleton=v end)
    addToggle("Chams",state.esp.chams,function(v) state.esp.chams=v end)
    addSection("Настройки")
    addSlider("Макс. дистанция",100,10000,state.esp.maxDist,function(v) state.esp.maxDist=v end)
    addSlider("Толщина бокса",1,5,state.esp.thickness,function(v) state.esp.thickness=v end)
    addSlider("Размер ника",7,24,state.esp.nameSize,function(v) state.esp.nameSize=v end)
end

tabBuilders["Aimbot"]=function()
    addSection("Основное")
    addToggle("Aimbot ВКЛ",state.aimbot.enabled,function(v)
        state.aimbot.enabled=v
        if v then startAimbot() elseif aimConn then aimConn:Disconnect(); aimConn=nil; currentTarget=nil end
    end)
    addToggle("Авто-выстрел",state.aimbot.autoFire,function(v) state.aimbot.autoFire=v end)
    addToggle("Hit Marker",state.aimbot.hitMarker,function(v) state.aimbot.hitMarker=v end)
    addToggle("Сквозь стены",state.aimbot.wallCheck,function(v) state.aimbot.wallCheck=v end)
    addToggle("Показать FOV",state.aimbot.showFov,function(v) state.aimbot.showFov=v end)
    addSection("FOV Pro")
    addSlider("Радиус FOV",20,800,state.aimbot.radius,function(v) state.aimbot.radius=v end)
    addSection("Тюнинг")
    addSlider("Smooth",1,50,state.aimbot.smooth,function(v) state.aimbot.smooth=v end)
    addSlider("Prediction x100",0,100,math.floor(state.aimbot.prediction*100),function(v) state.aimbot.prediction=v/100 end)
    addSlider("Макс. дистанция",50,8000,state.aimbot.maxDist,function(v) state.aimbot.maxDist=v end)
    addDropdown("Хитбокс",{"Head","HumanoidRootPart","UpperTorso","LowerTorso"},state.aimbot.hitbox,function(v) state.aimbot.hitbox=v end)
end

tabBuilders["Trigger"]=function()
    addSection("Триггербот")
    addToggle("Triggerbot ВКЛ",state.trigger.enabled,function(v)
        state.trigger.enabled=v
        if v then startTrigger() elseif triggerConn then triggerConn:Disconnect(); triggerConn=nil end
    end)
    addSlider("Задержка мс",10,500,math.floor(state.trigger.delay*1000),function(v) state.trigger.delay=v/1000 end)
    addSlider("Макс. дистанция",50,2000,state.trigger.maxDist,function(v) state.trigger.maxDist=v end)
    addDropdown("Хитбокс",{"Head","HumanoidRootPart","UpperTorso"},state.trigger.hitbox,function(v) state.trigger.hitbox=v end)
end

tabBuilders["Сайлент"]=function()
    addSection("Сайлент v5 (mobile-safe)")
    addToggle("Сайлент ВКЛ",state.silent.enabled,function(v)
        state.silent.enabled=v
        if v then startSilent() else stopSilent() end
    end)
    addToggle("Prediction",state.silent.prediction,function(v) state.silent.prediction=v end)
    addToggle("Двигать камеру",state.silent.moveCamera,function(v)
        state.silent.moveCamera=v
        if state.silent.enabled then stopSilent(); startSilent() end
    end)
    addSection("FOV Pro")
    addSlider("Радиус",50,1200,state.silent.radius,function(v) state.silent.radius=v end)
    addToggle("Показать круг",state.silent.showCircle,function(v)
        state.silent.showCircle=v; updateSilentFov()
    end)
    addSection("Цель")
    addDropdown("Хитбокс",{"Head","HumanoidRootPart","UpperTorso","LowerTorso"},state.silent.hitbox,function(v) state.silent.hitbox=v end)
    addSlider("Макс. дистанция",50,8000,state.silent.maxDist,function(v) state.silent.maxDist=v end)
    addToggle("Сквозь стены",state.silent.wallCheck,function(v) state.silent.wallCheck=v end)
    addToggle("Авто-убийство",state.silent.autoKill,function(v) state.silent.autoKill=v end)
    addSlider("Задержка мс",100,2000,math.floor(state.silent.killDelay*1000),function(v) state.silent.killDelay=v/1000 end)
end

tabBuilders["Игрок"]=function()
    addSection("Движение v4")
    addToggle("Скорость ВКЛ",state.speedEnabled,function(v)
        if v then startMoveCore(state.speedValue) else cleanMoveCore() end
    end)
    addSlider("Скорость",16,1000,state.speedValue,function(v)
        state.speedValue=v; setMoveSpeed(v)
    end)
    addToggle("Прыжок ВКЛ",state.jumpEnabled,function(v)
        state.jumpEnabled=v
        local h=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if h then
            h.UseJumpPower=true
            h.JumpPower=v and state.jumpValue or 50
        end
    end)
    addSlider("Прыжок",50,500,state.jumpValue,function(v)
        state.jumpValue=v
        if state.jumpEnabled then
            local h=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if h then h.UseJumpPower=true; h.JumpPower=v end
        end
    end)
    addToggle("Бесконечный прыжок",state.infJump,function(v)
        state.infJump=v
        if v then
            if infJumpConn then infJumpConn:Disconnect() end
            infJumpConn=UserInputService.JumpRequest:Connect(function()
                local h=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if h then h:ChangeState(Enum.HumanoidStateType.Jumping) end
            end)
        elseif infJumpConn then infJumpConn:Disconnect(); infJumpConn=nil end
    end)
    addToggle("Bhop",state.bhop,function(v)
        state.bhop=v
        if v then
            if bhopConn then bhopConn:Disconnect() end
            bhopConn=UserInputService.JumpRequest:Connect(function()
                local h=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if h and h:GetState()==Enum.HumanoidStateType.Landed then
                    h:ChangeState(Enum.HumanoidStateType.Jumping)
                end
            end)
        elseif bhopConn then bhopConn:Disconnect(); bhopConn=nil end
    end)
    addSection("Полёт")
    addToggle("Полёт",state.fly.enabled,function(v)
        state.fly.enabled=v
        local ch=LocalPlayer.Character
        if v then
            if not ch then return end
            local hrp=ch:FindFirstChild("HumanoidRootPart"); if not hrp then return end
            local hum=ch:FindFirstChildOfClass("Humanoid")
            if hum then hum.PlatformStand=true end
            local bv=Instance.new("BodyVelocity")
            bv.Name="LeoFlyBV"; bv.MaxForce=Vector3.new(1e6,1e6,1e6)
            bv.Velocity=Vector3.zero; bv.Parent=hrp
            local bg=Instance.new("BodyGyro")
            bg.Name="LeoFlyBG"; bg.MaxTorque=Vector3.new(1e6,1e6,1e6)
            bg.P=2000; bg.D=200; bg.Parent=hrp
            if flyConn then flyConn:Disconnect() end
            flyConn=RunService.RenderStepped:Connect(function()
                if not state.fly.enabled then return end
                local cam=Workspace.CurrentCamera
                local move=Vector3.zero
                if UserInputService:IsKeyDown(Enum.KeyCode.W) then move+=cam.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.S) then move-=cam.CFrame.LookVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.A) then move-=cam.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.D) then move+=cam.CFrame.RightVector end
                if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move+=Vector3.new(0,1,0) end
                if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then move-=Vector3.new(0,1,0) end
                if move.Magnitude>0 then move=move.Unit*state.fly.speed end
                bv.Velocity=move
                bg.CFrame=CFrame.new(hrp.Position)*cam.CFrame.Rotation
            end)
        else
            if flyConn then flyConn:Disconnect(); flyConn=nil end
            if ch then
                local hrp=ch:FindFirstChild("HumanoidRootPart")
                if hrp then
                    local bv=hrp:FindFirstChild("LeoFlyBV"); if bv then bv:Destroy() end
                    local bg=hrp:FindFirstChild("LeoFlyBG"); if bg then bg:Destroy() end
                end
                local hum=ch:FindFirstChildOfClass("Humanoid")
                if hum then
                    hum.PlatformStand=false
                    hum.WalkSpeed=state.speedEnabled and state.speedValue or 16
                    hum.JumpPower=state.jumpEnabled and state.jumpValue or 50
                end
            end
        end
    end)
    addSlider("Скорость полёта",10,300,state.fly.speed,function(v) state.fly.speed=v end)
    addSection("Прочее")
    addToggle("Ноклип",state.noclip,function(v)
        state.noclip=v
        if v then
            if noclipConn then noclipConn:Disconnect() end
            noclipConn=RunService.Stepped:Connect(function()
                local ch=LocalPlayer.Character
                if ch then for _,p in ipairs(ch:GetDescendants()) do
                    if p:IsA("BasePart") then p.CanCollide=false end
                end end
            end)
        elseif noclipConn then noclipConn:Disconnect(); noclipConn=nil end
    end)
    addToggle("Anti-Void",state.antiVoid,function(v)
        state.antiVoid=v
        if v then
            if antiVoidConn then antiVoidConn:Disconnect() end
            antiVoidConn=RunService.Heartbeat:Connect(function()
                if not state.antiVoid then return end
                local hrp=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if hrp and hrp.Position.Y<-50 then hrp.CFrame=CFrame.new(0,50,0) end
            end)
        elseif antiVoidConn then antiVoidConn:Disconnect(); antiVoidConn=nil end
    end)
    addToggle("Anti-AFK",state.antiAfk,function(v)
        state.antiAfk=v
        if v then
            if antiAfkConn then antiAfkConn:Disconnect() end
            antiAfkConn=task.spawn(function()
                while state.antiAfk do
                    task.wait(60)
                    if LocalPlayer.Character then
                        local vim=LocalPlayer:FindFirstChildOfClass("VirtualUser")
                            or (LocalPlayer.PlayerScripts and LocalPlayer.PlayerScripts:FindFirstChildOfClass("VirtualUser"))
                        if vim then
                            pcall(function() vim:CaptureController() end)
                            pcall(function() vim:ClickButton2(Vector2.zero) end)
                        end
                    end
                end
            end)
        end
    end)
    addToggle("Авто-респавн",state.autoRespawn,function(v)
        state.autoRespawn=v
        if v then
            if autoRespawnConn then autoRespawnConn:Disconnect() end
            autoRespawnConn=RunService.Heartbeat:Connect(function()
                if not state.autoRespawn then return end
                local hum=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health<=0 then
                    task.wait(1)
                    pcall(function() LocalPlayer:LoadCharacter() end)
                end
            end)
        elseif autoRespawnConn then autoRespawnConn:Disconnect(); autoRespawnConn=nil end
    end)
end

tabBuilders["Приколы"]=function()
    addSection("Освещение")
    addToggle("RGB освещение",state.fun.rgb,function(v)
        state.fun.rgb=v
        if v then
            if funConns.rgb then funConns.rgb:Disconnect() end
            funConns.rgb=RunService.RenderStepped:Connect(function()
                if not state.fun.rgb then return end
                local hue=tick()%1
                Lighting.Ambient=Color3.fromHSV(hue,0.5,1)
                Lighting.OutdoorAmbient=Color3.fromHSV(hue,0.5,0.8)
            end)
        else
            if funConns.rgb then funConns.rgb:Disconnect(); funConns.rgb=nil end
            Lighting.Ambient=Color3.fromRGB(70,70,70)
            Lighting.OutdoorAmbient=Color3.fromRGB(128,128,128)
        end
    end)
    addToggle("Ночное видение",state.fun.nightVision,function(v)
        state.fun.nightVision=v
        if v then
            local cc=Instance.new("ColorCorrectionEffect")
            cc.TintColor=Color3.fromRGB(0,255,0); cc.Brightness=0.2
            cc.Name="LeoNV"; cc.Parent=Lighting
        else
            local cc=Lighting:FindFirstChild("LeoNV"); if cc then cc:Destroy() end
        end
    end)
    addSection("Эффекты")
    addToggle("Инверсия",state.fun.invert,function(v)
        state.fun.invert=v
        if v then
            local cc=Instance.new("ColorCorrectionEffect")
            cc.Saturation=-1; cc.Contrast=1.5; cc.Name="LeoInvert"; cc.Parent=Lighting
        else
            local cc=Lighting:FindFirstChild("LeoInvert"); if cc then cc:Destroy() end
        end
    end)
    addToggle("Размытие",state.fun.blur,function(v)
        state.fun.blur=v
        if v then
            local b=Instance.new("BlurEffect"); b.Size=20; b.Name="LeoBlur"; b.Parent=Lighting
        else
            local b=Lighting:FindFirstChild("LeoBlur"); if b then b:Destroy() end
        end
    end)
    addToggle("Бесконечный поворот",state.fun.spin,function(v)
        state.fun.spin=v
        if v then
            if funConns.spin then funConns.spin:Disconnect() end
            funConns.spin=RunService.RenderStepped:Connect(function()
                if not state.fun.spin then return end
                local hrp=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
                if hrp then hrp.CFrame=hrp.CFrame*CFrame.Angles(0,math.rad(state.fun.spinSpeed),0) end
            end)
        elseif funConns.spin then funConns.spin:Disconnect(); funConns.spin=nil end
    end)
    addSlider("Скорость поворота",5,60,state.fun.spinSpeed,function(v) state.fun.spinSpeed=v end)
    addSection("Действия")
    addBtn("Подбросить себя",function()
        local hrp=LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart")
        if hrp then hrp.Velocity=Vector3.new(0,300,0) end
    end)
    addBtn("Рандомный FOV",function() Camera.FieldOfView=math.random(20,120) end)
    addBtn("Сброс FOV",function() Camera.FieldOfView=70 end)
end

tabBuilders["Мир"]=function()
    addSection("Освещение")
    addBtn("Полная яркость",function()
        Lighting.Ambient=Color3.fromRGB(255,255,255)
        Lighting.OutdoorAmbient=Color3.fromRGB(255,255,255)
        Lighting.Brightness=2; Lighting.ClockTime=12; Lighting.FogEnd=100000
    end)
    addBtn("Ночное зрение (мир)",function()
        Lighting.Ambient=Color3.fromRGB(80,80,80)
        Lighting.Brightness=0.5; Lighting.ClockTime=0
    end)
    addBtn("Убрать туман",function() Lighting.FogEnd=100000 end)
    addSection("Сброс")
    addBtn("Сброс",function()
        Lighting.Ambient=Color3.fromRGB(70,70,70)
        Lighting.OutdoorAmbient=Color3.fromRGB(128,128,128)
        Lighting.Brightness=2; Lighting.ClockTime=14; Lighting.FogEnd=1000
    end)
end

tabBuilders["Настройки"]=function()
    addSection("Цвет меню")
    addDropdown("Акцент",{"Красный","Синий","Зелёный","Фиолетовый","Оранжевый","Голубой","Розовый","Белый"},state.settings.accent,function(v) setAccent(v) end)
    addSection("Эффекты")
    addToggle("Неон",state.settings.neon,function(v) state.settings.neon=v; applyNeon() end)
    addSection("Сброс")
    addBtn("Сброс настроек",function()
        setAccent("Красный"); state.settings.neon=false; applyNeon()
    end)
end

tabBuilders["Разное"]=function()
    addSection("Сервер")
    addBtn("Копировать JobId",function() if setclipboard then setclipboard(game.JobId) end end)
    addBtn("Копировать PlaceId",function() if setclipboard then setclipboard(tostring(game.PlaceId)) end end)
    addSection("Игрок")
    addBtn("Убить себя",function()
        local hum=LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
        if hum then hum.Health=0 end
    end)
    addSection("Система")
    addBtn("Сбросить соединения",function()
        for _,c in ipairs(state.connections) do pcall(function() c:Disconnect() end) end
        state.connections={}
    end)
    addBtn("Выгрузить UI",function()
        cleanMoveCore(); stopSilent(); gui:Destroy()
    end)
end

selectTab("ESP")

-- ============================================================
-- MAIN LOOP
-- ============================================================
RunService.RenderStepped:Connect(function()
    updateDrawingESP()
    updateAimFov()
    updateHitMarker()
    updateSilentFov()
end)

LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(0.5)
    local h=char:FindFirstChildOfClass("Humanoid")
    if h then
        if state.speedEnabled then startMoveCore(state.speedValue)
        else h.WalkSpeed=16 end
        h.UseJumpPower=true
        h.JumpPower=state.jumpEnabled and state.jumpValue or 50
    end
end)

local function drag(frame, area)
    local dragging, ds, sp
    area.InputBegan:Connect(function(i)
        if i.UserInputType==Enum.UserInputType.MouseButton1
            or i.UserInputType==Enum.UserInputType.Touch then
            dragging=true; ds=i.Position; sp=frame.Position
            i.Changed:Connect(function()
                if i.UserInputState==Enum.UserInputState.End then dragging=false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType==Enum.UserInputType.MouseMovement
            or i.UserInputType==Enum.UserInputType.Touch) then
            local d=i.Position-ds
            frame.Position=UDim2.new(sp.X.Scale,sp.X.Offset+d.X,sp.Y.Scale,sp.Y.Offset+d.Y)
        end
    end)
end
drag(floatBtn, floatBtn)
drag(menu, topBar)

floatBtn.MouseButton1Click:Connect(function() menu.Visible=not menu.Visible end)
closeBtn.MouseButton1Click:Connect(function() menu.Visible=false end)

print("Leo UI v37 загружен. Mobile-safe Silent v5. 6767, baby.")
