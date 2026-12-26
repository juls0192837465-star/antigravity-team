local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("TowerConfig"))
local State = ReplicatedStorage:WaitForChild("TDState")
local Lives = State:WaitForChild("Lives")

local map = workspace:WaitForChild("TDMap")
local baseCore = map:WaitForChild("BaseCore")
local baseFolder = map:WaitForChild("Base")
local coreLight = baseCore:FindFirstChild("CoreLight")
local dmgSmoke = baseCore:FindFirstChild("DamageSmoke")
local dmgSparks = baseCore:FindFirstChild("DamageSparks")

local maxLives = Config.StartingLives or 20

local function collectRole(role)
    local list = {}
    for _, inst in ipairs(baseFolder:GetDescendants()) do
        if inst:IsA("BasePart") and inst:GetAttribute("BaseDamageRole") == role then
            table.insert(list, inst)
        end
    end
    if baseCore:GetAttribute("BaseDamageRole") == role then
        table.insert(list, baseCore)
    end
    return list
end

local glowParts = collectRole("Glow")
local shieldParts = collectRole("Shield")
local crackParts = collectRole("Crack")

local function applyBaseState()
    local lives = Lives.Value
    local pct = math.clamp(lives / math.max(1, maxLives), 0, 1)

    local color
    local smokeRate, sparkRate = 0, 0
    local crackTrans = 1
    local shieldTrans = 0.35
    local lightBright = 2.2

    if lives <= 0 then
        color = Color3.fromRGB(70, 32, 36)
        smokeRate = 28
        sparkRate = 18
        crackTrans = 0.1
        shieldTrans = 1
        lightBright = 0.3
    elseif pct < 0.35 then
        color = Color3.fromRGB(255, 62, 62)
        smokeRate = 20
        sparkRate = 14
        crackTrans = 0.05
        shieldTrans = 0.78
        lightBright = 2.6
    elseif pct < 0.65 then
        color = Color3.fromRGB(255, 178, 48)
        smokeRate = 8
        sparkRate = 5
        crackTrans = 0.45
        shieldTrans = 0.55
        lightBright = 2.3
    else
        color = Color3.fromRGB(70, 225, 255)
        smokeRate = 0
        sparkRate = 0
        crackTrans = 1
        shieldTrans = 0.35
        lightBright = 2.2
    end

    baseCore.Color = color
    if coreLight then
        coreLight.Color = color
        coreLight.Brightness = lightBright
    end
    if dmgSmoke then dmgSmoke.Rate = smokeRate end
    if dmgSparks then dmgSparks.Rate = sparkRate end
    for _, p in ipairs(glowParts) do p.Color = color end
    for _, p in ipairs(shieldParts) do
        p.Color = color
        p.Transparency = shieldTrans
    end
    for _, p in ipairs(crackParts) do
        p.Transparency = crackTrans
        p.Color = (lives <= 0) and Color3.fromRGB(160, 40, 25) or Color3.fromRGB(255, 110, 38)
    end
end

Lives.Changed:Connect(applyBaseState)
applyBaseState()
