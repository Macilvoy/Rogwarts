--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local steeringRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SteeringInput") :: RemoteEvent

-- This runner uses custom left/right steering, not Roblox's default controls.
local playerScripts = player:WaitForChild("PlayerScripts")
local playerModule = require(playerScripts:WaitForChild("PlayerModule"))
local controls = playerModule:GetControls()
controls:Disable()

local function sinkForbiddenMovement()
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindActionAtPriority(
	"Rogwarts_BlockForwardBackwardJump",
	sinkForbiddenMovement,
	false,
	Enum.ContextActionPriority.High.Value + 100,
	Enum.KeyCode.W,
	Enum.KeyCode.S,
	Enum.KeyCode.Up,
	Enum.KeyCode.Down,
	Enum.KeyCode.Space
)

local held: { [Enum.KeyCode]: boolean } = {}
local lastAxis = 0

local function getAxis(): number
	local left = held[Enum.KeyCode.A] or held[Enum.KeyCode.Left]
	local right = held[Enum.KeyCode.D] or held[Enum.KeyCode.Right]
	if left == right then
		return 0
	end
	return if left then -1 else 1
end

RunService.RenderStepped:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		-- Drive the Humanoid locally in world-space X only. Roblox's default
		-- controls remain disabled, so there is no forward/backward input path.
		humanoid:Move(Vector3.new(getAxis(), 0, 0), false)
	end
end)

local function sendAxisIfChanged()
	local axis = getAxis()
	if axis ~= lastAxis then
		lastAxis = axis
		steeringRemote:FireServer(axis)
	end
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.KeyCode == Enum.KeyCode.A or input.KeyCode == Enum.KeyCode.Left
		or input.KeyCode == Enum.KeyCode.D or input.KeyCode == Enum.KeyCode.Right then
		held[input.KeyCode] = true
		sendAxisIfChanged()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if held[input.KeyCode] ~= nil then
		held[input.KeyCode] = nil
		sendAxisIfChanged()
	end
end)

player.CharacterAdded:Connect(function()
	lastAxis = 0
	table.clear(held)
	steeringRemote:FireServer(0)
end)
