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


local function createHud()
	local playerGui = player:WaitForChild("PlayerGui")
	local old = playerGui:FindFirstChild("RogwartsHUD")
	if old then old:Destroy() end
	local gui = Instance.new("ScreenGui")
	gui.Name = "RogwartsHUD"
	gui.ResetOnSpawn = false
	gui.Parent = playerGui

	local counter = Instance.new("TextLabel")
	counter.Name = "WizardCount"
	counter.AnchorPoint = Vector2.new(0, 0)
	counter.Position = UDim2.fromOffset(24, 24)
	counter.Size = UDim2.fromOffset(250, 64)
	counter.BackgroundColor3 = Color3.fromRGB(31, 24, 48)
	counter.BackgroundTransparency = 0.12
	counter.TextColor3 = Color3.fromRGB(255, 245, 220)
	counter.Font = Enum.Font.GothamBlack
	counter.TextScaled = true
	counter.Parent = gui
	local resultLabel = Instance.new("TextLabel")
	resultLabel.Name = "GateResult"
	resultLabel.Position = UDim2.fromOffset(24, 96)
	resultLabel.Size = UDim2.fromOffset(300, 42)
	resultLabel.BackgroundTransparency = 1
	resultLabel.TextColor3 = Color3.fromRGB(255, 230, 130)
	resultLabel.Font = Enum.Font.GothamBold
	resultLabel.TextScaled = true
	resultLabel.Text = ""
	resultLabel.Parent = gui
	local combatLabel = Instance.new("TextLabel")
	combatLabel.Name = "CombatMessage"
	combatLabel.Position = UDim2.fromOffset(24, 138)
	combatLabel.Size = UDim2.fromOffset(360, 38)
	combatLabel.BackgroundTransparency = 1
	combatLabel.TextColor3 = Color3.fromRGB(150, 215, 255)
	combatLabel.Font = Enum.Font.GothamBlack
	combatLabel.TextScaled = true
	combatLabel.Text = ""
	combatLabel.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = counter

	local function updateCount()
		counter.Text = "WIZARDS  " .. tostring(player:GetAttribute("FollowerCount") or 4)
	end
	player:GetAttributeChangedSignal("FollowerCount"):Connect(updateCount)
	player:GetAttributeChangedSignal("GateResult"):Connect(function()
		resultLabel.Text = tostring(player:GetAttribute("GateResult") or "")
	end)
	player:GetAttributeChangedSignal("CombatMessage"):Connect(function()
		combatLabel.Text = tostring(player:GetAttribute("CombatMessage") or "")
	end)
	updateCount()
	resultLabel.Text = tostring(player:GetAttribute("GateResult") or "")
	combatLabel.Text = tostring(player:GetAttribute("CombatMessage") or "")
end

createHud()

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
