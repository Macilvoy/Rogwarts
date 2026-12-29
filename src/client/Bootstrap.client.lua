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
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 50
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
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
	local coinsLabel = Instance.new("TextLabel")
	coinsLabel.Name = "Coins"
	coinsLabel.Position = UDim2.fromOffset(24, 178)
	coinsLabel.Size = UDim2.fromOffset(250, 42)
	coinsLabel.BackgroundColor3 = Color3.fromRGB(31, 24, 48)
	coinsLabel.BackgroundTransparency = 0.12
	coinsLabel.TextColor3 = Color3.fromRGB(255, 215, 90)
	coinsLabel.Font = Enum.Font.GothamBlack
	coinsLabel.TextScaled = true
	coinsLabel.Parent = gui

	local levelLabel = Instance.new("TextLabel")
	levelLabel.Name = "Level"
	levelLabel.AnchorPoint = Vector2.new(0.5, 0)
	levelLabel.Position = UDim2.new(0.5, 0, 0, 22)
	levelLabel.Size = UDim2.fromOffset(340, 46)
	levelLabel.BackgroundColor3 = Color3.fromRGB(31, 24, 48)
	levelLabel.BackgroundTransparency = 0.12
	levelLabel.TextColor3 = Color3.fromRGB(240, 235, 255)
	levelLabel.Font = Enum.Font.GothamBlack
	levelLabel.TextScaled = true
	levelLabel.Parent = gui

	local progressBack = Instance.new("Frame")
	progressBack.Name = "LevelProgressBack"
	progressBack.AnchorPoint = Vector2.new(0.5, 0)
	progressBack.Position = UDim2.new(0.5, 0, 0, 74)
	progressBack.Size = UDim2.fromOffset(340, 18)
	progressBack.BackgroundColor3 = Color3.fromRGB(45, 38, 58)
	progressBack.BorderSizePixel = 0
	progressBack.Parent = gui
	local progressFill = Instance.new("Frame")
	progressFill.Name = "Fill"
	progressFill.Size = UDim2.fromScale(0, 1)
	progressFill.BackgroundColor3 = Color3.fromRGB(80, 220, 165)
	progressFill.BorderSizePixel = 0
	progressFill.Parent = progressBack

	local levelMessage = Instance.new("TextLabel")
	levelMessage.Name = "LevelMessage"
	levelMessage.AnchorPoint = Vector2.new(0.5, 0)
	levelMessage.Position = UDim2.new(0.5, 0, 0, 100)
	levelMessage.Size = UDim2.fromOffset(480, 48)
	levelMessage.BackgroundTransparency = 1
	levelMessage.TextColor3 = Color3.fromRGB(130, 255, 190)
	levelMessage.Font = Enum.Font.GothamBlack
	levelMessage.TextScaled = true
	levelMessage.Text = ""
	levelMessage.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 12)
	corner.Parent = counter

	local function updateCount()
		counter.Text = "WIZARDS  " .. tostring(player:GetAttribute("FollowerCount") or 4)
	end
	local function updateEconomy()
		coinsLabel.Text = "COINS  " .. tostring(player:GetAttribute("Coins") or 0)
	end
	local function updateLevel()
		local level = player:GetAttribute("Level") or 1
		local progress = math.clamp(player:GetAttribute("LevelProgress") or 0, 0, 1)
		levelLabel.Text = "LEVEL  " .. tostring(level) .. "   •   " .. tostring(math.floor(progress * 100)) .. "%"
		progressFill.Size = UDim2.fromScale(progress, 1)
	end
	player:GetAttributeChangedSignal("FollowerCount"):Connect(updateCount)
	player:GetAttributeChangedSignal("GateResult"):Connect(function()
		resultLabel.Text = tostring(player:GetAttribute("GateResult") or "")
	end)
	player:GetAttributeChangedSignal("CombatMessage"):Connect(function()
		combatLabel.Text = tostring(player:GetAttribute("CombatMessage") or "")
	end)
	player:GetAttributeChangedSignal("Coins"):Connect(updateEconomy)
	player:GetAttributeChangedSignal("Level"):Connect(updateLevel)
	player:GetAttributeChangedSignal("LevelProgress"):Connect(updateLevel)
	player:GetAttributeChangedSignal("LevelMessage"):Connect(function()
		levelMessage.Text = tostring(player:GetAttribute("LevelMessage") or "")
	end)
	updateCount()
	updateEconomy()
	updateLevel()
	resultLabel.Text = tostring(player:GetAttribute("GateResult") or "")
	combatLabel.Text = tostring(player:GetAttribute("CombatMessage") or "")
	levelMessage.Text = tostring(player:GetAttribute("LevelMessage") or "")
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
