-- All geometry here belongs to the local camera's private canyon trail.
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

local themes={
	{name="Sunpass",ground=rgb(248,204,116),rock=rgb(209,117,61),rim=rgb(247,176,83),sky=rgb(255,211,135)},
	{name="Briar Hollow",ground=rgb(147,192,86),rock=rgb(85,110,89),rim=rgb(112,165,82),sky=rgb(164,224,241)},
	{name="Frostspire",ground=rgb(215,242,255),rock=rgb(86,127,178),rim=rgb(164,212,246),sky=rgb(193,217,255)},
}
local brush = rgb(80,150,90)
local pine = rgb(124,65,42)
local boards = {rgb(196,126,75),rgb(216,148,86),rgb(199,130,74),rgb(209,139,83)}
local function bridgeSection(parent,i,theme)
	local sand,ochre=theme.ground,theme.rock
	local model=Instance.new("Model")
	model.Name=theme.name
	for j=0,9 do
		local z=-14.4+j*3.2
		block(model,V(29,0.7,3.13),transform(0,-0.35,z),boards[1+(j+i*3)%4],Enum.Material.Wood)
	end
	for _,side in ipairs({-1,1}) do
		local function prop(w,h,d,x,y,z,color,angle)
			return block(model,V(w,h,d),transform(x*side,y,z)*rotate(0,0,side*(angle or 0)),color)
		end
		prop(44,3,32.1,36,-1.57,0,sand)
		for j=0,3 do
			prop(3,1.5,8.3,15.6+0.36*math.sin(i+j),-0.47,j*8-12,sand,0.12)
		end
		local x=31+(i*9+side*7)%12
		local h=9+(i*11+side*3)%20
		prop(15,h,17,x,h/2-1,0,ochre)
		prop(13,h*0.55,14,x,h*1.22,0,theme.rock:Lerp(theme.rim,0.5))
		prop(13.7,1,14.5,x,h*1.5-1,0,theme.rim)
		prop(9,h*0.6,10,x-6,h*0.3-1,5,ochre,0.13)
		for j=1,3 do
			prop(j+0.5,j*0.8,2+j,17+j,0.35,-10+j*1.6,ochre,j*0.36)
		end
		if (i+side)%3==0 then
			prop(0.6,6,0.6,17,2.9,6,pine)
			prop(3,3,0.35,17,5,6,gold,0.785)
			prop(0.46,1.5,0.4,17,5.35,6,ink)
			prop(0.48,0.48,0.42,17,4.15,6,ink)
		elseif theme==themes[2] then
			prop(1.3,6,1.3,20,3,7,pine)
			for layer=1,3 do
				local size=8-1.65*layer
				prop(size,3.8,size,20,2.2+layer*2.1,7,brush:Lerp(theme.rim,layer*0.24))
			end
		elseif theme==themes[3] then
			for j=1,3 do
				local x=18+j
				prop(1.8,5+j,1.8,x,1+j*0.48,6+j,theme.rim,(j-2)*0.42)
				prop(1.5,1.5,1.5,x+(j-2),3.3+j,6+j,ice,0.78)
			end
		else
			prop(1.5,6.5,1.5,19,3,6,brush)
			prop(1,2.5,1,17,3.6,6,brush)
			prop(2.7,1,1,18,2.5,6,brush)
			prop(1,1,1,19,6.5,6,rose,0.65)
		end
	end
	return place(model,parent,0,i*32-210)
end

local function arch(model,width,color,target)
	local trim={}
	target.posts={}
	for _,side in ipairs({-1,1}) do
		local post=block(model,V(0.7,8,0.8),transform(),ink)
		local stripe=block(model,V(0.24,8,0.16),transform(),color,glow)
		local cap=block(model,V(1,1,1),transform(),gold)
		table.insert(trim,stripe)
		table.insert(target.posts,{side=side,post=post,stripe=stripe,cap=cap})
	end
	target.beam=block(model,V(width,0.28,0.55),transform(0,7.8,0),color,glow)
	target.sheet=block(model,V(width-1,7.7,0.2),transform(0,3.85,0),color)
	table.insert(trim,target.beam)
	table.insert(trim,target.sheet)
	return trim
end

local function fitGate(t,width,pose)
	if t.width==width then return end
	t.width=width
	t.sheet.Size=V(width-1,7.7,0.2)
	t.beam.Size=V(width,0.28,0.55)
	t.text.Parent.Size=UDim2.fromScale(math.min(12,width-0.75),3.55)
	for _,p in ipairs(t.posts) do
		local x=p.side*(width/2-0.35)
		p.post.CFrame=pose*transform(x,4,0)
		p.stripe.CFrame=pose*transform(x,4,0.44)
		p.cap.CFrame=pose*transform(x,8,0)*rotate(0,0,0.78)
	end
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

local function monster(model, boss,guard,target)
	target.legs={}
	local scale = boss and 1.95 or 0.82
	local skin = boss and rgb(164, 78, 190) or rgb(105, 179, 92)
	local function piece(size, x, y, z, color, angle, material)
		return block(model, size * scale, transform(x * scale, y * scale, z * scale)
			* rotate(0, 0, angle or 0), color, material)
	end
	piece(V(2.6, 1.8, 1.6), 0, 1.8, 0, ink)
	piece(V(2.55, 1.85, 1.8), 0, 3.35, 0, skin)
	piece(V(0.8,0.17,0.15),0,2.95,0.93,ink)
	piece(V(2.7, 0.27, 1.8), 0, 1.4, 0, gold)
	for _, side in ipairs({-1, 1}) do
		local leg=piece(V(0.88, 1, 1), side * 0.75, 0.5, 0, ink)
		table.insert(target.legs,{part=leg,side=side,scale=scale})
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
		piece(V(1.8,2.6,0.5),1.46,2,1.13,rim,-0.14,Enum.Material.Metal)
		piece(V(0.85,0.85,0.2),1.46,2,1.45,gold,0.78)
		piece(V(0.24,4,0.24),-1.93,2.1,1,pine,0.07)
		piece(V(1.2,1.2,1.2),-2.05,4.15,1,rose,0.78,glow)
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
		target.trim = arch(m, o.width*0.72, mint,target)
	elseif target.rune then
		block(m,V(2.7,2.7,2.7),transform(0,3,0)*rotate(0.5,0.6,0.78),gold,glow)
		for i=0,7 do
			local a = i*math.pi/4
			block(m,V(0.5,1.8,0.45),transform(3*math.cos(a),3+3*math.sin(a),0)*rotate(0,0,a),ice,glow)
		end
	elseif foe then
		monster(m,boss,o.kind=="guard",target)
	else
		wall(m, o.width*0.72, o.kind == "stone")
	end
	if foe then
		local radius=boss and 8 or 3
		local shadow=block(m,V(0.06,radius,radius),transform(0,0.06,0)*rotate(0,0,math.pi/2),ink)
		shadow.Shape=Enum.PartType.Cylinder
		shadow.Transparency=0.68
	end
	local height = boss and 1.3 or (foe and 4.65 or gate and 4 or 2.65)
	local anchor = block(m, V(0.2, 0.2, 0.2), transform(0, height, boss and 3.6 or 1.4), ink)
	anchor.Transparency = 1
	local width = boss and 8 or (foe and 3.5 or math.min(o.width*0.72 - 0.8, 12))
	target.text, target.stroke, target.bar = badge(anchor, width, boss and 1.75 or foe and 1.3 or 3.55, not gate and not target.rune)
	if gate or not foe then
		target.text.BackgroundTransparency=1
		target.text.TextStrokeTransparency=0
		target.text.TextStrokeColor3=ink
		target.stroke.Enabled=false
	end
	place(m, parent, o.x*0.72, z)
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
		local prefix = ""
		t.text.Text = prefix .. tostring(math.ceil(value))
		t.bar.BackgroundColor3 = color
		t.bar.Size = UDim2.fromScale(0.9 * math.clamp(value / o.maxHp, 0, 1), 0.1)
	end
	t.text.TextColor3 = rgb(255,255,255)
	t.text.TextStrokeTransparency=0.05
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

function View.new(folder,level)
	local theme=themes[(level-1)%#themes+1]
	local root = Instance.new("Folder")
	root.Name = "AstralCauseway"
	root.Parent = folder
	local pointer = Instance.new("Model")
	for _,side in ipairs({-1,1}) do
		block(pointer,V(1.65,0.06,0.28),transform(side*0.66,0.09,0)*rotate(0,-side*0.55,0),gold,glow)
	end
	place(pointer,root,0,-2)
	local self = setmetatable({pointer=pointer,root = root, tiles = {}, targets = {}, bolts = {}, time = 0}, View)
	block(root, V(1800, 1, 1800), transform(origin + V(0, -5, 0)), theme.ground)
	block(root, V(40, 1, 320), transform(origin + V(0, -1.1, -90)), ink)
	block(root,V(600,110,2),transform(origin+V(0,48,-204)),theme.sky)
	block(root,V(36,36,4),transform(origin+V(-41,42,-199)),rgb(255,240,151),glow).Shape=Enum.PartType.Ball
	for _,x in ipairs({-4.8,4.8}) do
		local seam=block(root,V(0.09,0.04,154),transform(origin+V(x,0.03,-60)),gold)
		seam.Transparency=0.52
	end
	self.warning=block(root,V(9.6,0.08,48),transform(),rose,glow)
	self.spell=block(root,V(2.2,2.2,2.2),transform(),gold,glow)
	self.spell.Shape=Enum.PartType.Ball
	self.warning.Transparency,self.spell.Transparency=1,1
	for i = 0, 8 do self.tiles[i + 1] = bridgeSection(root, i,theme) end
	self.title=theme.name
	return self
end

function View:update(dt, state)
	local distance = state.distance
	self.pointer:PivotTo(transform(origin+V((state.aimX or state.x)*0.72,0,-2.6)))
	if self.time>=(self.refill or 0) then
		self.budget,self.refill=3,self.time+0.22
	end
	self.time = self.time + dt
	for i, tile in ipairs(self.tiles) do
		local z = ((i - 1) * 32 + distance) % 288 - 230
		tile:PivotTo(transform(origin + V(0, 0, z)))
	end
	local attack=state.strike
	if attack then
		local fraction=math.min(1,attack.elapsed/attack.delay)
		local x=attack.x*0.72
		self.warning.Size=V(attack.width*0.72,0.08,48)
		self.warning.CFrame=transform(origin+V(x,0.1,-10))
		self.warning.Transparency=attack.fired and 0.12 or 0.69-0.3*fraction+0.08*math.sin(self.time*20)
		self.spell.Transparency=attack.fired and 1 or 0
		self.spell.CFrame=transform(origin+V(x*fraction,7*(1-fraction)+1.5,-34*(1-fraction)))
	else
		self.warning.Transparency,self.spell.Transparency=1,1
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
				local chosen=x>=o.x-o.width/2 and x<o.x+o.width/2
				t.trim[#t.trim].Transparency=chosen and 0.20 or 0.48
			end
			local y = t.foe and o.kind~="boss" and o.kind~="ogre" and math.abs(math.sin(self.time * 8 + o.x)) * 0.33 or 0
			local sway = t.foe and 0.055*math.sin(self.time*8+o.id) or 0
			if t.rune then y = 0.55*math.sin(self.time*4) end
			local big=o.kind=="boss" or o.kind=="ogre"
			local wind=o.windup or 0
			local strike=big and attack and attack.fired and 1 or 0
			local windup=math.max(0,wind)
			if big then
				t.text.BackgroundColor3=windup>0.5 and rose or ink
				t.text.Text=state.paused and tostring(math.ceil(o.hp)) or "◆ "..math.ceil(o.hp)
			end
			local lunge=big and 0 or windup*0.8
			local pose=transform(origin+V(o.x*0.72,y,z+lunge))*rotate(windup*0.10-lunge*0.085-strike*0.16,0,sway)
			t.model:PivotTo(pose)
			if t.gate then fitGate(t,o.width*0.72,pose) end
			if t.legs and z>-55 then
				local stride=math.sin(self.time*12+o.id)*0.65
				if big then stride=0 end
				for _,leg in ipairs(t.legs) do
					leg.part.CFrame=pose*transform(leg.side*0.75*leg.scale,leg.scale,0)
						*rotate(stride*leg.side,0,0)*transform(0,-0.5*leg.scale,0)
				end
			end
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
		local cf = transform(origin + V(shot.x*0.72, 2.1, distance - shot.at))
		local bolt = self.bolts[i]
		if not bolt then
			bolt = block(self.root, V(0.20, 0.20, 2.3), cf, ice, glow)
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
