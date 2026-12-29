local C = require(script.Parent:WaitForChild("GameConfig"))
local Rules = {}

function Rules.visible(count)
	return math.min(36,count)
end

-- Stable spiral slots. Adding a recruit leaves every existing angle intact.
local slots = {}
for i=1,36 do
	local r = 1.01*math.sqrt(i-1)
	local angle = i*2.39996323
	slots[i] = {r*math.cos(angle),r*math.sin(angle)}
end

function Rules.slot(i,count)
	local p = slots[i]
	return p[1],p[2]+1.01*math.sqrt(Rules.visible(count)-1)
end

function Rules.steer(x,axis,dt)
	local limit = C.Movement.MaxSideOffset
	return math.max(-limit,math.min(limit,x+axis*dt*C.Movement.SideSpeed))
end

function Rules.cost(kind,rank)
	local spec = C.Upgrades[kind]
	return math.floor(spec.base*spec.growth^rank)
end

function Rules.new(level,army,damage,rate,revenue)
	local s = {distance=0,x=0,count=C.Army.StartingFollowers+army,coins=0,kills=0,
		damage=C.Combat.DamagePerWizard+damage*2,interval=C.Combat.AttackInterval/(1+(rate or 0)*0.075),
		bounty=C.Progression.EnemyDefeatCoins+3*(revenue or 0),boost=0,volley=0,
		objects={},shots={},cooldown=0,serial=0,level=level,notice="",event=0}
	local difficulty = 1+(level-1)*0.24
	local mirror = level%2==0 and -1 or 1
	local variant = (level-1)%3
	local lane = 40/3
	local function put(at,kind,x,width,health,value)
		local hp = math.ceil(health*difficulty)
		local id = #s.objects+1
		s.objects[id] = {id=id,at=at,kind=kind,x=x*mirror,width=width,hp=hp,maxHp=hp,
			value=value,base=value,charge=0}
	end
	local function wave(at,rows,tough)
		for row=1,rows do
			for col=-4,4 do
				local armored = tough and (col+row+level)%4==0
				put(at+(row-1)*6,armored and "guard" or "goblin",
					col*4.25+(row%2-0.5)*1.9,4.15,armored and 55 or 16+rows*2)
			end
		end
	end
	local function choices(at,a,b,c)
		for i,value in ipairs({a,b,c}) do put(at,"add",(i-2)*lane,lane,0,value) end
	end
	local function barricade(at,values)
		for i,hp in ipairs(values) do
			if hp>0 then put(at,hp<350 and "wood" or "stone",(i-2)*lane,lane,hp) end
		end
	end
	-- Earlier objects shield the row behind them. Keep rows ordered by distance.
	put(44,"wood",0,8,32)
	wave(73,1)
	choices(126,variant==1 and -3 or 2,-9,variant==1 and 2 or -7)
	wave(185,3)
	barricade(252,variant==2 and {420,190,300} or {180,480,320})
	put(261,"rune",-lane,10,0)
	put(294,"mult",0,40,0,0.75)
	wave(353,4,true)
	put(409,"ogre",0,11,640)
	put(449,"add",0,40,0,-6)
	barricade(506,variant==0 and {640,0,560} or {0,720,460})
	put(517,"rune",variant==0 and 0 or -lane,10,0)
	wave(568,3,true)
	put(629,"mult",-10,20,0,0)
	put(629,"add",10,20,0,3)
	barricade(693,{850,330,560})
	put(710,"rune",0,10,0)
	wave(750,4,true)
	put(876,"boss",0,14,8600)
	return s
end

local function notify(s,message)
	s.notice,s.event = message,s.event+1
end

local function hit(s,o,damage)
	if o.value then
		o.charge = o.charge+damage
		local charge = o.charge/(1+(s.level-1)*0.15)
		if o.kind=="mult" then
			o.value = math.min(3,math.floor(o.base*100+charge/20+0.001)/100)
		else
			o.value = math.min(18,o.base+math.floor(charge/(o.at<200 and 45 or 145)))
		end
		return
	end
	o.hp = math.max(0,o.hp-damage)
	if o.hp>0 then return end
	o.dead = true
	local reward = ({wood=15,stone=45,ogre=80,boss=125})[o.kind] or s.bounty
	if o.kind~="wood" and o.kind~="stone" then s.kills = s.kills+1 end
	s.coins = s.coins+reward
	if o.kind=="ogre" or o.kind=="boss" then notify(s,"Guardian defeated  +"..reward.." gold") end
end

local function cross(s,o)
	local old = s.count
	if o.kind=="boss" then
		s.count = 0
		notify(s,"The Warden held the pass")
	elseif o.kind=="goblin" or o.kind=="guard" or o.kind=="ogre" then
		if math.abs(s.x-o.x)>o.width/2+math.sqrt(Rules.visible(old)-1) then return end
		s.count = old-(o.kind=="ogre" and 8 or o.kind=="guard" and 2 or 1)
	elseif s.x<o.x-o.width/2 or s.x>=o.x+o.width/2 then
		return
	elseif o.kind=="rune" then
		s.boost = s.distance+108
		notify(s,"Sunfire  •  Double damage")
		return
	elseif o.kind=="mult" then
		s.count = math.floor(old*o.value+0.5)
	elseif o.kind=="add" then
		s.count = old+o.value
	else
		s.count = old-math.ceil(o.hp/24)
	end
	s.count = math.max(0,math.min(C.Army.Limit,s.count))
	if old~=s.count then
		notify(s,string.format("%+d MAGES",s.count-old))
		if s.count==0 then s.cause=o.kind end
	end
end

local function cast(s)
	local n = Rules.visible(s.count)
	local streams = math.min(12,n)
	s.volley = s.volley+1
	for i=1,streams do
		local slot = (math.floor((i-1)*n/streams)+s.volley)%n+1
		local dx,z = Rules.slot(slot,s.count)
		local weight = math.floor(s.count/streams)+(i<=s.count%streams and 1 or 0)
		s.serial = s.serial+1
		table.insert(s.shots,{id=s.serial,x=s.x+dx,at=s.distance-z,
			damage=s.damage*weight*(s.boost>s.distance and 2 or 1)})
	end
end

function Rules.step(s,axis,dt)
	if s.result then return end
	s.x = Rules.steer(s.x,axis,dt)
	s.distance = math.min(C.Progression.LevelLength,s.distance+dt*C.Movement.ForwardSpeed)
	s.cooldown = s.cooldown-dt
	if s.cooldown<=0 and #s.objects>0 then
		s.cooldown = s.cooldown+s.interval
		cast(s)
	end
	for i=#s.shots,1,-1 do
		local b = s.shots[i]
		local prev = b.at
		b.at = prev+dt*(C.Combat.ProjectileSpeed+C.Movement.ForwardSpeed)
		local consumed = b.at-s.distance>C.Combat.ProjectileRange
		for _,o in ipairs(s.objects) do
			if o.at>b.at or o.at-s.distance>C.Combat.ProjectileRange then break end
			if not o.dead and o.kind~="rune" and o.at>=prev and b.x>=o.x-o.width/2 and b.x<o.x+o.width/2 then
				hit(s,o,b.damage)
				consumed = true
				break
			end
		end
		if consumed then
			s.shots[i]=s.shots[#s.shots]
			s.shots[#s.shots]=nil
		end
	end
	for i=#s.objects,1,-1 do
		local o = s.objects[i]
		if o.dead or o.at<=s.distance then
			if not o.dead and s.count>0 then cross(s,o) end
			table.remove(s.objects,i)
		end
	end
	if s.count==0 then
		s.result = "Defeat"
	elseif s.distance>=C.Progression.LevelLength then
		s.coins = s.coins+C.Progression.LevelCompletionCoins+5*s.kills
		s.result = "Clear"
	end
end
return Rules
