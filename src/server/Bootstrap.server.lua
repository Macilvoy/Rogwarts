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

local function createPart(name: string, size: Vector3, position: Vector3, color: Color3, material: Enum.Material): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Position = position
	part.Anchored = true
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = world
	return part
end

if not world:FindFirstChild("Runway") then
	createPart(
		"Runway",
		Vector3.new(GameConfig.World.FloorWidth, GameConfig.World.FloorThickness, GameConfig.World.FloorLength),
		Vector3.new(0, -1, -GameConfig.World.FloorLength / 2),
		Color3.fromRGB(57, 52, 69),
		Enum.Material.Slate
	)

	for _, x in ipairs({ -GameConfig.World.FloorWidth / 2, GameConfig.World.FloorWidth / 2 }) do
		createPart(
			"RunwayEdge",
			Vector3.new(2, 8, GameConfig.World.FloorLength),
			Vector3.new(x, 3, -GameConfig.World.FloorLength / 2),
			Color3.fromRGB(35, 30, 46),
			Enum.Material.Basalt
		)
	end
end

local steeringByPlayer: { [Player]: number } = {}

steeringRemote.OnServerEvent:Connect(function(player: Player, axis: any)
	if typeof(axis) ~= "number" then
		return
	end
	steeringByPlayer[player] = math.clamp(axis, -1, 1)
end)

local function setupCharacter(player: Player, character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.WalkSpeed = GameConfig.Movement.ForwardSpeed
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

RunService.Heartbeat:Connect(function()
	for player, axis in pairs(steeringByPlayer) do
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and humanoid.Health > 0 then
			humanoid:Move(Vector3.new(axis, 0, -1), false)
		end
	end
end)
