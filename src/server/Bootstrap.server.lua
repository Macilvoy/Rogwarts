--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local DataStoreService = game:GetService("DataStoreService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local steeringRemote = remotes:FindFirstChild("SteeringInput") or Instance.new("RemoteEvent")
steeringRemote.Name = "SteeringInput"
steeringRemote.Parent = ReplicatedStorage:WaitForChild("Remotes")

local shopRemote = remotes:FindFirstChild("PurchaseUpgrade") or Instance.new("RemoteEvent")
shopRemote.Name = "PurchaseUpgrade"
shopRemote.Parent = remotes

local profileStore = DataStoreService:GetDataStore("RogwartsPlayerData_v1")

local world = workspace:FindFirstChild("RogwartsWorld") or Instance.new("Folder")
world.Name = "RogwartsWorld"
world.Parent = workspace

for _, child in ipairs(world:GetChildren()) do
	if child.Name == "RunwaySection" then
		child:Destroy()
	end
end

local squadsFolder = world:FindFirstChild("WizardSquads") or Instance.new("Folder")
squadsFolder.Name = "WizardSquads"
squadsFolder.Parent = world
squadsFolder:ClearAllChildren()

local movementBounds = world:FindFirstChild("MovementBounds") or Instance.new("Folder")
movementBounds.Name = "MovementBounds"
movementBounds.Parent = world
movementBounds:ClearAllChildren()

local gateFolder = world:FindFirstChild("RecruitmentGates") or Instance.new("Folder")
gateFolder.Name = "RecruitmentGates"
gateFolder.Parent = world
gateFolder:ClearAllChildren()

local enemiesFolder = world:FindFirstChild("Enemies") or Instance.new("Folder")
enemiesFolder.Name = "Enemies"
enemiesFolder.Parent = world
enemiesFolder:ClearAllChildren()

local pickupsFolder = world:FindFirstChild("Pickups") or Instance.new("Folder")
pickupsFolder.Name = "Pickups"
pickupsFolder.Parent = world
pickupsFolder:ClearAllChildren()
local oldPortal = world:FindFirstChild("LevelPortal")
if oldPortal then oldPortal:Destroy() end

type RunwaySection = {
	centerZ: number,
	parts: { BasePart },
}

local sections: { RunwaySection } = {}
local steeringByPlayer: { [Player]: number } = {}
local squadsByPlayer: { [Player]: { Model } } = {}
local followerCountByPlayer: { [Player]: number } = {}
local laneZByPlayer: { [Player]: number } = {}
local gateModels: { Model } = {}
type EnemyData = { model: Model, health: number, healthLabel: TextLabel }
type ObstacleData = { model: Model, health: number, healthLabel: TextLabel }
type CoinData = { part: Part }
local enemies: { EnemyData } = {}
local obstacles: { ObstacleData } = {}
local coinPickups: { CoinData } = {}
local enemySpawnTimer = GameConfig.Combat.FirstWaveDelay
local obstacleSpawnTimer = GameConfig.Combat.FirstObstacleDelay
local coinSpawnTimer = GameConfig.Combat.FirstCoinPickupDelay
local spellCooldown = 0
local currentLevel = 1
local levelDistance = 0
local levelKills = 0
local progressUpdateTimer = 0
local coinsByPlayer: { [Player]: number } = {}
local damageUpgradeByPlayer: { [Player]: number } = {}
local armyUpgradeByPlayer: { [Player]: number } = {}
local profileReadyByPlayer: { [Player]: boolean } = {}
local profileSaveAllowedByPlayer: { [Player]: boolean } = {}
local levelPortal: Model? = nil
local portalZ = -220

local sectionLength = GameConfig.World.SectionLength
local halfWidth = GameConfig.World.FloorWidth / 2
local gateZ = -85

local function createPart(parent: Instance, name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Anchored = true
	part.CanCollide = true
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = parent
	return part
end

local function createSection(centerZ: number)
	local model = Instance.new("Model")
	model.Name = "RunwaySection"
	model.Parent = world
	local parts = {
		createPart(model, "Floor", Vector3.new(GameConfig.World.FloorWidth, GameConfig.World.FloorThickness, sectionLength), Vector3.new(0, -1, centerZ), Color3.fromRGB(57, 52, 69), Enum.Material.Slate),
		createPart(model, "LeftRail", Vector3.new(2, 8, sectionLength), Vector3.new(-halfWidth, 3, centerZ), Color3.fromRGB(35, 30, 46), Enum.Material.Basalt),
		createPart(model, "RightRail", Vector3.new(2, 8, sectionLength), Vector3.new(halfWidth, 3, centerZ), Color3.fromRGB(35, 30, 46), Enum.Material.Basalt),
	}
	table.insert(sections, { centerZ = centerZ, parts = parts })
end

local function createMovementBarriers(centerZ: number)
	movementBounds:ClearAllChildren()
	for _, offset in ipairs({ -2.5, 2.5 }) do
		local barrier = Instance.new("Part")
		barrier.Name = "ForwardBackwardBarrier"
		barrier.Size = Vector3.new(200, 16, 2)
		barrier.Position = Vector3.new(0, 6, centerZ + offset)
		barrier.Anchored = true
		barrier.Transparency = 1
		barrier.CanCollide = true
		barrier.CanTouch = false
		barrier.CanQuery = false
		barrier.Parent = movementBounds
	end
end

local function makeFollowerPart(parent: Instance, name: string, size: Vector3, localPosition: Vector3, color: Color3, shape: Enum.PartType?): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	if shape then part.Shape = shape end
	part.CFrame = CFrame.new(localPosition)
	part.Parent = parent
	return part
end

local function createWizardSquad(player: Player, count: number): { Model }
	local playerFolder = Instance.new("Folder")
	playerFolder.Name = tostring(player.UserId)
	playerFolder.Parent = squadsFolder

	local followers: { Model } = {}
	local robeColors = {
		Color3.fromRGB(76, 56, 122),
		Color3.fromRGB(45, 82, 128),
		Color3.fromRGB(105, 53, 104),
		Color3.fromRGB(55, 92, 78),
		Color3.fromRGB(105, 76, 43),
		Color3.fromRGB(65, 65, 95),
	}
	for index = 1, count do
		local model = Instance.new("Model")
		model.Name = "Wizard"
		model.Parent = playerFolder
		local color = robeColors[((index - 1) % #robeColors) + 1]
		local robe = makeFollowerPart(model, "Robe", Vector3.new(1.5, 2.2, 1.1), Vector3.zero, color)
		makeFollowerPart(model, "Face", Vector3.new(0.9, 0.9, 0.9), Vector3.new(0, 1.45, 0), Color3.fromRGB(226, 190, 151), Enum.PartType.Ball)
		makeFollowerPart(model, "HatBrim", Vector3.new(1.25, 0.18, 1.25), Vector3.new(0, 1.95, 0), Color3.fromRGB(35, 28, 52), Enum.PartType.Cylinder)
		makeFollowerPart(model, "HatTip", Vector3.new(0.8, 0.85, 0.8), Vector3.new(0, 2.38, 0), Color3.fromRGB(45, 35, 68), Enum.PartType.Ball)
		model.PrimaryPart = robe
		table.insert(followers, model)
	end
	return followers
end

local function buildGate(x: number, z: number, label: string, color: Color3): Model
	local model = Instance.new("Model")
	model.Name = "RecruitmentGate"
	model.Parent = gateFolder

	local function makePart(name: string, size: Vector3, position: Vector3): Part
		local part = Instance.new("Part")
		part.Name = name
		part.Size = size
		part.Position = position
		part.Anchored = true
		part.CanCollide = false
		part.CanTouch = false
		part.CanQuery = false
		part.Color = color
		part.Material = Enum.Material.Neon
		part.Parent = model
		return part
	end

	makePart("LeftPost", Vector3.new(1.5, 10, 1.5), Vector3.new(x - 21, 5, z))
	makePart("RightPost", Vector3.new(1.5, 10, 1.5), Vector3.new(x + 21, 5, z))
	local top = makePart("TopBar", Vector3.new(43.5, 1.5, 1.5), Vector3.new(x, 10, z))

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(220, 90)
	gui.Adornee = top
	gui.AlwaysOnTop = true
	gui.Parent = model
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundColor3 = color
	text.TextColor3 = Color3.new(1, 1, 1)
	text.Text = label
	text.TextScaled = true
	text.Font = Enum.Font.GothamBlack
	text.Parent = gui
	return model
end

local function spawnGatePair(z: number)
	table.insert(gateModels, buildGate(-20, z, "+5 WIZARDS", Color3.fromRGB(35, 175, 105)))
	table.insert(gateModels, buildGate(20, z, "x2 WIZARDS", Color3.fromRGB(55, 125, 225)))
end

local function createEnemy(x: number, z: number, maxHealth: number): EnemyData
	local model = Instance.new("Model")
	model.Name = "Goblin"
	model.Parent = enemiesFolder

	local function part(name: string, size: Vector3, offset: Vector3, color: Color3, shape: Enum.PartType?): Part
		local item = Instance.new("Part")
		item.Name = name
		item.Size = size
		item.Position = Vector3.new(x, 2.5, z) + offset
		item.Anchored = true
		item.CanCollide = false
		item.CanTouch = false
		item.CanQuery = false
		item.Material = Enum.Material.SmoothPlastic
		item.Color = color
		if shape then item.Shape = shape end
		item.Parent = model
		return item
	end

	local body = part("Body", Vector3.new(2.4, 2.8, 1.7), Vector3.new(0, 0, 0), Color3.fromRGB(91, 112, 55))
	part("Head", Vector3.new(1.8, 1.8, 1.8), Vector3.new(0, 2, 0), Color3.fromRGB(122, 143, 67), Enum.PartType.Ball)
	part("LeftEye", Vector3.new(0.28, 0.28, 0.12), Vector3.new(-0.42, 2.15, -0.86), Color3.fromRGB(255, 70, 40), Enum.PartType.Ball)
	part("RightEye", Vector3.new(0.28, 0.28, 0.12), Vector3.new(0.42, 2.15, -0.86), Color3.fromRGB(255, 70, 40), Enum.PartType.Ball)
	part("LeftHorn", Vector3.new(0.45, 0.9, 0.45), Vector3.new(-0.65, 3.15, 0), Color3.fromRGB(48, 42, 35))
	part("RightHorn", Vector3.new(0.45, 0.9, 0.45), Vector3.new(0.65, 3.15, 0), Color3.fromRGB(48, 42, 35))
	model.PrimaryPart = body

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "EnemyHealth"
	billboard.Size = UDim2.fromOffset(120, 28)
	billboard.StudsOffset = Vector3.new(0, 4.1, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = body
	billboard.Parent = model
	local label = Instance.new("TextLabel")
	label.Name = "HealthLabel"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(45, 20, 20)
	label.BackgroundTransparency = 0.15
	label.TextColor3 = Color3.new(1, 1, 1)
	label.Font = Enum.Font.GothamBold
	label.TextScaled = true
	label.Text = tostring(maxHealth) .. " HP"
	label.Parent = billboard

	return { model = model, health = maxHealth, healthLabel = label }
end

local function spawnEnemyWave()
	local waveSize = math.min(GameConfig.Combat.EnemiesPerWave + math.floor((currentLevel - 1) / 2), 6)
	local health = math.floor(GameConfig.Combat.EnemyHealth * (1 + (currentLevel - 1) * 0.35))
	for index = 1, waveSize do
		local lane = index - math.ceil(waveSize / 2)
		table.insert(enemies, createEnemy(lane * 11, -270, health))
	end
	workspace:SetAttribute("EnemiesRemaining", #enemies)
end

local function createObstacle(x: number, z: number, maxHealth: number): ObstacleData
	local model = Instance.new("Model")
	model.Name = "DestructibleBarricade"
	model.Parent = enemiesFolder

	local base = Instance.new("Part")
	base.Name = "Crate"
	base.Size = Vector3.new(8, 7, 5)
	base.Position = Vector3.new(x, 3.5, z)
	base.Anchored = true
	base.CanCollide = false
	base.CanTouch = false
	base.CanQuery = false
	base.Material = Enum.Material.WoodPlanks
	base.Color = Color3.fromRGB(125, 78, 43)
	base.Parent = model

	local band = Instance.new("Part")
	band.Name = "IronBand"
	band.Size = Vector3.new(8.2, 0.7, 5.2)
	band.Position = base.Position + Vector3.new(0, 0, -0.2)
	band.Anchored = true
	band.CanCollide = false
	band.CanTouch = false
	band.CanQuery = false
	band.Material = Enum.Material.Metal
	band.Color = Color3.fromRGB(65, 70, 82)
	band.Parent = model
	model.PrimaryPart = base

	local billboard = Instance.new("BillboardGui")
	billboard.Name = "ObstacleHealth"
	billboard.Size = UDim2.fromOffset(130, 30)
	billboard.StudsOffset = Vector3.new(0, 5, 0)
	billboard.AlwaysOnTop = true
	billboard.Adornee = base
	billboard.Parent = model
	local label = Instance.new("TextLabel")
	label.Name = "HealthLabel"
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(55, 37, 22)
	label.BackgroundTransparency = 0.1
	label.TextColor3 = Color3.fromRGB(255, 235, 195)
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = tostring(maxHealth) .. " HP"
	label.Parent = billboard

	return { model = model, health = maxHealth, healthLabel = label }
end

local function spawnObstacleWave()
	local health = math.floor(GameConfig.Combat.ObstacleHealth * (1 + (currentLevel - 1) * 0.3))
	table.insert(obstacles, createObstacle(-12, -430, health))
	table.insert(obstacles, createObstacle(12, -430, health))
	workspace:SetAttribute("ObstaclesRemaining", #obstacles)
end

local function spawnCoinRow()
	for _, x in ipairs({ -22, 0, 22 }) do
		local coin = Instance.new("Part")
		coin.Name = "RunCoin"
		coin.Shape = Enum.PartType.Cylinder
		coin.Size = Vector3.new(0.35, 1.8, 1.8)
		coin.CFrame = CFrame.new(x, 2.2, -250) * CFrame.Angles(0, math.rad(90), 0)
		coin.Anchored = true
		coin.CanCollide = false
		coin.CanTouch = false
		coin.CanQuery = false
		coin.Material = Enum.Material.Neon
		coin.Color = Color3.fromRGB(255, 195, 45)
		coin.Parent = pickupsFolder

		local glow = Instance.new("PointLight")
		glow.Color = coin.Color
		glow.Range = 8
		glow.Brightness = 0.8
		glow.Parent = coin
		table.insert(coinPickups, { part = coin })
	end
end

local function createLevelPortal(z: number): Model
	local model = Instance.new("Model")
	model.Name = "LevelPortal"
	model.Parent = world

	local function portalPart(name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material): Part
		local item = Instance.new("Part")
		item.Name = name
		item.Size = size
		item.Position = position
		item.Anchored = true
		item.CanCollide = false
		item.CanTouch = false
		item.CanQuery = false
		item.Color = color
		item.Material = material
		item.Parent = model
		return item
	end

	local glow = Color3.fromRGB(80, 225, 180)
	portalPart("LeftPillar", Vector3.new(3, 15, 3), Vector3.new(-17, 7.5, z), glow, Enum.Material.Neon)
	portalPart("RightPillar", Vector3.new(3, 15, 3), Vector3.new(17, 7.5, z), glow, Enum.Material.Neon)
	portalPart("Top", Vector3.new(37, 3, 3), Vector3.new(0, 15, z), glow, Enum.Material.Neon)
	local field = portalPart("PortalField", Vector3.new(30, 12, 0.5), Vector3.new(0, 7, z), Color3.fromRGB(35, 120, 115), Enum.Material.ForceField)
	field.Transparency = 0.35

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(240, 70)
	gui.StudsOffset = Vector3.new(0, 10, 0)
	gui.AlwaysOnTop = true
	gui.Adornee = field
	gui.Parent = model
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.fromRGB(225, 255, 245)
	label.TextStrokeTransparency = 0.2
	label.Font = Enum.Font.GothamBlack
	label.TextScaled = true
	label.Text = "LEVEL " .. tostring(currentLevel + 1)
	label.Parent = gui
	model.PrimaryPart = field
	return model
end

local function upgradeCost(baseCost: number, growth: number, level: number): number
	return math.floor(baseCost * (growth ^ level))
end

local function updateProgressAttributes(player: Player)
	local coins = coinsByPlayer[player] or 0
	local wizards = followerCountByPlayer[player] or (GameConfig.Army.StartingFollowers + (armyUpgradeByPlayer[player] or 0))
	local damageLevel = damageUpgradeByPlayer[player] or 0
	local armyLevel = armyUpgradeByPlayer[player] or 0
	player:SetAttribute("Level", currentLevel)
	player:SetAttribute("Coins", coins)
	player:SetAttribute("DamageUpgradeLevel", damageLevel)
	player:SetAttribute("ArmyUpgradeLevel", armyLevel)
	player:SetAttribute("DamageUpgradeCost", upgradeCost(GameConfig.Upgrades.DamageBaseCost, GameConfig.Upgrades.DamageCostGrowth, damageLevel))
	player:SetAttribute("ArmyUpgradeCost", upgradeCost(GameConfig.Upgrades.ArmyBaseCost, GameConfig.Upgrades.ArmyCostGrowth, armyLevel))
	player:SetAttribute("LevelProgress", math.clamp(levelDistance / GameConfig.Progression.LevelLength, 0, 1))
	player:SetAttribute("LevelDistance", math.floor(levelDistance))
	player:SetAttribute("LevelLength", GameConfig.Progression.LevelLength)

	-- Mirror core run values into Roblox's built-in player list as a second,
	-- always-visible readout in addition to the custom HUD.
	local stats = player:FindFirstChild("leaderstats")
	if not stats then
		stats = Instance.new("Folder")
		stats.Name = "leaderstats"
		stats.Parent = player
	end
	local function setStat(name: string, value: number)
		local stat = stats:FindFirstChild(name) :: IntValue?
		if not stat then
			stat = Instance.new("IntValue")
			stat.Name = name
			stat.Parent = stats
		end
		stat.Value = value
	end
	setStat("Level", currentLevel)
	setStat("Coins", coins)
	setStat("Wizards", wizards)
end

local function saveProfile(player: Player)
	if not profileReadyByPlayer[player] or not profileSaveAllowedByPlayer[player] then return end
	local data = {
		Coins = coinsByPlayer[player] or 0,
		DamageUpgradeLevel = damageUpgradeByPlayer[player] or 0,
		ArmyUpgradeLevel = armyUpgradeByPlayer[player] or 0,
	}
	local success, err = pcall(function()
		profileStore:SetAsync("player_" .. tostring(player.UserId), data)
	end)
	if not success then
		warn("[Rogwarts] Could not save player data for " .. player.Name .. ": " .. tostring(err))
	end
end

local function loadProfile(player: Player)
	local success, data = pcall(function()
		return profileStore:GetAsync("player_" .. tostring(player.UserId))
	end)
	if success and type(data) == "table" then
		profileSaveAllowedByPlayer[player] = true
		coinsByPlayer[player] = math.max(0, tonumber(data.Coins) or 0)
		damageUpgradeByPlayer[player] = math.clamp(math.floor(tonumber(data.DamageUpgradeLevel) or 0), 0, 50)
		armyUpgradeByPlayer[player] = math.clamp(math.floor(tonumber(data.ArmyUpgradeLevel) or 0), 0, 50)
	elseif success then
		-- A nil result is a genuinely new profile and is safe to save.
		profileSaveAllowedByPlayer[player] = true
		coinsByPlayer[player] = 0
		damageUpgradeByPlayer[player] = 0
		armyUpgradeByPlayer[player] = 0
	elseif not success then
		-- Do not overwrite a possibly existing profile after a transient read failure.
		profileSaveAllowedByPlayer[player] = false
		warn("[Rogwarts] Could not load player data for " .. player.Name .. ": " .. tostring(data))
		coinsByPlayer[player] = 0
		damageUpgradeByPlayer[player] = 0
		armyUpgradeByPlayer[player] = 0
	end
	profileReadyByPlayer[player] = true
	updateProgressAttributes(player)
end

local function finishLevel(player: Player)
	local killBonus = levelKills * 5
	currentLevel += 1
	levelDistance = 0
	levelKills = 0
	enemySpawnTimer = 5
	obstacleSpawnTimer = GameConfig.Combat.FirstObstacleDelay
	coinSpawnTimer = GameConfig.Combat.FirstCoinPickupDelay
	for _, enemy in ipairs(enemies) do enemy.model:Destroy() end
	table.clear(enemies)
	for _, obstacle in ipairs(obstacles) do obstacle.model:Destroy() end
	table.clear(obstacles)
	for _, pickup in ipairs(coinPickups) do pickup.part:Destroy() end
	table.clear(coinPickups)
	workspace:SetAttribute("EnemiesRemaining", 0)
	workspace:SetAttribute("ObstaclesRemaining", 0)
	if levelPortal then levelPortal:Destroy() end
	levelPortal = nil
	local reward = GameConfig.Progression.LevelCompletionCoins + killBonus
	coinsByPlayer[player] = (coinsByPlayer[player] or 0) + reward
	player:SetAttribute("LevelMessage", "LEVEL COMPLETE! +" .. tostring(reward) .. " COINS")
	updateProgressAttributes(player)
end

local function fireSpell(fromPosition: Vector3, targetPosition: Vector3)
	local bolt = Instance.new("Part")
	bolt.Name = "WizardSpell"
	bolt.Shape = Enum.PartType.Ball
	bolt.Size = Vector3.new(0.65, 0.65, 0.65)
	bolt.Material = Enum.Material.Neon
	bolt.Color = Color3.fromRGB(105, 190, 255)
	bolt.Anchored = true
	bolt.CanCollide = false
	bolt.CanTouch = false
	bolt.CanQuery = false
	bolt.Position = fromPosition
	bolt.Parent = world
	local tween = TweenService:Create(bolt, TweenInfo.new(0.2, Enum.EasingStyle.Linear), { Position = targetPosition })
	tween:Play()
	Debris:AddItem(bolt, 0.25)
end

local function refreshSquad(player: Player)
	local oldFolder = squadsFolder:FindFirstChild(tostring(player.UserId))
	if oldFolder then oldFolder:Destroy() end
	squadsByPlayer[player] = createWizardSquad(player, followerCountByPlayer[player] or 1)
end

local function setupCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local root = character:WaitForChild("HumanoidRootPart") :: BasePart
	humanoid.WalkSpeed = GameConfig.Movement.SideSpeed
	humanoid.AutoRotate = false
	humanoid.UseJumpPower = true
	humanoid.JumpPower = 0
	humanoid.JumpHeight = 0
	steeringByPlayer[player] = 0
	laneZByPlayer[player] = root.Position.Z
	createMovementBarriers(root.Position.Z)
	root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(0, 0, -1))

	local oldFolder = squadsFolder:FindFirstChild(tostring(player.UserId))
	if oldFolder then oldFolder:Destroy() end
	followerCountByPlayer[player] = GameConfig.Army.StartingFollowers + (armyUpgradeByPlayer[player] or 0)
	coinsByPlayer[player] = coinsByPlayer[player] or 0
	player:SetAttribute("FollowerCount", followerCountByPlayer[player])
	player:SetAttribute("LevelMessage", "")
	updateProgressAttributes(player)
	squadsByPlayer[player] = createWizardSquad(player, followerCountByPlayer[player])
end

local function onPlayerAdded(player: Player)
	loadProfile(player)
	player.CharacterAdded:Connect(function(character)
		task.spawn(setupCharacter, player, character)
	end)
	if player.Character then
		task.spawn(setupCharacter, player, player.Character)
	end
end

shopRemote.OnServerEvent:Connect(function(player: Player, upgradeName: any)
	if not profileReadyByPlayer[player] then return end
	if upgradeName ~= "Damage" and upgradeName ~= "Army" then return end

	local damageLevel = damageUpgradeByPlayer[player] or 0
	local armyLevel = armyUpgradeByPlayer[player] or 0
	local isDamage = upgradeName == "Damage"
	local currentLevelValue = if isDamage then damageLevel else armyLevel
	if currentLevelValue >= 50 then return end

	local baseCost = if isDamage then GameConfig.Upgrades.DamageBaseCost else GameConfig.Upgrades.ArmyBaseCost
	local growth = if isDamage then GameConfig.Upgrades.DamageCostGrowth else GameConfig.Upgrades.ArmyCostGrowth
	local cost = upgradeCost(baseCost, growth, currentLevelValue)
	local balance = coinsByPlayer[player] or 0
	if balance < cost then
		player:SetAttribute("ShopMessage", "NOT ENOUGH COINS")
		return
	end

	coinsByPlayer[player] = balance - cost
	if isDamage then
		damageUpgradeByPlayer[player] = damageLevel + 1
	else
		armyUpgradeByPlayer[player] = armyLevel + 1
		followerCountByPlayer[player] = (followerCountByPlayer[player] or GameConfig.Army.StartingFollowers) + 1
		player:SetAttribute("FollowerCount", followerCountByPlayer[player])
		refreshSquad(player)
	end
	player:SetAttribute("ShopMessage", if isDamage then "SPELL POWER UPGRADED!" else "STARTING ARMY +1!")
	updateProgressAttributes(player)
	task.spawn(saveProfile, player)
end)

steeringRemote.OnServerEvent:Connect(function(player: Player, axis: any)
	if typeof(axis) == "number" then
		steeringByPlayer[player] = math.clamp(axis, -1, 1)
	end
end)

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player)
	saveProfile(player)
	steeringByPlayer[player] = nil
	laneZByPlayer[player] = nil
	followerCountByPlayer[player] = nil
	coinsByPlayer[player] = nil
	damageUpgradeByPlayer[player] = nil
	armyUpgradeByPlayer[player] = nil
	profileReadyByPlayer[player] = nil
	profileSaveAllowedByPlayer[player] = nil
	squadsByPlayer[player] = nil
	local folder = squadsFolder:FindFirstChild(tostring(player.UserId))
	if folder then folder:Destroy() end
end)

task.spawn(function()
	while true do
		task.wait(60)
		for _, player in ipairs(Players:GetPlayers()) do
			task.spawn(saveProfile, player)
		end
	end
end)

game:BindToClose(function()
	for _, player in ipairs(Players:GetPlayers()) do
		saveProfile(player)
	end
	task.wait(2)
end)

createSection(0)
createSection(-sectionLength)
createSection(-sectionLength * 2)
spawnGatePair(gateZ)

RunService.Heartbeat:Connect(function(deltaTime)
	local travel = GameConfig.Movement.ForwardSpeed * deltaTime
	local activePlayer = Players:GetPlayers()[1]
	local activeCharacter = activePlayer and activePlayer.Character
	local activeRoot = activeCharacter and activeCharacter:FindFirstChild("HumanoidRootPart") :: BasePart?
	if activeRoot then
		levelDistance += travel
	end

	for _, section in ipairs(sections) do
		section.centerZ += travel
		for _, part in ipairs(section.parts) do
			part.CFrame += Vector3.new(0, 0, travel)
		end
	end

	for _, section in ipairs(sections) do
		if section.centerZ >= sectionLength then
			local farthestBack = math.huge
			for _, other in ipairs(sections) do
				if other ~= section then
					farthestBack = math.min(farthestBack, other.centerZ)
				end
			end
			local targetZ = farthestBack - sectionLength
			local shift = targetZ - section.centerZ
			section.centerZ = targetZ
			for _, part in ipairs(section.parts) do
				part.CFrame += Vector3.new(0, 0, shift)
			end
		end
	end

	for _, gate in ipairs(gateModels) do
		for _, item in ipairs(gate:GetDescendants()) do
			if item:IsA("BasePart") then
				item.Position += Vector3.new(0, 0, travel)
			end
		end
	end
	gateZ += travel

	local player = Players:GetPlayers()[1]
	local character = player and player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root and gateZ >= root.Position.Z then
		local x = root.Position.X
		local reward = if x < 0 then "add" else "multiply"
		if player then
			local current = followerCountByPlayer[player] or GameConfig.Army.StartingFollowers
			local newCount = math.clamp(if reward == "add" then current + 5 else current * 2, 1, 250)
			followerCountByPlayer[player] = newCount
			player:SetAttribute("FollowerCount", newCount)
			player:SetAttribute("GateResult", if reward == "add" then "+5 WIZARDS" else "WIZARDS x2")
			updateProgressAttributes(player)
			refreshSquad(player)
		end
		for _, gate in ipairs(gateModels) do gate:Destroy() end
		table.clear(gateModels)
		gateZ -= 145
		spawnGatePair(gateZ)
	end

	-- Enemies ride the moving runway toward the player.
	for _, enemy in ipairs(enemies) do
		if enemy.model.Parent and enemy.model.PrimaryPart then
			enemy.model:PivotTo(enemy.model:GetPivot() + Vector3.new(0, 0, travel))
		end
	end

	-- Barricades scroll with the runway just like enemy waves and gates.
	for _, obstacle in ipairs(obstacles) do
		if obstacle.model.Parent and obstacle.model.PrimaryPart then
			obstacle.model:PivotTo(obstacle.model:GetPivot() + Vector3.new(0, 0, travel))
		end
	end
	for _, pickup in ipairs(coinPickups) do
		if pickup.part.Parent then
			pickup.part.CFrame = pickup.part.CFrame * CFrame.Angles(0, deltaTime * 3, 0) + Vector3.new(0, 0, travel)
		end
	end

	if activeRoot and not levelPortal then
		enemySpawnTimer -= deltaTime
		obstacleSpawnTimer -= deltaTime
		coinSpawnTimer -= deltaTime
	end
	if activeRoot and enemySpawnTimer <= 0 and not levelPortal then
		spawnEnemyWave()
		enemySpawnTimer = GameConfig.Combat.WaveInterval
	end
	if activeRoot and obstacleSpawnTimer <= 0 and not levelPortal then
		spawnObstacleWave()
		obstacleSpawnTimer = GameConfig.Combat.ObstacleInterval
	end
	if activeRoot and coinSpawnTimer <= 0 and not levelPortal then
		spawnCoinRow()
		coinSpawnTimer = GameConfig.Combat.CoinPickupInterval
	end

	-- Collect gold coins by steering into their lane as they scroll toward the player.
	for index = #coinPickups, 1, -1 do
		local pickup = coinPickups[index]
		if activePlayer and activeRoot and pickup.part.Parent then
			local offset = pickup.part.Position - activeRoot.Position
			if math.abs(offset.Z) <= 5 and math.abs(offset.X) <= 5 then
				pickup.part:Destroy()
				table.remove(coinPickups, index)
				local reward = GameConfig.Combat.CoinPickupReward
				coinsByPlayer[activePlayer] = (coinsByPlayer[activePlayer] or 0) + reward
				activePlayer:SetAttribute("CombatMessage", "COIN COLLECTED! +" .. tostring(reward))
				updateProgressAttributes(activePlayer)
			elseif pickup.part.Position.Z > activeRoot.Position.Z + 8 then
				pickup.part:Destroy()
				table.remove(coinPickups, index)
			end
		end
	end

	-- The army automatically fires at the nearest enemy or destructible barricade.
	-- This makes obstacle clearing part of the forward run instead of scenery only.
	spellCooldown = math.max(0, spellCooldown - deltaTime)
	if activePlayer and activeRoot then
		local targetKind: string? = nil
		local targetIndex: number? = nil
		local nearestDistance = math.huge

		for index, enemy in ipairs(enemies) do
			if enemy.model.Parent and enemy.model.PrimaryPart then
				local distance = activeRoot.Position.Z - enemy.model.PrimaryPart.Position.Z
				if distance >= 0 and distance <= GameConfig.Combat.AttackRange and distance < nearestDistance then
					nearestDistance = distance
					targetIndex = index
					targetKind = "Enemy"
				end
			end
		end
		-- Keep enemy waves as the first combat priority so barricades never
		-- distract the army while enemies are about to reach the player.
		if targetIndex == nil then
			for index, obstacle in ipairs(obstacles) do
				if obstacle.model.Parent and obstacle.model.PrimaryPart then
					local distance = activeRoot.Position.Z - obstacle.model.PrimaryPart.Position.Z
					if distance >= 0 and distance <= GameConfig.Combat.AttackRange and distance < nearestDistance then
						nearestDistance = distance
						targetIndex = index
						targetKind = "Obstacle"
					end
				end
			end
		end

		if targetIndex and targetKind then
			local count = followerCountByPlayer[activePlayer] or GameConfig.Army.StartingFollowers
			local damageLevel = damageUpgradeByPlayer[activePlayer] or 0
			local damageMultiplier = 1 + damageLevel * GameConfig.Upgrades.DamagePerLevelBonus
			local damage = count * GameConfig.Combat.DamagePerWizard * damageMultiplier * deltaTime
			local targetPosition: Vector3

			if targetKind == "Enemy" then
				local target = enemies[targetIndex]
				target.health -= damage
				target.healthLabel.Text = tostring(math.max(0, math.ceil(target.health))) .. " HP"
				targetPosition = (target.model.PrimaryPart :: BasePart).Position
				if target.health <= 0 then
					target.model:Destroy()
					table.remove(enemies, targetIndex)
					levelKills += 1
					coinsByPlayer[activePlayer] = (coinsByPlayer[activePlayer] or 0) + GameConfig.Progression.EnemyDefeatCoins
					activePlayer:SetAttribute("CombatMessage", "GOBLIN DEFEATED! +" .. tostring(GameConfig.Progression.EnemyDefeatCoins) .. " COINS")
					updateProgressAttributes(activePlayer)
					workspace:SetAttribute("EnemiesRemaining", #enemies)
				end
			else
				local target = obstacles[targetIndex]
				target.health -= damage
				target.healthLabel.Text = tostring(math.max(0, math.ceil(target.health))) .. " HP"
				targetPosition = (target.model.PrimaryPart :: BasePart).Position
				if target.health <= 0 then
					target.model:Destroy()
					table.remove(obstacles, targetIndex)
					local reward = GameConfig.Combat.ObstacleReward
					coinsByPlayer[activePlayer] = (coinsByPlayer[activePlayer] or 0) + reward
					activePlayer:SetAttribute("CombatMessage", "BARRICADE DESTROYED! +" .. tostring(reward) .. " COINS")
					updateProgressAttributes(activePlayer)
					workspace:SetAttribute("ObstaclesRemaining", #obstacles)
				end
			end

			if spellCooldown <= 0 then
				local squad = squadsByPlayer[activePlayer] or {}
				local visibleCasters = math.min(#squad, 6)
				if visibleCasters == 0 then
					fireSpell(activeRoot.Position + Vector3.new(0, 2, 0), targetPosition)
				else
					-- Show several members of the formation attacking together.
					-- Damage still scales with the full army, without spawning hundreds of bolts.
					for casterIndex = 1, visibleCasters do
						local caster = squad[casterIndex]
						if caster.PrimaryPart then
							local muzzle = caster.PrimaryPart.Position + Vector3.new(0, 1.5, 0)
							fireSpell(muzzle, targetPosition)
						end
					end
				end
				spellCooldown = 0.28
			end
		end
	end

	-- Spawn the level exit near the end, then wait for the current enemies to be cleared.
	if levelDistance >= GameConfig.Progression.LevelLength - 220 and not levelPortal then
		portalZ = -220
		levelPortal = createLevelPortal(portalZ)
	end
	if levelPortal and levelPortal.PrimaryPart and activeRoot then
		if levelPortal.PrimaryPart.Position.Z < activeRoot.Position.Z - 38 then
			levelPortal:PivotTo(levelPortal:GetPivot() + Vector3.new(0, 0, travel))
			portalZ += travel
		elseif #enemies == 0 and activePlayer then
			finishLevel(activePlayer)
		end
	end

	progressUpdateTimer -= deltaTime
	if activePlayer and progressUpdateTimer <= 0 then
		updateProgressAttributes(activePlayer)
		progressUpdateTimer = 0.25
	end

	-- Cleared barricades are removed when they pass the player; uncleared ones
	-- don't trap the character or interfere with the left/right-only movement.
	for index = #obstacles, 1, -1 do
		local obstacle = obstacles[index]
		if activeRoot and obstacle.model.PrimaryPart and obstacle.model.PrimaryPart.Position.Z > activeRoot.Position.Z + 8 then
			obstacle.model:Destroy()
			table.remove(obstacles, index)
			workspace:SetAttribute("ObstaclesRemaining", #obstacles)
		end
	end

	-- Any enemy that gets past the player costs two wizards.
	for index = #enemies, 1, -1 do
		local enemy = enemies[index]
		if activeRoot and enemy.model.PrimaryPart and enemy.model.PrimaryPart.Position.Z > activeRoot.Position.Z + 4 then
			if activePlayer then
				local remaining = math.max(1, (followerCountByPlayer[activePlayer] or 1) - 2)
				followerCountByPlayer[activePlayer] = remaining
				activePlayer:SetAttribute("FollowerCount", remaining)
				activePlayer:SetAttribute("CombatMessage", "GOBLIN GOT THROUGH! -2 WIZARDS")
				refreshSquad(activePlayer)
			end
			enemy.model:Destroy()
			table.remove(enemies, index)
			workspace:SetAttribute("EnemiesRemaining", #enemies)
		end
	end

	for currentPlayer, _axis in pairs(steeringByPlayer) do
		local currentCharacter = currentPlayer.Character
		local currentRoot = currentCharacter and currentCharacter:FindFirstChild("HumanoidRootPart") :: BasePart?
		if currentRoot then
			local followers = squadsByPlayer[currentPlayer]
			if followers then
				for index, follower in ipairs(followers) do
					local row = math.floor((index - 1) / 2)
					local side = if (index % 2) == 1 then -2.8 else 2.8
					follower:PivotTo(currentRoot.CFrame * CFrame.new(side, -1.5, 4.5 + row * 3.2))
				end
			end
		end
	end
end)
