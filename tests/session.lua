-- Exercise the actual server bootstrap with two in-memory players and no Roblox APIs.
local rules = dofile("tests/loadRules.lua")
local function signal()
	local s = {}
	function s:Connect(f) self.fire=f end
	return s
end
local function node()
	local n = {}
	function n:WaitForChild(key) return self[key] end
	function n:FindFirstChild(key) return self[key] end
	function n:FindFirstChildOfClass(key) return self[key] end
	return setmetatable(n,{__newindex=function(t,k,v)
		if k=="Parent" and v then v[t.Name]=t end
		rawset(t,k,v)
	end})
end
local players = {PlayerAdded=signal(),PlayerRemoving=signal(),GetPlayers=function() return {} end}
local services = {Players=players,ReplicatedStorage=node(),RunService={Heartbeat=signal(),IsStudio=function() return true end}}
local storage = services.ReplicatedStorage
storage.Shared=node()
storage.Shared.RunRules=rules
storage.Shared.GameConfig=dofile("src/shared/GameConfig.lua")
local remote
local function create(kind)
	local n = node()
	if kind=="RemoteEvent" then
		remote=n
		n.OnServerEvent=signal()
		function n:FireClient(player,cmd,...)
			player.last=cmd
			if cmd=="Frame" then
				local d,x,count,objects,shots = ...
				assert(#objects%2==0 and #shots%6==0 and count>0)
				player.distance,player.x=d,x
			end
		end
	end
	return n
end
local function pos(x,y,z)
	return setmetatable({X=x,Y=y,Z=z},{__sub=function(a,b)
		return {Magnitude=math.sqrt((a.X-b.X)^2+(a.Y-b.Y)^2+(a.Z-b.Z)^2)}
	end})
end
local stations={}
for _,kind in ipairs({"Damage","Rate","Army","Revenue","Chest"}) do
	stations[kind]={part={Position=pos(0,104,50)},prompt={Triggered=signal()}}
end
local function player(id,storageMode)
	local p=node()
	p.UserId=id
	p.CharacterAdded,p.CharacterRemoving=signal(),signal()
	function p:SetAttribute(k,v) self[k]=v end
	players.PlayerAdded.fire(p)
	local c=node()
	c.HumanoidRootPart={Position=pos(0,104,50)}
	c.Humanoid={Health=100}
	c.Name="Character"
 c.Parent={}
	function c:PivotTo(cf) self.HumanoidRootPart.Position=cf end
	p.Character=c
	p.CharacterAdded.fire(c)
	remote.OnServerEvent.fire(p,"Ready")
	assert(p.Storage==(storageMode or "Session"))
	return p
end
local mathMock = setmetatable({clamp=function(v,l,h) return math.max(l,math.min(h,v)) end},{__index=math})
local env=setmetatable({
	game={GameId=0,PlaceId=0,GetService=function(_,k) return assert(services[k],k) end,BindToClose=function() end},
	Instance={new=create},Vector3={new=pos,zero=pos(0,0,0)},CFrame={new=pos},math=mathMock,
	task={spawn=function(f,...) f(...) end},require=function(m) return m end,
	script={Parent={Courtyard={build=function() return {CFrame=setmetatable({},{__add=function() return pos(0,104,50) end})},stations end}}},
},{__index=_G})
assert(loadfile("src/server/Bootstrap.server.lua","t",env))()
local a,b=player(1),player(2)
local function doorway(p) p.Character.HumanoidRootPart.Position=pos(0,104,1) end
local function tick() services.RunService.Heartbeat.fire(1/30) end
doorway(a)
tick()
assert(a.last=="Start" and not b.last)
remote.OnServerEvent.fire(a,"Steer",-1)
for _=1,150 do tick() end
doorway(b)
tick()
remote.OnServerEvent.fire(b,"Steer",1)
for _=1,90 do tick() end
assert(a.distance>b.distance and a.x<0 and b.x>0)
remote.OnServerEvent.fire(b,"Exit")
assert(b.last=="End" and not b.Character.HumanoidRootPart.Anchored)
for _=1,2300 do
	if a.last=="End" then break end
	if a.distance>=300 then
		remote.OnServerEvent.fire(a,"Steer",a.x < -1 and 1 or 0)
	end
	tick()
end
assert(a.last=="End" and a.leaderstats.Level.Value==2 and b.leaderstats.Level.Value==1)
assert(a.Character.HumanoidRootPart.Anchored)
remote.OnServerEvent.fire(a,"Retry")
assert(a.last=="Home" and not a.Character.HumanoidRootPart.Anchored)
local gold=a.leaderstats.Coins.Value
assert(a.Gems==4 and a.Best==0 and b.Gems==0)
remote.OnServerEvent.fire(a,"Buy","Damage")
assert(a.DamageRank==0)
stations.Damage.prompt.Triggered.fire(a)
assert(a.DamageRank==1 and a.leaderstats.Coins.Value==gold-150 and b.DamageRank==0)
stations.Chest.prompt.Triggered.fire(a)
stations.Chest.prompt.Triggered.fire(a)
assert(a.leaderstats.Coins.Value==gold-50)
remote.OnServerEvent.fire(a,"Retry")
assert(a.last~="Start")
doorway(a)
tick()
assert(a.last=="Start")
a.CharacterRemoving.fire(a.Character)
assert(a.last=="End")
players.PlayerRemoving.fire(a)
players.PlayerRemoving.fire(b)
print("Two-player session passed")

-- Recreate the server with a published store, migrate a legacy profile and
-- replay the same first quarter twice. A milestone pays once per level.
local saved={Coins=230,DamageUpgradeLevel=0,ArmyUpgradeLevel=0}
local writes=0
local db={}
function db:GetAsync(key)
	if key=="player_4" then error("read failed") end
	return saved
end
function db:SetAsync(key,data)
	assert(key=="player_3")
	saved=data
	writes=writes+1
end
env.game.GameId,env.game.PlaceId=10,20
env.warn=function() end
services.DataStoreService={GetDataStore=function() return db end}
assert(loadfile("src/server/Bootstrap.server.lua","t",env))()
local c=player(3,"Saved")
assert(c.leaderstats.Coins.Value==230 and c.Gems==0)
for run=1,2 do
	doorway(c)
	tick()
	remote.OnServerEvent.fire(c,"Steer",-1)
	for _=1,550 do
		tick()
		if c.last=="End" then break end
	end
	assert(c.Gems==1 and c.Best>25)
	remote.OnServerEvent.fire(c,"Exit")
end
doorway(c)
tick()
for _=1,500 do tick() end
assert(c.last=="End" and c.Character.HumanoidRootPart.Anchored)
assert(c.Character.HumanoidRootPart.Position.Y==50)
remote.OnServerEvent.fire(c,"Retry")
for _=1,30 do tick() end
assert(c.last=="Home" and c.Character.HumanoidRootPart.Position.Y==104)
assert(not c.Character.HumanoidRootPart.Anchored)
stations.Army.prompt.Triggered.fire(c)
assert(c.ArmyRank==1 and c.Gems==0)
players.PlayerRemoving.fire(c)
assert(saved.Best>25 and saved.ArmyUpgradeLevel==1 and writes==1)
local d=player(4)
stations.Chest.prompt.Triggered.fire(d)
players.PlayerRemoving.fire(d)
assert(writes==1)
print("Profile migration, milestone replay and failed-read protection passed")
