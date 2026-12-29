-- All geometry here belongs to the local camera's private sky bridge.
local View = {}
View.__index = View

local V, transform, rotate = Vector3.new, CFrame.new, CFrame.Angles
local origin = V(0, 600, 0)
local rgb = Color3.fromRGB
local slate, ink, rim = rgb(59, 66, 102), rgb(26, 28, 56), rgb(105, 116, 162)
local ice, gold, rose = rgb(87, 233, 255), rgb(255, 204, 93), rgb(255, 79, 110)
local mint, lilac = rgb(98, 255, 177), rgb(191, 143, 255)
local glow = Enum.Material.Neon

local function block(model, size, cf, color, material)
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	part.CastShadow = false
	part.Size = size
	part.CFrame = cf
	part.Color = color
	part.Material = material or Enum.Material.SmoothPlastic
	part.Parent = model
	return part
end

-- Build in local coordinates, then move the complete anchored model once.
local function place(model, parent, x, z)
	model.WorldPivot = transform()
	model:PivotTo(transform(origin + V(x, 0, z)))
	model.Parent = parent
	return model
end

local function badge(anchor, width, height, health)
	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromScale(width, height)
	gui.LightInfluence = 0
	gui.MaxDistance = 160
	gui.Adornee = anchor
	gui.Parent = anchor
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.TextScaled = true
	label.Font = Enum.Font.GothamBlack
	label.BackgroundColor3 = ink
	label.BackgroundTransparency = 0.09
	label.BorderSizePixel = 0
	label.Parent = gui
	Instance.new("UICorner", label).CornerRadius = UDim.new(0.2, 0)
	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = 1.5
	stroke.Parent = label
	local bar
	if health then
		bar = Instance.new("Frame")
		bar.BorderSizePixel = 0
		bar.Position = UDim2.fromScale(0.05, 0.91)
		bar.Parent = label
	end
	return label, stroke, bar
end

local function bridgeSection(parent, i)
	local model = Instance.new("Model")
	model.Name = "Moonstone"
	block(model, V(40, 1, 31.94), transform(0, -0.5, 0), slate)
	for _, side in ipairs({-1, 1}) do
		local x = side * 20
		block(model, V(1, 1.3, 32), transform(x, -0.3, 0), rim)
		block(model, V(0.17, 0.08, 32), transform(x, 0.38, 0), ice, glow)
		block(model, V(0.12, 0.05, 32), transform(side * 18.7, 0, 0), gold)
		for _, z in ipairs({-8, 8}) do
			block(model, V(3.4, 0.04, 0.43), transform(1.45 * side, 0, z)
				* rotate(0, -side * 0.52, 0), rim)
		end
		block(model, V(2, 8, 2), transform(x, -2, -12), ink)
		block(model, V(2.2, 0.4, 2.2), transform(x, 2, -12), gold)
		block(model, V(1.5, 1.5, 1.5), transform(x, 3.6, -12)
			* rotate(0.78, 0, 0.62), ice, glow)
		-- Floating spires flank the causeway.
		local towerX = side * (37 + (i * 7 + side) % 15)
		local h = (i * 13 + side * 8) % 27 - 8
		block(model, V(9, 80, 9), transform(towerX, h - 40, 0), ink)
		block(model, V(10, 1, 10), transform(towerX, h, 0), rim)
		block(model, V(1.2, 10, 0.15), transform(towerX, h - 7, 4.5), lilac, glow)
	end
	return place(model, parent, 0, i * 32 - 210)
end

local function arch(model, width, color)
	local trim = {}
	for _, side in ipairs({-1, 1}) do
		local x = side * (width / 2 - 0.35)
		block(model, V(0.7, 8, 0.8), transform(x, 4, 0), ink)
		table.insert(trim, block(model, V(0.24, 8, 0.16), transform(x, 4, 0.44), color, glow))
		block(model, V(1, 1, 1), transform(x, 8, 0) * rotate(0, 0, 0.78), gold)
	end
	table.insert(trim, block(model, V(width, 0.28, 0.55), transform(0, 7.8, 0), color, glow))
	local sheet = block(model, V(width - 1, 7.7, 0.2), transform(0, 3.85, 0), color, glow)
	sheet.Transparency = 0.68
	table.insert(trim, sheet)
	return trim
end

local function wall(model, width, stone)
	local color = stone and rim or rgb(166, 91, 48)
	local material = stone and Enum.Material.Slate or Enum.Material.Wood
	for i = 1, 3 do
		block(model, V(width - 0.2, 1.48, 2), transform(0, i * 1.55 - 0.77, 0), color, material)
	end
	for _, side in ipairs({-1, 1}) do
		local x = side * width * 0.39
		block(model, V(0.95, 5, 2.4), transform(x, 2.5, 0), ink)
		block(model, V(0.35, 3.8, 0.12), transform(x, 2.5, 1.22), stone and lilac or gold, glow)
	end
end

local function monster(model, boss,guard)
	local scale = boss and 2.35 or 1
	local skin = boss and rgb(164, 78, 190) or rgb(105, 179, 92)
	local function piece(size, x, y, z, color, angle, material)
		return block(model, size * scale, transform(x * scale, y * scale, z * scale)
			* rotate(0, 0, angle or 0), color, material)
	end
	piece(V(2.6, 1.8, 1.6), 0, 1.8, 0, ink)
	piece(V(2.55, 1.85, 1.8), 0, 3.35, 0, skin)
	piece(V(2.7, 0.27, 1.8), 0, 1.4, 0, gold)
	for _, side in ipairs({-1, 1}) do
		piece(V(0.88, 1, 1), side * 0.75, 0.5, 0, ink)
		piece(V(0.78, 1.55, 1), side * 1.53, 1.95, 0, skin, side * 0.27)
		piece(V(1, 0.6, 0.55), side * 1.46, 3.5, 0, skin, side * 0.52)
		piece(V(0.58, 0.24, 0.16), side * 0.57, 3.4, 0.93, gold, side * 0.29, glow)
		if boss then
			piece(V(0.45, 1.42, 0.65), side * 0.98, 4.55, 0, gold, -side * 0.33)
		end
	end
	if guard then
		piece(V(3,0.9,2.1),0,4,0,rim)
		piece(V(0.45,1,2),0,4.55,0,rose)
	end
	if boss then
		piece(V(2.7, 0.4, 2), 0, 4.25, 0, gold)
		piece(V(0.8, 0.8, 0.4), 0, 4.55, 1, rose, 0.78, glow)
	end
end

local function makeTarget(parent, o, z)
	local m = Instance.new("Model")
	m.Name = o.kind
	local gate = o.kind == "add" or o.kind == "mult"
	local boss = o.kind == "boss" or o.kind=="ogre"
	local foe = boss or o.kind == "goblin" or o.kind=="guard"
	local target = {model=m,gate=gate,foe=foe,rune=o.kind=="rune",kind=o.kind}
	if gate then
		target.trim = arch(m, o.width, mint)
	elseif target.rune then
		block(m,V(2.7,2.7,2.7),transform(0,3,0)*rotate(0.5,0.6,0.78),gold,glow)
		for i=0,7 do
			local a = i*math.pi/4
			block(m,V(0.5,1.8,0.45),transform(3*math.cos(a),3+3*math.sin(a),0)*rotate(0,0,a),ice,glow)
		end
	elseif foe then
		monster(m,boss,o.kind=="guard")
	else
		wall(m, o.width, o.kind == "stone")
	end
	local height = boss and 14 or (foe and 5.7 or gate and 4.5 or 6)
	local anchor = block(m, V(0.2, 0.2, 0.2), transform(0, height, 1.4), ink)
	anchor.Transparency = 1
	local width = boss and 14 or (foe and 4.2 or math.min(o.width - 1, 11))
	target.text, target.stroke, target.bar = badge(anchor, width, foe and not boss and 1.9 or 3.45, not gate and not target.rune)
	place(m, parent, o.x, z)
	return target
end

local function refresh(t, o)
	local value = t.gate and o.value or o.hp
	if t.value == value then return end
	-- Leave the horde readable. Only damaged small enemies need a bar.
	if o.kind=="goblin" or o.kind=="guard" then
		t.text.Parent.Enabled = o.hp<o.maxHp
	end
	local color
	if t.rune then
		color = gold
		t.text.Text = "2× DMG"
	elseif t.gate then
		local mult = o.kind == "mult"
		color = value < (mult and 1 or 0) and rose or (mult and ice or mint)
		t.text.Text = string.format(mult and "%.2fx" or "%+d", value)
		for _, p in ipairs(t.trim) do p.Color = color end
	else
		color = t.foe and rose or (o.kind == "stone" and lilac or gold)
		local prefix = o.kind == "boss" and "WARDEN  " or o.kind=="ogre" and "OGRE  " or ""
		t.text.Text = prefix .. tostring(math.ceil(value))
		t.bar.BackgroundColor3 = color
		t.bar.Size = UDim2.fromScale(0.9 * math.clamp(value / o.maxHp, 0, 1), 0.1)
	end
	t.text.TextColor3 = color
	t.stroke.Color = color
	if t.value ~= nil then t.flash = 0.14 end
	t.value = value
end

-- Use a small number of gold shards for kills. Passing through a gate
-- or losing units to an intact obstacle never shows a kill effect.
local function shatter(root, target)
	local tween = game:GetService("TweenService")
	local p = target.model:GetPivot().Position + V(0, 2.8, 0)
	for i = 1, 6 do
		local a = i * math.pi / 3
		local shard = block(root, V(0.55, 0.55, 0.55), transform(p), gold, glow)
		local offset = V(3 * math.cos(a), 2 + i % 3, 3 * math.sin(a))
		tween:Create(shard, TweenInfo.new(0.36, Enum.EasingStyle.Quad), {
			CFrame = transform(p + offset) * rotate(a, 0, a),
			Transparency = 1,
		}):Play()
		game:GetService("Debris"):AddItem(shard, 0.4)
	end
end

local function floatText(self,t,text,color)
	-- Limit simultaneous callouts when a volley wipes a row.
	if self.budget<=0 then return end
	self.budget = self.budget-1
	local point = t.model:GetPivot().Position+V(0,4,0)
	local part = block(self.root,V(0.15,0.15,0.15),transform(point),color)
	part.Transparency = 1
	local tag = Instance.new("BillboardGui")
	tag.Size = UDim2.fromOffset(86,27)
	tag.AlwaysOnTop = true
	tag.Parent = part
	local number = Instance.new("TextLabel")
	number.Size = UDim2.fromScale(1,1)
	number.TextColor3 = color
	number.TextStrokeTransparency = 0.2
	number.BackgroundTransparency = 1
	number.Font = Enum.Font.GothamBlack
	number.TextSize = 17
	number.Text = text
	number.Parent = tag
	local tween = game:GetService("TweenService")
	tween:Create(part,TweenInfo.new(0.55),{CFrame=transform(point+V(0,4,2))}):Play()
	tween:Create(number,TweenInfo.new(0.58),{TextTransparency=1,TextStrokeTransparency=1}):Play()
	game:GetService("Debris"):AddItem(part,0.6)
end

function View.new(folder)
	local root = Instance.new("Folder")
	root.Name = "AstralCauseway"
	root.Parent = folder
	local pointer = Instance.new("Model")
	for _,side in ipairs({-1,1}) do
		block(pointer,V(1.65,0.06,0.28),transform(side*0.66,0.09,0)*rotate(0,-side*0.55,0),gold,glow)
	end
	place(pointer,root,0,-2)
	local self = setmetatable({pointer=pointer,root = root, tiles = {}, targets = {}, bolts = {}, time = 0}, View)
	block(root, V(1800, 1, 1800), transform(origin + V(0, -88, 0)), rgb(84, 91, 152))
	block(root, V(40, 1, 320), transform(origin + V(0, -1.1, -90)), ink)
	for i = 0, 8 do self.tiles[i + 1] = bridgeSection(root, i) end
	return self
end

function View:update(dt, state)
	local distance = state.distance
	self.pointer:PivotTo(transform(origin+V(state.aimX or state.x,0,-2.6)))
	if self.time>=(self.refill or 0) then
		self.budget,self.refill=3,self.time+0.22
	end
	self.time = self.time + dt
	for i, tile in ipairs(self.tiles) do
		local z = ((i - 1) * 32 + distance) % 288 - 230
		tile:PivotTo(transform(origin + V(0, 0, z)))
	end
	if distance >= 710 then
		if not self.finish then
			local finish = Instance.new("Model")
			arch(finish, 40, gold)
			self.finish = place(finish, self.root, 0, distance - 900)
		end
		self.finish:PivotTo(transform(origin + V(0, 0, distance - 900)))
	end
	for _, o in ipairs(state.objects) do
		local z = distance - o.at
		if z >= -170 and z < 16 then
			local t = self.targets[o.id] or makeTarget(self.root, o, z)
			self.targets[o.id] = t
			t.seen, t.at = true, o.at
			if t.value and not t.gate and t.value>o.hp and z>-78 then
				floatText(self,t,"-"..math.ceil(t.value-o.hp),ice)
			end
			refresh(t,o)
			if t.gate then
				local x = state.aimX or state.x
				t.stroke.Thickness = x>=o.x-o.width/2 and x<o.x+o.width/2 and 3.5 or 1
			end
			local y = t.foe and math.abs(math.sin(self.time * 8 + o.x)) * 0.33 or 0
			local sway = t.foe and 0.055*math.sin(self.time*8+o.id) or 0
			if t.rune then y = 0.55*math.sin(self.time*4) end
			t.model:PivotTo(transform(origin+V(o.x,y,z))*rotate(0,0,sway))
			if t.flash then
				t.flash = math.max(0, t.flash - dt)
				t.text.BackgroundColor3 = ink:Lerp(t.stroke.Color, t.flash * 3)
				if t.flash == 0 then t.flash = nil end
			end
		end
	end
	for id, t in pairs(self.targets) do
		if not t.seen then
			if not t.gate and not t.rune and t.at>distance+0.5 then
				local reward = ({wood=15,stone=45,ogre=80,boss=125})[t.kind] or state.bounty
				floatText(self,t,"+"..reward.." gold",gold)
				shatter(self.root,t)
			end
			t.model:Destroy()
			self.targets[id] = nil
		end
		t.seen = false
	end
	-- Reuse the peak volley allocation across all later waves.
	for i, shot in ipairs(state.shots) do
		local cf = transform(origin + V(shot.x, 2.1, distance - shot.at))
		local bolt = self.bolts[i]
		if not bolt then
			bolt = block(self.root, V(0.32, 0.32, 3.4), cf, ice, glow)
			self.bolts[i] = bolt
		end
		bolt.Color = state.boost>distance and gold or ice
		bolt.Transparency = 0
		bolt.CFrame = cf
	end
	for i = #state.shots + 1, #self.bolts do self.bolts[i].Transparency = 1 end
end

function View:destroy()
	self.root:Destroy()
end

return View
