--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local steeringRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("SteeringInput") :: RemoteEvent
local shopRemote = ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("PurchaseUpgrade") :: RemoteEvent

-- Custom keyboard steering without relying on Roblox's internal PlayerModule.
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

local function sendAxisIfChanged()
	local axis = getAxis()
	if axis ~= lastAxis then
		lastAxis = axis
		steeringRemote:FireServer(axis)
	end
end

local function handleMovementAction(_actionName: string, inputState: Enum.UserInputState, inputObject: InputObject)
	local key = inputObject.KeyCode
	if key == Enum.KeyCode.A or key == Enum.KeyCode.Left
		or key == Enum.KeyCode.D or key == Enum.KeyCode.Right then
		if inputState == Enum.UserInputState.Begin then
			held[key] = true
		elseif inputState == Enum.UserInputState.End or inputState == Enum.UserInputState.Cancel then
			held[key] = nil
		end
		sendAxisIfChanged()
	end
	return Enum.ContextActionResult.Sink
end

ContextActionService:BindActionAtPriority(
	"Rogwarts_CustomLateralMovement",
	handleMovementAction,
	false,
	Enum.ContextActionPriority.High.Value + 100,
	Enum.KeyCode.W,
	Enum.KeyCode.S,
	Enum.KeyCode.Up,
	Enum.KeyCode.Down,
	Enum.KeyCode.Space,
	Enum.KeyCode.A,
	Enum.KeyCode.D,
	Enum.KeyCode.Left,
	Enum.KeyCode.Right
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

	local uiScale = Instance.new("UIScale")
	uiScale.Parent = gui
	local function updateUiScale()
		local camera = workspace.CurrentCamera
		if camera then
			uiScale.Scale = math.clamp(math.min(camera.ViewportSize.X / 1280, camera.ViewportSize.Y / 800), 0.7, 1)
		end
	end
	updateUiScale()
	if workspace.CurrentCamera then
		workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(updateUiScale)
	end

	local function addCardStyle(target: GuiObject, radius: number, strokeColor: Color3)
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0, radius)
		corner.Parent = target
		local stroke = Instance.new("UIStroke")
		stroke.Color = strokeColor
		stroke.Thickness = 1.5
		stroke.Transparency = 0.2
		stroke.Parent = target
	end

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
	local shopButton = Instance.new("TextButton")
	shopButton.Name = "UpgradeShopButton"
	shopButton.Position = UDim2.new(1, -224, 0, 24)
	shopButton.Size = UDim2.fromOffset(200, 54)
	shopButton.BackgroundColor3 = Color3.fromRGB(93, 65, 150)
	shopButton.TextColor3 = Color3.fromRGB(255, 248, 220)
	shopButton.Font = Enum.Font.GothamBlack
	shopButton.TextScaled = true
	shopButton.Text = "✦  UPGRADES"
	shopButton.Parent = gui
	addCardStyle(shopButton, 12, Color3.fromRGB(174, 145, 255))

	local shopPanel = Instance.new("Frame")
	shopPanel.Name = "UpgradeShop"
	shopPanel.AnchorPoint = Vector2.new(0.5, 0.5)
	shopPanel.Position = UDim2.fromScale(0.5, 0.5)
	shopPanel.Size = UDim2.fromOffset(460, 300)
	shopPanel.BackgroundColor3 = Color3.fromRGB(29, 23, 43)
	shopPanel.Visible = false
	shopPanel.Parent = gui
	addCardStyle(shopPanel, 16, Color3.fromRGB(135, 105, 205))

	local shopTitle = Instance.new("TextLabel")
	shopTitle.Size = UDim2.new(1, -70, 0, 54)
	shopTitle.Position = UDim2.fromOffset(18, 8)
	shopTitle.BackgroundTransparency = 1
	shopTitle.Text = "WIZARD UPGRADES"
	shopTitle.TextColor3 = Color3.fromRGB(245, 235, 255)
	shopTitle.Font = Enum.Font.GothamBlack
	shopTitle.TextScaled = true
	shopTitle.Parent = shopPanel

	local closeButton = Instance.new("TextButton")
	closeButton.Position = UDim2.new(1, -52, 0, 12)
	closeButton.Size = UDim2.fromOffset(38, 38)
	closeButton.BackgroundColor3 = Color3.fromRGB(115, 54, 64)
	closeButton.Text = "X"
	closeButton.TextColor3 = Color3.new(1, 1, 1)
	closeButton.Font = Enum.Font.GothamBlack
	closeButton.TextScaled = true
	closeButton.Parent = shopPanel

	local function makeUpgradeButton(name: string, y: number, color: Color3): TextButton
		local button = Instance.new("TextButton")
		button.Name = name
		button.Position = UDim2.fromOffset(24, y)
		button.Size = UDim2.new(1, -48, 0, 76)
		button.BackgroundColor3 = color
		button.TextColor3 = Color3.new(1, 1, 1)
		button.Font = Enum.Font.GothamBold
		button.TextScaled = true
		button.TextWrapped = true
		button.Parent = shopPanel
		addCardStyle(button, 10, Color3.fromRGB(155, 175, 225))
		return button
	end

	local damageButton = makeUpgradeButton("SpellPowerUpgrade", 76, Color3.fromRGB(61, 91, 155))
	local armyButton = makeUpgradeButton("StartingArmyUpgrade", 164, Color3.fromRGB(55, 125, 91))
	local shopMessage = Instance.new("TextLabel")
	shopMessage.Name = "ShopMessage"
	shopMessage.Position = UDim2.fromOffset(20, 248)
	shopMessage.Size = UDim2.new(1, -40, 0, 38)
	shopMessage.BackgroundTransparency = 1
	shopMessage.TextColor3 = Color3.fromRGB(255, 220, 125)
	shopMessage.Font = Enum.Font.GothamBold
	shopMessage.TextScaled = true
	shopMessage.Parent = shopPanel

	local function updateShop()
		local damageLevel = player:GetAttribute("DamageUpgradeLevel") or 0
		local armyLevel = player:GetAttribute("ArmyUpgradeLevel") or 0
		local damageCost = player:GetAttribute("DamageUpgradeCost") or 150
		local armyCost = player:GetAttribute("ArmyUpgradeCost") or 200
		damageButton.Text = "WAND POWER  •  LEVEL " .. tostring(damageLevel) .. "\n+" .. tostring(25) .. "% DAMAGE  •  " .. tostring(damageCost) .. " COINS"
		armyButton.Text = "STARTING ARMY  •  LEVEL " .. tostring(armyLevel) .. "\n+1 WIZARD EACH LEVEL  •  " .. tostring(armyCost) .. " COINS"
	end
	shopButton.Activated:Connect(function() shopPanel.Visible = not shopPanel.Visible end)
	closeButton.Activated:Connect(function() shopPanel.Visible = false end)
	damageButton.Activated:Connect(function() shopRemote:FireServer("Damage") end)
	armyButton.Activated:Connect(function() shopRemote:FireServer("Army") end)
	player:GetAttributeChangedSignal("DamageUpgradeLevel"):Connect(updateShop)
	player:GetAttributeChangedSignal("ArmyUpgradeLevel"):Connect(updateShop)
	player:GetAttributeChangedSignal("DamageUpgradeCost"):Connect(updateShop)
	player:GetAttributeChangedSignal("ArmyUpgradeCost"):Connect(updateShop)
	player:GetAttributeChangedSignal("ShopMessage"):Connect(function()
		shopMessage.Text = tostring(player:GetAttribute("ShopMessage") or "")
	end)
	updateShop()

	addCardStyle(counter, 12, Color3.fromRGB(165, 135, 220))
	addCardStyle(coinsLabel, 12, Color3.fromRGB(220, 180, 80))
	addCardStyle(levelLabel, 12, Color3.fromRGB(165, 135, 220))
	addCardStyle(progressBack, 9, Color3.fromRGB(110, 100, 145))
	addCardStyle(progressFill, 9, Color3.fromRGB(115, 245, 190))

	local function createTouchSteeringButton(name: string, label: string, anchor: Vector2, position: UDim2, keyCode: Enum.KeyCode)
		local button = Instance.new("TextButton")
		button.Name = name
		button.AnchorPoint = anchor
		button.Position = position
		button.Size = UDim2.fromOffset(104, 104)
		button.BackgroundColor3 = Color3.fromRGB(48, 39, 72)
		button.BackgroundTransparency = 0.18
		button.Text = label
		button.TextColor3 = Color3.fromRGB(245, 238, 255)
		button.TextSize = 48
		button.Font = Enum.Font.GothamBlack
		button.Visible = UserInputService.TouchEnabled
		button.Parent = gui
		addCardStyle(button, 52, Color3.fromRGB(175, 150, 235))
		button.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				held[keyCode] = true
				sendAxisIfChanged()
			end
		end)
		button.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
				held[keyCode] = nil
				sendAxisIfChanged()
			end
		end)
		button.MouseLeave:Connect(function()
			if held[keyCode] then
				held[keyCode] = nil
				sendAxisIfChanged()
			end
		end)
	end
	createTouchSteeringButton("SteerLeftTouch", "‹", Vector2.new(0, 1), UDim2.new(0, 28, 1, -28), Enum.KeyCode.A)
	createTouchSteeringButton("SteerRightTouch", "›", Vector2.new(1, 1), UDim2.new(1, -28, 1, -28), Enum.KeyCode.D)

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

RunService.RenderStepped:Connect(function()
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		-- Only world-space X movement is allowed; W/S and jump are sunk above.
		humanoid:Move(Vector3.new(getAxis(), 0, 0), false)
	end
end)

player.CharacterAdded:Connect(function()
	lastAxis = 0
	table.clear(held)
	steeringRemote:FireServer(0)
end)
