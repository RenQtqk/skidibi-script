local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local player = game.Players.LocalPlayer
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local API_URL = ""
local webhookInterval = 300
local inputTime = 900
local fpsLockEnabled = false
local fpsLockValue = 60
local blackScreenEnabled = false
local autoResetEnabled = false
local autoResetTime = 600
local autoResetRunning = false
local autoResetConnection = nil

getgenv().speed = {
    enabled = false,
    speed = 16,
    control = false,
    friction = 2.0,
    keybind = Enum.KeyCode.KeypadDivide
}

local Window = Rayfield:CreateWindow({
    Name = "skibidi script",
    Icon = 0,
    LoadingTitle = "loading",
    LoadingSubtitle = "by Laqtqk",
    Theme = "AmberGlow",
    DisableRayfieldPrompts = false,
    DisableBuildWarnings = false,
    ConfigurationSaving = {
        Enabled = false
    },
    KeySystem = false
})

local rarity = {
    ["Aura Crate"] = "Legendary",
    ["Cosmetic Crate"] = "Legendary",
    ["Secret Chest"] = "Epic",
    ["Corrupted Crown"] = "Epic",
    ["Transmutation Shards"] = "Epic",
    ["Aero Cores"] = "Epic",
    ["Boss Tickets"] = "Rare",
    ["Diamond"] = "Rare",
    ["Grails"] = "Rare",
    ["Mythical Chest"] = "Rare",
    ["Chrysalis Sigils"] = "Rare",
    ["Dark Grail"] = "Rare",
    ["Clan RR"] = "Rare",
    ["Passive Shard"] = "Rare",
    ["Malevolent Keys"] = "Rare",
    ["Limitless Keys"] = "Rare",
    ["Tempest Relic"] = "Rare",
    ["Slime Key"] = "Rare",
    ["Legendary Chest"] = "Common",
    ["Epic Chest"] = "Common",
    ["Rare Chest"] = "Common",
    ["Common Chest"] = "Common",
    ["Adamantite"] = "Common",
    ["Mythril"] = "Common",
    ["Broken Sword"] = "Common",
    ["Race RR"] = "Common",
    ["Boss Keys"] = "Common",
    ["Obsidian"] = "Common",
    ["Dungeon Keys"] = "Common",
    ["Iron"] = "Common",
    ["Wood"] = "Common",
}

local function safeGetStat(statName)
    local ok, val = pcall(function()
        local ls = player:FindFirstChild("leaderstats")
        if not ls then return 0 end
        local stat = ls:FindFirstChild(statName)
        return stat and stat.Value or 0
    end)
    return ok and tostring(val) or "0"
end

local function getInventoryData()
    local data = { Common = {}, Rare = {}, Epic = {}, Legendary = {} }
    local function addItem(name)
        local t = rarity[name]
        if t then
            data[t][name] = (data[t][name] or 0) + 1
        end
    end
    local backpack = player:FindFirstChild("Backpack")
    if backpack then
        for _, v in pairs(backpack:GetChildren()) do
            pcall(function() addItem(v.Name) end)
        end
    end
    local char = player.Character
    if char then
        for _, v in pairs(char:GetChildren()) do
            pcall(function() addItem(v.Name) end)
        end
    end
    return data
end

local function formatItems(tbl)
    local lines = {}
    for name, count in pairs(tbl) do
        table.insert(lines, "• " .. name .. " x" .. count)
    end
    if #lines == 0 then return "none" end
    return table.concat(lines, "\n")
end

local function sendWebhook()
    local inv = getInventoryData()
    local ok, body = pcall(function()
        return HttpService:JSONEncode({
            embeds = {
                {
                    title = "Inventory Report - " .. player.Name,
                    color = 10181046,
                    fields = {
                        {
                            name = "Player Info",
                            value = "Player: " .. player.Name .. "\nLevel: " .. safeGetStat("Level") .. "\nMoney: $" .. safeGetStat("Money") .. "\nGems: " .. safeGetStat("Gems"),
                            inline = false
                        },
                        { name = "Common",    value = formatItems(inv.Common),    inline = true },
                        { name = "Rare",      value = formatItems(inv.Rare),      inline = true },
                        { name = "Epic",      value = formatItems(inv.Epic),      inline = true },
                        { name = "Legendary", value = formatItems(inv.Legendary), inline = true },
                    },
                    footer = { text = "Skibidi Script" },
                    timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ"),
                }
            }
        })
    end)
    if not ok then return end
    pcall(function()
        HttpService:RequestAsync({
            Url = API_URL,
            Method = "POST",
            Headers = { ["Content-Type"] = "application/json" },
            Body = body
        })
    end)
end

local webhookRunning = false

local function stopWebhook()
    webhookRunning = false
end

local function startWebhook()
    if webhookRunning then return end
    webhookRunning = true
    sendWebhook()
    task.spawn(function()
        while webhookRunning do
            task.wait(webhookInterval)
            if webhookRunning then sendWebhook() end
        end
    end)
end

local webhookTab = Window:CreateTab("Webhook", "send")
webhookTab:CreateSection("Discord Webhook Settings")

local webhookInput = webhookTab:CreateInput({
    Name = "Discord Webhook URL",
    CurrentValue = API_URL,
    PlaceholderText = "https://discord.com/api/webhooks/...",
    RemoveTextAfterFocusLost = false,
    Flag = "WebhookAPIUrl",
    Callback = function(val)
        if val ~= "" then API_URL = val end
    end,
})

local intervalInput = webhookTab:CreateInput({
    Name = "Thoi gian gui (giay)",
    CurrentValue = tostring(webhookInterval),
    PlaceholderText = "300",
    RemoveTextAfterFocusLost = false,
    Flag = "WebhookInterval",
    Callback = function(val)
        local num = tonumber(val)
        if num and num > 0 then webhookInterval = num end
    end,
})

webhookTab:CreateButton({
    Name = "Gui Thu Ngay",
    Callback = function()
        task.spawn(sendWebhook)
        Rayfield:Notify({ Title = "Webhook", Content = "Da gui thu!", Duration = 3 })
    end,
})

webhookTab:CreateToggle({
    Name = "Tu Dong Gui",
    CurrentValue = false,
    Flag = "WebhookAutoToggle",
    Callback = function(state)
        if state then
            startWebhook()
            Rayfield:Notify({ Title = "ON", Content = "Tu dong gui", Duration = 3 })
        else
            stopWebhook()
            Rayfield:Notify({ Title = "OFF", Content = "Da tat", Duration = 3 })
        end
    end,
})

task.spawn(function()
    pcall(function() loadstring(game:HttpGet("https://raw.githubusercontent.com/Stratxgy/Lua-Speed/refs/heads/main/speed.lua"))() end)
end)

local rejoinTab = Window:CreateTab("Rejoin", "clock")
rejoinTab:CreateSection("Auto Rejoin")

local running = false
local connection

local function formatTime(t)
    return string.format("%02d:%02d:%02d", math.floor(t/3600), math.floor((t%3600)/60), math.floor(t%60))
end

local gui = Instance.new("ScreenGui")
gui.Parent = player:WaitForChild("PlayerGui")
gui.ResetOnSpawn = false

local frame = Instance.new("Frame")
frame.Size = UDim2.new(0, 180, 0, 45)
frame.Position = UDim2.new(1, -200, 1, -70)
frame.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
frame.BackgroundTransparency = 0.4
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local stroke = Instance.new("UIStroke")
stroke.Color = Color3.fromRGB(255, 170, 0)
stroke.Thickness = 1.5
stroke.Transparency = 0.3
stroke.Parent = frame

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 12)
corner.Parent = frame

local timerLabel = Instance.new("TextLabel")
timerLabel.Size = UDim2.new(1, 0, 1, 0)
timerLabel.BackgroundTransparency = 1
timerLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
timerLabel.Font = Enum.Font.GothamBold
timerLabel.TextScaled = true
timerLabel.Text = "Auto Rejoin: OFF"
timerLabel.Parent = frame

local function stopRejoin()
    running = false
    if connection then connection:Disconnect() end
    timerLabel.Text = "Auto Rejoin: OFF"
end

local function startRejoin()
    if running then return end
    running = true
    local target = os.clock() + inputTime
    connection = game:GetService("RunService").Heartbeat:Connect(function()
        local left = math.max(0, target - os.clock())
        timerLabel.Text = "Rejoin: " .. formatTime(left)
        if left <= 0 then
            connection:Disconnect()
            game:GetService("TeleportService"):Teleport(game.PlaceId, player)
        end
    end)
end

local rejoinInput = rejoinTab:CreateInput({
    Name = "Thoi gian (giay)",
    CurrentValue = tostring(inputTime),
    PlaceholderText = "900",
    RemoveTextAfterFocusLost = false,
    Flag = "RejoinTime",
    Callback = function(val)
        local num = tonumber(val)
        if num and num > 0 then
            inputTime = num
        end
    end,
})

local rejoinToggle = rejoinTab:CreateToggle({
    Name = "Auto Rejoin",
    CurrentValue = false,
    Flag = "AutoRejoinToggle",
    Callback = function(state)
        if state then startRejoin() else stopRejoin() end
    end,
})

local function resetCharacter()
    pcall(function()
        player.Character:Destroy()
    end)
end

local function stopAutoReset()
    autoResetRunning = false
    if autoResetConnection then
        autoResetConnection:Disconnect()
    end
end

local function startAutoReset()
    if autoResetRunning then return end
    autoResetRunning = true
    autoResetConnection = RunService.Heartbeat:Connect(function()
        if not autoResetRunning then return end
        task.wait(autoResetTime)
        if autoResetRunning then
            resetCharacter()
        end
    end)
end

rejoinTab:CreateSection("Auto Reset Character")

local autoResetInput = rejoinTab:CreateInput({
    Name = "Thoi gian Reset (giay)",
    CurrentValue = tostring(autoResetTime),
    PlaceholderText = "600",
    RemoveTextAfterFocusLost = false,
    Flag = "AutoResetTime",
    Callback = function(val)
        local num = tonumber(val)
        if num and num > 0 then
            autoResetTime = num
        end
    end,
})

local autoResetToggle = rejoinTab:CreateToggle({
    Name = "Auto Reset",
    CurrentValue = false,
    Flag = "AutoResetEnabled",
    Callback = function(state)
        autoResetEnabled = state
        if state then startAutoReset() else stopAutoReset() end
    end,
})

local utilityTab = Window:CreateTab("Utility", "settings")
utilityTab:CreateSection("Black Screen")

local blackGui = Instance.new("ScreenGui")
blackGui.Name = "BlackScreen"
blackGui.ResetOnSpawn = false
blackGui.Enabled = blackScreenEnabled
blackGui.IgnoreGuiInset = true
blackGui.DisplayOrder = 999
blackGui.Parent = player:WaitForChild("PlayerGui")

local blackFrame = Instance.new("Frame")
blackFrame.Size = UDim2.new(1, 0, 1, 0)
blackFrame.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
blackFrame.BorderSizePixel = 0
blackFrame.ZIndex = 10
blackFrame.Parent = blackGui

local eyeBtn = Instance.new("TextButton")
eyeBtn.Size = UDim2.new(0, 36, 0, 36)
eyeBtn.Position = UDim2.new(1, -46, 0, 10)
eyeBtn.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
eyeBtn.BackgroundTransparency = 0.3
eyeBtn.Text = "👁"
eyeBtn.TextSize = 20
eyeBtn.Font = Enum.Font.GothamBold
eyeBtn.ZIndex = 11
eyeBtn.Parent = blackGui

local eyeCorner = Instance.new("UICorner")
eyeCorner.CornerRadius = UDim.new(0, 8)
eyeCorner.Parent = eyeBtn

local blackToggleRef
eyeBtn.MouseButton1Click:Connect(function()
    blackGui.Enabled = false
    if blackToggleRef then blackToggleRef:Set(false) end
    blackScreenEnabled = false
end)

blackToggleRef = utilityTab:CreateToggle({
    Name = "Black Screen",
    CurrentValue = blackScreenEnabled,
    Flag = "BlackScreenEnabled",
    Callback = function(Value)
        blackScreenEnabled = Value
        blackGui.Enabled = Value
    end,
})

utilityTab:CreateSection("FPS Lock")

local function applyFPSLock(fps)
    pcall(function() if setfpscap then setfpscap(fps) end end)
end

local fpsToggleRef = utilityTab:CreateToggle({
    Name = "FPS Lock",
    CurrentValue = fpsLockEnabled,
    Flag = "FPSLockEnabled",
    Callback = function(Value)
        fpsLockEnabled = Value
        if Value then
            applyFPSLock(fpsLockValue)
        else
            pcall(function() if setfpscap then setfpscap(0) end end)
        end
    end,
})

local fpsSliderRef = utilityTab:CreateSlider({
    Name = "FPS Limit",
    Range = {10, 240},
    Increment = 5,
    Suffix = "fps",
    CurrentValue = fpsLockValue,
    Flag = "FPSLockValue",
    Callback = function(Value)
        fpsLockValue = Value
        if fpsLockEnabled then applyFPSLock(Value) end
    end,
})

local playerTab = Window:CreateTab("Player", "person-standing")
playerTab:CreateSection("Speed")

playerTab:CreateToggle({
    Name = "Speed Boost",
    CurrentValue = false,
    Flag = "SpeedEnabled",
    Callback = function(Value)
        getgenv().speed.enabled = Value
    end,
})

playerTab:CreateSlider({
    Name = "Speed Amount",
    Range = {0, 1000},
    Increment = 1,
    Suffix = "WS",
    CurrentValue = 16,
    Flag = "SpeedAmount",
    Callback = function(Value)
        getgenv().speed.speed = Value
    end,
})

playerTab:CreateKeybind({
    Name = "Speed Keybind",
    CurrentKeybind = "KeypadDivide",
    HoldToInteract = false,
    Flag = "SpeedKeybind",
    Callback = function(Keybind)
        getgenv().speed.keybind = Keybind
    end,
})

if autoResetEnabled then
    startAutoReset()
end

Rayfield:Notify({
    Title = "skibidi hub",
    Content = "loaded successfully",
    Duration = 6.5,
    Image = 4483362458,
})
