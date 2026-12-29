local Players = game:GetService("Players")
local Storage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Config = require(Storage:WaitForChild("Shared"):WaitForChild("GameConfig"))
local Rules = require(Storage:WaitForChild("Shared"):WaitForChild("RunRules"))
local spawnPad = require(script.Parent.Courtyard).build()
local channel = Instance.new("RemoteEvent")
channel.Name = "Runway"
channel.Parent = Storage

local profiles = {}
local store
if not RunService:IsStudio() or (game.GameId~=0 and game.PlaceId~=0) then
	local ok, result = pcall(function()
		return game:GetService("DataStoreService"):GetDataStore("RogwartsPlayerData_v1")
	end)
	if ok then store = result else warn(result) end
end

local function sync(player,p)
	local stats = player.leaderstats
	stats.Coins.Value = p.coins
	stats.Level.Value = p.level
	stats.Wizards.Value = p.run and p.run.count or Config.Army.StartingFollowers+p.Army
	for _,kind in ipairs({"Damage","Army"}) do
		player:SetAttribute(kind.."Rank",p[kind])
		player:SetAttribute(kind.."Cost",Rules.cost(kind,p[kind]))
	end
end

local function save(p)
	if not p.writable then return end
	while p.saving do task.wait() end
	if not p.dirty then return end
	p.saving, p.dirty = true, false
	local data = {Coins=p.coins,Level=p.level,ArmyUpgradeLevel=p.Army,DamageUpgradeLevel=p.Damage}
	local ok, err = pcall(function() store:SetAsync(p.key,data) end)
	p.saving = false
	if not ok then
		p.dirty = true
		warn("[Rogwarts] Save failed",err)
	end
end

local function home(character)
	local root = character:FindFirstChild("HumanoidRootPart")
	if not root then return end
	character:PivotTo(spawnPad.CFrame + Vector3.new(math.random(-3,3),4,0))
	root.AssemblyLinearVelocity = Vector3.zero
	root.AssemblyAngularVelocity = Vector3.zero
	root.Anchored = false
end

local function finish(player,p,reason)
	local run = p.run
	if not run then return end
	p.run = nil
	if reason=="Clear" then p.level = p.level+1 end
	if p.character and p.character.Parent then home(p.character) end
	sync(player,p)
	channel:FireClient(player,"End",reason,run.coins,run.kills,run.level)
end

local function join(player)
	if profiles[player] then return end
	local p = {key="player_"..player.UserId, level=1,coins=0,Damage=0,Army=0, nextShop=0}
	profiles[player] = p
	player.RespawnLocation = spawnPad
	local stats = Instance.new("Folder")
	stats.Name = "leaderstats"
	for _,name in ipairs({"Level","Coins","Wizards"}) do
		local stat = Instance.new("IntValue")
		stat.Name = name
		stat.Parent = stats
	end
	stats.Parent = player
	local function spawned(character)
		local root = character:WaitForChild("HumanoidRootPart",10)
		if not root or player.Character~=character or profiles[player]~=p then return end
		p.character = character
		home(character)
	end
	player.CharacterRemoving:Connect(function(character)
		if p.character==character then
			p.character = nil
			finish(player,p,"Reset")
		end
	end)
	player.CharacterAdded:Connect(spawned)
	if player.Character then task.spawn(spawned,player.Character) end
	if store then
		local ok,data = pcall(function() return store:GetAsync(p.key) end)
		if profiles[player]~=p then return end
		p.writable = ok and (data==nil or type(data)=="table")
		if p.writable and data then
			p.coins = math.max(0,math.floor(tonumber(data.Coins) or 0))
			p.level = math.max(1,math.floor(tonumber(data.Level) or 1))
			for _,kind in ipairs({"Damage","Army"}) do
				p[kind] = math.clamp(math.floor(tonumber(data[kind.."UpgradeLevel"]) or 0),0,50)
			end
		elseif not p.writable then
			warn("[Rogwarts] Temporary profile",data)
		end
	end
	sync(player,p)
	player:SetAttribute("Storage",p.writable and "Saved" or "Session")
	p.ready = true
end

channel.OnServerEvent:Connect(function(player,cmd,value)
	local p = profiles[player]
	if not p then return end
	if cmd=="Ready" then
		p.client = true
	elseif cmd=="Steer" and p.run and type(value)=="number" and value==value then
		p.axis = math.clamp(value,-1,1)
	elseif cmd=="Exit" and p.run then
		finish(player,p,"Returned")
	elseif cmd=="Buy" and p.ready and not p.run and (value=="Army" or value=="Damage") then
		if os.clock()<p.nextShop then return end
		p.nextShop = os.clock()+0.25
		local cost = Rules.cost(value,p[value])
		if p[value]>=50 or p.coins<cost then
			channel:FireClient(player,"Message",p[value]>=50 and "Maximum rank" or "Need "..(cost-p.coins).." more gold")
			return
		end
		p.coins,p[value],p.dirty = p.coins-cost,p[value]+1,true
		sync(player,p)
		channel:FireClient(player,"Message",value=="Army" and "+1 starting wizard" or "+2 damage per wizard")
	end
end)

local function enter(player,p,root)
	p.run = Rules.new(p.level,p.Army,p.Damage)
	p.axis,p.frames = 0,0
	root.Anchored = true
	-- Park the avatar under the courtyard. Only its owner renders the runway.
	p.character:PivotTo(CFrame.new(0,50,50))
	channel:FireClient(player,"Start",p.run)
end

local function tickPlayer(player,p,dt)
	if not p.ready or not p.client or not p.character then return end
	local root = p.character:FindFirstChild("HumanoidRootPart")
	local humanoid = p.character:FindFirstChildOfClass("Humanoid")
	if not root or not humanoid or humanoid.Health<=0 then
		finish(player,p,"Reset")
		return
	end
	local s = p.run
	if not s then
		local pos = root.Position
		if math.abs(pos.X)<=16 and pos.Z<=3 and pos.Z>=-12 and pos.Y>=99 and pos.Y<=114 then
			enter(player,p,root)
		elseif pos.Y<85 then
			home(p.character)
		end
		return
	end
	local before = s.coins
	Rules.step(s,p.axis,dt)
	if s.coins~=before then
		p.coins = p.coins+s.coins-before
		p.dirty = true
	end
	p.frames = p.frames+1
	if s.result then
		finish(player,p,s.result)
	elseif p.frames%3==0 then
		sync(player,p)
		-- Send only visible obstacles and pack bolt coordinates as triples.
		local objects, bolts = {},{}
		for _,o in ipairs(s.objects) do
			if o.at>s.distance+185 then break end
			table.insert(objects,o.id)
			table.insert(objects,o.value or o.hp)
		end
		for _,b in ipairs(s.shots) do
			local n = #bolts
			bolts[n+1],bolts[n+2],bolts[n+3] = b.id,b.x,b.at
		end
		channel:FireClient(player,"Frame",s.distance,s.x,s.count,objects,bolts,s.event,s.notice)
	end
end

Players.PlayerAdded:Connect(join)
for _,player in ipairs(Players:GetPlayers()) do task.spawn(join,player) end
Players.PlayerRemoving:Connect(function(player)
	local p = profiles[player]
	if p then
		p.ready = false
		save(p)
		profiles[player] = nil
	end
end)
local elapsed,autosave = 0,0
RunService.Heartbeat:Connect(function(dt)
	elapsed = math.min(elapsed+dt,0.25)
	while elapsed>=1/30 do
		for player,p in pairs(profiles) do tickPlayer(player,p,1/30) end
		elapsed = elapsed-1/30
	end
	autosave = autosave+dt
	if autosave>=60 then
		autosave = 0
		for _,p in pairs(profiles) do task.spawn(save,p) end
	end
end)
game:BindToClose(function()
	local pending = 0
	for _,p in pairs(profiles) do
		pending = pending+1
		task.spawn(function()
			save(p)
			pending = pending-1
		end)
	end
	while pending>0 do task.wait() end
end)
