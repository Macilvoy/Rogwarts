-- Render only. The server owns the actual unit count and the paths of spells.
local Rules = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("RunRules"))
local Crowd = {}
Crowd.__index = Crowd

local new = CFrame.new
local angles = CFrame.Angles
local violet = Color3.fromRGB(72, 64, 155)
local gold = Color3.fromRGB(255, 194, 75)
local spark = Color3.fromRGB(114, 248, 255)

local function prepare(part)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.LocalTransparencyModifier = 0
end

-- Copy visual geometry only. Never parent a raw avatar clone into the scene.
local function copyPart(source)
	local part = source:Clone()
	if not part then return nil end
	for _, child in ipairs(part:GetChildren()) do
		if child:IsA("DataModelMesh") or child:IsA("Decal") or child:IsA("SurfaceAppearance") then
			child:ClearAllChildren()
		else
			child:Destroy()
		end
	end
	prepare(part)
	return part
end

local function block(model, name, size, position, color, glow)
	local part = Instance.new("Part")
	prepare(part)
	part.Name = name
	part.Size = size
	part.CFrame = new(position)
	part.Color = color
	part.Material = glow and Enum.Material.Neon or Enum.Material.SmoothPlastic
	part.Parent = model
	return part
end

-- Reconstruct the bind pose, even if the player was mid-stride at the portal.
local function avatar(model, character)
	local root = character:FindFirstChild("HumanoidRootPart")
	local head = character:FindFirstChild("Head")
	if not root or not head then return false end
	local joints = {}
	for _, joint in ipairs(character:GetDescendants()) do
		if joint:IsA("Motor6D") and joint.Part0 and joint.Part1 and joint.Part1.Parent == character then
			joints[joint.Part1] = joint
		end
	end
	local poses = {[root] = CFrame.identity}
	for _ = 1, 16 do
		local changed = false
		for part, joint in pairs(joints) do
			if not poses[part] and poses[joint.Part0] then
				poses[part] = poses[joint.Part0] * joint.C0 * joint.C1:Inverse()
				changed = true
			end
		end
		if not changed then break end
	end
	if not poses[head] then return false end
	local bottom = 0
	for part, pose in pairs(poses) do
		bottom = math.min(bottom, pose.Y - part.Size.Y / 2)
	end
	local height = poses[head].Y + head.Size.Y / 2 - bottom
	if height < 2 then return false end
	local origin = new(0, -bottom, 0)
	for part, pose in pairs(poses) do
		if part ~= root then
			local copy = copyPart(part)
			if not copy then return false end
			copy.CFrame = origin * pose
			copy.Parent = model
		end
	end
	local hats = 0
	for _, accessory in ipairs(character:GetChildren()) do
		if accessory:IsA("Accessory") then
			local handle = accessory:FindFirstChild("Handle")
			local weld = handle and handle:FindFirstChild("AccessoryWeld")
			if weld and weld:IsA("Weld") and weld.Part1 == head and handle.Size.Magnitude < 6 then
				local copy = copyPart(handle)
				if copy then
					copy.CFrame = origin * poses[head] * weld.C1 * weld.C0:Inverse()
					copy.Parent = model
					hats = hats + 1
					if hats == 3 then break end
				end
			end
		end
	end
	model.WorldPivot = CFrame.identity
	model:ScaleTo(2.5 / height)
	return true
end

local function template(character)
	local model = Instance.new("Model")
	model.Name = "Echo"
	local ok, complete = pcall(avatar, model, character)
	if not ok or not complete then
		model:ClearAllChildren()
		block(model, "Robe", Vector3.new(1.1, 1.2, 0.7), Vector3.new(0, 1.2, 0), violet)
		block(model, "Head", Vector3.new(0.86, 0.72, 0.75), Vector3.new(0, 2, 0), Color3.fromRGB(235, 183, 135))
		block(model, "Brim", Vector3.new(1.4, 0.12, 1.2), Vector3.new(0, 2.33, 0), gold)
		block(model, "Hat", Vector3.new(0.78, 0.55, 0.76), Vector3.new(0, 2.64, 0), violet)
		for _, side in ipairs({"Left", "Right"}) do
			block(model, side .. "Leg", Vector3.new(0.42, 0.8, 0.5),
				Vector3.new(side == "Left" and -0.25 or 0.25, 0.4, 0), Color3.fromRGB(39, 31, 73))
		end
	end
	local cape = block(model, "Mantle", Vector3.new(1.16, 1.38, 0.10), Vector3.new(0, 1.24, 0.52), violet)
	cape.CFrame = cape.CFrame * angles(-0.24, 0, 0)
	local sigil = block(model, "Star", Vector3.new(0.36, 0.36, 0.04), Vector3.new(0, 1.36, 0.57), gold, true)
	sigil.CFrame = cape.CFrame * new(0, 0.12, 0.08) * angles(0, 0, math.pi / 4)
	block(model, "Wand", Vector3.new(0.09, 0.09, 1.2), Vector3.new(0.8, 1.22, -0.54), gold)
	block(model, "Focus", Vector3.new(0.23, 0.23, 0.23), Vector3.new(0.8, 1.22, -1.18), spark, true).Shape = Enum.PartType.Ball
	return model
end

function Crowd.new(folder, character)
	return setmetatable({
		folder = folder, template = template(character), pool = {}, active = 0,
		parts = {}, frames = {},
	}, Crowd)
end

local function makeUnit(model)
	local unit = {model = model, pieces = {}}
	for _, part in ipairs(model:GetChildren()) do
		local leg = part.Name:find("Leg") or part.Name:find("Foot")
		local group = leg and (part.Name:find("Left") and 2 or 3) or 1
		table.insert(unit.pieces, {part = part, pose = part.CFrame, group = group})
	end
	return unit
end

local hip, down = new(0, 0.94, 0), new(0, -0.94, 0)
function Crowd:update(dt, x, count, time)
	local visible = Rules.visible(count)
	for i = self.active, visible + 1, -1 do
		self.pool[i].model.Parent = nil
	end
	local previous = self.active
	self.active = math.min(visible, previous + 3)
	table.clear(self.parts)
	table.clear(self.frames)
	local index = 0
	for i = 1, self.active do
		local unit = self.pool[i]
		if not unit then
			unit = makeUnit(self.template:Clone())
			self.pool[i] = unit
		end
		local dx, z = Rules.slot(i, count)
		if i > previous then
			unit.x, unit.z = x + dx * 0.55, z + 1.7
			unit.model.Parent = self.folder
		end
		local errorX = x + dx - unit.x
		local follow = 1 - math.exp(-dt * (18 - math.min(9, z * 0.85)))
		unit.x = unit.x + errorX * follow
		unit.z = unit.z + (z - unit.z) * follow
		local stride = math.sin(time * 15 + i * 2.4)
		local lean = math.clamp(-errorX * 0.085, -0.18, 0.18)
		local body = new(unit.x, 600.05 + 0.11 * stride * stride, unit.z) * angles(-0.045, 0, lean)
		local left = body * hip * angles(0.53 * stride, 0, 0) * down
		local right = body * hip * angles(-0.53 * stride, 0, 0) * down
		for _, piece in ipairs(unit.pieces) do
			local frame = piece.group == 1 and body or (piece.group == 2 and left or right)
			index = index + 1
			self.parts[index] = piece.part
			self.frames[index] = frame * piece.pose
		end
	end
	if index > 0 then
		workspace:BulkMoveTo(self.parts, self.frames, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

function Crowd:destroy()
	for _, unit in ipairs(self.pool) do
		unit.model:Destroy()
	end
	self.template:Destroy()
	table.clear(self.pool)
	table.clear(self.parts)
	table.clear(self.frames)
	self.active = 0
end

return Crowd
