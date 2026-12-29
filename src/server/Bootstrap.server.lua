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

-- The player stays near the start line; the world scrolls toward them.
for _, child in ipairs(world:GetChildren()) do
	if child.Name == "Runway" or child.Name == "RunwayEdge" or child.Name == "RunwaySection" then
		child:Destroy()
	end
end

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

createSection(0)
createSection(-sectionLength)
createSection(-sectionLength * 2)

local steeringByPlayer: { [Player]: number } = {}

steeringRemote.OnServerEvent:Connect(function(player: Player, axis: any)
	if typeof(axis) ~= "number" then
		return
	end
	steeringByPlayer[player] = math.clamp(axis, -1, 1)
end)

local function setupCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.WalkSpeed = GameConfig.Movement.SideSpeed
	humanoid.AutoRotate = false
	steeringByPlayer[player] = 0
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)
end)

for _, player in ipairs(Players:GetPlayers()) do
	if player.Character then
		setupCharacter(player, player.Character)
	end
	player.CharacterAdded:Connect(function(character)
		setupCharacter(player, character)
	end)
end

Players.PlayerRemoving:Connect(function(player)
	steeringByPlayer[player] = nil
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
		if humanoid and humanoid.Health > 0 then
			humanoid:Move(Vector3.new(axis, 0, 0), false)
		end
	end
end)
