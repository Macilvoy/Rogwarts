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
	if count==2 then return i==1 and -1.5 or 1.5,0 end
	local p = slots[i]
	return p[1]*(1.4+math.min(count,100)*0.006),p[2]+1.01*math.sqrt(Rules.visible(count)-1)
end

-- Rendering, spell origins and hit tests use the same compressed edge formation.
function Rules.position(x,i,count)
	local dx,z=Rules.slot(i,count)
	local room=19-math.abs(x)
	local radius=math.sqrt(Rules.visible(count)-1)*2
	if radius>room and dx*x>0 then dx=dx*room/radius end
	return x+dx,z
end

function Rules.exposed(x,count,left,right)
	local n=Rules.visible(count)
	local total=0
	for i=1,n do
		local pos=Rules.position(x,i,count)
		if pos>=left and pos<right then
			total=total+math.floor(count/n)+(i<=count%n and 1 or 0)
		end
	end
	return total
end

-- Three gates always tile the entire road. Leave at least six studs per choice.
function Rules.resizeGates(objects)
	for i,a in ipairs(objects) do
		local b,c=objects[i+1],objects[i+2]
		if a.value and c and a.at==b.at and a.at==c.at and b.value and c.value then
			local low=math.min(a.value,b.value,c.value)
			local total=a.value+b.value+c.value-3*low+12
			local edge=-20
			for _,o in ipairs({a,b,c}) do
				o.width=6+22*(4+o.value-low)/total
				o.x=edge+o.width/2
				edge=edge+o.width
			end
		end
	end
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
	local difficulty = 1+(level-1)*0.26
	s.speed=C.Movement.ForwardSpeed+math.min(7,(level-1)*0.45)
	local tier=math.min(3,math.floor(level/3))
	local seed=level*193+29
	local function pick(n)
		seed=(seed*48271)%2147483647
		return seed%n+1
	end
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
		local extra=rows>1 and tier or 0
		local offset=pick(3)-2
		for row=1,rows+extra do
			for col=-4,4 do
				local armored = (tough or (level>=3 and rows>1)) and (col+row+offset)%math.max(2,5-tier)==0
				put(at+(row-1)*6,armored and "guard" or "goblin",
					col*4.25+(row%2-0.5)*1.9,4.15,armored and 55 or 16+rows*2)
			end
		end
	end
	local function gates(at,...)
		local row = {...}
		local width = 40/#row
		for i,gate in ipairs(row) do
			gate=row[mirror==1 and i or #row+1-i]
			local mult = type(gate)=="table"
			put(at,mult and "mult" or "add",((i-0.5)*width-20)*mirror,width,0,mult and gate[1] or gate)
		end
	end
	local function barricade(at,values)
		for i,hp in ipairs(values) do
			if hp>0 then put(at,hp<350 and "wood" or "stone",(i-2)*lane,lane,hp) end
		end
	end
	-- Earlier objects shield the row behind them. Keep rows ordered by distance.
	put(44,"wood",0,8,32)
	wave(73,1)
	local opening=level==1 and 1 or pick(3)
	local first={-4-tier,-6-tier,-3-tier}
	first[opening]=5
	gates(126,first[1],first[2],first[3])
	local route=level==1 and 1 or pick(3)
	if route==1 then
		wave(175,3)
		barricade(234,{180,480,320})
	elseif route==2 then
		barricade(169,{350,160,0})
		wave(210,3,true)
	else
		wave(168,2)
		barricade(225,{430,230,160})
	end
	put(251,"rune",(route-2)*lane,10,0)
	gates(294,{0.75})
	wave(323,4,true)
	put(409,"ogre",0,11,640)
	-- Always give the player a way around a worsening subtraction gate.
	if variant==0 then gates(449,-3,3,-4)
	elseif variant==1 then gates(449,-3,2,-4)
	else gates(449,{0.65}) end
	local gap=level==1 and 2 or pick(3)
	local walls={640,420,560}
	walls[gap]=0
	barricade(506,walls)
	put(517,"rune",(gap-2)*lane,10,0)
	wave(552,3,true)
	if variant==1 then gates(629,3,{0}) else gates(629,{0},3) end
	if level%2==0 then
		wave(670,3,true)
		barricade(740,{220,700,0})
		put(751,"rune",lane,10,0)
		wave(784,2,true)
	else
		barricade(693,{850,330,560})
		put(710,"rune",0,10,0)
		wave(750,4,true)
	end
	put(876,"boss",0,14,4800)
	Rules.resizeGates(s.objects)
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
			local steps=math.floor(charge/(o.at<200 and 45 or 145))
			o.value=o.base<0 and o.base-steps or math.min(18,o.base+steps)
			s.gatesDirty=true
		end
		return
	end
	o.hp = math.max(0,o.hp-damage)
	if o.hp>0 then return end
	o.dead = true
	if o.kind=="boss" then s.won=true end
	local reward = ({wood=15,stone=45,ogre=80,boss=125})[o.kind] or s.bounty
	if o.kind~="wood" and o.kind~="stone" then s.kills = s.kills+1 end
	s.coins = s.coins+reward
	if o.kind=="ogre" or o.kind=="boss" then notify(s,"Guardian defeated  +"..reward.." gold") end
end

local function cross(s,o,formation)
	local old = s.count
	if o.kind=="wood" or o.kind=="stone" then
		local exposed=Rules.exposed(s.x,formation,o.x-o.width/2,o.x+o.width/2)
		s.count=old-math.min(exposed,math.ceil(o.hp/24))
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
	end
	s.count = math.max(0,math.min(C.Army.Limit,s.count))
	if old~=s.count then
		notify(s,string.format("%+d %s",s.count-old,math.abs(s.count-old)==1 and "MAGE" or "MAGES"))
		if s.count==0 then s.cause=o.kind end
	end
end

local function cast(s)
	local n = Rules.visible(s.count)
	local streams = math.min(12,n)
	s.volley = s.volley+1
	for i=1,streams do
		local slot = (math.floor((i-1)*n/streams)+s.volley)%n+1
		local x,z = Rules.position(s.x,slot,s.count)
		local weight = math.floor(s.count/streams)+(i<=s.count%streams and 1 or 0)
		s.serial = s.serial+1
		table.insert(s.shots,{id=s.serial,x=x,at=s.distance-z,
			damage=s.damage*weight*(s.boost>s.distance and 2 or 1)})
	end
end

local function approach(x,target,speed)
	return x+math.max(-speed,math.min(speed,target-x))
end

local function damageArmy(s,kind,loss)
	loss=math.min(s.count,loss)
	if loss<=0 then return end
	s.count=s.count-loss
	if s.count==0 then s.cause=kind end
	notify(s,"-"..loss..(loss==1 and " MAGE" or " MAGES"))
end

-- Bosses stay at their spawn. Telegraph a fixed lane, then strike that lane
-- even if the player moves away. Later levels include double-lane attacks.
local function advance(s,dt)
	local stop
	for _,o in ipairs(s.objects) do
		if o.at>s.distance+34 then break end
		if o.kind=="boss" or o.kind=="ogre" then stop=o break end
	end
	s.paused=stop~=nil
	local travel=stop and 0 or dt*s.speed
	s.distance=s.distance+travel
	if stop then
		if not s.strike then
			s.casts=(s.casts or 0)+1
			local lane=math.floor((s.x+20)/(40/3))
			local wide=s.level>=3 and s.casts%3==0
			local width=(wide and 2 or 1)*40/3
			if wide then lane=math.min(1,lane) end
			s.strike={x=-20+lane*40/3+width/2,width=width,elapsed=0,
				delay=math.max(0.85,1.55-0.04*(s.level-1)),id=s.casts}
		end
		local a=s.strike
		a.elapsed=a.elapsed+dt
		stop.windup=math.min(1,a.elapsed/a.delay)
	else
		s.strike=nil
	end
	for _,o in ipairs(s.objects) do
		local gap=o.at-s.distance
		if gap>24 then break end
		if o.kind=="goblin" or o.kind=="guard" then
			o.x=approach(o.x,s.x,dt*(6+math.min(4,s.level-1)))
			o.windup=math.max(0,1-gap/5)
		end
	end
	return travel
end

local function attack(s,o,formation)
	if o.kind=="boss" or o.kind=="ogre" then
		local a=s.strike
		if not a or o.at-s.distance>34 then return end
		if not a.fired and a.elapsed>=a.delay then
			a.fired=true
			local exposed=Rules.exposed(s.x,s.count,a.x-a.width/2,a.x+a.width/2)
			local power=(o.kind=="boss" and 4 or 2)+math.floor(s.level/4)
			damageArmy(s,o.kind,math.min(exposed,power))
		end
		if a.elapsed>=a.delay+0.58 then s.strike=nil end
	elseif o.at<=s.distance and (o.kind=="goblin" or o.kind=="guard") then
		local reach=o.width/2+0.75
		local exposed=Rules.exposed(s.x,formation,o.x-reach,o.x+reach)
		damageArmy(s,o.kind,math.min(exposed,o.kind=="guard" and 2 or 1))
	end
end

function Rules.step(s,axis,dt)
	if s.result then return end
	s.x = Rules.steer(s.x,axis,dt)
	local travel = advance(s,dt)
	s.cooldown = s.cooldown-dt
	if s.cooldown<=0 and #s.objects>0 then
		s.cooldown = s.cooldown+s.interval
		cast(s)
	end
	for i=#s.shots,1,-1 do
		local b = s.shots[i]
		local prev = b.at
		b.at = prev+dt*C.Combat.ProjectileSpeed+travel
		local consumed = b.at-s.distance>C.Combat.ProjectileRange
		for _,o in ipairs(s.objects) do
			if o.at>b.at or o.at-s.distance>C.Combat.ProjectileRange then break end
			if not o.dead and o.kind~="rune" and o.at>=prev and b.x>=o.x-o.width/2 and b.x<o.x+o.width/2 then
				if (o.kind~="boss" and o.kind~="ogre") or s.paused then
					hit(s,o,b.damage)
				end
				consumed = true
				break
			end
		end
		if consumed then
			s.shots[i]=s.shots[#s.shots]
			s.shots[#s.shots]=nil
		end
	end
	if s.gatesDirty then
		Rules.resizeGates(s.objects)
		s.gatesDirty=false
	end
	-- Simultaneous contacts see the same formation before casualties regroup.
	local formation=s.count
	for i=#s.objects,1,-1 do
		local o = s.objects[i]
		if not o.dead and s.count>0 then attack(s,o,formation) end
		if o.dead or o.at<=s.distance then
			if not o.dead and s.count>0 and o.kind~="goblin" and o.kind~="guard" then cross(s,o,formation) end
			table.remove(s.objects,i)
		end
	end
	if s.count==0 then
		s.result = "Defeat"
	elseif s.won then
		s.strike=nil
		s.paused=false
		s.distance=C.Progression.LevelLength
		s.coins = s.coins+C.Progression.LevelCompletionCoins+5*s.kills
		s.result = "Clear"
	end
end
return Rules
