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
	local r6=human.RigType==Enum.HumanoidRigType.R6
	local leg=model:FindFirstChild("Left Leg")
	local ground=root.Size.Y/2+(r6 and (leg and leg.Size.Y or 2) or human.HipHeight)
	local ratio=1.95/math.max(ground,1)
	model:ScaleTo(model:GetScale()*ratio)
	return model
end

local function unit(template)
	local model=template:Clone()
	local joints={}
	for _,j in ipairs(model:GetDescendants()) do
		if j:IsA("Motor6D") and j.Part0 then
			local name=j.Name:gsub(" ","")
			local right=name:find("Right")~=nil
			if name:find("Hip") or name:find("Shoulder") or name:find("Knee") then
				-- Convert rig-local joint axes to the torso's pitch axis for R6 and R15.
				table.insert(joints,{motor=j,base=j.C0,side=right and 1 or -1,
					arm=name:find("Shoulder"),knee=name:find("Knee")})
			end
		end
	end
	local hand=model:FindFirstChild("RightHand") or model:FindFirstChild("Right Arm")
	if hand then
		local wand=Instance.new("Part")
		wand.Name="Sunwand"
		wand.Size=Vector3.new(0.14,0.14,1.7)
		wand.Material=Enum.Material.Neon
		wand.Color=Color3.fromRGB(255,207,68)
		prepare(wand)
		wand.CFrame=hand.CFrame*cf(0,-hand.Size.Y*0.35,-0.6)
		local weld=Instance.new("WeldConstraint")
		weld.Part0,weld.Part1=hand,wand
		weld.Parent=wand
		wand.Parent=model
	end
	return {model=model,joints=joints}
end

function Crowd.new(folder,character)
	return setmetatable({folder=folder,character=character,pool={},active=0,retryAt=0},Crowd)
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
	for i=1,self.active do
		local u=self.pool[i]
		if not u then u=unit(self.template) self.pool[i]=u end
		local dx,z=Rules.slot(i,count)
		local target=x*0.72+dx*1.05
		if i>old then
			u.x,u.z=x*0.72+dx*0.55,z+0.65
		end
		local drift=target-u.x
		local follow=1-math.exp(-dt*(17-z*0.6))
		u.x,u.z=u.x+drift*follow,u.z+(z-u.z)*follow
		local stride=math.sin(time*13+i*2.4)*(paused and math.min(1,math.abs(drift)) or 1)
		local lean=math.clamp(-drift*0.085,-0.20,0.20)
		u.model.PrimaryPart.CFrame=cf(u.x,601.96+0.14*stride*stride,u.z)*rot(-0.04,lean,lean)
		if i>old then u.model.Parent=self.folder end
		for _,j in ipairs(u.joints) do
			local swing=stride*j.side
			local pitch=j.arm and (j.side==1 and 1.32 or -swing*0.38)
				or (j.knee and math.min(0,swing)*0.52 or swing*0.58)
			local p=j.base.Position
			j.motor.C0=cf(p)*rot(pitch,0,0)*j.base.Rotation
		end
	end
end

function Crowd:destroy()
	for _,u in ipairs(self.pool) do u.model:Destroy() end
	if self.template then self.template:Destroy() end
end
return Crowd
