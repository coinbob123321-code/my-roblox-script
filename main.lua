-- Onyx for baby. Clean, smooth, no fluff.
-- Запускается через экзекутор (Delta, Fluxus, Xeno и т.д.)

local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Window = Rayfield:CreateWindow({
   Name = "Shaman Codes Hub | Onyx Edition",
   LoadingTitle = "Onyx v67 is live...",
   LoadingSubtitle = "for baby",
   ConfigurationSaving = { Enabled = false },
   KeySystem = false
})

local CombatTab = Window:CreateTab("Combat", 4483362458)
local SettingsTab = Window:CreateTab("Settings", 4483362458)

-- Переменные для функций
local KillAuraActive = false
local AutoWeaponActive = false
local LockRange = 7

-- Логика Kill Aura (пример для PvP)
local player = game.Players.LocalPlayer
local runService = game:GetService("RunService")

local function KillAura()
    if not KillAuraActive then return end
    for _, v in pairs(game.Players:GetPlayers()) do
        if v ~= player and v.Character and v.Character:FindFirstChild("HumanoidRootPart") then
            local distance = (player.Character.HumanoidRootPart.Position - v.Character.HumanoidRootPart.Position).Magnitude
            if distance <= LockRange then
                -- Автоматическая атака (зависит от игры, тут базовый пример)
                local tool = player.Character:FindFirstChildWhichIsA("Tool")
                if tool then
                    tool:Activate()
                end
            end
        end
    end
end

runService.Heartbeat:Connect(KillAura)

-- UI Toggles
CombatTab:CreateSection("KILL AURA")

CombatTab:CreateToggle({
   Name = "Kill Aura",
   CurrentValue = false,
   Flag = "KillAura",
   Callback = function(Value)
       KillAuraActive = Value
       print("Kill Aura: " .. tostring(Value))
   end,
})

CombatTab:CreateToggle({
   Name = "Auto Weapon",
   CurrentValue = false,
   Flag = "AutoWeapon",
   Callback = function(Value)
       AutoWeaponActive = Value
   end,
})

CombatTab:CreateSection("LOCK SETTINGS")

CombatTab:CreateSlider({
   Name = "Lock Range",
   Range = {1, 50},
   Increment = 1,
   Suffix = " studs",
   CurrentValue = 7,
   Flag = "LockRange",
   Callback = function(Value)
       LockRange = Value
   end,
})

-- Вторая часть скрина (Auto Crystal для PvP)
CombatTab:CreateSection("CRYSTAL SETTINGS")

CombatTab:CreateToggle({
   Name = "Auto Crystal",
   CurrentValue = false,
   Flag = "AutoCrystal",
   Callback = function(Value)
       -- Логика для кристаллов (зависит от игры, ставь свой код)
       if Value then
           print("Auto Crystal Enabled")
       end
   end,
})

SettingsTab:CreateButton({
   Name = "Copy Discord Invite",
   Callback = function()
       setclipboard("discord.gg/shaman")
       Rayfield:Notify({
          Title = "Copied",
          Content = "Discord invite copied to clipboard, baby.",
          Duration = 3
       })
   end,
})

-- Уведомление при запуске
Rayfield:Notify({
   Title = "Onyx v67",
   Content = "Script loaded. 6767, let's ride.",
   Duration = 5,
})
