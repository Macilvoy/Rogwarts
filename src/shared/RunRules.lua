-- Pure simulation. Only the server awards coins or applies upgrades.
local C = require(script.Parent:WaitForChild("GameConfig"))
local Rules = {}

function Rules.visible(count)
	return math.min(36, count)
end

function Rules.slot(i, count)
	local n = Rules.visible(count)
	local columns = math.min(6, math.ceil(math.sqrt(n * 1.35)))
	local row = math.floor((i - 1) / columns)
	local span = math.min(columns, n - row * columns)
	return ((i - 1) % columns - (span - 1) / 2) * 2.15, row * 2.05
end

function Rules.steer(x, axis, dt)
	local limit = C.Movement.MaxSideOffset
	return math.max(-limit, math.min(limit, x + axis * dt * C.Movement.SideSpeed))
end

function Rules.cost(kind, rank)
	return math.floor(C.Upgrades[kind.."BaseCost"] * C.Upgrades[kind.."CostGrowth"] ^ rank)
end

function Rules.new(level, army, damage)
	local s = {distance=0, x=0, count=C.Army.StartingFollowers+army, coins=0, kills=0,
		damage=C.Combat.DamagePerWizard*(1+damage*C.Upgrades.DamagePerLevelBonus),
		objects={}, shots={}, cooldown=0, serial=0, level=level, notice="", event=0}
	local scale = 1 + (level-1)*0.32
	local flip = level%2 == 0 and -1 or 1
	local function item(at, kind, x, width, health, value)
		local hp = math.ceil(health*scale)
		local id = #s.objects+1
		s.objects[id] = {id=id, at=at, kind=kind, x=x*flip, width=width, hp=hp, maxHp=hp,
			value=value, base=value, charge=0}
	end
	local function gates(at, left, right, reversed)
		local side = reversed and 10 or -10
		item(at,"add",side,20,0,left)
		item(at,"mult",-side,20,0,right)
	end
	local function horde(at, rows)
		for row=1,rows do
			for lane=-2,2 do
				item(at+12*(row-1),"goblin",lane*7+(row%2==0 and 1 or -1),4.8,26+rows*5)
			end
		end
	end
	local function wall(at, reversed, strength)
		local x = reversed and 10 or -10
		item(at,"wood",x,20,80*strength)
		item(at,"stone",-x,20,275*strength)
	end
	-- Rotate through three courses, mirrored on even levels.
	local course = (level-1)%3
	gates(94, 3, 0.0)
	horde(166, 2)
	if course==1 then
		gates(245, -3, 0.4, true)
		wall(325, true, 1.35)
	else
		wall(245, course==2, 1)
		gates(325, -5, 0.6, true)
	end
	horde(401, 3)
	if course==2 then
		gates(475, -6, 0.2)
		wall(555, false, 2)
	else
		wall(475, true, 1.8)
		gates(555, -8, 0.0)
	end
	horde(632, 3)
	wall(706, false, 2.5)
	item(874,"boss",0,14,2350)
	return s
end

local function notify(s, message)
	s.notice, s.event = message, s.event+1
end

local function hit(s, o, damage)
	if o.value then
		o.charge = o.charge + damage
		local steps = math.floor(o.charge / (44 + (s.level-1)*5))
		if o.kind=="mult" then
			o.value = math.min(4, math.floor(o.base*10+steps*2+0.5)/10)
		else
			o.value = math.min(30, o.base+steps)
		end
		return
	end
	o.hp = math.max(0,o.hp-damage)
	if o.hp>0 then return end
	o.dead = true
	local reward = ({wood=15,stone=45,goblin=C.Progression.EnemyDefeatCoins,boss=125})[o.kind]
	if o.kind=="goblin" or o.kind=="boss" then s.kills = s.kills+1 end
	s.coins = s.coins+reward
	if o.kind~="goblin" then notify(s, string.upper(o.kind).."  +"..reward.." GOLD") end
end

local function cross(s,o)
	local old = s.count
	if o.kind=="boss" then
		s.count = 0
		notify(s,"The Warden held the pass")
	elseif o.kind=="goblin" then
		if math.abs(s.x-o.x) > o.width/2+math.min(6,math.sqrt(old)) then return end
		s.count = math.max(0,old-2)
	elseif (s.x<0) ~= (o.x<0) then
		return
	elseif o.kind=="mult" then
		s.count = math.floor(old*o.value+0.5)
	elseif o.kind=="add" then
		s.count = old+o.value
	else
		s.count = old-math.ceil(o.hp/(s.damage*2))
	end
	s.count = math.max(0,math.min(C.Army.Limit,s.count))
	if old~=s.count and o.kind~="boss" then
		notify(s,string.format("%+d WIZARDS",s.count-old))
	end
end

function Rules.step(s,axis,dt)
	if s.result then return end
	s.x = Rules.steer(s.x,axis,dt)
	s.distance = math.min(C.Progression.LevelLength,s.distance+dt*C.Movement.ForwardSpeed)
	s.cooldown = s.cooldown-dt
	if s.cooldown<=0 and #s.objects>0 then
		s.cooldown = s.cooldown+C.Combat.AttackInterval
		local n = Rules.visible(s.count)
		for i=1,n do
			local dx,z = Rules.slot(i,s.count)
			s.serial = s.serial+1
			table.insert(s.shots,{id=s.serial,x=s.x+dx,at=s.distance-z,
				damage=s.damage*(math.floor(s.count/n)+(i<=s.count%n and 1 or 0))})
		end
	end
	-- Objects are ordered along the track. Each bolt stops at its first intersection.
	for i=#s.shots,1,-1 do
		local b = s.shots[i]
		local prev = b.at
		b.at = prev+dt*(C.Combat.ProjectileSpeed+C.Movement.ForwardSpeed)
		local consumed = b.at-s.distance>C.Combat.ProjectileRange
		for _,o in ipairs(s.objects) do
			if o.at>b.at then break end
			if not o.dead and o.at>=prev and b.x>=o.x-o.width/2 and b.x<o.x+o.width/2 then
				hit(s,o,b.damage)
				consumed = true
				break
			end
		end
		if consumed then table.remove(s.shots,i) end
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
