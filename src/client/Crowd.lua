-- Keep the avatar rig intact so shirts, pants, layered clothing and accessories
-- use the same Roblox rendering path as the player in the courtyard.
local Rules = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("RunRules"))
local Crowd = {}
Crowd.__index = Crowd
local cf,rot = CFrame.new,CFrame.Angles

local function prepare(part)
	part.CanCollide=false
	part.CanTouch=false
	part.CanQuery=false
	part.CastShadow=false
	part.LocalTransparencyModifier=0
	part.Massless=true
end

local function copyAvatar(character)
	local previous=character.Archivable
	character.Archivable=true
	local ok,model=pcall(function() return character:Clone() end)
	character.Archivable=previous
	if not ok or not model then return end
	local root=model:FindFirstChild("HumanoidRootPart")
	local human=model:FindFirstChildOfClass("Humanoid")
	if not root or not human then model:Destroy() return end
	model.PrimaryPart=root
	model.Name="Echo"
	for _,v in ipairs(model:GetDescendants()) do
		if v:IsA("LuaSourceContainer") or v:IsA("Tool") or v:IsA("Animator") or v:IsA("Sound")
			or v:IsA("BillboardGui") or v:IsA("ForceField") or v:IsA("ParticleEmitter")
			or v:IsA("ProximityPrompt") or v:IsA("Highlight") then
			v:Destroy()
		elseif v:IsA("BasePart") then
			prepare(v)
			v.Anchored=v==root
		elseif v:IsA("Motor6D") then
			v.Transform=CFrame.identity
		end
	end
	human.DisplayDistanceType=Enum.HumanoidDisplayDistanceType.None
	human.AutoRotate=false
	human.EvaluateStateMachine=false
	human.BreakJointsOnDeath=false
	human.RequiresNeck=false
	local r6=human.RigType==Enum.HumanoidRigType.R6
	local leg=model:FindFirstChild("Left Leg")
	local ground=root.Size.Y/2+(r6 and (leg and leg.Size.Y or 2) or human.HipHeight)
	local ratio=1.95/math.max(ground,1)
	model:ScaleTo(model:GetScale()*ratio)
	return model
end

local function unit(template)
	local model=template:Clone()
	-- Compute the joint tree once. Anchored visual rigs cannot depend on
	-- Roblox simulating Motor6Ds while the real avatar is parked off-camera.
	local links,parts={},{}
	for _,j in ipairs(model:GetDescendants()) do
		if j:IsA("BasePart") then
			j.Anchored=true
			if j~=model.PrimaryPart then table.insert(parts,j) end
		elseif j:IsA("AnimationConstraint") and j.Attachment0 and j.Attachment1 then
			local a,b=j.Attachment0,j.Attachment1
			local name=j.Name..a.Name..b.Name
			if a.Parent:IsA("BasePart") and b.Parent:IsA("BasePart") then
				table.insert(links,{a=a.Parent,b=b.Parent,c0=a.CFrame,c1=b.CFrame,
					side=name:find("Right") and 1 or -1,hip=name:find("Hip"),
					arm=name:find("Shoulder"),knee=name:find("Knee"),waist=name:find("Waist")})
			end
			j.Enabled=false
		elseif j:IsA("JointInstance") and j.Part0 and j.Part1 then
			local name=j.Name:gsub(" ","")
			table.insert(links,{a=j.Part0,b=j.Part1,c0=j.C0,c1=j.C1,
				side=name:find("Right") and 1 or -1,hip=name:find("Hip"),
				arm=name:find("Shoulder"),knee=name:find("Knee"),waist=name=="Waist"})
			j.Enabled=false
		end
	end
	local joints,known={},{[model.PrimaryPart]=true}
	for _=1,#parts do
		local progress=false
		for _,j in ipairs(links) do
			if known[j.b] and not known[j.a] then
				j.a,j.b,j.c0,j.c1=j.b,j.a,j.c1,j.c0
			end
			if known[j.a] and not known[j.b] then
				j.pivot=cf(j.c0.Position)
				j.offset=j.c0.Rotation*j.c1:Inverse()
				table.insert(joints,j)
				known[j.b],progress=true,true
			end
		end
		if not progress then break end
	end
	for _,part in ipairs(parts) do
		if not known[part] then
			table.insert(joints,{a=model.PrimaryPart,b=part,pivot=CFrame.identity,
				offset=model.PrimaryPart.CFrame:ToObjectSpace(part.CFrame)})
		end
	end
	local hand=model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")
	if hand then
		local wand=Instance.new("Part")
		wand.Name="Sunwand"
		wand.Size=Vector3.new(0.14,1.7,0.14)
		wand.Material=Enum.Material.Neon
		wand.Color=Color3.fromRGB(255,207,68)
		prepare(wand)
		wand.CFrame=hand.CFrame*cf(0,-hand.Size.Y*0.35,-0.6)
		wand.Anchored=true
		table.insert(joints,{a=hand,b=wand,pivot=CFrame.identity,offset=cf(0,-hand.Size.Y*0.35,0)})
		wand.Parent=model
	end
	return {model=model,joints=joints,poses={}}
end

function Crowd.new(folder,character)
	return setmetatable({folder=folder,character=character,pool={},parts={},frames={},active=0,retryAt=0},Crowd)
end

function Crowd:update(dt,x,count,time,paused)
	if not self.template then
		if time<self.retryAt or not self.character then return end
		self.retryAt=time+0.3
		self.template=copyAvatar(self.character)
		if not self.template then return end
	end
	local visible=Rules.visible(count)
	for i=self.active,visible+1,-1 do self.pool[i].model.Parent=nil end
	local old=self.active
	self.active=math.min(visible,old+2)
	table.clear(self.parts)
	table.clear(self.frames)
	local index=0
	for i=1,self.active do
		local u=self.pool[i]
		if not u then u=unit(self.template) self.pool[i]=u end
		local px,z=Rules.position(x,i,count)
		local target=px*0.72
		if i>old then
			u.x,u.z=(x+px)*0.36,z+0.65
		end
		local drift=target-u.x
		local follow=1-math.exp(-dt*(17-z*0.6))
		u.x,u.z=u.x+drift*follow,u.z+(z-u.z)*follow
		local phase=time*12+i*2.4
		local movement=paused and math.min(1,math.abs(drift)) or 1
		local stride=math.sin(phase)*movement
		local lean=math.clamp(-drift*0.085,-0.20,0.20)
		local bounce=0.20*math.abs(stride)+0.035*math.sin(phase*0.4)
		local root=u.model.PrimaryPart
		u.poses[root]=cf(u.x,602+bounce,u.z)*rot(-0.06,lean,lean)
		if i>old then u.model.Parent=self.folder end
		index=index+1
		self.parts[index],self.frames[index]=root,u.poses[root]
		for _,j in ipairs(u.joints) do
			local swing=stride*(j.side or 1)
			local pitch=0
			if j.hip then pitch=swing*0.78
			elseif j.knee then pitch=-math.max(0,math.cos(phase)*j.side)*0.84*movement
			elseif j.arm then pitch=j.side==1 and 1.45+0.12*math.sin(time*30) or -swing*0.65
			elseif j.waist then pitch=-0.10*movement end
			local pose=u.poses[j.a]*j.pivot*rot(pitch,0,0)*j.offset
			u.poses[j.b]=pose
			index=index+1
			self.parts[index],self.frames[index]=j.b,pose
		end
	end
	if index>0 then workspace:BulkMoveTo(self.parts,self.frames,Enum.BulkMoveMode.FireCFrameChanged) end
end

function Crowd:destroy()
	for _,u in ipairs(self.pool) do u.model:Destroy() end
	if self.template then self.template:Destroy() end
end
return Crowd
