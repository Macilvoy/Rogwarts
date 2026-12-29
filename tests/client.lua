-- Lua smoke test for snapshot decoding, avatar rig cloning and camera cleanup. No engine rendering.
local R=dofile('tests/loadRules.lua')
local function signal() return {Connect=function(self,f) self.fire=f end} end
local vec={}
local function v(x,y,z) return setmetatable({X=x or 0,Y=y or 0,Z=z or 0,Rotation={}},vec) end
vec.__add=function(a,b) return v(a.X+b.X,a.Y+b.Y,a.Z+b.Z) end
vec.__mul=function(a,b)
 if type(b)=="table" and (a.pitch or b.pitch) then
  local r=v()
  r.pitch=(a.pitch or 0)+(b.pitch or 0)
  return r
 end
 return a
end
vec.__sub=function(a,b) return v(a.X-b.X,a.Y-b.Y,a.Z-b.Z) end
vec.__index={Lerp=function(a) return a end,Inverse=function(a) return a end}
local function empty() end
local function node(class,parent)
 local n={ClassName=class,Parent=parent,AbsoluteSize=v(800,600),Activated=signal(),InputBegan=signal(),Changed=signal(),AttributeChanged=signal(),children={}}
 function n:Destroy() self.destroyed=true end
 function n:ClearAllChildren() self.children={} end
 function n:GetChildren() return self.children end
 function n:Clone() return self end
 function n:GetPropertyChangedSignal() return signal() end
 function n:GetAttribute() return 0 end
 function n:WaitForChild(k) return assert(self[k],k) end
 function n:FindFirstChild(k) return self[k] end
 function n:FindFirstChildOfClass(k) return self[k] end
 function n:PivotTo(cf) self.cf=cf end
 function n:GetPivot() return {Position=self.cf} end
 return setmetatable(n,{__newindex=function(t,k,val) if k=="Parent" and val then table.insert(val.children,t) end rawset(t,k,val) end})
end
local remote={OnClientEvent=signal(),FireServer=empty}
local player=node()
player.PlayerGui=node()
player.Character=node()
local copies=0
local motion={}
local function rig()
	local m=node()
	m.HumanoidRootPart={Size=v(2,2,1)}
	m.Humanoid={HipHeight=2}
	m.PrimaryPart=m.HumanoidRootPart
	local function mockPart(name)
		local part={Name=name}
		function part:IsA(kind) return kind=="BasePart" end
		return part
	end
	local root=mockPart("HumanoidRootPart")
	root.Size=v(2,2,1)
	m.PrimaryPart,m.HumanoidRootPart=root,root
	local list={root}
	for _,modern in ipairs({false,true}) do
		local leg=mockPart(modern and "modern" or "legacy")
		local joint={Name="LeftHip",C0=v(),C1=v(),Part0=root,Part1=leg}
		joint.C0.Position=v()
		joint.C0.Rotation=v()
		joint.Attachment0={Name="LeftHip",Parent=root,CFrame=joint.C0}
		joint.Attachment1={Name="LeftHip",Parent=leg,CFrame=joint.C1}
		local class=modern and "AnimationConstraint" or "JointInstance"
		function joint:IsA(kind) return kind==class end
		table.insert(list,leg)
		table.insert(list,joint)
	end
	m.GetDescendants=function() return list end
	m.GetScale=function() return 1 end
	m.ScaleTo=function(_,size) assert(size>0) end
	m.Clone=function() copies=copies+1 return rig() end
	return m
end
player.Character.Clone=rig
player.Character.Archivable=false
player.leaderstats=node()
player.leaderstats.Coins=node()
player.leaderstats.Coins.Value=0
player.leaderstats.Level=node()
player.leaderstats.Level.Value=1
local storage=node()
storage.Runway=remote
storage.Shared=node()
storage.Shared.GameConfig=dofile("src/shared/GameConfig.lua")
storage.Shared.RunRules=R
local input={InputEnded=signal(),WindowFocusReleased=signal(),TextBoxFocused=signal(),GamepadDisconnected=signal()}
local step
local services={Players={LocalPlayer=player},ReplicatedStorage=storage,RunService={BindToRenderStep=function(_,_,_,f) step=f end},UserInputService=input,GuiService={},ContextActionService={BindActionAtPriority=empty,UnbindAction=empty},TweenService={Create=function() return {Play=empty} end},Debris={AddItem=empty}}
game={GetService=function(_,k) return assert(services[k],k) end}
workspace=node()
workspace.CurrentCamera={FieldOfView=70,ViewportSize=v(1200,800)}
workspace.BulkMoveTo=function(_,parts,frames)
 assert(#parts==#frames)
 for i=2,3 do
  local key=parts[i].Name
  local delta=frames[i].pitch-frames[1].pitch
  if not motion[key] then motion[key]=delta
  elseif motion[key]~=true and math.abs(motion[key]-delta)>0.25 then motion[key]=true end
 end
end
Instance={new=node}
Enum=setmetatable({RenderPriority={Camera={Value=200}}},{__index=function() return setmetatable({},{__index=function(_,k) return k end}) end})
CFrame={new=function(x,y,z) if type(x)=="table" then return x end return v(x,y,z) end,Angles=function(x) local a=v() a.pitch=x return a end,lookAt=v,identity=v()}
Vector3={new=v}
Vector2=Vector3
Color3={fromRGB=v}
UDim=Vector3
UDim2={fromOffset=v,fromScale=v,new=v}
TweenInfo=Vector3
table.clear=function(t) for k in pairs(t) do t[k]=nil end end
math.clamp=function(x,l,h) return math.max(l,math.min(x,h)) end
require=function(m) return m end
script={Parent={Crowd=dofile('src/client/Crowd.lua'),RunView=dofile('src/client/RunView.lua')}}
script.Parent.WaitForChild=function(self,k) return self[k] end
dofile('src/client/Bootstrap.client.lua')
local send=remote.OnClientEvent.fire
for level,lane in ipairs({-14,0,13}) do
 local s=R.new(level,0,0)
 local init=R.new(level,0,0)
 init.previous=0
 send('Start',init)
 while not s.result do
  for i=1,3 do
   R.step(s,math.clamp((s.distance>300 and 0 or lane)-s.x,-1,1),1/30)
  end
  local o,b,m={},{},{}
  for _,obj in ipairs(s.objects) do
   if obj.at-s.distance<36 then
    local k=#m
    m[k+1],m[k+2],m[k+3],m[k+4]=obj.id,obj.x,obj.at,obj.windup or 0
   end
   if obj.at<=s.distance+185 then table.insert(o,obj.id) table.insert(o,obj.value or obj.hp) end
  end
  for _,shot in ipairs(s.shots) do table.insert(b,string.pack("<I2i2i2",shot.id%65536,math.floor(shot.x*100),math.floor((s.distance-shot.at)*100))) end
  if not s.result then
   send('Frame',s.distance,s.x,s.count,o,table.concat(b),s.event,s.notice,s.coins,s.boost,m,s.paused,s.strike)
   for i=1,6 do step(1/60) end
  end
 end
 send('End',s.result,s.coins,s.kills,1,math.floor(s.distance/9),true,2,s.cause)
 assert(workspace.CurrentCamera.FieldOfView==53 and copies>0 and player.Character.Archivable==false)
 send("Home")
 assert(workspace.CurrentCamera.FieldOfView==70)
end
assert(motion.modern==true and motion.legacy==true)
print('Three client runs and both joint animation paths passed')
