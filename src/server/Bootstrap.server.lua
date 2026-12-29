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
steeringRemote.Parent = remotes

local world = workspace:FindFirstChild("RogwartsWorld") or Instance.new("Folder")
world.Name = "RogwartsWorld"
world.Parent = workspace

for _, child in ipairs(world:GetChildren()) do
	if child.Name == "Runway" or child.Name == "RunwayEdge" or child.Name == "RunwaySection" then
		child:Destroy()
	end
end

local squadsFolder = world:FindFirstChild("WizardSquads") or Instance.new("Folder")
squadsFolder.Name = "WizardSquads"
squadsFolder.Parent = world
squadsFolder:ClearAllChildren()

type RunwaySection = {
	centerZ: number,
	parts: { BasePart },
}

local sections: { RunwaySection } = {}
local sectionLength = GameConfig.World.SectionLength
local halfWidth = GameConfig.World.FloorWidth / 2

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
	if shape then
		part.Shape = shape
	end
	part.CFrame = CFrame.new(localPosition)
	part.Parent = parent
	return part
end

local function createWizardSquad(player: Player): { Model }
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
	local count = GameConfig.Army.StartingFollowers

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

createSection(0)
createSection(-sectionLength)
createSection(-sectionLength * 2)

local steeringByPlayer: { [Player]: number } = {}
local squadsByPlayer: { [Player]: { Model } } = {}
local laneZByPlayer: { [Player]: number } = {}

steeringRemote.OnServerEvent:Connect(function(player: Player, axis: any)
	if typeof(axis) ~= "number" then
		return
	end
	steeringByPlayer[player] = math.clamp(axis, -1, 1)
end)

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
	root.CFrame = CFrame.lookAt(root.Position, root.Position + Vector3.new(0, 0, -1))

	local oldFolder = squadsFolder:FindFirstChild(tostring(player.UserId))
	if oldFolder then
		oldFolder:Destroy()
	end
	squadsByPlayer[player] = createWizardSquad(player)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)
	if player.Character then
		task.spawn(setupCharacter, player, player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end

Players.PlayerRemoving:Connect(function(player)
	steeringByPlayer[player] = nil
	laneZByPlayer[player] = nil
	squadsByPlayer[player] = nil
	local folder = squadsFolder:FindFirstChild(tostring(player.UserId))
	if folder then
		folder:Destroy()
	end
end)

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

	for player, axis in pairs(steeringByPlayer) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		if humanoid and root and humanoid.Health > 0 then
			humanoid:Move(Vector3.new(axis, 0, 0), false)

			-- Enforce a fixed forward lane against default controls and physics.
			local laneZ = laneZByPlayer[player] or root.Position.Z
			if math.abs(root.Position.Z - laneZ) > 0.001 then
				root.CFrame = CFrame.new(root.Position.X, root.Position.Y, laneZ) * root.CFrame.Rotation
			end
			local currentVelocity = root.AssemblyLinearVelocity
			root.AssemblyLinearVelocity = Vector3.new(currentVelocity.X, currentVelocity.Y, 0)

			local maxOffset = GameConfig.Movement.MaxSideOffset
			local clampedX = math.clamp(root.Position.X, -maxOffset, maxOffset)
			if clampedX ~= root.Position.X then
				root.CFrame = CFrame.new(clampedX, root.Position.Y, root.Position.Z) * root.CFrame.Rotation
				local velocity = root.AssemblyLinearVelocity
				root.AssemblyLinearVelocity = Vector3.new(0, velocity.Y, 0)
			end

			local followers = squadsByPlayer[player]
			if followers then
				local columns = 2
				for index, follower in ipairs(followers) do
					local row = math.floor((index - 1) / columns)
					local column = ((index - 1) % columns)
					local side = if column == 0 then -2.8 else 2.8
					local back = 4.5 + row * 3.2
					follower:PivotTo(root.CFrame * CFrame.new(side, -1.5, back))
				end
			end
		end
	end
end)
