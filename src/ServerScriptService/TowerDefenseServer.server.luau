local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local Config = require(ReplicatedStorage:WaitForChild("TowerConfig"))
local ZConfig = require(ReplicatedStorage:WaitForChild("ZombieConfig"))
local ZombiesFolder = ReplicatedStorage:WaitForChild("Zombies")
local AlliesFolder = ReplicatedStorage:WaitForChild("Allies")
local Events = ReplicatedStorage:WaitForChild("TDEvents")
local State = ReplicatedStorage:WaitForChild("TDState")

local Lives = State:WaitForChild("Lives")
local Wave = State:WaitForChild("Wave")
local Status = State:WaitForChild("Status")
local InWave = State:WaitForChild("InWave")
local GameOver = State:WaitForChild("GameOver")
local MaxWaves = State:WaitForChild("MaxWaves")
local MaxLives = State:WaitForChild("MaxLives")
local WaveTimer = State:WaitForChild("WaveTimer")
local WAVE_DURATION = 45
local GameSpeed = State:WaitForChild("GameSpeed")
local AllyHPMult = State:WaitForChild("AllyHPMult")
local AllyDmgMult = State:WaitForChild("AllyDmgMult")

local map = workspace:WaitForChild("TDMap")
local ground = map:WaitForChild("Ground")
local waypointsFolder = map:WaitForChild("Waypoints")
local towersFolder = map:WaitForChild("Towers")
local enemiesFolder = map:WaitForChild("Enemies")

local waypoints = {}
for i = 1, #waypointsFolder:GetChildren() do
    local wp = waypointsFolder:FindFirstChild(tostring(i))
    if wp then
        table.insert(waypoints, wp.Position)
    end
end

local activeEnemies = {}
local activeTowers = {}
local dyingEnemies = {}
local activeAllies = {}
local playerCooldowns = {}
local nextTowerId = 0

local function distanceToSegment2D(p, a, b)
    local px, pz = p.X, p.Z
    local ax, az = a.X, a.Z
    local bx, bz = b.X, b.Z
    local dx, dz = bx - ax, bz - az
    local lenSq = dx * dx + dz * dz
    if lenSq == 0 then
        return math.sqrt((px - ax)^2 + (pz - az)^2)
    end
    local t = math.clamp(((px - ax) * dx + (pz - az) * dz) / lenSq, 0, 1)
    local cx, cz = ax + t * dx, az + t * dz
    return math.sqrt((px - cx)^2 + (pz - cz)^2)
end

local function isValidPlacement(pos)
    local halfX = ground.Size.X / 2 - 3
    local halfZ = ground.Size.Z / 2 - 3
    if math.abs(pos.X - ground.Position.X) > halfX or math.abs(pos.Z - ground.Position.Z) > halfZ then
        return false
    end
    for i = 1, #waypoints - 1 do
        if distanceToSegment2D(pos, waypoints[i], waypoints[i + 1]) < Config.PathClearance then
            return false
        end
    end
    for _, t in ipairs(activeTowers) do
        local dist = (Vector3.new(pos.X, 0, pos.Z) - Vector3.new(t.Position.X, 0, t.Position.Z)).Magnitude
        if dist < Config.MinTowerSpacing then
            return false
        end
    end
    return true
end

local function awardAllPlayers(amount)
    for _, plr in ipairs(Players:GetPlayers()) do
        local ls = plr:FindFirstChild("leaderstats")
        if ls and ls:FindFirstChild("Cash") then
            ls.Cash.Value += amount
        end
    end
end

local function updateWaveStat(w)
    for _, plr in ipairs(Players:GetPlayers()) do
        local ls = plr:FindFirstChild("leaderstats")
        if ls and ls:FindFirstChild("Wave") then
            ls.Wave.Value = w
        end
    end
end

local function makeTPart(name, size, color, mat, parent, shape)
    local p = Instance.new("Part")
    p.Name = name
    p.Size = size
    p.Color = color
    p.Material = mat or Enum.Material.Metal
    p.Anchored = true
    p.CanCollide = false
    p.TopSurface = Enum.SurfaceType.Smooth
    p.BottomSurface = Enum.SurfaceType.Smooth
    if shape then p.Shape = shape end
    p.Parent = parent
    return p
end

local function createTowerModel(towerType, pos)
    local cfg = Config.Towers[towerType]
    local model = Instance.new("Model")
    model.Name = towerType

    -- Reinforced Anti-Kaiju base platform
    local base = makeTPart("Base", Vector3.new(4.8, 0.9, 4.8), Color3.fromRGB(52, 56, 64), Enum.Material.Concrete, model)
    base.Position = Vector3.new(pos.X, 1.45, pos.Z)
    base.CanCollide = true

    local trim = makeTPart("BaseTrim", Vector3.new(4.2, 0.5, 4.2), Color3.fromRGB(36, 40, 46), Enum.Material.DiamondPlate, model)
    trim.Position = Vector3.new(pos.X, 2.0, pos.Z)

    -- Corner anchor bolts / pads
    for _, sx in ipairs({-1.9, 1.9}) do
        for _, sz in ipairs({-1.9, 1.9}) do
            local pad = makeTPart("CornerPad", Vector3.new(0.85, 0.7, 0.85), Color3.fromRGB(220, 175, 45), Enum.Material.Metal, model)
            pad.Position = Vector3.new(pos.X + sx, 1.55, pos.Z + sz)
        end
    end

    -- Pedestal
    local pillar = makeTPart("Pillar", Vector3.new(2.2, 2.3, 2.2), Color3.fromRGB(48, 52, 60), Enum.Material.Metal, model, Enum.PartType.Cylinder)
    pillar.CFrame = CFrame.new(pos.X, 3.25, pos.Z) * CFrame.Angles(0, 0, math.rad(90))

    -- Rotating turret head pivot
    local headPos = Vector3.new(pos.X, 4.85, pos.Z)
    local head = makeTPart("Head", Vector3.new(2.4, 1.6, 2.8), cfg.Color, Enum.Material.Metal, model)
    head.Position = headPos

    local headExtras = {}
    local function addHeadPart(name, size, color, mat, relCF, shape)
        local p = makeTPart(name, size, color, mat, model, shape)
        p.CFrame = head.CFrame * relCF
        table.insert(headExtras, { Part = p, RelCF = relCF })
        return p
    end

    local barrel
    if towerType == "Turret" then
        -- Dual-barrel Anti-Kaiju Cannon
        addHeadPart("ArmorTop", Vector3.new(2.6, 0.45, 2.4), Color3.fromRGB(42, 48, 58), Enum.Material.DiamondPlate, CFrame.new(0, 0.85, 0.1))
        addHeadPart("EnergyStrip", Vector3.new(2.5, 0.22, 1.2), Color3.fromRGB(90, 220, 255), Enum.Material.Neon, CFrame.new(0, 0.25, 0.2))
        addHeadPart("Scope", Vector3.new(0.45, 0.45, 1.2), Color3.fromRGB(30, 32, 36), Enum.Material.Metal, CFrame.new(0.85, 1.2, -0.3))
        barrel = addHeadPart("Barrel", Vector3.new(0.55, 0.55, 2.8), Color3.fromRGB(32, 35, 42), Enum.Material.Metal, CFrame.new(-0.55, 0.05, -2.1))
        addHeadPart("Barrel2", Vector3.new(0.55, 0.55, 2.8), Color3.fromRGB(32, 35, 42), Enum.Material.Metal, CFrame.new(0.55, 0.05, -2.1))
        addHeadPart("Muzzle1", Vector3.new(0.68, 0.68, 0.45), cfg.BeamColor, Enum.Material.Neon, CFrame.new(-0.55, 0.05, -3.45))
        addHeadPart("Muzzle2", Vector3.new(0.68, 0.68, 0.45), cfg.BeamColor, Enum.Material.Neon, CFrame.new(0.55, 0.05, -3.45))

    elseif towerType == "Rapid" then
        -- Gatling Defense with twin ammo drums & multi-barrels
        addHeadPart("AmmoDrumL", Vector3.new(0.95, 1.1, 1.1), Color3.fromRGB(190, 60, 50), Enum.Material.Metal, CFrame.new(-1.55, -0.05, 0.2))
        addHeadPart("AmmoDrumR", Vector3.new(0.95, 1.1, 1.1), Color3.fromRGB(190, 60, 50), Enum.Material.Metal, CFrame.new(1.55, -0.05, 0.2))
        addHeadPart("Sight", Vector3.new(0.32, 0.32, 0.8), Color3.fromRGB(255, 65, 65), Enum.Material.Neon, CFrame.new(0, 1.0, -0.4))
        barrel = addHeadPart("Barrel", Vector3.new(0.35, 0.35, 2.6), Color3.fromRGB(30, 32, 38), Enum.Material.Metal, CFrame.new(0, 0.25, -2.2))
        addHeadPart("BarrelL", Vector3.new(0.32, 0.32, 2.6), Color3.fromRGB(30, 32, 38), Enum.Material.Metal, CFrame.new(-0.32, -0.18, -2.2))
        addHeadPart("BarrelR", Vector3.new(0.32, 0.32, 2.6), Color3.fromRGB(30, 32, 38), Enum.Material.Metal, CFrame.new(0.32, -0.18, -2.2))
        addHeadPart("Clamp", Vector3.new(1.15, 0.95, 0.35), Color3.fromRGB(70, 72, 80), Enum.Material.Metal, CFrame.new(0, 0.0, -2.9))

    elseif towerType == "Sniper" then
        -- High-power Electromagnetic Railgun
        addHeadPart("PowerCore", Vector3.new(1.6, 0.65, 1.8), Color3.fromRGB(60, 235, 255), Enum.Material.Neon, CFrame.new(0, 0.92, 0.35))
        barrel = addHeadPart("Barrel", Vector3.new(0.38, 0.38, 4.8), Color3.fromRGB(30, 34, 42), Enum.Material.Metal, CFrame.new(0, 0.35, -3.1))
        addHeadPart("RailBottom", Vector3.new(0.38, 0.38, 4.8), Color3.fromRGB(30, 34, 42), Enum.Material.Metal, CFrame.new(0, -0.35, -3.1))
        addHeadPart("PlasmaRail", Vector3.new(0.22, 0.34, 4.5), Color3.fromRGB(100, 245, 255), Enum.Material.Neon, CFrame.new(0, 0.0, -3.0))
        addHeadPart("Coil1", Vector3.new(0.75, 1.15, 0.32), Color3.fromRGB(255, 200, 50), Enum.Material.Metal, CFrame.new(0, 0, -2.1))
        addHeadPart("Coil2", Vector3.new(0.75, 1.15, 0.32), Color3.fromRGB(255, 200, 50), Enum.Material.Metal, CFrame.new(0, 0, -3.8))

    elseif towerType == "JetJaguar" then
        -- Jet Jaguar Hero Launch Pad / Hangar
        head.Size = Vector3.new(3.6, 2.5, 3.4)
        head.Color = Color3.fromRGB(35, 78, 168)
        addHeadPart("RoofRed", Vector3.new(3.8, 0.5, 3.6), Color3.fromRGB(215, 45, 45), Enum.Material.Metal, CFrame.new(0, 1.45, 0))
        addHeadPart("BayYellow", Vector3.new(2.2, 1.8, 0.3), Color3.fromRGB(255, 225, 70), Enum.Material.Neon, CFrame.new(0, -0.25, -1.7))
        barrel = addHeadPart("Barrel", Vector3.new(0.4, 2.2, 0.4), Color3.fromRGB(255, 225, 70), Enum.Material.Neon, CFrame.new(1.3, 2.4, 0.8))

    elseif towerType == "Barracks" then
        -- Allied Unit Spawner / Barracks Hangar
        head.Size = Vector3.new(3.2, 2.2, 3.0)
        head.Color = Color3.fromRGB(48, 62, 58)
        addHeadPart("HangarRoof", Vector3.new(3.4, 0.45, 3.2), Color3.fromRGB(50, 200, 110), Enum.Material.Metal, CFrame.new(0, 1.25, 0))
        addHeadPart("DeployDoor", Vector3.new(2.0, 1.5, 0.3), Color3.fromRGB(80, 255, 145), Enum.Material.Neon, CFrame.new(0, -0.25, -1.5))
        barrel = addHeadPart("Barrel", Vector3.new(0.28, 1.8, 0.28), Color3.fromRGB(90, 255, 150), Enum.Material.Neon, CFrame.new(1.1, 2.1, 0.7))

    else
        -- Mortar / Missile AOE Pod
        head.Size = Vector3.new(3.0, 2.1, 2.6)
        addHeadPart("HazardTop", Vector3.new(3.1, 0.35, 2.7), Color3.fromRGB(40, 42, 48), Enum.Material.DiamondPlate, CFrame.new(0, 1.15, 0))
        addHeadPart("RadarDish", Vector3.new(1.1, 0.2, 1.1), Color3.fromRGB(255, 175, 45), Enum.Material.Metal, CFrame.new(0.85, 1.55, 0.35) * CFrame.Angles(math.rad(-25), 0, 0))
        barrel = addHeadPart("Barrel", Vector3.new(0.75, 0.75, 1.6), Color3.fromRGB(255, 115, 30), Enum.Material.Neon, CFrame.new(-0.7, 0.4, -1.35))
        addHeadPart("Tube2", Vector3.new(0.75, 0.75, 1.6), Color3.fromRGB(255, 115, 30), Enum.Material.Neon, CFrame.new(0.7, 0.4, -1.35))
        addHeadPart("Tube3", Vector3.new(0.75, 0.75, 1.6), Color3.fromRGB(255, 115, 30), Enum.Material.Neon, CFrame.new(-0.7, -0.45, -1.35))
        addHeadPart("Tube4", Vector3.new(0.75, 0.75, 1.6), Color3.fromRGB(255, 115, 30), Enum.Material.Neon, CFrame.new(0.7, -0.45, -1.35))
    end

    nextTowerId += 1
    local tId = nextTowerId
    model.PrimaryPart = base
    model:SetAttribute("TowerId", tId)
    model:SetAttribute("TowerType", towerType)
    model:SetAttribute("Level", 0)
    model:SetAttribute("TotalCost", cfg.Cost)
    model:SetAttribute("TotalDamage", 0)
    model:SetAttribute("TargetMode", "First")
    model:SetAttribute("Damage", cfg.Damage)
    model:SetAttribute("Range", cfg.Range)
    model:SetAttribute("FireRate", cfg.FireRate)
    model:SetAttribute("SplashRadius", cfg.SplashRadius or 0)
    if cfg.IsSpawner then
        model:SetAttribute("NextSpawnAt", workspace:GetServerTimeNow() + cfg.SpawnInterval)
    end
    model.Parent = towersFolder

    table.insert(activeTowers, {
        Id = tId,
        Type = towerType,
        Model = model,
        Head = head,
        Barrel = barrel,
        HeadExtras = headExtras,
        Config = cfg,
        Level = 0,
        TotalCost = cfg.Cost,
        TotalDamage = 0,
        TargetMode = "First",
        Damage = cfg.Damage,
        Range = cfg.Range,
        FireRate = cfg.FireRate,
        SplashRadius = cfg.SplashRadius or 0,
        Position = headPos,
        LastShot = cfg.IsSpawner and os.clock() or 0,
    })
end

local function createBeam(fromPos, toPos, color, thickness)
    local w = thickness or 0.25
    local dist = (toPos - fromPos).Magnitude
    local beam = Instance.new("Part")
    beam.Anchored = true
    beam.CanCollide = false
    beam.Material = Enum.Material.Neon
    beam.Color = color
    beam.Size = Vector3.new(w, w, dist)
    beam.CFrame = CFrame.lookAt((fromPos + toPos) / 2, toPos)
    beam.Parent = workspace
    Debris:AddItem(beam, 0.1)
end

local function createBullet(fromPos, toPos)
    local bullet = Instance.new("Part")
    bullet.Name = "Bullet"
    bullet.Anchored = true
    bullet.CanCollide = false
    bullet.Material = Enum.Material.Neon
    bullet.Color = Color3.fromRGB(255, 220, 110) -- Gold/yellow tracer bullet
    bullet.Size = Vector3.new(0.16, 0.16, 0.75)
    bullet.CFrame = CFrame.lookAt(fromPos, toPos)
    bullet.Parent = workspace

    local dist = (toPos - fromPos).Magnitude
    local travelTime = math.clamp(dist / 95, 0.05, 0.22)
    local tween = TweenService:Create(bullet, TweenInfo.new(travelTime, Enum.EasingStyle.Linear), {
        CFrame = CFrame.lookAt(toPos, toPos + (toPos - fromPos).Unit)
    })
    tween:Play()
    Debris:AddItem(bullet, travelTime + 0.02)
end

local function createExplosionEffect(pos, radius, color)
    local sphere = Instance.new("Part")
    sphere.Name = "AOEExplosion"
    sphere.Shape = Enum.PartType.Ball
    sphere.Anchored = true
    sphere.CanCollide = false
    sphere.Material = Enum.Material.Neon
    sphere.Color = color
    sphere.Transparency = 0.25
    sphere.Size = Vector3.new(1, 1, 1)
    sphere.Position = pos
    sphere.Parent = workspace

    local tween = TweenService:Create(sphere, TweenInfo.new(0.32, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
        Size = Vector3.new(radius * 2, radius * 2, radius * 2),
        Transparency = 1,
    })
    tween:Play()
    Debris:AddItem(sphere, 0.36)
end

local function spawnJetJaguar(cfg)
    local template = AlliesFolder:FindFirstChild("JetJaguar")
    if not template then return end

    local lastIdx = #waypoints
    local startWP = waypoints[lastIdx]
    local prevWP = waypoints[lastIdx - 1]
    local model = template:Clone()
    model.Name = "JetJaguar_Active"
    local root = model.PrimaryPart
    if not root then model:Destroy() return end

    local rootCF = root.CFrame
    local partsInfo = {}
    for _, p in ipairs(model:GetDescendants()) do
        if p:IsA("BasePart") and p ~= root then
            table.insert(partsInfo, {
                Part = p,
                RelCF = rootCF:ToObjectSpace(p.CFrame),
                Name = p.Name,
            })
        end
    end

    local offsetY = root.Position.Y + 1.0
    local startPos = Vector3.new(startWP.X, offsetY, startWP.Z)
    local lookPos = Vector3.new(prevWP.X, offsetY, prevWP.Z)
    model:PivotTo(CFrame.lookAt(startPos, lookPos))
    model.Parent = enemiesFolder

    local head = model:FindFirstChild("Head") or root
    local jjHP = math.floor(cfg.UnitHP * AllyHPMult.Value)
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.new(0, 76, 0, 16)
    bb.StudsOffset = Vector3.new(0, 2.9, 0)
    bb.AlwaysOnTop = true
    bb.Parent = head

    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
    bg.BorderSizePixel = 0
    bg.Parent = bb

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(1, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(65, 190, 255)
    fill.BorderSizePixel = 0
    fill.Parent = bg

    local jjText = Instance.new("TextLabel")
    jjText.Size = UDim2.new(1, 0, 1, 0)
    jjText.BackgroundTransparency = 1
    jjText.Text = jjHP .. "/" .. jjHP
    jjText.TextColor3 = Color3.new(1, 1, 1)
    jjText.TextStrokeTransparency = 0.25
    jjText.Font = Enum.Font.GothamBlack
    jjText.TextSize = 11
    jjText.ZIndex = 3
    jjText.Parent = bg

    table.insert(activeAllies, {
        IsHero = true,
        Model = model,
        Root = root,
        PartsInfo = partsInfo,
        HP = math.floor(cfg.UnitHP * AllyHPMult.Value),
        MaxHP = math.floor(cfg.UnitHP * AllyHPMult.Value),
        BaseHP = cfg.UnitHP,
        Speed = cfg.UnitSpeed,
        Damage = math.floor(cfg.Damage * AllyDmgMult.Value),
        BaseDamage = cfg.Damage,
        Range = cfg.Range,
        FireRate = cfg.FireRate,
        ContactRadius = cfg.ContactRadius or 5.0,
        BeamColor = cfg.BeamColor,
        WaypointIndex = lastIdx - 1,
        OffsetY = offsetY,
        Pos = startPos,
        LastShot = 0,
        AnimPhase = 0,
        BarFill = fill,
        BarText = jjText,
    })
end

local function spawnAllyUnit(cfg)
    if cfg.UnitType == "JetJaguar" then
        spawnJetJaguar(cfg)
        return
    end
    local lastIdx = #waypoints
    local startWP = waypoints[lastIdx]
    local prevWP = waypoints[lastIdx - 1]
    local startPos = Vector3.new(startWP.X, 2.0, startWP.Z)
    local lookPos = Vector3.new(prevWP.X, 2.0, prevWP.Z)
    local squadCF = CFrame.lookAt(startPos, lookPos)

    local squadModel = Instance.new("Model")
    squadModel.Name = "MilitarySquad"

    local count = cfg.SquadSize or 20
    local cols = 4
    local rows = math.ceil(count / cols)
    local spacing = 1.55

    local totalHP = cfg.UnitHP * count
    local soldiers = {}

    -- Invisible center pivot for the single unified troop
    local centerRoot = Instance.new("Part")
    centerRoot.Name = "SquadRoot"
    centerRoot.Size = Vector3.new(1, 1, 1)
    centerRoot.Transparency = 1
    centerRoot.Anchored = true
    centerRoot.CanCollide = false
    centerRoot.CFrame = squadCF
    centerRoot.Parent = squadModel

    -- Shared overhead HP bar for the whole squad
    local sqHP = math.floor(totalHP * AllyHPMult.Value)
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.new(0, 74, 0, 16)
    bb.StudsOffset = Vector3.new(0, 3.3, 0)
    bb.AlwaysOnTop = true
    bb.Parent = centerRoot

    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
    bg.BorderSizePixel = 0
    bg.Parent = bb

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(1, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(80, 240, 130)
    fill.BorderSizePixel = 0
    fill.Parent = bg

    local sqText = Instance.new("TextLabel")
    sqText.Size = UDim2.new(1, 0, 1, 0)
    sqText.BackgroundTransparency = 1
    sqText.Text = sqHP .. "/" .. sqHP
    sqText.TextColor3 = Color3.new(1, 1, 1)
    sqText.TextStrokeTransparency = 0.25
    sqText.Font = Enum.Font.GothamBlack
    sqText.TextSize = 11
    sqText.ZIndex = 3
    sqText.Parent = bg

    for i = 0, count - 1 do
        local row = math.floor(i / cols)
        local col = i % cols
        local ox = (col - (cols - 1) / 2) * spacing
        local oz = (row - (rows - 1) / 2) * spacing
        local relCF = CFrame.new(ox, 0, oz)

        local body = Instance.new("Part")
        body.Name = "Soldier_" .. (i + 1)
        body.Size = Vector3.new(0.85, 1.05, 0.55)
        body.Anchored = true
        body.CanCollide = false
        body.Material = Enum.Material.Fabric
        body.Color = Color3.fromRGB(72, 90, 56)
        body.CFrame = squadCF * relCF
        body.Parent = squadModel

        local helmet = Instance.new("Part")
        helmet.Name = "Helmet"
        helmet.Size = Vector3.new(0.72, 0.5, 0.72)
        helmet.Anchored = true
        helmet.CanCollide = false
        helmet.Material = Enum.Material.Metal
        helmet.Color = Color3.fromRGB(52, 66, 42)
        helmet.CFrame = body.CFrame * CFrame.new(0, 0.72, 0)
        helmet.Parent = squadModel

        local gun = Instance.new("Part")
        gun.Name = "Gun"
        gun.Size = Vector3.new(0.18, 0.22, 1.05)
        gun.Anchored = true
        gun.CanCollide = false
        gun.Material = Enum.Material.Metal
        gun.Color = Color3.fromRGB(28, 30, 34)
        gun.CFrame = body.CFrame * CFrame.new(0.45, 0.1, -0.55)
        gun.Parent = squadModel

        table.insert(soldiers, {
            Body = body,
            Helmet = helmet,
            Gun = gun,
            RelCF = relCF,
        })
    end

    squadModel.PrimaryPart = centerRoot
    squadModel.Parent = enemiesFolder

    table.insert(activeAllies, {
        Model = squadModel,
        Root = centerRoot,
        Soldiers = soldiers,
        HP = math.floor(totalHP * AllyHPMult.Value),
        MaxHP = math.floor(totalHP * AllyHPMult.Value),
        BaseHP = totalHP,
        Speed = cfg.UnitSpeed,
        Damage = math.floor(cfg.Damage * count * AllyDmgMult.Value),
        BaseDamage = cfg.Damage * count,
        Range = cfg.Range,
        FireRate = cfg.FireRate,
        ContactRadius = (cfg.ContactRadius or 3.5) + 1.5,
        BeamColor = cfg.BeamColor,
        WaypointIndex = lastIdx - 1,
        Pos = startPos,
        LastShot = 0,
        BarFill = fill,
        BarText = sqText,
    })
end

local function playDeathAnimation(enemy)
    if enemy.Dying then return end
    enemy.Dying = true
    if enemy.Billboard then
        enemy.Billboard:Destroy()
        enemy.Billboard = nil
    end

    local startCF = enemy.Model:GetPivot()
    local fallCF = startCF * CFrame.new(0, -enemy.OffsetY + 1.6, 0.8) * CFrame.Angles(math.rad(-88), 0, 0)

    table.insert(dyingEnemies, {
        Model = enemy.Model,
        StartCF = startCF,
        EndCF = fallCF,
        Elapsed = 0,
        Duration = 0.65,
        Parts = {},
    })
    local rec = dyingEnemies[#dyingEnemies]
    for _, inst in ipairs(enemy.Model:GetDescendants()) do
        if inst:IsA("BasePart") and inst.Name ~= "HumanoidRootPart" then
            table.insert(rec.Parts, { Part = inst, StartTrans = inst.Transparency })
        end
    end
end

local function spawnZombie(zombieKey, waveBonus)
    local zc = ZConfig.Zombies[zombieKey] or ZConfig.Zombies.Classic
    local template = ZombiesFolder:FindFirstChild(zc.ModelName)
    if not template then return end

    local model = template:Clone()
    model.Name = zc.ModelName .. "_Active"
    local root = model.PrimaryPart
    if not root then model:Destroy() return end

    local rootCF = root.CFrame
    local partsInfo = {}
    for _, p in ipairs(model:GetDescendants()) do
        if p:IsA("BasePart") and p ~= root then
            table.insert(partsInfo, {
                Part = p,
                RelCF = rootCF:ToObjectSpace(p.CFrame),
                Name = p.Name,
            })
        end
    end

    local offsetY = root.Position.Y
    local startPos = Vector3.new(waypoints[1].X, offsetY + 1.0, waypoints[1].Z)
    local nextPos = Vector3.new(waypoints[2].X, offsetY + 1.0, waypoints[2].Z)
    model:PivotTo(CFrame.lookAt(startPos, nextPos))
    model.Parent = enemiesFolder

    local maxHP = zc.HP + (waveBonus or 0)
    model:SetAttribute("DisplayName", string.gsub(zc.DisplayName or zombieKey, "\n", " "))
    model:SetAttribute("HP", math.max(0, math.floor(maxHP)))
    model:SetAttribute("MaxHP", math.max(1, math.floor(maxHP)))

    local head = model:FindFirstChild("Head") or root
    local bb = Instance.new("BillboardGui")
    bb.Size = UDim2.new(0, 68, 0, 16)
    bb.StudsOffset = Vector3.new(0, 2.5, 0)
    bb.AlwaysOnTop = true
    bb.Parent = head

    local bg = Instance.new("Frame")
    bg.Size = UDim2.new(1, 0, 1, 0)
    bg.BackgroundColor3 = Color3.fromRGB(20, 20, 24)
    bg.BorderSizePixel = 0
    bg.Parent = bb

    local fill = Instance.new("Frame")
    fill.Size = UDim2.new(1, 0, 1, 0)
    fill.BackgroundColor3 = Color3.fromRGB(70, 225, 90)
    fill.BorderSizePixel = 0
    fill.Parent = bg

    local hpText = Instance.new("TextLabel")
    hpText.Size = UDim2.new(1, 0, 1, 0)
    hpText.BackgroundTransparency = 1
    hpText.Text = math.ceil(maxHP) .. "/" .. math.ceil(maxHP)
    hpText.TextColor3 = Color3.new(1, 1, 1)
    hpText.TextStrokeTransparency = 0.25
    hpText.Font = Enum.Font.GothamBlack
    hpText.TextSize = 11
    hpText.ZIndex = 3
    hpText.Parent = bg

    table.insert(activeEnemies, {
        Model = model,
        Root = root,
        HP = maxHP,
        MaxHP = maxHP,
        Speed = zc.Speed,
        Reward = zc.Reward,
        Damage = zc.Damage,
        WaypointIndex = 2,
        Progress = 0,
        OffsetY = offsetY + 1.0,
        Pos = startPos,
        BarFill = fill,
        BarText = hpText,
        Billboard = bb,
        PartsInfo = partsInfo,
        AnimPhase = math.random() * math.pi * 2,
        Dying = false,
    })
end

local function updateHealthBar(e)
    if not e.BarFill then return end
    local cur = math.max(0, math.ceil(e.HP))
    local maxH = math.max(1, math.ceil(e.MaxHP))
    local pct = math.clamp(e.HP / e.MaxHP, 0, 1)
    e.BarFill.Size = UDim2.new(pct, 0, 1, 0)
    if e.BarText then
        e.BarText.Text = cur .. "/" .. maxH
    end
    if pct < 0.35 then
        e.BarFill.BackgroundColor3 = Color3.fromRGB(240, 60, 60)
    elseif pct < 0.7 then
        e.BarFill.BackgroundColor3 = Color3.fromRGB(245, 200, 60)
    end
end

-- Player setup
Players.PlayerAdded:Connect(function(plr)
    playerCooldowns[plr] = {}
    local ls = Instance.new("Folder")
    ls.Name = "leaderstats"
    ls.Parent = plr

    local cash = Instance.new("IntValue")
    cash.Name = "Cash"
    cash.Value = Config.StartingCash
    cash.Parent = ls

    local waveStat = Instance.new("IntValue")
    waveStat.Name = "Wave"
    waveStat.Value = Wave.Value
    waveStat.Parent = ls
end)

Players.PlayerRemoving:Connect(function(plr)
    playerCooldowns[plr] = nil
end)

Events.PlaceTower.OnServerEvent:Connect(function(plr, towerType, position)
    if GameOver.Value then return end
    local cfg = Config.Towers[towerType]
    if not cfg then return end
    if typeof(position) ~= "Vector3" then return end

    local ls = plr:FindFirstChild("leaderstats")
    if not ls or not ls:FindFirstChild("Cash") then return end
    if ls.Cash.Value < cfg.Cost then return end

    if not isValidPlacement(position) then return end

    ls.Cash.Value -= cfg.Cost
    createTowerModel(towerType, position)
end)

Events.AdminAction.OnServerEvent:Connect(function(plr, action, value)
    if action == "SetAllyHP" then
        local allowed = { [1] = true, [2] = true, [5] = true }
        if typeof(value) ~= "number" or not allowed[value] then return end
        AllyHPMult.Value = value
        for _, a in ipairs(activeAllies) do
            local base = a.BaseHP or a.MaxHP
            a.BaseHP = base
            local newMax = math.floor(base * value)
            local ratio = a.MaxHP > 0 and (a.HP / a.MaxHP) or 1
            a.MaxHP = newMax
            a.HP = math.max(1, math.floor(newMax * ratio))
            if a.BarText then a.BarText.Text = a.HP .. '/' .. a.MaxHP end
        end
    elseif action == "SetAllyDmg" then
        local allowed = { [1] = true, [2] = true, [5] = true }
        if typeof(value) ~= "number" or not allowed[value] then return end
        AllyDmgMult.Value = value
        for _, a in ipairs(activeAllies) do
            local base = a.BaseDamage or a.Damage
            a.BaseDamage = base
            a.Damage = math.floor(base * value)
        end
    elseif action == "InstantSpawnAllies" then
        local now = os.clock()
        local speedMult = math.clamp(GameSpeed.Value, 1, 5)
        for _, t in ipairs(activeTowers) do
            if t.Config.IsSpawner then
                t.LastShot = now
                if t.Model then
                    t.Model:SetAttribute("NextSpawnAt", workspace:GetServerTimeNow() + (t.Config.SpawnInterval / speedMult))
                end
                spawnAllyUnit(t.Config)
            end
        end
    end
end)

Events.SetGameSpeed.OnServerEvent:Connect(function(plr, speed)
    if typeof(speed) ~= "number" then return end
    local allowed = { [1] = true, [2] = true, [3] = true, [5] = true }
    if not allowed[speed] then return end
    GameSpeed.Value = speed
end)

Events.SellTower.OnServerEvent:Connect(function(plr, towerModel)
    if typeof(towerModel) ~= "Instance" or not towerModel:IsA("Model") then return end
    for i = #activeTowers, 1, -1 do
        local t = activeTowers[i]
        if t.Model == towerModel then
            local refund = math.floor(t.Config.Cost * 0.7)
            local ls = plr:FindFirstChild("leaderstats")
            if ls and ls:FindFirstChild("Cash") then
                ls.Cash.Value += refund
            end
            if t.Model then t.Model:Destroy() end
            table.remove(activeTowers, i)
            return
        end
    end
end)

local function findTowerById(tId)
    for idx, t in ipairs(activeTowers) do
        if t.Id == tId then
            return t, idx
        end
    end
    return nil, nil
end

Events.UpgradeTower.OnServerEvent:Connect(function(plr, tId)
    if GameOver.Value then return end
    if typeof(tId) ~= "number" then return end
    local t = findTowerById(tId)
    if not t or not t.Model or not t.Model.Parent then return end
    local upgrades = t.Config.Upgrades
    if not upgrades then return end
    local nextLevel = t.Level + 1
    local up = upgrades[nextLevel]
    if not up then return end

    local ls = plr:FindFirstChild("leaderstats")
    if not ls or not ls:FindFirstChild("Cash") then return end
    if ls.Cash.Value < up.Cost then return end

    ls.Cash.Value -= up.Cost
    t.Level = nextLevel
    t.TotalCost += up.Cost
    t.Damage = up.Damage
    t.Range = up.Range
    t.FireRate = up.FireRate
    t.SplashRadius = up.SplashRadius or t.SplashRadius or 0

    t.Model:SetAttribute("Level", t.Level)
    t.Model:SetAttribute("TotalCost", t.TotalCost)
    t.Model:SetAttribute("Damage", t.Damage)
    t.Model:SetAttribute("Range", t.Range)
    t.Model:SetAttribute("FireRate", t.FireRate)
    t.Model:SetAttribute("SplashRadius", t.SplashRadius)

    local base = t.Model.PrimaryPart
    if base then
        local ring = t.Model:FindFirstChild("UpgradeRing")
        if not ring then
            ring = Instance.new("Part")
            ring.Name = "UpgradeRing"
            ring.Shape = Enum.PartType.Cylinder
            ring.Size = Vector3.new(0.22, 5.6, 5.6)
            ring.Anchored = true
            ring.CanCollide = false
            ring.Material = Enum.Material.Neon
            ring.Color = t.Config.BeamColor or t.Config.Color
            ring.Transparency = 0.35
            ring.CFrame = CFrame.new(base.Position.X, 1.08, base.Position.Z) * CFrame.Angles(0, 0, math.rad(90))
            ring.Parent = t.Model
        else
            ring.Transparency = math.max(0.1, 0.45 - t.Level * 0.07)
        end
    end
end)

Events.SellTower.OnServerEvent:Connect(function(plr, tId)
    if typeof(tId) ~= "number" then return end
    local t, idx = findTowerById(tId)
    if not t then return end
    local ratio = Config.SellRefundRatio or 0.7
    local refund = math.floor(t.TotalCost * ratio)
    local ls = plr:FindFirstChild("leaderstats")
    if ls and ls:FindFirstChild("Cash") then
        ls.Cash.Value += refund
    end
    if t.Model then t.Model:Destroy() end
    table.remove(activeTowers, idx)
end)

Events.SetTowerTarget.OnServerEvent:Connect(function(plr, tId, mode)
    if typeof(tId) ~= "number" or typeof(mode) ~= "string" then return end
    local t = findTowerById(tId)
    if not t or not t.Model then return end
    for _, m in ipairs(Config.TargetModes or {"First", "Last", "Strong", "Close"}) do
        if m == mode then
            t.TargetMode = mode
            t.Model:SetAttribute("TargetMode", mode)
            return
        end
    end
end)

Events.SpawnZombie.OnServerEvent:Connect(function(plr, zombieKey)
    if GameOver.Value then return end
    local zc = ZConfig.Zombies[zombieKey]
    if not zc then return end

    playerCooldowns[plr] = playerCooldowns[plr] or {}
    local now = os.clock()
    local readyAt = playerCooldowns[plr][zombieKey] or 0
    if now < readyAt then return end

    playerCooldowns[plr][zombieKey] = now + zc.Cooldown
    spawnZombie(zombieKey, 0)
end)

local function runWave()
    if InWave.Value or GameOver.Value then return end
    InWave.Value = true
    Wave.Value += 1
    WaveTimer.Value = WAVE_DURATION
    local w = Wave.Value
    updateWaveStat(w)
    Status.Value = "Vague " .. w .. " en cours..."

    local count = 5 + w * 2
    for i = 1, count do
        if GameOver.Value then break end
        local zKey = "Classic"
        if w >= 4 and i % 8 == 0 then
            zKey = "IceBehemoth"
        elseif w >= 3 and i % 5 == 0 then
            zKey = "Tank"
        elseif w >= 2 and i % 4 == 0 then
            zKey = "Zilla"
        elseif w >= 2 and i % 3 == 0 then
            zKey = "Fast"
        end
        spawnZombie(zKey, w * 2)
        task.wait(math.max(0.45, 1.15 - w * 0.06) / math.clamp(GameSpeed.Value, 1, 5))
    end

    while #activeEnemies > 0 and not GameOver.Value do
        task.wait(0.25)
    end

    InWave.Value = false
    if not GameOver.Value then
        local bonus = 40 + w * 10
        awardAllPlayers(bonus)
        Status.Value = "Vague " .. w .. " terminee ! (+" .. bonus .. "$)"
    end
end

Events.StartWave.OnServerEvent:Connect(function()
    if not InWave.Value and not GameOver.Value then
        task.spawn(runWave)
    end
end)

Events.RestartGame.OnServerEvent:Connect(function()
    for _, e in ipairs(activeEnemies) do
        if e.Model then e.Model:Destroy() end
    end
    activeEnemies = {}
    for _, d in ipairs(dyingEnemies) do
        if d.Model then d.Model:Destroy() end
    end
    dyingEnemies = {}
    for _, a in ipairs(activeAllies) do
        if a.Model then a.Model:Destroy() end
    end
    activeAllies = {}
    for _, t in ipairs(activeTowers) do
        if t.Model then t.Model:Destroy() end
    end
    activeTowers = {}

    Lives.Value = Config.StartingLives
    MaxLives.Value = Config.StartingLives
    Wave.Value = 0
    WaveTimer.Value = 0
    InWave.Value = false
    GameOver.Value = false
    Status.Value = "Pret - Place des tours ou invoque des zombies !"

    for _, plr in ipairs(Players:GetPlayers()) do
        playerCooldowns[plr] = {}
        local ls = plr:FindFirstChild("leaderstats")
        if ls then
            if ls:FindFirstChild("Cash") then ls.Cash.Value = Config.StartingCash end
            if ls:FindFirstChild("Wave") then ls.Wave.Value = 0 end
        end
    end
end)

local function applyDamageToEnemy(e, dmg)
    if e.HP <= 0 or e.Dying then return end
    e.HP -= dmg
    if e.Model and e.Model.Parent then
        e.Model:SetAttribute("HP", math.max(0, math.ceil(e.HP)))
    end
    updateHealthBar(e)
    if e.HP <= 0 then
        awardAllPlayers(e.Reward)
        playDeathAnimation(e)
    end
end

RunService.Heartbeat:Connect(function(rawDt)
    local speedMult = math.clamp(GameSpeed.Value, 1, 5)
    local dt = rawDt * speedMult
    -- Update dying zombie animations
    for i = #dyingEnemies, 1, -1 do
        local d = dyingEnemies[i]
        d.Elapsed += dt
        local alpha = math.clamp(d.Elapsed / d.Duration, 0, 1)
        local eased = alpha * alpha
        if d.Model and d.Model.Parent then
            d.Model:PivotTo(d.StartCF:Lerp(d.EndCF, math.min(1, eased * 1.4)))
            for _, pInfo in ipairs(d.Parts) do
                if pInfo.Part then
                    pInfo.Part.Transparency = pInfo.StartTrans + (1 - pInfo.StartTrans) * alpha
                end
            end
        end
        if alpha >= 1 then
            if d.Model then d.Model:Destroy() end
            table.remove(dyingEnemies, i)
        end
    end

    if GameOver.Value then return end

    -- Move & animate walking zombies
    for i = #activeEnemies, 1, -1 do
        local e = activeEnemies[i]
        if e.Dying or e.HP <= 0 or not e.Model or not e.Model.Parent or not e.Root then
            table.remove(activeEnemies, i)
        else
            local targetWP = waypoints[e.WaypointIndex]
            if targetWP then
                local currentPos = e.Pos or Vector3.new(e.Root.Position.X, e.OffsetY, e.Root.Position.Z)
                local targetPos = Vector3.new(targetWP.X, e.OffsetY, targetWP.Z)
                local dir = Vector3.new(targetPos.X - currentPos.X, 0, targetPos.Z - currentPos.Z)
                local dist = dir.Magnitude
                local step = e.Speed * dt

                local newPos
                if dist <= step then
                    newPos = targetPos
                    e.WaypointIndex += 1
                    e.Progress += dist
                else
                    newPos = Vector3.new(currentPos.X, e.OffsetY, currentPos.Z) + dir.Unit * step
                    e.Progress += step
                end
                e.Pos = newPos

                e.AnimPhase += dt * (e.Speed * 0.9)
                local bob = math.abs(math.sin(e.AnimPhase)) * 0.22
                local sway = math.sin(e.AnimPhase) * math.rad(4)
                local legSwing = math.sin(e.AnimPhase) * math.rad(32)
                local armSwing = math.sin(e.AnimPhase) * math.rad(14)

                local animPos = Vector3.new(newPos.X, e.OffsetY + bob, newPos.Z)
                local lookTarget = Vector3.new(targetPos.X, animPos.Y, targetPos.Z)
                local rootCF
                if (lookTarget - animPos).Magnitude > 0.05 then
                    rootCF = CFrame.lookAt(animPos, lookTarget) * CFrame.Angles(0, 0, sway)
                else
                    rootCF = CFrame.new(animPos)
                end

                e.Root.CFrame = rootCF
                for _, info in ipairs(e.PartsInfo) do
                    local n = info.Name
                    if n == "LeftLeg" or n == "LeftLegBoot" then
                        info.Part.CFrame = rootCF * info.RelCF * CFrame.Angles(legSwing, 0, 0)
                    elseif n == "RightLeg" or n == "RightLegBoot" then
                        info.Part.CFrame = rootCF * info.RelCF * CFrame.Angles(-legSwing, 0, 0)
                    elseif n == "LeftArm" or n == "LeftArmDetail" then
                        info.Part.CFrame = rootCF * info.RelCF * CFrame.Angles(-armSwing, 0, 0)
                    elseif n == "RightArm" or n == "RightArmDetail" then
                        info.Part.CFrame = rootCF * info.RelCF * CFrame.Angles(armSwing, 0, 0)
                    else
                        info.Part.CFrame = rootCF * info.RelCF
                    end
                end
            else
                Lives.Value = math.max(0, Lives.Value - e.Damage)
                e.Model:Destroy()
                table.remove(activeEnemies, i)
                if Lives.Value <= 0 then
                    GameOver.Value = true
                    Status.Value = "GAME OVER ! Tu as atteint la vague " .. Wave.Value
                end
            end
        end
    end

    -- Allied Squads: ONE unified troop of 20 soldiers!
    local nowAllies = os.clock()
    for i = #activeAllies, 1, -1 do
        local a = activeAllies[i]
        if a.HP <= 0 or not a.Model or not a.Model.Parent then
            if a.Model then a.Model:Destroy() end
            table.remove(activeAllies, i)
        else
            -- Check contact collision with any alive Kaiju
            local collidedEnemy = nil
            for _, e in ipairs(activeEnemies) do
                if not e.Dying and e.HP > 0 and e.Pos then
                    local d = (Vector3.new(e.Pos.X, 0, e.Pos.Z) - Vector3.new(a.Pos.X, 0, a.Pos.Z)).Magnitude
                    if d <= a.ContactRadius then
                        collidedEnemy = e
                        break
                    end
                end
            end

            if collidedEnemy then
                -- Deal ENTIRE squad remaining HP as damage on contact!
                createExplosionEffect(a.Pos, 6.5, Color3.fromRGB(255, 200, 80))
                applyDamageToEnemy(collidedEnemy, a.HP)
                a.Model:Destroy()
                table.remove(activeAllies, i)
            else
                -- Check for closest Kaiju in range
                local closest, closestDist = nil, a.Range + 1
                for _, e in ipairs(activeEnemies) do
                    if not e.Dying and e.HP > 0 and e.Pos then
                        local d = (Vector3.new(e.Pos.X, 0, e.Pos.Z) - Vector3.new(a.Pos.X, 0, a.Pos.Z)).Magnitude
                        if d <= a.Range and d < closestDist then
                            closest = e
                            closestDist = d
                        end
                    end
                end

                local targetWP = waypoints[a.WaypointIndex]
                local squadCF
                if closest then
                    -- WHOLE squad stops together, aims, and fires a volley of bullets!
                    local aimPos = Vector3.new(closest.Pos.X, a.Pos.Y, closest.Pos.Z)
                    squadCF = (aimPos - a.Pos).Magnitude > 0.05 and CFrame.lookAt(a.Pos, aimPos) or CFrame.new(a.Pos)

                    if (nowAllies - a.LastShot) >= (a.FireRate / speedMult) then
                        a.LastShot = nowAllies
                        -- Fire visible bullets from a subset of soldiers for clean look + full damage
                        if a.IsHero then
                            createBeam(a.Root.Position + Vector3.new(0, 1.5, 0), closest.Pos, a.BeamColor, 0.45)
                        else
                            for idx = 1, #a.Soldiers, 2 do
                                createBullet(a.Soldiers[idx].Gun.Position, closest.Pos)
                            end
                        end
                        applyDamageToEnemy(closest, a.Damage)
                    end
                elseif targetWP then
                    -- Move the whole squad together along the path
                    local targetPos = Vector3.new(targetWP.X, 2.0, targetWP.Z)
                    local dir = Vector3.new(targetPos.X - a.Pos.X, 0, targetPos.Z - a.Pos.Z)
                    local dist = dir.Magnitude
                    local step = a.Speed * dt
                    local newPos
                    if dist <= step then
                        newPos = targetPos
                        a.WaypointIndex -= 1
                    else
                        newPos = Vector3.new(a.Pos.X, 2.0, a.Pos.Z) + dir.Unit * step
                    end
                    a.Pos = newPos
                    local lookTarget = Vector3.new(targetPos.X, newPos.Y, targetPos.Z)
                    squadCF = (lookTarget - newPos).Magnitude > 0.05 and CFrame.lookAt(newPos, lookTarget) or CFrame.new(newPos)
                else
                    a.Model:Destroy()
                    table.remove(activeAllies, i)
                end

                if squadCF and a.Model and a.Model.Parent then
                    if a.IsHero then
                        local posY = a.OffsetY or 5.5
                        local moving = (closest == nil)
                        if moving then
                            a.AnimPhase += dt * (a.Speed * 0.9)
                        end
                        local bob = moving and (math.abs(math.sin(a.AnimPhase)) * 0.28) or 0
                        local legSwing = moving and (math.sin(a.AnimPhase) * math.rad(28)) or 0
                        local armSwing = moving and (math.sin(a.AnimPhase) * math.rad(16)) or 0
                        local heroCF = CFrame.new(a.Pos.X, posY + bob, a.Pos.Z) * (squadCF - squadCF.Position)
                        a.Root.CFrame = heroCF
                        for _, info in ipairs(a.PartsInfo) do
                            local n = info.Name
                            if n == "LeftLeg" or n == "LeftLegBoot" then
                                info.Part.CFrame = heroCF * info.RelCF * CFrame.Angles(legSwing, 0, 0)
                            elseif n == "RightLeg" or n == "RightLegBoot" then
                                info.Part.CFrame = heroCF * info.RelCF * CFrame.Angles(-legSwing, 0, 0)
                            elseif n == "LeftArm" or n == "LeftArmDetail" then
                                info.Part.CFrame = heroCF * info.RelCF * CFrame.Angles(-armSwing, 0, 0)
                            elseif n == "RightArm" or n == "RightArmDetail" then
                                info.Part.CFrame = heroCF * info.RelCF * CFrame.Angles(armSwing, 0, 0)
                            else
                                info.Part.CFrame = heroCF * info.RelCF
                            end
                        end
                    else
                        a.Root.CFrame = squadCF
                        for _, s in ipairs(a.Soldiers) do
                            local sCF = squadCF * s.RelCF
                            s.Body.CFrame = sCF
                            s.Helmet.CFrame = sCF * CFrame.new(0, 0.72, 0)
                            s.Gun.CFrame = sCF * CFrame.new(0.45, 0.1, -0.55)
                        end
                    end
                end
            end
        end
    end

    -- Tower targeting & shooting (single target, AOE Mortar, or Barracks Spawner)
    local now = os.clock()
    for _, t in ipairs(activeTowers) do
        if t.Config.IsSpawner then
            if (now - t.LastShot) >= (t.Config.SpawnInterval / speedMult) then
                t.LastShot = now
                if t.Model then
                    t.Model:SetAttribute("NextSpawnAt", workspace:GetServerTimeNow() + (t.Config.SpawnInterval / speedMult))
                end
                spawnAllyUnit(t.Config)
            end
            continue
        end
        local bestTarget = nil
        local bestScore = nil
        local tRange = t.Range or t.Config.Range
        local tDmg = t.Damage or t.Config.Damage
        local tRate = t.FireRate or t.Config.FireRate
        local tSplash = t.SplashRadius or t.Config.SplashRadius or 0
        local tMode = t.TargetMode or "First"

        for _, e in ipairs(activeEnemies) do
            if not e.Dying and e.HP > 0 and e.Root then
                local d = (Vector3.new(e.Root.Position.X, 0, e.Root.Position.Z) - Vector3.new(t.Position.X, 0, t.Position.Z)).Magnitude
                if d <= tRange then
                    local score
                    if tMode == "Last" then
                        score = -e.Progress
                    elseif tMode == "Strong" then
                        score = e.HP
                    elseif tMode == "Close" then
                        score = -d
                    else
                        score = e.Progress
                    end
                    if bestScore == nil or score > bestScore then
                        bestScore = score
                        bestTarget = e
                    end
                end
            end
        end

        if bestTarget and bestTarget.Root then
            local targetPos = bestTarget.Root.Position
            local lookCF = CFrame.lookAt(t.Position, Vector3.new(targetPos.X, t.Position.Y, targetPos.Z))
            t.Head.CFrame = lookCF
            if t.HeadExtras then
                for _, ex in ipairs(t.HeadExtras) do
                    ex.Part.CFrame = lookCF * ex.RelCF
                end
            end

            if (now - t.LastShot) >= (tRate / speedMult) then
                t.LastShot = now
                if tSplash > 0 then
                    createBeam(t.Barrel.Position, targetPos, t.Config.BeamColor, 0.55)
                    createExplosionEffect(targetPos, tSplash, t.Config.BeamColor)
                    for _, e in ipairs(activeEnemies) do
                        if not e.Dying and e.HP > 0 and e.Root then
                            local splashDist = (Vector3.new(e.Root.Position.X, 0, e.Root.Position.Z) - Vector3.new(targetPos.X, 0, targetPos.Z)).Magnitude
                            if splashDist <= tSplash then
                                local dealt = math.min(tDmg, math.max(0, e.HP))
                                t.TotalDamage = (t.TotalDamage or 0) + dealt
                                applyDamageToEnemy(e, tDmg)
                            end
                        end
                    end
                else
                    createBeam(t.Barrel.Position, targetPos, t.Config.BeamColor, 0.25)
                    local dealt = math.min(tDmg, math.max(0, bestTarget.HP))
                    t.TotalDamage = (t.TotalDamage or 0) + dealt
                    applyDamageToEnemy(bestTarget, tDmg)
                end
                if t.Model and t.Model.Parent then
                    t.Model:SetAttribute("TotalDamage", math.floor(t.TotalDamage or 0))
                end
            end
        end
    end
end)

-- Server-synced wave countdown timer: auto-starts next wave at 00:00
task.spawn(function()
    while true do
        task.wait(1)
        if not GameOver.Value and InWave.Value then
            if WaveTimer.Value > 0 then
                WaveTimer.Value -= 1
            elseif Wave.Value < MaxWaves.Value then
                InWave.Value = false
                task.spawn(runWave)
            end
        end
    end
end)
