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
				assert(#objects%2==0 and #shots%3==0 and count>0)
				player.distance,player.x=d,x
			end
		end
	end
	return n
end
local function pos(x,y,z) return {X=x,Y=y,Z=z} end
local function player(id)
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
	assert(p.Storage=="Session")
	return p
end
local mathMock = setmetatable({clamp=function(v,l,h) return math.max(l,math.min(h,v)) end},{__index=math})
local env=setmetatable({
	game={GameId=0,PlaceId=0,GetService=function(_,k) return assert(services[k],k) end,BindToClose=function() end},
	Instance={new=create},Vector3={new=pos,zero=pos(0,0,0)},CFrame={new=pos},math=mathMock,
	task={spawn=function(f,...) f(...) end},require=function(m) return m end,
	script={Parent={Courtyard={build=function() return {CFrame=setmetatable({},{__add=function() return pos(0,104,50) end})} end}}},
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
for _=1,1000 do
	if a.last=="End" then break end
	if a.distance>=728 then
		remote.OnServerEvent.fire(a,"Steer",a.x < -1 and 1 or 0)
	end
	tick()
end
assert(a.last=="End" and a.leaderstats.Level.Value==2 and b.leaderstats.Level.Value==1)
local gold=a.leaderstats.Coins.Value
remote.OnServerEvent.fire(a,"Buy","Damage")
assert(a.DamageRank==1 and a.leaderstats.Coins.Value==gold-150 and b.DamageRank==0)
doorway(a)
tick()
a.CharacterRemoving.fire(a.Character)
assert(a.last=="End")
players.PlayerRemoving.fire(a)
players.PlayerRemoving.fire(b)
print("Two-player session passed")
