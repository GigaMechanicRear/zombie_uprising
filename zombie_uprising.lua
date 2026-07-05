--[[
    Zombie Uprising Hub | Rayfield UI
    Auto Farm Zombies / Zombie & Player ESP / Infinite Ammo / God Mode / Speed / Jump
]]

local Rayfield = loadstring(game:HttpGet('https://sirius.menu/rayfield'))()

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer

local Window = Rayfield:CreateWindow({
    Name = "Zombie Uprising Hub",
    LoadingTitle = "NightmareHub",
    LoadingSubtitle = "Enjoy!",
    Theme = "Default",
    ConfigurationSaving = { Enabled = false }
})

local State = {
    AutoFarm = false,
    ZombieESP = false,
    PlayerESP = false,
    InfAmmo = false,
    GodMode = false,
    SpeedEnabled = false,
    WalkSpeed = 16,
    JumpEnabled = false,
    JumpPower = 50,
    FarmDistance = 6, -- studs behind the zombie
}

-- ================= Helpers =================
local function getCharacter()
    local char = LocalPlayer.Character
    if not char then return nil end
    local hrp = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if hrp and hum and hum.Health > 0 then
        return char, hrp, hum
    end
    return nil
end

-- A zombie = model with an alive Humanoid that does not belong to any player
local function isZombie(model)
    if not model:IsA("Model") then return false end
    local hum = model:FindFirstChildOfClass("Humanoid")
    if not hum or hum.Health <= 0 then return false end
    if Players:GetPlayerFromCharacter(model) then return false end
    local root = model:FindFirstChild("HumanoidRootPart") or model.PrimaryPart
    return root ~= nil
end

local function getZombies()
    local zombies = {}
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Humanoid") and obj.Health > 0 then
            local model = obj.Parent
            if model and isZombie(model) then
                table.insert(zombies, model)
            end
        end
    end
    return zombies
end

local function getClosestZombie(fromPos)
    local best, bestDist = nil, math.huge
    for _, z in ipairs(getZombies()) do
        local root = z:FindFirstChild("HumanoidRootPart") or z.PrimaryPart
        if root then
            local d = (root.Position - fromPos).Magnitude
            if d < bestDist then
                best, bestDist = z, d
            end
        end
    end
    return best
end

-- ================= Auto Farm =================
local function attack()
    -- fire the equipped tool; most ZU guns/melee activate on Tool:Activate
    local char = LocalPlayer.Character
    if not char then return end
    local tool = char:FindFirstChildOfClass("Tool")
    if not tool then
        -- equip first tool from backpack
        local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
        local t = backpack and backpack:FindFirstChildOfClass("Tool")
        if t then
            local _, _, hum = getCharacter()
            if hum then hum:EquipTool(t) end
        end
        return
    end
    pcall(function() tool:Activate() end)
    -- some weapons listen for mouse click instead
    if fireclickdetector == nil then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:Button1Down(Vector2.new(0, 0))
            task.wait(0.05)
            VirtualUser:Button1Up(Vector2.new(0, 0))
        end)
    end
end

task.spawn(function()
    while task.wait(0.15) do
        if State.AutoFarm then
            pcall(function()
                local _, hrp = getCharacter()
                if not hrp then return end
                local zombie = getClosestZombie(hrp.Position)
                if zombie then
                    local root = zombie:FindFirstChild("HumanoidRootPart") or zombie.PrimaryPart
                    if root then
                        -- stand behind the zombie, facing it
                        local offset = root.CFrame.LookVector * -State.FarmDistance
                        hrp.CFrame = CFrame.new(root.Position + offset + Vector3.new(0, 1, 0), root.Position)
                        attack()
                    end
                end
            end)
        end
    end
end)

-- ================= ESP =================
local espFolder = Instance.new("Folder")
espFolder.Name = "ZUESP"
espFolder.Parent = game:GetService("CoreGui")

local zombieHl, playerHl = {}, {}

local function clearESP(map)
    for k, hl in pairs(map) do
        hl:Destroy()
        map[k] = nil
    end
end

RunService.Heartbeat:Connect(function()
    -- zombie ESP (red)
    if State.ZombieESP then
        local alive = {}
        for _, z in ipairs(getZombies()) do
            alive[z] = true
            if not zombieHl[z] then
                local hl = Instance.new("Highlight")
                hl.FillColor = Color3.fromRGB(255, 40, 40)
                hl.OutlineColor = Color3.fromRGB(255, 120, 120)
                hl.FillTransparency = 0.55
                hl.Adornee = z
                hl.Parent = espFolder
                zombieHl[z] = hl
            end
        end
        for z, hl in pairs(zombieHl) do
            if not alive[z] then
                hl:Destroy()
                zombieHl[z] = nil
            end
        end
    elseif next(zombieHl) then
        clearESP(zombieHl)
    end

    -- player ESP (green)
    if State.PlayerESP then
        local alive = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LocalPlayer and plr.Character then
                alive[plr] = true
                if not playerHl[plr] then
                    local hl = Instance.new("Highlight")
                    hl.FillColor = Color3.fromRGB(40, 255, 90)
                    hl.OutlineColor = Color3.fromRGB(160, 255, 180)
                    hl.FillTransparency = 0.55
                    hl.Parent = espFolder
                    playerHl[plr] = hl
                end
                playerHl[plr].Adornee = plr.Character
            end
        end
        for plr, hl in pairs(playerHl) do
            if not alive[plr] then
                hl:Destroy()
                playerHl[plr] = nil
            end
        end
    elseif next(playerHl) then
        clearESP(playerHl)
    end
end)

-- ================= Infinite Ammo =================
local function patchWeapon(tool)
    if not tool:IsA("Tool") then return end
    pcall(function()
        for _, v in ipairs(tool:GetDescendants()) do
            if v:IsA("NumberValue") or v:IsA("IntValue") then
                local n = v.Name:lower()
                if n:find("ammo") or n:find("clip") or n:find("mag") or n:find("bullets") then
                    v.Value = math.max(v.Value, 9999)
                end
            end
        end
    end)
end

task.spawn(function()
    while task.wait(0.5) do
        if State.InfAmmo then
            local char = LocalPlayer.Character
            if char then
                for _, tool in ipairs(char:GetChildren()) do patchWeapon(tool) end
            end
            local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
            if backpack then
                for _, tool in ipairs(backpack:GetChildren()) do patchWeapon(tool) end
            end
        end
    end
end)

-- ================= God Mode =================
task.spawn(function()
    while task.wait(0.2) do
        if State.GodMode then
            pcall(function()
                local _, _, hum = getCharacter()
                if hum then
                    if hum.MaxHealth < 1e6 then hum.MaxHealth = 1e6 end
                    if hum.Health < hum.MaxHealth then hum.Health = hum.MaxHealth end
                end
            end)
        end
    end
end)

-- ================= Speed / Jump =================
RunService.Heartbeat:Connect(function()
    local _, _, hum = getCharacter()
    if not hum then return end
    if State.SpeedEnabled and hum.WalkSpeed ~= State.WalkSpeed then
        hum.WalkSpeed = State.WalkSpeed
    end
    if State.JumpEnabled then
        if hum.UseJumpPower ~= nil then hum.UseJumpPower = true end
        if hum.JumpPower ~= State.JumpPower then hum.JumpPower = State.JumpPower end
    end
end)

-- ================= UI =================
local FarmTab = Window:CreateTab("Farm", 4483362458)

FarmTab:CreateToggle({
    Name = "Auto Farm Zombies",
    CurrentValue = false,
    Callback = function(Value) State.AutoFarm = Value end
})

FarmTab:CreateSlider({
    Name = "Farm Distance (studs)",
    Range = {3, 15},
    Increment = 1,
    CurrentValue = 6,
    Callback = function(Value) State.FarmDistance = Value end
})

FarmTab:CreateToggle({
    Name = "Infinite Ammo",
    CurrentValue = false,
    Callback = function(Value) State.InfAmmo = Value end
})

local VisualTab = Window:CreateTab("Visuals", 4483362458)

VisualTab:CreateToggle({
    Name = "Zombie ESP (red)",
    CurrentValue = false,
    Callback = function(Value) State.ZombieESP = Value end
})

VisualTab:CreateToggle({
    Name = "Player ESP (green)",
    CurrentValue = false,
    Callback = function(Value) State.PlayerESP = Value end
})

local PlayerTab = Window:CreateTab("Player", 4483362458)

PlayerTab:CreateToggle({
    Name = "God Mode",
    CurrentValue = false,
    Callback = function(Value) State.GodMode = Value end
})

PlayerTab:CreateToggle({
    Name = "Speed Hack",
    CurrentValue = false,
    Callback = function(Value)
        State.SpeedEnabled = Value
        if not Value then
            local _, _, hum = getCharacter()
            if hum then hum.WalkSpeed = 16 end
        end
    end
})

PlayerTab:CreateSlider({
    Name = "Walk Speed",
    Range = {16, 150},
    Increment = 1,
    CurrentValue = 16,
    Callback = function(Value) State.WalkSpeed = Value end
})

PlayerTab:CreateToggle({
    Name = "Jump Boost",
    CurrentValue = false,
    Callback = function(Value)
        State.JumpEnabled = Value
        if not Value then
            local _, _, hum = getCharacter()
            if hum then hum.JumpPower = 50 end
        end
    end
})

PlayerTab:CreateSlider({
    Name = "Jump Power",
    Range = {50, 250},
    Increment = 5,
    CurrentValue = 50,
    Callback = function(Value) State.JumpPower = Value end
})

-- Anti AFK
LocalPlayer.Idled:Connect(function()
    VirtualUser:CaptureController()
    VirtualUser:ClickButton2(Vector2.new())
end)

Rayfield:Notify({Title = "Zombie Uprising Hub", Content = "Loaded successfully!", Duration = 4})
