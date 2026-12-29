--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local GameConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("GameConfig"))

local remotes = ReplicatedStorage:FindFirstChild("Remotes") or Instance.new("Folder")
remotes.Name = "Remotes"
remotes.Parent = ReplicatedStorage

local steeringRemote = remotes:FindFirstChild("SteeringInput") or Instance.new("RemoteEvent")
steeringRemote.Name = "SteeringInput"
steeringRemote.Parent = ReplicatedStorage:WaitForChild("Remotes")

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
	followerCountByPlayer[player] = GameConfig.Army.StartingFollowers
	player:SetAttribute("FollowerCount", followerCountByPlayer[player])
	squadsByPlayer[player] = createWizardSquad(player, followerCountByPlayer[player])
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		task.spawn(setupCharacter, player, character)
	end)
	if player.Character then
		task.spawn(setupCharacter, player, player.Character)
	end
end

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
	steeringByPlayer[player] = nil
	laneZByPlayer[player] = nil
	followerCountByPlayer[player] = nil
	squadsByPlayer[player] = nil
	local folder = squadsFolder:FindFirstChild(tostring(player.UserId))
	if folder then folder:Destroy() end
end)

createSection(0)
createSection(-sectionLength)
createSection(-sectionLength * 2)
spawnGatePair(gateZ)

RunService.Heartbeat:Connect(function(deltaTime)
	local travel = GameConfig.Movement.ForwardSpeed * deltaTime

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
			refreshSquad(player)
		end
		for _, gate in ipairs(gateModels) do gate:Destroy() end
		table.clear(gateModels)
		gateZ -= 145
		spawnGatePair(gateZ)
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
