-- The shared lobby sits below the private sky bridge. Dimensions below are
-- relative to the top of the courtyard floor, with the arch at z = 0.
local Courtyard = {}
local V = Vector3.new
local rgb = Color3.fromRGB
local stone = rgb(168, 99, 52)
local slate = rgb(85, 49, 47)
local paving = rgb(220, 151, 86)
local brass = rgb(234, 176, 83)
local silk = rgb(38, 128, 150)
local mint = rgb(135, 242, 198)
local amber = rgb(255, 207, 105)
local glow = Enum.Material.Neon

function Courtyard.build()
	local model = Instance.new("Model")
	model.Name = "StarfallCourtyard"

	local function block(name, size, x, y, z, color, material, solid, class)
		local p = Instance.new(class or "Part")
		p.Name = name
		p.Anchored = true
		p.Size = size
		p.Position = V(x, 100 + y, z)
		p.Color = color
		p.Material = material or Enum.Material.SmoothPlastic
		p.CanCollide = solid == true
		p.CanTouch = false
		p.CanQuery = p.CanCollide
		p.CastShadow = material ~= glow
		p.Parent = model
		return p
	end

	local function fence(x, z, w, d)
		block("Parapet", V(w, 3.5, d), x, 1.75, z, slate, nil, true)
		block("Coping", V(w + 0.3, 0.45, d + 0.3), x, 3.5, z, brass)
		block("Boundary", V(w, 32, d), x, 16, z, stone, nil, true).Transparency = 1
	end

	local function crystal(x, y, z, color, size)
		local shard = block("Star", V(size, size, size), x, y, z, color, glow)
		shard.CFrame = shard.CFrame * CFrame.Angles(0, math.pi / 4, math.pi / 4)
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 10
		light.Brightness = 1.4
		light.Parent = shard
	end

	block("Court", V(96, 6, 78), 0, -3, 39, stone, Enum.Material.WoodPlanks, true)
	fence(0, 77, 96, 2)
	for side = -1, 1, 2 do
		fence(47 * side, 39, 2, 78)
		fence(32 * side, 1, 32, 2)
		fence(17 * side, -5, 2, 10)
	end
	-- Stop a fast runner inside the entry volume even while a profile loads.
	block("Threshold", V(32, 32, 1), 0, 16, -7, stone, nil, true).Transparency = 1

	for i = 0, 12 do
		block("Flagstone", V(21, 0.1, 5.86), 0, 0.01, 3 + i * 6, paving,Enum.Material.Wood)
	end
	for side = -1, 1, 2 do
		block("Inlay", V(0.3, 0.1, 78), side * 10.9, 0.02, 39, brass)
		for z = 10, 38, 7 do
			local arrow = block("Guide", V(4.4, 0.1, 0.85), side * 1.8, 0.09, z, mint, glow)
			arrow.CFrame = arrow.CFrame * CFrame.Angles(0, -side * math.rad(30), 0)
		end
		for z = 11, 67, 14 do
			local x = side * 14
			block("Plinth", V(2.8, 2.8, 2.8), x, 1.4, z, slate, nil, true)
			block("Crown", V(3, 0.4, 3), x, 2.8, z, brass)
			crystal(x, 4.2, z, amber, 1.15)
		end

		-- Banners and tiered watchtowers frame the central aisle.
		for z = 6, 72, 22 do
			local x = side * 42
			local h = z == 6 and 27 or 19
			block("Keep", V(9, h, 9), x, h/2, z, slate, Enum.Material.Brick, true)
			block("Cornice", V(10, 1, 10), x, h, z, brass)
			for i = 1, 3 do
				local w = 11 - i * 2.5
				block("Roof", V(w, 2.5, w), x, h + 2.5*i - 1, z, silk)
			end
			block("Pennant", V(0.2, 10, 5), x - side * 4.6, h - 6, z, silk, Enum.Material.Fabric)
			local seal = block("Seal", V(0.25, 2, 2), x - side * 4.75, h - 6, z, amber, glow)
			seal.CFrame = seal.CFrame * CFrame.Angles(math.pi/4, 0, 0)
		end

		local x = side * 18
		block("Gatehouse", V(4, 16, 5), x, 8, 0, slate, nil, true)
		block("Rune", V(0.5, 13, 0.3), x, 8, 2.6, mint, glow)
		for _, y in ipairs({1, 15}) do
			block("Band", V(5, 1, 6), x, y, 0, brass)
		end
		crystal(x, 18, 0, mint, 2)
		local beam = block("Arch", V(20, 2, 4), side * 9, 18, 0, slate)
		beam.CFrame = beam.CFrame * CFrame.Angles(0, 0, -side * math.atan(1/3))
		local trim = block("ArchLight", V(19, 0.3, 0.4), side * 9, 18, 2.1, mint, glow)
		trim.CFrame = trim.CFrame * beam.CFrame.Rotation
		block("Rail", V(0.5, 0.4, 84), side * 19.6, 0.2, -42, mint, glow)
	end

	block("Bridge", V(40, 3, 84), 0, -1.5, -42, slate, nil, true)
	for i = 1, 10 do
		block("BridgeTile", V(38, 0.1, 7.8), 0, 0, -8*i + 4, paving,Enum.Material.Wood)
	end
	for i=0,15 do
		for j=0,1 do
			local color=(i+j)%2==0 and rgb(255,250,231) or rgb(33,24,38)
			block("StartLine",V(2,0.16,2),i*2-15,0.1,2+j*2,color)
		end
	end
	local sign = block("Runway", V(25, 4.5, 1), 0, 14.5, 2, slate)
	local surface = Instance.new("SurfaceGui")
	surface.Face = Enum.NormalId.Back
	surface.CanvasSize = Vector2.new(1000, 180)
	surface.LightInfluence = 0
	surface.Parent = sign
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.Text = "ENTER RUNWAY"
	text.TextColor3 = mint
	text.Font = Enum.Font.GothamBlack
	text.TextSize = 104
	text.BackgroundTransparency = 1
	text.Parent = surface

	for i, color in ipairs({brass, slate, silk}) do
		local diameter = 19 - (i - 1) * 1.3
		local disc = block("Arrival", V(0.1, diameter, diameter), 0, 0.04*i, 50, color)
		disc.Shape = Enum.PartType.Cylinder
		disc.CFrame = disc.CFrame * CFrame.Angles(0, 0, math.pi/2)
	end
	local spawn = block("ArrivalPoint", V(8, 0.4, 8), 0, 0, 50, stone, nil, true, "SpawnLocation")
	spawn.Transparency = 1
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Enabled = true
	local stations = {}
	local function kiosk(kind,title,x,z,color)
		local side = x<0 and -1 or 1
		local chest = kind=="Chest"
		local part = block(kind,V(5,3,7),x,1.5,z,slate,Enum.Material.Wood,true)
		block("Gilt",V(5.2,0.28,7.2),x,3,z,brass)
		block("Plinth",V(5.4,0.3,7.4),x,0.15,z,color,glow)
		if chest then
			block("Lid",V(5,1.4,7),x,3.6,z,silk)
			block("Clasp",V(0.5,1.3,1.4),x-side*2.55,3,z,amber,glow)
		else
			block("Tablet",V(1,9,9),x+side*2,5,z,color,nil,true)
			block("Crest",V(1.3,0.32,7.4),x+side*2,9,z,color,glow)
			crystal(x,5.3,z,color,2)
		end
		local tag = Instance.new("BillboardGui")
		tag.Name = "Station"
		tag.Size = UDim2.fromScale(10,3.3)
		tag.StudsOffset = V(0,6.8,0)
		tag.MaxDistance = 65
		tag.LightInfluence = 0
		tag.Parent = part
		local name = Instance.new("TextLabel")
		name.Name = "Title"
		name.Size = UDim2.fromScale(1,0.88)
		name.Font = Enum.Font.GothamBlack
		name.TextScaled = true
		name.TextColor3 = color
		name.BackgroundColor3 = slate
		name.Text = title
		name.Parent = tag
		Instance.new("UICorner",name)
		if not chest then
			local bar = Instance.new("Frame")
			bar.Name = "Rank"
			bar.Position = UDim2.fromScale(0,0.9)
			bar.Size = UDim2.fromScale(0,0.08)
			bar.BackgroundColor3 = color
			bar.BorderSizePixel = 0
			bar.Parent = tag
		end
		local prompt = Instance.new("ProximityPrompt")
		prompt.Name = kind.."Prompt"
		prompt.ObjectText = title
		prompt.ActionText = chest and "Claim" or "Upgrade"
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.HoldDuration = 0.25
		prompt.Parent = part
		stations[kind] = {prompt=prompt,part=part}
	end
	kiosk("Damage","WAND POWER",-21,32,rgb(255,96,74))
	kiosk("Rate","CASTING SPEED",-21,48,rgb(80,187,255))
	kiosk("Revenue","GOLD PER KILL",21,32,amber)
	kiosk("Army","STARTING MAGES",21,48,rgb(208,164,255))
	kiosk("Chest","STAR CHEST",-21,64,mint)
	model.Parent = workspace
	return spawn,stations
end

return Courtyard
