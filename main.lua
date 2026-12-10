local Frost = loadstring(game:HttpGet("https://raw.githubusercontent.com/Pro666666/Frost/main/main.lua"))()
local Window = Frost:Window({
    Title = "Onyx Hub | Mobile",
    SubTitle = "6767, baby",
    Size = UDim2.fromOffset(300, 400),
    Drag = true,
    ToggleKey = Enum.KeyCode.RightShift
})

local Combat = Window:Tab("Combat")
local Settings = Window:Tab("Settings")

local player = game.Players.LocalPlayer
local runService = game:GetService("RunService")

local killAuraActive = false

Combat:Toggle({
    Title = "Kill Aura",
    Default = false,
    Callback = function(Value)
        killAuraActive = Value
    end
})

Combat:Slider({
    Title = "WalkSpeed",
    Default = 16,
    Min = 16,
    Max = 200,
    Rounding = 1,
    Callback = function(Value)
        if player.Character and player.Character:FindFirstChild("Humanoid") then
            player.Character.Humanoid.WalkSpeed = Value
        end
    end
})

-- Base Kill Aura
runService.Heartbeat:Connect(function()
    if killAuraActive and player.Character and player.Character:FindFirstChild("HumanoidRootPart") then
        for _, v in pairs(game.Players:GetPlayers()) do
            if v ~= player and v.Character and v.Character:FindFirstChild("HumanoidRootPart") then
                local dist = (player.Character.HumanoidRootPart.Position - v.Character.HumanoidRootPart.Position).Magnitude
                if dist < 15 then
                    local tool = player.Character:FindFirstChildWhichIsA("Tool")
                    if tool then tool:Activate() end
                end
            end
        end
    end
end)

Settings:Button({
    Title = "Copy Discord",
    Callback = function()
        setclipboard("discord.gg/onyx")
    end
})
